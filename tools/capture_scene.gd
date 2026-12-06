extends SceneTree
## Captura uma cena Godot em PNG usando o viewport real.
## Executado em CI com Xvfb + Mesa; não usa o renderer headless.

func _initialize() -> void:
	call_deferred("_capture_scene")

func _capture_scene() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("Uso: capture_scene.gd -- <caminho_da_cena> <arquivo_png>")
		quit(2)
		return

	var scene_path := String(args[0])
	var output_path := String(args[1])
	var packed_scene := load(scene_path) as PackedScene
	if packed_scene == null:
		push_error("Não foi possível carregar a cena: " + scene_path)
		quit(3)
		return

	root.size = Vector2i(1280, 720)
	var instance := packed_scene.instantiate()
	root.add_child(instance)

	# Aguarda layout, _ready() e pelo menos um desenho completo do viewport.
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw

	var viewport_image := root.get_texture().get_image()
	if viewport_image == null or viewport_image.is_empty():
		push_error("O viewport não produziu uma imagem válida.")
		quit(4)
		return

	var absolute_output := ProjectSettings.globalize_path(output_path)
	var directory := absolute_output.get_base_dir()
	var directory_error := DirAccess.make_dir_recursive_absolute(directory)
	if directory_error != OK and directory_error != ERR_ALREADY_EXISTS:
		push_error("Não foi possível criar a pasta de saída: " + directory)
		quit(5)
		return

	var save_error := viewport_image.save_png(absolute_output)
	if save_error != OK:
		push_error("Falha ao salvar a captura PNG. Código: " + str(save_error))
		quit(6)
		return

	print("VISUAL_PREVIEW_CAPTURED: " + absolute_output + " (" + str(viewport_image.get_width()) + "x" + str(viewport_image.get_height()) + ")")
	quit(0)
