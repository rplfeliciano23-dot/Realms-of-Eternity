@tool
extends Node2D
## Prop 2.5D independente para a etapa visual do WILD FRONTIER.
## Desenhado por camadas para criar volume sem usar recursos 3D.
## O script nao substitui nem modifica o controlador, joystick ou coleta.

enum PropType { TREE, ROCK, BUSH }

@export var prop_type: PropType = PropType.TREE:
    set(value):
        prop_type = value
        queue_redraw()

@export_range(0.35, 2.5, 0.05) var visual_scale: float = 1.0:
    set(value):
        visual_scale = value
        queue_redraw()

@export_range(0, 9999, 1) var variation: int = 1:
    set(value):
        variation = value
        queue_redraw()

const SHADOW := Color("#263322")
const TRUNK_DARK := Color("#493326")
const TRUNK_MID := Color("#795039")
const TRUNK_LIGHT := Color("#a8784d")
const LEAF_DARK := Color("#244b32")
const LEAF_MID := Color("#386b3e")
const LEAF_LIGHT := Color("#56864b")
const LEAF_HIGHLIGHT := Color("#86a85b")
const ROCK_DARK := Color("#505953")
const ROCK_MID := Color("#818b82")
const ROCK_LIGHT := Color("#b3b8a8")

func _ready() -> void:
    _refresh_depth()

func _notification(what: int) -> void:
    if what == NOTIFICATION_TRANSFORM_CHANGED:
        _refresh_depth()

func _refresh_depth() -> void:
    # O eixo Y determina a ordem visual, simulando profundidade top-down.
    z_index = clampi(roundi(position.y), -4096, 4096)

func _draw() -> void:
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * visual_scale)
    match prop_type:
        PropType.TREE:
            _draw_tree()
        PropType.ROCK:
            _draw_rock()
        PropType.BUSH:
            _draw_bush()

func _draw_tree() -> void:
    _shadow(Vector2(0, 13), Vector2(39, 14))
    # Tronco com faces iluminada e sombreada.
    _polygon([
        Vector2(-8, -3), Vector2(-7, -39), Vector2(7, -39),
        Vector2(9, -2), Vector2(3, 5), Vector2(-5, 4)
    ], TRUNK_DARK)
    _polygon([
        Vector2(-5, -5), Vector2(-4, -37), Vector2(2, -38),
        Vector2(3, -4), Vector2(0, 1)
    ], TRUNK_MID)
    _line(Vector2(-2, -31), Vector2(-2, -8), TRUNK_LIGHT, 2.0)

    # Copas sobrepostas, com silhueta irregular e volumes de tinta.
    _leaf_cluster(Vector2(-15, -43), 22, LEAF_DARK, -1)
    _leaf_cluster(Vector2(14, -47), 23, LEAF_DARK, 2)
    _leaf_cluster(Vector2(0, -59), 27, LEAF_MID, 0)
    _leaf_cluster(Vector2(-13, -61), 17, LEAF_LIGHT, 1)
    _leaf_cluster(Vector2(15, -65), 16, LEAF_LIGHT, -2)
    _leaf_cluster(Vector2(1, -75), 14, LEAF_HIGHLIGHT, 0)
    _line(Vector2(-20, -52), Vector2(-12, -57), Color("#9ab56a"), 2.0)
    _line(Vector2(8, -70), Vector2(17, -73), Color("#a6bd72"), 2.0)

func _draw_rock() -> void:
    _shadow(Vector2(0, 7), Vector2(31, 11))
    _polygon([
        Vector2(-27, 4), Vector2(-24, -9), Vector2(-12, -21),
        Vector2(7, -24), Vector2(24, -11), Vector2(28, 2),
        Vector2(15, 12), Vector2(-14, 13)
    ], ROCK_DARK)
    _polygon([
        Vector2(-23, 1), Vector2(-19, -9), Vector2(-9, -18),
        Vector2(7, -20), Vector2(17, -10), Vector2(7, -2),
        Vector2(-9, 4)
    ], ROCK_MID)
    _polygon([
        Vector2(-9, -17), Vector2(7, -20), Vector2(17, -10),
        Vector2(7, -2), Vector2(-1, -6)
    ], ROCK_LIGHT)
    _line(Vector2(-16, -7), Vector2(-8, -14), Color("#d0cdb9"), 2.0)
    _line(Vector2(8, 2), Vector2(17, -3), Color("#626c65"), 2.0)

func _draw_bush() -> void:
    _shadow(Vector2(0, 8), Vector2(28, 10))
    _leaf_cluster(Vector2(-12, -3), 15, LEAF_DARK, -2)
    _leaf_cluster(Vector2(10, -4), 17, LEAF_MID, 2)
    _leaf_cluster(Vector2(0, -12), 17, LEAF_LIGHT, 0)
    _leaf_cluster(Vector2(-4, -17), 9, LEAF_HIGHLIGHT, 1)

func _leaf_cluster(center: Vector2, radius: float, color: Color, seed_offset: int) -> void:
    var points := PackedVector2Array()
    var local_rng := RandomNumberGenerator.new()
    local_rng.seed = variation * 101 + seed_offset * 17 + roundi(center.x * 3.0 + center.y)
    for i in range(12):
        var angle := TAU * float(i) / 12.0
        var factor := local_rng.randf_range(0.82, 1.12)
        points.append(center + Vector2(cos(angle), sin(angle)) * radius * factor)
    draw_colored_polygon(points, color)
    # Pequenos traços claros simulam pinceladas, sem texturas pesadas.
    for i in range(3):
        var offset := Vector2(
            local_rng.randf_range(-radius * 0.48, radius * 0.30),
            local_rng.randf_range(-radius * 0.48, radius * 0.15)
        )
        draw_line(center + offset, center + offset + Vector2(3.0, -2.0), LEAF_HIGHLIGHT, 1.4)

func _shadow(center: Vector2, radii: Vector2) -> void:
    var points := PackedVector2Array()
    for i in range(28):
        var angle := TAU * float(i) / 28.0
        points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
    draw_colored_polygon(points, Color(SHADOW, 0.24))

func _polygon(points: Array, color: Color) -> void:
    var packed := PackedVector2Array()
    for point in points:
        packed.append(point)
    draw_colored_polygon(packed, color)

func _line(from: Vector2, to: Vector2, color: Color, width: float) -> void:
    draw_line(from, to, color, width, true)
