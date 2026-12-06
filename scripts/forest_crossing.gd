extends Node2D
## Floresta da Travessia — mapa de travessia entre a Cidade Humana e
## o Refúgio Élfico (Etapa 1).
## Mapa de 2560x1920, maior que a viewport de 1280x720, construído só
## com formas e cores desenhadas por código (sem assets externos),
## com o mesmo padrão de scripts/human_city.gd: chão, bordas,
## jogador+câmara, HUD, diário (J), inventário (I) e mapa-múndi (M),
## dia/noite e clima via WorldAmbient. SEM NPCs nesta etapa — o
## sistema de interação E/Tab com lugares e nós funciona igual.
## Layout: entrada sul vinda da Cidade Humana em (1280, 1872); uma
## ESTRADA larga de terra (512 px) desde a entrada sul até y=1150,
## onde TERMINA no marco "Fim da Estrada"; daí em diante só uma
## TRILHA (140 px) até à saída norte (1280, 100) para o Refúgio.
## A estrada usa ground_road.png, que é uma FAIXA vertical — a banda
## de terra com os sulcos fica no meio da textura (~x130–390 de
## 512 px) e há erva nas margens dos dois lados — por isso a estrada
## tem a largura de um tile inteiro (512 px, x 1024–1536), repetida
## só na vertical: num retângulo mais estreito só aparecia a margem
## de erva da esquerda. A entrada da masmorra fica a oeste, fora da
## trilha, em (450, 700): primeiro E regista a visita, o feito e um
## evento local, arma a entrada e mostra o botão; segundo E (ou o
## botão) entra na primeira sala da masmorra. Saída sul: dois E voltam
## à Cidade Humana. Saída norte: dois E vão para o Refúgio Élfico.
## Evento local: ao cruzar y=1150 para norte pela primeira vez em
## cada visita ao mapa, o banner avisa que a estrada termina ali.

const MAP_SIZE := Vector2(2560, 1920)
const WALL := 48.0
const MAIN_SCENE := "res://scenes/main.tscn"
const HUMAN_CITY_SCENE := "res://scenes/human_city.tscn"
const ELF_REFUGE_SCENE := "res://scenes/elf_refuge.tscn"
const DUNGEON_SCENE := "res://scenes/dungeon_room.tscn"
# Fim da estrada (y) e larguras da estrada e da trilha (px).
# Faixa sem árvores: fora de x 1000–1560 (ver const TREES), para não
# tapar nem a estrada larga nem a trilha.
const ROAD_END_Y := 1150.0
const ROAD_WIDTH := 512.0
const TRAIL_WIDTH := 140.0

var player: CharacterBody2D
var camera: Camera2D
var info_label: Label
var hint_label: Label
var prompt_label: Label
var desc_label: Label
var desc_bg: ColorRect
var exit_button: Button
var current: Dictionary = {}
# "masmorra", "saida_sul", "saida_norte" ou "": a saída armada com o
# primeiro E (o segundo E, ou o botão, faz a transição).
var armed_exit := ""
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
var _tree_index := 0
# Evento local do Fim da Estrada: já disparou nesta visita ao mapa?
var _road_end_seen := false
var _prev_player_y := 0.0

# Nós de coleta da Floresta da Travessia (Etapa 1): madeira nas
# árvores, ervas e cogumelos no chão da mata, cristal nas bordas.
const NODES := [
	{"id": "floresta_madeira_1", "material": "madeira", "title": "Árvore", "pos": Vector2(300, 300)},
	{"id": "floresta_madeira_2", "material": "madeira", "title": "Árvore", "pos": Vector2(2200, 400)},
	{"id": "floresta_ervas_1", "material": "ervas", "title": "Ervas", "pos": Vector2(700, 1500)},
	{"id": "floresta_ervas_2", "material": "ervas", "title": "Ervas", "pos": Vector2(2000, 1500)},
	{"id": "floresta_cogumelo_1", "material": "cogumelo", "title": "Cogumelos", "pos": Vector2(400, 1100)},
	{"id": "floresta_cogumelo_2", "material": "cogumelo", "title": "Cogumelos", "pos": Vector2(2100, 900)},
	{"id": "floresta_cristal_1", "material": "cristal", "title": "Cristal", "pos": Vector2(2300, 1700)},
]

# Cada interativo: id, título, posição, descrição, lugar registado no save
# e um feito opcional (só a entrada da masmorra dá um feito, e só uma vez).
const INTERACTABLES := [
	{
		"id": "fim_estrada", "title": "Fim da Estrada", "pos": Vector2(1280, 1150),
		"place": "Fim da Estrada",
		"description": "Fim da Estrada: aqui a estrada de terra acaba. Daqui em diante só a trilha continua, entre as árvores, até ao Refúgio Élfico.",
		"deed": "",
	},
	{
		"id": "masmorra", "title": "Entrada da Masmorra Escondida", "pos": Vector2(450, 700),
		"place": "Entrada da Masmorra Escondida",
		"description": "Entrada da Masmorra Escondida: uma boca escura na pedra, escondida entre as árvores, a oeste da trilha. Cheira a terra húmida e a pedra antiga. Ninguém sabe o que há lá dentro.",
		"deed": "Descobriu a masmorra escondida na floresta",
	},
	{
		"id": "saida_sul", "title": "Portão da Floresta — Cidade Humana", "pos": Vector2(1280, 1872),
		"place": "Portão da Floresta — Cidade Humana",
		"description": "Portão da Floresta — Cidade Humana: a saída sul da floresta, de volta à estrada e à cidade. Atrás fica a mata; à frente, as muralhas.",
		"deed": "",
	},
	{
		"id": "saida_norte", "title": "Trilha para o Refúgio Élfico", "pos": Vector2(1280, 100),
		"place": "Trilha para o Refúgio Élfico",
		"description": "Trilha para o Refúgio Élfico: o caminho continua para norte, entre as árvores, até ao refúgio escondido na floresta. Não há estrada — só a trilha.",
		"deed": "",
	},
]

# Árvores densas espalhadas, fora da faixa da estrada/trilha
# (x 1000–1560) e longe dos interativos e dos nós de coleta.
const TREES := [
	Vector2(200, 200), Vector2(550, 180), Vector2(850, 250),
	Vector2(150, 500), Vector2(700, 450), Vector2(900, 600),
	Vector2(250, 850), Vector2(650, 900), Vector2(850, 1000),
	Vector2(200, 1300), Vector2(550, 1350), Vector2(900, 1450),
	Vector2(150, 1750), Vector2(600, 1750),
	Vector2(1750, 200), Vector2(2100, 200), Vector2(2400, 250),
	Vector2(1700, 550), Vector2(2300, 650), Vector2(1750, 850),
	Vector2(2400, 1100), Vector2(1700, 1200), Vector2(2350, 1400),
	Vector2(1800, 1650),
]

func _ready() -> void:
	_build_ground()
	_build_walls()
	_build_trees()
	_build_dungeon_entrance()
	_build_road_end_marker()
	_build_player()
	_build_interactables()
	_build_nodes()
	_build_hud()
	_build_ambient()
	_update_info()
	GameState.record_visit("Floresta da Travessia")
	_prev_player_y = player.position.y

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
	_check_road_end()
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
		# Textura repetida por todo o retângulo (ex.: borda da floresta).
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
	var ground := Art.load_texture("ground_forest_dense.png")
	if ground != null:
		Art.tiled_rect(self, Vector2.ZERO, MAP_SIZE, ground)
	else:
		_rect(self, Vector2.ZERO, MAP_SIZE, Color("#243d28"))
	# Estrada de terra: 512 px de largura (x 1024–1536), desde a
	# entrada sul até ao Fim da Estrada (y=1150). A textura
	# ground_road.png é uma faixa vertical com a banda de terra no
	# meio e erva nas margens, por isso a estrada tem a largura de um
	# tile inteiro, repetida só na vertical.
	var road_tex := Art.load_texture("ground_road.png")
	if road_tex != null:
		var tw := road_tex.get_size().x
		Art.tiled_rect(self, Vector2(1280.0 - tw / 2.0, ROAD_END_Y), Vector2(tw, MAP_SIZE.y - ROAD_END_Y), road_tex)
	else:
		_rect(self, Vector2(1280.0 - ROAD_WIDTH / 2.0, ROAD_END_Y), Vector2(ROAD_WIDTH, MAP_SIZE.y - ROAD_END_Y), Color("#8a7a5a"))
	# Trilha de terra: 140 px de largura (x 1210–1350), do Fim da
	# Estrada (y=1150) até à saída norte.
	var trail_tex := Art.load_texture("ground_trail.png")
	if trail_tex != null:
		Art.tiled_rect(self, Vector2(1280.0 - TRAIL_WIDTH / 2.0, 0), Vector2(TRAIL_WIDTH, ROAD_END_Y), trail_tex)
	else:
		_rect(self, Vector2(1280.0 - TRAIL_WIDTH / 2.0, 0), Vector2(TRAIL_WIDTH, ROAD_END_Y), Color("#8a7a5a"))
	# Manchas de mata mais densa sobre o chão, fora da estrada/trilha.
	_rect(self, Vector2(120, 120), Vector2(700, 300), Color(0.05, 0.12, 0.05, 0.35))
	_rect(self, Vector2(1700, 120), Vector2(700, 300), Color(0.1, 0.25, 0.1, 0.3))
	_rect(self, Vector2(120, 1500), Vector2(700, 300), Color(0.05, 0.12, 0.05, 0.35))
	_rect(self, Vector2(1700, 1500), Vector2(700, 300), Color(0.1, 0.25, 0.1, 0.3))

func _build_walls() -> void:
	# A borda do mapa é a própria floresta densa: sólida, como a muralha humana.
	var edge_tex := Art.load_texture("ground_forest_dense.png")
	if edge_tex == null:
		edge_tex = Art.load_texture("ground_forest.png")
	var dark := Color(0.45, 0.5, 0.45)
	_solid_rect(Vector2(0, 0), Vector2(MAP_SIZE.x, WALL), Color("#1e3d24"), edge_tex, dark, true)
	_solid_rect(Vector2(0, MAP_SIZE.y - WALL), Vector2(MAP_SIZE.x, WALL), Color("#1e3d24"), edge_tex, dark, true)
	_solid_rect(Vector2(0, 0), Vector2(WALL, MAP_SIZE.y), Color("#1e3d24"), edge_tex, dark, true)
	_solid_rect(Vector2(MAP_SIZE.x - WALL, 0), Vector2(WALL, MAP_SIZE.y), Color("#1e3d24"), edge_tex, dark, true)
	_label(self, "FLORESTA DENSA", Vector2(1200, 12), 16, Color("#d7b36a"))

func _tree(pos: Vector2) -> void:
	# Árvore sólida: a colisão fica 64x64; o visual é a árvore
	# desenhada (docs/visual_identity.md), maior que a colisão, com a
	# copa a estender-se por cima. Sem textura, volta ao desenho antigo
	# de scripts/elf_refuge.gd.
	_tree_index += 1
	var body := StaticBody2D.new()
	body.position = pos + Vector2(32, 32)
	var shape := CollisionShape2D.new()
	var rect_shape := RectangleShape2D.new()
	rect_shape.size = Vector2(64, 64)
	shape.shape = rect_shape
	body.add_child(shape)
	add_child(body)
	var tex := Art.load_texture("tree_dense_a.png" if _tree_index % 2 == 1 else "tree_dense_b.png")
	if tex != null:
		var spr := Art.fit_sprite(tex, Vector2(110, 130))
		spr.position = Vector2(0, -18)
		body.add_child(spr)
	else:
		var trunk := ColorRect.new()
		trunk.color = Color("#2a4a26")
		trunk.size = Vector2(64, 64)
		trunk.position = Vector2(-32, -32)
		body.add_child(trunk)
		var canopy := ColorRect.new()
		canopy.color = Color("#3f6b35")
		canopy.size = Vector2(96, 44)
		canopy.position = Vector2(-48, -84)
		body.add_child(canopy)

func _build_trees() -> void:
	for pos in TREES:
		_tree(pos)

func _build_dungeon_entrance() -> void:
	# Boca da caverna a oeste, fora da trilha: sólida, 140x110, com
	# arte dungeon_entrance.png. Sem textura, volta ao desenho de
	# retângulos: pedra escura com uma abertura preta.
	var body := StaticBody2D.new()
	body.position = Vector2(450, 700)
	var shape := CollisionShape2D.new()
	var rect_shape := RectangleShape2D.new()
	rect_shape.size = Vector2(140, 110)
	shape.shape = rect_shape
	body.add_child(shape)
	var tex := Art.load_texture("dungeon_entrance.png")
	if tex != null:
		body.add_child(Art.fit_sprite(tex, Vector2(140, 110)))
	else:
		var stone := ColorRect.new()
		stone.color = Color("#3a3a40")
		stone.size = Vector2(140, 110)
		stone.position = Vector2(-70, -55)
		body.add_child(stone)
		var mouth := ColorRect.new()
		mouth.color = Color("#0a0a0c")
		mouth.size = Vector2(70, 80)
		mouth.position = Vector2(-35, -15)
		body.add_child(mouth)
	add_child(body)

func _build_road_end_marker() -> void:
	# Marco "Fim da Estrada": poste de madeira com uma tábua, mesmo
	# no fim da estrada larga. Não é sólido: o jogador aproxima-se
	# para ler o marco com E.
	_rect(self, Vector2(1274, 1110), Vector2(12, 50), Color("#6a4a2a"))
	_rect(self, Vector2(1230, 1100), Vector2(100, 26), Color("#8a6a3a"))
	_label(self, "FIM DA ESTRADA", Vector2(1218, 1068), 15, Color("#d7b36a"))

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
	# Ponto de entrada ao trocar de mapa (Etapa 1): da cidade
	# (1280, 1780), do refúgio (1280, 140), da masmorra (450, 800);
	# senão, o spawn padrão junto à entrada sul.
	if GameState.pending_spawn.x >= 0.0:
		player.position = GameState.pending_spawn
		GameState.pending_spawn = Vector2(-1, -1)
	else:
		player.position = Vector2(1280, 1780)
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
	hint_label = _label(bottom_bar, "WASD/setas mover  •  E interagir/coletar  •  Tab alternar alvo  •  J diário  •  I inventário  •  M mapa-múndi  •  Portão sul: Cidade Humana  •  Trilha norte: Refúgio Élfico", Vector2(16, 16), 16, Color("#f2eee5"))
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
	# Botão de saída: o texto muda conforme a saída armada (masmorra,
	# portão sul ou trilha norte); o clique faz a mesma transição que
	# o segundo E.
	exit_button = Button.new()
	exit_button.text = ""
	exit_button.position = Vector2(440, 440)
	exit_button.custom_minimum_size = Vector2(400, 48)
	exit_button.visible = false
	exit_button.pressed.connect(_on_exit_button_pressed)
	hud.add_child(exit_button)

func _build_ambient() -> void:
	# O ambiente fica por cima do mundo e por baixo do HUD (o HUD é um
	# CanvasLayer). Sem janelas acesas nem lua na floresta; sem NPCs.
	ambient = WorldAmbient.new()
	ambient.name = "WorldAmbient"
	add_child(ambient)
	ambient.setup(camera, hud, clock_label, [], false, [])

# ---------------------------------------------------------------- eventos locais

# Acontecimento local da Floresta da Travessia (Etapa 1): cruzar
# y=1150 para norte pela primeira vez em cada visita ao mapa. A cena
# é reconstruída a cada entrada, por isso a flag local basta; o
# jogador vindo do refúgio ou da masmorra já está a norte da linha e
# só dispara se voltar a cruzá-la para norte.
func _check_road_end() -> void:
	var y := player.position.y
	if not _road_end_seen and _prev_player_y > ROAD_END_Y and y <= ROAD_END_Y:
		_road_end_seen = true
		GameState.record_local_event("fim_da_estrada", "A estrada termina na Floresta da Travessia — só a trilha continua até ao Refúgio Élfico.")
		ambient.show_banner("A estrada termina aqui — só a trilha continua.")
	_prev_player_y = y

func _update_info() -> void:
	var character: Dictionary = GameState.active_character
	if character.is_empty():
		info_label.text = "Visitante — sem personagem ativo  •  Floresta da Travessia"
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
	armed_exit = ""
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

# Texto do prompt quando a saída armada espera o segundo E.
func _armed_prompt_text(exit_id: String) -> String:
	match exit_id:
		"masmorra":
			return "Pressione E novamente ou clique no botão para entrar na masmorra."
		"saida_sul":
			return "Pressione E novamente ou clique no botão para voltar à Cidade Humana."
		"saida_norte":
			return "Pressione E novamente ou clique no botão para seguir para o Refúgio Élfico."
	return "Pressione E novamente ou clique no botão para sair."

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
	# Se o alvo selecionado não é a saída armada, desarma a saída.
	if selected_kind != "place" or String(current.get("id", "")) != armed_exit:
		if armed_exit != "":
			armed_exit = ""
			exit_button.visible = false
	# O Tab leva ao próximo tipo ao alcance, em ciclo.
	var tab_hint := ""
	if kinds.size() > 1:
		var next_index := (kinds.find(selected_kind) + 1) % kinds.size()
		tab_hint = "  •  Tab para alternar para " + _kind_label(kinds[next_index], nearest_place, nearest_node)
	if selected_kind == "place":
		if armed_exit != "" and String(current.get("id", "")) == armed_exit:
			prompt_label.text = _armed_prompt_text(armed_exit)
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
	armed_exit = ""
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
	var exit_id := String(current["id"])
	if exit_id == "masmorra":
		GameState.record_visit(place)
		if armed_exit == "masmorra":
			_enter_dungeon()
			return true
		# Descoberta da masmorra: feito e evento local só uma vez.
		var deed: String = current.get("deed", "")
		if deed != "" and not GameState.active_character.is_empty():
			var deeds: Array = GameState.active_character.get("deeds", [])
			if not deeds.has(deed):
				GameState.record_deed(deed)
				GameState.record_local_event("masmorra_descoberta", "Descobriu a entrada da masmorra escondida na Floresta da Travessia.")
		armed_exit = "masmorra"
		desc_label.text = String(current["description"])
		desc_label.visible = true
		desc_bg.visible = true
		exit_button.text = "Entrar na masmorra"
		exit_button.visible = true
		prompt_label.text = _armed_prompt_text("masmorra")
		return true
	if exit_id == "saida_sul":
		GameState.record_visit(place)
		if armed_exit == "saida_sul":
			_go_to_human_city()
			return true
		armed_exit = "saida_sul"
		desc_label.text = String(current["description"])
		desc_label.visible = true
		desc_bg.visible = true
		exit_button.text = "Voltar à Cidade Humana"
		exit_button.visible = true
		prompt_label.text = _armed_prompt_text("saida_sul")
		return true
	if exit_id == "saida_norte":
		GameState.record_visit(place)
		if armed_exit == "saida_norte":
			_go_to_elf_refuge()
			return true
		armed_exit = "saida_norte"
		desc_label.text = String(current["description"])
		desc_label.visible = true
		desc_bg.visible = true
		exit_button.text = "Seguir para o Refúgio Élfico"
		exit_button.visible = true
		prompt_label.text = _armed_prompt_text("saida_norte")
		return true
	GameState.record_visit(place)
	var deed2: String = current.get("deed", "")
	if deed2 != "" and not GameState.active_character.is_empty():
		var deeds2: Array = GameState.active_character.get("deeds", [])
		if not deeds2.has(deed2):
			GameState.record_deed(deed2)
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

# O botão de saída faz a mesma transição que o segundo E na saída armada.
func _on_exit_button_pressed() -> void:
	match armed_exit:
		"masmorra":
			_enter_dungeon()
		"saida_sul":
			_go_to_human_city()
		"saida_norte":
			_go_to_elf_refuge()

func _enter_dungeon() -> void:
	GameState.pending_spawn = Vector2(640, 600)
	get_tree().change_scene_to_file(DUNGEON_SCENE)

func _go_to_human_city() -> void:
	GameState.pending_spawn = Vector2(960, 1130)
	get_tree().change_scene_to_file(HUMAN_CITY_SCENE)

func _go_to_elf_refuge() -> void:
	GameState.pending_spawn = Vector2(960, 1130)
	get_tree().change_scene_to_file(ELF_REFUGE_SCENE)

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
