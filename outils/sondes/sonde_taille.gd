extends SceneTree
## Sonde taille de carte : nouvelle partie de taille n, ville auto, jours simulés, temps par jour,
## sauvegarde puis rechargement.
## godot --path . -s <ce fichier> -- <taille> <jours> [capture]
var g
var t := 0.0
var step := 0
var n := 64
var jours := 5
var cap := false

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: n = int(a[0])
	if a.size() > 1: jours = int(a[1])
	cap = a.size() > 2
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)

func _process(d: float) -> bool:
	t += d
	if step == 0 and g != null and g._booted:
		step = 1
		run()
	return t > 900.0

func run() -> void:
	g._ui._close_menu()
	seed(4242)
	var t0 := Time.get_ticks_msec()
	await g._new_game(0, "Sonde taille", 9000000.0, n)
	print("SONDE n=", g.N, " nouvelle partie ", Time.get_ticks_msec() - t0, " ms ; road ", g._road.size(), " terrain ", g._terrain.size(), " env.S ", g._environ.S, " q_air ", g._environ.q_air.size())
	t0 = Time.get_ticks_msec()
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
		g._mark_dirty_cell(b.x, b.z)
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	print("SONDE ville auto ", Time.get_ticks_msec() - t0, " ms ; bâtiments ", g._bld.size(), " pop ", int(g._pop))
	var xs := []
	var zs := []
	for b in g._bld.values():
		xs.append(int(b.x)); zs.append(int(b.z))
	if not xs.is_empty():
		print("SONDE emprise x ", xs.min(), "..", xs.max(), " z ", zs.min(), "..", zs.max())
	var d0: int = g._day_index()
	var fx0 := Time.get_ticks_usec()
	for k in 3:
		g._compute_effects()
	print("SONDE passe d'effets ", (Time.get_ticks_usec() - fx0) / 3000.0, " ms")
	t0 = Time.get_ticks_msec()
	for k in jours:
		g._clock.run_days(1)
	var dt := Time.get_ticks_msec() - t0
	print("SONDE ", jours, " jours en ", dt, " ms (", dt / maxf(1, jours), " ms/jour) ; jour ", d0, " -> ", g._day_index(), " pop ", int(g._pop))
	if cap:
		g._goal_target = Vector3.ZERO; g._target = Vector3.ZERO
		g._goal_dist = g._dist_max(); g._dist_cam = g._dist_max(); print("SONDE recul max ", g._dist_max())
		await create_timer(2.0).timeout
		for i in 10:
			await process_frame
		root.get_viewport().get_texture().get_image().save_png("user://vue_taille_%d.png" % n)
		print("SONDE capture")
	var ok: bool = g._save(5)
	print("SONDE sauvegarde ", ok)
	var bld: int = g._bld.size()
	await g._new_game(0, "Autre", 50000.0, 64)
	print("SONDE retour 64 : N=", g.N, " road ", g._road.size())
	var lo: bool = await g._load(5, true)
	await create_timer(3.0).timeout
	print("SONDE rechargement ", lo, " N=", g.N, " bâtiments ", g._bld.size(), "/", bld, " road ", g._road.size())
	quit()
