'use strict';
// Базовая проверка производительности и безопасности BRINKHOLD.
// Производительность: время ключевых операций игрового цикла (старт сессии,
// дневное производство, сохранение/чтение, полный тихий день) против порогов,
// обеспечивающих отзывчивость одиночной игры (без кадровых рывков).
// Безопасность: продукт однопользовательский, авторизации нет — контроль доступа
// неприменим (обоснование в отчёте). Проверяется применимый класс рисков —
// недоверенный вход: файл сохранения, обход бизнес-правил через публичные API.
// Запуск: node tests/perf/performance_security.test.cjs
const path = require('node:path');
const assert = require('node:assert/strict');
const {createHarness, makeRunner} = require('../harness.cjs');

const harness = createHarness(path.resolve(__dirname, '..', '..'));
const {state, run, boot} = harness;
const {test, finish} = makeRunner('Производительность и безопасность');

const clone = x => JSON.parse(JSON.stringify(x));
function ms(fn, iterations) {
  const t0 = process.hrtime.bigint();
  for (let i = 0; i < iterations; i++) fn(i);
  return Number(process.hrtime.bigint() - t0) / 1e6 / iterations;
}

// --- Производительность ---

test('P1 старт игровой сессии: среднее время < 500 мс', () => {
  const avg = ms(() => boot(3), 5);
  console.log(`       старт сессии: ${avg.toFixed(1)} мс`);
  assert(avg < 500, 'старт сессии укладывается в порог');
});

test('P2 дневное производство с полным городом: среднее время < 5 мс', () => {
  const ctx = boot(1);
  const clock = ctx.obj_day_controller, session = ctx.obj_session_controller, grid = ctx.obj_grid_controller;
  const names = ['obj_home_t1', 'obj_lumber_t1', 'obj_mine_t1', 'obj_bakery_t1', 'obj_forge_t1',
    'obj_storage_t1', 'obj_barracks_t1', 'obj_tower_t1', 'obj_mansion_t1', 'obj_market_t1'];
  let placed = 0;
  for (const cell of grid.opened_cells) {
    if (placed >= names.length) break;
    if (cell.zone !== 0 || !grid.can_place(cell.col, cell.row, 1)) continue;
    const name = names[placed++];
    const b = clock.instance_create_depth(0, 0, 0, name);
    clock.world_position_building(b, cell.col, cell.row, 1);
    grid.occupy(cell.col, cell.row, 1, b);
    session.buildings.push(b);
    const w = clock.instance_create_depth(b.x, b.y, 0, 'obj_person');
    w.workplace = b; b.worker = w;
  }
  state.globalState.population = 50;
  state.globalState.res_flour = 100; state.globalState.res_water = 100; state.globalState.res_iron_ore = 100;
  const avg = ms(() => clock.daily_production(), 200);
  console.log(`       daily_production: ${avg.toFixed(3)} мс`);
  assert(avg < 5, 'производство не создаёт кадровых рывков');
});

test('P3 сохранение и чтение мира: среднее время < 200 мс (операция раз в игровой день)', () => {
  const ctx = boot(3);
  const session = ctx.obj_session_controller;
  const avgSave = ms(() => assert.equal(session.save_game(), true), 50);
  const avgRead = ms(() => assert(session.world_read_save('brinkhold_save.json')), 50);
  console.log(`       save_game: ${avgSave.toFixed(2)} мс, world_read_save: ${avgRead.toFixed(2)} мс`);
  assert(avgSave < 200 && avgRead < 50, 'сохранение не блокирует игру ощутимо');
});

test('P4 полный тихий игровой день (день+ночь+автосохранения): среднее время < порога', () => {
  // Порог зависит от мощности машины; в CI задаётся PERF_DAY_BUDGET_MS.
  const budget = Number(process.env.PERF_DAY_BUDGET_MS || 300);
  const ctx = boot(1);
  const clock = ctx.obj_day_controller;
  const avg = ms(() => {
    assert.equal(clock.end_day(), true);
    run(ctx.obj_day_controller, 'objects/obj_day_controller/Step_0.gml');
    assert.equal(clock.phase, 'day');
  }, 4); // сложность 1: первые 5 дней без волн
  console.log(`       полный день: ${avg.toFixed(1)} мс (порог ${budget} мс)`);
  assert(avg < budget, 'смена дня укладывается в порог');
});

test('P5 валидация повреждённого сохранения не дороже валидного (нет DoS по входу)', () => {
  const ctx = boot(3);
  const session = ctx.obj_session_controller;
  assert.equal(session.save_game(), true);
  const valid = state.files.get('brinkhold_save.json');
  state.files.set('bad.json', valid.slice(0, valid.length >> 1));
  const avgValid = ms(() => session.world_read_save('brinkhold_save.json'), 50);
  const avgBad = ms(() => assert.equal(session.world_read_save('bad.json'), undefined), 50);
  console.log(`       валидное: ${avgValid.toFixed(2)} мс, повреждённое: ${avgBad.toFixed(2)} мс`);
  assert(avgBad < 50, 'отказ по повреждённому файлу быстрый');
});

// --- Безопасность: недоверенный вход и обход бизнес-правил ---

test('S1 сохранение с гигантскими массивами отклоняется (защита от исчерпания)', () => {
  const ctx = boot(3);
  assert.equal(ctx.obj_session_controller.save_game(), true);
  const data = clone(ctx.obj_session_controller.world_read_save('brinkhold_save.json'));
  data.cells = Array.from({length: 200000}, (_, i) => ({col: i, row: 0, decoration: 0, remaining: 0}));
  state.files.set('huge.json', JSON.stringify(data));
  assert.equal(ctx.obj_session_controller.world_read_save('huge.json'), undefined);
});

test('S2 подмена типов в сохранении отклоняется (строки/дроби вместо целых)', () => {
  const ctx = boot(3);
  assert.equal(ctx.obj_session_controller.save_game(), true);
  const good = clone(ctx.obj_session_controller.world_read_save('brinkhold_save.json'));
  for (const mutate of [
    d => { d.difficulty = '3'; },
    d => { d.seed = 1.5; },
    d => { d.resources.res_gold = Infinity; },
    d => { d.day.bank = -100; },
  ]) {
    const data = clone(good);
    mutate(data);
    state.files.set('typed.json', JSON.stringify(data).replace('"res_gold":null', '"res_gold":1e999'));
    assert.equal(ctx.obj_session_controller.world_read_save('typed.json'), undefined);
  }
});

test('S3 покупка без ресурсов отклоняется и не уводит баланс в минус', () => {
  const ctx = boot(3);
  const builder = ctx.obj_build_controller;
  state.globalState.res_wood = 5;
  state.globalState.res_stone = 0;
  assert.equal(builder.build_buy(0), false, 'дом за 10 дерева недоступен');
  assert.equal(state.globalState.res_wood, 5, 'баланс не изменился');
  assert.equal(builder.build_selected, -1, 'здание не выдано');
});

test('S4 строительство и размещение войск ночью запрещены (обход фазы игры)', () => {
  const ctx = boot(3);
  const clock = ctx.obj_day_controller, builder = ctx.obj_build_controller, campaign = ctx.obj_campaign_controller;
  const blue = ctx.obj_grid_controller.opened_cells.find(c => c.zone === 2
    && clock.day_line_active(clock.day_line(c.col, c.row)));
  assert.equal(clock.end_day(), true);
  assert.equal(builder.build_buy(0), false, 'покупка ночью запрещена');
  assert.equal(campaign.deploy(blue.col, blue.row), false, 'расстановка ночью запрещена');
  assert.equal(campaign.point_take(0), false, 'взятие точки ночью запрещено');
});

test('S5 размещение войск вне открытой карты и в чужой зоне отклоняется', () => {
  const ctx = boot(3);
  const campaign = ctx.obj_campaign_controller;
  assert.equal(campaign.deploy(-500, -500), false, 'клетка вне карты');
  const grey = ctx.obj_grid_controller.opened_cells.find(c => c.zone === 3);
  assert.equal(campaign.deploy(grey.col, grey.row), false, 'серая полоса врагов');
  assert.equal(campaign.deployed.length, 0, 'ни одна формация не создана');
});

finish();
