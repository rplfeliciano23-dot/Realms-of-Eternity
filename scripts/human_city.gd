extends Node2D
## Cidade Humana — primeiro mapa jogável (Marco 2).
## Mapa de 1920x1280, maior que a viewport de 1280x720, construído só com
## formas e cores desenhadas por código (sem assets externos).
## Conteúdo: muralhas, ruas, praça com fonte, mercado, oficina do ferreiro,
## casas e o portão sul. Interação com a tecla E (Area2D).
## O portão é a transição de saída: primeiro E mostra o botão de saída,
## um segundo E (ou o botão) segue para a Floresta da Travessia
## (Etapa 1); o botão "Voltar" do HUD continua a voltar à origem.
## Marco 3: dois NPCs com rotina e diálogo contextual (scripts/npc.gd) —
## Marta, mercadora do mercado, e Borin, ferreiro. Conversar (E) abre
## o painel de diálogo; E avança as falas e Esc fecha. A rotina do NPC
## pausa enquanto ele conversa e retoma depois.
## Interação (correção do conflito E): quando um NPC e um lugar estão
## ao alcance ao mesmo tempo, o E ativa o alvo mais próximo do jogador
## e o prompt mostra sempre esse alvo; Tab alterna para o outro alvo,
## para os dois serem alcançáveis do mesmo sítio.
## Marco 4: nós de coleta (scripts/gather_node.gd) e inventário
## (scripts/inventory.gd, tecla I). Um nó ao alcance é um terceiro tipo
## de alvo: o E ativa o mais próximo entre NPC, lugar e nó, e o Tab
## percorre os três, para todos serem alcançáveis do mesmo sítio.
## Marco 3 (reações a legados): Memorial dos Caídos a sudoeste da
## praça — E presta homenagem ao legado mais recente sem homenagem.

const MAP_SIZE := Vector2(1920, 1280)
const WALL := 48.0
const MAIN_SCENE := "res://scenes/main.tscn"

var player: CharacterBody2D
var camera: Camera2D
var info_label: Label
var hint_label: Label
var prompt_label: Label
var desc_label: Label
var desc_bg: ColorRect
var gate_button: Button
var current: Dictionary = {}
var gate_armed := false
# Alvos ao alcance agora (o E ativa o selecionado, ver _refresh_prompt).
var nearby_npcs: Array[NPC] = []
var nearby_places: Array = []
var nearby_nodes: Array[GatherNode] = []
# "npc", "place" ou "node": alvo fixado com Tab; "" = o mais próximo vence.
var target_override := ""
# "npc", "place", "node" ou "": o alvo que o E vai ativar neste momento.
var selected_kind := ""
var current_node: GatherNode = null

var npcs: Array[NPC] = []
var current_npc: NPC = null
var talking_npc: NPC = null
var dialogue_open := false
var dialogue_lines: Array[String] = []
var dialogue_index := 0
var dialogue_bg: ColorRect
var dialogue_name_label: Label
var dialogue_label: Label
var dialogue_hint_label: Label

var journal: Control = null
var journal_open := false
var inventory: Control = null
var inventory_open := false
var world_map: Control = null
var world_map_open := false
var hud: CanvasLayer = null
var clock_label: Label = null
var ambient: WorldAmbient = null

# Nós de coleta da Cidade Humana (Marco 4): pedra e ferro perto da
# oficina e das muralhas, ervas nos jardins e madeira nas árvores.
# O veio de ferro (1560, 640) fica entre a Oficina e a rota do Borin,
# para NPC, lugar e nó poderem estar ao alcance ao mesmo tempo.
const NODES := [
	{"id": "cidade_pedra_1", "material": "pedra", "title": "Rocha", "pos": Vector2(200, 150)},
	{"id": "cidade_pedra_2", "material": "pedra", "title": "Rocha", "pos": Vector2(1700, 150)},
	{"id": "cidade_ferro_1", "material": "ferro", "title": "Veio de Ferro", "pos": Vector2(1560, 640)},
	{"id": "cidade_ferro_2", "material": "ferro", "title": "Veio de Ferro", "pos": Vector2(1700, 400)},
	{"id": "cidade_ervas_1", "material": "ervas", "title": "Ervas", "pos": Vector2(700, 150)},
	{"id": "cidade_ervas_2", "material": "ervas", "title": "Ervas", "pos": Vector2(1150, 1050)},
	{"id": "cidade_madeira_1", "material": "madeira", "title": "Árvore", "pos": Vector2(1150, 150)},
]

# Cada interativo: id, título, posição, descrição, lugar registado no save
# e um feito opcional (só a oficina dá um feito, e só uma vez).
const INTERACTABLES := [
	{
		"id": "mercado", "title": "Mercado", "pos": Vector2(450, 540),
		"place": "Mercado da Cidade Humana",
		"description": "Mercado da Cidade Humana: barracas de pão, frutas e tecidos. Os mercadores trocam notícias das rotas comerciais.",
		"deed": "",
	},
	{
		"id": "oficina", "title": "Oficina do Ferreiro", "pos": Vector2(1470, 540),
		"place": "Oficina do Ferreiro",
		"description": "Oficina do Ferreiro: o calor da forja, martelos e metal. Aqui nascem as ferramentas e as armas da cidade.",
		"deed": "Conheceu o ferreiro da Cidade Humana",
	},
	{
		"id": "fonte", "title": "Fonte da Praça", "pos": Vector2(960, 610),
		"place": "Fonte da Praça",
		"description": "Fonte da Praça: água fresca no centro da cidade. Dizem que moedas jogadas aqui trazem sorte nas viagens.",
		"deed": "",
	},
	{
		# Memorial dos Caídos (Marco 3 — reações a legados): a sudoeste
		# da praça, perto da fonte, longe dos waypoints da Marta e dos
		# nós de coleta. A descrição é dinâmica (ver _pay_respects).
		"id": "memorial", "title": "Memorial dos Caídos", "pos": Vector2(760, 780),
		"place": "Memorial dos Caídos",
		"description": "Memorial dos Caídos: uma pedra onde ficam gravados os nomes de quem partiu. Pressione E para prestar homenagem.",
		"deed": "",
	},
	{
		"id": "portao", "title": "Portão da Cidade", "pos": Vector2(960, 1150),
		"place": "Portão da Cidade Humana",
		"description": "Portão da Cidade: a saída sul, guardada e aberta para as rotas comerciais. Além dele fica a Floresta da Travessia, e a estrada que a atravessa até ao Refúgio Élfico.",
		"deed": "",
	},
]

# NPCs da Cidade Humana (Marco 3). Os campos de diálogo usam {name} para
# o nome do jogador e {talks} para o número da conversa atual.
const NPC_DEFS := [
	{
		"id": "mercadora_marta", "name": "Marta", "role": "Mercadora do Mercado",
		"color": Color("#c96a4a"), "home_race": "Humano", "home_place": "Cidade Humana",
		"legacy_place": "Mercado da Cidade Humana",
		"pos": Vector2(650, 560),
		"waypoints": [Vector2(650, 560), Vector2(760, 650), Vector2(560, 700)],
		"context_place": "Oficina do Ferreiro", "context_deed": "Conheceu o ferreiro da Cidade Humana",
		"context_deed_line": "Ah, você já falou com o Borin! O ferreiro gostou de você, dá para ver. Ele não elogia qualquer um.",
		"context_place_line": "Se passar pela oficina, diga ao Borin que o pão de hoje saiu do forno há pouco.",
		"context_default_line": "Pão fresco, frutas da estação e tecidos das rotas comerciais. Quer ver o que chegou hoje?",
		"fair_line": "Hoje é dia de feira, {name}! As barracas estão cheias desde as oito — o melhor pão da cidade sai nestas manhãs.",
		"night_line": "A esta hora o mercado já dorme, {name}. Só as lanternas ficam acordadas — e eu, a contar as moedas do dia.",
		"rain_line": "Chuva no mercado, {name}... O pão fica húmido, mas as conversas ficam mais longas. Quer se abrigar aqui?",
		"first_greeting": "Olá, {name}! Sou Marta, mercadora deste mercado. Primeira vez por aqui, não é?",
		"repeat_greeting": "Ora, {name}! Já é a {talks}ª vez que paramos para conversar. O mercado fica melhor com visitas.",
		"foreign_line": "Uma elfa no meu mercado! Suas moedas brilham como as folhas da floresta, mas valem o mesmo aqui.",
		"local_line": "É bom ver um rosto da cidade por aqui. Os nossos sempre encontram o que procuram no mercado.",
		"farewell": "Volte sempre, {name}. O mercado estará aqui, chova ou faça sol.",
	},
	{
		"id": "ferreiro_borin", "name": "Borin", "role": "Ferreiro",
		"color": Color("#7a7a8a"), "home_race": "Humano", "home_place": "Cidade Humana",
		"legacy_place": "Oficina do Ferreiro",
		"pos": Vector2(1470, 680),
		# Longe do centro da Oficina (1470,540): >=120 px, para o
		# Borin não ficar em cima do interativo da Oficina.
		"waypoints": [Vector2(1470, 680), Vector2(1330, 660), Vector2(1620, 660)],
		"context_place": "Mercado da Cidade Humana", "context_deed": "",
		"context_deed_line": "",
		"context_place_line": "Já passou pelo mercado hoje? A Marta tem pão fresco, e o dia fica mais leve com o estômago cheio.",
		"context_default_line": "A forja não para. Martelo, metal e paciência: é assim que nascem as ferramentas da cidade.",
		"night_line": "A noite cai e a forja descansa, {name}. O metal arrefece, o martelo cala-se. Volte de dia, que o fogo estará aceso.",
		"rain_line": "Chuva lá fora, {name}, e aqui dentro o vapor da forja. O ferro não gosta de água fria — nem eu.",
		"first_greeting": "Hm, {name}. Sou Borin, ferreiro desta oficina. Não me interrompa sem motivo... ou traga um bom motivo.",
		"repeat_greeting": "De volta, {name}? Já conversamos {talks} vezes. A forja lembra de quem volta.",
		"foreign_line": "Um elfo na minha forja... seus arcos são leves demais para o meu gosto, mas respeito quem trabalha a madeira.",
		"local_line": "Um dos nossos. Se precisar de uma ferramenta que dure, você veio ao lugar certo.",
		"farewell": "Vá com cuidado, {name}. E se a lâmina quebrar, volte aqui.",
	},
]

func _ready() -> void:
	_build_ground()
	_build_walls()
	_build_buildings()
	_build_memorial()
	_build_player()
	_build_npcs()
	_build_interactables()
	_build_nodes()
	_build_hud()
	_build_ambient()
	_update_info()
	# Entrar no lugar é descobri-lo (docs/world_map.md §5.2): regista
	# a visita ao entrar, como a floresta e a sala da masmorra fazem.
	# (Antes, só a tela de origem registava a cidade — um elfo a entrar
	# na Cidade Humana ficava sem a visita no save e no mapa-múndi.)
	GameState.record_visit("Cidade Humana")

func _process(_delta: float) -> void:
	# Com o diário aberto, é ele que trata Esc/J; o mapa fica parado
	# (jogador e NPCs sem física) até o diário fechar.
	if journal_open:
		return
	if Input.is_action_just_pressed("journal"):
		open_journal()
		return
	# Com o inventário aberto, é ele que trata Esc/I; o mapa fica
	# parado (jogador e NPCs sem física, relógio parado).
	if inventory_open:
		return
	if Input.is_action_just_pressed("inventory"):
		open_inventory()
		return
	# Com o mapa-múndi aberto, é ele que trata Esc/M; o mapa fica
	# parado (jogador e NPCs sem física) até o mapa-múndi fechar.
	if world_map_open:
		return
	if Input.is_action_just_pressed("world_map"):
		open_world_map()
		return
	if dialogue_open:
		if Input.is_action_just_pressed("interact"):
			advance_dialogue()
		elif Input.is_action_just_pressed("ui_cancel"):
			close_dialogue()
		return
	# O relógio só avança aqui, com o jogo a correr: pausa com o
	# diário ou o diálogo aberto (ver WorldAmbient.tick).
	ambient.tick(_delta)
	_check_local_events()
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
		# Textura repetida por todo o retângulo (ex.: muralhas).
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
	# Chão com textura (docs/visual_identity.md); sem textura, voltam
	# os retângulos coloridos antigos.
	var ground := Art.load_texture("ground_city.png")
	var street := Art.load_texture("ground_street.png")
	if ground != null:
		Art.tiled_rect(self, Vector2.ZERO, MAP_SIZE, ground)
	else:
		_rect(self, Vector2.ZERO, MAP_SIZE, Color("#5d6b4f"))
	if street != null:
		# Ruas de pedra e praça central.
		Art.tiled_rect(self, Vector2(0, 600), Vector2(1920, 140), street)
		Art.tiled_rect(self, Vector2(890, 0), Vector2(140, 1280), street)
		Art.tiled_rect(self, Vector2(820, 530), Vector2(280, 280), street)
	else:
		_rect(self, Vector2(0, 600), Vector2(1920, 140), Color("#8d8578"))
		_rect(self, Vector2(890, 0), Vector2(140, 1280), Color("#8d8578"))
		_rect(self, Vector2(820, 530), Vector2(280, 280), Color("#a89a7d"))

func _build_walls() -> void:
	var wall_tex := Art.load_texture("ground_street.png")
	var dark := Color(0.45, 0.45, 0.45)
	_solid_rect(Vector2(0, 0), Vector2(1920, WALL), Color("#5a5148"), wall_tex, dark, true)
	_solid_rect(Vector2(0, MAP_SIZE.y - WALL), Vector2(1920, WALL), Color("#5a5148"), wall_tex, dark, true)
	_solid_rect(Vector2(0, 0), Vector2(WALL, MAP_SIZE.y), Color("#5a5148"), wall_tex, dark, true)
	_solid_rect(Vector2(MAP_SIZE.x - WALL, 0), Vector2(WALL, MAP_SIZE.y), Color("#5a5148"), wall_tex, dark, true)
	_label(self, "MURALHA NORTE", Vector2(860, 12), 16, Color("#d7b36a"))

func _build_buildings() -> void:
	# Mercado, a oeste da praça.
	_solid_rect(Vector2(280, 260), Vector2(340, 220), Color("#8a5a3a"), Art.load_texture("market.png"))
	_label(self, "MERCADO", Vector2(390, 350), 22, Color("#f2eee5"))
	# Oficina do ferreiro, a leste da praça.
	_solid_rect(Vector2(1300, 260), Vector2(340, 220), Color("#6a6a72"), Art.load_texture("forge.png"))
	_label(self, "OFICINA", Vector2(1410, 350), 22, Color("#f2eee5"))
	# Casas ao sul (a mesma arte, com uma ligeira variação de cor).
	_solid_rect(Vector2(280, 880), Vector2(260, 180), Color("#7a6a4a"), Art.load_texture("house.png"))
	_label(self, "CASA", Vector2(370, 950), 18, Color("#f2eee5"))
	_solid_rect(Vector2(700, 880), Vector2(260, 180), Color("#5a6a7a"), Art.load_texture("house.png"), Color(0.9, 0.95, 1.05))
	_label(self, "CASA", Vector2(790, 950), 18, Color("#f2eee5"))
	_solid_rect(Vector2(1360, 880), Vector2(260, 180), Color("#7a5a5a"), Art.load_texture("house.png"), Color(1.05, 0.95, 0.9))
	_label(self, "CASA", Vector2(1450, 950), 18, Color("#f2eee5"))
	# Fonte da praça (sólida, no centro-norte da praça).
	_solid_rect(Vector2(915, 455), Vector2(90, 90), Color("#4a7a9a"), Art.load_texture("fountain.png"))
	_label(self, "FONTE", Vector2(925, 485), 16, Color("#f2eee5"))
	# Portão sul: porta visual na muralha, com colisão própria.
	_solid_rect(Vector2(880, MAP_SIZE.y - WALL - 52), Vector2(160, 52), Color("#3a2f22"))
	_label(self, "PORTÃO", Vector2(905, MAP_SIZE.y - WALL - 44), 18, Color("#d7b36a"))

func _build_memorial() -> void:
	# Memorial dos Caídos (Marco 3 — reações a legados): laje de pedra
	# a sudoeste da praça, perto da fonte. Não é sólido: o jogador
	# aproxima-se para prestar homenagem com E.
	var tex := Art.load_texture("memorial.png")
	if tex != null:
		var spr := Art.fit_sprite(tex, Vector2(60, 80))
		spr.position = Vector2(760, 780)
		add_child(spr)
	else:
		_rect(self, Vector2(730, 740), Vector2(60, 80), Color("#5a5a60"))
		_rect(self, Vector2(730, 740), Vector2(60, 12), Color("#8a8a92"))
	_label(self, "MEMORIAL", Vector2(725, 830), 15, Color("#d7b36a"))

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
	# Ponto de entrada ao trocar de mapa (Etapa 1): vindo da floresta,
	# o jogador aparece junto ao portão; senão, o spawn padrão.
	if GameState.pending_spawn.x >= 0.0:
		player.position = GameState.pending_spawn
		GameState.pending_spawn = Vector2(-1, -1)
	else:
		player.position = Vector2(960, 700)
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

func _build_npcs() -> void:
	for data in NPC_DEFS:
		var npc := NPC.new()
		npc.name = "NPC_" + String(data["id"])
		add_child(npc)
		npc.setup(data)
		npc.player_near.connect(_on_npc_near)
		npc.player_left.connect(_on_npc_left)
		npcs.append(npc)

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
	hint_label = _label(bottom_bar, "WASD/setas mover  •  E interagir/conversar/coletar  •  Tab alternar alvo  •  J diário  •  I inventário  •  M mapa-múndi  •  Portão sul leva à Floresta da Travessia", Vector2(16, 16), 16, Color("#f2eee5"))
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
	gate_button = Button.new()
	gate_button.text = "Sair pelo portão — Floresta da Travessia"
	gate_button.position = Vector2(440, 440)
	gate_button.custom_minimum_size = Vector2(400, 48)
	gate_button.visible = false
	gate_button.pressed.connect(_go_to_forest)
	hud.add_child(gate_button)
	# Painel de diálogo com NPCs (Marco 3).
	dialogue_bg = ColorRect.new()
	dialogue_bg.color = Color(0, 0, 0, 0.75)
	dialogue_bg.position = Vector2(240, 470)
	dialogue_bg.size = Vector2(800, 150)
	dialogue_bg.visible = false
	hud.add_child(dialogue_bg)
	dialogue_name_label = _label(hud, "", Vector2(260, 482), 19, Color("#d7b36a"))
	dialogue_name_label.visible = false
	dialogue_label = _label(hud, "", Vector2(260, 514), 17, Color("#f2eee5"))
	dialogue_label.size = Vector2(760, 64)
	dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_label.visible = false
	dialogue_hint_label = _label(hud, "E para continuar  •  Esc para fechar", Vector2(260, 586), 14, Color("#d7b36a"))
	dialogue_hint_label.visible = false

func _build_ambient() -> void:
	# O ambiente fica por cima do mundo e por baixo do HUD (o HUD é um
	# CanvasLayer). Janelas acesas nas casas; sem lua na cidade (a lua
	# brilha na Clareira, no Refúgio).
	ambient = WorldAmbient.new()
	ambient.name = "WorldAmbient"
	add_child(ambient)
	ambient.setup(camera, hud, clock_label,
		[Vector2(350, 930), Vector2(430, 960), Vector2(770, 930), Vector2(1430, 930)],
		false, npcs)

# ---------------------------------------------------------------- eventos locais

# Acontecimentos locais da Cidade Humana (Marco 3): disparam uma vez
# por travessia, usando a hora e o clima anteriores ao fotograma
# (ambient.prev_hour / prev_weather). Se o relógio ou o clima mudarem
# por API (set_time / set_weather / advance_clock), a verificação tem
# de correr antes do próximo tick, senão a travessia passa despercebida.
func _check_local_events() -> void:
	# Feira da manhã: cruzar as 08:00 dispara uma vez por dia.
	if ambient.prev_hour >= 0.0 and ambient.prev_hour < 8.0 and GameState.hour() >= 8.0:
		GameState.record_local_event("feira_manha", "Feira da manhã no Mercado da Cidade Humana.")
		ambient.show_banner("A feira da manhã começou no Mercado!")
	# Chuva a começar: uma vez por mudança de clima.
	if ambient.prev_weather != "" and ambient.prev_weather != WorldClock.WEATHER_RAIN and GameState.world_weather == WorldClock.WEATHER_RAIN:
		GameState.record_local_event("chuva_comecou", "Começou a chover na Cidade Humana.")
		ambient.show_banner("Começou a chover!")
	# A feira está ativa das 08:00 às 12:00 (linha de diálogo da Marta).
	var fair := GameState.hour() >= 8.0 and GameState.hour() < 12.0
	for npc in npcs:
		if npc.npc_id == "mercadora_marta":
			npc.fair_active = fair

func _update_info() -> void:
	var character: Dictionary = GameState.active_character
	if character.is_empty():
		info_label.text = "Visitante — sem personagem ativo  •  Cidade Humana"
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
	gate_armed = false
	gate_button.visible = false
	_refresh_prompt()

func _on_body_exited(body: Node2D, data: Dictionary) -> void:
	if body != player:
		return
	nearby_places.erase(data)
	if target_override == "place" and current.get("id", "") == data.get("id", ""):
		target_override = ""
	_refresh_prompt()

func _on_npc_near(npc: NPC) -> void:
	if not nearby_npcs.has(npc):
		nearby_npcs.append(npc)
	_refresh_prompt()

func _on_npc_left(npc: NPC) -> void:
	nearby_npcs.erase(npc)
	if target_override == "npc" and current_npc == npc:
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
func _kinds_present(nearest_npc: NPC, nearest_place: Dictionary, nearest_node: GatherNode) -> Array[String]:
	var kinds: Array[String] = []
	if nearest_npc != null:
		kinds.append("npc")
	if not nearest_place.is_empty():
		kinds.append("place")
	if nearest_node != null:
		kinds.append("node")
	return kinds

# Nome curto de um tipo de alvo, para o texto "Tab para alternar para ...".
func _kind_label(kind: String, nearest_npc: NPC, nearest_place: Dictionary, nearest_node: GatherNode) -> String:
	if kind == "npc" and nearest_npc != null:
		return "%s (%s)" % [nearest_npc.npc_name, nearest_npc.role]
	if kind == "place" and not nearest_place.is_empty():
		return String(nearest_place["title"])
	if kind == "node" and nearest_node != null:
		return "%s (%s)" % [Materials.display_name(nearest_node.material_id), nearest_node.title]
	return ""

# Escolhe o alvo do E: o mais próximo do jogador, salvo se o Tab fixou
# outro alvo (e ele continua ao alcance). O prompt mostra sempre o
# alvo que o E vai ativar, e é recalculado a cada frame, porque o NPC
# anda e as distâncias mudam. O lugar e o nó por perto ficam guardados
# mesmo quando o alvo é outro, para o Tab voltar a eles.
func _refresh_prompt() -> void:
	if dialogue_open or journal_open or inventory_open or world_map_open:
		return
	if nearby_npcs.is_empty() and nearby_places.is_empty() and nearby_nodes.is_empty():
		selected_kind = ""
		current_npc = null
		current = {}
		current_node = null
		target_override = ""
		prompt_label.visible = false
		return
	var nearest_npc: NPC = null
	var npc_dist := INF
	for npc in nearby_npcs:
		var d: float = player.position.distance_to(npc.global_position)
		if d < npc_dist:
			npc_dist = d
			nearest_npc = npc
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
	var kinds := _kinds_present(nearest_npc, nearest_place, nearest_node)
	if target_override != "" and not kinds.has(target_override):
		target_override = ""
	if target_override != "":
		selected_kind = target_override
	else:
		# O mais próximo vence; em empate, NPC antes de lugar, lugar
		# antes de nó.
		selected_kind = "npc"
		var best := npc_dist
		if not nearest_place.is_empty() and place_dist < best:
			selected_kind = "place"
			best = place_dist
		if nearest_node != null and node_dist < best:
			selected_kind = "node"
	current_npc = nearest_npc
	current = nearest_place
	current_node = nearest_node
	# Se o alvo selecionado não é a saída, desarma a saída.
	if selected_kind != "place" or String(current.get("id", "")) != "portao":
		if gate_armed:
			gate_armed = false
			gate_button.visible = false
	# O Tab leva ao próximo tipo ao alcance, em ciclo.
	var tab_hint := ""
	if kinds.size() > 1:
		var next_index := (kinds.find(selected_kind) + 1) % kinds.size()
		tab_hint = "  •  Tab para alternar para " + _kind_label(kinds[next_index], nearest_npc, nearest_place, nearest_node)
	if selected_kind == "npc":
		prompt_label.text = "Pressione E para conversar: %s (%s)" % [current_npc.npc_name, current_npc.role] + tab_hint
		prompt_label.visible = true
	elif selected_kind == "place":
		if gate_armed and String(current.get("id", "")) == "portao":
			prompt_label.text = "Pressione E novamente ou clique no botão para sair pelo portão."
		else:
			prompt_label.text = "Pressione E para interagir: " + String(current["title"]) + tab_hint
		prompt_label.visible = true
	elif selected_kind == "node":
		if current_node.is_depleted():
			prompt_label.text = "Esgotado: %s — volta mais tarde" % current_node.title + tab_hint
		else:
			prompt_label.text = "Pressione E para coletar: %s (%s)" % [Materials.display_name(current_node.material_id), current_node.title] + tab_hint
		prompt_label.visible = true

# Tab percorre os tipos de alvo ao alcance em ciclo (NPC -> lugar ->
# nó -> NPC...). A escolha fica até o jogador sair do alcance ou
# fechar um diálogo.
func _switch_target() -> void:
	if dialogue_open or journal_open or inventory_open or world_map_open:
		return
	var kinds := _kinds_present(current_npc, current, current_node)
	if kinds.size() < 2:
		return
	var current_index := kinds.find(selected_kind)
	if target_override == "":
		target_override = kinds[(current_index + 1) % kinds.size()]
	else:
		target_override = kinds[(kinds.find(target_override) + 1) % kinds.size()]
	gate_armed = false
	gate_button.visible = false
	_refresh_prompt()

func start_dialogue(npc: NPC) -> void:
	# As falas são geradas com a memória atual (antes de registar
	# esta conversa), para a primeira conversa mostrar a saudação
	# de primeiro encontro.
	dialogue_lines = npc.build_dialogue()
	dialogue_index = 0
	talking_npc = npc
	npc.talking = true
	dialogue_open = true
	GameState.record_npc_talk(npc.npc_id)
	prompt_label.visible = false
	desc_label.visible = false
	desc_bg.visible = false
	gate_button.visible = false
	dialogue_name_label.text = "%s — %s" % [npc.npc_name, npc.role]
	dialogue_name_label.visible = true
	dialogue_label.text = String(dialogue_lines[0]) if not dialogue_lines.is_empty() else ""
	dialogue_label.visible = true
	dialogue_bg.visible = true
	dialogue_hint_label.visible = true

func advance_dialogue() -> void:
	dialogue_index += 1
	if dialogue_index >= dialogue_lines.size():
		close_dialogue()
		return
	dialogue_label.text = String(dialogue_lines[dialogue_index])

func close_dialogue() -> void:
	dialogue_open = false
	dialogue_bg.visible = false
	dialogue_name_label.visible = false
	dialogue_label.visible = false
	dialogue_hint_label.visible = false
	if talking_npc != null:
		talking_npc.talking = false
		talking_npc = null
	# A fixação do Tab não sobrevive ao fecho do diálogo: o prompt volta
	# a mostrar o alvo mais próximo.
	target_override = ""
	_refresh_prompt()

func try_interact() -> bool:
	# O alvo é o selecionado por _refresh_prompt (o mais próximo, ou o
	# fixado com Tab): NPC, lugar e nó já não competem pelo E.
	if selected_kind == "node" and current_node != null:
		_gather_node(current_node)
		return true
	if selected_kind == "npc" and current_npc != null:
		start_dialogue(current_npc)
		return true
	if selected_kind != "place" or current.is_empty():
		return false
	var place: String = current["place"]
	if String(current["id"]) == "memorial":
		GameState.record_visit(place)
		_pay_respects()
		return true
	if String(current["id"]) == "portao":
		GameState.record_visit(place)
		if gate_armed:
			_go_to_forest()
			return true
		gate_armed = true
		desc_label.text = String(current["description"])
		desc_label.visible = true
		desc_bg.visible = true
		gate_button.visible = true
		prompt_label.text = "Pressione E novamente ou clique no botão para sair pelo portão."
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
# mensagem em vez de falhar em silêncio. Coletar com chuva ou à noite
# funciona como de dia.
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

# Homenagem no Memorial dos Caídos (Marco 3 — reações a legados):
# um E presta homenagem ao legado mais recente ainda sem homenagem
# (feito + evento, só uma vez por legado). Sem legados, ou com todos
# já homenageados, mostra o estado e não regista nada de novo. A
# descrição lista sempre os caídos pelo nome.
func _pay_respects() -> void:
	var names := PackedStringArray()
	for old in GameState.legacies:
		names.append(String(old.get("name", "Alguém")))
	if GameState.legacies.is_empty():
		desc_label.text = "Memorial dos Caídos: uma pedra lisa e vazia. Ainda ninguém partiu — que assim continue por muito tempo."
		desc_label.visible = true
		desc_bg.visible = true
		return
	var target: Dictionary = GameState.most_recent_unhonored_legacy()
	if target.is_empty():
		desc_label.text = "Memorial dos Caídos — nomes gravados: %s. Todos já foram homenageados — as velas aqui nunca se apagam." % ", ".join(names)
		desc_label.visible = true
		desc_bg.visible = true
		return
	var result: Dictionary = GameState.pay_homage(target)
	if bool(result.get("honored", false)):
		desc_label.text = "Você presta homenagem a %s, %s. O nome fica gravado na pedra, e a história de %s não se perde. Nomes gravados: %s." % [
			String(result.get("name", "Alguém")),
			String(target.get("race", "viajante")),
			String(result.get("name", "Alguém")),
			", ".join(names),
		]
	else:
		desc_label.text = "Memorial dos Caídos — nomes gravados: %s." % ", ".join(names)
	desc_label.visible = true
	desc_bg.visible = true

func _return_to_main() -> void:
	get_tree().change_scene_to_file(MAIN_SCENE)

# Saída pelo portão (Etapa 1): segue para a Floresta da Travessia,
# com o spawn junto à entrada sul da floresta. O botão "Voltar" do
# HUD continua a voltar à origem (ver _return_to_main).
func _go_to_forest() -> void:
	GameState.pending_spawn = Vector2(1280, 1780)
	get_tree().change_scene_to_file("res://scenes/forest_crossing.tscn")

# Diário (Marco 3): abre por cima do mapa e volta ao mesmo mapa ao
# fechar, sem mexer na posição do jogador. Enquanto está aberto, o
# jogador e os NPCs ficam parados (física desligada).
func open_journal() -> void:
	if journal_open or dialogue_open or world_map_open:
		return
	journal = load("res://scripts/journal.gd").new()
	journal.name = "Journal"
	# O diário fica por cima de tudo dentro do HUD (CanvasLayer).
	hud.add_child(journal)
	journal.closed.connect(_on_journal_closed)
	journal_open = true
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	for npc in npcs:
		npc.set_physics_process(false)

func _on_journal_closed() -> void:
	journal = null
	journal_open = false
	player.set_physics_process(true)
	for npc in npcs:
		npc.set_physics_process(true)

# Inventário (Marco 4): abre por cima do mapa e volta ao mesmo mapa ao
# fechar, sem mexer na posição do jogador. Enquanto está aberto, o
# jogador e os NPCs ficam parados (física desligada) e o relógio pausa,
# como com o diário.
func open_inventory() -> void:
	if inventory_open or dialogue_open or journal_open or world_map_open:
		return
	inventory = load("res://scripts/inventory.gd").new()
	inventory.name = "Inventory"
	# O inventário fica por cima de tudo dentro do HUD (CanvasLayer).
	hud.add_child(inventory)
	inventory.closed.connect(_on_inventory_closed)
	inventory_open = true
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	for npc in npcs:
		npc.set_physics_process(false)

func _on_inventory_closed() -> void:
	inventory = null
	inventory_open = false
	player.set_physics_process(true)
	for npc in npcs:
		npc.set_physics_process(true)

# Mapa-múndi (Etapa 1): abre por cima do mapa e volta ao mesmo mapa ao
# fechar, sem mexer na posição do jogador. Enquanto está aberto, o
# jogador e os NPCs ficam parados (física desligada), como com o diário.
func open_world_map() -> void:
	if world_map_open or dialogue_open or journal_open or inventory_open:
		return
	world_map = load("res://scripts/world_map.gd").new()
	world_map.name = "WorldMap"
	# O mapa-múndi fica por cima de tudo dentro do HUD (CanvasLayer).
	hud.add_child(world_map)
	world_map.closed.connect(_on_world_map_closed)
	world_map_open = true
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	for npc in npcs:
		npc.set_physics_process(false)

func _on_world_map_closed() -> void:
	world_map = null
	world_map_open = false
	player.set_physics_process(true)
	for npc in npcs:
		npc.set_physics_process(true)
