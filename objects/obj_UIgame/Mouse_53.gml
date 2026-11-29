var clock=instance_find(obj_day_controller,0);
if(instance_exists(clock) && clock.handle_click())exit;
var session = instance_find(obj_session_controller, 0);
if (instance_exists(session) && session.handle_click()) exit;
// Единственный маршрут ввода: строительство может поглотить клик.
var builder = instance_find(obj_build_controller, 0);
if (instance_exists(builder) && builder.build_handle_click()) exit;


var campaign=instance_find(obj_campaign_controller,0);
if(instance_exists(campaign) && campaign.handle_click())exit;

// Кнопки обороны поселения (левая колонка, по центру высоты экрана).
// Не срабатывают, пока открыты мини-меню или настройки.
var lay = game_ui_layout();
if (!global.settings_open && !global.mini_menu_open) {
    if (ui_in_rect(lay.auto)) {
        global.auto_lines = !global.auto_lines;
        show_debug_message(">>> Авто-линии: " + (global.auto_lines ? "ВКЛ" : "ВЫКЛ"));
        exit;
    }
    if (ui_in_rect(lay.train)) {
        if (global.train_mode == "line") { global.train_mode = "even"; global.pick_line = false; }
        else global.pick_line = true;
        show_debug_message(">>> Новые юниты: " + (global.pick_line ? "выбор линии" : global.train_mode));
        exit;
    }
}
// Координаты мыши в GUI для остальных проверок ниже.
var mx = device_mouse_x_to_gui(0);
var my = device_mouse_y_to_gui(0);
// Выбор главной линии для новых юнитов: клик по одной из четырёх линий.
if (global.pick_line && !global.settings_open && !global.mini_menu_open) {
    var line = unit_line_at(mouse_x, mouse_y);
    if (line >= 0) {
        global.train_line = line;
        global.train_mode = "line";
        global.pick_line = false;
        show_debug_message(">>> Главная линия: " + string(line));
        exit;
    }
}

/// Глобальная левая кнопка мыши - обработка интерфейса

if (global.settings_open) {
    var result = settings_handle_click();
    if (result == 2) {
        global.settings_open = false;
        show_debug_message(">>> ОКНО НАСТРОЕК ЗАКРЫТО");
    }
    exit;
}
// === 1. КНОПКА ОТКРЫТИЯ МИНИ-МЕНЮ (иконка паузы на экране) ===
if (mx >= global.ui_menu_x && mx <= global.ui_menu_x + global.ui_menu_w &&
    my >= global.ui_menu_y && my <= global.ui_menu_y + global.ui_menu_h) {
    global.mini_menu_open = !global.mini_menu_open;
    show_debug_message(">>> Меню: " + (global.mini_menu_open ? "ОТКРЫТО" : "ЗАКРЫТО"));
    exit;
}


// === 3. Обработка мини-меню ===
if (global.mini_menu_open) {
    var panel_w = 346;
    var panel_h = 512;
    var panel_x = (display_get_gui_width() - panel_w) / 2;
    var panel_y = (display_get_gui_height() - panel_h) / 2;
    
    var btn_w = 220;
    var btn_h = 50;
    var btn_x = panel_x + (panel_w - btn_w) / 2;
    
    var btn_y1 = panel_y + 80;  // ИГРАТЬ
    var btn_y2 = panel_y + 180; // НАСТРОЙКИ
    var btn_y3 = panel_y + 280; // МЕНЮ (главное меню)
    var btn_y4 = panel_y + 380; // ВЫХОД
    
    // Клик вне панели
    if (mx < panel_x || mx > panel_x + panel_w || my < panel_y || my > panel_y + panel_h) {
		show_debug_message(">>> ВЫХОД");
        global.mini_menu_open = false;
        exit;
    }
    
    // Кнопка ИГРАТЬ (продолжить)
    if (mx >= btn_x && mx <= btn_x + btn_w && my >= btn_y1 && my <= btn_y1 + btn_h) {
        show_debug_message(">>> ИГРАТЬ - продолжаем");
        global.mini_menu_open = false;
        exit;
    }
    
    // === КНОПКА НАСТРОЙКИ ===// === КНОПКА НАСТРОЙКИ ===
// === КНОПКА НАСТРОЙКИ ===
	if (mx >= btn_x && mx <= btn_x + btn_w &&
		my >= btn_y2 && my <= btn_y2 + btn_h) {
		global.settings_open = true;
		global.mini_menu_open = false;
		show_debug_message(">>> ОКНО НАСТРОЕК ОТКРЫТО");
		exit;
	}
    

    // Кнопка МЕНЮ: сохраняем игру и возвращаемся в главное меню.
    if (mx >= btn_x && mx <= btn_x + btn_w && my >= btn_y3 && my <= btn_y3 + btn_h) {
        show_debug_message(">>> В ГЛАВНОЕ МЕНЮ");
        global.mini_menu_open = false;
        global.settings_open = false;
        if (instance_exists(session)) session.save_game();
        global.current_screen = 0;
        room_goto(rm_menu);
        exit;
    }
    
    // Кнопка ВЫХОД
    if (mx >= btn_x && mx <= btn_x + btn_w && my >= btn_y4 && my <= btn_y4 + btn_h) {
        show_debug_message(">>> ВЫХОД");
        if (instance_exists(session)) session.save_game();
        game_end();
        exit;
    }
}
// Клик по карте не поглощён интерфейсом: начинаем выделение области защитников.
// Отпускание и выбор обрабатываются в Step (sel_active).
if (!global.pick_line) {
    sel_active = true;
    sel_x1 = mouse_x;
    sel_y1 = mouse_y;
    sel_x2 = mouse_x;
    sel_y2 = mouse_y;
}
