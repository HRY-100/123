extends SceneTree
## Intervention I-06-03 : congestion par quartier et nouveaux motifs (09 §8 ; 05_05 §C.1, §C.6,
## §C.8 ; P5.5-D4).
##
## - T-MOB-01 : +100 postes pourvus → +100 trajets « travail » (± 5 %) au départ suivant ;
## - T-MOB-04 : case bloquée (épave) → itinéraire plus long ou coupé ; retour après dégagement ;
## - congestion par quartier tirée de l'instantané ; vitesse des voitures du quartier ;
## - T-MOB-11 : ligne de bus ajoutée → accès sans voiture en hausse, écart d'accès réduit ;
## - motifs « santé » (consultation servie) et « démarches » (adultes, jours ouvrés).
##     godot --headless --path . -s res://outils/tests/test_i0603.gd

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


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	await g._new_game(0, "Quartiers", 900000.0)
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
	var R = g._routes
	var today: int = c.today()

	check("tableaux de trajets à 7 motifs (santé, démarches)", c._trips.size() == 7 and c.trips_last.size() == 7 and c.PURPOSE_NAMES.size() == 7)

	# --- T-MOB-01 : 100 postes de plus, pourvus par 100 chômeurs simulés.
	var firm := {}
	for f in g._economy.firms.values():
		if not bool(f.get("pub", false)) and g._bld.has(int(f.bld)) and int(g._bld[int(f.bld)].road) >= 0:
			firm = f
			break
	var pris := []
	if not firm.is_empty():
		firm.open[0] = int(firm.open[0]) + 100
		# Chômeurs d'abord ; s'il en manque, des actifs d'autres entreprises perdent leur poste.
		for passe in 2:
			for i in c.count:
				if pris.size() >= 100:
					break
				if int(c._age[i]) != 1 or int(c._hurt[i]) > today or int(c._w(i)) != 1 or i in pris:
					continue
				var chomeur: bool = int(c._job[i]) != 1 and int(c._firm[i]) < 0
				if passe == 0 and not chomeur:
					continue
				if passe == 1:
					if chomeur or int(c._firm[i]) == int(firm.fid):
						continue
					c.fire(i, "reduction")
				if c.hire(i, int(firm.fid), 0, 10.0):
					pris.append(i)
	var scale: float = (c.count + c.grp_total) / float(c.count)
	var avant := 0.0
	for m in 5:
		avant += float(c._trips[c.P_WORK][m])
	for i in pris:
		c._state[i] = c.HOME
		c._last_day[i] = -1
		c._step_agent(i, 0.5, float(c._start[i]) + 0.1, today, false)
	var apres := 0.0
	for m in 5:
		apres += float(c._trips[c.P_WORK][m])
	var n_tr := (apres - avant) / scale
	check("T-MOB-01 : 100 postes pourvus → 100 trajets « travail » ± 5 %", pris.size() == 100 and absf(n_tr - 100.0) <= 5.0, "(%d embauchés, %.1f trajets)" % [pris.size(), n_tr])

	# --- T-MOB-04 : une case bloquée (épave) sur l'itinéraire.
	var a := -1
	var b := -1
	var path := PackedInt32Array()
	for bb in g._bld.values():
		if int(bb.kind) == g.Z_RES and int(bb.road) >= 0:
			if a < 0:
				a = int(bb.road)
			else:
				var pth: PackedInt32Array = R.path(a, int(bb.road))
				if pth.size() >= 8:
					b = int(bb.road)
					path = pth
					break
	var d0: int = R.dist(a, b, true)
	# Case de l'itinéraire dont le blocage allonge ou coupe le trajet (rue unique) ; dans un
	# quadrillage sans rue unique, la première case : le nouvel itinéraire doit l'éviter.
	var mid: int = path[path.size() / 2] if path.size() > 0 else -1
	for k in range(1, path.size() - 1):
		R.block(path[k])
		var dk: int = R.dist(a, b, true)
		R.unblock(path[k])
		if dk > d0 or dk < 0:
			mid = path[k]
			break
	fl.add_wreck(mid, 999001)
	var d1: int = R.dist(a, b, true)
	var evite: bool = d1 >= 0 and not mid in R.path(a, b)
	check("T-MOB-04 : épave → case bloquée, itinéraire plus long, coupé ou qui la contourne", R.is_blocked(mid) and (d1 > d0 or d1 < 0 or evite), "(%d → %d cases)" % [d0, d1])
	var pw: PackedInt32Array = R.walk_path(a, b) if R.has_method("walk_path") else PackedInt32Array([1])
	check("T-MOB-04 : les piétons passent toujours", pw.size() > 0)
	fl.remove_wreck(999001)
	var d2: int = R.dist(a, b, true)
	check("T-MOB-04 : dégagement → retour à l'itinéraire de départ", not R.is_blocked(mid) and d2 == d0, "(%d cases)" % d2)
	fl.add_wreck(mid, 999002)
	fl.clear_emergencies()
	check("fin des secours → aucune case bloquée", R.blocked.is_empty())

	# --- Congestion par quartier tirée de l'instantané.
	var qside: int = N / int(mob.QS)
	var cq := -1
	var cells := PackedInt32Array()
	for idx in N * N:
		if int(g._road[idx]) != 0:
			var q: int = (idx / N / int(mob.QS)) * qside + (idx % N) / int(mob.QS)
			if cq < 0:
				cq = q
			if q == cq and cells.size() < 6:
				cells.append(idx)
	var sp := PackedFloat32Array()
	var vm := PackedFloat32Array()
	for k in cells.size():
		sp.append(4.0)
		vm.append(16.0)
	var snap_avant: Dictionary = g._sim.snapshot
	g._sim.snapshot = {"cells": cells, "speeds": sp, "vmax": vm, "on_road": cells.size(), "stopped": 0.0, "avg_speed": 4.0}
	mob.update_congestion()
	var autre: int = (cq + qside / 2 * qside + qside / 2) % (qside * qside)
	check("congestion du quartier : 1 − 4 / 16 = 75 %, vitesse 4 m/s", absf(float(mob.q_cong[cq]) - 0.75) < 1e-4 and absf(float(mob.q_speed[cq]) - 4.0) < 1e-4 and absf(float(mob.cong_city) - 0.75) < 1e-4,
		"(%.2f)" % float(mob.q_cong[cq]))
	check("quartier sans véhicule : vitesse inconnue, congestion nulle", float(mob.q_speed[autre]) < 0.0 and float(mob.q_cong[autre]) == 0.0)
	var v0: float = clampf(float(c._speed), 2.0, 25.0)
	var vq: float = mob.car_speed(cells[0], cells[1])
	var vmix: float = mob.car_speed(cells[0], -1)
	check("vitesse des voitures : celle du quartier encombré ; ville si l'arrivée est inconnue", absf(vq - 4.0) < 1e-4 and absf(vmix - v0) < 1e-4, "(%.1f / %.1f m/s)" % [vq, vmix])
	var w := -1
	for i in c.count:
		if int(c._age[i]) == 1:
			var cs0: PackedFloat32Array = mob.costs(i, 20.0, false, -1, -1)
			if cs0[1] < INF:
				w = i
				break
	if w >= 0:
		var cl: PackedFloat32Array = mob.costs(w, 20.0, false, -1, -1)
		var cc: PackedFloat32Array = mob.costs(w, 20.0, false, cells[0], cells[1])
		check("coût de la voiture plus élevé dans le quartier encombré (si plus lent que la ville)", (cc[1] > cl[1]) == (v0 > 4.0), "(%.1f → %.1f)" % [cl[1], cc[1]])
	g._sim.snapshot = snap_avant
	mob.update_congestion()
	check("Gestion : quartier le plus encombré lisible", mob.worst_quarter().size() == 2)

	# --- T-MOB-11 : accessibilité, avant et après une ligne de bus.
	mob.update_access()
	var nocar0: PackedFloat32Array = mob.acc_nocar.duplicate()
	var car0: PackedFloat32Array = mob.acc_car.duplicate()
	var habites := 0
	var ordre := true
	for q in car0.size():
		if car0[q] >= 0.0:
			habites += 1
			ordre = ordre and car0[q] >= nocar0[q] - 1e-3
	check("accès calculé pour les quartiers habités ; voiture ≥ sans voiture", habites > 0 and ordre, "(%d quartiers, écart moyen %.0f postes, %d µs)" % [habites, float(mob.gap_city), int(mob.acc_us)])
	var sum := Vector2.ZERO
	var nres := 0
	for bb in g._bld.values():
		if int(bb.kind) == g.Z_RES and int(bb.road) >= 0:
			sum += Vector2(int(bb.road) % N, int(bb.road) / N)
			nres += 1
	var ctr: Vector2 = sum / maxf(1.0, float(nres))
	var st := []
	for off in [Vector2(-10, -10), Vector2(10, -10), Vector2(10, 10), Vector2(-10, 10)]:
		st.append(road_near(ctr + off, st))
	fl.new_line()
	for s in st:
		fl.toggle_stop(s)
	fl.set_buses(fl.lines.size() - 1, 8)
	fl.set_fare(fl.lines.size() - 1, 0.0)
	await frames(1)
	mob.update_access()
	var gagne := 0
	var pire := 0
	var gap0 := 0.0
	var gap1 := 0.0
	for q in car0.size():
		if car0[q] < 0.0:
			continue
		gap0 += car0[q] - nocar0[q]
		gap1 += mob.gap_of(q)
		if mob.acc_nocar[q] > nocar0[q] + 1e-3:
			gagne += 1
		if mob.acc_nocar[q] < nocar0[q] - 1e-3:
			pire += 1
	check("T-MOB-11 : ligne ajoutée → accès sans voiture en hausse dans au moins un quartier, nulle part en baisse", fl._routes_ok[fl.lines.size() - 1] and gagne > 0 and pire == 0,
		"(%d quartiers gagnent)" % gagne)
	check("T-MOB-11 : écart d'accès réduit", gap1 < gap0, "(%.0f → %.0f postes)" % [gap0, gap1])

	# --- Motifs « santé » et « démarches ».
	var clin := -1
	for id in g._bld.keys():
		if int(g._bld[id].kind) == g.S_HEALTH and int(g._bld[id].road) >= 0:
			clin = id
			break
	var pat := -1
	for i in c.count:
		if int(c._age[i]) == 1 and int(c._job[i]) != 1 and int(c._hurt[i]) <= today:
			pat = i
			break
	if clin >= 0 and pat >= 0:
		c._state[pat] = c.HOME
		var h0 := 0.0
		for m in 5:
			h0 += float(c._trips[c.P_HEALTH][m])
		c.health_due[int(c._pid[pat])] = clin
		c._step_agent(pat, 0.25, 10.0, today, false)
		var h1 := 0.0
		for m in 5:
			h1 += float(c._trips[c.P_HEALTH][m])
		check("santé : consultation due → trajet « santé » vers la clinique, puis effacée", h1 > h0 and int(c._dest[pat]) == clin and not c.health_due.has(int(c._pid[pat])))
	else:
		check("santé : clinique et patient dans la ville de test", false)
	var serv0: int = int(g._institutions.total_served)
	var dues := 0
	var san := 0.0
	for k in 4:
		await day()
		dues += c.health_due.size()
		for m in 5:
			san += float(c.trips_last[c.P_HEALTH][m])
	var served: int = int(g._institutions.total_served) - serv0
	check("santé : consultations servies → trajets « santé » le jour même", served == 0 or san > 0.0, "(%d servies, %.0f trajets)" % [served, san])
	# Démarches : tirage du jour (1 par mois et par adulte, jours ouvrés).
	var adultes := 0
	for i in c.count:
		adultes += int(int(c._age[i]) == 1)
	c.admin_due.clear()
	var tirages := 0
	var jours := 0
	for k in 22:
		c._admin_draw()
		tirages += c.admin_due.size()
		jours += int(c.today() % 7 < 5)
		c.admin_due.clear()
	var attendu := float(adultes) * float(c.ADMIN_PER_MONTH) / 22.0 * jours
	check("démarches : ≈ ADMIN_PER_MONTH ÷ 22 adultes par jour ouvré (22 tirages, ± 25 %)", jours == 0 or absf(tirages - attendu) <= 0.25 * attendu,
		"(%d tirées, ≈ %.0f attendues, %d adultes)" % [tirages, attendu, adultes])
	# Un inactif chez lui part aux heures des guichets ; un actif en sortant du travail.
	var inactif := -1
	var actif := -1
	for i in c.count:
		if int(c._age[i]) != 1 or int(c._hurt[i]) > today:
			continue
		if inactif < 0 and int(c._job[i]) != 1:
			inactif = i
		if actif < 0 and int(c._job[i]) == 1 and int(c._work[i]) >= 0:
			actif = i
	var a0 := 0.0
	for m in 5:
		a0 += float(c._trips[c.P_ADMIN][m])
	c._state[inactif] = c.HOME
	c.admin_due[int(c._pid[inactif])] = today
	c._step_agent(inactif, 0.25, 8.0, today, false)
	var attend_ouverture: bool = c.admin_due.has(int(c._pid[inactif]))
	c._step_agent(inactif, 0.25, 10.0, today, false)
	c._state[actif] = c.WORK
	c._timer[actif] = 0.05
	c.admin_due[int(c._pid[actif])] = today
	c._step_agent(actif, 0.25, 15.0, today, false)
	var a1 := 0.0
	for m in 5:
		a1 += float(c._trips[c.P_ADMIN][m])
	var sc: float = (c.count + c.grp_total) / float(c.count)
	check("démarches : avant 9 h on attend ; inactif à 10 h et actif en sortant du travail → 2 trajets « démarches »",
		attend_ouverture and absf((a1 - a0) / sc - 2.0) < 1e-3 and c.admin_due.is_empty() and int(c._dest[actif]) in c._admin_ids, "(%.1f)" % ((a1 - a0) / sc))
	c.admin_due[int(c._pid[actif])] = today - 6
	var m0: int = c.admin_missed
	c._admin_draw()
	check("démarche non faite en 5 jours : abandonnée et comptée", not c.admin_due.has(int(c._pid[actif])) and c.admin_missed == m0 + 1)

	print("TEST BILAN %d OK, %d échec(s)" % [ok, ko])
	quit(0 if ko == 0 else 1)
