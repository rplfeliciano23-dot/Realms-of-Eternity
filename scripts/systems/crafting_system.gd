extends Node
class_name GameCraftingSystem

const RECIPE_BOOK_SCRIPT = preload("res://addons/survival_core/recipe_book.gd")
var book: Variant
var _recipe_data: Dictionary = {}

func _ready() -> void:
    book = RECIPE_BOOK_SCRIPT.new()
    _recipe_data = WFContentCatalog.crafting_recipes()
    for recipe_id in _recipe_data:
        var recipe: Dictionary = _recipe_data[recipe_id]
        book.add_recipe(StringName(str(recipe_id)), recipe.get("ingredients", {}), int(recipe.get("amount", 1)))

func craft(inventory: Variant, item_id: StringName) -> bool:
    return bool(book.craft(inventory, item_id))

func craft_at_station(inventory: Variant, item_id: StringName, station_id: StringName) -> bool:
    if not _recipe_data.has(item_id):
        return false
    var recipe: Dictionary = _recipe_data[item_id]
    var required_station := StringName(str(recipe.get("station", "hand")))
    if required_station != &"hand" and required_station != station_id:
        return false
    return craft(inventory, item_id)

func can_craft(inventory: Variant, item_id: StringName) -> bool:
    return bool(book.can_craft(inventory, item_id))

func available_recipes() -> Array[StringName]:
    return book.recipe_ids()

func ingredients_for(item_id: StringName) -> Dictionary:
    if not _recipe_data.has(item_id):
        return {}
    return _recipe_data[item_id].get("ingredients", {}).duplicate(true)
