extends SceneTree
## Intervention I-04-01 : logements typés et baux (09 §7 ; 05_03 §C.1, §C.3, §C.5, §L ;
## décisions D-92 A à D-98 A).
##
## - T-LOG-05 : chaque jour, chaque ménage occupe exactement un logement de son bâtiment ; les
##   comptes de logements occupés par (bâtiment, type) égalent la somme des poids ; aucun
##   (bâtiment, type) n'a plus de ménages que de logements (inv_units vide) ;
## - T-LOG-06 : le loyer d'un bail ne change qu'à la révision mensuelle (ou à un nouveau bail),
##   de 3 % au plus (1 % en logement social, sauf baisse au loyer social : D-96 A) ;
## - T-LOG-11 : capacité en personnes par génération à ± 10 % de l'ancienne (6 par étage et case) ;
## - T-LOG-12 : sauvegarde et rechargement : mêmes types, loyers, jours de bail, hp et états ;
## - T-LOG-13 : ville_3 (format 10) se charge ; migration étape 7 annoncée ; population inchangée.
##     godot --headless --path . -s res://outils/tests/test_i0401.gd

const HH = preload("res://bench/households.gd")
const SaveMigrations = preload("res://bench/save_migrations.gd")
const FIXTURES := "res://outils/tests/sauvegardes_v10/"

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


func _effacer(s: int) -> void:
	var dir := DirAccess.open("user://")
	for fname in dir.get_files():
		if fname.begins_with("ville_%d." % s):
			dir.remove(fname)


func _copier_fixture(nom: String, s: int) -> void:
	_effacer(s)
	var f := FileAccess.open("user://ville_%d.json" % s, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(FIXTURES + nom))
	f.close()


func _process(delta: float) -> bool:
	t += delta
	if not started and t > 1.0:
		started = true
		_run()
	return false


func _ville() -> void:
	await g._new_game(0, "Logements", 900000.0)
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


## Baux par hid : [bâtiment, type, loyer, jour du bail, social].
func _baux() -> Dictionary:
	var out := {}
	for h in c.hh.n:
		var b = g._bld.get(int(c.hh.home[h]))
		out[int(c.hh.hid[h])] = [int(c.hh.home[h]), int(c.hh.unit[h]), float(c.hh.rent[h]), int(c.hh.lease_day[h]),
			b != null and bool(b.get("soc", false))]
	return out


## T-LOG-05 pour le jour courant : renvoie le nombre d'écarts (inv_units + ménages sans logement).
func _ecarts_log05() -> Array:
	var e: Array = c.inv_units()
	for h in c.hh.n:
		if int(c.hh.unit[h]) < 0 or int(c.hh.unit[h]) > 2 or not g._bld.has(int(c.hh.home[h])):
			e.append(["sans_logement", int(c.hh.hid[h])])
	return e


func _etat_bat() -> String:
	var ids: Array = g._bld.keys()
	ids.sort()
	var s := ""
	for id in ids:
		var b: Dictionary = g._bld[id]
		s += "%d:%d:%d;" % [int(id), int(round(float(b.get("hp", 100.0)) * 100.0)), int(b.get("occ", 0))]
	return s


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)

	# --- T-LOG-11 : capacité par génération (géométrie des bâtiments résidentiels de la ville).
	await _ville()
	var anc := [0, 0, 0]
	var nouv := [0, 0, 0]
	var types_ok := true
	for b in g._bld.values():
		if int(b.kind) != g.Z_RES:
			continue
		for gen in 3:
			var copie: Dictionary = b.duplicate()
			copie.dens = gen
			anc[gen] += int(copie.floors) * int(copie.w) * int(copie.d) * HH.PERSONS_PER_CELL
			nouv[gen] += HH.persons_capacity(copie)
			var u: PackedInt32Array = HH.units_of(copie)
			types_ok = types_ok and u.size() == 3 and int(u[0]) >= 0 and int(u[1]) >= 0 and int(u[2]) >= 0
	for gen in 3:
		var r := float(nouv[gen]) / maxf(1.0, float(anc[gen]))
		check("T-LOG-11 : capacité de la génération %d à ± 10 %% de l'ancienne" % (gen + 1), anc[gen] > 0 and absf(r - 1.0) <= 0.10,
			"(%d personnes ; %d avant ; %+.1f %%)" % [nouv[gen], anc[gen], (r - 1.0) * 100.0])
	check("T-LOG-11 : logements par type calculés pour chaque bâtiment", types_ok)

	# --- T-LOG-05 et T-LOG-06 : 35 jours (au moins une fin de mois).
	var ecarts := 0
	var premier: Array = []
	var hors_revision := 0
	var trop := 0
	var revisions := 0
	var detail_trop := ""
	var avant := _baux()
	var jours_fin := 0
	for _j in 35:
		g._clock.run_days(1)
		await frames(2)
		# run_days(1) fait les étapes du jour où l'horloge entre (convention de sim_clock) : la
		# fin de mois éventuelle est celle de ce jour-là (correctif de fin de lot L4).
		var fin: bool = g._clock.is_month_end(c.today())
		var e := _ecarts_log05()
		if not e.is_empty():
			ecarts += e.size()
			if premier.is_empty():
				premier = e.slice(0, 3)
		var apres := _baux()
		if fin:
			jours_fin += 1
		for hid in apres:
			if not avant.has(hid):
				continue
			var a: Array = avant[hid]
			var p: Array = apres[hid]
			# Un nouveau bail (déménagement, ménage détaché) : le loyer repart du marché.
			if int(p[3]) != int(a[3]) or int(p[0]) != int(a[0]) or int(p[1]) != int(a[1]):
				continue
			if absf(float(p[2]) - float(a[2])) <= 1e-6:
				continue
			if not fin:
				hors_revision += 1
				continue
			revisions += 1
			var pas: float = HH.LEASE_STEP_SOCIAL if bool(p[4]) else HH.LEASE_STEP
			var baisse_sociale: bool = bool(p[4]) and float(p[2]) < float(a[2])
			if not baisse_sociale and absf(float(p[2]) / maxf(0.01, float(a[2])) - 1.0) > pas + 1e-6:
				trop += 1
				if detail_trop == "":
					detail_trop = " ; ex. %.2f → %.2f" % [float(a[2]), float(p[2])]
		avant = apres
	check("T-LOG-05 : chaque jour, chaque ménage occupe un logement ; comptes égaux aux poids ; aucun type débordé",
		ecarts == 0, "(%d écarts sur 35 jours %s)" % [ecarts, str(premier)])
	check("T-LOG-06 : le loyer d'un bail ne change pas en dehors de la révision mensuelle", hors_revision == 0, "(%d changements)" % hors_revision)
	check("T-LOG-06 : révision mensuelle de 3 %% au plus (1 %% en social)", jours_fin >= 1 and revisions > 0 and trop == 0,
		"(%d fins de mois, %d baux révisés, %d au-delà%s)" % [jours_fin, revisions, trop, detail_trop])

	# --- T-LOG-12 : sauvegarde et rechargement.
	var baux1 := str(_baux())
	var bat1 := _etat_bat()
	var occ1 := _occ()
	var sv: bool = g._save(4)
	var l1: bool = await g._load(4)
	await frames(2)
	c = g._citizens
	var baux2 := str(_baux())
	var bat2 := _etat_bat()
	check("T-LOG-12 : rechargement : mêmes logements, types, loyers et jours de bail", sv and l1 and baux1 == baux2,
		"(%d / %d caractères)" % [baux1.length(), baux2.length()])
	check("T-LOG-12 : rechargement : mêmes hp et états des bâtiments", bat1 == bat2)
	check("T-LOG-12 : rechargement : mêmes comptes de logements occupés", occ1 == _occ())
	check("T-LOG-12 : après rechargement, T-LOG-05 sans écart", _ecarts_log05().is_empty())

	# --- T-LOG-13 : ville_3 (format 10) : migration jusqu'à l'étape 7.
	var src: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURES + "ville_3.json"))
	var rep: Array = SaveMigrations.migrate(src.duplicate(true), g._save_ctx()).report
	var etape7 := ""
	for ligne in rep:
		if str(ligne).find("étape 7") >= 0:
			etape7 = str(ligne)
	check("T-LOG-13 : la migration annonce l'étape 7 (logements par type)", etape7 != "", "(%s)" % etape7.substr(0, 140))
	_copier_fixture("ville_3.json", 4)
	var l3: bool = await g._load(4)
	await frames(2)
	c = g._citizens
	var pop_chargee: int = c.total()
	var tous_loges := true
	for h in c.hh.n:
		tous_loges = tous_loges and int(c.hh.unit[h]) >= 0 and int(c.hh.unit[h]) <= 2 and float(c.hh.rent[h]) > 0.0 and int(c.hh.lease_day[h]) >= 0
	check("T-LOG-13 : ville_3 se charge ; chaque ménage a un type, un loyer et un jour de bail", l3 and c.hh.n > 0 and tous_loges,
		"(%d ménages)" % c.hh.n)
	# Les copies sans logement du bon type sont relogées au premier jour (D-97 A) : la population
	# ne change pas au chargement.
	var l4: bool = await g._load(4)
	await frames(2)
	c = g._citizens
	check("T-LOG-13 : population inchangée d'un chargement à l'autre, et égale à la somme des ménages",
		l4 and c.total() == pop_chargee and pop_chargee == c.households_total(), "(%d ; %d)" % [pop_chargee, c.total()])
	_effacer(4)

	print("TEST I-04-01 : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)


## Comptes de logements occupés, triés par bâtiment (l'ordre du dictionnaire change au chargement).
func _occ() -> String:
	var ids: Array = c._unit_occ.keys()
	ids.sort()
	var s := ""
	for id in ids:
		var o: PackedInt32Array = c._unit_occ[id]
		if int(o[0]) + int(o[1]) + int(o[2]) > 0:
			s += "%d:%d,%d,%d;" % [int(id), int(o[0]), int(o[1]), int(o[2])]
	return s
