extends SceneTree
## Intervention I-06-01 : voitures des ménages et choix du mode (09 §8 ; 05_05 §C.2 à §C.4 ;
## P5.5-D1 et D2).
##
## - T-MOB-05 : 10 000 choix, aucun mode indisponible (voiture sans voiture libre, bus sans
##   liaison, deux-roues sous 11 ans ou en mobilité réduite, marche au-delà de 60 min) ;
## - T-MOB-06 : revenu par UC doublé → plus de ménages motorisés ;
## - T-MOB-07 : sans événement, moins de 5 % des modes habituels changent d'un mois à l'autre ;
## - T-MOB-13 : ≤ 0,05 ms par choix ;
## - T-MOB-14 : part modale à ± 10 points de la règle de la révision 17, mode par mode ;
## - voiture vendue en Impayé ; 180 € par voiture dans le budget du ménage ;
## - sauvegarde (voitures, modes habituels) et étape 9 de migration.
##     godot --headless --path . -s res://outils/tests/test_i0601.gd

var g
var t := 0.0
var started := false
var ok := 0
var ko := 0


func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)


func check(name: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", name, detail])


func frames(n: int) -> void:
	for k in n:
		await process_frame


func _process(delta: float) -> bool:
	t += delta
	if not started and g != null and g._booted and t > 1.0:
		started = true
		_run()
	return false


func day() -> void:
	g._clock.run_days(1)
	await frames(2)


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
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
		await day()
	var c = g._citizens
	var hh = c.hh
	var mob = g._mobility
	var jour: int = c.today()
	mob.on_day()
	# Ville de test : les emplois arrivent après le premier tirage des voitures ; révision de tous
	# les ménages (en jeu, un tiers par jour).
	for hid in mob._cars_month.keys():
		mob._cars_month[hid] = -1
	mob.on_day()
	check("voitures tirées pour chaque ménage", mob.households_w > 0 and mob.motorised > 0 and mob._cars_month.size() >= hh.n,
		"(%d ménages motorisés sur %d, %d voitures)" % [mob.motorised, mob.households_w, mob.cars_total])

	# --- T-MOB-05 : 10 000 choix.
	var dests := []
	for id in g._bld.keys():
		var k := int(g._bld[id].kind)
		if k == g.Z_COM or k == g.Z_OFF or k == g.Z_IND:
			dests.append(id)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6011
	var faux := []
	var vus := [0, 0, 0, 0, 0]
	for n in 10000:
		var i := rng.randi_range(0, c.count - 1)
		var dest: int = dests[rng.randi_range(0, dests.size() - 1)]
		var mins := rng.randf_range(4.0, 25.0)
		var m: int = mob.choose(i, int(c._home[i]), dest, mins, false)
		vus[m] += 1
		var age: int = c.age_years(i, jour)
		var h: int = c._hh[i]
		var d := maxf(0.0, mins - 5.0) * 60.0 * clampf(float(c._speed), 2.0, 25.0)
		var bad := ""
		match m:
			c.CAR:
				var autres := 0
				for k in int(hh.size[h]):
					var j: int = hh.member(h, k)
					if j != i and j >= 0 and mob.hab.has(int(c._pid[j])) and int(mob.hab[int(c._pid[j])][0]) == c.CAR:
						autres += 1
				var nc: int = mob.cars_of_h(h)
				if not ((age >= 18 and nc > autres) or (age < 18 and nc > 0)):
					bad = "voiture sans voiture libre"
			c.BUS:
				var hb = g._bld[int(c._home[i])]
				var db = g._bld[dest]
				if g._fleet == null or g._fleet.link(int(hb.road), int(db.road)).is_empty():
					bad = "bus sans liaison"
			c.BIKE:
				if age < 11 or mob.pmr(int(c._pid[i]), age) or d / 4.5 / 60.0 > 45.0:
					bad = "deux-roues interdit"
			c.FOOT:
				if d / 1.3 / 60.0 > 60.0:
					var cs: PackedFloat32Array = mob.costs(i, mins, false)
					var aucun := true
					for mm in 5:
						aucun = aucun and cs[mm] == INF
					if not aucun:
						bad = "marche au-delà de 60 min"
		if bad != "" and faux.size() < 5:
			faux.append("%s (personne %d, %.1f min)" % [bad, i, mins])
	check("T-MOB-05 : 10 000 choix, aucun mode indisponible", faux.is_empty(), "(%s ; pied/voiture/bus/2 roues/taxi %s)" % [str(faux), str(vus)])

	# --- T-MOB-06 : revenu par UC doublé.
	var m1 := 0
	var m2 := 0
	for h in hh.n:
		var hid := int(hh.hid[h])
		var p: Array = mob.car_p(h)
		var p2: Array = mob.car_p(h, 2.0 * float(hh.income[h]))
		m1 += int(mob._u(1, hid) < float(p[0])) * int(hh.weight[h])
		m2 += int(mob._u(1, hid) < float(p2[0])) * int(hh.weight[h])
	check("T-MOB-06 : revenu par UC doublé → plus de ménages motorisés", m2 > m1, "(%d → %d)" % [m1, m2])

	# --- T-MOB-07 : modes habituels stables d'un mois à l'autre.
	var regs := []
	for i in c.count:
		if int(c._work[i]) >= 0 and ((int(c._age[i]) == 1 and int(c._job[i]) == 1) or int(c._age[i]) == 0):
			regs.append(i)
	var avant := {}
	for i in regs:
		avant[i] = mob.choose(i, int(c._home[i]), int(c._work[i]), c._trip_minutes(i), true)
	var mi0: int = g._month_index
	g._month_index = mi0 + 1
	var change := 0
	for i in regs:
		if mob.choose(i, int(c._home[i]), int(c._work[i]), c._trip_minutes(i), true) != int(avant[i]):
			change += 1
	g._month_index = mi0
	check("T-MOB-07 : sans événement, < 5 % des modes habituels changent d'un mois à l'autre", regs.size() > 50 and float(change) < 0.05 * regs.size(),
		"(%d / %d)" % [change, regs.size()])

	# --- T-MOB-13 : coût d'un choix.
	var t0 := Time.get_ticks_usec()
	for n in 2000:
		var i: int = regs[n % regs.size()]
		mob.choose(i, int(c._home[i]), int(c._work[i]), 12.0, false)
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0 / 2000.0
	check("T-MOB-13 : ≤ 0,05 ms par choix (machine de test)", ms <= 0.05, "(%.4f ms)" % ms)

	# --- T-MOB-14 : part modale contre la révision 17.
	var anc := [0.0, 0.0, 0.0, 0.0, 0.0]
	var nou := [0.0, 0.0, 0.0, 0.0, 0.0]
	for i in regs:
		var mins: float = c._trip_minutes(i)
		for r in 8:
			anc[c._pick_mode(int(c._home[i]), int(c._age[i]), mins, int(c._work[i]))] += 1.0 / 8.0
		var hb = g._bld[int(c._home[i])]
		var db = g._bld[int(c._work[i])]
		var link: bool = g._fleet != null and not g._fleet.link(int(hb.road), int(db.road)).is_empty()
		var cs: PackedFloat32Array = mob.costs(i, mins, link)
		var best := INF
		for m in 5:
			best = minf(best, cs[m])
		var w := [0.0, 0.0, 0.0, 0.0, 0.0]
		var tot := 0.0
		for m in 5:
			if cs[m] < INF:
				w[m] = exp(-mob.THETA * (cs[m] - best))
				tot += w[m]
		for m in 5:
			nou[m] += w[m] / tot
	var ecart := 0.0
	var la := []
	for m in 5:
		var a: float = 100.0 * float(anc[m]) / regs.size()
		var b: float = 100.0 * float(nou[m]) / regs.size()
		ecart = maxf(ecart, absf(a - b))
		la.append("%d → %d" % [int(round(a)), int(round(b))])
	var nk := 0
	for i in regs:
		nk += int(int(c._age[i]) == 0)
	check("T-MOB-14 : part modale à ± 10 points de la révision 17 (pied, voiture, bus, 2 roues, taxi)", ecart <= 10.0, "(%s %% ; %d trajets dont %d d'élèves ; %d voitures pour %d ménages motorisés)" % [", ".join(la), regs.size(), nk, mob.cars_total, mob.motorised])

	# --- Vente en Impayé ; budget par voiture.
	var hv := -1
	for h in hh.n:
		if hv < 0 and mob.cars_of_h(h) > 0 and hh.housed(h) and c.hh_has_agents(h):
			hv = h
	if hv >= 0:
		var hid := int(hh.hid[hv])
		var n0: int = mob.cars_of_h(hv)
		mob.cars[hid] = 0
		hh.compute(c)
		var f0 := float(hh.fixed_m[hv])
		mob.cars[hid] = 1
		hh.compute(c)
		var f1 := float(hh.fixed_m[hv])
		check("budget du ménage : 180 € par voiture possédée", absf(f1 - f0 - mob.CAR_MONTH) < 0.5, "(%.0f → %.0f)" % [f0, f1])
		mob.cars[hid] = n0
		var s0 := int(hh.hstate[hv])
		hh.hstate[hv] = hh.HS_IMPAYE
		mob.on_day()
		check("voiture vendue quand le ménage entre en Impayé", mob.cars_of_h(hv) == 0 and mob.sold_month >= 1)
		hh.hstate[hv] = hh.HS_DIFF
		mob._cars_month[hid] = -1
		mob.on_day()
		check("pas d'achat pendant les difficultés", mob.cars_of_h(hv) == 0)
		hh.hstate[hv] = s0
		mob._cars_month[hid] = -1
		mob.on_day()

	# --- Sauvegarde et migration (étape 9).
	var cars0: Dictionary = mob.cars.duplicate()
	var hab0: int = mob.hab.size()
	g._save(6)
	await frames(2)
	await g._load(6)
	await frames(2)
	mob = g._mobility
	var memes := true
	for hid in cars0:
		memes = memes and int(mob.cars.get(hid, 0)) == int(cars0[hid])
	check("sauvegarde : voitures des ménages et modes habituels relus", memes and mob.hab.size() == hab0, "(%d ménages, %d modes habituels)" % [cars0.size(), mob.hab.size()])
	c = g._citizens
	var ia := -1
	for i in c.count:
		if ia < 0 and int(c._age[i]) == 1:
			ia = i
	c._mode[ia] = c.CAR
	mob.load_data({"legacy": true})
	var hida := int(c.hh.hid[c._hh[ia]])
	mob.on_day()
	check("étape 9 : un ménage dont un agent roulait en voiture en garde une", int(mob.cars.get(hida, 0)) >= 1)
	var mig = load("res://bench/save_migrations.gd")
	var sd: Dictionary = g._save_dict()
	sd.erase("mobilite")
	var res: Dictionary = mig.migrate(sd, g._save_ctx())
	check("étape 9 : section « mobilite » posée par la migration", (res.data as Dictionary).has("mobilite") and bool(res.data.mobilite.get("legacy", false)))
	await day()
	check("journée après rechargement sans erreur ; invariants", g._economy.inv03().is_empty())
	print("TEST I-06-01 : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)
