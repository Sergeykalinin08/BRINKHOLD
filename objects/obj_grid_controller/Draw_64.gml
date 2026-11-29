var resource_font = draw_get_font();
draw_set_font(Rus);
// ==========================================
// ЧИСТЫЙ КОД DRAW GUI ДЛЯ obj_grid_controller
// Рисует ТОЛЬКО игру, ресурсы и меню.
// Настройки здесь НЕ РИСУЮТСЯ!
// ==========================================

var gui_mx = device_mouse_x_to_gui(0);
var gui_my = device_mouse_y_to_gui(0);

// === 1. БАР РЕСУРСОВ ===
var total_res = array_length(global.res_list);
var bar_sprite = spr_resource_bar;
var k = ui_scale();
var bar_w = sprite_get_width(bar_sprite) * k;
var bar_h = sprite_get_height(bar_sprite) * k;
// Бар ресурсов — в левом верхнем углу экрана.
var bar_x = 0;
var bar_y = 0;

draw_sprite_ext(bar_sprite, 0, bar_x, bar_y, k, k, 0, c_white, 1);

var cell_width = bar_w / total_res;
var cell_height = bar_h;
var orange_rect_w = 22 * k;
var orange_rect_h = 14 * k;
var orange_offset_x = 28 * k;
var orange_offset_y = 4 * k;
var icon_offset_x = 20 * k;
var icon_offset_y = 8 * k;

for (var i = 0; i < total_res; i++) {
    var res_data = global.res_list[i];
    var res_var_name = res_data[0];
    var res_name = res_data[1];
    var res_sprite = res_data[2];
    
    var cell_x = bar_x + i * cell_width;
    var cell_y = bar_y;
    
    if (res_sprite != noone && sprite_exists(res_sprite)) {
        draw_sprite_ext(res_sprite, 0, cell_x + icon_offset_x, cell_y + icon_offset_y, k, k, 0, c_white, 1);
    }
    
    var amount = variable_global_get(res_var_name);
    var orange_x = cell_x + orange_offset_x;
    var orange_y = cell_y + orange_offset_y;
    var amount_text = string(amount);
    var text_w = string_width(amount_text);
    var text_h = string_height(amount_text);
    var text_x = orange_x + (orange_rect_w - text_w) / 2;
    var text_y = orange_y + (orange_rect_h - text_h) / 2;
    
    draw_set_color(c_black);
    draw_text(text_x, text_y, amount_text);
    
    if (gui_mx >= cell_x && gui_mx <= cell_x + cell_width &&
        gui_my >= cell_y && gui_my <= cell_y + cell_height) {
        var tooltip_text = res_name + ": " + string(amount);
        draw_set_color(c_yellow);
        draw_text(cell_x + 5, cell_y + cell_height + 6, tooltip_text);
    }
}
draw_set_color(c_white);

// === РЕЙТИНГ ИГРОКА (за убийства) — спрайты-цифры spr_0..spr_9 ===
// Прижато к правому краю бара ресурсов.
var rating = variable_global_exists("player_rating") ? global.player_rating : 0;
var rating_str = string(rating);
var digit_w = sprite_get_width(spr_0) * k;
var digit_h = sprite_get_height(spr_0) * k;
var rating_x = bar_x + bar_w - 10 * k - string_length(rating_str) * digit_w;
var rating_y = bar_y + (bar_h - digit_h) / 2;
for (var ri = 1; ri <= string_length(rating_str); ri++) {
    var digit = real(string_char_at(rating_str, ri));
    draw_sprite_ext(asset_get_index("spr_" + string(digit)), 0,
        rating_x + (ri - 1) * digit_w, rating_y, k, k, 0, c_white, 1);
}

draw_set_font(resource_font);
