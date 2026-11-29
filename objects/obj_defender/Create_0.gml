// Защитник поселения: ополченец, мечник или лучник. Вызывается после unit_setup.
kind = "militia";
line = -1;
selected = false;
order_line = -1;
prev_x = x;
state = "to_line";
target_x = x;
target_y = y;
pause = 0;
hp = 20;
max_hp = 20;
dmg = 4;
rate = 0.6;
range = 16;
walk_speed = 1.7;
attack_timer = 0;
unit_setup = function(_kind) {
    kind = _kind;
    var s = defender_stats(kind);
    hp = s.hp; max_hp = s.hp; dmg = s.dmg; rate = s.rate; range = s.range; walk_speed = s.speed;
    var look = defender_look(kind);
    sprite_index = look[0];
    image_blend = look[1];
    image_speed = 0;
};
unit_goto_line = function(_line) {
    line = _line;
    state = "to_line";
    var cells = unit_rest_cells(line);
    if (array_length(cells) > 0) {
        var c = cells[irandom(array_length(cells) - 1)];
        target_x = c[0] + irandom_range(-14, 14);
        target_y = c[1] + irandom_range(-7, 7);
    }
};
