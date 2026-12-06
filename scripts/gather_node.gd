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

const RADIUS := 90.0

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
	var mat_color: Color = Materials.color_of(material_id)
	# Sprite da arte (docs/visual_identity.md): um por material. Sem
	# textura, volta ao desenho de retângulos antigo (fallback).
	var tex := Art.load_texture(Materials.art_file(material_id))
	if tex != null:
		_visual.add_child(Art.fit_sprite(tex, Vector2(56, 56)))
		_build_marker(mat_color)
		return
	match material_id:
		Materials.WOOD:
			# Árvore pequena: tronco e copa.
			_rect(_visual, Vector2(-5, 0), Vector2(10, 28), Color("#6a4a2a"))
			_rect(_visual, Vector2(-22, -26), Vector2(44, 28), Color("#3f6b35"))
			_rect(_visual, Vector2(-14, -34), Vector2(28, 12), Color("#4a7a3f"))
		Materials.STONE:
			# Rocha: bloco cinzento com o topo mais claro.
			_rect(_visual, Vector2(-24, -18), Vector2(48, 36), Color("#7a7a7a"))
			_rect(_visual, Vector2(-24, -18), Vector2(48, 10), Color("#9a9a9a"))
		Materials.IRON:
			# Veio de ferro: rocha escura com brilhos laranja do metal.
			_rect(_visual, Vector2(-24, -18), Vector2(48, 36), Color("#4a4a52"))
			_rect(_visual, Vector2(-16, -10), Vector2(10, 8), Color("#c07a3a"))
			_rect(_visual, Vector2(4, 2), Vector2(10, 8), Color("#c07a3a"))
			_rect(_visual, Vector2(8, -14), Vector2(8, 6), Color("#e09a4a"))
		Materials.HERBS:
			# Ervas: três tufos verdes.
			_rect(_visual, Vector2(-18, -6), Vector2(6, 24), Color("#6aa84f"))
			_rect(_visual, Vector2(-3, -12), Vector2(6, 30), Color("#7ab85f"))
			_rect(_visual, Vector2(12, -4), Vector2(6, 22), Color("#5a9847"))
		Materials.MUSHROOM:
			# Cogumelo: pé castanho e chapéu vermelho.
			_rect(_visual, Vector2(-5, -2), Vector2(10, 20), Color("#d8c8a8"))
			_rect(_visual, Vector2(-17, -16), Vector2(34, 14), Color("#b04a3a"))
			_rect(_visual, Vector2(-10, -16), Vector2(6, 6), Color("#f2eee5"))
			_rect(_visual, Vector2(6, -14), Vector2(5, 5), Color("#f2eee5"))
		Materials.CRYSTAL:
			# Cristal: duas lâminas ciano inclinadas.
			var c1 := _rect(_visual, Vector2(-14, -14), Vector2(16, 32), Color("#6ac8d8"))
			c1.rotation = 0.5
			var c2 := _rect(_visual, Vector2(0, -10), Vector2(12, 28), Color("#9adce8"))
			c2.rotation = -0.4
		_:
			_rect(_visual, Vector2(-16, -16), Vector2(32, 32), mat_color)
	_build_marker(mat_color)

func _build_marker(mat_color: Color) -> void:
	# Marcador na cor do material, para o jogador ver onde coletar.
	var marker := ColorRect.new()
	marker.color = mat_color
	marker.size = Vector2(12, 12)
	marker.position = Vector2(-6, 34)
	marker.rotation = 0.78
	_visual.add_child(marker)
	_title_label = Label.new()
	_title_label.text = "%s (%s)" % [title, Materials.display_name(material_id)]
	_title_label.position = Vector2(-70, 52)
	_title_label.size = Vector2(140, 20)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 14)
	_title_label.add_theme_color_override("font_color", Color("#f2eee5"))
	add_child(_title_label)
