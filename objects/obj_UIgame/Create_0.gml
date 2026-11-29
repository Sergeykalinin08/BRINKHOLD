// Состояние интерфейса при входе в игровую комнату.
settings_init();
global.mini_menu_open = false;
global.settings_open = false;
// Оборона поселения: распределение новых юнитов и авто-линии.
global.train_mode = "even";
global.train_line = 0;
global.train_cycle = 0;
global.auto_lines = false;
global.pick_line = false;
global.ui_menu_x = 20;
global.ui_menu_y = 20;
global.ui_menu_w = 62;
global.ui_menu_h = 62;
if (!variable_global_exists("music_volume")) {
    global.music_volume = 1;
}
// Рейтинг игрока за убийства вражеских юнитов (T1 = 1, T2 = 2, T3 = 3).
if (!variable_global_exists("player_rating")) {
    global.player_rating = 0;
}
// Выделение области для перестановки защитников и балансировка авто-линий.
sel_active = false;
sel_x1 = 0; sel_y1 = 0; sel_x2 = 0; sel_y2 = 0;
auto_timer = 0;

