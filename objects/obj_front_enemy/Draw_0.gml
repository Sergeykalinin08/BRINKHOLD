var campaign=instance_find(obj_campaign_controller,0);
var clock=instance_find(obj_day_controller,0);
if(!instance_exists(campaign) || !instance_exists(clock))exit;
var old_font=draw_get_font();draw_set_font(Rus);draw_set_halign(fa_center);
if(clock.phase=="day") {
    // Дневные значки линий: иконка атаки и иконки взятых точек, идущих с этой линии.
    for(var line=0;line<4;line++) {
        var has_plan=false;var base=0;var ax=0;var ay=0;
        for(var i=0;i<array_length(clock.plan);i++) {
            var p=clock.plan[i];if(p.line!=line)continue;
            has_plan=true;
            ax=global.start_x+(p.col-p.row)*global.tile_width/2;
            ay=global.start_y+(p.col+p.row)*global.tile_height/2;
            for(var j=0;j<array_length(p.units);j++)base+=p.units[j].count;
        }
        // Точки, чьи враги выйдут на этой линии сегодня ночью.
        var pts=[];
        for(var i=0;i<array_length(campaign.points);i++) {
            var pt=campaign.points[i];
            if(!pt.taken || pt.cleared)continue;
            var plines=campaign.point_lines(pt);
            for(var j=0;j<array_length(plines);j++)if(plines[j]==line)array_push(pts,pt);
        }
        if(!has_plan && array_length(pts)==0)continue;
        // Направление линии — чтобы иконки точек шли вдоль неё и не накладывались.
        var cells=unit_line_cells(line);
        var dx=1;var dy=0;
        if(array_length(cells)>1) {
            var x0=cells[0][0];var x1=cells[0][0];var y0=cells[0][1];var y1=cells[0][1];
            for(var i=1;i<array_length(cells);i++) {
                if(cells[i][0]<x0){x0=cells[i][0];y0=cells[i][1];}
                if(cells[i][0]>x1){x1=cells[i][0];y1=cells[i][1];}
            }
            var len=point_distance(x0,y0,x1,y1);
            if(len>0){dx=(x1-x0)/len;dy=(y1-y0)/len;}
        }
        if(!has_plan) {
            // Точка на линии без запланированной атаки: значок врагов в середине линии.
            if(array_length(cells)==0)continue;
            ax=0;ay=0;
            for(var i=0;i<array_length(cells);i++){ax+=cells[i][0];ay+=cells[i][1];}
            ax/=array_length(cells);ay/=array_length(cells);
        }
        // Значок атаки.
        campaign_draw_asset(spr_enemy_coming,ax,ay,0.8,c_white,1);
        var extra=0;
        for(var i=0;i<array_length(pts);i++)extra+=pts[i].total_units;
        draw_set_color(c_white);
        // Наведение на значок атаки: сколько врагов выйдет с линии, включая точки.
        if(point_distance(mouse_x,mouse_y,ax,ay-24)<=34) {
            var lines=["С линии атакует: "+string(base+extra)+" врагов",
                "("+string(base)+" основных + "+string(extra)+" с точек)"];
            var lh=18;var ww=280;var hh=array_length(lines)*lh+12;
            var wx=ax-ww/2;var wy=ay-70-hh;
            draw_set_alpha(0.92);draw_set_color(make_color_rgb(28,32,40));
            draw_roundrect(wx,wy,wx+ww,wy+hh,false);
            draw_set_alpha(1);draw_set_color(c_white);draw_set_halign(fa_left);
            for(var li=0;li<array_length(lines);li++)draw_text(wx+10,wy+6+li*lh,lines[li]);
            draw_set_halign(fa_center);
        }
        // Значки взятых точек вдоль линии, не накладываясь друг на друга и на значок атаки.
        var tochka=[spr_tochkainteresat1,spr_tochkainteresat2,spr_tochkainteresat3];
        var bost=[spr_tochkainteresabost1,spr_tochkainteresabost2,spr_tochkainteresabost3];
        for(var i=0;i<array_length(pts);i++) {
            var pt=pts[i];
            var icon=pt.kind==9?bost[clamp(pt.fight_level,1,3)-1]:tochka[clamp(pt.tier,1,3)-1];
            var ix=ax+dx*64*(i+1);var iy=ay+dy*64*(i+1);
            campaign_draw_asset(icon,ix,iy,0.6,c_white,1);
            if(point_distance(mouse_x,mouse_y,ix,iy-18)<=28) {
                var lines=campaign.point_info_lines(pt);
                var lh=18;var ww=280;var hh=array_length(lines)*lh+12;
                var wx=ix-ww/2;var wy=iy-56-hh;
                draw_set_alpha(0.92);draw_set_color(make_color_rgb(28,32,40));
                draw_roundrect(wx,wy,wx+ww,wy+hh,false);
                draw_set_alpha(1);draw_set_color(c_white);draw_set_halign(fa_left);
                for(var li=0;li<array_length(lines);li++)draw_text(wx+10,wy+6+li*lh,lines[li]);
                draw_set_halign(fa_center);
            }
        }
    }
}
// Пока выделен хотя бы один защитник, подсвечиваются живые линии: клик по линии отправляет к ней юнитов.
var any_selected = false;
with (obj_defender) if (selected) other.any_selected = true;
if (any_selected) {
    draw_set_alpha(0.22);
    for (var line = 0; line < 4; line++) {
        if (!clock.line_alive(line)) continue;
        draw_set_color(make_color_rgb(120, 220, 120));
        var cells = unit_line_cells(line);
        for (var j = 0; j < array_length(cells); j++) {
            var hcx = cells[j][0];
            var hcy = cells[j][1];
            var hw = global.tile_width / 2;
            var hh = global.tile_height / 2;
            draw_primitive_begin(pr_trianglefan);
            draw_vertex(hcx, hcy - hh);
            draw_vertex(hcx + hw, hcy);
            draw_vertex(hcx, hcy + hh);
            draw_vertex(hcx - hw, hcy);
            draw_primitive_end();
        }
    }
    draw_set_alpha(1);
    draw_set_color(c_white);
}
for(var i=0;i<array_length(campaign.waves);i++) {
    var w=campaign.waves[i];if(!w.active || !variable_struct_exists(w,"units") || array_length(w.units)==0)continue;
    var alive=0;
    for(var j=0;j<array_length(w.units);j++) {
        var unit=w.units[j];var count=ceil(unit.hp/day_enemy_health(unit.tier));if(count<=0)continue;
        alive+=count;
    }
    if(alive<=0)continue;
    var px=global.start_x+(w.col-w.row)*global.tile_width/2;
    var py=global.start_y+(w.col+w.row)*global.tile_height/2;
    draw_set_color(c_white);draw_text(px,py-45,"Враги на подходе: "+string(alive));
}
draw_set_halign(fa_left);draw_set_font(old_font);draw_set_color(c_white);
