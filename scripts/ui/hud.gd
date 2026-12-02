extends CanvasLayer

var player: Node
var joystick_id := -1
var joystick_vector := Vector2.ZERO
var look_touch_id := -1
var last_look_position := Vector2.ZERO
var status_label: Label
var inventory_label: Label
var message_label: Label
var message_timer := 0.0

func _ready() -> void:
    _build_ui()

func _input(event: InputEvent) -> void:
    var screen_size := get_viewport().get_visible_rect().size
    if event is InputEventScreenTouch:
        if event.pressed:
            if event.position.x < screen_size.x * 0.42 and event.position.y > screen_size.y * 0.48:
                joystick_id = event.index
                _update_joystick(event.position, screen_size)
            elif event.position.x >= screen_size.x * 0.42:
                look_touch_id = event.index
                last_look_position = event.position
        else:
            if event.index == joystick_id:
                joystick_id = -1
                joystick_vector = Vector2.ZERO
            if event.index == look_touch_id:
                look_touch_id = -1
    elif event is InputEventScreenDrag:
        if event.index == joystick_id:
            _update_joystick(event.position, screen_size)
        elif event.index == look_touch_id and player:
            var drag_delta: Vector2 = event.position - last_look_position
            player.rotate_camera(drag_delta.x, drag_delta.y)
            last_look_position = event.position
    elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and player:
        player.rotate_camera(event.relative.x, event.relative.y)

func _process(delta: float) -> void:
    if message_timer > 0.0:
        message_timer -= delta
        if message_timer <= 0.0:
            message_label.text = ""

func _update_joystick(position: Vector2, screen_size: Vector2) -> void:
    var center := Vector2(112, screen_size.y - 112)
    joystick_vector = ((position - center) / 65.0).limit_length(1.0)

func get_move_vector() -> Vector2:
    return joystick_vector

func _build_ui() -> void:
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(root)

    status_label = Label.new()
    status_label.position = Vector2(22, 18)
    status_label.add_theme_font_size_override("font_size", 20)
    status_label.add_theme_color_override("font_color", Color.WHITE)
    root.add_child(status_label)

    inventory_label = Label.new()
    inventory_label.position = Vector2(22, 88)
    inventory_label.add_theme_font_size_override("font_size", 17)
    inventory_label.add_theme_color_override("font_color", Color.WHITE)
    root.add_child(inventory_label)

    message_label = Label.new()
    message_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
    message_label.position.y = 64
    message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    message_label.add_theme_font_size_override("font_size", 22)
    message_label.add_theme_color_override("font_color", Color.WHITE)
    root.add_child(message_label)

    var jump_button := _make_button(root, "PULAR", Vector2(-145, -185), Vector2(112, 58))
    jump_button.button_down.connect(func(): Input.action_press("jump"))
    jump_button.button_up.connect(func(): Input.action_release("jump"))

    var collect_button := _make_button(root, "COLETAR", Vector2(-145, -112), Vector2(112, 58))
    collect_button.pressed.connect(_on_collect)

    var craft_button := _make_button(root, "FOGUEIRA", Vector2(-270, -112), Vector2(112, 58))
    craft_button.pressed.connect(_on_craft)
    var save_button := _make_button(root, "SALVAR", Vector2(-270, -185), Vector2(112, 58))
    save_button.pressed.connect(_on_save)

    var hint := Label.new()
    hint.text = "Arraste à esquerda para mover • Arraste à direita para olhar"
    hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    hint.position.y = -26
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint.add_theme_font_size_override("font_size", 13)
    hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
    root.add_child(hint)

    update_status(100, 100, 100, {"Wood": 0, "Stone": 0})

func _make_button(parent: Control, caption: String, button_position: Vector2, button_size: Vector2) -> Button:
    var button := Button.new()
    button.text = caption
    button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
    button.position = button_position
    button.size = button_size
    button.add_theme_font_size_override("font_size", 15)
    button.add_theme_color_override("font_color", Color.WHITE)
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.12, 0.25, 0.19, 0.90)
    style.corner_radius_top_left = 16
    style.corner_radius_top_right = 16
    style.corner_radius_bottom_left = 16
    style.corner_radius_bottom_right = 16
    button.add_theme_stylebox_override("normal", style)
    parent.add_child(button)
    return button

func _on_collect() -> void:
    if player and player.has_method("interact"):
        player.interact()

func update_status(hp: float, food: float, water: float, items: Dictionary) -> void:
    status_label.text = "VIDA  %d    FOME  %d    SEDE  %d" % [roundi(hp), roundi(food), roundi(water)]
    inventory_label.text = "MOCHILA\nMadeira: %d\nPedra: %d" % [items.get("Wood", 0), items.get("Stone", 0)]

func show_message(value: String) -> void:
    message_label.text = value
    message_timer = 2.0

func _on_craft() -> void:
    if player and player.has_method("craft_item"):
        var crafted: bool = player.craft_item(&"campfire")
        show_message("Fogueira fabricada!" if crafted else "Precisa de 5 madeiras e 3 pedras.")

func _on_save() -> void:
    if player and player.has_method("save_progress"):
        var saved: bool = player.save_progress()
        show_message("Progresso salvo!" if saved else "Nao foi possivel salvar.")
