// Менеджер жителей: спавн от баланса, удаление лишних, назначение рабочих мест.
session=instance_find(obj_session_controller,0);
grid=instance_find(obj_grid_controller,0);
// Клетки центральной зоны (0) — жители не выходят в серые и боковые области.
walk_cells=[];
for(var i=0;i<array_length(grid.opened_cells);i++) {
    var c=grid.opened_cells[i];
    if(c.zone!=0)continue;
    var p=people_cell_point(c.col,c.row);
    array_push(walk_cells,[p[0],p[1],c.col,c.row]);
}
random_walk_cell=function(){
    return walk_cells[irandom(array_length(walk_cells)-1)];
};
random_walk_cell_near=function(_col,_row,_range){
    var near=[];
    for(var i=0;i<array_length(walk_cells);i++) {
        var c=walk_cells[i];
        if(abs(c[2]-_col)<=_range && abs(c[3]-_row)<=_range)array_push(near,c);
    }
    if(array_length(near)==0)return random_walk_cell();
    return near[irandom(array_length(near)-1)];
};
