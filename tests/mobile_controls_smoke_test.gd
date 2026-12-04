extends SceneTree
## Headless tests for Pipalo Lite controls integrated in WILD FRONTIER 2D.

const DEVICE_SCRIPT = preload("res://addons/pipalo_lite/pipalo_device.gd")
const JOYSTICK_SCRIPT = preload("res://addons/pipalo_lite/pipalo_joystick.gd")
const BUTTON_SCRIPT = preload("res://addons/pipalo_lite/pipalo_button.gd")
const SAFE_AREA_SCRIPT = preload("res://addons/pipalo_lite/pipalo_safe_area.gd")

var failures: Array[String] = []
var checks: int = 0


func _initialize() -> void:
    call_deferred("_run_tests")


func _run_tests() -> void:
    for action_name in [
        "move_left", "move_right", "move_up", "move_down",
        "test_mobile_attack", "test_mobile_collect"
    ]:
        if not InputMap.has_action(action_name):
            InputMap.add_action(action_name)

    var device = DEVICE_SCRIPT.new()
    device.detect_touch_at_start = false
    root.add_child(device)
    device.set_device("touch", "generic")

    var joystick = JOYSTICK_SCRIPT.new()
    joystick.show_when = 0
    joystick.mode = 1
    joystick.radius = 100.0
    joystick.deadzone = 0.2
    joystick.action_left = &"move_left"
    joystick.action_right = &"move_right"
    joystick.action_up = &"move_up"
    joystick.action_down = &"move_down"
    joystick.position = Vector2.ZERO
    joystick.size = Vector2(300.0, 300.0)
    root.add_child(joystick)
    await process_frame
    joystick.set_device(device)
    joystick._reset_center()

    _check(joystick.visible, "joystick appears for touch device")
    _check(joystick.handle(_touch(0, Vector2(100.0, 100.0), true)), "floating joystick captures first touch")
    joystick.handle(_drag(0, Vector2(180.0, 100.0)))
    _check(is_equal_approx(float(joystick.output.x), 0.75), "joystick applies deadzone and analog response")
    _check(Input.is_action_pressed("move_right"), "joystick presses mapped movement action")
    _check(is_equal_approx(Input.get_action_strength("move_right"), 0.75), "joystick sends analog strength")

    var attack_button = BUTTON_SCRIPT.new()
    attack_button.show_when = 0
    attack_button.action = &"test_mobile_attack"
    attack_button.text = "ATACAR"
    attack_button.position = Vector2(350.0, 0.0)
    attack_button.size = Vector2(100.0, 100.0)
    root.add_child(attack_button)
    await process_frame
    attack_button.set_device(device)

    var collect_button = BUTTON_SCRIPT.new()
    collect_button.show_when = 0
    collect_button.action = &"test_mobile_collect"
    collect_button.text = "PEGAR"
    collect_button.position = Vector2(470.0, 0.0)
    collect_button.size = Vector2(100.0, 100.0)
    root.add_child(collect_button)
    await process_frame
    collect_button.set_device(device)

    _check(attack_button.handle(_touch(1, Vector2(400.0, 50.0), true)), "attack touch button captures second finger")
    _check(collect_button.handle(_touch(2, Vector2(520.0, 50.0), true)), "collect touch button captures third finger")
    _check(Input.is_action_pressed("test_mobile_attack"), "attack action held")
    _check(Input.is_action_pressed("test_mobile_collect"), "collect action held simultaneously")
    attack_button.handle(_touch(1, Vector2(400.0, 50.0), false))
    collect_button.handle(_touch(2, Vector2(520.0, 50.0), false))
    _check(not Input.is_action_pressed("test_mobile_attack"), "attack action released when finger lifts")
    _check(not Input.is_action_pressed("test_mobile_collect"), "collect action released when finger lifts")

    joystick.handle(_touch(0, Vector2(180.0, 100.0), false))
    _check(not Input.is_action_pressed("move_right"), "movement action released when joystick finger lifts")

    joystick.handle(_touch(3, Vector2(100.0, 100.0), true))
    joystick.handle(_drag(3, Vector2(180.0, 100.0)))
    device.set_device("keyboard")
    _check(not joystick.visible, "touch joystick hides when player switches to keyboard")
    _check(not Input.is_action_pressed("move_right"), "joystick releases held action when it hides")

    var safe_area = SAFE_AREA_SCRIPT.new()
    safe_area.minimum_margin = 18
    root.add_child(safe_area)
    await process_frame
    _check(safe_area.get_theme_constant("margin_left") >= 18, "safe area keeps minimum margin")

    if failures.is_empty():
        print("WILD FRONTIER 2D: mobile controls passed ", checks, " checks.")
        quit(0)
    else:
        for failure in failures:
            push_error(failure)
        quit(1)


func _check(condition: bool, label: String) -> void:
    checks += 1
    if not condition:
        failures.append("Mobile controls test failed: " + label)


func _touch(index: int, screen_position: Vector2, pressed: bool) -> InputEventScreenTouch:
    var event := InputEventScreenTouch.new()
    event.index = index
    event.position = screen_position
    event.pressed = pressed
    return event


func _drag(index: int, screen_position: Vector2) -> InputEventScreenDrag:
    var event := InputEventScreenDrag.new()
    event.index = index
    event.position = screen_position
    return event
