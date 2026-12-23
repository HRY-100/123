extends SceneTree
## Intervention I-08-03 : administration, opinion, participation, crises, tutelle et fin de
## partie (09 §8 ; 05_08 §C.4, C.5, C.7, C.8, C.9 ; P5.8-D3, D4, D7).
##
## T-GOV-10 (Urbanisme sans agent → politique bloquée en instruction ; avec agents → délai ≥ 3 j),
## T-GOV-05 (approbation du quartier ciblé en hausse après une politique et son résultat publié),
## opinion par groupe (impôts ± 0,02 par point), consultation, pétition, manifestation, crise
## (budgets jusqu'à 200 %), T-GOV-12 (tutelle à 6 mois négatifs, jeu non arrêté ; levée à 3 mois
## positifs), T-GOV-20 et T-SIM-08 (fin à 12 mois de tutelle sans redressement, pas à 11 ; mode
## libre et réglage désactivé : aucune fin), migration (30 jours sans fin), sauvegarde.
##     godot --headless --path . -s res://outils/tests/test_i0803.gd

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


func has_event(kind: String, since: int) -> bool:
	for r in g._ev.recents:
		if str(r.kind) == kind and int(r.id) >= since:
			return true
	return false


func q_of(b: Dictionary) -> int:
	var side: int = g.N / g.Q_SIZE
	return (int(b.z) / g.Q_SIZE) * side + int(b.x) / g.Q_SIZE


func busiest_quarter() -> int:
	var cnt := {}
	for b in g._bld.values():
		if int(b.kind) == g.Z_RES:
			cnt[q_of(b)] = int(cnt.get(q_of(b), 0)) + 1
	var best := 0
	var bn := -1
	for q in cnt:
		if int(cnt[q]) > bn:
			bn = int(cnt[q])
			best = int(q)
	return best


## Clôture de mois simulée pour la tutelle (le reste du mois n'intervient pas).
func month(negative: bool) -> void:
	g._money = -5000.0 if negative else 5000.0
	if negative:
		g._neg_months += 1
	else:
		g._neg_months = 0
	g._gov.on_month(g._neg_months, negative)


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	await g._new_game(0, "Gouvernance", 900000.0)
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	await day()
	var G = g._gov
	var P = g._policies
	G.end_force = 1
	# I-08-04 : pas d'élection pendant ce test (l'effet de cohérence avec l'élu fausserait les effets mesurés ici).
	g._politics.force_mandate = 0
	g._politics.next_election = -1

	# --- Administration ---
	check("administration : 4 services, 2 agents par tranche de 2 000 habitants", G.SERVICES.size() == 4
		and G.agents("urbanisme") == 2 * int(ceil(maxf(1.0, float(g._pop) / 2000.0))), "(%d hab., %d agents par service)" % [g._pop, G.agents("urbanisme")])
	var q := busiest_quarter()
	G.agents_force["urbanisme"] = 0
	var since: int = g._ev.next_eid
	var pid: int = P.propose("renovation", q)
	for k in 12:
		await day()
	check("T-GOV-10 : Urbanisme sans agent → politique bloquée en instruction (12 jours)",
		pid > 0 and str(P.list[pid].etat) == "instruction" and not has_event("politique_debut", since) and G.estimated_delay("urbanisme") == INF,
		"(%s)" % str(P.list[pid].etat))
	G.agents_force.erase("urbanisme")
	var d0: int = g._last_day
	var n_wait := 0
	while str(P.list[pid].etat) == "instruction" and n_wait < 20:
		await day()
		n_wait += 1
	check("agents rendus → dossier instruit puis politique lancée", str(P.list[pid].etat) == "active", "(%d jours de plus)" % n_wait)
	check("délai d'instruction ≥ 3 jours (dépôt → instruction)", G.delays.size() >= 1 and int(G.delays[-1]) >= G.INSTR_MIN, "(%s)" % str(G.delays))
	# File : 30 dossiers sur un service → délai estimé plus long qu'à vide.
	var vide: float = G.estimated_delay("technique")
	for k in 30:
		G.file("investissement", -1, "technique")
	check("file chargée → délai estimé plus long", G.estimated_delay("technique") > vide, "(%.1f → %.1f jours)" % [vide, G.estimated_delay("technique")])
	G.queues["technique"].clear()
	var sal0 := float(g._ledger.month.get("salaires_publics", 0.0))
	await day()
	check("administration payée au grand livre (salaires publics)", float(g._ledger.month.get("salaires_publics", 0.0)) < sal0)

	# --- Opinion ---
	check("opinion : approbation par groupe (6 groupes) et générale entre 0 et 1",
		G.by_group.size() == 6 and G.general > 0.0 and G.general < 1.0, "(générale %.2f)" % G.general)
	var fam0: float = G.recent_city
	g._change_tax(g.Z_RES, 2)
	check("hausse d'impôt sur les logements de 2 points → effet récent − 0,04", absf(G.recent_city - fam0 + 0.04) < 0.001)
	var ent0: float = G.recent_firms
	g._change_tax(g.Z_COM, -1)
	check("baisse d'impôt sur les commerces → entreprises + 0,02, ménages inchangés", absf(G.recent_firms - ent0 - 0.02) < 0.001)
	g._change_tax(g.Z_RES, -2)
	g._change_tax(g.Z_COM, 1)

	# --- T-GOV-05 : approbation du quartier ciblé après une politique ---
	var q2 := (q + 9) % 64
	for k in 3:
		await day()
	var a0: float = G.approval_q(q2)
	var r0: float = float(G.recent_q.get(q2, 0.0))
	P.propose("fete_quartier", q2)
	check("T-GOV-05 : politique dans le quartier → effet récent du quartier en hausse", float(G.recent_q.get(q2, 0.0)) > r0)
	await day()
	check("T-GOV-05 : approbation du quartier ciblé en hausse le lendemain", G.approval_q(q2) > a0 - 0.002, "(%.3f → %.3f)" % [a0, G.approval_q(q2)])

	# --- Consultation ---
	var m0: float = g._money
	var cid: int = G.consult("renovation", q2)
	check("consultation : coût 1 000 au grand livre", cid > 0 and absf(m0 - g._money - G.CONSULT_COST) < 0.5)
	since = g._ev.next_eid
	for k in G.CONSULT_DAYS + 1:
		await day()
	var c: Dictionary = G.consultations[cid - 1]
	check("consultation : avis et participation publiés après 5 jours", str(c.etat) == "resultat" and str(c.avis) in ["pour", "contre"] and has_event("consultation", since),
		"(avis %s, participation %.2f)" % [str(c.avis), float(c.participation)])
	var rq: float = float(G.recent_q.get(q2, 0.0))
	P.propose("renovation", q2)
	var attendu: float = (G.CONSULT_EFFECT if str(c.avis) == "pour" else -G.CONSULT_EFFECT) + G.POLICY_EFFECT
	check("avis suivi → + 0,03 ; non suivi → − 0,03", absf(float(G.recent_q.get(q2, 0.0)) - rq - attendu) < 0.001, "(%s)" % str(c.etat))

	# --- Pétition ---
	var S = g._social
	var qp := (q + 17) % 64
	if not S.complaints.has(qp):
		S.complaints[qp] = []
	S.complaints[qp].append({"cause": "bruit", "since": g._last_day - 16, "inten": 0.6, "off": 0, "tension": 0.3})
	since = g._ev.next_eid
	await day()
	var pet_ok := false
	for p in G.petitions:
		pet_ok = pet_ok or (int(p.q) == qp and str(p.cause) == "bruit")
	check("pétition déposée pour une plainte non résolue depuis 15 jours", pet_ok and has_event("petition", since))
	var rqp: float = float(G.recent_q.get(qp, 0.0))
	S.complaints[qp] = S.complaints[qp].filter(func(e): return str(e.cause) != "bruit")
	await day()
	check("plainte résolue → pétition satisfaite, + 0,02", has_event("petition_satisfaite", since) and float(G.recent_q.get(qp, 0.0)) > rqp * G.RECENT_DECAY + 0.015)

	# --- Manifestation ---
	var qm := (q + 25) % 64
	var gm := ""
	for gname in G.GROUPS:
		if G.appro[gname].has(qm):
			gm = gname
	if gm == "":
		qm = q
		gm = "actifs" if G.appro["actifs"].has(q) else str(G.GROUPS[0])
	# La tension du jour est recalculée par social.gd (priorité 31) : forcée juste avant le passage.
	S.q_tension[qm] = 0.9
	G.recent_q[qm] = -1.0
	since = g._ev.next_eid
	G._opinion_day()
	G._protests_day(g._last_day)
	check("tension forte et un groupe sous 0,3 → manifestation", has_event("manifestation", since), "(quartier %s)" % g._quarter_name(qm))
	G.recent_q[qm] = 0.0
	S.q_tension[qm] = 0.0

	# --- Crise ---
	g._money = -100.0
	check("crise déclarable (finances) et budgets jusqu'à 200 %", "finances" in G.declarable() and G.declare("finances") and G.budget_max() == 200)
	for k in 12:
		g._change_budget(10, 10)
	check("budget d'un service porté à 200 % pendant la crise", int(g._budget[10]) == 200)
	g._money = 50000.0
	since = g._ev.next_eid
	await day()
	check("situation normale → fin de crise, budgets ramenés à 150 % au plus", G.crisis.is_empty() and int(g._budget[10]) <= 150 and has_event("crise_fin", since))
	g._budget[10] = 100

	# --- T-GOV-12 : tutelle ---
	g._set_speed(1.0)
	g._money = -5000.0
	g._neg_months = 5
	since = g._ev.next_eid
	g._month_update()
	check("T-GOV-12 : 6e mois négatif → tutelle, jeu non arrêté", G.tutelle and is_equal_approx(g._sim_speed, 1.0) and has_event("tutelle_debut", since))
	g._set_speed(0.0)
	check("tutelle : impôts relevés de 2 points (9 → 11)", int(g._tax[g.Z_RES]) == 11 and int(g._tax_vote[g.Z_RES]) == 11)
	g._change_tax(g.Z_RES, -3)
	check("tutelle : taux bloqués", int(g._tax_vote[g.Z_RES]) == 11)
	var nl: int = g._loans.size()
	g._take_loan()
	check("tutelle : emprunt refusé", g._loans.size() == nl)
	var nb: int = g._bld.size()
	g._money = 900000.0
	g._svc_type = g.S_POWER
	g._place_service(Vector2i(2, 2))
	check("tutelle : investissement de plus de 5 000 gelé", g._bld.size() <= nb)
	var pa: int = P.propose("aide_urgence", -1)
	var pr: int = P.propose("mediateurs", q)
	for k in 20:
		await day()
	check("tutelle : politiques suspendues sauf les aides",
		str(P.list[pid].etat) == "suspendue" and str(P.list[pa].etat) == "active" and str(P.list[pr].etat) == "instruction",
		"(rénovation %s, aide %s, médiateurs %s)" % [str(P.list[pid].etat), str(P.list[pa].etat), str(P.list[pr].etat)])
	# Un vrai mois positif a pu passer pendant les 20 jours : compteur pris tel quel.
	while G.tutelle_pos < 2:
		month(false)
	check("2 mois positifs : toujours sous tutelle", G.tutelle and G.tutelle_pos == 2)
	since = g._ev.next_eid
	month(false)
	check("T-GOV-12 : 3 mois positifs → levée de la tutelle", not G.tutelle and has_event("tutelle_fin", since))

	# --- T-GOV-20 / T-SIM-08 : fin de partie ---
	for k in 6:
		month(true)
	check("T-SIM-08 : solde forcé négatif 6 mois → tutelle", G.tutelle and not G.game_over)
	for k in 11:
		month(true)
	check("T-GOV-20 : 11 mois de tutelle sans redressement → pas de fin", not G.game_over and G.tutelle_neg == 11)
	month(false)
	check("redressement à 11 mois → compteur remis à 0, pas de fin", not G.game_over and G.tutelle_neg == 0)
	for k in 11:
		month(true)
	since = g._ev.next_eid
	g._set_speed(1.0)
	month(true)
	check("T-GOV-20 / T-SIM-08 : 12 mois de tutelle sans redressement → fin de partie (écran, jeu arrêté)",
		G.game_over and has_event("fin_de_partie", since) and is_equal_approx(g._sim_speed, 0.0))
	G._free_mode_on()
	for k in 14:
		month(true)
	check("mode libre : aucune fin de partie ensuite", not G.game_over)
	G.free_mode = false
	G.end_force = 0
	G.tutelle_neg = 0
	for k in 13:
		month(true)
	check("réglage « fin de partie par faillite » désactivé : aucune fin", not G.game_over)
	G.end_force = 1
	var src := ""
	for f in ["city_life.gd", "city_build.gd", "game_scene.gd", "missions.gd", "social.gd", "economy.gd"]:
		src += FileAccess.get_file_as_string("res://bench/" + f)
	check("aucune autre cause n'arrête la partie (plus d'arrêt « FAILLITE » dans le code)", src.find("FAILLITE : la ville est à l'arrêt") < 0)

	# --- Sauvegarde et migration ---
	G.tutelle = true
	G.tutelle_neg = 4
	G.admin_budget = 120
	var n_cons: int = G.consultations.size()
	g._neg_months = 9
	g._save(6)
	await frames(2)
	await g._load(6)
	await frames(2)
	var G2 = g._gov
	check("sauvegarde « gouvernance » : tutelle, compteurs, budget, consultations, mois négatifs",
		G2.tutelle and G2.tutelle_neg == 4 and G2.admin_budget == 120 and G2.consultations.size() == n_cons and g._neg_months == 9)
	G2.load_data({}, 7)
	check("ancienne sauvegarde (sans section) en faillite → chargée sous tutelle ; 30 jours sans fin de partie",
		G2.tutelle and G2.no_end_until == g._last_day + 30)
	G2.end_force = 1
	G2.tutelle_neg = 11
	g._money = -1.0
	G2.on_month(12, true)
	check("pas de fin de partie dans les 30 jours suivant la migration", not G2.game_over)

	print("TEST I-08-03 : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)
