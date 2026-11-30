var campaign=instance_find(obj_campaign_controller,0);
if(!instance_exists(campaign))exit;
var faction=campaign.corners[corner].faction;
var foot=y+global.tile_height/2;
if(zone==10) {
    var line=campaign_wall_line(grid_x,grid_y,corner);
    if(!day_line_active(line)) {
        // Линия закрыта (враги сюда не идут): стены нет — остаётся обычная
        // плитка биома от obj_romb.
    } else {
        var borders=campaign_borders(faction);
        var index=abs(floor(x)*13+floor(y)*7) mod array_length(borders);
        campaign_draw_asset(borders[index],x,foot,global.tile_width/sprite_get_width(borders[index]),c_white,1);
    }
} else if(point_id>=0) {
    var p=campaign.points[point_id];
    if(p.cleared)exit;
    // Готовые маркеры локаций: лес, грибы, равнина. Босс 2 — маркер 4, босс 3 — маркер 5, остальное — 3.
    var marker_sets=[
        [spr_forestpoint3,spr_forestpoint4,spr_forestpoint5],
        [spr_mushroomspoint3,spr_mushroomspoint4,spr_mushroomspoint5],
        [spr_plainpoint3,spr_plainpoint4,spr_plainpoint5]
    ];
    var marker_num=p.kind==9?3+clamp(campaign.corners[p.corner].level-1,0,2):3;
    var icon=marker_sets[faction][marker_num-3];
    var scale=marker_num*global.tile_width/sprite_get_width(icon);
    // Взятая точка меняет цвет значка.
    campaign_draw_asset(icon,x,foot,scale,(p.taken && !p.cleared)?c_yellow:c_white,1);
    var previous_font=draw_get_font();draw_set_font(Rus);draw_set_halign(fa_center);
    draw_set_color(c_white);
    var label=p.kind==9?("Босс "+string(campaign.corners[p.corner].level)):("Точка T"+string(p.tier));
    if(p.taken)label+=" (взята)";
    draw_text(x,y-55,label);
    // Окно при наведении на значок или зону точки: состав врагов и награда.
    if(abs(mouse_x-x)<=marker_num*global.tile_width/2 && mouse_y>=foot-marker_num*global.tile_height && mouse_y<=foot+10) {
        var lines=campaign.point_info_lines(p);
        var lh=18;var ww=280;var hh=array_length(lines)*lh+12;
        var wx=x-ww/2;var wy=foot-marker_num*global.tile_height-hh-10;
        draw_set_alpha(0.92);draw_set_color(make_color_rgb(28,32,40));
        draw_roundrect(wx,wy,wx+ww,wy+hh,false);
        draw_set_alpha(1);draw_set_color(c_white);draw_set_halign(fa_left);
        for(var li=0;li<array_length(lines);li++)draw_text(wx+10,wy+6+li*lh,lines[li]);
        draw_set_halign(fa_center);
    }
    draw_set_halign(fa_left);draw_set_font(previous_font);draw_set_color(c_white);
} else if(zone==0) {
    var old_tiles=campaign_home_tiles();
    var index=abs(floor(x)*13+floor(y)*7) mod array_length(old_tiles);
    campaign_draw_asset(old_tiles[index],x,foot,1,c_white,1);
}
