extends Node

signal character_created(character: Dictionary)
signal character_died(legacy: Dictionary)

const SAVE_PATH := "user://world_state.json"
const RACES := {
	"Humano": {"agilidade": 5, "forca": 5, "magia": 3, "origem": "Cidade Humana"},
	"Elfo": {"agilidade": 7, "forca": 3, "magia": 6, "origem": "Refúgio Élfico"},
	"Anão": {"agilidade": 3, "forca": 8, "magia": 3, "origem": "Cidade dos Anões"},
	"Ogro": {"agilidade": 2, "forca": 9, "magia": 2, "origem": "Terras dos Ogros"},
	"Homem-lobo": {"agilidade": 8, "forca": 7, "magia": 2, "origem": "Território dos Lobos"}
}

var active_character: Dictionary = {}
var legacies: Array[Dictionary] = []
var world_events: Array[Dictionary] = []
# Memória dos NPCs sobre o personagem ativo (Marco 3).
# npc_memories[npc_id] = {"character_id": ..., "character_name": ..., "talks": int, "last_talked_at": ...}
# A memória é do personagem ativo: um novo personagem começa do zero com
# cada NPC, e o personagem anterior passa a ser lembrado como legado.
# Migração: saves v1 antigos não têm "npc_memories"; _load_world usa
# {} como padrão, sem apagar legados nem o personagem ativo.
var npc_memories: Dictionary = {}

# Relógio e clima do mundo (Marco 3 — dia/noite e clima).
# world_minutes: minutos de jogo desde as 00:00 (0..1439). O dia começa
# às 08:00 (480) e o clima começa limpo. Só avançam enquanto um mapa
# está aberto (ver advance_clock); não há passagem de tempo entre
# sessões (secção 13 do documento de visão, por confirmar).
# Migração: saves v1 antigos não têm estes campos; _load_world usa os
# padrões acima, sem apagar personagem, legados, memórias nem eventos.
var world_day := 1
var world_minutes := 480.0
var world_weather := WorldClock.WEATHER_CLEAR
# Minutos de jogo até ao próximo sorteio de clima (2 a 4 horas).
var _weather_timer := 180.0
# Hora inteira do último save do relógio (poupa escritas no disco).
var _last_saved_hour := -1

func _ready() -> void:
	_load_world()

func create_character(character_name: String, race: String) -> bool:
	var clean_name := character_name.strip_edges()
	if clean_name.is_empty() or not RACES.has(race) or not active_character.is_empty():
		return false
	var stats: Dictionary = RACES[race].duplicate(true)
	active_character = {
		"id": str(Time.get_unix_time_from_system()) + "_" + str(randi()),
		"name": clean_name, "race": race, "origin": stats["origem"],
		"agilidade": stats["agilidade"], "forca": stats["forca"], "magia": stats["magia"],
		"created_at": Time.get_datetime_string_from_system(true),
		"visited_places": [], "deeds": []
	}
	_record_event("personagem_criado", {"name": clean_name, "race": race, "origin": stats["origem"]})
	_save_world()
	character_created.emit(active_character.duplicate(true))
	return true

func record_visit(place: String) -> void:
	if active_character.is_empty() or place.is_empty(): return
	if not active_character["visited_places"].has(place):
		active_character["visited_places"].append(place)
		_record_event("local_visitado", {"character": active_character["name"], "place": place})
		_save_world()

func record_deed(description: String) -> void:
	if active_character.is_empty() or description.strip_edges().is_empty(): return
	active_character["deeds"].append(description.strip_edges())
	_record_event("feito", {"character": active_character["name"], "description": description.strip_edges()})
	_save_world()

func die_permanently(cause: String = "Destino desconhecido") -> void:
	if active_character.is_empty(): return
	var legacy := active_character.duplicate(true)
	legacy["death_cause"] = cause
	legacy["died_at"] = Time.get_datetime_string_from_system(true)
	legacy["status"] = "falecido"
	legacies.append(legacy)
	_record_event("morte_permanente", {"name": legacy["name"], "race": legacy["race"], "origin": legacy["origin"]})
	active_character.clear()
	_save_world()
	character_died.emit(legacy)

func get_legacy_mentions(place: String) -> Array[String]:
	var mentions: Array[String] = []
	for old in legacies:
		if old.get("visited_places", []).has(place):
			mentions.append("Dizem que %s, %s, passou por aqui." % [old.get("name", "Alguém"), old.get("race", "viajante")])
	return mentions

# ---------------------------------------------------------------- memória de NPCs

func get_npc_talks(npc_id: String) -> int:
	if active_character.is_empty() or npc_id.is_empty():
		return 0
	var mem: Dictionary = npc_memories.get(npc_id, {})
	if String(mem.get("character_id", "")) != String(active_character.get("id", "")):
		return 0
	return int(mem.get("talks", 0))

func record_npc_talk(npc_id: String) -> int:
	if active_character.is_empty() or npc_id.is_empty():
		return 0
	var talks := get_npc_talks(npc_id) + 1
	npc_memories[npc_id] = {
		"character_id": active_character.get("id", ""),
		"character_name": active_character.get("name", ""),
		"talks": talks,
		"last_talked_at": Time.get_datetime_string_from_system(true),
	}
	_record_event("conversa_npc", {"npc": npc_id, "character": active_character.get("name", ""), "talks": talks})
	_save_world()
	return talks

func _record_event(kind: String, details: Dictionary) -> void:
	world_events.append({"type": kind, "details": details, "at": Time.get_datetime_string_from_system(true)})

# ---------------------------------------------------------------- relógio e clima

func hour() -> float:
	return fposmod(world_minutes, WorldClock.MINUTES_PER_DAY) / 60.0

func is_night() -> bool:
	return WorldClock.is_night(hour())

func clock_label() -> String:
	return WorldClock.format_clock(world_day, world_minutes)

func weather_label() -> String:
	return WorldClock.weather_label(world_weather)

# Avança o relógio (chamado pelos mapas, uma vez por fotograma, só
# quando o jogo está a correr: pausa com o diário ou o diálogo aberto).
# 1 segundo real = 1 minuto de jogo. O clima é sorteado a cada 2 a 4
# horas de jogo. O save só é escrito quando a hora, o dia ou o clima
# mudam, para não escrever no disco a cada fotograma.
func advance_clock(delta: float) -> void:
	if delta <= 0.0:
		return
	var day_before := world_day
	var weather_before := world_weather
	world_minutes += delta * WorldClock.MINUTES_PER_SECOND
	while world_minutes >= WorldClock.MINUTES_PER_DAY:
		world_minutes -= WorldClock.MINUTES_PER_DAY
		world_day += 1
	_weather_timer -= delta * WorldClock.MINUTES_PER_SECOND
	if _weather_timer <= 0.0:
		world_weather = WorldClock.roll_weather(world_weather)
		_weather_timer = float(randi_range(120, 240))
	var h := int(world_minutes / 60.0)
	if h != _last_saved_hour or world_day != day_before or world_weather != weather_before:
		_last_saved_hour = h
		_save_world()

# API para testes e para saltos de tempo: define o dia e a hora.
func set_time(day: int, minutes: float) -> void:
	world_day = maxi(1, day)
	world_minutes = clampf(fposmod(minutes, WorldClock.MINUTES_PER_DAY), 0.0, WorldClock.MINUTES_PER_DAY - 1.0)
	_last_saved_hour = int(world_minutes / 60.0)
	_save_world()

# API para testes: define o clima (valor inválido vira "limpo").
func set_weather(weather: String) -> void:
	world_weather = weather if WorldClock.WEATHERS.has(weather) else WorldClock.WEATHER_CLEAR
	_weather_timer = 180.0
	_save_world()

# Regista um acontecimento local (feira, noite de lua, chuva...) na
# linha do tempo do diário. Dispara uma vez por travessia: quem chama
# decide quando a condição foi cruzada.
func record_local_event(event_name: String, text: String) -> void:
	_record_event("evento_local", {
		"evento": event_name, "texto": text,
		"dia": world_day, "hora": WorldClock.format_hour(world_minutes),
	})
	_save_world()

func _save_world() -> void:
	var data := {"active_character": active_character, "legacies": legacies, "world_events": world_events, "npc_memories": npc_memories, "world_day": world_day, "world_minutes": world_minutes, "world_weather": world_weather, "version": 1}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file: file.store_string(JSON.stringify(data, "\t"))

func _load_world() -> void:
	if not FileAccess.file_exists(SAVE_PATH): return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file: return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		active_character = parsed.get("active_character", {})
		legacies.assign(parsed.get("legacies", []))
		world_events.assign(parsed.get("world_events", []))
		# Saves v1 antigos não têm "npc_memories": padrão vazio, sem perda de dados.
		var mem: Variant = parsed.get("npc_memories", {})
		npc_memories = mem if mem is Dictionary else {}
		# Saves v1 antigos não têm relógio nem clima: dia 1, 08:00, limpo.
		world_day = maxi(1, int(parsed.get("world_day", 1)))
		world_minutes = clampf(float(parsed.get("world_minutes", 480.0)), 0.0, WorldClock.MINUTES_PER_DAY - 1.0)
		var w := String(parsed.get("world_weather", WorldClock.WEATHER_CLEAR))
		world_weather = w if WorldClock.WEATHERS.has(w) else WorldClock.WEATHER_CLEAR
		_last_saved_hour = int(world_minutes / 60.0)
