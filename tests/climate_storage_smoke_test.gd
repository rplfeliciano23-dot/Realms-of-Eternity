extends SceneTree
const INVENTORY_SCRIPT = preload("res://addons/survival_core/inventory.gd")
const CLIMATE_SCRIPT = preload("res://scripts/systems/climate_system.gd")
const STORAGE_SCRIPT = preload("res://scripts/systems/storage_system.gd")
func _initialize() -> void:
    call_deferred("_run_tests")
func _run_tests() -> void:
    var climate = CLIMATE_SCRIPT.new(1234)
    climate.days_per_season = 2
    climate.day = 2
    climate.advance_day()
    if not _check(climate.day == 3 and climate.season() == &"summer", "mudança de estação"):
        return
    var saved_climate: Dictionary = climate.to_save()
    var restored_climate = CLIMATE_SCRIPT.new(99)
    restored_climate.load_save(saved_climate)
    if not _check(restored_climate.day == climate.day and restored_climate.season() == climate.season() and restored_climate.weather == climate.weather, "salvar clima e calendário"):
        return
    if not _check(restored_climate.temperature_for_biome(&"desert") > restored_climate.temperature_for_biome(&"snow"), "temperatura por bioma"):
        return
    var bag = INVENTORY_SCRIPT.new(4, 10)
    bag.add(&"wood", 25)
    var storage = STORAGE_SCRIPT.new()
    var chest: StringName = storage.create_storage(2, &"farm_chest")
    if not _check(storage.deposit(chest, bag, &"wood", 25) == 20, "depósito limitado pela capacidade"):
        return
    if not _check(bag.count(&"wood") == 5 and storage.count(chest, &"wood") == 20, "transferência sem perda de itens"):
        return
    var restored_storage = STORAGE_SCRIPT.new()
    restored_storage.load_save(storage.to_save())
    if not _check(restored_storage.count(chest, &"wood") == 20, "persistência do baú"):
        return
    if not _check(restored_storage.withdraw(chest, bag, &"wood", 12) == 10, "retirada limitada pelo espaço da mochila"):
        return
    if not _check(restored_storage.count(chest, &"wood") == 10 and bag.count(&"wood") == 15, "retirada consistente"):
        return
    print("WILD FRONTIER 2D: smoke tests de clima, estações e armazenamento passaram.")
    quit(0)
func _check(condition: bool, label: String) -> bool:
    if not condition:
        push_error("Falha no smoke test de clima/armazenamento: " + label)
        quit(1)
        return false
    return true
