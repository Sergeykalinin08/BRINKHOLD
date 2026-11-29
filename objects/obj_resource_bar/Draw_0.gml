/// Отрисовка бара ресурсов

// Вычисляем общую ширину бара
var total_width = (slot_width + slot_spacing) * total_resources - slot_spacing;

// Рисуем темный фон всего бара
draw_rectangle_color(bar_x - 5, bar_y - 5, 
                     bar_x + total_width + 5, bar_y + slot_height + 5, 
                     c_black, c_black, c_black, c_black, false);

// Рисуем рамку
draw_rectangle(bar_x - 5, bar_y - 5, 
               bar_x + total_width + 5, bar_y + slot_height + 5, 
               true);

// Рисуем каждую ячейку ресурса
for (var i = 0; i < total_resources; i++) {
    var slot_x = bar_x + i * (slot_width + slot_spacing);
    
    // Фон ячейки (темно-серый)
    draw_rectangle_color(slot_x, bar_y, 
                         slot_x + slot_width, bar_y + slot_height, 
                         c_dkgray, c_dkgray, c_dkgray, c_dkgray, false);
    
    // Рамка ячейки
    draw_rectangle(slot_x, bar_y, 
                   slot_x + slot_width, bar_y + slot_height, 
                   true);
    
    // Рисуем иконку ресурса (если спрайт существует)
    if (sprite_exists(resource_icons[i])) {
        // Центрируем иконку в ячейке
        var icon_w = sprite_get_width(resource_icons[i]);
        var icon_h = sprite_get_height(resource_icons[i]);
        var icon_x = slot_x + (slot_width - icon_w) / 2;
        var icon_y = bar_y + (slot_height - icon_h) / 2 - 8; // Чуть выше центра
        
        draw_sprite(resource_icons[i], 0, icon_x, icon_y);
    }
    
    // Рисуем количество ресурса
    if (resource_amount[i] > 0) {
        // Черная обводка текста для читаемости
        draw_set_color(c_black);
        draw_text(slot_x + 2, bar_y + slot_height - 18, string(resource_amount[i]));
        draw_text(slot_x + 4, bar_y + slot_height - 18, string(resource_amount[i]));
        
        // Белый текст
        draw_set_color(c_white);
        draw_text(slot_x + 3, bar_y + slot_height - 19, string(resource_amount[i]));
    }
    
    // Рисуем название при наведении мыши
    if (mouse_x >= slot_x && mouse_x <= slot_x + slot_width &&
        mouse_y >= bar_y && mouse_y <= bar_y + slot_height) {
        draw_set_color(c_yellow);
        draw_text(slot_x, bar_y - 20, resource_names[i]);
    }
}

// Сброс цвета
draw_set_color(c_white);