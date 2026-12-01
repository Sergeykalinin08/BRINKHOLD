'use strict';
// BRINKHOLD service wrapper: экспонирует состояние игрового мира и служебные
// эндпоинты (health, version, metrics) для контуров Staging и Production.
// Без внешних зависимостей: только встроенные модули Node.js.
const http = require('node:http');
const {Store} = require('./store.cjs');

const PORT = Number(process.env.PORT || 3000);
const APP_VERSION = process.env.APP_VERSION || 'dev';
const APP_ENV = process.env.APP_ENV || 'local';
const APP_TOKEN = process.env.APP_TOKEN || '';
const DATA_DIR = process.env.DATA_DIR || require('node:path').resolve(__dirname, '..', 'data');

const store = new Store(DATA_DIR);
store.migrate();

const metrics = {
  startedAt: Date.now(),
  requestsTotal: 0,
  errorsTotal: 0,
  latencySumMs: 0,
};

function send(res, code, body, headers = {}) {
  const payload = typeof body === 'string' ? body : JSON.stringify(body);
  res.writeHead(code, {'Content-Type': 'application/json; charset=utf-8', ...headers});
  res.end(payload);
}

function authorized(req) {
  if (!APP_TOKEN) return true; // локальный запуск без токена
  return req.headers.authorization === `Bearer ${APP_TOKEN}`;
}

const server = http.createServer((req, res) => {
  const started = Date.now();
  metrics.requestsTotal++;
  const url = new URL(req.url, 'http://localhost');
  const finish = () => { metrics.latencySumMs += Date.now() - started; };
  res.on('finish', finish);

  if (req.method === 'GET' && url.pathname === '/health') {
    return send(res, 200, {status: 'ok', env: APP_ENV, version: APP_VERSION});
  }
  if (req.method === 'GET' && url.pathname === '/version') {
    return send(res, 200, {version: APP_VERSION, env: APP_ENV});
  }
  if (req.method === 'GET' && url.pathname === '/metrics') {
    const uptime = Math.round((Date.now() - metrics.startedAt) / 1000);
    const body = [
      '# HELP brinkhold_uptime_seconds Время работы сервиса, сек.',
      '# TYPE brinkhold_uptime_seconds gauge',
      `brinkhold_uptime_seconds ${uptime}`,
      '# HELP brinkhold_requests_total Всего запросов.',
      '# TYPE brinkhold_requests_total counter',
      // ДЕФЕКТ (демонстрация остановки пайплайна): строка со значением метрики удалена
      '# HELP brinkhold_errors_total Всего ошибок (5xx и отказанные запросы).',
      '# TYPE brinkhold_errors_total counter',
      `brinkhold_errors_total ${metrics.errorsTotal}`,
      '# HELP brinkhold_request_latency_avg_ms Среднее время отклика, мс.',
      '# TYPE brinkhold_request_latency_avg_ms gauge',
      `brinkhold_request_latency_avg_ms ${metrics.requestsTotal ? (metrics.latencySumMs / metrics.requestsTotal).toFixed(1) : 0}`,
    ].join('\n') + '\n';
    res.writeHead(200, {'Content-Type': 'text/plain; charset=utf-8'});
    return res.end(body);
  }
  if (req.method === 'GET' && url.pathname === '/api/state') {
    return send(res, 200, store.getState());
  }
  if (req.method === 'PUT' && url.pathname === '/api/state') {
    if (!authorized(req)) {
      metrics.errorsTotal++;
      return send(res, 401, {error: 'unauthorized'});
    }
    let raw = '';
    req.on('data', c => { raw += c; });
    req.on('end', () => {
      try {
        const next = JSON.parse(raw);
        store.setState(next);
        send(res, 200, {saved: true, version: APP_VERSION});
      } catch (e) {
        metrics.errorsTotal++;
        send(res, 400, {error: 'invalid JSON'});
      }
    });
    return;
  }
  metrics.errorsTotal++;
  return send(res, 404, {error: 'not found'});
});

server.listen(PORT, () => {
  console.log(`[brinkhold] env=${APP_ENV} version=${APP_VERSION} port=${PORT} data=${DATA_DIR}`);
});
