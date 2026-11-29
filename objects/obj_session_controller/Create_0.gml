// Владелец жизненного цикла мира, исследования и сохранений.
buildings = [];
global.population = 3;
status_text = "";
status_until = 0;
grid = instance_find(obj_grid_controller, 0);
notify_status = function(_text) { status_text = _text; status_until = current_time + 5000; };

save_game = function() {
    var data = {version: 5, difficulty: global.difficulty, seed: grid.world_seed,
        cells: [], buildings: [], population: global.population, resources: {}, camera: {
            x: camera_get_view_x(global.cam), y: camera_get_view_y(global.cam),
            width: camera_get_view_width(global.cam), height: camera_get_view_height(global.cam)}};
    for (var i = 0; i < array_length(grid.opened_cells); i++) {
        var cell = grid.opened_cells[i];
        array_push(data.cells, {col: cell.col, row: cell.row, decoration: cell.decoration, remaining: cell.remaining});
    }
    for (var i = 0; i < array_length(buildings); i++) {
        var b = buildings[i];
        if (instance_exists(b)) array_push(data.buildings, {
            object: object_get_name(b.object_index), col: b.grid_x, row: b.grid_y, size: b.grid_size});
    }
    var campaign = instance_find(obj_campaign_controller,0);
    if (instance_exists(campaign) && variable_instance_exists(campaign,"snapshot")) data.campaign=campaign.snapshot();
    var clock=instance_find(obj_day_controller,0);
    if(instance_exists(clock) && variable_instance_exists(clock,"snapshot"))data.day=clock.snapshot();
    var names = world_resource_names();
    for (var i = 0; i < array_length(names); i++) variable_struct_set(data.resources, names[i], variable_global_get(names[i]));
    // Незавершённая покупка в снимке возвращается в кошелёк, но в текущей игре остаётся в руке.
    var builder = instance_find(obj_build_controller, 0);
    if (instance_exists(builder) && variable_instance_exists(builder, "build_selected") && builder.build_selected >= 0) {
        var item = builder.build_catalog[builder.build_selected];
        data.resources.res_wood += item[2];
        data.resources.res_stone += item[3];
    }
    var handle = -1;
    try {
        if (!world_validate(data)) { notify_status("Мир не прошёл проверку сохранения"); return false; }
        handle = file_text_open_write("brinkhold_save.tmp");
        file_text_write_string(handle, json_stringify(data));
        file_text_close(handle);
        handle = -1;
        if (is_undefined(world_read_save("brinkhold_save.tmp"))) { notify_status("Не удалось проверить файл сохранения"); return false; }
        // Старое рабочее сохранение остаётся резервной копией.
        if (!is_undefined(world_read_save("brinkhold_save.json"))) {
            var previous = world_read_save("brinkhold_save.json");
            if (file_exists("brinkhold_save.bak.tmp")) file_delete("brinkhold_save.bak.tmp");
            file_copy("brinkhold_save.json", "brinkhold_save.bak.tmp");
            var copied = world_read_save("brinkhold_save.bak.tmp");
            if (is_undefined(copied) || json_stringify(previous) != json_stringify(copied)) {
                notify_status("Не удалось создать резервную копию. Старое сохранение сохранено");
                return false;
            }
            if (file_exists("brinkhold_save.bak")) file_delete("brinkhold_save.bak");
            file_rename("brinkhold_save.bak.tmp", "brinkhold_save.bak");
            var backup = world_read_save("brinkhold_save.bak");
            if (is_undefined(backup) || json_stringify(previous) != json_stringify(backup)) {
                notify_status("Не удалось обновить резервную копию. Старое сохранение сохранено");
                return false;
            }
        }
        if (file_exists("brinkhold_save.json")) file_delete("brinkhold_save.json");
        file_rename("brinkhold_save.tmp", "brinkhold_save.json");
        if (is_undefined(world_read_save("brinkhold_save.json"))) { notify_status("Не удалось записать сохранение"); return false; }
        notify_status("Игра сохранена");
        return true;
    } catch (_error) {
        if (handle != -1) file_text_close(handle);
        notify_status("Ошибка записи сохранения");
        return false;
    }
};

handle_click = function() {
    if (global.settings_open || global.mini_menu_open) return false;
    var gx = device_mouse_x_to_gui(0);
    var gy = device_mouse_y_to_gui(0);
    var lay = game_ui_layout();
    if (ui_in_rect(lay.save)) { save_game(); return true; }
    if (ui_in_rect(lay.load)) {
        if (!world_request_load()) notify_status("Нет исправного сохранения");
        return true;
    }
    return false;
};

var data = undefined;
if (variable_global_exists("pending_world")) data = global.pending_world;
global.pending_world = undefined;
if (!is_undefined(data)) {
    global.difficulty = data.difficulty;
    grid.world_seed = data.seed;
    for (var i = 0; i < array_length(data.cells); i++) {
        var cell = data.cells[i];
        grid.restore_cell(cell.col, cell.row, cell.decoration);
        if (data.version >= 2) {
            var restored = variable_struct_get(grid.cell_map, world_key(cell.col, cell.row));
            restored.remaining = cell.remaining;
            if (restored.resource != "" && restored.remaining == 0) {
                if (instance_exists(restored.decor)) instance_destroy(restored.decor);
                restored.decor = noone;
            }
        }
    }
    for (var i = 0; i < array_length(data.buildings); i++) {
        var entry = data.buildings[i];
        var b = instance_create_depth(0, 0, 0, asset_get_index(entry.object));
        world_position_building(b, entry.col, entry.row, entry.size);
        grid.occupy(entry.col, entry.row, entry.size, b);
        array_push(buildings, b);
    }

    var names = world_resource_names();
    for (var i = 0; i < array_length(names); i++) variable_global_set(names[i], variable_struct_get(data.resources, names[i]));
    camera_set_view_size(global.cam, data.camera.width, data.camera.height);
    camera_set_view_pos(global.cam, data.camera.x, data.camera.y);
    notify_status("Сохранение загружено");
} else {
    if (!variable_global_exists("difficulty")) global.difficulty = 3;
    global.difficulty = clamp(round(global.difficulty), 1, 5);

    randomise();
    grid.world_seed = irandom(1000000);
    var layout=campaign_layout();
    for(var i=0;i<array_length(layout);i++) grid.restore_cell(layout[i][0],layout[i][1],abs(layout[i][0]*13+layout[i][1]*29+layout[i][0]*layout[i][1]*3) mod 7);
    var hall = instance_create_depth(0, 0, 0, obj_townhall_t1);
    world_position_building(hall, 9, 9, 2);
    grid.occupy(9, 9, 2, hall);
    array_push(buildings, hall);
    global.res_wood = 80 - global.difficulty * 10 + (variable_global_exists("mod_res_wood_bonus") ? global.mod_res_wood_bonus : 0);
    global.res_stone = 40 - global.difficulty * 5 + (variable_global_exists("mod_res_stone_bonus") ? global.mod_res_stone_bonus : 0);
    camera_set_view_pos(global.cam, global.start_x - camera_get_view_width(global.cam) / 2,
        global.start_y + map_layout_config().lane_mid_sum * global.tile_height / 2 - camera_get_view_height(global.cam) / 2);
}

if (!is_undefined(data)) {
    if (data.version >= 3) global.population = data.population;
    else if (data.version == 2) {
        global.population = 0;
        for (var i = 0; i < array_length(data.people); i++) if (!data.people[i].enemy) global.population++;
    }
}
var layout=campaign_layout();
for(var i=0;i<array_length(layout);i++) if(!grid.is_open(layout[i][0],layout[i][1])) grid.restore_cell(layout[i][0],layout[i][1],abs(layout[i][0]*13+layout[i][1]*29+layout[i][0]*layout[i][1]*3) mod 7);
loaded_day = !is_undefined(data) && data.version>=5?data.day:undefined;
loaded_campaign = !is_undefined(data) && data.version >= 4 ? data.campaign : undefined;
// Экземпляры комнаты существуют до выполнения всех Create-событий.
// Первый Step гарантирует, что строительство и интерфейс уже инициализированы.
initial_save_pending = is_undefined(data);
