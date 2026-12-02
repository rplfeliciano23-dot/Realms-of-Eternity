extends CharacterBody3D

const STATS_SCRIPT = preload("res://addons/survival_core/survival_stats.gd")
const INVENTORY_SCRIPT = preload("res://addons/survival_core/inventory.gd")
const RECIPE_BOOK_SCRIPT = preload("res://addons/survival_core/recipe_book.gd")

@export var move_speed: float = 5.2
@export var acceleration: float = 16.0
@export var jump_velocity: float = 5.0
@export var mouse_sensitivity: float = 0.003

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var hud: Node
var inventory_system: RefCounted
var recipe_book: RefCounted
var survival_stats: Node
var camera_yaw := 0.0
var camera_pitch := -0.18

var camera_pivot: Node3D

func _ready() -> void:
    add_to_group("player")
    survival_stats = STATS_SCRIPT.new()
    survival_stats.name = "SurvivalStats"
    add_child(survival_stats)
    inventory_system = INVENTORY_SCRIPT.new(24, 50)
    recipe_book = RECIPE_BOOK_SCRIPT.new()
    recipe_book.add_recipe(&"campfire", {&"wood": 5, &"stone": 3})
    var collision := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.38
    capsule.height = 1.8
    collision.shape = capsule
    collision.position.y = 0.9
    add_child(collision)

    var body := MeshInstance3D.new()
    var body_mesh := CapsuleMesh.new()
    body_mesh.radius = 0.38
    body_mesh.height = 1.8
    body.mesh = body_mesh
    body.position.y = 0.9
    var body_material := StandardMaterial3D.new()
    body_material.albedo_color = Color(0.20, 0.34, 0.52)
    body.material_override = body_material
    add_child(body)

    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.28
    head_mesh.height = 0.56
    head.mesh = head_mesh
    head.position.y = 1.85
    var head_material := StandardMaterial3D.new()
    head_material.albedo_color = Color(0.78, 0.59, 0.42)
    head.material_override = head_material
    add_child(head)

    camera_pivot = Node3D.new()
    camera_pivot.name = "CameraPivot"
    camera_pivot.position = Vector3(0, 1.55, 0)
    add_child(camera_pivot)

    var camera := Camera3D.new()
    camera.name = "ThirdPersonCamera"
    camera.position = Vector3(0, 1.1, 5.8)
    camera.fov = 72.0
    camera.near = 0.05
    camera.far = 250.0
    camera_pivot.add_child(camera)
    camera.look_at(Vector3(0, 0, 0), Vector3.UP)
    camera.make_current()
    camera_pivot.rotation = Vector3(camera_pitch, camera_yaw, 0)

func _physics_process(delta: float) -> void:
    var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    if hud and hud.has_method("get_move_vector"):
        var touch_vector: Vector2 = hud.get_move_vector()
        if touch_vector.length() > 0.12:
            input_vector = touch_vector

    var forward := -camera_pivot.global_basis.z
    var right := camera_pivot.global_basis.x
    forward.y = 0
    right.y = 0
    forward = forward.normalized()
    right = right.normalized()
    var direction := (right * input_vector.x + forward * -input_vector.y).normalized()

    if direction.length() > 0.05:
        velocity.x = move_toward(velocity.x, direction.x * move_speed, acceleration * delta)
        velocity.z = move_toward(velocity.z, direction.z * move_speed, acceleration * delta)
        rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 10.0 * delta)
    else:
        velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
        velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)

    if not is_on_floor():
        velocity.y -= gravity * delta
    elif Input.is_action_just_pressed("jump"):
        velocity.y = jump_velocity

    move_and_slide()
    if hud and hud.has_method("update_status") and survival_stats:
        hud.update_status(survival_stats.health, survival_stats.hunger, survival_stats.thirst, _inventory_for_hud())

func rotate_camera(delta_x: float, delta_y: float) -> void:
    camera_yaw -= delta_x * mouse_sensitivity
    camera_pitch = clampf(camera_pitch - delta_y * mouse_sensitivity, -0.75, 0.25)
    camera_pivot.rotation = Vector3(camera_pitch, camera_yaw, 0)

func interact() -> void:
    var nearest: Node3D
    var best_distance := 3.2
    for item in get_tree().get_nodes_in_group("collectible"):
        if not is_instance_valid(item):
            continue
        var distance := global_position.distance_to(item.global_position)
        if distance < best_distance:
            best_distance = distance
            nearest = item
    if nearest:
        var kind := str(nearest.get_meta("resource_type", "Wood"))
        var item_id: StringName = &"wood" if kind == "Wood" else &"stone"
        inventory_system.add(item_id, 1)
        nearest.queue_free()
        if hud and hud.has_method("show_message"):
            hud.show_message("+1 " + kind)

func _inventory_for_hud() -> Dictionary:
    return {
        "Wood": inventory_system.count(&"wood"),
        "Stone": inventory_system.count(&"stone")
    }
