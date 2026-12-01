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
// Оранжевое окно количества в арте ячейки (интерьер рамки справа от иконки).
var orange_rect_w = 28 * k;
var orange_rect_h = 14 * k;
var orange_offset_x = 52 * k;
var orange_offset_y = 5 * k;
var icon_offset_x = 6 * k;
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
    // Количество — спрайты-цифры spr_0res..spr_9res (нативный размер),
    // по центру оранжевого окна справа от иконки, зазор между цифрами 3 px.
    var amount_text = string(amount);
    var dw = sprite_get_width(spr_0res) * k;
    var dh = sprite_get_height(spr_0res) * k;
    var dgap = 3 * k;
    var orange_x = cell_x + orange_offset_x;
    var orange_y = cell_y + orange_offset_y;
    var n = string_length(amount_text);
    var digits_w = n * dw + (n - 1) * dgap;
    var digits_x = orange_x + (orange_rect_w - digits_w) / 2;
    var digits_y = orange_y + (orange_rect_h - dh) / 2;
    for (var di = 1; di <= n; di++) {
        var dchar = string_char_at(amount_text, di);
        draw_sprite_ext(asset_get_index("spr_" + dchar + "res"), 0,
            digits_x + (di - 1) * (dw + dgap), digits_y, k, k, 0, c_white, 1);
    }
    
    if (gui_mx >= cell_x && gui_mx <= cell_x + cell_width &&
        gui_my >= cell_y && gui_my <= cell_y + cell_height) {
        var tooltip_text = res_name + ": " + string(amount);
        draw_set_color(c_yellow);
        draw_text(cell_x + 5, cell_y + cell_height + 6, tooltip_text);
    }
}
draw_set_color(c_white);

draw_set_font(resource_font);
