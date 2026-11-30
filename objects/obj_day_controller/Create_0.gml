campaign=instance_find(obj_campaign_controller,0);
session=instance_find(obj_session_controller,0);
grid=instance_find(obj_grid_controller,0);
rules=day_rules(global.difficulty);
number=1;nights=0;phase="day";bank=0;training=0;plan=[];
pending={};pending_artifacts=0;pending_special=0;pending_reserve=0;
var names=world_resource_names();for(var i=0;i<array_length(names);i++)variable_struct_set(pending,names[i],0);

building_count=function(_object) {
    var count=0;for(var i=0;i<array_length(session.buildings);i++) {
        var b=session.buildings[i];if(instance_exists(b) && b.object_index==_object)count++;
    }
    return count;
};
// Здание работает только если в нём есть работающий житель.
staffed_count=function(_object) {
    var count=0;for(var i=0;i<array_length(session.buildings);i++) {
        var b=session.buildings[i];if(!instance_exists(b) || b.object_index!=_object)continue;
        var wref=variable_instance_exists(b,"worker")?b.worker:noone;
        if(instance_exists(wref))count++;
    }
    return count;
};
line_alive=function(_line) {
    var pair=day_neighbours(_line);
    return !campaign.corners[pair[0]].complete || !campaign.corners[pair[1]].complete;
};
max_tier=function() {return number>=rules.safe+rules.t3?3:(number>=rules.safe+rules.t2?2:1);};
add_pending=function(_key,_amount) {variable_struct_set(pending,_key,variable_struct_get(pending,_key)+_amount);};
material_capacity=function(){return 100+100*building_count(obj_storage_t1);};
credit_material=function(_key,_amount) {
 var current=variable_global_get(_key);var received=min(_amount,max(0,material_capacity()-current));
 variable_global_set(_key,current+received);return received;
};
daily_production=function() {
 global.population=round((global.population+1*building_count(obj_home_t1))*100)/100;
 credit_material("res_gold",2*building_count(obj_mansion_t1));
 for(var i=0;i<staffed_count(obj_forge_t1);i++)if(global.res_iron_ore>=4 && material_capacity()-global.res_iron>=2) {
  global.res_iron_ore-=4;credit_material("res_iron",2);
 }
 for(var i=0;i<staffed_count(obj_bakery_t1);i++)if(global.res_flour>=5 && global.res_water>=2 && material_capacity()-global.res_bread>=3) {
  global.res_flour-=5;global.res_water-=2;credit_material("res_bread",3);
 }
 // Лесопилка и шахта приносят ресурсы только при работающем жителе.
 credit_material("res_wood",20*staffed_count(obj_lumber_t1));
 credit_material("res_stone",15*staffed_count(obj_mine_t1));
  // Обучение защитников поселения. Казармы: 1-2 мечника за 1 жителя,
  // особняк: 0.2-0.4 ополченца — оба расходуют только военнообязанных (30% баланса).
  // Лучница: 0.5-0.8 лучника за жителя и хлеб.
  for(var i=0;i<array_length(session.buildings);i++) {
   var b=session.buildings[i];if(!instance_exists(b))continue;
   var wref=variable_instance_exists(b,"worker")?b.worker:noone;
   var staffed=instance_exists(wref);
   var acc=variable_instance_exists(b,"train_acc")?b.train_acc:0;
   if(b.object_index==obj_barracks_t1 && staffed)acc+=1+irandom(1);
  else if(b.object_index==obj_mansion_t1)acc+=0.2+irandom(20)/100;
  else if(b.object_index==obj_tower_t1 && staffed)acc+=0.5+irandom(30)/100;
  else continue;
  while(acc>=1) {
   var kind=b.object_index==obj_barracks_t1?"warrior":(b.object_index==obj_mansion_t1?"militia":"archer");
   if(kind=="archer"){if(global.population<2 || global.res_bread<1)break;
    global.population=round((global.population-1)*100)/100;global.res_bread--;}
   else{if(floor(global.population*0.3)<1)break;
    global.population=round((global.population-1)*100)/100;}
   acc-=1;unit_train(kind,b);
  }
  b.train_acc=acc;
 }
 if(training>0){campaign.reserve+=training;training=0;}
};
queue_training=function(){session.notify_status("Войска обучаются автоматически после ночи");return false;};
line_route=function(_line) {
    var cells=[];var blues=[];var sx=0;var sy=0;
    for(var i=0;i<array_length(grid.opened_cells);i++) {
        var c=grid.opened_cells[i];if(day_line(c.col,c.row)!=_line)continue;
        if(c.zone==3){array_push(cells,c);sx+=c.col;sy+=c.row;}
        if(c.zone==2)array_push(blues,c);
    }
    if(array_length(cells)==0 || array_length(blues)==0)return undefined;
    var start=cells[0];var best=1000000;
    for(var i=0;i<array_length(cells);i++) {
        var distance=abs(cells[i].col-sx/array_length(cells))+abs(cells[i].row-sy/array_length(cells));
        if(distance<best){best=distance;start=cells[i];}
    }
    var goal=blues[0];best=1000000;
    for(var i=0;i<array_length(blues);i++) {
        var distance=abs(start.col-blues[i].col)+abs(start.row-blues[i].row);
        if(distance<best){best=distance;goal=blues[i];}
    }
    return {col:start.col,row:start.row,to_col:goal.col,to_row:goal.row};
};
members=function(_line,_points) {
    var result=[];var eligible=[];var pair=day_neighbours(_line);
    for(var i=0;i<2;i++)if(!campaign.corners[pair[i]].complete)array_push(eligible,campaign.corners[pair[i]].faction);
    if(array_length(eligible)==0)return result;
    // Соседние локации представлены в общей пачке; остаток не дробится по новым линиям.
    var index=0;var remaining=_points;
    if(array_length(eligible)==2 && remaining>=20) {
        for(var i=0;i<2;i++)array_push(result,{faction:eligible[i],tier:1,count:1,hp:day_enemy_health(1),point:-1});
        remaining-=20;
    }
    while(remaining>=10) {
        var tier=1;
        if(max_tier()>=3 && remaining>=80 && irandom(99)<45)tier=3;
        else if(max_tier()>=2 && remaining>=30 && irandom(99)<65)tier=2;
        var faction=eligible[index mod array_length(eligible)];index++;
        var found=-1;
        for(var j=0;j<array_length(result);j++)if(result[j].faction==faction && result[j].tier==tier && result[j].point==-1)found=j;
        if(found<0)array_push(result,{faction:faction,tier:tier,count:1,hp:day_enemy_health(tier),point:-1});
        else {result[found].count++;result[found].hp+=day_enemy_health(tier);}
        remaining-=day_enemy_cost(tier);
    }
    return result;
};
prepare_plan=function(_grant) {
    // Возвращаем только бюджет прежнего предупреждения, не награды и не дополнительных врагов.
    for(var i=0;i<array_length(plan);i++)bank+=plan[i].budget;
    plan=[];
    if(number<=rules.safe)return;
    if(_grant)bank=min(20000,bank+rules.base+(number-rules.safe-1)*rules.growth);
    var lanes=[];
    for(var i=0;i<4;i++)if(day_line_active(i) && line_alive(i) && !is_undefined(line_route(i)))array_push(lanes,i);
    var units=floor(bank/10);
    if(units<1 || array_length(lanes)==0)return;
    var packs=1;
    if(units>=6 && number>rules.safe+1)packs=min(2,array_length(lanes));
    if(global.difficulty>=4 && units>=12 && number>rules.safe+6 && irandom(99)<12)packs=min(3,array_length(lanes));
    if(global.difficulty==5 && units>=20 && number>rules.safe+10 && irandom(99)<5)packs=min(4,array_length(lanes));
    var allocations=[];var used=[];
    for(var i=0;i<packs;i++) {
        var choice=irandom(array_length(lanes)-1);array_push(used,lanes[choice]);array_delete(lanes,choice,1);
        array_push(allocations,packs==1?units:3);
    }
    if(packs>1)for(var i=packs*3;i<units;i++)allocations[irandom(packs-1)]++;
    for(var i=0;i<packs;i++) {
        var route=line_route(used[i]);var budget=allocations[i]*10;
        array_push(plan,{line:used[i],budget:budget,col:route.col,row:route.row,to_col:route.to_col,to_row:route.to_row,units:members(used[i],budget)});
        bank-=budget;
    }
};
begin_day=function(_initial) {
    phase="day";
    if(!_initial)number++;
    // Все взятые накануне точки разрешены ночью: снимаем остатки выбора.
    for(var i=0;i<array_length(campaign.points);i++){campaign.points[i].taken=false;campaign.points[i].spawn_line=-1;}
    var names=world_resource_names();
    for(var i=0;i<array_length(names);i++) {
        var key=names[i];credit_material(key,variable_struct_get(pending,key));variable_struct_set(pending,key,0);
    }
    campaign.artifacts+=pending_artifacts;campaign.special+=pending_special;campaign.reserve+=pending_reserve;
    pending_artifacts=0;pending_special=0;pending_reserve=0;
    if(!_initial)daily_production();
    prepare_plan(true);
    session.notify_status("День "+string(number)+": доход, обучение и награды получены");
};
end_day=function() {
    if(phase!="day")return false;
    if(!is_undefined(campaign.battle)){session.notify_status("Сначала завершите экспедицию");return false;}
    var builder=instance_find(obj_build_controller,0);
    if(instance_exists(builder)){builder.build_cancel();}
    phase="night";campaign.waves=[];campaign.deploy_mode=false;
    for(var i=0;i<array_length(plan);i++) {
        var p=plan[i];
        for(var j=0;j<array_length(p.units);j++)if(!variable_struct_exists(p.units[j],"delay"))p.units[j].delay=random(5);
        array_push(campaign.waves,{corner:p.line,col:p.col,row:p.row,to_col:p.to_col,to_row:p.to_row,time:0,strength:p.budget,active:true,units:p.units,t:0,travel:1,target_index:-2,fight:0});
    }
    plan=[];campaign.assign_point_lines();session.save_game();return true;
};
damage_group=function(_group,_damage) {
    for(var i=0;i<array_length(_group.units);i++) {
        var u=_group.units[i];var before=ceil(u.hp/day_enemy_health(u.tier));var dealt=min(_damage,u.hp);u.hp-=dealt;_damage-=dealt;
        var killed=before-ceil(u.hp/day_enemy_health(u.tier));
        if(killed>0 && u.point>=0)add_pending(day_reward_key(u.faction),killed*u.tier*2);
        if(_damage<=0)break;
    }
};
snapshot=function() {
    return {number:number,nights:nights,phase:phase,bank:bank,training:training,plan:plan,pending:pending,
        pending_artifacts:pending_artifacts,pending_special:pending_special,pending_reserve:pending_reserve};
};
debug_kill_enemies=function() {
    var killed=0;
    for(var i=0;i<array_length(campaign.waves);i++) {
        var w=campaign.waves[i];
        if(!variable_struct_exists(w,"units"))continue;
        for(var j=0;j<array_length(w.units);j++)killed+=ceil(w.units[j].hp/day_enemy_health(w.units[j].tier));
        damage_group(w,day_group_hp(w));
    }
    campaign.waves=[];
    killed+=instance_number(obj_enemy);
    with (obj_enemy) {
        if(point_id>=0)other.campaign.point_kill(point_id);
        instance_destroy();
    }
    session.notify_status("Тест: уничтожено врагов — "+string(killed));
    session.save_game();
    return killed;
};
handle_click=function() {
    if(global.settings_open || global.mini_menu_open)return false;
    var builder=instance_find(obj_build_controller,0);if(!instance_exists(builder))return false;
    var gx=device_mouse_x_to_gui(0);var gy=device_mouse_y_to_gui(0);
    var lay = game_ui_layout();
    if(ui_in_rect(lay.day)){end_day();return true;}
    if(ui_in_rect(lay.test)){debug_kill_enemies();return true;}
    return false;
};

var saved=session.loaded_day;
if(!is_undefined(saved)) {
    number=saved.number;nights=saved.nights;phase=saved.phase;bank=saved.bank;training=saved.training;plan=saved.plan;
    pending=saved.pending;pending_artifacts=saved.pending_artifacts;pending_special=saved.pending_special;pending_reserve=saved.pending_reserve;
} else {campaign.waves=[];begin_day(true);}
session.loaded_day=undefined;
