var gui_mx = device_mouse_x_to_gui(0);
var gui_my = device_mouse_y_to_gui(0);

// Общий макет игрового интерфейса: бар ресурсов — слева вверху, колонка кнопок — слева по центру.
var lay = game_ui_layout();

// === 2. КНОПКА МЕНЮ (ПАУЗА) ===
global.ui_menu_x = lay.menu.x;
global.ui_menu_y = lay.menu.y;
global.ui_menu_w = lay.menu.w;
global.ui_menu_h = lay.menu.h;

// === 3. МИНИ-МЕНЮ (Открывается по кнопке выше) ===
var ui_k = ui_scale();
if (global.mini_menu_open) {
    var panel_w = 346 * ui_k;
    var panel_h = 512 * ui_k;
    var panel_x = (display_get_gui_width() - panel_w) / 2;
    var panel_y = (display_get_gui_height() - panel_h) / 2;

    if (variable_global_exists("spr_menu_panel_bg") && global.spr_menu_panel_bg != noone && sprite_exists(global.spr_menu_panel_bg)) {
        draw_sprite_ext(global.spr_menu_panel_bg, 0, panel_x, panel_y, ui_k, ui_k, 0, c_white, 1);
    }

    var btn_w = 220 * ui_k;
    var btn_h = 50 * ui_k;
    var btn_x = panel_x + (panel_w - btn_w) / 2;

    var btn_y1 = panel_y + 80 * ui_k;
    var btn_y2 = panel_y + 180 * ui_k;
    var btn_y3 = panel_y + 280 * ui_k;
    var btn_y4 = panel_y + 380 * ui_k;

    // Анимация наведения как в главном меню: масштаб 1.06 вокруг центра.
    var draw_mm_btn = function(_spr, _bx, _by, _bw, _bh, _hovered) {
        var sc = _hovered ? 1.06 : 1;
        var w = _bw * sc, h = _bh * sc;
        draw_sprite_stretched(_spr, 0, _bx + (_bw - w) / 2, _by + (_bh - h) / 2, w, h);
    };

    // Кнопка ИГРАТЬ
    var hover1 = (gui_mx >= btn_x && gui_mx <= btn_x + btn_w && gui_my >= btn_y1 && gui_my <= btn_y1 + btn_h);
    if (variable_global_exists("spr_btn_play") && global.spr_btn_play != noone && sprite_exists(global.spr_btn_play)) {
        draw_mm_btn(global.spr_btn_play, btn_x, btn_y1, btn_w, btn_h, hover1);
    }

    // Кнопка НАСТРОЙКИ
    var hover2 = (gui_mx >= btn_x && gui_mx <= btn_x + btn_w &&
                  gui_my >= btn_y2 && gui_my <= btn_y2 + btn_h);

    if (variable_global_exists("spr_btn_settings") &&
        global.spr_btn_settings != noone &&
        sprite_exists(global.spr_btn_settings)) {
        draw_mm_btn(global.spr_btn_settings, btn_x, btn_y2, btn_w, btn_h, hover2);
    }

    // Кнопка МЕНЮ
    var hover3 = (gui_mx >= btn_x && gui_mx <= btn_x + btn_w && gui_my >= btn_y3 && gui_my <= btn_y3 + btn_h);
    if (variable_global_exists("spr_btn_menu") && global.spr_btn_menu != noone && sprite_exists(global.spr_btn_menu)) {
        draw_mm_btn(global.spr_btn_menu, btn_x, btn_y3, btn_w, btn_h, hover3);
    }

    // Кнопка ВЫХОД
    var hover4 = (gui_mx >= btn_x && gui_mx <= btn_x + btn_w && gui_my >= btn_y4 && gui_my <= btn_y4 + btn_h);
    if (variable_global_exists("spr_btn_exit") && global.spr_btn_exit != noone && sprite_exists(global.spr_btn_exit)) {
        draw_mm_btn(global.spr_btn_exit, btn_x, btn_y4, btn_w, btn_h, hover4);
    }

    draw_set_color(c_white);
}

// === 4. ДЕКОРАТИВНАЯ ПАНЕЛЬ (правый верхний угол) ===
draw_sprite_ext(spr_panel_bg, 0, lay.panel.x, lay.panel.y, lay.k, lay.k, 0, c_white, 1);
draw_set_color(c_white);
// Ромбовые кнопки на панели: меню, сохранить, загрузить.
ui_draw_sprite_btn(spr_menu_button, lay.menu);

// === СЧЁТЧИК РЕЙТИНГА (кубки за убийства) — цифры spr_0..spr_9 ===
// В слоте на панели, слева от кнопки меню.
var rating = variable_global_exists("player_rating") ? global.player_rating : 0;
var rating_str = string(rating);
var digit_w = sprite_get_width(spr_0) * lay.k;
var digit_h = sprite_get_height(spr_0) * lay.k;
var rating_x = lay.rating.cx - string_length(rating_str) * digit_w / 2;
var rating_y = lay.rating.cy - digit_h / 2;
for (var ri = 1; ri <= string_length(rating_str); ri++) {
    var digit = real(string_char_at(rating_str, ri));
    draw_sprite_ext(asset_get_index("spr_" + string(digit)), 0,
        rating_x + (ri - 1) * digit_w, rating_y, lay.k, lay.k, 0, c_white, 1);
}

// Текстовая информация: под ресурс-баром слева вверху.
var info_x = 20;
var info_y = lay.bar.h + 34;

with (obj_session_controller) {
    if (!global.settings_open) {
        var previous_font = draw_get_font();
        draw_set_font(Rus);
        draw_set_halign(fa_left);
        draw_set_valign(fa_top);
        ui_draw_sprite_btn(spr_save_button, lay.save);
        ui_draw_sprite_btn(spr_loadsave_button, lay.load);
        if (current_time < status_until) {
            draw_set_color(c_yellow);
            draw_text(info_x, lay.bar.h + 12, status_text);
        }
        draw_set_color(c_white);
        draw_set_font(previous_font);
    }
}

with(obj_day_controller) {
    if(!global.settings_open) {
        var old_font=draw_get_font();draw_set_font(Rus);draw_set_halign(fa_left);draw_set_valign(fa_top);
        // Завершить день (спрайт меняется на "идёт ночь" до конца ночи).
        ui_draw_sprite_btn(phase == "day" ? spr_endday : spr_night, lay.day,
            phase == "day" ? c_white : c_gray);
        ui_draw_sprite_btn(spr_killenemy, lay.test, phase == "day" ? c_white : c_gray);
        draw_set_color(c_white);
        draw_text(info_x, info_y, "День "+string(number)+" / "+(phase=="day"?"Подготовка":(phase=="night"?"Атака":"Забег завершён")));
        draw_text(info_x, info_y + 22, number<=rules.safe?"Безопасных дней осталось: "+string(rules.safe-number+1):"Направлений атаки: "+string(array_length(plan)));
        draw_text(info_x, info_y + 44, "Производство после ночи. Доступны враги T"+string(max_tier()));
        draw_set_font(old_font);draw_set_color(c_white);
    }
}

with (obj_build_controller) {
// Панель строительства и подсказка строительства используют GUI-координаты.
if (!global.settings_open) {
    var shop_font = draw_get_font();
    draw_set_font(Rus);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);

    // Панель строительства: фон слева снизу + 12 иконок зданий.
    var panel = build_panel_layout();
    draw_sprite_ext(spr_panelbuild, 0, panel.x, panel.y, ui_k, ui_k, 0, c_white, 1);
    var clock2 = instance_find(obj_day_controller, 0);
    var can_build_now = !(instance_exists(clock2) && clock2.phase != "day");
    for (var bi = 0; bi < array_length(build_catalog); bi++) {
        var slot = panel.slots[bi];
        var item = build_catalog[bi];
        var bspr = asset_get_index(item[5]);
        if (!sprite_exists(bspr)) bspr = object_get_sprite(item[0]);
        var bhov = (gui_mx >= slot.x && gui_mx <= slot.x + slot.w && gui_my >= slot.y && gui_my <= slot.y + slot.h);
        // Анимация наведения как в главном меню: масштаб 1.06 вокруг центра.
        var bsc = bhov ? 1.06 : 1;
        var bdw = slot.w * bsc, bdh = slot.h * bsc;
        var bok = can_build_now && global.res_wood >= item[2] && global.res_stone >= item[3];
        draw_sprite_ext(bspr, 0, slot.cx - bdw / 2, slot.cy - bdh / 2, ui_k * bsc, ui_k * bsc, 0, bok ? c_white : c_gray, 1);
        if (build_selected == bi) {
            draw_set_color(c_yellow);
            draw_rectangle(slot.x - 3, slot.y - 3, slot.x + slot.w + 3, slot.y + slot.h + 3, true);
        }
    }
    draw_set_color(c_white);
    if (build_selected >= 0) {
        draw_text(info_x, lay.bar.h + 12,
            build_catalog[build_selected][1] + " — ЛКМ: поставить / Esc: отмена"
            + (keyboard_check(vk_control) ? " / Ctrl: серия построек" : ""));
    } else if (build_message != "") {
        draw_text(info_x, lay.bar.h + 12, build_message);
    }

    // Подсказка после 0.5 секунды наведения на иконку: цена и назначение.
    if (hover_build >= 0 && hover_build_time >= 30) {
        var tip = build_catalog[hover_build];
        var tslot = panel.slots[hover_build];
        var tip_w = 340 * ui_k;
        var tip_h = 100 * ui_k;
        var tip_x = clamp(tslot.cx - tip_w / 2, 8, display_get_gui_width() - tip_w - 8);
        var tip_y = panel.y - tip_h - 10;
        draw_set_color(make_color_rgb(45, 35, 55));
        draw_rectangle(tip_x, tip_y, tip_x + tip_w, tip_y + tip_h, false);
        draw_set_color(make_color_rgb(230, 200, 170));
        draw_rectangle(tip_x, tip_y, tip_x + tip_w, tip_y + tip_h, true);
        draw_set_halign(fa_center);
        draw_set_color(c_white);
        draw_text(tip_x + tip_w / 2, tip_y + 18, tip[1]);
        draw_set_color(make_color_rgb(230, 200, 170));
        draw_text(tip_x + tip_w / 2, tip_y + 44,
            "Дерево: " + string(tip[2]) + "   Камень: " + string(tip[3])
            + "   Основание: " + string(tip[4]) + "x" + string(tip[4]));
        draw_set_color(c_white);
        draw_text(tip_x + tip_w / 2, tip_y + 74, tip[6]);
        draw_set_halign(fa_left);
    }
    draw_set_color(c_white);
    draw_set_font(shop_font);
    // Кнопки обороны поселения (спрайты, правый нижний угол).
    // Авто-линии: серым, когда выключено.
    ui_draw_sprite_btn(spr_avtoperexod, lay.auto, global.auto_lines ? c_white : c_gray);
    // Новые юниты: равномерно или спрайт выбранной линии 1..4.
    var train_spr = spr_ravnomerno;
    if (global.train_mode == "line") {
        var line_sprs = [spr_line1, spr_line2, spr_line3, spr_line4];
        train_spr = line_sprs[clamp(global.train_line, 0, 3)];
    }
    ui_draw_sprite_btn(train_spr, lay.train);
    if (global.pick_line) {
        // Режим выбора линии: подсветка кнопки.
        draw_set_color(c_yellow);
        draw_rectangle(lay.train.x - 3, lay.train.y - 3, lay.train.x + lay.train.w + 3, lay.train.y + lay.train.h + 3, true);
        draw_set_color(c_white);
        draw_text(info_x, lay.bar.h + 12, "Кликните по линии на карте");
    }
    draw_set_color(c_white);
}

}

// Окно настроек поверх игры, независимо от мини-меню.
if (global.settings_open) {
	// Затемнение фона и экран настроек по центру.
	draw_set_alpha(0.65);
	draw_set_color(c_black);
	draw_rectangle(0, 0, display_get_gui_width(), display_get_gui_height(), false);
	draw_set_alpha(1);
	settings_draw();
	}


// Рамка выделения защитников и подсветка линий при выборе главной линии.
if (!global.settings_open && !global.mini_menu_open) {
    var vw = camera_get_view_width(global.cam);
    var vh = camera_get_view_height(global.cam);
    var kx = display_get_gui_width() / vw;
    var ky = display_get_gui_height() / vh;
    var cx = camera_get_view_x(global.cam);
    var cy = camera_get_view_y(global.cam);
    if (global.pick_line) {
        draw_set_alpha(0.25);
        draw_set_color(c_yellow);
        var grid = instance_find(obj_grid_controller, 0);
        if (instance_exists(grid)) {
            for (var i = 0; i < array_length(grid.opened_cells); i++) {
                var c = grid.opened_cells[i];
                if (c.zone != 2 && c.zone != 3) continue;
                if (!day_line_active(day_line(c.col, c.row))) continue;
                var p = people_cell_point(c.col, c.row);
                var gx = (p[0] - cx) * kx;
                var gy = (p[1] - cy) * ky;
                draw_rectangle(gx - 20 * kx, gy - 10 * ky, gx + 20 * kx, gy + 10 * ky, false);
            }
        }
        draw_set_alpha(1);
    }
    if (sel_active) {
        draw_set_alpha(0.4);
        draw_set_color(c_lime);
        draw_rectangle((min(sel_x1, sel_x2) - cx) * kx, (min(sel_y1, sel_y2) - cy) * ky,
            (max(sel_x1, sel_x2) - cx) * kx, (max(sel_y1, sel_y2) - cy) * ky, true);
        draw_set_alpha(1);
    }
}
