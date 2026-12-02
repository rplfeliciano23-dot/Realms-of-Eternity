class_name Inventory
extends RefCounted

signal changed()

var slots: int
var stack_size: int
var _items: Dictionary[StringName, int] = {}

func _init(slot_count: int = 20, max_stack: int = 50) -> void:
    slots = maxi(1, slot_count)
    stack_size = maxi(1, max_stack)

func count(item_id: StringName) -> int:
    return int(_items.get(item_id, 0))

func used_slots() -> int:
    var total: int = 0
    for item_id: StringName in _items:
        total += ceili(float(_items[item_id]) / float(stack_size))
    return total

func add(item_id: StringName, amount: int) -> int:
    if amount <= 0 or item_id == &"":
        return 0
    var current: int = count(item_id)
    var room: int = (stack_size - current % stack_size) % stack_size
    room += maxi(0, slots - used_slots()) * stack_size
    var accepted: int = mini(amount, room)
    if accepted > 0:
        _items[item_id] = current + accepted
        changed.emit()
    return accepted

func has_all(cost: Dictionary) -> bool:
    for key: Variant in cost:
        if count(StringName(str(key))) < int(cost[key]):
            return false
    return true

func remove_all(cost: Dictionary) -> bool:
    if not has_all(cost):
        return false
    for key: Variant in cost:
        var item_id: StringName = StringName(str(key))
        var left: int = count(item_id) - int(cost[key])
        if left <= 0:
            _items.erase(item_id)
        else:
            _items[item_id] = left
    changed.emit()
    return true

func to_save() -> Dictionary:
    var data: Dictionary = {}
    for item_id: StringName in _items:
        data[String(item_id)] = _items[item_id]
    return {"slots": slots, "stack_size": stack_size, "items": data}

func load_save(data: Dictionary) -> void:
    slots = maxi(1, int(data.get("slots", slots)))
    stack_size = maxi(1, int(data.get("stack_size", stack_size)))
    _items.clear()
    var saved_items: Dictionary = data.get("items", {})
    for key: Variant in saved_items:
        var amount: int = int(saved_items[key])
        if amount > 0:
            _items[StringName(str(key))] = amount
    changed.emit()

func to_dict() -> Dictionary:
    return _items.duplicate()
