// Макет игрового интерфейса: ресурс-бар в левом верхнем углу,
// колонка кнопок дня/обороны слева по центру, декоративная панель
// в правом верхнем углу с ромбовыми кнопками (меню, сохранить, загрузить),
// панель строительства слева внизу.
function game_ui_layout() {
    var gui_w = display_get_gui_width();
    var gui_h = display_get_gui_height();
    var x0 = 20;
    var col_w = 170;
    var h_day = 44, h_test = 42, h_auto = 42, h_train = 42;
    var total = h_day + 8 + h_test + 8 + h_auto + 8 + h_train;
    var by = (gui_h - total) / 2;
    var lay = {};
    lay.day = {x: x0, y: by, w: col_w, h: h_day}; by += h_day + 8;
    lay.test = {x: x0, y: by, w: col_w, h: h_test}; by += h_test + 8;
    lay.auto = {x: x0, y: by, w: col_w, h: h_auto}; by += h_auto + 8;
    lay.train = {x: x0, y: by, w: col_w, h: h_train}; by += h_train;
    lay.col_x = x0;
    lay.col_y = (gui_h - total) / 2;
    lay.col_w = col_w;
    lay.col_h = total;
    // Рамка колонки для проверки "курсор над интерфейсом".
    lay.column = {x: x0 - 10, y: lay.col_y - 10, w: col_w + 20, h: total + 20};
    // Ресурс-бар: левый верхний угол.
    lay.bar = {x: 0, y: 0, w: sprite_get_width(spr_resource_bar), h: sprite_get_height(spr_resource_bar)};
    // Декоративная панель: правый верхний угол.
    var dec_w = sprite_get_width(spr_panel_bg);
    var dec_h = sprite_get_height(spr_panel_bg);
    lay.panel = {x: gui_w - dec_w, y: 0, w: dec_w, h: dec_h};
    // Три ромбовые кнопки на панели справа вверху: меню (верхний ромб),
    // сохранить (левый), загрузить (правый). Центры ромбов внутри spr_panel_bg;
    // при замене арта панели правь координаты здесь.
    var rb = 62;
    lay.menu = {x: lay.panel.x + 240 - rb / 2, y: lay.panel.y + 60 - rb / 2, w: rb, h: rb};
    lay.save = {x: lay.panel.x + 200 - rb / 2, y: lay.panel.y + 100 - rb / 2, w: rb, h: rb};
    lay.load = {x: lay.panel.x + 280 - rb / 2, y: lay.panel.y + 100 - rb / 2, w: rb, h: rb};
    return lay;
}

// Наведение курсора на прямоугольник (GUI-координаты).
function ui_in_rect(_r) {
    var mx = device_mouse_x_to_gui(0);
    var my = device_mouse_y_to_gui(0);
    return mx >= _r.x && mx <= _r.x + _r.w && my >= _r.y && my <= _r.y + _r.h;
}

// Кнопка-прямоугольник с анимацией наведения как в главном меню (масштаб 1.06).
function ui_draw_game_btn(_r, _color, _text) {
    var hovered = ui_in_rect(_r);
    var sc = hovered ? 1.06 : 1;
    var w = _r.w * sc, h = _r.h * sc;
    var bx = _r.x + (_r.w - w) / 2;
    var by = _r.y + (_r.h - h) / 2;
    draw_set_color(_color);
    draw_roundrect(bx, by, bx + w, by + h, false);
    draw_set_color(c_white);
    var old_h = draw_get_halign();
    var old_v = draw_get_valign();
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_text(_r.x + _r.w / 2, _r.y + _r.h / 2, _text);
    draw_set_halign(old_h);
    draw_set_valign(old_v);
    return hovered;
}

// Спрайт-кнопка с анимацией наведения как в главном меню (масштаб 1.06).
function ui_draw_sprite_btn(_spr, _r) {
    var hovered = ui_in_rect(_r);
    var sc = hovered ? 1.06 : 1;
    var w = _r.w * sc, h = _r.h * sc;
    var bx = _r.x + (_r.w - w) / 2;
    var by = _r.y + (_r.h - h) / 2;
    draw_sprite_ext(_spr, 0, bx, by, sc, sc, 0, c_white, 1);
    return hovered;
}
