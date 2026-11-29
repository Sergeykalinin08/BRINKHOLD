if(global.settings_open || global.mini_menu_open || phase!="night")exit;
var dt=min(delta_time/1000000,0.1);
for(var i=0;i<array_length(campaign.waves);i++) {
    var w=campaign.waves[i];
    // Волна без состава (случайное вторжение): собираем отряд из её силы.
    if(!variable_struct_exists(w,"units") || !is_array(w.units)) {
        var faction=campaign.corners[w.corner].faction;
        var count=clamp(ceil(w.strength/day_enemy_cost(1)),1,12);
        w.units=[];
        for(var j=0;j<count;j++)array_push(w.units,{faction:faction,tier:1,count:1,hp:day_enemy_health(1),point:-1,delay:random(5)});
    }
    if(!variable_struct_exists(w,"t"))w.t=0;
    w.t+=dt;
    // Выпуск по одному юниту: случайные задержки до 5 секунд — толпа может выйти и сразу, и по одному.
    for(var j=array_length(w.units)-1;j>=0;j--) {
        var u=w.units[j];
        if(!variable_struct_exists(u,"delay"))u.delay=random(5);
        if(u.delay>w.t)continue;
        for(var n=0;n<u.count;n++) {
            var e=instance_create_depth(0,0,0,obj_enemy);
            // Спавн на самом конце линии, распределённый по всей её длине:
            // случайная клетка серой полосы (zone 3) линии волны.
            var spawn_cells = unit_rest_cells(w.corner);
            if (array_length(spawn_cells) > 0) {
                var c = spawn_cells[irandom(array_length(spawn_cells) - 1)];
                e.x = c[0] + irandom_range(-20, 20);
                e.y = c[1] + irandom_range(-10, 10);
            } else {
                e.x=global.start_x+(w.col-w.row)*global.tile_width/2+irandom_range(-24,24);
                e.y=global.start_y+(w.col+w.row)*global.tile_height/2+irandom_range(-12,12);
            }
            e.line = w.corner;
            e.enemy_setup(u.faction,u.tier);
            e.point_id=u.point;
        }
        array_delete(w.units,j,1);
    }
    if(array_length(w.units)==0)w.active=false;
}
if(global.population<1) {
    phase="defeat";plan=[];campaign.waves=[];
    session.notify_status("Все жители погибли. Забег завершён");session.save_game();
    exit;
}
var waves_left=array_length(campaign.waves);
if(waves_left>0) {
    waves_left=0;
    for(var i=0;i<array_length(campaign.waves);i++)if(array_length(campaign.waves[i].units)>0)waves_left++;
}
if(waves_left==0 && instance_number(obj_enemy)==0) {
    campaign.waves=[];nights++;begin_day(false);session.save_game();
}
