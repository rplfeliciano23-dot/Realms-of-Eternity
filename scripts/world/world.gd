extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player/player_controller.gd")
const HUD_SCRIPT = preload("res://scripts/ui/hud.gd")
const DAY_NIGHT_SCRIPT = preload("res://addons/survival_core/day_night_clock.gd")

func _ready() -> void:
    print("[WILD FRONTIER 3D] Inicializando mundo...")
    randomize()
    _create_environment()
    _create_ground()
    _create_forest()
    _create_resources()
    _create_day_night_clock()

    var player := CharacterBody3D.new()
    player.name = "Player"
    player.set_script(PLAYER_SCRIPT)
    player.position = Vector3(0, 1.1, 5)
    add_child(player)

    var hud := CanvasLayer.new()
    hud.name = "HUD"
    hud.set_script(HUD_SCRIPT)
    add_child(hud)
    player.set("hud", hud)
    hud.set("player", player)
    player.call("load_progress")
    print("[WILD FRONTIER 3D] Mundo, personagem e HUD criados.")

func _create_environment() -> void:
    var world_env := WorldEnvironment.new()
    var env := Environment.new()
    # Fundo de cor sólida para evitar compilação de sky shader na primeira
    # abertura em GPUs móveis mais limitadas.
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.36, 0.55, 0.68, 1.0)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.72, 0.82, 0.92)
    env.ambient_light_energy = 0.65
    world_env.environment = env
    add_child(world_env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -32, 0)
    sun.light_energy = 1.15
    sun.shadow_enabled = false
    add_child(sun)

func _create_ground() -> void:
    var ground := StaticBody3D.new()
    ground.name = "Ground"
    var mesh := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(180, 180)
    mesh.mesh = plane
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.19, 0.34, 0.16)
    material.roughness = 1.0
    mesh.material_override = material
    ground.add_child(mesh)

    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(180, 0.5, 180)
    collision.shape = shape
    collision.position.y = -0.25
    ground.add_child(collision)
    add_child(ground)

func _create_forest() -> void:
    for i in range(22):
        var angle := TAU * float(i) / 22.0
        var radius := randf_range(14.0, 34.0)
        _make_tree(Vector3(cos(angle) * radius, 0, sin(angle) * radius))
    for i in range(12):
        var point := Vector3(randf_range(-48, 48), 0, randf_range(-48, 48))
        if point.length() > 30.0:
            _make_tree(point)

func _make_tree(point: Vector3) -> void:
    var trunk := MeshInstance3D.new()
    var trunk_mesh := CylinderMesh.new()
    trunk_mesh.top_radius = 0.20
    trunk_mesh.bottom_radius = 0.34
    trunk_mesh.height = 3.1
    trunk.mesh = trunk_mesh
    trunk.position = point + Vector3(0, 1.55, 0)
    var bark := StandardMaterial3D.new()
    bark.albedo_color = Color(0.25, 0.14, 0.08)
    trunk.material_override = bark
    add_child(trunk)

    var crown := MeshInstance3D.new()
    var crown_mesh := SphereMesh.new()
    crown_mesh.radius = 1.55
    crown_mesh.height = 2.8
    crown.mesh = crown_mesh
    crown.position = point + Vector3(0, 3.5, 0)
    var leaves := StandardMaterial3D.new()
    leaves.albedo_color = Color(0.08, randf_range(0.24, 0.36), 0.10)
    crown.material_override = leaves
    add_child(crown)

func _create_resources() -> void:
    var positions := [
        Vector3(4, 0.5, 1), Vector3(-5, 0.5, -3),
        Vector3(8, 0.5, -7), Vector3(-9, 0.5, 5),
        Vector3(2, 0.5, -12), Vector3(12, 0.5, 8)
    ]
    for index in range(positions.size()):
        var resource := StaticBody3D.new()
        resource.name = "Resource"
        resource.add_to_group("collectible")
        resource.set_meta("resource_type", "Wood" if index % 2 == 0 else "Stone")
        resource.position = positions[index]

        var mesh_instance := MeshInstance3D.new()
        var sphere := SphereMesh.new()
        sphere.radius = 0.48
        sphere.height = 0.8
        mesh_instance.mesh = sphere
        var material := StandardMaterial3D.new()
        material.albedo_color = Color(0.42, 0.22, 0.10) if index % 2 == 0 else Color(0.43, 0.47, 0.50)
        mesh_instance.material_override = material
        resource.add_child(mesh_instance)

        var collision := CollisionShape3D.new()
        var collision_shape := SphereShape3D.new()
        collision_shape.radius = 0.55
        collision.shape = collision_shape
        resource.add_child(collision)
        add_child(resource)

func _create_day_night_clock() -> void:
    var clock: Node = DAY_NIGHT_SCRIPT.new()
    clock.name = "DayNightClock"
    add_child(clock)
    var environment_node: WorldEnvironment = get_node_or_null("WorldEnvironment")
    var sun_node: DirectionalLight3D = get_node_or_null("DirectionalLight3D")
    if environment_node == null or sun_node == null:
        return
    clock.process_mode = Node.PROCESS_MODE_PAUSABLE
    var driver: Node = Node.new()
    driver.name = "DayNightDriver"
    driver.set_script(load("res://scripts/world/day_night_driver.gd"))
    add_child(driver)
