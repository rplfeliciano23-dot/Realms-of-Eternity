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

    # Verifica também a integração da agricultura com a cena real do jogo.
    var main_scene: PackedScene = load("res://scenes/main.tscn")
    if not _check(main_scene != null, "carregamento da cena principal para teste de fazenda"):
        return
    var world: Node2D = main_scene.instantiate()
    root.add_child(world)
    await process_frame
    world.set("player_position", Vector2(480.0, 255.0))
    world.call("_farm_action")
    var integrated_farming: Variant = world.get("farming_system")
    var farm_bag: Variant = world.get("farm_inventory")
    if not _check(integrated_farming.plots.size() == 1, "botao FAZENDA cria canteiro"):
        world.queue_free()
        return
    if not _check(farm_bag.count(&"seed_carrot") == 3, "semente consumida no plantio"):
        world.queue_free()
        return
    var integrated_plot_id := int(integrated_farming.plots.keys()[0])
    if not _check(StringName(str(integrated_farming.plots[integrated_plot_id]["crop_id"])) == &"carrot", "cenoura ligada ao mundo"):
        world.queue_free()
        return
    world.call("_farm_action")
    if not _check(bool(integrated_farming.plots[integrated_plot_id]["watered"]), "botao FAZENDA rega canteiro"):
        world.queue_free()
        return
    world.queue_free()

    print("WILD FRONTIER 2D: smoke tests dos sistemas de sobrevivencia passaram.")
    quit(0)

func _check(condition: bool, label: String) -> bool:
    if not condition:
        push_error("Falha no smoke test: " + label)
        quit(1)
        return false
    return true
