extends Node

var clock: Variant
var sun: DirectionalLight3D
var world_environment: WorldEnvironment

func _ready() -> void:
    clock = get_parent().get_node_or_null("DayNightClock")
    sun = get_parent().get_node_or_null("DirectionalLight3D")
    world_environment = get_parent().get_node_or_null("WorldEnvironment")

func _process(_delta: float) -> void:
    if clock == null or sun == null or world_environment == null:
        return
    var t: float = float(clock.time_of_day)
    var daylight: float = clampf(sin((t - 0.25) * TAU), 0.08, 1.0)
    sun.rotation_degrees.x = lerpf(-10.0, -170.0, t)
    sun.light_energy = lerpf(0.12, 1.15, daylight)
    sun.light_color = Color(1.0, 0.78, 0.58).lerp(Color(1.0, 0.96, 0.86), daylight)
    var env: Environment = world_environment.environment
    env.ambient_light_energy = lerpf(0.18, 0.72, daylight)
