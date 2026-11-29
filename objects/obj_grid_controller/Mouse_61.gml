// Не двигаем мир, пока пользователь работает с модальным окном.
if (global.settings_open || global.mini_menu_open) {
    dragging = false;
    exit;
}
var old_w = camera_get_view_width(global.cam);
var old_h = camera_get_view_height(global.cam);
zoom_factor=1.1
if (zoom_factor != 1) {
    var mx = mouse_x;
    var my = mouse_y;

    var new_w = old_w * zoom_factor;
    var new_h = old_h * zoom_factor;

    if (new_w < 64 || new_h < 64 || new_w > 20000 || new_h > 20000) exit;
    var cam_x = camera_get_view_x(global.cam);
    var cam_y = camera_get_view_y(global.cam);

    var new_x = mx - (mx - cam_x) * zoom_factor;
    var new_y = my - (my - cam_y) * zoom_factor;

    camera_set_view_size(global.cam, new_w, new_h);
    camera_set_view_pos(global.cam, new_x, new_y);
}