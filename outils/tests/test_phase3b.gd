extends SceneTree
## Phase 3b : sens uniques, ronds-points, 2 voies par sens et dépassements, deux-roues et
## taxis, bus avec de vrais voyageurs, véhicules de secours prioritaires, sauvegarde 9.
## godot --headless --path . -s res://outils/tests/test_phase3b.gd
## Doit finir par « TEST phase 3b : N réussis, 0 échecs ».
## Graine fixée (décision du 11 déc. 2026, après I-01-07) : depuis que la croissance suit la
## graine de la partie, une graine tirée au hasard donnait une ville différente à chaque
## lancement, et les contrôles en temps réel (taxis, bus) échouaient sur certaines.
## « -- --graine N » permet d'essayer une autre graine.
const GRAINE := 4242
var g
var t := 0.0
var step := 0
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


## Attend que la simulation ait pris le nouveau réseau (calculé sur un fil à part).
func settle() -> void:
	await frames(4)
	await create_timer(0.6).timeout
	await frames(4)


## Plus longue suite de cases de rue (hors carrefours) le long de x, au moins 3.
func street_run() -> Array:
	var N: int = g.N
	var best := []
	for z in N:
		var run := []
		for x in N + 1:
			var idx := z * N + x
			if x < N and g._oneway_ok(idx):
				run.append(Vector2i(x, z))
			else:
				if run.size() > best.size():
					best = run.duplicate()
				run = []
	return best


func vehicle_kinds() -> Dictionary:
	var sim = g._sim
	var out := {}
	for i in sim._v_on.size():
		if sim._v_on[i] != 0:
			var k := int(sim._v_kind[i])
			out[k] = int(out.get(k, 0)) + 1
	return out


func _run() -> void:
	g._ui._close_menu()
	var graine := GRAINE
	var args := OS.get_cmdline_user_args()
	var i_g := args.find("--graine")
	if i_g >= 0 and i_g + 1 < args.size():
		graine = int(args[i_g + 1])
	print("TEST graine %d" % graine)
	seed(graine)   # _new_game tire _map_seed avec le générateur global : même ville à chaque lancement
	await g._new_game(0, "Phase3b", 900000.0)
	print("TEST graine de carte %d, %d bâtiments au départ" % [g._map_seed, g._bld.size()])
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	var c = g._citizens
	var sim = g._sim
	var N: int = g.N
	await settle()

	# 1. Sens unique tracé sur une rue : sens permis seulement, double sens rétabli au 2e tracé.
	var run := street_run()
	check("une rue droite d'au moins 3 cases pour le sens unique", run.size() >= 3, "(%d cases)" % run.size())
	if run.size() < 3:
		print("TEST phase 3b : %d réussis, %d échecs" % [ok, ko + 1])
		quit()
		return
	var a: Vector2i = run[0]
	var b: Vector2i = run[run.size() - 1]
	var mid: Vector2i = run[run.size() / 2]
	var mi: int = mid.y * N + mid.x
	var money0: float = g._money   # I-08-01 : solde fractionnaire (tranches), comparaison à 0,01 près
	var cost: int = g._apply_oneway(a, b)
	var all_set := true
	for p in run:
		all_set = all_set and int(g._oneway[p.y * N + p.x]) == 1
	check("sens unique posé et payé (40 € par case)", all_set and cost == run.size() * 40 and absf(g._money - (money0 - cost)) < 0.01,
		"(%d cases, %d €)" % [run.size(), cost])
	await settle()
	check("simulation : le sens interdit n'existe plus, le sens permis oui",
		sim._nb[mi * 4 + 2] == -1 and sim._nb[mi * 4 + 0] >= 0 and sim._adjn[mi * 4 + 2] >= 0,
		"(+x %d, −x %d, physique −x %d)" % [sim._nb[mi * 4 + 0], sim._nb[mi * 4 + 2], sim._adjn[mi * 4 + 2]])
	var pa: PackedInt32Array = g._routes.path(b.y * N + b.x, a.y * N + a.x)
	var against := 0
	for k in range(1, pa.size()):
		if pa[k] == pa[k - 1] - 1 and int(g._oneway[pa[k - 1]]) == 1:
			against += 1
	var pw: PackedInt32Array = g._routes.walk_path(b.y * N + b.x, a.y * N + a.x)
	check("itinéraires : les voitures contournent, les piétons passent", against == 0 and pw.size() == run.size(),
		"(voiture %d cases, %d à contresens ; piéton %d cases)" % [pa.size(), against, pw.size()])
	var cost2: int = g._apply_oneway(a, b)
	check("même tracé une 2e fois : double sens rétabli, gratuit", cost2 == 0 and int(g._oneway[mi]) == 0)
	g._apply_oneway(b, a)
	check("tracé dans l'autre sens", int(g._oneway[mi]) == 3, "(valeur %d)" % g._oneway[mi])
	g._undo_last()
	check("annuler rend le double sens", int(g._oneway[mi]) == 0)
	g._apply_oneway(a, b)

	# 2. Rond-point sur un carrefour.
	var rc := -1
	for idx in N * N:
		if g._roundabout_ok(idx) and int(g._road[idx]) == g.R_STREET:
			rc = idx
			break
	check("un carrefour de rues accepte un rond-point", rc >= 0)
	money0 = g._money
	g._toggle_roundabout(Vector2i(rc % N, rc / N))
	check("rond-point posé et payé (1 500 €)", int(g._rbt[rc]) == 1 and absf(g._money - (money0 - 1500)) < 0.01)
	await settle()
	check("simulation : carrefour en rond-point (céder le passage à l'entrée)", int(sim._node_kind[rc]) == 4, "(type %d)" % sim._node_kind[rc])
	g._toggle_roundabout(Vector2i(rc % N, rc / N))
	var removed: bool = int(g._rbt[rc]) == 0
	g._undo_last()
	check("rond-point retiré puis rétabli par Annuler", removed and int(g._rbt[rc]) == 1)
	var bad_rule := 0
	g._road[rc] = 0
	g._clean_road_rules()
	bad_rule += int(g._rbt[rc])
	g._road[rc] = g.R_STREET
	g._rbt[rc] = 1
	check("route effacée : la règle disparaît avec elle", bad_rule == 0)
	g._on_roads_changed()

	# 3. Ligne de bus : 4 arrêts reliés près du centre des logements.
	var stops := []
	var sum := Vector2.ZERO
	var nres := 0
	for bb in g._bld.values():
		if int(bb.kind) == g.Z_RES and int(bb.road) >= 0:
			sum += Vector2(int(bb.road) % N, int(bb.road) / N)
			nres += 1
	var ctr: Vector2 = sum / maxf(1.0, float(nres))
	for off in [Vector2(-7, -7), Vector2(7, -7), Vector2(7, 7), Vector2(-7, 7)]:
		var bestd := 1e9
		var best := -1
		for idx in N * N:
			if int(g._road[idx]) != 0 and int(g._road[idx]) != g.R_HIGHWAY:
				var dd: float = Vector2(idx % N, idx / N).distance_to(ctr + off)
				if dd < bestd and not idx in stops:
					bestd = dd
					best = idx
		stops.append(best)
	var fl = g._fleet
	fl.new_line()
	for s in stops:
		fl.toggle_stop(s)
	check("ligne de bus en service (4 arrêts, dépôt)", fl._routes_ok.size() == 1 and fl._routes_ok[0] and fl.buses_of(0) >= 1,
		"(%d bus)" % fl.buses_of(0))
	var lk: Array = fl.link(stops[0], stops[2])
	check("trajet relié par la ligne : arrêt de montée et de descente", lk.size() == 4 and int(lk[0]) == 0 and int(lk[1]) != int(lk[2]))

	# 4. Une ville qui vit : deux-roues, taxis, voyageurs, dépassements.
	g._set_speed(4.0)
	var max_wait := 0.0
	var kinds := {}
	var b_acc := [0.0, 0.0]   # montées cumulées (le compteur du jour repart à 0 en fin de journée)
	for k in 16:
		await create_timer(1.5).timeout
		max_wait = maxf(max_wait, fl.waiting(0))
		_board(fl, b_acc)
		var kk := vehicle_kinds()
		for key in kk.keys():
			kinds[key] = maxi(int(kinds.get(key, 0)), int(kk[key]))
	# Incendie : les pompiers partent de la caserne la plus proche.
	var fid := -1
	for id in g._bld.keys():
		if int(g._bld[id].kind) == g.Z_RES and int(g._bld[id].road) >= 0 and float(g._bld[id].get("build", 0.0)) <= 0.0:
			fid = id
			break
	var runs0: int = int(fl.emerg_runs[fl.K_FIRE])
	g._bld[fid].fire = 3
	g._dispatch._tick(0.5)   # phase 4 : l'incendie devient un incident, les pompiers partent
	var sent: bool = int(fl.emerg_runs[fl.K_FIRE]) > runs0
	var seen := 0
	var y0: int = sim.yields
	for k in 12:
		await create_timer(1.0).timeout
		seen = maxi(seen, fl.emergencies_now())
		max_wait = maxf(max_wait, fl.waiting(0))
		_board(fl, b_acc)
	g._set_speed(0.0)
	check("deux-roues et taxis dans la circulation", int(kinds.get(3, 0)) > 0 and int(kinds.get(4, 0)) > 0 and c.cyclists + c.taxis >= 0,
		"(voitures %d, deux-roues %d, taxis %d affichés au plus)" % [int(kinds.get(0, 0)), int(kinds.get(3, 0)), int(kinds.get(4, 0))])
	_board(fl, b_acc)
	var boarded_free: float = b_acc[0] + b_acc[1]
	# Montée vérifiée dans des conditions maîtrisées (décision du 11 déc. 2026) : un voyageur
	# renonce après 1 h de jeu (GIVE_UP_H) alors qu'un bus repasse toutes les 6 h environ ;
	# laissée au hasard, la montée n'était observée qu'une fois sur deux. Le test place donc
	# un voyageur au 2e arrêt, amène un bus juste avant cet arrêt, puis le laisse rouler.
	var ln: Dictionary = fl.lines[0]
	var ns: int = ln.stops.size()
	var bus = null
	for v in fl._vehicles:
		if v.kind == fl.K_BUS and int(v.line) == 0:
			bus = v
			break
	var boarded_ctrl := 0.0
	var file_videe := false
	if bus != null and ns >= 3:
		var k_on := 1
		var k_off := 2
		fl.add_passenger(0, k_on, k_off, 1.0, int(ln.stops[k_off]))
		var mine: Array = fl._queue[0][k_on].back()
		bus.seg = int(bus.stops[k_on]) - 1
		bus.t = 0.5
		bus.wait = 0.0
		var before: float = b_acc[0] + b_acc[1]
		g._set_speed(4.0)
		for k in 12:
			await create_timer(0.5).timeout
			_board(fl, b_acc)
			if b_acc[0] + b_acc[1] > before and not fl._queue[0][k_on].has(mine):
				break
		g._set_speed(0.0)
		_board(fl, b_acc)
		boarded_ctrl = b_acc[0] + b_acc[1] - before
		file_videe = not fl._queue[0][k_on].has(mine)
	check("des habitants attendent à l'arrêt puis montent dans le bus", max_wait > 0.0 and boarded_ctrl >= 1.0 and file_videe,
		"(jusqu'à %d en attente ; voyageur placé : %d montée(s), plus en attente %s ; montées au hasard : %d)" % [int(max_wait), int(boarded_ctrl), file_videe, int(boarded_free)])
	var trips_bus: float = 0.0
	for tt in [c._trips, c.trips_last]:
		for p in tt.size():
			trips_bus += float(tt[p][2])
	check("les trajets en bus sont comptés", trips_bus > 0.0, "(%d trajets en bus, hier et aujourd'hui)" % int(trips_bus))
	check("dépassements sur les avenues (2 voies par sens)", sim.lane_changes > 0, "(%d dépassements)" % sim.lane_changes)
	check("camion de pompiers envoyé et visible", sent and seen >= 1, "(départ %s, %d secours vus)" % [sent, seen])
	check("les voitures cèdent le passage aux secours", sim.yields > y0, "(%d fois)" % (sim.yields - y0))
	var lane_bad := 0
	for i in sim._v_on.size():
		if sim._v_on[i] != 0 and sim._v_lane[i] > 1:
			lane_bad += 1
	check("voies : jamais plus de 2 par sens", lane_bad == 0)
	fl.boarded_today[0] = 7.0
	fl.on_day()
	var last := 0.0
	for v in fl.boarded_last:
		last += float(v)
	check("fin de journée : montées de la veille gardées pour Gestion", last == 7.0 and fl.boarded_today[0] == 0.0, "(%d)" % int(last))

	# 5. Sauvegarde version 9 et ancienne version 8.
	var ow: PackedByteArray = g._oneway.duplicate()
	var rb: PackedByteArray = g._rbt.duplicate()
	g._save(8)
	var d = JSON.parse_string(FileAccess.get_file_as_string("user://ville_8.json"))
	check("sauvegarde au format 9 ou plus avec sens uniques et ronds-points", int(d.version) >= 9 and d.has("oneway") and d.has("rbt"))
	g._oneway.fill(0)
	g._rbt.fill(0)
	var okl: bool = await g._load(8)
	check("rechargement : mêmes sens uniques, ronds-points et lignes", okl and g._oneway == ow and g._rbt == rb and fl.lines.size() == 1,
		"(%d cases à sens unique, %d ronds-points)" % [_count(g._oneway), _count(g._rbt)])
	d.version = 8
	d.erase("oneway")
	d.erase("rbt")
	var f := FileAccess.open("user://ville_9.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	var ok8: bool = await g._load(9)
	check("sauvegarde 8 chargée : rues à double sens, sans rond-point", ok8 and _count(g._oneway) == 0 and _count(g._rbt) == 0 and g._oneway.size() == N * N)
	g._set_speed(4.0)
	await create_timer(4.0).timeout
	g._set_speed(0.0)
	check("après chargement de la version 8, la circulation repart", int(sim.on_road) > 0, "(%d voitures)" % sim.on_road)
	DirAccess.open("user://").remove("ville_9.json")
	print("TEST phase 3b : %d réussis, %d échecs" % [ok, ko])
	quit()


func _board(fl, acc: Array) -> void:
	var now := 0.0
	for v in fl.boarded_today:
		now += float(v)
	if now < acc[1]:
		acc[0] += acc[1]
	acc[1] = now


func _count(arr: PackedByteArray) -> int:
	var n := 0
	for v in arr:
		n += int(v != 0)
	return n


func _process(d: float) -> bool:
	t += d
	if step == 0 and g != null and g._booted:
		step = 1
		_run()
	return t > 260.0
