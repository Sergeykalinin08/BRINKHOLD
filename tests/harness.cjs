'use strict';
// Общий стенд: исполняет JS-совместимое подмножество GML с подменёнными API GameMaker.
// Используется unit-, e2e- и perf-наборами. Не заменяет компиляцию и визуальную
// проверку в GameMaker: движковые события юнитов (obj_enemy, obj_defender, obj_person)
// подменяются минимальными заглушками.
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const assert = require('node:assert/strict');

const SCRIPTS = [
  'scripts/layout_config/layout_config.gml',
  'scripts/game_ui_layout/game_ui_layout.gml',
  'scripts/building_catalog/building_catalog.gml',
  'scripts/world_system/world_system.gml',
  'scripts/campaign_map/campaign_map.gml',
  'scripts/combat_system/combat_system.gml',
  'scripts/people_system/people_system.gml',
  'scripts/day_system/day_system.gml',
];
const CONTROLLERS = ['obj_grid_controller', 'obj_session_controller', 'obj_build_controller',
  'obj_campaign_controller', 'obj_day_controller'];

function createHarness(root) {
  const read = p => fs.readFileSync(path.join(root, p), 'utf8');
  const yy = p => JSON.parse(read(p).replace(/,\s*([}\]])/g, '$1'));
  const project = yy('BRINKHOLD.yyp');
  const assets = {};
  for (const {id} of project.resources) {
    assert(fs.existsSync(path.join(root, id.path)), id.path);
    assets[id.name] = yy(id.path);
  }
  const state = {
    files: new Map(), handles: new Map(), handle: 0,
    instances: [], controllers: {}, globalState: {},
    camera: {x: 0, y: 0, width: 1024, height: 768},
    // Мировые координаты курсора (mouse_x/mouse_y) и позиция в GUI.
    mouse: {x: 0, y: 0, guiX: 400, guiY: 300},
  };
  function run(ctx, file) {
    // GML var не зависит от блока; в этих исходниках нет локальных переменных вне блока.
    const source = read(file).replace(/\bvar\b/g, 'let').replace(/\bmod\b/g, '%');
    vm.runInContext(file.endsWith('Step_0.gml') ? '(function(){' + source.replace(/\bexit;/g, 'return;') + '})()' : source, ctx, {filename: file});
  }
  function context() {
    const globalState = state.globalState;
    const api = {
      global: globalState, noone: null, undefined, current_time: 0, view_camera: [0],
      c_white: 0xffffff, c_red: 0xff0000, c_lime: 0x00ff00,
      get mouse_x() { return state.mouse.x; }, get mouse_y() { return state.mouse.y; },
      floor: Math.floor, round: Math.round, abs: Math.abs, sin: Math.sin, max: Math.max, min: Math.min,
      delta_time: 50000, lerp: (a, b, t) => a + (b - a) * t,
      point_distance: (a, b, c, d) => Math.hypot(a - c, b - d),
      clamp: (v, a, b) => Math.min(b, Math.max(a, v)),
      string: String, is_real: v => typeof v === 'number' && Number.isFinite(v),
      is_string: v => typeof v === 'string',
      is_struct: v => v !== null && typeof v === 'object' && !Array.isArray(v),
      is_array: Array.isArray, is_undefined: v => v === undefined,
      is_bool: v => typeof v === 'boolean', ceil: Math.ceil,
      array_sort: (a, f) => (f === true || f === undefined) ? a.sort((x, y) => x - y)
        : (f === false ? a.sort((x, y) => y - x) : a.sort(f)),
      array_map: (a, f) => a.map(f), array_delete: (a, i, n) => a.splice(i, n),
      array_length: a => a.length, array_push: (a, v) => a.push(v),
      array_create: (n, v = 0) => Array.from({length: n}, () => v),
      variable_struct_exists: (o, k) => Object.hasOwn(o, k),
      variable_struct_get: (o, k) => o[k], variable_struct_set: (o, k, v) => o[k] = v,
      variable_global_exists: k => Object.hasOwn(globalState, k),
      variable_global_get: k => globalState[k], variable_global_set: (k, v) => globalState[k] = v,
      variable_instance_exists: (o, k) => Object.hasOwn(o, k),
      randomise: () => {}, irandom: n => Math.min(1, n), irandom_range: (a, b) => a, random: () => 0.5,
      keyboard_check: () => false, keyboard_check_pressed: () => false,
      vk_escape: 27, vk_f5: 116, vk_f9: 120, vk_control: 17,
      layer_force_draw_depth: (enabled, z) => Object.assign(globalState, {test_depth_forced: enabled, test_draw_z: z}),
      instance_find: name => state.controllers[name] || null,
      instance_exists: obj => !!obj && !obj.destroyed,
      instance_destroy: obj => { obj.destroyed = true; },
      instance_number: obj => state.instances.filter(i => !i.destroyed && i.object_index === obj).length,
      instance_create_depth: (x, y, depth, obj) => {
        const value = {x, y, depth, object_index: obj, sprite_index: assets[obj].spriteId?.name};
        // Движковые события юнитов на стенде не исполняются: минимальные заглушки методов.
        if (obj === 'obj_enemy') value.enemy_setup = function (f, t) { this.faction = f; this.tier = t; };
        if (obj === 'obj_defender') {
          value.unit_setup = function (k) { this.kind = k; };
          value.unit_goto_line = function (l) { this.line = l; };
        }
        if (obj === 'obj_person') { value.workplace = null; value.state = 'idle'; }
        state.instances.push(value);
        return value;
      },
      object_get_name: name => name, asset_get_index: name => name,
      sprite_get_width: s => assets[s].width, sprite_get_height: s => assets[s].height,
      sprite_get_xoffset: s => assets[s].sequence.xorigin, sprite_get_yoffset: s => assets[s].sequence.yorigin,
      sprite_get_bbox_left: s => assets[s].bbox_left, sprite_get_bbox_right: s => assets[s].bbox_right,
      sprite_get_bbox_bottom: s => assets[s].bbox_bottom,
      display_get_gui_width: () => 1024, display_get_gui_height: () => 768,
      device_mouse_x_to_gui: () => state.mouse.guiX, device_mouse_y_to_gui: () => state.mouse.guiY,
      camera_get_view_x: () => state.camera.x, camera_get_view_y: () => state.camera.y,
      camera_get_view_width: () => state.camera.width, camera_get_view_height: () => state.camera.height,
      camera_set_view_pos: (_, x, y) => Object.assign(state.camera, {x, y}),
      camera_set_view_size: (_, width, height) => Object.assign(state.camera, {width, height}),
      json_parse: JSON.parse, json_stringify: JSON.stringify,
      file_exists: p => state.files.has(p), file_delete: p => state.files.delete(p),
      file_copy: (a, b) => state.files.set(b, state.files.get(a)),
      file_rename: (a, b) => { state.files.set(b, state.files.get(a)); state.files.delete(a); },
      file_text_open_write: p => { state.files.set(p, ''); state.handles.set(++state.handle, p); return state.handle; },
      file_text_open_read: p => { state.handles.set(++state.handle, p); return state.handle; },
      file_text_write_string: (h, s) => state.files.set(state.handles.get(h), s),
      file_text_read_string: h => state.files.get(state.handles.get(h)),
      file_text_close: h => state.handles.delete(h),
      room_goto: () => {},
    };
    for (const name of Object.keys(assets)) api[name] = name;
    const ctx = vm.createContext(api);
    for (const script of SCRIPTS) run(ctx, script);
    return ctx;
  }
  // Имитация входа в игровую комнату: контроллеры создаются в порядке комнаты.
  function boot(difficulty, saved) {
    state.controllers = {};
    state.instances = [];
    state.globalState = {difficulty, pending_world: saved, train_mode: 'auto', train_cycle: 0};
    state.camera = {x: 0, y: 0, width: 1024, height: 768};
    for (const name of CONTROLLERS) state.controllers[name] = context();
    for (const name of CONTROLLERS) run(state.controllers[name], `objects/${name}/Create_0.gml`);
    assert.equal(state.globalState.test_depth_forced, true, 'large logical depths need a visible render Z');
    run(state.controllers.obj_session_controller, 'objects/obj_session_controller/Step_0.gml');
    return state.controllers;
  }
  // Перевод мировых координат клетки в курсор (для сценариев через контроллер строительства).
  function pointMouseAtCell(col, row) {
    const g = state.globalState;
    state.mouse.x = g.start_x + (col - row) * g.tile_width / 2;
    state.mouse.y = g.start_y + (col + row) * g.tile_height / 2;
  }
  return {root, read, yy, project, assets, state, run, context, boot, pointMouseAtCell};
}

// Мини-раннер: один тест — одно проверяемое поведение, понятный отчёт.
function makeRunner(suiteName) {
  const failures = [];
  let passed = 0;
  function test(name, fn) {
    try {
      fn();
      passed++;
      console.log('  ok   ' + name);
    } catch (error) {
      failures.push({name, error});
      console.log('  FAIL ' + name + '\n       ' + String(error.message).split('\n').join('\n       '));
    }
  }
  function finish() {
    console.log(`\n${suiteName}: пройдено ${passed}, провалено ${failures.length}`);
    if (failures.length > 0) process.exitCode = 1;
  }
  return {test, finish};
}

module.exports = {createHarness, makeRunner};
