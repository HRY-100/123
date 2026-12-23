extends SceneTree
## Intervention I-02-05 : arrivées et départs par ménage (05_01 §C.7, §F.1, §K ; P6-D1 A ;
## décisions D-45 A à D-51 A du 15 déc. 2026).
##
## D-45 A : ménages arrivés par jour = logements (places ÷ 2,24) × 0,04 × attractivité,
## 120 au plus, sans dépasser les logements libres ; chacun n'entre que s'il trouve un logement.
## D-46 A : 4 étapes d'horloge « arrivées 1/4 » à « 4/4 », priorité 45.
## D-47 A : départ pour chômage de longue durée (tous les actifs au chômage depuis plus d'une
## année de vie) : 0,25 par année de vie, au plus 2 % des ménages par année de vie (plafond
## réparti par jour) ; motif « chomage », cause −1 jusqu'aux licenciements (L3).
## D-49 A : la demande d'installation suit la population, sans flux agrégé.
## D-50 A : plus de retrait au hasard ; « arrivee » et « depart » par ménage, avec un motif.
##
## Arbre en pause pendant les essais (comme test_i0204c) : pas d'image, donc pas d'embauche.
## 1. Ville de référence (≈ 4 000 habitants), sauvée dans l'emplacement 7.
## 2. Étapes de l'horloge.
## 3. Arrivées : formule, plafond, logements libres, étapes rejouées ou dans le désordre,
##    événements, demande d'installation.
## 4. Plus de retrait au hasard.
## 5. T-OBL-03 adapté (T-DEM-05) : 20 ménages au chômage de longue durée, 10 ménages avec un
##    actif en emploi, run_days(9) ; motifs, invariants, sauvegarde des compteurs.
## 6. Plafond de 2 % : tous les ménages au chômage de longue durée, 3 jours.
## 7. Départs pour taux d'effort et pour évacuation : motif et cause.
## 8. Coût des étapes « arrivées ».
## Emplacement 7, nettoyé à la fin.
##     godot --headless --path . -s res://outils/tests/test_i0205.gd

const Cit = preload("res://bench/citizens.gd")
const SLOT := 7
const TIERS := Cit.DEMO_YEAR_DAYS
const NOMS := ["arrivées 1/4", "arrivées 2/4", "arrivées 3/4", "arrivées 4/4"]
const MOTIFS := ["placement", "decohabitation", "separation", "chomage", "effort", "expulsion"]
const SEUIL_US := 6000

var g
var c
var d
var t := 0.0
var started := false
var ok := 0
var ko := 0
# L3 (accord du propriétaire, 16 déc. : « ● ») : T-OBL-03 suppose des chômeurs qui ne trouvent
# pas de poste. Depuis I-03-02, le recrutement (étape 20) les réembaucherait le jour même, avant la
# démographie (étape 40) ; les postes étant recalculés chaque jour, le test ne peut pas les fermer.
# Il écarte donc ces personnes du recrutement : avant l'étape 20, leur date de chômage passe au jour
# même (le recrutement ne prend que les chômeurs d'avant ce jour, D-66 A) ; avant l'étape 40, elle
# reprend sa valeur. Ni le recrutement ni la démographie ne sont modifiés.
var gel := {}        # pid → date d'entrée au chômage
var gel_actif := false
var gel_abonne := false
var recus := []   # « depart » reçus par abonnement (le bus ne garde que les 256 derniers enregistrements)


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


func _effacer(slot: int) -> void:
	var dir := DirAccess.open("user://")
	for f in dir.get_files():
		if f.begins_with("ville_%d." % slot):
			dir.remove(f)


func _ville(carte: int, nom: String, habitants: int, demande: float, secondes: float, jours: int) -> void:
	paused = false
	await g._new_game(carte, nom, 900000.0)
	g._citizens.indiv_max = 10000
	g._diag._auto_city()
	for i in habitants:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = demande
	g._compute_effects()
	g._compute_stats()
	g._set_speed(4.0)
	await create_timer(secondes).timeout
	g._set_speed(0.0)
	await frames(2)
	for k in jours:
		g._clock.run_days(1)
		await frames(2)


func _gel_avant() -> void:
	if not gel_actif:
		return
	for pid in gel:
		var i := int(c._pid_idx.get(pid, -1))
		if i >= 0 and int(c._job[i]) == 0:
			c._unemp[i] = c.today()


func _gel_apres() -> void:
	if not gel_actif:
		return
	for pid in gel:
		var i := int(c._pid_idx.get(pid, -1))
		if i >= 0 and int(c._job[i]) == 0:
			c._unemp[i] = int(gel[pid])


func charger() -> bool:
	paused = true
	var r: bool = await g._load(SLOT)
	g._set_speed(0.0)
	c = g._citizens
	d = g._demography
	return r


func _id_bus() -> int:
	return int(g._ev.next_eid) - 1


## Enregistrements du bus de type kind après id0.
func _evts(kind: String, id0: int) -> Array:
	var out := []
	for r in g._ev.recents:
		if int(r.id) > id0 and str(r.kind) == kind:
			out.append(r)
	return out


func _poids_total() -> int:
	var n := 0
	for h in c.hh.n:
		n += int(c.hh.weight[h])
	return n


## Comptes pondérés exacts (comme test_i0204). Renvoie "" si vrai.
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
	for h in H.n:
		for k in H.size[h]:
			var i: int = H.member(h, k)
			if i < 0 or i >= c.n_pers or c._hh[i] != h or c._home[i] != H.home[h]:
				liens += 1
		if int(H.index_of_hid.get(int(H.hid[h]), -1)) != h:
			liens += 1
	for i in c.n_pers:
		if int(c._pid_idx.get(int(c._pid[i]), -1)) != i:
			liens += 1
	if liens > 0:
		faux.append("liens %d faux" % liens)
	if c.total() != c.households_total():
		faux.append("population %d ≠ Σ taille × poids %d" % [c.total(), c.households_total()])
	return "" if faux.is_empty() else str(faux)


## INV-02 (comme test_i0204) : un seul ménage par personne, logement existant, capacité.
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
		# Lot 5+ (I-05-00) : seuls les ménages logés (état ≤ Procédure) doivent avoir un immeuble
		# d'habitation ; hébergés (foyer ou tiers) et ménages à la rue suivent le parcours de
		# précarité (I-04-02, D-99 A) et ne sont pas « sans logement » au sens de cet invariant.
		if not H.housed(h):
			continue
		var b = g._bld.get(int(H.home[h]))
		if b == null or int(b.kind) != g.Z_RES:
			sans += 1
	for i in c.n_pers:
		if vu[i] != 1:
			doubles += 1
	var plein := 0
	for id in c._home_n.keys():
		var n := int(c._home_n[id])
		var b = g._bld.get(id)
		if n > 0 and b != null and n > c._capacity(b):
			plein += 1
	if doubles > 0 or sans > 0 or plein > 0:
		return "%d personnes hors d'un ménage unique, %d ménages sans logement, %d logements au-delà de leur capacité" % [doubles, sans, plein]
	return ""


## Tous les actifs du ménage h au chômage depuis « jours » jours (emploi rendu).
func _chomage(h: int, jours: int) -> void:
	for k in c.hh.size[h]:
		var i: int = c.hh.member(h, k)
		var st := int(c._status[i])
		if st == Cit.ST_OCCUPE or st == Cit.ST_CHOMEUR:
			c._set_job(i, 0)
			c._unemp[i] = c.today() - jours


## Arrivées d'un jour appelées à la main (étapes 1/4 à 4/4), après remise à zéro du jour.
func arrivees_main() -> void:
	c._arr_day = -1
	for q in 4:
		c.on_arrivals(q)


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	_effacer(SLOT)

	# 1. Ville de référence.
	await _ville(0, "Arrivees", 3000, 4000.0, 10.0, 4)
	var sv: bool = g._save(SLOT)
	check("ville de référence sauvée", sv and g._bld.size() > 100, "(%d bâtiments, %d habitants, %d places, jour %d)" % [g._bld.size(), int(g._pop), int(g._housing), g._day_index()])

	# 2. Étapes de l'horloge.
	var noms := []
	var prio_ok := true
	var i_dem4 := -1
	var i_flotte := -1
	var i_arr := []
	var steps: Array = g._clock._steps
	for k in steps.size():
		var nom := str(steps[k][2])
		if nom.begins_with("arrivées"):
			noms.append(nom)
			i_arr.append(k)
			prio_ok = prio_ok and int(steps[k][0]) == 45 and not bool(steps[k][4])
		elif nom == "démographie 4/4":
			i_dem4 = k
		elif nom == "flotte":
			i_flotte = k
	check("D-46 : 4 étapes quotidiennes « arrivées » de priorité 45, dans l'ordre, entre la démographie et « flotte »",
		noms == NOMS and prio_ok and i_arr.size() == 4 and i_dem4 >= 0 and i_dem4 < i_arr[0] and i_arr[3] < i_flotte
		and i_arr[3] - i_arr[0] == 3, "(%s ; démographie 4/4 %d, arrivées %s, flotte %d)" % [str(noms), i_dem4, str(i_arr), i_flotte])

	# 3. Arrivées.
	var la := await charger()
	var dem_a := float(g._settle_demand)
	var jour_a: int = g._day_index()
	paused = false
	g._set_speed(4.0)
	await frames(20)
	g._set_speed(0.0)
	paused = true
	check("plus de flux agrégé : jeu à × 4 pendant 20 images, la demande d'installation ne bouge pas seule",
		la and g._day_index() == jour_a and is_equal_approx(float(g._settle_demand), dem_a), "(demande %.0f → %.0f)" % [dem_a, float(g._settle_demand)])
	# Formule et plafond : attractivité 1, ville à moitié vide → 120.
	c.attract_force = 1.0
	var places := float(g._housing)
	var pop0: int = c.total()
	var attendu := mini(clampi(int(round(places / Cit.HH_MEAN_SIZE * Cit.ARRIVAL_RATE * 1.0)), 0, Cit.ARRIVALS_MAX),
		int(ceil(maxf(0.0, places - float(pop0)) / Cit.HH_MEAN_SIZE)))
	var dem0 := float(g._settle_demand)
	var id0 := _id_bus()
	c._count_moves = true
	arrivees_main()
	var arr := _evts("arrivee", id0)
	var pers := 0
	var hids_ok := true
	var motifs_ok := true
	for r in arr:
		pers += int(r.vals.get("personnes", 0))
		var h := int(c.hh.index_of_hid.get(int(r.ids.get("hid", -1)), -1))
		hids_ok = hids_ok and h >= 0 and int(c.hh.home[h]) == int(r.ids.get("bld", -2)) and int(c.hh.size[h]) == int(r.vals.get("personnes", -1))
		motifs_ok = motifs_ok and str(r.vals.get("motif", "")) == "attractivite" and str(r.src) == "citizens" and int(r.vals.get("n", 0)) == 1
	check("D-45 : arrivées voulues = logements ÷ 2,24 × 0,04 × attractivité, au plus 120 (ici 120)",
		c._arr_n == attendu and attendu == Cit.ARRIVALS_MAX, "(voulues %d, attendu %d ; %.0f places, %d habitants)" % [c._arr_n, attendu, places, pop0])
	check("D-45 : chaque ménage arrivé est logé ; un « arrivee » par ménage (hid, bld, personnes, motif « attractivite »)",
		arr.size() == c.arrivals_today and c.arrivals_today > 0 and c.arrivals_today <= c._arr_n and hids_ok and motifs_ok
		and c.total() == pop0 + pers, "(%d arrivés sur %d voulus, %d événements, %d personnes ; population %d → %d)" % [c.arrivals_today, c._arr_n, arr.size(), pers, pop0, c.total()])
	check("D-49 : la demande d'installation suit les arrivées (+ personnes arrivées)",
		is_equal_approx(float(g._settle_demand), minf(dem0 + float(pers), float(g._housing))), "(demande %.0f → %.0f)" % [dem0, float(g._settle_demand)])
	check("comptes exacts et INV-02 après les arrivées", _exact() == "" and _inv02() == "", _exact() + _inv02())
	# Étapes rejouées ou dans le désordre.
	var n_avant: int = c.arrivals_today
	var pop1: int = c.total()
	c.on_arrivals(0)
	c.on_arrivals(1)
	c.on_arrivals(3)
	check("D-46 : étapes rejouées le même jour : rien n'est refait", c.total() == pop1 and c.arrivals_today == n_avant)
	c._arr_day = -1
	c.on_arrivals(2)
	c.on_arrivals(1)
	var avant_desordre: int = c.total()
	c.on_arrivals(0)
	c.on_arrivals(2)
	c.on_arrivals(0)
	var apres_desordre: int = c.total()
	check("D-46 : étape en avance refusée (aucune arrivée avant 1/4), étape répétée refusée",
		avant_desordre == pop1 and c._arr_next == 1 and apres_desordre >= avant_desordre, "(étape suivante %d)" % c._arr_next)
	# Logements libres.
	# Logements libres : la formule seule (l'étape 1/4 refait les statistiques, donc les places).
	var places_vraies: int = g._housing
	g._housing = c.total() + 10
	var v10: int = c.arrivals_wanted()
	g._housing = c.total()
	var v0: int = c.arrivals_wanted()
	g._housing = places_vraies
	check("D-45 : pas plus de ménages que de logements libres (10 places libres → 5 ménages au plus)",
		v10 == int(ceil(10.0 / Cit.HH_MEAN_SIZE)), "(voulues %d)" % v10)
	check("D-45 : aucune place libre → aucune arrivée voulue", v0 == 0, "(voulues %d)" % v0)
	# Attractivité basse, par l'étape elle-même.
	var pop2: int = c.total()
	c.attract_force = 0.08
	arrivees_main()
	var pl2 := float(g._housing)
	check("D-45 : attractivité au plancher (0,08) → environ 2 % du plafond de logements",
		c._arr_n == mini(int(round(pl2 / Cit.HH_MEAN_SIZE * Cit.ARRIVAL_RATE * 0.08)), int(ceil(maxf(0.0, pl2 - float(pop2)) / Cit.HH_MEAN_SIZE))),
		"(voulues %d)" % c._arr_n)

	# 4. Plus de retrait au hasard.
	await charger()
	var pop3: int = c.total()
	var id3 := _id_bus()
	g._settle_demand = float(pop3 - 1000)
	paused = false
	await frames(30)
	paused = true
	var dep3 := _evts("depart", id3)
	check("D-50 : demande baissée de 1 000 sous la population : aucun départ, population inchangée (30 images)",
		c.total() == pop3 and dep3.is_empty(), "(population %d → %d ; %d départs)" % [pop3, c.total(), dep3.size()])

	# 5. T-OBL-03 adapté : 20 ménages au chômage de longue durée, 10 avec un actif en emploi.
	await charger()
	var longs := []
	var temoins := []
	for h in c.hh.n:
		if longs.size() >= 20:
			break
		if int(c.hh.weight[h]) != 1 or not c.hh_has_agents(h):
			continue
		var act := 0
		for k in c.hh.size[h]:
			var st := int(c._status[c.hh.member(h, k)])
			act += int(st == Cit.ST_OCCUPE or st == Cit.ST_CHOMEUR)
		if act > 0:
			longs.append(int(c.hh.hid[h]))
			_chomage(h, TIERS + 1)
	for h in c.hh.n:
		if temoins.size() >= 10:
			break
		if int(c.hh.weight[h]) != 1 or not c.hh_has_agents(h) or longs.has(int(c.hh.hid[h])):
			continue
		var occ := -1
		var cho := -1
		for k in c.hh.size[h]:
			var i: int = c.hh.member(h, k)
			if int(c._status[i]) == Cit.ST_OCCUPE and occ < 0:
				occ = i
			elif int(c._status[i]) == Cit.ST_OCCUPE or int(c._status[i]) == Cit.ST_CHOMEUR:
				cho = i
		if occ >= 0 and cho >= 0:
			c._set_job(cho, 0)
			c._unemp[cho] = c.today() - TIERS - 1
			temoins.append(int(c.hh.hid[h]))
	var day0: int = c.today()
	var lu := true
	for hid in longs:
		lu = lu and d.long_unemployed(c, int(c.hh.index_of_hid[hid]), day0 + 1)
	var lu_t := false
	for hid in temoins:
		lu_t = lu_t or d.long_unemployed(c, int(c.hh.index_of_hid[hid]), day0 + 1)
	check("préparation : 20 ménages au chômage de longue durée (plus d'une année de vie), 10 témoins avec un actif en emploi",
		longs.size() == 20 and temoins.size() == 10 and lu and not lu_t)
	gel.clear()
	for hid in longs:
		var hl := int(c.hh.index_of_hid[hid])
		for k in c.hh.size[hl]:
			var i: int = c.hh.member(hl, k)
			if int(c._status[i]) == Cit.ST_CHOMEUR:
				gel[int(c._pid[i])] = int(c._unemp[i])
	if not gel_abonne:
		gel_abonne = true
		g._clock.subscribe("day", 19, "essai : chômeurs sans poste (avant)", _gel_avant)
		g._clock.subscribe("day", 39, "essai : chômeurs sans poste (après)", _gel_apres)
	gel_actif = true
	recus.clear()
	g._ev.subscribe("depart", 99, func(r): recus.append(r))
	var pop5: int = c.total()
	var tg0: int = d.total_unemp_gone
	var th0: int = d.total_unemp_hh
	var ph0: int = c.total()
	var jours_faux := 0
	var plafond_ok := true
	var par_jour := []
	var temoin_parti_j1 := 0
	var caps := []
	for j in 3 * TIERS:
		caps.append(int(ceil(0.02 * float(_poids_total()) / float(TIERS))))
		g._clock.run_days(1)
		if c.total() != c.households_total() or _exact() != "":
			jours_faux += 1
	g._clock.run_days(1)   # livraison des derniers enregistrements aux abonnés
	gel_actif = false
	var deps := []
	for r in recus:
		if int(r.day) <= day0 + 3 * TIERS:
			deps.append(r)
	for j in 3 * TIERS:
		var nj := 0
		for r in deps:
			if int(r.day) == day0 + 1 + j and str(r.vals.get("motif", "")) == "chomage":
				nj += int(r.vals.get("n", 1))
				if j < TIERS and temoins.has(int(r.ids.get("hid", -1))):
					temoin_parti_j1 += 1
		par_jour.append(nj)
		plafond_ok = plafond_ok and nj <= int(caps[j])
	var partis_longs := 0
	var motifs_inconnus := []
	var causes := 0
	var src_ok := true
	for r in deps:
		var m := str(r.vals.get("motif", ""))
		if not MOTIFS.has(m):
			motifs_inconnus.append(m)
		if m == "chomage":
			causes += int(int(r.cause) != -1)
			src_ok = src_ok and str(r.src) == "demography"
			if longs.has(int(r.ids.get("hid", -1))):
				partis_longs += 1
	var encore := 0
	var pids_restants := 0
	for hid in longs:
		if c.hh.index_of_hid.has(hid):
			encore += 1
	check("T-OBL-03 : des ménages au chômage de longue durée partent en 3 années de vie (motif « chomage », src démographie)",
		partis_longs >= 1 and src_ok, "(%d partis sur 20, %d encore là ; départs pour chômage par jour %s)" % [partis_longs, encore, str(par_jour)])
	check("T-OBL-03 : chaque « depart » des 9 jours a un motif connu (%s)" % ", ".join(MOTIFS),
		motifs_inconnus.is_empty() and deps.size() > 0, "(%d départs ; motifs inconnus %s)" % [deps.size(), str(motifs_inconnus)])
	check("T-OBL-03 : cause −1 pour les départs pour chômage (licenciements : lot L3, I-03-02)", causes == 0)
	check("T-OBL-03 : un ménage dont un actif a un emploi ne part pas pour chômage (première année de vie)", temoin_parti_j1 == 0, "(%d)" % temoin_parti_j1)
	check("§K : départs pour chômage ≤ plafond du jour (2 % des ménages ÷ 3), chacun des 9 jours", plafond_ok, "(départs %s ; plafonds %s)" % [str(par_jour), str(caps)])
	check("INV-01 et comptes exacts chacun des 9 jours ; INV-02 à la fin", jours_faux == 0 and _inv02() == "",
		"(%d jours faux ; population %d → %d) %s" % [jours_faux, pop5, c.total(), _inv02()])
	var pers_parties := 0
	var men_partis := 0
	for r in recus:
		if str(r.vals.get("motif", "")) == "chomage":
			pers_parties += int(r.vals.get("personnes", 0))
			men_partis += int(r.vals.get("n", 1))
	check("compteurs : personnes et ménages partis pour chômage = événements « depart » (motif « chomage »)",
		d.total_unemp_gone - tg0 == pers_parties and d.total_unemp_hh - th0 == men_partis and men_partis >= partis_longs,
		"(%d personnes, %d ménages ; événements : %d personnes, %d ménages)" % [d.total_unemp_gone - tg0, d.total_unemp_hh - th0, pers_parties, men_partis])
	# Sauvegarde et rechargement des compteurs.
	print("TEST info : population %d → %d en 9 jours sans image (pas d'embauche : les ménages arrivés restent au chômage)" % [ph0, c.total()])
	var cpt := [d.unemp_gone, d.unemp_hh, d.unemp_capped, d.total_unemp_gone, d.total_unemp_hh, d.total_unemp_capped]
	g._save(SLOT + 1)
	paused = true
	var l8: bool = await g._load(SLOT + 1)
	g._set_speed(0.0)
	c = g._citizens
	d = g._demography
	var cpt2 := [d.unemp_gone, d.unemp_hh, d.unemp_capped, d.total_unemp_gone, d.total_unemp_hh, d.total_unemp_capped]
	check("sauvegarde : compteurs de départs pour chômage relus à l'identique", l8 and cpt == cpt2, "(%s → %s)" % [str(cpt), str(cpt2)])
	_effacer(SLOT + 1)

	# 6. Plafond : tous les ménages au chômage de longue durée.
	await charger()
	for h in c.hh.n:
		_chomage(h, TIERS + 1)
	var cap_tot := 0
	var dep_tot := 0
	var retenus0: int = d.total_unemp_capped
	var jours_pleins := 0
	var detail := []
	var w0 := _poids_total()
	for j in TIERS:
		var cap_avant := int(ceil(0.02 * float(_poids_total()) / float(TIERS)))
		var idj := _id_bus()
		g._clock.run_days(1)
		var nj := 0
		for r in _evts("depart", idj):
			if str(r.vals.get("motif", "")) == "chomage":
				nj += int(r.vals.get("n", 1))
		cap_tot += cap_avant
		dep_tot += nj
		jours_pleins += int(nj == cap_avant or nj == cap_avant - 1)
		detail.append("%d/%d" % [nj, cap_avant])
		plafond_ok = nj <= cap_avant
		if not plafond_ok:
			break
	check("§K : ville entière au chômage de longue durée : départs pour chômage ≤ plafond chaque jour, plafond atteint, ménages retenus comptés",
		plafond_ok and jours_pleins == TIERS and d.total_unemp_capped > retenus0, "(départs/plafond par jour %s ; %d retenus)" % [str(detail), d.total_unemp_capped - retenus0])
	check("§K : au plus 2 % des ménages par année de vie (somme des plafonds du jour, arrondis au-dessus)", dep_tot <= cap_tot,
		"(%d ménages partis, %d permis ; %d ménages au départ, %d à la fin : %.2f %%)" % [dep_tot, cap_tot, w0, _poids_total(), 100.0 * dep_tot / maxf(1.0, float(w0))])
	check("comptes exacts et INV-02 après les départs plafonnés", _exact() == "" and _inv02() == "", _exact() + _inv02())

	# 7. Départ pour taux d'effort, puis évacuation.
	await charger()
	c._count_moves = true
	var id7 := _id_bus()
	var parti_effort := false
	for h0 in range(c.hh.n - 1, -1, -1):
		if h0 >= c.hh.n or int(c.hh.weight[h0]) != 1:
			continue
		c._ids_n = g._bld.size()   # aucun logement de rechange (relevé vidé)
		c._res_ids = []
		c._soc_ids = []
		c.hh.income[h0] = 1.0
		if c.consider_move(h0) == 2:
			parti_effort = true
			break
	c._ids_n = -1
	var de := _evts("depart", id7)
	var de_ok := de.size() == 1 and str(de[0].vals.get("motif", "")) == "effort" and str(de[0].src) == "citizens" and int(de[0].vals.get("personnes", 0)) > 0
	check("D-50 : départ pour taux d'effort : un « depart » du ménage, motif « effort »", parti_effort and de_ok,
		"(%d départs %s)" % [de.size(), str(de[0].vals) if de.size() > 0 else ""])
	var cible := -1
	var nh := 0
	for id in g._bld.keys():
		if int(g._bld[id].kind) == g.Z_RES and c.home_count(int(id)) > 0:
			cible = int(id)
			break
	for h in c.hh.n:
		if int(c.hh.home[h]) == cible:
			c.hh.income[h] = 0.001   # aucun loyer à sa portée : ne trouve pas où se reloger (0 : sans limite)
			nh += 1
	var id7b := _id_bus()
	var pop7: int = c.total()
	var dem7 := float(g._settle_demand)
	var hids7 := []
	for h in c.hh.n:
		if int(c.hh.home[h]) == cible:
			hids7.append(int(c.hh.hid[h]))
	g._evict(cible)
	var ex := _evts("expulsion", id7b)
	var dx := _evts("depart", id7b)
	var pers7 := 0
	for r in dx:
		pers7 += int(r.vals.get("personnes", 0))
	# Lot 5+ (I-05-00) : depuis D-104 A (I-04-02), un ménage évacué sans logement à sa portée ne
	# quitte plus la ville : il va en foyer, chez un tiers ou à la rue. Le contrôle vérifie ce
	# parcours (aucun départ, personne dans l'immeuble, population inchangée) au lieu d'un départ.
	var parcours_ok := ex.size() == 1 and dx.is_empty() and hids7.size() == nh and nh > 0
	var issues := {}
	for hid in hids7:
		var h := int(c.hh.index_of_hid.get(hid, -1))
		if h < 0:
			parcours_ok = false
			continue
		var s := int(c.hh.hstate[h])
		var nom := "logé" if c.hh.housed(h) else str(c.hh.HS_NAMES[s])
		issues[nom] = int(issues.get(nom, 0)) + 1
		parcours_ok = parcours_ok and int(c.hh.home[h]) != cible and (c.hh.housed(h) or s == c.hh.HS_HEBERGE or s == c.hh.HS_RUE)
	check("D-50 et D-104 A : évacuation sans relogement : aucun départ, chaque ménage relogé, hébergé ou à la rue, population inchangée",
		parcours_ok and c.total() == pop7, "(%d ménages dans l'immeuble, %d départs ; issues %s ; population %d → %d)" % [nh, dx.size(), str(issues), pop7, c.total()])
	check("D-49 : la demande d'installation baisse des personnes parties", is_equal_approx(float(g._settle_demand), maxf(0.0, dem7 - float(pers7))),
		"(demande %.0f → %.0f)" % [dem7, float(g._settle_demand)])
	check("comptes exacts et INV-02 après départs pour taux d'effort et évacuation", _exact() == "" and _inv02() == "", _exact() + _inv02())

	# 8. Coût des étapes « arrivées » : 120 arrivées par jour (attractivité 1), 3 jours.
	await charger()
	var max_us := 0
	var moy := 0.0
	for j in 3:
		c.attract_force = 1.0
		g._clock.run_days(1)
		for q in 4:
			max_us = maxi(max_us, int(c.arr_us[q]))
			moy += float(c.arr_us[q]) / 12.0
	check("D-46 : coût moyen d'une étape « arrivées » ≤ 6 ms (environ 30 ménages par étape)", moy <= SEUIL_US,
		"(moyenne %.0f µs, maximum %d µs)" % [moy, max_us])
	print("TEST note : droits au chômage en mois (P6-D1) : sans objet jusqu'à I-05-04 ; lien avec « licenciement » : I-03-02")

	_effacer(SLOT)
	print("TEST I-02-05 : %d réussis, %d échecs" % [ok, ko])
	quit()


func _process(delta: float) -> bool:
	t += delta
	if not started and g != null and g._booted:
		started = true
		_run()
	return t > 900.0
