extends SceneTree
## Intervention I-02-03 : naissances, vieillissement, décès (09 §5 ; 05_01 §C.3 à C.5, §C.4 bis,
## §E.2 ; décisions D-14 A à D-18 A du 13 déc. 2026).
##
## 1. Tables (fonctions pures) : T-DEM-08 (espérance de vie dans [80 ; 86] ans), q(a),
##    facteurs de fécondité ; T-DEM-17 (2 000 couples de chaque sorte).
## 2. Ville de 4 000 habitants avec agents :
##    - T-DEM-04 : décès forcés (actif, enfant, dernier membre d'un ménage) ; D-15 (enfants
##      placés) ; D-14 (demande d'installation = solde naturel) ;
##    - période de grâce des décès liés aux incidents (avant le 30e jour ; T-DEM-16) ;
##    - T-OBL-01 (T-DEM-01, 02, 03) : naissance forcée suivie jusqu'à 18 ans (57 jours),
##      INV-01 chaque jour ;
##    - règles des décès liés aux incidents (secours à temps ou non, plafonds, réglages,
##      T-DEM-18 « Désactivés », blessé grave qui reste chez lui), branchement sur dispatch.gd ;
##    - T-DEM-13 : coût du traitement quotidien ramené à 10 000 personnes ;
##    - sauvegarde en cours d'année de vie : compteurs relus, suite identique sur 2 chargements.
## 3. Ménages pondérés (indiv_max = 500) : naissances et décès en copies détachées, INV-01.
## 3 bis. T-DEM-16 : ville sans caserne ni clinique, « Réalistes », 30 jours après la grâce ;
##    les secours tournent jour par jour (dispatch._tick) : décès liés aux incidents ≤ 20 %
##    des décès, plafond quotidien jamais dépassé ; aucun sous 500 habitants.
##    T-DEM-15 (ville bien desservie, 60 années de vie, véhicules en temps réel) : non fait ici.
## 4. T-DEM-09 (D-17 A) : pyramide stationnaire de la table, taux bruts sur 72 jours.
## Emplacement 4, nettoyé à la fin. Le réglage « deces_incidents » est remis comme avant.
##     godot --headless --path . -s res://outils/tests/test_i0203.gd

const Cit = preload("res://bench/citizens.gd")
const Demo = preload("res://bench/demography.gd")
const Disp = preload("res://bench/dispatch.gd")

var g
var c
var d
var t := 0.0
var started := false
var ok := 0
var ko := 0
var reglage0 = null
var places_tot := 0                 # enfants placés (événements « depart » de la démographie)
var copies_n := 0                   # naissances et décès touchant plusieurs copies
var inc_par_jour := {}              # jour → décès liés aux incidents comptés ce jour-là (demography.inc_today)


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


func _reglage(v: int) -> void:
	g._ui._cfg.set_value("jeu", "deces_incidents", v)


## L3 (option A, accord du propriétaire le 16 déc.) : depuis I-03-01, la fusion ne réunit que des
## ménages dont les membres ont la même entreprise, le même niveau et la même qualification
## (INV-03) : il ne reste que 2 à 5 ménages pondérés dans cette ville (sonde_ponderes.gd). Le test
## fabrique donc ses ménages pondérés comme la fusion du jeu (même immeuble, même profil, même
## composition par âge et statut ; aucun membre titulaire d'un poste), par 3 au plus, sans changer
## la population ni les logements. Les vérifications restent les mêmes. Renvoie le nombre formé.
func _fabriquer_ponderes(objectif: int) -> int:
	var vus := {}
	var formes := 0
	var h := 0
	while h < c.hh.n and formes < objectif:
		if c.hh_has_agents(h) or int(c.hh.weight[h]) != 1:
			h += 1
			continue
		var sig := []
		var poste := false
		for k in c.hh.size[h]:
			var i: int = c.hh.member(h, k)
			poste = poste or int(c._firm[i]) >= 0
			sig.append(int(c._age[i]) * 16 + int(c._status[i]))
		if poste:
			h += 1
			continue
		sig.sort()
		# I-09-05 (D-286 A) : même type de logement, comme fuse() depuis I-04-01.
		var cle := [c.hh.home[h], int(c.hh.prof[h]), int(c.hh.unit[h]), sig]
		var into: int = int(c.hh.index_of_hid.get(int(vus.get(cle, -1)), -1))
		if into < 0 or into == h or int(c.hh.weight[into]) >= 3:
			vus[cle] = c.hh.hid[h]
			h += 1
			continue
		var hid_into: int = int(c.hh.hid[into])
		if int(c.hh.weight[into]) == 1:
			formes += 1
		c._remove_household(h)   # le dernier ménage prend la place de h : h n'avance pas
		into = int(c.hh.index_of_hid.get(hid_into, -1))
		c._reweight(into, int(c.hh.weight[into]) + 1)
	return formes


## Comptes tenus par citizens.gd comparés à un recalcul personne par personne (comme test_i0202).
func _exact() -> String:
	var H = c.hh
	var faux := []
	var gt := 0
	var ga := 0
	var ia := 0
	var hn := {}
	for i in c.n_pers:
		var w: int = c._w(i)
		hn[c._home[i]] = int(hn.get(c._home[i], 0)) + w
		if i >= c.count:
			gt += w
		if c._age[i] == 1:
			if i < c.count:
				ia += 1
			else:
				ga += w
	if gt != int(c.grp_total) or ga != int(c.grp_adults) or ia != c.ind_adults:
		faux.append("comptes %d/%d %d/%d %d/%d" % [gt, int(c.grp_total), ga, int(c.grp_adults), ia, c.ind_adults])
	var diff := 0
	for k in hn.keys():
		diff += int(int(c._home_n.get(k, 0)) != int(hn[k]))
	for k in c._home_n.keys():
		diff += int(int(c._home_n[k]) != 0 and not hn.has(k))
	if diff > 0:
		faux.append("logés : %d immeubles faux" % diff)
	var liens := 0
	var tailles := 0
	var meles := 0
	for h in H.n:
		tailles += H.size[h]
		var ag := 0
		for k in H.size[h]:
			var i: int = H.member(h, k)
			if i < 0 or i >= c.n_pers or c._hh[i] != h or c._home[i] != H.home[h]:
				liens += 1
			ag += int(i < c.count)
		if H.size[h] == 0 or (ag != 0 and ag != H.size[h]) or (ag > 0 and H.weight[h] != 1) or H.weight[h] < 1:
			meles += 1
		if int(H.index_of_hid.get(int(H.hid[h]), -1)) != h:
			liens += 1
	for i in c.n_pers:
		if int(c._pid_idx.get(int(c._pid[i]), -1)) != i:
			liens += 1
	if liens > 0 or tailles != c.n_pers or meles > 0:
		faux.append("liens %d faux, Σ tailles %d / %d personnes, %d ménages mêlés ou vides" % [liens, tailles, c.n_pers, meles])
	if c.total() != c.households_total():
		faux.append("population %d ≠ Σ taille × poids %d" % [c.total(), c.households_total()])
	return "" if faux.is_empty() else str(faux)


func _ville(indiv: int, nom: String, spawns: int, demande: float, attente: float) -> void:
	await g._new_game(0, nom, 900000.0)
	c = g._citizens
	d = g._demography
	c.indiv_max = indiv
	g._diag._auto_city()
	for i in spawns:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = demande
	g._compute_effects()
	g._compute_stats()
	g._set_speed(4.0)
	await create_timer(attente).timeout
	g._set_speed(0.0)
	await frames(2)


## Un jour de jeu complet (étapes de l'horloge), puis quelques images.
func _jour() -> void:
	g._clock.run_days(1)
	await frames(2)


func _idx(pid: int) -> int:
	return int(c._pid_idx.get(pid, -1))


func _hh_of_pid(pid: int) -> int:
	var i := _idx(pid)
	return int(c._hh[i]) if i >= 0 else -1


## Premier ménage (avec agents) qui vérifie « f(h) ».
func _find_hh(f: Callable) -> int:
	for h in c.hh.n:
		if f.call(h):
			return h
	return -1


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	reglage0 = g._ui._cfg.get_value("jeu", "deces_incidents", null)

	# ---------------------------------------------------------------------------------------
	# 1. Tables (fonctions pures).
	var e0f: float = Demo.life_expectancy(0)
	var e0h: float = Demo.life_expectancy(1)
	var e0: float = Demo.life_expectancy_all()
	check("T-DEM-08 : espérance de vie à la naissance de la table dans [80 ; 86] ans (femmes, hommes, ensemble)",
		e0f >= 80.0 and e0f <= 86.0 and e0h >= 80.0 and e0h <= 86.0 and e0 >= 80.0 and e0 <= 86.0,
		"(femmes %.1f, hommes %.1f, ensemble %.1f ; calcul de l'audit : 85,9 / 80,5 / 83,1)" % [e0f, e0h, e0])
	var mono := true
	for a in range(1, 120):
		for sx in 2:
			if Demo.q(a + 1, sx) < Demo.q(a, sx) or Demo.q(a, sx) > Demo.Q_MAX:
				mono = false
	check("q(a) : 4 ‰ à la naissance, croissante, hommes au-dessus des femmes, plafonnée à 0,5",
		is_equal_approx(Demo.q(0, 0), 0.004) and mono and Demo.q(40, 1) > Demo.q(40, 0) and is_equal_approx(Demo.q(119, 1), 0.5),
		"(q(40) femmes %.5f, hommes %.5f ; q(80) %.4f / %.4f)" % [Demo.q(40, 0), Demo.q(40, 1), Demo.q(80, 0), Demo.q(80, 1)])
	# Facteurs : âge de la mère, enfants, revenu (§C.3).
	var p30: float = Demo.birth_p(32, 1, 30, 0, 0, false)
	var fac_ok: bool = is_equal_approx(p30, 0.14) and is_equal_approx(Demo.birth_p(22, 1, 20, 0, 0, false), 0.14 * 0.6) \
		and is_equal_approx(Demo.birth_p(44, 1, 43, 0, 0, false), 0.14 * 0.2) and Demo.birth_p(47, 1, 45, 0, 0, false) == 0.0 \
		and is_equal_approx(Demo.birth_p(32, 1, 30, 0, 1, false), 0.14 * 0.8) and is_equal_approx(Demo.birth_p(32, 1, 30, 0, 2, false), 0.14 * 0.35) \
		and Demo.birth_p(32, 1, 30, 0, 3, false) == 0.0 and is_equal_approx(Demo.birth_p(32, 1, 30, 0, 0, true), 0.14 * 0.85) \
		and Demo.birth_p(17, 0, -1, 0, 0, false) == 0.0 and Demo.birth_p(52, 1, 30, 0, 0, false) == 0.0
	check("fécondité : facteurs d'âge de la mère, d'enfants (3 et plus : aucune), de revenu ; mère de 18 à 44 ans ; écart de couple ≤ 5 ans",
		fac_ok, "(femme-homme 30 ans : %.3f)" % p30)
	# T-DEM-17 : 2 000 couples de chaque sorte, un an chacun, tirés comme le jeu (p puis un tirage).
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261213
	var nais := {}
	var sortes := {"femme-homme": [31, 1, 30, 0], "femme-femme": [31, 0, 30, 0], "homme-homme": [31, 1, 30, 1],
		"mère seule": [30, 0, -1, 0], "père seul": [30, 1, -1, 0]}
	for k in sortes.keys():
		var v: Array = sortes[k]
		var n := 0
		for _j in 2000:
			if rng.randf() < Demo.birth_p(int(v[0]), int(v[1]), int(v[2]), int(v[3]), 0, false):
				n += 1
		nais[k] = n
	var ratio := float(nais["femme-femme"]) / maxf(1.0, float(nais["femme-homme"]))
	check("T-DEM-17 : aucune naissance pour les couples homme-homme et les pères seuls ; femme-femme ≈ 0,35 × femme-homme (± 0,1) ; mère seule ≈ 0,10",
		int(nais["homme-homme"]) == 0 and int(nais["père seul"]) == 0 and absf(ratio - 0.35) <= 0.1
		and absf(float(nais["mère seule"]) / maxf(1.0, float(nais["femme-homme"])) - 0.10) <= 0.06, "(%s ; rapport %.2f)" % [str(nais), ratio])

	# ---------------------------------------------------------------------------------------
	# 2. Ville avec agents.
	await _ville(10000, "Démographie", 3000, 4000.0, 10.0)
	_reglage(2)   # Réalistes pendant les essais d'incidents ; remis à la fin
	var jour0: int = c.today()
	print("TEST ville : %d habitants, %d ménages, %d agents, jour %d" % [c.total(), c.hh.n, c.count, jour0])
	check("ville de départ : comptes exacts", _exact() == "", _exact())

	# T-DEM-16 (grâce) : avant le 30e jour, aucun décès lié à un incident, même sans secours.
	var res_ids := []
	for id in g._bld.keys():
		var b: Dictionary = g._bld[id]
		if int(b.kind) == g.Z_RES and c.home_count(id) >= 20:
			res_ids.append(id)
	# Lot 5+ (I-05-00) : depuis le choix au logit (D-109 A), les habitants sont plus dispersés ;
	# sans immeuble de 20 habitants, les 10 immeubles les plus peuplés (le test plantait sur un
	# modulo par zéro à la seconde série du lot L4).
	if res_ids.is_empty():
		var tous := []
		for id in g._bld.keys():
			if int(g._bld[id].kind) == g.Z_RES and c.home_count(id) > 0:
				tous.append([c.home_count(id), int(id)])
		tous.sort()
		tous.reverse()
		for k in mini(10, tous.size()):
			res_ids.append(tous[k][1])
	check("T-DEM-16 : des immeubles habités pour les essais d'incidents", not res_ids.is_empty(), "(%d immeubles)" % res_ids.size())
	if res_ids.is_empty():
		print("TEST I-02-03 : %d réussis, %d échecs" % [ok, ko])
		quit(1)
		return
	var morts_grace := 0
	for k in 20:
		morts_grace += d.fire_victims(res_ids[k % res_ids.size()], Disp.FIRE_LOST, Disp.FIRE_SAVE, Disp.FIRE_LOST)
		morts_grace += d.malaise_victim(res_ids[k % res_ids.size()], Disp.MED_GIVE, Disp.MED_HOSP, Disp.MED_GIVE)
	check("T-DEM-16 : période de grâce (jour < 30) : aucun décès lié aux incidents, même sans secours", morts_grace == 0 and d.total_inc_deaths == 0,
		"(jour %d, %d décès, %d blessés graves)" % [c.today(), morts_grace, d.hurt_n])

	# T-DEM-04 : décès forcés. Un actif en poste, un enfant à l'école, le dernier membre d'un
	# ménage d'une personne. Les décès passent par le traitement du jour (force_death).
	var h_act := _find_hh(func(h): return c.hh.size[h] >= 2 and c.hh.weight[h] == 1 and c.hh.member(h, 0) < c.count and _a_poste(h) >= 0)
	var i_act := _a_poste(h_act)
	var pid_act := int(c._pid[i_act])
	var poste := int(c._work[i_act])
	var h_enf := _find_hh(func(h): return h != h_act and _enfant_ecole(h) >= 0 and _adultes(h) >= 2)
	var i_enf := _enfant_ecole(h_enf)
	var pid_enf := int(c._pid[i_enf])
	var ecole := int(c._work[i_enf])
	var h_seul := _find_hh(func(h): return c.hh.size[h] == 1 and h != h_act and h != h_enf and c.hh.member(h, 0) < c.count)
	var pid_seul := int(c._pid[c.hh.member(h_seul, 0)])
	var hid_seul := int(c.hh.hid[h_seul])
	# D-15 : un ménage d'adultes avec enfants dont tous les adultes meurent.
	# Enfants de moins de 17 ans : aucun ne devient majeur pendant l'essai (une année de vie).
	var h_orph := _find_hh(func(h): return h != h_act and h != h_enf and h != h_seul and _adultes(h) >= 1 and _adultes(h) < c.hh.size[h] and c.hh.member(h, 0) < c.count and _enfants_moins_de(h, Cit.ADULT_AGE - 1))
	var hid_orph := int(c.hh.hid[h_orph])
	var n_enf_orph: int = c.hh.size[h_orph] - _adultes(h_orph)
	var pids_ad_orph := []
	for k in c.hh.size[h_orph]:
		var i: int = c.hh.member(h_orph, k)
		if c._age[i] != 0:
			pids_ad_orph.append(int(c._pid[i]))
	var bld_seul := int(c._home[c.hh.member(h_seul, 0)])
	var logés_seul: int = c.home_count(bld_seul)
	var n_poste := int(c._work_n.get(poste, 0))
	var n_ecole := int(c._work_n.get(ecole, 0))
	for pid in [pid_act, pid_enf, pid_seul] + pids_ad_orph:
		d.force_death[pid] = 1.0
	g._ev.subscribe("depart", 99, func(r): if str(r.src) == "demography": places_tot += int(r.vals.get("personnes", 0)))
	var placed0 := places_tot
	var dep0: int = g._ev.count_week("depart")
	var pop0: int = c.total()
	var td0: int = d.total_deaths
	var tb0: int = d.total_births
	for k in 3:
		await _jour()
	d.force_death.clear()
	var tous_morts := true
	for pid in [pid_act, pid_enf, pid_seul] + pids_ad_orph:
		if _idx(pid) >= 0:
			tous_morts = false
	check("T-DEM-04 : décès forcés en 3 jours (une année de vie) : les personnes ne sont plus dans la ville, décès comptés", tous_morts
		and d.total_deaths - td0 >= 3 + pids_ad_orph.size(), "(%d décès en 3 jours)" % [d.total_deaths - td0])
	check("T-DEM-04 : le poste de l'actif et la place à l'école de l'enfant sont libérés",
		int(c._work_n.get(poste, 0)) <= n_poste - 1 + 3 and int(c._work_n.get(ecole, 0)) <= n_ecole - 1 + 3,
		"(poste %d : %d → %d ; école %d : %d → %d, d'autres personnes ont pu y entrer)" % [poste, n_poste, int(c._work_n.get(poste, 0)), ecole, n_ecole, int(c._work_n.get(ecole, 0))])
	check("T-DEM-04 : dernier membre d'un ménage : ménage retiré, sa place libérée dans le logement",
		not c.hh.index_of_hid.has(hid_seul), "(logés dans l'immeuble : %d → %d, des arrivées ont pu suivre)" % [logés_seul, c.home_count(bld_seul)])
	check("D-15 A : enfants sans adulte placés en famille : ménage retiré, départ compté (motif « placement »)",
		not c.hh.index_of_hid.has(hid_orph) and places_tot - placed0 >= n_enf_orph and g._ev.count_week("depart") > dep0,
		"(%d enfants dans le ménage, %d placés en 3 jours, départs de la semaine %d → %d ; ménage encore là : %s, %d adultes)" % [n_enf_orph, places_tot - placed0, dep0, g._ev.count_week("depart"),
		str(c.hh.index_of_hid.has(hid_orph)), _adultes(int(c.hh.index_of_hid[hid_orph])) if c.hh.index_of_hid.has(hid_orph) else 0])
	check("INV-01 et comptes exacts après les décès forcés", _exact() == "" and g._pop == c.total(), _exact())
	print("TEST 3 jours : population %d → %d, %d naissances, %d décès" % [pop0, c.total(), d.total_births - tb0, d.total_deaths - td0])

	# D-14 A : un traitement quotidien seul (hors horloge) : la demande d'installation suit le
	# solde naturel (naissances − décès − enfants placés), bornée par les logements ; D-28 A
	# (I-02-04) : + partenaires venus d'ailleurs − personnes parties faute de logement.
	var dem0 := float(g._settle_demand)
	var b1: int = d.total_births
	var m1: int = d.total_deaths
	var p1: int = d.placed
	var y1: int = d.year
	var o1: int = d.total_outside
	var g1: int = d.total_young_gone + d.total_sep_gone
	d.done_day = -1   # le jour courant est déjà traité par l'horloge : on force un second traitement
	d.on_day()
	var p_diff: int = (d.placed - p1) if d.year == y1 else d.placed
	var o_diff: int = d.total_outside - o1
	var g_diff: int = d.total_young_gone + d.total_sep_gone - g1
	var attendu := dem0 + float(d.total_births - b1) - float(d.total_deaths - m1) - float(p_diff) + float(o_diff) - float(g_diff)
	check("D-14 A : demande d'installation = demande + naissances − décès − enfants placés + partenaires venus d'ailleurs − partis faute de logement (un traitement quotidien)",
		absf(float(g._settle_demand) - minf(attendu, maxf(dem0, float(g._housing)))) < 0.01,
		"(demande %.0f → %.0f ; %d naissances, %d décès, %d placés, %d venus d'ailleurs, %d partis faute de logement)" % [dem0, float(g._settle_demand), d.total_births - b1, d.total_deaths - m1, p_diff, o_diff, g_diff])

	# T-OBL-01 (T-DEM-01, 02, 03) : naissance forcée dans un couple femme-homme, suivie jusqu'à
	# 18 ans (54 jours) ; les parents et l'enfant sont protégés des décès pendant l'essai.
	# Lot 5+ (D-95 A du lot L4) : une naissance demande aussi la place dans le type de logement du
	# ménage (unit_room), pas seulement dans l'immeuble.
	var h_nais := _find_hh(func(h): return _couple_fh(h) and c.hh.size[h] < c.hh.MAX_MEM and c.hh.member(h, 0) < c.count and c.home_count(int(c.hh.home[h])) < c._capacity(g._bld[int(c.hh.home[h])]) and c.unit_room(h, 1))
	if h_nais < 0:
		# Aucun couple dans un immeuble qui a de la place : on en fait (on retire un ménage voisin).
		h_nais = _find_hh(func(h): return _couple_fh(h) and c.hh.size[h] < c.hh.MAX_MEM and c.hh.member(h, 0) < c.count)
		var home_n: int = int(c.hh.home[h_nais])
		var vois := _find_hh(func(h): return h != h_nais and int(c.hh.home[h]) == home_n)
		var hid_n := int(c.hh.hid[h_nais])
		if vois >= 0:
			c._remove_household(vois)
		h_nais = int(c.hh.index_of_hid[hid_n])
	var hid_nais := int(c.hh.hid[h_nais])
	var taille0: int = c.hh.size[h_nais]
	for k in c.hh.size[h_nais]:
		d.force_death[int(c._pid[c.hh.member(h_nais, k)])] = 0.0
	var pid_max := 0
	for i in c.n_pers:
		pid_max = maxi(pid_max, int(c._pid[i]))
	d.force_birth[hid_nais] = 1.0
	c.attract_force = 0.0   # D-55 A (I-02-05, accord du 15 déc.) : pas d'arrivée par attractivité pendant la naissance forcée (sinon l'immeuble peut se remplir et la naissance n'a pas de place)
	var nais_ev0: int = int(g._ev.total.get("naissance", 0))
	var jour_avant: int = c.today()
	var bebe := -1
	var jour_n := -1
	var inv_faux := 0
	for k in 3:
		await _jour()
		if g._pop != c.total() or c.total() != c.households_total():
			inv_faux += 1
		var hn := int(c.hh.index_of_hid.get(hid_nais, -1))
		if hn >= 0 and c.hh.size[hn] > taille0:
			for m in c.hh.size[hn]:
				var i: int = c.hh.member(hn, m)
				if int(c._pid[i]) > pid_max:
					bebe = int(c._pid[i])
					jour_n = int(c._birth[i])
			break
	d.force_birth.clear()
	c.attract_force = -1.0
	var ib := _idx(bebe)
	check("T-DEM-01 : naissance forcée dans un couple femme-homme : nouveau-né du jour, petite enfance, agent du ménage, événement « naissance »",
		ib >= 0 and ib < c.count and int(c._status[ib]) == Cit.ST_PETITE and int(c._age[ib]) == 0 and jour_n >= jour_avant and jour_n <= c.today()
		and int(c._hh[ib]) == int(c.hh.index_of_hid[hid_nais]) and int(g._ev.total.get("naissance", 0)) > nais_ev0,
		"(pid %d, né le jour %d, ménage %d → %d membres)" % [bebe, jour_n, taille0, c.hh.size[int(c.hh.index_of_hid.get(hid_nais, 0))]])
	if ib < 0:
		print("TEST arrêt : pas de nouveau-né")
		_fin()
		return
	d.force_death[bebe] = 0.0
	# T-DEM-02 à l'heure de partir (les journées du test ne font pas bouger les habitants) :
	# le nouveau-né reste à la maison sans place d'école, un élève témoin part.
	var i_el := -1
	for i in c.count:
		if int(c._status[i]) == Cit.ST_ELEVE and int(c._work[i]) >= 0 and int(c._state[i]) == Cit.HOME and int(c._hurt[i]) <= c.today():
			i_el = i
			break
	var jour_e: int = c.today()
	var etat_bebe := int(c._state[ib])
	c._last_day[ib] = -1
	c._last_day[i_el] = -1
	c._step_agent(ib, 0.5, float(c._start[ib]) + 0.1, jour_e, false)
	c._step_agent(i_el, 0.5, float(c._start[i_el]) + 0.1, jour_e, false)
	var bebe_reste: bool = etat_bebe == Cit.HOME and int(c._state[ib]) == Cit.HOME and int(c._work[ib]) < 0
	var temoin_part: bool = int(c._state[i_el]) != Cit.HOME
	var parti_ecole := 0
	var eleve_jour := -1
	var majeur_jour := -1
	var poste_ou_rien := false
	for k in 60:
		# La petite enfance ne va pas à l'école : jamais de place ni de sortie pour l'école.
		ib = _idx(bebe)
		if ib < 0:
			break
		var age: int = c.age_years(ib, c.today())
		if age < Cit.SCHOOL_AGE and int(c._work[ib]) >= 0:
			parti_ecole += 1
		if eleve_jour < 0 and int(c._status[ib]) == Cit.ST_ELEVE:
			eleve_jour = c.today()
		if majeur_jour < 0 and int(c._age[ib]) == 1:
			majeur_jour = c.today()
			poste_ou_rien = int(c._status[ib]) == Cit.ST_CHOMEUR or int(c._status[ib]) == Cit.ST_OCCUPE
		if majeur_jour >= 0:
			break
		await _jour()
		if g._pop != c.total() or c.total() != c.households_total():
			inv_faux += 1
	check("T-DEM-02 : de 0 à 2 ans, aucune place à l'école ; à l'heure de partir, le nouveau-né reste à la maison (un élève témoin part)",
		parti_ecole == 0 and bebe_reste and temoin_part,
		"(%d jours avec une place ; nouveau-né : état %d → %d, école %d ; témoin : état %d)" % [parti_ecole, etat_bebe, int(c._state[ib]), int(c._work[ib]), int(c._state[i_el])])
	check("T-DEM-03 : élève à 3 ans (jour de naissance + 9, vu dans les 3 jours suivants)",
		eleve_jour >= jour_n + 9 and eleve_jour <= jour_n + 9 + 3, "(né le jour %d, élève le jour %d)" % [jour_n, eleve_jour])
	check("T-DEM-03 : majeur à 18 ans (jour + 54, vu dans les 3 jours) : actif sans emploi ou en poste",
		majeur_jour >= jour_n + 54 and majeur_jour <= jour_n + 54 + 3 and poste_ou_rien, "(majeur le jour %d)" % majeur_jour)
	check("INV-01 : population affichée = Σ taille × poids, chacun des jours de l'essai", inv_faux == 0, "(%d jours faux)" % inv_faux)
	check("comptes exacts après 60 jours de naissances et de décès", _exact() == "", _exact())
	d.force_death.clear()
	print("TEST jour %d : population %d, %d naissances, %d décès, %d placés en tout ; historique %d années" % [c.today(), c.total(), d.total_births, d.total_deaths, d.placed, d.history.size()])
	var ly: Dictionary = d.last_year()
	print("TEST dernière année de vie : %s" % str(ly))
	check("événements « naissance », « deces », « passage_age » comptés ; résumé de la semaine qui les cite",
		int(g._ev.total.get("naissance", 0)) > 0 and int(g._ev.total.get("deces", 0)) > 0 and int(g._ev.total.get("passage_age", 0)) > 0
		and _resume_cite(), "(%d, %d, %d)" % [int(g._ev.total.get("naissance", 0)), int(g._ev.total.get("deces", 0)), int(g._ev.total.get("passage_age", 0))])

	# Règles des décès liés aux incidents, appelées directement (jour ≥ 30, population ≥ 500).
	res_ids = []
	for id in g._bld.keys():
		var b: Dictionary = g._bld[id]
		if int(b.kind) == g.Z_RES and c.home_count(id) >= 20:
			res_ids.append(id)
	var a_temps := 0
	for k in 30:
		d.inc_today = -1000
		a_temps += d.fire_victims(res_ids[k % res_ids.size()], Disp.FIRE_SAVE - 1.0, Disp.FIRE_SAVE, Disp.FIRE_LOST)
		a_temps += d.malaise_victim(res_ids[k % res_ids.size()], Disp.MED_HOSP - 1.0, Disp.MED_HOSP, Disp.MED_GIVE)
	check("§C.4 bis : secours à temps (sous le délai sans risque) : aucun décès", a_temps == 0, "(%d)" % a_temps)
	var par_feu := 0
	var feux_morts := 0
	for k in 40:
		d.inc_today = -1000   # plafond quotidien levé pour mesurer le plafond par incendie
		var m: int = d.fire_victims(res_ids[k % res_ids.size()], Disp.FIRE_LOST, Disp.FIRE_SAVE, Disp.FIRE_LOST)
		par_feu = maxi(par_feu, m)
		feux_morts += m
	check("§C.4 bis : incendie sans secours : des victimes, au plus 3 par incendie", feux_morts > 0 and par_feu <= Demo.FIRE_VICTIMS_MAX,
		"(%d décès sur 40 incendies, au plus %d)" % [feux_morts, par_feu])
	var mal := 0
	var n_mal := 300
	for k in n_mal:
		d.inc_today = -1000
		mal += d.malaise_victim(res_ids[k % res_ids.size()], Disp.MED_GIVE, Disp.MED_HOSP, Disp.MED_GIVE)
	var taux_mal := float(mal) / float(n_mal)
	check("§C.4 bis : malaise sans ambulance (Réalistes) : décès ≈ 20 % (30 % après 75 ans)", taux_mal >= 0.13 and taux_mal <= 0.32,
		"(%d sur %d, %.0f %%)" % [mal, n_mal, 100.0 * taux_mal])
	# Plafond quotidien : 0,3 ‰ de la population, 1 au moins.
	d.inc_day = -1
	var jour_cap := 0
	for k in 40:
		jour_cap += d.fire_victims(res_ids[k % res_ids.size()], Disp.FIRE_LOST, Disp.FIRE_SAVE, Disp.FIRE_LOST)
		jour_cap += d.malaise_victim(res_ids[k % res_ids.size()], Disp.MED_GIVE, Disp.MED_HOSP, Disp.MED_GIVE)
	var cap := maxi(1, int(floor(float(c.total()) * Demo.INC_DAILY_CAP)))
	check("§C.4 bis : plafond quotidien respecté (0,3 ‰ de la population, 1 au moins)", jour_cap <= cap and jour_cap >= 1,
		"(%d décès pour un plafond de %d)" % [jour_cap, cap])
	# Réduits : la moitié du risque de Réalistes.
	_reglage(1)
	var red := 0
	for k in n_mal:
		d.inc_today = -1000
		red += d.malaise_victim(res_ids[k % res_ids.size()], Disp.MED_GIVE, Disp.MED_HOSP, Disp.MED_GIVE)
	check("réglage « Réduits » (par défaut) : environ la moitié des décès de « Réalistes »", float(red) / float(n_mal) >= 0.05 and float(red) / float(n_mal) <= 0.17,
		"(%d sur %d)" % [red, n_mal])
	# T-DEM-18 : Désactivés : aucun décès, des blessés graves.
	_reglage(0)
	var des := 0
	var hurt0: int = d.hurt_n
	for k in 60:
		d.inc_today = -1000
		des += d.fire_victims(res_ids[k % res_ids.size()], Disp.FIRE_LOST, Disp.FIRE_SAVE, Disp.FIRE_LOST)
		des += d.malaise_victim(res_ids[k % res_ids.size()], Disp.MED_GIVE, Disp.MED_HOSP, Disp.MED_GIVE)
	check("T-DEM-18 : réglage « Désactivés » : aucun décès lié aux incidents, des blessés graves", des == 0 and d.hurt_n > hurt0,
		"(%d décès, %d blessés graves)" % [des, d.hurt_n - hurt0])
	# Blessé grave : reste chez lui, garde son poste.
	var i_b := -1
	var i_t := -1
	for i in c.count:
		if int(c._age[i]) == 1 and int(c._job[i]) == 1 and int(c._work[i]) >= 0 and int(c._state[i]) == Cit.HOME and int(c._hurt[i]) <= c.today():
			if i_b < 0:
				i_b = i
			elif i_t < 0:
				i_t = i
				break
	var poste_b := int(c._work[i_b])
	var jour_b: int = c.today()
	c.set_hurt(i_b, jour_b + 3)
	c._last_day[i_b] = -1
	c._last_day[i_t] = -1
	c._step_agent(i_b, 0.5, float(c._start[i_b]) + 0.1, jour_b, false)
	c._step_agent(i_t, 0.5, float(c._start[i_t]) + 0.1, jour_b, false)
	check("blessé grave : reste chez lui à l'heure de partir (un témoin part), garde son poste",
		int(c._state[i_b]) == Cit.HOME and int(c._work[i_b]) == poste_b and int(c._state[i_t]) != Cit.HOME,
		"(blessé : état %d, poste %d → %d ; témoin : état %d)" % [int(c._state[i_b]), poste_b, int(c._work[i_b]), int(c._state[i_t])])
	# Branchement sur dispatch.gd : incendie en retard, malaise en retard.
	_reglage(2)
	var hb0: int = d.hurt_n + d.total_inc_deaths
	var hb1: int = hb0
	for k in 20:   # un incendie touche en moyenne 4 % des occupants présents : jusqu'à 20 essais
		var idf: int = res_ids[k]
		g._bld[idf]["fire"] = 1
		d.inc_today = -1000
		g._dispatch._fire_result({"bld": idf, "done": false}, Disp.FIRE_LOST - 1.0)
		hb1 = d.hurt_n + d.total_inc_deaths
		if hb1 > hb0:
			break
	var idm: int = res_ids[1]
	d.inc_today = -1000
	g._dispatch._med_result({"bld": idm, "type": Disp.T_MED, "cell": int(g._bld[idm].z) * g.N + int(g._bld[idm].x), "done": false}, Disp.MED_GIVE - 1.0)
	var hb2: int = d.hurt_n + d.total_inc_deaths
	check("dispatch.gd : un incendie et un malaise en retard passent par la démographie (blessés graves ou décès)", hb1 > hb0 and hb2 == hb1 + 1,
		"(incendie : +%d, malaise : +%d)" % [hb1 - hb0, hb2 - hb1])
	check("comptes exacts après les essais d'incidents", _exact() == "" and c.total() == c.households_total(), _exact())

	# T-DEM-13 : coût du traitement quotidien, moyenne de 12 jours, ramené à 10 000 personnes.
	var cout := 0
	for k in 12:
		await _jour()
		cout += d.cost_us
	var cout_10k := float(cout) / 12.0 / 1000.0 * 10000.0 / maxf(1.0, float(c.total()))
	print("MESURE T-DEM-13 : %.2f ms par jour pour %d personnes, soit %.2f ms à 10 000 (machine de travail)" % [float(cout) / 12000.0, c.total(), cout_10k])
	check("T-DEM-13 : coût du traitement quotidien ≤ 2 ms à 10 000 personnes (machine de travail)", cout_10k <= 2.0, "(%.2f ms)" % cout_10k)

	# Sauvegarde en cours d'année de vie : compteurs relus ; deux chargements, même suite.
	if posmod(c.today(), Cit.DEMO_YEAR_DAYS) == 0:
		await _jour()
	_effacer(4)
	var sv: bool = g._save(4)
	var avant: Dictionary = d.save_data()
	var pop_s: int = c.total()
	# D-53 A (I-02-05, accord du 15 déc.) : arbre en pause du premier chargement à la fin des deux
	# suites, comme T-INT-09 : les effets de la ville (temps réel) ne tournent pas entre les jours,
	# et les deux chargements ne dépendent que du fichier.
	paused = true
	var l1: bool = await g._load(4)
	c = g._citizens
	d = g._demography
	await frames(2)
	var apres: Dictionary = d.save_data()
	check("sauvegarde en cours d'année de vie : compteurs et historique relus à l'identique, population identique",
		sv and l1 and str(avant) == str(apres) and c.total() == pop_s, "(année %d, %d entrées d'historique ; population %d → %d)" % [int(avant.year), (avant.history as Array).size(), pop_s, c.total()])
	var suite1 := []
	for k in 3:
		await _jour()
		suite1.append([d.total_births, d.total_deaths, c.total()])
	var l2: bool = await g._load(4)
	c = g._citizens
	d = g._demography
	await frames(2)
	var suite2 := []
	for k in 3:
		await _jour()
		suite2.append([d.total_births, d.total_deaths, c.total()])
	paused = false
	check("deux chargements du même fichier : mêmes naissances, décès et population les 3 jours suivants", l2 and str(suite1) == str(suite2),
		"(%s / %s)" % [str(suite1), str(suite2)])
	_effacer(4)

	# ---------------------------------------------------------------------------------------
	# 3. Ménages pondérés (indiv_max = 500).
	await _ville(500, "Démographie pondérée", 3000, 4000.0, 10.0)
	_reglage(2)
	c.fuse()
	var fabriques := _fabriquer_ponderes(15)
	print("TEST info : %d ménages pondérés fabriqués par le test (option A)" % fabriques)
	await frames(20)
	var lourds := 0
	for h in c.hh.n:
		lourds += int(c.hh.weight[h] > 1)
	var inv_p := 0
	var exact_p := 0
	var n_detache := 0
	copies_n = 0
	g._ev.subscribe("deces", 99, func(r): if int(r.vals.get("n", 1)) > 1: copies_n += 1)
	g._ev.subscribe("naissance", 99, func(r): if int(r.vals.get("n", 1)) > 1: copies_n += 1)
	var hh0: int = c.hh.n
	var tb_p: int = d.total_births
	var td_p: int = d.total_deaths
	# Sur les ménages pondérés : décès à 50 % d'un membre (k ~ Binomiale(w ; 0,5) copies), et
	# naissance forcée dans les autres (toutes les copies, si le logement a la place).
	var poids0 := 0
	var forces := 0
	for h in c.hh.n:
		if c.hh.weight[h] > 1:
			poids0 += int(c.hh.weight[h])
			if forces % 2 == 0:
				d.force_death[int(c._pid[c.hh.member(h, 0)])] = 0.5
			else:
				d.force_birth[int(c.hh.hid[h])] = 1.0
			forces += 1
	for k in 30:
		if k == 3:
			d.force_death.clear()
			d.force_birth.clear()
		await _jour()
		if g._pop != c.total() or c.total() != c.households_total():
			inv_p += 1
		if _exact() != "":
			exact_p += 1
	print("TEST pondérée : %d ménages dont %d pondérés au départ ; 30 jours : %d naissances, %d décès, %d événements à plusieurs copies" % [hh0, lourds, d.total_births - tb_p, d.total_deaths - td_p, copies_n])
	check("ménages pondérés : naissances et décès en copies détachées, INV-01 chaque jour, comptes exacts chaque jour",
		lourds > 0 and copies_n > 0 and inv_p == 0 and exact_p == 0 and d.total_births - tb_p > 0 and d.total_deaths - td_p > 0,
		"(%d ménages pondérés, %d copies en tout ; %d jours faux, %d jours aux comptes faux ; %s)" % [lourds, poids0, inv_p, exact_p, _exact()])

	# ---------------------------------------------------------------------------------------
	# 3 bis. T-DEM-16 : ville sans services.
	await _sans_services()

	# ---------------------------------------------------------------------------------------
	# 4. T-DEM-09 (D-17 A) : pyramide stationnaire de la table, 72 jours.
	await _stationnaire()
	_fin()


func _fin() -> void:
	if reglage0 == null:
		if g._ui._cfg.has_section_key("jeu", "deces_incidents"):
			g._ui._cfg.erase_section_key("jeu", "deces_incidents")
	else:
		g._ui._cfg.set_value("jeu", "deces_incidents", reglage0)
	_effacer(4)
	print("TEST I-02-03 : %d réussis, %d échecs" % [ok, ko])
	quit()


# --- Aides ------------------------------------------------------------------------------------

func _a_poste(h: int) -> int:
	if h < 0:
		return -1
	for k in c.hh.size[h]:
		var i: int = c.hh.member(h, k)
		if i < c.count and int(c._age[i]) == 1 and int(c._job[i]) == 1 and int(c._work[i]) >= 0:
			return i
	return -1


func _enfant_ecole(h: int) -> int:
	if h < 0:
		return -1
	for k in c.hh.size[h]:
		var i: int = c.hh.member(h, k)
		if i < c.count and int(c._age[i]) == 0 and int(c._work[i]) >= 0:
			return i
	return -1


func _enfants_moins_de(h: int, ans: int) -> bool:
	for k in c.hh.size[h]:
		var i: int = c.hh.member(h, k)
		if int(c._age[i]) == 0 and c.age_years(i, c.today()) >= ans:
			return false
	return true


func _adultes(h: int) -> int:
	var n := 0
	for k in c.hh.size[h]:
		n += int(int(c._age[c.hh.member(h, k)]) != 0)
	return n


func _couple_fh(h: int) -> bool:
	var day: int = c.today()
	var a1 := -1
	var s1 := 0
	var a2 := -1
	var s2 := 0
	var kids := 0
	for k in c.hh.size[h]:
		var i: int = c.hh.member(h, k)
		var a: int = c.age_years(i, day)
		if a < 18:
			kids += 1
		elif a > a1:
			a2 = a1
			s2 = s1
			a1 = a
			s1 = int(c._sex[i])
		elif a > a2:
			a2 = a
			s2 = int(c._sex[i])
	return kids == 0 and a2 >= 18 and a1 - a2 <= 5 and s1 != s2 and a2 <= 37 and a1 <= 45


func _resume_cite() -> bool:
	g._ev.week["naissance"] = maxi(1, int(g._ev.week.get("naissance", 0)))
	g._ev.weekly_summary()
	var j: Array = g._missions.journal
	return not j.is_empty() and str(j[0][2]).contains("naissance")


## T-DEM-09 : population construite dans une ville vide, âges tirés selon la pyramide
## stationnaire de la table (nombre à l'âge a ∝ survivants l(a)), en ménages : couples
## femme-homme d'âges proches (6 adultes sur 10), enfants rattachés à une mère de 18 à 44 ans
## de plus qu'eux, autres adultes seuls ; logements remplis aux deux tiers au plus. Puis
## 72 jours (24 années de vie) ; la demande d'installation suit la population (ni arrivée ni
## départ par la demande). Taux bruts dans [7 ; 13] ‰.
func _stationnaire() -> void:
	await g._new_game(0, "Pyramide stationnaire", 900000.0)
	c = g._citizens
	d = g._demography
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 0.0
	g._compute_effects()
	await frames(2)
	_reglage(1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	var day: int = c.today()
	# Densités l(a) par sexe.
	var lx := [[], []]
	for sx in 2:
		var l := 1.0
		for a in 111:
			var dl: float = l * Demo.q(a, sx)
			(lx[sx] as Array).append(l - 0.5 * dl)
			l -= dl
	var cum := [[], []]
	for sx in 2:
		var s := 0.0
		for v in lx[sx]:
			s += float(v)
			(cum[sx] as Array).append(s)
	var N := 6000
	var women := []
	var men := []
	var kids := []
	for k in N:
		var sx := 0 if rng.randf() < Demo.GIRL_SHARE else 1
		var u: float = rng.randf() * float((cum[sx] as Array).back())
		var a := (cum[sx] as Array).bsearch(u)
		if a < 18:
			kids.append([a, sx])
		elif sx == 0:
			women.append(a)
		else:
			men.append(a)
	women.sort()
	men.sort()
	# Ménages : [femme ou -1, homme ou -1, enfants [[âge, sexe]]]
	var mens := []
	var men_libres := men.duplicate()
	for a in women:
		var hh_ := [a, -1, []]
		if rng.randf() < 0.6:
			var best := -1
			for j in men_libres.size():
				if absi(int(men_libres[j]) - a) <= 3:
					best = j
					break
			if best >= 0:
				hh_[1] = men_libres[best]
				men_libres.remove_at(best)
		mens.append(hh_)
	for a in men_libres:
		mens.append([-1, a, []])
	kids.shuffle()
	var orphelins := 0
	for kd in kids:
		var place := -1
		for t_ in 60:
			var j := rng.randi() % mens.size()
			var m: Array = mens[j]
			if int(m[0]) >= 0 and int(m[0]) - int(kd[0]) >= 20 and int(m[0]) - int(kd[0]) <= 42 and (m[2] as Array).size() < 3:
				place = j
				break
		if place < 0:
			orphelins += 1
			continue
		(mens[place][2] as Array).append(kd)
	# Logements : remplis aux deux tiers au plus.
	var homes := []
	for id in g._bld.keys():
		var b: Dictionary = g._bld[id]
		if int(b.kind) == g.Z_RES:
			homes.append(id)
	var hi := 0
	var poses := 0
	for m in mens:
		var n := int(m[0] >= 0) + int(m[1] >= 0) + (m[2] as Array).size()
		var home := -1
		for t_ in homes.size():
			var id: int = homes[(hi + t_) % homes.size()]
			if c.home_count(id) + n <= int(c._capacity(g._bld[id]) * 2 / 3):
				home = id
				hi = (hi + t_) % homes.size()
				break
		if home < 0:
			break
		var adults := []
		if int(m[0]) >= 0:
			adults.append([int(m[0]), 0])
		if int(m[1]) >= 0:
			adults.append([int(m[1]), 1])
		var senior_only := true
		for x in adults:
			senior_only = senior_only and int(x[0]) >= Cit.RETIRE_AGE
		var prof := 4 if senior_only else (5 if adults.size() == 1 and not (m[2] as Array).is_empty() else 1)
		var h: int = c.hh.add(home, prof, -1, 1, day)
		var membres: Array = (m[2] as Array) + adults
		for x in membres:
			var a := int(x[0])
			var band := 0 if a < 18 else (1 if a < Cit.RETIRE_AGE else 2)
			var i: int = c._add_person(home, band, h)
			c._birth[i] = day - a * Cit.DEMO_YEAR_DAYS - rng.randi_range(0, Cit.DEMO_YEAR_DAYS - 1)
			c._sex[i] = int(x[1])
			c._status[i] = Cit.status_for(band, a, false)
			poses += 1
	g._settle_demand = float(c.total())
	g._compute_effects()
	g._compute_stats()
	await frames(4)
	var tranches := [0, 0, 0]
	for i in c.n_pers:
		tranches[int(c._age[i])] += c._w(i)
	print("TEST pyramide stationnaire : %d personnes posées (%d enfants sans mère d'âge possible laissés de côté), %d ménages ; moins de 18 ans %d %%, 64 ans et plus %d %%" %
		[poses, orphelins, c.hh.n, int(100.0 * tranches[0] / maxf(1.0, c.total())), int(100.0 * tranches[2] / maxf(1.0, c.total()))])
	# Naissances attendues la première année d'après §C.3 (somme des probabilités), et la part
	# perdue faute de place dans le logement.
	var sp := 0.0
	var sp_place := 0.0
	var var_place := 0.0
	var couples := 0
	var meres := 0
	for h in c.hh.n:
		var p: float = d.birth_probability(c, h, c.today())
		sp += p * float(c.hh.weight[h])
		if p > 0.0:
			couples += 1
		if p > 0.0 and c.home_count(int(c.hh.home[h])) + 1 <= c._capacity(g._bld[int(c.hh.home[h])]) and c.hh.size[h] < c.hh.MAX_MEM:
			sp_place += p * float(c.hh.weight[h])
			var_place += p * (1.0 - p) * float(c.hh.weight[h])
	var sq := 0.0
	for i in c.n_pers:
		var a: int = c.age_years(i, c.today())
		sq += Demo.q(a, int(c._sex[i])) * float(c._w(i))
		if c._sex[i] == 0 and a >= 18 and a <= 44:
			meres += 1
	print("MESURE T-DEM-09 : décès attendus la 1re année (Σ q) %.1f soit %.1f ‰" % [sq, 1000.0 * sq / c.total()])
	print("MESURE T-DEM-09 : naissances attendues la 1re année (§C.3) %.1f soit %.1f ‰ ; avec la place %.1f ‰ ; %d ménages où une naissance est possible ; %d femmes de 18 à 44 ans (%.0f %%)" %
		[sp, 1000.0 * sp / c.total(), 1000.0 * sp_place / c.total(), couples, meres, 100.0 * meres / c.total()])
	var b0: int = d.total_births
	var m0: int = d.total_deaths
	var pop_jours := 0.0
	var dep0: int = int(g._ev.total.get("depart", 0))
	var y_debut := -1
	var nais_an1 := 0
	var deces_18 := 0
	var pop_18 := 0.0
	for k in 72:
		g._settle_demand = float(c.total())
		await _jour()
		pop_jours += float(c.total())
		if k == 2:
			nais_an1 = d.total_births - b0
		if k == 17:
			deces_18 = d.total_deaths - m0
			pop_18 = pop_jours / 18.0
		if y_debut < 0:
			y_debut = d.year
		if k == 2 or k == 17 or k == 35 or k == 71:
			print("MESURE T-DEM-09 jour %d : population %d, naissances %d, décès %d depuis le début" % [k + 1, c.total(), d.total_births - b0, d.total_deaths - m0])
	var naissances: int = d.total_births - b0
	var deces: int = d.total_deaths - m0
	var annees := 72.0 / float(Cit.DEMO_YEAR_DAYS)
	var pop_moy := pop_jours / 72.0
	var nat := 1000.0 * float(naissances) / annees / pop_moy
	var mor := 1000.0 * float(deces) / annees / pop_moy
	print("MESURE T-DEM-09 : %d naissances, %d décès en 24 années de vie, population moyenne %.0f ; natalité %.1f ‰, mortalité %.1f ‰ ; %d départs de ménages, %d enfants placés" %
		[naissances, deces, pop_moy, nat, mor, int(g._ev.total.get("depart", 0)) - dep0, d.placed])
	# D-20 A (13 déc.) : T-DEM-09 en deux temps. Le contrôle des taux sur 72 jours revient en
	# I-02-04 (formation des couples), ci-dessous ; les deux contrôles de D-20 A restent.
	check("T-DEM-09 : mortalité brute sur 72 jours dans [7 ; 13] ‰ (pyramide stationnaire)", mor >= 7.0 and mor <= 13.0, "(%.1f ‰)" % mor)
	check("T-DEM-09 : natalité brute sur 72 jours dans [7 ; 13] ‰ (pyramide stationnaire)", nat >= 7.0 and nat <= 13.0, "(%.1f ‰)" % nat)
	var mor18 := 1000.0 * float(deces_18) / (18.0 / float(Cit.DEMO_YEAR_DAYS)) / maxf(1.0, pop_18)
	check("T-DEM-09 (D-20 A) : mortalité brute sur les 6 premières années de vie (18 jours) dans [7 ; 13] ‰ (pyramide stationnaire)",
		mor18 >= 7.0 and mor18 <= 13.0, "(%d décès, population moyenne %.0f : %.1f ‰)" % [deces_18, pop_18, mor18])
	var ecart := sqrt(maxf(var_place, 1.0))
	check("T-DEM-09 (D-20 A) : naissances de la 1re année = attendu de §C.3 (avec la place), à 3 écarts-types près",
		absf(float(nais_an1) - sp_place) <= 3.0 * ecart, "(%d observées, %.1f attendues, écart-type %.1f)" % [nais_an1, sp_place, ecart])
	check("T-DEM-09 : comptes exacts après 72 jours", _exact() == "", _exact())


## Un jour de jeu avec les secours : le temps avance par pas de 1 s, dispatch._tick à chaque
## pas (incendies, malaises, délais), l'horloge passe les étapes du jour à la fin.
func _jour_secours() -> void:
	var pas := 1.0
	var n := int(float(g.day_cycle_s) / pas)
	for k in n:
		g._time += pas
		g._dispatch._tick(pas)
		g._clock.advance(-1)
		if d.inc_day >= 0:
			inc_par_jour[d.inc_day] = maxi(int(inc_par_jour.get(d.inc_day, 0)), d.inc_today)
	await frames(1)


func _sans_services() -> void:
	await _ville(10000, "Sans services", 3000, 4000.0, 10.0)
	_reglage(2)
	var retires := 0
	for id in g._bld.keys().duplicate():
		var k := int(g._bld[id].kind)
		if k == g.S_FIRE or k == g.S_HEALTH:
			g._remove_building(id)
			retires += 1
	g._compute_effects()
	g._clock.run_days(30 - c.today())   # fin de la période de grâce
	await frames(2)
	var inc0: int = d.total_inc_deaths
	var dec0: int = d.total_deaths
	var feux0: int = int(g._ev.total.get("incendie_detruit", 0))
	var depasse := 0
	var max_jour := 0
	inc_par_jour.clear()
	var pop_min: int = c.total()
	for k in 30:
		await _jour_secours()
		pop_min = mini(pop_min, c.total())
	var cap_min := maxi(1, int(floor(float(pop_min) * Demo.INC_DAILY_CAP)))
	for j in inc_par_jour.keys():
		max_jour = maxi(max_jour, int(inc_par_jour[j]))
		if int(inc_par_jour[j]) > maxi(cap_min, 1) and int(inc_par_jour[j]) > maxi(1, int(floor(float(c.total()) * Demo.INC_DAILY_CAP))):
			depasse += 1
	var inc: int = d.total_inc_deaths - inc0
	var somme := 0
	for j in inc_par_jour.keys():
		somme += int(inc_par_jour[j])
	var dec: int = d.total_deaths - dec0
	var part := float(inc) / maxf(1.0, float(dec))
	print("MESURE T-DEM-16 : %d stations retirées ; 30 jours : %d décès dont %d liés aux incidents (%.1f %%), au plus %d en un jour ; %d bâtiments brûlés ; %d blessés graves cette année de vie ; population %d" %
		[retires, dec, inc, 100.0 * part, max_jour, int(g._ev.total.get("incendie_detruit", 0)) - feux0, d.hurt_n, c.total()])
	check("T-DEM-16 : sans caserne ni clinique, « Réalistes » : des décès liés aux incidents, au plus 20 % des décès ; plafond quotidien jamais dépassé",
		inc > 0 and part <= 0.20 and depasse == 0 and somme == inc, "(%d sur %d, %.1f %% ; par jour de calendrier : %s ; plafond %d à %d ; %d jours au-delà)" % [inc, dec, 100.0 * part, str(inc_par_jour), cap_min, maxi(1, int(floor(float(c.total()) * Demo.INC_DAILY_CAP))), depasse])
	check("comptes exacts après 30 jours sans services", _exact() == "" and g._pop == c.total(), _exact())
	# Aucune mort liée aux incidents sous 500 habitants, même après le 30e jour.
	await _ville(10000, "Petite ville", 200, 300.0, 4.0)
	_reglage(2)
	c.attract_force = 0.0   # D-54 A (I-02-05, accord du 15 déc.) : pas d'arrivée par attractivité, la ville reste petite
	g._clock.run_days(31)
	await frames(2)
	var petits := []
	for id in g._bld.keys():
		if int(g._bld[id].kind) == g.Z_RES and c.home_count(id) > 0:
			petits.append(id)
	var morts := 0
	for k in 40:
		d.inc_today = -1000
		morts += d.fire_victims(petits[k % petits.size()], Disp.FIRE_LOST, Disp.FIRE_SAVE, Disp.FIRE_LOST)
		morts += d.malaise_victim(petits[k % petits.size()], Disp.MED_GIVE, Disp.MED_HOSP, Disp.MED_GIVE)
	check("T-DEM-16 : sous 500 habitants (jour %d), aucun décès lié aux incidents, même sans secours" % c.today(),
		c.total() < 500 and morts == 0, "(%d habitants, %d décès)" % [c.total(), morts])
	c.attract_force = -1.0


func _process(dt: float) -> bool:
	t += dt
	if not started and g != null and g._booted:
		started = true
		_run()
	return t > 1500.0
