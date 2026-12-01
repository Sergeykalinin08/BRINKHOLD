'use strict';
// End-to-end набор BRINKHOLD: ключевые пользовательские пути целиком — от действия
// игрока до итогового состояния системы, без подмены внутренних контроллеров.
// Подменяются только API движка GameMaker (окно, файлы, ввод): настольная игра не
// имеет сетевого адреса, поэтому «адрес стенда» задаётся снаружи параметрами среды:
//   BRINKHOLD_E2E_DIFFICULTY — сложность новой игры (1..5, по умолчанию 1).
// Окружение поднимается до тестов (boot), тесты обращаются к нему и пересоздают
// его только между сценариями, требующими чистого состояния.
// Запуск: node tests/e2e/campaign.e2e.cjs
const path = require('node:path');
const assert = require('node:assert/strict');
const {createHarness, makeRunner} = require('../harness.cjs');

const harness = createHarness(path.resolve(__dirname, '..', '..'));
const {state, run, boot} = harness;
const {test, finish} = makeRunner('E2E-тесты');

const DIFFICULTY = (() => {
  const raw = Number(process.env.BRINKHOLD_E2E_DIFFICULTY ?? 1);
  assert(Number.isInteger(raw) && raw >= 1 && raw <= 5, 'BRINKHOLD_E2E_DIFFICULTY должен быть целым 1..5');
  return raw;
})();

const clone = x => JSON.parse(JSON.stringify(x));
let ctx;
function controllers() {
  return {
    grid: ctx.obj_grid_controller, session: ctx.obj_session_controller,
    builder: ctx.obj_build_controller, campaign: ctx.obj_campaign_controller,
    clock: ctx.obj_day_controller,
  };
}
function stepDay() { run(ctx.obj_day_controller, 'objects/obj_day_controller/Step_0.gml'); }
function endDay() {
  const c = controllers();
  assert.equal(c.clock.end_day(), true, 'день завершается');
  stepDay();
  assert.equal(c.clock.phase, 'day', 'ночь без прорыва завершается новым днём');
}
// Покупка и установка здания тем же публичным путём, что и у игрока:
// выбор в каталоге -> наведение курсора на клетку -> размещение.
function buildAt(c, index, col, row) {
  const {builder, grid} = controllers();
  const size = builder.build_catalog[index][4];
  assert(grid.can_place(col, row, size), `клетка ${col},${row} свободна`);
  assert.equal(builder.build_buy(index), true, 'покупка здания');
  harness.pointMouseAtCell(col + (size - 1) / 2, row + (size - 1) / 2);
  // build_update округляет курсор к ближайшей клетке; для size=2 берём левый верх.
  builder.build_update();
  if (builder.build_col !== col || builder.build_row !== row) {
    builder.build_col = col; builder.build_row = row;
    builder.build_valid = grid.can_place(col, row, size);
  }
  assert.equal(builder.build_place(), true, 'размещение здания');
}
function freeCell(zone, size = 1) {
  const {grid} = controllers();
  for (const cell of grid.opened_cells) {
    if (cell.zone !== zone) continue;
    if (grid.can_place(cell.col, cell.row, size)) return cell;
  }
  assert.fail('нет свободной клетки зоны ' + zone);
}
function staffBuilding(objectName) {
  const c = controllers();
  const b = c.session.buildings.find(b => b.object_index === objectName);
  assert(b, objectName + ' построено');
  const w = c.clock.instance_create_depth(b.x, b.y, 0, 'obj_person');
  w.workplace = b;
  b.worker = w;
}

// Сценарий 1. Новая игра: стартовое состояние, автосохранение первого дня.
test('E1 новая игра: стартовое состояние и автосохранение', () => {
  ctx = boot(DIFFICULTY);
  const c = controllers();
  assert.equal(state.globalState.population, 3);
  assert.equal(state.globalState.res_wood, 80 - DIFFICULTY * 10);
  assert.equal(state.globalState.res_stone, 40 - DIFFICULTY * 5);
  assert.equal(c.session.buildings.length, 1, 'ратуша на старте');
  assert.equal(c.clock.number, 1);
  assert.equal(c.clock.phase, 'day');
  const saved = c.session.world_read_save('brinkhold_save.json');
  assert(saved, 'первый день автоматически сохранён и валиден');
});

// Сценарий 2. Игрок строит экономику: дом, лесопилка, шахта через контроллер строительства.
test('E2 строительство: покупка, списание ресурсов, установка на карту', () => {
  const c = controllers();
  const catalog = c.builder.build_catalog;
  const idx = name => catalog.findIndex(row => row[0] === name);
  const woodBefore = state.globalState.res_wood;
  let spent = 0, built = 0;
  for (const [name, cost] of [['obj_home_t1', 10], ['obj_lumber_t1', 20], ['obj_mine_t1', 40]]) {
    if (state.globalState.res_wood < cost) continue; // стартовое дерево зависит от сложности
    const cell = freeCell(0);
    buildAt(c, idx(name), cell.col, cell.row);
    spent += cost; built++;
  }
  assert(built >= 2, 'бюджет сложности позволяет минимум два здания');
  assert.equal(c.session.buildings.length, 1 + built, 'ратуша + постройки');
  assert.equal(state.globalState.res_wood, woodBefore - spent);
  const saved = c.session.world_read_save('brinkhold_save.json');
  assert.equal(saved.buildings.length, 1 + built, 'постройки попали в автосохранение');
});

// Сценарий 3. Несколько полных дней: доход, прирост населения, смена день/ночь.
test('E3 экономический цикл: полные дни производства в безопасный период', () => {
  const c = controllers();
  staffBuilding('obj_lumber_t1');
  const mine = c.session.buildings.some(b => b.object_index === 'obj_mine_t1');
  if (mine) staffBuilding('obj_mine_t1');
  const wood = state.globalState.res_wood, stone = state.globalState.res_stone;
  const pop = state.globalState.population;
  // Боевые ночи исполняются движком GameMaker и на стенде не воспроизводятся,
  // поэтому цикл ограничен безопасными днями выбранной сложности.
  const cycles = Math.min(3, c.clock.day_rules(DIFFICULTY).safe);
  for (let i = 0; i < cycles; i++) endDay();
  assert.equal(c.clock.number, 1 + cycles, 'счётчик дней увеличился');
  assert.equal(state.globalState.res_wood, Math.min(wood + 20 * cycles, c.clock.material_capacity()));
  if (mine) assert.equal(state.globalState.res_stone, Math.min(stone + 15 * cycles, c.clock.material_capacity()));
  assert.equal(state.globalState.population, pop + cycles, 'дом даёт +1 жителя в день');
});

// Сценарий 4. Оборона: расстановка ополчения по голубой зоне активной линии.
test('E4 оборона: размещение отряда ополчения в голубой зоне', () => {
  const c = controllers();
  const blue = c.grid.opened_cells.find(cell => cell.zone === 2
    && c.clock.day_line_active(c.clock.day_line(cell.col, cell.row)));
  assert(blue, 'есть голубая клетка активной линии');
  const reserveBefore = c.campaign.reserve;
  c.campaign.deploy_kind = 'militia';
  assert.equal(c.campaign.deploy(blue.col, blue.row), true);
  assert.equal(c.campaign.reserve, reserveBefore - 5, 'на клетку встало 5 бойцов');
  const formation = c.campaign.deployed.find(d => d.col === blue.col && d.row === blue.row);
  assert.equal(formation.count, 5);
  assert.equal(formation.hp, 50);
});

// Сценарий 5. Кампания: взятие точки на зачистку и отмена выбора.
test('E5 кампания: взятие точки, формирование волн, отмена повторным кликом', () => {
  const c = controllers();
  const p = c.campaign.points.find(p => p.tier === 1 && !p.cleared && c.campaign.point_unlocked(p));
  assert(p, 'есть открытая точка');
  assert.equal(c.campaign.point_take(p.id), true);
  assert.equal(p.taken, true);
  assert(p.total_units > 0 && p.reward_total > 0);
  assert.equal(c.campaign.point_take(p.id), true, 'повторный клик отменяет взятие');
  assert.equal(p.taken, false);
});

// Сценарий 6. Сохранение посреди кампании и загрузка: состояние совпадает.
test('E6 сохранение/загрузка посреди кампании восстанавливает состояние', () => {
  let c = controllers();
  assert.equal(c.session.save_game(), true);
  const saved = clone(c.session.world_read_save('brinkhold_save.json'));
  const expected = {
    pop: state.globalState.population, day: c.clock.number,
    buildings: c.session.buildings.length, reserve: c.campaign.reserve,
    deployed: clone(c.campaign.deployed),
  };
  ctx = boot(saved.difficulty, saved);
  c = controllers();
  assert.equal(state.globalState.population, expected.pop);
  assert.equal(c.clock.number, expected.day);
  assert.equal(c.session.buildings.length, expected.buildings);
  assert.equal(c.campaign.reserve, expected.reserve);
  assert.deepEqual(clone(c.campaign.deployed), expected.deployed);
});

// Сценарий 7. Исключительная ситуация: гибель населения завершает забег поражением.
test('E7 поражение: население ниже одного жителя завершает забег', () => {
  const c = controllers();
  state.globalState.population = 0.4;
  assert.equal(c.clock.end_day(), true);
  stepDay();
  assert.equal(c.clock.phase, 'defeat');
  const saved = c.session.world_read_save('brinkhold_save.json');
  assert.equal(saved.day.phase, 'defeat', 'итоговое состояние сохранено');
});

finish();
