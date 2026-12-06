class_name GatherNode
extends Area2D
## Nó de coleta (Marco 4 — coleta e inventário).
## Um ponto do mapa onde o jogador coleta um material com a tecla E,
## como um terceiro tipo de alvo a par de NPCs e lugares: o mapa
## inclui o nó no ciclo do E/Tab e o prompt mostra sempre o alvo que
## o E vai ativar.
## Regras (ver scripts/materials.gd): cada coleta rende 1 a 2
## unidades; o nó aguenta 3 coletas e depois esgota; um nó esgotado
## volta a crescer 6 horas de jogo depois de esgotar. O estado do nó
## (coletas restantes, hora em que esgotou) fica no GameState
## (node_states) e persiste no save, por isso o nó não renasce só
## porque o jogador trocou de mapa. Esgotado, o nó fica mais escuro e
## mais pequeno — e o prompt diz que está esgotado.
## Criado por código nos mapas (ver human_city.gd / elf_refuge.gd):
## o mapa cria o nó, chama setup(data) e conecta os sinais
## player_near / player_left, como faz com os NPCs.

signal player_near(node: GatherNode)
signal player_left(node: GatherNode)

const RADIUS := 72.0

var node_id: String = ""
var material_id: String = ""
var title: String = ""
var gathers_left := 3
var depleted_at := -1.0

var _visual: Node2D = null
var _title_label: Label = null

func setup(data: Dictionary) -> void:
	node_id = String(data.get("id", ""))
	material_id = String(data.get("material", Materials.WOOD))
	title = String(data.get("title", Materials.display_name(material_id)))
	global_position = data.get("pos", Vector2.ZERO)
	# Estado persistido: um nó já esgotado num save anterior continua
	# esgotado até passar o tempo de crescimento.
	var state: Dictionary = GameState.get_node_state(node_id)
	gathers_left = int(state.get("gathers_left", 3))
	depleted_at = float(state.get("depleted_at", -1.0))
	_build_visual()
	_build_area()
	_update_visual()

func is_depleted() -> bool:
	return gathers_left <= 0

func _build_area() -> void:
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = RADIUS
	shape.shape = circle
	add_child(shape)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node2D) -> void:
	if body.name == "Player":
		player_near.emit(self)

func _on_body_exited(body: Node2D) -> void:
	if body.name == "Player":
		player_left.emit(self)

func _process(_delta: float) -> void:
	# Crescimento: 6 horas de jogo depois de esgotar, o nó renasce
	# com 3 coletas. O relógio não avança com o diário aberto, por
	# isso o crescimento também não — o tempo de jogo é o do relógio.
	if is_depleted() and depleted_at >= 0.0:
		if GameState.total_minutes() >= depleted_at + GameState.NODE_RESPAWN_MINUTES:
			gathers_left = 3
			depleted_at = -1.0
			GameState.set_node_state(node_id, gathers_left, depleted_at)
			_update_visual()

# Uma coleta feita: o nó perde uma carga e, se chegar a zero,
# esgota e regista a hora de jogo em que esgotou.
func register_gather() -> void:
	if gathers_left <= 0:
		return
	gathers_left -= 1
	if gathers_left <= 0:
		depleted_at = GameState.total_minutes()
	GameState.set_node_state(node_id, gathers_left, depleted_at)
	_update_visual()
	if not is_depleted():
		var tween := create_tween()
		tween.tween_property(_visual, "scale", Vector2(1.18, 1.18), 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(_visual, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

func _update_visual() -> void:
	if _visual == null:
		return
	if is_depleted():
		_visual.modulate = Color(0.45, 0.45, 0.45, 1.0)
		_visual.scale = Vector2(0.7, 0.7)
		_title_label.add_theme_color_override("font_color", Color("#8a8078"))
	else:
		_visual.modulate = Color(1, 1, 1, 1)
		_visual.scale = Vector2(1, 1)
		_title_label.add_theme_color_override("font_color", Color("#f2eee5"))

func _rect(parent: Node, pos: Vector2, size: Vector2, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = pos
	r.size = size
	r.color = color
	parent.add_child(r)
	return r

func _build_visual() -> void:
	_visual = Node2D.new()
	_visual.name = "Visual"
	add_child(_visual)
	var asset := ""
	match material_id:
		Materials.WOOD: asset = "node_wood.png"
		Materials.STONE: asset = "node_stone.png"
		Materials.IRON: asset = "node_iron.png"
		Materials.HERBS: asset = "node_herbs.png"
		Materials.MUSHROOM: asset = "node_mushroom.png"
		Materials.CRYSTAL: asset = "node_crystal.png"
	var art: Texture2D = ArtPack.texture(asset) if asset != "" else null
	if art != null:
		var sprite := Sprite2D.new()
		sprite.name = "ResourceArt"
		sprite.texture = art
		sprite.centered = false
		sprite.offset = Vector2(-art.get_width() * 0.5, -art.get_height())
		var max_dimension := maxf(float(art.get_width()), float(art.get_height()))
		var art_scale := 52.0 / max_dimension
		sprite.scale = Vector2.ONE * art_scale
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_visual.add_child(sprite)
	else:
		_rect(_visual, Vector2(-18, -18), Vector2(36, 36), Materials.color_of(material_id))
	_title_label = Label.new()
	_title_label.name = "ResourceTitle"
	_title_label.text = title
	_title_label.position = Vector2(-56, 8)
	_title_label.add_theme_font_size_override("font_size", 13)
	_title_label.add_theme_color_override("font_color", Color("#f2eee5"))
	_visual.add_child(_title_label)
