'use strict';
// Unit-тесты бизнес-логики BRINKHOLD: экономика, день/ночь, обучение войск,
// размещение отрядов, взятие точек, сохранение/загрузка и валидация данных.
// Запуск: node tests/world_system.test.cjs
const path = require('node:path');
const assert = require('node:assert/strict');
const {createHarness, makeRunner} = require('./harness.cjs');

const harness = createHarness(path.resolve(__dirname, '..'));
const {assets, project, state, run, boot} = harness;
const {test, finish} = makeRunner('Unit-тесты');

const clone = x => JSON.parse(JSON.stringify(x));

// --- Целостность проекта и комнаты ---

test('все ресурсы проекта существуют на диске', () => {
  for (const {id} of project.resources) assert(fs_exists(id.path), id.path);
  function fs_exists(p) { return !!assets[JSON.parse(harness.read(p).replace(/,\s*([}\]])/g, '$1')).name]; }
});

test('у каждого события объекта есть файл кода', () => {
  const fs = require('node:fs');
  for (const asset of Object.values(assets)) {
    if (asset.resourceType !== 'GMObject') continue;
    for (const event of asset.eventList) {
      const prefix = {0: 'Create', 3: 'Step', 6: 'Mouse', 8: 'Draw', 12: 'CleanUp'}[event.eventType];
      assert(prefix, `Unknown event type ${event.eventType}`);
      assert(fs.existsSync(path.join(harness.root, `objects/${asset.name}/${prefix}_${event.eventNum}.gml`)));
    }
  }
});

test('комната game: ровно один obj_session_controller и корректный порядок контроллеров', () => {
  const room = assets.game;
  const roomInstances = room.layers.flatMap(l => l.instances || []);
  assert.equal(roomInstances.filter(i => i.objectId.name === 'obj_session_controller').length, 1);
  for (const item of room.instanceCreationOrder) assert(roomInstances.some(i => i.name === item.name));
  assert.deepEqual(room.instanceCreationOrder.map(i => roomInstances.find(j => j.name === i.name).objectId.name),
    ['obj_grid_controller', 'obj_session_controller', 'obj_build_controller', 'obj_campaign_controller',
      'obj_day_controller', 'obj_UIgame', 'obj_people_controller']);
});

// --- Справочники и правила (чистые функции) ---

function freshBoot(difficulty = 3, saved) {
  const controllers = boot(difficulty, saved);
  return {
    grid: controllers.obj_grid_controller,
    session: controllers.obj_session_controller,
    builder: controllers.obj_build_controller,
    campaign: controllers.obj_campaign_controller,
    clock: controllers.obj_day_controller,
  };
}

test('каталог зданий: цены и порядок слотов соответствуют дизайн-документу', () => {
  const {clock} = freshBoot();
  assert.deepEqual(clone(clock.building_catalog().map(r => r[2])), [10, 20, 40, 15, 40, 15, 30, 20, 100, 50, 60, 80]);
});

test('каталог зданий: у каждой записи есть кнопка-спрайт, основание и размер', () => {
  const {clock} = freshBoot();
  for (const row of clock.building_catalog()) {
    assert.equal(row[3], 0);
    assert(assets[row[5]], 'missing building button ' + row[5]);
    assert(row[4] >= 1, 'size');
  }
});

test('day_rules: параметры сложности 1..5 и границы clamp', () => {
  const {clock} = freshBoot();
  assert.deepEqual(clone(clock.day_rules(1)), {safe: 5, base: 20, growth: 10, t2: 5, t3: 12});
  assert.deepEqual(clone(clock.day_rules(5)), {safe: 1, base: 60, growth: 30, t2: 5, t3: 12});
  assert.equal(clock.day_rules(0).safe, 5, 'сложность ниже 1 прижимается к 1');
  assert.equal(clock.day_rules(6).safe, 1, 'сложность выше 5 прижимается к 5');
});

test('day_side_count: число сторон атаки по сложности с границами', () => {
  const {clock} = freshBoot();
  assert.deepEqual([1, 2, 3, 4, 5].map(d => clock.day_side_count(d)), [2, 2, 3, 3, 4]);
  assert.equal(clock.day_side_count(0), 2);
  assert.equal(clock.day_side_count(9), 4);
});

test('day_line/day_neighbours: четыре линии и их соседние локации', () => {
  const {clock} = freshBoot();
  const mid = clock.map_layout_config().lane_mid_sum;
  assert.equal(clock.day_line(1, 0), 0, 'верхняя правая');
  assert.equal(clock.day_line(mid + 2, 0), 1, 'нижняя правая');
  assert.equal(clock.day_line(0, mid + 2), 2, 'нижняя левая');
  assert.equal(clock.day_line(0, 1), 3, 'верхняя левая');
  assert.deepEqual(clone(clock.day_neighbours(0)), [0, 3]);
  assert.deepEqual(clone(clock.day_neighbours(2)), [1, 2]);
});

test('таблицы врагов: стоимость, здоровье и атака по тирам', () => {
  const {clock} = freshBoot();
  assert.deepEqual([1, 2, 3].map(clock.day_enemy_cost), [10, 30, 80]);
  assert.deepEqual([1, 2, 3].map(clock.day_enemy_health), [4, 14, 40]);
  assert.deepEqual([1, 2, 3].map(clock.day_enemy_attack), [1, 3, 8]);
});

test('people_civilians/people_military: 70/30 с округлением вниз, без отрицательных значений', () => {
  const {clock} = freshBoot();
  state.globalState.population = 10;
  assert.equal(clock.people_civilians(), 7);
  assert.equal(clock.people_military(), 3);
  state.globalState.population = 3.9;
  assert.equal(clock.people_civilians(), 2);
  assert.equal(clock.people_military(), 1);
  state.globalState.population = -5;
  assert.equal(clock.people_civilians(), 0);
  assert.equal(clock.people_military(), 0);
});

// --- Новая игра и экономика ---

function addBuilding(ctx, name, c, r) {
  const b = ctx.clock.instance_create_depth(0, 0, 0, name);
  const size = ctx.clock.building_catalog().find(x => x[0] === name)[4];
  assert(ctx.grid.can_place(c, r, size), `cannot place ${name} at ${c},${r}`);
  ctx.clock.world_position_building(b, c, r, size);
  ctx.grid.occupy(c, r, size, b);
  ctx.session.buildings.push(b);
  return b;
}
function staff(ctx, b) {
  const w = ctx.clock.instance_create_depth(b.x, b.y, 0, 'obj_person');
  w.workplace = b;
  b.worker = w;
  return w;
}
function nextDay(ctx) {
  assert.equal(ctx.clock.end_day(), true, 'end_day');
  run(ctx.clock, 'objects/obj_day_controller/Step_0.gml');
  assert.equal(ctx.clock.phase, 'day', 'ночь без волн завершается новым днём');
}

test('новая игра: стартовые ресурсы и население зависят от сложности', () => {
  const ctx = freshBoot(3);
  assert.equal(state.globalState.population, 3);
  assert.equal(state.globalState.res_wood, 50, 'дерево: 80 - 10 * сложность');
  assert.equal(state.globalState.res_stone, 25, 'камень: 40 - 5 * сложность');
  assert.equal(ctx.session.buildings.length, 1, 'на старте только ратуша');
});

test('вместимость склада: 100 базовых + 100 за каждый склад', () => {
  const ctx = freshBoot();
  assert.equal(ctx.clock.material_capacity(), 100);
  addBuilding(ctx, 'obj_storage_t1', 2, 2);
  assert.equal(ctx.clock.material_capacity(), 200);
  addBuilding(ctx, 'obj_storage_t1', 4, 2);
  assert.equal(ctx.clock.material_capacity(), 300);
});

test('credit_material: начисление обрезается вместимостью, излишек теряется', () => {
  const ctx = freshBoot();
  addBuilding(ctx, 'obj_storage_t1', 2, 2);
  state.globalState.res_wood = 199;
  assert.equal(ctx.clock.credit_material('res_wood', 10), 1, 'принято только до предела');
  assert.equal(state.globalState.res_wood, 200);
  assert.equal(ctx.clock.credit_material('res_wood', 10), 0, 'полный склад ничего не принимает');
});

test('дом: +1 житель за день, прирост только с наступлением нового дня', () => {
  const ctx = freshBoot();
  addBuilding(ctx, 'obj_home_t1', 0, 0);
  assert.equal(state.globalState.population, 3, 'до конца дня прироста нет');
  nextDay(ctx);
  assert.equal(state.globalState.population, 4);
});

test('кузница с работником: 4 руды -> 2 слитка; без работника не работает', () => {
  const ctx = freshBoot();
  const forge = addBuilding(ctx, 'obj_forge_t1', 4, 4);
  state.globalState.res_iron_ore = 8;
  nextDay(ctx);
  assert.equal(state.globalState.res_iron_ore, 8, 'без работника переплавки нет');
  staff(ctx, forge);
  nextDay(ctx);
  assert.equal(state.globalState.res_iron_ore, 4);
  assert.equal(state.globalState.res_iron, 2);
});

test('кузница: полный склад слитков не сжигает руду', () => {
  const ctx = freshBoot();
  staff(ctx, addBuilding(ctx, 'obj_forge_t1', 4, 4));
  state.globalState.res_iron_ore = 4;
  state.globalState.res_iron = 100;
  nextDay(ctx);
  assert.equal(state.globalState.res_iron_ore, 4, 'вход не расходуется без места для выхода');
});

test('пекарня: 5 муки + 2 воды -> 3 хлеба за день', () => {
  const ctx = freshBoot();
  staff(ctx, addBuilding(ctx, 'obj_bakery_t1', 6, 6));
  state.globalState.res_flour = 5;
  state.globalState.res_water = 2;
  nextDay(ctx);
  assert.equal(state.globalState.res_flour, 0);
  assert.equal(state.globalState.res_water, 0);
  assert.equal(state.globalState.res_bread, 3);
});

test('лесопилка и шахта приносят ресурсы только с работником', () => {
  const ctx = freshBoot();
  const lumber = addBuilding(ctx, 'obj_lumber_t1', 8, 0);
  const mine = addBuilding(ctx, 'obj_mine_t1', 10, 0);
  const wood = state.globalState.res_wood, stone = state.globalState.res_stone;
  nextDay(ctx);
  assert.equal(state.globalState.res_wood, wood);
  assert.equal(state.globalState.res_stone, stone);
  staff(ctx, lumber);
  staff(ctx, mine);
  nextDay(ctx);
  assert.equal(state.globalState.res_wood, wood + 20);
  assert.equal(state.globalState.res_stone, stone + 15);
});

test('особняк: +2 золота в день и накопление 0.2-0.4 ополченца', () => {
  const ctx = freshBoot();
  const mansion = addBuilding(ctx, 'obj_mansion_t1', 8, 2);
  const gold = state.globalState.res_gold;
  nextDay(ctx);
  assert.equal(state.globalState.res_gold, gold + 2);
  assert(mansion.train_acc >= 0.2 && mansion.train_acc <= 0.4, 'дневное накопление в пределах нормы');
});

test('казармы: обучение 1-2 воинов в день тратит военнообязанных', () => {
  const ctx = freshBoot(1);
  staff(ctx, addBuilding(ctx, 'obj_barracks_t1', 3, 6));
  state.globalState.population = 10;
  const defendersBefore = state.instances.filter(i => i.object_index === 'obj_defender' && !i.destroyed).length;
  nextDay(ctx);
  const defenders = state.instances.filter(i => i.object_index === 'obj_defender' && !i.destroyed);
  assert(defenders.length >= defendersBefore + 1 && defenders.length <= defendersBefore + 2, 'обучено 1-2 бойца');
  assert.equal(state.globalState.population, 10 - (defenders.length - defendersBefore));
});

test('обучение останавливается, когда военнообязанных не осталось', () => {
  const ctx = freshBoot(1);
  staff(ctx, addBuilding(ctx, 'obj_barracks_t1', 3, 6));
  state.globalState.population = 1;
  nextDay(ctx);
  assert.equal(state.globalState.population, 1, 'последний житель остаётся в городе');
});

test('лучница: тренировка лучника тратит жителя и хлеб', () => {
  const ctx = freshBoot(1);
  staff(ctx, addBuilding(ctx, 'obj_tower_t1', 6, 3));
  state.globalState.population = 10;
  state.globalState.res_bread = 0;
  nextDay(ctx);
  nextDay(ctx);
  assert.equal(state.globalState.population, 10, 'без хлеба лучник не обучается');
  state.globalState.res_bread = 5;
  nextDay(ctx);
  nextDay(ctx);
  const archers = state.instances.filter(i => i.object_index === 'obj_defender' && i.kind === 'archer' && !i.destroyed);
  assert(archers.length >= 1, 'лучник обучен при наличии хлеба');
  assert(state.globalState.res_bread < 5);
});

// --- Размещение отрядов и взятие точек ---

test('deploy: только днём, только голубая зона, только целый боец', () => {
  const ctx = freshBoot(3);
  const blue = ctx.grid.opened_cells.find(c => c.zone === 2 && ctx.clock.day_line_active(ctx.clock.day_line(c.col, c.row)));
  assert.equal(ctx.campaign.deploy(blue.col, blue.row), true);
  const grey = ctx.grid.opened_cells.find(c => c.zone === 3);
  assert.equal(ctx.campaign.deploy(grey.col, grey.row), false, 'серая зона запрещена');
  ctx.campaign.archers = 0.75;
  ctx.campaign.deploy_kind = 'archer';
  assert.equal(ctx.campaign.deploy(blue.col, blue.row), false, 'дробный остаток не размещается');
  assert.equal(ctx.campaign.archers, 0.75);
});

test('deploy: militia и archer образуют отдельные формации на одной клетке', () => {
  const ctx = freshBoot(3);
  const blue = ctx.grid.opened_cells.find(c => c.zone === 2 && ctx.clock.day_line_active(ctx.clock.day_line(c.col, c.row)));
  ctx.campaign.deploy_kind = 'militia';
  assert.equal(ctx.campaign.deploy(blue.col, blue.row), true);
  ctx.campaign.archers = 3.75;
  ctx.campaign.deploy_kind = 'archer';
  assert.equal(ctx.campaign.deploy(blue.col, blue.row), true);
  const formations = ctx.campaign.deployed.filter(d => d.col === blue.col && d.row === blue.row);
  assert.equal(formations.length, 2, 'два типа — две формации');
  const archer = formations.find(d => d.kind === 'archer');
  assert.equal(archer.count, 3);
  assert.equal(archer.hp, 21, '3 лучника по 7 hp');
  assert.equal(ctx.campaign.archers, 0.75);
});

test('deploy: ночью размещение запрещено', () => {
  const ctx = freshBoot(3);
  const blue = ctx.grid.opened_cells.find(c => c.zone === 2 && ctx.clock.day_line_active(ctx.clock.day_line(c.col, c.row)));
  assert.equal(ctx.clock.end_day(), true);
  assert.equal(ctx.campaign.deploy(blue.col, blue.row), false);
});

test('point_take: взятие, повторный клик отменяет, ночью запрещено', () => {
  const ctx = freshBoot(3);
  const p = ctx.campaign.points.find(p => p.tier === 1 && !p.cleared && ctx.campaign.point_unlocked(p));
  assert(p, 'на карте есть открытая точка первого уровня');
  assert.equal(ctx.campaign.point_take(p.id), true);
  assert.equal(p.taken, true);
  assert(p.group.length > 0, 'у взятой точки есть состав врагов');
  assert.equal(ctx.campaign.point_take(p.id), true, 'повторный клик — отмена');
  assert.equal(p.taken, false);
  assert.equal(ctx.clock.end_day(), true);
  assert.equal(ctx.campaign.point_take(p.id), false, 'ночью точки не берутся');
});

test('point_take: не больше двух точек одной локации за день', () => {
  const ctx = freshBoot(3);
  const open = ctx.campaign.points.filter(p => p.tier === 1 && !p.cleared && ctx.campaign.point_unlocked(p));
  const byCorner = {};
  for (const p of open) (byCorner[p.corner] = byCorner[p.corner] || []).push(p);
  const list = Object.values(byCorner).find(l => l.length >= 3);
  assert(list, 'есть локация минимум с тремя открытыми точками');
  assert.equal(ctx.campaign.point_take(list[0].id), true);
  assert.equal(ctx.campaign.point_take(list[1].id), true);
  assert.equal(ctx.campaign.point_take(list[2].id), false, 'третья точка той же локации отклоняется');
});

test('point_take: точка второго уровня закрыта до зачистки четырёх точек первого', () => {
  const ctx = freshBoot(3);
  const p2 = ctx.campaign.points.find(p => p.tier === 2 && p.kind !== 9);
  assert(p2, 'на карте есть точка второго уровня');
  assert.equal(ctx.campaign.point_unlocked(p2), false);
  assert.equal(ctx.campaign.point_take(p2.id), false);
});

// --- Сохранение и загрузка ---

test('сохранение/загрузка: экономика, день и кампания восстанавливаются', () => {
  let ctx = freshBoot(3);
  addBuilding(ctx, 'obj_home_t1', 0, 0);
  nextDay(ctx);
  const pop = state.globalState.population;
  const dayNumber = ctx.clock.number;
  assert.equal(ctx.session.save_game(), true);
  const saved = clone(ctx.session.world_read_save('brinkhold_save.json'));
  assert(saved, 'файл сохранения проходит валидацию');
  ctx = freshBoot(3, saved);
  assert.equal(state.globalState.population, pop);
  assert.equal(ctx.clock.number, dayNumber);
  assert.equal(ctx.session.buildings.length, 2, 'ратуша и дом восстановлены');
  assert.equal(ctx.campaign.reserve, saved.campaign.reserve);
});

test('сохранение: дробные население и лучники переживают цикл save/load', () => {
  let ctx = freshBoot(3);
  state.globalState.population = 3.4;
  ctx.campaign.archers = 2.5;
  assert.equal(ctx.session.save_game(), true);
  const saved = clone(ctx.session.world_read_save('brinkhold_save.json'));
  ctx = freshBoot(3, saved);
  assert.equal(state.globalState.population, 3.4);
  assert.equal(ctx.campaign.archers, 2.5);
});

// --- Валидация сохранений (некорректные входные данные) ---

function corruptedSave(mutate) {
  const ctx = freshBoot(3);
  assert.equal(ctx.session.save_game(), true);
  const data = clone(ctx.session.world_read_save('brinkhold_save.json'));
  mutate(data);
  state.files.set('tampered.json', JSON.stringify(data));
  return ctx.session.world_read_save('tampered.json');
}

test('world_read_save: битый JSON отклоняется', () => {
  const ctx = freshBoot(3);
  state.files.set('broken.json', '{not a json');
  assert.equal(ctx.session.world_read_save('broken.json'), undefined);
});

test('world_read_save: неизвестная версия формата отклоняется', () => {
  assert.equal(corruptedSave(d => { d.version = 99; }), undefined);
});

test('world_read_save: отрицательные ресурсы отклоняются', () => {
  assert.equal(corruptedSave(d => { d.resources.res_wood = -1; }), undefined);
});

test('world_read_save: население вне диапазона отклоняется', () => {
  assert.equal(corruptedSave(d => { d.population = -5; }), undefined);
  assert.equal(corruptedSave(d => { d.population = '10'; }), undefined, 'строка вместо числа');
});

test('world_read_save: две ратуши в сохранении отклоняются', () => {
  assert.equal(corruptedSave(d => { d.buildings.push(clone(d.buildings[0])); }), undefined);
});

test('world_read_save: некорректная фаза дня отклоняется', () => {
  assert.equal(corruptedSave(d => { d.day.phase = 'evening'; }), undefined);
});

test('world_read_save: вырожденная камера отклоняется', () => {
  assert.equal(corruptedSave(d => { d.camera.width = 10; }), undefined);
});

finish();
