extends Node2D
## Sala da Masmorra Escondida — primeira sala da masmorra da Floresta
## da Travessia (Etapa 1).
## Mapa de 1280x720, do tamanho da viewport, construído só com formas
## e cores desenhadas por código (sem assets externos), com o mesmo
## padrão de scripts/forest_crossing.gd: chão de pedra, paredes,
## jogador+câmara, HUD, diário (J), inventário (I) e mapa-múndi (M),
## dia/noite e clima via WorldAmbient. SEM NPCs: o sistema de
## interação E/Tab com lugares e nós funciona igual.
## Conteúdo: 2 tochas, 2 pilares em ruínas, 3 nós de coleta (pedra,
## ferro, cristal) e a saída a sul, de volta à floresta — dois E
## voltam para a Floresta da Travessia, com o spawn junto à entrada
## da masmorra (450, 800).

const MAP_SIZE := Vector2(1280, 720)
const WALL := 48.0
const MAIN_SCENE := "res://scenes/main.tscn"
const FOREST_SCENE := "res://scenes/forest_crossing.tscn"

var player: CharacterBody2D
var camera: Camera2D
var info_label: Label
var hint_label: Label
var prompt_label: Label
var desc_label: Label
var desc_bg: ColorRect
var exit_button: Button
var current: Dictionary = {}
var exit_armed := false
# Alvos ao alcance agora (o E ativa o selecionado, ver _refresh_prompt).
var nearby_places: Array = []
var nearby_nodes: Array[GatherNode] = []
# "place" ou "node": alvo fixado com Tab; "" = o mais próximo vence.
var target_override := ""
# "place", "node" ou "": o alvo que o E vai ativar neste momento.
var selected_kind := ""
var current_node: GatherNode = null

var journal: Control = null
var journal_open := false
var inventory: Control = null
var inventory_open := false
var world_map: Control = null
var world_map_open := false
var hud: CanvasLayer = null
var clock_label: Label = null
var ambient: WorldAmbient = null

# Nós de coleta da primeira sala (Etapa 1): pedra e ferro nas paredes
# de pedra, cristal a brilhar no escuro.
const NODES := [
	{"id": "masmorra_pedra_1", "material": "pedra", "title": "Rocha", "pos": Vector2(250, 550)},
	{"id": "masmorra_ferro_1", "material": "ferro", "title": "Veio de Ferro", "pos": Vector2(640, 200)},
	{"id": "masmorra_cristal_1", "material": "cristal", "title": "Cristal", "pos": Vector2(1030, 550)},
]

# Cada interativo: id, título, posição, descrição, lugar registado no save
# e um feito opcional (a sala não dá feitos nesta etapa).
const INTERACTABLES := [
	{
		"id": "saida", "title": "Saída da masmorra", "pos": Vector2(640, 650),
		"place": "Saída da masmorra",
		"description": "Saída da masmorra: a passagem de volta à luz da floresta. A entrada fica mesmo ali fora, a oeste da trilha.",
		"deed": "",
	},
]

func _ready() -> void:
	_build_ground()
	_build_walls()
	_build_torches()
	_build_pillars()
	_build_player()
	_build_interactables()
	_build_nodes()
	_build_hud()
	_build_ambient()
	_update_info()
	GameState.record_visit("Sala da Masmorra Escondida")

func _process(_delta: float) -> void:
	# Com o diário aberto, é ele que trata Esc/J; o mapa fica parado
	# (jogador sem física) até o diário fechar.
	if journal_open:
		return
	if Input.is_action_just_pressed("journal"):
		open_journal()
		return
	# Com o inventário aberto, é ele que trata Esc/I; o mapa fica
	# parado (jogador sem física, relógio parado).
	if inventory_open:
		return
	if Input.is_action_just_pressed("inventory"):
		open_inventory()
		return
	# Com o mapa-múndi aberto, é ele que trata Esc/M; o mapa fica
	# parado (jogador sem física) até o mapa-múndi fechar.
	if world_map_open:
		return
	if Input.is_action_just_pressed("world_map"):
		open_world_map()
		return
	# O relógio só avança aqui, com o jogo a correr: pausa com o
	# diário, o inventário ou o mapa-múndi aberto (ver WorldAmbient.tick).
	ambient.tick(_delta)
	_refresh_prompt()
	if Input.is_action_just_pressed("switch_target"):
		_switch_target()
		return
	if Input.is_action_just_pressed("interact"):
		try_interact()

# ---------------------------------------------------------------- construção

func _rect(parent: Node, pos: Vector2, size: Vector2, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = pos
	r.size = size
	r.color = color
	parent.add_child(r)
	return r

func _solid_rect(pos: Vector2, size: Vector2, color: Color, texture: Texture2D = null, tex_modulate: Color = Color.WHITE, tiled: bool = false) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = pos + size / 2.0
	var shape := CollisionShape2D.new()
	var rect_shape := RectangleShape2D.new()
	rect_shape.size = size
	shape.shape = rect_shape
	body.add_child(shape)
	if texture != null and tiled:
		# Textura repetida por todo o retângulo (ex.: paredes de pedra).
		var spr := Sprite2D.new()
		spr.texture = texture
		spr.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		spr.region_enabled = true
		spr.region_rect = Rect2(Vector2.ZERO, size)
		spr.modulate = tex_modulate
		body.add_child(spr)
	elif texture != null:
		# Arte do jogo (docs/visual_identity.md): cabe no retângulo
		# sem distorcer; a colisão não muda.
		body.add_child(Art.fit_sprite(texture, size, tex_modulate))
	else:
		var visual := ColorRect.new()
		visual.position = -size / 2.0
		visual.size = size
		visual.color = color
		body.add_child(visual)
	add_child(body)
	return body

func _label(parent: Node, text: String, pos: Vector2, size: int = 18, color: Color = Color("#f2eee5")) -> Label:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _build_ground() -> void:
	# Chão com textura (docs/visual_identity.md); sem textura, volta
	# o retângulo colorido antigo.
	var ground := Art.load_texture("ground_dungeon.png")
	if ground != null:
		Art.tiled_rect(self, Vector2.ZERO, MAP_SIZE, ground)
	else:
		_rect(self, Vector2.ZERO, MAP_SIZE, Color("#5a5a60"))

func _build_walls() -> void:
	# Paredes de pedra, sólidas como as muralhas da cidade.
	var wall_tex := Art.load_texture("ground_dungeon.png")
	var dark := Color(0.6, 0.6, 0.6)
	_solid_rect(Vector2(0, 0), Vector2(MAP_SIZE.x, WALL), Color("#454550"), wall_tex, dark, true)
	_solid_rect(Vector2(0, MAP_SIZE.y - WALL), Vector2(MAP_SIZE.x, WALL), Color("#454550"), wall_tex, dark, true)
	_solid_rect(Vector2(0, 0), Vector2(WALL, MAP_SIZE.y), Color("#454550"), wall_tex, dark, true)
	_solid_rect(Vector2(MAP_SIZE.x - WALL, 0), Vector2(WALL, MAP_SIZE.y), Color("#454550"), wall_tex, dark, true)
	_label(self, "MASMORRA — PRIMEIRA SALA", Vector2(520, 12), 16, Color("#d7b36a"))

func _torch(pos: Vector2) -> void:
	# Tocha na parede: arte torch.png, ou retângulo laranja com chama
	# amarela no fallback. Não é sólida: fica junto à parede.
	var tex := Art.load_texture("torch.png")
	if tex != null:
		var spr := Art.fit_sprite(tex, Vector2(48, 72))
		spr.position = pos
		add_child(spr)
	else:
		_rect(self, Vector2(pos.x - 6, pos.y - 20), Vector2(12, 40), Color("#c07a3a"))
		_rect(self, Vector2(pos.x - 8, pos.y - 36), Vector2(16, 18), Color("#e8a83a"))

func _build_torches() -> void:
	_torch(Vector2(200, 200))
	_torch(Vector2(1080, 200))

func _build_pillars() -> void:
	# Dois pilares em ruínas, sólidos, a meio da sala.
	_solid_rect(Vector2(360, 230), Vector2(80, 140), Color("#5a5a60"), Art.load_texture("ruin_pillar.png"))
	_solid_rect(Vector2(840, 230), Vector2(80, 140), Color("#5a5a60"), Art.load_texture("ruin_pillar.png"))

func _build_player() -> void:
	player = CharacterBody2D.new()
	player.name = "Player"
	player.set_script(load("res://scripts/player.gd"))
	var shape := CollisionShape2D.new()
	var capsule := CapsuleShape2D.new()
	capsule.radius = 14.0
	capsule.height = 40.0
	shape.shape = capsule
	player.add_child(shape)
	# Ponto de entrada ao trocar de mapa (Etapa 1): vindo da floresta
	# o spawn é (640, 600); senão, o spawn padrão da sala.
	if GameState.pending_spawn.x >= 0.0:
		player.position = GameState.pending_spawn
		GameState.pending_spawn = Vector2(-1, -1)
	else:
		player.position = Vector2(640, 600)
	add_child(player)
	camera = Camera2D.new()
	camera.name = "Camera2D"
	player.add_child(camera)
	camera.make_current()
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(MAP_SIZE.x)
	camera.limit_bottom = int(MAP_SIZE.y)
	camera.position_smoothing_enabled = false

func _build_interactables() -> void:
	for data in INTERACTABLES:
		var area := Area2D.new()
		area.name = "Interact_" + String(data["id"])
		area.position = data["pos"]
		var shape := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 90.0
		shape.shape = circle
		area.add_child(shape)
		area.body_entered.connect(_on_body_entered.bind(data))
		area.body_exited.connect(_on_body_exited.bind(data))
		add_child(area)
		# Marcador dourado no chão, para o jogador ver onde interagir.
		var marker := ColorRect.new()
		marker.color = Color("#d7b36a")
		marker.size = Vector2(24, 24)
		marker.position = Vector2(data["pos"].x - 12, data["pos"].y + 34)
		add_child(marker)
		_label(self, String(data["title"]), Vector2(data["pos"].x - 70, data["pos"].y + 62), 15, Color("#f2eee5"))

func _build_nodes() -> void:
	for data in NODES:
		var node := GatherNode.new()
		node.name = "Node_" + String(data["id"])
		add_child(node)
		node.setup(data)
		node.player_near.connect(_on_node_near)
		node.player_left.connect(_on_node_left)

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var top_bar := ColorRect.new()
	top_bar.color = Color(0, 0, 0, 0.55)
	top_bar.anchor_right = 1.0
	top_bar.offset_bottom = 56
	hud.add_child(top_bar)
	info_label = _label(top_bar, "", Vector2(16, 14), 18, Color("#f2eee5"))
	clock_label = _label(top_bar, "", Vector2(640, 15), 16, Color("#d7b36a"))
	var journal_button := Button.new()
	journal_button.text = "Diário (J)"
	journal_button.position = Vector2(840, 8)
	journal_button.custom_minimum_size = Vector2(100, 40)
	journal_button.pressed.connect(open_journal)
	top_bar.add_child(journal_button)
	var inventory_button := Button.new()
	inventory_button.text = "Inventário (I)"
	inventory_button.position = Vector2(946, 8)
	inventory_button.custom_minimum_size = Vector2(120, 40)
	inventory_button.pressed.connect(open_inventory)
	top_bar.add_child(inventory_button)
	var map_button := Button.new()
	map_button.text = "Mapa (M)"
	map_button.position = Vector2(1072, 8)
	map_button.custom_minimum_size = Vector2(90, 40)
	map_button.pressed.connect(open_world_map)
	top_bar.add_child(map_button)
	var back := Button.new()
	back.text = "Voltar"
	back.position = Vector2(1168, 8)
	back.custom_minimum_size = Vector2(96, 40)
	back.pressed.connect(_return_to_main)
	top_bar.add_child(back)
	var bottom_bar := ColorRect.new()
	bottom_bar.color = Color(0, 0, 0, 0.55)
	bottom_bar.position = Vector2(0, 664)
	bottom_bar.size = Vector2(1280, 56)
	hud.add_child(bottom_bar)
	hint_label = _label(bottom_bar, "WASD/setas mover  •  E interagir/coletar  •  Tab alternar alvo  •  J diário  •  I inventário  •  M mapa-múndi  •  Saída sul volta à floresta", Vector2(16, 16), 16, Color("#f2eee5"))
	prompt_label = _label(hud, "", Vector2(340, 600), 18, Color("#d7b36a"))
	prompt_label.visible = false
	desc_bg = ColorRect.new()
	desc_bg.color = Color(0, 0, 0, 0.65)
	desc_bg.position = Vector2(290, 500)
	desc_bg.size = Vector2(700, 84)
	desc_bg.visible = false
	hud.add_child(desc_bg)
	desc_label = _label(hud, "", Vector2(310, 512), 17, Color("#f2eee5"))
	desc_label.size = Vector2(660, 64)
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.visible = false
	exit_button = Button.new()
	exit_button.text = "Voltar à floresta"
	exit_button.position = Vector2(440, 440)
	exit_button.custom_minimum_size = Vector2(400, 48)
	exit_button.visible = false
	exit_button.pressed.connect(_go_to_forest)
	hud.add_child(exit_button)

func _build_ambient() -> void:
	# O ambiente fica por cima do mundo e por baixo do HUD (o HUD é um
	# CanvasLayer). Sem janelas acesas nem lua na masmorra; sem NPCs.
	ambient = WorldAmbient.new()
	ambient.name = "WorldAmbient"
	add_child(ambient)
	ambient.setup(camera, hud, clock_label, [], false, [])

func _update_info() -> void:
	var character: Dictionary = GameState.active_character
	if character.is_empty():
		info_label.text = "Visitante — sem personagem ativo  •  Sala da Masmorra Escondida"
	else:
		info_label.text = "%s — %s  •  Origem: %s" % [
			character.get("name", "viajante"),
			character.get("race", ""),
			character.get("origin", ""),
		]

# ---------------------------------------------------------------- interação

func _on_body_entered(body: Node2D, data: Dictionary) -> void:
	if body != player:
		return
	if not nearby_places.has(data):
		nearby_places.append(data)
	exit_armed = false
	exit_button.visible = false
	_refresh_prompt()

func _on_body_exited(body: Node2D, data: Dictionary) -> void:
	if body != player:
		return
	nearby_places.erase(data)
	if target_override == "place" and current.get("id", "") == data.get("id", ""):
		target_override = ""
	_refresh_prompt()

func _on_node_near(node: GatherNode) -> void:
	if not nearby_nodes.has(node):
		nearby_nodes.append(node)
	_refresh_prompt()

func _on_node_left(node: GatherNode) -> void:
	nearby_nodes.erase(node)
	if target_override == "node" and current_node == node:
		target_override = ""
	_refresh_prompt()

# Tipos de alvo ao alcance agora, por ordem de ciclo do Tab.
func _kinds_present(nearest_place: Dictionary, nearest_node: GatherNode) -> Array[String]:
	var kinds: Array[String] = []
	if not nearest_place.is_empty():
		kinds.append("place")
	if nearest_node != null:
		kinds.append("node")
	return kinds

# Nome curto de um tipo de alvo, para o texto "Tab para alternar para ...".
func _kind_label(kind: String, nearest_place: Dictionary, nearest_node: GatherNode) -> String:
	if kind == "place" and not nearest_place.is_empty():
		return String(nearest_place["title"])
	if kind == "node" and nearest_node != null:
		return "%s (%s)" % [Materials.display_name(nearest_node.material_id), nearest_node.title]
	return ""

# Escolhe o alvo do E: o mais próximo do jogador, salvo se o Tab fixou
# outro alvo (e ele continua ao alcance). O prompt mostra sempre o
# alvo que o E vai ativar, e é recalculado a cada frame. O lugar e o
# nó por perto ficam guardados mesmo quando o alvo é outro, para o
# Tab voltar a eles.
func _refresh_prompt() -> void:
	if journal_open or inventory_open or world_map_open:
		return
	if nearby_places.is_empty() and nearby_nodes.is_empty():
		selected_kind = ""
		current = {}
		current_node = null
		target_override = ""
		prompt_label.visible = false
		return
	var nearest_place: Dictionary = {}
	var place_dist := INF
	for place in nearby_places:
		var d2: float = player.position.distance_to(Vector2(place["pos"]))
		if d2 < place_dist:
			place_dist = d2
			nearest_place = place
	var nearest_node: GatherNode = null
	var node_dist := INF
	for node in nearby_nodes:
		var d3: float = player.position.distance_to(node.global_position)
		if d3 < node_dist:
			node_dist = d3
			nearest_node = node
	var kinds := _kinds_present(nearest_place, nearest_node)
	if target_override != "" and not kinds.has(target_override):
		target_override = ""
	if target_override != "":
		selected_kind = target_override
	else:
		# O mais próximo vence; em empate, lugar antes de nó.
		selected_kind = "place"
		var best := place_dist
		if nearest_node != null and node_dist < best:
			selected_kind = "node"
	current = nearest_place
	current_node = nearest_node
	# Se o alvo selecionado não é a saída, desarma a saída.
	if selected_kind != "place" or String(current.get("id", "")) != "saida":
		if exit_armed:
			exit_armed = false
			exit_button.visible = false
	# O Tab leva ao próximo tipo ao alcance, em ciclo.
	var tab_hint := ""
	if kinds.size() > 1:
		var next_index := (kinds.find(selected_kind) + 1) % kinds.size()
		tab_hint = "  •  Tab para alternar para " + _kind_label(kinds[next_index], nearest_place, nearest_node)
	if selected_kind == "place":
		if exit_armed and String(current.get("id", "")) == "saida":
			prompt_label.text = "Pressione E novamente ou clique no botão para voltar à floresta."
		else:
			prompt_label.text = "Pressione E para interagir: " + String(current["title"]) + tab_hint
		prompt_label.visible = true
	elif selected_kind == "node":
		if current_node.is_depleted():
			prompt_label.text = "Esgotado: %s — volta mais tarde" % current_node.title + tab_hint
		else:
			prompt_label.text = "Pressione E para coletar: %s (%s)" % [Materials.display_name(current_node.material_id), current_node.title] + tab_hint
		prompt_label.visible = true

# Tab percorre os tipos de alvo ao alcance em ciclo (lugar -> nó ->
# lugar...). A escolha fica até o jogador sair do alcance.
func _switch_target() -> void:
	if journal_open or inventory_open or world_map_open:
		return
	var kinds := _kinds_present(current, current_node)
	if kinds.size() < 2:
		return
	if target_override == "":
		target_override = kinds[(kinds.find(selected_kind) + 1) % kinds.size()]
	else:
		target_override = kinds[(kinds.find(target_override) + 1) % kinds.size()]
	exit_armed = false
	exit_button.visible = false
	_refresh_prompt()

func try_interact() -> bool:
	# O alvo é o selecionado por _refresh_prompt (o mais próximo, ou o
	# fixado com Tab): lugar e nó já não competem pelo E.
	if selected_kind == "node" and current_node != null:
		_gather_node(current_node)
		return true
	if selected_kind != "place" or current.is_empty():
		return false
	var place: String = current["place"]
	if String(current["id"]) == "saida":
		GameState.record_visit(place)
		if exit_armed:
			_go_to_forest()
			return true
		exit_armed = true
		desc_label.text = String(current["description"])
		desc_label.visible = true
		desc_bg.visible = true
		exit_button.visible = true
		prompt_label.text = "Pressione E novamente ou clique no botão para voltar à floresta."
		return true
	GameState.record_visit(place)
	var deed: String = current.get("deed", "")
	if deed != "" and not GameState.active_character.is_empty():
		var deeds: Array = GameState.active_character.get("deeds", [])
		if not deeds.has(deed):
			GameState.record_deed(deed)
	desc_label.text = String(current["description"])
	desc_label.visible = true
	desc_bg.visible = true
	return true

# Coleta (Marco 4): 1 a 2 unidades por coleta; o nó regista a coleta
# e esgota ao fim de 3 (ver GatherNode). Sem personagem ativo não há
# coleta; com o inventário cheio, a coleta é bloqueada com uma
# mensagem em vez de falhar em silêncio.
func _gather_node(node: GatherNode) -> void:
	if node.is_depleted():
		desc_label.text = "Este nó está esgotado. Volta daqui a algumas horas — os nós voltam a crescer ao fim de 6 horas de jogo."
		desc_label.visible = true
		desc_bg.visible = true
		return
	if GameState.active_character.is_empty():
		desc_label.text = "Crie um personagem para coletar materiais."
		desc_label.visible = true
		desc_bg.visible = true
		return
	var result: Dictionary = GameState.add_to_inventory(node.material_id, randi_range(1, 2))
	var added := int(result.get("added", 0))
	if added <= 0:
		desc_label.text = "Inventário cheio (%d/%d). Não dá para coletar mais nada." % [GameState.inventory_total(), GameState.INVENTORY_CAPACITY]
		desc_label.visible = true
		desc_bg.visible = true
		return
	node.register_gather()
	desc_label.text = "Você coletou %d %s. (Inventário: %d/%d)" % [added, Materials.display_name(node.material_id), GameState.inventory_total(), GameState.INVENTORY_CAPACITY]
	desc_label.visible = true
	desc_bg.visible = true

# Saída a sul (dois E, ou o botão): volta para a Floresta da
# Travessia, com o spawn junto à entrada da masmorra.
func _go_to_forest() -> void:
	GameState.pending_spawn = Vector2(450, 800)
	get_tree().change_scene_to_file(FOREST_SCENE)

func _return_to_main() -> void:
	get_tree().change_scene_to_file(MAIN_SCENE)

# Diário (Marco 3): abre por cima do mapa e volta ao mesmo mapa ao
# fechar, sem mexer na posição do jogador. Enquanto está aberto, o
# jogador fica parado (física desligada).
func open_journal() -> void:
	if journal_open or inventory_open or world_map_open:
		return
	journal = load("res://scripts/journal.gd").new()
	journal.name = "Journal"
	# O diário fica por cima de tudo dentro do HUD (CanvasLayer).
	hud.add_child(journal)
	journal.closed.connect(_on_journal_closed)
	journal_open = true
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO

func _on_journal_closed() -> void:
	journal = null
	journal_open = false
	player.set_physics_process(true)

# Inventário (Marco 4): abre por cima do mapa e volta ao mesmo mapa ao
# fechar, sem mexer na posição do jogador. Enquanto está aberto, o
# jogador fica parado (física desligada) e o relógio pausa, como com
# o diário.
func open_inventory() -> void:
	if inventory_open or journal_open or world_map_open:
		return
	inventory = load("res://scripts/inventory.gd").new()
	inventory.name = "Inventory"
	# O inventário fica por cima de tudo dentro do HUD (CanvasLayer).
	hud.add_child(inventory)
	inventory.closed.connect(_on_inventory_closed)
	inventory_open = true
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO

func _on_inventory_closed() -> void:
	inventory = null
	inventory_open = false
	player.set_physics_process(true)

# Mapa-múndi (Etapa 1): abre por cima do mapa e volta ao mesmo mapa ao
# fechar, sem mexer na posição do jogador. Enquanto está aberto, o
# jogador fica parado (física desligada), como com o diário.
func open_world_map() -> void:
	if world_map_open or journal_open or inventory_open:
		return
	world_map = load("res://scripts/world_map.gd").new()
	world_map.name = "WorldMap"
	# O mapa-múndi fica por cima de tudo dentro do HUD (CanvasLayer).
	hud.add_child(world_map)
	world_map.closed.connect(_on_world_map_closed)
	world_map_open = true
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO

func _on_world_map_closed() -> void:
	world_map = null
	world_map_open = false
	player.set_physics_process(true)
