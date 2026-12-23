extends SceneTree
var g
var t := 0.0
var step := 0
func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)
func _go() -> void:
	await g._new_game(0, "Audit", 9000000.0)
	g._ui._close_menu()
	g._diag._auto_city()
	for i in 6000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 1e9
	g._compute_stats()
	g._set_speed(1.0)
	step = 2
func _process(d: float) -> bool:
	t += d
	if g == null or not g._booted:
		return false
	if step == 0:
		step = 1
		_go()
	elif step == 2:
		step = 3
		t = 0.0
	elif step == 3 and t > 40.0:
		var c = g._citizens
		print("AUDIT bâtiments ", g._bld.size(), " logements ", g._housing, " emplois ", g._jobs, " agents ", c.count, " actifs ", c.adults, " employés ", c.employed)
		var tot := 0
		for k in 16:
			var t0 := Time.get_ticks_usec()
			c._process_inner(0.016)
			tot += Time.get_ticks_usec() - t0
		print("AUDIT citizens par image (1/8 des agents) ", tot / 16000.0, " ms")
		tot = 0
		for k in 8:
			var t0 := Time.get_ticks_usec()
			g._effects_stage(k)
			print("AUDIT effets étape ", k, " ", (Time.get_ticks_usec() - t0) / 1000.0, " ms")
		var t1 := Time.get_ticks_usec()
		g._compute_stats()
		print("AUDIT _compute_stats ", (Time.get_ticks_usec() - t1) / 1000.0, " ms")
		t1 = Time.get_ticks_usec()
		g._end_of_day()
		print("AUDIT _end_of_day ", (Time.get_ticks_usec() - t1) / 1000.0, " ms")
		t1 = Time.get_ticks_usec()
		g._end_of_month()
		print("AUDIT _end_of_month ", (Time.get_ticks_usec() - t1) / 1000.0, " ms")
		t1 = Time.get_ticks_usec()
		g._gestion._refresh()
		print("AUDIT gestion _refresh ", (Time.get_ticks_usec() - t1) / 1000.0, " ms")
		print("AUDIT véhicules sim ", g._sim.vehicle_count(), " mémoire statique ", OS.get_static_memory_usage() / 1048576, " Mo")
		print("AUDIT nœuds ", g.get_tree().get_node_count())
		return true
	return false
