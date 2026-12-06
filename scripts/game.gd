extends Control

const BG := Color("#101a27")
const GOLD := Color("#d7b36a")
const TEXT := Color("#f2eee5")
var selected_race := "Humano"
var name_input: LineEdit
var status_label: Label
var content: VBoxContainer
var journal: Control = null
var world_map: Control = null

func _ready() -> void:
	_ensure_world_map_action()
	_build_shell()
	if not GameState.active_character.is_empty(): _show_origin()
	else: _show_creation()

func _build_shell() -> void:
	var background := ColorRect.new()
	background.color = BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	# Panorâmica de origem (docs/visual_identity.md): cidade humana e
	# floresta élfica. Sem a textura, fica só a cor de fundo escura.
	var banner_tex := Art.load_texture("origin_banner.png")
	if banner_tex != null:
		var banner := TextureRect.new()
		banner.texture = banner_tex
		banner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		add_child(banner)
		var shade := ColorRect.new()
		shade.color = Color(0, 0, 0, 0.45)
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(shade)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for key in ["left", "right"]: margin.add_theme_constant_override("margin_" + key, 48)
	for key in ["top", "bottom"]: margin.add_theme_constant_override("margin_" + key, 32)
	add_child(margin)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 18)
	margin.add_child(content)

func _clear_content() -> void:
	for child in content.get_children(): child.queue_free()

func _label(value: String, size: int = 20, color: Color = TEXT) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func _button(value: String) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size = Vector2(220, 48)
	button.add_theme_font_size_override("font_size", 17)
	return button

func _show_creation() -> void:
	_clear_content()
	content.add_child(_label("REALMS OF ETERNITY", 38, GOLD))
	content.add_child(_label("Sua jornada começa com uma escolha. O mundo não terá uma história obrigatória: suas decisões escreverão a sua.", 18))
	content.add_child(_label("CRIAR PERSONAGEM", 25, GOLD))
	content.add_child(_label("Nome do personagem"))
	name_input = LineEdit.new()
	name_input.placeholder_text = "Digite o nome do seu personagem"
	name_input.custom_minimum_size = Vector2(360, 46)
	content.add_child(name_input)
	content.add_child(_label("Escolha sua raça"))
	var race_row := HBoxContainer.new()
	race_row.add_theme_constant_override("separation", 10)
	content.add_child(race_row)
	for race in ["Humano", "Elfo", "Anão", "Ogro", "Homem-lobo"]:
		var race_button := _button(race)
		race_button.custom_minimum_size.x = 150
		race_button.disabled = race not in ["Humano", "Elfo"]
		race_button.pressed.connect(_select_race.bind(race))
		race_row.add_child(race_button)
	status_label = _label("Raça selecionada: Humano", 18, GOLD)
	content.add_child(status_label)
	content.add_child(_label("Humanos: atributos equilibrados e origem urbana.\nElfos: mais agilidade e magia, com origem em um refúgio escondido na floresta.\nAnões, ogros e homens-lobo estão planejados para expansão e ainda não podem iniciar uma jornada nesta versão.", 16))
	var start := _button("Confirmar e entrar no mundo")
	start.pressed.connect(_create_and_enter)
	content.add_child(start)
	content.add_child(_label("Morte permanente: a queda encerra a jornada do personagem, mas não apaga suas histórias do mundo.", 14))

func _select_race(race: String) -> void:
	selected_race = race
	if is_instance_valid(status_label): status_label.text = "Raça selecionada: " + race

func _create_and_enter() -> void:
	if GameState.create_character(name_input.text, selected_race): _show_origin()
	else: status_label.text = "Informe um nome válido para continuar."

func _show_origin() -> void:
	_clear_content()
	var character: Dictionary = GameState.active_character
	content.add_child(_label("BEM-VINDO(A), %s" % character.get("name", "viajante"), 34, GOLD))
	content.add_child(_label("Raça: %s   |   Origem: %s" % [character.get("race", ""), character.get("origin", "")], 19))
	content.add_child(_label("AGILIDADE  %s     FORÇA  %s     MAGIA  %s" % [character.get("agilidade", 0), character.get("forca", 0), character.get("magia", 0)], 18))
	var origin_name: String = character.get("origin", "")
	if character.get("race", "") == "Elfo":
		content.add_child(_label("REFÚGIO ÉLFICO", 27, GOLD))
		content.add_child(_label("Uma cidade escondida entre árvores antigas, passarelas vivas e clareiras iluminadas. O mundo além da floresta espera por você."))
	else:
		content.add_child(_label("CIDADE HUMANA", 27, GOLD))
		content.add_child(_label("Uma cidade movimentada, feita de mercados, oficinas, muralhas e caminhos que levam a terras desconhecidas."))
	GameState.record_visit(origin_name)
	content.add_child(_label("Guildas e ofícios serão descobertos conforme exploramos cada cidade. Materiais e conhecimento permitirão criar equipamentos sem receitas rígidas.", 16))
	content.add_child(_label("Memórias de jornadas anteriores: " + str(GameState.legacies.size()), 15, GOLD))
	if character.get("race", "") == "Humano":
		var enter_city := _button("Entrar na Cidade Humana")
		enter_city.pressed.connect(_enter_human_city)
		content.add_child(enter_city)
	if character.get("race", "") == "Elfo":
		var enter_refuge := _button("Entrar no Refúgio Élfico")
		enter_refuge.pressed.connect(_enter_elf_refuge)
		content.add_child(enter_refuge)
	var journal_button := _button("Ver registro da jornada")
	journal_button.pressed.connect(_open_journal)
	content.add_child(journal_button)
	var map_button := _button("Mapa-múndi (M)")
	map_button.pressed.connect(_open_world_map)
	content.add_child(map_button)
	var explore := _button("Explorar os arredores")
	explore.pressed.connect(_show_exploration)
	content.add_child(explore)

func _enter_human_city() -> void:
	get_tree().change_scene_to_file("res://scenes/human_city.tscn")

func _enter_elf_refuge() -> void:
	get_tree().change_scene_to_file("res://scenes/elf_refuge.tscn")

# Diário (Marco 3): abre por cima da tela de origem e volta a ela
# ao fechar, sem reconstruir o conteúdo por baixo.
func _open_journal() -> void:
	if journal != null and is_instance_valid(journal):
		return
	journal = load("res://scripts/journal.gd").new()
	journal.name = "Journal"
	add_child(journal)
	journal.closed.connect(_on_journal_closed)
	content.visible = false

func _on_journal_closed() -> void:
	journal = null
	content.visible = true

# Mapa-múndi (Etapa 1): abre por cima da tela de origem e volta a ela
# ao fechar, sem reconstruir o conteúdo por baixo. A tecla M abre-o
# quando não há diário nem mapa-múndi aberto.
func _process(_delta: float) -> void:
	if journal != null and is_instance_valid(journal):
		return
	if world_map != null and is_instance_valid(world_map):
		return
	if Input.is_action_just_pressed("world_map"):
		_open_world_map()

func _ensure_world_map_action() -> void:
	if not InputMap.has_action("world_map"):
		InputMap.add_action("world_map")
		var ev := InputEventKey.new()
		ev.keycode = KEY_M
		ev.physical_keycode = KEY_M
		InputMap.action_add_event("world_map", ev)

func _open_world_map() -> void:
	if world_map != null and is_instance_valid(world_map):
		return
	if journal != null and is_instance_valid(journal):
		return
	world_map = load("res://scripts/world_map.gd").new()
	world_map.name = "WorldMap"
	add_child(world_map)
	world_map.closed.connect(_on_world_map_closed)
	content.visible = false

func _on_world_map_closed() -> void:
	world_map = null
	content.visible = true

func _show_exploration() -> void:
	_clear_content()
	content.add_child(_label("O MUNDO ALÉM DOS PORTÕES", 30, GOLD))
	content.add_child(_label("Este é o primeiro marco da fundação. O mapa aberto, biomas, NPCs persistentes, coleta, combate e criação livre serão adicionados em sistemas separados, sem uma sequência obrigatória de missões."))
	content.add_child(_label("Seu legado permanece salvo neste dispositivo. A próxima etapa é construir o primeiro mapa explorável e seus habitantes."))
	for mention in GameState.get_legacy_mentions(GameState.active_character.get("origin", "")):
		content.add_child(_label(mention, 16, GOLD))
	var back := _button("Voltar à cidade de origem")
	back.pressed.connect(_show_origin)
	content.add_child(back)
