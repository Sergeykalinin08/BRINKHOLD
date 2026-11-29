// Житель поселения: случайный внешний вид, перемещения только по центральной зоне.
sprite_index=choose(spr_worker1,spr_worker2,spr_worker3);
image_speed=0;
prev_x=x;
manager=instance_find(obj_people_controller,0);
state="wander";
workplace=noone;
target_x=x;
target_y=y;
pause=irandom(90);
walk_speed=1.0+random(0.5);
people_arrived=function(){return point_distance(x,y,target_x,target_y)<=2;};
// Появление около ратуши.
var hall=instance_find(obj_townhall_t1,0);
if(instance_exists(hall) && instance_exists(manager)) {
    var spot=manager.random_walk_cell_near(hall.grid_x,hall.grid_y,4);
    x=spot[0]+irandom_range(-10,10);
    y=spot[1]+irandom_range(-5,5);
}
depth=world_depth(y);
