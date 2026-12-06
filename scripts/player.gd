extends CharacterBody2D
## Jogador da Cidade Humana.
## Movimento: WASD ou setas. Velocidade base 160 + 4 por ponto de agilidade
## (humano, agilidade 5, anda a 180; elfo, agilidade 7, andaria a 188).
## As ações de input são criadas aqui por código, para não depender de
## configuração manual de InputMap no project.godot.

const BASE_SPEED := 160.0
const AGILITY_BONUS := 4.0

var speed := 180.0

func _ready() -> void:
	_ensure_input()
	var agility := 5
	if not GameState.active_character.is_empty():
		agility = int(GameState.active_character.get("agilidade", 5))
	speed = BASE_SPEED + agility * AGILITY_BONUS
	_build_visual()

func _ensure_input() -> void:
	_add_key_action("move_left", [KEY_A, KEY_LEFT])
	_add_key_action("move_right", [KEY_D, KEY_RIGHT])
	_add_key_action("move_up", [KEY_W, KEY_UP])
	_add_key_action("move_down", [KEY_S, KEY_DOWN])
	_add_key_action("interact", [KEY_E])
	# J abre o diário (scripts/journal.gd); registado aqui para os
	# mapas poderem abrir o diário antes de ele existir.
	_add_key_action("journal", [KEY_J])
	# Tab alterna o alvo do E entre NPC e lugar quando os dois estão ao
	# alcance (correção do conflito de interação).
	_add_key_action("switch_target", [KEY_TAB])
	# I abre o inventário (scripts/inventory.gd); registado aqui para
	# os mapas poderem abrir o inventário antes de ele existir.
	_add_key_action("inventory", [KEY_I])
	# M abre o mapa-múndi (scripts/world_map.gd); registado aqui para
	# os mapas e a origem poderem abri-lo antes de ele existir.
	_add_key_action("world_map", [KEY_M])

func _add_key_action(action_name: String, keys: Array) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for key in keys:
		var already := false
		for event in InputMap.action_get_events(action_name):
			if event is InputEventKey and event.keycode == key:
				already = true
		if not already:
			var ev := InputEventKey.new()
			ev.keycode = key
			ev.physical_keycode = key
			InputMap.action_add_event(action_name, ev)

func _build_visual() -> void:
	# Sprite da arte (docs/visual_identity.md): humano ou elfo conforme
	# a raça do personagem ativo. Sem textura, volta aos retângulos
	# coloridos antigos (fallback, nunca cai por falta de arte).
	var race := ""
	if not GameState.active_character.is_empty():
		race = String(GameState.active_character.get("race", ""))
	var file_name := "player_elf.png" if race == "Elfo" else "player_human.png"
	var tex := Art.load_texture(file_name)
	if tex != null:
		add_child(Art.fit_sprite(tex, Vector2(44, 52)))
		return
	var body := ColorRect.new()
	body.color = Color("#d7b36a")
	body.size = Vector2(32, 44)
	body.position = Vector2(-16, -22)
	add_child(body)
	var head := ColorRect.new()
	head.color = Color("#e8c98a")
	head.size = Vector2(20, 14)
	head.position = Vector2(-10, -20)
	add_child(head)

func _physics_process(_delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * speed
	move_and_slide()
