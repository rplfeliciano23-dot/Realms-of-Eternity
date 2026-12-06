extends Node

const REQUIRED_SCENES: Array[String] = [
	"res://scenes/main.tscn",
	"res://scenes/human_city.tscn",
	"res://scenes/elf_refuge.tscn",
]

func _ready() -> void:
	_run_checks.call_deferred()

func _run_checks() -> void:
	if get_node_or_null("/root/GameState") == null:
		_fail("Autoload GameState não foi carregado.")
		return

	if not WorldClock.is_night(23.0):
		_fail("WorldClock.is_night(23.0) deveria retornar true.")
		return

	if WorldClock.is_night(12.0):
		_fail("WorldClock.is_night(12.0) deveria retornar false.")
		return

	if Materials.ALL.is_empty():
		_fail("O catálogo de materiais está vazio.")
		return

	for scene_path in REQUIRED_SCENES:
		var packed_scene := load(scene_path) as PackedScene
		if packed_scene == null:
			_fail("Não foi possível carregar a cena: " + scene_path)
			return

		var instance := packed_scene.instantiate()
		if instance == null:
			_fail("Não foi possível instanciar a cena: " + scene_path)
			return

		add_child(instance)
		await get_tree().process_frame
		if not is_instance_valid(instance):
			_fail("A instância foi liberada inesperadamente: " + scene_path)
			return

		instance.queue_free()
		await get_tree().process_frame

	print("REALMS_SMOKE_TEST_OK")
	get_tree().quit(0)

func _fail(message: String) -> void:
	push_error("REALMS_SMOKE_TEST_FAILED: " + message)
	get_tree().quit(1)
