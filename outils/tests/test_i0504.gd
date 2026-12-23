extends SceneTree
## Intervention I-05-04 : programmes d'aide (09 §8 ; 05_04 §C.6 ; P5.4-D1 option A).
##
## - T-SER-04 : un actif perd son emploi → le revenu du ménage = revenu − salaire + 950 € ;
##   après 24 mois de chômage, l'allocation cesse (plancher du ménage seulement) ;
## - allocation enfant sous condition de ressources (< 1 400 € par UC) ;
## - aides nationales hors caisse : montants = barème × bénéficiaires ;
## - T-SER-05 : aide d'urgence municipale versée = débit du grand livre (« aides_urgence ») ;
##   dette réduite, au plus une fois par année de vie ;
## - T-SER-15 : plafond atteint (budget 50 %) → éligibles non couverts, versé ≤ plafond ;
## - clé de budget 31 (50 à 150 %) ; sauvegarde des aides.
##     godot --headless --path . -s res://outils/tests/test_i0504.gd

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
	await g._new_game(0, "Aides", 900000.0)
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	for k in 4:
		await day()
	var c = g._citizens
	var hh = c.hh
	var A = g._aids
	var jour: int = c.today()

	# --- T-SER-04 : perte d'emploi.
	var pi := -1
	for i in c.count:
		if pi >= 0:
			break
		if int(c._age[i]) != 1 or int(c._job[i]) != 1 or int(c._firm[i]) < 0:
			continue
		var h: int = c._hh[i]
		var enfants := false
		for j in c.n_pers:
			if c._hh[j] == h and int(c._age[j]) == 0:
				enfants = true
		if not enfants and float(hh.income[h]) > hh.AID_MIN + 2000.0:
			pi = i
	check("un actif en emploi, ménage sans enfant, trouvé", pi >= 0)
	if pi >= 0:
		var h: int = c._hh[pi]
		hh.compute(c)
		var r0 := float(hh.income[h])
		var sal: float = c.post_wage(pi)
		var job0 := int(c._job[pi])
		var u0 := int(c._unemp[pi])
		c._job[pi] = 0
		c._unemp[pi] = jour
		hh.compute(c)
		var r1 := float(hh.income[h])
		check("T-SER-04 : perte d'emploi → revenu − salaire + 950 €", absf(r1 - (r0 - sal + hh.AID_UNEMP)) < 1.0,
			"(%.0f → %.0f ; salaire %.0f)" % [r0, r1, sal])
		c._unemp[pi] = jour - hh.UNEMP_DAYS - 1
		hh.compute(c)
		var r2 := float(hh.income[h])
		check("AID_UNEMP limitée à 24 mois de jeu : droits épuisés → − 950 € (plancher du ménage gardé)",
			absf(r2 - maxf(hh.AID_MIN, r1 - hh.AID_UNEMP)) < 1.0 and int(hh.unemp_expired) >= 1, "(%.0f → %.0f)" % [r1, r2])
		c._job[pi] = job0
		c._unemp[pi] = u0
		hh.compute(c)

	# --- Aides nationales : barème × bénéficiaires ; allocation enfant sous condition.
	var pm: Dictionary = hh.prog_m
	var pn: Dictionary = hh.prog_n
	var avec_enfants := 0
	for h in hh.n:
		for k in int(hh.size[h]):
			var j: int = hh.mem[h * hh.MAX_MEM + k] if h * hh.MAX_MEM + k < hh.mem.size() else -1
			if j >= 0 and j < c.n_pers and int(c._age[j]) == 0:
				avec_enfants += int(hh.weight[h])
				break
	check("aides nationales : pensions = 1 350 € × retraités, chômage = 950 € × bénéficiaires",
		absf(float(pm.PENSION) - hh.PENSION * int(pn.PENSION)) < 1.0 and absf(float(pm.AID_UNEMP) - hh.AID_UNEMP * int(pn.AID_UNEMP)) < 1.0 and int(pn.PENSION) > 0,
		"(%d retraités, %d au chômage indemnisé)" % [int(pn.PENSION), int(pn.AID_UNEMP)])
	check("allocation enfant : sous condition de ressources (ménages aidés ≤ ménages avec enfants)",
		int(pn.AID_CHILD) <= avec_enfants, "(%d ménages aidés, %d avec enfants)" % [int(pn.AID_CHILD), avec_enfants])

	# --- T-SER-05 : aide d'urgence = débit municipal.
	A.reset()
	var hs := []
	for h in hh.n:
		if hh.housed(h) and float(hh.rent[h]) > 0.0 and int(hh.weight[h]) == 1 and hs.size() < 3:
			hs.append(h)
	for h in hs:
		hh.hstate[h] = hh.HS_IMPAYE
		hh.debt[h] = 2.0 * float(hh.rent[h])
		hh.arrears[h] = 2
	var avant: float = float(g._ledger.month.get("aides_urgence", 0.0))
	var dettes0 := []
	for h in hs:
		dettes0.append(float(hh.debt[h]))
	A.on_day()
	var apres: float = float(g._ledger.month.get("aides_urgence", 0.0))
	var reduit := true
	for k in hs.size():
		var h: int = hs[k]
		reduit = reduit and absf(float(hh.debt[h]) - (float(dettes0[k]) - float(hh.rent[h]))) < 0.5 and int(hh.arrears[h]) == 1
	check("T-SER-05 : aide d'urgence versée = débit du grand livre « aides_urgence » (× échelle)",
		A.paid_day > 0.0 and absf((apres - avant) - (-A.paid_day * g._ledger.ECHELLE_EUROS)) < 1e-3,
		"(versé %.0f € réels ; grand livre %.3f)" % [A.paid_day, apres - avant])
	check("aide d'urgence : dette réduite d'un mois de loyer, arriérés recalculés", reduit and A.month_n >= hs.size())
	A.on_day()
	check("aide d'urgence : au plus une fois par année de vie et par ménage", A.paid_day == 0.0)

	# --- T-SER-15 : plafond.
	A.reset()
	g._budget[g.B_AID] = 100
	g._change_budget(g.B_AID, -60)
	check("clé de budget 31 bornée à 50 % (Gestion, Budget)", int(g._budget[g.B_AID]) == 50 and g.BUDGET_KEYS.has(g.B_AID))
	var elig := 0
	for h in hh.n:
		if hh.housed(h) and float(hh.rent[h]) > 0.0:
			hh.hstate[h] = hh.HS_DIFF
			hh.debt[h] = float(hh.rent[h])
			elig += int(hh.weight[h])
	var cap: float = A.cap_month()
	A.on_day()
	check("T-SER-15 : plafond atteint → éligibles non couverts, versé ≤ plafond",
		A.month_uncovered > 0 and A.month_paid <= cap + 0.5 and A.month_paid > 0.0,
		"(%d éligibles ; %d aidés, %d non couverts ; %.0f € / plafond %.0f €)" % [elig, A.month_n, A.month_uncovered, A.month_paid, cap])

	# --- Sauvegarde.
	var n0: int = A.month_n
	var u0s: int = A.month_uncovered
	var mem0: int = A._last.size()
	g._save(6)
	await frames(2)
	await g._load(6)
	await frames(2)
	A = g._aids
	check("sauvegarde : aides d'urgence du mois et mémoire des ménages aidés relues", A.month_n == n0 and A.month_uncovered == u0s and A._last.size() == mem0 and int(g._budget[g.B_AID]) == 50,
		"(%d aidés, %d non couverts, %d ménages en mémoire)" % [A.month_n, A.month_uncovered, A._last.size()])
	await day()
	check("journée après rechargement sans erreur ; invariants", g._economy.inv03().is_empty())
	print("TEST I-05-04 : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)
