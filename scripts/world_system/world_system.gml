function world_key(_col, _row) { return string(_col) + ":" + string(_row); }
function world_cell_at_mouse() {
    var dx = (mouse_x - global.start_x) / (global.tile_width / 2);
    var dy = (mouse_y - global.start_y) / (global.tile_height / 2);
    return [floor((dx + dy) / 2 + 0.5), floor((dy - dx) / 2 + 0.5)];
}
function world_depth(_foot_y) { return -10000000 - _foot_y; }
function world_position_building(_inst, _col, _row, _size) {
    var px = global.start_x + (_col - _row) * global.tile_width / 2;
    var foot = global.start_y + (_col + _row + 2 * _size - 1) * global.tile_height / 2;
    var spr = _inst.sprite_index;
    var scale = 1;
    if (_inst.object_index == obj_townhall_t1) scale = 148 / 126;
    _inst.image_xscale = scale;
    _inst.image_yscale = scale;
    var centre = (sprite_get_bbox_left(spr) + sprite_get_bbox_right(spr) + 1) / 2;
    _inst.x = px - (centre - sprite_get_xoffset(spr)) * scale;
    _inst.y = foot - (sprite_get_bbox_bottom(spr) + 1 - sprite_get_yoffset(spr)) * scale;
    _inst.depth = world_depth(foot) - ((_row + _size - 1) * 0.01 + (_col + _size - 1) * 0.0001);
    _inst.grid_x = _col;
    _inst.grid_y = _row;
    _inst.grid_size = _size;
}
function world_resource_names() {
    return ["res_wood", "res_stone", "res_iron", "res_iron_ore", "res_gold", "res_crystal",
        "res_flour", "res_berries", "res_bread", "res_mushroom", "res_water", "res_apple", "res_carrot", "res_cabbage"];
}
function world_integer(_v, _lo, _hi) {
    return is_real(_v) && _v >= _lo && _v <= _hi && floor(_v) == _v;
}
// Проверяется весь документ до перехода в игровую комнату.
function world_validate(_data) {
    if (!is_struct(_data) || (_data.version != 1 && _data.version != 2 && _data.version != 3 && _data.version != 4 && _data.version != 5)) return false;
    if (!world_integer(_data.difficulty, 1, 5) || !world_integer(_data.seed, 0, 1000000)) return false;
    if (!is_array(_data.cells) || array_length(_data.cells) < 400 || array_length(_data.cells) > 100000) return false;
    if (!is_array(_data.buildings) || array_length(_data.buildings) < 1 || array_length(_data.buildings) > array_length(_data.cells)) return false;
    var opened = {};
    for (var i = 0; i < array_length(_data.cells); i++) {
        var cell = _data.cells[i];
        if (!world_integer(cell.col, -10000, 10000) || !world_integer(cell.row, -10000, 10000)
            || !world_integer(cell.decoration, 0, 6)) return false;
        if (_data.version >= 2 && !world_integer(cell.remaining, 0, 40)) return false;
        var key = world_key(cell.col, cell.row);
        if (variable_struct_exists(opened, key)) return false;
        variable_struct_set(opened, key, true);
    }
    for (var r = 0; r < 20; r++) for (var c = 0; c < 20; c++) {
        if (!variable_struct_exists(opened, world_key(c, r))) return false;
    }
    var catalog = building_catalog();
    var occupied = {};
    var halls = 0;
    for (var i = 0; i < array_length(_data.buildings); i++) {
        var b = _data.buildings[i];
        if (!is_string(b.object) || !world_integer(b.col, -10000, 10000) || !world_integer(b.row, -10000, 10000)) return false;
        var size = 0;
        if (b.object == "obj_townhall_t1") { size = 2; halls++; }
        for (var j = 0; j < array_length(catalog); j++) {
            if (b.object == object_get_name(catalog[j][0])) size = catalog[j][4];
        }
        if (size == 0 || b.size != size) return false;
        for (var r = b.row; r < b.row + size; r++) for (var c = b.col; c < b.col + size; c++) {
            var key = world_key(c, r);
            if (!variable_struct_exists(opened, key) || variable_struct_exists(occupied, key)) return false;
            variable_struct_set(occupied, key, true);
        }
    }
    if (halls != 1) return false;
    if (_data.version >= 3 && (!is_real(_data.population) || _data.population<0 || _data.population>1000000)) return false;
    if (_data.version == 2) {
        if (!is_array(_data.people) || array_length(_data.people) > 256) return false;
        var ids = {};
        for (var i = 0; i < array_length(_data.people); i++) {
            var u = _data.people[i];
            if (!world_integer(u.uid,1,1000000) || !world_integer(u.col,-10000,10000) || !world_integer(u.row,-10000,10000)) return false;
            if (u.enemy != true && u.enemy != false) return false;
            if (!world_integer(u.hp,1,u.enemy ? 60 : 100)) return false;
            if (!world_integer(u.target_col,-10000,10000) || !world_integer(u.target_row,-10000,10000)
                || !world_integer(u.target_uid,-1,1000000)) return false;
            if (u.order != "idle" && u.order != "move" && u.order != "gather" && u.order != "explore" && u.order != "attack") return false;
            var key = world_key(u.col,u.row);
            if (!variable_struct_exists(opened,key) || variable_struct_exists(occupied,key) || variable_struct_exists(ids,string(u.uid))) return false;
            variable_struct_set(ids,string(u.uid),true);
        }
    }
    if (_data.version >= 4 && !campaign_validate(_data.campaign)) return false;
    if(_data.version>=5 && !day_validate(_data.day))return false;
    var names = world_resource_names();
    for (var i = 0; i < array_length(names); i++) {
        if (!world_integer(variable_struct_get(_data.resources, names[i]), 0, 1000000000)) return false;
    }
    var cam = _data.camera;
    return is_real(cam.x) && is_real(cam.y) && abs(cam.x) <= 1000000 && abs(cam.y) <= 1000000
        && is_real(cam.width) && is_real(cam.height) && cam.width >= 64 && cam.height >= 64
        && cam.width <= 20000 && cam.height <= 20000;
}
function world_read_save(_path) {
    if (!file_exists(_path)) return undefined;
    var handle = -1;
    try {
        handle = file_text_open_read(_path);
        var raw = file_text_read_string(handle);
        file_text_close(handle);
        handle = -1;
        var data = json_parse(raw);
        if (world_validate(data)) return data;
    } catch (_error) {
        if (handle != -1) file_text_close(handle);
    }
    return undefined;
}
function world_request_load() {
    var data = world_read_save("brinkhold_save.json");
    if (is_undefined(data)) data = world_read_save("brinkhold_save.bak");
    if (is_undefined(data)) return false;
    global.pending_world = data;
    room_goto(game);
    return true;
}

// Фиксированная расстановка декора стартового поля.
function static_field() { return [0,3,3,0,0,1,6,2,2,2,2,6,6,1,6,2,1,6,2,2,0,2,1,2,5,5,0,0,6,3,3,1,1,1,3,1,0,2,5,3,4,5,5,1,3,0,6,6,4,4,3,3,5,5,2,5,3,1,6,4,1,4,4,4,2,6,4,3,3,4,3,2,5,6,6,3,6,2,0,1,6,0,0,6,2,1,0,2,4,6,4,5,4,5,5,4,4,5,1,3,0,0,5,6,4,5,0,2,2,0,3,1,5,2,6,5,4,6,4,2,4,6,6,3,5,0,4,1,2,5,5,4,5,3,3,2,2,2,6,6,3,5,5,5,3,0,1,4,5,4,6,6,5,2,4,5,3,0,0,6,6,4,6,6,1,1,1,5,6,0,1,2,5,3,5,2,6,1,5,3,0,2,4,2,3,1,6,1,0,6,2,5,1,6,4,4,5,4,6,0,4,5,4,5,0,3,1,6,0,4,2,0,6,5,0,5,4,1,3,4,5,6,6,1,0,3,3,2,6,2,4,4,0,2,3,4,5,0,4,4,0,2,0,1,5,0,1,3,4,4,5,2,4,5,5,6,1,0,0,2,0,3,0,4,5,5,1,5,5,2,2,3,5,5,2,6,5,2,2,2,4,4,6,2,2,5,4,6,4,6,6,3,5,6,2,4,2,1,0,3,2,1,3,5,5,2,0,0,2,4,4,4,4,5,3,0,6,4,3,1,4,1,5,3,4,4,4,3,4,0,1,4,3,3,1,5,1,0,5,2,3,1,2,5,0,5,2,3,6,3,0,5,4,5,6,3,5,0,2,5,5,1,0,3,3,6,4,6,3,1,4,4,2,1,6,4,4,6,1,5,5,3,2,0,3,2,5,0,5,5,2,1,3,4,5,4,6,0,4,6]; }
