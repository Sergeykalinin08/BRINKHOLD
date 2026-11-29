// Враг-юнит: слайм или гриб. Вызывается после enemy_setup.
faction = 0;
tier = 1;
prev_x = x;
hp = 20;
max_hp = 20;
dmg = 6;
rate = 0.5;
range = 90;
walk_speed = 1.2;
attack_timer = 0;
point_id = -1;
line = -1;
enemy_setup = function(_faction, _tier) {
    faction = _faction;
    tier = _tier;
    var s = enemy_stats(faction, tier);
    hp = s.hp; max_hp = s.hp; dmg = s.dmg; rate = s.rate; range = s.range; walk_speed = s.speed;
    sprite_index = enemy_look(faction, tier);
    image_speed = 0;
    attack_timer = random(1 / rate);
};
