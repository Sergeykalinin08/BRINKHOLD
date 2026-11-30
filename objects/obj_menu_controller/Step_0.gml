// Отслеживание наведения и прокрутки для экрана новой игры
// и перетаскивание ползунков на экране настроек.
if (global.current_screen == 2) {
    settings_step();
}
if (global.current_screen != 1) {
    hover_diff = 0;
    hover_time = 0;
    hover_mod_kind = 0;
    hover_mod_time = 0;
    exit;
}
var lay = game_menu_layout();
var mx = device_mouse_x_to_gui(0);
var my = device_mouse_y_to_gui(0);

// Наведение на кружок сложности
var new_hover = 0;
for (var i = 1; i <= 5; i++) {
    var cx = lay.ox + lay.diff_x + (i - 1) * lay.diff_gap;
    var cy = lay.diff_y;
    if (point_distance(mx, my, cx, cy) <= lay.diff_r) new_hover = i;
}
if (new_hover == hover_diff) {
    if (hover_diff > 0) hover_time++;
} else {
    hover_diff = new_hover;
    hover_time = 0;
}

// Наведение на кружки уровней модификаций
var new_kind = 0, new_lvl = 0;
for (var k = 1; k <= 3; k++) {
    var row = mod_row_rect(lay, k);
    if (!row.visible) continue;
    var n_circles = mod_row_circles(k);
    for (var i = 1; i <= n_circles; i++) {
        var c = mod_lvl_circle(row, i - 1, lay);
        if (point_distance(mx, my, c.x, c.y) <= c.r + 6) { new_kind = k; new_lvl = i; }
    }
}
if (new_kind == hover_mod_kind && new_lvl == hover_mod_lvl) {
    if (new_kind > 0) hover_mod_time++;
} else {
    hover_mod_kind = new_kind;
    hover_mod_lvl = new_lvl;
    hover_mod_time = 0;
}

// Прокрутка удержанием ЛКМ на списке модификаций
if (drag_list) mod_scroll = clamp(drag_start_scroll - (my - drag_start_y), 0, lay.max_scroll);
