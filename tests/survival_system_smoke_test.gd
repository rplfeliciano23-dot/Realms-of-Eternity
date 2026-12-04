extends SceneTree

func _initialize() -> void:
    call_deferred("_run_tests")

func _run_tests() -> void:
    var bag := Inventory.new(40, 99)
    bag.add(&"seed_carrot", 1)
    bag.add(&"grain", 8)
    bag.add(&"wood", 10)
    bag.add(&"stone", 10)
    bag.add(&"raw_chicken", 1)

    var crop_system := WFFarmingSystem.new()
    var plot_id := crop_system.create_plot(Vector2i(2, 3))
    if not _check(crop_system.plant(plot_id, &"carrot", bag), "plantio de cenoura"):
        return
    for day in range(4):
        crop_system.water(plot_id)
        crop_system.advance_day()
    if not _check(crop_system.is_ready(plot_id), "crescimento da cenoura"):
        return
    if not _check(crop_system.harvest(plot_id, bag), "colheita da cenoura"):
        return
    if not _check(bag.count(&"carrot") == 3, "quantidade colhida"):
        return

    var animal_system := WFAnimalSystem.new()
    var chicken_id := animal_system.add_animal(&"chicken", Vector2(64, 64))
    for day in range(3):
        if not _check(animal_system.feed(chicken_id, bag), "alimentacao da galinha"):
            return
        animal_system.provide_water(chicken_id)
        animal_system.advance_day()
    if not _check(animal_system.collect_product(chicken_id, bag), "coleta de ovo"):
        return
    if not _check(bag.count(&"egg") == 1, "ovo adicionado ao inventario"):
        return

    var pig_id := animal_system.add_animal(&"pig", Vector2(96, 64))
    if not _check(animal_system.butcher(pig_id, bag), "rendimento do porco"):
        return
    if not _check(bag.count(&"raw_pork") == 4, "carne suina"):
        return

    var building_system := WFBuildingSystem.new()
    if not _check(building_system.place(&"fence", Vector2i(4, 4), bag), "colocacao de cerca"):
        return
    if not _check(building_system.remove(Vector2i(4, 4), bag), "remocao de cerca"):
        return
    bag.add(&"wood", 12)
    bag.add(&"stone", 4)
    var shelter_system := WFBuildingSystem.new()
    var shelter_tile := Vector2i(7, 8)
    if not _check(shelter_system.place(&"basic_shelter", shelter_tile, bag), "construcao do primeiro abrigo"):
        return
    if not _check(shelter_system.block_at(shelter_tile) == &"basic_shelter", "abrigo registrado no mundo"):
        return
    var saved_buildings := shelter_system.to_save()
    var restored_buildings := WFBuildingSystem.new()
    restored_buildings.load_save(saved_buildings)
    if not _check(restored_buildings.block_at(shelter_tile) == &"basic_shelter", "persistencia do abrigo"):
        return
    bag.add(&"wood", 5)
    var blueprint_tile := Vector2i(8, 8)
    if not _check(restored_buildings.plan(&"window_wood", blueprint_tile), "marcar projeto de janela"):
        return
    if not _check(not restored_buildings.construct(blueprint_tile, bag), "projeto exige materiais antes da obra"):
        return
    var saved_blueprints := restored_buildings.to_save()
    var loaded_blueprints := WFBuildingSystem.new()
    loaded_blueprints.load_save(saved_blueprints)
    if not _check(loaded_blueprints.blueprints.has(blueprint_tile), "persistencia da planta da casa"):
        return
    bag.add(&"glass", 2)
    if not _check(loaded_blueprints.construct(blueprint_tile, bag), "construir janela após entregar materiais"):
        return
    if not _check(loaded_blueprints.block_at(blueprint_tile) == &"window_wood", "janela concluida na estrutura"):
        return
    bag.add(&"wood", 8)
    var door_test_tile: Vector2i = Vector2i(11, 8)
    if not _check(loaded_blueprints.place(&"door_wood", door_test_tile, bag), "instalar porta interativa"):
        return
    if not _check(loaded_blueprints.toggle_door(door_test_tile), "abrir porta"):
        return
    if not _check(loaded_blueprints.is_door_open(door_test_tile), "porta aberta"):
        return
    var door_save: Dictionary = loaded_blueprints.to_save()
    var restored_door_system := WFBuildingSystem.new()
    restored_door_system.load_save(door_save)
    if not _check(restored_door_system.is_door_open(door_test_tile), "salvar estado da porta"):
        return
    if not _check(restored_door_system.toggle_door(door_test_tile) and not restored_door_system.is_door_open(door_test_tile), "fechar porta após carregar"):
        return

    var wall_tile := Vector2i(9, 8)
    if not _check(loaded_blueprints.plan(&"wall_wood", wall_tile), "planejar parede"):
        return
    if not _check(loaded_blueprints.construct(wall_tile, bag), "construir parede com materiais"):
        return
    var fence_tile := Vector2i(10, 8)
    if not _check(loaded_blueprints.plan(&"fence", fence_tile), "planejar cerca"):
        return
    if not _check(loaded_blueprints.construct(fence_tile, bag), "construir cerca"):
        return

    var cooking_system := WFCookingSystem.new()
    if not _check(cooking_system.cook(&"cooked_chicken", bag, &"campfire"), "cozinhar frango"):
        return
    if not _check(bag.count(&"cooked_chicken") == 1, "comida pronta"):
        return

    var recipes := WFContentCatalog.crafting_recipes()
    if not _check(recipes.size() >= 15, "catalogo de fabricacao"):
        return
    var chunk_generator := WorldChunkGenerator.new()
    var chunk := chunk_generator.generate_chunk(0, 0, 27491)
    if not _check(chunk.has("waterways"), "dados hidrograficos do chunk"):
        return
    if not _check(WFContentCatalog.biomes().size() >= 10, "catalogo de biomas"):
        return

    var adventure := WFAdventureSystem.new(12345)
    var hostile_id: int = adventure.add_enemy(&"forest_slime", Vector2(24.0, 0.0))
    if not _check(hostile_id > 0, "criar criatura hostil"):
        return
    var combat_result: Dictionary = adventure.attack_nearest(Vector2.ZERO, 64.0, 40)
    if not _check(bool(combat_result.get("defeated", false)), "derrotar criatura hostil"):
        return
    if not _check(StringName(str(combat_result.get("drop_id", ""))) == &"gel", "recompensa da criatura"):
        return

    var damage_test := WFAdventureSystem.new(54321)
    damage_test.add_enemy(&"forest_slime", Vector2(25.0, 0.0))
    var starting_health: float = damage_test.player_health
    damage_test.update(0.2, Vector2.ZERO, true, "forest")
    if not _check(damage_test.player_health < starting_health, "criatura causa dano ao jogador"):
        return
    var dash_test := WFAdventureSystem.new(98765)
    dash_test.add_enemy(&"forest_slime", Vector2(25.0, 0.0))
    var dash_health_before: float = dash_test.player_health
    dash_test.update(0.2, Vector2.ZERO, true, "forest", true)
    if not _check(is_equal_approx(dash_test.player_health, dash_health_before), "esquiva evita dano durante o impulso"):
        return

    var saved_adventure: Dictionary = damage_test.to_save()
    var restored_adventure := WFAdventureSystem.new(54321)
    restored_adventure.load_save(saved_adventure)
    if not _check(is_equal_approx(restored_adventure.player_health, damage_test.player_health), "salvar vida do jogador"):
        return
    if not _check(restored_adventure.hostiles.size() == damage_test.hostiles.size(), "salvar criaturas no mundo"):
        return

    var found_ore: bool = false
    for x in range(-12, 13):
        for y in range(-12, 13):
            var ore_chunk: Dictionary = chunk_generator.generate_chunk(x, y, 27491)
            if not ore_chunk.get("ores", []).is_empty():
                found_ore = true
                break
        if found_ore:
            break
    if not _check(found_ore, "geração de veios minerais por bioma"):
        return
    var progression_recipes: Dictionary = WFContentCatalog.crafting_recipes()
    if not _check(progression_recipes.has(&"copper_ingot") and progression_recipes.has(&"gold_sword"), "receitas de mineração e armas"):
        return

    print("WILD FRONTIER 2D: smoke tests de sobrevivência e progressão passaram.")
    quit(0)

func _check(condition: bool, label: String) -> bool:
    if not condition:
        push_error("Falha no smoke test: " + label)
        quit(1)
        return false
    return true
