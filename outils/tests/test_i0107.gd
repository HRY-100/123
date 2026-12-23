extends SceneTree
## Intervention I-01-07 : générateurs aléatoires par système, semés depuis la graine de la
## partie (P7-D3). T-INT-09 (partie simulée seule) : deux parties de même graine et mêmes
## actions donnent le même état après 30 jours.
##   Ce script : registre, branchement des modules, et deux constats dans un même processus
##     (A : rechargement puis 30 jours sans image ; B : avec 5 images par jour).
##   Critère T-INT-09 : une partie par processus (determinisme_30j.gd, emplacement 6 écrit
##     ici) et compare_determinisme.py.
## godot --headless --path . -s res://outils/tests/test_i0107.gd
## Doit finir par « TEST i0107 : N réussis, 0 échecs ». Utilise les emplacements 6, 8 et 9.
const VilleRef = preload("res://outils/tests/ville_ref.gd")
const Inv = preload("res://outils/tests/invariants.gd")
const RegistryScript = preload("res://bench/registry.gd")
const JOURS := 30

var g
var t := 0.0
var step := 0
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


## État complet de la partie : la sauvegarde elle-même (sans la date système ni la caméra).
func etat() -> Dictionary:
	g._save(9)
	var f := FileAccess.open(g._slot_path(9), FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	f.close()
	d.erase("date")
	d.erase("camera")
	return d


## Clés de premier niveau qui diffèrent entre deux états.
func ecarts(a: Dictionary, b: Dictionary) -> Array:
	var out := []
	for k in a.keys():
		if not b.has(k) or JSON.stringify(a[k]) != JSON.stringify(b[k]):
			out.append(k)
	for k in b.keys():
		if not a.has(k):
			out.append(k)
	return out


## Détail des écarts sur les bâtiments : champ → nombre de bâtiments touchés.
func detail_bat(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := {}
	var la: Array = a.buildings
	var lb: Array = b.buildings
	if la.size() != lb.size():
		return {"nombre": "%d / %d" % [la.size(), lb.size()]}
	for i in la.size():
		for k in la[i].keys():
			if JSON.stringify(la[i][k]) != JSON.stringify(lb[i].get(k)):
				out[k] = int(out.get(k, 0)) + 1
	return out


func resume(d: Dictionary) -> String:
	return "argent %.2f, habitants %s, bâtiments %d" % [float(d.money), str(d.get("pop")), d.buildings.size()]


## Charge l'emplacement 8, puis 30 jours ; « images » : images entre deux jours (0 = arbre en pause).
func partie(images: int) -> Array:
	g._set_speed(0.0)
	paused = images == 0   # volet A : aucune image ne tourne, ni pendant le chargement ni après
	var okl: bool = await g._load(8)
	await frames(2)
	g._set_speed(0.0)
	g._clock.flush()
	g._registry.set_game_seed(int(g._map_seed))   # même point de départ des générateurs
	var d0 := etat()
	for k in JOURS:
		g._clock.run_days(1)
		if images > 0:
			await frames(images)
	var d1 := etat()
	paused = false
	return [okl, d0, d1]


func _run() -> void:
	# --- 1. Registre : générateurs ---
	var r = RegistryScript.new()
	r.set_game_seed(77)
	var a1 := [r.rng("economie").randi(), r.rng("economie").randi()]
	var r2 = RegistryScript.new()
	r2.set_game_seed(77)
	var a2 := [r2.rng("economie").randi(), r2.rng("economie").randi()]
	check("même graine, même système → même suite", a1 == a2, str(a1))
	var autre: int = r2.rng("climat").randi()
	r2.set_game_seed(78)
	var a3: int = r2.rng("economie").randi()
	check("autre système ou autre graine → autre suite", autre != a1[0] and a3 != a1[0], "(%d, %d, %d)" % [a1[0], autre, a3])
	var ref: RandomNumberGenerator = r.rng("missions")
	r.set_game_seed(77)
	var x1 := ref.randi()
	r.set_game_seed(77)
	check("set_game_seed ressème sur place (la référence gardée reste valable)", ref == r.rng("missions") and ref.randi() == x1)
	var st: Dictionary = r.rng_states()
	var v1: int = r.rng("economie").randi()
	r.load_rng_states(st)
	check("états des générateurs : texte relu → même tirage suivant", r.rng("economie").randi() == v1 and typeof(st.economie) == TYPE_STRING)

	# --- 2. Ville de référence, sauvegardée une fois ---
	await VilleRef.build(g)
	await frames(60)
	g._set_speed(0.0)
	g._save(8)
	g._save(6)   # point de départ de determinisme_30j.gd (une partie par processus)
	var mods := {"habitants": g._citizens._rng, "emploi": g._citizens._rng_emploi, "mobilité": g._citizens._rng_mob,
		"économie": g._economy._rng, "secours": g._dispatch._rng, "missions": g._missions._rng,
		"flotte": g._fleet._rng}
	# I-07-04 (D-211) : le climat ne tire plus sur un générateur ; climate.gd hache (graine, jour).
	var noms := {"habitants": "demographie", "emploi": "emploi", "mobilité": "mobilite", "économie": "economie",
		"secours": "secours", "missions": "missions", "flotte": "flotte"}
	var faux := []
	for k in mods:
		if mods[k] != g._registry.rng(noms[k]):
			faux.append(k)
	check("chaque module tire sur le générateur de son système, donné par le registre", faux.is_empty(), str(faux))
	check("générateurs de la ville distincts du générateur du rendu", g._rng_croissance != g._rng and g._rng_evenements != g._rng and g._rng_logement != g._rng)

	# --- 3. Volet A : deux parties identiques, sans image ---
	var pa: Array = await partie(0)
	var pb: Array = await partie(0)
	check("volet A : chargements réussis", pa[0] and pb[0])
	# Deux chargements dans le même processus : des valeurs non sauvegardées (reprises de la
	# partie d'avant) entrent dans le calcul de la satisfaction au chargement. Constat pour
	# I-01-08 ; le critère T-INT-09 se vérifie avec une partie par processus
	# (determinisme_30j.gd + compare_determinisme.py).
	var e0 := ecarts(pa[1], pb[1])
	print("TEST constat : rechargement dans le même processus, état de départ : %s %s" % ["identique" if e0.is_empty() else str(e0), str(detail_bat(pa[1], pb[1])) if e0.has("buildings") else ""])
	var e1 := ecarts(pa[2], pb[2])
	print("TEST constat : rechargement dans le même processus, après %d jours : %s %s | %s | %s" % [JOURS, "identique" if e1.is_empty() else str(e1), str(detail_bat(pa[2], pb[2])) if e1.has("buildings") else "", resume(pa[2]), resume(pb[2])])
	check("volet A : la partie a bien évolué en %d jours" % JOURS, not ecarts(pa[1], pa[2]).is_empty(), str(ecarts(pa[1], pa[2]).slice(0, 6)))

	# --- 4. Volet B (information) : avec 5 images par jour ---
	var pc: Array = await partie(5)
	var pd: Array = await partie(5)
	var e2 := ecarts(pc[2], pd[2])
	print("TEST constat : volet B (5 images par jour), clés différentes après %d jours : %s" % [JOURS, str(e2)])
	print("TEST constat : volet B : %s | %s" % [resume(pc[2]), resume(pd[2])])

	check("invariants actifs à la fin", Inv.check_all(g).is_empty(), str(Inv.check_all(g).slice(0, 3)))
	print("TEST i0107 : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)


func _process(d: float) -> bool:
	t += d
	if step == 0 and g != null and g._booted:
		step = 1
		_run()
	return t > 1500.0
