extends Control
## Menu principal ilustrado do WILD FRONTIER 2D.
## Arte vetorial original desenhada por codigo para manter o projeto leve no Android.

const WORLD_SCENE := "res://scenes/main.tscn"
const SAVE_PATH := "user://wild_frontier_2d_save.json"

var breeze := 0.0
var settings_open := false
var settings_panel: PanelContainer
var continue_button: Button
var menu_column: VBoxContainer

const INK := Color("#26372d")
const CREAM := Color("#f4e8c9")
const GOLD := Color("#d9b875")

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _build_interface()
    _refresh_continue_button()
    queue_redraw()

func _process(delta: float) -> void:
    breeze += delta
    queue_redraw()

func _draw() -> void:
    _draw_landscape()
    _draw_explorer(Vector2(690.0, 355.0), breeze)

func _draw_landscape() -> void:
    draw_rect(Rect2(Vector2.ZERO, size), Color("#a9c6bd"))
    draw_rect(Rect2(0, 0, 960, 220), Color("#b8d0c8"))
    # Sol e luz difusa da manhã.
    draw_circle(Vector2(730, 115), 54, Color("#f2d7a0", 0.72))
    draw_circle(Vector2(730, 115), 39, Color("#f6dfae"))
    # Montanhas em camadas.
    _polygon([Vector2(0,250),Vector2(115,145),Vector2(205,220),Vector2(330,125),Vector2(470,238),Vector2(610,155),Vector2(760,250),Vector2(960,165),Vector2(960,390),Vector2(0,390)], Color("#789b8a"))
    _polygon([Vector2(0,290),Vector2(145,210),Vector2(260,285),Vector2(420,185),Vector2(570,295),Vector2(735,205),Vector2(960,300),Vector2(960,430),Vector2(0,430)], Color("#527d68"))
    # Vale, rio e prado.
    _polygon([Vector2(0,345),Vector2(175,300),Vector2(360,350),Vector2(560,300),Vector2(760,345),Vector2(960,295),Vector2(960,540),Vector2(0,540)], Color("#557b4e"))
    _polygon([Vector2(0,430),Vector2(175,395),Vector2(320,430),Vector2(500,382),Vector2(690,425),Vector2(960,370),Vector2(960,540),Vector2(0,540)], Color("#78935a"))
    _polygon([Vector2(565,540),Vector2(620,480),Vector2(700,448),Vector2(770,460),Vector2(850,520),Vector2(900,540)], Color("#679a9a"))
    # Silhuetas de árvores em planos distintos.
    for i in range(9):
        var x := float(i) * 124.0 - 22.0
        _draw_tree(Vector2(x, 355.0 + sin(i * 1.7) * 18.0), 0.72 + float(i % 3) * 0.12, Color("#345a43"))
    for i in range(7):
        var x := 30.0 + float(i) * 148.0
        _draw_tree(Vector2(x, 440.0 + sin(i * 2.1) * 13.0), 0.92, Color("#294d39"))
    # Flores e pedras no primeiro plano.
    for i in range(26):
        var x := fposmod(float(i) * 83.0 + 23.0, 950.0)
        var y := 475.0 + fposmod(float(i) * 37.0, 60.0)
        draw_circle(Vector2(x, y), 2.0, Color("#f2dfb1", 0.8))
    # Vinheta suave e painel translúcido de leitura.
    draw_rect(Rect2(0, 0, 960, 540), Color("#172b25", 0.13))
    draw_rect(Rect2(36, 30, 445, 478), Color("#182c25", 0.34))
    draw_rect(Rect2(36, 30, 445, 478), Color("#e3d1a8", 0.30), false, 2.0)

func _draw_tree(base: Vector2, scale_value: float, tree_color: Color) -> void:
    var sway := sin(breeze * 0.65 + base.x * 0.02) * 2.0
    draw_line(base + Vector2(0, 0), base + Vector2(sway, -58 * scale_value), Color("#604a35"), 8.0 * scale_value, true)
    draw_circle(base + Vector2(sway, -66 * scale_value), 29 * scale_value, tree_color)
    draw_circle(base + Vector2(-15 * scale_value + sway, -52 * scale_value), 21 * scale_value, tree_color.lightened(0.08))
    draw_circle(base + Vector2(16 * scale_value + sway, -48 * scale_value), 20 * scale_value, tree_color.darkened(0.08))
    draw_circle(base + Vector2(-7 * scale_value + sway, -77 * scale_value), 18 * scale_value, tree_color.lightened(0.14))

func _draw_explorer(p: Vector2, phase: float) -> void:
    # Personagem explorador original: mochila, casaco azul-petróleo e roupa de campo.
    var step := sin(phase * 2.4) * 2.0
    draw_ellipse_placeholder(p + Vector2(0, 20), Vector2(45, 13), Color("#1d3328", 0.28))
    # Pernas e botas.
    draw_line(p + Vector2(-7, -4), p + Vector2(-12 + step, 24), Color("#554536"), 10.0, true)
    draw_line(p + Vector2(8, -4), p + Vector2(12 - step, 24), Color("#554536"), 10.0, true)
    draw_line(p + Vector2(-12 + step, 24), p + Vector2(-20 + step, 27), Color("#342f29"), 9.0, true)
    draw_line(p + Vector2(12 - step, 24), p + Vector2(20 - step, 27), Color("#342f29"), 9.0, true)
    # Mochila.
    draw_colored_polygon(PackedVector2Array([p+Vector2(10,-47),p+Vector2(30,-39),p+Vector2(32,-10),p+Vector2(17,-5),p+Vector2(9,-23)]), Color("#8c6540"))
    draw_line(p + Vector2(20,-34), p + Vector2(27,-20), Color("#c39a62"), 3.0, true)
    # Casaco e gola.
    draw_colored_polygon(PackedVector2Array([p+Vector2(-15,-48),p+Vector2(-7,-58),p+Vector2(8,-57),p+Vector2(17,-45),p+Vector2(14,-6),p+Vector2(-14,-6),p+Vector2(-19,-29)]), Color("#315d66"))
    draw_colored_polygon(PackedVector2Array([p+Vector2(-4,-53),p+Vector2(2,-52),p+Vector2(7,-8),p+Vector2(-2,-8)]), Color("#d3b27a"))
    # Braços, luvas e rosto.
    draw_line(p + Vector2(-14,-42), p + Vector2(-25,-17), Color("#bd8b65"), 8.0, true)
    draw_line(p + Vector2(14,-42), p + Vector2(24,-20), Color("#bd8b65"), 8.0, true)
    draw_circle(p + Vector2(-25,-16), 5.0, Color("#513e32"))
    draw_circle(p + Vector2(24,-19), 5.0, Color("#513e32"))
    draw_circle(p + Vector2(0,-68), 16.0, Color("#c58f6a"))
    draw_arc(p + Vector2(0,-70), 16.0, PI, TAU, 24, Color("#3d3029"), 5.0, true)
    draw_colored_polygon(PackedVector2Array([p+Vector2(-17,-70),p+Vector2(-13,-88),p+Vector2(3,-91),p+Vector2(16,-80),p+Vector2(12,-72),p+Vector2(-2,-78)]), Color("#49362c"))
    draw_circle(p + Vector2(-5,-67), 1.7, Color("#2b2925"))
    draw_circle(p + Vector2(5,-67), 1.7, Color("#2b2925"))
    # Lenço e fivela.
    draw_colored_polygon(PackedVector2Array([p+Vector2(-9,-54),p+Vector2(8,-55),p+Vector2(5,-46),p+Vector2(-6,-45)]), Color("#d0a35e"))
    draw_rect(Rect2(p.x-4,p.y-24,8,5), Color("#d8bd82"))

func draw_ellipse_placeholder(center: Vector2, radii: Vector2, color: Color) -> void:
    draw_circle(center, radii.x * 0.5, color)
    draw_circle(center + Vector2(8, 0), radii.x * 0.5, color)

func _polygon(points: Array, color: Color) -> void:
    draw_colored_polygon(PackedVector2Array(points), color)

func _build_interface() -> void:
    var title := Label.new()
    title.text = "WILD FRONTIER"
    title.position = Vector2(72, 65)
    title.add_theme_font_size_override("font_size", 46)
    title.add_theme_color_override("font_color", CREAM)
    title.add_theme_color_override("font_shadow_color", Color("#18251e"))
    title.add_theme_constant_override("shadow_offset_x", 3)
    title.add_theme_constant_override("shadow_offset_y", 4)
    add_child(title)

    var subtitle := Label.new()
    subtitle.text = "SOBREVIVA. EXPLORE. CONSTRUA SEU LAR."
    subtitle.position = Vector2(76, 119)
    subtitle.add_theme_font_size_override("font_size", 14)
    subtitle.add_theme_color_override("font_color", Color("#e5d7b5"))
    add_child(subtitle)

    menu_column = VBoxContainer.new()
    menu_column.position = Vector2(82, 205)
    menu_column.size = Vector2(300, 240)
    menu_column.add_theme_constant_override("separation", 12)
    add_child(menu_column)

    var play_button := _make_button("JOGAR", true)
    play_button.pressed.connect(_start_game)
    menu_column.add_child(play_button)

    continue_button = _make_button("CONTINUAR", false)
    continue_button.pressed.connect(_continue_game)
    menu_column.add_child(continue_button)

    var new_button := _make_button("NOVO JOGO", false)
    new_button.pressed.connect(_new_game)
    menu_column.add_child(new_button)

    var settings_button := _make_button("CONFIGURAÇÕES", false)
    settings_button.pressed.connect(_toggle_settings)
    menu_column.add_child(settings_button)

    var footer := Label.new()
    footer.text = "UMA JORNADA COMEÇA COM UM PASSO"
    footer.position = Vector2(76, 477)
    footer.add_theme_font_size_override("font_size", 11)
    footer.add_theme_color_override("font_color", Color("#e1d4b7"))
    add_child(footer)

    settings_panel = PanelContainer.new()
    settings_panel.position = Vector2(500, 165)
    settings_panel.size = Vector2(365, 220)
    settings_panel.visible = false
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color("#1e352d", 0.96)
    panel_style.border_color = Color("#d8c69b")
    panel_style.set_border_width_all(2)
    panel_style.set_corner_radius_all(10)
    settings_panel.add_theme_stylebox_override("panel", panel_style)
    add_child(settings_panel)

    var settings_content := VBoxContainer.new()
    settings_content.add_theme_constant_override("separation", 14)
    settings_panel.add_child(settings_content)
    var settings_title := Label.new()
    settings_title.text = "CONFIGURAÇÕES"
    settings_title.add_theme_font_size_override("font_size", 22)
    settings_title.add_theme_color_override("font_color", CREAM)
    settings_content.add_child(settings_title)
    var info := Label.new()
    info.text = "O jogo está preparado para tela horizontal.\nControles: joystick, PEGAR, ATACAR e USAR.\nMais opções de áudio e vídeo chegarão em breve."
    info.add_theme_font_size_override("font_size", 14)
    info.add_theme_color_override("font_color", CREAM)
    info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    settings_content.add_child(info)
    var close_button := _make_button("VOLTAR", false)
    close_button.pressed.connect(_toggle_settings)
    settings_content.add_child(close_button)

func _make_button(caption: String, primary: bool) -> Button:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(285, 48)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.add_theme_font_size_override("font_size", 17 if primary else 15)
    button.add_theme_color_override("font_color", Color("#26372d"))
    button.add_theme_color_override("font_hover_color", Color("#182b23"))
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color("#d9bd82") if primary else Color("#e8ddc2", 0.94)
    normal.border_color = Color("#fff0cb") if primary else Color("#b9a77e")
    normal.set_border_width_all(2)
    normal.set_corner_radius_all(7)
    normal.content_margin_left = 18
    normal.content_margin_right = 18
    normal.content_margin_top = 9
    normal.content_margin_bottom = 9
    var hover := normal.duplicate() as StyleBoxFlat
    hover.bg_color = Color("#f0d69f") if primary else Color("#fff0d5")
    button.add_theme_stylebox_override("normal", normal)
    button.add_theme_stylebox_override("hover", hover)
    button.add_theme_stylebox_override("pressed", hover)
    button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    return button

func _refresh_continue_button() -> void:
    if continue_button != null:
        continue_button.disabled = not FileAccess.file_exists(SAVE_PATH)
        continue_button.modulate = Color(1,1,1,1) if not continue_button.disabled else Color(0.65,0.65,0.65,0.65)

func _start_game() -> void:
    get_tree().change_scene_to_file(WORLD_SCENE)

func _continue_game() -> void:
    if FileAccess.file_exists(SAVE_PATH):
        _start_game()
    else:
        _refresh_continue_button()

func _new_game() -> void:
    if FileAccess.file_exists(SAVE_PATH):
        DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
    _start_game()

func _toggle_settings() -> void:
    settings_open = not settings_open
    settings_panel.visible = settings_open
