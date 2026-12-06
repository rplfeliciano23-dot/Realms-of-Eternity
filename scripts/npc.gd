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
var speed := 40.0
var talking := false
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
	speed = float(data.get("speed", 40.0))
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
	# Sprite da arte (docs/visual_identity.md): um por NPC, reconhecível
	# pelo papel. Sem textura, volta aos retângulos coloridos antigos.
	var sprite_file := _sprite_file()
	var tex: Texture2D = Art.load_texture(sprite_file) if sprite_file != "" else null
	if tex != null:
		add_child(Art.fit_sprite(tex, Vector2(44, 52)))
	else:
		var body := ColorRect.new()
		body.color = body_color
		body.size = Vector2(32, 44)
		body.position = Vector2(-16, -22)
		add_child(body)
		var head := ColorRect.new()
		head.color = Color("#e8c98a")
		head.size = Vector2(20, 14)
		head.position = Vector2(-10, -20)
		add_child(head)
	var name_label := Label.new()
	name_label.text = npc_name
	name_label.position = Vector2(-48, -58)
	name_label.size = Vector2(96, 20)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 14)
	name_label.add_theme_color_override("font_color", Color("#d7b36a"))
	add_child(name_label)

func _sprite_file() -> String:
	match npc_id:
		"mercadora_marta":
			return "marta.png"
		"ferreiro_borin":
			return "borin.png"
		"ancia_elowen":
			return "elowen.png"
		"arqueira_luthien":
			return "luthien.png"
	return ""

func _build_area() -> void:
	var area := Area2D.new()
	area.name = "InteractArea"
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 90.0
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
	if talking:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	if waypoints.is_empty():
		velocity = Vector2.ZERO
		move_and_slide()
		return
	# À noite o NPC regressa devagar ao ponto inicial e fica por lá.
	if night_mode:
		var home: Vector2 = waypoints[0]
		var to_home: Vector2 = home - global_position
		if to_home.length() < 6.0:
			velocity = Vector2.ZERO
		else:
			velocity = to_home.normalized() * speed * 0.5
		move_and_slide()
		return
	if _waiting:
		_pause_timer -= delta
		velocity = Vector2.ZERO
		move_and_slide()
		if _pause_timer <= 0.0:
			_waiting = false
			_wp_index = (_wp_index + 1) % waypoints.size()
		return
	var target: Vector2 = waypoints[_wp_index]
	var to: Vector2 = target - global_position
	if to.length() < 6.0:
		_waiting = true
		_pause_timer = pause_seconds
		velocity = Vector2.ZERO
	else:
		velocity = to.normalized() * speed
	move_and_slide()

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
