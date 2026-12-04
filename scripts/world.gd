extends Node2D

# Arte original em SVG, importada pelo Godot e desenhada como regiões de atlas.
const GROUND_TEXTURE: Texture2D = preload("res://art/hd/ground_meadow.svg")
const HD_ATLAS: Texture2D = preload("res://art/hd/wild_frontier_atlas.svg")
const ATLAS_CELL := 256.0

# WILD FRONTIER 2D - mundo inicial para Android.
# A arte atual e desenhada por codigo para manter o prototipo leve.
# Sprites CC0 serao integrados em uma etapa propria.

const WORLD_SIZE := Vector2(960.0, 540.0)
const PLAYER_SPEED := 190.0
const JOY_CENTER := Vector2(105.0, 425.0)
const JOY_RADIUS := 62.0
const COLLECT_CENTER := Vector2(850.0, 425.0)
const INTERACTION_RANGE := 82.0

var player_position := Vector2(480.0, 255.0)
var joystick_vector := Vector2.ZERO
var joystick_finger := -1
var joystick_active := false
var wood := 0
var stone := 0
var day_clock := 0.30
var day_number := 1
var hunger := 100.0
var thirst := 100.0
var survival_tick := 0.0
var message := ""
var message_time := 0.0

var harvest_trees: Array[Vector2] = [
    Vector2(255, 220), Vector2(585, 165), Vector2(900, 75)
]
var harvest_rocks: Array[Vector2] = [
    Vector2(330, 155), Vector2(700, 245), Vector2(440, 95)
]
var campfires: Array[Vector2] = []

func _ready() -> void:
    _load_game()
    queue_redraw()

func _process(delta: float) -> void:
    var keyboard_vector := Input.get_vector("move_left", "move_right", "move_up", "move_down")
    var movement := joystick_vector
    if keyboard_vector.length() > 0.1:
        movement = keyboard_vector
    if movement.length() > 1.0:
        movement = movement.normalized()

    player_position += movement * PLAYER_SPEED * delta
    player_position.x = clampf(player_position.x, 28.0, WORLD_SIZE.x - 28.0)
    player_position.y = clampf(player_position.y, 70.0, WORLD_SIZE.y - 25.0)

    day_clock += delta / 720.0
    if day_clock >= 1.0:
        day_clock -= 1.0
        day_number += 1

    survival_tick += delta
    if survival_tick >= 1.0:
        hunger = maxf(0.0, hunger - 0.025)
        thirst = maxf(0.0, thirst - 0.04)
        survival_tick = 0.0
        queue_redraw()

    if message_time > 0.0:
        message_time -= delta
        if message_time <= 0.0:
            message = ""

    if movement.length() > 0.01 or message_time > 0.0:
        queue_redraw()

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
        if event.pressed:
            if local_pos.distance_to(JOY_CENTER) <= 100.0 and joystick_finger == -1:
                joystick_finger = event.index
                joystick_active = true
                _update_joystick(local_pos)
            elif local_pos.distance_to(COLLECT_CENTER) <= 70.0:
                _collect_nearest()
            elif local_pos.distance_to(Vector2(850, 315)) <= 48.0:
                _craft_campfire()
            elif local_pos.distance_to(Vector2(850, 205)) <= 48.0:
                _save_game()
        elif event.index == joystick_finger:
            joystick_finger = -1
            joystick_active = false
            joystick_vector = Vector2.ZERO
            queue_redraw()
    elif event is InputEventScreenDrag and event.index == joystick_finger:
        var local_drag: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
        _update_joystick(local_drag)
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
        var mouse_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
        if mouse_pos.distance_to(COLLECT_CENTER) <= 70.0:
            _collect_nearest()
        elif mouse_pos.distance_to(Vector2(850, 315)) <= 48.0:
            _craft_campfire()
        elif mouse_pos.distance_to(Vector2(850, 205)) <= 48.0:
            _save_game()

func _update_joystick(pos: Vector2) -> void:
    var offset := pos - JOY_CENTER
    if offset.length() > JOY_RADIUS:
        offset = offset.normalized() * JOY_RADIUS
    joystick_vector = offset / JOY_RADIUS
    queue_redraw()

func _collect_nearest() -> void:
    var nearest_tree_index := -1
    var nearest_tree_distance := INF
    for i in range(harvest_trees.size()):
        var distance := player_position.distance_to(harvest_trees[i])
        if distance < nearest_tree_distance:
            nearest_tree_distance = distance
            nearest_tree_index = i

    var nearest_rock_index := -1
    var nearest_rock_distance := INF
    for i in range(harvest_rocks.size()):
        var distance := player_position.distance_to(harvest_rocks[i])
        if distance < nearest_rock_distance:
            nearest_rock_distance = distance
            nearest_rock_index = i

    if nearest_tree_index >= 0 and nearest_tree_distance <= INTERACTION_RANGE and nearest_tree_distance <= nearest_rock_distance:
        harvest_trees.remove_at(nearest_tree_index)
        wood += 3
        _show_message("+3 madeira")
    elif nearest_rock_index >= 0 and nearest_rock_distance <= INTERACTION_RANGE:
        harvest_rocks.remove_at(nearest_rock_index)
        stone += 2
        _show_message("+2 pedra")
    else:
        _show_message("Chegue mais perto de um recurso.")
    queue_redraw()

func _craft_campfire() -> void:
    if wood >= 5 and stone >= 3:
        wood -= 5
        stone -= 3
        campfires.append(player_position + Vector2(0, 18))
        _show_message("Fogueira construída!")
        _save_game(false)
    else:
        _show_message("Fogueira: precisa de 5 madeiras e 3 pedras.")
    queue_redraw()

func _save_game(show_feedback: bool = true) -> void:
    var data := {
        "wood": wood,
        "stone": stone,
        "player_x": player_position.x,
        "player_y": player_position.y,
        "hunger": hunger,
        "thirst": thirst,
        "day_clock": day_clock,
        "day_number": day_number,
        "harvest_trees": _vectors_to_data(harvest_trees),
        "harvest_rocks": _vectors_to_data(harvest_rocks),
        "campfires": _vectors_to_data(campfires)
    }
    var file := FileAccess.open("user://wild_frontier_2d_save.json", FileAccess.WRITE)
    if file == null:
        if show_feedback:
            _show_message("Falha ao salvar.")
        return
    file.store_string(JSON.stringify(data))
    file.close()
    if show_feedback:
        _show_message("Progresso salvo!")

func _vectors_to_data(points: Array[Vector2]) -> Array:
    var result: Array = []
    for point in points:
        result.append([point.x, point.y])
    return result

func _data_to_vectors(value: Variant, fallback: Array[Vector2]) -> Array[Vector2]:
    var result: Array[Vector2] = []
    if value is Array:
        for item in value:
            if item is Array and item.size() >= 2:
                result.append(Vector2(float(item[0]), float(item[1])))
    if result.is_empty() and not value is Array:
        return fallback.duplicate()
    return result

func _load_game() -> void:
    if not FileAccess.file_exists("user://wild_frontier_2d_save.json"):
        return
    var file := FileAccess.open("user://wild_frontier_2d_save.json", FileAccess.READ)
    if file == null:
        return
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    file.close()
    if parsed is Dictionary:
        wood = int(parsed.get("wood", 0))
        stone = int(parsed.get("stone", 0))
        player_position = Vector2(float(parsed.get("player_x", 480.0)), float(parsed.get("player_y", 255.0)))
        hunger = clampf(float(parsed.get("hunger", 100.0)), 0.0, 100.0)
        thirst = clampf(float(parsed.get("thirst", 100.0)), 0.0, 100.0)
        day_clock = fposmod(float(parsed.get("day_clock", 0.30)), 1.0)
        day_number = maxi(1, int(parsed.get("day_number", 1)))
        harvest_trees = _data_to_vectors(parsed.get("harvest_trees", null), harvest_trees)
        harvest_rocks = _data_to_vectors(parsed.get("harvest_rocks", null), harvest_rocks)
        campfires = _data_to_vectors(parsed.get("campfires", null), campfires)

func _show_message(value: String) -> void:
    message = value
    message_time = 2.2
    queue_redraw()

func _draw() -> void:
    draw_texture_rect(GROUND_TEXTURE, Rect2(Vector2.ZERO, WORLD_SIZE), false)
    for p in [Vector2(110,130), Vector2(205,90), Vector2(790,115), Vector2(865,235), Vector2(125,470), Vector2(740,465)]:
        _draw_bush(p)
    _draw_rock(Vector2(675,255))
    for p in [Vector2(65,70), Vector2(360,166), Vector2(905,475), Vector2(45,270), Vector2(300,485)]:
        _draw_tree(p)
    for p in harvest_trees:
        _draw_tree(p)
    for p in harvest_rocks:
        _draw_rock(p)
    _draw_water_feature()
    _draw_night_overlay()
    for p in campfires:
        _draw_campfire(p)
    _draw_player(player_position)
    _draw_touch_controls()
    _draw_hud()

func _draw_night_overlay() -> void:
    var daylight := (sin((day_clock - 0.25) * TAU) + 1.0) * 0.5
    var darkness := (1.0 - daylight) * 0.62
    if darkness > 0.01:
        draw_rect(Rect2(Vector2.ZERO, WORLD_SIZE), Color(0.025, 0.045, 0.12, darkness))

func _draw_campfire(p: Vector2) -> void:
    # Luz quente em camadas, sobreposta ao ambiente noturno.
    draw_circle(p + Vector2(0, -10), 82, Color(1.0, 0.43, 0.10, 0.045))
    draw_circle(p + Vector2(0, -10), 56, Color(1.0, 0.52, 0.13, 0.075))
    draw_circle(p + Vector2(0, -10), 34, Color(1.0, 0.66, 0.24, 0.09))
    _draw_atlas_sprite(p, Vector2(512, 256), Vector2(72, 78), Vector2(0, -8))

func _draw_water_feature() -> void:
    _draw_atlas_sprite(Vector2(808, 61), Vector2(768, 256), Vector2(164, 92))

func _draw_hud() -> void:
    # Painel escuro translúcido melhora a leitura sobre qualquer terreno.
    draw_rect(Rect2(13, 13, 365, 111), Color(0.055, 0.105, 0.075, 0.82), true)
    draw_rect(Rect2(13, 13, 365, 111), Color("#d6c29a"), false, 2.0)
    draw_line(Vector2(26, 62), Vector2(365, 62), Color(0.78, 0.70, 0.51, 0.55), 1.0)
    draw_string(ThemeDB.fallback_font, Vector2(28, 37), "WILD FRONTIER 2D", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#f6edda"))
    draw_string(ThemeDB.fallback_font, Vector2(29, 55), "DIA %d  •  %s" % [day_number, _day_phase_name()], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#d9e4c4"))
    draw_string(ThemeDB.fallback_font, Vector2(28, 84), "MADEIRA: %d   PEDRA: %d" % [wood, stone], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#fff1cf"))
    draw_string(ThemeDB.fallback_font, Vector2(28, 108), "FOME: %d%%   SEDE: %d%%" % [roundi(hunger), roundi(thirst)], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#f4e7c9"))

    _draw_action_button(Vector2(850, 425), "PEGAR")
    _draw_action_button(Vector2(850, 315), "CRIAR")
    _draw_action_button(Vector2(850, 205), "SALVAR")
    draw_string(ThemeDB.fallback_font, Vector2(770, 492), "Aproxime-se e toque", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#f2ead4"))
    if message != "":
        draw_rect(Rect2(320, 125, 320, 35), Color(0.055, 0.105, 0.075, 0.82), true)
        draw_string(ThemeDB.fallback_font, Vector2(480, 149), message, HORIZONTAL_ALIGNMENT_CENTER, -1, 16, Color("#fff4d7"))

func _draw_action_button(center: Vector2, caption: String) -> void:
    draw_circle(center + Vector2(0, 3), 46, Color(0.02, 0.045, 0.03, 0.34))
    draw_circle(center, 43, Color("#263d2d"))
    draw_circle(center, 37, Color("#3b5940"))
    draw_arc(center, 43, 0.0, TAU, 56, Color("#e5d5b3"), 3.0)
    draw_arc(center, 36, 0.0, TAU, 48, Color(0.73, 0.79, 0.59, 0.52), 1.5)
    draw_string(ThemeDB.fallback_font, center + Vector2(-30, 5), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#fff4d7"))

func _draw_player(p: Vector2) -> void:
    _draw_atlas_sprite(p, Vector2(256, 256), Vector2(56, 70), Vector2(0, -5))

func _draw_touch_controls() -> void:
    draw_circle(JOY_CENTER, 54, Color(0.05, 0.08, 0.06, 0.35))
    draw_arc(JOY_CENTER, 54, 0.0, TAU, 48, Color(0.92, 0.91, 0.78, 0.65), 3.0)
    var knob_pos := JOY_CENTER + joystick_vector * JOY_RADIUS
    draw_circle(knob_pos, 23, Color(0.88, 0.86, 0.72, 0.78))
    draw_arc(knob_pos, 23, 0.0, TAU, 32, Color("#f5edcf"), 2.0)
    draw_string(ThemeDB.fallback_font, Vector2(185, 438), "TOQUE E ARRASTE", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#f2ead4"))

func _draw_tree(p: Vector2) -> void:
    # Alterna carvalho, pinheiro e árvore jovem sem aleatoriedade entre frames.
    var variant := absi(roundi(p.x + p.y)) % 3
    _draw_atlas_sprite(p, Vector2(float(variant) * ATLAS_CELL, 0), Vector2(112, 126), Vector2(0, -8))

func _draw_bush(p: Vector2) -> void:
    _draw_atlas_sprite(p, Vector2(768, 0), Vector2(78, 66), Vector2(0, -3))

func _draw_rock(p: Vector2) -> void:
    _draw_atlas_sprite(p, Vector2(0, 256), Vector2(68, 56), Vector2(0, -3))

func _draw_atlas_sprite(center: Vector2, source: Vector2, size: Vector2, offset: Vector2 = Vector2.ZERO) -> void:
    var destination := Rect2(center + offset - size * 0.5, size)
    var source_rect := Rect2(source, Vector2(ATLAS_CELL, ATLAS_CELL))
    draw_texture_rect_region(HD_ATLAS, destination, source_rect)

func _day_phase_name() -> String:
    if day_clock < 0.20 or day_clock >= 0.80:
        return "NOITE"
    if day_clock < 0.30:
        return "AMANHECER"
    if day_clock < 0.70:
        return "DIA"
    return "ENTARDECER"

func paint_oval(rect: Rect2, color: Color) -> void:
    var points := PackedVector2Array()
    var center: Vector2 = rect.position + rect.size / 2.0
    var radii: Vector2 = rect.size / 2.0
    for i in range(32):
        var angle: float = TAU * float(i) / 32.0
        points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
    draw_colored_polygon(points, color)
