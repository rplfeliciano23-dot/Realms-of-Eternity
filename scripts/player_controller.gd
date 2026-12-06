extends CharacterBody2D
class_name PlayerController

@export var max_speed: float = 230.0
@export var acceleration: float = 1050.0
@export var deceleration: float = 1450.0

var touch_direction := Vector2.ZERO
var facing := Vector2.DOWN
var animation_time := 0.0
var body_visual: Node2D

func _ready() -> void:
	_register_input()
	var capsule := CapsuleShape2D.new()
	capsule.radius = 12.0
	capsule.height = 38.0
	var collision := CollisionShape2D.new()
	collision.shape = capsule
	add_child(collision)
	body_visual = Node2D.new()
	body_visual.name = "ProceduralCharacter"
	add_child(body_visual)
	queue_redraw()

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

func _physics_process(delta: float) -> void:
	var keyboard := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var input_direction := touch_direction if touch_direction.length_squared() > 0.001 else keyboard
	input_direction = input_direction.limit_length(1.0)
	var target_velocity := input_direction * max_speed
	var rate := acceleration if input_direction.length_squared() > 0.001 else deceleration
	velocity = velocity.move_toward(target_velocity, rate * delta)
	move_and_slide()
	if velocity.length_squared() > 4.0:
		facing = velocity.normalized()

func _process(delta: float) -> void:
	if velocity.length() > 5.0:
		animation_time += delta * 10.0
	else:
		animation_time = move_toward(animation_time, 0.0, delta * 4.0)
	queue_redraw()

func _draw() -> void:
	var moving := velocity.length() > 5.0
	var stride := sin(animation_time) if moving else 0.0
	var lift := absf(stride) * 2.0
	# Sombra no chão.
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0 + lift * 0.015, 1.0))
	draw_colored_polygon(_ellipse(Vector2.ZERO, 15.0, 5.0), Color(0, 0, 0, 0.28))
	draw_set_transform(Vector2.ZERO)
	# Pernas com balanço alternado.
	draw_line(Vector2(-5, -5), Vector2(-6 - stride * 3.0, 8 + lift), Color("#342b27"), 5.0, true)
	draw_line(Vector2(5, -5), Vector2(6 + stride * 3.0, 8 + lift), Color("#342b27"), 5.0, true)
	# Corpo e cabeça.
	draw_colored_polygon(PackedVector2Array([Vector2(-10, -25), Vector2(10, -25), Vector2(9, -6), Vector2(-9, -6)]), Color("#477b79"))
	draw_circle(Vector2(0, -32), 8.0, Color("#d7ad83"))
	# Pequeno detalhe frontal acompanha a direção.
	var face_offset := facing * 4.0
	draw_circle(Vector2(0, -32) + face_offset, 2.0, Color("#342b27"))

func _ellipse(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(24):
		var angle := TAU * float(i) / 24.0
		points.append(center + Vector2(cos(angle) * rx, sin(angle) * ry))
	return points
