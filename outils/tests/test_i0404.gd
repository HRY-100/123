extends SceneTree
## Intervention I-04-04 : usure, abandon, condamnation, démolition (09 §7 ; 05_03 §C.2, §C.4 ;
## 08 T-OBL-07 ; décisions D-116 A à D-120 A).
##
## - causes d'usure : immeuble vide depuis plus de 3 jours : − (WEAR_AGE + WEAR_VACANT) par jour ;
##   immeuble occupé à ≥ 50 % : entretenu (hp en hausse) ; occupé à moins de 50 % : pas d'entretien ;
## - T-LOG-07 : aucune écriture de « bad » dans le code (contrôle statique) ; abandon seulement
##   si vide depuis plus de 6 jours et hp < 30 ; un immeuble occupé à hp 25 n'est pas abandonné ;
## - T-OBL-07, variante outil : démolition d'un immeuble occupé : chaque ménage évacué a un état
##   (relogé, hébergé, rue), aucune référence au bâtiment disparu (INV-06), population inchangée
##   (INV-01), cases libérées, événement « expulsion » (évacuation) ;
## - T-OBL-07, variante condamnation : hp forcé sous 10 : évacuation le jour même, démolition
##   6 jours plus tard et jamais avant, événement « demolition » ;
## - événement « logement_degrade » au passage de 60, 40, 20.
##     godot --headless --path . -s res://outils/tests/test_i0404.gd

const HH = preload("res://bench/households.gd")
const CL = preload("res://bench/city_life.gd")

var g
var c
var t := 0.0
var started := false
var ok := 0
var ko := 0
var evs: Array = []
var degr := 0   # événements « logement_degrade » relevés sur tout le test
var mark := 0   # premier identifiant d'événement pas encore lu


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


func _ville() -> void:
	await g._new_game(0, "Usure", 900000.0)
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
	mark = int(g._ev.next_eid)


## Relève les événements publiés depuis le dernier relevé (le bus ne livre aux abonnés que le
## lendemain ; « recents » garde les 4 096 derniers enregistrements).
func _releve() -> void:
	for r in g._ev.recents:
		if int(r.id) >= mark and str(r.kind) in ["expulsion", "demolition", "logement_degrade"]:
			evs.append(r)
			if str(r.kind) == "logement_degrade":
				degr += 1
	mark = int(g._ev.next_eid)


func _nb_res() -> int:
	var n := 0
	for b in g._bld.values():
		n += int(int(b.kind) == g.Z_RES)
	return n


## Un jour de la seule étape d'usure et d'occupation (voir l'appel).
func _usure_seule() -> void:
	g._last_day += 1
	g._daily_wear(1.0)
	_releve()


func _jour() -> void:
	g._clock.run_days(1)
	await frames(2)
	_releve()


## Immeubles d'habitation occupés, triés par nombre de ménages (le plus peuplé d'abord).
func _peuples() -> Array:
	var cnt := {}
	for h in c.hh.n:
		if c.hh.housed(h):
			cnt[int(c.hh.home[h])] = int(cnt.get(int(c.hh.home[h]), 0)) + 1
	var out := []
	for id in cnt:
		if g._bld.has(id) and int(g._bld[id].kind) == g.Z_RES:
			out.append([int(cnt[id]), int(id)])
	out.sort()
	out.reverse()
	return out.map(func(x): return int(x[1]))


## Ménages de l'immeuble id : hid.
func _menages(id: int) -> Array:
	var out := []
	for h in c.hh.n:
		if int(c.hh.home[h]) == id:
			out.append(int(c.hh.hid[h]))
	return out


## Évacués : [sans état défini, références au bâtiment disparu, relogés, hébergés, rue].
func _bilan(hids: Array, id: int) -> Array:
	var sans_etat := 0
	var refs := 0
	var r := [0, 0, 0]
	for hid in hids:
		var h := int(c.hh.index_of_hid.get(hid, -1))
		if h < 0:
			continue   # parti de la ville (rue) : plus de référence
		var s := int(c.hh.hstate[h])
		if int(c.hh.home[h]) == id:
			refs += 1
		if s <= HH.HS_PROC and g._bld.has(int(c.hh.home[h])):
			r[0] += 1
		elif s == HH.HS_HEBERGE and g._bld.has(int(c.hh.home[h])):
			r[1] += 1
		elif s == HH.HS_RUE and int(c.hh.home[h]) == -1:
			r[2] += 1
		else:
			sans_etat += 1
	for i in c.n_pers:
		if int(c._home[i]) == id:
			refs += 1
	return [sans_etat, refs, r[0], r[1], r[2]]


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)

	# --- T-LOG-07, contrôle statique : aucune écriture de « bad ».
	var re := RegEx.new()
	re.compile("(\\.bad\\s*[-+*/]?=[^=])|(\\[\"bad\"\\]\\s*[-+*/]?=[^=])")
	var ecritures := []
	for f in DirAccess.get_files_at("res://bench"):
		if not f.ends_with(".gd"):
			continue
		var txt := FileAccess.get_file_as_string("res://bench/" + f)
		for m in re.search_all(txt):
			ecritures.append(f)
	check("T-LOG-07 : aucune écriture de « bad » dans bench/*.gd (contrôle statique)", ecritures.is_empty(), str(ecritures))

	await _ville()
	var peuples := _peuples()

	# --- Causes d'usure : vide, occupé ≥ 50 %, occupé < 50 %.
	var vide := -1
	var plein := -1
	for id in peuples:
		if plein < 0 and g.occupancy_rate(id) >= 0.6:
			plein = id
	for id in g._bld.keys():
		if int(g._bld[id].kind) == g.Z_RES and c.home_count(int(id)) == 0 and int(g._bld[id].get("occ", 0)) == g.OCC_VACANT:
			vide = int(id)
			break
	if vide < 0:   # sinon : un immeuble vidé (ses ménages relogés ailleurs ou à la rue)
		vide = int(peuples[peuples.size() - 1])
		c.evict(vide)
		await _jour()
	# Correctif de fin de lot L4 : en jours complets, le marché du logement remplit l'immeuble vide
	# (vacance interrompue). L'étape d'usure et d'occupation (city_life._daily_wear, étape 60) est
	# donc appelée seule, jour après jour (_last_day avancé ici puis remis), sans arrivées ni
	# déménagements. Début de vacance ≥ 0 (−1 veut dire « jamais vacant »).
	var jour0: int = g._last_day
	g.set_occupancy(vide, g.OCC_VACANT)
	g._bld[vide].vacant_since = jour0
	for _j in CL.VACANT_GRACE + 1:
		_usure_seule()
	g._bld[vide].hp = 90.0
	g._bld[plein].hp = 80.0
	var hv0 := float(g._bld[vide].hp)
	var hp0 := float(g._bld[plein].hp)
	_usure_seule()
	var dv := hv0 - float(g._bld[vide].hp)
	var dp := float(g._bld[plein].hp) - hp0
	check("usure : immeuble vide depuis plus de 3 jours : − (âge + vacance) par jour",
		c.home_count(vide) == 0 and absf(dv - (CL.WEAR_AGE + CL.WEAR_VACANT)) < 0.2,
		"(%.3f PV ; attendu %.2f, plus criminalité et maladie ; %d habitants)" % [dv, CL.WEAR_AGE + CL.WEAR_VACANT, c.home_count(vide)])
	check("entretien : immeuble occupé à ≥ 50 % : hp en hausse", dp > 0.0 and dp <= CL.REPAIR_PER_DAY + 1e-4, "(+%.3f PV, occupation %.0f %%)" % [dp, g.occupancy_rate(plein) * 100.0])

	# --- T-LOG-07 : abandon seulement si vide depuis plus de 6 jours et hp < 30.
	g._bld[vide].hp = 33.0
	g._bld[vide].vacant_since = g._last_day
	var debut_vac: int = g._last_day
	var occ25 := plein
	g._bld[occ25].hp = 25.0
	var jour_abandon := -1
	var hp_abandon := -1.0
	var occ25_abandonne := false
	for _j in 12:
		_usure_seule()
		if g._bld.has(occ25):
			g._bld[occ25].hp = minf(float(g._bld[occ25].hp), 25.0)
			occ25_abandonne = occ25_abandonne or int(g._bld[occ25].get("occ", 0)) == g.OCC_ABANDONED
		if jour_abandon < 0 and g._bld.has(vide) and int(g._bld[vide].get("occ", 0)) == g.OCC_ABANDONED:
			jour_abandon = g._last_day
			hp_abandon = float(g._bld[vide].hp)
	check("T-LOG-07 : immeuble vide abandonné seulement après plus de 6 jours de vacance et sous hp 30",
		jour_abandon >= 0 and jour_abandon - debut_vac > g.ABANDON_DAYS and hp_abandon < g.HP_ABANDON,
		"(vacant au jour %d, abandonné au jour %d, hp %.1f)" % [debut_vac, jour_abandon, hp_abandon])
	check("T-LOG-07 : immeuble occupé à hp 25 jamais abandonné", not occ25_abandonne)
	# Événement « logement_degrade » : passage sous 60 d'un immeuble non entretenu (vide).
	evs.clear()
	g._bld[vide].hp = 60.01
	_usure_seule()
	var seuils := []
	for r in evs:
		if str(r.kind) == "logement_degrade" and int(r.ids.get("bld", -1)) == vide:
			seuils.append(int(r.vals.get("seuil", -1)))
	check("événement « logement_degrade » au passage sous 60 d'un immeuble vide (un seul)", seuils == [60], str(seuils))
	g._last_day = jour0   # la suite reprend les jours complets de l'horloge
	g._bld[occ25].hp = 60.0

	# --- T-OBL-07, variante outil : démolition d'un immeuble occupé.
	peuples = _peuples()
	var d1: int = peuples[0]
	var hids1 := _menages(d1)
	var pop1: int = c.total()
	var cases1 := []
	var b1: Dictionary = g._bld[d1]
	for z in range(int(b1.z), int(b1.z) + int(b1.d)):
		for x in range(int(b1.x), int(b1.x) + int(b1.w)):
			cases1.append(z * g.N + x)
	_releve()
	evs.clear()
	g._remove_building(d1)
	_releve()
	var bil: Array = _bilan(hids1, d1)
	var libres := true
	for i in cases1:
		libres = libres and int(g._lot[i]) == -1
	var evac := false
	for r in evs:
		evac = evac or (r.kind == "expulsion" and int(r.ids.get("bld", -1)) == d1)
	check("T-OBL-07 (outil) : chaque ménage évacué a un état (relogé, hébergé, rue)", hids1.size() > 0 and int(bil[0]) == 0,
		"(%d ménages : %d relogés, %d hébergés, %d à la rue, %d sans état)" % [hids1.size(), int(bil[2]), int(bil[3]), int(bil[4]), int(bil[0])])
	check("T-OBL-07 (outil) : aucune référence au bâtiment démoli (INV-06) ; cases libérées", int(bil[1]) == 0 and libres, "(%d références)" % int(bil[1]))
	check("T-OBL-07 (outil) : population inchangée et égale à la somme des ménages (INV-01)", c.total() == pop1 and c.total() == c.households_total(),
		"(%d → %d ; ménages %d)" % [pop1, c.total(), c.households_total()])
	check("T-OBL-07 (outil) : événement d'évacuation « expulsion » publié", evac)

	# --- T-OBL-07, variante condamnation.
	peuples = _peuples()
	var d2: int = peuples[0]
	var hids2 := _menages(d2)
	_releve()
	evs.clear()
	g._bld[d2].hp = 5.0
	await _jour()
	var cond_jour := int(g._bld[d2].get("condemned_on", -1)) if g._bld.has(d2) else -1
	var bil2: Array = _bilan(hids2, d2)
	var restes := 0
	for hid in hids2:
		var h := int(c.hh.index_of_hid.get(hid, -1))
		if h >= 0 and int(c.hh.home[h]) == d2:
			restes += 1
	check("T-OBL-07 (condamnation) : condamné et évacué le jour même ; chaque ménage a un état",
		cond_jour >= 0 and restes == 0 and int(bil2[0]) == 0, "(condamné au jour %d ; %d ménages, %d encore dans l'immeuble)" % [cond_jour, hids2.size(), restes])
	var jour_demol := -1
	for _j in 8:
		await _jour()
		if jour_demol < 0 and not g._bld.has(d2):
			jour_demol = g._last_day
	var ev_demol := false
	for r in evs:
		ev_demol = ev_demol or (r.kind == "demolition" and int(r.ids.get("bld", -1)) == d2)
	check("T-OBL-07 (condamnation) : démolition 6 jours après la condamnation, jamais avant ; événement « demolition »",
		jour_demol >= 0 and jour_demol - cond_jour == g.DEMOLISH_DAYS and ev_demol, "(condamné %d, démoli %d)" % [cond_jour, jour_demol])
	bil2 = _bilan(hids2, d2)
	check("T-OBL-07 (condamnation) : après la démolition, aucune référence (INV-06) ; INV-01", int(bil2[1]) == 0 and c.total() == c.households_total())
	check("« logement_degrade » sans avalanche : au plus 3 événements par immeuble d'habitation sur tout le test", degr <= 3 * maxi(1, _nb_res()), "(%d)" % degr)
	check("T-LOG-05 sans écart après les démolitions", c.inv_units().is_empty(), str(c.inv_units().slice(0, 3)))

	print("TEST I-04-04 : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)
