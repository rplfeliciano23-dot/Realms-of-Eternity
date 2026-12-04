class_name WFAnimalSystem
extends RefCounted
## Animais de fazenda: alimentacao, agua, produtos, crescimento e reproducao.

signal animal_changed(animal_id: int)
signal animal_removed(animal_id: int)

var animals: Array[Dictionary] = []
var _next_animal_id: int = 1

func add_animal(species: StringName, position: Vector2 = Vector2.ZERO) -> int:
    var species_data := WFContentCatalog.animal(species)
    if species_data.is_empty():
        return -1
    var animal_id := _next_animal_id
    _next_animal_id += 1
    animals.append({
        "id": animal_id,
        "species": species,
        "position": position,
        "age_days": 0,
        "health": 100.0,
        "fed": false,
        "watered": false,
        "product_progress": 0,
        "products_ready": 0
    })
    animal_changed.emit(animal_id)
    return animal_id

func feed(animal_id: int, bag: Inventory) -> bool:
    var index := _find_index(animal_id)
    if index < 0:
        return false
    var animal: Dictionary = animals[index]
    var species_data := WFContentCatalog.animal(StringName(str(animal["species"])))
    for food_id in species_data.get("feed", []):
        var item_id := StringName(str(food_id))
        if bag.remove_all({item_id: 1}):
            animal["fed"] = true
            animals[index] = animal
            animal_changed.emit(animal_id)
            return true
    return false

func provide_water(animal_id: int) -> bool:
    var index := _find_index(animal_id)
    if index < 0:
        return false
    var animal: Dictionary = animals[index]
    animal["watered"] = true
    animals[index] = animal
    animal_changed.emit(animal_id)
    return true

func advance_day() -> void:
    for index in range(animals.size()):
        var animal: Dictionary = animals[index]
        animal["age_days"] = int(animal.get("age_days", 0)) + 1
        var healthy_care := bool(animal.get("fed", false)) and bool(animal.get("watered", false))
        if healthy_care:
            animal["health"] = minf(100.0, float(animal.get("health", 100.0)) + 4.0)
            var species_data := WFContentCatalog.animal(StringName(str(animal["species"])))
            var product_id := StringName(str(species_data.get("product", "")))
            var product_days := int(species_data.get("product_days", 0))
            var mature_days := int(species_data.get("mature_days", 1))
            if product_id != &"" and product_days > 0 and int(animal["age_days"]) >= mature_days:
                animal["product_progress"] = int(animal.get("product_progress", 0)) + 1
                if int(animal["product_progress"]) >= product_days:
                    animal["products_ready"] = int(animal.get("products_ready", 0)) + 1
                    animal["product_progress"] = 0
        else:
            animal["health"] = maxf(0.0, float(animal.get("health", 100.0)) - 8.0)
        animal["fed"] = false
        animal["watered"] = false
        animals[index] = animal
        animal_changed.emit(int(animal["id"]))

func collect_product(animal_id: int, bag: Inventory) -> bool:
    var index := _find_index(animal_id)
    if index < 0:
        return false
    var animal: Dictionary = animals[index]
    if int(animal.get("products_ready", 0)) <= 0:
        return false
    var species_data := WFContentCatalog.animal(StringName(str(animal["species"])))
    var product_id := StringName(str(species_data.get("product", "")))
    if product_id == &"" or bag.add(product_id, 1) < 1:
        return false
    animal["products_ready"] = int(animal["products_ready"]) - 1
    animals[index] = animal
    animal_changed.emit(animal_id)
    return true

func breed(first_id: int, second_id: int, bag: Inventory) -> int:
    var first_index := _find_index(first_id)
    var second_index := _find_index(second_id)
    if first_index < 0 or second_index < 0 or first_index == second_index:
        return -1
    var first: Dictionary = animals[first_index]
    var second: Dictionary = animals[second_index]
    if StringName(str(first["species"])) != StringName(str(second["species"])):
        return -1
    var species := StringName(str(first["species"]))
    var species_data := WFContentCatalog.animal(species)
    var mature_days := int(species_data.get("mature_days", 1))
    if int(first["age_days"]) < mature_days or int(second["age_days"]) < mature_days:
        return -1
    var preferred_feed := StringName(str(species_data.get("feed", [&"hay"])[0]))
    if not bag.remove_all({preferred_feed: 2}):
        return -1
    var average_position: Vector2 = (first["position"] + second["position"]) * 0.5
    return add_animal(species, average_position)

func butcher(animal_id: int, bag: Inventory) -> bool:
    var index := _find_index(animal_id)
    if index < 0:
        return false
    var animal: Dictionary = animals[index]
    var species_data := WFContentCatalog.animal(StringName(str(animal["species"])))
    var outputs: Dictionary = {
        StringName(str(species_data["meat"])): int(species_data.get("meat_yield", 1))
    }
    var byproduct := StringName(str(species_data.get("byproduct", "")))
    var byproduct_amount := int(species_data.get("byproduct_yield", 0))
    if byproduct != &"" and byproduct_amount > 0:
        outputs[byproduct] = byproduct_amount
    var added: Dictionary = {}
    for item_id in outputs:
        var amount := int(outputs[item_id])
        var accepted := bag.add(item_id, amount)
        if accepted < amount:
            if accepted > 0:
                added[item_id] = accepted
            if not added.is_empty():
                bag.remove_all(added)
            return false
        added[item_id] = amount
    animals.remove_at(index)
    animal_removed.emit(animal_id)
    return true

func get_animal(animal_id: int) -> Dictionary:
    var index := _find_index(animal_id)
    if index < 0:
        return {}
    return animals[index].duplicate(true)

func _find_index(animal_id: int) -> int:
    for index in range(animals.size()):
        if int(animals[index].get("id", -1)) == animal_id:
            return index
    return -1

func to_save() -> Dictionary:
    var saved: Array[Dictionary] = []
    for animal in animals:
        var position: Vector2 = animal.get("position", Vector2.ZERO)
        var copy := animal.duplicate(true)
        copy["position"] = [position.x, position.y]
        copy["species"] = String(animal["species"])
        saved.append(copy)
    return {"next_animal_id": _next_animal_id, "animals": saved}

func load_save(data: Dictionary) -> void:
    animals.clear()
    _next_animal_id = maxi(1, int(data.get("next_animal_id", 1)))
    for value in data.get("animals", []):
        if not value is Dictionary:
            continue
        var position_data: Array = value.get("position", [0.0, 0.0])
        var copy: Dictionary = value.duplicate(true)
        copy["position"] = Vector2(
            float(position_data[0]) if position_data.size() > 0 else 0.0,
            float(position_data[1]) if position_data.size() > 1 else 0.0
        )
        copy["species"] = StringName(str(value.get("species", "")))
        animals.append(copy)
        _next_animal_id = maxi(_next_animal_id, int(copy.get("id", 0)) + 1)
