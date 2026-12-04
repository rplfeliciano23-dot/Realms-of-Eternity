extends RefCounted
class_name WorldChunkGenerator

const CHUNK_SIZE := 640.0
const BIOMES := ["forest", "plains", "desert", "snow", "swamp"]

func generate_chunk(chunk_x: int, chunk_y: int, world_seed: int) -> Dictionary:
    var rng := RandomNumberGenerator.new()
    var seed_value := int(hash(Vector2i(chunk_x, chunk_y)) ^ world_seed)
    rng.seed = seed_value
    var biome := _biome_at(chunk_x, chunk_y, world_seed)
    var origin := Vector2(chunk_x * CHUNK_SIZE, chunk_y * CHUNK_SIZE)
    var trees: Array[Vector2] = []
    var rocks: Array[Vector2] = []
    var bushes: Array[Vector2] = []
    var ponds: Array[Vector2] = []
    var loose_sticks: Array[Vector2] = []
    var loose_stones: Array[Vector2] = []

    var tree_count := 15
    var rock_count := 7
    var bush_count := 13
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

    for i in range(tree_count):
        trees.append(_random_point(rng, origin, 42.0))
    for i in range(rock_count):
        rocks.append(_random_point(rng, origin, 42.0))
    for i in range(bush_count):
        bushes.append(_random_point(rng, origin, 42.0))
    if rng.randf() < 0.28:
        ponds.append(_random_point(rng, origin, 115.0))
    for i in range(7):
        loose_sticks.append(_random_point(rng, origin, 24.0))
    for i in range(8):
        loose_stones.append(_random_point(rng, origin, 24.0))

    # Detalhes do solo são gerados uma única vez, não em cada redesenho.
    var ground_details: Array[Vector2] = []
    for i in range(42):
        ground_details.append(_random_point(rng, origin, 8.0))

    return {
        "coord": Vector2i(chunk_x, chunk_y),
        "biome": biome,
        "origin": origin,
        "trees": trees,
        "rocks": rocks,
        "bushes": bushes,
        "ponds": ponds,
        "loose_sticks": loose_sticks,
        "loose_stones": loose_stones,
        "ground_details": ground_details
    }


func _random_point(rng: RandomNumberGenerator, origin: Vector2, margin: float) -> Vector2:
    return origin + Vector2(
        rng.randf_range(margin, CHUNK_SIZE - margin),
        rng.randf_range(margin, CHUNK_SIZE - margin)
    )


func _biome_at(chunk_x: int, chunk_y: int, world_seed: int) -> String:
    # Campo de ruido deterministico de baixa frequencia: biomas formam regioes,
    # em vez de alternarem aleatoriamente a cada bloco.
    var x := float(chunk_x)
    var y := float(chunk_y)
    var climate := sin((x + float(world_seed % 97)) * 0.19) + cos((y - float(world_seed % 53)) * 0.17)
    var moisture := sin((x + y) * 0.11) + cos((x - y) * 0.13)
    if climate < -1.05:
        return "snow"
    if climate > 1.05 and moisture < -0.15:
        return "desert"
    if moisture > 1.05:
        return "swamp"
    if moisture < -0.8:
        return "plains"
    return "forest"
