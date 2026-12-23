extends SceneTree
## Intervention I-01-10 : instantané du trafic (constat A9, 05_05 T-MOB-12).
##
## Le trafic tourne dans un fil séparé ; dispatch ne lit plus que la copie publiée
## (city_sim.snapshot). Contrôles : copie publiée et cohérente, mise à jour pendant que le
## trafic roule, 1 000 tirages d'accident pendant que le fil de calcul travaille, chaque
## accident sur une rue (ni autoroute, ni case vide), copie oubliée au changement de réseau.
## La partie statique (aucune lecture de _v_on ni _v_seg dans dispatch.gd) est la règle C-06
## de controle_code.py. Emplacement 4, nettoyé à la fin.
##     godot --headless --path . -s res://outils/tests/test_i0110.gd

const FIXTURES := "res://outils/tests/sauvegardes_v10/"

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


func _effacer(s: int) -> void:
	var dir := DirAccess.open("user://")
	for fname in dir.get_files():
		if fname.begins_with("ville_%d." % s):
			dir.remove(fname)


func _roulantes(cells: PackedInt32Array) -> int:
	var n := 0
	for c in cells:
		if c >= 0:
			n += 1
	return n


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	_effacer(4)
	var f := FileAccess.open("user://ville_4.json", FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(FIXTURES + "ville_6.json"))
	f.close()
	var l: bool = await g._load(4)
	var sim = g._sim
	var dp = g._dispatch
	check("ville de référence chargée, trafic en mode trajets", l and sim != null and sim.trip_mode and dp != null)

	# --- La copie est publiée pendant que le trafic roule.
	g._set_speed(4.0)
	var attente := 0.0
	while _roulantes(sim.snapshot.cells) == 0 and attente < 40.0:
		await create_timer(0.5).timeout
		attente += 0.5
	var s1: Dictionary = sim.snapshot
	var r1 := _roulantes(s1.cells)
	check("instantané publié : des voitures en circulation", r1 > 0 and int(s1.on_road) > 0,
		"(%d emplacements, %d voitures roulantes, on_road %d, %.0f %% à l'arrêt, après %.1f s)" % [s1.cells.size(), r1, int(s1.on_road), float(s1.stopped) * 100.0, attente])
	var dans_reseau := true
	for c in s1.cells:
		if c >= g.N * g.N:
			dans_reseau = false
	check("instantané cohérent : une case par emplacement de véhicule, toutes sur la carte",
		s1.cells.size() == sim._v_on.size() and dans_reseau and s1.has("stopped") and s1.has("avg_speed"))
	await create_timer(2.0).timeout
	var s2: Dictionary = sim.snapshot
	check("instantané renouvelé pendant que le trafic roule (nouvelle copie, l'ancienne intacte)",
		not is_same(s1, s2) and _roulantes(s1.cells) == r1)

	# --- T-MOB-12 : 1 000 tirages d'accident, le fil de calcul travaillant entre-temps.
	var tirages := 0
	var crees := 0
	var hors_rue := 0
	var n0: int = dp.incidents.size()
	for k in 1000:
		var avant: int = dp.incidents.size()
		dp._new_accident()
		tirages += 1
		if dp.incidents.size() > avant:
			crees += 1
			var inc: Dictionary = dp.incidents[dp.incidents.size() - 1]
			var cell := int(inc.cell)
			if int(inc.type) != dp.T_ACC or cell < 0 or cell >= g.N * g.N or g._road[cell] == 0 or g._road[cell] == g.R_HIGHWAY:
				hors_rue += 1
			# Retiré aussitôt : la rue redevient libre pour les tirages suivants.
			dp.incidents.pop_back()
			if g._fleet:
				g._fleet.remove_wreck(int(inc.id))
		if k % 25 == 24:
			await process_frame   # le trafic calcule et publie entre deux séries
	g._set_speed(0.0)
	check("T-MOB-12 : 1 000 tirages d'accident pendant que le trafic roule, sans erreur",
		tirages == 1000 and crees > 0, "(%d accidents créés ; incidents ouverts %d → %d, ceux du jeu compris)" % [crees, n0, dp.incidents.size()])
	check("T-MOB-12 : chaque accident sur une rue (ni case vide, ni autoroute)", hors_rue == 0, "(%d hors rue)" % hors_rue)

	# --- Changement de réseau : l'instantané de l'ancien réseau est oublié.
	await frames(5)
	sim._setup_agents(sim.agents)
	check("nouveau réseau ou nouveaux agents : instantané vidé", sim.snapshot.cells.is_empty() and int(sim.snapshot.on_road) == 0)
	var vide_avant: int = dp.incidents.size()
	dp._new_accident()
	check("instantané vide : aucun accident, aucune erreur", dp.incidents.size() == vide_avant)

	_effacer(4)
	print("TEST I-01-10 : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)


func _process(delta: float) -> bool:
	t += delta
	if not started and t > 0.5:
		started = true
		_run()
	return false
