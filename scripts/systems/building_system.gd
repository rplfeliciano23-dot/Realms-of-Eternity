class_name WFBuildingSystem
extends RefCounted
## Construcao em grade: blocos independentes, custos e remocao recuperavel.

signal block_changed(tile: Vector2i)

var placed_blocks: Dictionary = {}
var blueprints: Dictionary = {}
var open_doors: Dictionary = {}

func plan(block_id: StringName, tile: Vector2i) -> bool:
    if WFContentCatalog.block(block_id).is_empty() or placed_blocks.has(tile) or blueprints.has(tile):
        return false
    blueprints[tile] = block_id
    block_changed.emit(tile)
    return true

func construct(tile: Vector2i, bag: Inventory) -> bool:
    if not blueprints.has(tile):
        return false
    var block_id := StringName(str(blueprints[tile]))
    var cost: Dictionary = WFContentCatalog.block(block_id).get("cost", {})
    if not bag.has_all(cost) or not bag.remove_all(cost):
        return false
    placed_blocks[tile] = block_id
    blueprints.erase(tile)
    block_changed.emit(tile)
    return true

func nearest_blueprint(world_position: Vector2, max_distance: float = 110.0) -> Vector2i:
    var result := Vector2i(2147483647, 2147483647)
    var best := max_distance
    for tile in blueprints:
        var center := Vector2(float(tile.x) * 48.0 + 24.0, float(tile.y) * 48.0 + 24.0)
        var distance := world_position.distance_to(center)
        if distance < best:
            best = distance
            result = tile
    return result

func can_place(block_id: StringName, tile: Vector2i, bag: Inventory) -> bool:
    var block_data := WFContentCatalog.block(block_id)
    if block_data.is_empty() or placed_blocks.has(tile):
        return false
    return bag.has_all(block_data.get("cost", {}))

func place(block_id: StringName, tile: Vector2i, bag: Inventory) -> bool:
    if not can_place(block_id, tile, bag):
        return false
    var block_data := WFContentCatalog.block(block_id)
    if not bag.remove_all(block_data.get("cost", {})):
        return false
    placed_blocks[tile] = block_id
    block_changed.emit(tile)
    return true

func remove(tile: Vector2i, bag: Inventory) -> bool:
    if not placed_blocks.has(tile):
        return false
    var block_id := StringName(str(placed_blocks[tile]))
    var block_data := WFContentCatalog.block(block_id)
    var drop_id := StringName(str(block_data.get("drop", "")))
    if drop_id != &"" and bag.add(drop_id, 1) < 1:
        return false
    placed_blocks.erase(tile)
    open_doors.erase(tile)
    block_changed.emit(tile)
    return true


func is_door_open(tile: Vector2i) -> bool:
    return block_at(tile) == &"door_wood" and bool(open_doors.get(tile, false))


func toggle_door(tile: Vector2i) -> bool:
    if block_at(tile) != &"door_wood":
        return false
    if is_door_open(tile):
        open_doors.erase(tile)
    else:
        open_doors[tile] = true
    block_changed.emit(tile)
    return true

func block_at(tile: Vector2i) -> StringName:
    return StringName(str(placed_blocks.get(tile, "")))

func to_save() -> Dictionary:
    var saved: Array[Dictionary] = []
    for tile in placed_blocks:
        saved.append({"tile": [tile.x, tile.y], "block_id": String(placed_blocks[tile])})
    var saved_blueprints: Array[Dictionary] = []
    for tile in blueprints:
        saved_blueprints.append({"tile": [tile.x, tile.y], "block_id": String(blueprints[tile])})
    var saved_open_doors: Array = []
    for tile in open_doors:
        if block_at(tile) == &"door_wood":
            saved_open_doors.append([tile.x, tile.y])
    return {"blocks": saved, "blueprints": saved_blueprints, "doors_open": saved_open_doors}

func load_save(data: Dictionary) -> void:
    placed_blocks.clear()
    blueprints.clear()
    open_doors.clear()
    for value in data.get("blocks", []):
        if not value is Dictionary:
            continue
        var tile_data: Array = value.get("tile", [0, 0])
        if tile_data.size() < 2:
            continue
        var tile := Vector2i(int(tile_data[0]), int(tile_data[1]))
        var block_id := StringName(str(value.get("block_id", "")))
        if not WFContentCatalog.block(block_id).is_empty():
            placed_blocks[tile] = block_id
    for value in data.get("blueprints", []):
        if not value is Dictionary:
            continue
        var tile_data: Array = value.get("tile", [0, 0])
        if tile_data.size() < 2:
            continue
        var tile := Vector2i(int(tile_data[0]), int(tile_data[1]))
        var block_id := StringName(str(value.get("block_id", "")))
        if not WFContentCatalog.block(block_id).is_empty() and not placed_blocks.has(tile):
            blueprints[tile] = block_id
    for door_value in data.get("doors_open", []):
        if door_value is Array and door_value.size() >= 2:
            var door_tile: Vector2i = Vector2i(int(door_value[0]), int(door_value[1]))
            if block_at(door_tile) == &"door_wood":
                open_doors[door_tile] = true
