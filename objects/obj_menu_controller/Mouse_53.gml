var box = menu_layout();
var mx = device_mouse_x_to_gui(0);
var my = device_mouse_y_to_gui(0);
var in_rect = function(b, px, py) {
    return px >= b.x && px <= b.x + b.w && py >= b.y && py <= b.y + b.h;
};
if (global.current_screen == 0) {
    if (in_rect(box.play, mx, my)) {
        global.current_screen = 1;
        menu_message = "Новая игра заменит текущее сохранение";
    } else if (in_rect(box.load, mx, my)) {
        if (!world_request_load()) menu_message = "Нет исправного сохранения";
    } else if (in_rect(box.settings, mx, my)) {
        global.current_screen = 2;
        menu_message = "";
    } else if (in_rect(box.exit, mx, my)) {
        game_end();
    }
} else if (global.current_screen == 1) {
    var lay = game_menu_layout();
    // Кнопка выхода (как «Назад»)
    if (in_rect(lay.close, mx, my)) {
        global.current_screen = 0;
        menu_message = "";
        exit;
    }
    // Левая панель: «Играть» запускает игру, «Выход» возвращает в главное меню
    if (in_rect(box.play, mx, my)) {
        global.mod_res_wood_bonus = mod_res_wood[global.mod_res_level];
        global.mod_res_stone_bonus = mod_res_stone[global.mod_res_level];
        global.mod_enemy_points_bonus = mod_enemy_points[global.mod_enemy_level];
        global.pending_world = undefined;
        room_goto(game);
        exit;
    }
    if (in_rect(box.exit, mx, my)) {
        global.current_screen = 0;
        menu_message = "";
        exit;
    }
    // Кружки сложности: нажатие на k включает уровни 1..k
    for (var i = 1; i <= 5; i++) {
        var cx = lay.ox + lay.diff_x + (i - 1) * lay.diff_gap;
        if (point_distance(mx, my, cx, lay.diff_y) <= lay.diff_r + 6) {
            global.difficulty = i;
            exit;
        }
    }
    // Модификации
    for (var k = 1; k <= 2; k++) {
        var row = mod_row_rect(lay, k);
        if (!row.visible) continue;
        var lvl = k == 1 ? global.mod_res_level : global.mod_enemy_level;
        // Квадрат слева: включает/выключает выбранный уровень (центр квадрата в арте — x 43).
        var qc = lay.ox + 43 * lay.kx;
        var qs = 28.5 * min(lay.kx, lay.ky);
        if (mx >= qc - qs && mx <= qc + qs && my >= row.y + row.h / 2 - qs && my <= row.y + row.h / 2 + qs) {
            if (lvl > 0) {
                if (k == 1) global.mod_res_level = 0; else global.mod_enemy_level = 0;
            }
            exit;
        }
        // Кружки уровней: выбор, повторный клик по тому же снимает выбор
        for (var i = 1; i <= 5; i++) {
            var c = mod_lvl_circle(row, i - 1, lay);
            if (point_distance(mx, my, c.x, c.y) <= c.r + 6) {
                var nv = (lvl == i) ? 0 : i;
                if (k == 1) global.mod_res_level = nv; else global.mod_enemy_level = nv;
                exit;
            }
        }
    }
} else {
    // Экран настроек: кнопка «Выход» на левой панели возвращает в главное меню.
    if (in_rect(box.exit, mx, my)) {
        global.current_screen = 0;
        menu_message = "";
        exit;
    }
    var result = settings_handle_click();
    if (result == 2) {
        global.current_screen = 0;
        menu_message = "";
    }
}