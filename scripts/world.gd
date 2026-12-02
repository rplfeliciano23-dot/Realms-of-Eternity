extends Node2D

# WILD FRONTIER 2D - mundo inicial para Android.
# A arte atual e desenhada por codigo para manter o prototipo leve.
# Sprites CC0 serao integrados em uma etapa propria.

const WORLD_SIZE := Vector2(960.0, 540.0)
const VIEW_SIZE := Vector2(960.0, 540.0)
const WORLD_SEED := 27491
const CHUNK_LOAD_RADIUS := 1
const PLAYER_SPEED := 190.0
const PLAYER_ACCELERATION := 780.0
const PLAYER_DECELERATION := 980.0
const JOY_CENTER := Vector2(105.0, 425.0)
const JOY_RADIUS := 62.0
const COLLECT_CENTER := Vector2(850.0, 425.0)
const INVENTORY_CENTER := Vector2(850.0, 95.0)
const INVENTORY_PANEL := Rect2(250.0, 140.0, 460.0, 260.0)
const INTERACTION_RANGE := 82.0

var rng := RandomNumberGenerator.new()
var chunk_generator: WorldChunkGenerator = WorldChunkGenerator.new()
var loaded_chunks: Dictionary = {}
var last_chunk_center := Vector2i(2147483647, 2147483647)
var camera_offset := Vector2.ZERO
var player_position := Vector2(480.0, 255.0)
var player_velocity := Vector2.ZERO
var player_facing := Vector2.DOWN
var player_walk_phase := 0.0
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
var fauna_update_accumulator := 0.0
var message := ""
var message_time := 0.0
var inventory_open := false

var harvest_trees: Array[Vector2] = [
    Vector2(255, 220), Vector2(585, 165), Vector2(900, 75)
]
var harvest_rocks: Array[Vector2] = [
    Vector2(330, 155), Vector2(700, 245), Vector2(440, 95)
]
var campfires: Array[Vector2] = []
var harvested_chunk_positions: Array[Vector2] = []

# Fauna ambiente: animais vagam pelo mapa e fogem quando o jogador se aproxima.
var animals: Array[Dictionary] = [
    {"species": "deer", "position": Vector2(155, 180), "direction": Vector2(0.8, 0.25), "speed": 34.0, "turn_timer": 1.4},
    {"species": "rabbit", "position": Vector2(625, 395), "direction": Vector2(-0.5, 0.7), "speed": 48.0, "turn_timer": 0.8},
    {"species": "rabbit", "position": Vector2(470, 125), "direction": Vector2(0.3, 0.9), "speed": 44.0, "turn_timer": 2.1}
]

func _ready() -> void:
    rng.seed = WORLD_SEED
    _load_game()
    _refresh_loaded_chunks()
    _update_camera()
    queue_redraw()

func _process(delta: float) -> void:
    var keyboard_vector := Input.get_vector("move_left", "move_right", "move_up", "move_down")
    var movement := joystick_vector
    if keyboard_vector.length() > 0.1:
        movement = keyboard_vector
    if movement.length() > 1.0:
        movement = movement.normalized()

    # Aceleracao e desaceleracao graduais deixam o controle menos seco.
    var target_velocity := movement * PLAYER_SPEED
    if movement.length() > 0.08:
        player_velocity = player_velocity.move_toward(target_velocity, PLAYER_ACCELERATION * delta)
        # Preserva a direcao diagonal para a animacao, sem alterar a velocidade.
        player_facing = movement.normalized()
    else:
        player_velocity = player_velocity.move_toward(Vector2.ZERO, PLAYER_DECELERATION * delta)

    _move_player_with_collisions(delta)
    _refresh_loaded_chunks()
    _update_camera()
    if player_velocity.length() > 8.0:
        player_walk_phase += delta * minf(player_velocity.length() / PLAYER_SPEED, 1.0) * 11.0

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

    fauna_update_accumulator += delta
    var fauna_moved := false
    if fauna_update_accumulator >= 0.08:
        var fauna_delta := fauna_update_accumulator
        fauna_update_accumulator = 0.0
        fauna_moved = _update_animals(fauna_delta)

    if player_velocity.length() > 0.5 or message_time > 0.0 or fauna_moved:
        queue_redraw()


func _move_player_with_collisions(delta: float) -> void:
    # Resolve X e Y separadamente para permitir deslizar pelas bordas.
    var next_x := player_position + Vector2(player_velocity.x * delta, 0.0)
    if not _is_position_blocked(next_x):
        player_position.x = next_x.x
    else:
        player_velocity.x = 0.0

    var next_y := player_position + Vector2(0.0, player_velocity.y * delta)
    if not _is_position_blocked(next_y):
        player_position.y = next_y.y
    else:
        player_velocity.y = 0.0


func _is_position_blocked(candidate: Vector2) -> bool:
    const PLAYER_RADIUS := 13.0
    var candidate_chunk := Vector2i(floori(candidate.x / WorldChunkGenerator.CHUNK_SIZE), floori(candidate.y / WorldChunkGenerator.CHUNK_SIZE))
    for coord in loaded_chunks.keys():
        if absi(coord.x - candidate_chunk.x) > 1 or absi(coord.y - candidate_chunk.y) > 1:
            continue
        var chunk: Dictionary = loaded_chunks[coord]
        for p in chunk["trees"]:
            if candidate.distance_to(p) < PLAYER_RADIUS + 19.0:
                return true
        for p in chunk["rocks"]:
            if candidate.distance_to(p) < PLAYER_RADIUS + 20.0:
                return true
        for p in chunk["bushes"]:
            if candidate.distance_to(p) < PLAYER_RADIUS + 17.0:
                return true
    for p in harvest_trees:
        if candidate.distance_to(p) < PLAYER_RADIUS + 19.0:
            return true
    for p in harvest_rocks:
        if candidate.distance_to(p) < PLAYER_RADIUS + 20.0:
            return true
    return false

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
        if event.pressed:
            if inventory_open:
                if local_pos.distance_to(INVENTORY_CENTER) <= 48.0 or Rect2(620.0, 145.0, 78.0, 52.0).has_point(local_pos) or not INVENTORY_PANEL.has_point(local_pos):
                    inventory_open = false
                    queue_redraw()
                return
            if local_pos.distance_to(INVENTORY_CENTER) <= 48.0:
                inventory_open = true
                queue_redraw()
            elif local_pos.distance_to(JOY_CENTER) <= 100.0 and joystick_finger == -1:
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
        if inventory_open:
            if mouse_pos.distance_to(INVENTORY_CENTER) <= 48.0 or Rect2(620.0, 145.0, 78.0, 52.0).has_point(mouse_pos) or not INVENTORY_PANEL.has_point(mouse_pos):
                inventory_open = false
                queue_redraw()
        elif mouse_pos.distance_to(INVENTORY_CENTER) <= 48.0:
            inventory_open = true
            queue_redraw()
        elif mouse_pos.distance_to(COLLECT_CENTER) <= 70.0:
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
    var nearest_distance := INF
    var target_kind := ""
    var target_position := Vector2.ZERO
    var target_index := -1
    var target_chunk := Vector2i.ZERO

    # Recursos do cenário inicial continuam compatíveis com o protótipo.
    for i in range(harvest_trees.size()):
        var distance := player_position.distance_to(harvest_trees[i])
        if distance < nearest_distance:
            nearest_distance = distance
            target_kind = "legacy_tree"
            target_position = harvest_trees[i]
            target_index = i
    for i in range(harvest_rocks.size()):
        var legacy_rock_distance := player_position.distance_to(harvest_rocks[i])
        if legacy_rock_distance < nearest_distance:
            nearest_distance = legacy_rock_distance
            target_kind = "legacy_rock"
            target_position = harvest_rocks[i]
            target_index = i

    # Também permite colher árvores e pedras geradas nos chunks procedurais.
    for coord in loaded_chunks.keys():
        var chunk: Dictionary = loaded_chunks[coord]
        for i in range(chunk["trees"].size()):
            var tree_position: Vector2 = chunk["trees"][i]
            var tree_distance := player_position.distance_to(tree_position)
            if tree_distance < nearest_distance:
                nearest_distance = tree_distance
                target_kind = "chunk_tree"
                target_position = tree_position
                target_index = i
                target_chunk = coord
        for i in range(chunk["rocks"].size()):
            var rock_position: Vector2 = chunk["rocks"][i]
            var rock_distance := player_position.distance_to(rock_position)
            if rock_distance < nearest_distance:
                nearest_distance = rock_distance
                target_kind = "chunk_rock"
                target_position = rock_position
                target_index = i
                target_chunk = coord

    if nearest_distance > INTERACTION_RANGE or target_kind == "":
        _show_message("Chegue mais perto de um recurso.")
        return

    match target_kind:
        "legacy_tree":
            harvest_trees.remove_at(target_index)
            wood += 3
        "legacy_rock":
            harvest_rocks.remove_at(target_index)
            stone += 2
        "chunk_tree":
            var tree_chunk_data: Dictionary = loaded_chunks[target_chunk]
            tree_chunk_data["trees"].remove_at(target_index)
            loaded_chunks[target_chunk] = tree_chunk_data
            wood += 3
        "chunk_rock":
            var rock_chunk_data: Dictionary = loaded_chunks[target_chunk]
            rock_chunk_data["rocks"].remove_at(target_index)
            loaded_chunks[target_chunk] = rock_chunk_data
            stone += 2

    if target_kind.ends_with("tree"):
        harvested_chunk_positions.append(target_position)
        _show_message("+3 madeira")
    else:
        harvested_chunk_positions.append(target_position)
        _show_message("+2 pedra")
    _save_game(false)
    queue_redraw()


func _apply_harvested_to_chunk(chunk: Dictionary) -> Dictionary:
    for saved_position in harvested_chunk_positions:
        var p: Vector2 = saved_position
        if chunk["trees"].has(p):
            chunk["trees"].erase(p)
        if chunk["rocks"].has(p):
            chunk["rocks"].erase(p)
        if chunk["bushes"].has(p):
            chunk["bushes"].erase(p)
    return chunk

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
        "campfires": _vectors_to_data(campfires),
        "harvested_chunk_positions": _vectors_to_data(harvested_chunk_positions)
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
        harvested_chunk_positions = _data_to_vectors(parsed.get("harvested_chunk_positions", null), harvested_chunk_positions)

func _show_message(value: String) -> void:
    message = value
    message_time = 2.2
    queue_redraw()

func _draw() -> void:
    draw_set_transform(-camera_offset, 0.0, Vector2.ONE)
    _draw_world_chunks()
    _draw_sorted_world_objects()
    _draw_night_overlay()
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    _draw_touch_controls()
    _draw_hud()


func _update_camera() -> void:
    camera_offset = player_position - VIEW_SIZE * 0.5


func _refresh_loaded_chunks() -> void:
    var center := Vector2i(floori(player_position.x / WorldChunkGenerator.CHUNK_SIZE), floori(player_position.y / WorldChunkGenerator.CHUNK_SIZE))
    if center == last_chunk_center:
        return
    last_chunk_center = center
    var required: Dictionary = {}
    for y in range(center.y - CHUNK_LOAD_RADIUS, center.y + CHUNK_LOAD_RADIUS + 1):
        for x in range(center.x - CHUNK_LOAD_RADIUS, center.x + CHUNK_LOAD_RADIUS + 1):
            var coord := Vector2i(x, y)
            required[coord] = true
            if not loaded_chunks.has(coord):
                loaded_chunks[coord] = _apply_harvested_to_chunk(chunk_generator.generate_chunk(x, y, WORLD_SEED))
    for coord in loaded_chunks.keys():
        if not required.has(coord):
            loaded_chunks.erase(coord)


func _draw_world_chunks() -> void:
    for chunk in loaded_chunks.values():
        var origin: Vector2 = chunk["origin"]
        var biome := String(chunk["biome"])
        var ground := Color("#668f55")
        match biome:
            "plains": ground = Color("#8cae62")
            "desert": ground = Color("#c6a66a")
            "snow": ground = Color("#c4d0cf")
            "swamp": ground = Color("#536f50")
        var chunk_rect := Rect2(origin, Vector2(WorldChunkGenerator.CHUNK_SIZE, WorldChunkGenerator.CHUNK_SIZE))
        if not _world_rect_is_visible(chunk_rect):
            continue
        draw_rect(chunk_rect, ground)
        var ground_details: Array = chunk.get("ground_details", [])
        for i in range(ground_details.size()):
            var p: Vector2 = ground_details[i]
            var detail := Color("#759d61")
            if biome == "desert":
                detail = Color("#d9bd82") if i % 2 == 0 else Color("#a98b59")
            elif biome == "snow":
                detail = Color("#e3e9e5")
            elif biome == "swamp":
                detail = Color("#78906a")
            elif i % 3 == 0:
                detail = Color("#527b48")
            draw_line(p, p + Vector2(-1.5 if i % 2 == 0 else 1.5, 3.5), detail, 2.0)
        for pond in chunk["ponds"]:
            draw_circle(pond, 54.0, Color("#426f78"))
            draw_circle(pond, 46.0, Color("#57909a"))
            draw_arc(pond, 36.0, PI, TAU, 24, Color("#8db7b0"), 3.0)

func _draw_ground_details() -> void:
    # Pequenas manchas de vegetacao quebram a repeticao do chao sem pesar no Android.
    for i in range(58):
        var p := Vector2(rng.randf_range(18.0, 942.0), rng.randf_range(82.0, 520.0))
        if p.distance_to(Vector2(805, 60)) < 95.0:
            continue
        var leaf_color := Color("#8eae6d") if i % 3 == 0 else Color("#527b48")
        draw_line(p, p + Vector2(-3.0, -5.0), leaf_color, 2.0, true)
        draw_line(p + Vector2(1.0, 1.0), p + Vector2(4.0, -4.0), leaf_color, 2.0, true)
    # Flores pequenas, agrupadas em pontos fixos para nao piscar entre frames.
    var flower_spots := [Vector2(175, 250), Vector2(520, 115), Vector2(755, 420), Vector2(390, 455), Vector2(90, 345), Vector2(625, 300)]
    for i in range(flower_spots.size()):
        var p: Vector2 = flower_spots[i]
        var petal := Color("#e7d9a0") if i % 2 == 0 else Color("#d9b5a1")
        draw_line(p + Vector2(0, 5), p + Vector2(0, -4), Color("#456c3d"), 2.0, true)
        draw_circle(p + Vector2(-3, -5), 2.2, petal)
        draw_circle(p + Vector2(3, -5), 2.2, petal)
        draw_circle(p, 2.0, Color("#e9bd55"))

func _world_rect_is_visible(world_rect: Rect2) -> bool:
    var visible_rect := Rect2(camera_offset - Vector2(120.0, 120.0), VIEW_SIZE + Vector2(240.0, 240.0))
    return visible_rect.intersects(world_rect)


func _position_is_visible(world_position: Vector2) -> bool:
    return _world_rect_is_visible(Rect2(world_position - Vector2(100.0, 110.0), Vector2(200.0, 220.0)))


func _draw_sorted_world_objects() -> void:
    var objects: Array[Dictionary] = []
    for chunk in loaded_chunks.values():
        var chunk_origin: Vector2 = chunk["origin"]
        if not _world_rect_is_visible(Rect2(chunk_origin, Vector2(WorldChunkGenerator.CHUNK_SIZE, WorldChunkGenerator.CHUNK_SIZE))):
            continue
        for p in chunk["bushes"]:
            objects.append({"kind": "bush", "position": p})
        for p in chunk["trees"]:
            objects.append({"kind": "tree", "position": p})
        for p in chunk["rocks"]:
            objects.append({"kind": "rock", "position": p})
    for p in harvest_trees:
        if _position_is_visible(p):
            objects.append({"kind": "tree", "position": p})
    for p in harvest_rocks:
        if _position_is_visible(p):
            objects.append({"kind": "rock", "position": p})
    for p in campfires:
        if _position_is_visible(p):
            objects.append({"kind": "fire", "position": p})
    for animal in animals:
        if _position_is_visible(animal["position"]):
            objects.append({"kind": "animal", "position": animal["position"], "animal": animal})
    objects.append({"kind": "player", "position": player_position})
    objects.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
        return float(a["position"].y) < float(b["position"].y)
    )
    for item in objects:
        var p: Vector2 = item["position"]
        match String(item["kind"]):
            "bush":
                _draw_bush(p)
            "tree":
                _draw_tree(p)
            "rock":
                _draw_rock(p)
            "fire":
                _draw_campfire(p)
            "animal":
                _draw_animal(p, item["animal"])
            "player":
                _draw_player(p)

func _draw_night_overlay() -> void:
    var daylight := (sin((day_clock - 0.25) * TAU) + 1.0) * 0.5
    var darkness := (1.0 - daylight) * 0.62
    if darkness > 0.01:
        draw_rect(Rect2(camera_offset, VIEW_SIZE), Color(0.025, 0.045, 0.12, darkness))

func _draw_campfire(p: Vector2) -> void:
    # Halo quente desenhado por cima da camada noturna.
    draw_circle(p + Vector2(0, -8), 78, Color(1.0, 0.48, 0.12, 0.055))
    draw_circle(p + Vector2(0, -8), 49, Color(1.0, 0.58, 0.18, 0.09))
    paint_oval(Rect2(p + Vector2(-22, 9), Vector2(44, 13)), Color(0, 0, 0, 0.22))
    draw_line(p + Vector2(-15, 5), p + Vector2(15, -3), Color("#65452f"), 7.0)
    draw_line(p + Vector2(-13, -3), p + Vector2(14, 6), Color("#795239"), 7.0)
    draw_colored_polygon(PackedVector2Array([
        p + Vector2(-8, 1), p + Vector2(-5, -16), p + Vector2(1, -28),
        p + Vector2(8, -14), p + Vector2(7, 1)
    ]), Color("#e58a32"))
    draw_colored_polygon(PackedVector2Array([
        p + Vector2(-3, 1), p + Vector2(0, -13), p + Vector2(4, -4)
    ]), Color("#ffd36a"))

func _draw_water_feature() -> void:
    paint_oval(Rect2(Vector2(735, 25), Vector2(145, 72)), Color("#426f78"))
    paint_oval(Rect2(Vector2(744, 32), Vector2(125, 55)), Color("#57909a"))
    draw_arc(Vector2(790, 53), 43, PI, TAU, 24, Color("#8db7b0"), 3.0)

func _draw_hud() -> void:
    draw_string(ThemeDB.fallback_font, Vector2(24, 34), "WILD FRONTIER 2D", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#f2ead4"))
    draw_string(ThemeDB.fallback_font, Vector2(26, 54), "DIA %d  •  %s" % [day_number, _day_phase_name()], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#e0e6c8"))
    draw_string(ThemeDB.fallback_font, Vector2(24, 86), "MADEIRA: %d   PEDRA: %d" % [wood, stone], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#fff2cf"))
    draw_string(ThemeDB.fallback_font, Vector2(24, 110), "FOME: %d%%   SEDE: %d%%" % [roundi(hunger), roundi(thirst)], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#fff2cf"))

    _draw_action_button(Vector2(850, 425), "PEGAR")
    _draw_action_button(Vector2(850, 315), "CRIAR")
    _draw_action_button(Vector2(850, 205), "SALVAR")
    _draw_inventory_button()
    if inventory_open:
        _draw_inventory_panel()
    draw_string(ThemeDB.fallback_font, Vector2(770, 492), "Aproxime-se e toque", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#f2ead4"))
    if message != "":
        draw_string(ThemeDB.fallback_font, Vector2(480, 145), message, HORIZONTAL_ALIGNMENT_CENTER, -1, 16, Color("#fff4d7"))

func _draw_inventory_button() -> void:
    var center := INVENTORY_CENTER
    draw_circle(center, 43, Color(0.12, 0.18, 0.12, 0.88))
    draw_circle(center, 36, Color("#6f8d58"))
    draw_arc(center, 43, 0.0, TAU, 48, Color("#f1e8c9"), 3.0)
    draw_string(ThemeDB.fallback_font, center + Vector2(-27, 5), "BOLSA", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#fff4d7"))

func _draw_inventory_panel() -> void:
    draw_rect(Rect2(Vector2.ZERO, WORLD_SIZE), Color(0.015, 0.025, 0.02, 0.62))
    draw_rect(INVENTORY_PANEL, Color("#29382b"))
    draw_rect(INVENTORY_PANEL, Color("#d8c69b"), false, 4.0)
    draw_string(ThemeDB.fallback_font, Vector2(285, 184), "INVENTÁRIO", HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Color("#f4e8c9"))
    draw_string(ThemeDB.fallback_font, Vector2(285, 211), "RECURSOS COLETADOS", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#b9c9a5"))
    draw_rect(Rect2(282, 229, 396, 1), Color("#71836a"))
    draw_circle(Vector2(310, 270), 13, Color("#9a7048"))
    draw_string(ThemeDB.fallback_font, Vector2(340, 276), "MADEIRA", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("#f4e8c9"))
    draw_string(ThemeDB.fallback_font, Vector2(625, 276), str(wood), HORIZONTAL_ALIGNMENT_RIGHT, -1, 22, Color("#f2d39b"))
    draw_circle(Vector2(310, 319), 13, Color("#9aa39a"))
    draw_string(ThemeDB.fallback_font, Vector2(340, 325), "PEDRA", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("#f4e8c9"))
    draw_string(ThemeDB.fallback_font, Vector2(625, 325), str(stone), HORIZONTAL_ALIGNMENT_RIGHT, -1, 22, Color("#d4ddd0"))
    draw_rect(Rect2(620, 145, 78, 52), Color("#72513b"))
    draw_rect(Rect2(620, 145, 78, 52), Color("#e6d4ad"), false, 2.0)
    draw_string(ThemeDB.fallback_font, Vector2(640, 178), "FECHAR", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#fff4d7"))
    draw_string(ThemeDB.fallback_font, Vector2(285, 370), "Toque fora do painel ou em FECHAR para voltar.", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#c4cfb8"))

func _draw_action_button(center: Vector2, caption: String) -> void:
    draw_circle(center, 43, Color(0.12, 0.18, 0.12, 0.78))
    draw_arc(center, 43, 0.0, TAU, 48, Color("#f1e8c9"), 3.0)
    draw_string(ThemeDB.fallback_font, center + Vector2(-31, 5), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#fff4d7"))

func _update_animals(delta: float) -> bool:
    var changed := false
    for animal in animals:
        var pos: Vector2 = animal["position"]
        var direction: Vector2 = animal["direction"]
        var velocity: Vector2 = animal.get("velocity", Vector2.ZERO)
        var distance_to_player := pos.distance_to(player_position)
        var fleeing := distance_to_player < 145.0
        var target_direction := direction

        if fleeing:
            # Fuga com direção antecipada e curva gradual, sem virada instantânea.
            target_direction = (pos - player_position).normalized()
            if target_direction.length_squared() < 0.01:
                target_direction = Vector2.RIGHT
            animal["pause_timer"] = 0.0
            animal["turn_timer"] = 0.35
        else:
            var pause_timer := maxf(0.0, float(animal.get("pause_timer", 0.0)) - delta)
            animal["pause_timer"] = pause_timer
            animal["turn_timer"] = float(animal.get("turn_timer", 1.0)) - delta
            if float(animal["turn_timer"]) <= 0.0:
                var angle := rng.randf_range(-1.15, 1.15)
                target_direction = direction.rotated(angle).normalized()
                animal["turn_timer"] = rng.randf_range(1.6, 3.8)
                # Pequenas pausas dão ritmo de animal explorando o ambiente.
                if rng.randf() < 0.22:
                    animal["pause_timer"] = rng.randf_range(0.35, 0.9)

        var turn_rate := 2.2 if fleeing else 1.25
        direction = direction.move_toward(target_direction, turn_rate * delta).normalized()
        var base_speed := float(animal["speed"])
        var target_speed := base_speed * (2.0 if fleeing else 0.72)
        if float(animal.get("pause_timer", 0.0)) > 0.0 and not fleeing:
            target_speed = 0.0

        var acceleration := 115.0 if fleeing else 55.0
        velocity = velocity.move_toward(direction * target_speed, acceleration * delta)

        # Evita árvores, arbustos e pedras, tentando deslizar pelo eixo livre.
        var movement := velocity * delta
        var next_position := pos + movement
        if _is_animal_position_blocked(next_position):
            var x_position := pos + Vector2(movement.x, 0.0)
            var y_position := pos + Vector2(0.0, movement.y)
            var moved := false
            if not _is_animal_position_blocked(x_position):
                pos.x = x_position.x
                moved = true
            if not _is_animal_position_blocked(y_position):
                pos.y = y_position.y
                moved = true
            if not moved:
                direction = direction.rotated(rng.randf_range(1.2, 2.4)).normalized()
                velocity *= 0.25
        else:
            pos = next_position

        # Sem bordas globais: a fauna pode atravessar regioes e biomas.
        animal["position"] = pos
        animal["direction"] = direction
        animal["velocity"] = velocity

        if velocity.length() > 3.0:
            animal["walk_phase"] = float(animal.get("walk_phase", 0.0)) + delta * (velocity.length() / 9.0)
        changed = changed or velocity.length() > 0.5 or movement.length() > 0.1
    return changed


func _is_animal_position_blocked(candidate: Vector2) -> bool:
    const ANIMAL_RADIUS := 10.0
    var candidate_chunk := Vector2i(floori(candidate.x / WorldChunkGenerator.CHUNK_SIZE), floori(candidate.y / WorldChunkGenerator.CHUNK_SIZE))
    for coord in loaded_chunks.keys():
        if absi(coord.x - candidate_chunk.x) > 1 or absi(coord.y - candidate_chunk.y) > 1:
            continue
        var chunk: Dictionary = loaded_chunks[coord]
        for p in chunk["trees"]:
            if candidate.distance_to(p) < ANIMAL_RADIUS + 23.0:
                return true
        for p in chunk["rocks"]:
            if candidate.distance_to(p) < ANIMAL_RADIUS + 23.0:
                return true
        for p in chunk["bushes"]:
            if candidate.distance_to(p) < ANIMAL_RADIUS + 20.0:
                return true
    for p in harvest_trees:
        if candidate.distance_to(p) < ANIMAL_RADIUS + 23.0:
            return true
    for p in harvest_rocks:
        if candidate.distance_to(p) < ANIMAL_RADIUS + 23.0:
            return true
    return false

func _draw_animal(p: Vector2, animal: Dictionary) -> void:
    var is_deer := String(animal["species"]) == "deer"
    var scale := 1.0 if is_deer else 0.72
    var fur := Color("#a9784d") if is_deer else Color("#b88c61")
    var gait := sin(float(animal.get("walk_phase", 0.0)))
    var bob := absf(gait) * (2.0 if is_deer else 1.5)
    p.y -= bob
    var shadow_size := Vector2(34.0, 12.0) if is_deer else Vector2(23.0, 9.0)
    paint_oval(Rect2(p + Vector2(-shadow_size.x * 0.5, 7), shadow_size), Color(0.03, 0.05, 0.03, 0.25))
    # Corpo e pernas em silhuetas simples, mantendo leitura em tela pequena.
    paint_oval(Rect2(p + Vector2(-15.0 * scale, -13.0 * scale), Vector2(30.0 * scale, 18.0 * scale)), fur)
    draw_line(p + Vector2(-8.0 * scale, -1.0 * scale), p + Vector2(-10.0 * scale, 9.0 * scale + gait * 2.0 * scale), Color("#594333"), 2.5 * scale, true)
    draw_line(p + Vector2(7.0 * scale, -1.0 * scale), p + Vector2(9.0 * scale, 9.0 * scale - gait * 2.0 * scale), Color("#594333"), 2.5 * scale, true)
    draw_circle(p + Vector2(13.0 * scale, -12.0 * scale), 6.0 * scale, fur)
    draw_circle(p + Vector2(15.0 * scale, -14.0 * scale), 1.2 * scale, Color("#241d18"))
    if is_deer:
        draw_line(p + Vector2(11, -19), p + Vector2(8, -27), Color("#76583b"), 2.0, true)
        draw_line(p + Vector2(8, -27), p + Vector2(5, -30), Color("#76583b"), 1.5, true)
        draw_line(p + Vector2(14, -19), p + Vector2(17, -27), Color("#76583b"), 2.0, true)
        draw_line(p + Vector2(17, -27), p + Vector2(20, -30), Color("#76583b"), 1.5, true)
    else:
        draw_line(p + Vector2(11, -15), p + Vector2(9, -27), Color("#a9784d"), 3.0, true)
        draw_line(p + Vector2(15, -15), p + Vector2(17, -27), Color("#a9784d"), 3.0, true)

func _draw_player(p: Vector2) -> void:
    # Personagem com leitura direcional em quatro lados e oito diagonais.
    var moving := player_velocity.length() > 8.0
    var gait := sin(player_walk_phase) if moving else 0.0
    var bob := absf(gait) * 2.2
    var facing := player_facing.normalized()
    var is_back := facing.y < -0.35
    var is_front := facing.y > 0.35
    var is_side := absf(facing.x) > 0.35
    var side_sign := signf(facing.x) if is_side else 1.0
    var leg_swing := gait * 5.0
    var arm_swing := gait * 3.5
    p.y -= bob

    paint_oval(Rect2(p + Vector2(-18, 13 + bob), Vector2(38, 16)), Color(0.02, 0.04, 0.03, 0.30))

    # Pernas e botas: o balanço acompanha a velocidade real.
    draw_line(p + Vector2(-7, 10), p + Vector2(-10 + leg_swing, 19), Color("#44342b"), 5.0, true)
    draw_line(p + Vector2(7, 10), p + Vector2(10 - leg_swing, 19), Color("#44342b"), 5.0, true)

    # Braços acompanham os passos, com deslocamento lateral ao olhar de perfil.
    var arm_offset := Vector2(side_sign * 2.0, 0.0) if is_side else Vector2.ZERO
    draw_line(p + Vector2(-12, -4) + arm_offset, p + Vector2(-17 + arm_swing, 5), Color("#b88763"), 5.0, true)
    draw_line(p + Vector2(12, -4) + arm_offset, p + Vector2(16 - arm_swing, 4), Color("#b88763"), 5.0, true)

    draw_colored_polygon(PackedVector2Array([
        p + Vector2(-14, -5), p + Vector2(-10, -17), p + Vector2(0, -21),
        p + Vector2(12, -14), p + Vector2(15, 6), p + Vector2(7, 14),
        p + Vector2(-9, 13), p + Vector2(-16, 5)
    ]), Color("#24445a"))
    draw_colored_polygon(PackedVector2Array([
        p + Vector2(-10, -9), p + Vector2(-6, -17), p + Vector2(1, -18),
        p + Vector2(9, -12), p + Vector2(9, 5), p + Vector2(2, 10),
        p + Vector2(-8, 7)
    ]), Color("#477da0"))

    draw_circle(p + Vector2(0, -27), 10, Color("#a96f4b"))
    draw_circle(p + Vector2(0, -29), 9, Color("#d5a17b"))

    if is_back:
        # Costas: cabelo e gola substituem os olhos da vista frontal.
        draw_colored_polygon(PackedVector2Array([
            p + Vector2(-11, -31), p + Vector2(-7, -41), p + Vector2(4, -43),
            p + Vector2(12, -35), p + Vector2(7, -28), p + Vector2(-5, -27)
        ]), Color("#49372c"))
        draw_line(p + Vector2(-7, -20), p + Vector2(7, -20), Color("#a96f4b"), 2.0, true)
    elif is_side:
        # Perfil: um olho e nariz apontam para o lado escolhido.
        draw_colored_polygon(PackedVector2Array([
            p + Vector2(-8, -37), p + Vector2(-3, -42), p + Vector2(8, -39),
            p + Vector2(10, -32), p + Vector2(4, -30), p + Vector2(-7, -31)
        ]), Color("#49372c"))
        draw_circle(p + Vector2(side_sign * 4.0, -29), 1.4, Color("#30251f"))
        draw_circle(p + Vector2(side_sign * 9.0, -26), 1.5, Color("#d5a17b"))
    else:
        # Frente: rosto legível quando olha para baixo ou nas diagonais frontais.
        draw_colored_polygon(PackedVector2Array([
            p + Vector2(-11, -31), p + Vector2(-7, -41), p + Vector2(4, -43),
            p + Vector2(12, -35), p + Vector2(7, -33), p + Vector2(-3, -36)
        ]), Color("#49372c"))
        if is_front:
            draw_circle(p + Vector2(-3, -29), 1.3, Color("#30251f"))
            draw_circle(p + Vector2(3, -29), 1.3, Color("#30251f"))
        else:
            draw_circle(p + Vector2(-3, -29), 1.1, Color("#30251f"))

func _draw_touch_controls() -> void:
    draw_circle(JOY_CENTER, 54, Color(0.05, 0.08, 0.06, 0.35))
    draw_arc(JOY_CENTER, 54, 0.0, TAU, 48, Color(0.92, 0.91, 0.78, 0.65), 3.0)
    var knob_pos := JOY_CENTER + joystick_vector * JOY_RADIUS
    draw_circle(knob_pos, 23, Color(0.88, 0.86, 0.72, 0.78))
    draw_arc(knob_pos, 23, 0.0, TAU, 32, Color("#f5edcf"), 2.0)
    draw_string(ThemeDB.fallback_font, Vector2(185, 438), "TOQUE E ARRASTE", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#f2ead4"))

func _draw_tree(p: Vector2) -> void:
    # Sombra projetada e tronco com faces pintadas.
    paint_oval(Rect2(p + Vector2(-31, 17), Vector2(66, 24)), Color(0.04, 0.08, 0.04, 0.28))
    draw_colored_polygon(PackedVector2Array([
        p + Vector2(-9, 8), p + Vector2(-7, -34), p + Vector2(7, -36),
        p + Vector2(12, 10), p + Vector2(4, 16), p + Vector2(-5, 15)
    ]), Color("#493326"))
    draw_colored_polygon(PackedVector2Array([
        p + Vector2(-6, 7), p + Vector2(-5, -32), p + Vector2(2, -34),
        p + Vector2(5, 9), p + Vector2(1, 13)
    ]), Color("#946344"))
    draw_line(p + Vector2(-2, -25), p + Vector2(-1, 5), Color("#bd8b5e"), 2.0, true)
    # Copa em camadas irregulares, com contorno escuro e pinceladas claras.
    draw_colored_polygon(PackedVector2Array([
        p + Vector2(-39, -28), p + Vector2(-35, -49), p + Vector2(-20, -62),
        p + Vector2(-17, -80), p + Vector2(2, -91), p + Vector2(22, -80),
        p + Vector2(39, -61), p + Vector2(37, -39), p + Vector2(23, -24),
        p + Vector2(-20, -22)
    ]), Color("#24452e"))
    draw_colored_polygon(PackedVector2Array([
        p + Vector2(-34, -38), p + Vector2(-28, -58), p + Vector2(-13, -69),
        p + Vector2(-5, -83), p + Vector2(15, -76), p + Vector2(31, -58),
        p + Vector2(30, -40), p + Vector2(14, -29), p + Vector2(-17, -28)
    ]), Color("#386b3e"))
    draw_colored_polygon(PackedVector2Array([
        p + Vector2(-24, -49), p + Vector2(-18, -67), p + Vector2(-3, -75),
        p + Vector2(8, -70), p + Vector2(14, -54), p + Vector2(3, -39),
        p + Vector2(-16, -39)
    ]), Color("#56864b"))
    draw_colored_polygon(PackedVector2Array([
        p + Vector2(-3, -72), p + Vector2(8, -85), p + Vector2(23, -72),
        p + Vector2(22, -55), p + Vector2(8, -49)
    ]), Color("#709653"))
    draw_line(p + Vector2(-24, -55), p + Vector2(-14, -63), Color("#9bb86a"), 3.0, true)
    draw_line(p + Vector2(5, -77), p + Vector2(16, -80), Color("#a8bd72"), 2.5, true)
    draw_line(p + Vector2(17, -47), p + Vector2(25, -53), Color("#86a85b"), 2.0, true)

func _draw_bush(p: Vector2) -> void:
    paint_oval(Rect2(p + Vector2(-25, 9), Vector2(54, 17)), Color(0.04, 0.08, 0.04, 0.22))
    draw_colored_polygon(PackedVector2Array([
        p + Vector2(-27, 3), p + Vector2(-23, -12), p + Vector2(-11, -21),
        p + Vector2(3, -23), p + Vector2(22, -13), p + Vector2(28, 2),
        p + Vector2(16, 10), p + Vector2(-15, 10)
    ]), Color("#24452e"))
    draw_colored_polygon(PackedVector2Array([
        p + Vector2(-22, 0), p + Vector2(-18, -13), p + Vector2(-7, -19),
        p + Vector2(4, -16), p + Vector2(12, -7), p + Vector2(7, 5),
        p + Vector2(-12, 7)
    ]), Color("#477847"))
    draw_colored_polygon(PackedVector2Array([
        p + Vector2(-2, -5), p + Vector2(4, -20), p + Vector2(18, -17),
        p + Vector2(25, -5), p + Vector2(18, 5), p + Vector2(5, 6)
    ]), Color("#56884b"))
    draw_line(p + Vector2(-13, -10), p + Vector2(-6, -15), Color("#9ab76a"), 2.0, true)
    draw_line(p + Vector2(8, -13), p + Vector2(16, -15), Color("#a8bd72"), 2.0, true)

func _draw_rock(p: Vector2) -> void:
    paint_oval(Rect2(p + Vector2(-20, 8), Vector2(45, 15)), Color(0.03, 0.05, 0.05, 0.25))
    draw_colored_polygon(PackedVector2Array([
        p + Vector2(-24, 5), p + Vector2(-26, -6), p + Vector2(-15, -19),
        p + Vector2(2, -25), p + Vector2(20, -15), p + Vector2(27, -2),
        p + Vector2(20, 10), p + Vector2(-12, 13)
    ]), Color("#4c5752"))
    draw_colored_polygon(PackedVector2Array([
        p + Vector2(-21, 1), p + Vector2(-17, -9), p + Vector2(-7, -19),
        p + Vector2(3, -21), p + Vector2(13, -12), p + Vector2(8, -1),
        p + Vector2(-7, 7)
    ]), Color("#879087"))
    draw_colored_polygon(PackedVector2Array([
        p + Vector2(-7, -18), p + Vector2(3, -21), p + Vector2(13, -12),
        p + Vector2(8, -1), p + Vector2(-1, -5)
    ]), Color("#b6b9aa"))
    draw_line(p + Vector2(-16, -8), p + Vector2(-8, -16), Color("#d0cdb9"), 2.0, true)
    draw_line(p + Vector2(9, 3), p + Vector2(18, -2), Color("#626c65"), 2.0, true)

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
