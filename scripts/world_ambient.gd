class_name WorldAmbient
extends Node2D
## Visuais de dia/noite e clima, partilhados pelos dois mapas (Marco 3).
## Uma camada de céu segue a câmara e cobre a viewport: tom de
## dia/noite (ver WorldClock.tint_for), estrelas e lua à noite, véu de
## neblina, riscas de chuva a cair e janelas acesas nas casas. Tudo é
## desenhado por código e fica por baixo do HUD (o HUD é um CanvasLayer
## por cima do canvas do mundo), por isso o tom nunca esconde o texto,
## o diálogo, o prompt ou o diário.
##
## tick(delta) é chamado pelo mapa uma vez por fotograma, só quando o
## jogo está a correr (pausa com o diário ou o diálogo aberto): avança
## o relógio do GameState, atualiza os visuais e o relógio do HUD, e
## põe os NPCs em modo noturno. Antes de avançar, guarda a hora e o
## clima anteriores em prev_hour / prev_weather, para o mapa detetar
## travessias (ex.: cruzar as 08:00, começar a chover) e disparar os
## eventos locais uma só vez.

const VIEW := Vector2(1280, 720)
const STAR_COUNT := 40
const RAIN_COUNT := 48
const BANNER_SECONDS := 6.0

var camera: Camera2D = null
var clock_label: Label = null
var npcs: Array[NPC] = []
var show_moon := false
var prev_hour := -1.0
var prev_weather := ""

var _sky: Node2D = null
var _tint: ColorRect = null
var _stars: Array[ColorRect] = []
var _moon: ColorRect = null
var _moon_glow: ColorRect = null
var _fog: ColorRect = null
var _rain: Node2D = null
var _drops: Array[ColorRect] = []
var _drop_speeds: Array[float] = []
var _windows: Array[ColorRect] = []
var _banner_bg: ColorRect = null
var _banner_label: Label = null
var _banner_timer := 0.0

func setup(p_camera: Camera2D, hud: CanvasLayer, p_clock_label: Label, window_positions: Array[Vector2], p_show_moon: bool, p_npcs: Array[NPC]) -> void:
	camera = p_camera
	clock_label = p_clock_label
	show_moon = p_show_moon
	npcs = p_npcs
	prev_hour = GameState.hour()
	prev_weather = GameState.world_weather
	_sky = Node2D.new()
	_sky.name = "Sky"
	add_child(_sky)
	_tint = ColorRect.new()
	_tint.name = "NightTint"
	_tint.size = VIEW
	_sky.add_child(_tint)
	# Estrelas: filhas do tom, por isso ficam por cima da escuridão.
	for i in STAR_COUNT:
		var star := ColorRect.new()
		star.color = Color(0.95, 0.95, 1.0, 0.9)
		star.size = Vector2(3, 3)
		star.position = Vector2(randf() * VIEW.x, randf() * VIEW.y * 0.6)
		_tint.add_child(star)
		_stars.append(star)
	# Lua com halo (só no Refúgio, para a Clareira da Lua).
	_moon_glow = ColorRect.new()
	_moon_glow.color = Color(0.9, 0.85, 0.6, 0.20)
	_moon_glow.size = Vector2(72, 72)
	_moon_glow.position = Vector2(1108, 48)
	_tint.add_child(_moon_glow)
	_moon = ColorRect.new()
	_moon.color = Color(0.95, 0.92, 0.75)
	_moon.size = Vector2(44, 44)
	_moon.position = Vector2(1122, 62)
	_tint.add_child(_moon)
	# Chuva: riscas a cair, por cima do tom.
	_rain = Node2D.new()
	_rain.name = "Rain"
	_sky.add_child(_rain)
	for i in RAIN_COUNT:
		var drop := ColorRect.new()
		drop.color = Color(0.7, 0.8, 1.0, 0.55)
		drop.size = Vector2(2, 16)
		drop.rotation = 0.15
		drop.position = Vector2(randf() * VIEW.x, randf() * VIEW.y)
		_rain.add_child(drop)
		_drops.append(drop)
		_drop_speeds.append(randf_range(420.0, 620.0))
	# Neblina: véu translúcido por cima de tudo no céu.
	_fog = ColorRect.new()
	_fog.name = "Fog"
	_fog.color = Color(0.75, 0.8, 0.85, 0.32)
	_fog.size = VIEW
	_sky.add_child(_fog)
	# Janelas acesas: posições no mundo, visíveis só à noite.
	for pos in window_positions:
		var win := ColorRect.new()
		win.color = Color(1.0, 0.8, 0.45)
		win.size = Vector2(14, 18)
		win.position = pos
		add_child(win)
		_windows.append(win)
	# Banner de acontecimento (no HUD, por cima do tom).
	_banner_bg = ColorRect.new()
	_banner_bg.color = Color(0, 0, 0, 0.65)
	_banner_bg.position = Vector2(230, 60)
	_banner_bg.size = Vector2(820, 36)
	_banner_bg.visible = false
	hud.add_child(_banner_bg)
	_banner_label = Label.new()
	_banner_label.position = Vector2(250, 66)
	_banner_label.add_theme_font_size_override("font_size", 18)
	_banner_label.add_theme_color_override("font_color", Color("#d7b36a"))
	_banner_label.visible = false
	hud.add_child(_banner_label)
	tick(0.0)

func show_banner(text: String) -> void:
	_banner_label.text = text
	_banner_bg.visible = true
	_banner_label.visible = true
	_banner_timer = BANNER_SECONDS

func tick(delta: float) -> void:
	prev_hour = GameState.hour()
	prev_weather = GameState.world_weather
	GameState.advance_clock(delta)
	var hour := GameState.hour()
	var weather := GameState.world_weather
	var night := GameState.is_night()
	# A camada de céu segue o centro da câmara e cobre a viewport.
	if camera != null:
		_sky.position = camera.get_screen_center_position() - VIEW / 2.0
	_tint.color = WorldClock.tint_for(hour, weather)
	for star in _stars:
		star.visible = night
	_moon.visible = night and show_moon
	_moon_glow.visible = night and show_moon
	for win in _windows:
		win.visible = night
	_fog.visible = weather == WorldClock.WEATHER_FOG
	_rain.visible = weather == WorldClock.WEATHER_RAIN
	if _rain.visible and delta > 0.0:
		for i in _drops.size():
			var drop := _drops[i]
			drop.position.y += _drop_speeds[i] * delta
			if drop.position.y > VIEW.y:
				drop.position.y = -20.0
				drop.position.x = randf() * VIEW.x
	if clock_label != null:
		clock_label.text = "%s  •  %s" % [GameState.clock_label(), GameState.weather_label()]
	for npc in npcs:
		npc.night_mode = night
	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			_banner_bg.visible = false
			_banner_label.visible = false
