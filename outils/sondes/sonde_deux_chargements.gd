extends SceneTree
## Sonde (pas un test) : deux chargements du même fichier, 4 jours chacun ; écrit l'état de
## chaque personne et de chaque ménage chaque jour, puis donne le premier écart.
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

func _jour() -> void:
	g._clock.run_days(1)
	for k in 2:
		await process_frame

func _etat() -> Array:
	var c = g._citizens
	var out := []
	out.append("rng cit %d emploi %d mob %d pers %d qual %d eco %d" % [c._rng.state, c._rng_emploi.state, c._rng_mob.state, c._rng_pers.state, c._rng_qual.state, g._economy._rng.state])
	out.append("homes_n %d ids_n %d resids %d" % [c._home_n.size(), c._ids_n, c._res_ids.size()])
	for i in c.n_pers:
		out.append("p%d j%d f%d l%d h%d w%d a%d s%d" % [c._pid[i], c._job[i], c._firm[i], c._plevel[i], c._home[i], c._work[i] if i < c.count else -9, c._age[i], c._skill[i]])
	for h in c.hh.n:
		out.append("m%d home%d w%d n%d sav%.2f debt%.2f inc%.2f" % [c.hh.hid[h], c.hh.home[h], c.hh.weight[h], c.hh.size[h], c.hh.savings[h], c.hh.debt[h], c.hh.income[h]])
	return out

func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	for k in 2:
		await process_frame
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
	for k in 2:
		await process_frame
	for d in 20:
		await _jour()
	g._save(5)
	var runs := []
	for r in 2:
		await g._load(5)
		for k in 2:
			await process_frame
		var jours := []
		jours.append(_etat())
		for d in 4:
			await _jour()
			jours.append(_etat())
		runs.append(jours)
	for d in 5:
		var a: Array = runs[0][d]
		var b: Array = runs[1][d]
		if a == b:
			print("SONDE jour %d : identiques (%d lignes)" % [d, a.size()])
			continue
		var n := 0
		for k in mini(a.size(), b.size()):
			if a[k] != b[k]:
				print("SONDE jour %d écart : %s  /  %s" % [d, a[k], b[k]])
				n += 1
				if n >= 12:
					break
		print("SONDE jour %d : %d / %d lignes" % [d, a.size(), b.size()])
		break
	var dir := DirAccess.open("user://")
	for fname in dir.get_files():
		if fname.begins_with("ville_5."):
			dir.remove(fname)
	quit()
