if (initial_save_pending) {
    initial_save_pending = false;
    save_game();
}
if (keyboard_check_pressed(vk_f5)) save_game();
if (keyboard_check_pressed(vk_f9)) {
    if (!world_request_load()) notify_status("Нет исправного сохранения");
}
