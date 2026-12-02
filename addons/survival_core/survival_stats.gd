class_name SurvivalStats
extends Node

signal need_changed(need: StringName, value: float)
signal died()

@export var max_value: float = 100.0
@export var hunger_per_sec: float = 0.035
@export var thirst_per_sec: float = 0.055
@export var damage_per_sec: float = 1.0
@export var auto_tick: bool = true

var health: float = 100.0
var hunger: float = 100.0
var thirst: float = 100.0
var is_dead: bool = false

func _process(delta: float) -> void:
    if auto_tick:
        tick(delta)

func tick(delta: float) -> void:
    if is_dead:
        return
    set_need(&"hunger", hunger - hunger_per_sec * delta)
    set_need(&"thirst", thirst - thirst_per_sec * delta)
    if hunger <= 0.0 or thirst <= 0.0:
        set_need(&"health", health - damage_per_sec * delta)
    if health <= 0.0 and not is_dead:
        is_dead = true
        died.emit()

func restore(need: StringName, amount: float) -> void:
    match need:
        &"health": set_need(need, health + amount)
        &"hunger": set_need(need, hunger + amount)
        &"thirst": set_need(need, thirst + amount)
        _:
            push_warning("Necessidade desconhecida: %s" % need)

func set_need(need: StringName, value: float) -> void:
    var safe_value: float = clampf(value, 0.0, max_value)
    match need:
        &"health": health = safe_value
        &"hunger": hunger = safe_value
        &"thirst": thirst = safe_value
    need_changed.emit(need, safe_value)

func to_save() -> Dictionary:
    return {"health": health, "hunger": hunger, "thirst": thirst, "is_dead": is_dead}

func load_save(data: Dictionary) -> void:
    health = clampf(float(data.get("health", max_value)), 0.0, max_value)
    hunger = clampf(float(data.get("hunger", max_value)), 0.0, max_value)
    thirst = clampf(float(data.get("thirst", max_value)), 0.0, max_value)
    is_dead = bool(data.get("is_dead", false))
