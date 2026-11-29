// Logic harness: evaluates the JS-compatible GML subset with mocked GameMaker APIs.
// Does not replace compilation or visual testing in GameMaker.
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const assert = require('node:assert/strict');
const root = path.resolve(__dirname, '..');
const read = p => fs.readFileSync(path.join(root, p), 'utf8');
const yy = p => JSON.parse(read(p).replace(/,\s*([}\]])/g, '$1'));
const project = yy('BRINKHOLD.yyp');
const assets = {};
for (const {id} of project.resources) {
  assert(fs.existsSync(path.join(root, id.path)), id.path);
  assets[id.name] = yy(id.path);
}
for (const asset of Object.values(assets)) {
  if (asset.resourceType === 'GMObject') {
    for (const event of asset.eventList) {
      const prefix = {0:'Create',3:'Step',6:'Mouse',8:'Draw',12:'CleanUp'}[event.eventType];
      assert(prefix, `Unknown event type ${event.eventType}`);
      assert(fs.existsSync(path.join(root, `objects/${asset.name}/${prefix}_${event.eventNum}.gml`)));
    }
  }
}
const room = assets.game;
const roomInstances = room.layers.flatMap(l => l.instances || []);
assert.equal(roomInstances.filter(i => i.objectId.name === 'obj_session_controller').length, 1);
for (const item of room.instanceCreationOrder) assert(roomInstances.some(i => i.name === item.name));
assert.deepEqual(room.instanceCreationOrder.map(i => roomInstances.find(j => j.name === i.name).objectId.name),
  ['obj_grid_controller', 'obj_session_controller', 'obj_build_controller', 'obj_campaign_controller', 'obj_day_controller', 'obj_UIgame', 'obj_people_controller']);
const files = new Map();
const handles = new Map();
let handle = 0;
let instances = [];
let controllers = {};
let globalState = {};
let camera = {};
const clone = x => JSON.parse(JSON.stringify(x));
function run(ctx, file) {
  // GML var is block-independent; these sources use no out-of-block locals.
  const source = read(file).replace(/\bvar\b/g, 'let').replace(/\bmod\b/g, '%');
  vm.runInContext(file.endsWith('Step_0.gml') ? '(function(){'+source.replace(/\bexit;/g,'return;')+'})()' : source, ctx, {filename: file});
}
function context() {
  const api = {
    global: globalState, noone: null, undefined, current_time: 0, view_camera: [0],
    c_white: 0xffffff, c_red: 0xff0000, c_lime: 0x00ff00,
    mouse_x: 0, mouse_y: 0,
    floor: Math.floor, round: Math.round, abs: Math.abs, sin: Math.sin, max: Math.max, min: Math.min, delta_time: 50000, lerp: (a,b,t)=>a+(b-a)*t, point_distance: (a,b,c,d)=>Math.hypot(a-c,b-d),
    clamp: (v,a,b) => Math.min(b,Math.max(a,v)),
    string: String, is_real: v => typeof v === 'number' && Number.isFinite(v),
    is_string: v => typeof v === 'string', is_struct: v => v !== null && typeof v === 'object' && !Array.isArray(v),
    is_array: Array.isArray, is_undefined: v => v === undefined,
    is_bool: v=>typeof v==='boolean', ceil:Math.ceil, array_sort:(a,f)=>a.sort(f), array_map:(a,f)=>a.map(f), array_delete:(a,i,n)=>a.splice(i,n), array_length: a => a.length, array_push: (a,v) => a.push(v),
    variable_struct_exists: (o,k) => Object.hasOwn(o,k), variable_struct_get: (o,k) => o[k], variable_struct_set: (o,k,v) => o[k]=v,
    variable_global_exists: k => Object.hasOwn(globalState,k), variable_global_get: k => globalState[k], variable_global_set: (k,v) => globalState[k]=v,
    variable_instance_exists: (o,k) => Object.hasOwn(o,k),
    randomise: () => {}, irandom: n => Math.min(1,n),
    layer_force_draw_depth: (enabled,z) => Object.assign(globalState,{test_depth_forced:enabled,test_draw_z:z}),
    keyboard_check_pressed: () => false, vk_escape: 27, vk_f5: 116, vk_f9: 120,
    instance_find: name => controllers[name] || null,
    instance_exists: obj => !!obj && !obj.destroyed,
    instance_destroy: obj => {obj.destroyed = true;},
    instance_create_depth: (x,y,depth,obj) => {
      const value = {x,y,depth,object_index:obj,sprite_index:assets[obj].spriteId?.name};
      instances.push(value); return value;
    },
    object_get_name: name => name, asset_get_index: name => name,
    sprite_get_width: s => assets[s].width, sprite_get_height: s => assets[s].height,
    sprite_get_xoffset: s => assets[s].sequence.xorigin, sprite_get_yoffset: s => assets[s].sequence.yorigin,
    sprite_get_bbox_left: s => assets[s].bbox_left, sprite_get_bbox_right: s => assets[s].bbox_right,
    sprite_get_bbox_bottom: s => assets[s].bbox_bottom, display_get_gui_width: () => 1024, display_get_gui_height: () => 768,
    device_mouse_x_to_gui: () => 400, device_mouse_y_to_gui: () => 300,
    camera_get_view_x: () => camera.x, camera_get_view_y: () => camera.y,
    camera_get_view_width: () => camera.width, camera_get_view_height: () => camera.height,
    camera_set_view_pos: (_,x,y) => Object.assign(camera,{x,y}), camera_set_view_size: (_,width,height) => Object.assign(camera,{width,height}),
    json_parse: JSON.parse, json_stringify: JSON.stringify,
    file_exists: p => files.has(p), file_delete: p => files.delete(p),
    file_copy: (a,b) => files.set(b,files.get(a)), file_rename: (a,b) => {files.set(b,files.get(a));files.delete(a);},
    file_text_open_write: p => {files.set(p,''); handles.set(++handle,p);return handle;},
    file_text_open_read: p => {handles.set(++handle,p);return handle;},
    file_text_write_string: (h,s) => files.set(handles.get(h),s), file_text_read_string: h => files.get(handles.get(h)),
    file_text_close: h => handles.delete(h), room_goto: () => {},
  };
  for (const name of Object.keys(assets)) api[name] = name;
  const ctx = vm.createContext(api);
  run(ctx,'scripts/building_catalog/building_catalog.gml');
  run(ctx,'scripts/world_system/world_system.gml');
  run(ctx,'scripts/campaign_map/campaign_map.gml');
  run(ctx,'scripts/day_system/day_system.gml');
  return ctx;
}
function boot(difficulty, saved) {
  controllers = {}; instances = []; globalState = {difficulty,pending_world:saved};
  camera = {x:0,y:0,width:1024,height:768};
  const order = ['obj_grid_controller','obj_session_controller','obj_build_controller','obj_campaign_controller','obj_day_controller'];
  // GameMaker allocates room instances BEFORE running their Create events.
  for (const name of order) controllers[name] = context();
  for (const name of order) run(controllers[name],`objects/${name}/Create_0.gml`);
  assert.equal(globalState.test_depth_forced,true,'large logical depths need a visible render Z');
  run(controllers.obj_session_controller,'objects/obj_session_controller/Step_0.gml');
  return [controllers.obj_grid_controller,controllers.obj_session_controller,controllers.obj_build_controller];
}
let [grid,session,builder]=boot(3);
let campaign=controllers.obj_campaign_controller,clock=controllers.obj_day_controller;
const step=()=>run(clock,'objects/obj_day_controller/Step_0.gml');
const catalog=clock.building_catalog();
assert.deepEqual(clone(catalog.map(r=>r[2])),[10,20,50,60,40,15,30,15,80,100]);
for(const row of catalog){assert.equal(row[3],0);assert(assets[row[5]],'missing building button '+row[5]);}
assert.equal(clock.material_capacity(),100);
assert.equal(globalState.population,3);
assert.equal(globalState.res_wood,50,'town hall has no free income');
function addBuilding(name,c,r){const b=clock.instance_create_depth(0,0,0,name);const size=clock.building_catalog().find(x=>x[0]===name)[4];assert(grid.can_place(c,r,size));clock.world_position_building(b,c,r,size);grid.occupy(c,r,size,b);session.buildings.push(b);return b;}
addBuilding('obj_home_t1',0,0);
const before=globalState.population;
clock.end_day();step();assert.equal(globalState.population,before+0.4,'house production only after night');
assert.equal(globalState.res_wood,50);
addBuilding('obj_storage_t1',2,2);assert.equal(clock.material_capacity(),200);
globalState.res_wood=199;assert.equal(clock.credit_material('res_wood',10),1);assert.equal(globalState.res_wood,200);
addBuilding('obj_forge_t1',4,4);addBuilding('obj_bakery_t1',6,6);addBuilding('obj_mansion_t1',8,2);
addBuilding('obj_market_t1',10,2);addBuilding('obj_tradeTent_t1',12,2);addBuilding('obj_university_t1',14,2);
globalState.res_iron_ore=4;globalState.res_flour=5;globalState.res_water=2;
const gold=globalState.res_gold,special=campaign.special;
clock.end_day();step();
assert.equal(globalState.res_iron_ore,0);assert.equal(globalState.res_iron,2);
assert.equal(globalState.res_flour,0);assert.equal(globalState.res_water,0);assert.equal(globalState.res_bread,3);
assert.equal(globalState.res_gold,gold+2,'only mansion pays gold');assert.equal(campaign.special,special,'university is model only');
addBuilding('obj_barracks_t1',3,6);addBuilding('obj_tower_t1',6,3);
const militia=campaign.reserve;
globalState.population=10;clock.end_day();step();
assert.equal(globalState.population,8.4);
assert(campaign.reserve>=militia+1&&campaign.reserve<=militia+2);
assert(campaign.archers>=0.5&&campaign.archers<=0.8);
assert.equal(globalState.res_bread,2);
assert.equal(clock.tower_attack(0),0,'archery building has no old tower damage');
clock.phase='day';campaign.waves=[]; // test production independent of later combat
const bowmen=campaign.archers;
globalState.population=1;const reserve=campaign.reserve;
clock.daily_production();assert.equal(campaign.reserve,reserve,'last inhabitant remains in city');
assert.equal(campaign.archers,bowmen);
assert.equal(globalState.population,1.4);
globalState.res_iron_ore=4;globalState.res_iron=200;
clock.daily_production();assert.equal(globalState.res_iron_ore,4,'full storage does not burn input');
assert.equal(session.save_game(),true);
let saved=clone(session.world_read_save('brinkhold_save.json'));
[grid,session,builder]=boot(3,saved);campaign=controllers.obj_campaign_controller;clock=controllers.obj_day_controller;
assert.equal(campaign.archers,saved.campaign.archers);assert.equal(globalState.population,saved.population);
assert.equal(session.save_game(),true,'fractional population and archers survive save');
campaign.archers=3.75;campaign.deploy_kind='archer';
const blue=grid.opened_cells.find(c=>c.zone===2);
assert.equal(campaign.deploy(blue.col,blue.row),true);
assert.equal(campaign.archers,0.75);
const archer=campaign.deployed[campaign.deployed.length-1];
assert.equal(archer.kind,'archer');assert.equal(archer.count,3);assert.equal(archer.hp,21);
campaign.deploy_kind='militia';assert.equal(campaign.deploy(blue.col,blue.row),true);
assert.equal(campaign.deployed.filter(d=>d.col===blue.col&&d.row===blue.row).length,2,'unit types have separate formations');
assert.equal(session.save_game(),true,'mixed formations on same cell are valid');
// Fractions cannot be deployed twice, and a reload preserves both types.
saved=clone(session.world_read_save('brinkhold_save.json'));
[grid,session,builder]=boot(3,saved);campaign=controllers.obj_campaign_controller;clock=controllers.obj_day_controller;
campaign.deploy_kind='archer';assert.equal(campaign.deploy(blue.col,blue.row),false);
assert.equal(campaign.archers,0.75);
const defenderIndex=campaign.deployed.findIndex(d=>d.kind==='archer');
const defender=campaign.deployed[defenderIndex];
const line=clock.day_line(defender.col,defender.row);const route=clock.line_route(line);
clock.phase='night';clock.plan=[];
campaign.waves=[{corner:line,col:route.col,row:route.row,to_col:defender.col,to_row:defender.row,time:12,travel:12,strength:30,active:true,
 target_index:defenderIndex,fight:0,units:[{faction:1,tier:2,count:1,hp:14,point:-1}]}];
for(let i=0;i<500&&clock.phase==='night';i++)step();
assert.equal(clock.phase,'day');assert(defender.count>0,'archers participate in combat');
assert.equal(session.save_game(),true,'wounded archer formation is valid');
console.log('PASS: building prices/buttons, post-night production, material caps, input recipes, model-only buildings, fractional residents/archers, two unit balances and save-load.');