class_name RecipeBook
extends RefCounted

var _recipes: Dictionary[StringName, Dictionary] = {}

func add_recipe(output_id: StringName, ingredients: Dictionary, output_amount: int = 1) -> void:
    _recipes[output_id] = {"ingredients": ingredients.duplicate(), "amount": maxi(1, output_amount)}

func can_craft(bag: Inventory, output_id: StringName) -> bool:
    if not _recipes.has(output_id):
        return false
    var recipe: Dictionary = _recipes[output_id]
    return bag.has_all(recipe["ingredients"])

func craft(bag: Inventory, output_id: StringName) -> bool:
    if not can_craft(bag, output_id):
        return false
    var recipe: Dictionary = _recipes[output_id]
    var amount: int = int(recipe["amount"])
    if not bag.remove_all(recipe["ingredients"]):
        return false
    var accepted: int = bag.add(output_id, amount)
    if accepted < amount:
        bag.add(output_id, amount - accepted)
        push_warning("Inventario cheio: parte da receita nao coube.")
    return true

func recipe_ids() -> Array[StringName]:
    var ids: Array[StringName] = []
    ids.assign(_recipes.keys())
    return ids

func ingredients_for(output_id: StringName) -> Dictionary:
    if not _recipes.has(output_id):
        return {}
    return _recipes[output_id]["ingredients"].duplicate()
