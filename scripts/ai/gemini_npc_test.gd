extends Node

const MODEL := "gemini-3.8-flash"
const API_URL := "https://generativelanguage.googleapis.com/v1beta/models/" + MODEL + ":generateContent"
const LOCAL_CONFIG_PATH := "user://gemini_local.cfg"
const MAX_HISTORY := 8

var api_key := ""
var history: Array[Dictionary] = []
var request_busy := false
var layer: CanvasLayer
var panel: PanelContainer
var status_label: Label
var transcript: RichTextLabel
var input_field: LineEdit
var key_field: LineEdit
var npc_selector: OptionButton
var request_node: HTTPRequest

const NPCS := [
	{"name": "Marta, a agricultora", "persona": "Você é Marta, uma agricultora experiente, acolhedora e prática. Conhece plantio, sementes, estações e animais."},
	{"name": "Bento, o explorador", "persona": "Você é Bento, um explorador cauteloso, curioso e bem-humorado. Conhece os biomas, rios, cavernas e perigos da região."},
	{"name": "Tobias, o ferreiro", "persona": "Você é Tobias, um ferreiro direto e paciente. Conhece ferramentas, minérios, forja, construção e fabricação."}
]

func _ready() -> void:
	_load_local_key()
	_build_interface()

func _load_local_key() -> void:
	var config := ConfigFile.new()
	if config.load(LOCAL_CONFIG_PATH) == OK:
		api_key = str(config.get_value("gemini", "api_key", ""))

func _save_local_key(value: String) -> void:
	api_key = value.strip_edges()
	var config := ConfigFile.new()
	config.set_value("gemini", "api_key", api_key)
	var error := config.save(LOCAL_CONFIG_PATH)
	if error != OK:
		_set_status("Não foi possível salvar a chave neste dispositivo.")

func _build_interface() -> void:
	layer = CanvasLayer.new()
	layer.layer = 30
	add_child(layer)

	var open_button := Button.new()
	open_button.text = "CONVERSAR IA"
	open_button.position = Vector2(18, 18)
	open_button.custom_minimum_size = Vector2(150, 46)
	open_button.pressed.connect(_toggle_panel)
	layer.add_child(open_button)

	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-310, -220)
	panel.size = Vector2(620, 440)
	panel.visible = false
	layer.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)

	var heading := HBoxContainer.new()
	column.add_child(heading)
	var title := Label.new()
	title.text = "WILD FRONTIER — CONVERSA COM NPC"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	var close_button := Button.new()
	close_button.text = "FECHAR"
	close_button.pressed.connect(func(): panel.visible = false)
	heading.add_child(close_button)

	var key_caption := Label.new()
	key_caption.text = "Chave Gemini (fica salva somente neste dispositivo):"
	column.add_child(key_caption)
	key_field = LineEdit.new()
	key_field.secret = true
	key_field.placeholder_text = "Cole sua chave do Google AI Studio"
	key_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	key_field.text = api_key
	column.add_child(key_field)
	var save_button := Button.new()
	save_button.text = "SALVAR CHAVE LOCALMENTE"
	save_button.pressed.connect(_on_save_key_pressed)
	column.add_child(save_button)

	npc_selector = OptionButton.new()
	for npc in NPCS:
		npc_selector.add_item(str(npc["name"]))
	column.add_child(npc_selector)

	transcript = RichTextLabel.new()
	transcript.bbcode_enabled = true
	transcript.fit_content = false
	transcript.size_flags_vertical = Control.SIZE_EXPAND_FILL
	transcript.custom_minimum_size = Vector2(0, 150)
	transcript.text = "[b]Marta:[/b] Olá, viajante! Escolha um morador e comece uma conversa."
	column.add_child(transcript)

	input_field = LineEdit.new()
	input_field.placeholder_text = "Escreva sua mensagem..."
	input_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input_field.text_submitted.connect(_send_message)
	column.add_child(input_field)

	var send_button := Button.new()
	send_button.text = "ENVIAR MENSAGEM"
	send_button.pressed.connect(func(): _send_message(input_field.text))
	column.add_child(send_button)

	status_label = Label.new()
	status_label.text = "Modo de teste local. Sua chave não é enviada ao GitHub."
	column.add_child(status_label)

	request_node = HTTPRequest.new()
	request_node.timeout = 30.0
	request_node.request_completed.connect(_on_request_completed)
	add_child(request_node)

func _on_save_key_pressed() -> void:
	_save_local_key(key_field.text)
	_set_status("Chave salva localmente.")

func _toggle_panel() -> void:
	panel.visible = not panel.visible
	if panel.visible:
		input_field.grab_focus()

func _set_status(value: String) -> void:
	if is_instance_valid(status_label):
		status_label.text = value

func _send_message(raw_message: String) -> void:
	var message := raw_message.strip_edges()
	if message.is_empty() or request_busy:
		return
	if api_key.is_empty():
		_set_status("Cole e salve sua chave Gemini antes de enviar.")
		return

	input_field.clear()
	var npc: Dictionary = NPCS[npc_selector.selected]
	transcript.append_text("\n\n[b]Você:[/b] " + message)
	var user_entry := {"role": "user", "parts": [{"text": message}]}
	history.append(user_entry)
	while history.size() > MAX_HISTORY:
		history.pop_front()

	var system_text := str(npc["persona"]) + "\nVocê vive no mundo de WILD FRONTIER 2D, um jogo de sobrevivência 2D/2.5D. Responda em português brasileiro, de forma natural, como personagem do mundo. Não diga que é uma IA nem saia do personagem. Ajude com exploração, coleta, agricultura, criação de animais, construção, crafting e sobrevivência. Seja breve (2 a 5 frases), não invente que itens foram entregues ou ações foram executadas no jogo. Se pedirem algo impossível, explique dentro do papel do personagem."

	var payload := {
		"systemInstruction": {"parts": [{"text": system_text}]},
		"contents": history,
		"generationConfig": {"temperature": 0.85, "maxOutputTokens": 180}
	}
	var headers := PackedStringArray([
		"Content-Type: application/json",
		"x-goog-api-key: " + api_key
	])
	var body := JSON.stringify(payload)
	request_busy = true
	_set_status("Conectando ao Gemini...")
	var error := request_node.request(API_URL, headers, HTTPClient.METHOD_POST, body)
	if error != OK:
		request_busy = false
		_set_status("Não foi possível iniciar a conexão. Verifique a internet.")
		_append_fallback()

func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	request_busy = false
	if result != HTTPRequest.RESULT_SUCCESS:
		_set_status("Falha de rede. Confira sua conexão e tente novamente.")
		_append_fallback()
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if response_code < 200 or response_code >= 300:
		var detail := "HTTP " + str(response_code)
		if parsed is Dictionary and parsed.has("error"):
			detail += ": " + str(parsed["error"].get("message", "erro da API"))
		_set_status(detail)
		return
	if not (parsed is Dictionary):
		_set_status("Resposta do Gemini inválida.")
		return
	var candidates: Array = parsed.get("candidates", [])
	if candidates.is_empty():
		_set_status("O Gemini não retornou uma resposta. Tente novamente.")
		return
	var parts: Array = candidates[0].get("content", {}).get("parts", [])
	var answer := ""
	for part in parts:
		if part is Dictionary:
			answer += str(part.get("text", ""))
	if answer.is_empty():
		_set_status("Resposta vazia do Gemini.")
		return
	transcript.append_text("\n[b]NPC:[/b] " + answer)
	history.append({"role": "model", "parts": [{"text": answer}]})
	while history.size() > MAX_HISTORY:
		history.pop_front()
	_set_status("Gemini conectado.")

func _append_fallback() -> void:
	transcript.append_text("\n[i]O morador continua disponível mesmo sem conexão: 'Desculpe, viajante. O vento está forte e não consegui ouvir direito. Tente novamente mais tarde.'[/i]")
