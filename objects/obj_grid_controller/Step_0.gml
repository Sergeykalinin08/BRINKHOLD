// Не двигаем мир, пока пользователь работает с модальным окном.
if (global.settings_open || global.mini_menu_open) {
    dragging = false;
    exit;
}
// === ПЕРЕТАСКИВАНИЕ КАМЕРЫ (ПРАВАЯ КНОПКА МЫШИ) ===
if (mouse_check_button_pressed(mb_right)) {
    dragging = true;
    last_mx = window_mouse_get_x();
    last_my = window_mouse_get_y();
}

if (mouse_check_button_released(mb_right)) {
    dragging = false;
}

if (dragging) {
    var mx = window_mouse_get_x();
    var my = window_mouse_get_y();
    var dx = mx - last_mx;
    var dy = my - last_my;

    var scale_x = camera_get_view_width(global.cam) / window_get_width();
    var scale_y = camera_get_view_height(global.cam) / window_get_height();

    var sens = (variable_global_exists("set_sensa") ? global.set_sensa : 50) / 50;
    camera_set_view_pos(global.cam, camera_get_view_x(global.cam) - dx * scale_x * sens, camera_get_view_y(global.cam) - dy * scale_y * sens);

    last_mx = mx;
    last_my = my;
}