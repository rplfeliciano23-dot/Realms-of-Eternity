class_name WFStorageSystem
extends RefCounted
signal storage_changed(storage_id: StringName)
var containers: Dictionary = {}
var _next_id: int = 1
func create_storage(slot_capacity: int = 12, storage_id: StringName = &"") -> StringName:
    var id := storage_id
    if id == &"":
        id = StringName("storage_%d" % _next_id)
        _next_id += 1
    if containers.has(id):
        return id
    containers[id] = {"capacity": maxi(1, slot_capacity), "items": {}}
    storage_changed.emit(id)
    return id
func has_storage(storage_id: StringName) -> bool:
    return containers.has(storage_id)
func count(storage_id: StringName, item_id: StringName) -> int:
    if not containers.has(storage_id):
        return 0
    var items: Dictionary = containers[storage_id].get("items", {})
    return int(items.get(item_id, 0))
func used_slots(storage_id: StringName, stack_size: int = 50) -> int:
    if not containers.has(storage_id):
        return 0
    return _count_slots(containers[storage_id].get("items", {}), stack_size)
func deposit(storage_id: StringName, bag: Inventory, item_id: StringName, amount: int) -> int:
    if not containers.has(storage_id) or bag == null or amount <= 0:
        return 0
    var available := mini(amount, bag.count(item_id))
    if available <= 0:
        return 0
    var container: Dictionary = containers[storage_id]
    var items: Dictionary = container.get("items", {}).duplicate()
    var current := int(items.get(item_id, 0))
    var stack_size := maxi(1, bag.stack_size)
    var free_slots := maxi(0, int(container.get("capacity", 1)) - _count_slots(items, stack_size))
    var room := (stack_size - current % stack_size) % stack_size + free_slots * stack_size
    var accepted := mini(available, room)
    if accepted <= 0 or not bag.remove_all({item_id: accepted}):
        return 0
    items[item_id] = current + accepted
    container["items"] = items
    containers[storage_id] = container
    storage_changed.emit(storage_id)
    return accepted
func withdraw(storage_id: StringName, bag: Inventory, item_id: StringName, amount: int) -> int:
    if not containers.has(storage_id) or bag == null or amount <= 0:
        return 0
    var container: Dictionary = containers[storage_id]
    var items: Dictionary = container.get("items", {}).duplicate()
    var available := mini(amount, int(items.get(item_id, 0)))
    if available <= 0:
        return 0
    var accepted := bag.add(item_id, available)
    if accepted <= 0:
        return 0
    var left := int(items[item_id]) - accepted
    if left <= 0:
        items.erase(item_id)
    else:
        items[item_id] = left
    container["items"] = items
    containers[storage_id] = container
    storage_changed.emit(storage_id)
    return accepted
func _count_slots(items: Dictionary, stack_size: int) -> int:
    var used := 0
    for item_id in items:
        used += ceili(float(items[item_id]) / float(maxi(1, stack_size)))
    return used
func to_save() -> Dictionary:
    var saved: Array[Dictionary] = []
    for storage_id in containers:
        var container: Dictionary = containers[storage_id]
        var item_data: Dictionary = {}
        for item_id in container.get("items", {}):
            item_data[String(item_id)] = int(container["items"][item_id])
        saved.append({"id": String(storage_id), "capacity": int(container.get("capacity", 12)), "items": item_data})
    return {"next_id": _next_id, "containers": saved}
func load_save(data: Dictionary) -> void:
    containers.clear()
    _next_id = maxi(1, int(data.get("next_id", 1)))
    for entry in data.get("containers", []):
        if not entry is Dictionary:
            continue
        var id := StringName(str(entry.get("id", "")))
        if id == &"":
            continue
        var items: Dictionary = {}
        var saved_items: Dictionary = entry.get("items", {})
        for key in saved_items:
            var amount := int(saved_items[key])
            if amount > 0:
                items[StringName(str(key))] = amount
        containers[id] = {"capacity": maxi(1, int(entry.get("capacity", 12))), "items": items}
