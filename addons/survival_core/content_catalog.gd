class_name WFContentCatalog
extends RefCounted
## Catalogo central de conteudo original do WILD FRONTIER 2D.
## Os IDs sao estaveis para inventario, receitas e arquivos de salvamento.

const ITEMS := {
    &"wood": {"name": "Madeira", "category": "material", "stack": 99},
    &"dirt": {"name": "Terra", "category": "terrain", "stack": 99},
    &"grass": {"name": "Grama", "category": "farm", "stack": 99},
    &"shell": {"name": "Concha", "category": "material", "stack": 99},
    &"stone": {"name": "Pedra", "category": "material", "stack": 99},
    &"stick": {"name": "Graveto", "category": "material", "stack": 99},
    &"loose_stone": {"name": "Pedrinha", "category": "material", "stack": 99},
    &"fiber": {"name": "Fibra vegetal", "category": "material", "stack": 99},
    &"plant_fiber": {"name": "Fibra de planta", "category": "material", "stack": 99},
    &"clay": {"name": "Argila", "category": "material", "stack": 99},
    &"sand": {"name": "Areia", "category": "material", "stack": 99},
    &"coal": {"name": "Carvao", "category": "material", "stack": 99},
    &"copper_ore": {"name": "Minerio de cobre", "category": "ore", "stack": 99},
    &"iron_ore": {"name": "Minerio de ferro", "category": "ore", "stack": 99},
    &"silver_ore": {"name": "Minerio de prata", "category": "ore", "stack": 99},
    &"gold_ore": {"name": "Minerio de ouro", "category": "ore", "stack": 99},
    &"copper_ingot": {"name": "Barra de cobre", "category": "material", "stack": 99},
    &"iron_ingot": {"name": "Barra de ferro", "category": "material", "stack": 99},
    &"silver_ingot": {"name": "Barra de prata", "category": "material", "stack": 99},
    &"gold_ingot": {"name": "Barra de ouro", "category": "material", "stack": 99},
    &"marble": {"name": "Marmore", "category": "stone", "stack": 99},
    &"granite": {"name": "Granito", "category": "stone", "stack": 99},
    &"limestone": {"name": "Calcario", "category": "stone", "stack": 99},
    &"slate": {"name": "Ardosia", "category": "stone", "stack": 99},
    &"glass": {"name": "Vidro", "category": "material", "stack": 99},
    &"brick": {"name": "Tijolo", "category": "material", "stack": 99},
    &"leather": {"name": "Couro", "category": "material", "stack": 99},
    &"feather": {"name": "Pena", "category": "material", "stack": 99},
    &"wool": {"name": "La", "category": "material", "stack": 99},
    &"egg": {"name": "Ovo", "category": "food", "stack": 50, "hunger": 8},
    &"duck_egg": {"name": "Ovo de pato", "category": "food", "stack": 50, "hunger": 9},
    &"milk": {"name": "Leite", "category": "food", "stack": 20, "hunger": 5, "thirst": 8},
    &"raw_chicken": {"name": "Frango cru", "category": "food_raw", "stack": 30},
    &"raw_beef": {"name": "Carne bovina crua", "category": "food_raw", "stack": 30},
    &"raw_pork": {"name": "Carne suina crua", "category": "food_raw", "stack": 30},
    &"raw_mutton": {"name": "Carne de cordeiro crua", "category": "food_raw", "stack": 30},
    &"raw_fish": {"name": "Peixe cru", "category": "food_raw", "stack": 30},
    &"bacon": {"name": "Bacon", "category": "food", "stack": 30, "hunger": 24},
    &"sausage": {"name": "Linguica", "category": "food", "stack": 30, "hunger": 26},
    &"cooked_chicken": {"name": "Frango assado", "category": "food", "stack": 30, "hunger": 25},
    &"steak": {"name": "Bife grelhado", "category": "food", "stack": 30, "hunger": 30},
    &"cooked_fish": {"name": "Peixe assado", "category": "food", "stack": 30, "hunger": 22},
    &"bread": {"name": "Pao", "category": "food", "stack": 30, "hunger": 20},
    &"flour": {"name": "Farinha", "category": "ingredient", "stack": 50},
    &"cheese": {"name": "Queijo", "category": "food", "stack": 30, "hunger": 18},
    &"butter": {"name": "Manteiga", "category": "ingredient", "stack": 30},
    &"salad": {"name": "Salada", "category": "food", "stack": 30, "hunger": 18},
    &"vegetable_soup": {"name": "Sopa de legumes", "category": "food", "stack": 20, "hunger": 32, "thirst": 10},
    &"omelet": {"name": "Omelete", "category": "food", "stack": 30, "hunger": 22},
    &"berry": {"name": "Fruta silvestre", "category": "food", "stack": 50, "hunger": 5, "thirst": 3},
    &"apple": {"name": "Maca", "category": "food", "stack": 50, "hunger": 8},
    &"strawberry": {"name": "Morango", "category": "food", "stack": 50, "hunger": 6},
    &"carrot": {"name": "Cenoura", "category": "food", "stack": 50, "hunger": 7},
    &"potato": {"name": "Batata", "category": "food", "stack": 50, "hunger": 7},
    &"lettuce": {"name": "Alface", "category": "food", "stack": 50, "hunger": 4},
    &"tomato": {"name": "Tomate", "category": "food", "stack": 50, "hunger": 5},
    &"onion": {"name": "Cebola", "category": "food", "stack": 50, "hunger": 4},
    &"pumpkin": {"name": "Abobora", "category": "food", "stack": 30, "hunger": 12},
    &"corn": {"name": "Milho", "category": "food", "stack": 50, "hunger": 8},
    &"wheat": {"name": "Trigo", "category": "ingredient", "stack": 99},
    &"rice": {"name": "Arroz", "category": "ingredient", "stack": 99},
    &"hay": {"name": "Feno", "category": "animal_feed", "stack": 99},
    &"grain": {"name": "Graos", "category": "animal_feed", "stack": 99},
    &"manure": {"name": "Esterco", "category": "farm", "stack": 99},
    &"seed_carrot": {"name": "Semente de cenoura", "category": "seed", "stack": 99},
    &"seed_potato": {"name": "Semente de batata", "category": "seed", "stack": 99},
    &"seed_lettuce": {"name": "Semente de alface", "category": "seed", "stack": 99},
    &"seed_tomato": {"name": "Semente de tomate", "category": "seed", "stack": 99},
    &"seed_onion": {"name": "Semente de cebola", "category": "seed", "stack": 99},
    &"seed_pumpkin": {"name": "Semente de abobora", "category": "seed", "stack": 99},
    &"seed_corn": {"name": "Semente de milho", "category": "seed", "stack": 99},
    &"seed_wheat": {"name": "Semente de trigo", "category": "seed", "stack": 99},
    &"seed_rice": {"name": "Semente de arroz", "category": "seed", "stack": 99},
    &"seed_strawberry": {"name": "Muda de morango", "category": "seed", "stack": 99},
    &"axe_wood": {"name": "Machado de madeira", "category": "tool", "stack": 1},
    &"axe_stone": {"name": "Machado de pedra", "category": "tool", "stack": 1},
    &"axe_copper": {"name": "Machado de cobre", "category": "tool", "stack": 1},
    &"axe_iron": {"name": "Machado de ferro", "category": "tool", "stack": 1},
    &"pickaxe_stone": {"name": "Picareta de pedra", "category": "tool", "stack": 1},
    &"pickaxe_copper": {"name": "Picareta de cobre", "category": "tool", "stack": 1},
    &"pickaxe_iron": {"name": "Picareta de ferro", "category": "tool", "stack": 1},
    &"hoe_wood": {"name": "Enxada de madeira", "category": "tool", "stack": 1},
    &"hoe_iron": {"name": "Enxada de ferro", "category": "tool", "stack": 1},
    &"shovel_stone": {"name": "Pa de pedra", "category": "tool", "stack": 1},
    &"sickle_iron": {"name": "Foice de ferro", "category": "tool", "stack": 1},
    &"fishing_rod": {"name": "Vara de pesca", "category": "tool", "stack": 1},
    &"hammer": {"name": "Martelo", "category": "tool", "stack": 1},
    &"saw": {"name": "Serra", "category": "tool", "stack": 1},
    &"campfire": {"name": "Fogueira", "category": "station", "stack": 20},
    &"workbench": {"name": "Bancada de trabalho", "category": "station", "stack": 10},
    &"furnace": {"name": "Fornalha", "category": "station", "stack": 10},
    &"oven": {"name": "Forno", "category": "station", "stack": 10},
    &"smoker": {"name": "Defumador", "category": "station", "stack": 10},
    &"mill": {"name": "Moinho", "category": "station", "stack": 10},
    &"bucket": {"name": "Balde", "category": "tool", "stack": 1},
    &"wooden_spear": {"name": "Lança de madeira", "category": "weapon", "stack": 1},
    &"copper_sword": {"name": "Espada de cobre", "category": "weapon", "stack": 1},
    &"iron_sword": {"name": "Espada de ferro", "category": "weapon", "stack": 1},
    &"gold_sword": {"name": "Espada de ouro", "category": "weapon", "stack": 1},
    &"gel": {"name": "Gel de criatura", "category": "material", "stack": 99}
}

const BLOCKS := {
    &"dirt_block": {"name": "Bloco de terra", "category": "terrain", "cost": {&"dirt": 1}, "drop": &"dirt"},
    &"grass_block": {"name": "Bloco de grama", "category": "terrain", "cost": {&"dirt": 1}, "drop": &"dirt"},
    &"sand_block": {"name": "Bloco de areia", "category": "terrain", "cost": {&"sand": 1}, "drop": &"sand"},
    &"clay_block": {"name": "Bloco de argila", "category": "terrain", "cost": {&"clay": 1}, "drop": &"clay"},
    &"oak_log": {"name": "Tronco de carvalho", "category": "wood", "cost": {&"wood": 2}, "drop": &"wood"},
    &"pine_log": {"name": "Tronco de pinheiro", "category": "wood", "cost": {&"wood": 2}, "drop": &"wood"},
    &"birch_log": {"name": "Tronco de bétula", "category": "wood", "cost": {&"wood": 2}, "drop": &"wood"},
    &"wood_planks": {"name": "Tabuas de madeira", "category": "wood", "cost": {&"wood": 1}, "drop": &"wood"},
    &"thatch_block": {"name": "Parede de palha", "category": "building", "cost": {&"fiber": 3}, "drop": &"fiber"},
    &"stone_block": {"name": "Bloco de pedra", "category": "stone", "cost": {&"stone": 2}, "drop": &"stone"},
    &"cobblestone": {"name": "Pedregulho", "category": "stone", "cost": {&"stone": 1}, "drop": &"stone"},
    &"granite_block": {"name": "Bloco de granito", "category": "stone", "cost": {&"granite": 2}, "drop": &"granite"},
    &"marble_block": {"name": "Bloco de marmore", "category": "stone", "cost": {&"marble": 2}, "drop": &"marble"},
    &"slate_block": {"name": "Bloco de ardosia", "category": "stone", "cost": {&"slate": 2}, "drop": &"slate"},
    &"limestone_block": {"name": "Bloco de calcario", "category": "stone", "cost": {&"limestone": 2}, "drop": &"limestone"},
    &"brick_block": {"name": "Parede de tijolos", "category": "building", "cost": {&"brick": 2}, "drop": &"brick"},
    &"glass_block": {"name": "Bloco de vidro", "category": "building", "cost": {&"glass": 2}, "drop": &"glass"},
    &"basic_shelter": {"name": "Abrigo de madeira", "category": "building", "cost": {&"wood": 12, &"stone": 4}, "drop": &"wood"},
    &"foundation_stone": {"name": "Fundação de pedra", "category": "building", "cost": {&"stone": 4}, "drop": &"stone"},
    &"wall_wood": {"name": "Parede de madeira", "category": "building", "cost": {&"wood": 5}, "drop": &"wood"},
    &"door_wood": {"name": "Porta de madeira", "category": "building", "cost": {&"wood": 6}, "drop": &"wood"},
    &"window_wood": {"name": "Janela de madeira", "category": "building", "cost": {&"wood": 3, &"glass": 2}, "drop": &"wood"},
    &"roof_wood": {"name": "Telhado de madeira", "category": "building", "cost": {&"wood": 5}, "drop": &"wood"},
    &"fence": {"name": "Cerca de madeira", "category": "building", "cost": {&"wood": 2}, "drop": &"wood"},
    &"stone_wall": {"name": "Muralha de pedra", "category": "building", "cost": {&"stone": 3}, "drop": &"stone"},
    &"wood_floor": {"name": "Piso de madeira", "category": "building", "cost": {&"wood": 1}, "drop": &"wood"},
    &"wood_door": {"name": "Porta de madeira", "category": "building", "cost": {&"wood": 4}, "drop": &"wood"},
    &"wood_roof": {"name": "Telhado de madeira", "category": "building", "cost": {&"wood": 3}, "drop": &"wood"},
    &"workbench": {"name": "Bancada de trabalho", "category": "station", "cost": {&"wood": 8}, "drop": &"workbench"},
    &"furnace": {"name": "Fornalha", "category": "station", "cost": {&"stone": 12, &"wood": 4}, "drop": &"furnace"}
}

const CROPS := {
    &"carrot": {"seed": &"seed_carrot", "product": &"carrot", "days": 4, "yield": 3, "regrow": 0, "seasons": ["spring", "summer", "autumn"]},
    &"potato": {"seed": &"seed_potato", "product": &"potato", "days": 5, "yield": 3, "regrow": 0, "seasons": ["spring", "summer"]},
    &"lettuce": {"seed": &"seed_lettuce", "product": &"lettuce", "days": 3, "yield": 2, "regrow": 0, "seasons": ["spring", "autumn"]},
    &"tomato": {"seed": &"seed_tomato", "product": &"tomato", "days": 6, "yield": 3, "regrow": 2, "seasons": ["summer"]},
    &"onion": {"seed": &"seed_onion", "product": &"onion", "days": 5, "yield": 3, "regrow": 0, "seasons": ["spring", "autumn"]},
    &"pumpkin": {"seed": &"seed_pumpkin", "product": &"pumpkin", "days": 8, "yield": 2, "regrow": 0, "seasons": ["autumn"]},
    &"corn": {"seed": &"seed_corn", "product": &"corn", "days": 7, "yield": 3, "regrow": 2, "seasons": ["summer", "autumn"]},
    &"wheat": {"seed": &"seed_wheat", "product": &"wheat", "days": 5, "yield": 4, "regrow": 0, "seasons": ["spring", "summer", "autumn"]},
    &"rice": {"seed": &"seed_rice", "product": &"rice", "days": 6, "yield": 3, "regrow": 0, "seasons": ["summer"]},
    &"strawberry": {"seed": &"seed_strawberry", "product": &"strawberry", "days": 6, "yield": 2, "regrow": 3, "seasons": ["spring"]}
}

const ANIMALS := {
    &"chicken": {"name": "Galinha", "feed": [&"grain", &"corn"], "product": &"egg", "product_days": 1, "meat": &"raw_chicken", "meat_yield": 2, "byproduct": &"feather", "byproduct_yield": 2, "mature_days": 3},
    &"duck": {"name": "Pato", "feed": [&"grain", &"rice"], "product": &"duck_egg", "product_days": 1, "meat": &"raw_chicken", "meat_yield": 2, "byproduct": &"feather", "byproduct_yield": 3, "mature_days": 4},
    &"cow": {"name": "Vaca", "feed": [&"hay", &"corn"], "product": &"milk", "product_days": 1, "meat": &"raw_beef", "meat_yield": 4, "byproduct": &"leather", "byproduct_yield": 2, "mature_days": 5},
    &"pig": {"name": "Porco", "feed": [&"corn", &"potato", &"carrot"], "product": &"", "product_days": 0, "meat": &"raw_pork", "meat_yield": 4, "byproduct": &"leather", "byproduct_yield": 1, "mature_days": 5},
    &"sheep": {"name": "Ovelha", "feed": [&"hay", &"grass"], "product": &"wool", "product_days": 3, "meat": &"raw_mutton", "meat_yield": 3, "byproduct": &"wool", "byproduct_yield": 2, "mature_days": 5},
    &"goat": {"name": "Cabra", "feed": [&"hay", &"carrot"], "product": &"milk", "product_days": 2, "meat": &"raw_mutton", "meat_yield": 2, "byproduct": &"leather", "byproduct_yield": 1, "mature_days": 5}
}

const BIOMES := {
    &"forest": {"name": "Floresta", "temperature": "mild", "moisture": "high", "resources": [&"wood", &"berry", &"fiber"]},
    &"plains": {"name": "Planicies", "temperature": "mild", "moisture": "medium", "resources": [&"fiber", &"clay"]},
    &"desert": {"name": "Deserto", "temperature": "hot", "moisture": "low", "resources": [&"sand", &"clay", &"copper_ore"]},
    &"snow": {"name": "Regiao nevada", "temperature": "cold", "moisture": "medium", "resources": [&"pine_log", &"iron_ore"]},
    &"swamp": {"name": "Pantano", "temperature": "warm", "moisture": "very_high", "resources": [&"clay", &"fiber"]},
    &"jungle": {"name": "Selva tropical", "temperature": "hot", "moisture": "very_high", "resources": [&"wood", &"strawberry", &"fiber"]},
    &"mountain": {"name": "Montanhas", "temperature": "cold", "moisture": "low", "resources": [&"granite", &"copper_ore", &"iron_ore", &"marble"]},
    &"beach": {"name": "Praia", "temperature": "warm", "moisture": "medium", "resources": [&"sand", &"clay", &"shell"]},
    &"ocean": {"name": "Oceano", "temperature": "varied", "moisture": "water", "resources": [&"raw_fish", &"sand"]},
    &"coast": {"name": "Costa", "temperature": "mild", "moisture": "high", "resources": [&"sand", &"wood", &"raw_fish"]}
}

const CRAFTING_RECIPES := {
    &"axe_wood": {"ingredients": {&"wood": 3, &"fiber": 2}, "amount": 1, "station": "hand"},
    &"wooden_spear": {"ingredients": {&"wood": 4, &"stone": 1}, "amount": 1, "station": "hand"},
    &"basic_shelter": {"ingredients": {&"wood": 12, &"stone": 4}, "amount": 1, "station": "workbench"},
    &"axe_stone": {"ingredients": {&"wood": 2, &"stone": 3}, "amount": 1, "station": "workbench"},
    &"axe_copper": {"ingredients": {&"wood": 2, &"copper_ingot": 3}, "amount": 1, "station": "workbench"},
    &"axe_iron": {"ingredients": {&"wood": 2, &"iron_ingot": 3}, "amount": 1, "station": "workbench"},
    &"pickaxe_stone": {"ingredients": {&"wood": 2, &"stone": 4}, "amount": 1, "station": "workbench"},
    &"pickaxe_copper": {"ingredients": {&"wood": 2, &"copper_ingot": 3}, "amount": 1, "station": "workbench"},
    &"pickaxe_iron": {"ingredients": {&"wood": 2, &"iron_ingot": 3}, "amount": 1, "station": "workbench"},
    &"hoe_wood": {"ingredients": {&"wood": 3, &"fiber": 2}, "amount": 1, "station": "hand"},
    &"hoe_iron": {"ingredients": {&"wood": 2, &"iron_ingot": 2}, "amount": 1, "station": "workbench"},
    &"shovel_stone": {"ingredients": {&"wood": 2, &"stone": 2}, "amount": 1, "station": "hand"},
    &"sickle_iron": {"ingredients": {&"wood": 1, &"iron_ingot": 2}, "amount": 1, "station": "workbench"},
    &"fishing_rod": {"ingredients": {&"wood": 3, &"fiber": 2}, "amount": 1, "station": "hand"},
    &"campfire": {"ingredients": {&"wood": 5, &"stone": 3}, "amount": 1, "station": "hand"},
    &"workbench": {"ingredients": {&"wood": 8}, "amount": 1, "station": "hand"},
    &"furnace": {"ingredients": {&"stone": 12, &"clay": 4}, "amount": 1, "station": "workbench"},
    &"oven": {"ingredients": {&"stone": 8, &"brick": 4}, "amount": 1, "station": "workbench"},
    &"smoker": {"ingredients": {&"wood": 10, &"stone": 6}, "amount": 1, "station": "workbench"},
    &"mill": {"ingredients": {&"wood": 8, &"stone": 4}, "amount": 1, "station": "workbench"},
    &"bucket": {"ingredients": {&"iron_ingot": 3}, "amount": 1, "station": "workbench"},
    &"copper_ingot": {"ingredients": {&"copper_ore": 3}, "amount": 1, "station": "furnace"},
    &"iron_ingot": {"ingredients": {&"iron_ore": 3}, "amount": 1, "station": "furnace"},
    &"silver_ingot": {"ingredients": {&"silver_ore": 3}, "amount": 1, "station": "furnace"},
    &"gold_ingot": {"ingredients": {&"gold_ore": 3}, "amount": 1, "station": "furnace"},
    &"copper_sword": {"ingredients": {&"copper_ingot": 5, &"wood": 2}, "amount": 1, "station": "workbench"},
    &"iron_sword": {"ingredients": {&"iron_ingot": 5, &"wood": 2}, "amount": 1, "station": "workbench"},
    &"gold_sword": {"ingredients": {&"gold_ingot": 5, &"wood": 2}, "amount": 1, "station": "workbench"}
}

const COOKING_RECIPES := {
    &"bread": {"ingredients": {&"flour": 2}, "amount": 1, "station": "oven"},
    &"flour": {"ingredients": {&"wheat": 3}, "amount": 1, "station": "mill"},
    &"bacon": {"ingredients": {&"raw_pork": 1}, "amount": 1, "station": "smoker"},
    &"sausage": {"ingredients": {&"raw_pork": 2}, "amount": 1, "station": "smoker"},
    &"cooked_chicken": {"ingredients": {&"raw_chicken": 1}, "amount": 1, "station": "campfire"},
    &"steak": {"ingredients": {&"raw_beef": 1}, "amount": 1, "station": "campfire"},
    &"cooked_fish": {"ingredients": {&"raw_fish": 1}, "amount": 1, "station": "campfire"},
    &"omelet": {"ingredients": {&"egg": 2}, "amount": 1, "station": "campfire"},
    &"cheese": {"ingredients": {&"milk": 2}, "amount": 1, "station": "workbench"},
    &"butter": {"ingredients": {&"milk": 2}, "amount": 1, "station": "workbench"},
    &"salad": {"ingredients": {&"lettuce": 1, &"tomato": 1}, "amount": 1, "station": "hand"},
    &"vegetable_soup": {"ingredients": {&"carrot": 1, &"potato": 1, &"onion": 1}, "amount": 1, "station": "campfire"}
}

static func items() -> Dictionary:
    return ITEMS.duplicate(true)

static func blocks() -> Dictionary:
    return BLOCKS.duplicate(true)

static func crops() -> Dictionary:
    return CROPS.duplicate(true)

static func animals() -> Dictionary:
    return ANIMALS.duplicate(true)

static func biomes() -> Dictionary:
    return BIOMES.duplicate(true)

static func crafting_recipes() -> Dictionary:
    return CRAFTING_RECIPES.duplicate(true)

static func cooking_recipes() -> Dictionary:
    return COOKING_RECIPES.duplicate(true)

static func crop(crop_id: StringName) -> Dictionary:
    return CROPS.get(crop_id, {}).duplicate(true)

static func animal(species: StringName) -> Dictionary:
    return ANIMALS.get(species, {}).duplicate(true)

static func block(block_id: StringName) -> Dictionary:
    return BLOCKS.get(block_id, {}).duplicate(true)
