extends Control

signal direction_changed(direction: Vector2)

@export var joystick_radius := 66.0
var knob := Vector2.ZERO
var direction := Vector2.ZERO
var active_pointer := -1

func _ready() -> void:
	custom_minimum_size = Vector2(188, 188)
	mouse_filter = Control.MOUSE_FILTER_STOP
	knob = size * 0.5
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and active_pointer == -1:
			active_pointer = event.index
			_update_stick(event.position)
		elif not event.pressed and event.index == active_pointer:
			_release_stick()
	elif event is InputEventScreenDrag and event.index == active_pointer:
		_update_stick(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and active_pointer == -1:
			active_pointer = -2
			_update_stick(event.position)
		elif not event.pressed and active_pointer == -2:
			_release_stick()
	elif event is InputEventMouseMotion and active_pointer == -2:
		_update_stick(event.position)

func _update_stick(point: Vector2) -> void:
	var offset := point - size * 0.5
	knob = size * 0.5 + offset.limit_length(joystick_radius)
	direction = (knob - size * 0.5) / joystick_radius
	if direction.length() < 0.12:
		direction = Vector2.ZERO
	direction_changed.emit(direction)
	queue_redraw()

func _release_stick() -> void:
	active_pointer = -1
	knob = size * 0.5
	direction = Vector2.ZERO
	direction_changed.emit(Vector2.ZERO)
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	draw_circle(center, joystick_radius + 8.0, Color(0.02, 0.025, 0.025, 0.42))
	draw_circle(center, joystick_radius, Color(0.11, 0.16, 0.15, 0.78))
	draw_arc(center, joystick_radius, 0.0, TAU, 56, Color("#d7b36a"), 2.0, true)
	draw_circle(knob, 27.0, Color("#d7b36a") if active_pointer != -1 else Color("#c6a66c"))
	draw_arc(knob, 27.0, 0.0, TAU, 40, Color("#f4e5bd"), 2.0, true)
