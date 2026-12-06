extends Node2D
## Galeria isolada para validar os PNGs do pacote original sem extraí-los
## nem alterar as cenas de gameplay. Execute esta cena diretamente no Godot.

const PACK_PATH := "res://assets/art/source/realms-art-pack.zip"
const COLUMNS := 7
const CELL_WIDTH := 180.0
const CELL_HEIGHT := 160.0
const START_X := 10.0
const START_Y := 58.0
const PREVIEW_MAX_SIZE := Vector2(150.0, 104.0)

const EXPECTED_ASSETS := [
	"ancient_tree.png",
	"archery_workshop.png",
	"borin.png",
	"dwelling.png",
	"elowen.png",
	"forge.png",
	"fountain.png",
	"house.png",
	"library.png",
	"luthien.png",
	"market.png",
	"marta.png",
	"memorial.png",
	"node_crystal.png",
	"node_herbs.png",
	"node_iron.png",
	"node_mushroom.png",
	"node_stone.png",
	"node_wood.png",
	"origin_banner.png",
	"player_elf.png",
	"player_human.png",
	"tree_a.png",
	"tree_b.png",
	"ground_city.png",
	"ground_forest.png",
	"ground_street.png",
	"ground_trail.png",
]

var _loaded_count := 0
var _failed_assets: Array[String] = []

func _ready() -> void:
	queue_redraw()
	_add_header("REALMS OF ETERNITY | LABORATÓRIO DE ARTE")
	var archive := ZIPReader.new()
	var open_error := archive.open(PACK_PATH)
	if open_error != OK:
		_add_message("ERRO: não foi possível abrir o pacote: %s" % PACK_PATH, Color("#ff8a80"))
		return

	var archive_files := archive.get_files()
	for index in range(EXPECTED_ASSETS.size()):
		var asset_name: String = EXPECTED_ASSETS[index]
		var archive_path := _find_archive_path(archive_files, asset_name)
		if archive_path.is_empty():
			_failed_assets.append(asset_name)
			_add_asset_card(index, asset_name, null)
			continue

		var png_bytes := archive.read_file(archive_path)
		var image := Image.new()
		var image_error := image.load_png_from_buffer(png_bytes)
		if image_error != OK:
			_failed_assets.append(asset_name)
			_add_asset_card(index, asset_name, null)
			continue

		_loaded_count += 1
		_add_asset_card(index, asset_name, ImageTexture.create_from_image(image))

	archive.close()
	var summary := "Carregados: %d/%d   |   Falhas: %d" % [
		_loaded_count, EXPECTED_ASSETS.size(), _failed_assets.size()
	]
	_add_message(summary, Color("#b9e6c9") if _failed_assets.is_empty() else Color("#ffcc80"))
	if not _failed_assets.is_empty():
		_add_message("Verificar: " + ", ".join(PackedStringArray(_failed_assets)), Color("#ff8a80"))
		push_error("Falha ao carregar assets: " + ", ".join(PackedStringArray(_failed_assets)))
		get_tree().quit(1)

func _find_archive_path(paths: PackedStringArray, file_name: String) -> String:
	for path in paths:
		if path.get_file().to_lower() == file_name.to_lower():
			return path
	return ""

func _add_header(value: String) -> void:
	var label := Label.new()
	label.text = value
	label.position = Vector2(16, 8)
	label.size = Vector2(1000, 36)
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", Color("#f2e6c9"))
	add_child(label)

func _add_message(value: String, color: Color) -> void:
	var label := Label.new()
	label.text = value
	label.position = Vector2(16, 690 if _loaded_count > 0 or not _failed_assets.is_empty() else 64)
	label.size = Vector2(1240, 26)
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", color)
	add_child(label)

func _add_asset_card(index: int, asset_name: String, texture: Texture2D) -> void:
	var column := index % COLUMNS
	var row := int(index / COLUMNS)
	var card_position := Vector2(
		START_X + column * CELL_WIDTH,
		START_Y + row * CELL_HEIGHT
	)
	var card := ColorRect.new()
	card.position = card_position
	card.size = Vector2(CELL_WIDTH - 6, CELL_HEIGHT - 8)
	card.color = Color("#182b37")
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)

	if texture != null:
		var sprite := Sprite2D.new()
		sprite.texture = texture
		sprite.position = card_position + Vector2((CELL_WIDTH - 6) / 2.0, 58)
		var texture_size := texture.get_size()
		var scale_factor := min(
			PREVIEW_MAX_SIZE.x / texture_size.x,
			PREVIEW_MAX_SIZE.y / texture_size.y
		)
		sprite.scale = Vector2.ONE * scale_factor
		add_child(sprite)
	else:
		var missing := Label.new()
		missing.text = "PNG AUSENTE\nOU INVÁLIDO"
		missing.position = card_position + Vector2(20, 35)
		missing.size = Vector2(130, 60)
		missing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		missing.add_theme_color_override("font_color", Color("#ff8a80"))
		add_child(missing)

	var caption := Label.new()
	caption.text = asset_name
	caption.position = card_position + Vector2(4, 124)
	caption.size = Vector2(CELL_WIDTH - 14, 24)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 11)
	caption.add_theme_color_override("font_color", Color("#f2eee5"))
	add_child(caption)
