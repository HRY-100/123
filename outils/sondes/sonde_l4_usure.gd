extends SceneTree
## Sonde de fin de lot L4 : immeuble vide (vacance, usure) et nombre d'événements
## « logement_degrade » par jour, avec le détail des bâtiments qui en publient plusieurs.

var g
var c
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


func _etat(id: int) -> String:
	if not g._bld.has(id):
		return "démoli"
	var b: Dictionary = g._bld[id]
	return "occ %d depuis %d hp %.2f habitants %d occupation %.2f last_day %d" % [int(b.get("occ", 0)), int(b.get("vacant_since", -1)), float(b.hp), c.home_count(id), g.occupancy_rate(id), g._last_day]


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await g._new_game(0, "Usure", 900000.0)
	c = g._citizens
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
	var vides := []
	for id in g._bld.keys():
		if int(g._bld[id].kind) == g.Z_RES and c.home_count(int(id)) == 0:
			vides.append(int(id))
	print("SONDE immeubles sans habitant : %d ; exemples : %s" % [vides.size(), str(vides.slice(0, 5))])
	var v: int = vides[0] if not vides.is_empty() else -1
	if v >= 0:
		print("SONDE vide avant : " + _etat(v))
		g._bld[v].vacant_since = g._last_day - 10
	var mark: int = g._ev.next_eid
	for j in 6:
		g._clock.run_days(1)
		await process_frame
		var par := {}
		var n := 0
		for r in g._ev.recents:
			if int(r.id) >= mark and str(r.kind) == "logement_degrade":
				n += 1
				par[int(r.ids.bld)] = int(par.get(int(r.ids.bld), 0)) + 1
		mark = g._ev.next_eid
		var ex := -1
		for id in par:
			ex = id
			break
		print("SONDE jour %d : %d événements « logement_degrade », %d bâtiments ; vide : %s" % [g._last_day, n, par.size(), _etat(v) if v >= 0 else "-"])
		if ex >= 0:
			var b: Dictionary = g._bld[ex]
			print("   exemple %d : %s ; seuils : %s" % [ex, _etat(ex), str(g._ev.recents.filter(func(r): return int(r.id) >= mark - n and str(r.kind) == "logement_degrade" and int(r.ids.bld) == ex).map(func(r): return r.vals))])
	quit()
