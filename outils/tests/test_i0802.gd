extends SceneTree
## Intervention I-08-02 : politiques municipales et dilemmes (09 §8 ; 05_08 §C.3 ; P5.8-D2).
##
## T-OBL-12 / T-INT-05 (rénovation : instruction sans dépense, puis tranches ; écritures
## « politiques » = coût engagé ; Bâtiment et travaux ; qualité des logements ciblés en hausse ;
## résultat mesuré publié), T-GOV-01 à 04, T-GOV-13 (contrats convertis), crochets des 12
## politiques, dilemme « canicule » déclenché par la canicule simulée, sauvegarde.
## T-GOV-05 (approbation des ménages ciblés) et la variante « Urbanisme sans agent » (T-GOV-10)
## viennent avec l'opinion et l'administration (I-08-03).
##     godot --headless --path . -s res://outils/tests/test_i0802.gd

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


## Σ des écritures d'une catégorie depuis l'ouverture (mois en cours + historique).
func spent(cat: String) -> float:
	var L = g._ledger
	var s := float(L.month.get(cat, 0.0))
	for h in L.history:
		s += float(h.ecritures.get(cat, 0.0))
	return s


func q_of(b: Dictionary) -> int:
	var side: int = g.N / g.Q_SIZE
	return (int(b.z) / g.Q_SIZE) * side + int(b.x) / g.Q_SIZE


## Quartier qui a le plus d'immeubles d'habitation.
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


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	await g._new_game(0, "Politiques", 900000.0)
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	await day()
	var P = g._policies
	var E = g._economy
	# I-08-03 : l'instruction passe par l'administration ; services pourvus pour un délai minimal (3 jours).
	for sv in g._gov.SERVICES:
		g._gov.agents_force[sv] = 1000
	var INSTR: int = g._gov.INSTR_MIN

	# --- Catalogue ---
	var champs := true
	for k in P.CATALOG:
		var m: Dictionary = P.CATALOG[k]
		for f in ["nom", "dom", "cout", "mois", "duree", "cible", "travaux", "ind", "sens"]:
			champs = champs and m.has(f)
		champs = champs and P.IND_NAMES.has(str(m.ind))
	check("catalogue : 12 politiques, chacune avec coût, durée, cible, indicateur attendu", P.CATALOG.size() == 12 and champs)

	# --- T-OBL-12 : rénovation ---
	var q := busiest_quarter()
	var res_q := []
	for id in g._bld:
		var b: Dictionary = g._bld[id]
		if int(b.kind) == g.Z_RES and q_of(b) == q:
			b.hp = 40.0
			res_q.append(int(id))
	check("quartier ciblé : immeubles d'habitation abîmés (PV 40)", res_q.size() >= 3, "(%d immeubles, quartier %s)" % [res_q.size(), g._quarter_name(q)])
	# Bâtiment et travaux : au moins deux entreprises de ce type, activité de départ 0,7.
	var btp := []
	var bt_idx := -1
	var lst: Array = E.TYPES[g.Z_IND]
	for k in lst.size():
		if str(lst[k][0]) == E.BTP:
			bt_idx = k
	for f in E.firms.values():
		var b: Dictionary = g._bld[int(f.bld)]
		if int(b.kind) == g.Z_IND and int(b.get("dens", 1)) < 2 and int(b.get("et", -1)) == bt_idx:
			btp.append(int(f.bld))
	if btp.size() < 2:
		for f in E.firms.values():
			var b: Dictionary = g._bld[int(f.bld)]
			if btp.size() >= 3:
				break
			if int(b.kind) == g.Z_IND and int(b.get("dens", 1)) < 2 and not btp.has(int(f.bld)):
				b.et = bt_idx
				btp.append(int(f.bld))
	check("type d'entreprise « Bâtiment et travaux » dans l'industrie", bt_idx >= 0 and btp.size() >= 1, "(%d entreprises)" % btp.size())
	var b_btp: Dictionary = g._bld[btp[0]]
	var rev0: float = E.btp_factor()
	var hp0: float = P.indicator("renovation", q)
	var pol0 := spent("politiques")
	var trav0 := spent("politiques_travaux")
	var e0: int = g._ev.next_eid
	var pid: int = P.propose("renovation", q)
	check("politique proposée : en instruction", pid > 0 and str(P.list[pid].etat) == "instruction")
	check("même politique sur la même cible : refusée", P.propose("renovation", q) == -1)
	for k in INSTR - 1:
		await day()
	check("T-GOV-01 : aucune dépense pendant l'instruction", absf(spent("politiques") - pol0) < 0.01 and absf(spent("politiques_travaux") - trav0) < 0.01
		and str(P.list[pid].etat) == "instruction", "(%s)" % str(P.list[pid].etat))
	await day()
	check("T-GOV-01 : fin de l'instruction : politique active, événement « politique_debut »", str(P.list[pid].etat) == "active" and has_event("politique_debut", e0))
	for b in btp:
		g._bld[b].ea = 0.7
	var rev1: float = E.btp_factor()
	check("T-GOV-04 : commande publique : demande de Bâtiment et travaux en hausse", P.works_orders() >= 1 and rev1 > rev0, "(%.2f → %.2f)" % [rev0, rev1])
	var posts0 := 0
	for b in btp:
		var f: Dictionary = E.firm_at(b)
		for l in 3:
			posts0 += int(f.open[l]) + int(f.held[l])
	for k in 9:
		await day()
	var p: Dictionary = P.list[pid]
	var cout: float = float(P.CATALOG.renovation.cout)
	var attendu: float = cout * 10.0 / 30.0
	check("T-GOV-01 : travaux payés par tranches (10 jours sur 30 : un tiers du coût de départ)", absf(float(p.paye) - attendu) < 1.0, "(payé %.0f, attendu %.0f)" % [float(p.paye), attendu])
	var dtrav := -(spent("politiques_travaux") - trav0)
	var dpol := -(spent("politiques") - pol0)
	check("T-GOV-03 : écritures « politiques » = coût engagé (tranches + coût mensuel au jour le jour)",
		absf(dtrav - float(p.paye)) < 0.01 and dpol > 0.0 and absf(dpol - float(P.CATALOG.renovation.mois) / float(g._month_len()) * 9.0) < 0.05 * dpol + 1.0,
		"(travaux %.0f, mensuel %.1f)" % [dtrav, dpol])
	var hp1: float = P.indicator("renovation", q)
	check("T-GOV-02 : état moyen des logements ciblés en hausse (sans politique : baisse par l'usure)", hp1 > hp0 + 1.0, "(%.1f → %.1f PV)" % [hp0, hp1])
	var posts1 := 0
	var ea_m := 0.0
	for b in btp:
		var f: Dictionary = E.firm_at(b)
		for l in 3:
			posts1 += int(f.open[l]) + int(f.held[l])
		ea_m += float(g._bld[b].ea) / btp.size()
	check("T-GOV-04 : Bâtiment et travaux : activité et postes en hausse pendant les chantiers", ea_m > 0.7 and posts1 >= posts0,
		"(activité 0,70 → %.2f ; postes %d → %d)" % [ea_m, posts0, posts1])
	# Fin anticipée (durée réduite pour le test) : résultat mesuré.
	p.fin = g._last_day + 1
	var e1: int = g._ev.next_eid
	await day()
	await day()
	check("T-GOV-05 (partie mesure) : politique terminée, résultat mesuré publié (« politique_resultat »)",
		not P.list.has(pid) and has_event("politique_resultat", e1) and not P.results.is_empty())
	var r: Dictionary = P.results[P.results.size() - 1]
	check("résultat : valeur finale, projection sans politique (tendance) et écart favorable", str(r.modele) == "renovation" and r.has("projection") and bool(r.favorable),
		"(%.1f → %.1f, projection %.1f)" % [float(r.v0), float(r.v1), float(r.projection)])

	# --- Crochets des autres politiques ---
	var ids := {}
	for k in ["mediateurs", "plantations", "bus_gratuit", "aide_urgence", "aide_installation", "zfe", "bassins", "depollution", "fete_quartier", "logement_social", "renov_thermique"]:
		ids[k] = P.propose(k, q)
	var cap0: float = g._aids.cap_month() if g._aids else 0.0
	var crime0: float = float(g._q_crime[q])
	for k in INSTR + 1:
		await day()
	var tous := true
	for k in ids:
		tous = tous and int(ids[k]) > 0 and P.list.has(int(ids[k])) and str(P.list[int(ids[k])].etat) == "active"
	check("11 autres politiques lancées et actives après l'instruction", tous)
	g._compute_effects()
	for k in 4:
		await frames(1)
	var nn: int = g.N * g.N
	var side: int = g.N / g.Q_SIZE
	var ci: int = ((q / side) * g.Q_SIZE + 2) * g.N + (q % side) * g.Q_SIZE + 2
	check("médiateurs : facteur de criminalité 0,85 dans le quartier", P.factor("crime", q) == 0.85 and P.factor("crime", (q + 1) % 64) == 1.0)
	check("plantations : verdure + 0,2 dans le quartier", P.factor("green", q) == 0.2 and g._cov[4 * nn + ci] >= 0.2, "(%.2f)" % g._cov[4 * nn + ci])
	check("gratuité des bus : prix du trajet et abonnement à 0", g._fleet.trip_price(0) == 0.0 and g._fleet.sub_month() == 0.0)
	var cap_sans: float = g._aids.CAP_PER_HAB * float(g._pop) * float(g._budget.get(g.B_AID, 100)) / 100.0 if g._aids else 0.0
	check("aide d'urgence : plafond × 1,5 (même population)", g._aids == null or (P.factor("aid_cap") == 1.5 and absf(g._aids.cap_month() - 1.5 * cap_sans) < 0.01 * maxf(1.0, cap_sans) + 0.01),
		"(%.0f sans, %.0f avec)" % [cap_sans, g._aids.cap_month() if g._aids else 0.0])
	check("aide à l'installation : reprise × 1,5 ; zone à faibles émissions : voiture × 1,3", P.factor("reopen", q) == 1.5 and P.factor("car_cost", q) == 1.3)
	check("bassins : risque d'inondation ÷ 2 dans le quartier (rétention)", g._environ.retention.has(q))
	check("fête de quartier : fête dans le quartier", int(g._social.fete_q.get(q, -999)) >= g._last_day - INSTR - 2)
	var soc := 0
	for id in res_q:
		soc += int(g._bld.has(id) and bool(g._bld[id].get("soc", false)))
	check("logements sociaux : un immeuble du quartier passé en logement social au début", soc >= 1, "(%d)" % soc)
	check("rénovation thermique : active dans le quartier", P.active_in("renov_thermique", q) and not P.active_in("renov_thermique", (q + 1) % 64))
	var soil_q: float = P.indicator("depollution", q)
	check("dépollution : sols du quartier sous 0,2", soil_q < 0.2, "(%.3f)" % soil_q)

	# --- Suspension faute de fonds ---
	var cash: float = g._money
	g._ledger.post("ajustement", -cash)
	var sp0 := spent("politiques") + spent("politiques_travaux")
	await day()
	var sp1 := spent("politiques") + spent("politiques_travaux")
	check("fonds insuffisants : politiques suspendues (effets coupés), aucune écriture « politiques »", str(P.list[int(ids.mediateurs)].etat) == "suspendue" and not P.active_in("mediateurs", q) and absf(sp1 - sp0) < 0.01,
		"(%s, politiques %.1f)" % [str(P.list[int(ids.mediateurs)].etat), sp1 - sp0])
	g._ledger.post("ajustement", cash)
	await day()
	check("fonds revenus : politiques reprises", str(P.list[int(ids.mediateurs)].etat) == "active")

	# --- Contrats (dilemmes) ---
	var nc: int = P.contracts().size()
	g._missions._dilemma = {"id": "essai", "title": "Essai de contrat", "text": "", "a": ["Oui", {"contract": [3, -400]}], "b": ["Non", {}]}
	g._missions._choose(0)
	g._set_speed(0.0)
	var cm: float = P.contracts_month()
	g._monthly_flows()
	check("contrat d'un dilemme : politique « contrat », montant mensuel au bilan (décisions)", P.contracts().size() == nc + 1 and absf(g._flow_deals - cm) < 0.01 and cm <= -400.0 + 0.01,
		"(%.0f)" % cm)
	P.on_month()
	var c1: Dictionary = P.contracts()[P.contracts().size() - 1]
	check("contrat : un mois de moins à la clôture", int(c1.mois_restants) == 2)
	check("contrats : plus aucune écriture dans _contracts", g._contracts.is_empty())

	# --- Dilemme « canicule » ---
	var cl = g._climate
	var M = g._missions
	M._dilemma = {}
	cl.force_heatwave(g._last_day, 4)
	cl.heatwave = true
	cl.hw_start = g._last_day
	M.on_day()
	await frames(2)
	check("canicule simulée → dilemme « canicule » ; texte « service météo », sans organisme réel",
		str(M._dilemma.get("id", "")) == "canicule" and str(M._dilemma.text).find("service météo") >= 0 and str(M._dilemma.text).find("France") < 0, str(M._dilemma.get("text", "")))
	M._choose(1)
	g._set_speed(0.0)
	var src := FileAccess.get_file_as_string("res://bench/missions.gd")
	check("dilemmes : plus de tirage au hasard de la canicule, aucun nom d'événement réel", src.find("Tour de France") < 0 and src.find("Météo-France") < 0)
	M._dilemma = {}
	M.on_day()
	check("une seule proposition par canicule", M._dilemma.is_empty())

	# --- Sauvegarde ---
	var n_list: int = P.list.size()
	var n_res: int = P.results.size()
	var etat_m := str(P.list[int(ids.mediateurs)].etat)
	g._save(6)
	await frames(2)
	await g._load(6)
	await frames(2)
	var P2 = g._policies
	check("sauvegarde : politiques, contrats et résultats relus", P2.list.size() == n_list and P2.results.size() == n_res
		and str(P2.list[int(ids.mediateurs)].etat) == etat_m and P2.active_in("mediateurs", q) and g._environ.retention.has(q),
		"(%d/%d, %d/%d)" % [P2.list.size(), n_list, P2.results.size(), n_res])
	# T-GOV-13 : sauvegarde sans section « politiques » : contrats convertis, même montant et durée.
	P2.load_data({}, [[5, 900.0, "Foyer"], [2, -400.0, "Grève"]])
	check("T-GOV-13 : sans section « politiques » : contrats convertis en politiques « contrat » (montant, durée)",
		P2.contracts().size() == 2 and absf(P2.contracts_month() - 500.0) < 0.01 and P2.list.size() == 2)

	print("TEST I-08-02 : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)
