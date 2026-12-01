global.current_screen = 0;
global.difficulty = 5;
global.mod_res_level = 0;
global.mod_enemy_level = 0;
global.mod_map_level = 0;
menu_message = "";
// Настройки: значения по умолчанию и применение к окну/звуку.
settings_init();
settings_apply();
// Bonuses of modifications, index = level 0..5 (0 = off)
mod_res_wood = [0, 50, 100, 150, 200, 250];
mod_res_stone = [0, 15, 30, 45, 60, 75];
mod_enemy_points = [0, 5, 10, 15, 20, 25];
// State of the game menu
mod_scroll = 0;
drag_scroll = false;
drag_list = false;
drag_start_y = 0;
drag_start_scroll = 0;
hover_diff = 0;
hover_time = 0;
hover_mod_kind = 0; // 0 none, 1 resources, 2 enemies
hover_mod_lvl = 0;
hover_mod_time = 0;

menu_layout = function() {
    var gui_w = display_get_gui_width();
    var gui_h = display_get_gui_height();
    var k = ui_scale();
    var panel_w = min(384 * k, gui_w * 0.3);
    var bx = (panel_w - 280 * k) / 2;
    return {
        k: k,
        panel_w: panel_w,
        play:  {x: bx, y: 70 * k,  w: 280 * k, h: 60 * k},
        load:  {x: (panel_w - 312 * k) / 2, y: 160 * k, w: 312 * k, h: 60 * k},
        settings: {x: bx, y: gui_h - 190 * k, w: 280 * k, h: 60 * k},
        exit:  {x: bx, y: gui_h - 110 * k, w: 280 * k, h: 60 * k},
        back:  {x: (panel_w - 45 * k) / 2, y: gui_h - 80 * k, w: 45 * k, h: 45 * k},
        list_x: panel_w + 40 * k,
        list_w: gui_w - panel_w - 80 * k,
        list_y: 60 * k
    };
};

// Layout of the new game screen, all coordinates inside spr_gamemenu (1414x994).
// The game menu opens on the right, next to the main menu panel on the left.
game_menu_layout = function() {
    var gui_w = display_get_gui_width();
    var gui_h = display_get_gui_height();
    var k = ui_scale();
    var panel_w = min(384 * k, gui_w * 0.3);
    var region_w = gui_w - panel_w;
    var kx = k; // весь макет — в масштабе от 1920x1080
    var ky = k;
    var row_scale = kx; // mod row sprites are 890 wide
    var row_h = 110 * ky;
    var content_h = 110 * ky * 3 + 50 * ky;
    var area_y = 330 * ky;
    var area_h = 640 * ky;
    return {
        kx: kx,
        ky: ky,
        ox: panel_w,
        left_w: 890 * kx,
        area_y: area_y,
        area_h: area_h,
        row_scale: row_scale,
        row_h: row_h,
        row_step: 160 * ky,
        row_y0: 397 * ky,
        content_h: content_h,
        max_scroll: max(0, content_h - area_h),
        // difficulty circles (positions from spr_gamemenu)
        diff_y: 145 * ky,
        diff_x: 145 * kx,
        diff_gap: 87 * kx,
        diff_r: 30 * min(kx, ky),
        // scrollbar track (polzunok is at x ~910 in the sprite)
        sb_x: panel_w + 908 * kx,
        sb_w: 20 * kx,
        // info panel
        info_x: panel_w + 990 * kx,
        info_y: 140 * ky,
        info_w: 380 * kx,
        info_h: 810 * ky,
        // buttons
        close: {x: panel_w + 1367, y: 7, w: 45, h: 45}
    };
};

// Position of a modification row: mkind 1 = resources, 2 = enemies, 3 = map (with scroll)
mod_row_rect = function(L, mkind) {
    var ry = L.row_y0 + (mkind - 1) * L.row_step - mod_scroll;
    return {x: L.ox, y: ry, w: L.left_w - 40, h: L.row_h,
        visible: ry + L.row_h > L.area_y && ry < L.area_y + L.area_h};
};

// Число кружков уровня у модификации: у карты (3) — 4, у остальных — 5.
mod_row_circles = function(_kind) { return _kind == 3 ? 4 : 5; };
// Спрайт строки модификации.
mod_row_sprite = function(_kind) {
    return _kind == 1 ? spr_modificresurs : (_kind == 2 ? spr_modificenemy : spr_modificmap);
};
// Выбранный уровень модификации.
mod_row_level = function(_kind) {
    return _kind == 1 ? global.mod_res_level : (_kind == 2 ? global.mod_enemy_level : global.mod_map_level);
};
mod_row_set_level = function(_kind, _lvl) {
    if (_kind == 1) global.mod_res_level = _lvl;
    else if (_kind == 2) global.mod_enemy_level = _lvl;
    else global.mod_map_level = _lvl;
};

// Level circles inside a modification row (positions из арта строки:
// центры кругов в спрайте 890x110 — x 167 + n*86, радиус 30).
mod_lvl_circle = function(rw, n, L) {
    return {x: L.ox + (167 + n * 86) * L.kx, y: rw.y + rw.h / 2, r: 30 * min(L.kx, L.ky)};
};
