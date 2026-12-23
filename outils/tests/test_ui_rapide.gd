extends SceneTree
## Captures rapides (jeu, paramètres, Gestion) pour vérifier une résolution d'écran.
## godot --path . -s res://outils/tests/test_ui_rapide.gd   (captures dans user://gtest)
var g
var t := 0.0
var step := 0

func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)

func shot(name: String) -> void:
	for i in 3:
		await process_frame
	DirAccess.make_dir_recursive_absolute("user://gtest")
	root.get_viewport().get_texture().get_image().save_png("user://gtest/rapide_%dx%d_%s.png" % [root.size.x, root.size.y, name])
	print("TEST capture ", name, " ", root.size, " échelle ", root.content_scale_factor)

func _run() -> void:
	g._ui._close_menu()
	g._diag.set_overlay(false)
	await create_timer(1.0).timeout
	await shot("jeu")
	g._ui.open_settings()
	await shot("parametres")
	g._ui._close_settings()
	g._gestion.open()
	await create_timer(0.5).timeout
	await shot("gestion")
	quit()

func _process(d: float) -> bool:
	t += d
	if step == 0 and g != null and g._booted:
		step = 1
		_run()
	return t > 120.0
