extends SceneTree
## Intervention I-02-04b : chargement déterministe (D-29 A ; décisions D-33 A à D-38 A du
## 13 déc. 2026). Le résultat d'un chargement ne dépend que du fichier, pas de ce qui a été
## joué avant dans la même session.
##
## Arbre en pause pendant les essais, comme T-INT-09 : ni images ni trafic en temps réel (D-37 A ;
## le trafic avance au rythme des images, I-01-07). « État » : la sauvegarde complète sans date
## ni caméra.
## 1. Ville de référence (≈ 4 000 habitants, 8 jours joués), sauvée dans l'emplacement 5.
## 2. Chargement A : horloge calée sur le jour sauvegardé, aucun jour sauté au premier
##    run_days (D-35 A) ; 5 jours d'états.
## 3. Interpellations récentes posées à 0,1 et heure faussée, puis chargement B dans le même
##    processus : interpellations à 0 (D-34 A), heure, compteur d'incidents et répartition des
##    emplois en attente comme au chargement A (D-36 A) ; états identiques jour par jour (D-33 A).
## 4. Une autre ville est jouée (autre carte), puis chargement C : mêmes contrôles qu'en 3.
## Emplacement 5, nettoyé à la fin.
##     godot --headless --path . -s res://outils/tests/test_i0204b.gd

const SLOT := 5
const JOURS := 8

var g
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


func _effacer(slot: int) -> void:
	var dir := DirAccess.open("user://")
	for f in dir.get_files():
		if f.begins_with("ville_%d." % slot):
			dir.remove(f)


func etat() -> String:
	var d: Dictionary = g._save_dict()
	d.erase("date")
	d.erase("camera")
	return JSON.stringify(d)


## Restes de la partie d'avant que le chargement doit remettre (D-34 A, D-36 A).
func restes() -> Dictionary:
	var relief := 0.0
	for v in g._q_relief:
		relief += absf(v)
	return {"relief": relief, "heure": g._hour, "incident": g._dispatch._next if g._dispatch else -1,
		"emplois": g._citizens._day_work_due}


## Première clé de la sauvegarde qui diffère (diagnostic).
func _profond(x, y, chemin: String, out: Array) -> void:
	if out.size() >= 12:
		return
	if x is Dictionary and y is Dictionary:
		for k in x.keys():
			if JSON.stringify(x[k]) != JSON.stringify(y.get(k)):
				_profond(x[k], y.get(k), chemin + "." + str(k), out)
		return
	if x is Array and y is Array and x.size() == y.size():
		for i in x.size():
			if JSON.stringify(x[i]) != JSON.stringify(y[i]):
				_profond(x[i], y[i], chemin + "[" + str(i) + "]", out)
				if out.size() >= 12:
					return
		return
	out.append(chemin + " : " + JSON.stringify(x).left(150) + " / " + JSON.stringify(y).left(150))


func ecart(a: String, b: String) -> String:
	var o := []
	_profond(JSON.parse_string(a), JSON.parse_string(b), "", o)
	for l in o:
		print("SONDE écart ", l)
	var da: Dictionary = JSON.parse_string(a)
	var db: Dictionary = JSON.parse_string(b)
	var cles := []
	for k in da.keys():
		if JSON.stringify(da[k]) != JSON.stringify(db.get(k)):
			cles.append(k)
	return str(cles.slice(0, 8))


func charger_et_jouer() -> Array:
	var okl: bool = await g._load(SLOT)
	g._set_speed(0.0)
	var r := restes()
	var e := [etat()]
	for k in JOURS:
		g._clock.run_days(1)
		e.append(etat())
	return [okl, r, e]


func comparer(nom: String, a: Array, b: Array) -> void:
	var premier := -1
	for k in a.size():
		if a[k] != b[k]:
			premier = k
			break
	check(nom, premier < 0, "(%d jours comparés%s)" % [a.size(), "" if premier < 0 else ", premier écart au jour +%d : %s" % [premier, ecart(a[premier], b[premier])]])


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


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	_effacer(SLOT)

	# 1. Ville de référence.
	await _ville(0, "Chargement", 3000, 4000.0, 10.0, 8)
	var jour_sauve: int = g._day_index()
	var sv: bool = g._save(SLOT)
	check("ville de référence sauvée", sv and g._bld.size() > 100, "(%d bâtiments, %d habitants, jour %d)" % [g._bld.size(), int(g._pop), jour_sauve])

	# 2. Chargement A, arbre en pause.
	paused = true
	var la: bool = await g._load(SLOT)
	g._set_speed(0.0)
	var f := FileAccess.open(g._slot_path(SLOT), FileAccess.READ)
	var fichier: Dictionary = JSON.parse_string(f.get_as_text())
	f.close()
	var jour_fichier := int(fichier.clock.day)
	check("D-35 : horloge calée sur le jour sauvegardé (clock.day), rien en attente",
		la and int(g._last_day) == jour_fichier and jour_fichier == jour_sauve and g._clock.pending() == 0,
		"(_last_day %d, clock.day %d, en attente %d)" % [int(g._last_day), jour_fichier, g._clock.pending()])
	var hist0: int = (g._gestion._hist[0] as Array).size()
	g._clock.run_days(1)
	var hist1: int = (g._gestion._hist[0] as Array).size()
	check("D-35 : aucun jour sauté après le chargement (premier run_days : jour suivant traité, Gestion + 1 relevé)",
		int(g._last_day) == jour_fichier + 1 and hist1 == mini(hist0 + 1, g._gestion.HIST_DAYS) and hist1 != hist0,
		"(jour %d → %d ; relevés %d → %d)" % [jour_fichier, int(g._last_day), hist0, hist1])
	var A: Array = await charger_et_jouer()
	var rA: Dictionary = A[1]
	check("D-34 : interpellations récentes à 0 après le chargement A", A[0] and float(rA.relief) == 0.0, "(%s)" % str(rA))

	# 3. Restes faussés, puis chargement B dans le même processus.
	g._q_relief.fill(0.1)
	g._hour = 3.0
	g._citizens._day_work_due = true
	if g._dispatch:
		g._dispatch._next = 9999
	var B: Array = await charger_et_jouer()
	check("D-34 et D-36 : chargement B, interpellations à 0, heure, compteur d'incidents et emplois en attente comme au chargement A",
		B[0] and str(B[1]) == str(rA), "(A %s / B %s)" % [str(rA), str(B[1])])
	comparer("D-33 : chargement B dans le même processus, états identiques au chargement A jour par jour", A[2], B[2])

	# 4. Une autre ville jouée, puis chargement C.
	await _ville(1, "Autre ville", 1500, 2000.0, 6.0, 3)
	print("TEST autre ville jouée : %d bâtiments, %d habitants" % [g._bld.size(), int(g._pop)])
	paused = true
	var C: Array = await charger_et_jouer()
	check("D-34 et D-36 : chargement C après une autre ville, restes comme au chargement A",
		C[0] and str(C[1]) == str(rA), "(A %s / C %s)" % [str(rA), str(C[1])])
	comparer("D-33 : chargement C après une autre ville, états identiques au chargement A jour par jour", A[2], C[2])

	paused = false
	_effacer(SLOT)
	print("TEST I-02-04b : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)


func _process(dt: float) -> bool:
	t += dt
	if not started and g != null and g._booted:
		started = true
		_run()
	return t > 1500.0
