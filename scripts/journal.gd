extends Control
## Diário — registo visível da jornada (Marco 3).
## Lê apenas do GameState; não altera o save nem cria campos novos.
## Secções: mundo (dia, hora e clima actuais), personagem ativo, locais
## visitados, feitos, conversas com NPCs (só do personagem ativo),
## linha do tempo (world_events, da mais recente para a mais antiga)
## e legados de personagens falecidos.
## Os nomes dos NPCs vêm do registo local id -> [nome, papel]; os ids
## são os mesmos de scripts/npc.gd e das consts NPC_DEFS dos mapas.
## Uso: o chamador cria o painel (load("res://scripts/journal.gd")),
## adiciona-o como filho (na cena principal ou no HUD do mapa) e liga
## o sinal closed para retomar o que estava por baixo. Fechar: botão
## "Fechar", Esc (ui_cancel) ou J. A tecla J é registada aqui e também
## em scripts/player.gd, para os mapas a poderem abrir o diário.

signal closed

const GOLD := Color("#d7b36a")
const TEXT := Color("#f2eee5")
const MUTED := Color("#b8b0a0")

const NPC_NAMES := {
	"mercadora_marta": ["Marta", "Mercadora do Mercado"],
	"ferreiro_borin": ["Borin", "Ferreiro"],
	"ancia_elowen": ["Elowen", "Anciã do Refúgio"],
	"arqueira_luthien": ["Lúthien", "Arqueira"],
}

var _born_frame := -1

func _ready() -> void:
	_born_frame = Engine.get_process_frames()
	_ensure_journal_action()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()

func _process(_delta: float) -> void:
	# Ignorar o fotograma em que o painel nasceu: a tecla J que o
	# abriu ainda está "just_pressed" nesse fotograma e fechava-o
	# logo a seguir.
	if Engine.get_process_frames() <= _born_frame:
		return
	if Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("journal"):
		close()

func _ensure_journal_action() -> void:
	if not InputMap.has_action("journal"):
		InputMap.add_action("journal")
		var ev := InputEventKey.new()
		ev.keycode = KEY_J
		ev.physical_keycode = KEY_J
		InputMap.action_add_event("journal", ev)

func close() -> void:
	closed.emit()
	queue_free()

# ---------------------------------------------------------------- construção

func _label(value: String, size: int = 17, color: Color = TEXT) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func _build() -> void:
	var background := ColorRect.new()
	background.color = Color(0.04, 0.07, 0.11, 0.97)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for key in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + key, 48)
	for key in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + key, 28)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)
	# Título + botão Fechar.
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 20)
	root.add_child(title_row)
	var title := _label("DIÁRIO — REGISTRO DA JORNADA", 30, GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	var close_button := Button.new()
	close_button.text = "Fechar"
	close_button.custom_minimum_size = Vector2(140, 44)
	close_button.add_theme_font_size_override("font_size", 17)
	close_button.pressed.connect(close)
	title_row.add_child(close_button)
	root.add_child(_label("Esc ou J também fecha o diário.", 14, MUTED))
	# Conteúdo com scroll: o registo cresce com a jornada.
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 16)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	_build_sections(content)

func _section(parent: VBoxContainer, title: String, lines: Array[String], empty_text: String) -> void:
	parent.add_child(_label(title, 22, GOLD))
	if lines.is_empty():
		parent.add_child(_label(empty_text, 16, MUTED))
		return
	for line in lines:
		parent.add_child(_label("•  " + line, 17))

func _build_sections(content: VBoxContainer) -> void:
	var ch: Dictionary = GameState.active_character
	# 0. Mundo: dia, hora e clima actuais (o mesmo relógio dos mapas).
	var world_lines: Array[String] = [
		"%s  •  Clima: %s" % [GameState.clock_label(), GameState.weather_label()],
		"É noite." if GameState.is_night() else "É dia.",
	]
	_section(content, "MUNDO — DIA E CLIMA", world_lines, "")
	# 1. Personagem ativo.
	if ch.is_empty():
		content.add_child(_label("PERSONAGEM ATIVO", 22, GOLD))
		content.add_child(_label("Nenhum personagem ativo. Crie um personagem para começar a sua jornada.", 16, MUTED))
	else:
		var info: Array[String] = [
			"%s — %s" % [String(ch.get("name", "viajante")), String(ch.get("race", ""))],
			"Origem: %s" % String(ch.get("origin", "")),
			"Agilidade %s   •   Força %s   •   Magia %s" % [
				# str(), não String(): em GDScript não há construtor
				# String(int) e a chamada rebentava a construção do painel.
				str(ch.get("agilidade", 0)), str(ch.get("forca", 0)), str(ch.get("magia", 0)),
			],
			"Criado em: %s" % String(ch.get("created_at", "")),
		]
		_section(content, "PERSONAGEM ATIVO", info, "")
	# 2. Locais visitados.
	var visited: Array = ch.get("visited_places", [])
	var visit_lines: Array[String] = []
	for place in visited:
		visit_lines.append(String(place))
	_section(content, "LOCAIS VISITADOS (%d)" % visit_lines.size(), visit_lines, "Ainda nenhum local visitado.")
	# 3. Feitos.
	var deeds: Array = ch.get("deeds", [])
	var deed_lines: Array[String] = []
	for deed in deeds:
		deed_lines.append(String(deed))
	_section(content, "FEITOS (%d)" % deed_lines.size(), deed_lines, "Ainda nenhum feito registado.")
	# 3.5 Inventário (Marco 4): total e os 3 materiais mais comuns.
	var inv: Dictionary = GameState.inventory()
	var inv_lines: Array[String] = []
	if not inv.is_empty():
		inv_lines.append("Total: %d / %d" % [GameState.inventory_total(), GameState.INVENTORY_CAPACITY])
		var ids: Array = inv.keys()
		ids.sort_custom(func(a: String, b: String) -> bool:
			var ca := int(inv.get(a, 0))
			var cb := int(inv.get(b, 0))
			if ca != cb:
				return ca > cb
			return Materials.display_name(a) < Materials.display_name(b)
		)
		for i in mini(ids.size(), 3):
			var material_id := String(ids[i])
			inv_lines.append("%s — %d" % [Materials.display_name(material_id), int(inv.get(material_id, 0))])
	_section(content, "INVENTÁRIO (%d)" % GameState.inventory_total(), inv_lines, "Inventário vazio.")
	# 4. Conversas com NPCs (só do personagem ativo).
	var talk_lines: Array[String] = []
	if not ch.is_empty():
		var char_id := String(ch.get("id", ""))
		var ids: Array = GameState.npc_memories.keys()
		ids.sort()
		for npc_id in ids:
			var mem: Dictionary = GameState.npc_memories.get(npc_id, {})
			if String(mem.get("character_id", "")) != char_id:
				continue
			var display := _npc_display(String(npc_id))
			var talks := int(mem.get("talks", 0))
			var last := String(mem.get("last_talked_at", ""))
			var line := "%s — %d %s" % [display, talks, "conversa" if talks == 1 else "conversas"]
			if last != "":
				line += " (última em %s)" % last
			talk_lines.append(line)
	_section(content, "CONVERSAS COM NPCs (%d)" % talk_lines.size(), talk_lines, "Ainda nenhuma conversa registada.")
	# 5. Linha do tempo (mais recente primeiro).
	var event_lines: Array[String] = []
	for i in range(GameState.world_events.size() - 1, -1, -1):
		event_lines.append(_format_event(GameState.world_events[i]))
	_section(content, "LINHA DO TEMPO (%d)" % event_lines.size(), event_lines, "Ainda nenhum acontecimento registado.")
	# 6. Legados (Marco 3 — reações a legados): cada caído mostra a
	# causa da morte em destaque e se já foi homenageado no Memorial
	# dos Caídos (com a data da homenagem).
	var legacy_lines: Array[String] = []
	for old in GameState.legacies:
		var block := "%s — %s, de %s. Morreu: %s, em %s." % [
			String(old.get("name", "Alguém")),
			String(old.get("race", "viajante")),
			String(old.get("origin", "")),
			String(old.get("death_cause", "destino desconhecido")),
			String(old.get("died_at", "")),
		]
		var key := GameState.legacy_key(old)
		if GameState.homages.has(key):
			var h: Dictionary = GameState.homages[key]
			block += " Homenageado em %s (Dia %d, %s)." % [
				String(h.get("at", "")),
				int(h.get("day", 1)),
				String(h.get("hour", "")),
			]
		else:
			block += " Ainda não homenageado."
		var old_places: Array = old.get("visited_places", [])
		if old_places.is_empty():
			block += " Não visitou nenhum local registado."
		else:
			block += " Visitou: " + _join(old_places) + "."
		var old_deeds: Array = old.get("deeds", [])
		if old_deeds.is_empty():
			block += " Sem feitos registados."
		else:
			block += " Feitos: " + _join(old_deeds) + "."
		legacy_lines.append(block)
	_section(content, "LEGADOS (%d)" % legacy_lines.size(), legacy_lines, "Ainda nenhum legado — nenhum personagem morreu.")

# ---------------------------------------------------------------- texto

# String.join espera um PackedStringArray; os valores vindos do save
# são Arrays sem tipo, por isso a conversão é feita aqui.
func _join(values: Array) -> String:
	var parts := PackedStringArray()
	for v in values:
		parts.append(str(v))
	return ", ".join(parts)

func _npc_display(npc_id: String) -> String:
	if NPC_NAMES.has(npc_id):
		var entry: Array = NPC_NAMES[npc_id]
		return "%s (%s)" % [String(entry[0]), String(entry[1])]
	return npc_id

func _format_event(ev: Dictionary) -> String:
	var kind := String(ev.get("type", ""))
	var d: Dictionary = ev.get("details", {})
	var at := String(ev.get("at", ""))
	var text := ""
	match kind:
		"personagem_criado":
			text = "%s (%s) começou a jornada em %s." % [
				String(d.get("name", "Alguém")), String(d.get("race", "")), String(d.get("origin", "")),
			]
		"local_visitado":
			text = "%s visitou %s." % [String(d.get("character", "Alguém")), String(d.get("place", ""))]
		"feito":
			text = "%s: %s." % [String(d.get("character", "Alguém")), String(d.get("description", ""))]
		"morte_permanente":
			text = "%s (%s), de %s, morreu. O seu legado fica no mundo." % [
				String(d.get("name", "Alguém")), String(d.get("race", "")), String(d.get("origin", "")),
			]
		"conversa_npc":
			var talks := int(d.get("talks", 1))
			text = "%s conversou com %s (%s)." % [
				String(d.get("character", "Alguém")),
				_npc_display(String(d.get("npc", ""))),
				"%dª vez" % talks,
			]
		"coleta_material":
			text = "%s coletou %s pela primeira vez." % [
				String(d.get("character", "Alguém")),
				String(d.get("name", "um material")),
			]
		"homenagem_legado":
			text = "%s prestou homenagem a %s (%s) no Memorial dos Caídos." % [
				String(d.get("character", "Alguém")),
				String(d.get("legacy", "um caído")),
				String(d.get("race", "")),
			]
		"evento_local":
			text = "%s — Dia %d, %s." % [
				String(d.get("texto", "Acontecimento local")),
				int(d.get("dia", 1)),
				String(d.get("hora", "")),
			]
			# Os eventos locais já trazem o dia e a hora do jogo; não
			# precisam da data real do sistema.
			return text
		_:
			text = "Acontecimento: %s." % kind
	if at != "":
		text += " [%s]" % at
	return text
