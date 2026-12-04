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

    print("WILD FRONTIER 2D: smoke tests dos sistemas de sobrevivencia passaram.")
    quit(0)

func _check(condition: bool, label: String) -> bool:
    if not condition:
        push_error("Falha no smoke test: " + label)
        quit(1)
        return false
    return true
