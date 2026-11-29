// Каталог Т1: объект, название, дерево, камень.
build_catalog = building_catalog();
build_selected = -1;
build_preview = noone;
build_valid = false;
build_size = 1;
build_col = -1;
build_row = -1;
build_message = "";
// Наведение на панель строительства (для подсказки после 0.5 секунды).
hover_build = -1;
hover_build_time = 0;

build_cancel = function() {
    if (build_selected >= 0) {
        var item = build_catalog[build_selected];
        global.res_wood += item[2];
        global.res_stone += item[3];
        if (instance_exists(build_preview)) instance_destroy(build_preview);
    }
    build_selected = -1;
    build_preview = noone;
    build_valid = false;
};

build_update = function() {
    build_valid = false;
    if (build_selected < 0 || !instance_exists(build_preview)) return;
    var dx = (mouse_x - global.start_x) / (global.tile_width / 2);
    var dy = (mouse_y - global.start_y) / (global.tile_height / 2);
    build_col = floor((dx + dy) / 2 + 0.5);
    build_row = floor((dy - dx) / 2 + 0.5);
    var gx = device_mouse_x_to_gui(0);
    var gy = device_mouse_y_to_gui(0);
    var lay = game_ui_layout();
    var panel = build_panel_layout();
    var over_ui = ui_in_rect(lay.column) || ui_in_rect(lay.bar) || ui_in_rect(lay.panel)
        || ui_in_rect(lay.menu) || ui_in_rect(lay.save) || ui_in_rect(lay.load)
        || ui_in_rect(panel);
    build_preview.visible = !over_ui && !global.mini_menu_open && !global.settings_open;
    build_size = build_catalog[build_selected][4];
    var grid = instance_find(obj_grid_controller, 0);
    build_valid = instance_exists(grid) && build_preview.visible
        && grid.can_place(build_col, build_row, build_size);
    world_position_building(build_preview, build_col, build_row, build_size);
    build_preview.image_alpha = 0.55;
    build_preview.image_blend = build_valid ? c_lime : c_red;
};

// Публичные операции строительства: покупка, отмена, установка.
build_buy = function(_index) {
    var clock=instance_find(obj_day_controller,0);if(instance_exists(clock) && clock.phase!="day")return false;
    if (build_selected >= 0 || _index < 0 || _index >= array_length(build_catalog)) return false;
    var item = build_catalog[_index];
    if (global.res_wood < item[2] || global.res_stone < item[3]) {
        build_message = "Недостаточно дерева";
        return false;
    }
    global.res_wood -= item[2];
    global.res_stone -= item[3];
    build_selected = _index;
    build_preview = instance_create_depth(0, 0, 0, item[0]);
    build_message = "";
    build_update();
    return true;
};

build_place = function() {
    var clock=instance_find(obj_day_controller,0);if(instance_exists(clock) && clock.phase!="day")return false;
    build_update();
    if (!build_valid) return false;
    var grid = instance_find(obj_grid_controller, 0);
    var placed_index = build_selected;
    grid.occupy(build_col, build_row, build_size, build_preview);
    build_preview.image_alpha = 1;
    build_preview.image_blend = c_white;
    build_preview.grid_x = build_col;
    build_preview.grid_y = build_row;
    var session = instance_find(obj_session_controller, 0);
    array_push(session.buildings, build_preview);
    build_selected = -1;
    build_preview = noone;
    build_valid = false;
    session.save_game();
    // Зажатый Ctrl: после постройки то же здание остаётся в руке — серия построек.
    // Когда Ctrl отпущен, выбор снимается как обычно.
    if (keyboard_check(vk_control)) build_buy(placed_index);
    return true;
};

build_handle_click = function() {
// Покупка и размещение обрабатываются здесь, чтобы один клик не прошёл в игру.
var bx = device_mouse_x_to_gui(0);
var by = device_mouse_y_to_gui(0);
if (!global.settings_open && !global.mini_menu_open) {
    // Кнопка паузы должна работать и с купленным зданием в руке.
    var lay = game_ui_layout();
    if (ui_in_rect(lay.menu)) {
        return false;
    }
    // Панель строительства: выбор здания. Повторный клик по выбранному — отмена.
    var panel = build_panel_layout();
    if (ui_in_rect(panel)) {
        var index = build_panel_hit(panel, bx, by);
        if (index >= 0) {
            if (build_selected == index) {
                build_cancel();
            } else {
                if (build_selected >= 0) build_cancel();
                build_buy(index);
            }
        }
        return true;
    }
    if (build_selected >= 0) {
        build_place();
        return true;
    }
}


return false;
};
