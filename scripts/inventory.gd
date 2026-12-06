extends Control
## Inventário — materiais coletados pelo personagem ativo (Marco 4).
## Lê apenas do GameState; não altera o save nem cria campos novos.
## Mostra cada material com quantidade e descrição, o total e a
## capacidade, e um estado vazio claro. Uso: o chamador cria o painel
## (load("res://scripts/inventory.gd")), adiciona-o como filho do HUD
## do mapa e liga o sinal closed para retomar o que estava por baixo.
## Fechar: botão "Fechar", Esc (ui_cancel) ou I. A tecla I é registada
## aqui e também em scripts/player.gd, para os mapas a poderem abrir
## o inventário.

signal closed

const GOLD := Color("#d7b36a")
const TEXT := Color("#f2eee5")
const MUTED := Color("#b8b0a0")

var _born_frame := -1

func _ready() -> void:
	_born_frame = Engine.get_process_frames()
	_ensure_inventory_action()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()

func _process(_delta: float) -> void:
	# Ignorar o fotograma em que o painel nasceu: a tecla I que o
	# abriu ainda está "just_pressed" nesse fotograma e fechava-o
	# logo a seguir.
	if Engine.get_process_frames() <= _born_frame:
		return
	if Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("inventory"):
		close()

func _ensure_inventory_action() -> void:
	if not InputMap.has_action("inventory"):
		InputMap.add_action("inventory")
		var ev := InputEventKey.new()
		ev.keycode = KEY_I
		ev.physical_keycode = KEY_I
		InputMap.action_add_event("inventory", ev)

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
	var title := _label("INVENTÁRIO — MATERIAIS COLETADOS", 30, GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	var close_button := Button.new()
	close_button.text = "Fechar"
	close_button.custom_minimum_size = Vector2(140, 44)
	close_button.add_theme_font_size_override("font_size", 17)
	close_button.pressed.connect(close)
	title_row.add_child(close_button)
	root.add_child(_label("Esc ou I também fecha o inventário.", 14, MUTED))
	# Capacidade.
	var total := GameState.inventory_total()
	root.add_child(_label("Total: %d / %d" % [total, GameState.INVENTORY_CAPACITY], 19, GOLD))
	# Conteúdo com scroll: o inventário cresce com a coleta.
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	_build_rows(content)

func _build_rows(content: VBoxContainer) -> void:
	var inv: Dictionary = GameState.inventory()
	if inv.is_empty():
		content.add_child(_label("Inventário vazio. Aproxime-se de um nó de coleta e pressione E para coletar materiais.", 17, MUTED))
		return
	# Mais quantidade primeiro; em empate, por nome do material.
	var ids: Array = inv.keys()
	ids.sort_custom(func(a: String, b: String) -> bool:
		var ca := int(inv.get(a, 0))
		var cb := int(inv.get(b, 0))
		if ca != cb:
			return ca > cb
		return Materials.display_name(a) < Materials.display_name(b)
	)
	for material_id in ids:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		content.add_child(row)
		var swatch := ColorRect.new()
		swatch.color = Materials.color_of(String(material_id))
		swatch.custom_minimum_size = Vector2(18, 18)
		row.add_child(swatch)
		var text := VBoxContainer.new()
		text.add_theme_constant_override("separation", 2)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		text.add_child(_label("%s — %d" % [Materials.display_name(String(material_id)), int(inv.get(material_id, 0))], 18))
		text.add_child(_label(Materials.description_of(String(material_id)), 15, MUTED))
