class_name Gatherable
extends Node3D

signal depleted()

@export var item_id: StringName = &"wood"
@export var hits_required: int = 3
@export var yield_per_hit: int = 1
@export var respawn_seconds: float = 45.0

var hits_left: int = 3
var respawn_left: float = 0.0

func _ready() -> void:
    hits_left = maxi(1, hits_required)

func harvest(bag: Inventory) -> int:
    if hits_left <= 0:
        return 0
    var gained: int = bag.add(item_id, yield_per_hit)
    if gained > 0:
        hits_left -= 1
        if hits_left <= 0:
            respawn_left = respawn_seconds
            depleted.emit()
            visible = false
            set_process(true)
    return gained

func _process(delta: float) -> void:
    if hits_left <= 0:
        respawn_left -= delta
        if respawn_left <= 0.0:
            hits_left = maxi(1, hits_required)
            visible = true

func to_save() -> Dictionary:
    return {"item_id": String(item_id), "hits_left": hits_left, "respawn_left": respawn_left}

func load_save(data: Dictionary) -> void:
    item_id = StringName(str(data.get("item_id", item_id)))
    hits_left = int(data.get("hits_left", hits_required))
    respawn_left = float(data.get("respawn_left", 0.0))
    visible = hits_left > 0
