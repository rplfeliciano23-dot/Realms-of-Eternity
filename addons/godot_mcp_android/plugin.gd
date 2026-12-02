@tool
extends EditorPlugin

const PORT := 18765
const MAX_REQUEST_BYTES := 65536
const MAX_FILE_BYTES := 262144
const ALLOWED_EXTENSIONS := ["gd", "tscn", "tres", "cfg", "json", "md", "godot"]

var _server := TCPServer.new()
var _clients: Array[Dictionary] = []
var _token := ""
var _status_label: Label
var _token_label: Label
var _panel: VBoxContainer

func _enter_tree() -> void:
	set_process(true)
	_generate_token()
	_create_panel()
	var err := _server.listen(PORT, "127.0.0.1")
	if err == OK:
		_set_status("Ativo em 127.0.0.1:%d | aguardando conexão" % PORT)
	else:
		_set_status("Falha ao iniciar servidor: %s" % error_string(err))

func _process(_delta: float) -> void:
	if _server.is_connection_available():
		var peer := _server.take_connection()
		if peer != null:
			_clients.append({"peer": peer, "buffer": ""})
			_set_status("TCP conectado | clientes: %d" % _clients.size())
	_process_clients()

func _exit_tree() -> void:
	set_process(false)
	for entry in _clients:
		var peer: StreamPeerTCP = entry["peer"]
		peer.disconnect_from_host()
	_clients.clear()
	_server.stop()
	if _panel != null:
		remove_control_from_bottom_panel(_panel)
		_panel.queue_free()

func _generate_token() -> void:
	var crypto := Crypto.new()
	_token = crypto.generate_random_bytes(24).hex_encode()

func _create_panel() -> void:
	_panel = VBoxContainer.new()
	_panel.name = "MCP Android"
	_status_label = Label.new()
	_token_label = Label.new()
	_token_label.text = "Token local: " + _token
	_token_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var copy_button := Button.new()
	copy_button.text = "Copiar token"
	copy_button.pressed.connect(func(): DisplayServer.clipboard_set(_token))
	_panel.add_child(_status_label)
	_panel.add_child(_token_label)
	_panel.add_child(copy_button)
	add_control_to_bottom_panel(_panel, "MCP Android")

func _set_status(message: String) -> void:
	if _status_label != null:
		_status_label.text = message

func _process_clients() -> void:
	for i in range(_clients.size() - 1, -1, -1):
		var entry: Dictionary = _clients[i]
		var peer: StreamPeerTCP = entry["peer"]
		peer.poll()
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			_clients.remove_at(i)
			_set_status("Cliente desconectado | clientes: %d" % _clients.size())
			continue
		var available := peer.get_available_bytes()
		if available > 0:
			var packet: Array = peer.get_data(mini(available, MAX_REQUEST_BYTES))
			if packet[0] == OK:
				entry["buffer"] = str(entry["buffer"]) + (packet[1] as PackedByteArray).get_string_from_utf8()
				_clients[i] = entry
				_set_status("Recebidos %d bytes do Termux" % available)
			else:
				_set_status("Erro ao ler dados: %s" % error_string(packet[0]))
		if str(entry["buffer"]).length() > MAX_REQUEST_BYTES:
			_send_response(peer, {"ok": false, "error": "request_too_large"})
			_clients.remove_at(i)
			continue
		var buffer := str(entry["buffer"])
		var newline := buffer.find("\n")
		if newline >= 0:
			var request_text := buffer.substr(0, newline).strip_edges()
			_set_status("Pedido recebido | processando JSON")
			var request = JSON.parse_string(request_text)
			var response := _handle_request(request)
			_send_response(peer, response)
			_clients.remove_at(i)
			_set_status("Resposta processada: %s" % str(response.get("error", "OK")))

func _handle_request(request: Variant) -> Dictionary:
	if not request is Dictionary:
		return {"ok": false, "error": "invalid_json_object"}
	if str(request.get("token", "")) != _token:
		return {"ok": false, "error": "unauthorized"}
	var method := str(request.get("method", ""))
	match method:
		"ping":
			return {"ok": true, "result": {"plugin": "Godot MCP Android Bridge", "version": "0.1.0", "godot": Engine.get_version_info(), "port": PORT}}
		"project_info":
			return {"ok": true, "result": {"project_name": ProjectSettings.get_setting("application/config/name", "Godot Project"), "project_path": ProjectSettings.globalize_path("res://"), "godot": Engine.get_version_info()}}
		"list_files":
			var root := str(request.get("path", "res://"))
			if not _is_safe_project_path(root):
				return {"ok": false, "error": "path_outside_project"}
			var files: Array[String] = []
			_list_files(root, 0, files)
			return {"ok": true, "result": {"files": files}}
		"read_file":
			var path := str(request.get("path", ""))
			if not _is_safe_project_path(path) or not ALLOWED_EXTENSIONS.has(path.get_extension().to_lower()):
				return {"ok": false, "error": "file_type_or_path_not_allowed"}
			if not FileAccess.file_exists(path):
				return {"ok": false, "error": "file_not_found"}
			var file := FileAccess.open(path, FileAccess.READ)
			if file == null:
				return {"ok": false, "error": "file_open_failed"}
			if file.get_length() > MAX_FILE_BYTES:
				return {"ok": false, "error": "file_too_large"}
			return {"ok": true, "result": {"path": path, "content": file.get_as_text()}}
		_:
			return {"ok": false, "error": "method_not_supported"}

func _is_safe_project_path(path: String) -> bool:
	return path.begins_with("res://") and not path.contains("..") and not path.contains("\\") and path.length() <= 512

func _list_files(path: String, depth: int, results: Array[String]) -> void:
	if depth > 5 or results.size() >= 200:
		return
	var directory := DirAccess.open(path)
	if directory == null:
		return
	directory.list_dir_begin()
	var item := directory.get_next()
	while item != "" and results.size() < 200:
		if item != "." and item != ".." and not item.begins_with("."):
			var child := path.path_join(item)
			if directory.current_is_dir():
				_list_files(child, depth + 1, results)
			elif ALLOWED_EXTENSIONS.has(item.get_extension().to_lower()):
				results.append(child)
		item = directory.get_next()
	directory.list_dir_end()

func _send_response(peer: StreamPeerTCP, response: Dictionary) -> void:
	var err := peer.put_data((JSON.stringify(response) + "\n").to_utf8_buffer())
	if err != OK:
		_set_status("Falha ao enviar resposta: %s" % error_string(err))
	peer.disconnect_from_host()
