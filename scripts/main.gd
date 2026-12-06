extends Node2D

const PlayerControllerScript = preload("res://scripts/player_controller.gd")
const TouchJoystickScript = preload("res://scripts/touch_joystick.gd")

var player: CharacterBody2D

func _ready() -> void:
	_build_arena()
	player = PlayerControllerScript.new()
	player.name = "Player"
	player.position = Vector2(640, 360)
	add_child(player)
	_build_mobile_controls()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color("#263b32"))
	for x in range(0, 1281, 64):
		draw_line(Vector2(x, 0), Vector2(x, 720), Color(1, 1, 1, 0.045), 1.0)
	for y in range(0, 721, 64):
		draw_line(Vector2(0, y), Vector2(1280, y), Color(1, 1, 1, 0.045), 1.0)
	draw_rect(Rect2(28, 28, 1224, 664), Color(0, 0, 0, 0), false, 5.0, true)

func _build_arena() -> void:
	_add_wall(Vector2(640, 12), Vector2(1280, 24))
	_add_wall(Vector2(640, 708), Vector2(1280, 24))
	_add_wall(Vector2(12, 360), Vector2(24, 720))
	_add_wall(Vector2(1268, 360), Vector2(24, 720))
	_add_wall(Vector2(430, 300), Vector2(150, 28))
	_add_wall(Vector2(850, 470), Vector2(28, 150))

func _add_wall(at: Vector2, dimensions: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = at
	var collision := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = dimensions
	collision.shape = rectangle
	body.add_child(collision)
	add_child(body)

func _build_mobile_controls() -> void:
	var layer := CanvasLayer.new()
	layer.name = "MobileHUD"
	add_child(layer)

	var joystick := TouchJoystickScript.new()
	joystick.name = "MovementJoystick"
	joystick.anchor_left = 0.025
	joystick.anchor_top = 1.0
	joystick.anchor_right = 0.025
	joystick.anchor_bottom = 1.0
	joystick.offset_left = 0.0
	joystick.offset_top = -210.0
	joystick.offset_right = 188.0
	joystick.offset_bottom = -22.0
	joystick.custom_minimum_size = Vector2(188, 188)
	joystick.direction_changed.connect(Callable(player, "set_touch_direction"))
	layer.add_child(joystick)

	var title := Label.new()
	title.text = "REALMS OF ETERNITY  •  TESTE DE MOVIMENTAÇÃO"
	title.position = Vector2(28, 22)
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("#f0dfb5"))
	layer.add_child(title)

	var help := Label.new()
	help.text = "Use o analógico para caminhar em qualquer direção"
	help.position = Vector2(28, 54)
	help.add_theme_font_size_override("font_size", 15)
	help.add_theme_color_override("font_color", Color("#d4d0bf"))
	layer.add_child(help)

	var speed_label := Label.new()
	speed_label.name = "SpeedReadout"
	speed_label.position = Vector2(1050, 28)
	speed_label.size = Vector2(200, 28)
	speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	speed_label.add_theme_color_override("font_color", Color("#f0dfb5"))
	layer.add_child(speed_label)
	player.set_speed_readout(speed_label)
	player.set_meta("speed_readout", speed_label)
