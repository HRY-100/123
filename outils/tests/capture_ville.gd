extends SceneTree
## Captures « avant / après » d'une ville construite : vue haute, rue, soir, nuit.
## godot --path . -s res://outils/tests/capture_ville.gd -- <étiquette>
var g
var t := 0.0
var step := 0
var tag := "x"

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		tag = a[0]
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)

func shot(name: String) -> void:
	for i in 8:
		await process_frame
	DirAccess.make_dir_recursive_absolute("user://gtest")
	root.get_viewport().get_texture().get_image().save_png("user://gtest/ville_%s_%s.png" % [tag, name])
	print("TEST capture ville ", tag, " ", name)

func cam(target: Vector3, dist: float, yaw: float) -> void:
	g._goal_target = target; g._target = target
	g._goal_dist = dist; g._dist_cam = dist
	g._goal_yaw = yaw; g._yaw = yaw
	await create_timer(1.2).timeout

func _run() -> void:
	g._ui._close_menu()
	seed(4242)
	await g._new_game(1, "Ma ville", 900000.0)
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
		g._mark_dirty_cell(b.x, b.z)
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	g._diag.set_overlay(false)
	g._set_speed(1.0)
	await create_timer(5.0).timeout
	g._set_speed(0.0)
	g._set_time_of_day(0.17)
	await cam(Vector3(0, 0, 0), 260.0, 0.6)
	await shot("1_haut")
	await cam(Vector3(30, 0, 20), 55.0, 0.9)
	await shot("2_rue")
	await cam(Vector3(-60, 0, -40), 110.0, 2.2)
	await shot("3_quartier")
	g._set_time_of_day(0.46)
	await create_timer(0.3).timeout
	print("TEST soleil ", g._sun.light_color, " ", g._sun.light_energy, " rot ", g._sun.rotation, " phase ", fmod(g.start_time_of_day + g._time / g.day_cycle_s, 1.0))
	await cam(Vector3(0, 0, 0), 180.0, 0.6)
	await shot("4_soir")
	g._set_time_of_day(0.72)
	await create_timer(0.5).timeout
	await shot("5_nuit")
	g._set_time_of_day(0.2)
	await cam(Vector3(-470, 0, -150), 75.0, 0.4)
	await shot("6_campagne")
	await cam(Vector3(-520, 0, 120), 260.0, 1.2)
	await shot("7_campagne_haut")
	quit()

func _process(d: float) -> bool:
	t += d
	if step == 0 and g != null and g._booted:
		step = 1
		_run()
	return t > 240.0
