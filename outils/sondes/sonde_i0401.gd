extends SceneTree
## Sonde I-04-01 (pas un test) : capacité par génération (ancienne et nouvelle), logements par
## type, T-LOG-05 chaque jour, effort médian, débordements, baux.
var g
var t := 0.0
var started := false

func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)

func _process(delta: float) -> bool:
	t += delta
	if not started and t > 1.0:
		started = true
		_run()
	return false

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
	await process_frame
	var c = g._citizens
	var H = c.hh
	var anc := [0, 0, 0]
	var nouv := [0, 0, 0]
	var units := [0, 0, 0]
	for b in g._bld.values():
		if int(b.kind) != g.Z_RES:
			continue
		var gen := clampi(int(b.get("dens", 1)), 0, 2)
		anc[gen] += int(b.floors) * int(b.w) * int(b.d) * 6
		nouv[gen] += H.persons_capacity(b)
		var u = H.units_of(b)
		for k in 3:
			units[k] += int(u[k])
	print("SONDE capacité par génération : ancienne %s ; nouvelle %s ; logements par type %s" % [str(anc), str(nouv), str(units)])
	for d in 12:
		g._clock.run_days(1)
		await process_frame
		var inv: Array = c.inv_units()
		print("SONDE jour %d : pop %d, ménages %d, logement %d, effort médian %.3f, part > 0,33 %.3f, débordements %d, relogés %d, écarts T-LOG-05 %d %s" % [c.today(), c.total(), H.n, g._housing,
			H.median_effort, H.high_effort_share, c.unit_overflow, c.overflow_moved, inv.size(), str(inv.slice(0, 3))])
	print("SONDE FIN")
	quit()
