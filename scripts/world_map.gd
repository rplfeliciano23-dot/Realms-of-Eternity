extends Control
## Mapa-múndi — tela do mapa do mundo (Etapa 1).
## Desenho por código (ColorRects e Labels, sem arte nova): painel
## pergaminho com as regiões, as cidades, as estradas e os lugares
## descobertos. Um lugar mostra o nome se o seu nome estiver em
## GameState.active_character["visited_places"]; senão mostra "?" e
## "Território desconhecido". As estradas só aparecem desenhadas entre
## dois lugares descobertos; para o Refúgio Élfico não há estrada —
## desenha-se só uma trilha pontilhada a atravessar a floresta, com o
## rótulo "trilha (sem estrada)". A entrada da masmorra NUNCA aparece
## no mapa-múndi — nem como "?", nem depois de descoberta (secção 5.3
## de docs/world_map.md): só o diário regista a descoberta.
## O mapa-múndi NÃO altera o save: só lê os lugares visitados.
## Uso: como scripts/journal.gd — signal closed, _born_frame para
## ignorar a tecla que o abriu; fecha com o botão "Fechar", Esc ou M.

signal closed

const INK := Color("#3a2f22")
const MUTED := Color("#6a5a48")
const PARCHMENT := Color("#dccda6")
const UNKNOWN := Color("#8a8078")

# Lugares do mapa-múndi. "place" é o nome exato no save (ver
# docs/world_map.md, tabela de nomes); "label" é o nome a mostrar
# quando descoberto. "kind": "city" (cidade), "forest" (floresta),
# "marker" (marco) ou "region" (região futura, ainda sem mapa).
# As posições são relativas ao painel pergaminho.
const WORLD_MAP := [
	{"id": "cidade_humana", "place": "Cidade Humana", "label": "Cidade Humana", "pos": Vector2(200, 390), "kind": "city", "color": Color("#c96a4a")},
	{"id": "fim_estrada", "place": "Fim da Estrada", "label": "Fim da Estrada", "pos": Vector2(520, 390), "kind": "marker", "color": Color("#d7b36a")},
	{"id": "floresta", "place": "Floresta da Travessia", "label": "Floresta da Travessia", "pos": Vector2(700, 380), "kind": "forest", "color": Color("#3f6b35")},
	{"id": "refugio", "place": "Refúgio Élfico", "label": "Refúgio Élfico", "pos": Vector2(1000, 370), "kind": "city", "color": Color("#5a8a6a")},
	{"id": "anoes", "place": "Cidade dos Anões", "label": "Montanhas dos Anões", "pos": Vector2(620, 120), "kind": "region", "color": Color("#8a8a92")},
	{"id": "lobos", "place": "Território dos Lobos", "label": "Território dos Lobos", "pos": Vector2(1060, 120), "kind": "region", "color": Color("#7a6a8a")},
	{"id": "ogros", "place": "Terras dos Ogros", "label": "Terras dos Ogros", "pos": Vector2(1060, 545), "kind": "region", "color": Color("#6a7a4a")},
	{"id": "ruinas", "place": "Ruínas Antigas", "label": "Ruínas Antigas", "pos": Vector2(620, 560), "kind": "region", "color": Color("#8a7a5a")},
]

# Estradas: desenhadas como linhas sólidas, só quando as duas pontas
# já foram descobertas. A única estrada da Etapa 1 é a da Cidade
# Humana até ao Fim da Estrada.
const ROADS := [
	{"from": "cidade_humana", "to": "fim_estrada"},
]

# Trilhas: desenhadas como linhas pontilhadas. A trilha do Fim da
# Estrada ao Refúgio atravessa a floresta — sem estrada, como manda a
# regra do mundo — e só aparece quando a floresta já foi atravessada.
const TRAILS := [
	{"from": "fim_estrada", "to": "refugio", "label": "trilha (sem estrada)"},
]

# Copas de árvores dentro da mancha da floresta (posições relativas
# ao painel, fora da linha da trilha).
const FOREST_TREES := [
	Vector2(480, 280), Vector2(580, 300), Vector2(680, 270),
	Vector2(820, 290), Vector2(920, 270), Vector2(460, 340),
	Vector2(950, 430), Vector2(500, 450), Vector2(620, 470),
	Vector2(760, 450), Vector2(880, 470),
]

var _born_frame := -1

func _ready() -> void:
	_born_frame = Engine.get_process_frames()
	_ensure_world_map_action()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()

func _process(_delta: float) -> void:
	# Ignorar o fotograma em que o painel nasceu: a tecla M que o
	# abriu ainda está "just_pressed" nesse fotograma e fechava-o
	# logo a seguir (o mesmo padrão de scripts/journal.gd).
	if Engine.get_process_frames() <= _born_frame:
		return
	if Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("world_map"):
		close()

func _ensure_world_map_action() -> void:
	if not InputMap.has_action("world_map"):
		InputMap.add_action("world_map")
		var ev := InputEventKey.new()
		ev.keycode = KEY_M
		ev.physical_keycode = KEY_M
		InputMap.action_add_event("world_map", ev)

func close() -> void:
	closed.emit()
	queue_free()

# ---------------------------------------------------------------- construção

func _map_label(parent: Node, text: String, pos: Vector2, size: int = 17, color: Color = INK) -> Label:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label

func _centered_label(parent: Node, text: String, pos: Vector2, width: float, size: int = 17, color: Color = INK) -> Label:
	var label := _map_label(parent, text, pos, size, color)
	label.size = Vector2(width, 24)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label

# Linha sólida entre dois pontos (a estrada), rodada para o ângulo
# da ligação.
func _road(parent: Node, a: Vector2, b: Vector2, color: Color, width: float = 10.0) -> void:
	var length := a.distance_to(b)
	var r := ColorRect.new()
	r.color = color
	r.size = Vector2(length, width)
	r.pivot_offset = Vector2(length / 2.0, width / 2.0)
	r.position = (a + b) / 2.0 - Vector2(length / 2.0, width / 2.0)
	r.rotation = (b - a).angle()
	parent.add_child(r)

# Linha pontilhada entre dois pontos (a trilha, sem estrada).
func _dotted_trail(parent: Node, a: Vector2, b: Vector2, color: Color) -> void:
	var length := a.distance_to(b)
	if length <= 0.0:
		return
	var dir := (b - a).normalized()
	var d := 0.0
	while d <= length:
		var seg := ColorRect.new()
		seg.color = color
		seg.size = Vector2(12, 6)
		seg.pivot_offset = Vector2(6, 3)
		seg.position = a + dir * d - Vector2(6, 3)
		seg.rotation = dir.angle()
		parent.add_child(seg)
		d += 24.0

# Marcador de um lugar: quadrado na cor do lugar com o nome por
# baixo, quando descoberto; quadrado cinzento com "?" e o texto
# "Território desconhecido", quando ainda não foi descoberto.
func _marker(parent: Node, pos: Vector2, color: Color, label: String, discovered: bool) -> void:
	var m := ColorRect.new()
	m.color = color
	m.size = Vector2(26, 26)
	m.position = pos - Vector2(13, 13)
	parent.add_child(m)
	if discovered:
		_centered_label(parent, label, pos + Vector2(-110, 20), 220, 17, INK)
	else:
		var q := _map_label(parent, "?", pos + Vector2(-13, -13), 20, INK)
		q.size = Vector2(26, 26)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_centered_label(parent, "Território desconhecido", pos + Vector2(-110, 20), 220, 15, MUTED)

func _entry(entry_id: String) -> Dictionary:
	for e in WORLD_MAP:
		if String(e.get("id", "")) == entry_id:
			return e
	return {}

func _build() -> void:
	var background := ColorRect.new()
	background.color = Color(0.04, 0.07, 0.11, 0.97)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var panel := ColorRect.new()
	panel.color = PARCHMENT
	panel.position = Vector2(24, 24)
	panel.size = Vector2(1232, 672)
	add_child(panel)
	# Título + botão Fechar.
	var title := _map_label(panel, "MAPA-MÚNDI", Vector2(24, 14), 30, INK)
	title.size = Vector2(600, 40)
	var close_button := Button.new()
	close_button.text = "Fechar"
	close_button.position = Vector2(1068, 12)
	close_button.custom_minimum_size = Vector2(140, 44)
	close_button.add_theme_font_size_override("font_size", 17)
	close_button.pressed.connect(close)
	panel.add_child(close_button)
	var legend := _map_label(panel, "—  estrada      · · ·  trilha (sem estrada)      ?  território por descobrir", Vector2(24, 56), 15, MUTED)
	legend.size = Vector2(900, 22)
	var visited: Array = GameState.active_character.get("visited_places", [])
	var forest_known := visited.has("Floresta da Travessia")
	# Mancha da floresta: mata sem nome até à primeira travessia;
	# depois dela, aparece com o nome e as copas das árvores.
	var forest := _entry("floresta")
	var fpos := Vector2(forest["pos"])
	var blob := ColorRect.new()
	blob.color = Color("#4a7a3f") if forest_known else Color("#7a8a6a")
	blob.position = fpos - Vector2(280, 150)
	blob.size = Vector2(560, 300)
	panel.add_child(blob)
	if forest_known:
		for tp in FOREST_TREES:
			var t := ColorRect.new()
			t.color = Color("#3f6b35")
			t.size = Vector2(18, 18)
			t.position = tp
			panel.add_child(t)
	# Estradas (só entre lugares descobertos) e trilhas.
	for road in ROADS:
		var a := _entry(String(road["from"]))
		var b := _entry(String(road["to"]))
		if a.is_empty() or b.is_empty():
			continue
		if visited.has(String(a["place"])) and visited.has(String(b["place"])):
			_road(panel, Vector2(a["pos"]), Vector2(b["pos"]), Color("#8d8578"), 10.0)
	for trail in TRAILS:
		if not forest_known:
			continue
		var a2 := _entry(String(trail["from"]))
		var b2 := _entry(String(trail["to"]))
		if a2.is_empty() or b2.is_empty():
			continue
		_dotted_trail(panel, Vector2(a2["pos"]), Vector2(b2["pos"]), Color("#6a5a3a"))
		var mid := (Vector2(a2["pos"]) + Vector2(b2["pos"])) / 2.0
		_centered_label(panel, String(trail["label"]), mid + Vector2(-100, -34), 200, 15, MUTED)
	# Marcadores dos lugares.
	for e in WORLD_MAP:
		var place := String(e.get("place", ""))
		var discovered := visited.has(place)
		var pos := Vector2(e["pos"])
		var kind := String(e.get("kind", ""))
		var entry_color: Color = e["color"]
		if kind == "forest":
			# A mata já foi desenhada acima; aqui só o nome (quando
			# descoberta) ou o "?" (quando ainda é mata sem nome).
			if discovered:
				_centered_label(panel, String(e["label"]), pos + Vector2(-110, 158), 220, 17, INK)
			else:
				_marker(panel, pos, UNKNOWN, String(e["label"]), false)
			continue
		if kind == "region" and not discovered:
			# Região futura: mancha esbatida, sem nome nem forma
			# definida, só com o "?".
			var patch := ColorRect.new()
			patch.color = Color(0.55, 0.5, 0.4, 0.45)
			patch.position = pos - Vector2(100, 45)
			patch.size = Vector2(200, 90)
			panel.add_child(patch)
		_marker(panel, pos, entry_color if discovered else UNKNOWN, String(e["label"]), discovered)
	# Rodapé: quem viaja, dia/hora e clima actuais.
	_footer(panel)

func _footer(panel: ColorRect) -> void:
	var ch: Dictionary = GameState.active_character
	var who := "Visitante — sem personagem ativo"
	if not ch.is_empty():
		who = "%s — %s" % [String(ch.get("name", "viajante")), String(ch.get("race", ""))]
	var text := "%s  •  %s  •  Clima: %s  •  Esc ou M também fecha o mapa-múndi." % [
		who, GameState.clock_label(), GameState.weather_label(),
	]
	var footer := _map_label(panel, text, Vector2(24, 634), 15, MUTED)
	footer.size = Vector2(1184, 22)
