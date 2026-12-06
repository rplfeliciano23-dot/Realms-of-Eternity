extends Node2D
## Composição experimental isolada. Não instancia mapas ou sistemas de gameplay.
## Carrega as referências diretamente do ZIP original e usa pivôs visuais
## temporários para testar proporção, escala e ordenação por Y.

const PACK_PATH := "res://assets/art/source/realms-art-pack.zip"
const VIEW_SIZE := Vector2(1280, 720)
const STAGE_ORIGIN := Vector2(350, 112)
const STAGE_SIZE := Vector2(512, 512)

const REQUIRED := [
	"ground_city.png",
	"ground_forest.png",
	"ground_street.png",
	"ground_trail.png",
	"player_human.png",
	"house.png",
	"tree_a.png",
	"node_wood.png",
]

var _textures: Dictionary = {}
var _archive_paths: Dictionary = {}
var _stage: Node2D

func _ready() -> void:
	_build_backdrop()
	if not _load_required_assets():
		return
	_build_header()
	_build_terrain_samples()
	_build_composition()
	_build_footer()
	print("ART_COMPOSITION_LAB: %d/%d assets carregados" % [_textures.size(), REQUIRED.size()])

func _build_backdrop() -> void:
	var background := ColorRect.new()
	background.color = Color("#101a27")
	background.position = Vector2.ZERO
	background.size = VIEW_SIZE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

func _load_required_assets() -> bool:
	var zip := ZIPReader.new()
	var error := zip.open(PACK_PATH)
	if error != OK:
		_fail("Não foi possível abrir o pacote de arte.")
		return false

	var files := zip.get_files()
	for file_name in REQUIRED:
		var found_path := ""
		for path in files:
			if path.get_file().to_lower() == file_name.to_lower():
				found_path = path
				break
		if found_path.is_empty():
			zip.close()
			_fail("Arquivo ausente no ZIP: " + file_name)
			return false

		var image := Image.new()
		var image_error := image.load_png_from_buffer(zip.read_file(found_path))
		if image_error != OK:
			zip.close()
			_fail("PNG inválido: " + file_name)
			return false
		_textures[file_name] = ImageTexture.create_from_image(image)
		_archive_paths[file_name] = found_path

	zip.close()
	return true

func _fail(message: String) -> void:
	push_error("ART_COMPOSITION_LAB: " + message)
	var label := Label.new()
	label.text = "FALHA NA COMPOSIÇÃO\n" + message
	label.position = Vector2(32, 100)
	label.add_theme_color_override("font_color", Color("#ff8a80"))
	add_child(label)
	get_tree().quit(1)

func _label(value: String, position: Vector2, size: int = 16, color: Color = Color("#f2eee5")) -> void:
	var label := Label.new()
	label.text = value
	label.position = position
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 2)
	label.add_theme_color_override("font_outline_color", Color("#101a27"))
	add_child(label)

func _build_header() -> void:
	_label("REALMS OF ETERNITY  |  LABORATÓRIO DE COMPOSIÇÃO", Vector2(28, 18), 23, Color("#e6c98a"))
	_label("CENA EXPERIMENTAL • NÃO ALTERA AS CIDADES JOGÁVEIS", Vector2(30, 52), 13, Color("#9bb4bd"))
	_label("AMOSTRA DE TERRENO", Vector2(28, 118), 13, Color("#e6c98a"))
	_label("COMPOSIÇÃO DE REFERÊNCIA", Vector2(370, 88), 13, Color("#e6c98a"))

func _build_terrain_samples() -> void:
	var names := ["ground_city.png", "ground_forest.png", "ground_street.png", "ground_trail.png"]
	var labels := ["Cidade", "Floresta", "Rua", "Trilha"]
	for index in range(names.size()):
		var y := 154.0 + index * 132.0
		var panel := ColorRect.new()
		panel.position = Vector2(28, y)
		panel.size = Vector2(112, 112)
		panel.color = Color("#233744")
		add_child(panel)
		var sprite := Sprite2D.new()
		sprite.texture = _textures[names[index]]
		sprite.position = Vector2(84, y + 56)
		sprite.scale = Vector2(0.21875, 0.21875)
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(sprite)
		_label(labels[index], Vector2(150, y + 42), 15)

func _build_composition() -> void:
	_stage = Node2D.new()
	_stage.name = "ExperimentalStage"
	_stage.position = STAGE_ORIGIN
	_stage.y_sort_enabled = true
	add_child(_stage)

	var ground := Sprite2D.new()
	ground.name = "GroundCitySample"
	ground.texture = _textures["ground_city.png"]
	ground.position = STAGE_SIZE / 2.0
	ground.z_index = -10
	_stage.add_child(ground)

	# Escalas iniciais de estudo, não são ainda valores definitivos de gameplay.
	# As posições dos elementos verticais representam o contato com o solo.
	_add_grounded_sprite("House", "house.png", Vector2(170, 235), 0.17, 0)
	_add_grounded_sprite("Tree", "tree_a.png", Vector2(105, 355), 0.15, 0)
	_add_grounded_sprite("WoodNode", "node_wood.png", Vector2(405, 375), 0.105, 1)
	_add_grounded_sprite("HumanPlayer", "player_human.png", Vector2(270, 400), 0.15, 2)

	var marker := Line2D.new()
	marker.name = "GroundReferenceLine"
	marker.points = PackedVector2Array([Vector2(24, 420), Vector2(488, 420)])
	marker.width = 1.0
	marker.default_color = Color(0.95, 0.82, 0.48, 0.8)
	marker.z_index = 20
	_stage.add_child(marker)

func _add_grounded_sprite(node_name: String, asset_name: String, ground_position: Vector2, scale_value: float, sort_bias: int) -> void:
	var sprite := Sprite2D.new()
	sprite.name = node_name
	sprite.texture = _textures[asset_name]
	sprite.centered = false
	sprite.offset = Vector2(-sprite.texture.get_width() * 0.5, -sprite.texture.get_height())
	sprite.position = ground_position
	sprite.scale = Vector2.ONE * scale_value
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.z_index = sort_bias
	_stage.add_child(sprite)

func _build_footer() -> void:
	_label("Escalas experimentais • personagens e objetos ancorados pela base • ordenação Y habilitada", Vector2(370, 648), 13, Color("#b7c7ca"))
	_label("Amostra isolada de terreno 512×512 • repetição e emendas ainda não aprovadas", Vector2(370, 672), 12, Color("#d7b36a"))
