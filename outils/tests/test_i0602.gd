extends SceneTree
## Intervention I-06-02 : lignes de bus — tarif, nombre de bus, correspondance, ponctualité
## (09 §8 ; 05_05 §C.5 ; P5.5-D3).
##
## - nombre de bus par ligne (1 à 8), borné par MAX_BUSES et les conducteurs des dépôts ;
## - tarif par ligne, abonnement (30 × tarif, 40 € au plus), recettes au grand livre
##   (« transport », × ECHELLE_EUROS) ;
## - T-OBL-10 / T-MOB-02 : une ligne nouvelle baisse le coût généralisé des ménages sans voiture
##   qu'elle dessert et augmente la part du bus sur ces trajets, pas ailleurs ;
## - T-MOB-03 : gratuité et 8 bus → part de la voiture en baisse (en espérance) ;
## - T-MOB-08 : deux lignes seulement → liaison avec une correspondance, voyageur transféré ;
## - T-MOB-09 : ligne surchargée → part des passages à l'heure en baisse ;
## - sauvegarde et première migration (tarif de 1,50 € posé, message).
##     godot --headless --path . -s res://outils/tests/test_i0602.gd

var g
var t := 0.0
var started := false
var ok := 0
var ko := 0
var N := 64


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


## Case de route la plus proche du point (hors autoroute et hors liste).
func road_near(p: Vector2, sauf: Array) -> int:
	var bestd := 1e9
	var best := -1
	for idx in N * N:
		if int(g._road[idx]) != 0 and int(g._road[idx]) != g.R_HIGHWAY and not idx in sauf:
			var dd: float = Vector2(idx % N, idx / N).distance_to(p)
			if dd < bestd:
				bestd = dd
				best = idx
	return best


func logsum(cs: PackedFloat32Array, theta: float) -> float:
	var best := INF
	for m in 5:
		best = minf(best, cs[m])
	var s := 0.0
	for m in 5:
		if cs[m] < INF:
			s += exp(-theta * (cs[m] - best))
	return best - log(s) / theta


func probs(cs: PackedFloat32Array, theta: float) -> Array:
	var best := INF
	for m in 5:
		best = minf(best, cs[m])
	var w := [0.0, 0.0, 0.0, 0.0, 0.0]
	var tot := 0.0
	for m in 5:
		if cs[m] < INF:
			w[m] = exp(-theta * (cs[m] - best))
			tot += w[m]
	for m in 5:
		w[m] = w[m] / maxf(1e-9, tot)
	return w


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	await g._new_game(0, "Lignes", 900000.0)
	N = g.N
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
	var mob = g._mobility
	var fl = g._fleet
	for hid in mob._cars_month.keys():
		mob._cars_month[hid] = -1
	mob.on_day()

	# --- Ligne 1 : quatre arrêts autour du centre des logements.
	var sum := Vector2.ZERO
	var nres := 0
	for bb in g._bld.values():
		if int(bb.kind) == g.Z_RES and int(bb.road) >= 0:
			sum += Vector2(int(bb.road) % N, int(bb.road) / N)
			nres += 1
	var ctr: Vector2 = sum / maxf(1.0, float(nres))
	var st1 := []
	for off in [Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)]:
		st1.append(road_near(ctr + off, st1))

	# Personnes desservies (logement et destination près de deux arrêts différents) : coûts
	# avant la ligne.
	var paires := []
	for i in c.count:
		if int(c._age[i]) != 1:
			continue
		var hb = g._bld.get(int(c._home[i]))
		if hb == null or int(hb.road) < 0:
			continue
		paires.append(i)
	var dest_cell: int = st1[2]
	var dest := -1
	var bd := 1 << 30
	for id in g._bld.keys():
		var b: Dictionary = g._bld[id]
		if int(b.kind) != g.Z_RES and int(b.kind) < g.S_POWER and int(b.road) >= 0:
			var dd: int = absi(int(b.road) % N - dest_cell % N) + absi(int(b.road) / N - dest_cell / N)
			if dd < bd:
				bd = dd
				dest = id
	var avant := {}
	for i in paires:
		avant[i] = mob.costs(i, 14.0, [])
	fl.new_line()
	for s in st1:
		fl.toggle_stop(s)
	await frames(1)
	var l0: Dictionary = fl.lines[0]
	check("ligne en service ; nombre de bus de l'ancienne formule et tarif de 1,50 € posés", fl._routes_ok[0] and int(l0.get("buses", 0)) >= 1 and absf(float(l0.fare) - 1.5) < 1e-6 and fl.buses_of(0) == int(l0.buses),
		"(%d bus)" % fl.buses_of(0))
	fl.set_buses(0, 4)
	check("nombre de bus réglé : 4 → 4 bus sur la ligne", fl.buses_of(0) == 4)
	fl.set_buses(0, 12)
	check("nombre de bus borné à 8", int(fl.lines[0].buses) == 8 and fl.buses_of(0) == 8)
	fl.set_buses(0, 4)

	# Conducteurs : dépôt sans personnel → aucun bus.
	var dep := {}
	for f in g._economy.firms.values():
		if bool(f.get("pub", false)) and int(f.kind) == g.S_BUS and dep.is_empty():
			dep = f
	if not dep.is_empty():
		var h0: Array = (dep.held as Array).duplicate()
		var e0: Array = (dep.ext as Array).duplicate()
		dep.held = [0, 0, 0]
		dep.ext = [0, 0, 0]
		var autres := 0
		for b in g._bld.values():
			autres += int(int(b.kind) == g.S_BUS)
		fl.rebuild()
		check("bus bornés par les conducteurs du dépôt (dépôt sans personnel)", autres > 1 or (fl.buses_of(0) == 0 and fl.buses_capped), "(%d dépôts, %d bus)" % [autres, fl.buses_of(0)])
		dep.held = h0
		dep.ext = e0
		fl.rebuild()

	# Tarif et abonnement.
	fl.set_fare(0, 0.0)
	var p0: float = fl.trip_price(0)
	fl.set_fare(0, 1.5)
	var p15: float = fl.trip_price(0)
	fl.set_fare(0, 1.0)
	var p10: float = fl.trip_price(0)
	fl.set_fare(0, 1.5)
	check("tarif : gratuité, abonnement 30 × tarif plafonné à 40 € (prix par trajet)", p0 == 0.0 and absf(p15 - 40.0 / 30.0) < 1e-6 and absf(p10 - 1.0) < 1e-6,
		"(%.2f / %.2f / %.2f €)" % [p0, p15, p10])

	# --- T-OBL-10 / T-MOB-02 : coûts et parts, desservis contre non desservis.
	var dbd = g._bld[dest]
	var n_serv := 0
	var baisse := 0.0
	var bus_serv := 0.0
	var bus_hors := 0.0
	var n_hors := 0
	var sans_voiture := 0
	for i in paires:
		var hb = g._bld[int(c._home[i])]
		var lk: Array = fl.link(int(hb.road), int(dbd.road))
		var cs: PackedFloat32Array = mob.costs(i, 14.0, lk)
		var pa: Array = probs(avant[i], mob.THETA)
		var pb: Array = probs(cs, mob.THETA)
		if lk.is_empty():
			n_hors += 1
			bus_hors += absf(float(pb[2]) - float(pa[2]))
			continue
		n_serv += 1
		bus_serv += float(pb[2]) - float(pa[2])
		if mob.cars_of_h(c._hh[i]) == 0:
			sans_voiture += 1
			baisse += logsum(avant[i], mob.THETA) - logsum(cs, mob.THETA)
	check("T-MOB-02 / T-OBL-10 : coût généralisé moyen en baisse pour les ménages sans voiture desservis", sans_voiture > 0 and baisse / sans_voiture > 0.0,
		"(%d personnes sans voiture desservies, − %.1f min en moyenne)" % [sans_voiture, baisse / maxf(1.0, sans_voiture)])
	check("T-OBL-10 : part du bus en hausse sur les paires desservies, inchangée ailleurs (± 2 points)", n_serv > 0 and bus_serv / n_serv > 0.0 and (n_hors == 0 or bus_hors / n_hors <= 0.02),
		"(desservies %d : + %.1f points ; ailleurs %d : %.2f points)" % [n_serv, 100.0 * bus_serv / maxf(1.0, n_serv), n_hors, 100.0 * bus_hors / maxf(1.0, n_hors)])

	# --- T-MOB-03 : gratuité et 8 bus → moins de voiture.
	var car_a := 0.0
	var car_b := 0.0
	var serv := []
	for i in paires:
		var hb = g._bld[int(c._home[i])]
		if not fl.link(int(hb.road), int(dbd.road)).is_empty():
			serv.append(i)
	fl.set_buses(0, 1)
	for i in serv:
		var hb = g._bld[int(c._home[i])]
		car_a += float(probs(mob.costs(i, 14.0, fl.link(int(hb.road), int(dbd.road))), mob.THETA)[1])
	fl.set_buses(0, 8)
	fl.set_fare(0, 0.0)
	for i in serv:
		var hb = g._bld[int(c._home[i])]
		car_b += float(probs(mob.costs(i, 14.0, fl.link(int(hb.road), int(dbd.road))), mob.THETA)[1])
	check("T-MOB-03 : gratuité et 8 bus → part de la voiture en baisse (desservis)", serv.size() > 0 and car_b < car_a,
		"(%.1f %% → %.1f %% sur %d personnes)" % [100.0 * car_a / maxf(1.0, serv.size()), 100.0 * car_b / maxf(1.0, serv.size()), serv.size()])
	fl.set_buses(0, 4)
	fl.set_fare(0, 1.5)

	# --- Recettes : une montée, puis la fin de journée.
	var bus = null
	for v in fl._vehicles:
		if v.kind == fl.K_BUS and int(v.line) == 0 and bus == null:
			bus = v
	fl.fares_today = 0.0
	fl.add_passenger(0, 1, 2, 10.0, int(st1[2]))
	bus.n = 0.0
	bus.load = {}
	fl._serve_stop(bus, 1)
	var attendu: float = 10.0 * fl.trip_price(0)
	var lg0: float = float(g._ledger.month.get("transport", 0.0))
	var fj: float = fl.fares_today
	fl.on_day()
	var lg1: float = float(g._ledger.month.get("transport", 0.0))
	check("recettes : montée × prix du trajet, encaissées au grand livre « transport » × ECHELLE_EUROS", absf(fj - attendu) < 1e-4 and absf((lg1 - lg0) - attendu * g._ledger.ECHELLE_EUROS) < 1e-6,
		"(%.2f € réels ; grand livre + %.4f)" % [fj, lg1 - lg0])

	# --- T-MOB-08 : deuxième ligne, correspondance.
	var far := []
	var c2: int = st1[2]
	var dir := Vector2(c2 % N, c2 / N) - ctr
	for k in 3:
		far.append(road_near(Vector2(c2 % N, c2 / N) + dir.normalized() * (6.0 + 6.0 * k) + Vector2(0, 2 * k), st1 + far))
	fl.new_line()
	fl.toggle_stop(c2)
	for s in far:
		fl.toggle_stop(s)
	await frames(1)
	var o: int = st1[0]
	var d2: int = far[2]
	var lk2: Array = fl.link(o, d2)
	check("T-MOB-08 : A et B reliés seulement par deux lignes → liaison avec une correspondance", fl._routes_ok.size() == 2 and fl._routes_ok[1] and lk2.size() == 7 and int(lk2[0]) == 0 and int(lk2[4]) == 1,
		"(liaison %s)" % str(lk2))
	if lk2.size() == 7:
		var avant_q: float = fl.waiting(1)
		fl.add_passenger(0, int(lk2[1]), int(lk2[2]), 3.0, d2, lk2.slice(4, 7))
		bus.n = 0.0
		bus.load = {}
		fl._serve_stop(bus, int(lk2[1]))
		fl._serve_stop(bus, int(lk2[2]))
		check("correspondance : le voyageur descend et attend la seconde ligne (un seul tarif)", fl.waiting(1) - avant_q >= 3.0 and fl.transfers_today >= 3.0)
		var cs1: PackedFloat32Array = mob.costs(paires[0], 14.0, lk2)
		var cs0: PackedFloat32Array = mob.costs(paires[0], 14.0, lk2.slice(0, 4))
		check("correspondance : pénalité de 5 minutes et attente de la seconde ligne dans le coût du bus", cs1[2] - cs0[2] >= fl.XFER_MIN - 0.01, "(+ %.1f min)" % (cs1[2] - cs0[2]))

	# --- T-MOB-09 : ponctualité, ligne vide contre surchargée (un tour simulé).
	var ph := []
	for charge in [0.0, 70.0]:
		fl.passes_today[0] = 0
		fl.ontime_today[0] = 0
		bus.n = 0.0
		bus.load = {}
		var t0 := float(g._time)
		var now := t0
		var nst: int = fl.lines[0].stops.size()
		var theo: PackedFloat32Array = fl._theo[0]
		var dwell := 0.0
		for k in nst:
			if charge > 0.0:
				fl.add_passenger(0, k, (k + 1) % nst, charge, 0)
			now = t0 + (float(theo[k]) - k * fl.DWELL_MIN) + dwell
			g._time = now
			dwell += fl._serve_stop(bus, k)
		ph.append(float(fl.ontime_today[0]) / maxf(1.0, float(fl.passes_today[0])))
		g._time = t0
	check("T-MOB-09 : ligne surchargée → part des passages à l'heure en baisse", float(ph[1]) < float(ph[0]), "(%d %% → %d %%)" % [int(ph[0] * 100.0), int(ph[1] * 100.0)])

	# --- Sauvegarde et première migration.
	fl.set_buses(0, 5)
	fl.set_fare(0, 0.5)
	g._save(6)
	await frames(2)
	await g._load(6)
	await frames(2)
	fl = g._fleet
	check("sauvegarde : bus et tarif de chaque ligne relus", fl.lines.size() == 2 and int(fl.lines[0].buses) == 5 and absf(float(fl.lines[0].fare) - 0.5) < 1e-6 and not fl.fare_notice)
	var old := []
	for l in fl.save_data():
		old.append({"stops": l.stops, "c": l.c})
	fl.load_data(old)
	check("première migration : tarif de 1,50 € posé et message prévu ; nombre de bus de l'ancienne formule", fl.fare_notice and absf(float(fl.lines[0].fare) - 1.5) < 1e-6 and int(fl.lines[0].get("buses", 0)) >= 1)
	await day()
	check("journée après rechargement sans erreur ; invariants", g._economy.inv03().is_empty())
	print("TEST I-06-02 : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)
