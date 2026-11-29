/// Изометрическая сетка 20x20 — трава ровно на ромбах

global.grid_size = 20;
// Размер клеток и центр карты — из layout_config (scripts/layout_config.gml).
var map_cfg = map_layout_config();
global.tile_width = map_cfg.tile_w;
global.tile_height = map_cfg.tile_h;
global.start_x = map_cfg.origin_x;
global.start_y = map_cfg.origin_y;

// Глубина сортирует всю расширяемую карту, Z остаётся внутри диапазона камеры.
layer_force_draw_depth(true, 0);

// КАМЕРА
global.cam = view_camera[0];
global.cam_x = 0;
global.cam_y = 0;
global.cam_zoom = 1;

// ПЕРЕМЕННЫЕ КАМЕРЫ
zoom_factor = 1;
dragging = false;
last_mx = 0;
last_my = 0;
depth = 101;

// === ГАРАНТИЯ: При старте игры настройки ЗАКРЫТЫ ===
global.settings_open = false;
global.current_screen = 0; 
global.mini_menu_open = false;
global.show_confirm_menu = false;
global.show_confirm_exit = false;
global.previous_screen = 0;

// Ресурсы
global.res_wood = 10; global.res_stone = 5; global.res_iron = 0;
global.res_iron_ore = 3; global.res_gold = 0; global.res_crystal = 0;
global.res_flour = 0; global.res_berries = 0; global.res_bread = 0;
global.res_mushroom = 0; global.res_water = 0; global.res_apple = 0;
global.res_carrot = 0; global.res_cabbage = 0;

global.res_list = [
    ["res_wood", "Дерево", spr_res_wood], ["res_stone", "Камень", spr_res_stone],
    ["res_iron", "Железо", spr_res_iron], ["res_iron_ore", "Жел. руда", spr_res_iron_ore],
    ["res_gold", "Золото", spr_res_gold], ["res_crystal", "Кристалл", spr_res_crystal],
    ["res_flour", "Мука", spr_res_flour], ["res_berries", "Ягоды", spr_res_berries],
    ["res_bread", "Хлеб", spr_res_mushroom], ["res_mushroom", "Гриб", spr_res_mushroom],
    ["res_water", "Вода", spr_res_water], ["res_apple", "Яблоко", spr_res_apple],
    ["res_carrot", "Морковка", spr_res_carrot], ["res_cabbage", "Капуста", spr_res_cabbage]
];

// Спрайты интерфейса
global.spr_confirm_bg = spr_confirm_bg;
global.spr_confirm_da = spr_confirm_da;
global.spr_confirm_net = spr_confirm_net;
global.confirm_bg_width = sprite_get_width(spr_confirm_bg);
global.confirm_bg_height = sprite_get_height(spr_confirm_bg);
global.confirm_da_width = sprite_get_width(spr_confirm_da);
global.confirm_da_height = sprite_get_height(spr_confirm_da);
global.confirm_net_width = sprite_get_width(spr_confirm_net);
global.confirm_net_height = sprite_get_height(spr_confirm_net);
global.confirm_btn_spacing = 20;

global.spr_menu_panel_bg = spr_menu_panel_bg;
global.spr_btn_play = spr_btn_play;
global.spr_btn_settings = spr_btn_settings;
global.spr_btn_menu = spr_btn_menu;
global.spr_btn_exit = spr_btn_exit;

global.spr_btn_back = spr_btn_back;

// Разреженная карта: за пределами открытых клеток экземпляров нет.
cell_map = {};
opened_cells = [];
world_seed = 0;
zone_map = {};
var layout = campaign_layout();
for (var i = 0; i < array_length(layout); i++) variable_struct_set(zone_map, world_key(layout[i][0],layout[i][1]),layout[i][2]);
decorations = [obj_grass1, obj_grass2, obj_kust, obj_blueflwr, obj_redflwr, obj_yellowflwr, obj_kamen];

is_open = function(_col, _row) {
    return variable_struct_exists(cell_map, world_key(_col, _row));
};
restore_cell = function(_col, _row, _decoration) {
    if (is_open(_col, _row)) return false;
    var px = global.start_x + (_col - _row) * global.tile_width / 2;
    var py = global.start_y + (_col + _row) * global.tile_height / 2;
    var key = world_key(_col,_row);
    var zone = variable_struct_exists(zone_map,key) ? variable_struct_get(zone_map,key) : 1;
    var tile = instance_create_depth(px, py, 10, obj_romb);
    tile.grid_x = _col;
    tile.grid_y = _row;
    tile.zone = zone;
    var appearance=zone==10?abs(_col*13+_row*29+_col*_row*3):campaign_terrain_variant(_col,_row,world_seed);
    tile.terrain_variant=appearance;
    var decor = noone;
    var resource = _decoration == 2 ? "res_wood" : (_decoration == 6 ? "res_stone" : "");
    var cell = {col: _col, row: _row, decoration: _decoration, occupant: noone, decor: decor,
        terrain_variant: appearance, zone: zone, resource: resource, remaining: resource == "" ? 0 : 40};
    variable_struct_set(cell_map, world_key(_col, _row), cell);
    array_push(opened_cells, cell);
    return true;
};
can_place = function(_col, _row, _size) {
    for (var r = _row; r < _row + _size; r++) for (var c = _col; c < _col + _size; c++) {
        if (!is_open(c, r)) return false;
        var cell = variable_struct_get(cell_map, world_key(c, r));
        if (cell.zone != 0 || instance_exists(cell.occupant)) return false;
    }
    return true;
};
occupy = function(_col, _row, _size, _building) {
    for (var r = _row; r < _row + _size; r++) for (var c = _col; c < _col + _size; c++) {
        var cell = variable_struct_get(cell_map, world_key(c, r));
        cell.occupant = _building;
        cell.remaining = 0;
        if (instance_exists(cell.decor)) instance_destroy(cell.decor);
        cell.decor = noone;
    }
};
