class_name NPC
extends CharacterBody2D
## NPC reutilizável (Marco 3 — mundo vivo).
## Identidade (id, nome, papel, raça de origem), rotina (anda devagar
## entre waypoints e pausa em cada um; a rotina pausa enquanto o jogador
## conversa com ele) e diálogo contextual, gerado a partir do GameState:
## primeira conversa x repetição, raça do jogador, feito/local relevante
## e legados de personagens falecidos. A memória da conversa (quantas
## vezes o personagem ativo falou com este NPC) fica no GameState
## (npc_memories) e persiste no world_state.json.
## Criado por código nos mapas (ver human_city.gd / elf_refuge.gd):
## o mapa cria o nó, chama setup(data) e conecta os sinais player_near /
## player_left. O diálogo em si (painel de HUD) é do mapa.

signal player_near(npc: NPC)
signal player_left(npc: NPC)

var npc_id: String = ""
var npc_name: String = ""
var role: String = ""
var home_race: String = ""
var home_place: String = ""
var legacy_place: String = ""
var context_place: String = ""
var context_deed: String = ""
var context_deed_line: String = ""
var context_place_line: String = ""
var context_default_line: String = ""
var night_line: String = ""
var rain_line: String = ""
var fair_line: String = ""
var first_greeting: String = ""
var repeat_greeting: String = ""
var foreign_line: String = ""
var local_line: String = ""
var farewell: String = ""
var waypoints: Array[Vector2] = []
var pause_seconds := 2.5
var speed := 54.0
var talking := false
var _visual_root: Node2D = null
var _character_sprite: Sprite2D = null
var _animation_clock := 0.0
# Modo noturno (Marco 3 — dia/noite): à noite o NPC volta para junto
# do seu ponto inicial (waypoints[0]) e fica por lá, em vez de vaguear.
# O mapa põe night_mode a cada fotograma (ver WorldAmbient.tick).
var night_mode := false
# Feira da manhã ativa (só a Marta, na Cidade Humana, das 08:00 às
# 12:00). O mapa põe fair_active a cada fotograma.
var fair_active := false

var _wp_index := 0
var _waiting := false
var _pause_timer := 0.0

func setup(data: Dictionary) -> void:
	npc_id = String(data.get("id", ""))
	npc_name = String(data.get("name", ""))
	role = String(data.get("role", ""))
	home_race = String(data.get("home_race", ""))
	home_place = String(data.get("home_place", ""))
	legacy_place = String(data.get("legacy_place", ""))
	context_place = String(data.get("context_place", ""))
	context_deed = String(data.get("context_deed", ""))
	context_deed_line = String(data.get("context_deed_line", ""))
	context_place_line = String(data.get("context_place_line", ""))
	context_default_line = String(data.get("context_default_line", ""))
	night_line = String(data.get("night_line", ""))
	rain_line = String(data.get("rain_line", ""))
	fair_line = String(data.get("fair_line", ""))
	first_greeting = String(data.get("first_greeting", ""))
	repeat_greeting = String(data.get("repeat_greeting", ""))
	foreign_line = String(data.get("foreign_line", ""))
	local_line = String(data.get("local_line", ""))
	farewell = String(data.get("farewell", ""))
	pause_seconds = float(data.get("pause_seconds", 2.5))
	speed = float(data.get("speed", 54.0))
	global_position = data.get("pos", Vector2.ZERO)
	waypoints.clear()
	for w in data.get("waypoints", []):
		waypoints.append(w)
	if waypoints.is_empty():
		waypoints.append(global_position)
	var body_color: Color = data.get("color", Color("#c96a4a"))
	_build_visual(body_color)
	_build_area()

func _build_visual(body_color: Color) -> void:
	var shape := CollisionShape2D.new()
	var capsule := CapsuleShape2D.new()
	capsule.radius = 14.0
	capsule.height = 40.0
	shape.shape = capsule
	add_child(shape)

	_visual_root = Node2D.new()
	_visual_root.name = "AnimatedVisual"
	add_child(_visual_root)
	var asset := "marta.png" if npc_id == "mercadora_marta" else ("borin.png" if npc_id == "ferreiro_borin" else "")
	var art: Texture2D = ArtPack.texture(asset) if asset != "" else null
	if art != null:
		_character_sprite = Sprite2D.new()
		_character_sprite.name = "CharacterArt"
		_character_sprite.texture = art
		_character_sprite.centered = false
		_character_sprite.offset = Vector2(-art.get_width() * 0.5, -art.get_height())
		_character_sprite.scale = Vector2.ONE * 0.07
		_character_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_visual_root.add_child(_character_sprite)
	else:
		var body := ColorRect.new()
		body.color = body_color
		body.size = Vector2(32, 44)
		body.position = Vector2(-16, -44)
		_visual_root.add_child(body)
		var head := ColorRect.new()
		head.color = Color("#e8c98a")
		head.size = Vector2(20, 14)
		head.position = Vector2(-10, -40)
		_visual_root.add_child(head)

	var name_label := Label.new()
	name_label.text = npc_name
	name_label.position = Vector2(-48, -58)
	name_label.size = Vector2(96, 20)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 14)
	name_label.add_theme_color_override("font_color", Color("#d7b36a"))
	add_child(name_label)

func face_toward(world_position: Vector2) -> void:
	var horizontal := world_position.x - global_position.x
	if _character_sprite != null and absf(horizontal) > 3.0:
		_character_sprite.flip_h = horizontal < 0.0

func _build_area() -> void:
	var area := Area2D.new()
	area.name = "InteractArea"
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 72.0
	shape.shape = circle
	area.add_child(shape)
	add_child(area)
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node2D) -> void:
	if body.name == "Player":
		player_near.emit(self)

func _on_body_exited(body: Node2D) -> void:
	if body.name == "Player":
		player_left.emit(self)

func _physics_process(delta: float) -> void:
	var desired_velocity := Vector2.ZERO
	if talking or waypoints.is_empty():
		velocity = velocity.move_toward(Vector2.ZERO, 260.0 * delta)
		move_and_slide()
		return
	if night_mode:
		var home: Vector2 = waypoints[0]
		var to_home: Vector2 = home - global_position
		if to_home.length() >= 6.0:
			desired_velocity = to_home.normalized() * speed * 0.5
	elif _waiting:
		_pause_timer -= delta
		if _pause_timer <= 0.0:
			_waiting = false
			_wp_index = (_wp_index + 1) % waypoints.size()
	else:
		var target: Vector2 = waypoints[_wp_index]
		var to_target: Vector2 = target - global_position
		if to_target.length() < 6.0:
			_waiting = true
			_pause_timer = pause_seconds
		else:
			desired_velocity = to_target.normalized() * speed
	velocity = velocity.move_toward(desired_velocity, 240.0 * delta)
	move_and_slide()
	if _character_sprite != null and absf(velocity.x) > 4.0:
		_character_sprite.flip_h = velocity.x < 0.0

func _process(delta: float) -> void:
	if _visual_root == null:
		return
	if velocity.length() > 5.0:
		_animation_clock += delta * 9.0
		_visual_root.position.y = -absf(sin(_animation_clock)) * 1.5
		_visual_root.rotation = clampf(velocity.x / maxf(speed, 1.0), -1.0, 1.0) * 0.025
	else:
		_visual_root.position.y = move_toward(_visual_root.position.y, 0.0, delta * 8.0)
		_visual_root.rotation = move_toward(_visual_root.rotation, 0.0, delta * 0.25)

# ---------------------------------------------------------------- diálogo

func talk_count() -> int:
	return GameState.get_npc_talks(npc_id)

func build_dialogue() -> Array[String]:
	var lines: Array[String] = []
	var ch: Dictionary = GameState.active_character
	var player_name: String = String(ch.get("name", "viajante"))
	var race: String = String(ch.get("race", ""))
	var talks := talk_count()
	# 1. Saudação: primeira conversa x repetição (o contador é o número
	# de conversas anteriores; a conversa atual ainda não foi registada).
	# Sucessor: quando há legados e este personagem ainda nunca falou
	# com o NPC, a primeira saudação lembra o legado mais recente.
	if talks == 0 and not GameState.legacies.is_empty():
		var recent: Dictionary = GameState.legacies[GameState.legacies.size() - 1]
		lines.append("Um novo rosto por aqui... O último que passou foi %s, %s. Que a sua jornada seja longa, %s." % [
			recent.get("name", "Alguém"),
			recent.get("race", "viajante"),
			player_name,
		])
	elif talks == 0:
		lines.append(first_greeting.replace("{name}", player_name))
	else:
		lines.append(repeat_greeting.replace("{name}", player_name).replace("{talks}", str(talks + 1)))
	# 2. Reação à raça do jogador.
	if race == "":
		lines.append("Viajar sem nome é o mesmo que viajar sem rumo, viajante.")
	elif race == home_race:
		lines.append(local_line.replace("{name}", player_name))
	else:
		lines.append(foreign_line.replace("{name}", player_name))
	# 3. Contexto: feito ou local relevante que o jogador já conhece.
	var deeds: Array = ch.get("deeds", [])
	var visited: Array = ch.get("visited_places", [])
	if context_deed != "" and deeds.has(context_deed):
		lines.append(context_deed_line.replace("{name}", player_name))
	elif context_place != "" and visited.has(context_place):
		lines.append(context_place_line.replace("{name}", player_name))
	else:
		lines.append(context_default_line.replace("{name}", player_name))
	# 3.5 Tempo e clima: feira da manhã, noite ou chuva (a noite tem
	# prioridade sobre a chuva). Só uma destas linhas entra no diálogo.
	if fair_active and fair_line != "":
		lines.append(fair_line.replace("{name}", player_name))
	elif GameState.is_night() and night_line != "":
		lines.append(night_line.replace("{name}", player_name))
	elif GameState.world_weather == WorldClock.WEATHER_RAIN and rain_line != "":
		lines.append(rain_line.replace("{name}", player_name))
	# 4. Reações a legados (Marco 3 — reações a legados): luto na
	# primeira conversa depois da morte, semelhança do sucessor com o
	# legado e memória mais profunda depois da homenagem. Substituem a
	# antiga linha genérica, que repetia sempre a mesma frase.
	for line in _legacy_reaction_lines(player_name, race, String(ch.get("origin", ""))):
		lines.append(line)
	# 5. Despedida.
	lines.append(farewell.replace("{name}", player_name))
	return lines

# Linhas de reação a legados, por ordem: luto, semelhança, memória.
# Luto: o legado mais recente do lugar do NPC ainda não chorado por
# este NPC — aparece só na primeira conversa depois dessa morte e
# fica marcado como chorado (ver GameState.mourned).
# Semelhança: o legado mais recente do lugar com a mesma raça ou
# origem do personagem ativo.
# Memória: o legado mais recente do lugar já homenageado no Memorial
# e sobre o qual este NPC ainda não contou a memória — aparece só na
# primeira conversa depois da homenagem e usa os dados reais do
# legado (quantos lugares visitou e o primeiro feito).
func _legacy_reaction_lines(player_name: String, race: String, origin: String) -> Array[String]:
	var lines: Array[String] = []
	var candidates: Array[Dictionary] = GameState.legacies_at_places([legacy_place, home_place])
	if candidates.is_empty():
		return lines
	# Luto.
	for old in candidates:
		if not GameState.has_mourned(npc_id, old):
			GameState.mark_mourned(npc_id, old)
			lines.append("Ainda me lembro de %s, %s. Morreu — %s. Passou por aqui antes de partir, e este lugar não esquece quem passa." % [
				old.get("name", "Alguém"),
				old.get("race", "viajante"),
				old.get("death_cause", "destino desconhecido"),
			])
			break
	# Semelhança.
	for old in candidates:
		if String(old.get("race", "")) == race or String(old.get("origin", "")) == origin:
			lines.append("Você me faz lembrar %s, %s. Também passou por aqui, com o mesmo jeito de andar e de olhar para o mundo." % [
				old.get("name", "Alguém"),
				old.get("race", "viajante"),
			])
			break
	# Memória depois da homenagem.
	for old in candidates:
		if GameState.has_paid_homage(old) and not GameState.has_shared_memory(npc_id, old):
			GameState.mark_memory_shared(npc_id, old)
			var places: Array = old.get("visited_places", [])
			var deeds: Array = old.get("deeds", [])
			var memory := "Depois da sua homenagem, lembrei-me melhor de %s. Visitou %d %s" % [
				old.get("name", "Alguém"),
				places.size(),
				"lugar" if places.size() == 1 else "lugares",
			]
			if not places.is_empty():
				memory += " — " + _join_places(places)
			if not deeds.is_empty():
				memory += " — e fez isto: %s." % String(deeds[0])
			else:
				memory += ", e nunca esquecerei a sua passagem por aqui."
			lines.append(memory)
			break
	return lines

func _join_places(places: Array) -> String:
	var parts := PackedStringArray()
	for p in places:
		parts.append(str(p))
	return ", ".join(parts)
