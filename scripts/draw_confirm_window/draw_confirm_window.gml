function draw_confirm_window(_msg, _x, _y) {
    // Если позиция не задана, центрируем
    if (_x == -1) {
        _x = (window_get_width() - global.confirm_bg_width) / 2;
    }
    if (_y == -1) {
        _y = (window_get_height() - global.confirm_bg_height) / 2;
    }

    // Рисуем фон плашки
    draw_sprite(global.spr_confirm_bg, 0, _x, _y);

    // Текст вопроса по центру фона
    draw_set_color(c_white);
    var _text_width = string_width(_msg);
    var _text_x = _x + (global.confirm_bg_width - _text_width) / 2;
    var _text_y = _y + 20;
    draw_text(_text_x, _text_y, _msg);

    // Позиции кнопок
    var _total_btn_width = global.confirm_da_width + global.confirm_net_width + global.confirm_btn_spacing;
    var _btn_start_x = _x + (global.confirm_bg_width - _total_btn_width) / 2;
    var _btn_y = _y + global.confirm_bg_height - global.confirm_da_height - 15;

    // Кнопка ДА
    var _da_x = _btn_start_x;
    draw_sprite(global.spr_confirm_da, 0, _da_x, _btn_y);

    // Кнопка НЕТ
    var _net_x = _btn_start_x + global.confirm_da_width + global.confirm_btn_spacing;
    draw_sprite(global.spr_confirm_net, 0, _net_x, _btn_y);

    // Сохраняем координаты для обработки кликов
    global.ui_conf_x = _x;
    global.ui_conf_y = _y;
    global.ui_conf_btn_da_x = _da_x;
    global.ui_conf_btn_net_x = _net_x;
    global.ui_conf_btn_y = _btn_y;
    global.ui_conf_btn_da_w = global.confirm_da_width;
    global.ui_conf_btn_da_h = global.confirm_da_height;
    global.ui_conf_btn_net_w = global.confirm_net_width;
    global.ui_conf_btn_net_h = global.confirm_net_height;

    draw_set_color(c_white);
}