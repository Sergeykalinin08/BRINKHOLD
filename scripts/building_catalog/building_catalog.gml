// Объект, название, дерево, камень, основание, кнопка, описание.
// Порядок = порядок слотов на панели строительства (слева направо).
function building_catalog() {
return [
 [obj_home_t1,"Дом",10,0,1,"spr_btnhouse","Создает в день 1 жителя"],
 [obj_lumber_t1,"Лесопилка",20,0,1,"spr_btnlumber","+20 дерева в день (нужен житель)"],
 [obj_mine_t1,"Шахта",40,0,1,"spr_btnmine","+15 камня в день (нужен житель)"],
 [obj_bakery_t1,"Пекарня",15,0,1,"spr_btnbakery","5 муки + 2 воды -> 3 хлеба в день"],
 [obj_market_t1,"Рынок",40,0,2,"spr_btnmarket","Только модель. Обмен появится позже"],
 [obj_tradeTent_t1,"Торговая палатка",15,0,1,"spr_marketstall","Только модель. Торговля появится позже"],
 [obj_forge_t1,"Кузница",30,0,2,"spr_btnforge","4 железной руды -> 2 слитка в день"],
 [obj_storage_t1,"Склад",20,0,2,"spr_btnwarehouse","+100 вместимости каждого материала"],
 [obj_university_t1,"Университет",100,0,2,"spr_btnuniversity","Только модель. Технологии Т2 появятся позже"],
 [obj_barracks_t1,"Казармы",50,0,2,"spr_btnbarracks","Тренирует от 1 до 2 юнитов в день за 1 жителя"],
 [obj_tower_t1,"Лучница",60,0,2,"spr_btnarchers","Тренирует от 0.5 до 0.8 юнитов в день за жителя"],
 [obj_mansion_t1,"Особняк",80,0,2,"spr_btnmansion","+2 золота и 0.2-0.4 ополченца в день"]
];
}

// --- Панель строительства ---
// Фон spr_panelbuild закреплён слева снизу; поверх него рисуются иконки зданий.
// Сетка слотов под иконки 66x66; метрики — из ui_layout_config().
function build_panel_metrics() {
    var cfg = ui_layout_config();
    var k = ui_scale();
    return {margin_x: cfg.build_margin_x * k, pitch: cfg.build_pitch * k, icon: cfg.build_icon * k};
}

function build_panel_layout() {
    var gui_h = display_get_gui_height();
    var k = ui_scale();
    var w = sprite_get_width(spr_panelbuild) * k;
    var h = sprite_get_height(spr_panelbuild) * k;
    var m = build_panel_metrics();
    var lay = {x: 0, y: gui_h - h, w: w, h: h, slots: []};
    var sy = lay.y + (h - m.icon) / 2;
    for (var i = 0; i < 12; i++) {
        var sx = lay.x + m.margin_x + i * m.pitch;
        array_push(lay.slots, {x: sx, y: sy, w: m.icon, h: m.icon,
            cx: sx + m.icon / 2, cy: sy + m.icon / 2});
    }
    return lay;
}

// Индекс слота под курсором (-1 — мимо).
function build_panel_hit(_lay, _mx, _my) {
    for (var i = 0; i < array_length(_lay.slots); i++) {
        var s = _lay.slots[i];
        if (_mx >= s.x && _mx <= s.x + s.w && _my >= s.y && _my <= s.y + s.h) return i;
    }
    return -1;
}
