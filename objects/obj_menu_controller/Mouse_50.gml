var lay = game_menu_layout();
var mx = device_mouse_x_to_gui(0);
var my = device_mouse_y_to_gui(0);
// Нажали на ползунок — начинаем тянуть его
var track_h = lay.area_h;
var knob_h = 46;
var knob_y = lay.area_y + (lay.max_scroll > 0 ? mod_scroll / lay.max_scroll : 0) * (track_h - knob_h);
if (mx >= lay.sb_x - 6 && mx <= lay.sb_x + lay.sb_w + 6 && my >= knob_y - 6 && my <= knob_y + knob_h + 6 && lay.max_scroll > 0) {
    drag_scroll = true;
    drag_start_y = my;
    drag_start_scroll = mod_scroll;
    exit;
}
// Нажали на список модификаций — прокрутка удержанием
if (mx >= lay.ox && mx <= lay.ox + lay.left_w && my >= lay.area_y && my <= lay.area_y + lay.area_h && lay.max_scroll > 0) {
    drag_list = true;
    drag_start_y = my;
    drag_start_scroll = mod_scroll;
}
