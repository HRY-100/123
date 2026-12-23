extends SceneTree
## Sonde I-04-02 (pas un test) : états du parcours chaque jour ; un ménage forcé en dette suit
## Difficulté → Impayé → Procédure → expulsion ; sans-abri dérivés.
const HH = preload("res://bench/households.gd")
var g
var t := 0.0
var started := false
var evs: Array = []

func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)

func _process(delta: float) -> bool:
	t += delta
	if not started and t > 1.0:
		started = true
		_run()
	return false

func _ligne(c, j) -> void:
	var hc: Vector2i = c.homeless_counts()
	print("SONDE jour %d : pop %d, ménages %d, états %s, rue %d, hébergés %d, aidés %d (%.0f €/mois), effort médian %.3f, _homeless %d, _street %d, T-LOG-05 %d" % [
		j, c.total(), c.hh.n, str(c.hh.by_state), hc.x, hc.y, c.hh.housing_aid_n, c.hh.housing_aid_m, c.hh.median_effort, int(g._homeless), int(g._street), c.inv_units().size()])

func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	for k in 2:
		await process_frame
	await g._new_game(0, "sonde", 900000.0)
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
	for k in 2:
		await process_frame
	var c = g._citizens
	g._ev.subscribe("*", 99, func(r): if r.kind in ["menage_en_difficulte", "expulsion_locative", "sans_abri"]: evs.append(r))
	# Ménage forcé : poids 1, logé, Normal.
	var hid := -1
	for h in c.hh.n:
		if int(c.hh.weight[h]) == 1 and c.hh.housed(h) and float(c.hh.rent[h]) > 0.0:
			hid = int(c.hh.hid[h])
			break
	print("SONDE ménage forcé hid %d" % hid)
	for j in 40:
		var h: int = int(c.hh.index_of_hid.get(hid, -1))
		if h >= 0 and c.hh.housed(h):
			c.hh.debt[h] = 4.0 * float(c.hh.rent[h])
		g._clock.run_days(1)
		for k in 2:
			await process_frame
		h = int(c.hh.index_of_hid.get(hid, -1))
		if h >= 0:
			print("SONDE   forcé jour %d : état %s depuis %d, bâtiment %d, arriérés %d" % [c.today(), HH.HS_NAMES[int(c.hh.hstate[h])], int(c.hh.state_since[h]), int(c.hh.home[h]), int(c.hh.arrears[h])])
		if j % 5 == 0:
			_ligne(c, c.today())
	for r in evs.slice(0, 12):
		print("SONDE événement %s %s %s" % [r.kind, str(r.ids), str(r.vals)])
	print("SONDE événements : %d" % evs.size())
	# Sauvegarde et rechargement : états identiques.
	var avant := str(c.hh.hstate.slice(0, c.hh.n)) + str(c.homeless_counts())
	g._save(4)
	await g._load(4)
	for k in 2:
		await process_frame
	c = g._citizens
	var apres := str(c.hh.hstate.slice(0, c.hh.n)) + str(c.homeless_counts())
	print("SONDE rechargement : états identiques %s" % str(avant == apres))
	quit(0)
