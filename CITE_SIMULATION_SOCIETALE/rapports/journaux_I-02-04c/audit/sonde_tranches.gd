extends SceneTree
## Sonde I-02-04c (copie) : coût de chaque tranche, et plus longue image d'horloge en jeu à × 8.
## --ancien : copie sans tranches (mesure de référence).
var g
var c
var d
var t := 0.0
var started := false

func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)

func frames(n: int) -> void:
	for k in n:
		await process_frame

func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	await g._new_game(0, "Tranches", 900000.0)
	c = g._citizens
	d = g._demography
	c.indiv_max = 10000
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	g._set_speed(4.0)
	await create_timer(10.0).timeout
	g._set_speed(0.0)
	await frames(2)
	for k in 3:
		g._clock.run_days(1)
		await frames(2)
	var tot := 0
	var pmax := [0, 0, 0, 0]
	var psum := [0, 0, 0, 0]
	var tranches: bool = "part_us" in d
	var smax := 0
	var ssum := 0
	for k in 12:
		g._clock.run_days(1)
		await frames(2)
		tot += d.cost_us
		if tranches:
			for q in 4:
				pmax[q] = maxi(pmax[q], d.part_us[q])
				psum[q] += d.part_us[q]
			if "snap_us" in d:
				smax = maxi(smax, d.snap_us)
				ssum += d.snap_us
	var pop: int = c.total()
	var f := 10000.0 / pop
	print("SONDE %d personnes ; jour complet %.2f ms en moyenne, soit %.2f ms à 10 000" % [pop, tot / 12000.0, tot / 12000.0 * f])
	if tranches:
		print("SONDE relevé : %.2f ms en moyenne, %.2f ms au plus ; à 10 000 : %.2f et %.2f ms" % [ssum / 12000.0, smax / 1000.0, ssum / 12000.0 * f, smax / 1000.0 * f])
		for q in 4:
			print("SONDE tranche %d : %.2f ms en moyenne, %.2f ms au plus ; à 10 000 : %.2f et %.2f ms" % [q + 1, psum[q] / 12000.0, pmax[q] / 1000.0, psum[q] / 12000.0 * f, pmax[q] / 1000.0 * f])
	# Jeu réel à × 8 pendant 40 s.
	g._clock.remise_a_zero_mesures()
	g._set_speed(8.0)
	await create_timer(40.0).timeout
	g._set_speed(0.0)
	var cm: Dictionary = g._clock.cout_max_us
	var dem := 0
	for k in cm.keys():
		if str(k).begins_with("démographie"):
			dem = maxi(dem, int(cm[k]))
	var etapes: Array = cm.keys()
	etapes.sort_custom(func(a, b): return int(cm[a]) > int(cm[b]))
	for k in etapes.slice(0, 5):
		print("SONDE étape %s : %.2f ms au plus" % [k, int(cm[k]) / 1000.0])
	print("SONDE jeu × 8, 40 s : plus longue image d'horloge %.2f ms ; plus longue étape de démographie %.2f ms ; jour %d" % [g._clock.max_frame_us / 1000.0, dem / 1000.0, int(g._last_day)])
	quit()

func _process(dt: float) -> bool:
	t += dt
	if not started and g != null and g._booted:
		started = true
		_run()
	return t > 900.0
