extends Node
class_name GameCraftingSystem

const RECIPE_BOOK_SCRIPT = preload("res://addons/survival_core/recipe_book.gd")
var book: RefCounted

func _ready() -> void:
    book = RECIPE_BOOK_SCRIPT.new()
    book.add_recipe(&"campfire", {&"wood": 5, &"stone": 3})
    book.add_recipe(&"wooden_spear", {&"wood": 4, &"stone": 1})
    book.add_recipe(&"basic_shelter", {&"wood": 12, &"stone": 4})

func craft(inventory: RefCounted, item_id: StringName) -> bool:
    return bool(book.craft(inventory, item_id))

func can_craft(inventory: RefCounted, item_id: StringName) -> bool:
    return bool(book.can_craft(inventory, item_id))

func available_recipes() -> Array[StringName]:
    return book.recipe_ids()
