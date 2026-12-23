extends SceneTree
## Captures du sol sur la carte Montagnes (Terrain3D ou maillage de secours).
## godot --path . -s res://outils/tests/capture_terrain.gd [-- secours]
var g
var t := 0.0
var step := 0

func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	if "secours" in OS.get_cmdline_user_args():
		g.use_terrain3d = false
	root.add_child(g)

func shot(name: String) -> void:
	for i in 6:
		await process_frame
	DirAccess.make_dir_recursive_absolute("user://gtest")
	var tag := "t3d" if g._ht_on else "secours"
	root.get_viewport().get_texture().get_image().save_png("user://gtest/sol_%s_%s.png" % [tag, name])
	print("TEST capture sol ", tag, " ", name)

func _run() -> void:
	g._ui._close_menu()
	var t0 := Time.get_ticks_msec()
	await g._new_game(5)
	print("TEST nouvelle partie Montagnes en %d ms" % (Time.get_ticks_msec() - t0))
	g._diag.set_overlay(false)
	await create_timer(1.0).timeout
	g._goal_dist = 700.0; g._dist_cam = 700.0
	await create_timer(1.0).timeout
	await shot("loin")
	g._goal_dist = 60.0; g._dist_cam = 60.0
	g._goal_target = Vector3(-420, 0, -200); g._target = g._goal_target
	await create_timer(1.0).timeout
	await shot("pres")
	quit()

func _process(d: float) -> bool:
	t += d
	if step == 0 and g != null and g._booted:
		step = 1
		_run()
	return t > 180.0
