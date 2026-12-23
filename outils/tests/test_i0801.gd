extends SceneTree
## Intervention I-08-01 : budget en sections, tranches, fiscalité différée (09 §8 ; 05_08 §C.1,
## §C.2 ; P5.8-D1).
##
## T-GOV-06 (grand livre : Σ des écritures = variation du solde ; aucune écriture de _money hors
## ledger.gd), T-GOV-07 (impôt différé : recettes inchangées le jour même, en hausse le mois
## suivant ; attractivité en baisse), T-GOV-08 (borne 0-20 sur tous les chemins), T-GOV-09
## (équipement à 12 000 : tranches pendant le chantier ; tranche impossible → chantier suspendu),
## T-GOV-14 (bilan mensuel hors impôt foncier inchangé), impôt foncier, sauvegarde.
##     godot --headless --path . -s res://outils/tests/test_i0801.gd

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


## Fichiers .gd de bench/ qui écrivent game._money hors du grand livre.
func money_writers() -> Array:
	var out := []
	var re := RegEx.new()
	re.compile("(^|[^.\\w])(game\\.|g\\.)?_money\\s*(\\+|-|\\*|/)?=[^=]")
	var dir := DirAccess.open("res://bench")
	for f in dir.get_files():
		if not f.ends_with(".gd") or f == "ledger.gd":
			continue
		var txt := FileAccess.get_file_as_string("res://bench/" + f)
		var n := 0
		for line in txt.split("\n"):
			var l := line.strip_edges()
			if l.begins_with("#"):
				continue
			if re.search(line) != null:
				out.append("%s:%d" % [f, n + 1])
			n += 1
	return out


func free_spot(size: Vector2i) -> Vector2i:
	var N: int = g.N
	for z in range(2, N - 2):
		for x in range(2, N - 2):
			var c := Vector2i(x, z)
			if g._service_spot_ok(c, size) and g._service_victims(c, size).is_empty():
				return c
	for z in range(2, N - 2):
		for x in range(2, N - 2):
			if g._service_spot_ok(Vector2i(x, z), size):
				return Vector2i(x, z)
	return Vector2i(-1, -1)


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	await g._new_game(0, "Budget", 900000.0)
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	await day()
	await day()
	var L = g._ledger
	check("auto_city : centrales et dépôts (plus de 5 000) engagés puis soldés à la fin de leur chantier",
		L.engagements.is_empty() and L.engaged_left() < 0.01, "(%d engagements, reste %.0f)" % [L.engagements.size(), L.engaged_left()])

	# --- T-GOV-06 : grand livre ---
	var m0: float = g._money
	var c0: float = L.cumul
	for k in 5:
		await day()
	var dm: float = g._money - m0
	var dc: float = L.cumul - c0
	check("T-GOV-06 : Σ des écritures = variation du solde (5 jours) et écart du grand livre nul",
		absf(dm - dc) < 0.01 and absf(L.ecart()) < 0.01, "(Δ solde %.2f, Σ écritures %.2f, écart %.4f)" % [dm, dc, L.ecart()])
	var w := money_writers()
	check("T-GOV-06 : aucune écriture de _money hors ledger.gd (contrôle du code)", w.is_empty(), str(w))
	var sec: Dictionary = L.by_section(L.month)
	var tot_sec := 0.0
	for k in sec.keys():
		tot_sec += float(sec[k])
	check("sections : la somme des sections = la somme des écritures du mois", absf(tot_sec - L.total_of(L.month)) < 0.01,
		"(%.2f contre %.2f)" % [tot_sec, L.total_of(L.month)])
	check("sections : impôts en recettes, entretien en fonctionnement, travaux en investissement, emprunts en dette",
		L.SECTIONS.impots_menages == "recettes" and L.SECTIONS.impot_foncier == "recettes" and L.SECTIONS.services == "fonctionnement"
		and L.SECTIONS.travaux == "investissement" and L.SECTIONS.emprunts == "dette")
	var eb: float = L.epargne_brute(L.month)
	check("épargne brute = recettes − dépenses de fonctionnement", absf(eb - (float(sec.recettes) + float(sec.fonctionnement))) < 0.01, "(%.1f)" % eb)
	check("impôt foncier écrit au grand livre (catégorie impot_foncier)", float(L.month.get("impot_foncier", 0.0)) > 0.0,
		"(%.1f)" % float(L.month.get("impot_foncier", 0.0)))

	# --- impôt foncier et T-GOV-14 ---
	var net3: float = g._monthly_flows()
	var fonc3: float = g._flow_fonc
	var inc3: float = g._flow_income
	g._tax_fonc = 0
	var net0: float = g._monthly_flows()
	g._tax_fonc = 3
	g._monthly_flows()
	check("impôt foncier au taux 3 : bas (moins de 5 % des recettes fiscales)", fonc3 > 0.0 and fonc3 < 0.05 * inc3,
		"(%.0f sur %.0f)" % [fonc3, inc3])
	check("T-GOV-14 : bilan mensuel hors impôt foncier inchangé (± 5 %)", absf((net3 - fonc3) - net0) <= 0.05 * maxf(1.0, absf(net0)),
		"(%.0f − %.0f contre %.0f)" % [net3, fonc3, net0])
	var rb := -1
	for id in g._bld:
		if int(g._bld[id].kind) == g.Z_RES and g._land[int(g._bld[id].z) * g.N + int(g._bld[id].x)] > 0.2:
			rb = int(id)
			break
	var r3: float = g._citizens.hh.market_rent(g, g._bld[rb], 1)
	g._tax_fonc = 13
	var r13: float = g._citizens.hh.market_rent(g, g._bld[rb], 1)
	g._tax_fonc = 3
	check("impôt foncier relevé (3 → 13) : répercuté dans le loyer de marché (révision du bail)", r13 > r3, "(%.1f → %.1f)" % [r3, r13])

	# --- T-GOV-07 : impôt différé ---
	g._pop = maxf(float(g._pop), 400.0)
	g._monthly_flows()
	var inc_av: float = g._flow_income_res
	var att_av: float = g.attractiveness()
	var e0: int = g._ev.next_eid
	g._change_tax(g.Z_RES, 6)
	g._monthly_flows()
	var inc_jour: float = g._flow_income_res
	check("T-GOV-07 : taux voté 15, taux appliqué toujours 9 le jour même", int(g._tax_vote[g.Z_RES]) == 15 and int(g._tax[g.Z_RES]) == 9)
	check("T-GOV-07 : recettes des ménages inchangées le jour même", absf(inc_jour - inc_av) < 0.01, "(%.1f → %.1f)" % [inc_av, inc_jour])
	check("T-GOV-07 : événement « taux_impot » avec l'ancien et le nouveau taux", has_event("taux_impot", e0))
	g._apply_tax_votes()   # clôture du mois
	g._monthly_flows()
	var inc_mois: float = g._flow_income_res
	var att_ap: float = g.attractiveness()
	check("T-GOV-07 : recettes des ménages en hausse le mois suivant (× 15 ÷ 9)", inc_mois > inc_av * 1.5, "(%.1f → %.1f)" % [inc_av, inc_mois])
	g._tax[g.Z_RES] = 9   # même état de la ville, taux de départ : référence
	var att_ref: float = g.attractiveness()
	g._tax[g.Z_RES] = 15
	check("T-GOV-07 : attractivité en baisse après la clôture (− 2 % par point au-dessus de 9 : × 0,88)", att_ap < att_ref and absf(att_ap - 0.88 * att_ref) < 1e-4,
		"(%.3f contre %.3f au taux 9 ; avant la clôture %.3f)" % [att_ap, att_ref, att_av])
	g._change_tax(g.Z_RES, -6)
	g._apply_tax_votes()

	# --- T-GOV-08 : borne ---
	g._change_tax(g.Z_COM, 30)
	g._apply_tax_votes()
	var hi := int(g._tax[g.Z_COM])
	g._change_tax(g.Z_COM, -50)
	g._change_tax(0, 40)
	g._apply_tax_votes()
	check("T-GOV-08 : impôt borné à 20 et à 0 (zones et foncier)", hi == 20 and int(g._tax[g.Z_COM]) == 0 and g._tax_fonc == 20,
		"(%d, %d, %d)" % [hi, int(g._tax[g.Z_COM]), g._tax_fonc])
	var mtxt := FileAccess.get_file_as_string("res://bench/missions.gd")
	check("T-GOV-08 : les dilemmes passent par _change_tax (aucune écriture directe de _tax)", mtxt.find("_tax[int(z)] =") < 0 and mtxt.find("_change_tax(") >= 0)
	g._change_tax(g.Z_COM, 9)
	g._change_tax(0, -17)
	g._apply_tax_votes()

	# --- T-GOV-09 : investissement par tranches ---
	var sz: Vector2i = g.SVC[g.S_INCIN].size
	var spot := free_spot(sz)
	check("emplacement libre pour un incinérateur (12 000)", spot.x >= 0, str(spot))
	g._svc_type = g.S_INCIN
	var dem: float = float(g._service_victims(spot, sz).size() * g.COST_ERASE)   # démolitions : payées tout de suite
	var mb: float = g._money
	var before := {}
	for id in g._bld:
		before[id] = true
	g._place_service(spot)
	var nid := -1
	for id in g._bld:
		if not before.has(id):
			nid = int(id)
	var jours: int = g.new_works_days(12000)
	var e: Dictionary = L.engagements.get(nid, {})
	var paye0: float = mb - g._money
	check("T-GOV-09 : incinérateur engagé (12 000), première tranche seulement à la pose", nid >= 0 and not e.is_empty() and absf(float(e.get("total", 0.0)) - 12000.0) < 0.01
		and absf(paye0 - dem - 12000.0 / jours) < 0.01,
		"(payé %.0f dont démolitions %.0f, %d tranches)" % [paye0, dem, jours])
	var bn: Dictionary = g._bld[nid]
	g._compute_effects()
	check("T-GOV-09 : chantier neuf de %d jours, équipement hors service pendant le chantier" % jours,
		g.in_works(bn) and absf(float(bn.build) - jours * g.DAY_LENGTH) < 0.1 and not g._fx_list.has(bn))
	# Une journée de chantier : la deuxième tranche est payée.
	g._advance_city(g.DAY_LENGTH)
	var mt: float = g._money
	var s1: Array = L.tranche_day()
	var paye1: float = float(L.engagements[nid].paye)
	check("T-GOV-09 : après un jour de chantier, deux tranches payées", s1.is_empty() and absf(paye1 - 2.0 * 12000.0 / jours) < 1.0,
		"(payé %.0f)" % paye1)
	# Tranche impossible : chantier suspendu, le chantier n'avance plus.
	var cash: float = g._money
	L.post("ajustement", -cash + 10.0)
	g._advance_city(g.DAY_LENGTH)
	var s2: Array = L.tranche_day()
	var bt_s: float = float(bn.build)
	g._advance_city(g.DAY_LENGTH)
	check("T-GOV-09 : tranche impossible → chantier suspendu, sans dette (solde inchangé)", s2.has(nid) and bool(bn.get("susp", false)) and absf(g._money - 10.0) < 0.01)
	check("T-GOV-09 : chantier suspendu : il n'avance plus", absf(float(bn.build) - bt_s) < 0.001, "(%.1f → %.1f)" % [bt_s, float(bn.build)])
	L.post("ajustement", cash - 10.0)
	L.tranche_day()
	check("T-GOV-09 : fonds revenus → tranche payée, chantier repris", not bool(bn.get("susp", false)))
	for k in jours + 1:
		g._advance_city(g.DAY_LENGTH)
		L.tranche_day()
	check("T-GOV-09 : fin du chantier : 12 000 payés au total, équipement en service, engagement clos",
		not L.engagements.has(nid) and not g.in_works(bn) and not bn.has("works"), "(reste %.0f)" % L.engaged_left())
	check("aucune catégorie inconnue au grand livre", L.categories_inconnues == 0)

	# Annulation d'un équipement engagé : ce qui a été payé est rendu.
	var spot2 := free_spot(sz)
	var m_av: float = g._money
	before.clear()
	for id in g._bld:
		before[id] = true
	g._place_service(spot2)
	var nid2 := -1
	for id in g._bld:
		if not before.has(id):
			nid2 = int(id)
	g._undo_last()
	check("annulation d'un équipement engagé : bâtiment retiré, engagement annulé, tranches remboursées",
		nid2 >= 0 and not g._bld.has(nid2) and not L.engagements.has(nid2) and absf(g._money - m_av) < 1.0, "(%.0f → %.0f)" % [m_av, g._money])

	# --- Sauvegarde ---
	var spot3 := free_spot(sz)
	before.clear()
	for id in g._bld:
		before[id] = true
	g._place_service(spot3)
	var nid3 := -1
	for id in g._bld:
		if not before.has(id):
			nid3 = int(id)
	g._change_tax(g.Z_IND, 2)
	g._change_tax(0, 1)
	var tot3: float = float(L.engagements[nid3].total)
	var paye3: float = float(L.engagements[nid3].paye)
	g._save(6)
	await frames(2)
	await g._load(6)
	await frames(2)
	var L2 = g._ledger
	check("sauvegarde : taux votés et impôt foncier relus", int(g._tax_vote[g.Z_IND]) == 11 and int(g._tax[g.Z_IND]) == 9 and g._tax_fonc_vote == 4 and g._tax_fonc == 3,
		"(%d/%d, %d/%d)" % [int(g._tax_vote[g.Z_IND]), int(g._tax[g.Z_IND]), g._tax_fonc_vote, g._tax_fonc])
	check("sauvegarde : engagement relu (total, payé) et chantier neuf hors service",
		L2.engagements.has(nid3) and absf(float(L2.engagements[nid3].total) - tot3) < 0.01 and absf(float(L2.engagements[nid3].paye) - paye3) < 0.01
		and g._bld.has(nid3) and g.in_works(g._bld[nid3]))
	# Sans section « fiscal » ni engagements (sauvegarde antérieure) : taux votés = appliqués, foncier 3.
	g._tax[g.Z_IND] = 12
	g._tax_fonc = 7
	g._load_fiscal(null)
	L2.load_data({"month": {}, "history": []})
	check("sauvegarde antérieure (sans « fiscal ») : taux votés = taux appliqués, impôt foncier à 3, aucun engagement",
		int(g._tax_vote[g.Z_IND]) == 12 and g._tax_fonc == 3 and g._tax_fonc_vote == 3 and L2.engagements.is_empty())

	print("TEST I-08-01 : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)
