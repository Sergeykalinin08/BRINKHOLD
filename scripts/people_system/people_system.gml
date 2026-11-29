// Система жителей: спавн от баланса, рабочие места, резерв военнообязанных.
// Дом, склад, ратуша и особняк работают без жителей, остальным нужен 1 работник.
function people_needs_worker(_object) {
    return _object==obj_barracks_t1 || _object==obj_tower_t1 || _object==obj_market_t1
        || _object==obj_tradeTent_t1 || _object==obj_forge_t1 || _object==obj_bakery_t1
        || _object==obj_university_t1 || _object==obj_lumber_t1 || _object==obj_mine_t1;
}
// Мирные жители на карте: 70% баланса, 1 целая единица баланса = 1 житель на карте.
function people_civilians() { return floor(max(0, global.population) * 0.7); }
// Военнообязанные 30% остаются в резерве и на карту не выходят.
function people_military() { return floor(max(0, global.population) * 0.3); }
// Центр клетки в мировых координатах.
function people_cell_point(_col, _row) {
    return [global.start_x + (_col - _row) * global.tile_width / 2,
        global.start_y + (_col + _row) * global.tile_height / 2];
}
