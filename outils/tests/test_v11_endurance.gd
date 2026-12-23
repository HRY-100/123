extends SceneTree
## Intervention I-09-02 : T-SIM-10 (endurance) : P parties de J jours enchaînées dans le même
## processus ; la mémoire statique mesurée à la fin de chaque partie ne croît pas continûment
## (dernière ≤ première × 1,15, et pas de hausse à chaque partie). Par défaut ici 3 × 120 jours ;
## mesure complète sur le PC : -- parties=10 jours=360.
##     godot --headless --path . -s res://outils/tests/test_v11_endurance.gd -- parties=10 jours=360

var g
var t := 0.0
var started := false
var ok := 0
var ko := 0
var n_games := 3
var n_days := 120


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := str(a).split("=")
		if kv.size() == 2 and kv[0] == "parties":
			n_games = maxi(2, int(kv[1]))
		elif kv.size() == 2 and kv[0] == "jours":
			n_days = maxi(30, int(kv[1]))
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
	if not started and g != null and g._booted and t > 1.0:
		started = true
		_run()
	return false


func _run() -> void:
	var mem := []
	for p in n_games:
		seed(500 + p)
		g._ui._close_menu()
		g._set_speed(0.0)
		await frames(2)
		await g._new_game(0, "Endurance %d" % p, 900000.0)
		g._diag._auto_city()
		for i in 3000:
			g._spawn_one()
		for b in g._bld.values():
			b.build = 0.0
		g._settle_demand = 4000.0
		g._compute_effects()
		g._compute_stats()
		for d in n_days:
			g._clock.run_days(1)
			await frames(1)
		await frames(5)
		mem.append(OS.get_static_memory_usage())
		print("MESURE T-SIM-10 partie %d : %d habitants, mémoire %.1f Mo" % [p, g._pop, float(mem[-1]) / 1048576.0])
	var rising := true
	for k in range(1, mem.size()):
		rising = rising and int(mem[k]) > int(mem[k - 1])
	check("T-SIM-10 : %d parties de %d jours : mémoire sans croissance continue" % [n_games, n_days],
		float(mem[-1]) <= float(mem[0]) * 1.15 and not (rising and mem.size() >= 3),
		"(%.1f → %.1f Mo)" % [float(mem[0]) / 1048576.0, float(mem[-1]) / 1048576.0])
	print("TEST v11 endurance : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)
