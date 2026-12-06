extends Node2D
## Cidade Humana — primeiro mapa jogável (Marco 2).
## Mapa de 1920x1280, maior que a viewport de 1280x720, construído só com
## formas e cores desenhadas por código (sem assets externos).
## Conteúdo: muralhas, ruas, praça com fonte, mercado, oficina do ferreiro,
## casas e o portão sul. Interação com a tecla E (Area2D).
## O portão é a transição de saída: primeiro E mostra o botão de saída,
## um segundo E (ou o botão) volta para a cena principal (origem).
## Marco 3: dois NPCs com rotina e diálogo contextual (scripts/npc.gd) —
## Marta, mercadora do mercado, e Borin, ferreiro. Conversar (E) abre
## o painel de diálogo; E avança as falas e Esc fecha. A rotina do NPC
## pausa enquanto ele conversa e retoma depois.
## Interação (correção do conflito E): quando um NPC e um lugar estão
## ao alcance ao mesmo tempo, o E ativa o alvo mais próximo do jogador
## e o prompt mostra sempre esse alvo; Tab alterna para o outro alvo,
## para os dois serem alcançáveis do mesmo sítio.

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
# "npc" ou "place": alvo fixado com Tab; "" = o mais próximo vence.
var target_override := ""
# "npc", "place" ou "": o alvo que o E vai ativar neste momento.
var selected_kind := ""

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
var hud: CanvasLayer = null
var clock_label: Label = null
var ambient: WorldAmbient = null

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
		"id": "portao", "title": "Portão da Cidade", "pos": Vector2(960, 1150),
		"place": "Portão da Cidade Humana",
		"description": "Portão da Cidade: a saída sul, guardada e aberta para as rotas comerciais. Além dele ficam as terras desconhecidas.",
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
	_build_player()
	_build_npcs()
	_build_interactables()
	_build_hud()
	_build_ambient()
	_update_info()

func _process(_delta: float) -> void:
	# Com o diário aberto, é ele que trata Esc/J; o mapa fica parado
	# (jogador e NPCs sem física) até o diário fechar.
	if journal_open:
		return
	if Input.is_action_just_pressed("journal"):
		open_journal()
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

func _solid_rect(pos: Vector2, size: Vector2, color: Color) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = pos + size / 2.0
	var shape := CollisionShape2D.new()
	var rect_shape := RectangleShape2D.new()
	rect_shape.size = size
	shape.shape = rect_shape
	body.add_child(shape)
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
	_rect(self, Vector2.ZERO, MAP_SIZE, Color("#5d6b4f"))
	# Ruas de pedra: uma horizontal e uma vertical, cruzando na praça.
	_rect(self, Vector2(0, 600), Vector2(1920, 140), Color("#8d8578"))
	_rect(self, Vector2(890, 0), Vector2(140, 1280), Color("#8d8578"))
	# Praça central.
	_rect(self, Vector2(820, 530), Vector2(280, 280), Color("#a89a7d"))

func _build_walls() -> void:
	_solid_rect(Vector2(0, 0), Vector2(1920, WALL), Color("#5a5148"))
	_solid_rect(Vector2(0, MAP_SIZE.y - WALL), Vector2(1920, WALL), Color("#5a5148"))
	_solid_rect(Vector2(0, 0), Vector2(WALL, MAP_SIZE.y), Color("#5a5148"))
	_solid_rect(Vector2(MAP_SIZE.x - WALL, 0), Vector2(WALL, MAP_SIZE.y), Color("#5a5148"))
	_label(self, "MURALHA NORTE", Vector2(860, 12), 16, Color("#d7b36a"))

func _build_buildings() -> void:
	# Mercado, a oeste da praça.
	_solid_rect(Vector2(280, 260), Vector2(340, 220), Color("#8a5a3a"))
	_label(self, "MERCADO", Vector2(390, 350), 22, Color("#f2eee5"))
	# Oficina do ferreiro, a leste da praça.
	_solid_rect(Vector2(1300, 260), Vector2(340, 220), Color("#6a6a72"))
	_label(self, "OFICINA", Vector2(1410, 350), 22, Color("#f2eee5"))
	# Casas ao sul.
	_solid_rect(Vector2(280, 880), Vector2(260, 180), Color("#7a6a4a"))
	_label(self, "CASA", Vector2(370, 950), 18, Color("#f2eee5"))
	_solid_rect(Vector2(700, 880), Vector2(260, 180), Color("#5a6a7a"))
	_label(self, "CASA", Vector2(790, 950), 18, Color("#f2eee5"))
	_solid_rect(Vector2(1360, 880), Vector2(260, 180), Color("#7a5a5a"))
	_label(self, "CASA", Vector2(1450, 950), 18, Color("#f2eee5"))
	# Fonte da praça (sólida, no centro-norte da praça).
	_solid_rect(Vector2(915, 455), Vector2(90, 90), Color("#4a7a9a"))
	_label(self, "FONTE", Vector2(925, 485), 16, Color("#f2eee5"))
	# Portão sul: porta visual na muralha, com colisão própria.
	_solid_rect(Vector2(880, MAP_SIZE.y - WALL - 52), Vector2(160, 52), Color("#3a2f22"))
	_label(self, "PORTÃO", Vector2(905, MAP_SIZE.y - WALL - 44), 18, Color("#d7b36a"))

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

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var top_bar := ColorRect.new()
	top_bar.color = Color(0, 0, 0, 0.55)
	top_bar.anchor_right = 1.0
	top_bar.offset_bottom = 56
	hud.add_child(top_bar)
	info_label = _label(top_bar, "", Vector2(16, 14), 18, Color("#f2eee5"))
	clock_label = _label(top_bar, "", Vector2(700, 15), 16, Color("#d7b36a"))
	var journal_button := Button.new()
	journal_button.text = "Diário (J)"
	journal_button.position = Vector2(1040, 8)
	journal_button.custom_minimum_size = Vector2(110, 40)
	journal_button.pressed.connect(open_journal)
	top_bar.add_child(journal_button)
	var back := Button.new()
	back.text = "Voltar"
	back.position = Vector2(1160, 8)
	back.custom_minimum_size = Vector2(104, 40)
	back.pressed.connect(_return_to_main)
	top_bar.add_child(back)
	var bottom_bar := ColorRect.new()
	bottom_bar.color = Color(0, 0, 0, 0.55)
	bottom_bar.position = Vector2(0, 664)
	bottom_bar.size = Vector2(1280, 56)
	hud.add_child(bottom_bar)
	hint_label = _label(bottom_bar, "WASD/setas mover  •  E interagir/conversar  •  Tab alternar alvo  •  J diário  •  Portão sul volta à origem", Vector2(16, 16), 16, Color("#f2eee5"))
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
	gate_button.text = "Sair pelo portão — voltar à origem"
	gate_button.position = Vector2(440, 440)
	gate_button.custom_minimum_size = Vector2(400, 48)
	gate_button.visible = false
	gate_button.pressed.connect(_return_to_main)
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

# Escolhe o alvo do E: o mais próximo do jogador, salvo se o Tab fixou
# o outro alvo (e ele continua ao alcance). O prompt mostra sempre o
# alvo que o E vai ativar, e é recalculado a cada frame, porque o NPC
# anda e as distâncias mudam. O lugar por perto fica guardado em
# `current` mesmo quando o alvo é o NPC, para o Tab voltar a ele.
func _refresh_prompt() -> void:
	if dialogue_open or journal_open:
		return
	if nearby_npcs.is_empty() and nearby_places.is_empty():
		selected_kind = ""
		current_npc = null
		current = {}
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
	var both := nearest_npc != null and not nearest_place.is_empty()
	if target_override == "npc" and nearest_npc == null:
		target_override = ""
	if target_override == "place" and nearest_place.is_empty():
		target_override = ""
	if target_override == "npc":
		selected_kind = "npc"
	elif target_override == "place":
		selected_kind = "place"
	elif both:
		selected_kind = "npc" if npc_dist <= place_dist else "place"
	elif nearest_npc != null:
		selected_kind = "npc"
	else:
		selected_kind = "place"
	current_npc = nearest_npc
	current = nearest_place
	# Se o alvo selecionado não é a saída, desarma a saída.
	if selected_kind != "place" or String(current.get("id", "")) != "portao":
		if gate_armed:
			gate_armed = false
			gate_button.visible = false
	if selected_kind == "npc":
		var text := "Pressione E para conversar: %s (%s)" % [current_npc.npc_name, current_npc.role]
		if both:
			text += "  •  Tab para alternar para " + String(nearest_place["title"])
		prompt_label.text = text
		prompt_label.visible = true
	elif selected_kind == "place":
		if gate_armed and String(current.get("id", "")) == "portao":
			prompt_label.text = "Pressione E novamente ou clique no botão para sair pelo portão."
		else:
			var text2 := "Pressione E para interagir: " + String(current["title"])
			if both:
				text2 += "  •  Tab para alternar para " + String(current_npc.npc_name) + " (" + String(current_npc.role) + ")"
			prompt_label.text = text2
		prompt_label.visible = true

# Tab alterna o alvo do E para o outro alvo ao alcance. A escolha fica
# até o jogador sair do alcance ou fechar um diálogo.
func _switch_target() -> void:
	if dialogue_open or journal_open:
		return
	if nearby_npcs.is_empty() or nearby_places.is_empty():
		return
	if target_override == "":
		target_override = "place" if selected_kind == "npc" else "npc"
	elif target_override == "npc":
		target_override = "place"
	else:
		target_override = "npc"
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
	# fixado com Tab): NPC e lugar já não competem pelo E.
	if selected_kind == "npc" and current_npc != null:
		start_dialogue(current_npc)
		return true
	if selected_kind != "place" or current.is_empty():
		return false
	var place: String = current["place"]
	if String(current["id"]) == "portao":
		GameState.record_visit(place)
		if gate_armed:
			_return_to_main()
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

func _return_to_main() -> void:
	get_tree().change_scene_to_file(MAIN_SCENE)

# Diário (Marco 3): abre por cima do mapa e volta ao mesmo mapa ao
# fechar, sem mexer na posição do jogador. Enquanto está aberto, o
# jogador e os NPCs ficam parados (física desligada).
func open_journal() -> void:
	if journal_open or dialogue_open:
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
