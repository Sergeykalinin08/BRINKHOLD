'use strict';
// E2E-набор против развёрнутого контура (Staging/Production).
// В образ приложения не входит; запускается отдельным шагом пайплайна.
// Адрес стенда и токен задаются снаружи:
//   E2E_BASE_URL — базовый адрес контура (например, http://localhost:8081);
//   APP_TOKEN    — токен доступа к защищённым эндпоинтам (секрет, не из репозитория);
//   EXPECTED_VERSION — ожидаемая версия (коммит), которую проверяем на стенде.
// Запуск: E2E_BASE_URL=http://localhost:8081 node tests/e2e/deployed.e2e.cjs
const assert = require('node:assert/strict');

const BASE = process.env.E2E_BASE_URL;
const TOKEN = process.env.APP_TOKEN || '';
const EXPECTED = process.env.EXPECTED_VERSION || '';
assert(BASE, 'E2E_BASE_URL не задан: e2e выполняются только против развёрнутого контура');

let passed = 0, failed = 0;
async function test(name, fn) {
  try {
    await fn();
    passed++;
    console.log(`ok   ${name}`);
  } catch (e) {
    failed++;
    console.error(`FAIL ${name}: ${e.message}`);
  }
}

(async () => {
  await test('health check: сервис доступен', async () => {
    const res = await fetch(`${BASE}/health`);
    assert.equal(res.status, 200);
    const body = await res.json();
    assert.equal(body.status, 'ok');
  });

  await test('version: развёрнута ожидаемая версия', async () => {
    const res = await fetch(`${BASE}/version`);
    assert.equal(res.status, 200);
    const body = await res.json();
    assert(body.version, 'версия не пустая');
    if (EXPECTED) assert.equal(body.version, EXPECTED, 'на стенде не та версия, что собрана');
  });

  await test('state: чтение состояния после миграций', async () => {
    const res = await fetch(`${BASE}/api/state`);
    assert.equal(res.status, 200);
    const body = await res.json();
    assert(body.schemaVersion >= 2, 'миграции 001/002 не применены');
    assert(body.data.settings, 'миграция 002_add_settings не применена');
  });

  await test('state: запись без токена отклоняется', async () => {
    const res = await fetch(`${BASE}/api/state`, {method: 'PUT', body: JSON.stringify({data: {}})});
    if (TOKEN) assert.equal(res.status, 401);
  });

  await test('state: запись с токеном сохраняет данные', async () => {
    if (!TOKEN) return; // контур без токена — локальный запуск
    const res = await fetch(`${BASE}/api/state`, {
      method: 'PUT',
      headers: {authorization: `Bearer ${TOKEN}`, 'content-type': 'application/json'},
      body: JSON.stringify({data: {campaign: {day: 2, phase: 'night'}, resources: {wood: 5}}}),
    });
    assert.equal(res.status, 200);
    const readBack = await (await fetch(`${BASE}/api/state`)).json();
    assert.equal(readBack.data.resources.wood, 5);
  });

  await test('metrics: метрики отдаются', async () => {
    const res = await fetch(`${BASE}/metrics`);
    assert.equal(res.status, 200);
    const text = await res.text();
    assert.match(text, /brinkhold_requests_total \d+/);
    assert.match(text, /brinkhold_request_latency_avg_ms/);
  });

  console.log(`\nE2E (${BASE}): прошло ${passed}, провалено ${failed}`);
  process.exitCode = failed ? 1 : 0;
})().catch(e => { console.error(e); process.exitCode = 1; });
