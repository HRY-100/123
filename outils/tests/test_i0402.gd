extends SceneTree
## Intervention I-04-02 : parcours de précarité et foyers (09 §7 ; 05_03 §C.7, §C.8 ; décisions
## D-99 A à D-104 A).
##
## - T-LOG-01 : licenciement de l'unique actif d'un ménage au loyer élevé : taux d'effort > 0,33
##   et état « Difficulté » le lendemain ;
## - T-LOG-02 : aide au logement (fonctions seules) : un ménage aidé n'a aucun impayé sur 3 mois,
##   le témoin identique sans aide est en impayé ; en ville : aides versées au grand livre ;
## - T-LOG-08 : ménages forcés en dette : Impayé → Procédure (arriérés ≥ 3 mois) → expulsion après
##   30 jours de procédure ; sans foyer : tiers ou rue ; foyer construit : les sans-abri y entrent ;
##   expulsé avec une place libre : « Hébergé » en foyer ; sans-abri = Σ personnes à la rue ;
## - aucun ménage sans état ; états cohérents avec le logement ; rechargement : mêmes états.
##     godot --headless --path . -s res://outils/tests/test_i0402.gd

const HH = preload("res://bench/households.gd")

var g
var c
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
	if not started and t > 1.0:
		started = true
		_run()
	return false


func _effacer(s: int) -> void:
	var dir := DirAccess.open("user://")
	for fname in dir.get_files():
		if fname.begins_with("ville_%d." % s):
			dir.remove(fname)


func _ville() -> void:
	await g._new_game(0, "Précarité", 900000.0)
	c = g._citizens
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


func _jour() -> void:
	g._clock.run_days(1)
	await frames(2)


## Adultes seuls (actifs), logés, Normal, de poids 1, avec agent, sans ceux de « sauf » ; ils
## sont licenciés : avec l'aide chômage seule, aucun logement n'est abordable (relogement exclu).
func _choisir(k: int, sauf: Array) -> Array:
	var out := []
	for h in c.hh.n:
		if out.size() >= k:
			break
		var hid := int(c.hh.hid[h])
		if sauf.has(hid) or int(c.hh.weight[h]) != 1 or not c.hh.housed(h) or int(c.hh.hstate[h]) != HH.HS_NORMAL:
			continue
		if int(c.hh.size[h]) != 1 or float(c.hh.rent[h]) <= 0.0 or not c.hh_has_agents(h) or int(c._age[c.hh.member(h, 0)]) != 1:
			continue
		out.append(hid)
	for hid in out:
		var h := int(c.hh.index_of_hid[hid])
		var i: int = c.hh.member(h, 0)
		if int(c._job[i]) == 1:
			c.fire(i, "test")
		# Pas de mise en couple à leur initiative (réglage de test de la démographie) : le ménage
		# suivi garderait sinon son parcours dans un autre ménage (correctif de fin de lot L4).
		g._demography.force_couple[int(c._pid[i])] = 0.0
	return out


## États cohérents avec le logement : [écarts, détail].
func _coherence() -> Array:
	var e := 0
	var det := ""
	for h in c.hh.n:
		var s := int(c.hh.hstate[h])
		var bad := false
		if s < 0 or s > HH.HS_RUE or s == HH.HS_EXPULSE:
			bad = true
		elif s <= HH.HS_PROC:
			bad = not g._bld.has(int(c.hh.home[h])) or int(c.hh.unit[h]) > 2
		elif s == HH.HS_HEBERGE:
			bad = not g._bld.has(int(c.hh.home[h])) or c.hh_has_agents(h) or float(c.hh.rent[h]) != 0.0
		else:
			bad = int(c.hh.home[h]) != -1 or c.hh_has_agents(h) or float(c.hh.rent[h]) != 0.0
		if bad:
			e += 1
			if det == "":
				det = " ; ex. hid %d état %d bâtiment %d" % [int(c.hh.hid[h]), s, int(c.hh.home[h])]
	return [e, det]


## Expulsions publiées depuis « mark » : hid → [jour de l'événement, issue]. Renvoie le nouveau repère.
func _releve_exp(expulsions: Dictionary, mark: int) -> int:
	for r in g._ev.recents:
		if int(r.id) >= mark and str(r.kind) == "expulsion_locative":
			expulsions[int(r.ids.hid)] = [int(r.day), str(r.vals.issue)]
	return int(g._ev.next_eid)


func _poser_foyer() -> int:
	# Fonds du test : après 40 jours (aides au logement versées), la caisse peut ne plus couvrir le
	# foyer et _place_service refuse sans rien poser (correctif de fin de lot L4).
	g._money = maxf(float(g._money), 1000000.0)
	g._svc_type = g.S_SHELTER
	var size: Vector2i = g.SVC[g.S_SHELTER].size
	# Deux passes : sans démolition, puis en démolissant seulement des bâtiments qui ne sont pas
	# des logements (la ville du test est pleine ; correctif de fin de lot L4).
	for passe in 2:
		for z in range(2, g.N - 4):
			for x in range(2, g.N - 4):
				var o := Vector2i(x, z)
				if not g._service_spot_ok(o, size):
					continue
				var vict: Array = g._service_victims(o, size)
				if passe == 0 and not vict.is_empty():
					continue
				var habite := false
				for vid in vict:
					habite = habite or int(g._bld[vid].kind) == g.Z_RES
				if habite:
					continue
				g._place_service(o)
				for id in g._bld.keys():
					var b: Dictionary = g._bld[id]
					if int(b.kind) == g.S_SHELTER and int(b.x) == x and int(b.z) == z:
						b.build = 0.0
						return int(id)
				return -1
	return -1


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)

	# --- T-LOG-02, fonctions seules : aide au logement et témoin sans aide, 3 mois de budget.
	var aide := HH.housing_aid(700.0, 1100.0, 1.0)
	check("T-LOG-02 : aide = clamp(loyer − 0,25 × revenu, 0, 0,6 × loyer) sous 1 400 € par UC", absf(aide - 420.0) < 0.01, "(%.2f)" % aide)
	check("T-LOG-02 : aucune aide au-dessus de 1 400 € par UC", HH.housing_aid(700.0, 3000.0, 2.0) == 0.0)
	var hb = HH.new()
	hb.add(1, 0, 1, 1, 0)
	hb.add(1, 0, 2, 1, 0)
	for h in 2:
		hb.income[h] = 1100.0
		hb.rent[h] = 700.0
		hb.food_m[h] = 400.0
		hb.fixed_m[h] = 100.0
		hb.aid_h[h] = HH.housing_aid(700.0, 1100.0, 1.0) if h == 0 else 0.0
		hb.rest_m[h] = hb.income[h] + hb.aid_h[h] - hb.rent[h] - hb.food_m[h] - hb.fixed_m[h]
		hb.leis_m[h] = maxf(0.0, HH.LEISURE_SHARE * hb.rest_m[h])
	var impaye := [false, false]
	for _j in 90:
		hb.budget_day(30)
		for h in 2:
			impaye[h] = impaye[h] or float(hb.debt[h]) > 0.0
	# Impayé dès qu'une dette existe (D-106 A) : 300 € de dette pour 700 € de loyer font 0 mois
	# d'arriérés entiers ; le critère d'arriérés ≥ 1 était faux (correctif de fin de lot L4).
	check("T-LOG-02 : ménage aidé sans impayé sur 3 mois ; témoin sans aide en impayé",
		not impaye[0] and impaye[1] and float(hb.debt[1]) > 0.0, "(dette aidé %.0f, témoin %.0f, arriérés %d)" % [float(hb.debt[0]), float(hb.debt[1]), int(hb.arrears[1])])

	await _ville()
	for id in g._bld.keys():   # sans foyer au départ (cas « tiers ou rue »)
		if int(g._bld[id].kind) == g.S_SHELTER:
			g._remove_building(id)
	await _jour()
	var co := _coherence()
	check("aucun ménage sans état ; états cohérents avec le logement", int(co[0]) == 0, "(%d écarts%s)" % [int(co[0]), str(co[1])])
	var aides_lu: float = float(g._ledger.month.get("aides_logement", 0.0))
	check("T-LOG-02 : aides au logement versées (ménages aidés, grand livre « aides_logement »)",
		c.hh.housing_aid_n > 0 and c.hh.housing_aid_m > 0.0 and aides_lu < 0.0, "(%d ménages, %.0f €/mois, grand livre %.3f)" % [c.hh.housing_aid_n, c.hh.housing_aid_m, aides_lu])

	# --- T-LOG-01 : licenciement de l'unique actif, loyer élevé.
	var h1 := -1
	for h in c.hh.n:
		if int(c.hh.weight[h]) != 1 or not c.hh_has_agents(h) or int(c.hh.hstate[h]) != HH.HS_NORMAL:
			continue
		# Lot 5+ (I-05-00) : pas un ménage qui fait ses comptes le lendemain (D-113 A) : il pourrait
		# déménager vers moins cher pour son taux d'effort (règle juste) avant le contrôle.
		if posmod(int(c.hh.hid[h]), c.DEMO_YEAR_DAYS) == posmod(c.today() + 1, c.DEMO_YEAR_DAYS):
			continue
		var actifs := 0
		var occ := -1
		for k in c.hh.size[h]:
			var i: int = c.hh.member(h, k)
			if int(c._age[i]) == 1:
				actifs += 1
				if int(c._job[i]) == 1:
					occ = i
			elif int(c._age[i]) == 2:
				actifs += 10   # pas de senior (pension)
		if actifs == 1 and occ >= 0:
			h1 = h
			break
	var hid1 := int(c.hh.hid[h1]) if h1 >= 0 else -1
	if h1 >= 0:
		c.hh.rent[h1] = 1300.0   # loyer élevé (forcé) : l'aide plafonnée à 60 % ne suffit pas
		for k in c.hh.size[h1]:
			var i: int = c.hh.member(h1, k)
			if int(c._age[i]) == 1:
				c.fire(i, "test")
		c.hh.debt[h1] = 0.0
		await _jour()
		h1 = int(c.hh.index_of_hid.get(hid1, -1))
	check("T-LOG-01 : licenciement de l'unique actif : effort > 0,33 et état « Difficulté » le lendemain",
		h1 >= 0 and c.hh.effort(h1) > 0.33 and int(c.hh.hstate[h1]) >= HH.HS_DIFF,
		"(effort %.2f, état %s)" % [c.hh.effort(h1) if h1 >= 0 else -1.0, HH.HS_NAMES[int(c.hh.hstate[h1])] if h1 >= 0 else "?"])

	# --- T-LOG-08 : groupe A (8 ménages, sans foyer), groupe B (3 ménages, 5 jours plus tard).
	var a := _choisir(8, [hid1])
	var bgr := _choisir(3, a + [hid1])
	var expulsions := {}   # hid → [jour, issue]
	# Relevé le jour même dans « recents » (le bus ne livre aux abonnés que le lendemain), avec
	# le jour de l'événement (correctif de fin de lot L4).
	var mark: int = g._ev.next_eid
	var suivi := {}   # hid → {impaye, proc, expulse, issue, bld, lodge}
	var disparus := {}   # hid disparus avant leur expulsion
	for hid in a + bgr:
		suivi[hid] = {"impaye": -1, "proc": -1, "fin": -1, "etat": -1, "lodge": -1, "bld": -2}
	var debut_b := -1
	var foyer := -1
	var foyer_entres := 0
	var rue_avant_foyer := 0
	var ecarts_sa := 0
	for j in 45:
		var jour: int = c.today()
		for hid in a + bgr:
			if bgr.has(hid) and (debut_b < 0 or jour < debut_b):
				continue
			var h := int(c.hh.index_of_hid.get(hid, -1))
			if h >= 0 and c.hh.housed(h):
				c.hh.debt[h] = 4.0 * maxf(1.0, float(c.hh.rent[h]))
			if h >= 0 and c.hh_has_agents(h):   # reste sans emploi (une embauche le rendrait solvable)
				var i: int = c.hh.member(h, 0)
				if int(c._job[i]) == 1:
					c.fire(i, "test")
			if h >= 0:
				# Chômage récent : sans cela, la règle de départ pour chômage de longue durée (05_01,
				# D-47 A ; une année de vie = 3 jours) fait partir le ménage avant la fin de son
				# parcours (correctif de fin de lot L4). Aussi après l'expulsion (sans agent).
				for k in c.hh.size[h]:
					var m: int = c.hh.member(h, k)
					if int(c._age[m]) == 1 and int(c._unemp[m]) >= 0:
						c._unemp[m] = c.today()
		if j == 5:
			debut_b = jour
		await _jour()
		mark = _releve_exp(expulsions, mark)
		var auj: int = c.today() - 1   # jour traité
		var finis_a := 0
		for hid in a + bgr:
			var h := int(c.hh.index_of_hid.get(hid, -1))
			var e: Dictionary = suivi[hid]
			if h < 0:
				# Disparu avant son expulsion (mis en couple comme partenaire d'un autre adulte seul,
				# départ) : hors de l'évaluation, compté (correctif de fin de lot L4).
				if int(e.fin) < 0 and not expulsions.has(hid):
					disparus[hid] = true
				elif int(e.fin) < 0:   # expulsé puis parti le même jour : issue de l'événement
					e.fin = int(expulsions[hid][0])
					var iss := str(expulsions[hid][1])
					e.etat = HH.HS_RUE if iss == "rue" else (HH.HS_HEBERGE if iss == "heberge" else HH.HS_NORMAL)
					e.lodge = 1 if foyer < 0 else 0
					e.bld = -1 if iss == "rue" else foyer
				if a.has(hid) and (int(e.fin) >= 0 or disparus.has(hid)):
					finis_a += 1
				continue
			var s := int(c.hh.hstate[h])
			if s == HH.HS_IMPAYE and int(e.impaye) < 0:
				e.impaye = auj
			if s == HH.HS_PROC and int(e.proc) < 0:
				e.proc = int(c.hh.state_since[h])
			if expulsions.has(hid) and int(e.fin) < 0:
				e.fin = int(expulsions[hid][0])
				e.etat = s
				e.lodge = int(c.hh.lodge[h])
				e.bld = int(c.hh.home[h])
			if a.has(hid) and int(e.fin) >= 0:
				finis_a += 1
		# Sans-abri dérivés : _street = Σ personnes à la rue, _homeless = rue + hébergés.
		var rue := 0
		var heb := 0
		for h in c.hh.n:
			if int(c.hh.hstate[h]) == HH.HS_RUE:
				rue += int(c.hh.size[h]) * int(c.hh.weight[h])
			elif int(c.hh.hstate[h]) == HH.HS_HEBERGE:
				heb += int(c.hh.size[h]) * int(c.hh.weight[h])
		if int(g._street) != rue or int(g._homeless) != rue + heb:
			ecarts_sa += 1
		# Groupe A expulsé : un foyer est construit ; les sans-abri y entrent le lendemain.
		if foyer < 0 and finis_a == a.size():
			for hid in a:
				var h := int(c.hh.index_of_hid.get(hid, -1))
				if h >= 0 and int(c.hh.hstate[h]) == HH.HS_RUE:
					rue_avant_foyer += 1
			foyer = _poser_foyer()
			await _jour()
			mark = _releve_exp(expulsions, mark)
			for hid in a:
				var h := int(c.hh.index_of_hid.get(hid, -1))
				if h >= 0 and int(c.hh.hstate[h]) == HH.HS_HEBERGE and int(c.hh.lodge[h]) == 0 and int(c.hh.home[h]) == foyer:
					foyer_entres += 1
		var tous := true
		for hid in a + bgr:
			tous = tous and (int(suivi[hid].fin) >= 0 or disparus.has(hid))
		if tous:
			break
	var delais_ok := true
	var detail := ""
	var issues_a := [0, 0, 0, 0]   # tiers, rue, autre, relogé
	var evalues := 0
	for hid in a + bgr:
		var e: Dictionary = suivi[hid]
		if disparus.has(hid):
			continue
		evalues += 1
		var bon: bool = int(e.impaye) >= 0 and int(e.proc) >= int(e.impaye) and int(e.fin) - int(e.proc) == HH.PROC_DAYS
		if not bon and detail == "":
			detail = " ; ex. hid %d : impayé %d, procédure %d, expulsion %d" % [hid, int(e.impaye), int(e.proc), int(e.fin)]
		delais_ok = delais_ok and bon
		if a.has(hid):
			if int(e.etat) == HH.HS_HEBERGE and int(e.lodge) == 1:
				issues_a[0] += 1
			elif int(e.etat) == HH.HS_RUE and int(e.bld) == -1:
				issues_a[1] += 1
			elif int(e.etat) <= HH.HS_PROC and int(e.bld) >= 0 and str(expulsions.get(hid, [0, ""])[1]) == "reloge":
				issues_a[3] += 1   # §C.8 : Expulsé → Relogé si un logement abordable existe (permis)
			else:
				issues_a[2] += 1
	check("T-LOG-08 : Impayé → Procédure (arriérés ≥ 3 mois) → expulsion 30 jours après l'entrée en procédure",
		a.size() == 8 and bgr.size() == 3 and evalues >= 6 and delais_ok, "(%d + %d ménages, %d évalués, %d disparus avant l'expulsion%s)" % [a.size(), bgr.size(), evalues, disparus.size(), detail])
	check("T-LOG-08 : sans foyer : expulsés hébergés chez un tiers, à la rue ou relogés (au moins un à la rue)",
		issues_a[2] == 0 and issues_a[1] >= 1, "(tiers %d, rue %d, autre %d, relogés %d)" % issues_a)
	check("T-LOG-08 : foyer construit : les ménages à la rue y entrent le lendemain", foyer >= 0 and foyer_entres >= rue_avant_foyer and rue_avant_foyer >= 1,
		"(foyer %d ; %d à la rue, %d entrés)" % [foyer, rue_avant_foyer, foyer_entres])
	var b_foyer := 0
	var b_eval := 0
	for hid in bgr:
		if disparus.has(hid):
			continue
		b_eval += 1
		var e: Dictionary = suivi[hid]
		if int(e.etat) == HH.HS_HEBERGE and int(e.lodge) == 0 and int(e.bld) == foyer:
			b_foyer += 1
	check("T-LOG-08 : expulsé avec une place libre en foyer : état « Hébergé » au foyer", b_eval >= 1 and b_foyer == b_eval, "(%d sur %d évalués)" % [b_foyer, b_eval])
	check("T-LOG-08 : chaque jour, sans-abri = Σ personnes à la rue ; _homeless = rue + hébergés", ecarts_sa == 0, "(%d jours en écart)" % ecarts_sa)
	co = _coherence()
	check("aucun ménage sans état ; états cohérents avec le logement (après le parcours)", int(co[0]) == 0, "(%d écarts%s)" % [int(co[0]), str(co[1])])
	check("T-LOG-05 sans écart après les expulsions", c.inv_units().is_empty(), str(c.inv_units().slice(0, 3)))

	# --- Rechargement : mêmes états, jours d'entrée, hébergements, sans-abri.
	var avant := _releve()
	var sv: bool = g._save(4)
	var l1: bool = await g._load(4)
	await frames(2)
	c = g._citizens
	var apres := _releve()
	check("T-LOG-12 : rechargement : mêmes états, jours d'entrée, hébergements et sans-abri", sv and l1 and avant == apres,
		"(%s / %s)" % [avant.substr(0, 80), apres.substr(0, 80)])
	_effacer(4)

	print("TEST I-04-02 : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)


func _releve() -> String:
	var ids := []
	for h in c.hh.n:
		ids.append([int(c.hh.hid[h]), int(c.hh.hstate[h]), int(c.hh.state_since[h]), int(c.hh.lodge[h]), int(c.hh.home[h])])
	ids.sort()
	return "%d %d %s" % [int(g._homeless), int(g._street), str(ids)]
