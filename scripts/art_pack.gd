class_name ArtPack
extends RefCounted
## Carrega texturas diretamente do pacote original, sem duplicar nem alterar os PNGs.

const PACK_PATH := "res://assets/art/source/realms-art-pack.zip"
static var _cache: Dictionary = {}

static func texture(asset_name: String) -> Texture2D:
	if _cache.has(asset_name):
		return _cache[asset_name] as Texture2D
	var zip := ZIPReader.new()
	var err := zip.open(PACK_PATH)
	if err != OK:
		push_error("ArtPack: não foi possível abrir " + PACK_PATH)
		return null
	var target := ""
	for path in zip.get_files():
		if path.get_file().to_lower() == asset_name.to_lower():
			target = path
			break
	if target.is_empty():
		zip.close()
		push_error("ArtPack: asset não encontrado: " + asset_name)
		return null
	var image := Image.new()
	err = image.load_png_from_buffer(zip.read_file(target))
	zip.close()
	if err != OK:
		push_error("ArtPack: PNG inválido: " + asset_name)
		return null
	var result := ImageTexture.create_from_image(image)
	_cache[asset_name] = result
	return result
