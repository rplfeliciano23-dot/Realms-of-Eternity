extends CharacterBody2D

@export_category("Movement")
@export var max_speed: float = 230.0
@export var acceleration: float = 1050.0
@export var deceleration: float = 1450.0
@export var turn_response: float = 13.0

var touch_direction := Vector2.ZERO
var facing := Vector2.DOWN
var animation_time := 0.0
var idle_time := 0.0
var facing_angle := PI * 0.5
var speed_readout: Label

func _ready() -> void:
	_register_input()
	var capsule := CapsuleShape2D.new()
	capsule.radius = 12.0
	capsule.height = 28.0
	var collision := CollisionShape2D.new()
	collision.shape = capsule
	collision.position = Vector2(0, -1)
	add_child(collision)
	if has_meta("speed_readout"):
		speed_readout = get_meta("speed_readout") as Label

func _register_input() -> void:
	_add_key_action("move_left", [KEY_A, KEY_LEFT])
	_add_key_action("move_right", [KEY_D, KEY_RIGHT])
	_add_key_action("move_up", [KEY_W, KEY_UP])
	_add_key_action("move_down", [KEY_S, KEY_DOWN])

func _add_key_action(action_name: String, keys: Array) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for keycode in keys:
		var exists := false
		for event in InputMap.action_get_events(action_name):
			if event is InputEventKey and (event.physical_keycode == keycode or event.keycode == keycode):
				exists = true
				break
		if not exists:
			var key_event := InputEventKey.new()
			key_event.keycode = keycode
			key_event.physical_keycode = keycode
			InputMap.action_add_event(action_name, key_event)

func set_touch_direction(direction: Vector2) -> void:
	touch_direction = direction.limit_length(1.0)

func set_speed_readout(label: Label) -> void:
	speed_readout = label

func _physics_process(delta: float) -> void:
	var keyboard := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var input_direction := touch_direction if touch_direction.length_squared() > 0.001 else keyboard
	input_direction = input_direction.limit_length(1.0)
	var target_velocity := input_direction * max_speed
	var rate := acceleration if input_direction.length_squared() > 0.001 else deceleration
	velocity = velocity.move_toward(target_velocity, rate * delta)
	move_and_slide()
	if velocity.length_squared() > 9.0:
		facing = velocity.normalized()
		facing_angle = lerp_angle(facing_angle, facing.angle(), turn_response * delta)

func _process(delta: float) -> void:
	var speed_ratio := clampf(velocity.length() / max_speed, 0.0, 1.0)
	if speed_ratio > 0.035:
		animation_time += delta * lerpf(5.0, 12.5, speed_ratio)
		idle_time = 0.0
	else:
		idle_time += delta
		animation_time = move_toward(animation_time, 0.0, delta * 3.0)
	if is_instance_valid(speed_readout):
		speed_readout.text = "%03d / %03d" % [roundi(velocity.length()), roundi(max_speed)]
	queue_redraw()

func _draw() -> void:
	var speed_ratio := clampf(velocity.length() / max_speed, 0.0, 1.0)
	var moving := speed_ratio > 0.035
	var gait := sin(animation_time)
	var opposite_gait := sin(animation_time + PI)
	var bob := absf(gait) * 2.0 * speed_ratio if moving else sin(idle_time * 2.2) * 0.65
	var torso_y := -18.0 - bob
	var leg_swing := gait * 5.0 * speed_ratio
	var arm_swing := gait * 4.0 * speed_ratio
	var side_lean := clampf(velocity.x / max_speed, -1.0, 1.0) * 1.8

	# Ground shadow: stretches slightly with movement.
	draw_set_transform(Vector2(0, 3), 0.0, Vector2(1.0 + speed_ratio * 0.08, 1.0))
	draw_colored_polygon(_ellipse(Vector2.ZERO, 14.0, 5.0), Color(0, 0, 0, 0.30))
	draw_set_transform(Vector2.ZERO)

	# Legs move in opposite phases, with feet lifting off the ground.
	draw_line(Vector2(-4, -10), Vector2(-5 - leg_swing, -1.0 + absf(gait) * 2.0), Color("#342b27"), 5.0, true)
	draw_line(Vector2(4, -10), Vector2(5 - leg_swing, -1.0 + absf(opposite_gait) * 2.0), Color("#342b27"), 5.0, true)
	draw_line(Vector2(-5 - leg_swing, -1.0 + absf(gait) * 2.0), Vector2(-5 - leg_swing * 1.35, 2.0), Color("#8a6547"), 4.0, true)
	draw_line(Vector2(5 - leg_swing, -1.0 + absf(opposite_gait) * 2.0), Vector2(5 - leg_swing * 1.35, 2.0), Color("#8a6547"), 4.0, true)

	# Arms counter-swing against the legs.
	draw_line(Vector2(-8, torso_y + 3), Vector2(-11 - arm_swing, torso_y + 12), Color("#d7ad83"), 4.0, true)
	draw_line(Vector2(8, torso_y + 3), Vector2(11 - arm_swing, torso_y + 12), Color("#d7ad83"), 4.0, true)

	# Torso, belt and head.
	var torso := PackedVector2Array([
		Vector2(-9 + side_lean, torso_y - 7),
		Vector2(9 + side_lean, torso_y - 7),
		Vector2(8 + side_lean, torso_y + 9),
		Vector2(-8 + side_lean, torso_y + 9)
	])
	draw_colored_polygon(torso, Color("#477b79"))
	draw_line(Vector2(-8 + side_lean, torso_y + 5), Vector2(8 + side_lean, torso_y + 5), Color("#c69a55"), 2.0, true)
	draw_circle(Vector2(side_lean * 0.5, torso_y - 14), 7.5, Color("#d7ad83"))
	draw_arc(Vector2(side_lean * 0.5, torso_y - 14), 7.5, PI, TAU, 18, Color("#5b3828"), 3.0, true)

	# Facing marker makes all eight directions readable in the prototype.
	var look := Vector2(cos(facing_angle), sin(facing_angle))
	draw_line(Vector2(side_lean * 0.5, torso_y - 14) + look * 3.0, Vector2(side_lean * 0.5, torso_y - 14) + look * 7.0, Color("#342b27"), 2.0, true)

func _ellipse(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(24):
		var angle := TAU * float(i) / 24.0
		points.append(center + Vector2(cos(angle) * rx, sin(angle) * ry))
	return points
