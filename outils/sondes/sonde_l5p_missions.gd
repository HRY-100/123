extends SceneTree
## Sonde : coût des parties de l'étape « missions » (T-PERF-02).
var g
var t := 0.0
var started := false

func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)

func _process(d: float) -> bool:
	t += d
	if not started and g != null and g._booted and t > 1.0:
		started = true
		_run()
	return false

func _mesure(nom: String, f: Callable) -> void:
	var t0 := Time.get_ticks_usec()
	f.call()
	print("SONDE %s : %d µs" % [nom, Time.get_ticks_usec() - t0])

func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await g._new_game(0, "Sonde", 900000.0)
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	for k in 3:
		g._clock.run_days(1)
		await process_frame
	var m = g._missions
	var tous: Array = m._all_district_stats()
	var diff := 0
	for dz in 8:
		for dx in 8:
			var a: Dictionary = m._district_stats(dx, dz)
			var b: Dictionary = tous[dz * 8 + dx]
			if str(a) != str(b):
				diff += 1
	print("SONDE quartiers différents entre les deux calculs : %d sur 64" % diff)
	for k in 3:
		_mesure("_tick_missions", func(): m._tick_missions())
		_mesure("_new_mission", func(): m._new_mission())
		_mesure("_weekly_headline", func(): m._weekly_headline())
		_mesure("_open_dilemma", func(): m._open_dilemma())
		m._dilemma = {}
		_mesure("_set_speed(1)", func(): g._set_speed(1.0))
		_mesure("_set_speed(0)", func(): g._set_speed(0.0))
		_mesure("headline", func(): m.headline("Essai", "texte"))
		_mesure("_show_toast", func(): g._show_toast("Le Quotidien : essai %d" % k))
	quit(0)
