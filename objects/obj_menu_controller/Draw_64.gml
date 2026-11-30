var box = menu_layout();
var previous_font = draw_get_font();
var gui_w = display_get_gui_width();
var gui_h = display_get_gui_height();
var mx = device_mouse_x_to_gui(0);
var my = device_mouse_y_to_gui(0);
draw_set_font(Rus);
draw_set_halign(fa_center);
draw_set_valign(fa_middle);

var draw_btn = function(b, spr, hovered) {
    var sc = (hovered ? 1.06 : 1) * ui_scale();
    var w = sprite_get_width(spr) * sc;
    var h = sprite_get_height(spr) * sc;
    draw_sprite_ext(spr, 0, b.x + (b.w - w) / 2, b.y + (b.h - h) / 2, sc, sc, 0, c_white, 1);
};
var in_rect = function(b, px, py) {
    return px >= b.x && px <= b.x + b.w && py >= b.y && py <= b.y + b.h;
};

if (global.current_screen == 0) {
    draw_set_color(make_color_rgb(20, 16, 24));
    draw_rectangle(box.panel_w, 0, gui_w, gui_h, false);
    draw_sprite_stretched(spr_bg_menu, 0, 0, 0, box.panel_w, gui_h);
    draw_set_color(c_white);
    draw_btn(box.play, spr_btn_play, in_rect(box.play, mx, my));
    draw_btn(box.load, spr_buttonload, in_rect(box.load, mx, my));
    draw_btn(box.settings, spr_btn_settings, in_rect(box.settings, mx, my));
    draw_btn(box.exit, spr_btn_exit, in_rect(box.exit, mx, my));
    draw_set_color(c_yellow);
    draw_text(box.panel_w / 2, gui_h - 240 * ui_scale(), menu_message);
} else if (global.current_screen == 1) {
    var lay = game_menu_layout();
    var num_spr = [spr_num_1, spr_num_2, spr_num_3, spr_num_4, spr_num_5];
    var rules = day_rules(global.difficulty);
    var wood_total = 80 - global.difficulty * 10 + mod_res_wood[global.mod_res_level];
    var stone_total = 40 - global.difficulty * 5 + mod_res_stone[global.mod_res_level];

    // Фон: слева панель с кнопками «Играть»/«Выход», справа меню игры
    draw_set_color(make_color_rgb(20, 16, 24));
    draw_rectangle(0, 0, gui_w, gui_h, false);
    draw_sprite_stretched(spr_bg_menu, 0, 0, 0, lay.ox, gui_h);
    draw_set_color(c_white);
    draw_btn(box.play, spr_btn_play, in_rect(box.play, mx, my));
    draw_btn(box.exit, spr_btn_exit, in_rect(box.exit, mx, my));
    draw_set_color(c_yellow);
    draw_text(lay.ox / 2, box.play.y - 18, menu_message);
    draw_sprite_ext(spr_gamemenu, 0, lay.ox, 0, lay.kx, lay.ky, 0, c_white, 1);

    // --- Сложность: на кружки спрайта накладываем номера активных уровней ---
    for (var i = 1; i <= 5; i++) {
        var cx = lay.ox + lay.diff_x + (i - 1) * lay.diff_gap;
        var active = i <= global.difficulty;
        var hov = point_distance(mx, my, cx, lay.diff_y) <= lay.diff_r + 6;
        if (active) {
            var sc = (60 * min(lay.kx, lay.ky)) * (hov ? 1.1 : 1) / 60;
            var sz = 30 * min(lay.kx, lay.ky) * (hov ? 1.1 : 1);
            draw_sprite_ext(num_spr[i - 1], 0, cx - sz, lay.diff_y - sz, sz / 30, sz / 30, 0, c_white, 1);
        } else if (hov) {
            draw_set_color(make_color_rgb(200, 180, 190));
            draw_circle(cx, lay.diff_y, lay.diff_r, true);
        }
    }
    // Подсказка после 1 секунды наведения на кружок сложности
    if (hover_diff > 0 && hover_time >= 60) {
        var hr = day_rules(hover_diff);
        var hw = 80 - hover_diff * 10;
        var hs = 40 - hover_diff * 5;
        var tx = clamp(lay.ox + lay.diff_x + (hover_diff - 1) * lay.diff_gap - 110, lay.ox + 10, gui_w - 250);
        var ty = lay.diff_y + 45 * lay.ky;
        draw_set_color(make_color_rgb(45, 35, 55));
        draw_rectangle(tx, ty, tx + 240, ty + 100, false);
        draw_set_color(make_color_rgb(230, 200, 170));
        draw_rectangle(tx, ty, tx + 240, ty + 100, true);
        draw_text(tx + 120, ty + 20, "Сложность " + string(hover_diff));
        draw_text(tx + 120, ty + 45, "Без атак: " + string(hr.safe) + " дн.");
        draw_text(tx + 120, ty + 70, "Дерево: " + string(hw) + "  Камень: " + string(hs));
    }

    // --- Модификации ---
    for (var k = 1; k <= 3; k++) {
        var row = mod_row_rect(lay, k);
        if (!row.visible) continue;
        var lvl = mod_row_level(k);
        var n_circles = mod_row_circles(k);
        // Спрайт-строка обрезается областью прокрутки
        var top = max(row.y, lay.area_y);
        var bottom = min(row.y + row.h, lay.area_y + lay.area_h);
        if (bottom > top) {
            draw_sprite_part_ext(mod_row_sprite(k), 0,
                0, (top - row.y) / lay.ky, 890, (bottom - top) / lay.ky,
                row.x, top, lay.row_scale, lay.ky, c_white, 1);
        }
        // Квадрат выбора
        var qy = row.y + row.h / 2;
        if (qy > lay.area_y && qy < lay.area_y + lay.area_h) {
            if (lvl > 0) {
                var qm = min(lay.kx, lay.ky);
                draw_sprite_ext(spr_modificationconfirm, 0, lay.ox + (43 - 28.5) * lay.kx, qy - 28.5 * qm, qm, qm, 0, c_white, 1);
            }
        }
        // Кружки уровней
        for (var i = 1; i <= n_circles; i++) {
            var c = mod_lvl_circle(row, i - 1, lay);
            if (c.y < lay.area_y - c.r || c.y > lay.area_y + lay.area_h + c.r) continue;
            var on = i <= lvl;
            if (on) {
                var cs = c.r / 30;
                draw_sprite_ext(num_spr[i - 1], 0, c.x - c.r, c.y - c.r, cs, cs, 0, c_white, 1);
            } else {
                var hov2 = point_distance(mx, my, c.x, c.y) <= c.r + 6;
                if (hov2) {
                    draw_set_color(make_color_rgb(200, 180, 190));
                    draw_circle(c.x, c.y, c.r, true);
                }
            }
        }
        // Подсказка после 1 секунды наведения
        if (hover_mod_kind == k && hover_mod_time >= 60) {
            var info;
            if (k == 1) info = "+" + string(mod_res_wood[hover_mod_lvl]) + " дерева, +" + string(mod_res_stone[hover_mod_lvl]) + " камня в начале";
            else if (k == 2) info = "+" + string(mod_enemy_points[hover_mod_lvl]) + " поинтов спавна врагов";
            else info = hover_mod_lvl == 1 ? "1 сторона атаки, выбранная наугад"
                : string(hover_mod_lvl) + " сторон" + (hover_mod_lvl == 2 ? "ы" : "") + " атаки";
            var tx2 = clamp(mx + 20, 10, gui_w - 300);
            var ty2 = clamp(my + 20, 10, gui_h - 70);
            draw_set_color(make_color_rgb(45, 35, 55));
            draw_rectangle(tx2, ty2, tx2 + 290, ty2 + 44, false);
            draw_set_color(make_color_rgb(230, 200, 170));
            draw_rectangle(tx2, ty2, tx2 + 290, ty2 + 44, true);
            draw_text(tx2 + 145, ty2 + 22, (k == 1 ? "Ресурсы " : (k == 2 ? "Враги " : "Карта ")) + string(hover_mod_lvl) + ": " + info);
        }
    }

    // Ползунок
    if (lay.max_scroll > 0) {
        draw_set_color(make_color_rgb(110, 95, 110));
        draw_rectangle(lay.sb_x, lay.area_y, lay.sb_x + lay.sb_w, lay.area_y + lay.area_h, true);
        var knob_h = 46 * lay.ky;
        var knob_y = lay.area_y + (mod_scroll / lay.max_scroll) * (lay.area_h - knob_h);
        if (drag_scroll) mod_scroll = clamp(drag_start_scroll + ((my - drag_start_y) / (lay.area_h - knob_h)) * lay.max_scroll, 0, lay.max_scroll);
        draw_sprite_ext(spr_polzunok, 0, lay.sb_x, knob_y, lay.kx, lay.ky, 0, c_white, 1);
    }

    // --- Панель информации ---
    draw_set_halign(fa_left);
    var side_count = global.mod_map_level >= 1 ? global.mod_map_level : day_side_count(global.difficulty);
    var lines = [
        "Сложность: " + string(global.difficulty),
        "Дней без атак: " + string(rules.safe),
        "Дерево: " + string(wood_total),
        "Камень: " + string(stone_total),
        "Сторон атаки: " + (global.mod_map_level == 1 ? "1 (наугад)" : string(side_count)) + (global.mod_map_level >= 1 ? " (карта)" : "")
    ];
    if (global.mod_res_level > 0)
        array_push(lines, "Мод. ресурсы " + string(global.mod_res_level) + ": +" + string(mod_res_wood[global.mod_res_level]) + " дерева, +" + string(mod_res_stone[global.mod_res_level]) + " камня");
    if (global.mod_enemy_level > 0)
        array_push(lines, "Мод. враги " + string(global.mod_enemy_level) + ": +" + string(mod_enemy_points[global.mod_enemy_level]) + " поинтов спавна");
    for (var i = 0; i < array_length(lines); i++)
        draw_text(lay.info_x + 20 * lay.kx, lay.info_y + 90 * lay.ky + i * 30 * lay.ky, lines[i]);

    // Кнопки
    draw_set_halign(fa_center);
    draw_btn(lay.close, spr_btn_back, in_rect(lay.close, mx, my));
} else {
    // Экран настроек: слева панель с кнопкой «Выход», по центру — экран настроек.
    draw_set_color(make_color_rgb(20, 16, 24));
    draw_rectangle(0, 0, gui_w, gui_h, false);
    draw_sprite_stretched(spr_bg_menu, 0, 0, 0, box.panel_w, gui_h);
    draw_set_color(c_white);
    draw_btn(box.exit, spr_btn_exit, in_rect(box.exit, mx, my));
    // Экран настроек поверх, по центру окна.
    settings_draw();
}
draw_set_font(previous_font);
draw_set_color(c_white);
draw_set_halign(fa_left);
draw_set_valign(fa_top);