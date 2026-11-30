// Боевая система: защитники поселения, враги как отдельные юниты, линии обороны.
// Скорости атаки в ударах в секунду, дальность в пикселях, скорость ходьбы в пикселях за шаг.

// Защитники: ополченец, мечник, лучник. Спрайты-заглушки из spr_worker с оттенком.
function defender_stats(_kind) {
    if (_kind == "warrior") return {hp: 100, dmg: 16, rate: 0.5, range: 16, speed: 1.5};
    if (_kind == "archer") return {hp: 30, dmg: 12, rate: 0.4, range: 150, speed: 1.4};
    return {hp: 20, dmg: 4, rate: 0.6, range: 16, speed: 1.7};
}
function defender_look(_kind) {
    if (_kind == "warrior") return [spr_warrior114, c_white];
    if (_kind == "archer") return [spr_archer_115, c_white];
    return [spr_militiaman116, c_white];
}
// Враги: faction 1 — грибы, иначе слаймы. Все атакуют на расстоянии.
function enemy_stats(_faction, _tier) {
    if (_faction == 1) {
        var mh = [50, 120, 240], md = [1, 5, 12];
        return {hp: mh[_tier - 1], dmg: md[_tier - 1], rate: 0.4, range: 90, speed: 0.9 + 0.2 * _tier};
    }
    var sh = [20, 40, 90], sd = [6, 16, 25];
    return {hp: sh[_tier - 1], dmg: sd[_tier - 1], rate: _tier == 1 ? 0.5 : 0.4, range: 90, speed: 1.0 + 0.25 * _tier};
}
function enemy_look(_faction, _tier) {
    if (_faction == 1) return [spr_mushroomt1, spr_mushroomt2, spr_mushroomt3][_tier - 1];
    if (_faction == 0) return [spr_goblint1, spr_goblint2, spr_goblint3][_tier - 1];
    return [spr_slimet1, spr_slimet2, spr_slimet3][_tier - 1];
}
// Мировая точка -> дробные координаты клетки (обратно к people_cell_point).
function unit_cell_at(_x, _y) {
    var a = (_x - global.start_x) / (global.tile_width / 2);
    var b = (_y - global.start_y) / (global.tile_height / 2);
    return [(a + b) / 2, (b - a) / 2];
}
// Клетки линии обороны: голубые позиции и серая полоса наступления.
function unit_line_cells(_line) {
    var cells = [];
    var grid = instance_find(obj_grid_controller, 0);
    if (!instance_exists(grid)) return cells;
    for (var i = 0; i < array_length(grid.opened_cells); i++) {
        var c = grid.opened_cells[i];
        if ((c.zone == 2 || c.zone == 3) && day_line(c.col, c.row) == _line) {
            var p = people_cell_point(c.col, c.row);
            array_push(cells, [p[0], p[1], c.col, c.row]);
        }
    }
    return cells;
}
// Клетки отдыха защитника: серая полоса у леса (zone 3) его линии — область, где начинаются деревья.
function unit_rest_cells(_line) {
    var cells = [];
    var grid = instance_find(obj_grid_controller, 0);
    if (!instance_exists(grid)) return cells;
    for (var i = 0; i < array_length(grid.opened_cells); i++) {
        var c = grid.opened_cells[i];
        if (c.zone == 3 && day_line(c.col, c.row) == _line) {
            var p = people_cell_point(c.col, c.row);
            array_push(cells, [p[0], p[1], c.col, c.row]);
        }
    }
    if (array_length(cells) == 0) cells = unit_line_cells(_line);
    return cells;
}
// Линия по мировой точке: -1 если точка вне зон войск или линия недоступна в этой игре.
function unit_line_at(_x, _y) {    var grid = instance_find(obj_grid_controller, 0);
    if (!instance_exists(grid)) return -1;
    var cr = unit_cell_at(_x, _y);
    var key = world_key(floor(cr[0] + 0.5), floor(cr[1] + 0.5));
    if (!variable_struct_exists(grid.cell_map, key)) return -1;
    var cell = variable_struct_get(grid.cell_map, key);
    if (cell.zone != 2 && cell.zone != 3) return -1;
    var line = day_line(cell.col, cell.row);
    if (!day_line_active(line)) return -1;
    return line;
}
// Линии, по которым ещё идут враги (хотя бы одна соседняя локация не завершена).
// Неактивные в этой игре линии не возвращаются.
function unit_alive_lines() {
    var result = [];
    var campaign = instance_find(obj_campaign_controller, 0);
    for (var i = 0; i < 4; i++) {
        if (!day_line_active(i)) continue;
        var pair = day_neighbours(i);
        if (!instance_exists(campaign) || !campaign.corners[pair[0]].complete || !campaign.corners[pair[1]].complete) array_push(result, i);
    }
    if (array_length(result) == 0) result = day_active_lines();
    return result;
}
// Цель маршрута врагов — подножие ратуши.
function unit_city_point() {
    var hall = instance_find(obj_townhall_t1, 0);
    if (instance_exists(hall)) return [hall.x, hall.y + 40];
    return [global.start_x, global.start_y];
}
// Создать обученного защитника рядом со зданием и отправить на назначенную линию.
function unit_train(_kind, _building) {
    var line = -1;
    if (global.train_mode == "line") line = global.train_line;
    else {
        var lines = unit_alive_lines();
        line = lines[global.train_cycle mod array_length(lines)];
        global.train_cycle++;
    }
    var e = instance_create_depth(_building.x, _building.y + 12, 0, obj_defender);
    e.unit_setup(_kind);
    e.unit_goto_line(line);
    return e;
}
