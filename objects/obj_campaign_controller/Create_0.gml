grid=instance_find(obj_grid_controller,0);
session=instance_find(obj_session_controller,0);
corners=[]; points=[]; deployed=[]; waves=[];
reserve=30;archers=0;deploy_kind="militia"; artifacts=0; special=0; battle=undefined;
selected=-1; deploy_mode=false; autosave=0;
randomise();
// Стороны атаки. Сложность даёт количество (1,1,2,3,4), модификация «Карта»
// важнее: её уровень (1..4) задаёт число сторон, выбранных наугад.
var side_count = day_side_count(global.difficulty);
if (variable_global_exists("mod_map_level") && global.mod_map_level >= 1) side_count = global.mod_map_level;
var pool = [0, 1, 2, 3];
for (var i = 0; i < 16; i++) { var a = irandom(3); var b = irandom(3); var t = pool[a]; pool[a] = pool[b]; pool[b] = t; }
global.active_lines = array_create(side_count, 0);
for (var i = 0; i < side_count; i++) global.active_lines[i] = pool[i];
array_sort(global.active_lines, true);
// Линия — граница пары соседних локаций. Если линии нет в игре, обе соседние
// локации должны быть одного биома: объединяем пары по неактивным линиям.
var parent = [0, 1, 2, 3];
for (var l = 0; l < 4; l++) {
    if (day_line_active(l)) continue;
    var pair = day_neighbours(l);
    var pa = parent[pair[0]]; var pb = parent[pair[1]];
    for (var c = 0; c < 4; c++) if (parent[c] == pb) parent[c] = pa;
}
var group_faction = [-1, -1, -1, -1];
// Группы по порядку первого появления: стараемся дать каждой новой группе ещё
// не использованный биом — как раньше, на карте всегда присутствуют все биомы,
// сколько групп позволяет (объединённые закрытыми линиями локации — одна группа).
var order = [];
for (var c = 0; c < 4; c++) {
    var has = false;
    for (var j = 0; j < array_length(order); j++) if (order[j] == parent[c]) has = true;
    if (!has) array_push(order, parent[c]);
}
var used = {};
for (var i = 0; i < array_length(order); i++) {
    var unused = [];
    for (var f = 0; f < 3; f++) if (!variable_struct_exists(used, string(f))) array_push(unused, f);
    var pick = array_length(unused) > 0 ? unused[irandom(array_length(unused) - 1)] : irandom(2);
    group_faction[order[i]] = pick;
    variable_struct_set(used, string(pick), true);
}
for (var c = 0; c < 4; c++) {
    array_push(corners, {faction: group_faction[parent[c]], level: 1, complete: false, timer: 35 + c * 15});
}
var layout=campaign_layout();
// Каждый связный цветной участок схемы — одна точка, а не десятки кнопок.
var visited={};
for(var sector_pass=0;sector_pass<2;sector_pass++)
for(var i=0;i<array_length(layout);i++) {
    var cell=layout[i]; var kind=cell[2];
    if((campaign_corner(cell[0],cell[1])<2?0:1)!=sector_pass)continue;
    if(kind!=7 && kind!=8 && kind!=9 && kind!=11) continue;
    var key=world_key(cell[0],cell[1]);
    if(variable_struct_exists(visited,key)) continue;
    var queue=[[cell[0],cell[1]]]; var head=0; var sx=0; var sy=0;
    variable_struct_set(visited,key,true);
    while(head<array_length(queue)) {
        var at=queue[head++]; sx+=at[0];sy+=at[1];
        var dirs=[[1,0],[-1,0],[0,1],[0,-1]];
        for(var d=0;d<4;d++) {
            var col=at[0]+dirs[d][0];var row=at[1]+dirs[d][1];var k=world_key(col,row);
            if(variable_struct_exists(visited,k) || !variable_struct_exists(grid.zone_map,k)) continue;
            if(variable_struct_get(grid.zone_map,k)!=kind) continue;
            variable_struct_set(visited,k,true);array_push(queue,[col,row]);
        }
    }
    var centre=queue[0];var best=1000000;
    for(var j=0;j<array_length(queue);j++) {
        var dist=abs(queue[j][0]-sx/array_length(queue))+abs(queue[j][1]-sy/array_length(queue));
        if(dist<best){best=dist;centre=queue[j];}
    }
    var sum=centre[0]+centre[1]+52;
    var corner=campaign_corner(centre[0],centre[1]);
    var distance=max(abs(centre[0]+centre[1]-map_layout_config().lane_mid_sum),abs(centre[0]-centre[1]));
    var near=71-distance;
    var tier=kind==7?1:(kind==8?2:(kind==9?3:(near>=30?1:(near>=18?2:3))));
    array_push(points,{id:array_length(points),col:centre[0],row:centre[1],corner:corner,tier:tier,kind:kind,cleared:false,
        taken:false,spawn_line:-1,group:[],kills:0,total_units:0,reward_total:0,reward_given:0,fight_level:1});
}

bonus = function(_corner,_tier) {
    var total=0;
    for(var i=0;i<array_length(points);i++) if(points[i].corner==_corner && points[i].tier==_tier && points[i].kind==11 && !points[i].cleared) total+=2;
    return total;
};
strength = function(_point) {
    return (_point.kind==11?5:10)+_point.tier*5+global.difficulty+(variable_global_exists("mod_enemy_points_bonus")?global.mod_enemy_points_bonus:0)+corners[_point.corner].faction*2+bonus(_point.corner,_point.tier);
};
army_at = function(_corner) {
    var total=0;for(var i=0;i<array_length(deployed);i++) if(campaign_corner(deployed[i].col,deployed[i].row)==_corner) total+=deployed[i].count;
    return total;
};
army_power_at=function(_corner) {
 var total=0;for(var i=0;i<array_length(deployed);i++)if(campaign_corner(deployed[i].col,deployed[i].row)==_corner) {
  var archer=variable_struct_exists(deployed[i],"kind") && deployed[i].kind=="archer";
  total+=deployed[i].count*(archer?5:3);
 }
 return total;
};
deploy = function(_col,_row) {
    var clock=instance_find(obj_day_controller,0);
    if(instance_exists(clock) && clock.phase!="day")return false;
    if(!grid.is_open(_col,_row) || variable_struct_get(grid.cell_map,world_key(_col,_row)).zone!=2) {
        session.notify_status("Войска можно размещать только в голубой зоне");return false;
    }
    if(!day_line_active(day_line(_col,_row))){session.notify_status("Эта линия недоступна в текущей игре");return false;}
    var balance=deploy_kind=="archer"?archers:reserve;var amount=min(5,floor(balance));
    if(amount<1){session.notify_status("В резерве нет целого бойца выбранного типа");return false;}
    var hp_per=deploy_kind=="archer"?7:10;
    var found=-1;
    for(var i=0;i<array_length(deployed);i++) {
        var kind=variable_struct_exists(deployed[i],"kind")?deployed[i].kind:"militia";
        if(deployed[i].col==_col && deployed[i].row==_row && kind==deploy_kind)found=i;
    }
    if(found>=0){deployed[found].count+=amount;deployed[found].hp+=amount*hp_per;}
    else array_push(deployed,{col:_col,row:_row,count:amount,hp:amount*hp_per,kind:deploy_kind});
    if(deploy_kind=="archer")archers=round((archers-amount)*100)/100;else reserve-=amount;
    return true;
};
// Линии, соседние с локацией: отсюда выходят враги взятых точек.
corner_lines=function(_corner) { return [[0,3],[1,2],[2,3],[0,1]][_corner]; };
// Сколько маленьких точек данного уровня зачищено в локации.
small_cleared_count=function(_corner,_tier) {
    var n=0;for(var i=0;i<array_length(points);i++)
        if(points[i].corner==_corner && points[i].kind!=9 && points[i].tier==_tier && points[i].cleared)n++;
    return n;
};
// Взято точек локации на сегодня (максимум 2).
point_taken_count=function(_corner) {
    var n=0;for(var i=0;i<array_length(points);i++)
        if(points[i].corner==_corner && points[i].taken && !points[i].cleared)n++;
    return n;
};
// Доступность точки: уровень 1 открыт, дальше нужно 4 маленьких точки прежнего уровня и победа над боссом.
point_unlocked=function(_p) {
    if(_p.cleared || corners[_p.corner].complete)return false;
    var lvl=corners[_p.corner].level;
    if(_p.kind==9) {
        if(lvl>=3)return small_cleared_count(_p.corner,3)>=4;
        if(lvl==2)return small_cleared_count(_p.corner,2)>=4;
        return true;
    }
    if(_p.tier==1)return true;
    if(_p.tier==2)return lvl>=2 && small_cleared_count(_p.corner,1)>=4;
    return lvl>=3 && small_cleared_count(_p.corner,2)>=4;
};
// Состав врагов точки и награда: чем сильнее волна, тем больше ресурсов.
point_group=function(_p) {
    var f=corners[_p.corner].faction;
    var table,reward;
    if(_p.kind==9) {
        var lvl=corners[_p.corner].level;
        if(lvl==1){table=[[1,8],[2,2]];reward=240;}
        else if(lvl==2){table=[[2,6],[3,2]];reward=570;}
        else{table=[[2,8],[3,4]];reward=930;}
    } else if(_p.tier==1){table=[[1,4]];reward=70;}
    else if(_p.tier==2){table=irandom(1)==0?[[1,6]]:[[2,2]];reward=100;}
    else{table=irandom(1)==0?[[2,3],[1,2]]:[[2,4]];reward=180;}
    var members=[];var total=0;
    for(var i=0;i<array_length(table);i++) {
        var t=table[i][0];var n=table[i][1];
        array_push(members,{faction:f,tier:t,count:n,hp:n*day_enemy_health(t),point:_p.id,delay:random(5)});
        total+=n;
    }
    return {units:members,total:total,reward:reward};
};
// Линии врагов точки: сначала соседние активные линии с запланированной атакой,
// иначе — ближайшая активная живая линия (значок врагов переносится туда).
point_lines=function(_p) {
    var clock=instance_find(obj_day_controller,0);
    var lines=corner_lines(_p.corner);
    var active=[];
    for(var i=0;i<array_length(lines);i++)if(day_line_active(lines[i]))array_push(active,lines[i]);
    lines=active;
    var with_plan=[];
    for(var i=0;i<array_length(lines);i++) {
        var l=lines[i];var found=false;
        if(instance_exists(clock))for(var j=0;j<array_length(clock.plan);j++)if(clock.plan[j].line==l)found=true;
        if(found)array_push(with_plan,l);
    }
    if(array_length(with_plan)>0)return with_plan;
    var alive=[];
    for(var i=0;i<array_length(lines);i++)if(!instance_exists(clock)||clock.line_alive(lines[i]))array_push(alive,lines[i]);
    if(array_length(alive)>0)return [alive[0]];
    // У локации нет своих активных линий: враги переносятся на ближайшую активную.
    var any_lines=day_active_lines();
    for(var i=0;i<array_length(any_lines);i++) {
        if(instance_exists(clock) && !is_undefined(clock.line_route(any_lines[i])))return [any_lines[i]];
    }
    if(array_length(any_lines)>0)return [any_lines[0]];
    return [0];
};
// Взять точку: её враги выйдут этой ночью, награда — утром за убийства.
point_take=function(_id) {
    var clock=instance_find(obj_day_controller,0);
    if(instance_exists(clock) && clock.phase!="day"){session.notify_status("Точки берутся только днём");return false;}
    if(_id<0 || _id>=array_length(points))return false;
    var p=points[_id];
    if(p.cleared){session.notify_status("Точка уже зачищена");return false;}
    if(p.taken) {
        // Повторный клик отменяет выбор: враги точки этой ночью не выйдут.
        p.taken=false;p.spawn_line=-1;p.group=[];p.kills=0;p.total_units=0;
        p.reward_total=0;p.reward_given=0;
        session.notify_status("Точка отменена");
        return true;
    }
    if(corners[p.corner].complete){session.notify_status("Локация зачищена");return false;}
    if(!point_unlocked(p)){session.notify_status("Сначала зачистите предыдущий уровень локации");return false;}
    if(point_taken_count(p.corner)>=2){session.notify_status("Можно взять не больше 2 точек локации за день");return false;}
    var g=point_group(p);
    p.taken=true;p.spawn_line=-1;p.group=g.units;p.kills=0;p.total_units=g.total;
    p.reward_total=g.reward;p.reward_given=0;
    if(p.kind==9)p.fight_level=corners[p.corner].level;
    session.notify_status("Точка взята: враги выйдут сегодня ночью. Награда утром");
    return true;
};
// Убит один враг взятой точки: выплата доли награды, зачистка в конце.
point_kill=function(_id) {
    if(_id<0 || _id>=array_length(points))return;
    var p=points[_id];if(!p.taken || p.cleared)return;
    var clock=instance_find(obj_day_controller,0);
    p.kills++;
    var want=floor(p.reward_total*p.kills/p.total_units);
    var part=want-p.reward_given;p.reward_given=want;
    if(part>0 && instance_exists(clock))clock.add_pending(day_reward_key(corners[p.corner].faction),part);
    if(p.kills>=p.total_units) {
        p.cleared=true;p.taken=false;p.spawn_line=-1;
        if(p.kind==9) {
            corners[p.corner].level++;
            if(corners[p.corner].level>3){corners[p.corner].complete=true;session.notify_status("Финальный босс побеждён. Локация зачищена, её враги больше не нападают");}
            else session.notify_status("Босс побеждён: открыт уровень "+string(corners[p.corner].level));
        } else session.notify_status("Точка зачищена. Награда придёт утром");
        if(instance_exists(clock))clock.prepare_plan(false);
    }
};
// В конце дня переносит врагов взятых точек в волны их линий.
assign_point_lines=function() {
    var clock=instance_find(obj_day_controller,0);
    if(!instance_exists(clock))return;
    for(var i=0;i<array_length(points);i++) {
        var p=points[i];if(!p.taken || p.cleared)continue;
        var lines=point_lines(p);
        p.spawn_line=lines[0];
        if(array_length(p.group)==0)continue;
        if(array_length(lines)==1) {
            // Одна линия: ищем её волну, иначе создаём новую (значок врагов на пустой линии).
            var l=lines[0];var wave=-1;
            for(var j=0;j<array_length(waves);j++)if(waves[j].corner==l)wave=j;
            if(wave<0) {
                var route=clock.line_route(l);
                if(is_undefined(route))continue;
                var pw=0;for(var j=0;j<array_length(p.group);j++)pw+=p.group[j].count*day_enemy_cost(p.group[j].tier);
                array_push(waves,{corner:l,col:route.col,row:route.row,to_col:route.to_col,to_row:route.to_row,time:0,strength:max(1,pw),active:true,units:[],t:0,travel:1,target_index:-2,fight:0});
                wave=array_length(waves)-1;
            }
            for(var j=0;j<array_length(p.group);j++)array_push(waves[wave].units,p.group[j]);
        } else {
            // Две линии с атакой: отряд точки делится между ними.
            for(var j=0;j<array_length(p.group);j++) {
                var l=lines[j mod 2];var wave=-1;
                for(var k=0;k<array_length(waves);k++)if(waves[k].corner==l)wave=k;
                if(wave>=0)array_push(waves[wave].units,p.group[j]);
            }
        }
    }
};
// Строки подсказки для точки: состав и награда.
point_info_lines=function(_p) {
    var lines=[];
    if(_p.cleared)return lines;
    var resnames={res_wood:"дерева",res_mushroom:"грибов",res_berries:"ягод"};
    var resname=variable_struct_get(resnames,day_reward_key(corners[_p.corner].faction));
    var kindnames=["гоблинов","споровиков","слизней"];
    var kindname=kindnames[corners[_p.corner].faction];
    if(!point_unlocked(_p)) {
        array_push(lines,_p.kind==9?"Босс закрыт":"Точка закрыта");
        array_push(lines,"Зачистите предыдущий уровень");
        return lines;
    }
    if(_p.taken && array_length(_p.group)>0) {
        for(var i=0;i<array_length(_p.group);i++) {
            var u=_p.group[i];
            array_push(lines,"Враги: +"+string(u.count)+" T"+string(u.tier)+" "+kindname);
        }
        array_push(lines,"Награда утром: до "+string(_p.reward_total)+" "+resname);
        array_push(lines,"Взята: выйдут этой ночью");
    } else {
        if(_p.kind==9) {
            var lvl=corners[_p.corner].level;
            if(lvl==1)array_push(lines,"Враги: 8 T1 + 2 T2 "+kindname);
            else if(lvl==2)array_push(lines,"Враги: 6 T2 + 2 T3 "+kindname);
            else array_push(lines,"Враги: 8 T2 + 4 T3 "+kindname);
            array_push(lines,"Награда утром: до "+string(lvl==1?240:(lvl==2?570:930))+" "+resname);
            array_push(lines,"ЛКМ — взять босса");
        } else {
            if(_p.tier==1)array_push(lines,"Враги: 4 T1 "+kindname);
            else if(_p.tier==2)array_push(lines,"Враги: 6 T1 или 2 T2 "+kindname);
            else array_push(lines,"Враги: 3 T2 + 2 T1 или 4 T2 "+kindname);
            array_push(lines,"Награда утром: "+string(_p.tier==1?70:(_p.tier==2?100:180))+" "+resname);
            array_push(lines,"ЛКМ — взять точку");
        }
    }
    return lines;
};
spawn_wave = function(_corner) {
    if(corners[_corner].complete)return false;
    var candidates=[];
    for(var i=0;i<array_length(grid.opened_cells);i++) {
        var c=grid.opened_cells[i];
        if(c.zone==3 && campaign_corner(c.col,c.row)==_corner) array_push(candidates,c);
    }
    if(array_length(candidates)==0)return false;
    var start=candidates[irandom(array_length(candidates)-1)];var goal=undefined;var best=1000000;
    for(var i=0;i<array_length(grid.opened_cells);i++) {
        var c=grid.opened_cells[i];if(c.zone!=2 || campaign_corner(c.col,c.row)!=_corner)continue;
        var dist=abs(c.col-start.col)+abs(c.row-start.row);
        if(dist<best){goal=c;best=dist;}
    }
    if(is_undefined(goal))return false;
    array_push(waves,{corner:_corner,col:start.col,row:start.row,to_col:goal.col,to_row:goal.row,time:0,
        strength:5+global.difficulty*2+(variable_global_exists("mod_enemy_points_bonus")?global.mod_enemy_points_bonus:0)+corners[_corner].faction*2+bonus(_corner,corners[_corner].level),active:true});
    return true;
};
auto_deploy = function() {
    // Расстановка отрядов происходит без игрока: резерв и лучники сами занимают голубые клетки.
    var blues=[[],[],[],[]];
    for(var i=0;i<array_length(grid.opened_cells);i++) {
        var c=grid.opened_cells[i];
        if(c.zone==2 && day_line_active(day_line(c.col,c.row)))array_push(blues[day_line(c.col,c.row)],[c.col,c.row]);
    }
    for(var k=0;k<2;k++) {
        var kind=k==0?"militia":"archer";
        var guard=0;
        while(guard<500) {
            guard++;
            var balance=kind=="archer"?archers:reserve;
            if(balance<1)break;
            var amount=min(5,floor(balance));
            var line=-1;
            for(var l=0;l<4;l++)if(array_length(blues[l])>0){line=l;break;}
            if(line<0)break;
            line=irandom(3);
            if(array_length(blues[line])==0) {
                line=-1;
                for(var l=0;l<4;l++)if(array_length(blues[l])>0){line=l;break;}
                if(line<0)break;
            }
            var cell=blues[line][irandom(array_length(blues[line])-1)];
            var found=-1;
            for(var i=0;i<array_length(deployed);i++) {
                var dk=variable_struct_exists(deployed[i],"kind")?deployed[i].kind:"militia";
                if(deployed[i].col==cell[0] && deployed[i].row==cell[1] && dk==kind)found=i;
            }
            var hp_per=kind=="archer"?7:10;
            if(found>=0){deployed[found].count+=amount;deployed[found].hp+=amount*hp_per;}
            else array_push(deployed,{col:cell[0],row:cell[1],count:amount,hp:amount*hp_per,kind:kind});
            if(kind=="archer")archers=round((archers-amount)*100)/100;else reserve-=amount;
        }
    }
};
snapshot = function() {
    return {corners:corners,cleared:array_map(points,function(_p){return _p.cleared;}),
        taken:array_map(points,function(_p){return _p.taken;}),deployed:deployed,
        reserve:reserve,archers:archers,artifacts:artifacts,special:special,battle:is_undefined(battle)?{target:-1,troops:0,time:0,enemy:0}:battle,waves:waves,
        active_lines:day_active_lines()};
};
handle_click = function() {
    if(global.settings_open || global.mini_menu_open)return false;
    var builder=instance_find(obj_build_controller,0);
    if(builder.build_selected>=0)return false;
    var gx=device_mouse_x_to_gui(0);var gy=device_mouse_y_to_gui(0);
    var lay = game_ui_layout();
    if(ui_in_rect(lay.column))return false;
    if(ui_in_rect(lay.bar))return false;
    if(ui_in_rect(lay.panel))return false;
    var clock=instance_find(obj_day_controller,0);
    if(instance_exists(clock) && clock.phase!="day")return false;
    // ЛКМ по маркеру точки или по его зоне берёт точку.
    for(var i=0;i<array_length(points);i++) {
        var p=points[i];if(p.cleared)continue;
        var px=global.start_x+(p.col-p.row)*global.tile_width/2;
        var py=global.start_y+(p.col+p.row)*global.tile_height/2+global.tile_height/2;
        var num=p.kind==9?3+clamp(corners[p.corner].level-1,0,2):3;
        if(abs(mouse_x-px)<=num*global.tile_width/2 && mouse_y>=py-num*global.tile_height && mouse_y<=py+10) {
            point_take(i);return true;
        }
    }
    return false;
};

var saved=session.loaded_campaign;
if(!is_undefined(saved)) {
    for(var i=0;i<array_length(saved.corners);i++)corners[i]=saved.corners[i];
    deployed=saved.deployed;
    for(var i=0;i<array_length(deployed);i++){if(!variable_struct_exists(deployed[i],"kind"))deployed[i].kind="militia";if(!variable_struct_exists(deployed[i],"hp"))deployed[i].hp=deployed[i].count*day_unit_health(deployed[i]);}reserve=saved.reserve;archers=variable_struct_exists(saved,"archers")?saved.archers:0;artifacts=saved.artifacts;special=saved.special;
    battle=undefined;waves=saved.waves;
    if(variable_struct_exists(saved,"active_lines") && is_array(saved.active_lines) && array_length(saved.active_lines)>0)global.active_lines=saved.active_lines;
    for(var i=0;i<array_length(saved.cleared);i++) points[i].cleared=saved.cleared[i];
    if(variable_struct_exists(saved,"taken"))for(var i=0;i<array_length(saved.taken);i++) points[i].taken=saved.taken[i];
    if(array_length(saved.corners)==2) {
        // Старые полосы частично заняты новыми локациями. Переносим волны на действующие полосы.
        var old_waves=waves;waves=[];
        for(var i=0;i<array_length(old_waves);i++) {
            var previous=old_waves[i];
            if(spawn_wave(previous.corner)) {
                var w=waves[array_length(waves)-1];w.time=previous.time;w.strength=previous.strength;w.active=previous.active;
            }
        }
    }
}
session.loaded_campaign=undefined;
// Декор отделён от данных и боевой логики.
for(var i=0;i<array_length(layout);i++) {
    var c=layout[i];var zone=c[2];
    if(zone==10 || (zone==0 && (abs(c[0]*13+c[1]*29+c[0]*c[1]*3) mod 11==0))) {
        var cell=variable_struct_get(grid.cell_map,world_key(c[0],c[1]));
        if(zone==0 && instance_exists(cell.occupant))continue;
        var px=global.start_x+(c[0]-c[1])*global.tile_width/2;var py=global.start_y+(c[0]+c[1])*global.tile_height/2;
        var detail=instance_create_depth(px,py,world_depth(py+global.tile_height/2),obj_map_detail);
        detail.zone=zone;detail.corner=campaign_corner(c[0],c[1]);detail.point_id=-1;
        detail.grid_x=c[0];detail.grid_y=c[1];
        if(zone==0)cell.decor=detail;
    }
}
for(var i=0;i<array_length(points);i++) {
    var p=points[i];var detail=instance_create_depth(global.start_x+(p.col-p.row)*global.tile_width/2,
        global.start_y+(p.col+p.row)*global.tile_height/2,world_depth(global.start_y+(p.col+p.row+1)*global.tile_height/2)-1,obj_map_detail);
    detail.zone=p.kind;detail.corner=p.corner;detail.point_id=i;
}

instance_create_depth(0,0,-11000000,obj_front_enemy);
