class_name DayNightClock
extends Node

signal phase_changed(phase: StringName)
signal day_started(day: int)

@export var day_length_sec: float = 600.0
@export_range(0.0, 1.0) var start_time: float = 0.30
var time_of_day: float = 0.30
var day: int = 1
var phase: StringName = &""

func _ready() -> void:
    time_of_day = start_time
    phase = phase_for(time_of_day)

func _process(delta: float) -> void:
    advance(delta)

func advance(delta: float) -> void:
    if day_length_sec <= 0.0:
        return
    time_of_day += delta / day_length_sec
    while time_of_day >= 1.0:
        time_of_day -= 1.0
        day += 1
        day_started.emit(day)
    var next_phase: StringName = phase_for(time_of_day)
    if next_phase != phase:
        phase = next_phase
        phase_changed.emit(phase)

static func phase_for(value: float) -> StringName:
    if value < 0.20:
        return &"night"
    if value < 0.30:
        return &"dawn"
    if value < 0.70:
        return &"day"
    if value < 0.80:
        return &"dusk"
    return &"night"

func light_level() -> float:
    return 0.25 + 0.75 * (0.5 - 0.5 * cos(time_of_day * TAU))

func to_save() -> Dictionary:
    return {"time_of_day": time_of_day, "day": day}

func load_save(data: Dictionary) -> void:
    time_of_day = fposmod(float(data.get("time_of_day", start_time)), 1.0)
    day = maxi(1, int(data.get("day", 1)))
    phase = phase_for(time_of_day)
