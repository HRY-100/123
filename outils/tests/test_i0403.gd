extends SceneTree
## Intervention I-04-03 : choix du logement et valeur foncière (09 §7 ; 05_03 §C.6, §C.9, §C.10 ;
## décisions D-109 A à D-115 A).
##
## - T-LOG-10 : aucun ménage au-dessus du plafond de ressources (1 600 € par UC) ne se voit
##   proposer un logement social (arrivant estimé et ménage en place, 300 recherches chacun) ;
##   un ménage sous le plafond en obtient ;
## - T-LOG-04 : un déménagement met à jour le jour même la population des quartiers d'origine
##   et d'arrivée (± taille du ménage) et les élèves du quartier d'arrivée ;
## - T-LOG-03 : immeuble à hp 35 (insalubre) : en 3 jours (1 an démographique), au moins 80 % de
##   ses ménages qui ont un candidat ont déménagé ;
## - T-LOG-09 : 30 jours : dans un quartier sans recherche, le facteur de tension ne monte jamais
##   et la valeur foncière ne dépasse pas la valeur d'usage ;
## - demande résidentielle (§C.10) : (en recherche + demande d'arrivée) ÷ max(20, vacants) − 1 ;
## - rechargement : facteurs de tension, recherches de la veille, ménages en recherche identiques.
##     godot --headless --path . -s res://outils/tests/test_i0403.gd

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
	await g._new_game(0, "Logement", 900000.0)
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


func _q_of(id: int) -> int:
	var b: Dictionary = g._bld[id]
	return (int(b.z) / int(g.Q_SIZE)) * int(g.N / g.Q_SIZE) + int(b.x) / int(g.Q_SIZE)


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	await _ville()

	# --- T-LOG-10 : plafond de ressources du logement social.
	var socs := 0
	for id in g._bld.keys():
		var b: Dictionary = g._bld[id]
		if int(b.kind) == g.Z_RES and not bool(b.get("soc", false)) and socs < 8 and c.vacant_type(int(id), 1) >= 0:
			g._toggle_social(int(id))
			socs += 1
	c._ids_n = -1
	var riche := 0
	var modeste := 0
	for _k in 300:
		var d1: int = c._find_home(1, 0, -1, 1e9, false, -1, 5000.0, 1.0, 0)
		if d1 >= 0 and bool(g._bld[d1].get("soc", false)):
			riche += 1
		var d2: int = c._find_home(1, 0, -1, 1e9, false, -1, 800.0, 1.0, 0)
		if d2 >= 0 and bool(g._bld[d2].get("soc", false)):
			modeste += 1
	var h_r := -1
	for h in c.hh.n:
		if int(c.hh.weight[h]) == 1 and c.hh.housed(h):
			h_r = h
			break
	var inc0: float = float(c.hh.income[h_r])
	c.hh.income[h_r] = 20000.0   # revenu forcé au-dessus du plafond
	var place := 0
	for _k in 300:
		var d3: int = c._find_home(int(c.hh.size[h_r]), int(c.hh.prof[h_r]), -1, 1e9, false, h_r)
		if d3 >= 0 and bool(g._bld[d3].get("soc", false)):
			place += 1
	c.hh.income[h_r] = inc0
	check("T-LOG-10 : au-dessus du plafond, aucun logement social proposé (arrivant, ménage en place)",
		socs > 0 and riche == 0 and place == 0, "(%d immeubles sociaux ; %d et %d propositions sociales)" % [socs, riche, place])
	check("T-LOG-10 : sous le plafond, le logement social est proposé (essayé en premier)", modeste > 0, "(%d sur 300)" % modeste)

	# --- T-LOG-04 : un déménagement met à jour les quartiers le jour même.
	var h4 := -1
	var dest4 := -1
	for h in c.hh.n:
		if int(c.hh.weight[h]) != 1 or not c.hh.housed(h):
			continue
		var eleves := 0
		for k in c.hh.size[h]:
			if int(c._status[c.hh.member(h, k)]) == c.ST_ELEVE:
				eleves += 1
		if eleves == 0:
			continue
		for id in g._bld.keys():
			if int(g._bld[id].kind) == g.Z_RES and _q_of(int(id)) != _q_of(int(c.hh.home[h])) and c.vacant_type(int(id), int(c.hh.size[h])) >= 0 \
					and not bool(g._bld[id].get("soc", false)):
				h4 = h
				dest4 = int(id)
				break
		if h4 >= 0:
			break
	if h4 >= 0:
		var avant: Array = c.quarter_counts()
		var q0 := _q_of(int(c.hh.home[h4]))
		var q1 := _q_of(dest4)
		var n4 := int(c.hh.size[h4])
		var el := 0
		for k in n4:
			if int(c._status[c.hh.member(h4, k)]) == c.ST_ELEVE:
				el += 1
		c.relocate(h4, dest4)
		var apres: Array = c.quarter_counts()
		check("T-LOG-04 : population des quartiers d'origine (− taille) et d'arrivée (+ taille), le jour même",
			int(apres[0][q0]) == int(avant[0][q0]) - n4 and int(apres[0][q1]) == int(avant[0][q1]) + n4,
			"(%d personnes ; origine %d → %d ; arrivée %d → %d)" % [n4, int(avant[0][q0]), int(apres[0][q0]), int(avant[0][q1]), int(apres[0][q1])])
		check("T-LOG-04 : élèves du quartier d'arrivée en hausse (demande scolaire)", int(apres[1][q1]) == int(avant[1][q1]) + el and el > 0,
			"(%d élèves ; %d → %d)" % [el, int(avant[1][q1]), int(apres[1][q1])])
	else:
		check("T-LOG-04 : ménage avec élèves et logement libre dans un autre quartier trouvés", false)

	# --- T-LOG-03 : immeuble insalubre (hp 35).
	var b3 := -1
	var best_n := 0
	for id in g._bld.keys():
		var b: Dictionary = g._bld[id]
		if int(b.kind) != g.Z_RES or bool(b.get("soc", false)):
			continue
		var nh := 0
		for h in c.hh.n:
			if int(c.hh.home[h]) == int(id) and c.hh.housed(h):
				nh += 1
		if nh > best_n:
			best_n = nh
			b3 = int(id)
	var occupants := []
	for h in c.hh.n:
		if int(c.hh.home[h]) == b3 and c.hh.housed(h):
			occupants.append(int(c.hh.hid[h]))
	g._bld[b3].hp = 35.0
	# Quartier sans recherche (T-LOG-09) : ni logement ni recherche ; suivi pendant 30 jours.
	var qn: int = int(g.N / g.Q_SIZE)
	var avec_res := {}
	for id in g._bld.keys():
		if int(g._bld[id].kind) == g.Z_RES:
			avec_res[_q_of(int(id))] = true
	var calmes := []
	for q in qn * qn:
		if not avec_res.has(q):
			calmes.append(q)
	var m_prec := []
	for q in calmes:
		m_prec.append(float(g._land_m[q]))
	var hausses := 0
	for j in 30:
		if j < 3:
			g._bld[b3].hp = minf(float(g._bld[b3].hp), 35.0)   # reste insalubre pendant l'année démographique
		await _jour()
		for k in calmes.size():
			var m := float(g._land_m[calmes[k]])
			if m > float(m_prec[k]) + 1e-6:
				hausses += 1
			m_prec[k] = m
		if j == 2:
			var partis := 0
			var restes_cand := 0
			for hid in occupants:
				var h := int(c.hh.index_of_hid.get(hid, -1))
				if h < 0:
					continue
				if int(c.hh.home[h]) != b3:
					partis += 1
				elif c._find_home(int(c.hh.size[h]), int(c.hh.prof[h]), b3, float(c.hh.income[h]) * HH.EFFORT_MOVE, false, h) >= 0:
					restes_cand += 1
			var part := float(partis) / maxf(1.0, float(partis + restes_cand))
			check("T-LOG-03 : logement insalubre : en 3 jours, ≥ 80 % des ménages qui ont un candidat ont déménagé",
				occupants.size() > 0 and part >= 0.8, "(%d ménages ; %d partis, %d restés avec un candidat ; %.0f %%)" % [occupants.size(), partis, restes_cand, part * 100.0])
	var au_dessus := 0
	for i in g.N * g.N:
		if float(g._land[i]) > float(g._land_use[i]) * 1.15 + 1e-5:
			au_dessus += 1
		var q: int = g._quarter(i)
		if calmes.has(q) and float(g._land[i]) > float(g._land_use[i]) + 1e-5:
			au_dessus += 1
	check("T-LOG-09 : 30 jours : quartiers sans recherche, facteur de tension jamais en hausse", calmes.size() > 0 and hausses == 0,
		"(%d quartiers, %d hausses)" % [calmes.size(), hausses])
	check("T-LOG-09 : valeur foncière ≤ valeur d'usage × 1,15, et ≤ valeur d'usage sans demande", au_dessus == 0, "(%d cases)" % au_dessus)

	# --- Demande résidentielle (§C.10).
	g._compute_stats()
	var attendu := clampf((float(c.seekers) + float(c.ARRIVALS_MAX) * g.attractiveness()) / maxf(20.0, float(c.vacant_units)) - 1.0
		- (int(g._tax[g.Z_RES]) - 9) * 0.035 + float(g._demand_bonus[g.Z_RES]), -1.0, 1.0)
	check("demande résidentielle = (en recherche + demande d'arrivée) ÷ max(20, vacants) − 1 (impôt et décisions ensuite)",
		absf(float(g._demand[g.Z_RES]) - attendu) < 1e-4, "(%.4f ; attendu %.4f ; %d en recherche, %d vacants)" % [float(g._demand[g.Z_RES]), attendu, c.seekers, c.vacant_units])

	# --- Rechargement.
	var avant_s := "%s %s %d %d %d" % [str(g._land_m), str(c._q_seek), c._seek_fail, c.seekers, c.vacant_units]
	var sv: bool = g._save(4)
	var l1: bool = await g._load(4)
	await frames(2)
	c = g._citizens
	var apres_s := "%s %s %d %d %d" % [str(g._land_m), str(c._q_seek), c._seek_fail, c.seekers, c.vacant_units]
	check("rechargement : facteurs de tension, recherches de la veille et ménages en recherche identiques", sv and l1 and avant_s == apres_s,
		"(%d / %d caractères)" % [avant_s.length(), apres_s.length()])
	_effacer(4)

	print("TEST I-04-03 : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)
