function day_rules(_difficulty) {
    var d=clamp(_difficulty,1,5)-1;
    return {safe:[5,4,3,2,1][d],base:[20,30,40,50,60][d],growth:[10,15,20,25,30][d],t2:5,t3:12};
}
// Линии лежат между двумя соседними локациями, а не принадлежат одной из них.
// Граница линий (lane_mid_sum) — в layout_config: scripts/layout_config.gml.
function day_line(_col,_row) {
    var mid = map_layout_config().lane_mid_sum;
    if(_col-_row>=0)return _col+_row<mid?0:1;
    return _col+_row>=mid?2:3;
}
function day_neighbours(_line) { return [[0,3],[3,1],[1,2],[2,0]][_line]; }
function day_enemy_cost(_tier) { return [10,30,80][_tier-1]; }
function day_enemy_health(_tier) { return [4,14,40][_tier-1]; }
function day_enemy_attack(_tier) { return [1,3,8][_tier-1]; }
function day_enemy_sprite(_faction,_tier) {
    if(_faction==1)return [spr_mushroomt1,spr_mushroomt2,spr_mushroomt3][_tier-1];
    if(_faction==0)return [spr_goblint1,spr_goblint2,spr_goblint3][_tier-1];
    return [spr_slimet1,spr_slimet2,spr_slimet3][_tier-1];
}
function day_point_count(_point) { return 1+(_point.id mod 3); }
function day_reward_key(_faction) { return ["res_wood","res_mushroom","res_berries"][_faction]; }
function day_group_hp(_group) {
    var result=0;for(var i=0;i<array_length(_group.units);i++)result+=_group.units[i].hp;
    return result;
}
function day_members_valid(_members) {
    if(!is_array(_members) || array_length(_members)>256)return false;
    for(var i=0;i<array_length(_members);i++) {
        var u=_members[i];
        if(!world_integer(u.faction,0,2) || !world_integer(u.tier,1,3) || !world_integer(u.count,1,100000)
            || !world_integer(u.hp,0,u.count*day_enemy_health(u.tier)) || !world_integer(u.point,-1,75))return false;
    }
    return true;
}
function day_validate(_data) {
    if(!is_struct(_data) || !world_integer(_data.number,1,1000000) || !world_integer(_data.nights,0,1000000))return false;
    if(_data.phase!="day" && _data.phase!="night" && _data.phase!="defeat")return false;
    if(!world_integer(_data.bank,0,1000000) || !world_integer(_data.training,0,1000000)
        || !world_integer(_data.pending_artifacts,0,1000000) || !world_integer(_data.pending_special,0,1000000)
        || !world_integer(_data.pending_reserve,0,1000000))return false;
    var names=world_resource_names();
    for(var i=0;i<array_length(names);i++)if(!world_integer(variable_struct_get(_data.pending,names[i]),0,1000000000))return false;
    if(!is_array(_data.plan) || array_length(_data.plan)>4)return false;
    var seen={};
    for(var i=0;i<array_length(_data.plan);i++) {
        var p=_data.plan[i];
        if(!world_integer(p.line,0,3) || !world_integer(p.budget,10,1000000) || !day_members_valid(p.units) || array_length(p.units)==0)return false;
        if(variable_struct_exists(seen,string(p.line)))return false;
        variable_struct_set(seen,string(p.line),true);
        if(!world_integer(p.col,-10000,10000) || !world_integer(p.row,-10000,10000)
            || !world_integer(p.to_col,-10000,10000) || !world_integer(p.to_row,-10000,10000))return false;
        var layout=campaign_layout();var start_ok=false;var end_ok=false;
        for(var j=0;j<array_length(layout);j++) {
            var c=layout[j];
            if(c[0]==p.col && c[1]==p.row && c[2]==3)start_ok=true;
            if(c[0]==p.to_col && c[1]==p.to_row && c[2]==2)end_ok=true;
        }
        if(!start_ok || !end_ok || day_line(p.col,p.row)!=p.line || day_line(p.to_col,p.to_row)!=p.line)return false;
    }
    if(_data.phase!="day" && array_length(_data.plan)>0)return false;
    return true;
}

function day_unit_health(_unit){return variable_struct_exists(_unit,"kind") && _unit.kind=="archer"?7:10;}
function day_unit_attack(_unit){return variable_struct_exists(_unit,"kind") && _unit.kind=="archer"?7:4;}
// Сколько сторон атаки даёт сложность: 1->2, 2->2, 3->3, 4->3, 5->4.
function day_side_count(_difficulty) { return [2,2,3,3,4][clamp(_difficulty,1,5)-1]; }
// Линии, доступные в текущей игре. До старта кампании (меню, старые сейвы) — все.
function day_active_lines() {
    if (!variable_global_exists("active_lines") || !is_array(global.active_lines) || array_length(global.active_lines)==0) return [0,1,2,3];
    return global.active_lines;
}
function day_line_active(_line) {
    var lines = day_active_lines();
    for (var i = 0; i < array_length(lines); i++) if (lines[i] == _line) return true;
    return false;
}
