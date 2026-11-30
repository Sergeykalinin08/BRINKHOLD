// Масштаб интерфейса: базовое разрешение 1920x1080. На меньших окнах
// весь UI пропорционально уменьшается (k < 1), на 1920 — нативный размер.
function ui_scale() {
    return display_get_gui_width() / 1920;
}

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
    var k = ui_scale();
    // Правая нижняя колонка кнопок: день, тест (убить врагов), авто-линии, новые юниты.
    // Размер берём из спрайта кнопки дня (все кнопки одного размера).
    var bw = sprite_get_width(spr_endday) * k;
    var bh = sprite_get_height(spr_endday) * k;
    var gap = cfg.right_btn_gap * k;
    var total = bh * 4 + gap * 3;
    var bx = gui_w - bw - cfg.right_btn_margin_x * k;
    var by0 = gui_h - total - cfg.right_btn_margin_bottom * k;
    var lay = {};
    lay.k = k;
    lay.day = {x: bx, y: by0, w: bw, h: bh};
    lay.test = {x: bx, y: by0 + (bh + gap), w: bw, h: bh};
    lay.auto = {x: bx, y: by0 + (bh + gap) * 2, w: bw, h: bh};
    lay.train = {x: bx, y: by0 + (bh + gap) * 3, w: bw, h: bh};
    // Рамка колонки для проверки "курсор над интерфейсом" и якоря текстов.
    lay.col_x = bx;
    lay.col_y = by0;
    lay.col_w = bw;
    lay.col_h = total;
    lay.column = {x: bx - 10 * k, y: by0 - 10 * k, w: bw + 20 * k, h: total + 20 * k};
    // Ресурс-бар: левый верхний угол.
    lay.bar = {x: 0, y: 0, w: sprite_get_width(spr_resource_bar) * k, h: sprite_get_height(spr_resource_bar) * k};
    // Декоративная панель: правый верхний угол.
    var dec_w = sprite_get_width(spr_panel_bg) * k;
    var dec_h = sprite_get_height(spr_panel_bg) * k;
    lay.panel = {x: gui_w - dec_w, y: 0, w: dec_w, h: dec_h};
    // Ромбовые кнопки на панели: центры ромбов внутри spr_panel_bg — из конфига.
    var rb = cfg.romb_size * k;
    lay.menu = {x: lay.panel.x + cfg.romb_menu_x * k - rb / 2, y: lay.panel.y + cfg.romb_menu_y * k - rb / 2, w: rb, h: rb};
    lay.save = {x: lay.panel.x + cfg.romb_save_x * k - rb / 2, y: lay.panel.y + cfg.romb_save_y * k - rb / 2, w: rb, h: rb};
    lay.load = {x: lay.panel.x + cfg.romb_load_x * k - rb / 2, y: lay.panel.y + cfg.romb_load_y * k - rb / 2, w: rb, h: rb};
    // Слот счётчика рейтинга на панели (центр слота, масштаб k).
    lay.rating = {cx: lay.panel.x + cfg.rating_slot_x * k, cy: lay.panel.y + cfg.rating_slot_y * k};
    return lay;
}

// Наведение курсора на прямоугольник (GUI-координаты).
function ui_in_rect(_r) {
    var mx = device_mouse_x_to_gui(0);
    var my = device_mouse_y_to_gui(0);
    return mx >= _r.x && mx <= _r.x + _r.w && my >= _r.y && my <= _r.y + _r.h;
}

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
// _blend — оттенок неактивной кнопки (по умолчанию c_white).
function ui_draw_sprite_btn(_spr, _r) {
    var _blend = argument_count > 2 ? argument[2] : c_white;
    var k = ui_scale();
    var hovered = ui_in_rect(_r);
    var sc = (hovered ? 1.06 : 1) * k;
    var w = sprite_get_width(_spr) * sc;
    var h = sprite_get_height(_spr) * sc;
    var bx = _r.x + (_r.w - w) / 2;
    var by = _r.y + (_r.h - h) / 2;
    draw_sprite_ext(_spr, 0, bx, by, sc, sc, 0, _blend, 1);
    return hovered;
}
