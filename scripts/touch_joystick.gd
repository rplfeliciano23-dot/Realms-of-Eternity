extends Control
## Analógico virtual para toque, com área circular e retorno ao centro.
signal direction_changed(direction: Vector2)
var pointer_id := -1
var direction := Vector2.ZERO
var knob_position := Vector2.ZERO
var active := false
var joystick_radius := 68.0

func _ready() -> void:
	custom_minimum_size = Vector2(176, 176)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	knob_position = size * 0.5
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and pointer_id == -1:
			pointer_id = event.index
			active = true
			_update_from_position(event.position)
		elif not event.pressed and event.index == pointer_id:
			_release_pointer()
	elif event is InputEventScreenDrag and event.index == pointer_id:
		_update_from_position(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and pointer_id == -1:
			pointer_id = -2
			active = true
			_update_from_position(event.position)
		elif not event.pressed and pointer_id == -2:
			_release_pointer()
	elif event is InputEventMouseMotion and pointer_id == -2:
		_update_from_position(event.position)

func _update_from_position(point: Vector2) -> void:
	var center := size * 0.5
	var offset := point - center
	if offset.length() > joystick_radius:
		offset = offset.normalized() * joystick_radius
	knob_position = center + offset
	direction = offset / joystick_radius
	direction_changed.emit(direction)
	queue_redraw()

func _release_pointer() -> void:
	pointer_id = -1
	active = false
	direction = Vector2.ZERO
	knob_position = size * 0.5
	direction_changed.emit(Vector2.ZERO)
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	draw_circle(center, joystick_radius + 7.0, Color(0.02, 0.025, 0.03, 0.38))
	draw_circle(center, joystick_radius, Color(0.12, 0.16, 0.18, 0.58))
	draw_arc(center, joystick_radius, 0.0, TAU, 48, Color(0.84, 0.70, 0.42, 0.82), 2.0, true)
	draw_circle(knob_position, 29.0, Color(0.84, 0.70, 0.42, 0.9 if active else 0.72))
	draw_arc(knob_position, 29.0, 0.0, TAU, 32, Color(1.0, 0.93, 0.76, 0.9), 2.0, true)
