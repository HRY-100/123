extends SceneTree
## Intervention I-03-03 : fermeture différée et reprise des locaux (09 §6 ; 05_02 §C.1, §C.6,
## §C.7 ; 06 §5 ; décisions D-70 A à D-73 A).
##
## Ville de 4 000 habitants avec agents :
## - T-OBL-06 / T-INT-01 : un commerce avec des titulaires, trésorerie forcée sous CASH_FAIL :
##   pas de fermeture le premier jour ; fermeture le second (2 jours consécutifs, §C.1) ; les
##   étapes de 06 §5 qui relèvent du lot L3, dans l'ordre et aux délais prévus :
##   1 `entreprise_fermee` (fid, local, emplois) ; 2 entreprise retirée, local vacant, aucune
##   dégradation ; 3 un `licenciement` par titulaire, cause = la fermeture, aucun en double ;
##   4 aucun réembauché le jour J ; 5 plus de lieu de travail (pas de trajet travail) ; 6 chômage
##   du logement recalculé ; 16 aucune reprise avant J + 2 ; 17 abandon d'un local resté vacant
##   et délabré ; les étapes 7 à 15 hors lot L3 sont listées comme non couvertes ici ;
## - T-ECO-01 : tous les titulaires ont `work = −1`, statut chômeur, `unemp` = J ;
## - liens valides : aucune personne ne pointe vers le fid fermé ;
## - T-ECO-09 : 20 locaux fermés, demande forte (indice 2) puis faible (0,2) : aucune reprise
##   avant 2 jours, reprises plus nombreuses avec la demande forte ; `entreprise_ouverte` ;
## - bâtiment neuf sans demande : vacant dès sa construction ;
## - sauvegarde et rechargement : locaux vacants (« fc ») et compteurs de fermeture conservés,
##   suite identique sur 2 chargements (T-INT-06 restreint à l'économie).
##     godot --headless --path . -s res://outils/tests/test_i0303.gd

const Cit = preload("res://bench/citizens.gd")
const Eco = preload("res://bench/economy.gd")

var g
var c
var e
var t := 0.0
var started := false
var ok := 0
var ko := 0
var fermees: Array = []
var licenciements: Array = []
var ouvertes: Array = []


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
	g._ev.subscribe("entreprise_fermee", 99, func(r): fermees.append(r))
	g._ev.subscribe("licenciement", 99, func(r): licenciements.append(r))
	g._ev.subscribe("entreprise_ouverte", 99, func(r): ouvertes.append(r))


func _ville() -> void:
	await g._new_game(0, "Fermetures", 900000.0)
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


func _jour() -> void:
	g._clock.run_days(1)
	await frames(2)


## Commerce ouvert avec le plus de titulaires.
func _commerce() -> Dictionary:
	var best := {}
	var bn := 0
	for f in e.firms.values():
		if int(f.kind) == g.Z_COM and Eco.held_total(f) > bn:
			bn = Eco.held_total(f)
			best = f
	return best


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	await _ville()
	for _j in 12:
		await _jour()
	print("TEST ville : %d habitants, %d entreprises, %d occupés" % [c.total(), e.firms.size(), c.employed])

	# ---------------------------------------------------------------------------------------
	# T-OBL-06 / T-INT-01.
	var f := _commerce()
	var fid := int(f.fid)
	var bld := int(f.bld)
	var b: Dictionary = g._bld[bld]
	var hp0 := float(b.get("hp", 100.0))
	var titulaires: Array = (f.staff as Array).duplicate()
	var n_tit: int = Eco.held_total(f)
	var homes := {}
	for pid in titulaires:
		var i := int(c._pid_idx.get(int(pid), -1))
		homes[int(c._home[i])] = c.home_unemployment(int(c._home[i]))
	b.ec = -1e8
	f.fail = 0   # premier jour sous le seuil (la trésorerie a pu l'être naturellement la veille)
	fermees.clear()
	licenciements.clear()
	await _jour()
	var fermee_tot := 0
	for r in fermees:
		fermee_tot += int(int(r.ids.fid) == fid)
	check("jour J − 1 : trésorerie sous le seuil un seul jour, pas de fermeture (2 jours consécutifs, §C.1)",
		e.firms.has(fid) and fermee_tot == 0, "(%d fermetures de cette entreprise ; %d dans la ville)" % [fermee_tot, fermees.size()])
	titulaires = (e.firms[fid].staff as Array).duplicate()
	n_tit = Eco.held_total(e.firms[fid])
	b.ec = -1e8
	await _jour()
	var jour_j: int = c.today()
	var fe := {}
	for r in fermees:
		if int(r.ids.fid) == fid:
			fe = r
	check("étape 1 : « entreprise_fermee » le jour J (fid, local, emplois perdus = %d)" % n_tit,
		not fe.is_empty() and int(fe.ids.bld) == bld and int(fe.vals.emplois) == n_tit and int(fe.day) == jour_j, str(fe.get("vals", {})))
	check("étape 2 : entreprise retirée, local vacant, aucune dégradation (P5.2-D4)",
		not e.firms.has(fid) and int(b.get("firm", -1)) <= 0 and not b.has("et") and int(b.occ) == g.OCC_VACANT
		and int(b.get("fc", -1)) == jour_j and float(b.get("hp", 100.0)) >= hp0 - 1.0, "(occ %d, fc %d / jour %d, hp %.1f → %.1f)" % [int(b.occ), int(b.get("fc", -1)), jour_j, hp0, float(b.get("hp", 100.0))])
	var lic := {}
	var doubles := 0
	var cause_ok := true
	for r in licenciements:
		if int(r.ids.fid) != fid:
			continue
		if lic.has(int(r.ids.pid)):
			doubles += 1
		lic[int(r.ids.pid)] = int(r.vals.n)
		cause_ok = cause_ok and int(r.cause) == int(fe.get("id", -2)) and str(r.vals.motif) == "fermeture"
	var w_lic := 0
	for v in lic.values():
		w_lic += int(v)
	check("étape 3 / T-ECO-05 : un « licenciement » par titulaire (%d personnes), cause = la fermeture, aucun en double" % w_lic,
		w_lic == n_tit and lic.size() == titulaires.size() and doubles == 0 and cause_ok, "(%d enregistrements, %d doubles)" % [lic.size(), doubles])
	var ok_eco01 := 0
	var lien := 0
	var reemb := 0
	var travail := 0
	for pid in titulaires:
		var i := int(c._pid_idx.get(int(pid), -1))
		if i < 0:
			continue
		if int(c._work[i]) == -1 and int(c._job[i]) == 0 and int(c._status[i]) == Cit.ST_CHOMEUR and int(c._unemp[i]) == jour_j:
			ok_eco01 += 1
		lien += int(int(c._firm[i]) == fid)
		reemb += int(int(c._job[i]) == 1)
		travail += int(i < c.count and int(c._work[i]) >= 0)
	check("T-ECO-01 : titulaires sans lieu de travail, chômeurs, entrés au chômage le jour J", ok_eco01 == titulaires.size(), "(%d / %d)" % [ok_eco01, titulaires.size()])
	check("étape 4 : aucun réembauché le jour J ; liens valides : personne ne pointe vers le fid fermé", reemb == 0 and lien == 0, "(%d réembauchés, %d liens)" % [reemb, lien])
	check("étape 5 : plus de lieu de travail, donc plus de trajet « travail »", travail == 0)
	await _jour()   # J + 1
	# Recalcul : le chômage de chaque logement concerné égale celui des habitants à J + 1 (les
	# licenciés peuvent déjà être réembauchés à J + 1, D-66 A : une hausse n'est pas garantie).
	var justes := 0
	var adultes := {}
	var occupes := {}
	for i in c.n_pers:
		var h := int(c._home[i])
		if homes.has(h) and int(c._age[i]) == 1:
			adultes[h] = int(adultes.get(h, 0)) + c._w(i)
			occupes[h] = int(occupes.get(h, 0)) + c._w(i) * int(int(c._job[i]) == 1)
	for h in homes.keys():
		var a := float(adultes.get(h, 0))
		var att := clampf(1.0 - float(occupes.get(h, 0)) / a, 0.0, 1.0) if a >= 0.5 else 0.0
		justes += int(absf(c.home_unemployment(h) - att) < 1e-6)
	check("étape 6 : chômage des logements des licenciés recalculé à J + 1 (égal à celui des habitants)", justes == homes.size(), "(%d / %d)" % [justes, homes.size()])
	check("étape 16 : pas de reprise à J + 1", int(b.get("firm", -1)) <= 0 and b.has("fc"))
	var rep_j := -1
	for _j in 30:
		g._demand[g.Z_COM] = 1.0   # indice 2 : probabilité 0,3 par jour
		await _jour()
		if int(b.get("firm", -1)) > 0:
			rep_j = c.today()
			break
	check("étape 16 : reprise au plus tôt à J + 2 (ici J + %d), « entreprise_ouverte », local occupé" % (rep_j - jour_j),
		rep_j >= jour_j + 2 and int(b.occ) == g.OCC_OCCUPIED and _ouverte(bld), "")
	print("TEST étapes 7 à 15 de 06 §5 : 7 (revenus au mois), 10 à 12 et 15 relèvent des lots L4 à L8 ; 8, 9 et 14 sont vérifiées par test_i0304 et test_i0305 ; 13 (départs) par test_i0302")

	# ---------------------------------------------------------------------------------------
	# Étape 17 : un local vacant et délabré est abandonné après ABANDON_DAYS jours.
	var f2 := _commerce()
	var b2: Dictionary = g._bld[int(f2.bld)]
	e.close_firm(int(f2.fid), "test")
	b2.hp = 20.0
	var abandon := false
	for _j in g.ABANDON_DAYS + 3:
		g._demand[g.Z_COM] = -1.0   # indice 0 : aucune reprise
		await _jour()
		if g.is_abandoned(b2):
			abandon = true
			break
	check("étape 17 : local vacant et délabré (hp 20) abandonné après plus de %d jours, jamais repris" % g.ABANDON_DAYS, abandon and int(b2.get("firm", -1)) <= 0)

	# ---------------------------------------------------------------------------------------
	# T-ECO-09 : reprises selon la demande.
	var hautes := await _reprises(1.0)
	var basses := await _reprises(-0.8)
	check("T-ECO-09 : aucune reprise avant 2 jours ; plus de reprises avec une forte demande (%d sur 20) qu'avec une faible (%d sur 20)" % [int(hautes[0]), int(basses[0])],
		int(hautes[1]) == 0 and int(basses[1]) == 0 and int(hautes[0]) > int(basses[0]), "(reprises trop tôt : %d, %d)" % [int(hautes[1]), int(basses[1])])

	# Bâtiment neuf sans demande : vacant dès sa construction.
	var neuf := -1
	for id in g._bld.keys():
		var bb: Dictionary = g._bld[id]
		if int(bb.kind) == g.Z_OFF and int(bb.get("firm", -1)) > 0:
			neuf = id
			break
	var bn: Dictionary = g._bld[neuf]
	e.close_firm(int(bn.firm), "test")
	bn.erase("fc")   # comme un bâtiment qui vient d'être construit
	g._demand[g.Z_OFF] = -0.5
	await _jour()
	check("bâtiment neuf sans demande (indice 0,5 ≤ 0,8) : vacant dès son ouverture", int(bn.get("firm", -1)) <= 0 and bn.has("fc") and int(bn.occ) == g.OCC_VACANT)

	# ---------------------------------------------------------------------------------------
	# Sauvegarde et rechargement.
	var f3 := _commerce()
	var b3: Dictionary = g._bld[int(f3.bld)]
	b3.ec = -1e8
	await _jour()   # un jour sous le seuil : compteur 1
	var vac := _vacants()
	var sv: bool = g._save(4)
	var l1: bool = await g._load(4)
	await frames(2)
	c = g._citizens
	e = g._economy
	_abonner()
	var f3b: Dictionary = e.firm_at(int(f3.bld))
	check("rechargement : mêmes locaux vacants (jour de fermeture), compteur de jours sous le seuil conservé",
		sv and l1 and _vacants() == vac and not f3b.is_empty() and int(f3b.fail) == 1, "(%s / %s ; compteur %s)" % [vac.substr(0, 80), _vacants().substr(0, 80), str(f3b.get("fail", "—"))])
	var suite1 := await _suite()
	var l2: bool = await g._load(4)
	await frames(2)
	c = g._citizens
	e = g._economy
	_abonner()
	var suite2 := await _suite()
	check("second chargement réussi", l2)
	# Mesure, pas critère (D-89 A) : voir test_i0304 ; le critère de déterminisme est T-INT-09.
	print("MESURE deux chargements dans le même processus, 6 jours : %s" % ("mêmes fermetures, reprises, embauches et licenciements" if suite1 == suite2
		else "écart (%s / %s)" % [suite1.substr(0, 100), suite2.substr(0, 100)]))
	_effacer(4)
	print("TEST I-03-03 : %d réussis, %d échecs" % [ok, ko])
	quit()


func _ouverte(bld: int) -> bool:
	for r in ouvertes:
		if int(r.ids.bld) == bld:
			return true
	return false


func _vacants() -> String:
	var out := []
	for id in g._bld.keys():
		var b: Dictionary = g._bld[id]
		if b.has("fc"):
			out.append([int(id), int(b.fc)])
	out.sort()
	return str(out)


## Ferme 20 entreprises et compte, sur 8 jours avec la demande des 4 secteurs forcée, les
## reprises et celles arrivées avant 2 jours. Renvoie [reprises, trop tôt].
func _reprises(dem: float) -> Array:
	var ids := []
	for f in e.firms.values():
		if ids.size() >= 20:
			break
		ids.append(int(f.bld))
	var jour0: int = c.today()
	for id in ids:
		e.close_firm(int(g._bld[id].firm), "test")
	var rep := 0
	var tot := 0
	var vu := {}
	for _j in 8:
		for k in [2, 3, 4, 5]:
			g._demand[k] = dem
		await _jour()
		for id in ids:
			if not vu.has(id) and int(g._bld[id].get("firm", -1)) > 0:
				vu[id] = true
				rep += 1
				tot += int(c.today() - jour0 < 2)
	return [rep, tot]


func _suite() -> String:
	fermees.clear()
	licenciements.clear()
	ouvertes.clear()
	var emb0: int = e.total_hires
	for _j in 6:
		await _jour()
	var fs := []
	for r in fermees:
		fs.append(int(r.ids.fid))
	var os := []
	for r in ouvertes:
		os.append(int(r.ids.bld))
	return JSON.stringify([fs, os, licenciements.size(), e.total_hires - emb0, e.firms.size()])


func _process(dt: float) -> bool:
	t += dt
	if not started and g != null and g._booted:
		started = true
		_run()
	return t > 2000.0
