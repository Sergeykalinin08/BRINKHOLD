// Макет игрового интерфейса. Все числа — из ui_layout_config()
// (scripts/layout_config.gml): меняешь координаты только там.
//
// Структура: ресурс-бар в левом верхнем углу, колонка кнопок дня/обороны
// слева по центру, декоративная панель в правом верхнем углу с ромбовыми
// кнопками (меню, сохранить, загрузить), панель строительства слева внизу.
function game_ui_layout() {
    var gui_w = display_get_gui_width();
    var gui_h = display_get_gui_height();
    var cfg = ui_layout_config();
    var total = cfg.btn_h_day + cfg.column_gap + cfg.btn_h_test + cfg.column_gap
        + cfg.btn_h_auto + cfg.column_gap + cfg.btn_h_train;
    var by = (gui_h - total) / 2;
    var lay = {};
    lay.day = {x: cfg.column_x, y: by, w: cfg.column_w, h: cfg.btn_h_day}; by += cfg.btn_h_day + cfg.column_gap;
    lay.test = {x: cfg.column_x, y: by, w: cfg.column_w, h: cfg.btn_h_test}; by += cfg.btn_h_test + cfg.column_gap;
    lay.auto = {x: cfg.column_x, y: by, w: cfg.column_w, h: cfg.btn_h_auto}; by += cfg.btn_h_auto + cfg.column_gap;
    lay.train = {x: cfg.column_x, y: by, w: cfg.column_w, h: cfg.btn_h_train}; by += cfg.btn_h_train;
    lay.col_x = cfg.column_x;
    lay.col_y = (gui_h - total) / 2;
    lay.col_w = cfg.column_w;
    lay.col_h = total;
    // Рамка колонки для проверки "курсор над интерфейсом".
    lay.column = {x: cfg.column_x - 10, y: lay.col_y - 10, w: cfg.column_w + 20, h: total + 20};
    // Ресурс-бар: левый верхний угол.
    lay.bar = {x: 0, y: 0, w: sprite_get_width(spr_resource_bar), h: sprite_get_height(spr_resource_bar)};
    // Декоративная панель: правый верхний угол.
    var dec_w = sprite_get_width(spr_panel_bg);
    var dec_h = sprite_get_height(spr_panel_bg);
    lay.panel = {x: gui_w - dec_w, y: 0, w: dec_w, h: dec_h};
    // Ромбовые кнопки на панели: центры ромбов внутри spr_panel_bg — из конфига.
    var rb = cfg.romb_size;
    lay.menu = {x: lay.panel.x + cfg.romb_menu_x - rb / 2, y: lay.panel.y + cfg.romb_menu_y - rb / 2, w: rb, h: rb};
    lay.save = {x: lay.panel.x + cfg.romb_save_x - rb / 2, y: lay.panel.y + cfg.romb_save_y - rb / 2, w: rb, h: rb};
    lay.load = {x: lay.panel.x + cfg.romb_load_x - rb / 2, y: lay.panel.y + cfg.romb_load_y - rb / 2, w: rb, h: rb};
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
