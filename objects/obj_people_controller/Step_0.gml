if(!instance_exists(session) || array_length(walk_cells)==0)exit;
// 1 целая единица баланса = 1 житель на карте; 30% военнообязанных остаются в резерве.
var target=people_civilians();
var hall=instance_find(obj_townhall_t1,0);
while(instance_number(obj_person)<target && instance_exists(hall))
    instance_create_depth(hall.x,hall.y,0,obj_person);
// Лишние жители уходят с карты, сначала безработные.
while(instance_number(obj_person)>target) {
    extra=noone;
    with(obj_person)if(workplace==noone && other.extra==noone)other.extra=id;
    if(extra==noone)with(obj_person)if(other.extra==noone)other.extra=id;
    if(extra==noone)break;
    if(instance_exists(extra.workplace))extra.workplace.worker=noone;
    instance_destroy(extra);
}
// Каждое здание без работника получает ровно одного идущего жителя.
for(var i=0;i<array_length(session.buildings);i++) {
    var b=session.buildings[i];
    if(!instance_exists(b) || !people_needs_worker(b.object_index))continue;
    var wref=variable_instance_exists(b,"worker")?b.worker:noone;
    if(instance_exists(wref) && wref.workplace==b)continue;
    best=noone;
    best_dist=10000000;
    with(obj_person) {
        if(workplace!=noone || state=="to_work")continue;
        var d=point_distance(x,y,b.x,b.y);
        if(d<other.best_dist){other.best_dist=d;other.best=id;}
    }
    if(best!=noone) {
        b.worker=best;
        best.workplace=b;
        best.state="to_work";
        // Встать у подножия здания: по foot_y, чтобы житель не уходил под спрайт.
        var bfoot=b.y+(sprite_get_bbox_bottom(b.sprite_index)+1-sprite_get_yoffset(b.sprite_index))*b.image_yscale;
        best.target_x=b.x;
        best.target_y=bfoot+6;
    }
}
