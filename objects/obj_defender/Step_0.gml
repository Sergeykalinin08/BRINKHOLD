// Глубина по подошве спрайта, чтобы юнит не прятался под зданиями и другими юнитами.
var foot = y + (sprite_get_bbox_bottom(sprite_index) + 1 - sprite_get_yoffset(sprite_index)) * image_yscale;
depth = world_depth(foot);
// Разворот модельки на 180°: движение влево — зеркалим спрайт.
if (x != prev_x) image_xscale = x < prev_x ? -1 : 1;
prev_x = x;
var dt = min(delta_time / 1000000, 0.1);
attack_timer += dt;
var clock = instance_find(obj_day_controller, 0);
var night = instance_exists(clock) && clock.phase == "night";

// Защитник не пересекает border локаций: нельзя выходить из клеток своей линии.
unit_clamp = function(_px, _py) {
    var l = unit_line_at(x, y);
    if (l >= 0 && l != line) { x = _px; y = _py; return false; }
    return true;
};

if (night) {
    // Ночью защитник держит свою линию и атакует только врагов на ней.
    // Перестановка на другую линию — только по приказу игрока.
    foe=noone;
    fd=10000000;
    with (obj_enemy) {
        if (other.line < 0 || unit_line_at(x, y) != other.line) continue;
        var d = point_distance(x, y, other.x, other.y);
        if (d < other.fd) { other.fd = d; other.foe = id; }
    }
    var px = x, py = y;
    if (foe != noone) {
        if (fd > range) {
            var step = min(walk_speed, fd - range);
            x += (foe.x - x) / fd * step;
            y += (foe.y - y) / fd * step;
        } else if (attack_timer >= 1 / rate) {
            attack_timer = 0;
            foe.hp -= dmg;
            if (foe.hp <= 0) {
                // Рейтинг за убийство: T1 = 1, T2 = 2, T3 = 3.
                global.player_rating += foe.tier;
                if (foe.point_id >= 0) {
                    var campaign = instance_find(obj_campaign_controller, 0);
                    if (instance_exists(campaign)) campaign.point_kill(foe.point_id);
                }
                with (foe) instance_destroy();
            }
        }
    } else {
        // Врагов на линии нет — возвращаться в указанную зону отдыха.
        var dist = point_distance(x, y, target_x, target_y);
        if (dist > 2) {
            var step2 = min(walk_speed, dist);
            x += (target_x - x) / dist * step2;
            y += (target_y - y) / dist * step2;
        }
    }
    unit_clamp(px, py);
    exit;
}

// Днём: исполнить приказ игрока о перестановке, иначе ходить в пределах своей линии.
if (order_line >= 0 && order_line != line) unit_goto_line(order_line);
order_line = -1;
if (state == "to_line") {
    var dist = point_distance(x, y, target_x, target_y);
    if (dist <= 2) state = "wander";
    else {
        var px = x, py = y;
        var step = min(walk_speed, dist);
        x += (target_x - x) / dist * step;
        y += (target_y - y) / dist * step;
        // Возвращение в свою линию снаружи разрешено; выход из линии — нет.
        if (unit_line_at(px, py) == line) unit_clamp(px, py);
    }
} else {
    var dist = point_distance(x, y, target_x, target_y);
    if (dist > 2) {
        var px = x, py = y;
        var step = min(walk_speed, dist);
        x += (target_x - x) / dist * step;
        y += (target_y - y) / dist * step;
        unit_clamp(px, py);
    } else if (pause > 0) pause--;
    else {
        // Новая случайная точка только в пределах клеток своей линии.
        var cells = unit_line_cells(line);
        if (array_length(cells) > 0) {
            var c = cells[irandom(array_length(cells) - 1)];
            target_x = c[0] + irandom_range(-16, 16);
            target_y = c[1] + irandom_range(-8, 8);
        }
        pause = 90 + irandom(150);
    }
}
