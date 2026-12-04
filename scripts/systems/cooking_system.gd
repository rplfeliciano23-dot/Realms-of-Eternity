class_name WFCookingSystem
extends RefCounted
## Receitas de cozinha e processamento; cada receita exige uma estacao adequada.

signal recipe_cooked(recipe_id: StringName, amount: int)

func available_recipes() -> Array[StringName]:
    var result: Array[StringName] = []
    for recipe_id in WFContentCatalog.cooking_recipes().keys():
        result.append(StringName(str(recipe_id)))
    result.sort()
    return result

func can_cook(recipe_id: StringName, bag: Inventory, station_id: StringName) -> bool:
    var recipes := WFContentCatalog.cooking_recipes()
    if not recipes.has(recipe_id):
        return false
    var recipe: Dictionary = recipes[recipe_id]
    var required_station := StringName(str(recipe.get("station", "hand")))
    if required_station != &"hand" and required_station != station_id:
        return false
    return bag.has_all(recipe.get("ingredients", {}))

func cook(recipe_id: StringName, bag: Inventory, station_id: StringName) -> bool:
    if not can_cook(recipe_id, bag, station_id):
        return false
    var recipe: Dictionary = WFContentCatalog.cooking_recipes()[recipe_id]
    var ingredients: Dictionary = recipe.get("ingredients", {})
    var output_id := recipe_id
    var amount := int(recipe.get("amount", 1))
    if not bag.remove_all(ingredients):
        return false
    var accepted := bag.add(output_id, amount)
    if accepted < amount:
        if accepted > 0:
            bag.remove_all({output_id: accepted})
        for item_id in ingredients:
            bag.add(item_id, int(ingredients[item_id]))
        return false
    recipe_cooked.emit(recipe_id, amount)
    return true
