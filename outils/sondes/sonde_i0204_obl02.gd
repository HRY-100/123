extends SceneTree
## Intervention I-02-04 : formation et séparation des ménages (09 §5 ; 05_01 §C.6, §C.8, §E.2 ;
## décisions D-23 A à D-27 A du 13 déc. 2026).
##
## 1. Fonctions pures : probabilité de départ du foyer selon l'âge, niveau gardé, revenu d'un
##    adulte seul.
## 2. Ville de 4 000 habitants avec agents :
##    - T-OBL-02 : un jeune de 20 ans chez ses parents quitte le foyer (forcé, horloge) et prend
##      un logement libre ; deux adultes seuls de 28 et 30 ans se mettent en couple dans le
##      logement du plus grand ménage, l'autre place est libérée ; événements `menage_forme` ;
##    - sans logement (tous les immeubles en travaux le temps de l'essai) : le jeune reste,
##      `leave_fail` augmente ; à partir de 2 échecs il peut partir de la ville (0,3), la
##      demande d'installation baisse d'autant ;
##    - T-DEM-11 : un couple dont les deux logements sont pleins cherche un autre logement ;
##      sans logement, pas de couple cette année (D-25 A) ; une naissance est refusée dans un
##      logement plein ;
##    - séparation : un adulte part avec un ménage d'une personne, les enfants restent, le
##      ménage devient monoparental ; `menage_separe` ;
##    - recomposition : un adulte seul avec enfants et un partenaire ; 6 membres au plus ;
##    - partenaire venu de l'extérieur : population + 1, demande + 1 ;
##    - 60 jours sans forçage : INV-01, INV-02, aucun logement au-delà de sa capacité, comptes
##      exacts chaque jour ; taux de séparation mesuré ≈ 0,02 ; part des couples de même sexe ;
##      relevés de jouabilité ; coût (T-DEM-13) ;
##    - sauvegarde : compteurs et `leave_fail` relus, suite identique sur 2 chargements.
## 3. Ménages pondérés (indiv_max = 500, puis fusion §E.2) : séparation, départ du foyer et mise
##    en couple sur des ménages de poids > 1, copies détachées une à une (D-26 A), comptes exacts
##    après chacune ; couple entre un ménage avec agents et un ménage sans agents (§E.2) ;
##    30 jours, INV-01, INV-02, comptes exacts chaque jour.
## Emplacement 4, nettoyé à la fin.
##     godot --headless --path . -s res://outils/tests/test_i0204.gd

const Cit = preload("res://bench/citizens.gd")
const Demo = preload("res://bench/demography.gd")
const HH = preload("res://bench/households.gd")

var g
var c
var d
var t := 0.0
var started := false
var ok := 0
var ko := 0
var formes := []                    # événements menage_forme reçus : [motif, hid, parent, sexes des 2 adultes les plus âgés]
var separes := 0
var departs_demo := {}              # motif → personnes parties (événements « depart » de la démographie)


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
		var cle := [c.hh.home[h], int(c.hh.prof[h]), sig]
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


## Comptes tenus par citizens.gd comparés à un recalcul personne par personne (comme test_i0203).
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


## INV-02 : chaque personne dans un seul ménage ; chaque ménage dans un logement existant
## (immeuble d'habitation) ; aucun logement au-delà de sa capacité. Renvoie "" si vrai.
func _inv02() -> String:
	var H = c.hh
	var vu := PackedInt32Array()
	vu.resize(c.n_pers)
	var doubles := 0
	var sans := 0
	for h in H.n:
		for k in H.size[h]:
			var i: int = H.member(h, k)
			if i >= 0 and i < c.n_pers:
				vu[i] += 1
		var b = g._bld.get(int(H.home[h]))
		if b == null or int(b.kind) != g.Z_RES:
			sans += 1
	for i in c.n_pers:
		if vu[i] != 1:
			doubles += 1
	var plein := 0
	var pire := ""
	for id in c._home_n.keys():
		var n := int(c._home_n[id])
		var b = g._bld.get(id)
		if n > 0 and b != null and n > c._capacity(b):
			plein += 1
			pire = "immeuble %d : %d pour %d" % [id, n, c._capacity(b)]
	if doubles > 0 or sans > 0 or plein > 0:
		return "%d personnes hors d'un ménage unique, %d ménages sans logement, %d logements au-delà de leur capacité %s" % [doubles, sans, plein, pire]
	return ""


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


func _jour() -> void:
	g._clock.run_days(1)
	await frames(2)


func _idx(pid: int) -> int:
	return int(c._pid_idx.get(pid, -1))


func _hh_of(pid: int) -> int:
	var i := _idx(pid)
	return int(c._hh[i]) if i >= 0 else -1


func _adultes(h: int) -> int:
	var n := 0
	for k in c.hh.size[h]:
		n += int(int(c._age[c.hh.member(h, k)]) != 0)
	return n


func _enfants(h: int) -> int:
	return int(c.hh.size[h]) - _adultes(h)


## Âge en années posé pour la personne i (milieu de son année de vie), tranche et statut suivis.
func _poser_age(i: int, ans: int) -> void:
	c._birth[i] = c.today() - ans * Cit.DEMO_YEAR_DAYS - 1


## Premier ménage d'agents (poids 1) qui vérifie f(h), en évitant les ménages déjà pris.
func _find_hh(f: Callable, pris: Array = []) -> int:
	for h in c.hh.n:
		if int(c.hh.weight[h]) != 1 or not c.hh_has_agents(h) or pris.has(int(c.hh.hid[h])):
			continue
		if f.call(h):
			return h
	return -1


## Ménage d'une seule personne, adulte d'âge actif, du sexe donné (−1 : indifférent).
func _seul(h: int, sx := -1) -> bool:
	if int(c.hh.size[h]) != 1:
		return false
	var i: int = c.hh.member(h, 0)
	return int(c._age[i]) == 1 and (sx < 0 or int(c._sex[i]) == sx)


## Lot 5+ : ménage d'un seul actif (et sans retraité), du sexe « sx », avec ou sans enfants.
func _un_adulte(h: int, sx: int) -> bool:
	if int(c.hh.weight[h]) != 1 or not c.hh.housed(h):
		return false
	var n := 0
	var ok_sx := false
	for k in c.hh.size[h]:
		var i: int = c.hh.member(h, k)
		if int(c._age[i]) == 2:
			return false
		if int(c._age[i]) == 1:
			n += 1
			ok_sx = int(c._sex[i]) == sx
	return n == 1 and ok_sx


## L'adulte (actif ou retraité) d'un ménage qui n'en a qu'un.
func _seul_adulte_ou(h: int) -> int:
	for k in c.hh.size[h]:
		var i: int = c.hh.member(h, k)
		if int(c._age[i]) != 0:
			return i
	return -1


func _seul_adulte(h: int) -> int:
	for k in c.hh.size[h]:
		var i: int = c.hh.member(h, k)
		if int(c._age[i]) == 1:
			return i
	return -1


func _has_room2(h: int, n: int) -> bool:
	var b = g._bld.get(int(c.hh.home[h]))
	return b != null and c.home_count(int(c.hh.home[h])) + n <= c._capacity(b)


func _plein(bld: int) -> bool:
	var b = g._bld.get(bld)
	return b != null and c.home_count(bld) >= c._capacity(b)


## Tous les immeubles d'habitation « en travaux » le temps d'un essai : _find_home n'en trouve
## aucun. Renvoie les identifiants touchés, pour les remettre.
func _sans_logement() -> Array:
	var ids := []
	for id in g._bld.keys():
		var b: Dictionary = g._bld[id]
		if int(b.kind) == g.Z_RES and float(b.get("build", 0.0)) <= 0.0:
			b.build = 1.0
			ids.append(id)
	return ids


func _remettre(ids: Array) -> void:
	for id in ids:
		g._bld[id].build = 0.0


func _abonner() -> void:
	g._ev.subscribe("menage_forme", 99, func(r): _forme(r))
	g._ev.subscribe("menage_separe", 99, func(r): _separe(r))
	g._ev.subscribe("depart", 99, func(r): _depart(r))


func _separe(_r) -> void:
	separes += 1


func _depart(r) -> void:
	if str(r.src) == "demography":
		var m := str(r.vals.get("motif", ""))
		departs_demo[m] = int(departs_demo.get(m, 0)) + int(r.vals.get("personnes", 0))


## Dernier identifiant enregistré par le bus (les appels directs ne passent pas par l'horloge :
## leurs événements sont enregistrés tout de suite, livrés aux abonnés à l'étape suivante).
func _personnes(evs: Array, motif: String) -> int:
	var n := 0
	for e in evs:
		if str(e.vals.get("motif", "")) == motif:
			n += int(e.vals.get("personnes", 0))
	return n


func _id_bus() -> int:
	var rc: Array = g._ev.recents
	return int(rc.back().id) if not rc.is_empty() else -1


func _evts(kind: String, id0: int) -> Array:
	var out := []
	for r in g._ev.recents:
		if int(r.id) > id0 and str(r.kind) == kind and str(r.src) == "demography":
			out.append(r)
	return out


func _forme(r) -> void:
	var hid := int(r.ids.get("hid", -1))
	var h := int(c.hh.index_of_hid.get(hid, -1))
	var sx := []
	if h >= 0:
		var ad := []
		for k in c.hh.size[h]:
			var i: int = c.hh.member(h, k)
			if int(c._age[i]) != 0:
				ad.append(i)
		ad.sort_custom(func(x, y): return int(c._birth[x]) < int(c._birth[y]))
		for k in mini(2, ad.size()):
			sx.append(int(c._sex[ad[k]]))
	formes.append([str(r.vals.get("motif", "")), hid, int(r.ids.get("parent", -1)), sx])


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)

	# ---------------------------------------------------------------------------------------
	# 1. Fonctions pures.
	check("départ du foyer : 0,15 à 18 ans, 0,25 à 21-22 ans, 0,35 de 25 à 30 ans, 0 hors de 18-30 ans",
		is_equal_approx(Demo.leave_p(18), 0.15) and absf(Demo.leave_p(21) - (0.15 + 0.2 * 3.0 / 7.0)) < 1e-6 and is_equal_approx(Demo.leave_p(25), 0.35)
		and is_equal_approx(Demo.leave_p(30), 0.35) and Demo.leave_p(17) == 0.0 and Demo.leave_p(31) == 0.0,
		"(18 : %.3f ; 21 : %.3f ; 25 : %.3f ; 30 : %.3f)" % [Demo.leave_p(18), Demo.leave_p(21), Demo.leave_p(25), Demo.leave_p(30)])
	check("niveau gardé : modeste, intermédiaire, aisé et étudiant gardés ; retraité et monoparental → modeste",
		Demo.level_of(0) == 0 and Demo.level_of(1) == 1 and Demo.level_of(2) == 2 and Demo.level_of(3) == 3 and Demo.level_of(4) == 0 and Demo.level_of(5) == 0)
	check("D-27 A : revenu d'un jeune adulte : salaire du profil s'il a un emploi, sinon 950 €",
		is_equal_approx(Demo.adult_income(0, true), 1450.0) and is_equal_approx(Demo.adult_income(1, true), 2300.0) and is_equal_approx(Demo.adult_income(0, false), 950.0))

	# ---------------------------------------------------------------------------------------
	# 2. Ville avec agents.
	await _ville(10000, "Ménages", 3000, 4000.0, 10.0)
	_abonner()
	print("TEST ville : %d habitants, %d ménages, %d agents, jour %d" % [c.total(), c.hh.n, c.count, c.today()])
	check("ville de départ : comptes exacts, INV-02", _exact() == "" and _inv02() == "", _exact() + _inv02())
	var pris := []

	# T-OBL-02 (a) : un jeune de 20 ans chez ses parents (45 ans) quitte le foyer, par l'horloge.
	var h_par := _find_hh(func(h): return _adultes(h) == 2 and _enfants(h) >= 1, pris)
	pris.append(int(c.hh.hid[h_par]))
	var hid_par := int(c.hh.hid[h_par])
	var jeune := -1
	for k in c.hh.size[h_par]:
		var i: int = c.hh.member(h_par, k)
		if int(c._age[i]) == 0 and jeune < 0:
			jeune = i
			_poser_age(i, 20)
		elif int(c._age[i]) != 0:
			_poser_age(i, 45)
	var pid_j := int(c._pid[jeune])
	var bld_par := int(c.hh.home[h_par])
	var n_par0: int = c.home_count(bld_par)
	d.force_leave[pid_j] = 1.0
	var f0 := formes.size()
	print("SONDE avant : hh %d taille %d poids %d adultes %d age_j %d lfail %d niveau %d job %d" % [h_par, c.hh.size[h_par], c.hh.weight[h_par], _adultes(h_par), c._age[jeune], c._lfail[jeune], d.level_of(int(c.hh.prof[h_par])), c._job[jeune]])
	var lv: int = d.level_of(int(c.hh.prof[h_par]))
	var inc0: float = d.adult_income(lv, int(c._job[jeune]) == 1)
	var H = c.hh
	var vac := 0
	var vac_ok := 0
	var rmin := 1e9
	var mr: float = inc0 * H.EFFORT_MOVE
	var mr2: float = inc0 * H.EFFORT_LEAVE * 0.9
	for id in c._res_ids:
		if not g._bld.has(id):
			continue
		var bb: Dictionary = g._bld[id]
		var tt: int = c.vacant_type(id, 1)
		if tt < 0 or bool(bb.get("soc", false)):
			continue
		vac += 1
		var rr: float = H.market_rent(g, bb, tt)
		rmin = minf(rmin, rr)
		if rr <= mr2:
			vac_ok += 1
	print("SONDE logements libres pour 1 : %d ; abordables %d ; loyer min %.1f ; plafonds %.1f / %.1f ; pop %d ménages %d" % [vac, vac_ok, rmin, mr, mr2, c.total(), c.hh.n])
	print("SONDE revenu %.1f home_for %d" % [inc0, d._home_for(c, 1, lv, bld_par, inc0)])
	for k in 3:
		await _jour()
		var ii: int = _idx(pid_j)
		print("SONDE jour %d : idx %d age %d lfail %d hh %d taille %d ad %d age_y %d leaves %d" % [c.today(), ii, c._age[ii] if ii>=0 else -1, c._lfail[ii] if ii>=0 else -1, _hh_of(pid_j), c.hh.size[_hh_of(pid_j)] if _hh_of(pid_j)>=0 else -1, _adultes(_hh_of(pid_j)) if _hh_of(pid_j)>=0 else -1, c.age_years(ii, c.today()) if ii>=0 else -1, d.total_leaves])
	d.force_leave.clear()
	var hj := _hh_of(pid_j)
	var ij := _idx(pid_j)
	var ev_ok := false
	for e in formes.slice(f0):
		if str(e[0]) == "decohabitation" and int(e[2]) == hid_par and hj >= 0 and int(e[1]) == int(c.hh.hid[hj]):
			ev_ok = true
	check("T-OBL-02 : un jeune de 20 ans quitte le foyer : ménage d'une personne dans un autre logement, majeur, leave_fail à 0, événement « menage_forme » (décohabitation)",
		ij >= 0 and hj >= 0 and int(c.hh.size[hj]) == 1 and int(c.hh.home[hj]) != bld_par and int(c._age[ij]) == 1 and int(c._lfail[ij]) == 0 and ev_ok
		and c.hh.index_of_hid.has(hid_par),
		"(ménage %d membre(s), logement %d → %d, événement %s ; logés chez les parents %d → %d)" % [int(c.hh.size[hj]) if hj >= 0 else -1, bld_par,
			int(c.hh.home[hj]) if hj >= 0 else -1, str(ev_ok), n_par0, c.home_count(bld_par)])
	check("comptes exacts et INV-02 après le départ du foyer", _exact() == "" and _inv02() == "", _exact() + _inv02())

	quit()
	return
	# T-OBL-02 (b) : deux adultes seuls de 28 et 30 ans, de sexes différents, dans deux logements.
	var hA := _find_hh(func(h): return _seul(h, 0) and not _plein(int(c.hh.home[h])), pris)
	pris.append(int(c.hh.hid[hA]))
	var hB := _find_hh(func(h): return _seul(h, 1) and int(c.hh.home[h]) != int(c.hh.home[hA]), pris)
	if hA < 0 or hB < 0:
		check("T-OBL-02 : deux adultes seuls trouvés", false)
	else:
		pris.append(int(c.hh.hid[hB]))
		var iA: int = c.hh.member(hA, 0)
		var iB: int = c.hh.member(hB, 0)
		_poser_age(iA, 28)
		_poser_age(iB, 30)
		var pidA := int(c._pid[iA])
		var pidB := int(c._pid[iB])
		var hidA := int(c.hh.hid[hA])
		var hidB := int(c.hh.hid[hB])
		var bA := int(c.hh.home[hA])
		var bB := int(c.hh.home[hB])
		var nA0: int = c.home_count(bA)
		var nB0: int = c.home_count(bB)
		var pop0: int = c.total()
		d.force_partner[pidA] = pidB
		var id0 := _id_bus()
		d._form_couple(c, pidA, 1, c.today())
		d.force_partner.clear()
		var h2 := _hh_of(pidA)
		var ev2 := false
		for e in _evts("menage_forme", id0):
			ev2 = ev2 or (str(e.vals.motif) == "couple" and int(e.ids.hid) == hidA and int(e.ids.parent) == hidB and int(e.ids.bld) == bA)
		check("T-OBL-02 : mise en couple : un seul ménage dans le logement du premier (égalité de taille, place libre), l'autre ménage retiré et sa place libérée, population inchangée, « menage_forme » (couple)",
			h2 >= 0 and h2 == _hh_of(pidB) and int(c.hh.hid[h2]) == hidA and not c.hh.index_of_hid.has(hidB) and int(c.hh.home[h2]) == bA
			and c.home_count(bA) == nA0 + 1 and c.home_count(bB) == nB0 - 1 and c.total() == pop0 and ev2 and int(c.hh.formed[h2]) >= 0,
			"(ménage %d : %d membres ; logés %d → %d et %d → %d ; événement %s)" % [hidA, int(c.hh.size[h2]) if h2 >= 0 else -1, nA0, c.home_count(bA), nB0, c.home_count(bB), str(ev2)])
		check("T-OBL-02 : le couple formé est reconnu par les naissances (deux adultes à 2 ans d'écart, femme de 28 ans)",
			h2 >= 0 and d.birth_probability(c, h2, c.today()) > 0.1, "(probabilité %.3f)" % (d.birth_probability(c, h2, c.today()) if h2 >= 0 else -1.0))
	check("comptes exacts et INV-02 après la mise en couple", _exact() == "" and _inv02() == "", _exact() + _inv02())

	# Sans logement : le jeune reste, leave_fail augmente ; après 2 échecs, il peut partir (0,3).
	var h_p2 := _find_hh(func(h): return _adultes(h) == 2 and _enfants(h) >= 1, pris)
	pris.append(int(c.hh.hid[h_p2]))
	var hid_p2 := int(c.hh.hid[h_p2])
	var j2 := -1
	for k in c.hh.size[h_p2]:
		var i: int = c.hh.member(h_p2, k)
		if int(c._age[i]) == 0 and j2 < 0:
			j2 = i
		elif int(c._age[i]) != 0:
			_poser_age(i, 50)
	_poser_age(j2, 24)
	d._passage(c, j2, c.today())   # majeur dès maintenant (le test appelle la démographie directement)
	var pid_j2 := int(c._pid[j2])
	var travaux := _sans_logement()
	var echecs := []
	var parti_au := -1
	var dem1 := float(g._settle_demand)
	var pop1: int = c.total()
	var id1 := _id_bus()
	for k in 40:
		d._leave_home(c, pid_j2, 1, c.today())
		var i := _idx(pid_j2)
		if i < 0:
			parti_au = k
			echecs.append("parti")
			break
		echecs.append(int(c._lfail[i]))
	_remettre(travaux)
	var suite_ok := echecs.size() >= 2 and str(echecs[0]) == "1" and str(echecs[1]) in ["2", "parti"]
	for k in range(2, echecs.size()):
		suite_ok = suite_ok and str(echecs[k]) in [str(k + 1), "parti"]
	check("sans logement : le jeune reste chez ses parents, leave_fail augmente à chaque échec (1, puis 2) ; pas de départ de la ville avant le 2e échec",
		suite_ok, "(leave_fail après chaque essai %s)" % str(echecs))
	check("après 2 échecs : départ de la ville (probabilité 0,3 par échec), demande − 1, « depart » (décohabitation), parents restés",
		parti_au >= 0 and c.total() == pop1 - 1 and is_equal_approx(float(g._settle_demand), maxf(0.0, dem1 - 1.0))
		and parti_au >= 1 and _personnes(_evts("depart", id1), "decohabitation") == 1 and c.hh.index_of_hid.has(hid_p2),
		"(parti au %de essai ; population %d → %d ; demande %.0f → %.0f)" % [parti_au + 1, pop1, c.total(), dem1, float(g._settle_demand)])
	check("comptes exacts et INV-02 après les échecs", _exact() == "" and _inv02() == "", _exact() + _inv02())

	# T-DEM-11 : couple dont les deux logements sont pleins : recherche d'un autre logement.
	# Lot 5+ (I-05-00) : depuis D-95 A (I-04-01), « la place » est celle du logement (capacité de
	# son type), plus celle de l'immeuble ; un adulte seul n'a jamais un logement plein (T1 : 2
	# places). Le cas d'essai devient : deux ménages d'un seul adulte (avec enfants) dont le
	# logement est plein, dans deux immeubles différents.
	var hC := _find_hh(func(h): return _un_adulte(h, 0) and not c.unit_room(h, 1), pris)
	var hD := -1
	if hC >= 0:
		pris.append(int(c.hh.hid[hC]))
		var nC_: int = int(c.hh.size[hC])
		var bC_: int = int(c.hh.home[hC])
		hD = _find_hh(func(h): return _un_adulte(h, 1) and not c.unit_room(h, 1) and int(c.hh.home[h]) != bC_ and int(c.hh.size[h]) + nC_ <= d.MAX_MEM, pris)
	if hC < 0 or hD < 0:
		print("TEST T-DEM-11 : pas deux adultes seuls dans des logements pleins (%d, %d)" % [hC, hD])
		check("T-DEM-11 : deux adultes seuls dans des logements pleins trouvés", false)
	else:
		pris.append(int(c.hh.hid[hD]))
		var iC: int = _seul_adulte(hC)
		var iD: int = _seul_adulte(hD)
		var nCD: int = int(c.hh.size[hC]) + int(c.hh.size[hD])
		_poser_age(iC, 33)
		_poser_age(iD, 35)
		var pidC := int(c._pid[iC])
		var pidD := int(c._pid[iD])
		var hidC := int(c.hh.hid[hC])
		var hidD := int(c.hh.hid[hD])
		var bC := int(c.hh.home[hC])
		var bD := int(c.hh.home[hD])
		# D-25 A d'abord : sans aucun logement libre, rien ne change.
		travaux = _sans_logement()
		d.force_partner[pidC] = pidD
		d._form_couple(c, pidC, 1, c.today())
		_remettre(travaux)
		check("D-25 A : deux logements pleins et aucun logement trouvé : pas de couple cette année, rien ne change",
			c.hh.index_of_hid.has(hidC) and c.hh.index_of_hid.has(hidD) and _hh_of(pidC) != _hh_of(pidD) and int(c._home[_idx(pidC)]) == bC and int(c._home[_idx(pidD)]) == bD)
		var nC0: int = c.home_count(bC)
		var nD0: int = c.home_count(bD)
		var popCD: int = c.total()
		d._form_couple(c, pidC, 1, c.today())
		d.force_partner.clear()
		var h3 := _hh_of(pidC)
		var b3 := int(c._home[_idx(pidC)]) if _idx(pidC) >= 0 else -1
		# Lot 5+ (I-05-00) : le nouveau logement peut être dans l'un des deux immeubles (un autre
		# logement, d'un type plus grand) : on vérifie le logement du ménage formé (D-95 A).
		check("T-DEM-11 : la mise en couple qui déborde déclenche une recherche : le couple s'installe dans un autre logement qui a la place ; les deux places sont libérées",
			h3 >= 0 and h3 == _hh_of(pidD) and int(c.hh.size[h3]) == nCD and c.unit_room(h3, 0) and c.total() == popCD
			and c.home_count(b3) <= c._capacity(g._bld[b3]),
			"(logement %d et %d → %d ; logés %d → %d, %d → %d ; capacité %d pour %d)" % [bC, bD, b3, nC0, c.home_count(bC), nD0, c.home_count(bD),
				c._capacity(g._bld[b3]) if b3 >= 0 else -1, c.home_count(b3) if b3 >= 0 else -1])
	# T-DEM-11 : une naissance est refusée dans un logement plein.
	var hN := _find_hh(func(h): return not c.unit_room(h, 1) and d.birth_probability(c, h, c.today()) > 0.0, pris)   # lot 5+ : logement plein (D-95 A)
	if hN >= 0:
		var hidN := int(c.hh.hid[hN])
		var tb0: int = d.total_births
		var tailleN: int = c.hh.size[hN]
		d._maybe_birth(c, hN, c.today(), 1.0)
		var hN2 := int(c.hh.index_of_hid.get(hidN, -1))
		check("T-DEM-11 : une naissance est refusée dans un logement plein", d.total_births == tb0 and hN2 >= 0 and int(c.hh.size[hN2]) == tailleN,
			"(naissances %d → %d)" % [tb0, d.total_births])
	check("comptes exacts et INV-02 après T-DEM-11", _exact() == "" and _inv02() == "", _exact() + _inv02())

	# Séparation : couple avec enfants ; l'un part, les enfants restent ; ménage monoparental.
	var hS := _find_hh(func(h): return _adultes(h) == 2 and _enfants(h) >= 1 and _couple(h), pris)
	pris.append(int(c.hh.hid[hS]))
	var hidS := int(c.hh.hid[hS])
	var ad_s := []
	var enf_s := []
	for k in c.hh.size[hS]:
		var i: int = c.hh.member(hS, k)
		if int(c._age[i]) != 0:
			ad_s.append(int(c._pid[i]))
		else:
			enf_s.append(int(c._pid[i]))
	var id_s := _id_bus()
	var pop_s: int = c.total()
	d._separate(c, ad_s[0], ad_s[1], 1, c.today())
	var ev_s := _evts("menage_separe", id_s)
	var hS2 := int(c.hh.index_of_hid.get(hidS, -1))
	var reste := 0
	var parti := -1
	for p in ad_s:
		if _idx(p) >= 0 and _hh_of(p) == hS2:
			reste += 1
		elif _idx(p) >= 0:
			parti = _hh_of(p)
	var enfants_restes := true
	for p in enf_s:
		enfants_restes = enfants_restes and _hh_of(p) == hS2
	check("séparation : un adulte part avec un ménage d'une personne (ou quitte la ville sans logement), les enfants restent, le ménage devient monoparental, « menage_separe »",
		hS2 >= 0 and reste == 1 and enfants_restes and int(c.hh.prof[hS2]) == 5
		and ((parti >= 0 and int(c.hh.size[parti]) == 1 and ev_s.size() == 1 and int(ev_s[0].ids.hid) == hidS and int(ev_s[0].ids.new) == int(c.hh.hid[parti]))
			or (parti < 0 and c.total() == pop_s - 1 and _personnes(_evts("depart", id_s), "separation") == 1)),
		"(adultes restés %d ; parti dans le ménage %d ; profil %d ; événements « menage_separe » %d)" % [reste, parti, int(c.hh.prof[hS2]) if hS2 >= 0 else -1, ev_s.size()])

	# Recomposition : adulte seul avec enfants et un partenaire adulte seul ; 6 membres au plus.
	var hR := _find_hh(func(h): return _adultes(h) == 1 and _seul_adulte(h) >= 0 and _enfants(h) >= 1 and int(c.hh.size[h]) <= 4 and not _plein(int(c.hh.home[h])), pris)
	if hR >= 0:
		pris.append(int(c.hh.hid[hR]))
		var iR := _seul_adulte(hR)
		var sxR := int(c._sex[iR])
		var hR2 := _find_hh(func(h): return _seul(h, 1 - sxR), pris)
		pris.append(int(c.hh.hid[hR2]))
		var iR2: int = c.hh.member(hR2, 0)
		_poser_age(iR, 38)
		_poser_age(iR2, 40)
		var pidR := int(c._pid[iR])
		var pidR2 := int(c._pid[iR2])
		var tailleR: int = c.hh.size[hR]
		var id_r := _id_bus()
		d.force_partner[pidR] = pidR2
		d._form_couple(c, pidR, 1, c.today())
		d.force_partner.clear()
		var hR3 := _hh_of(pidR)
		var evR := false
		for e in _evts("menage_forme", id_r):
			evR = evR or str(e.vals.motif) == "recomposition"
		check("recomposition : l'adulte seul avec enfants et son partenaire forment un ménage (enfants compris), profil recalculé (plus monoparental), « menage_forme » (recomposition)",
			hR3 >= 0 and hR3 == _hh_of(pidR2) and int(c.hh.size[hR3]) == tailleR + 1 and int(c.hh.prof[hR3]) != 5 and evR,
			"(%d → %d membres, profil %d)" % [tailleR, int(c.hh.size[hR3]) if hR3 >= 0 else -1, int(c.hh.prof[hR3]) if hR3 >= 0 else -1])
	# 6 membres au plus : deux ménages d'un seul adulte dont la taille cumulée dépasse 6 ne s'unissent pas.
	# Les ménages de 4 personnes et plus à un seul adulte sont rares : un ménage de 3 grandit par
	# naissances forcées (logement non plein).
	var hX := _find_hh(func(h): return _adultes(h) == 1 and int(c.hh.size[h]) == 3 and _has_room2(h, 2), pris)
	if hX >= 0:
		var hidX := int(c.hh.hid[hX])
		for k in 2:
			d._maybe_birth(c, int(c.hh.index_of_hid[hidX]), c.today(), 1.0)
	var par_taille := {}
	for h in c.hh.n:
		if int(c.hh.weight[h]) == 1 and c.hh_has_agents(h) and _adultes(h) == 1 and not pris.has(int(c.hh.hid[h])):
			var tl: int = c.hh.size[h]
			if not par_taille.has(tl):
				par_taille[tl] = h
	var h5 := -1
	var h2b := -1
	for t1 in par_taille.keys():
		for t2 in par_taille.keys():
			if h5 < 0 and int(t1) + int(t2) > 6 and par_taille[t1] != par_taille[t2]:
				h5 = par_taille[t1]
				h2b = par_taille[t2]
	if h5 >= 0:
		var hid5 := int(c.hh.hid[h5])
		var hid2b := int(c.hh.hid[h2b])
		var t5: int = c.hh.size[h5]
		var t2b: int = c.hh.size[h2b]
		d._join(c, _seul_adulte_ou(h5), _seul_adulte_ou(h2b), c.today())
		check("6 membres au plus : un ménage de %d et un ménage de %d ne s'unissent pas" % [t5, t2b],
			c.hh.index_of_hid.has(hid5) and c.hh.index_of_hid.has(hid2b) and int(c.hh.size[int(c.hh.index_of_hid[hid5])]) == t5)
	else:
		print("TEST 6 membres : pas de paire trouvée (tailles %s), essai non fait" % str(par_taille.keys()))

	# Partenaire venu de l'extérieur.
	var hE := _find_hh(func(h): return _seul(h) and not _plein(int(c.hh.home[h])), pris)
	pris.append(int(c.hh.hid[hE]))
	var iE: int = c.hh.member(hE, 0)
	_poser_age(iE, 31)
	var hidE := int(c.hh.hid[hE])
	var popE: int = c.total()
	var demE := float(g._settle_demand)
	var countE: int = c.count
	var sxE := 1 - int(c._sex[iE])
	d._join_outside(c, iE, sxE, 31, c.today())
	var hE2 := int(c.hh.index_of_hid.get(hidE, -1))
	var nouveau := -1
	if hE2 >= 0:
		for k in c.hh.size[hE2]:
			var i: int = c.hh.member(hE2, k)
			if i != _idx(int(c._pid[iE])):
				nouveau = i
	var aN: int = c.age_years(nouveau, c.today()) if nouveau >= 0 else -1
	check("partenaire venu de l'extérieur : une personne nouvelle (adulte de 26 à 36 ans, du sexe voulu, sans emploi, agent), population + 1, demande + 1",
		hE2 >= 0 and int(c.hh.size[hE2]) == 2 and nouveau >= 0 and int(c._age[nouveau]) == 1 and int(c._sex[nouveau]) == sxE and aN >= 26 and aN <= 36
		and int(c._status[nouveau]) == Cit.ST_CHOMEUR and c.count == countE + 1 and c.total() == popE + 1
		and float(g._settle_demand) == maxf(demE, minf(demE + 1.0, float(g._housing))),
		"(âge %d, sexe %d, statut %d ; population %d → %d ; demande %.0f → %.0f)" % [aN, int(c._sex[nouveau]) if nouveau >= 0 else -1, int(c._status[nouveau]) if nouveau >= 0 else -1, popE, c.total(), demE, float(g._settle_demand)])
	check("comptes exacts et INV-02 après séparation, recomposition et partenaire venu d'ailleurs", _exact() == "" and _inv02() == "", _exact() + _inv02())

	# 60 jours sans forçage : invariants chaque jour, taux de séparation, couples de même sexe.
	var t0 := [d.total_couples, d.total_leaves, d.total_separations, d.total_young_gone, d.total_sep_gone, d.total_outside, d.total_births, d.total_deaths]
	var f60 := formes.size()
	var jours_faux := 0
	var detail_faux := ""
	var attendu_sep := 0.0
	var cout := 0
	var pop60: int = c.total()
	for k in 60:
		attendu_sep += float(_couples_total()) * Demo.SEPARATION_P / float(Cit.DEMO_YEAR_DAYS)
		await _jour()
		cout += d.cost_us
		var e := _exact() + _inv02()
		if e != "" or g._pop != c.total():
			jours_faux += 1
			if detail_faux == "":
				detail_faux = "jour %d : %s" % [c.today(), e]
	check("60 jours : INV-01, INV-02, aucun logement au-delà de sa capacité, comptes exacts, chaque jour", jours_faux == 0, "(%d jours faux %s)" % [jours_faux, detail_faux])
	var sep_obs: int = d.total_separations - int(t0[2])
	check("séparations sur 60 jours ≈ 0,02 par couple et par année de vie (± 4 écarts-types)",
		absf(float(sep_obs) - attendu_sep) <= 4.0 * sqrt(maxf(1.0, attendu_sep)), "(%d observées, %.1f attendues)" % [sep_obs, attendu_sep])
	var memes := 0
	var cpl := 0
	for e in formes.slice(f60):
		if str(e[0]) == "couple" and (e[3] as Array).size() == 2:
			cpl += 1
			memes += int(int(e[3][0]) == int(e[3][1]))
	check("couples formés : part de même sexe ≈ 3 % (au plus 8 %)", cpl > 30 and float(memes) / float(cpl) <= 0.08, "(%d sur %d couples)" % [memes, cpl])
	var motifs := {}
	for e in formes.slice(f60):
		motifs[str(e[0])] = int(motifs.get(str(e[0]), 0)) + 1
	g._ev.week["menage_forme"] = maxi(1, int(g._ev.week.get("menage_forme", 0)))
	g._ev.week["menage_separe"] = maxi(1, int(g._ev.week.get("menage_separe", 0)))
	g._ev.weekly_summary()
	var jr: Array = g._missions.journal
	var resume: String = str(jr[0][2]) if not jr.is_empty() else ""
	check("événements « menage_forme » (décohabitation, couple) et « menage_separe » publiés ; cités par le résumé de la semaine",
		int(motifs.get("decohabitation", 0)) > 0 and int(motifs.get("couple", 0)) > 0 and separes > 0 and resume.contains("ménage") and resume.contains("séparation"),
		"(%s ; séparations %d ; « %s »)" % [str(motifs), separes, resume])
	print("MESURE 60 jours : population %d → %d ; mises en couple %d (dont %d partenaires venus d'ailleurs), départs du foyer %d, séparations %d, jeunes partis %d, séparés partis %d, naissances %d, décès %d" %
		[pop60, c.total(), d.total_couples - int(t0[0]), d.total_outside - int(t0[5]), d.total_leaves - int(t0[1]), sep_obs, d.total_young_gone - int(t0[3]),
			d.total_sep_gone - int(t0[4]), d.total_births - int(t0[6]), d.total_deaths - int(t0[7])])
	_releve("jour %d" % c.today())
	var ly: Dictionary = d.last_year()
	if not ly.is_empty():
		print("MESURE dernière année de vie : natalité %.1f ‰, mortalité %.1f ‰" % [float(ly.natalite), float(ly.mortalite)])
	var cout_10k := float(cout) / 60.0 / 1000.0 * 10000.0 / maxf(1.0, float(c.total()))
	print("MESURE T-DEM-13 : %.2f ms par jour pour %d personnes (moyenne de 60 jours), soit %.2f ms à 10 000 (machine de travail)" % [float(cout) / 60000.0, c.total(), cout_10k])

	# Sauvegarde : compteurs et leave_fail relus ; deux chargements, même suite.
	if posmod(c.today(), Cit.DEMO_YEAR_DAYS) == 0:
		await _jour()
	_effacer(4)
	var lf_somme := 0
	for i in c.n_pers:
		lf_somme += int(c._lfail[i]) * (i + 1)
	var sv: bool = g._save(4)
	var avant: Dictionary = d.save_data()
	# D-53 A (I-02-05, accord du 15 déc.) : arbre en pause du premier chargement à la fin des deux
	# suites, comme T-INT-09 : les effets de la ville (temps réel) ne tournent pas entre les jours,
	# et les deux chargements ne dépendent que du fichier.
	paused = true
	var l1: bool = await g._load(4)
	c = g._citizens
	d = g._demography
	await frames(2)
	_abonner()
	var lf_apres := 0
	for i in c.n_pers:
		lf_apres += int(c._lfail[i]) * (i + 1)
	check("sauvegarde : compteurs des ménages formés et séparés, et leave_fail, relus à l'identique",
		sv and l1 and str(avant) == str(d.save_data()) and lf_somme == lf_apres, "(%s)" % str(avant.get("menages", [])))
	var suite1 := []
	for k in 3:
		await _jour()
		suite1.append([d.total_couples, d.total_leaves, d.total_separations, d.total_births, d.total_deaths, c.total(), c.hh.n])
	var l2: bool = await g._load(4)
	c = g._citizens
	d = g._demography
	await frames(2)
	var suite2 := []
	for k in 3:
		await _jour()
		suite2.append([d.total_couples, d.total_leaves, d.total_separations, d.total_births, d.total_deaths, c.total(), c.hh.n])
	paused = false
	check("deux chargements du même fichier : mêmes couples, départs du foyer, séparations, naissances, décès, population et ménages les 3 jours suivants",
		l2 and str(suite1) == str(suite2), "(%s / %s)" % [str(suite1), str(suite2)])
	_effacer(4)

	# ---------------------------------------------------------------------------------------
	# 3. Ménages pondérés (indiv_max = 500).
	await _ville(500, "Ménages pondérés", 3000, 4000.0, 10.0)
	_abonner()
	c.fuse()
	var fabriques := _fabriquer_ponderes(15)
	print("TEST info : %d ménages pondérés fabriqués par le test (option A)" % fabriques)
	await frames(20)
	var lourds := []
	for h in c.hh.n:
		if int(c.hh.weight[h]) > 1:
			lourds.append(int(c.hh.hid[h]))
	print("TEST pondérée : %d ménages dont %d pondérés après fusion, %d agents, population %d" % [c.hh.n, lourds.size(), c.count, c.total()])
	# D-26 A : sur chaque ménage pondéré, une transition à plusieurs copies (3 au plus).
	var faits := []
	var faux_d26 := ""
	var detachees := 0
	for hid in lourds:
		var h := int(c.hh.index_of_hid.get(hid, -1))
		if h < 0 or int(c.hh.weight[h]) < 2:
			continue
		var w := int(c.hh.weight[h])
		var k := mini(w, 3)
		var ad := []
		var enf := []
		for m in c.hh.size[h]:
			var i: int = c.hh.member(h, m)
			if int(c._age[i]) == 1:
				ad.append(int(c._pid[i]))
			elif int(c._age[i]) == 0:
				enf.append(int(c._pid[i]))
		if ad.size() + enf.size() != int(c.hh.size[h]):
			continue   # un retraité dans le ménage : on garde les cas simples
		var n_hh0: int = c.hh.n
		var pop0: int = c.total()
		var gone0: int = d.total_young_gone + d.total_sep_gone
		var out0: int = d.total_outside
		var op := ""
		if ad.size() == 2:
			_poser_age(_idx(int(ad[0])), 37)
			_poser_age(_idx(int(ad[1])), 35)
			d._separate(c, int(ad[0]), int(ad[1]), k, c.today())
			op = "séparation"
		elif ad.size() == 1 and enf.size() >= 1:
			_poser_age(_idx(int(ad[0])), 45)
			var ik := _idx(int(enf[0]))
			_poser_age(ik, 20)
			d._passage(c, ik, c.today())
			d._leave_home(c, int(enf[0]), k, c.today())
			op = "départ du foyer"
		elif ad.size() == 1:
			_poser_age(_idx(int(ad[0])), 30)
			d._form_couple(c, int(ad[0]), k, c.today())
			op = "mise en couple"
		else:
			continue
		var h2 := int(c.hh.index_of_hid.get(hid, -1))
		var w2 := int(c.hh.weight[h2]) if h2 >= 0 else 0
		var e := _exact() + _inv02()
		var pop_ok: bool = c.total() == pop0 + (d.total_outside - out0) - (d.total_young_gone + d.total_sep_gone - gone0)
		detachees += w - w2
		faits.append("%s (poids %d → %d, ménages %d → %d)" % [op, w, w2, n_hh0, c.hh.n])
		if e != "" or not pop_ok or w - w2 > k:
			faux_d26 += "%s : %s population %d → %d ; " % [op, e, pop0, c.total()]
	check("D-26 A : transitions sur des ménages pondérés, copies détachées une à une (3 au plus ici), comptes exacts, INV-02 et population après chacune",
		faits.size() >= 2 and detachees >= 2 and faux_d26 == "", "(%d copies détachées : %s %s)" % [detachees, str(faits), faux_d26])
	# Couple entre un ménage avec agents et un ménage sans agents : le ménage formé est sans agents.
	var hAg := -1
	var hNo := -1
	for h in c.hh.n:
		if c.hh.size[h] == 1 and _adultes(h) == 1 and int(c.hh.weight[h]) == 1:
			if c.hh_has_agents(h) and hAg < 0:
				hAg = h
			elif not c.hh_has_agents(h) and hNo < 0:
				hNo = h
	if hAg >= 0 and hNo >= 0:
		var pAg := int(c._pid[c.hh.member(hAg, 0)])
		var pNo := int(c._pid[c.hh.member(hNo, 0)])
		var popM: int = c.total()
		d._join(c, _idx(pAg), _idx(pNo), c.today())
		var hM := _hh_of(pAg)
		check("§E.2 : un ménage avec agents uni à un ménage sans agents devient un ménage sans agents ; population et comptes exacts",
			hM >= 0 and hM == _hh_of(pNo) and not c.hh_has_agents(hM) and c.total() == popM and _exact() == "" and _inv02() == "", _exact() + _inv02())
	else:
		print("TEST pondérée : pas de paire avec et sans agents (%d, %d)" % [hAg, hNo])
	var tp := [d.total_couples, d.total_leaves, d.total_separations]
	jours_faux = 0
	detail_faux = ""
	for k in 30:
		await _jour()
		var e := _exact() + _inv02()
		if e != "" or g._pop != c.total():
			jours_faux += 1
			if detail_faux == "":
				detail_faux = "jour %d : %s" % [c.today(), e]
	check("ménages pondérés, 30 jours : INV-01, INV-02, capacité et comptes exacts chaque jour ; des transitions ont eu lieu", jours_faux == 0
		and d.total_couples > int(tp[0]) and d.total_leaves > int(tp[1]),
		"(%d jours faux %s ; couples %d, départs du foyer %d, séparations %d)" % [jours_faux, detail_faux, d.total_couples - int(tp[0]), d.total_leaves - int(tp[1]), d.total_separations - int(tp[2])])
	_effacer(4)
	print("TEST I-02-04 : %d réussis, %d échecs" % [ok, ko])
	quit()


## Couple selon D-23 A : les deux adultes les plus âgés à COUPLE_GAP ans au plus.
func _couple(h: int) -> bool:
	var ages := []
	for k in c.hh.size[h]:
		var i: int = c.hh.member(h, k)
		if int(c._age[i]) != 0:
			ages.append(c.age_years(i, c.today()))
	if ages.size() < 2:
		return false
	ages.sort()
	ages.reverse()
	return int(ages[0]) - int(ages[1]) <= Cit.COUPLE_GAP


## Couples (poids compris) de la ville ; chaque ménage est traité un jour sur DEMO_YEAR_DAYS.
func _couples_total() -> int:
	var n := 0
	for h in c.hh.n:
		if _couple(h):
			n += int(c.hh.weight[h])
	return n


func _releve(quand: String) -> void:
	var day: int = c.today()
	var jeunes := 0
	var seuls := 0
	var trois := 0
	for h in c.hh.n:
		var w := int(c.hh.weight[h])
		var amax := -1
		var nad := 0
		for k in c.hh.size[h]:
			var i: int = c.hh.member(h, k)
			if int(c._age[i]) != 0:
				nad += 1
				amax = maxi(amax, c.age_years(i, day))
		for k in c.hh.size[h]:
			var i: int = c.hh.member(h, k)
			var a: int = c.age_years(i, day)
			if int(c._age[i]) != 0 and a >= 18 and a <= 30 and a <= amax - 18:
				jeunes += w
		if nad == 1:
			seuls += w
		if nad >= 3:
			trois += w
	print("MESURE %s : %d ménages, jeunes de 18 à 30 ans chez leurs parents %d, ménages d'un seul adulte %d, ménages de 3 adultes ou plus %d" % [quand, c.hh.n, jeunes, seuls, trois])


func _process(dt: float) -> bool:
	t += dt
	if not started and g != null and g._booted:
		started = true
		_run()
	return t > 2000.0
