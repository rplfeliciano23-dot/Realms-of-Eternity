class_name WorldClock
extends RefCounted
## Relógio e clima do mundo (Marco 3 — dia/noite, clima e eventos locais).
## Lógica pura, sem nós: os mapas usam-na através do GameState
## (que guarda dia, minutos e clima) e do WorldAmbient (visuais).
##
## Ritmo do relógio: 1 segundo real = 1 minuto de jogo, ou seja, um
## dia inteiro dura 24 minutos reais. O relógio só avança enquanto um
## mapa está aberto e a correr (pausa com o diário ou o diálogo aberto).
## Não há passagem de tempo entre sessões: a secção 13 do documento de
## visão deixa a simulação fora da partida por confirmar, por isso o
## relógio fica parado quando o jogo fecha e retoma onde estava.
##
## Noite: das 21:00 às 05:00. O tom da noite é azul-escuro; o amanhecer
## é quente, o meio-dia é limpo e o entardecer é roxo.
##
## Clima: limpo, nublado, chuva ou neblina. A cada 2 a 4 horas de jogo
## o clima pode mudar (ver WEATHER_TRANSITIONS); a chuva e a neblina
## têm efeitos visuais próprios, as nuvens escurecem a luz.

const MINUTES_PER_SECOND := 1.0
const MINUTES_PER_DAY := 1440.0
const NIGHT_START_HOUR := 21.0
const NIGHT_END_HOUR := 5.0

const WEATHER_CLEAR := "limpo"
const WEATHER_CLOUDY := "nublado"
const WEATHER_RAIN := "chuva"
const WEATHER_FOG := "neblina"
const WEATHERS: Array[String] = [WEATHER_CLEAR, WEATHER_CLOUDY, WEATHER_RAIN, WEATHER_FOG]

const WEATHER_LABELS := {
	WEATHER_CLEAR: "Limpo",
	WEATHER_CLOUDY: "Nublado",
	WEATHER_RAIN: "Chuva",
	WEATHER_FOG: "Neblina",
}

# Probabilidade de transição a cada sorteio de clima (a cada 2 a 4
# horas de jogo). O clima tende a persistir, mas pode virar.
const WEATHER_TRANSITIONS := {
	WEATHER_CLEAR: {WEATHER_CLEAR: 0.55, WEATHER_CLOUDY: 0.25, WEATHER_RAIN: 0.10, WEATHER_FOG: 0.10},
	WEATHER_CLOUDY: {WEATHER_CLOUDY: 0.40, WEATHER_CLEAR: 0.30, WEATHER_RAIN: 0.20, WEATHER_FOG: 0.10},
	WEATHER_RAIN: {WEATHER_RAIN: 0.45, WEATHER_CLOUDY: 0.30, WEATHER_CLEAR: 0.15, WEATHER_FOG: 0.10},
	WEATHER_FOG: {WEATHER_FOG: 0.30, WEATHER_CLEAR: 0.40, WEATHER_CLOUDY: 0.20, WEATHER_RAIN: 0.10},
}

# Tom do céu por hora do dia [hora, cor]. O alpha é a escuridão:
# 0 ao meio-dia, 0.55 de noite. Interpolado entre os marcos.
const TINT_KEYS: Array = [
	[0.0, Color(0.05, 0.07, 0.18, 0.55)],
	[5.0, Color(0.08, 0.08, 0.20, 0.45)],
	[6.5, Color(0.45, 0.25, 0.18, 0.30)],
	[8.0, Color(0.12, 0.10, 0.06, 0.08)],
	[12.0, Color(0.0, 0.0, 0.0, 0.0)],
	[17.0, Color(0.05, 0.05, 0.10, 0.10)],
	[19.0, Color(0.35, 0.15, 0.35, 0.35)],
	[21.0, Color(0.05, 0.07, 0.18, 0.55)],
	[24.0, Color(0.05, 0.07, 0.18, 0.55)],
]

static func is_night(hour: float) -> bool:
	return hour >= NIGHT_START_HOUR or hour < NIGHT_END_HOUR

static func format_clock(day: int, minutes: float) -> String:
	var total := int(minutes) % int(MINUTES_PER_DAY)
	return "Dia %d — %02d:%02d" % [day, total / 60, total % 60]

static func format_hour(minutes: float) -> String:
	var total := int(minutes) % int(MINUTES_PER_DAY)
	return "%02d:%02d" % [total / 60, total % 60]

static func weather_label(weather: String) -> String:
	return String(WEATHER_LABELS.get(weather, "Limpo"))

static func roll_weather(current: String) -> String:
	var table: Dictionary = WEATHER_TRANSITIONS.get(current, WEATHER_TRANSITIONS[WEATHER_CLEAR])
	var roll := randf()
	var acc := 0.0
	for next in WEATHERS:
		acc += float(table.get(next, 0.0))
		if roll <= acc:
			return next
	return WEATHER_CLEAR

static func tint_for(hour: float, weather: String) -> Color:
	var h := fposmod(hour, 24.0)
	var tint := Color(0.05, 0.07, 0.18, 0.55)
	for i in range(TINT_KEYS.size() - 1):
		var h0: float = TINT_KEYS[i][0]
		var h1: float = TINT_KEYS[i + 1][0]
		if h >= h0 and h <= h1:
			var c0: Color = TINT_KEYS[i][1]
			var c1: Color = TINT_KEYS[i + 1][1]
			var t := 0.0 if h1 <= h0 else (h - h0) / (h1 - h0)
			tint = c0.lerp(c1, t)
			break
	# O clima ajusta a luz: nuvens escurecem, chuva escurece mais,
	# neblina quase não muda o tom (o véu branco faz esse trabalho).
	match weather:
		WEATHER_CLOUDY:
			tint = tint.lerp(Color(0.25, 0.25, 0.28, 0.30), 0.4)
			tint.a = minf(0.80, tint.a + 0.12)
		WEATHER_RAIN:
			tint = tint.lerp(Color(0.05, 0.07, 0.15, 0.55), 0.4)
			tint.a = minf(0.80, tint.a + 0.18)
		WEATHER_FOG:
			tint.a = minf(0.80, tint.a + 0.05)
	return tint
