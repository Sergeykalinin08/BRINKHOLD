/// Инициализация бара ресурсов

// Позиция бара (внизу экрана)
bar_x = 0;
bar_y = room_height - 70;

// Размеры одной ячейки
slot_width = 64;
slot_height = 64;
slot_spacing = 4; // Расстояние между ячейками

// Массив иконок ресурсов (ПОРЯДОК ВАЖЕН!)
resource_icons = [
    spr_res_wood,       // 0 - Дерево
    spr_res_stone,      // 1 - Камень
    spr_res_iron,       // 2 - Железо (слиток)
    spr_res_iron_ore,   // 3 - Железная руда
    spr_res_gold,       // 4 - Золото
    spr_res_crystal,    // 5 - Кристалл
    spr_res_flour,      // 6 - Мука
    spr_res_berries,    // 7 - Ягоды
    spr_res_mushroom,      // 8 - Хлеб
    spr_res_mushroom,   // 9 - Гриб
    spr_res_water,      // 10 - Вода
    spr_res_apple,      // 11 - Яблоко
    spr_res_carrot,     // 12 - Морковка
    spr_res_cabbage     // 13 - Капуста
];

// Названия ресурсов (для подсказок)
resource_names = [
    "Дерево",
    "Камень",
    "Железо",
    "Железная руда",
    "Золото",
    "Кристалл",
    "Мука",
    "Ягоды",
    "Хлеб",
    "Гриб",
    "Вода",
    "Яблоко",
    "Морковка",
    "Капуста"
];

// Количество каждого ресурса (создаем массив из 14 нулей)
resource_amount = array_create(14, 0);

// Общее количество ресурсов
total_resources = 14;

// Начальные ресурсы для теста (можно удалить потом)
resource_amount[0] = 10;  // 10 дерева
resource_amount[1] = 5;   // 5 камня
resource_amount[3] = 3;   // 3 железной руды