class_name Art
extends RefCounted
## Arte do jogo (identidade visual — ver docs/visual_identity.md).
## Carrega texturas de assets/art/ com fallback: se uma textura faltar
## ou falhar, devolve null e quem chamou usa o retângulo colorido
## antigo (nunca se deixa o jogo cair por falta de arte). O erro fica
## no log do Godot (push_error), para se ver o que falta.

const ART_DIR := "res://assets/art/"

static func load_texture(file_name: String) -> Texture2D:
	var path := ART_DIR + file_name
	if not ResourceLoader.exists(path):
		push_error("Arte em falta: " + path)
		return null
	var tex := load(path) as Texture2D
	if tex == null:
		push_error("Falha ao carregar arte: " + path)
	return tex

# Sprite centrado, escalado para caber em target_size sem distorcer
# (cabe inteiro; pode sobrar margem nos lados).
static func fit_sprite(texture: Texture2D, target_size: Vector2, modulate := Color.WHITE) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture
	var ts := texture.get_size()
	var sc := minf(target_size.x / ts.x, target_size.y / ts.y)
	s.scale = Vector2(sc, sc)
	s.modulate = modulate
	return s

# Retângulo de chão com textura repetida (o chão é maior que a textura).
# A textura repete-se por todo o retângulo pos/size.
static func tiled_rect(parent: Node, pos: Vector2, size: Vector2, texture: Texture2D, modulate := Color.WHITE) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.region_enabled = true
	s.region_rect = Rect2(Vector2.ZERO, size)
	s.position = pos + size / 2.0
	s.modulate = modulate
	parent.add_child(s)
	return s
