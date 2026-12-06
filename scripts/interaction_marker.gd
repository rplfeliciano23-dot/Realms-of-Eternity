extends Node2D
## Indicador de alvo contextual: aro no chão e pequeno marcador superior.
var target: Node2D = null
var pulse := 0.0

func set_target_node(value: Node2D) -> void:
	target = value
	visible = value != null
	if value != null:
		global_position = value.global_position
	queue_redraw()

func set_target_position(value: Vector2) -> void:
	target = null
	global_position = value
	visible = true
	queue_redraw()

func clear_target() -> void:
	target = null
	visible = false
	queue_redraw()

func _process(delta: float) -> void:
	if target != null and is_instance_valid(target):
		global_position = target.global_position
	pulse += delta * 4.0
	queue_redraw()

func _draw() -> void:
	var alpha := 0.65 + 0.25 * sin(pulse)
	var radius := 24.0 + 2.0 * sin(pulse)
	var points := PackedVector2Array()
	for i in range(40):
		var angle := TAU * float(i) / 40.0
		points.append(Vector2(cos(angle) * radius, sin(angle) * radius * 0.34 + 8.0))
	draw_colored_polygon(points, Color(0.84, 0.68, 0.35, 0.10))
	for i in range(points.size()):
		draw_line(points[i], points[(i + 1) % points.size()], Color(0.98, 0.78, 0.36, alpha), 2.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(-5, -30), Vector2(5, -30), Vector2(0, -21)]), Color(0.98, 0.78, 0.36, alpha))
