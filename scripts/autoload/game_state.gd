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

func _save_world() -> void:
	var data := {"active_character": active_character, "legacies": legacies, "world_events": world_events, "npc_memories": npc_memories, "version": 1}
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
