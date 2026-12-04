extends Node2D

# Arte original em SVG: terreno tilavel e atlas compartilhado de objetos.
const GROUND_TILE_TEXTURE: Texture2D = preload("res://art/hd/grass_tile.svg")
const HD_ATLAS: Texture2D = preload("res://art/hd/wild_frontier_atlas.svg")
const FARMING_SCRIPT = preload("res://scripts/systems/farming_system.gd")
const ANIMAL_SCRIPT = preload("res://scripts/systems/animal_system.gd")
const BUILDING_SCRIPT = preload("res://scripts/systems/building_system.gd")
const ADVENTURE_SCRIPT = preload("res://scripts/systems/adventure_system.gd")
const INVENTORY_SCRIPT = preload("res://addons/survival_core/inventory.gd")
const ATLAS_CELL := 256.0

# WILD FRONTIER 2D - mundo inicial para Android.
# A arte atual e desenhada por codigo para manter o prototipo leve.
# Sprites CC0 serao integrados em uma etapa propria.

const WORLD_SIZE := Vector2(960.0, 540.0)
const VIEW_SIZE := Vector2(960.0, 540.0)
const WORLD_SEED := 27491
const CHUNK_LOAD_RADIUS := 1
const PLAYER_SPEED := 190.0
const SWIM_SPEED := 112.0
const SWIM_BREATH_DRAIN := 10.0
const SWIM_BREATH_RECOVERY := 17.0
const PLAYER_ACCELERATION := 640.0
const PLAYER_DECELERATION := 760.0
const PLAYER_TURN_ACCELERATION := 720.0
const PLAYER_FACING_RESPONSE := 11.0
const DASH_SPEED := 390.0
const DASH_DURATION := 0.18
const DASH_COOLDOWN := 1.05
const CAMERA_FOLLOW_SPEED := 8.5
const INVENTORY_PANEL := Rect2(155.0, 55.0, 650.0, 430.0)
const CRAFT_MENU_RECT := Rect2(310.0, 65.0, 340.0, 400.0)
const CRAFT_MENU_RECIPES: Array[StringName] = [&"wooden_spear", &"campfire", &"copper_ingot", &"iron_ingot", &"silver_ingot", &"gold_ingot", &"copper_sword", &"iron_sword", &"gold_sword", &"pickaxe_copper", &"pickaxe_iron"]
const INTERACTION_RANGE := 82.0
const ACTION_RADIUS := 38.0

var rng := RandomNumberGenerator.new()
var chunk_generator: WorldChunkGenerator = WorldChunkGenerator.new()
var loaded_chunks: Dictionary = {}
var last_chunk_center := Vector2i(2147483647, 2147483647)
var camera_offset := Vector2.ZERO
var camera_base_offset := Vector2.ZERO
var camera_initialized := false
var camera_noise: FastNoiseLite = FastNoiseLite.new()
var camera_shake_trauma := 0.0
var camera_shake_phase := 0.0
var player_position := Vector2(480.0, 255.0)
var player_velocity := Vector2.ZERO
var player_facing := Vector2.DOWN
var player_visual_facing := Vector2.DOWN
var player_walk_phase := 0.0
var player_walk_blend := 0.0
var player_idle_phase := 0.0
var player_idle_redraw_timer := 0.0
var player_dash_timer := 0.0
var player_dash_cooldown := 0.0
var player_dash_direction := Vector2.DOWN
var player_swimming := false
var swim_breath := 100.0
var swim_damage_timer := 0.0
var tool_swing_timer := 0.0
var footstep_dust_timer := 0.0
var feedback_particles: Array[Dictionary] = []
var interaction_hint_position := Vector2.ZERO
var interaction_hint_label := ""
var wood := 0
var stone := 0
var berries := 0
var meat := 0
var sticks := 0
var loose_stones := 0
var has_axe := false
var has_pickaxe := false
var node_hits: Dictionary = {}
var wood_drops: Array[Vector2] = []
var stone_drops: Array[Vector2] = []
var ore_drops: Array[Dictionary] = []
var pickaxe_tier := 0
var day_clock := 0.30
var day_number := 1
var hunger := 100.0
var thirst := 100.0
var survival_tick := 0.0
var fauna_update_accumulator := 0.0
var message := ""
var message_time := 0.0
var inventory_open := false
var farming_system: Variant
var farm_inventory: Variant
var animal_system: Variant
var building_system: Variant
var adventure_system: Variant
var crafting_menu_open := false
var construction_mode := false
var selected_build_piece: StringName = &"foundation_stone"
var selected_inventory_item: StringName = &""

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
    camera_noise.seed = WORLD_SEED + 947
    camera_noise.frequency = 1.6
    _setup_farming()
    _load_game()
    _refresh_loaded_chunks()
    _update_camera()
    queue_redraw()

func _process(delta: float) -> void:
    _process_action_inputs()
    _update_mobile_controls_visibility()

    var modal_blocks_movement: bool = inventory_open or crafting_menu_open
    var movement: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
    if modal_blocks_movement:
        movement = Vector2.ZERO

    player_swimming = _is_player_in_water(player_position)
    if player_swimming:
        swim_breath = maxf(0.0, swim_breath - SWIM_BREATH_DRAIN * delta)
        swim_damage_timer += delta
        if swim_breath <= 0.0 and swim_damage_timer >= 2.0:
            swim_damage_timer = 0.0
            if adventure_system != null:
                adventure_system.player_health = maxf(1.0, adventure_system.player_health - 2.0)
            _show_message("Você está sem fôlego! Encontre a margem!")
    else:
        swim_breath = minf(100.0, swim_breath + SWIM_BREATH_RECOVERY * delta)
        swim_damage_timer = 0.0

    player_dash_cooldown = maxf(0.0, player_dash_cooldown - delta)
    if not modal_blocks_movement and not player_swimming and Input.is_action_just_pressed("dash") and player_dash_cooldown <= 0.0:
        player_dash_direction = movement.normalized() if movement.length() > 0.12 else player_facing
        if player_dash_direction.length_squared() < 0.01:
            player_dash_direction = Vector2.DOWN
        player_dash_timer = DASH_DURATION
        player_dash_cooldown = DASH_COOLDOWN
        _add_camera_trauma(0.09)
        _spawn_feedback_particles(player_position + Vector2(0.0, 10.0), Color("#d7e5c8"), 7, 88.0)

    var is_player_dashing: bool = player_dash_timer > 0.0
    if is_player_dashing:
        player_dash_timer = maxf(0.0, player_dash_timer - delta)
        player_velocity = player_dash_direction * DASH_SPEED
        player_facing = player_dash_direction
    else:
        var movement_speed: float = SWIM_SPEED if player_swimming else PLAYER_SPEED
        if player_swimming and swim_breath <= 0.0:
            movement_speed *= 0.62
        var target_velocity: Vector2 = movement * movement_speed
        if movement.length() > 0.08:
            var is_turning_against_momentum := player_velocity.length() > 22.0 and player_velocity.normalized().dot(movement.normalized()) < 0.55
            var acceleration_rate: float = PLAYER_TURN_ACCELERATION if is_turning_against_momentum else PLAYER_ACCELERATION
            if player_swimming:
                acceleration_rate *= 0.74
            player_velocity = player_velocity.move_toward(target_velocity, acceleration_rate * delta)
            player_facing = movement.normalized()
        else:
            player_velocity = player_velocity.move_toward(Vector2.ZERO, PLAYER_DECELERATION * delta)

    var facing_blend := 1.0 - exp(-PLAYER_FACING_RESPONSE * delta)
    player_visual_facing = player_visual_facing.lerp(player_facing, facing_blend).normalized()
    if player_visual_facing.length_squared() < 0.01:
        player_visual_facing = player_facing
    player_idle_phase += delta * 1.7

    tool_swing_timer = maxf(0.0, tool_swing_timer - delta)
    _move_player_with_collisions(delta)
    _refresh_loaded_chunks()
    _update_camera(delta)

    var movement_ratio := clampf(player_velocity.length() / PLAYER_SPEED, 0.0, 1.0)
    var gait_target := movement_ratio
    var gait_response := 1.0 - exp(-(8.0 if gait_target > player_walk_blend else 10.0) * delta)
    player_walk_blend = lerpf(player_walk_blend, gait_target, gait_response)
    if player_velocity.length() > 3.0 and player_walk_blend > 0.01:
        player_walk_phase += delta * lerpf(5.0, 10.8, movement_ratio)
    if player_velocity.length() > 54.0 and not is_player_dashing and not player_swimming:
        footstep_dust_timer -= delta
        if footstep_dust_timer <= 0.0:
            _spawn_feedback_particles(player_position + Vector2(0.0, 13.0), Color("#c8b98b"), 2, 18.0)
            footstep_dust_timer = 0.16
    else:
        footstep_dust_timer = minf(footstep_dust_timer, 0.05)

    day_clock += delta / 720.0
    if day_clock >= 1.0:
        day_clock -= 1.0
        day_number += 1
        if farming_system != null:
            farming_system.advance_day(false)
        if animal_system != null:
            animal_system.advance_day()
        _show_message("Um novo dia começou. Confira a fazenda!")

    survival_tick += delta
    if survival_tick >= 1.0:
        hunger = maxf(0.0, hunger - 0.025)
        thirst = maxf(0.0, thirst - 0.04)
        survival_tick = 0.0
        queue_redraw()

    var adventure_changed: bool = false
    if adventure_system != null:
        var current_biome: String = _current_biome_name()
        var is_night: bool = day_clock < 0.20 or day_clock >= 0.80
        var encounter: Dictionary = adventure_system.update(delta, player_position, is_night, current_biome, is_player_dashing)
        adventure_changed = bool(encounter.get("changed", false))
        if bool(encounter.get("spawned", false)):
            _show_message("Uma criatura hostil apareceu! Prepare sua arma.")
        var incoming_damage: int = int(encounter.get("player_damage", 0))
        if incoming_damage > 0:
            _add_camera_trauma(0.30)
            _spawn_feedback_particles(player_position + Vector2(0.0, -12.0), Color("#d66f62"), 8, 82.0)
            if adventure_system.player_health <= 0.0:
                _handle_player_defeat()
            else:
                _show_message("Você foi atingido! -" + str(incoming_damage) + " de vida.")

    if message_time > 0.0:
        message_time -= delta
        if message_time <= 0.0:
            message = ""

    fauna_update_accumulator += delta
    var fauna_moved: bool = false
    if fauna_update_accumulator >= 0.08:
        var fauna_delta: float = fauna_update_accumulator
        fauna_update_accumulator = 0.0
        fauna_moved = _update_animals(fauna_delta)

    _update_feedback_particles(delta)
    _update_interaction_hint()
    var idle_redraw := false
    if player_velocity.length() <= 0.5:
        player_idle_redraw_timer -= delta
        if player_idle_redraw_timer <= 0.0:
            player_idle_redraw_timer = 0.10
            idle_redraw = true
    else:
        player_idle_redraw_timer = 0.0

    if player_velocity.length() > 0.5 or player_walk_blend > 0.01 or idle_redraw or message_time > 0.0 or fauna_moved or adventure_changed or not feedback_particles.is_empty() or camera_shake_trauma > 0.0:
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


func _is_player_in_water(water_check_position: Vector2) -> bool:
    var chunk_coord := Vector2i(floori(water_check_position.x / WorldChunkGenerator.CHUNK_SIZE), floori(water_check_position.y / WorldChunkGenerator.CHUNK_SIZE))
    for coord in loaded_chunks.keys():
        if absi(coord.x - chunk_coord.x) > 1 or absi(coord.y - chunk_coord.y) > 1:
            continue
        var chunk: Dictionary = loaded_chunks[coord]
        for feature in chunk.get("waterways", []):
            var points: Array = feature.get("points", [])
            var half_width: float = float(feature.get("width", 18.0)) * 0.5
            if _distance_to_polyline(water_check_position, points) <= half_width + 5.0:
                return true
        for pond in chunk.get("ponds", []):
            if water_check_position.distance_to(pond) <= 48.0:
                return true
    return false


func _is_target_in_front(target_position: Vector2, minimum_dot: float = -0.12) -> bool:
    var direction: Vector2 = (target_position - player_position).normalized()
    if direction.length_squared() < 0.001:
        return true
    return player_facing.normalized().dot(direction) >= minimum_dot


func _is_position_blocked(candidate: Vector2) -> bool:
    const PLAYER_RADIUS := 13.0
    var candidate_chunk := Vector2i(floori(candidate.x / WorldChunkGenerator.CHUNK_SIZE), floori(candidate.y / WorldChunkGenerator.CHUNK_SIZE))
    for coord in loaded_chunks.keys():
        if absi(coord.x - candidate_chunk.x) > 1 or absi(coord.y - candidate_chunk.y) > 1:
            continue
        var chunk: Dictionary = loaded_chunks[coord]
        if coord == candidate_chunk and String(chunk.get("biome", "")) == "ocean":
            return true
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
    if building_system != null:
        for tile in building_system.placed_blocks:
            if building_system.block_at(tile) == &"door_wood" and building_system.is_door_open(tile):
                continue
            var shelter_position: Vector2 = Vector2(float(tile.x) * 48.0 + 24.0, float(tile.y) * 48.0 + 24.0)
            if candidate.distance_to(shelter_position) < PLAYER_RADIUS + 32.0:
                return true
    return false

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch and event.pressed:
        var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
        _handle_action_touch(local_pos)
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
        var mouse_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
        _handle_action_touch(mouse_pos)


func _process_action_inputs() -> void:
    if inventory_open:
        if Input.is_action_just_pressed("inventory"):
            inventory_open = false
            queue_redraw()
        return

    if crafting_menu_open:
        if Input.is_action_just_pressed("craft"):
            crafting_menu_open = false
            queue_redraw()
        return

    if construction_mode:
        if Input.is_action_just_pressed("collect"):
            _construct_nearest_blueprint()
        if Input.is_action_just_pressed("build"):
            construction_mode = false
            _show_message("Modo de construção encerrado.")
            queue_redraw()
        return

    if Input.is_action_just_pressed("inventory"):
        inventory_open = true
        queue_redraw()
    if Input.is_action_just_pressed("collect"):
        _collect_nearest()
    if Input.is_action_just_pressed("attack"):
        _attack_nearest_target()
    if Input.is_action_just_pressed("craft"):
        _craft_campfire()
    if Input.is_action_just_pressed("interact"):
        _interact_nearest()
    if Input.is_action_just_pressed("farm"):
        _farm_action()
    if Input.is_action_just_pressed("animal"):
        _farm_animal_action()
    if Input.is_action_just_pressed("build"):
        _build_shelter()


func _update_mobile_controls_visibility() -> void:
    var device_node: Node = get_node_or_null("/root/PipaloLite")
    var touch_enabled: bool = device_node != null and bool(device_node.call("is_touch"))
    var layout: Control = get_node_or_null("MobileControls/SafeArea/Layout") as Control
    if layout == null:
        return

    var modal_open: bool = inventory_open or crafting_menu_open
    var joystick: Control = layout.get_node_or_null("MoveJoystick") as Control
    if joystick != null:
        joystick.visible = touch_enabled and not modal_open

    var button_names: Array[String] = [
        "InventoryButton", "CollectButton", "AttackButton",
        "CraftButton", "InteractButton", "DashButton",
        "FarmButton", "AnimalButton", "BuildButton"
    ]
    for button_name in button_names:
        var button: Control = layout.get_node_or_null(button_name) as Control
        if button == null:
            continue

        var should_show: bool = touch_enabled and not modal_open and not construction_mode
        if construction_mode:
            should_show = touch_enabled and (button_name == "CollectButton" or button_name == "BuildButton")
        button.visible = should_show

        if button_name == "CollectButton" or button_name == "BuildButton":
            _set_mobile_button_layout(button, button_name, construction_mode)


func _set_mobile_button_layout(button: Control, button_name: String, build_mode: bool) -> void:
    if build_mode:
        if button.anchor_left != 0.0 or button.anchor_top != 0.0:
            button.set_anchors_preset(Control.PRESET_TOP_LEFT)
        button.position = Vector2(535.0, 400.0) if button_name == "CollectButton" else Vector2(615.0, 400.0)
        button.size = Vector2(66.0, 66.0)
        return

    if button.anchor_left != 1.0 or button.anchor_top != 1.0:
        button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    if button_name == "CollectButton":
        button.offset_left = -175.0
        button.offset_top = -280.0
        button.offset_right = -109.0
        button.offset_bottom = -214.0
    else:
        button.offset_left = -95.0
        button.offset_top = -128.0
        button.offset_right = -29.0
        button.offset_bottom = -62.0


func _handle_action_touch(pos: Vector2) -> void:
    if inventory_open:
        _handle_inventory_touch(pos)
        return

    if crafting_menu_open:
        _handle_crafting_menu_touch(pos)
        return

    if construction_mode:
        if Rect2(850.0, 94.0, 78.0, 28.0).has_point(pos):
            construction_mode = false
            _show_message("Modo de construção encerrado.")
            queue_redraw()
            return
        if Rect2(690.0, 92.0, 250.0, 365.0).has_point(pos):
            _handle_build_menu_touch(pos)
            return
        if pos.x < 180.0 or pos.x > 690.0 or pos.y < 135.0 or pos.y > 465.0:
            return
        _place_blueprint_at(pos + camera_offset)
        return

    if pos.y >= 477.0 and pos.y <= 515.0 and pos.x >= 300.0 and pos.x <= 669.0:
        var hotbar_ids: Array = farm_inventory.to_dict().keys() if farm_inventory != null else []
        hotbar_ids.sort()
        var hotbar_slot: int = clampi(floori((pos.x - 300.0) / 41.0), 0, 8)
        if hotbar_slot < hotbar_ids.size():
            selected_inventory_item = StringName(str(hotbar_ids[hotbar_slot]))
            queue_redraw()


func _collect_nearest() -> void:
    if _collect_nearest_animal_product():
        _save_game(false)
        queue_redraw()
        return
    if _harvest_nearest_crop():
        _save_game(false)
        queue_redraw()
        return
    var nearest_distance := INF
    var target_kind := ""
    var target_position := Vector2.ZERO
    var target_index := -1
    var target_chunk := Vector2i.ZERO

    # Troncos e fragmentos no chão são coletados pelo botão PEGAR.
    for i in range(wood_drops.size()):
        var wd := player_position.distance_to(wood_drops[i])
        if wd < nearest_distance:
            nearest_distance = wd
            target_kind = "wood_drop"
            target_position = wood_drops[i]
            target_index = i
    for i in range(stone_drops.size()):
        var sd := player_position.distance_to(stone_drops[i])
        if sd < nearest_distance:
            nearest_distance = sd
            target_kind = "stone_drop"
            target_position = stone_drops[i]
            target_index = i
    for i in range(ore_drops.size()):
        var ore_drop_position: Vector2 = ore_drops[i].get("position", Vector2.ZERO)
        var ore_drop_distance: float = player_position.distance_to(ore_drop_position)
        if ore_drop_distance < nearest_distance:
            nearest_distance = ore_drop_distance
            target_kind = "ore_drop"
            target_position = ore_drop_position
            target_index = i
    for coord in loaded_chunks.keys():
        var pickup_chunk: Dictionary = loaded_chunks[coord]
        for i in range(pickup_chunk["loose_sticks"].size()):
            var p: Vector2 = pickup_chunk["loose_sticks"][i]
            var d := player_position.distance_to(p)
            if d < nearest_distance:
                nearest_distance = d
                target_kind = "loose_stick"
                target_position = p
                target_index = i
                target_chunk = coord
        for i in range(pickup_chunk["loose_stones"].size()):
            var p: Vector2 = pickup_chunk["loose_stones"][i]
            var d := player_position.distance_to(p)
            if d < nearest_distance:
                nearest_distance = d
                target_kind = "loose_stone"
                target_position = p
                target_index = i
                target_chunk = coord

    # Arbustos frutiferos dos chunks podem ser colhidos para obter alimento.
    for coord in loaded_chunks.keys():
        var bush_chunk: Dictionary = loaded_chunks[coord]
        for i in range(bush_chunk["bushes"].size()):
            var bush_position: Vector2 = bush_chunk["bushes"][i]
            var bush_distance := player_position.distance_to(bush_position)
            if bush_distance < nearest_distance:
                nearest_distance = bush_distance
                target_kind = "chunk_bush"
                target_position = bush_position
                target_index = i
                target_chunk = coord

    if nearest_distance > INTERACTION_RANGE or target_kind == "":
        _show_message("Chegue mais perto de um recurso.")
        return
    _spawn_feedback_particles(target_position, Color("#d6c08f"), 3, 30.0)

    match target_kind:
        "wood_drop":
            wood_drops.remove_at(target_index)
            wood += 3
            farm_inventory.add(&"wood", 3)
            _show_message("Troncos coletados: +3 madeira")
        "stone_drop":
            stone_drops.remove_at(target_index)
            stone += 2
            farm_inventory.add(&"stone", 2)
            _show_message("Fragmentos coletados: +2 pedra")
        "ore_drop":
            var collected_ore: Dictionary = ore_drops[target_index]
            var ore_item_id: StringName = StringName(str(collected_ore.get("item_id", "")))
            var ore_amount: int = int(collected_ore.get("amount", 1))
            var ore_accepted: int = farm_inventory.add(ore_item_id, ore_amount)
            if ore_accepted >= ore_amount:
                ore_drops.remove_at(target_index)
                var ore_name: String = String(WFContentCatalog.items().get(ore_item_id, {}).get("name", ore_item_id))
                _show_message(ore_name + " coletado: +" + str(ore_amount))
            else:
                if ore_accepted > 0:
                    collected_ore["amount"] = ore_amount - ore_accepted
                    ore_drops[target_index] = collected_ore
                _show_message("Mochila cheia. Libere espaço para recolher o minério.")
        "loose_stick":
            var collected_stick_chunk: Dictionary = loaded_chunks[target_chunk]
            collected_stick_chunk["loose_sticks"].remove_at(target_index)
            loaded_chunks[target_chunk] = collected_stick_chunk
            sticks += 1
            harvested_chunk_positions.append(target_position)
            _show_message("Graveto coletado!")
        "loose_stone":
            var collected_stone_chunk: Dictionary = loaded_chunks[target_chunk]
            collected_stone_chunk["loose_stones"].remove_at(target_index)
            loaded_chunks[target_chunk] = collected_stone_chunk
            loose_stones += 1
            farm_inventory.add(&"stone", 1)
            stone = farm_inventory.count(&"stone")
            harvested_chunk_positions.append(target_position)
            _show_message("Pedrinha coletada!")
        "chunk_bush":
            var bush_data: Dictionary = loaded_chunks[target_chunk]
            bush_data["bushes"].remove_at(target_index)
            loaded_chunks[target_chunk] = bush_data
            berries += 3
            harvested_chunk_positions.append(target_position)
            _show_message("+3 frutas")
        _:
            _show_message("Use ATACAR para derrubar árvores e quebrar rochas.")
            return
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
        if chunk["loose_sticks"].has(p):
            chunk["loose_sticks"].erase(p)
        if chunk["loose_stones"].has(p):
            chunk["loose_stones"].erase(p)
    var remaining_ores: Array[Dictionary] = []
    for ore_value in chunk.get("ores", []):
        if not ore_value is Dictionary:
            continue
        var ore_data: Dictionary = ore_value
        if not harvested_chunk_positions.has(ore_data.get("position", Vector2.ZERO)):
            remaining_ores.append(ore_data)
    chunk["ores"] = remaining_ores
    return chunk

func _attack_nearest_target() -> void:
    tool_swing_timer = 0.20
    _add_camera_trauma(0.035)
    if _attack_nearest_hostile():
        return
    var kind := ""
    var target := Vector2.ZERO
    var best := INF
    var target_index := -1
    var target_chunk := Vector2i.ZERO
    var target_ore_id: StringName = &""
    var target_ore_amount: int = 1
    for coord in loaded_chunks.keys():
        var chunk: Dictionary = loaded_chunks[coord]
        for i in range(chunk["trees"].size()):
            var p: Vector2 = chunk["trees"][i]
            var d := player_position.distance_to(p)
            if d < best and _is_target_in_front(p):
                best = d
                kind = "tree"
                target = p
                target_index = i
                target_chunk = coord
        for i in range(chunk["rocks"].size()):
            var p: Vector2 = chunk["rocks"][i]
            var d := player_position.distance_to(p)
            if d < best and _is_target_in_front(p):
                best = d
                kind = "rock"
                target = p
                target_index = i
                target_chunk = coord
        var ore_list: Array = chunk.get("ores", [])
        for i in range(ore_list.size()):
            var ore_data: Dictionary = ore_list[i]
            var ore_position: Vector2 = ore_data.get("position", Vector2.ZERO)
            var ore_distance: float = player_position.distance_to(ore_position)
            if ore_distance < best and _is_target_in_front(ore_position):
                best = ore_distance
                kind = "ore"
                target = ore_position
                target_index = i
                target_chunk = coord
                target_ore_id = StringName(str(ore_data.get("ore", "copper_ore")))
                target_ore_amount = int(ore_data.get("amount", 1))
    for i in range(harvest_trees.size()):
        var d := player_position.distance_to(harvest_trees[i])
        if d < best and _is_target_in_front(harvest_trees[i]):
            best = d
            kind = "legacy_tree"
            target = harvest_trees[i]
            target_index = i
    for i in range(harvest_rocks.size()):
        var d := player_position.distance_to(harvest_rocks[i])
        if d < best and _is_target_in_front(harvest_rocks[i]):
            best = d
            kind = "legacy_rock"
            target = harvest_rocks[i]
            target_index = i
    if kind != "" and best <= INTERACTION_RANGE + 24.0:
        var is_tree := kind.ends_with("tree")
        if is_tree and not has_axe:
            _show_message("Fabrique um MACHADO para cortar árvores.")
            return
        if not is_tree and not has_pickaxe:
            _show_message("Fabrique uma PICARETA para minerar rochas e minérios.")
            return
        if kind == "ore" and not _can_mine_ore(target_ore_id):
            _show_message("Este minério exige uma picareta de nível superior.")
            return
        var hits := int(node_hits.get(target, 0)) + 1
        var required := 3 if is_tree else 4
        if kind == "ore":
            match target_ore_id:
                &"copper_ore":
                    required = 3
                &"iron_ore", &"silver_ore":
                    required = 5
                _:
                    required = 7
        if hits < required:
            node_hits[target] = hits
            _spawn_feedback_particles(target + Vector2(0.0, -6.0), Color("#c5b49a") if is_tree else Color("#c9d0c8"), 4, 46.0)
            _show_message(("Machadada " if is_tree else "Picaretada ") + str(hits) + "/" + str(required))
        else:
            node_hits.erase(target)
            harvested_chunk_positions.append(target)
            if kind == "tree":
                var felled_tree_chunk: Dictionary = loaded_chunks[target_chunk]
                felled_tree_chunk["trees"].remove_at(target_index)
                loaded_chunks[target_chunk] = felled_tree_chunk
            elif kind == "rock":
                var broken_rock_chunk: Dictionary = loaded_chunks[target_chunk]
                broken_rock_chunk["rocks"].remove_at(target_index)
                loaded_chunks[target_chunk] = broken_rock_chunk
            elif kind == "legacy_tree":
                harvest_trees.remove_at(target_index)
            elif kind == "ore":
                var mined_ore_chunk: Dictionary = loaded_chunks[target_chunk]
                mined_ore_chunk["ores"].remove_at(target_index)
                loaded_chunks[target_chunk] = mined_ore_chunk
                ore_drops.append({
                    "position": target + Vector2(-8.0, 7.0),
                    "item_id": target_ore_id,
                    "amount": target_ore_amount
                })
            else:
                harvest_rocks.remove_at(target_index)
            if is_tree:
                _add_camera_trauma(0.10)
                _spawn_feedback_particles(target, Color("#a87849"), 11, 78.0)
                wood_drops.append(target + Vector2(-12, 8))
                wood_drops.append(target + Vector2(12, 10))
                _show_message("Árvore derrubada! Recolha os troncos com PEGAR.")
            elif kind == "ore":
                _add_camera_trauma(0.08)
                _spawn_feedback_particles(target, Color("#c78b60"), 9, 70.0)
                var ore_display_name: String = String(WFContentCatalog.items().get(target_ore_id, {}).get("name", target_ore_id))
                _show_message("Veio de " + ore_display_name.to_lower() + " minerado! Recolha com PEGAR.")
            else:
                _add_camera_trauma(0.09)
                _spawn_feedback_particles(target, Color("#c1c8c4"), 9, 70.0)
                stone_drops.append(target + Vector2(-9, 6))
                stone_drops.append(target + Vector2(10, 8))
                _show_message("Rocha quebrada! Recolha as pedras com PEGAR.")
        _save_game(false)
        queue_redraw()
        return
    _attack_nearest_animal()


func _attack_nearest_hostile() -> bool:
    if adventure_system == null or farm_inventory == null:
        return false
    var damage: int = 6
    if farm_inventory.count(&"gold_sword") > 0:
        damage = 40
    elif farm_inventory.count(&"iron_sword") > 0:
        damage = 30
    elif farm_inventory.count(&"copper_sword") > 0:
        damage = 20
    elif farm_inventory.count(&"wooden_spear") > 0:
        damage = 13
    var result: Dictionary = adventure_system.attack_nearest(player_position, INTERACTION_RANGE + 22.0, damage)
    if result.is_empty():
        return false
    _spawn_feedback_particles(player_position + player_facing * 24.0, Color("#b9d68d"), 6, 60.0)
    if bool(result.get("defeated", false)):
        _add_camera_trauma(0.11)
        var drop_id: StringName = StringName(str(result.get("drop_id", "")))
        var drop_amount: int = int(result.get("drop_amount", 0))
        if drop_id != &"" and drop_amount > 0:
            var accepted: int = farm_inventory.add(drop_id, drop_amount)
            _show_message(String(result.get("enemy_name", "Criatura")) + " derrotada! +" + str(accepted) + " " + String(drop_id) + ".")
        else:
            _show_message(String(result.get("enemy_name", "Criatura")) + " derrotada!")
    else:
        _show_message("Acertou a criatura! Vida restante: " + str(int(result.get("health", 0))))
    _save_game(false)
    queue_redraw()
    return true


func _attack_nearest_animal() -> void:
    var domestic_id := -1
    var domestic_distance := INF
    if animal_system != null:
        for domestic in animal_system.animals:
            var domestic_position: Vector2 = domestic.get("position", Vector2.ZERO)
            var domestic_d := player_position.distance_to(domestic_position)
            if domestic_d < domestic_distance:
                domestic_distance = domestic_d
                domestic_id = int(domestic.get("id", -1))
    var nearest_index := -1
    var nearest_distance := INF
    for i in range(animals.size()):
        var animal_position: Vector2 = animals[i]["position"]
        var distance := player_position.distance_to(animal_position)
        if distance < nearest_distance:
            nearest_distance = distance
            nearest_index = i
    if domestic_id >= 0 and domestic_distance <= INTERACTION_RANGE + 18.0 and domestic_distance < nearest_distance:
        var domestic_data: Dictionary = animal_system.get_animal(domestic_id)
        var domestic_name := String(WFContentCatalog.animal(StringName(str(domestic_data.get("species", "")))).get("name", "Animal"))
        if animal_system.butcher(domestic_id, farm_inventory):
            _show_message(domestic_name + " abatido. Carne e subprodutos adicionados à mochila.")
            _save_game(false)
            queue_redraw()
        else:
            _show_message("Mochila cheia. Libere espaço antes do abate.")
        return
    if nearest_index == -1 or nearest_distance > INTERACTION_RANGE + 18.0:
        _show_message("Aproxime-se de uma árvore, pedra ou animal.")
        return
    var hunted: Dictionary = animals[nearest_index]
    var species := String(hunted.get("species", "animal"))
    animals.remove_at(nearest_index)
    meat += 2 if species == "deer" else 1
    _show_message("Carne +" + str(2 if species == "deer" else 1))
    _save_game(false)
    queue_redraw()


func _interact_nearest() -> void:
    if building_system == null:
        _show_message("Nada para usar por aqui.")
        return
    var best_tile: Vector2i = Vector2i(2147483647, 2147483647)
    var best_block: StringName = &""
    var best_distance: float = 118.0
    for tile in building_system.placed_blocks:
        var block_id: StringName = building_system.block_at(tile)
        if block_id != &"door_wood" and block_id != &"workbench" and block_id != &"furnace":
            continue
        var station_position: Vector2 = Vector2(float(tile.x) * 48.0 + 24.0, float(tile.y) * 48.0 + 24.0)
        var distance: float = player_position.distance_to(station_position)
        if distance < best_distance and _is_target_in_front(station_position):
            best_distance = distance
            best_tile = tile
            best_block = block_id
    if best_block == &"":
        _show_message("Aproxime-se de uma porta, bancada ou fornalha.")
        return
    if best_block == &"door_wood":
        building_system.toggle_door(best_tile)
        _show_message("Porta " + ("aberta." if building_system.is_door_open(best_tile) else "fechada."))
        _spawn_feedback_particles(player_position, Color("#d7ba8b"), 3, 24.0)
        _save_game(false)
    else:
        crafting_menu_open = true
        var station_name: String = String(WFContentCatalog.items().get(best_block, {}).get("name", best_block))
        _show_message(station_name + " pronta. Escolha uma receita em CRIAR.")
    queue_redraw()


func _craft_campfire() -> void:
    if not has_axe and sticks >= 3 and loose_stones >= 2:
        sticks -= 3
        loose_stones -= 2
        has_axe = true
        _show_message("Machado fabricado! Agora corte árvores.")
    elif not has_pickaxe and sticks >= 2 and loose_stones >= 3:
        sticks -= 2
        loose_stones -= 3
        has_pickaxe = true
        pickaxe_tier = 0
        _show_message("Picareta simples fabricada! Agora procure cobre.")
    elif has_axe and has_pickaxe:
        crafting_menu_open = true
        _show_message("Oficina aberta. Construa uma bancada e uma fornalha para avançar.")
    else:
        _show_message("Machado: 3 gravetos + 2 pedrinhas. Picareta: 2 gravetos + 3 pedrinhas.")
    _save_game(false)
    queue_redraw()


func _handle_crafting_menu_touch(pos: Vector2) -> void:
    if Rect2(575.0, 74.0, 66.0, 28.0).has_point(pos):
        crafting_menu_open = false
        queue_redraw()
        return
    if not CRAFT_MENU_RECT.has_point(pos):
        return
    var recipe_index: int = floori((pos.y - 113.0) / 31.0)
    if recipe_index >= 0 and recipe_index < CRAFT_MENU_RECIPES.size():
        _craft_selected_recipe(CRAFT_MENU_RECIPES[recipe_index])
    queue_redraw()


func _craft_selected_recipe(recipe_id: StringName) -> void:
    if farm_inventory == null:
        return
    var recipes: Dictionary = WFContentCatalog.crafting_recipes()
    if not recipes.has(recipe_id):
        _show_message("Receita indisponível.")
        return
    var recipe: Dictionary = recipes[recipe_id]
    var station_id: StringName = StringName(str(recipe.get("station", "hand")))
    if station_id != &"hand" and not _has_crafting_station(station_id):
        var station_name: String = String(WFContentCatalog.items().get(station_id, {}).get("name", station_id))
        _show_message("Aproxime-se de uma " + station_name.to_lower() + " para fabricar.")
        return
    var ingredients: Dictionary = recipe.get("ingredients", {})
    if not farm_inventory.has_all(ingredients):
        _show_message("Materiais insuficientes para essa receita.")
        return
    var amount: int = int(recipe.get("amount", 1))
    if recipe_id != &"campfire" and not _inventory_can_fit(recipe_id, amount):
        _show_message("Mochila cheia. Libere espaço antes de fabricar.")
        return
    if not farm_inventory.remove_all(ingredients):
        _show_message("Não foi possível consumir os materiais.")
        return
    if recipe_id == &"campfire":
        campfires.append(player_position + Vector2(0.0, 18.0))
        _show_message("Fogueira construída!")
    else:
        farm_inventory.add(recipe_id, amount)
        if recipe_id == &"pickaxe_copper":
            pickaxe_tier = maxi(pickaxe_tier, 1)
            has_pickaxe = true
        elif recipe_id == &"pickaxe_iron":
            pickaxe_tier = maxi(pickaxe_tier, 2)
            has_pickaxe = true
        var output_name: String = String(WFContentCatalog.items().get(recipe_id, {}).get("name", recipe_id))
        _show_message(output_name + " fabricado!")
    wood = farm_inventory.count(&"wood")
    stone = farm_inventory.count(&"stone")
    _save_game(false)
    queue_redraw()


func _has_crafting_station(station_id: StringName) -> bool:
    if station_id == &"hand":
        return true
    if building_system == null:
        return false
    for tile in building_system.placed_blocks:
        if StringName(str(building_system.placed_blocks[tile])) != station_id:
            continue
        var station_position: Vector2 = Vector2(float(tile.x) * 48.0 + 24.0, float(tile.y) * 48.0 + 24.0)
        if station_position.distance_to(player_position) <= INTERACTION_RANGE + 60.0:
            return true
    return false


func _inventory_can_fit(item_id: StringName, amount: int) -> bool:
    if farm_inventory == null:
        return false
    var current: int = farm_inventory.count(item_id)
    var stack_size: int = int(farm_inventory.stack_size)
    var free_slots: int = int(farm_inventory.slots) - int(farm_inventory.used_slots())
    var available_room: int = (stack_size - current % stack_size) % stack_size + maxi(0, free_slots) * stack_size
    return available_room >= amount


func _save_game(show_feedback: bool = true) -> void:
    var data := {
        "wood": wood,
        "stone": stone,
        "farm_inventory": farm_inventory.to_save() if farm_inventory != null else {},
        "farming": farming_system.to_save() if farming_system != null else {},
        "farm_animals": animal_system.to_save() if animal_system != null else {},
        "buildings": building_system.to_save() if building_system != null else {},
        "berries": berries,
        "meat": meat,
        "sticks": sticks,
        "loose_stones": loose_stones,
        "has_axe": has_axe,
        "has_pickaxe": has_pickaxe,
        "wood_drops": _vectors_to_data(wood_drops),
        "stone_drops": _vectors_to_data(stone_drops),
        "ore_drops": _ore_drops_to_data(),
        "pickaxe_tier": pickaxe_tier,
        "adventure": adventure_system.to_save() if adventure_system != null else {},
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
        berries = int(parsed.get("berries", 0))
        meat = int(parsed.get("meat", 0))
        sticks = int(parsed.get("sticks", 0))
        loose_stones = int(parsed.get("loose_stones", 0))
        has_axe = bool(parsed.get("has_axe", false))
        has_pickaxe = bool(parsed.get("has_pickaxe", false))
        wood_drops = _data_to_vectors(parsed.get("wood_drops", []), wood_drops)
        stone_drops = _data_to_vectors(parsed.get("stone_drops", []), stone_drops)
        ore_drops = _load_ore_drops(parsed.get("ore_drops", []))
        pickaxe_tier = clampi(int(parsed.get("pickaxe_tier", 0)), 0, 2)
        if adventure_system != null and parsed.get("adventure", {}) is Dictionary:
            adventure_system.load_save(parsed.get("adventure", {}))
        player_position = Vector2(float(parsed.get("player_x", 480.0)), float(parsed.get("player_y", 255.0)))
        hunger = clampf(float(parsed.get("hunger", 100.0)), 0.0, 100.0)
        thirst = clampf(float(parsed.get("thirst", 100.0)), 0.0, 100.0)
        day_clock = fposmod(float(parsed.get("day_clock", 0.30)), 1.0)
        day_number = maxi(1, int(parsed.get("day_number", 1)))
        harvest_trees = _data_to_vectors(parsed.get("harvest_trees", null), harvest_trees)
        harvest_rocks = _data_to_vectors(parsed.get("harvest_rocks", null), harvest_rocks)
        campfires = _data_to_vectors(parsed.get("campfires", null), campfires)
        harvested_chunk_positions = _data_to_vectors(parsed.get("harvested_chunk_positions", null), harvested_chunk_positions)
        if farm_inventory != null and parsed.has("farm_inventory"):
            farm_inventory.load_save(parsed.get("farm_inventory", {}))
        if farming_system != null and parsed.has("farming"):
            farming_system.load_save(parsed.get("farming", {}))
        if animal_system != null and parsed.has("farm_animals"):
            animal_system.load_save(parsed.get("farm_animals", {}))
        if building_system != null and parsed.has("buildings"):
            building_system.load_save(parsed.get("buildings", {}))
        if farm_inventory != null:
            if farm_inventory.count(&"wood") < wood:
                farm_inventory.add(&"wood", wood - farm_inventory.count(&"wood"))
            if farm_inventory.count(&"stone") < stone:
                farm_inventory.add(&"stone", stone - farm_inventory.count(&"stone"))
            wood = farm_inventory.count(&"wood")
            stone = farm_inventory.count(&"stone")

func _setup_farming() -> void:
    farming_system = FARMING_SCRIPT.new()
    farm_inventory = INVENTORY_SCRIPT.new(24, 99)
    # Pequeno kit inicial para ensinar o ciclo de cultivo sem depender de menus externos.
    farm_inventory.add(&"wood", wood)
    farm_inventory.add(&"stone", stone)
    farm_inventory.add(&"seed_carrot", 4)
    farm_inventory.add(&"seed_tomato", 2)
    farm_inventory.add(&"seed_wheat", 2)
    farm_inventory.add(&"grain", 16)
    farm_inventory.add(&"hay", 12)
    farm_inventory.add(&"corn", 8)
    animal_system = ANIMAL_SCRIPT.new()
    building_system = BUILDING_SCRIPT.new()
    adventure_system = ADVENTURE_SCRIPT.new(WORLD_SEED)
    animal_system.add_animal(&"chicken", Vector2(535.0, 275.0))
    animal_system.add_animal(&"cow", Vector2(395.0, 285.0))
    animal_system.add_animal(&"pig", Vector2(480.0, 350.0))


func _build_shelter() -> void:
    crafting_menu_open = false
    construction_mode = true
    _show_message("Escolha uma peça no menu e toque no terreno para desenhar o projeto.")
    queue_redraw()

func _handle_inventory_touch(pos: Vector2) -> void:
    if Rect2(720.0, 68.0, 70.0, 42.0).has_point(pos):
        inventory_open = false
        queue_redraw()
        return
    if farm_inventory == null:
        return
    var ids: Array = farm_inventory.to_dict().keys()
    ids.sort()
    if Rect2(180.0, 135.0, 390.0, 270.0).has_point(pos):
        var column := clampi(floori((pos.x - 190.0) / 62.0), 0, 5)
        var row := clampi(floori((pos.y - 145.0) / 65.0), 0, 3)
        var index := row * 6 + column
        if index < ids.size():
            selected_inventory_item = StringName(str(ids[index]))
            _show_message(String(WFContentCatalog.items().get(selected_inventory_item, {}).get("name", selected_inventory_item)))
    queue_redraw()

func _place_blueprint_at(world_position: Vector2) -> void:
    if building_system == null:
        return
    var tile: Vector2i = Vector2i(floori(world_position.x / 48.0), floori(world_position.y / 48.0))
    var center := Vector2(float(tile.x) * 48.0 + 24.0, float(tile.y) * 48.0 + 24.0)
    if center.distance_to(player_position) > 240.0 or _is_position_blocked(center):
        _show_message("Escolha um espaço livre mais próximo.")
        return
    if building_system.plan(selected_build_piece, tile):
        _show_message("Projeto marcado. Leve os materiais até aqui e toque PEGAR para construir.")
        _save_game(false)
    else:
        _show_message("Não foi possível marcar essa peça.")
    queue_redraw()

func _handle_build_menu_touch(pos: Vector2) -> void:
    var options: Array[StringName] = [&"foundation_stone", &"wall_wood", &"door_wood", &"window_wood", &"roof_wood", &"fence", &"workbench", &"furnace"]
    var index := clampi(floori((pos.y - 126.0) / 38.0), 0, options.size() - 1)
    selected_build_piece = options[index]
    var data := WFContentCatalog.block(selected_build_piece)
    _show_message("Selecionado: " + String(data.get("name", selected_build_piece)))
    queue_redraw()

func _construct_nearest_blueprint() -> void:
    if building_system == null or farm_inventory == null:
        return
    var tile: Vector2i = building_system.nearest_blueprint(player_position, 120.0)
    if tile.x == 2147483647:
        _show_message("Nenhum projeto próximo. Marque peças no terreno primeiro.")
        return
    var block_id := StringName(str(building_system.blueprints[tile]))
    if building_system.construct(tile, farm_inventory):
        wood = farm_inventory.count(&"wood")
        stone = farm_inventory.count(&"stone")
        _show_message("Peça construída: " + String(WFContentCatalog.block(block_id).get("name", block_id)))
        _save_game(false)
    else:
        _show_message("Materiais insuficientes: " + str(WFContentCatalog.block(block_id).get("cost", {})))
    queue_redraw()



func _farm_action() -> void:
    if farming_system == null or farm_inventory == null:
        _show_message("Sistema de fazenda indisponível.")
        return
    var nearest_id := -1
    var nearest_distance := INF
    for plot_id in farming_system.plots:
        var plot: Dictionary = farming_system.plots[plot_id]
        var tile: Vector2i = plot.get("tile", Vector2i.ZERO)
        var plot_position := Vector2(float(tile.x) * 48.0 + 24.0, float(tile.y) * 48.0 + 24.0)
        var distance := player_position.distance_to(plot_position)
        if distance < nearest_distance:
            nearest_distance = distance
            nearest_id = int(plot_id)

    if nearest_id >= 0 and nearest_distance <= INTERACTION_RANGE + 20.0:
        if farming_system.water(nearest_id):
            _show_message("Canteiro regado. A cultura cresce com a passagem dos dias.")
        else:
            _show_message("Esse canteiro ainda está vazio. Plante uma semente primeiro.")
    else:
        var tile := Vector2i(roundi(player_position.x / 48.0), roundi(player_position.y / 48.0))
        var plot_id: int = farming_system.create_plot(tile)
        if farming_system.plant(plot_id, &"carrot", farm_inventory):
            _show_message("Cenoura plantada! Use FAZENDA para regar e PEGAR para colher.")
        else:
            farming_system.remove_plot(plot_id)
            _show_message("Você precisa de uma semente de cenoura para plantar.")
    _save_game(false)
    queue_redraw()


func _harvest_nearest_crop() -> bool:
    if farming_system == null or farm_inventory == null:
        return false
    var nearest_id := -1
    var nearest_distance := INF
    for plot_id in farming_system.plots:
        var plot: Dictionary = farming_system.plots[plot_id]
        var tile: Vector2i = plot.get("tile", Vector2i.ZERO)
        var plot_position := Vector2(float(tile.x) * 48.0 + 24.0, float(tile.y) * 48.0 + 24.0)
        var distance := player_position.distance_to(plot_position)
        if distance < nearest_distance:
            nearest_distance = distance
            nearest_id = int(plot_id)
    if nearest_id < 0 or nearest_distance > INTERACTION_RANGE + 20.0:
        return false
    if farming_system.is_ready(nearest_id):
        if farming_system.harvest(nearest_id, farm_inventory):
            _show_message("Colheita realizada! Seus alimentos estão na mochila.")
        else:
            _show_message("Mochila cheia. Libere espaço antes de colher.")
        return true
    return false


func _farm_animal_action() -> void:
    if animal_system == null or farm_inventory == null:
        _show_message("Sistema de animais indisponível.")
        return
    var nearest_id := -1
    var nearest_distance := INF
    for animal in animal_system.animals:
        var animal_position: Vector2 = animal.get("position", Vector2.ZERO)
        var distance := player_position.distance_to(animal_position)
        if distance < nearest_distance:
            nearest_distance = distance
            nearest_id = int(animal.get("id", -1))
    if nearest_id < 0 or nearest_distance > INTERACTION_RANGE + 24.0:
        _show_message("Aproxime-se de uma galinha, vaca ou porco.")
        return
    var animal_data: Dictionary = animal_system.get_animal(nearest_id)
    var species_data := WFContentCatalog.animal(StringName(str(animal_data.get("species", ""))))
    var animal_name := String(species_data.get("name", "Animal"))
    if not bool(animal_data.get("fed", false)):
        if animal_system.feed(nearest_id, farm_inventory):
            _show_message(animal_name + " alimentado. Toque ANIMAL novamente para dar água.")
        else:
            _show_message("Falta ração adequada para " + animal_name.to_lower() + ".")
    elif not bool(animal_data.get("watered", false)):
        animal_system.provide_water(nearest_id)
        _show_message(animal_name + " recebeu água. Cuidados do dia concluídos!")
    else:
        _show_message(animal_name + " já recebeu alimento e água hoje.")
    _save_game(false)
    queue_redraw()


func _collect_nearest_animal_product() -> bool:
    if animal_system == null or farm_inventory == null:
        return false
    var nearest_id := -1
    var nearest_distance := INF
    for animal in animal_system.animals:
        if int(animal.get("products_ready", 0)) <= 0:
            continue
        var distance := player_position.distance_to(animal.get("position", Vector2.ZERO))
        if distance < nearest_distance:
            nearest_distance = distance
            nearest_id = int(animal.get("id", -1))
    if nearest_id < 0 or nearest_distance > INTERACTION_RANGE + 24.0:
        return false
    var animal_data: Dictionary = animal_system.get_animal(nearest_id)
    if animal_system.collect_product(nearest_id, farm_inventory):
        var species_data := WFContentCatalog.animal(StringName(str(animal_data.get("species", ""))))
        var product_id := StringName(str(species_data.get("product", "")))
        var item_data: Dictionary = WFContentCatalog.items().get(product_id, {})
        _show_message("Coletado: " + String(item_data.get("name", "produto animal")) + "!")
    else:
        _show_message("Mochila cheia. Libere espaço para recolher o produto.")
    return true


func _draw_farm_animal(animal_draw_position: Vector2, animal: Dictionary) -> void:
    var species := StringName(str(animal.get("species", "")))
    var body_color := Color("#f0ead8")
    var spot_color := Color("#4a4037")
    var body_size := Vector2(25, 17)
    match species:
        &"cow":
            body_size = Vector2(38, 25)
        &"pig":
            body_color = Color("#d98f83")
            body_size = Vector2(31, 19)
            spot_color = Color("#b96d65")
        &"duck":
            body_color = Color("#d8c18b")
            body_size = Vector2(24, 16)
        &"sheep":
            body_color = Color("#e8e2d3")
            body_size = Vector2(31, 22)
        &"goat":
            body_color = Color("#c7b49a")
            body_size = Vector2(29, 19)
    paint_oval(Rect2(animal_draw_position + Vector2(-body_size.x * 0.5, 5), Vector2(body_size.x, 8)), Color(0.02, 0.04, 0.02, 0.25))
    paint_oval(Rect2(animal_draw_position - body_size * 0.5, body_size), body_color)
    if species == &"cow":
        draw_circle(animal_draw_position + Vector2(-8, -3), 5, spot_color)
        draw_circle(animal_draw_position + Vector2(8, 4), 4, spot_color)
        draw_circle(animal_draw_position + Vector2(15, -9), 7, body_color)
        draw_circle(animal_draw_position + Vector2(17, -10), 1.4, Color("#30251f"))
        draw_line(animal_draw_position + Vector2(11, -14), animal_draw_position + Vector2(7, -19), Color("#e3d7b9"), 3.0, true)
        draw_line(animal_draw_position + Vector2(20, -14), animal_draw_position + Vector2(24, -19), Color("#e3d7b9"), 3.0, true)
    elif species == &"pig":
        draw_circle(animal_draw_position + Vector2(14, -4), 7, body_color)
        paint_oval(Rect2(animal_draw_position + Vector2(15, -5), Vector2(8, 6)), spot_color)
        draw_colored_polygon(PackedVector2Array([animal_draw_position + Vector2(10, -10), animal_draw_position + Vector2(9, -18), animal_draw_position + Vector2(16, -12)]), body_color)
        draw_circle(animal_draw_position + Vector2(17, -5), 1.2, Color("#30251f"))
    elif species == &"chicken" or species == &"duck":
        draw_circle(animal_draw_position + Vector2(10, -10), 6, body_color)
        draw_circle(animal_draw_position + Vector2(12, -11), 1.1, Color("#30251f"))
        draw_colored_polygon(PackedVector2Array([animal_draw_position + Vector2(15, -9), animal_draw_position + Vector2(22, -7), animal_draw_position + Vector2(15, -5)]), Color("#e49b43"))
        if species == &"chicken":
            draw_circle(animal_draw_position + Vector2(9, -17), 2.3, Color("#c94f3e"))
    else:
        draw_circle(animal_draw_position + Vector2(12, -9), 7, body_color)
        draw_circle(animal_draw_position + Vector2(15, -10), 1.1, Color("#30251f"))
        draw_line(animal_draw_position + Vector2(-7, 8), animal_draw_position + Vector2(-8, 14), Color("#554a3e"), 2.0, true)
        draw_line(animal_draw_position + Vector2(7, 8), animal_draw_position + Vector2(8, 14), Color("#554a3e"), 2.0, true)


func _draw_farm_plot(plot_draw_position: Vector2, plot_id: int) -> void:
    if farming_system == null or not farming_system.plots.has(plot_id):
        return
    var plot: Dictionary = farming_system.plots[plot_id]
    var rect := Rect2(plot_draw_position + Vector2(-19, -12), Vector2(38, 24))
    draw_rect(rect, Color("#59402b"))
    draw_rect(Rect2(rect.plot_draw_position + Vector2(2, 2), rect.size - Vector2(4, 4)), Color("#765338"))
    var crop_id := StringName(str(plot.get("crop_id", "")))
    if crop_id == &"":
        return
    var stage: int = farming_system.growth_stage(plot_id)
    var leaf_color := Color("#5b9a48")
    var fruit_color := Color("#e7a83e")
    match crop_id:
        &"tomato":
            fruit_color = Color("#d9573f")
        &"wheat":
            leaf_color = Color("#a9a04e")
            fruit_color = Color("#e0c16b")
        &"carrot":
            fruit_color = Color("#e58a39")
    var height := 5.0 + float(stage) * 5.0
    for plant_index in range(3):
        var x_offset := -10.0 + float(plant_index) * 10.0
        var base := plot_draw_position + Vector2(x_offset, 4)
        draw_line(base, base + Vector2(0, -height), Color("#47713b"), 2.0, true)
        draw_colored_polygon(PackedVector2Array([
            base + Vector2(0, -height * 0.55),
            base + Vector2(-7, -height * 0.72),
            base + Vector2(-2, -height),
            base + Vector2(2, -height * 0.75)
        ]), leaf_color)
        draw_colored_polygon(PackedVector2Array([
            base + Vector2(0, -height * 0.55),
            base + Vector2(7, -height * 0.72),
            base + Vector2(2, -height),
            base + Vector2(-2, -height * 0.75)
        ]), leaf_color)
        if stage >= 2:
            draw_circle(base + Vector2(0, -height - 2), 3.2, fruit_color)
    if bool(plot.get("watered", false)):
        draw_circle(plot_draw_position + Vector2(14, 7), 2.0, Color("#6db5cf"))


func _show_message(value: String) -> void:
    message = value
    message_time = 2.2
    queue_redraw()

func _draw() -> void:
    draw_set_transform(-camera_offset, 0.0, Vector2.ONE)
    _draw_world_chunks()
    _draw_sorted_world_objects()
    _draw_feedback_particles()
    _draw_interaction_hint()
    _draw_night_overlay()
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    _draw_touch_controls()
    _draw_hud()


func _update_camera(delta: float = 1.0) -> void:
    var look_ahead: Vector2 = player_velocity * 0.14
    var target_offset: Vector2 = player_position + look_ahead - VIEW_SIZE * 0.5
    if not camera_initialized:
        camera_base_offset = target_offset
        camera_initialized = true
    else:
        var smoothing: float = 1.0 - exp(-CAMERA_FOLLOW_SPEED * maxf(delta, 0.0))
        camera_base_offset = camera_base_offset.lerp(target_offset, smoothing)

    camera_shake_trauma = maxf(0.0, camera_shake_trauma - delta * 2.7)
    camera_shake_phase += delta * 23.0
    var shake_strength: float = pow(camera_shake_trauma, 2.0) * 9.0
    var shake_offset := Vector2(
        camera_noise.get_noise_1d(camera_shake_phase),
        camera_noise.get_noise_1d(camera_shake_phase + 41.0)
    ) * shake_strength
    camera_offset = camera_base_offset + shake_offset


func _add_camera_trauma(amount: float) -> void:
    camera_shake_trauma = clampf(camera_shake_trauma + amount, 0.0, 1.0)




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
            "jungle": ground = Color("#3f7048")
            "mountain": ground = Color("#777d78")
            "beach": ground = Color("#d9c18c")
            "coast": ground = Color("#819a62")
            "ocean": ground = Color("#326b83")
        var chunk_rect := Rect2(origin, Vector2(WorldChunkGenerator.CHUNK_SIZE, WorldChunkGenerator.CHUNK_SIZE))
        if not _world_rect_is_visible(chunk_rect):
            continue
        draw_rect(chunk_rect, ground)
        if biome == "ocean":
            for wave_index in range(24):
                var wave_x := origin.x + float((wave_index * 83) % int(WorldChunkGenerator.CHUNK_SIZE))
                var wave_y := origin.y + float((wave_index * 137) % int(WorldChunkGenerator.CHUNK_SIZE))
                draw_line(Vector2(wave_x, wave_y), Vector2(wave_x + 28.0, wave_y - 5.0), Color("#8db8c2"), 2.0, true)
                draw_line(Vector2(wave_x + 10.0, wave_y + 7.0), Vector2(wave_x + 31.0, wave_y + 4.0), Color("#548b9c"), 1.5, true)
            continue
        var texture_tint := Color(1.0, 1.0, 1.0, 0.25)
        match biome:
            "plains": texture_tint = Color(1.08, 1.02, 0.84, 0.23)
            "desert", "beach": texture_tint = Color(1.16, 0.91, 0.66, 0.20)
            "snow": texture_tint = Color(1.08, 1.12, 1.12, 0.17)
            "swamp": texture_tint = Color(0.80, 0.94, 0.76, 0.26)
            "jungle": texture_tint = Color(0.76, 0.96, 0.78, 0.30)
            "mountain": texture_tint = Color(0.84, 0.86, 0.84, 0.24)
            "coast": texture_tint = Color(0.97, 1.04, 0.82, 0.23)
        if biome != "beach":
            draw_texture_rect(GROUND_TILE_TEXTURE, chunk_rect, true, texture_tint)
        _draw_painterly_ground_pass(chunk_rect, biome)
        var ground_details: Array = chunk.get("ground_details", [])
        for i in range(ground_details.size()):
            var p: Vector2 = ground_details[i]
            var detail := Color("#759d61")
            if biome == "beach":
                detail = Color("#e7d39e") if i % 2 == 0 else Color("#c8aa74")
            elif biome == "coast":
                detail = Color("#a7a66f") if i % 2 == 0 else Color("#5e8a57")
            elif biome == "jungle":
                detail = Color("#3f7944") if i % 2 == 0 else Color("#8cae59")
            elif biome == "mountain":
                detail = Color("#929a98")
            elif biome == "desert":
                detail = Color("#d9bd82") if i % 2 == 0 else Color("#a98b59")
            elif biome == "snow":
                detail = Color("#e3e9e5")
            elif biome == "swamp":
                detail = Color("#78906a")
            elif i % 3 == 0:
                detail = Color("#527b48")
            draw_line(p, p + Vector2(-1.5 if i % 2 == 0 else 1.5, 3.5), detail, 2.0)
        for pond in chunk["ponds"]:
            _draw_atlas_sprite(pond, Vector2(768, 256), Vector2(132, 88))
        _draw_waterways(chunk)


func _draw_painterly_ground_pass(chunk_rect: Rect2, biome: String) -> void:
    # Manchas e pinceladas deterministicas: profundidade artistica sem ruido por frame.
    var painter_rng := RandomNumberGenerator.new()
    painter_rng.seed = int(chunk_rect.position.x * 17.0 + chunk_rect.position.y * 31.0) + WORLD_SEED
    var shadow_tint := Color("#344b35", 0.055)
    var light_tint := Color("#d9d49a", 0.055)
    var stroke_tint := Color("#b8c987", 0.20)
    match biome:
        "desert", "beach":
            shadow_tint = Color("#806344", 0.055)
            light_tint = Color("#f0d9a4", 0.075)
            stroke_tint = Color("#ead2a0", 0.24)
        "snow":
            shadow_tint = Color("#536c78", 0.045)
            light_tint = Color("#ffffff", 0.12)
            stroke_tint = Color("#f2fbf5", 0.32)
        "swamp":
            shadow_tint = Color("#243f37", 0.075)
            light_tint = Color("#a8b77c", 0.045)
            stroke_tint = Color("#9eaf72", 0.18)
        "ocean":
            shadow_tint = Color("#183e58", 0.04)
            light_tint = Color("#a9d7d5", 0.055)
            stroke_tint = Color("#b8e0dc", 0.22)

    for patch_index in range(6):
        var patch_position := chunk_rect.position + Vector2(
            painter_rng.randf_range(24.0, chunk_rect.size.x - 24.0),
            painter_rng.randf_range(24.0, chunk_rect.size.y - 24.0)
        )
        var patch_size := Vector2(
            painter_rng.randf_range(34.0, 78.0),
            painter_rng.randf_range(12.0, 27.0)
        )
        paint_oval(Rect2(patch_position - patch_size * 0.5, patch_size), shadow_tint if patch_index % 2 == 0 else light_tint)

    for stroke_index in range(14):
        var stroke_position := chunk_rect.position + Vector2(
            painter_rng.randf_range(12.0, chunk_rect.size.x - 12.0),
            painter_rng.randf_range(12.0, chunk_rect.size.y - 12.0)
        )
        var stroke_length := painter_rng.randf_range(3.0, 8.0)
        var stroke_direction := Vector2(painter_rng.randf_range(-1.0, 1.0), painter_rng.randf_range(-0.8, 0.3))
        draw_line(stroke_position, stroke_position + stroke_direction * stroke_length, stroke_tint, painter_rng.randf_range(1.0, 1.8), true)


func _draw_waterways(chunk: Dictionary) -> void:
    for feature in chunk.get("waterways", []):
        var points: Array = feature.get("points", [])
        var width := float(feature.get("width", 18.0))
        var kind := String(feature.get("kind", "stream"))
        var water_color := Color("#438ba1") if kind == "river" else Color("#63a9b7")
        for i in range(1, points.size()):
            var a: Vector2 = points[i - 1]
            var b: Vector2 = points[i]
            draw_line(a, b, Color("#b7b08a", 0.82), width + 9.0, true)
            draw_line(a, b, water_color, width, true)
            draw_line(a + Vector2(0, -width * 0.18), b + Vector2(0, -width * 0.18), Color("#a5d0d1", 0.58), 2.0, true)


func _distance_to_polyline(point: Vector2, points: Array) -> float:
    var nearest := INF
    for i in range(1, points.size()):
        var a: Vector2 = points[i - 1]
        var b: Vector2 = points[i]
        var segment := b - a
        var denominator := maxf(segment.length_squared(), 0.001)
        var ratio := clampf((point - a).dot(segment) / denominator, 0.0, 1.0)
        nearest = minf(nearest, point.distance_to(a + segment * ratio))
    return nearest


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
        for p in chunk["loose_sticks"]:
            objects.append({"kind": "stick", "position": p})
        for p in chunk["loose_stones"]:
            objects.append({"kind": "small_rock", "position": p})
        for p in chunk["bushes"]:
            objects.append({"kind": "bush", "position": p})
        for p in chunk["trees"]:
            objects.append({"kind": "tree", "position": p})
        for p in chunk["rocks"]:
            objects.append({"kind": "rock", "position": p})
        for ore_value in chunk.get("ores", []):
            if ore_value is Dictionary:
                var ore_data: Dictionary = ore_value
                var ore_position: Vector2 = ore_data.get("position", Vector2.ZERO)
                objects.append({"kind": "ore", "position": ore_position, "ore_id": StringName(str(ore_data.get("ore", "copper_ore")))})
    if animal_system != null:
        for animal in animal_system.animals:
            var animal_position: Vector2 = animal.get("position", Vector2.ZERO)
            if _position_is_visible(animal_position):
                objects.append({"kind": "farm_animal", "position": animal_position, "animal": animal})
    if farming_system != null:
        for plot_id in farming_system.plots:
            var plot_data: Dictionary = farming_system.plots[plot_id]
            var tile: Vector2i = plot_data.get("tile", Vector2i.ZERO)
            var plot_position := Vector2(float(tile.x) * 48.0 + 24.0, float(tile.y) * 48.0 + 24.0)
            if _position_is_visible(plot_position):
                objects.append({"kind": "farm_plot", "position": plot_position, "plot_id": int(plot_id)})
    for p in harvest_trees:
        if _position_is_visible(p):
            objects.append({"kind": "tree", "position": p})
    for p in harvest_rocks:
        if _position_is_visible(p):
            objects.append({"kind": "rock", "position": p})
    for p in wood_drops:
        if _position_is_visible(p): objects.append({"kind": "wood_drop", "position": p})
    for p in stone_drops:
        if _position_is_visible(p): objects.append({"kind": "stone_drop", "position": p})
    for ore_drop in ore_drops:
        var ore_drop_position: Vector2 = ore_drop.get("position", Vector2.ZERO)
        if _position_is_visible(ore_drop_position):
            objects.append({"kind": "ore_drop", "position": ore_drop_position, "ore_id": StringName(str(ore_drop.get("item_id", "copper_ore")))})
    if building_system != null:
        for tile in building_system.placed_blocks:
            var building_position := Vector2(float(tile.x) * 48.0 + 24.0, float(tile.y) * 48.0 + 24.0)
            if _position_is_visible(building_position):
                objects.append({
                    "kind": "building_piece",
                    "position": building_position,
                    "block_id": StringName(str(building_system.placed_blocks[tile])),
                    "door_open": building_system.is_door_open(tile)
                })
        for tile in building_system.blueprints:
            var blueprint_position := Vector2(float(tile.x) * 48.0 + 24.0, float(tile.y) * 48.0 + 24.0)
            if _position_is_visible(blueprint_position):
                objects.append({"kind": "blueprint", "position": blueprint_position, "block_id": StringName(str(building_system.blueprints[tile]))})
    for p in campfires:
        if _position_is_visible(p):
            objects.append({"kind": "fire", "position": p})
    for animal in animals:
        if _position_is_visible(animal["position"]):
            objects.append({"kind": "animal", "position": animal["position"], "animal": animal})
    if adventure_system != null:
        for hostile in adventure_system.hostiles:
            var hostile_position: Vector2 = hostile.get("position", Vector2.ZERO)
            if _position_is_visible(hostile_position):
                objects.append({"kind": "hostile", "position": hostile_position, "enemy": hostile})
    objects.append({"kind": "player", "position": player_position})
    objects.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
        return float(a["position"].y) < float(b["position"].y)
    )
    for item in objects:
        var p: Vector2 = item["position"]
        match String(item["kind"]):
            "stick":
                _draw_stick(p)
            "small_rock", "stone_drop":
                _draw_small_rock(p)
            "wood_drop":
                _draw_log_drop(p)
            "bush":
                _draw_bush(p)
            "tree":
                _draw_tree(p)
            "rock":
                _draw_rock(p)
            "ore":
                _draw_ore_vein(p, StringName(str(item.get("ore_id", "copper_ore"))))
            "ore_drop":
                _draw_ore_drop(p, StringName(str(item.get("ore_id", "copper_ore"))))
            "hostile":
                _draw_hostile(p, item.get("enemy", {}))
            "fire":
                _draw_campfire(p)
            "shelter":
                _draw_basic_shelter(p)
            "building_piece":
                _draw_building_piece(p, StringName(str(item.get("block_id", ""))), false, bool(item.get("door_open", false)))
            "blueprint":
                _draw_building_piece(p, StringName(str(item.get("block_id", ""))), true)
            "animal":
                _draw_animal(p, item["animal"])
            "player":
                _draw_player(p)
            "farm_plot":
                _draw_farm_plot(p, int(item["plot_id"]))
            "farm_animal":
                _draw_farm_animal(p, item["animal"])

func _draw_night_overlay() -> void:
    var daylight := (sin((day_clock - 0.25) * TAU) + 1.0) * 0.5
    var darkness := (1.0 - daylight) * 0.62
    if darkness > 0.01:
        draw_rect(Rect2(camera_offset, VIEW_SIZE), Color(0.025, 0.045, 0.12, darkness))

func _draw_basic_shelter(p: Vector2) -> void:
    paint_oval(Rect2(p + Vector2(-49, 17), Vector2(98, 24)), Color(0.02, 0.04, 0.025, 0.30))
    draw_colored_polygon(PackedVector2Array([
        p + Vector2(-39, -13), p + Vector2(-31, -43), p + Vector2(0, -61),
        p + Vector2(34, -42), p + Vector2(40, -12), p + Vector2(29, 10),
        p + Vector2(-29, 10)
    ]), Color("#68452f"))
    draw_colored_polygon(PackedVector2Array([
        p + Vector2(-31, -13), p + Vector2(-26, -37), p + Vector2(0, -52),
        p + Vector2(28, -36), p + Vector2(32, -13), p + Vector2(24, 5),
        p + Vector2(-24, 5)
    ]), Color("#a87849"))
    draw_line(p + Vector2(-25, -8), p + Vector2(25, -8), Color("#d4a36c"), 3.0, true)
    draw_line(p + Vector2(-25, 0), p + Vector2(25, 0), Color("#795033"), 2.0, true)
    draw_colored_polygon(PackedVector2Array([
        p + Vector2(-48, -36), p + Vector2(0, -72), p + Vector2(49, -36),
        p + Vector2(39, -27), p + Vector2(0, -57), p + Vector2(-39, -27)
    ]), Color("#49382e"))
    draw_line(p + Vector2(-42, -35), p + Vector2(0, -65), Color("#a9794d"), 3.0, true)
    draw_line(p + Vector2(0, -65), p + Vector2(43, -35), Color("#a9794d"), 3.0, true)
    draw_rect(Rect2(p + Vector2(-8, -27), Vector2(16, 32)), Color("#493126"))
    draw_circle(p + Vector2(4, -11), 1.8, Color("#d6b47a"))
    draw_line(p + Vector2(-31, -28), p + Vector2(-31, 3), Color("#d5a16b"), 2.0, true)
    draw_line(p + Vector2(31, -28), p + Vector2(31, 3), Color("#d5a16b"), 2.0, true)


func _draw_building_piece(p: Vector2, block_id: StringName, ghost: bool, door_open: bool = false) -> void:
    var alpha := 0.42 if ghost else 1.0
    if not ghost:
        _draw_contact_shadow(p + Vector2(2.0, 8.0), Vector2(54.0, 24.0), 0.28)
    var base := Rect2(p + Vector2(-22, -20), Vector2(44, 40))
    match block_id:
        &"foundation_stone":
            # Lateral escura e face superior iluminada criam volume 2.5D.
            draw_colored_polygon(PackedVector2Array([p + Vector2(-22, 13), p + Vector2(20, 13), p + Vector2(24, 19), p + Vector2(-18, 19)]), Color(0.25, 0.29, 0.27, alpha))
            draw_colored_polygon(PackedVector2Array([p + Vector2(-22, -20), p + Vector2(18, -20), p + Vector2(22, -14), p + Vector2(-18, -14)]), Color(0.72, 0.75, 0.68, alpha))
            draw_rect(base, Color(0.43, 0.47, 0.43, alpha))
            draw_rect(Rect2(base.position + Vector2(3, 3), base.size - Vector2(6, 6)), Color(0.62, 0.65, 0.58, alpha), false, 2.0)
            draw_line(p + Vector2(-18, -4), p + Vector2(18, -4), Color(0.30, 0.34, 0.31, alpha), 2.0)
        &"wall_wood":
            draw_rect(Rect2(p + Vector2(-21, -33), Vector2(42, 54)), Color(0.47, 0.29, 0.16, alpha))
            for y in [-24.0, -12.0, 0.0, 12.0]:
                draw_line(p + Vector2(-19, y), p + Vector2(19, y), Color(0.72, 0.49, 0.27, alpha), 3.0)
        &"door_wood":
            if door_open:
                draw_rect(Rect2(p + Vector2(-18, -34), Vector2(7, 54)), Color(0.35, 0.21, 0.13, alpha))
                draw_line(p + Vector2(-14, -31), p + Vector2(7, -40), Color(0.71, 0.48, 0.29, alpha), 3.0, true)
                draw_circle(p + Vector2(5, -38), 1.8, Color(0.91, 0.75, 0.43, alpha))
            else:
                draw_rect(Rect2(p + Vector2(-16, -35), Vector2(32, 55)), Color(0.35, 0.21, 0.13, alpha))
                draw_rect(Rect2(p + Vector2(-12, -31), Vector2(24, 48)), Color(0.61, 0.39, 0.22, alpha), false, 3.0)
                draw_circle(p + Vector2(7, -7), 2.0, Color(0.91, 0.75, 0.43, alpha))
        &"window_wood":
            draw_rect(Rect2(p + Vector2(-21, -28), Vector2(42, 38)), Color(0.42, 0.27, 0.17, alpha))
            draw_rect(Rect2(p + Vector2(-13, -21), Vector2(26, 24)), Color(0.43, 0.72, 0.79, alpha))
            draw_line(p + Vector2(0, -21), p + Vector2(0, 3), Color(0.83, 0.76, 0.57, alpha), 3.0)
        &"roof_wood":
            draw_colored_polygon(PackedVector2Array([p + Vector2(-27, -5), p + Vector2(0, -35), p + Vector2(27, -5), p + Vector2(22, 5), p + Vector2(-22, 5)]), Color(0.31, 0.22, 0.16, alpha))
            draw_line(p + Vector2(-22, -7), p + Vector2(0, -30), Color(0.69, 0.45, 0.25, alpha), 3.0)
            draw_line(p + Vector2(0, -30), p + Vector2(22, -7), Color(0.69, 0.45, 0.25, alpha), 3.0)
        &"fence":
            draw_line(p + Vector2(-21, -6), p + Vector2(21, -6), Color(0.52, 0.34, 0.19, alpha), 5.0)
            draw_line(p + Vector2(-21, 8), p + Vector2(21, 8), Color(0.68, 0.46, 0.26, alpha), 4.0)
            for x in [-17.0, 0.0, 17.0]:
                draw_rect(Rect2(p + Vector2(x - 3, -19), Vector2(6, 35)), Color(0.56, 0.37, 0.22, alpha))
        &"workbench":
            draw_rect(Rect2(p + Vector2(-22, -17), Vector2(44, 10)), Color(0.43, 0.27, 0.15, alpha))
            draw_rect(Rect2(p + Vector2(-24, -22), Vector2(48, 7)), Color(0.68, 0.45, 0.25, alpha))
            draw_line(p + Vector2(-16, -7), p + Vector2(-16, 16), Color(0.34, 0.22, 0.14, alpha), 5.0)
            draw_line(p + Vector2(16, -7), p + Vector2(16, 16), Color(0.34, 0.22, 0.14, alpha), 5.0)
        &"furnace":
            draw_colored_polygon(PackedVector2Array([p + Vector2(-23, 16), p + Vector2(-20, -17), p + Vector2(-12, -25), p + Vector2(15, -25), p + Vector2(23, -16), p + Vector2(23, 16)]), Color(0.38, 0.39, 0.36, alpha))
            draw_rect(Rect2(p + Vector2(-11, -5), Vector2(22, 19)), Color(0.16, 0.17, 0.16, alpha))
            draw_colored_polygon(PackedVector2Array([p + Vector2(-7, 12), p + Vector2(-4, 2), p + Vector2(0, 7), p + Vector2(4, -1), p + Vector2(8, 12)]), Color(1.0, 0.48, 0.12, alpha))
        _:
            _draw_basic_shelter(p)
    if ghost:
        draw_rect(base, Color(0.72, 0.88, 0.72, 0.42), false, 2.0)

func _draw_campfire(p: Vector2) -> void:
    draw_circle(p + Vector2(0, -10), 82, Color(1.0, 0.43, 0.10, 0.045))
    draw_circle(p + Vector2(0, -10), 56, Color(1.0, 0.52, 0.13, 0.075))
    draw_circle(p + Vector2(0, -10), 34, Color(1.0, 0.66, 0.24, 0.09))
    _draw_atlas_sprite(p, Vector2(512, 256), Vector2(72, 78), Vector2(0, -8))

func _draw_inventory_panel() -> void:
    draw_rect(Rect2(Vector2.ZERO, WORLD_SIZE), Color(0.015, 0.025, 0.02, 0.72))
    draw_rect(INVENTORY_PANEL, Color("#29382b"))
    draw_rect(INVENTORY_PANEL, Color("#d8c69b"), false, 4.0)
    draw_string(ThemeDB.fallback_font, Vector2(185, 95), "MOCHILA", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color("#f4e8c9"))
    draw_string(ThemeDB.fallback_font, Vector2(185, 117), "Grade de itens • pilhas de até 99", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#b9c9a5"))
    draw_rect(Rect2(180, 135, 390, 270), Color("#1c291f"))
    var ids: Array = farm_inventory.to_dict().keys() if farm_inventory != null else []
    ids.sort()
    for slot in range(24):
        var column := slot % 6
        var row := floori(float(slot) / 6.0)
        var rect := Rect2(185.0 + float(column) * 62.0, 140.0 + float(row) * 65.0, 56.0, 58.0)
        draw_rect(rect, Color("#394b3b"))
        var selected := slot < ids.size() and StringName(str(ids[slot])) == selected_inventory_item
        draw_rect(rect, Color("#e8d7ad") if selected else Color("#71836a"), false, 2.0)
        if slot < ids.size():
            var item_id := StringName(str(ids[slot]))
            var item_name := String(WFContentCatalog.items().get(item_id, {}).get("name", item_id))
            draw_string(ThemeDB.fallback_font, rect.position + Vector2(4, 22), item_name.substr(0, 8), HORIZONTAL_ALIGNMENT_LEFT, 49, 10, Color("#f4e8c9"))
            draw_string(ThemeDB.fallback_font, rect.position + Vector2(44, 51), str(farm_inventory.count(item_id)), HORIZONTAL_ALIGNMENT_RIGHT, 42, 12, Color("#f2d39b"))
    draw_rect(Rect2(590, 135, 195, 270), Color("#202e23"))
    draw_string(ThemeDB.fallback_font, Vector2(605, 165), "ITEM SELECIONADO", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#b9c9a5"))
    if farm_inventory != null and selected_inventory_item != &"":
        var selected_name := String(WFContentCatalog.items().get(selected_inventory_item, {}).get("name", selected_inventory_item))
        draw_string(ThemeDB.fallback_font, Vector2(605, 205), selected_name, HORIZONTAL_ALIGNMENT_LEFT, 165, 17, Color("#f4e8c9"))
        draw_string(ThemeDB.fallback_font, Vector2(605, 235), "Quantidade: " + str(farm_inventory.count(selected_inventory_item)), HORIZONTAL_ALIGNMENT_LEFT, 165, 13, Color("#d9dfc8"))
    else:
        draw_string(ThemeDB.fallback_font, Vector2(605, 205), "Nenhum", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#f4e8c9"))
    draw_string(ThemeDB.fallback_font, Vector2(605, 300), "Toque em um espaço para", HORIZONTAL_ALIGNMENT_LEFT, 170, 12, Color("#c9dcae"))
    draw_string(ThemeDB.fallback_font, Vector2(605, 319), "selecionar o item.", HORIZONTAL_ALIGNMENT_LEFT, 170, 12, Color("#c9dcae"))
    draw_rect(Rect2(720, 68, 70, 42), Color("#72513b"))
    draw_rect(Rect2(720, 68, 70, 42), Color("#e6d4ad"), false, 2.0)
    draw_string(ThemeDB.fallback_font, Vector2(730, 95), "FECHAR", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#fff4d7"))

func _draw_build_menu() -> void:
    draw_rect(Rect2(690, 92, 250, 365), Color(0.035, 0.055, 0.035, 0.94))
    draw_rect(Rect2(690, 92, 250, 365), Color("#d8c69b"), false, 2.0)
    draw_string(ThemeDB.fallback_font, Vector2(706, 116), "CONSTRUÇÃO", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#f4e8c9"))
    draw_string(ThemeDB.fallback_font, Vector2(850, 114), "FECHAR", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#f2d39b"))
    var options: Array[StringName] = [&"foundation_stone", &"wall_wood", &"door_wood", &"window_wood", &"roof_wood", &"fence", &"workbench", &"furnace"]
    for i in range(options.size()):
        var id: StringName = options[i]
        var data: Dictionary = WFContentCatalog.block(id)
        var y: float = 126.0 + float(i) * 38.0
        var selected: bool = selected_build_piece == id
        draw_rect(Rect2(702, y, 226, 34), Color("#536c4d") if selected else Color("#303f32"))
        draw_rect(Rect2(702, y, 226, 34), Color("#e8d7ad") if selected else Color("#71836a"), false, 1.5)
        draw_string(ThemeDB.fallback_font, Vector2(712, y + 15), String(data.get("name", id)), HORIZONTAL_ALIGNMENT_LEFT, 205, 12, Color("#fff4d7"))
        draw_string(ThemeDB.fallback_font, Vector2(712, y + 29), "Custo: " + str(data.get("cost", {})), HORIZONTAL_ALIGNMENT_LEFT, 205, 9, Color("#d8d0b5"))
    draw_string(ThemeDB.fallback_font, Vector2(702, 444), "PEGAR: entregar materiais", HORIZONTAL_ALIGNMENT_LEFT, 230, 11, Color("#f2d39b"))

func _draw_crafting_menu() -> void:
    draw_rect(CRAFT_MENU_RECT, Color(0.035, 0.055, 0.035, 0.96))
    draw_rect(CRAFT_MENU_RECT, Color("#d8c69b"), false, 2.0)
    draw_string(ThemeDB.fallback_font, Vector2(326, 94), "OFICINA E PROGRESSÃO", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#f4e8c9"))
    draw_string(ThemeDB.fallback_font, Vector2(580, 94), "FECHAR", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#f2d39b"))
    var recipes: Dictionary = WFContentCatalog.crafting_recipes()
    for i in range(CRAFT_MENU_RECIPES.size()):
        var recipe_id: StringName = CRAFT_MENU_RECIPES[i]
        var recipe: Dictionary = recipes.get(recipe_id, {})
        var item_name: String = String(WFContentCatalog.items().get(recipe_id, {}).get("name", recipe_id))
        var ingredients: Dictionary = recipe.get("ingredients", {})
        var cost_text: String = ""
        for ingredient_id in ingredients:
            if not cost_text.is_empty():
                cost_text += "  "
            var ingredient_name: String = String(WFContentCatalog.items().get(StringName(str(ingredient_id)), {}).get("name", ingredient_id))
            cost_text += str(ingredients[ingredient_id]) + "x " + ingredient_name
        var station_name: String = String(recipe.get("station", "hand"))
        var row_y: float = 113.0 + float(i) * 31.0
        draw_rect(Rect2(320, row_y, 320, 28), Color("#465a43"))
        draw_rect(Rect2(320, row_y, 320, 28), Color("#8b9c76"), false, 1.0)
        draw_string(ThemeDB.fallback_font, Vector2(328, row_y + 12), item_name, HORIZONTAL_ALIGNMENT_LEFT, 132, 11, Color("#fff4d7"))
        draw_string(ThemeDB.fallback_font, Vector2(462, row_y + 12), cost_text, HORIZONTAL_ALIGNMENT_LEFT, 170, 9, Color("#d8d0b5"))
        draw_string(ThemeDB.fallback_font, Vector2(462, row_y + 25), "Estação: " + station_name, HORIZONTAL_ALIGNMENT_LEFT, 170, 8, Color("#c9dcae"))


func _draw_hotbar() -> void:
    var ids: Array = farm_inventory.to_dict().keys() if farm_inventory != null else []
    ids.sort()
    for slot in range(9):
        var rect := Rect2(300.0 + float(slot) * 41.0, 477.0, 38.0, 38.0)
        draw_rect(rect, Color("#29382b"))
        var selected := slot < ids.size() and StringName(str(ids[slot])) == selected_inventory_item
        draw_rect(rect, Color("#e8d7ad") if selected else Color("#71836a"), false, 2.0)
        if slot < ids.size():
            var item_id := StringName(str(ids[slot]))
            draw_string(ThemeDB.fallback_font, rect.position + Vector2(4, 15), String(item_id).substr(0, 4), HORIZONTAL_ALIGNMENT_LEFT, 32, 9, Color("#f4e8c9"))
            draw_string(ThemeDB.fallback_font, rect.position + Vector2(22, 34), str(farm_inventory.count(item_id)), HORIZONTAL_ALIGNMENT_RIGHT, 14, 10, Color("#f2d39b"))

func _draw_action_button(center: Vector2, caption: String) -> void:
    draw_circle(center, ACTION_RADIUS, Color(0.07, 0.12, 0.08, 0.88))
    draw_arc(center, ACTION_RADIUS, 0.0, TAU, 48, Color("#e8d7ad"), 2.5)
    draw_string(ThemeDB.fallback_font, center + Vector2(-29, 5), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#fff4d7"))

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
        if String(chunk.get("biome", "")) == "ocean":
            return true
        for water_feature in chunk.get("waterways", []):
            if _distance_to_polyline(candidate, water_feature.get("points", [])) < float(water_feature.get("width", 18.0)) * 0.5 + ANIMAL_RADIUS:
                return true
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
    var animal_scale := 1.0 if is_deer else 0.72
    var fur := Color("#a9784d") if is_deer else Color("#b88c61")
    var gait := sin(float(animal.get("walk_phase", 0.0)))
    var bob := absf(gait) * (2.0 if is_deer else 1.5)
    p.y -= bob
    var shadow_size := Vector2(34.0, 12.0) if is_deer else Vector2(23.0, 9.0)
    paint_oval(Rect2(p + Vector2(-shadow_size.x * 0.5, 7), shadow_size), Color(0.03, 0.05, 0.03, 0.25))
    # Corpo e pernas em silhuetas simples, mantendo leitura em tela pequena.
    paint_oval(Rect2(p + Vector2(-15.0 * animal_scale, -13.0 * animal_scale), Vector2(30.0 * animal_scale, 18.0 * animal_scale)), fur)
    # Plano de luz e sombra suave dá volume ao pelo sem alterar a silhueta.
    paint_oval(Rect2(p + Vector2(-10.0 * animal_scale, -12.0 * animal_scale), Vector2(18.0 * animal_scale, 5.0 * animal_scale)), fur.lightened(0.20))
    draw_line(p + Vector2(-12.0 * animal_scale, -5.0 * animal_scale), p + Vector2(5.0 * animal_scale, -7.0 * animal_scale), fur.lightened(0.28), 1.2 * animal_scale, true)
    draw_line(p + Vector2(-8.0 * animal_scale, 2.0 * animal_scale), p + Vector2(7.0 * animal_scale, 3.0 * animal_scale), fur.darkened(0.18), 1.1 * animal_scale, true)
    draw_line(p + Vector2(-8.0 * animal_scale, -1.0 * animal_scale), p + Vector2(-10.0 * animal_scale, 9.0 * animal_scale + gait * 2.0 * animal_scale), Color("#594333"), 2.5 * animal_scale, true)
    draw_line(p + Vector2(7.0 * animal_scale, -1.0 * animal_scale), p + Vector2(9.0 * animal_scale, 9.0 * animal_scale - gait * 2.0 * animal_scale), Color("#594333"), 2.5 * animal_scale, true)
    draw_circle(p + Vector2(13.0 * animal_scale, -12.0 * animal_scale), 6.0 * animal_scale, fur)
    draw_circle(p + Vector2(12.0 * animal_scale, -15.0 * animal_scale), 2.2 * animal_scale, fur.lightened(0.22))
    draw_circle(p + Vector2(15.0 * animal_scale, -14.0 * animal_scale), 1.2 * animal_scale, Color("#241d18"))
    draw_circle(p + Vector2(17.0 * animal_scale, -10.0 * animal_scale), 1.3 * animal_scale, fur.darkened(0.20))
    if is_deer:
        draw_line(p + Vector2(11, -19), p + Vector2(8, -27), Color("#76583b"), 2.0, true)
        draw_line(p + Vector2(8, -27), p + Vector2(5, -30), Color("#76583b"), 1.5, true)
        draw_line(p + Vector2(14, -19), p + Vector2(17, -27), Color("#76583b"), 2.0, true)
        draw_line(p + Vector2(17, -27), p + Vector2(20, -30), Color("#76583b"), 1.5, true)
    else:
        draw_line(p + Vector2(11, -15), p + Vector2(9, -27), Color("#a9784d"), 3.0, true)
        draw_line(p + Vector2(15, -15), p + Vector2(17, -27), Color("#a9784d"), 3.0, true)

func _draw_player(p: Vector2) -> void:
    # A animação acompanha a velocidade real: começa e termina sem cortes bruscos.
    var gait := sin(player_walk_phase) * player_walk_blend
    var opposite_gait := sin(player_walk_phase + PI) * player_walk_blend
    var facing := player_visual_facing.normalized()
    var is_back := facing.y < -0.35
    var is_front := facing.y > 0.35
    var is_side := absf(facing.x) > 0.35
    var side_sign := signf(facing.x) if is_side else 1.0
    var idle_breath := sin(player_idle_phase) * (1.0 - player_walk_blend)
    var body_bob := absf(sin(player_walk_phase * 2.0)) * 1.35 * player_walk_blend + idle_breath * 0.42
    var body_sway := gait * 1.05 + idle_breath * 0.22
    p.y -= body_bob

    _draw_contact_shadow(p + Vector2(1.0, 15.0 + body_bob), Vector2(43.0, 17.0), 0.34)
    paint_oval(Rect2(p + Vector2(-18, 13 + body_bob), Vector2(38, 16)), Color(0.02, 0.04, 0.03, 0.18))

    if player_swimming:
        draw_arc(p + Vector2(0.0, 8.0), 23.0 + sin(player_idle_phase * 1.3) * 2.0, 0.0, TAU, 32, Color("#a9dce0", 0.72), 2.5, true)
        draw_arc(p + Vector2(0.0, 8.0), 29.0, 0.0, TAU, 32, Color("#6fb4c4", 0.34), 1.5, true)

    if player_dash_timer > 0.0:
        for trail_index in range(3):
            var trail_start: Vector2 = p - player_dash_direction * (13.0 + float(trail_index) * 8.0)
            draw_line(trail_start, trail_start - player_dash_direction * 14.0, Color(0.84, 0.91, 0.78, 0.30 - float(trail_index) * 0.07), 3.0, true)

    # Pernas com joelhos e botas arredondadas; cada passada alterna o apoio.
    var stride := 4.8 * player_walk_blend
    var left_lift := maxf(0.0, sin(player_walk_phase)) * 2.8 * player_walk_blend
    var right_lift := maxf(0.0, -sin(player_walk_phase)) * 2.8 * player_walk_blend
    var left_hip := p + Vector2(-6.0, 6.0)
    var left_knee := p + Vector2(-7.0 + gait * stride * 0.52, 13.0 - left_lift * 0.35)
    var left_foot := p + Vector2(-9.0 + gait * stride, 20.0 - left_lift)
    var right_hip := p + Vector2(6.0, 6.0)
    var right_knee := p + Vector2(7.0 + opposite_gait * stride * 0.52, 13.0 - right_lift * 0.35)
    var right_foot := p + Vector2(9.0 + opposite_gait * stride, 20.0 - right_lift)
    var trouser_color := Color("#344b52") if not player_swimming else Color("#526d78")
    _draw_player_limb(left_hip, left_knee, left_foot, trouser_color, Color("#202f35"), Color("#789097"), 7.0, 5.8)
    _draw_player_limb(right_hip, right_knee, right_foot, trouser_color.lightened(0.06), Color("#202f35"), Color("#8ba0a2"), 7.0, 5.8)
    paint_oval(Rect2(left_foot + Vector2(-4.0, -2.0), Vector2(10.0, 6.5)), Color("#46352a"))
    paint_oval(Rect2(right_foot + Vector2(-4.0, -2.0), Vector2(10.0, 6.5)), Color("#514033"))
    draw_line(left_foot + Vector2(-1.0, 0.0), left_foot + Vector2(3.0, -0.5), Color("#a47a51", 0.78), 1.2, true)
    draw_line(right_foot + Vector2(-1.0, 0.0), right_foot + Vector2(3.0, -0.5), Color("#b0875c", 0.68), 1.2, true)

    # Braço distante fica atrás do tronco e acompanha a perna oposta.
    var body_center := p + Vector2(body_sway * 0.35, -8.0)
    var far_shoulder := body_center + Vector2(-9.0, -16.0)
    var far_elbow := body_center + Vector2(-13.0 - gait * 2.3, 0.0)
    var far_hand := body_center + Vector2(-12.0 - gait * 3.6, 8.0)
    _draw_player_limb(far_shoulder, far_elbow, far_hand, Color("#a96f4b"), Color("#714b37"), Color("#d2a080"), 6.8, 5.0)

    # Silhueta orgânica: ombros, peito e cintura deixam de ser um polígono rígido.
    draw_colored_polygon(_player_torso_shape(body_center, 1.12), Color("#172f3b"))
    draw_colored_polygon(_player_torso_shape(body_center, 1.0), Color("#31596b"))
    paint_oval(Rect2(body_center + Vector2(-8.5, -21.0), Vector2(15.0, 12.0)), Color("#477181", 0.62))
    paint_oval(Rect2(body_center + Vector2(-10.0, -13.0), Vector2(7.0, 19.0)), Color("#416a78", 0.70))
    paint_oval(Rect2(body_center + Vector2(5.0, -12.0), Vector2(5.0, 18.0)), Color("#1e3f4e", 0.52))

    if is_back:
        # Mochila de couro e costuras nas costas.
        paint_oval(Rect2(body_center + Vector2(-8.0, -18.0), Vector2(16.0, 22.0)), Color("#654832"))
        paint_oval(Rect2(body_center + Vector2(-6.0, -17.0), Vector2(12.0, 17.0)), Color("#98704b"))
        draw_line(body_center + Vector2(-4.0, -15.0), body_center + Vector2(-4.0, -2.0), Color("#d0a475", 0.74), 1.5, true)
    else:
        # Costuras, gola e cinto com pequenas variações de luz.
        draw_line(body_center + Vector2(-8.0, -15.0), body_center + Vector2(-6.0, 1.0), Color("#9bb9bd", 0.58), 1.4, true)
        draw_line(body_center + Vector2(8.0, -14.0), body_center + Vector2(7.0, 1.0), Color("#1d3b49", 0.76), 1.8, true)
        draw_line(body_center + Vector2(-8.0, 2.0), body_center + Vector2(8.0, 2.0), Color("#49382b"), 3.2, true)
        draw_line(body_center + Vector2(-7.0, 1.0), body_center + Vector2(7.0, 1.0), Color("#9b744b", 0.75), 1.1, true)
        draw_rect(Rect2(body_center + Vector2(-1.5, 0.0), Vector2(4.0, 4.0)), Color("#d5b16d"))
        paint_oval(Rect2(body_center + Vector2(-13.0, -1.0), Vector2(6.0, 8.0)), Color("#76513a"))
        draw_line(body_center + Vector2(-12.0, 1.0), body_center + Vector2(-10.0, 3.0), Color("#c08b58"), 1.2, true)

    # Braço próximo, com cotovelo e mão arredondados.
    var near_shoulder := body_center + Vector2(9.0, -16.0)
    var near_elbow := body_center + Vector2(13.0 + gait * 2.3, 0.0)
    var near_hand := body_center + Vector2(12.0 + gait * 3.6, 8.0)
    _draw_player_limb(near_shoulder, near_elbow, near_hand, Color("#bf8966"), Color("#80563f"), Color("#e0ad88"), 7.0, 5.2)
    draw_line(near_shoulder.lerp(near_elbow, 0.60), near_hand, Color("#e0ad88", 0.45), 1.1, true)

    # Pescoço, orelhas e rosto modelados em volumes ovais suaves.
    var head_center := body_center + Vector2(0.0, -26.5 + idle_breath * 0.22)
    paint_oval(Rect2(head_center + Vector2(-4.5, 5.0), Vector2(9.0, 8.0)), Color("#80563f"))
    paint_oval(Rect2(head_center + Vector2(-3.8, 3.7), Vector2(7.6, 7.0)), Color("#c08a65"))
    draw_circle(head_center + Vector2(-7.2, 0.0), 3.0, Color("#a96f4b"))
    draw_circle(head_center + Vector2(7.2, 0.0), 3.0, Color("#a96f4b"))
    paint_oval(Rect2(head_center + Vector2(-8.2, -10.0), Vector2(16.4, 19.0)), Color("#a96f4b"))
    paint_oval(Rect2(head_center + Vector2(-7.0, -9.0), Vector2(14.0, 16.5)), Color("#d5a17b"))
    paint_oval(Rect2(head_center + Vector2(-5.0, -8.0), Vector2(5.0, 12.0)), Color("#e6b58f", 0.62))

    # Cabelo em massas curvas em vez de recortes poligonais.
    paint_oval(Rect2(head_center + Vector2(-9.2, -11.0), Vector2(18.4, 10.5)), Color("#403027"))
    paint_oval(Rect2(head_center + Vector2(-7.8, -11.5), Vector2(8.0, 5.5)), Color("#654838"))
    paint_oval(Rect2(head_center + Vector2(3.0, -9.0), Vector2(6.0, 8.0)), Color("#49372c"))
    if is_back:
        paint_oval(Rect2(head_center + Vector2(-8.5, -5.0), Vector2(17.0, 12.0)), Color("#49372c"))
        draw_line(head_center + Vector2(-5.0, -8.0), head_center + Vector2(4.0, -9.0), Color("#896448", 0.72), 1.3, true)
    elif is_side:
        draw_circle(head_center + Vector2(side_sign * 3.6, -0.2), 1.25, Color("#30251f"))
        draw_circle(head_center + Vector2(side_sign * 8.0, 2.0), 1.1, Color("#d5a17b"))
    else:
        if is_front:
            draw_circle(head_center + Vector2(-3.0, 1.0), 1.15, Color("#30251f"))
            draw_circle(head_center + Vector2(3.0, 1.0), 1.15, Color("#30251f"))
        else:
            draw_circle(head_center + Vector2(-2.5, 1.0), 1.0, Color("#30251f"))

    # Reflexos discretos e animação de ferramenta preservada.
    draw_line(head_center + Vector2(-5.5, -7.0), head_center + Vector2(-2.5, -8.0), Color("#e6bd98", 0.64), 1.1, true)
    if tool_swing_timer > 0.0:
        var swing_alpha: float = clampf(tool_swing_timer / 0.20, 0.0, 1.0)
        var swing_center: Vector2 = p + player_facing * 22.0 + Vector2(0.0, -10.0)
        var facing_angle: float = player_facing.angle()
        draw_arc(swing_center, 22.0, facing_angle - 0.72, facing_angle + 0.72, 20, Color(0.96, 0.86, 0.63, swing_alpha), 3.0, true)


func _draw_player_limb(start: Vector2, joint: Vector2, finish: Vector2, base_color: Color, shadow_color: Color, highlight_color: Color, upper_width: float, lower_width: float) -> void:
    draw_line(start, joint, shadow_color, upper_width + 2.0, true)
    draw_line(joint, finish, shadow_color, lower_width + 2.0, true)
    draw_line(start, joint, base_color, upper_width, true)
    draw_line(joint, finish, base_color.darkened(0.04), lower_width, true)
    draw_circle(start, upper_width * 0.5, base_color)
    draw_circle(joint, lower_width * 0.58, base_color)
    draw_circle(finish, lower_width * 0.48, base_color)
    draw_line(start.lerp(joint, 0.18), start.lerp(joint, 0.70), highlight_color, 1.1, true)


func _player_torso_shape(center: Vector2, scale_factor: float = 1.0) -> PackedVector2Array:
    var points := PackedVector2Array()
    var s := scale_factor
    points.append_array(_bezier_curve_points(
        center + Vector2(-6.0, -23.0) * s,
        center + Vector2(-1.0, -26.0) * s,
        center + Vector2(8.0, -25.0) * s,
        center + Vector2(12.0, -17.0) * s
    ))
    points.append_array(_bezier_curve_points(
        center + Vector2(12.0, -17.0) * s,
        center + Vector2(15.0, -11.0) * s,
        center + Vector2(13.0, -4.0) * s,
        center + Vector2(10.0, 2.0) * s
    ))
    points.append_array(_bezier_curve_points(
        center + Vector2(10.0, 2.0) * s,
        center + Vector2(8.0, 8.0) * s,
        center + Vector2(5.0, 11.0) * s,
        center + Vector2(0.0, 12.0) * s
    ))
    points.append_array(_bezier_curve_points(
        center + Vector2(0.0, 12.0) * s,
        center + Vector2(-5.0, 12.0) * s,
        center + Vector2(-9.0, 8.0) * s,
        center + Vector2(-10.0, 2.0) * s
    ))
    points.append_array(_bezier_curve_points(
        center + Vector2(-10.0, 2.0) * s,
        center + Vector2(-14.0, -5.0) * s,
        center + Vector2(-14.0, -12.0) * s,
        center + Vector2(-11.0, -17.0) * s
    ))
    points.append_array(_bezier_curve_points(
        center + Vector2(-11.0, -17.0) * s,
        center + Vector2(-9.0, -22.0) * s,
        center + Vector2(-3.0, -25.0) * s,
        center + Vector2(-6.0, -23.0) * s
    ))
    return points


func _bezier_curve_points(start: Vector2, control_a: Vector2, control_b: Vector2, finish: Vector2, segments: int = 6) -> PackedVector2Array:
    var result := PackedVector2Array()
    for index in range(segments + 1):
        var t := float(index) / float(segments)
        var inverse_t := 1.0 - t
        var point := inverse_t * inverse_t * inverse_t * start
        point += 3.0 * inverse_t * inverse_t * t * control_a
        point += 3.0 * inverse_t * t * t * control_b
        point += t * t * t * finish
        result.append(point)
    return result

func _draw_touch_controls() -> void:
    # O joystick e os botoes vivem no CanvasLayer MobileControls, com multitoque e safe area.
    _draw_hotbar()

func _draw_stick(p: Vector2) -> void:
    draw_line(p + Vector2(-7, 3), p + Vector2(7, -3), Color("#68452d"), 4.0, true)
    draw_line(p + Vector2(-4, 2), p + Vector2(5, -2), Color("#b58a59"), 1.4, true)

func _draw_small_rock(p: Vector2) -> void:
    _draw_contact_shadow(p + Vector2(2.0, 5.0), Vector2(23.0, 9.0), 0.25)
    draw_colored_polygon(PackedVector2Array([p + Vector2(-7, 2), p + Vector2(-4, -4), p + Vector2(2, -6), p + Vector2(8, -1), p + Vector2(6, 5), p + Vector2(-3, 6)]), Color("#929b91"))
    draw_line(p + Vector2(-3, -2), p + Vector2(2, -4), Color("#d0d3c7"), 1.5, true)

func _draw_log_drop(p: Vector2) -> void:
    _draw_contact_shadow(p + Vector2(1.0, 5.0), Vector2(32.0, 10.0), 0.22)
    draw_line(p + Vector2(-13, 0), p + Vector2(13, 0), Color("#68452d"), 8.0, true)
    draw_line(p + Vector2(-13, 0), p + Vector2(13, 0), Color("#a87849"), 5.0, true)
    draw_circle(p + Vector2(-13, 0), 4.0, Color("#d3a16b"))

func _draw_tree(p: Vector2) -> void:
    # Sombra projetada para baixo-direita reforça a altura da copa.
    _draw_contact_shadow(p + Vector2(7.0, 8.0), Vector2(82.0, 27.0), 0.30)
    # Varia carvalho, pinheiro e árvore jovem; a posição mantém a ordenação Y.
    var variant := absi(roundi(p.x + p.y)) % 3
    _draw_atlas_sprite(p, Vector2(float(variant) * ATLAS_CELL, 0), Vector2(112, 126), Vector2(0, -8))
    # Pinceladas de luz acompanham a copa e reforçam a leitura de volume.
    draw_line(p + Vector2(-31, -36), p + Vector2(-19, -53), Color("#d4e0a0", 0.38), 3.0, true)
    draw_line(p + Vector2(-19, -53), p + Vector2(-5, -58), Color("#d4e0a0", 0.26), 2.0, true)
    draw_line(p + Vector2(7, -49), p + Vector2(22, -54), Color("#b7ce83", 0.30), 2.5, true)
    draw_line(p + Vector2(-5, -2), p + Vector2(-7, -37), Color("#d1b18a", 0.30), 2.0, true)

func _draw_bush(p: Vector2) -> void:
    _draw_atlas_sprite(p, Vector2(768, 0), Vector2(78, 66), Vector2(0, -3))

func _draw_rock(p: Vector2) -> void:
    _draw_contact_shadow(p + Vector2(5.0, 8.0), Vector2(58.0, 20.0), 0.34)
    _draw_atlas_sprite(p, Vector2(0, 256), Vector2(68, 56), Vector2(0, -3))
    # Faceta sombreada e brilho mineral na aresta superior.
    draw_colored_polygon(PackedVector2Array([
        p + Vector2(-2, -16), p + Vector2(12, -14), p + Vector2(23, -2),
        p + Vector2(16, 7), p + Vector2(4, 4)
    ]), Color("#414c49", 0.18))
    draw_line(p + Vector2(-17, -5), p + Vector2(-7, -17), Color("#eef0df", 0.42), 2.2, true)
    draw_line(p + Vector2(-7, -17), p + Vector2(6, -19), Color("#eef0df", 0.30), 1.8, true)
    draw_line(p + Vector2(-12, 2), p + Vector2(2, 6), Color("#d5ded0", 0.18), 1.2, true)


func _ore_tint(ore_id: StringName) -> Color:
    match ore_id:
        &"copper_ore":
            return Color("#c77b50")
        &"iron_ore":
            return Color("#a8b3b4")
        &"silver_ore":
            return Color("#d9e1e3")
        &"gold_ore":
            return Color("#e5bc54")
        _:
            return Color("#c77b50")


func _draw_ore_vein(center: Vector2, ore_id: StringName) -> void:
    var mineral_color: Color = _ore_tint(ore_id)
    paint_oval(Rect2(center + Vector2(-20, 8), Vector2(40, 12)), Color(0.02, 0.04, 0.03, 0.28))
    draw_colored_polygon(PackedVector2Array([
        center + Vector2(-20, 7), center + Vector2(-16, -8), center + Vector2(-4, -17),
        center + Vector2(11, -15), center + Vector2(21, -3), center + Vector2(18, 9),
        center + Vector2(-4, 14)
    ]), Color("#6e7770"))
    draw_colored_polygon(PackedVector2Array([
        center + Vector2(-14, 4), center + Vector2(-10, -6), center + Vector2(-1, -12),
        center + Vector2(9, -9), center + Vector2(15, 0), center + Vector2(9, 8),
        center + Vector2(-6, 10)
    ]), Color("#8b968c"))
    draw_circle(center + Vector2(-6, -5), 4.0, mineral_color)
    draw_circle(center + Vector2(7, -4), 3.5, mineral_color.lightened(0.16))
    draw_circle(center + Vector2(2, 5), 2.8, mineral_color.darkened(0.12))


func _draw_ore_drop(center: Vector2, ore_id: StringName) -> void:
    var mineral_color: Color = _ore_tint(ore_id)
    draw_colored_polygon(PackedVector2Array([
        center + Vector2(-7, 1), center + Vector2(-3, -6), center + Vector2(3, -8),
        center + Vector2(8, -1), center + Vector2(4, 7), center + Vector2(-4, 6)
    ]), mineral_color)
    draw_line(center + Vector2(-2, -4), center + Vector2(2, -5), Color("#f4e8c9"), 1.2, true)


func _draw_hostile(center: Vector2, enemy: Dictionary) -> void:
    var species: StringName = StringName(str(enemy.get("species", "forest_slime")))
    var body_color: Color = Color("#79b85e")
    if species == &"sand_slime":
        body_color = Color("#d7b15d")
    elif species == &"frost_slime":
        body_color = Color("#80c5d5")
    paint_oval(Rect2(center + Vector2(-19, 9), Vector2(38, 11)), Color(0.02, 0.035, 0.02, 0.32))
    draw_colored_polygon(PackedVector2Array([
        center + Vector2(-17, 7), center + Vector2(-15, -2), center + Vector2(-9, -13),
        center + Vector2(0, -17), center + Vector2(10, -12), center + Vector2(16, 0),
        center + Vector2(17, 7)
    ]), body_color)
    draw_circle(center + Vector2(-5, -2), 2.0, Color("#263126"))
    draw_circle(center + Vector2(6, -2), 2.0, Color("#263126"))
    draw_arc(center + Vector2(0, 3), 4.0, 0.15, 2.95, 12, Color("#36513a"), 1.4)


func _draw_contact_shadow(center: Vector2, shadow_size: Vector2, opacity: float = 0.26) -> void:
    paint_oval(Rect2(center - shadow_size * 0.5, shadow_size), Color(0.025, 0.04, 0.025, opacity))
    draw_arc(center + Vector2(0.0, 1.0), shadow_size.x * 0.43, 0.12, PI - 0.12, 20, Color(0.02, 0.035, 0.02, opacity * 0.42), 1.5, true)


func _draw_atlas_sprite(center: Vector2, source: Vector2, size: Vector2, offset: Vector2 = Vector2.ZERO) -> void:
    var destination := Rect2(center + offset - size * 0.5, size)
    var source_rect := Rect2(source, Vector2(ATLAS_CELL, ATLAS_CELL))
    draw_texture_rect_region(HD_ATLAS, destination, source_rect)

func _current_biome_name() -> String:
    var center_chunk: Vector2i = Vector2i(
        floori(player_position.x / WorldChunkGenerator.CHUNK_SIZE),
        floori(player_position.y / WorldChunkGenerator.CHUNK_SIZE)
    )
    var current_chunk: Dictionary = loaded_chunks.get(center_chunk, {})
    return String(current_chunk.get("biome", "forest"))


func _can_mine_ore(ore_id: StringName) -> bool:
    if not has_pickaxe:
        return false
    if ore_id == &"gold_ore":
        return pickaxe_tier >= 2
    if ore_id == &"iron_ore" or ore_id == &"silver_ore":
        return pickaxe_tier >= 1
    return ore_id == &"copper_ore"


func _handle_player_defeat() -> void:
    if adventure_system != null:
        adventure_system.respawn()
    player_position = Vector2(480.0, 255.0)
    player_velocity = Vector2.ZERO
    hunger = maxf(0.0, hunger - 15.0)
    thirst = maxf(0.0, thirst - 15.0)
    _show_message("Você foi derrotado e voltou ao ponto inicial. Reagrupe-se!")
    _save_game(false)


func _ore_drops_to_data() -> Array[Dictionary]:
    var saved_drops: Array[Dictionary] = []
    for drop in ore_drops:
        var drop_position: Vector2 = drop.get("position", Vector2.ZERO)
        saved_drops.append({"position": [drop_position.x, drop_position.y], "item_id": String(drop.get("item_id", "")), "amount": int(drop.get("amount", 1))})
    return saved_drops


func _load_ore_drops(value: Variant) -> Array[Dictionary]:
    var loaded_drops: Array[Dictionary] = []
    if not value is Array:
        return loaded_drops
    for entry in value:
        if not entry is Dictionary:
            continue
        var coordinates: Array = entry.get("position", [])
        if coordinates.size() < 2:
            continue
        var item_id: StringName = StringName(str(entry.get("item_id", "")))
        var amount: int = int(entry.get("amount", 1))
        if item_id == &"" or amount <= 0:
            continue
        loaded_drops.append({"position": Vector2(float(coordinates[0]), float(coordinates[1])), "item_id": item_id, "amount": amount})
    return loaded_drops


func _update_interaction_hint() -> void:
    var nearest_distance: float = INTERACTION_RANGE + 34.0
    var nearest_position: Vector2 = Vector2.ZERO
    var nearest_label: String = ""

    if building_system != null:
        for tile in building_system.placed_blocks:
            var block_id: StringName = building_system.block_at(tile)
            if block_id != &"door_wood" and block_id != &"workbench" and block_id != &"furnace":
                continue
            var block_position: Vector2 = Vector2(float(tile.x) * 48.0 + 24.0, float(tile.y) * 48.0 + 24.0)
            var block_distance: float = player_position.distance_to(block_position)
            if block_distance < nearest_distance:
                nearest_distance = block_distance
                nearest_position = block_position
                nearest_label = "USAR"

    if adventure_system != null:
        for hostile in adventure_system.hostiles:
            var hostile_position: Vector2 = hostile.get("position", Vector2.ZERO)
            var hostile_distance: float = player_position.distance_to(hostile_position)
            if hostile_distance < nearest_distance:
                nearest_distance = hostile_distance
                nearest_position = hostile_position
                nearest_label = "ATACAR"

    if animal_system != null:
        for animal in animal_system.animals:
            if int(animal.get("products_ready", 0)) <= 0:
                continue
            var animal_position: Vector2 = animal.get("position", Vector2.ZERO)
            var animal_distance: float = player_position.distance_to(animal_position)
            if animal_distance < nearest_distance:
                nearest_distance = animal_distance
                nearest_position = animal_position
                nearest_label = "PEGAR"

    for drop in wood_drops:
        var drop_distance: float = player_position.distance_to(drop)
        if drop_distance < nearest_distance:
            nearest_distance = drop_distance
            nearest_position = drop
            nearest_label = "PEGAR"
    for drop in stone_drops:
        var drop_distance: float = player_position.distance_to(drop)
        if drop_distance < nearest_distance:
            nearest_distance = drop_distance
            nearest_position = drop
            nearest_label = "PEGAR"
    for drop in ore_drops:
        var drop_position: Vector2 = drop.get("position", Vector2.ZERO)
        var drop_distance: float = player_position.distance_to(drop_position)
        if drop_distance < nearest_distance:
            nearest_distance = drop_distance
            nearest_position = drop_position
            nearest_label = "PEGAR"

    for coord in loaded_chunks.keys():
        var chunk: Dictionary = loaded_chunks[coord]
        for tree_position in chunk.get("trees", []):
            var tree_distance: float = player_position.distance_to(tree_position)
            if tree_distance < nearest_distance and _is_target_in_front(tree_position):
                nearest_distance = tree_distance
                nearest_position = tree_position
                nearest_label = "ATACAR"
        for rock_position in chunk.get("rocks", []):
            var rock_distance: float = player_position.distance_to(rock_position)
            if rock_distance < nearest_distance and _is_target_in_front(rock_position):
                nearest_distance = rock_distance
                nearest_position = rock_position
                nearest_label = "ATACAR"
        for bush_position in chunk.get("bushes", []):
            var bush_distance: float = player_position.distance_to(bush_position)
            if bush_distance < nearest_distance:
                nearest_distance = bush_distance
                nearest_position = bush_position
                nearest_label = "PEGAR"
    for pickup_position in wood_drops + stone_drops:
        var pickup_distance: float = player_position.distance_to(pickup_position)
        if pickup_distance < nearest_distance:
            nearest_distance = pickup_distance
            nearest_position = pickup_position
            nearest_label = "PEGAR"

    interaction_hint_position = nearest_position
    interaction_hint_label = nearest_label


func _draw_interaction_hint() -> void:
    if interaction_hint_label.is_empty():
        return
    var pulse: float = 0.5 + sin(float(Time.get_ticks_msec()) * 0.006) * 0.12
    draw_arc(interaction_hint_position + Vector2(0.0, 8.0), 22.0 + pulse * 3.0, 0.0, TAU, 32, Color("#f1d9a0", 0.72), 2.0, true)
    draw_string(
        ThemeDB.fallback_font,
        interaction_hint_position + Vector2(-28.0, -31.0),
        interaction_hint_label,
        HORIZONTAL_ALIGNMENT_CENTER,
        56.0,
        11,
        Color("#fff0c8")
    )


func _spawn_feedback_particles(center: Vector2, particle_color: Color, amount: int = 5, speed: float = 55.0) -> void:
    for particle_index in range(amount):
        var angle: float = rng.randf_range(0.0, TAU)
        var velocity: Vector2 = Vector2.from_angle(angle) * rng.randf_range(speed * 0.30, speed)
        var lifetime: float = rng.randf_range(0.18, 0.38)
        feedback_particles.append({
            "position": center,
            "velocity": velocity,
            "life": lifetime,
            "max_life": lifetime,
            "color": particle_color,
            "radius": rng.randf_range(1.4, 3.1)
        })


func _update_feedback_particles(delta: float) -> void:
    for index in range(feedback_particles.size() - 1, -1, -1):
        var particle: Dictionary = feedback_particles[index]
        var life: float = float(particle.get("life", 0.0)) - delta
        if life <= 0.0:
            feedback_particles.remove_at(index)
            continue
        var particle_position: Vector2 = particle.get("position", Vector2.ZERO)
        var particle_velocity: Vector2 = particle.get("velocity", Vector2.ZERO)
        particle["position"] = particle_position + particle_velocity * delta
        particle["velocity"] = particle_velocity.move_toward(Vector2.ZERO, 90.0 * delta) + Vector2(0.0, -12.0 * delta)
        particle["life"] = life
        feedback_particles[index] = particle


func _draw_feedback_particles() -> void:
    for particle in feedback_particles:
        var life: float = float(particle.get("life", 0.0))
        var max_life: float = maxf(float(particle.get("max_life", 0.1)), 0.01)
        var particle_color: Color = particle.get("color", Color.WHITE)
        var particle_position: Vector2 = particle.get("position", Vector2.ZERO)
        var particle_radius: float = float(particle.get("radius", 2.0)) * (0.55 + life / max_life * 0.45)
        particle_color.a *= clampf(life / max_life, 0.0, 1.0)
        draw_circle(particle_position, particle_radius, particle_color)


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

func _draw_hud() -> void:
    # Painel superior de sobrevivencia: compacto para telas de celular.
    draw_rect(Rect2(20, 18, 300, 145), Color(0.035, 0.065, 0.045, 0.82))
    draw_rect(Rect2(20, 18, 300, 145), Color("#c8b98f"), false, 2.0)
    draw_string(ThemeDB.fallback_font, Vector2(36, 44), "WILD FRONTIER", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#f4e8c9"))
    draw_string(ThemeDB.fallback_font, Vector2(36, 67), "DIA " + str(day_number) + "  •  " + _day_phase_name(), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#d8d0b5"))

    var health_ratio: float = 1.0
    if adventure_system != null:
        health_ratio = clampf(adventure_system.player_health / adventure_system.max_health, 0.0, 1.0)
    draw_string(ThemeDB.fallback_font, Vector2(36, 91), "VIDA", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#f0dfbd"))
    draw_rect(Rect2(92, 80, 205, 12), Color("#252d25"))
    draw_rect(Rect2(92, 80, 205 * health_ratio, 12), Color("#bd5148"))
    draw_string(ThemeDB.fallback_font, Vector2(36, 114), "FOME", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#f0dfbd"))
    draw_rect(Rect2(92, 103, 205, 12), Color("#252d25"))
    draw_rect(Rect2(92, 103, 205 * hunger / 100.0, 12), Color("#d69b4c"))
    draw_string(ThemeDB.fallback_font, Vector2(36, 137), "SEDE", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#f0dfbd"))
    draw_rect(Rect2(92, 126, 205, 12), Color("#252d25"))
    draw_rect(Rect2(92, 126, 205 * thirst / 100.0, 12), Color("#62a9c5"))

    # Recursos ficam no canto superior direito, sem cobrir os controles touch.
    draw_rect(Rect2(735, 18, 205, 66), Color(0.035, 0.065, 0.045, 0.82))
    draw_rect(Rect2(735, 18, 205, 66), Color("#c8b98f"), false, 2.0)
    draw_string(ThemeDB.fallback_font, Vector2(750, 43), "MADEIRA: " + str(wood), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#e4bd8c"))
    draw_string(ThemeDB.fallback_font, Vector2(750, 68), "PEDRA: " + str(stone), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#d4ddd0"))

    if player_swimming:
        draw_string(ThemeDB.fallback_font, Vector2(350.0, 34.0), "FÔLEGO", HORIZONTAL_ALIGNMENT_CENTER, 90.0, 12, Color("#e3f5f2"))
        draw_rect(Rect2(397.0, 24.0, 125.0, 11.0), Color("#203b42", 0.88))
        draw_rect(Rect2(397.0, 24.0, 125.0 * swim_breath / 100.0, 11.0), Color("#72c8d0"))
    if inventory_open:
        _draw_inventory_panel()
    if construction_mode:
        _draw_build_menu()
    if crafting_menu_open:
        _draw_crafting_menu()

    if message_time > 0.0 and message != "":
        var message_width := minf(620.0, maxf(260.0, float(message.length()) * 9.0 + 36.0))
        var message_rect := Rect2((WORLD_SIZE.x - message_width) * 0.5, 145, message_width, 42)
        draw_rect(message_rect, Color(0.035, 0.055, 0.035, 0.88))
        draw_rect(message_rect, Color("#d8c69b"), false, 2.0)
        draw_string(ThemeDB.fallback_font, Vector2(message_rect.position.x + 16, 172), message, HORIZONTAL_ALIGNMENT_LEFT, message_width - 28, 15, Color("#fff4d7"))

