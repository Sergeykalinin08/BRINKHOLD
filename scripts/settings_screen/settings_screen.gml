// Экран настроек: общий для главного меню и игры.
// Рисуется поверх spr_setingsscreen (857x994), строки-спрайты 811x96.

function settings_init() {
    if (!variable_global_exists("set_sound")) global.set_sound = 70;   // Громкость 0..100
    if (!variable_global_exists("set_sensa")) global.set_sensa = 50;   // Скорость камеры 0..100 (50 = норма)
    if (!variable_global_exists("set_res_list")) {
        global.set_res_list = [[1280, 720], [1600, 900], [1920, 1080]];
    }
    if (!variable_global_exists("set_resolution")) {
        global.set_resolution = 1;
        // Подбираем индекс под текущий размер окна, если он совпадает со списком.
        for (var i = 0; i < array_length(global.set_res_list); i++) {
            var r = global.set_res_list[i];
            if (window_get_width() == r[0] && window_get_height() == r[1]) global.set_resolution = i;
        }
    }
    if (!variable_global_exists("music_volume")) global.music_volume = global.set_sound / 100;
}

// Применение настроек к игре.
function settings_apply() {
    global.music_volume = global.set_sound / 100;
    var res = global.set_res_list[global.set_resolution];
    if (window_get_width() != res[0] || window_get_height() != res[1]) {
        window_set_size(res[0], res[1]);
        surface_resize(application_surface, res[0], res[1]);
    }
}

// Макет экрана настроек и интерактивных зон строк.
function settings_layout() {
    var gui_w = display_get_gui_width();
    var gui_h = display_get_gui_height();
    var sw = sprite_get_width(spr_setingsscreen);
    var sh = sprite_get_height(spr_setingsscreen);
    var k = min(1, gui_w / sw, gui_h / sh);
    var lay = {};
    lay.k = k;
    lay.x = (gui_w - sw * k) / 2;
    lay.y = (gui_h - sh * k) / 2;
    lay.close = {x: lay.x + 803 * k, y: lay.y + 3 * k, w: 48 * k, h: 48 * k};
    // Строки настроек: спрайты 811x96 рисуются слева с отступом 4.
    lay.row_x = lay.x + 4 * k;
    lay.row_sound = settings_row_rect(lay, 115);
    lay.row_sensa = settings_row_rect(lay, 291);
    lay.row_res = settings_row_rect(lay, 416);
    return lay;
}

// Зоны внутри одной строки настройки (координаты внутри спрайта строки 811x96).
function settings_row_rect(_lay, _row_y) {
    var k = _lay.k;
    var rx = _lay.row_x;
    var ry = _lay.y + _row_y * k;
    return {
        x: rx, y: ry, w: 811 * k, h: 96 * k,
        left:  {x: rx + 352 * k, y: ry + 20 * k, w: 44 * k, h: 56 * k},
        // Черный трек уже нарисован в спрайте строки (x 380..626, y 40..56).
        track: {x: rx + 380 * k, y: ry + 40 * k, w: 246 * k, h: 16 * k},
        right: {x: rx + 648 * k, y: ry + 20 * k, w: 44 * k, h: 56 * k},
        oval:  {x: rx + 712 * k, y: ry + 22 * k, w: 93 * k, h: 52 * k}
    };
}

// Отрисовка числа спрайтами-цифрами внутри овала.
function settings_draw_digits(_value, _oval, _k) {
    var digits = [spr_0, spr_1, spr_2, spr_3, spr_4, spr_5, spr_6, spr_7, spr_8, spr_9];
    var s = string(clamp(floor(_value), 0, 100));
    var dw = sprite_get_width(spr_0) * _k;
    var dh = sprite_get_height(spr_0) * _k;
    var gap = 3 * _k;
    var total_w = string_length(s) * dw + (string_length(s) - 1) * gap;
    var dx = _oval.x + (_oval.w - total_w) / 2;
    var dy = _oval.y + (_oval.h - dh) / 2;
    for (var i = 1; i <= string_length(s); i++) {
        var d = real(string_char_at(s, i));
        draw_sprite_ext(digits[d], 0, dx + (i - 1) * (dw + gap), dy, _k, _k, 0, c_white, 1);
    }
}

// Отрисовка ползунка поверх строки-спрайта.
// Черный трек уже есть в арте строки; поверх него рисуем желтую заливку и ручку.
function settings_draw_slider(_row, _value, _k) {
    var t = _row.track;
    var mx = device_mouse_x_to_gui(0);
    var my = device_mouse_y_to_gui(0);
    // Желтая заливка слева от ползунка (ровно по черному треку из спрайта строки).
    var track_w = sprite_get_width(spr_pilzunyellow) * (246 / 252);
    var fill_w = track_w * clamp(_value, 0, 100) / 100;
    if (fill_w > 0) {
        draw_sprite_part_ext(spr_pilzunyellow, 0, 0, 0, fill_w, sprite_get_height(spr_pilzunyellow),
            t.x, t.y, _k, _k, c_white, 1);
    }
    // Ползунок с анимацией наведения, как у кнопок главного меню.
    var kw = sprite_get_width(spr_polzunoksetings) * _k;
    var kh = sprite_get_height(spr_polzunoksetings) * _k;
    var kx = t.x + t.w * clamp(_value, 0, 100) / 100 - kw / 2;
    var ky = t.y + t.h / 2 - kh / 2;
    var sc = (mx >= kx && mx <= kx + kw && my >= ky && my <= ky + kh) ? 1.06 : 1;
    draw_sprite_ext(spr_polzunoksetings, 0,
        kx + (kw - kw * sc) / 2, ky + (kh - kh * sc) / 2, _k * sc, _k * sc, 0, c_white, 1);
    // Число значения в овале.
    settings_draw_digits(_value, _row.oval, _k);
}

// Отрисовка стрелок влево/вправо внутри строки с анимацией наведения.
function settings_draw_arrows(_row, _k) {
    var mx = device_mouse_x_to_gui(0);
    var my = device_mouse_y_to_gui(0);
    var parts = [[_row.left, spr_strelkalevo], [_row.right, spr_strelkapravo]];
    for (var i = 0; i < 2; i++) {
        var z = parts[i, 0];
        var spr = parts[i, 1];
        var aw = sprite_get_width(spr) * _k;
        var ah = sprite_get_height(spr) * _k;
        var ax = z.x + (z.w - aw) / 2;
        var ay = z.y + (z.h - ah) / 2;
        var sc = (mx >= z.x && mx <= z.x + z.w && my >= z.y && my <= z.y + z.h) ? 1.06 : 1;
        draw_sprite_ext(spr, 0, ax + (aw - aw * sc) / 2, ay + (ah - ah * sc) / 2,
            _k * sc, _k * sc, 0, c_white, 1);
    }
}

// Отрисовка всего экрана настроек.
function settings_draw() {
    settings_init();
    var lay = settings_layout();
    draw_sprite_ext(spr_setingsscreen, 0, lay.x, lay.y, lay.k, lay.k, 0, c_white, 1);
    // Строка ЗВУК.
    draw_sprite_ext(spr_setingssound, 0, lay.row_sound.x, lay.row_sound.y, lay.k, lay.k, 0, c_white, 1);
    settings_draw_arrows(lay.row_sound, lay.k);
    settings_draw_slider(lay.row_sound, global.set_sound, lay.k);
    // Строка СЕНСА.
    draw_sprite_ext(spr_setingsmousespeed, 0, lay.row_sensa.x, lay.row_sensa.y, lay.k, lay.k, 0, c_white, 1);
    settings_draw_arrows(lay.row_sensa, lay.k);
    settings_draw_slider(lay.row_sensa, global.set_sensa, lay.k);
    // Строка РАЗРЕШЕНИЕ: стрелки и текущее значение между ними.
    draw_sprite_ext(spr_setingsmonitor, 0, lay.row_res.x, lay.row_res.y, lay.k, lay.k, 0, c_white, 1);
    settings_draw_arrows(lay.row_res, lay.k);
    var res = global.set_res_list[global.set_resolution];
    var old_font = draw_get_font();
    var old_h = draw_get_halign();
    var old_v = draw_get_valign();
    draw_set_font(Rus);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_set_color(c_white);
    draw_text(lay.row_res.track.x + lay.row_res.track.w / 2,
        lay.row_res.y + lay.row_res.h / 2, string(res[0]) + " x " + string(res[1]));
    draw_set_font(old_font);
    draw_set_halign(old_h);
    draw_set_valign(old_v);
    // Кнопка закрытия (назад) справа сверху.
    var c = lay.close;
    var mx = device_mouse_x_to_gui(0);
    var my = device_mouse_y_to_gui(0);
    var cw = sprite_get_width(spr_btn_back) * lay.k;
    var ch = sprite_get_height(spr_btn_back) * lay.k;
    var csc = ui_in_rect(c) ? 1.06 : 1;
    draw_sprite_ext(spr_btn_back, 0,
        c.x + (c.w - cw * csc) / 2, c.y + (c.h - ch * csc) / 2,
        lay.k * csc, lay.k * csc, 0, c_white, 1);
}

// Клик по настройкам. Возвращает: 2 — нажата кнопка закрытия, 1 — клик поглощён, 0 — мимо экрана.
function settings_handle_click() {
    settings_init();
    var lay = settings_layout();
    if (ui_in_rect(lay.close)) return 2;
    var len = array_length(global.set_res_list);
    // ЗВУК: стрелки -1/+1, клик/перетаскивание по треку.
    if (ui_in_rect(lay.row_sound.left))  { global.set_sound = clamp(global.set_sound - 1, 0, 100); settings_apply(); return 1; }
    if (ui_in_rect(lay.row_sound.right)) { global.set_sound = clamp(global.set_sound + 1, 0, 100); settings_apply(); return 1; }
    if (ui_in_rect(lay.row_sound.track)) {
        global.set_sound = clamp(round((device_mouse_x_to_gui(0) - lay.row_sound.track.x) / lay.row_sound.track.w * 100), 0, 100);
        settings_apply(); return 1;
    }
    // СЕНСА.
    if (ui_in_rect(lay.row_sensa.left))  { global.set_sensa = clamp(global.set_sensa - 1, 0, 100); settings_apply(); return 1; }
    if (ui_in_rect(lay.row_sensa.right)) { global.set_sensa = clamp(global.set_sensa + 1, 0, 100); settings_apply(); return 1; }
    if (ui_in_rect(lay.row_sensa.track)) {
        global.set_sensa = clamp(round((device_mouse_x_to_gui(0) - lay.row_sensa.track.x) / lay.row_sensa.track.w * 100), 0, 100);
        settings_apply(); return 1;
    }
    // РАЗРЕШЕНИЕ: стрелки переключают варианты окна.
    if (ui_in_rect(lay.row_res.left))  { global.set_resolution = (global.set_resolution + len - 1) mod len; settings_apply(); return 1; }
    if (ui_in_rect(lay.row_res.right)) { global.set_resolution = (global.set_resolution + 1) mod len; settings_apply(); return 1; }
    // Клик внутри экрана поглощаем, чтобы не проваливался в игру.
    var scr = {x: lay.x, y: lay.y, w: sprite_get_width(spr_setingsscreen) * lay.k, h: sprite_get_height(spr_setingsscreen) * lay.k};
    if (ui_in_rect(scr)) return 1;
    return 0;
}

// Перетаскивание ползунка зажатой ЛКМ (вызывать из Step, пока открыты настройки).
function settings_step() {
    settings_init();
    if (!mouse_check_button(mb_left)) return;
    var lay = settings_layout();
    if (ui_in_rect(lay.row_sound.track)) {
        global.set_sound = clamp(round((device_mouse_x_to_gui(0) - lay.row_sound.track.x) / lay.row_sound.track.w * 100), 0, 100);
        settings_apply();
    }
    if (ui_in_rect(lay.row_sensa.track)) {
        global.set_sensa = clamp(round((device_mouse_x_to_gui(0) - lay.row_sensa.track.x) / lay.row_sensa.track.w * 100), 0, 100);
        settings_apply();
    }
}
