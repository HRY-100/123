extends SceneTree
## Sonde I-05-02 : élèves (agents) affectés à une école, par jour, dans la ville de test.
var g
var t := 0.0
var started := false

func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)

func _process(d: float) -> bool:
	t += d
	if not started and t > 1.0:
		started = true
		_run()
	return false

func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await g._new_game(0, "Sonde", 900000.0)
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	var c = g._citizens
	for k in 5:
		g._clock.run_days(1)
		await process_frame
		var enf := 0
		var aff := 0
		for i in c.count:
			if int(c._age[i]) == 0:
				enf += 1
				aff += int(int(c._work[i]) >= 0)
		var places := 0
		for id in c._school_ids:
			places += c._slots(id)
		print("SONDE jour %d agents %d enfants %d à l'école %d écoles %d places %d" % [c.today(), c.count, enf, aff, c._school_ids.size(), places])
	quit(0)
