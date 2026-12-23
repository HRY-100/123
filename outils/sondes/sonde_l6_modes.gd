extends SceneTree
## Sonde I-06-01 : part modale des trajets travail et école, règle de la révision 17
## (_pick_mode) contre coût généralisé et logit (mobility.gd), même ville, mêmes trajets.
##     godot --headless --path . -s res://outils/sondes/sonde_l6_modes.gd

var g
var t := 0.0
var started := false


func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)


func _process(delta: float) -> bool:
	t += delta
	if not started and g != null and g._booted and t > 1.0:
		started = true
		_run()
	return false


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	for k in 2:
		await process_frame
	await g._new_game(0, "Modes", 900000.0)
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
		for f in 2:
			await process_frame
	var c = g._citizens
	var mob = g._mobility
	# Ville de test : les emplois arrivent après le premier tirage des voitures ; révision de tous
	# les ménages (en jeu, un tiers par jour).
	for hid in mob._cars_month.keys():
		mob._cars_month[hid] = -1
	mob.on_day()
	var anc := [[0, 0, 0, 0, 0], [0, 0, 0, 0, 0]]   # < 8 min, ≥ 8 min
	var nou := [[0.0, 0.0, 0.0, 0.0, 0.0], [0.0, 0.0, 0.0, 0.0, 0.0]]
	var n := [0, 0]
	var us := 0
	var nc := 0
	var mins_hist := [0, 0, 0, 0]
	for i in c.count:
		var age := int(c._age[i])
		var regulier: bool = (age == 1 and int(c._job[i]) == 1) or (age == 0 and int(c._work[i]) >= 0)
		if not regulier or int(c._work[i]) < 0:
			continue
		var mins: float = c._trip_minutes(i)
		var k := 0 if mins < 8.0 else 1
		mins_hist[clampi(int(mins / 10.0), 0, 3)] += 1
		n[k] += 1
		for r in 4:
			anc[k][c._pick_mode(int(c._home[i]), age, mins, int(c._work[i]))] += 1
		var hb = g._bld[int(c._home[i])]
		var db = g._bld[int(c._work[i])]
		var link: bool = g._fleet != null and not g._fleet.link(int(hb.road), int(db.road)).is_empty()
		var t0 := Time.get_ticks_usec()
		var cs: PackedFloat32Array = mob.costs(i, mins, link)
		if OS.get_environment("SONDE_CSV") != "":
			var h: int = c._hh[i]
			var comp: Array = mob._composition(h)
			print("CSV;%.3f;%.1f;%d;%d;%d;%.2f;%d" % [mins, float(c.hh.income[h]) / float(comp[0]), int(cs[1] < INF), int(link), c.age_years(i, c.today()), c._speed, int(float(c.hh.income[h]))])
		us += Time.get_ticks_usec() - t0
		nc += 1
		var best := INF
		for m in 5:
			best = minf(best, cs[m])
		var tot := 0.0
		var w := [0.0, 0.0, 0.0, 0.0, 0.0]
		for m in 5:
			if cs[m] < INF:
				w[m] = exp(-mob.THETA * (cs[m] - best))
				tot += w[m]
		for m in 5:
			nou[k][m] += w[m] / maxf(1e-9, tot)
	var noms := ["pied", "voiture", "bus", "2 roues", "taxi"]
	print("SONDE trajets réguliers : %d sous 8 min, %d au-delà ; durées 0-10/10-20/20-30/30+ : %s" % [n[0], n[1], str(mins_hist)])
	for k in 2:
		var la := []
		var ln := []
		for m in 5:
			la.append("%s %d %%" % [noms[m], int(round(100.0 * anc[k][m] / maxf(1.0, 4.0 * n[k])))])
			ln.append("%s %d %%" % [noms[m], int(round(100.0 * nou[k][m] / maxf(1.0, float(n[k]))))])
		print("SONDE %s  révision 17 : %s" % ["< 8 min" if k == 0 else "≥ 8 min", ", ".join(la)])
		print("SONDE %s  logit       : %s" % ["< 8 min" if k == 0 else "≥ 8 min", ", ".join(ln)])
	print("SONDE coût : %.4f ms par calcul de coûts (%d calculs)" % [us / 1000.0 / maxf(1.0, nc), nc])
	var deux := 0
	var deux_uc := 0
	var p2s := 0.0
	for h in c.hh.n:
		var comp: Array = mob._composition(h)
		if int(comp[2]) >= 2:
			deux += 1
			if float(c.hh.income[h]) / float(comp[0]) > mob.CAR2_UC:
				deux_uc += 1
			p2s += float(mob.car_p(h)[1])
	print("SONDE ménages à deux actifs occupés : %d (dont %d au-dessus du seuil par UC), Σ p2 = %.1f" % [deux, deux_uc, p2s])
	print("SONDE ménages motorisés : %d / %d (%d voitures)" % [mob.motorised, mob.households_w, mob.cars_total])
	quit()
