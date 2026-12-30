extends SceneTree
## Phases 4 et 5 : éclairage public et délinquance par quartier, secours (dispatch.gd :
## incidents, véhicules par station, délai et résultat), déchets et eaux usées en réseaux,
## sauvegarde version 10.
## godot --headless --path . -s res://outils/tests/test_phase45.gd
## Doit finir par « TEST phases 4-5 : N réussis, 0 échecs ».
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


func count_kind(k: int) -> int:
	var n := 0
	for b in g._bld.values():
		n += int(int(b.kind) == k)
	return n


func first_of(k: int) -> int:
	for id in g._bld.keys():
		if int(g._bld[id].kind) == k:
			return id
	return -1


## Bâtiment habité relié à une route, loin (ou près) des pompiers.
func home_far_from(kind: int, far: bool) -> int:
	var bases := []
	for b in g._bld.values():
		if int(b.kind) == kind and int(b.road) >= 0:
			bases.append(int(b.road))
	var best := -1
	var bd := -1 if far else 1 << 30
	for id in g._bld.keys():
		var b: Dictionary = g._bld[id]
		if int(b.kind) != g.Z_RES or int(b.road) < 0 or float(b.get("build", 0.0)) > 0.0 or int(b.get("fire", 0)) > 0:
			continue
		var d := 1 << 30
		for r in bases:
			d = mini(d, g._routes.dist_or_estimate(int(r), int(b.road)))
		if (far and d > bd and d < 1 << 29) or (not far and d < bd):
			bd = d
			best = id
	return best


func _run() -> void:
	g._ui._close_menu()
	await g._new_game(0, "Phase45", 900000.0)
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	var N: int = g.N
	var dp = g._dispatch
	var fl = g._fleet
	await frames(5)

	# 1. Éclairage public : rues allumées quand leur réseau a une centrale, budget, coût.
	check("rues éclairées dans une ville alimentée", g._lit_share > 0.95, "(%d %% des cases de route)" % int(g._lit_share * 100.0))
	var crime_lit: float = g._crime_avg
	var light_cost: float = g._flow_light
	var saved_power := {}
	for id in g._bld.keys():
		if int(g._bld[id].kind) == g.S_POWER:
			saved_power[id] = g._bld[id].duplicate(true)
	for id in saved_power.keys():
		g._bld.erase(id)
	g._compute_effects()
	var dark_share: float = g._lit_share
	var crime_dark: float = g._crime_avg
	check("sans centrale, les rues s'éteignent et la délinquance monte", dark_share < 0.05 and crime_dark > crime_lit + 0.05,
		"(rues éclairées %d %%, délinquance %d %% → %d %%)" % [int(dark_share * 100.0), int(crime_lit * 100.0), int(crime_dark * 100.0)])
	for id in saved_power.keys():
		g._bld[id] = saved_power[id]
	g._compute_effects()
	g._monthly_flows()
	light_cost = g._flow_light
	check("éclairage payé par case de route", light_cost > 0.0 and absf(light_cost - g._road_count * g.LIGHT_COST * g._lit_share) < 1.0,
		"(%d cases, %d €/mois)" % [g._road_count, int(light_cost)])
	g._budget[g.B_LIGHT] = 150
	g._compute_effects()
	var crime_150: float = g._crime_avg
	g._budget[g.B_LIGHT] = 100
	g._compute_effects()
	check("budget d'éclairage à 150 % : un peu moins de délinquance", crime_150 < g._crime_avg, "(%.3f → %.3f)" % [g._crime_avg, crime_150])

	# 2. Délinquance par quartier : chômage du quartier, police.
	var qn: int = g._q_crime.size()
	var qmin := 1.0
	var qmax := 0.0
	for q in qn:
		if g._q_crime[q] > 0.0:
			qmin = minf(qmin, g._q_crime[q])
			qmax = maxf(qmax, g._q_crime[q])
	check("délinquance différente d'un quartier à l'autre", qn == 64 and qmax - qmin > 0.1, "(64 quartiers, de %d %% à %d %%)" % [int(qmin * 100.0), int(qmax * 100.0)])
	# Le chômage du quartier entre dans la criminalité d'un commerce (sans habitants) : on
	# recalcule la formule à la main pour une case de commerce.
	# Décision du 12 déc. 2026 : après le calcul, le jeu abaisse la valeur foncière de
	# 0,2 × criminalité, bornée à 0 ; la valeur d'avant ne se retrouve que si elle n'a pas été
	# bornée, d'où une case de valeur foncière > 0.
	var nn: int = N * N
	var cell := -1
	for id in g._bld.keys():
		var bb: Dictionary = g._bld[id]
		var ci: int = int(bb.z) * N + int(bb.x)
		if int(bb.kind) == g.Z_COM and g._crime[ci] > 0.05 and g._crime[ci] < 0.9 and g._land[ci] > 0.0:
			cell = ci
			break
	var q0: int = g._quarter(cell)
	var c0: float = g._crime[cell]
	var land0: float = g._land[cell] + 0.2 * c0
	var lt0: float = g._light_at(cell)
	var formula := clampf(0.42 - 0.6 * g._cov[2 * nn + cell] + 0.35 * (1.0 - land0) + 0.35 * g._q_unemp[q0] + 0.25 * g._misery[cell]
		+ 0.25 * clampf(1.0 - lt0, 0.0, 1.0) - 0.08 * maxf(lt0 - 1.0, 0.0) - g._q_relief[q0], 0.0, 1.0)
	check("criminalité d'un commerce = police, foncier, chômage du quartier, éclairage", cell >= 0 and absf(formula - c0) < 0.002,
		"(case %d, quartier %s, chômage du quartier %d %%, criminalité %d %%)" % [cell, g._quarter_name(q0), int(g._q_unemp[q0] * 100.0), int(c0 * 100.0)])
	var pol_far: float = 0.0
	var pol_near: float = 0.0
	var nf := 0
	var nr := 0
	for i in nn:
		if g._lot[i] < 0:
			continue
		if g._cov[2 * nn + i] > 0.5:
			pol_near += g._crime[i]
			nr += 1
		elif g._cov[2 * nn + i] < 0.05:
			pol_far += g._crime[i]
			nf += 1
	check("la police fait reculer la délinquance", nr > 0 and nf > 0 and pol_near / nr < pol_far / nf,
		"(%d %% près d'un commissariat, %d %% loin)" % [int(pol_near / maxf(1, nr) * 100.0), int(pol_far / maxf(1, nf) * 100.0)])

	# 3. Secours : véhicules par station.
	var fs: int = first_of(g.S_FIRE)
	check("une caserne a 2 camions au niveau 1", dp.units_of(g._bld[fs]) == 2)
	g._bld[fs].level = 3
	check("5 camions au niveau 3", dp.units_of(g._bld[fs]) == 5)
	g._bld[fs].level = 1

	# Incendie près d'une caserne : pompiers à temps, bâtiment sauvé.
	g._set_speed(1.0)
	var near := home_far_from(g.S_FIRE, false)
	var fire0: int = int(dp.totals.fire_saved) + int(dp.totals.fire_damaged)
	g._ignite(near)
	dp._tick(0.5)
	var inc_n: int = dp.open_count(dp.T_FIRE)
	var out_now: int = dp.fleet_state(dp.K_FIRE)[1]
	check("incendie : un incident, un camion part de la caserne la plus proche", inc_n >= 1 and out_now >= 1, "(%d incendies en cours, %d camions sortis)" % [inc_n, out_now])
	var waited := 0.0
	while waited < 45.0 and int(g._bld.get(near, {}).get("fire", 0)) > 0:
		await create_timer(0.5).timeout
		waited += 0.5
	var saved: bool = g._bld.has(near) and int(g._bld[near].get("fire", 0)) == 0
	var d_fire: float = dp.avg_delay(dp.T_FIRE, dp.totals)
	check("pompiers arrivés : feu éteint, délai mesuré", saved and int(dp.totals.fire_saved) + int(dp.totals.fire_damaged) > fire0 and d_fire > 0.0,
		"(délai %d s, sauvé %d, endommagé %d)" % [int(d_fire), int(dp.totals.fire_saved), int(dp.totals.fire_damaged)])

	# Sans aucune caserne : le bâtiment est perdu après le délai.
	var stations := {}
	for id in g._bld.keys():
		if int(g._bld[id].kind) == g.S_FIRE:
			stations[id] = g._bld[id].duplicate(true)
	for id in stations.keys():
		g._bld.erase(id)
	var far := home_far_from(g.S_HEALTH, true)
	var lost0: int = int(dp.totals.fire_lost)
	g._ignite(far)
	dp._tick(0.5)
	for inc in dp.incidents:
		if int(inc.type) == dp.T_FIRE and int(inc.bld) == far:
			inc.t0 = float(g._time) - dp.FIRE_LOST - 1.0   # le délai est déjà dépassé
	dp._tick(0.5)
	check("sans pompiers, le bâtiment est perdu après %d s" % int(dp.FIRE_LOST), not g._bld.has(far) and int(dp.totals.fire_lost) == lost0 + 1)
	for id in stations.keys():
		g._bld[id] = stations[id]
	g._compute_effects()

	# Malaise : ambulance, résultat selon le délai.
	var hid := home_far_from(g.S_HEALTH, false)
	var med0: int = int(dp.totals.med_ok) + int(dp.totals.med_hosp) + int(dp.totals.med_grave)
	dp._new(dp.T_MED, hid, int(g._bld[hid].road), [dp.K_AMB])
	dp._tick(0.5)
	waited = 0.0
	while waited < 30.0 and int(dp.totals.med_ok) + int(dp.totals.med_hosp) + int(dp.totals.med_grave) == med0:
		await create_timer(0.5).timeout
		waited += 0.5
	check("malaise : l'ambulance arrive, le patient est soigné ou hospitalisé", int(dp.totals.med_ok) + int(dp.totals.med_hosp) + int(dp.totals.med_grave) > med0,
		"(soignés %d, hospitalisés %d, état grave %d, délai %d s)" % [int(dp.totals.med_ok), int(dp.totals.med_hosp), int(dp.totals.med_grave), int(dp.avg_delay(dp.T_MED, dp.totals))])
	var res: Dictionary = {}
	for dl in [10.0, 40.0, 90.0]:
		var before: Dictionary = dp.totals.duplicate(true)
		dp._med_result({"type": dp.T_MED, "bld": hid, "cell": int(g._bld[hid].road)}, dl)
		for k in ["med_ok", "med_hosp", "med_grave"]:
			if int(dp.totals[k]) > int(before[k]):
				res[dl] = k
	check("délai court : soigné ; moyen : hospitalisé ; long : état grave", res.get(10.0) == "med_ok" and res.get(40.0) == "med_hosp" and res.get(90.0) == "med_grave", str(res))

	# Accident : rue bloquée jusqu'à la police, épave visible, puis dégagée.
	var acc0: int = int(dp.totals.acc_cleared)
	var tries := 0
	while dp.open_count(dp.T_ACC) == 0 and tries < 600:   # la nuit, moins d'une voiture sur cent roule
		dp._new_accident()
		tries += 1
		await frames(2)
	var acc_cell := -1
	for inc in dp.incidents:
		if int(inc.type) == dp.T_ACC:
			acc_cell = int(inc.cell)
	await frames(3)
	var wrecks := 0
	for v in fl._vehicles:
		wrecks += int(v.kind == fl.K_WRECK)
	check("accident : carrefour bloqué, épave à l'écran", acc_cell >= 0 and acc_cell in dp.blocked and wrecks >= 2, "(case %d, %d épaves)" % [acc_cell, wrecks])
	dp._tick(0.5)
	waited = 0.0
	while waited < 90.0 and int(dp.totals.acc_cleared) == acc0:   # commissariat parfois loin
		await create_timer(0.5).timeout
		waited += 0.5
	await frames(3)
	var wrecks2 := 0
	for v in fl._vehicles:
		wrecks2 += int(v.kind == fl.K_WRECK and int(v.cells[0]) == acc_cell)
	check("la police dégage la chaussée", int(dp.totals.acc_cleared) > acc0, "(%d s)" % int(waited))

	# Véhicules limités : 1 station à 2 camions, 3 incendies → l'un attend.
	var only_one := {}
	var keep := -1
	for id in g._bld.keys():
		if int(g._bld[id].kind) == g.S_FIRE:
			if keep < 0:
				keep = id
			else:
				only_one[id] = g._bld[id].duplicate(true)
	for id in only_one.keys():
		g._bld.erase(id)
	var w0: int = int(dp.totals.waited)
	var lit_ids := []
	for id in g._bld.keys():
		if lit_ids.size() >= 3:
			break
		var b: Dictionary = g._bld[id]
		if int(b.kind) == g.Z_RES and int(b.road) >= 0 and int(b.get("fire", 0)) == 0 and float(b.get("build", 0.0)) <= 0.0:
			lit_ids.append(id)
	for id in lit_ids:
		g._ignite(id)
	dp._tick(0.5)
	var st: Array = dp.fleet_state(dp.K_FIRE)
	check("véhicules limités : 2 camions sortis, le 3e incendie attend", int(st[0]) == 2 and int(st[1]) == 2 and int(dp.totals.waited) > w0,
		"(%d sortis sur %d, %d incidents en attente)" % [int(st[1]), int(st[0]), int(dp.totals.waited) - w0])
	for id in lit_ids:
		if g._bld.has(id):
			g._bld[id].fire = 0
	for id in only_one.keys():
		g._bld[id] = only_one[id]

	# Cambriolage : police à temps (interpellés, le quartier respire) ou butin emporté.
	var thief := home_far_from(g.S_POLICE, false)
	var tc0: int = int(dp.totals.theft_caught)
	var q1: int = g._quarter(int(g._bld[thief].z) * N + int(g._bld[thief].x))
	var rel0: float = g._q_relief[q1]
	var inc_t: Dictionary = dp._new(dp.T_THEFT, thief, int(g._bld[thief].road), [dp.K_POLICE])
	dp.on_arrival(int(inc_t.id), dp.K_POLICE)
	check("cambriolage : police à temps, auteurs interpellés, criminalité du quartier en baisse", int(dp.totals.theft_caught) == tc0 + 1 and g._q_relief[q1] > rel0)
	var m0: float = g._money
	var inc_t2: Dictionary = dp._new(dp.T_THEFT, thief, int(g._bld[thief].road), [])
	inc_t2.t0 = float(g._time) - dp.THEFT_GIVE - 1.0
	dp._tick(0.5)
	check("sans police à temps : butin emporté", g._money < m0 and int(dp.totals.theft_loss) >= 1, "(−%d €)" % int(m0 - g._money))

	# Incidents générés tout seuls pendant le jeu.
	g._set_speed(4.0)
	var n0: Array = dp.totals.n.duplicate()
	var acc_rate0: float = dp._rate_acc[1]
	var tries0: int = dp.acc_tries
	await create_timer(25.0).timeout
	g._set_speed(0.0)
	var gen_med: int = int(dp.totals.n[1]) - int(n0[1])
	var gen_acc: int = int(dp.totals.n[2]) - int(n0[2])
	# Un accident par jour et demi environ dans cette ville : en 25 s à ×4 (moins d'une journée),
	# on vérifie que le compteur avance, ou qu'un accident est arrivé.
	var acc_prog: float = float(dp.acc_tries - tries0) + dp._rate_acc[1] - acc_rate0
	check("malaises et accidents arrivent d'eux-mêmes", gen_med > 0 and acc_prog > 0.05,
		"(%d malaises, %d accidents en 25 s à ×4 ; délais moyens : incendie %s, malaise %s, accident %s)" % [gen_med, gen_acc,
		_d(dp, dp.T_FIRE), _d(dp, dp.T_MED), _d(dp, dp.T_ACC)])
	check("patrouilles de police vers les quartiers touchés", int(dp.totals.patrols) > 0 or dp.open_count(dp.T_PATROL) > 0, "(%d patrouilles)" % int(dp.totals.patrols))

	# 4. Déchets et eaux usées : réseaux avec une capacité.
	check("décharges et stations d'épuration de la ville de test", count_kind(g.S_DUMP) > 0 and count_kind(g.S_SEWAGE) > 0 and g._waste_cap > 0 and g._sewage_cap > 0,
		"(%d décharges, %d stations ; capacité %d et %d)" % [count_kind(g.S_DUMP), count_kind(g.S_SEWAGE), g._waste_cap, g._sewage_cap])
	var served := 0
	var tot := 0
	for b in g._bld.values():
		if int(b.kind) < g.S_POWER and float(b.get("build", 0.0)) <= 0.0:
			tot += 1
			served += int(bool(b.get("waste", false)) and bool(b.get("sewer", false)))
	check("bâtiments collectés et raccordés tant que la capacité suffit", served > 0 and g._waste_use <= g._waste_cap and g._sewage_use <= g._sewage_cap,
		"(%d / %d bâtiments ; déchets %d / %d, eaux usées %d / %d)" % [served, tot, g._waste_use, g._waste_cap, g._sewage_use, g._sewage_cap])
	var gb := 0
	for v in fl._vehicles:
		gb += int(v.kind == fl.K_GARBAGE)
	check("camions-bennes en tournée", gb > 0 or fl.collections > 0, "(%d en route, %d tournées finies)" % [gb, fl.collections])
	# Sans décharge : plus de collecte ; pas de pénalité pendant le délai de grâce, puis oui.
	var dumps := {}
	for id in g._bld.keys():
		if int(g._bld[id].kind) == g.S_DUMP or int(g._bld[id].kind) == g.S_SEWAGE:
			dumps[id] = g._bld[id].duplicate(true)
	for id in dumps.keys():
		g._bld.erase(id)
	g._net_grace = g._day_index() + 30
	g._compute_effects()
	var sat_grace: float = g._avg_sat
	var no_w := 0
	for b in g._bld.values():
		no_w += int(int(b.kind) < g.S_POWER and not bool(b.get("waste", true)))
	g._net_grace = 0
	g._compute_effects()
	g._compute_stats()
	var sat_pen: float = g._avg_sat
	check("sans décharge : déchets non collectés, sans pénalité pendant le délai de grâce", no_w > 0 and g.net_grace_left() == 0, "(%d bâtiments)" % no_w)
	check("après le délai : moral en baisse", sat_pen < sat_grace - 0.05, "(%d %% → %d %%)" % [int(sat_grace * 100.0), int(sat_pen * 100.0)])
	for id in dumps.keys():
		g._bld[id] = dumps[id]
	g._net_grace = g._day_index() + 30
	g._compute_effects()

	# 5. Sauvegarde version 10 et ancienne version 9.
	dp.totals.fire_saved = 7
	g._budget[g.B_LIGHT] = 80
	g._save(8)
	var d = JSON.parse_string(FileAccess.get_file_as_string("user://ville_8.json"))
	# Décision D-1 A du 12 déc. 2026 (I-01-08) : version courante du format (11), et non plus 10.
	check("sauvegarde au format courant : secours, délai de grâce, budget d'éclairage", int(d.version) == g.SAVE_VERSION and d.has("dispatch") and d.has("grace") and int(d.budget[str(g.B_LIGHT)]) == 80)
	var grace_saved: int = g._net_grace
	g._budget[g.B_LIGHT] = 100
	dp.totals.fire_saved = 0
	var okl: bool = await g._load(8)
	check("rechargement : bilans des secours, délai de grâce et budget repris", okl and int(dp.totals.fire_saved) == 7 and g._net_grace == grace_saved and int(g._budget[g.B_LIGHT]) == 80)
	d.version = 9
	d.erase("dispatch")
	d.erase("grace")
	d.budget.erase(str(g.B_LIGHT))
	var f := FileAccess.open("user://ville_9.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	var ok9: bool = await g._load(9)
	check("sauvegarde 9 chargée : 30 jours pour s'équiper, éclairage à 100 %", ok9 and g.net_grace_left() == 30 and int(g._budget[g.B_LIGHT]) == 100 and int(dp.totals.fire_saved) == 0,
		"(grâce %d jours)" % g.net_grace_left())
	DirAccess.open("user://").remove("ville_9.json")

	# Le mode de test en jeu réel déclenche un événement du circuit normal.
	var burning_before := {}
	for id in g._bld.keys():
		if int(g._bld[id].get("fire", 0)) > 0:
			burning_before[id] = true
	var fire_result: String = dp.test_scenario("fire")
	var test_fire_id := -1
	for id in g._bld.keys():
		if int(g._bld[id].get("fire", 0)) > 0 and not burning_before.has(id):
			test_fire_id = int(id)
			break
	check("mode de test réel : l'incendie allume un vrai bâtiment", test_fire_id >= 0 and fire_result.begins_with("Incendie déclenché"))
	if test_fire_id >= 0:
		var test_fire: Dictionary = g._bld[test_fire_id]
		test_fire.fire = 0
		test_fire.col = test_fire.base
		g._mark_dirty_cell(int(test_fire.x), int(test_fire.z))
	var incident_count := dp.incidents.size()
	check("mode de test réel : scénario inconnu refusé sans incident", dp.test_scenario("unknown").begins_with("Scénario inconnu") and dp.incidents.size() == incident_count)

	# 6. Coûts.
	var t0 := Time.get_ticks_usec()
	g._fx_networks()
	var t_net: float = (Time.get_ticks_usec() - t0) / 1000.0
	t0 = Time.get_ticks_usec()
	g._fx_land()
	var t_land: float = (Time.get_ticks_usec() - t0) / 1000.0
	t0 = Time.get_ticks_usec()
	dp._tick(0.5)
	var t_tick: float = (Time.get_ticks_usec() - t0) / 1000.0
	print("TEST coût : réseaux et éclairage %.2f ms, foncier et délinquance %.2f ms, secours %.2f ms par passage (2 par seconde de jeu)" % [t_net, t_land, t_tick])
	print("TEST phases 4-5 : %d réussis, %d échecs" % [ok, ko])
	quit()


func _d(dp, type: int) -> String:
	var v: float = dp.avg_delay(type, dp.totals)
	return ("%d s" % int(v)) if v >= 0.0 else "—"


func _process(d: float) -> bool:
	t += d
	if step == 0 and g != null and g._booted:
		step = 1
		_run()
	return t > 300.0
