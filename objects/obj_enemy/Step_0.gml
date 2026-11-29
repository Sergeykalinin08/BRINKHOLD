var foot = y + (sprite_get_bbox_bottom(sprite_index) + 1 - sprite_get_yoffset(sprite_index)) * image_yscale;
depth = world_depth(foot);
// Разворот модельки на 180°: движение влево — зеркалим спрайт.
if (x != prev_x) image_xscale = x < prev_x ? -1 : 1;
prev_x = x;
var dt = min(delta_time / 1000000, 0.1);
attack_timer += dt;

// Враг не пересекает border локаций: нельзя заходить в клетки чужой линии.
unit_clamp = function(_px, _py) {
    var l = unit_line_at(x, y);
    if (line >= 0 && l >= 0 && l != line) {
        x = _px; y = _py; return false;
    }
    return true;
};

// Ближайший защитник: враги расходятся по разным целям за счёт поиска от своей позиции.
foe=noone;
fd=10000000;
with (obj_defender) {
    var d = point_distance(x, y, other.x, other.y);
    if (d < other.fd) { other.fd = d; other.foe = id; }
}
if (foe != noone && fd < 300) {
    if (fd > range) {
        var px = x, py = y;
        var step = min(walk_speed, fd - range);
        x += (foe.x - x) / fd * step;
        y += (foe.y - y) / fd * step;
        if (!unit_clamp(px, py)) {
            // Скольжение вдоль границы: пробуем движение только по одной оси.
            x = px; y = py;
            x += (foe.x - x) / fd * step;
            if (!unit_clamp(px, py)) {
                x = px; y = py;
                y += (foe.y - y) / fd * step;
                unit_clamp(px, py);
            }
        }
    } else if (attack_timer >= 1 / rate) {
        attack_timer = 0;
        foe.hp -= dmg;
        if (foe.hp <= 0) with (foe) instance_destroy();
    }
    exit;
}

// Защитников рядом нет — идти в город.
var city = unit_city_point();
var cd = point_distance(x, y, city[0], city[1]);
if (cd <= 34) {
    // Дошёл до города: урон жителям равен оставшемуся здоровью, один удар — один житель (10 hp).
    victim=noone;
    with (obj_person) if (workplace == noone && other.victim == noone) other.victim = id;
    if (victim == noone) with (obj_person) if (other.victim == noone) other.victim = id;
    global.population = max(0, round((global.population - 1) * 100) / 100);
    if(point_id>=0){var campaign=instance_find(obj_campaign_controller,0);if(instance_exists(campaign))campaign.point_kill(point_id);}
    if (victim != noone) {
        if (instance_exists(victim.workplace)) victim.workplace.worker = noone;
        with (victim) instance_destroy();
    }
    with (obj_day_controller) if (instance_exists(session)) session.notify_status("Враг прорвался в город!");
    instance_destroy();
    exit;
}
var px = x, py = y;
x += (city[0] - x) / cd * min(walk_speed, cd);
y += (city[1] - y) / cd * min(walk_speed, cd);
if (!unit_clamp(px, py)) {
    // Скольжение вдоль границы линии.
    x = px; y = py;
    x += (city[0] - x) / cd * min(walk_speed, cd);
    if (!unit_clamp(px, py)) {
        x = px; y = py;
        y += (city[1] - y) / cd * min(walk_speed, cd);
        unit_clamp(px, py);
    }
}
