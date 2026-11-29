/// Тестовое добавление ресурсов по клавишам
// Нажмите цифры 1-9 и 0 чтобы добавлять ресурсы

if (keyboard_check_pressed(vk_1)) { resource_amount[0] += 1; }   // Дерево
if (keyboard_check_pressed(vk_2)) { resource_amount[1] += 1; }   // Камень
if (keyboard_check_pressed(vk_3)) { resource_amount[2] += 1; }   // Железо
if (keyboard_check_pressed(vk_4)) { resource_amount[3] += 1; }   // Железная руда
if (keyboard_check_pressed(vk_5)) { resource_amount[4] += 1; }   // Золото
if (keyboard_check_pressed(vk_6)) { resource_amount[5] += 1; }   // Кристалл
if (keyboard_check_pressed(vk_7)) { resource_amount[6] += 1; }   // Мука
if (keyboard_check_pressed(vk_8)) { resource_amount[7] += 1; }   // Ягоды
if (keyboard_check_pressed(vk_9)) { resource_amount[8] += 1; }   // Хлеб
if (keyboard_check_pressed(vk_0)) { resource_amount[9] += 1; }   // Гриб

// Дополнительные клавиши для остальных ресурсов
if (keyboard_check_pressed(ord("Q"))) { resource_amount[10] += 1; }  // Вода
if (keyboard_check_pressed(ord("W"))) { resource_amount[11] += 1; }  // Яблоко
if (keyboard_check_pressed(ord("E"))) { resource_amount[12] += 1; }  // Морковка
if (keyboard_check_pressed(ord("R"))) { resource_amount[13] += 1; }  // Капуста