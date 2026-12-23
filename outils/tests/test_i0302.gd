extends SceneTree
## Intervention I-03-02 : recrutement et licenciement par l'entreprise (09 §6 ; 05_02 §C.4, §K ;
## décisions D-64 A à D-67 A).
##
## Ville de 4 000 habitants avec agents :
## - T-OBL-04 : une entreprise vidée de ses titulaires recrute : au plus max(1, 10 % des postes)
##   par jour, aucun sous-qualifié, trajet ≤ 60 min, candidats plus proches que la moyenne des
##   chômeurs qualifiés, `hired_on` = jour, un événement `embauche` par personne ; INV-03 ;
## - T-OBL-05 : activité forcée de 1 à 0,5 : licenciements des derniers embauchés du niveau,
##   au plus 20 % des titulaires par jour (§K, D-65 A), jusqu'à revenir sous les postes ;
##   un événement `licenciement` par personne, aucun en double (T-ECO-05) ; INV-03 chaque jour ;
## - T-ECO-02 : le jour même, revenu du ménage = ancien − salaire + aide chômage ;
## - cause : un départ pour chômage renvoie au dernier licenciement du ménage ;
## - démission : un déménagement qui porte le trajet au-delà de 60 min ;
## - T-ECO-11 : 120 jours sans action : chômage dans [3 ; 20] % après 20 jours, aucune variation
##   de plus de 5 points sur 10 jours glissants ; INV-03 chaque jour ; coût du recrutement.
##   D-90 A : verdict sur une ville équilibrée (1,1 poste par actif) ; la ville d'essai, qui a
##   deux postes par actif, est gardée comme mesure.
## Ménages pondérés (indiv_max = 500) : 15 jours, INV-03, titulaires exacts, embauches de copies
## détachées.
##     godot --headless --path . -s res://outils/tests/test_i0302.gd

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
var embauches: Array = []       # enregistrements reçus
var licenciements: Array = []
var departs_chomage: Array = []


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


func _ville(indiv: int, nom: String, spawns: int, demande: float, attente: float) -> void:
	await g._new_game(0, nom, 900000.0)
	c = g._citizens
	e = g._economy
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
	g._ev.subscribe("embauche", 99, func(r): embauches.append(r))
	g._ev.subscribe("licenciement", 99, func(r): licenciements.append(r))
	g._ev.subscribe("depart", 99, func(r): if str(r.vals.get("motif", "")) == "chomage": departs_chomage.append(r))


func _jour() -> void:
	g._clock.run_days(1)
	await frames(2)


## Titulaires recalculés, INV-03, sous-qualifiés (comme test_i0301). "" si tout est juste.
func _titulaires() -> String:
	var held := {}
	var sous := 0
	var sans := 0
	for i in c.n_pers:
		if int(c._firm[i]) < 0:
			sans += int(int(c._job[i]) == 1)
			continue
		var fid := int(c._firm[i])
		if not held.has(fid):
			held[fid] = [0, 0, 0]
		held[fid][int(c._plevel[i])] += c._w(i)
		sous += int(int(c._skill[i]) < int(c._plevel[i]))
	var ecarts := 0
	for fid in e.firms.keys():
		if str(held.get(fid, [0, 0, 0])) != str(e.firms[fid].held):
			ecarts += 1
	var inv: Array = e.inv03()
	if ecarts > 0 or not inv.is_empty() or sous > 0 or sans > 0:
		return "%d écarts ; INV-03 %s ; %d sous-qualifiés ; %d occupés sans poste" % [ecarts, str(inv.slice(0, 3)), sous, sans]
	return ""


## La plus grande entreprise (postes ouverts).
func _grande() -> Dictionary:
	var best := {}
	var bn := -1
	for f in e.firms.values():
		var n: int = int(f.open[0]) + int(f.open[1]) + int(f.open[2])
		if n > bn:
			bn = n
			best = f
	return best


func _chomage() -> float:
	return 1.0 - float(c.employed) / float(c.adults) if c.adults > 0 else 0.0


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)

	await _ville(10000, "Emploi", 3000, 4000.0, 10.0)
	for _j in 12:
		await _jour()
	print("TEST ville : %d habitants, %d entreprises, %d postes, %d actifs, %d occupés, chômage %.1f %%" % [c.total(), e.firms.size(), e.open_total, c.adults, c.employed, 100.0 * _chomage()])
	check("ville de départ : INV-03, titulaires exacts", _titulaires() == "", _titulaires())

	# ---------------------------------------------------------------------------------------
	# T-OBL-04 : recrutement d'une entreprise vidée.
	# État initial de 08 §T-OBL-04 : une entreprise vide et des chômeurs disponibles. La ville de
	# test a deux fois plus de postes que d'actifs (chômage proche de 1 %) : les titulaires de
	# trois autres grandes entreprises sont licenciés et comptés chômeurs depuis la veille
	# (D-66 A) ; les autres entreprises gardent leurs postes à leurs titulaires pour cette
	# journée de recrutement, lancée seule (economy._recruit).
	var f := _grande()
	var fid := int(f.fid)
	var bld := int(f.bld)
	licenciements.clear()
	var autres_f := []
	for f2 in e.firms.values():
		if int(f2.fid) != fid and autres_f.size() < 3 and Eco.held_total(f2) >= 10:
			autres_f.append(int(f2.fid))
	for o in autres_f:
		c.lose_posts(o, "test")
	c.lose_posts(fid, "test")
	var jour_r: int = c.today()
	for i in c.n_pers:
		if int(c._age[i]) == 1 and int(c._job[i]) == 0 and int(c._unemp[i]) >= jour_r:
			c._unemp[i] = jour_r - 1
	for f2 in e.firms.values():
		if int(f2.fid) != fid:
			for l in Eco.LEVELS:
				f2.open[l] = int(f2.held[l])
	e._sum_open()
	await frames(1)
	var vides: int = Eco.held_total(f)
	embauches.clear()
	# Trajet moyen des chômeurs qualifiés pour au moins le niveau 0 (tous).
	var somme := 0.0
	var nb := 0
	for i in c.n_pers:
		if int(c._age[i]) == 1 and int(c._job[i]) == 0:
			somme += c.minutes_est(int(c._home[i]), bld)   # même mesure que le recrutement (D-88 A)
			nb += 1
	var moy := somme / maxf(1.0, float(nb))
	var budget: int = maxi(1, int(floor(0.1 * (int(f.open[0]) + int(f.open[1]) + int(f.open[2])))))
	var eid0: int = g._ev.next_eid
	e._recruit()
	await frames(1)
	# Les abonnés reçoivent les événements à l'étape suivante : lus ici dans les récents du bus.
	var chez := []
	for r in g._ev.recents:
		if int(r.id) >= eid0 and str(r.kind) == "embauche" and int(r.ids.fid) == fid:
			chez.append(r)
	var w_emb := 0
	var traj := 0.0
	var faux := 0
	var jour: int = c.today()
	for r in chez:
		w_emb += int(r.vals.n)
		traj += float(r.vals.trajet) * int(r.vals.n)
		var i := int(c._pid_idx.get(int(r.ids.pid), -1))
		if i < 0 or int(c._firm[i]) != fid or int(c._hired[i]) != jour or int(c._skill[i]) < int(c._plevel[i]) or float(r.vals.trajet) > 60.0:
			faux += 1
	var held_f: int = Eco.held_total(e.firms[fid]) if e.firms.has(fid) else -1
	check("T-OBL-04 : entreprise vidée (%d titulaires) : %d embauches le lendemain, au plus max(1, 10 %% des postes) = %d ; un événement par personne ; hired_on, qualification, trajet ≤ 60 min" % [vides, w_emb, budget],
		vides == 0 and w_emb > 0 and w_emb <= budget and faux == 0 and held_f == w_emb, "(%d faux, %d titulaires)" % [faux, held_f])
	check("T-OBL-04 : candidats retenus plus proches que la moyenne des chômeurs (%.1f min contre %.1f)" % [traj / maxf(1.0, w_emb), moy],
		w_emb > 0 and traj / maxf(1.0, w_emb) <= moy, "")
	check("T-OBL-04 : INV-03 et titulaires exacts", _titulaires() == "", _titulaires())

	# ---------------------------------------------------------------------------------------
	# T-OBL-05 et T-ECO-02 : activité de 1 à 0,5.
	for _j in 10:
		await _jour()
	# État initial de 08 §T-OBL-05 : une entreprise dont tous les postes ouverts sont tenus
	# (la plus grande) ; son activité est ensuite divisée par deux.
	f = {}
	var fn := 0
	for f2 in e.firms.values():
		if not Eco.is_business(int(g._bld[int(f2.bld)].kind)):
			continue   # I-05-02 : les institutions sont dans e.firms, sans activité « ea »
		var o2: int = int(f2.open[0]) + int(f2.open[1]) + int(f2.open[2])
		if Eco.held_total(f2) >= o2 and Eco.held_total(f2) > fn:
			fn = Eco.held_total(f2)
			f = f2
	fid = int(f.fid)
	var b: Dictionary = g._bld[int(f.bld)]
	var avant_staff: Array = (e.firms[fid].staff as Array).duplicate()
	var avant_held: int = Eco.held_total(e.firms[fid])
	var revenus := {}
	for pid in avant_staff:
		var i := int(c._pid_idx.get(int(pid), -1))
		if i >= 0:
			revenus[int(pid)] = [int(c.hh.hid[c._hh[i]]), float(c.hh.income[c._hh[i]]), c.post_wage(i)]
	var ea0 := float(b.ea)
	b.ea = maxf(Eco.ACT_MIN, ea0 * 0.5)
	licenciements.clear()
	var jours := 0
	var jours_inv := 0
	var plafond_ok := true
	var ordre_ok := true
	var deja := {}
	var doubles := 0
	var t2_ok := 0
	var t2_n := 0
	while jours < 8:
		var st0: Array = (e.firms[fid].staff as Array).duplicate()
		var niv0 := {}   # niveau de chaque titulaire avant la journée (remis à zéro au licenciement)
		for pid0 in st0:
			var i0 := int(c._pid_idx.get(int(pid0), -1))
			if i0 >= 0:
				niv0[int(pid0)] = int(c._plevel[i0])
		var h0: int = Eco.held_total(e.firms[fid])
		var veille := {}   # revenu du ménage et salaire de chaque titulaire, la veille du licenciement
		for pid0 in st0:
			var i0 := int(c._pid_idx.get(int(pid0), -1))
			if i0 >= 0:
				veille[int(pid0)] = [float(c.hh.income[c._hh[i0]]), c.post_wage(i0)]
		var n0 := licenciements.size()
		await _jour()
		jours += 1
		jours_inv += int(_titulaires() != "")
		var ff: Dictionary = e.firms[fid]
		var lic := 0
		var pids := []
		for k in range(n0, licenciements.size()):
			var r: Dictionary = licenciements[k]
			if int(r.ids.fid) != fid:
				continue
			lic += int(r.vals.n)
			if deja.has(int(r.ids.pid)):
				doubles += 1
			deja[int(r.ids.pid)] = true
			pids.append(int(r.ids.pid))
			# T-ECO-02 : ménage d'une seule personne active, le jour même.
			var i := int(c._pid_idx.get(int(r.ids.pid), -1))
			if i >= 0 and veille.has(int(r.ids.pid)):
				var hh_i := int(c._hh[i])
				var autres := 0
				for m in c.hh.size[hh_i]:
					autres += int(int(c._age[c.hh.member(hh_i, m)]) != 0)
				if autres == 1 and int(c.hh.weight[hh_i]) == 1:
					t2_n += 1
					var att := maxf(float(veille[int(r.ids.pid)][0]) - float(veille[int(r.ids.pid)][1]) + HH.AID_UNEMP, HH.AID_MIN)
					t2_ok += int(absf(float(c.hh.income[hh_i]) - att) < 0.01)
		plafond_ok = plafond_ok and lic <= maxi(1, int(ceil(h0 * 0.2)))
		# Les licenciés sont les derniers embauchés de leur niveau.
		for pid in pids:
			var pos := st0.find(pid)
			for q in range(pos + 1, st0.size()):
				var j := int(c._pid_idx.get(int(st0[q]), -1))
				if j >= 0 and int(c._firm[j]) == fid and not pids.has(int(st0[q])):
					# Un titulaire plus récent du même niveau est resté : ordre faux.
					if revenus.has(int(st0[q])) and int(c._plevel[j]) == int(niv0.get(int(pid), -2)):
						ordre_ok = false
		if lic == 0 and jours > 1:
			break
	var apres_held: int = Eco.held_total(e.firms[fid])
	check("T-OBL-05 : activité %.2f → %.2f : %d titulaires → %d en %d jours ; au plus 20 %% par jour (D-65 A) ; postes revenus au-dessus des titulaires" % [ea0, maxf(Eco.ACT_MIN, ea0 * 0.5), avant_held, apres_held, jours],
		apres_held < avant_held and plafond_ok and _titulaires() == "", _titulaires())
	check("T-OBL-05 : les moins anciens d'abord (dans chaque niveau)", ordre_ok)
	check("T-ECO-05 : un seul licenciement par personne ; INV-03 vrai chaque jour", doubles == 0 and jours_inv == 0, "(%d doubles, %d jours faux)" % [doubles, jours_inv])
	# D-91 A : scénario dédié de 08 §T-OBL-05 (un ménage dont l'unique actif travaille) : un
	# titulaire seul actif d'un ménage de poids 1 est licencié ; revenu recalculé le jour même.
	var t2_dedie := false
	var t2_det := "aucun ménage d'un seul actif titulaire"
	for i in c.count:
		if int(c._job[i]) != 1 or int(c._firm[i]) < 0:
			continue
		var hh_i := int(c._hh[i])
		if int(c.hh.weight[hh_i]) != 1:
			continue
		var actifs := 0
		var enfants := 0
		for m in c.hh.size[hh_i]:
			actifs += int(int(c._age[c.hh.member(hh_i, m)]) == 1)
			enfants += int(int(c._age[c.hh.member(hh_i, m)]) == 0)
		# Lot 5+ (D-158 A) : l'allocation enfant dépend du revenu ; un licenciement peut l'ouvrir le
		# jour même. Le scénario de T-ECO-02 (ancien − salaire + aide chômage) se fait sans enfant.
		if actifs != 1 or enfants > 0:
			continue
		var avant_r: float = float(c.hh.income[hh_i])
		var sal: float = c.post_wage(i)
		c.fire(i, "reduction")
		c.hh.compute(c)
		var att2 := maxf(avant_r - sal + HH.AID_UNEMP, HH.AID_MIN)
		t2_dedie = absf(float(c.hh.income[hh_i]) - att2) < 0.01
		t2_det = "%.2f attendu, %.2f obtenu" % [att2, float(c.hh.income[hh_i])]
		break
	check("T-ECO-02 : le jour même, revenu = ancien − salaire + aide chômage (scénario dédié ; %d ménages d'un seul actif parmi les licenciements observés, %d justes)" % [t2_n, t2_ok],
		t2_dedie and t2_ok == t2_n, "(%s)" % t2_det)

	# ---------------------------------------------------------------------------------------
	# Cause d'un départ pour chômage.
	var causes_ok := 0
	var causes_n := 0
	for r in departs_chomage:
		if int(r.cause) >= 0:
			causes_n += 1
			for l in licenciements:
				if int(l.id) == int(r.cause):
					causes_ok += 1
					break
	print("MESURE départs pour chômage : %d, dont %d avec cause" % [departs_chomage.size(), causes_n])
	check("départ pour chômage : la cause, quand elle est connue, est un « licenciement » publié avant", causes_ok == causes_n, "(%d / %d)" % [causes_ok, causes_n])

	# Démission : un titulaire déménage loin (trajet > 60 min forcé par une vitesse très basse).
	var dem_ok := false
	for i in c.count:
		if int(c._job[i]) == 1 and int(c.hh.size[c._hh[i]]) == 1:
			var h := int(c._hh[i])
			var vitesse: float = c._speed
			c._speed = 0.05
			licenciements.clear()
			c._move_household(h, int(c.hh.home[h]))
			c._speed = vitesse
			dem_ok = int(c._job[i]) == 0 and licenciements.size() == 0   # livré au prochain jour
			await _jour()
			var motif := ""
			for r in licenciements:
				if int(r.ids.pid) == int(c._pid[i]):
					motif = str(r.vals.motif)
			dem_ok = dem_ok and motif == "demission"
			break
	check("démission : trajet > 60 min après un déménagement → poste quitté, motif « demission »", dem_ok)

	# ---------------------------------------------------------------------------------------
	# T-ECO-11 : 120 jours sans action. D-90 A : la ville d'essai a deux postes ouverts par actif ;
	# le chômage n'y peut être que frictionnel (environ 1 %). Elle est gardée comme mesure (et
	# pour INV-03 chaque jour) ; le verdict de T-ECO-11 porte sur une ville équilibrée : la même
	# construction (graine 4), dont on démolit des locaux d'emploi tirés au hasard jusqu'à
	# 1,1 poste ouvert par actif (0,95 depuis le lot 5+, D-128 A).
	var r1: Array = await _serie_120()
	var b1: Array = _bilan(r1[0])
	print("MESURE ville riche en emplois (%d postes, %d actifs) : chômage jours 20, 60, 120 : %.1f %%, %.1f %%, %.1f %% ; %d jours hors de [3 ; 20] %% ; embauches %d, licenciements %d" % [
		e.open_total, c.adults, 100.0 * r1[0][19], 100.0 * r1[0][59], 100.0 * r1[0][119], b1[0], e.total_hires, e.total_layoffs])
	check("120 jours sans action (ville riche en emplois) : INV-03 chaque jour, oscillation de moins de 10 jours ≤ 5 points (max %.1f)" % (100.0 * float(b1[1])),
		int(r1[1]) == 0 and float(b1[1]) <= 0.05, "(%d jours INV-03 faux)" % int(r1[1]))
	print("MESURE jour le plus long (étapes + 2 images) : %.1f ms" % (int(r1[2]) / 1000.0))
	seed(4)
	await _ville(10000, "Equilibre", 3000, 4000.0, 10.0)
	for _j in 12:
		await _jour()
	var ids := []
	for id in g._bld.keys():
		if Eco.is_business(int(g._bld[id].kind)):
			ids.append(id)
	ids.shuffle()
	var dem := 0
	# Lot 5+ (I-05-00, D-128 A) : 0,95 poste ouvert par actif au lieu de 1,1. Depuis le lot L4, la
	# ville d'essai ne grandit presque plus (D-98 A) : avec 1,1, le chômage restait frictionnel
	# (1 % environ, seconde série du lot L4) et ne mesurait pas la stabilité visée par T-ECO-11.
	while e.open_total > 0.95 * c.adults and not ids.is_empty():
		var id: int = ids.pop_back()
		if g._bld.has(id):
			g._demolish(id)
			dem += 1
		e._drop_lost()
		e._sum_open()
	await _jour()
	var postes0: int = e.open_total
	var actifs0: int = c.adults
	var r2: Array = await _serie_120()
	var b2: Array = _bilan(r2[0])
	var brut := 0.0
	for k in range(29, r2[0].size()):
		var lo := 1.0
		var hi := 0.0
		for q in range(k - 9, k + 1):
			lo = minf(lo, r2[0][q])
			hi = maxf(hi, r2[0][q])
		brut = maxf(brut, hi - lo)
	print("MESURE ville équilibrée (%d locaux démolis ; %d postes, %d actifs au départ) : chômage jours 20, 60, 120 : %.1f %%, %.1f %%, %.1f %% ; écart brut le plus grand sur 10 jours : %.1f points" % [
		dem, postes0, actifs0, 100.0 * r2[0][19], 100.0 * r2[0][59], 100.0 * r2[0][119], 100.0 * brut])
	check("T-ECO-11 (ville équilibrée, D-90 A) : chômage dans [3 ; 20] %% des jours 20 à 120 ; oscillation de moins de 10 jours ≤ 5 points (max %.1f, D-91 A) ; INV-03 chaque jour ; prix dans [0,8 ; 1,2]" % (100.0 * float(b2[1])),
		int(b2[0]) == 0 and float(b2[1]) <= 0.05 and int(r2[1]) == 0 and e.inv09().is_empty(), "(%d jours hors bornes, %d jours INV-03 faux)" % [int(b2[0]), int(r2[1])])

	# ---------------------------------------------------------------------------------------
	# Ménages pondérés.
	embauches.clear()
	await _ville(500, "Emploi pondéré", 3000, 4000.0, 10.0)
	var j_faux := 0
	var det := ""
	for _j in 15:
		await _jour()
		var r := _titulaires()
		if r != "":
			j_faux += 1
			if det == "":
				det = "jour %d : %s" % [c.today(), r]
	var copies := 0
	for r in embauches:
		var i := int(c._pid_idx.get(int(r.ids.pid), -1))
		copies += int(i >= c.count)
	check("ménages pondérés, 15 jours : INV-03 et titulaires exacts chaque jour ; des personnes sans agent embauchées", j_faux == 0 and copies > 0,
		"(%s ; %d embauches de personnes sans agent ; chômage %.1f %%)" % [det, copies, 100.0 * _chomage()])

	print("TEST I-03-02 : %d réussis, %d échecs" % [ok, ko])
	quit()


## 120 jours sans action : [chômage de chaque jour, jours où INV-03 est faux, jour le plus long (µs)].
func _serie_120() -> Array:
	var serie := []
	var inv_faux := 0
	var cout_max := 0
	for _j in 120:
		var t0 := Time.get_ticks_usec()
		await _jour()
		cout_max = maxi(cout_max, Time.get_ticks_usec() - t0)
		serie.append(_chomage())
		inv_faux += int(not e.inv03().is_empty())
	return [serie, inv_faux, cout_max]


## [jours 20 à 120 hors de [3 ; 20] %, plus grande oscillation de période inférieure à 10 jours].
## D-91 A : une oscillation est un aller et retour ; dans chaque fenêtre de 10 jours, son
## amplitude est la plus grande montée suivie d'une descente (ou l'inverse), mesurée par le plus
## petit des deux côtés. Une tendance (hausse ou baisse continue) n'est pas une oscillation.
func _bilan(serie: Array) -> Array:
	var hors := 0
	var osc := 0.0
	for k in range(20, serie.size()):
		hors += int(serie[k] < 0.03 or serie[k] > 0.20)
		if k >= 29:
			for j in range(k - 8, k):
				var lo_avant := 1.0
				var hi_avant := 0.0
				for q in range(k - 9, j):
					lo_avant = minf(lo_avant, serie[q])
					hi_avant = maxf(hi_avant, serie[q])
				var lo_apres := 1.0
				var hi_apres := 0.0
				for q in range(j + 1, k + 1):
					lo_apres = minf(lo_apres, serie[q])
					hi_apres = maxf(hi_apres, serie[q])
				var pic := minf(float(serie[j]) - lo_avant, float(serie[j]) - lo_apres)
				var creux := minf(hi_avant - float(serie[j]), hi_apres - float(serie[j]))
				osc = maxf(osc, maxf(pic, creux))
	return [hors, osc]


func _niveau_de(pid: int) -> int:
	for r in licenciements:
		if int(r.ids.pid) == pid:
			var i := int(c._pid_idx.get(pid, -1))
			return int(c._plevel[i]) if i >= 0 else -1
	return -1


func _process(dt: float) -> bool:
	t += dt
	if not started and g != null and g._booted:
		started = true
		_run()
	return t > 3000.0
