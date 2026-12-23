extends SceneTree
## Sonde de fin de lot L4 : état après 70 jours depuis la même sauvegarde, avec et sans
## sauvegarde automatique, puis sans une seconde fois ; premières clés qui diffèrent.

var g
var t := 0.0
var started := false


func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)


func _process(delta: float) -> bool:
	t += delta
	if not started and t > 1.0:
		started = true
		_run()
	return false


func _diff(a, b, chemin: String, out: Array) -> void:
	if out.size() >= 12:
		return
	if typeof(a) != typeof(b):
		out.append("%s : type" % chemin)
		return
	if a is Dictionary:
		for k in a:
			if not b.has(k):
				out.append("%s.%s absent" % [chemin, k])
			elif JSON.stringify(a[k]) != JSON.stringify(b[k]):
				_diff(a[k], b[k], chemin + "." + str(k), out)
	elif a is Array:
		if a.size() != b.size():
			out.append("%s : taille %d / %d" % [chemin, a.size(), b.size()])
			return
		for i in a.size():
			if JSON.stringify(a[i]) != JSON.stringify(b[i]):
				_diff(a[i], b[i], "%s[%d]" % [chemin, i], out)
				return
	else:
		out.append("%s : %s / %s" % [chemin, str(a).substr(0, 60), str(b).substr(0, 60)])


func _trace() -> String:
	var c = g._citizens
	var m = g._missions
	return "pop %d rue %d héb %d mén %d argent %.2f missions %d nm %d rngm %d rngl %d emplois %d fid %d hh %d" % [g._pop, g._street, int(g._homeless),
		c.hh.n, g._money, m.missions.size(), m._next_mission_day, m._rng.state, g._rng_logement.state, c.count, g._registry.next_id.get("fid", 0), g._registry.next_id.get("hid", 0)]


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
	g._set_speed(4.0)
	await create_timer(10.0).timeout
	g._set_speed(0.0)
	g._save(4)
	var etats := []
	var traces := []
	for avec in [true, false, false]:
		g._ui._cfg.set_value("jeu", "sauvegarde_auto", avec)
		await g._load(4)
		var tr := []
		tr.append(_trace())
		for k in 70:
			g._clock.run_days(1)
			g._autosave_tick()
			tr.append(_trace())
		traces.append(tr)
		etats.append(JSON.parse_string(JSON.stringify(g._save_dict(), "", false)))
	for k in 71:
		if traces[1][k] != traces[2][k]:
			print("SONDE premier jour différent (2 / 3) : %d\n  %s\n  %s" % [k, traces[1][k], traces[2][k]])
			if k > 0:
				print("  veille : %s" % traces[1][k - 1])
			break
	for p in [[0, 1], [1, 2]]:
		var out := []
		_diff(etats[p[0]], etats[p[1]], "", out)
		print("SONDE %d / %d : %d écarts %s" % [p[0], p[1], out.size(), str(out)])
	quit()
