extends RefCounted
class_name WorldChunkGenerator

const CHUNK_SIZE := 640.0
const BIOMES := ["forest", "plains", "desert", "snow", "swamp", "jungle", "mountain", "beach", "ocean", "coast"]

func generate_chunk(chunk_x: int, chunk_y: int, world_seed: int) -> Dictionary:
    var rng := RandomNumberGenerator.new()
    rng.seed = int(hash(Vector2i(chunk_x, chunk_y)) ^ world_seed)
    var biome := _biome_at(chunk_x, chunk_y, world_seed)
    var origin := Vector2(chunk_x * CHUNK_SIZE, chunk_y * CHUNK_SIZE)
    var trees: Array[Vector2] = []
    var rocks: Array[Vector2] = []
    var bushes: Array[Vector2] = []
    var ponds: Array[Vector2] = []
    var loose_sticks: Array[Vector2] = []
    var loose_stones: Array[Vector2] = []
    var ground_details: Array[Vector2] = []
    var tree_count := 15
    var rock_count := 7
    var bush_count := 13
    var detail_count := 42

    match biome:
        "plains":
            tree_count = 5
            rock_count = 9
            bush_count = 5
        "desert":
            tree_count = 1
            rock_count = 13
            bush_count = 2
        "snow":
            tree_count = 12
            rock_count = 9
            bush_count = 4
        "swamp":
            tree_count = 18
            rock_count = 4
            bush_count = 17
        "jungle":
            tree_count = 22
            rock_count = 8
            bush_count = 20
        "mountain":
            tree_count = 3
            rock_count = 19
            bush_count = 3
        "beach", "coast":
            tree_count = 3
            rock_count = 5
            bush_count = 5
        "ocean":
            tree_count = 0
            rock_count = 0
            bush_count = 0
            detail_count = 0

    for i in range(tree_count):
        trees.append(_random_point(rng, origin, 42.0))
    for i in range(rock_count):
        rocks.append(_random_point(rng, origin, 42.0))
    for i in range(bush_count):
        bushes.append(_random_point(rng, origin, 42.0))

    if biome != "ocean" and biome != "beach" and rng.randf() < 0.28:
        ponds.append(_random_point(rng, origin, 115.0))

    var sticks_count := 7 if biome != "ocean" else 0
    var stones_count := 8 if biome != "ocean" else 0
    if biome == "desert":
        sticks_count = 1
        stones_count = 10
    elif biome == "mountain":
        sticks_count = 3
        stones_count = 14
    elif biome == "jungle":
        sticks_count = 12
    for i in range(sticks_count):
        loose_sticks.append(_random_point(rng, origin, 24.0))
    for i in range(stones_count):
        loose_stones.append(_random_point(rng, origin, 24.0))
    for i in range(detail_count):
        ground_details.append(_random_point(rng, origin, 8.0))

    # Veios minerais determinísticos, definidos pela região e pelo bioma.
    var ore_veins: Array[Dictionary] = []
    var ore_pool: Array[StringName] = []
    var ore_count: int = 0
    match biome:
        "mountain":
            ore_pool = [&"copper_ore", &"iron_ore", &"silver_ore", &"gold_ore"]
            ore_count = 10
        "snow":
            ore_pool = [&"iron_ore", &"silver_ore"]
            ore_count = 6
        "desert":
            ore_pool = [&"copper_ore"]
            ore_count = 5
        "jungle":
            ore_pool = [&"copper_ore"]
            ore_count = 3
        "forest", "plains":
            ore_pool = [&"copper_ore"]
            ore_count = 2
    for i in range(ore_count):
        var ore_id: StringName = ore_pool[rng.randi_range(0, ore_pool.size() - 1)]
        ore_veins.append({
            "position": _random_point(rng, origin, 48.0),
            "ore": String(ore_id),
            "amount": rng.randi_range(2, 4)
        })

    return {
        "coord": Vector2i(chunk_x, chunk_y),
        "biome": biome,
        "origin": origin,
        "trees": trees,
        "rocks": rocks,
        "ores": ore_veins,
        "bushes": bushes,
        "ponds": ponds,
        "loose_sticks": loose_sticks,
        "loose_stones": loose_stones,
        "ground_details": ground_details,
        "waterways": _generate_waterways(origin, world_seed, biome)
    }

func _generate_waterways(origin: Vector2, world_seed: int, biome: String) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    if biome == "ocean":
        return result

    var river_points: Array[Vector2] = []
    var mid_x := origin.x + CHUNK_SIZE * 0.5
    var mid_river_y := _river_y(mid_x, world_seed)
    if mid_river_y >= origin.y - 110.0 and mid_river_y <= origin.y + CHUNK_SIZE + 110.0:
        for i in range(17):
            var x := origin.x + CHUNK_SIZE * float(i) / 16.0
            river_points.append(Vector2(x, _river_y(x, world_seed)))
        result.append({"kind": "river", "width": 36.0, "points": river_points})

    var stream_points: Array[Vector2] = []
    var mid_y := origin.y + CHUNK_SIZE * 0.5
    var mid_stream_x := _stream_x(mid_y, world_seed)
    if absf(mid_stream_x - (origin.x + CHUNK_SIZE * 0.5)) < CHUNK_SIZE * 0.5 + 75.0:
        for i in range(17):
            var y := origin.y + CHUNK_SIZE * float(i) / 16.0
            stream_points.append(Vector2(_stream_x(y, world_seed), y))
        result.append({"kind": "stream", "width": 17.0, "points": stream_points})
    return result

func _river_y(global_x: float, world_seed: int) -> float:
    var seed_offset := float(world_seed % 10000) * 0.13
    return 430.0 + sin((global_x + seed_offset) * 0.00115) * 220.0 + sin((global_x - seed_offset) * 0.0031) * 58.0

func _stream_x(global_y: float, world_seed: int) -> float:
    var seed_offset := float(world_seed % 7000) * 0.17
    return 700.0 + sin((global_y + seed_offset) * 0.00135) * 170.0 + cos((global_y - seed_offset) * 0.0027) * 45.0

func _random_point(rng: RandomNumberGenerator, origin: Vector2, margin: float) -> Vector2:
    return origin + Vector2(
        rng.randf_range(margin, CHUNK_SIZE - margin),
        rng.randf_range(margin, CHUNK_SIZE - margin)
    )

func _biome_at(chunk_x: int, chunk_y: int, world_seed: int) -> String:
    var x := float(chunk_x)
    var y := float(chunk_y)
    var shore := sin((x + float(world_seed % 83)) * 0.105) + cos((y - float(world_seed % 61)) * 0.095)
    if shore > 1.48:
        return "ocean"
    if shore > 1.16:
        return "beach"

    var climate := sin((x + float(world_seed % 97)) * 0.19) + cos((y - float(world_seed % 53)) * 0.17)
    var moisture := sin((x + y) * 0.11) + cos((x - y) * 0.13)
    var elevation := sin((x - y) * 0.14) + cos((x + y) * 0.10)
    if elevation > 1.38:
        return "mountain"
    if climate < -1.05:
        return "snow"
    if climate > 1.05 and moisture < -0.15:
        return "desert"
    if moisture > 1.05:
        return "swamp"
    if moisture > 0.72 and climate > 0.1:
        return "jungle"
    if moisture < -0.8:
        return "plains"
    if shore > 0.82:
        return "coast"
    return "forest"
