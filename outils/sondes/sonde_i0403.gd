extends SceneTree
## Sonde I-04-03 (pas un test) : population, déménagements par motif, demande résidentielle,
## facteurs de tension, effort médian, baux sociaux au-dessus du plafond.
const HH = preload("res://bench/households.gd")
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
	for k in 2:
		await process_frame
	var c = g._citizens
	for j in 16:
		var t0 := Time.get_ticks_usec()
		g._clock.run_days(1)
		var us := Time.get_ticks_usec() - t0
		for k in 2:
			await process_frame
		var mn := 9.0
		var mx := 0.0
		var sm := 0.0
		for q in g._land_m.size():
			mn = minf(mn, g._land_m[q])
			mx = maxf(mx, g._land_m[q])
			sm += g._land_m[q]
		var soc_over := 0
		for h in c.hh.n:
			var b = g._bld.get(int(c.hh.home[h]))
			if b != null and bool(b.get("soc", false)) and c.hh.housed(h) and not HH.social_eligible(float(c.hh.income[h]), c._uc(h)):
				soc_over += 1
		print("SONDE jour %d : pop %d, ménages %d, effort médian %.3f, motifs %s, demande RES %.2f (en recherche %d, vacants %d), tension m %.3f..%.3f (moy %.3f), sociaux au-dessus du plafond %d, états %s, jour %d ms" % [
			c.today(), c.total(), c.hh.n, c.hh.median_effort, str(c.moved_motifs), float(g._demand[g.Z_RES]), c.seekers, c.vacant_units, mn, mx, sm / g._land_m.size(), soc_over, str(c.hh.by_state), us / 1000])
	quit(0)
