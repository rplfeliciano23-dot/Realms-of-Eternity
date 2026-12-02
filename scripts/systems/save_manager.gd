extends Node
class_name GameSaveManager

const SAVE_PATH := "user://wild_frontier_save.json"

static func save_game(data: Dictionary) -> bool:
    var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file == null:
        push_error("Nao foi possivel abrir o arquivo de salvamento.")
        return false
    file.store_string(JSON.stringify(data, "\t"))
    file.close()
    return true

static func load_game() -> Dictionary:
    if not FileAccess.file_exists(SAVE_PATH):
        return {}
    var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
    if file == null:
        return {}
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    file.close()
    if parsed is Dictionary:
        return parsed
    push_warning("Arquivo de salvamento invalido. Um novo jogo sera iniciado.")
    return {}

static func has_save() -> bool:
    return FileAccess.file_exists(SAVE_PATH)

static func delete_save() -> void:
    if FileAccess.file_exists(SAVE_PATH):
        DirAccess.remove_absolute(SAVE_PATH)
