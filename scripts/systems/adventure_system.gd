extends RefCounted
class_name WFAdventureSystem
## Combate e progressao original: criaturas hostis, dano e recompensas.

const MAX_HOSTILES := 5
const SPAWN_INTERVAL := 13.0
const ENEMIES := {
    &"forest_slime": {"name": "Gosma da Floresta", "health": 24.0, "damage": 7, "speed": 44.0, "drop": &"gel", "drop_amount": 2},
    &"sand_slime": {"name": "Gosma da Areia", "health": 32.0, "damage": 9, "speed": 35.0, "drop": &"gel", "drop_amount": 3},
    &"frost_slime": {"name": "Gosma Glacial", "health": 28.0, "damage": 8, "speed": 40.0, "drop": &"gel", "drop_amount": 2}
}

var hostiles: Array[Dictionary] = []
var max_health: float = 100.0
var player_health: float = 100.0
var _next_enemy_id: int = 1
var _spawn_timer: float = 5.0
var _invulnerability_timer: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(seed_value: int = 27491) -> void:
    _rng.seed = seed_value


func update(delta: float, player_position: Vector2, is_night: bool, biome: String = "forest", is_dashing: bool = false) -> Dictionary:
    var result: Dictionary = {"changed": false, "spawned": false, "player_damage": 0}
    _invulnerability_timer = maxf(0.0, _invulnerability_timer - delta)
    if is_night:
        _spawn_timer -= delta
        if _spawn_timer <= 0.0 and hostiles.size() < MAX_HOSTILES:
            var species: StringName = _enemy_for_biome(biome)
            var angle: float = _rng.randf_range(0.0, TAU)
            var spawn_distance: float = _rng.randf_range(285.0, 370.0)
            var spawn_position: Vector2 = player_position + Vector2.from_angle(angle) * spawn_distance
            add_enemy(species, spawn_position)
            _spawn_timer = SPAWN_INTERVAL
            result["spawned"] = true
            result["changed"] = true
    else:
        _spawn_timer = maxf(_spawn_timer, 3.0)

    for i in range(hostiles.size()):
        var hostile: Dictionary = hostiles[i]
        var enemy_position: Vector2 = hostile.get("position", Vector2.ZERO)
        var distance_to_player: float = enemy_position.distance_to(player_position)
        var attack_cooldown: float = maxf(0.0, float(hostile.get("attack_cooldown", 0.0)) - delta)
        hostile["attack_cooldown"] = attack_cooldown
        if is_night and distance_to_player < 420.0:
            if distance_to_player > 31.0:
                var direction: Vector2 = (player_position - enemy_position).normalized()
                enemy_position += direction * float(hostile.get("speed", 40.0)) * delta
                hostile["position"] = enemy_position
                result["changed"] = true
                distance_to_player = enemy_position.distance_to(player_position)
            if distance_to_player <= 33.0 and attack_cooldown <= 0.0 and _invulnerability_timer <= 0.0 and not is_dashing:
                var damage: int = int(hostile.get("damage", 6))
                player_health = maxf(0.0, player_health - float(damage))
                hostile["attack_cooldown"] = 1.35
                _invulnerability_timer = 0.8
                result["player_damage"] = damage
                result["changed"] = true
        hostiles[i] = hostile
    return result


func _enemy_for_biome(biome: String) -> StringName:
    if biome == "desert":
        return &"sand_slime"
    if biome == "snow":
        return &"frost_slime"
    return &"forest_slime"


func add_enemy(species: StringName, spawn_position: Vector2) -> int:
    var normalized_species: StringName = species if ENEMIES.has(species) else &"forest_slime"
    var stats: Dictionary = ENEMIES[normalized_species]
    var enemy_id: int = _next_enemy_id
    _next_enemy_id += 1
    hostiles.append({
        "id": enemy_id,
        "species": String(normalized_species),
        "position": spawn_position,
        "health": float(stats.get("health", 20.0)),
        "max_health": float(stats.get("health", 20.0)),
        "damage": int(stats.get("damage", 5)),
        "speed": float(stats.get("speed", 40.0)),
        "drop_id": String(stats.get("drop", "gel")),
        "drop_amount": int(stats.get("drop_amount", 1)),
        "attack_cooldown": 0.0
    })
    return enemy_id


func attack_nearest(player_position: Vector2, reach: float, damage: int) -> Dictionary:
    var best_index: int = -1
    var best_distance: float = reach
    for i in range(hostiles.size()):
        var hostile: Dictionary = hostiles[i]
        var enemy_position: Vector2 = hostile.get("position", Vector2.ZERO)
        var distance: float = enemy_position.distance_to(player_position)
        if distance <= best_distance:
            best_distance = distance
            best_index = i
    if best_index < 0:
        return {}
    var target: Dictionary = hostiles[best_index]
    var stats: Dictionary = ENEMIES.get(StringName(str(target.get("species", ""))), ENEMIES[&"forest_slime"])
    var remaining_health: float = maxf(0.0, float(target.get("health", 1.0)) - float(maxi(1, damage)))
    if remaining_health <= 0.0:
        hostiles.remove_at(best_index)
        return {
            "hit": true,
            "defeated": true,
            "enemy_name": String(stats.get("name", "Criatura")),
            "drop_id": String(target.get("drop_id", "gel")),
            "drop_amount": int(target.get("drop_amount", 1))
        }
    target["health"] = remaining_health
    hostiles[best_index] = target
    return {"hit": true, "defeated": false, "enemy_name": String(stats.get("name", "Criatura")), "health": int(remaining_health)}


func respawn() -> void:
    player_health = max_health
    hostiles.clear()
    _invulnerability_timer = 1.5
    _spawn_timer = 8.0


func to_save() -> Dictionary:
    var saved_hostiles: Array[Dictionary] = []
    for hostile in hostiles:
        var enemy_position: Vector2 = hostile.get("position", Vector2.ZERO)
        saved_hostiles.append({
            "id": int(hostile.get("id", 0)),
            "species": String(hostile.get("species", "forest_slime")),
            "position": [enemy_position.x, enemy_position.y],
            "health": float(hostile.get("health", 1.0)),
            "attack_cooldown": float(hostile.get("attack_cooldown", 0.0))
        })
    return {"player_health": player_health, "hostiles": saved_hostiles}


func load_save(data: Dictionary) -> void:
    player_health = clampf(float(data.get("player_health", max_health)), 0.0, max_health)
    hostiles.clear()
    _next_enemy_id = 1
    for value in data.get("hostiles", []):
        if not value is Dictionary:
            continue
        var coordinates: Array = value.get("position", [])
        if coordinates.size() < 2:
            continue
        var species: StringName = StringName(str(value.get("species", "forest_slime")))
        var created_id: int = add_enemy(species, Vector2(float(coordinates[0]), float(coordinates[1])))
        var last_index: int = hostiles.size() - 1
        hostiles[last_index]["id"] = int(value.get("id", created_id))
        hostiles[last_index]["health"] = clampf(float(value.get("health", hostiles[last_index]["max_health"])), 0.0, float(hostiles[last_index]["max_health"]))
        hostiles[last_index]["attack_cooldown"] = maxf(0.0, float(value.get("attack_cooldown", 0.0)))
        _next_enemy_id = maxi(_next_enemy_id, int(hostiles[last_index]["id"]) + 1)
