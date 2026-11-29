// Выделение защитников рамкой при зажатой ЛКМ и автобаланс линий.
if (global.settings_open) {
    // Перетаскивание ползунков настроек зажатой ЛКМ.
    settings_step();
    exit;
}
if (global.mini_menu_open) exit;

if (sel_active) {
    sel_x2 = mouse_x;
    sel_y2 = mouse_y;
    if (!mouse_check_button(mb_left)) {
        sel_active = false;
        var drag = abs(sel_x2 - sel_x1) >= 6 || abs(sel_y2 - sel_y1) >= 6;
        if (!drag) {
            // Клик по линии отправляет выделенных защитников туда пешком.
            var click_line = unit_line_at(sel_x2, sel_y2);
            if (click_line >= 0) {
                sel_target_line = click_line;
                with (obj_defender) if (selected) { order_line = other.sel_target_line; selected = false; }
            }
        } else {
            with (obj_defender) selected = false;
            var l = min(sel_x1, sel_x2), r = max(sel_x1, sel_x2);
            var t = min(sel_y1, sel_y2), b = max(sel_y1, sel_y2);
            with (obj_defender) if (x >= l && x <= r && y >= t && y <= b) selected = true;
        }
    }
}

// Авто-линии: защитники сами перераспределяются поровну по живым линиям.
if (global.auto_lines && instance_number(obj_defender) > 0) {
    auto_timer++;
    if (auto_timer >= 90) {
        auto_timer = 0;
        var lines = unit_alive_lines();
        counts = [0, 0, 0, 0];
        with (obj_defender) if (line >= 0 && line < 4) other.counts[line]++;
        var avg = instance_number(obj_defender) / array_length(lines);
        for (var li = 0; li < array_length(lines); li++) {
            bal_line = lines[li];
            if (counts[bal_line] <= avg + 0.5) continue;
            // Лишние с этой линии переходят на самую пустую живую линию.
            target_line = lines[0];
            best = counts[target_line];
            for (var lj = 0; lj < array_length(lines); lj++) {
                cand = lines[lj];
                if (counts[cand] < best) { best = counts[cand]; target_line = cand; }
            }
            if (target_line == bal_line) continue;
            moved = 0;
            to_move = floor(counts[bal_line] - avg);
            with (obj_defender) {
                if (other.moved >= other.to_move) continue;
                if (line == other.bal_line) { order_line = other.target_line; other.moved++; }
            }
            counts[bal_line] -= moved;
            counts[target_line] += moved;
        }
    }
}
