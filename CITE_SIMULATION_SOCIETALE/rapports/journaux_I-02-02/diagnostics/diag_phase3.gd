extends SceneTree
## Phase 3a : lieu de travail, école et sorties de chaque habitant, voitures de A à B avec
## carrefours (feux, stops, priorité à droite), stationnement compté et bâtiment Parking,
## piétons qui marchent vers leur destination, sauvegarde version 8.
## godot --headless --path . -s res://outils/tests/test_phase3.gd
## Doit finir par « TEST phase 3a : N réussis, 0 échecs ».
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


## Employeurs et écoles : compteurs exacts, jamais plus de places que prévu (marge de 10 %).
func work_invariants(label: String) -> void:
	var c = g._citizens
	c._scan_dest()
	var per := {}
	var bad_kind := 0
	for i in c.count:
		var w: int = c._work[i]
		if w < 0:
			continue
		per[w] = int(per.get(w, 0)) + 1
		var b = g._bld.get(w)
		if b == null:
			bad_kind += 1
		elif c._age[i] == 0 and int(b.kind) != g.S_SCHOOL:
			bad_kind += 1
		elif c._age[i] == 1 and (int(b.kind) < g.Z_COM or int(b.kind) > g.Z_AGRI):
			bad_kind += 1
	var mism := 0
	var over := 0
	for id in per.keys():
		if int(c._work_n.get(id, 0)) != int(per[id]):
			mism += 1
		if int(per[id]) > int(ceil(c._slots(id) * 1.1)) + 1:
			over += 1
	for id in c._work_n.keys():
		if not per.has(id):
			mism += 1
	var total := 0
	for v in per.values():
		total += int(v)
	for id in per.keys():
		if int(per[id]) > int(ceil(c._slots(id) * 1.1)) + 1:
			var bb = g._bld.get(id)
			print("DIAG %s trop plein : id %d genre %d affectés %d postes %.2f slots %d part %.4f act %.3f | count %d n_pers %d grp_total %d grp_adults %d ind_adults %d ind_emp %d jobs %d" % [label, id, int(bb.kind), int(per[id]), float(c._posts.get(id, 0.0)), c._slots(id), c._ind_share, g._economy.activity(bb) if g._economy else 1.0, c.count, c.n_pers, c.grp_total, c.grp_adults, c.ind_adults, c.ind_employed, g._jobs])
	check(label + " : employeurs et écoles cohérents", bad_kind == 0 and mism == 0 and over == 0 and total == int(c.work_assigned),
		"(%d affectés, %d mauvais types, %d compteurs faux, %d bâtiments trop pleins)" % [total, bad_kind, mism, over])


func frames(n: int) -> void:
	for k in n:
		await process_frame


func _run() -> void:
	g._ui._close_menu()
	await g._new_game(0, "Phase3", 900000.0)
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
	g._set_speed(4.0)
	await create_timer(12.0).timeout

	# 1. Lieux de travail et écoles.
	var adults := 0
	var emp := 0
	var emp_w := 0
	var kids := 0
	var kids_s := 0
	for i in c.count:
		if c._age[i] == 1:
			adults += 1
			if c._job[i] == 1:
				emp += 1
				emp_w += int(c._work[i] >= 0)
		elif c._age[i] == 0:
			kids += 1
			kids_s += int(c._work[i] >= 0)
	check("chaque actif employé a un employeur", emp > 0 and emp_w >= int(emp * 0.97), "(%d / %d actifs employés, %d adultes)" % [emp_w, emp, adults])
	check("des enfants ont une école (si la ville en a)", c._school_ids.is_empty() or kids_s > 0,
		"(%d / %d enfants, %d écoles)" % [kids_s, kids, c._school_ids.size()])
	work_invariants("après 12 s")

	# 2. Durée réelle des trajets (itinéraire sur les routes, pas un rayon).
	var cm_ok := 0
	var cm_n := 0
	for i in c.count:
		if c._work[i] >= 0 and c._cmin[i] >= 0.0:
			cm_n += 1
			var exp: float = c._minutes_to(c._home[i], c._work[i])
			if absf(exp - c._cmin[i]) < 0.5 or c._cmin[i] >= 5.0:
				cm_ok += 1
	g._set_speed(0.0)
	c.on_day()
	await frames(3)
	var hc_n: int = c.home_commute.size()
	var hc_bad := 0
	for v in c.home_commute.values():
		if float(v) < 5.0 or float(v) > 60.0:
			hc_bad += 1
	check("durées de trajet calculées par logement (5 à 60 min)", cm_n > 0 and cm_ok == cm_n and hc_n > 0 and hc_bad == 0,
		"(%d agents, %d logements, %d hors bornes)" % [cm_n, hc_n, hc_bad])

	# 3. Trajets avec motif (la veille) et voitures qui roulent puis se garent.
	g._set_speed(4.0)
	await create_timer(16.0).timeout
	g._set_speed(0.0)
	c.on_day()
	await frames(3)
	var tl: Array = c.trips_last
	var sums := []
	for p in tl.size():
		sums.append(float(tl[p][0]) + float(tl[p][1]) + float(tl[p][2]))
	check("trajets comptés par motif (travail, courses ou loisirs, retours)", sums[c.P_WORK] > 0.0 and sums[c.P_SHOP] + sums[c.P_LEISURE] > 0.0 and sums[c.P_HOME] > 0.0,
		"(travail %d, école %d, courses %d, loisirs %d, retours %d)" % [sums[0], sums[1], sums[2], sums[3], sums[4]])
	check("voitures de la simulation en mode trajets, arrivées et garées", sim.trip_mode and sim.arrived > 0 and sim.arrived_by_purpose[c.P_WORK] + sim.arrived_by_purpose[c.P_HOME] > 0,
		"(%d en circulation, %d arrivées, cible %d, file %d)" % [sim.on_road, sim.arrived, sim.active_target, sim.queued_trips()])

	# 4. Carrefours : type d'après les routes qui s'y rejoignent.
	var kinds := [0, 0, 0, 0]
	var wrong := 0
	for node in sim._nodes:
		var deg := 0
		var bx := false
		var bz := false
		for d in 4:
			var nbr: int = sim._nb[node * 4 + d]
			if nbr >= 0:
				deg += 1
				if sim.road_mask.size() == sim._nodes and sim.road_mask[nbr] >= 2:
					if d % 2 == 0:
						bx = true
					else:
						bz = true
		var want := 0
		if deg >= 3:
			want = 1 if bx and bz else (2 if bx or bz else 3)
		if int(sim._node_kind[node]) != want:
			wrong += 1
		kinds[int(sim._node_kind[node])] += 1
	check("carrefours : feux (avenues), stops (rue → avenue) et priorité à droite (rues)", wrong == 0 and kinds[1] > 0 and kinds[2] > 0 and kinds[3] > 0,
		"(feux %d, stops %d, priorité à droite %d, faux %d)" % [kinds[1], kinds[2], kinds[3], wrong])

	# 5. Une seule direction à la fois dans un carrefour (relevé sur 240 images).
	g._set_speed(4.0)
	var clash := 0
	var samples := 0
	var waits := 0.0
	for k in 240:
		await process_frame
		if sim._task_id >= 0:
			continue
		samples += 1
		waits += float(sim.stat_junction_wait)
		var st: float = sim._sim_time
		for node in sim._nodes:
			if sim._jbusy[node * 2] > st and sim._jbusy[node * 2 + 1] > st:
				clash += 1
	check("carrefours : jamais deux axes engagés en même temps", samples > 0 and clash == 0, "(%d relevés, %d conflits)" % [samples, clash])
	check("des voitures attendent aux carrefours, sans blocage général", waits / maxf(1, samples) > 0.0 and waits / maxf(1, samples) < 0.6,
		"(%d %% à l'arrêt à un carrefour en moyenne)" % int(100.0 * waits / maxf(1, samples)))
	g._set_speed(0.0)

	# 6. Stationnement : place dans le bâtiment, sinon parking public proche, sinon recherche.
	# Un emplacement libre (sinon en démolissant) à moins de PARK_RADIUS cases d'un commerce.
	var com := -1
	var lot := -1
	var spot := Vector2i(-1, -1)
	for pass_n in 2:
		for id in c._job_ids:
			if spot.x >= 0:
				break
			var cb: Dictionary = g._bld[id]
			if int(cb.kind) != g.Z_COM:
				continue
			for dz in range(-c.PARK_RADIUS + 1, c.PARK_RADIUS):
				for dx in range(-c.PARK_RADIUS + 1, c.PARK_RADIUS - 1):
					var o := Vector2i(int(cb.x) + dx, int(cb.z) + dz)
					if spot.x >= 0 or absi(dx) + absi(dz) > c.PARK_RADIUS - 1 or o.x < 1 or o.y < 1 or o.x > g.N - 3 or o.y > g.N - 2:
						continue
					if not g._service_spot_ok(o, Vector2i(2, 1)):
						continue
					var vic: Array = g._service_victims(o, Vector2i(2, 1))
					if (pass_n == 0 and vic.is_empty()) or (pass_n == 1 and not vic.has(id)):
						spot = o
						com = id
	if spot.x >= 0:
		g._svc_type = g.S_PARKING
		g._place_service(spot)
		for id in g._bld.keys():
			if int(g._bld[id].kind) == g.S_PARKING:
				lot = id
		c._scan_dest()
	check("bâtiment Parking construit près d'un commerce (150 places)", lot >= 0 and int(c.park_cap(lot)) == 150 and c._lot_ids.has(lot),
		"(commerce %d, parking %d, %d parkings)" % [com, lot, c._lot_ids.size()])
	if com >= 0 and lot >= 0:
		var a := -1
		for i in c.count:
			if c._age[i] == 1 and c._park[i] < 0:
				a = i
				break
		var cap: float = c.park_cap(com)
		var keep: float = c.park_used(com)
		var keep_lot: float = c.park_used(lot)
		c._park_n[com] = cap - 0.5   # il reste une demi-place : la voiture ne rentre pas
		var p1: int = c._reserve_park(a, com, 1.0)
		var in_lot: bool = p1 == lot and absf(c.park_used(lot) - keep_lot - 1.0) < 0.01
		c._release_park(a)
		c._park_n[com] = cap - 0.5
		c._park_n[lot] = 150.0
		var pk2: float = float(c._pk[2])
		var p2: int = c._reserve_park(a, com, 1.0)
		var failed: bool = p2 == -1 and float(c._pk[2]) - pk2 > 0.99 and c._park[a] == -1
		c._park_n.erase(com)
		var p3: int = c._reserve_park(a, com, 1.0)
		var in_bld: bool = p3 == com and absf(c.park_used(com) - 1.0) < 0.01
		c._release_park(a)
		check("stationnement : bâtiment, puis parking public, puis recherche d'une place", in_lot and failed and in_bld and c.park_used(com) < 0.01,
			"(parking %s, complet %s, bâtiment %s)" % [in_lot, failed, in_bld])
		c._park_n[com] = keep
		c._park_n[lot] = keep_lot
	# Les places occupées ne dépassent jamais la capacité (marge d'une voiture « groupe »).
	var overfull := 0
	for id in c._park_n.keys():
		if float(c._park_n[id]) > c.park_cap(id) + 4.0:
			overfull += 1
	check("aucun bâtiment n'a plus de voitures garées que de places", overfull == 0, "(%d bâtiments, %d trop pleins)" % [c._park_n.size(), overfull])

	# 7. Piétons avec destination : itinéraires faits de rues voisines.
	var peds = g._peds
	g._set_speed(4.0)
	await create_timer(6.0).timeout
	g._set_speed(0.0)
	var walking := 0
	var bad_path := 0
	for i in peds._count:
		if peds._trip[i] != 1:
			continue
		walking += 1
		var path: PackedInt32Array = peds._path[i]
		for k in range(1, path.size()):
			var a0: int = path[k - 1]
			var a1: int = path[k]
			var adj: bool = absi(a0 - a1) == g.N or (absi(a0 - a1) == 1 and a0 / g.N == a1 / g.N)
			if not adj or int(g._road[a1]) == 0:
				bad_path += 1
	check("piétons qui marchent vers une destination, par les rues", walking + peds.arrivals > 0 and bad_path == 0,
		"(%d en marche, %d arrivés, %d attentes au feu, %d pas faux)" % [walking, peds.arrivals, peds.crossings_waited, bad_path])

	# 8. Sauvegarde version 8 : employeur et école de chaque habitant suivi.
	work_invariants("avant sauvegarde")
	var by_pos := {}
	for i in c.count:
		if c._work[i] >= 0:
			var b: Dictionary = g._bld[c._work[i]]
			var key := "%d,%d" % [b.x, b.z]
			by_pos[key] = int(by_pos.get(key, 0)) + 1
	var assigned: int = c.work_assigned
	g._save(8)
	var d = JSON.parse_string(FileAccess.get_file_as_string("user://ville_8.json"))
	check("sauvegarde au format 8 ou plus avec les employeurs", int(d.version) >= 8 and d.people.has("work"))
	var okl: bool = await g._load(8)
	var back := {}
	for i in c.count:
		if c._work[i] >= 0:
			var b: Dictionary = g._bld[c._work[i]]
			var key := "%d,%d" % [b.x, b.z]
			back[key] = int(back.get(key, 0)) + 1
	check("rechargement : mêmes employeurs et écoles", okl and int(c.work_assigned) == assigned and back == by_pos,
		"(%d / %d affectés, %d / %d bâtiments)" % [c.work_assigned, assigned, back.size(), by_pos.size()])
	work_invariants("après rechargement")

	# 9. Ancienne sauvegarde (version 7, sans employeurs) : elle se charge et les employeurs
	# sont redonnés peu à peu.
	d.version = 7
	d.people.erase("work")
	var f := FileAccess.open("user://ville_9.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	var ok7: bool = await g._load(9)
	var w0: int = c.work_assigned
	g._set_speed(4.0)
	await create_timer(6.0).timeout
	g._set_speed(0.0)
	check("sauvegarde 7 chargée, employeurs redonnés", ok7 and w0 == 0 and int(c.work_assigned) > assigned / 2,
		"(au chargement %d, après 6 s %d)" % [w0, c.work_assigned])
	work_invariants("après chargement de la version 7")
	var rm_err := DirAccess.open("user://").remove("ville_9.json")
	if rm_err != OK:
		print("TEST (fichier ville_9.json non supprimé : erreur %d)" % rm_err)

	# 10. Coûts.
	var t0 := Time.get_ticks_usec()
	c.on_day()
	var t_day: float = (Time.get_ticks_usec() - t0) / 1000.0
	t0 = Time.get_ticks_usec()
	c._scan_dest()
	c._check_work()
	var t_next: float = (Time.get_ticks_usec() - t0) / 1000.0
	print("TEST coût quotidien : habitants %.2f ms, puis destinations et employeurs %.2f ms (image suivante) ; itinéraires calculés %d" % [t_day, t_next, g._routes.fields_made])
	print("TEST phase 3a : %d réussis, %d échecs" % [ok, ko])
	quit()


func _process(d: float) -> bool:
	t += d
	if step == 0 and g != null and g._booted:
		step = 1
		_run()
	return t > 260.0
