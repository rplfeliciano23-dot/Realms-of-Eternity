extends CharacterBody2D
## Controlador do personagem: aceleração, desaceleração, colisão e resposta tátil.
## A arte original é um retrato estático; o corpo recebe animação procedural
## de passos, inclinação e sombra até existir uma folha de sprites de caminhada.
const BASE_SPEED := 160.0
const AGILITY_BONUS := 4.0
const ACCELERATION := 1050.0
const FRICTION := 1450.0
const WALK_BOB := 2.2
var speed := 180.0
var touch_direction := Vector2.ZERO
var facing_direction := Vector2.DOWN
var visual_root: Node2D
var character_sprite: Sprite2D
var shadow: Polygon2D
var animation_clock := 0.0

func _ready() -> void:
	_ensure_input()
	var agility := 5
	if not GameState.active_character.is_empty():
		agility = int(GameState.active_character.get("agilidade", 5))
	speed = BASE_SPEED + agility * AGILITY_BONUS
	_build_visual()

func _ensure_input() -> void:
	_add_key_action("move_left", [KEY_A, KEY_LEFT])
	_add_key_action("move_right", [KEY_D, KEY_RIGHT])
	_add_key_action("move_up", [KEY_W, KEY_UP])
	_add_key_action("move_down", [KEY_S, KEY_DOWN])
	_add_key_action("interact", [KEY_E])
	_add_key_action("journal", [KEY_J])
	_add_key_action("switch_target", [KEY_TAB])
	_add_key_action("inventory", [KEY_I])

func _add_key_action(action_name: String, keys: Array) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for key in keys:
		var already := false
		for event in InputMap.action_get_events(action_name):
			if event is InputEventKey and event.keycode == key:
				already = true
		if not already:
			var ev := InputEventKey.new()
			ev.keycode = key
			ev.physical_keycode = key
			InputMap.action_add_event(action_name, ev)

func set_touch_direction(value: Vector2) -> void:
	touch_direction = value.limit_length(1.0)

func face_toward(world_position: Vector2) -> void:
	var horizontal := world_position.x - global_position.x
	if character_sprite != null and absf(horizontal) > 3.0:
		character_sprite.flip_h = horizontal < 0.0

func play_action(action_name: String) -> void:
	if visual_root == null:
		return
	var squash := Vector2(0.94, 1.07) if action_name == "gather" else Vector2(1.04, 0.96)
	var tween := create_tween()
	tween.tween_property(visual_root, "scale", squash, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(visual_root, "scale", Vector2.ONE, 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _build_visual() -> void:
	shadow = Polygon2D.new()
	var points := PackedVector2Array()
	for i in range(24):
		var angle := TAU * float(i) / 24.0
		points.append(Vector2(cos(angle) * 13.0, sin(angle) * 4.2))
	shadow.polygon = points
	shadow.color = Color(0.035, 0.025, 0.02, 0.34)
	shadow.position = Vector2(0, -1)
	add_child(shadow)
	visual_root = Node2D.new()
	visual_root.name = "AnimatedVisual"
	add_child(visual_root)
	var race := String(GameState.active_character.get("race", "Humano"))
	var asset := "player_elf.png" if race == "Elfo" else "player_human.png"
	var art := ArtPack.texture(asset)
	if art != null:
		character_sprite = Sprite2D.new()
		character_sprite.name = "CharacterArt"
		character_sprite.texture = art
		character_sprite.centered = false
		character_sprite.offset = Vector2(-art.get_width() * 0.5, -art.get_height())
		character_sprite.scale = Vector2.ONE * 0.07
		character_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		visual_root.add_child(character_sprite)
	else:
		var body := ColorRect.new()
		body.color = Color("#d7b36a")
		body.size = Vector2(32, 44)
		body.position = Vector2(-16, -44)
		visual_root.add_child(body)

func _physics_process(delta: float) -> void:
	var keyboard_direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var direction := touch_direction if touch_direction.length_squared() > 0.01 else keyboard_direction
	if direction.length_squared() > 1.0:
		direction = direction.normalized()
	var desired_velocity := direction * speed
	var rate := ACCELERATION if direction.length_squared() > 0.001 else FRICTION
	velocity = velocity.move_toward(desired_velocity, rate * delta)
	move_and_slide()
	if velocity.length_squared() > 20.0:
		facing_direction = velocity.normalized()

func _process(delta: float) -> void:
	if visual_root == null:
		return
	var moving := velocity.length() > 8.0
	if moving:
		animation_clock += delta * 11.0
		var step := sin(animation_clock)
		visual_root.position.y = -absf(step) * WALK_BOB
		visual_root.rotation = clampf(velocity.x / maxf(speed, 1.0), -1.0, 1.0) * 0.035
		if character_sprite != null and absf(velocity.x) > 4.0:
			character_sprite.flip_h = velocity.x < 0.0
		if shadow != null:
			shadow.scale = Vector2(1.0 + absf(step) * 0.08, 1.0 - absf(step) * 0.06)
	else:
		visual_root.position.y = move_toward(visual_root.position.y, 0.0, delta * 10.0)
		visual_root.rotation = move_toward(visual_root.rotation, 0.0, delta * 0.3)
		if shadow != null:
			shadow.scale = shadow.scale.lerp(Vector2.ONE, minf(delta * 8.0, 1.0))
