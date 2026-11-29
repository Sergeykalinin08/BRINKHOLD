// Глубина по подошве спрайта — житель всегда корректно сортируется с зданиями.
var foot=y+(sprite_get_bbox_bottom(sprite_index)+1-sprite_get_yoffset(sprite_index))*image_yscale;
depth=world_depth(foot);
// Разворот модельки на 180°: движение влево — зеркалим спрайт.
if(x!=prev_x) image_xscale=x<prev_x?-1:1;
prev_x=x;
if(!instance_exists(manager))exit;
switch(state) {
case "to_work":
    // Идёт к своему зданию; назначение снимается, если здание пропало.
    visible=true;
    if(!instance_exists(workplace)){workplace=noone;state="wander";break;}
    if(people_arrived())state="work";
    break;
case "work":
    // Вошёл в здание: скрыт внутри, пока работает.
    if(!instance_exists(workplace)){workplace=noone;state="wander";visible=true;}
    else visible=false;
    break;
default:
    visible=true;
    // Прогулка по центральной зоне: дошёл до точки, постоял, выбрал новую.
    if(people_arrived()) {
        if(pause>0)pause--;
        else {
            var spot=manager.random_walk_cell();
            target_x=spot[0]+irandom_range(-12,12);
            target_y=spot[1]+irandom_range(-6,6);
            pause=90+irandom(150);
        }
    }
}
var distance=point_distance(x,y,target_x,target_y);
if(distance>1.5) {
    var step=min(walk_speed,distance);
    x+=(target_x-x)/distance*step;
    y+=(target_y-y)/distance*step;
}
