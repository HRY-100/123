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
	g._set_time_of_day(0.2)
	# Effets : un incendie, des chantiers, des alertes autour d'un point.
	var c := Vector3(30, 0, 20)
	var near := []
	for b in g._bld.values():
		if int(b.kind) < g.S_POWER and g._cell_pos(b.x, b.z).distance_to(c) < 70.0:
			near.append(b)
	for i in near.size():
		var b = near[i]
		if i == 0: b.fire = 3
		elif i < 4: b.build = 0.4
		elif i < 6: b.power = false
		elif i < 8: b.water = false
		elif i < 9: b.sick = 0.9
		elif i < 12: b.hp = 40.0 - (i - 9) * 15.0
		elif i < 14:
			b.hp = 55.0
			b.soot = 1.0
		g._mark_dirty_cell(b.x, b.z)
	print("TEST fx ", near.size())
	await create_timer(1.0).timeout
	c = g._cell_pos(near[0].x, near[0].z)
	await cam(c, 60.0, 0.9)
	await create_timer(2.0).timeout
	await shot("fx_jour")
	near[10].hp = 8.0
	g._mark_dirty_cell(near[10].x, near[10].z)
	await create_timer(1.0).timeout
	await cam(g._cell_pos(near[10].x, near[10].z), 30.0, 0.4)
	await shot("pv_abime")
	near[0].fire = 0
	g._mark_dirty_cell(near[0].x, near[0].z)
	await create_timer(1.0).timeout
	await cam(g._cell_pos(near[0].x, near[0].z), 32.0, 2.4)
	await shot("pv_brule")
	await cam(g._cell_pos(near[10].x, near[10].z), 120.0, 0.4)
	await shot("pv_loin")
	g._set_time_of_day(0.7)
	await create_timer(1.5).timeout
	await shot("fx_nuit")
	quit()

func _process(d: float) -> bool:
	t += d
	if step == 0 and g != null and g._booted:
		step = 1
		_run()
	return t > 420.0
