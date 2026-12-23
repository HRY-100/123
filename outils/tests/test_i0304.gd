extends SceneTree
## Intervention I-03-04 : budget des ménages, consommation captée, stocks et prix (09 §6 ;
## 05_02 §C.5, §C.8, §F.2, §F.3 ; décisions D-76 A à D-82 A).
##
## Fonctions seules :
## - budget d'un ménage : épargne qui monte, puis qui paie, puis dette, mois dus, seuil de
##   menace franchi une seule fois ; remboursement de la dette avant l'épargne ;
## - stocks : jamais négatifs, excédent exporté au-delà de 2 mois de besoin ;
## - prix : au plus 1 % par jour, bornés entre 0,8 et 1,2.
## Ville de 4 000 habitants avec agents :
## - captation : Σ recettes captées ≤ Σ dépenses ; chaque quartier qui a un commerce voisin est
##   capté en entier (± 0,1 %) ;
## - T-ECO-03 : les loisirs d'un quartier baissent de X : le lendemain, les recettes des commerces
##   voisins baissent de X (± 5 %) ;
## - T-ECO-03 (critère de la feuille de route) : fermeture d'un grand employeur : la baisse des
##   recettes des commerces voisins égale la part captée des dépenses perdues (± 5 %) ;
## - T-ECO-04 (partie I-03-04) : les licenciés de la fermeture font monter les aides du montant
##   de l'aide chômage ; les impôts des entreprises sont vérifiés en I-03-05 ;
## - INV-09 chaque jour sur 30 jours (ménages, stocks, prix) ;
## - événement `budget_menace` : ménage forcé en déficit ;
## - sauvegarde et rechargement : épargne, dette, mois dus, stocks, prix, dépenses de la veille ;
##   deux chargements, 4 jours : comparaison mesurée (D-89 A ; le critère est T-INT-09).
##     godot --headless --path . -s res://outils/tests/test_i0304.gd

const Cit = preload("res://bench/citizens.gd")
const Eco = preload("res://bench/economy.gd")
const HH = preload("res://bench/households.gd")

var g
var c
var e
var t := 0.0
var started := false
var ok := 0
var ko := 0
var menaces: Array = []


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


func _effacer(s: int) -> void:
	var dir := DirAccess.open("user://")
	for fname in dir.get_files():
		if fname.begins_with("ville_%d." % s):
			dir.remove(fname)


var abonne := false
## Le bus garde ses abonnés d'un chargement à l'autre : on ne s'abonne qu'une fois.
func _abonner() -> void:
	if abonne:
		return
	abonne = true
	g._ev.subscribe("budget_menace", 99, func(r): menaces.append(r))


func _jour() -> void:
	g._clock.run_days(1)
	await frames(2)


func _ville() -> void:
	await g._new_game(0, "Budgets", 900000.0)
	c = g._citizens
	e = g._economy
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	g._set_speed(4.0)
	await create_timer(10.0).timeout
	g._set_speed(0.0)
	await frames(2)
	_abonner()


func _process(delta: float) -> bool:
	t += delta
	if not started and t > 1.0:
		started = true
		_run()
	return false


## Commerce ouvert avec le plus de titulaires.
func _commerce() -> Dictionary:
	var best := {}
	var bn := 0
	for f in e.firms.values():
		if int(f.kind) == g.Z_COM and Eco.held_total(f) > bn:
			bn = Eco.held_total(f)
			best = f
	return best


## Σ dépenses (alimentation + loisirs) des quartiers qui ont au moins un commerce de la bonne
## catégorie dans leur voisinage (les autres partent hors de la ville).
func _captable() -> float:
	var qside: int = int(g.N / g.Q_SIZE)
	var has := [{}, {}]
	for f in e.firms.values():
		var b = g._bld.get(int(f.bld))
		if b == null or int(b.kind) != 2 or float(Eco.held_total(f)) * e._site_factor(b) <= 0.0:
			continue
		var q: int = (int(b.z) / int(g.Q_SIZE)) * qside + int(b.x) / int(g.Q_SIZE)
		has[Eco.shop_cat(b)][q] = true
	var tot := 0.0
	var src := [e._spend_food, e._spend_leis]
	for cat in 2:
		for q in src[cat].size():
			var qx: int = q % qside
			var qz: int = q / qside
			var near := false
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					if has[cat].has((qz + dz) * qside + qx + dx) and qx + dx >= 0 and qx + dx < qside and qz + dz >= 0 and qz + dz < qside:
						near = true
			if near:
				tot += float(src[cat][q])
	return tot


func _comptes() -> String:
	var hh = c.hh
	var s := 0.0
	var d := 0.0
	var a := 0
	for h in hh.n:
		s += float(hh.savings[h]) * hh.weight[h]
		d += float(hh.debt[h]) * hh.weight[h]
		a += int(hh.arrears[h]) * hh.weight[h]
	return "épargne %.0f dette %.0f mois %d pg %.4f pf %.4f sg %.1f sf %.1f capt %.0f chom %.4f" % [s, d, a, e.price_goods, e.price_food, e.stock_goods, e.stock_food, e.captured_total, g._unemployment]


func _suite() -> String:
	var out := []
	for _j in 4:
		await _jour()
		out.append(_comptes())
	return str(out)


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)

	# ---------------------------------------------------------------------------------------
	# Fonctions seules.
	var h0 = HH.new()
	h0.add(-1, 1, -1, 1, 0)
	h0.rent[0] = 600.0
	h0.rest_m[0] = 300.0
	h0.leis_m[0] = 100.0
	h0.budget_day(30)
	var e1 := absf(float(h0.savings[0]) - 200.0 / 30.0) < 1e-3
	h0.rest_m[0] = -2000.0
	h0.leis_m[0] = 0.0
	h0.savings[0] = 50.0
	var m1: Array = h0.budget_day(30)   # 50 − 66,7 : dette 16,7
	var e2 := float(h0.savings[0]) == 0.0 and absf(float(h0.debt[0]) - (2000.0 / 30.0 - 50.0)) < 1e-2 and m1.is_empty()
	var franchi := 0
	for _j in 40:
		franchi += h0.budget_day(30).size()
	var mois_ok := int(h0.arrears[0]) == int(floor(float(h0.debt[0]) / 600.0))
	h0.rest_m[0] = 900.0
	var dette_avant := float(h0.debt[0])
	h0.budget_day(30)
	var e3 := absf(float(h0.debt[0]) - (dette_avant - 30.0)) < 1e-2 and float(h0.savings[0]) == 0.0
	check("budget : épargne +reste après loisirs, déficit payé par l'épargne puis dette, mois dus = dette ÷ loyer, remboursement avant épargne",
		e1 and e2 and mois_ok and e3, "(%s %s %s %s)" % [e1, e2, mois_ok, e3])
	check("budget : seuil de menace (2 mois de loyer) franchi une seule fois", franchi == 1, "(%d)" % franchi)
	var st := true
	var s := 0.0
	for _j in 90:
		var r: Array = Eco._stock_step(s, 80.0, 100.0, 30.0)
		s = r[0]
		st = st and s >= 0.0 and float(r[2]) >= 0.0
	var r2: Array = Eco._stock_step(0.0, 1000.0, 100.0, 1.0)
	check("stocks : jamais négatifs (manque importé), excédent au-delà de 2 mois de besoin exporté",
		st and s == 0.0 and absf(float(r2[0]) - 200.0) < 1e-3 and absf(float(r2[1]) - 700.0) < 1e-3, "(%.1f ; %s)" % [s, str(r2)])
	var p := 1.0
	var pas := true
	for _j in 40:
		var p2 := Eco._price_step(p, 300.0, 100.0)
		pas = pas and absf(p2 - p) <= 0.01 + 1e-6
		p = p2
	var pb := 1.0
	for _j in 40:
		pb = Eco._price_step(pb, 0.0, 100.0)
	check("prix : au plus 1 % par jour, bornés entre 0,8 et 1,2", pas and absf(p - 1.2) < 1e-6 and absf(pb - 0.8) < 1e-6, "(%.3f ; %.3f)" % [p, pb])

	# ---------------------------------------------------------------------------------------
	# Ville.
	await _ville()
	var inv_ok := true
	var inv_txt := ""
	for _j in 30:
		await _jour()
		var bad: int = c.hh.inv09()
		var ei: Array = e.inv09()
		if bad > 0 or not ei.is_empty():
			inv_ok = false
			inv_txt = "jour %d : %d ménages ; %s" % [c.today(), bad, str(ei.slice(0, 2))]
	check("INV-09 chaque jour sur 30 jours (épargne, dette, revenus, loyers, stocks, prix, recettes captées)", inv_ok, inv_txt)
	# Sur les commerces encore ouverts : ceux fermés dans la journée sortent du registre avec leur
	# recette, mais leur part a été captée le matin.
	var com_rev := 0.0
	var com_cap := 0.0
	for f in e.firms.values():
		var b = g._bld.get(int(f.bld))
		if b != null and int(b.kind) == 2:
			com_rev += float(b.get("er", 0.0))
			com_cap += float(b.get("cap_m", 0.0))
	check("recettes des commerces = part captée (§F.2)", com_cap > 0.0 and absf(com_rev - com_cap) <= 0.001 * maxf(1.0, com_rev), "(%.0f / %.0f)" % [com_rev, com_cap])
	e._capture()   # mêmes dépenses (celles du jour) et mêmes commerces que _captable
	var cap := _captable()
	check("captation : Σ captée ≤ Σ dépenses et égale aux dépenses des quartiers qui ont un commerce voisin (± 0,1 %)",
		e.captured_total <= e.spend_total * 1.0001 and absf(e.captured_total - cap) <= 0.001 * maxf(1.0, cap) and e.spend_total > 0.0,
		"(captée %.0f ; captable %.0f ; dépenses %.0f)" % [e.captured_total, cap, e.spend_total])
	print("INFO chômage %.1f %% ; prix biens %.3f, alimentation %.3f ; stocks %.0f / %.0f ; ménages endettés %.1f %% ; reste à vivre médian %.0f €/UC ; aides %.0f €/mois" % [
		g._unemployment * 100.0, e.price_goods, e.price_food, e.stock_goods, e.stock_food, c.hh.in_debt_share * 100.0, c.hh.median_rest_uc, c.hh.aids_m])

	# T-ECO-03 : loisirs d'un quartier en baisse de X.
	var leis: PackedFloat32Array = e._spend_leis.duplicate()
	var food: PackedFloat32Array = e._spend_food.duplicate()
	var qmax := 0
	for q in leis.size():
		if leis[q] > leis[qmax]:
			qmax = q
	e.take_spending(food, leis)
	e._capture()
	var avant: float = e.captured_total
	var x := float(leis[qmax]) * 0.5
	var leis2 := leis.duplicate()
	leis2[qmax] -= x
	e.take_spending(food, leis2)
	e._capture()
	var baisse: float = avant - e.captured_total
	check("T-ECO-03 : loisirs d'un quartier en baisse de X : recettes des commerces voisins en baisse de X (± 5 %)",
		x > 0.0 and absf(baisse - x) <= 0.05 * x, "(X %.0f ; baisse %.0f)" % [x, baisse])

	# T-ECO-03 (critère de 09 §6) et T-ECO-04 : fermeture d'un grand employeur (bureaux,
	# industrie ou ferme). Le jour même, les ménages des licenciés perdent un salaire et
	# reçoivent l'aide chômage ; leurs dépenses baissent ; les commerces voisins perdent la part
	# captée de ces dépenses. Mesuré sur un état figé (revenus recalculés, captation relancée),
	# pour ne pas mêler la croissance de la ville au résultat.
	var fx := {}
	var fxn := 0
	for f2 in e.firms.values():
		if int(f2.kind) != g.Z_COM and Eco.held_total(f2) > fxn:
			fxn = Eco.held_total(f2)
			fx = f2
	c.hh.compute(c)
	e.take_spending(c.hh.spend_q_food, c.hh.spend_q_leis)
	e._capture()
	var cap0: float = e.captured_total
	var capt0 := _captable()
	var aides0: float = c.hh.aids_m
	var ch0 := 0
	for i in c.n_pers:
		ch0 += c._w(i) * int(c._age[i] == 1 and c._job[i] != 1)
	e.close_firm(int(fx.fid), "test")
	var licencies := 0
	for i in c.n_pers:
		licencies += c._w(i) * int(c._age[i] == 1 and c._job[i] != 1)
	licencies -= ch0
	c.hh.compute(c)
	e.take_spending(c.hh.spend_q_food, c.hh.spend_q_leis)
	e._capture()
	var dcap: float = cap0 - e.captured_total
	var dcap_att: float = capt0 - _captable()
	check("T-ECO-03 : fermeture d'un employeur (%d licenciés) : recettes des commerces voisins en baisse du montant attendu (± 5 %%)" % licencies,
		licencies > 0 and dcap_att > 0.0 and absf(dcap - dcap_att) <= 0.05 * dcap_att, "(baisse %.0f ; attendue %.0f)" % [dcap, dcap_att])
	var daides: float = c.hh.aids_m - aides0
	check("T-ECO-04 (partie I-03-04) : aides en hausse, de l'ordre de l'aide chômage × licenciés (± 30 %)",
		licencies > 0 and daides > 0.0 and absf(daides - licencies * HH.AID_UNEMP) <= 0.3 * licencies * HH.AID_UNEMP, "(+%.0f € ; %d × %.0f)" % [daides, licencies, HH.AID_UNEMP])
	await _jour()

	# budget_menace : un ménage forcé en déficit.
	var hm := -1
	for h in c.hh.n:
		if int(c.hh.arrears[h]) == 0 and float(c.hh.rent[h]) > 100.0:
			hm = h
			break
	var hid := int(c.hh.hid[hm])
	c.hh.savings[hm] = 0.0
	c.hh.debt[hm] = float(c.hh.rent[hm]) * 2.5   # 2,5 mois de loyer, compté 1 mois dû la veille :
	c.hh.arrears[hm] = 1                          # le seuil de 2 est franchi au budget du jour
	menaces.clear()
	var vu := false
	for _j in 3:
		await _jour()
		for r in menaces:
			vu = vu or int(r.ids.hid) == hid
		if vu:
			break
	check("budget_menace publié quand la dette dépasse 2 mois de loyer (ids hid, bld ; vals dette, mois)", vu and not menaces.is_empty() and menaces[0].vals.has("dette") and menaces[0].ids.has("bld"), "(%d événements)" % menaces.size())

	# Sauvegarde et rechargement.
	var avant_sv := _comptes()
	var sv: bool = g._save(4)
	var l1: bool = await g._load(4)
	await frames(2)
	c = g._citizens
	e = g._economy
	_abonner()
	var apres := _comptes()
	# La part captée et le chômage sont recalculés au prochain jour : comparés hors de ces champs.
	check("rechargement : épargne, dette, mois dus, prix et stocks identiques ; dépenses de la veille relues",
		sv and l1 and apres.substr(0, apres.find(" capt")) == avant_sv.substr(0, avant_sv.find(" capt")) and e._have_spend and e._spend_leis.size() > 0,
		"(%s / %s)" % [avant_sv.substr(0, 90), apres.substr(0, 90)])
	var suite1 := await _suite()
	var l2: bool = await g._load(4)
	await frames(2)
	c = g._citizens
	e = g._economy
	_abonner()
	var suite2 := await _suite()
	var k := 0
	while k < mini(suite1.length(), suite2.length()) and suite1[k] == suite2[k]:
		k += 1
	# Mesure, pas critère (D-89 A) : dans un même processus, la suite après deux chargements peut
	# s'écarter (cache des itinéraires et durées de trajet gardés d'une partie à l'autre ; écart
	# présent avant L3, sonde journaux_L3/diagnostic). Le critère de déterminisme est T-INT-09
	# (deux processus), lancé dans la série.
	print("MESURE deux chargements dans le même processus, 4 jours : %s" % ("mêmes comptes" if suite1 == suite2
		else "premier écart au caractère %d : « %s » / « %s »" % [k, suite1.substr(maxi(0, k - 60), 160), suite2.substr(maxi(0, k - 60), 160)]))
	_effacer(4)
	print("TEST I-03-04 : %d réussis, %d échecs" % [ok, ko])
	quit()
