if (keyboard_check_pressed(vk_escape)) {
    if (build_selected >= 0) build_cancel();
}
// Наведение на слоты панели строительства (подсказка после 0.5 секунды).
if (!global.settings_open && !global.mini_menu_open) {
    var panel = build_panel_layout();
    var hov = build_panel_hit(panel, device_mouse_x_to_gui(0), device_mouse_y_to_gui(0));
    if (hov == hover_build) {
        if (hov >= 0) hover_build_time++;
    } else {
        hover_build = hov;
        hover_build_time = 0;
    }
} else {
    hover_build = -1;
    hover_build_time = 0;
}
build_update();
