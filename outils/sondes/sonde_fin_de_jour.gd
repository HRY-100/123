extends SceneTree
## Sonde de mesure L3 (pas un test) : coût des étapes quotidiennes dans la ville de test_audit
## (6 000 arrivées), d'abord au premier jour (rattrapage des embauches), puis en régime établi
## après 30 jours. Chaque étape est chronométrée seule ; recrutement et captation à part.
var g

func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)

var t := 0.0
var started := false
func _process(delta: float) -> bool:
	t += delta
	if not started and t > 1.0:
		started = true
		_run()
	return false


func _mesure(label: String) -> void:
	var c = g._citizens
	print("SONDE %s : jour %d, agents %d, actifs %d, employés %d, entreprises %d" % [label, c.today(), c.count, c.adults, c.employed, g._economy.firms.size()])
	var tot := 0
	for s in g._clock._steps:
		if bool(s[4]):
			continue
		var t0 := Time.get_ticks_usec()
		g._clock._call(g._last_day, str(s[2]), s[3], int(s[0]))
		var us := Time.get_ticks_usec() - t0
		tot += us
		print("SONDE %s   étape %d %s : %.2f ms" % [label, int(s[0]), str(s[2]), us / 1000.0])
	print("SONDE %s   total des étapes : %.2f ms" % [label, tot / 1000.0])
	var e = g._economy
	var t1 := Time.get_ticks_usec()
	e._recruit()
	print("SONDE %s   _recruit seul : %.2f ms" % [label, (Time.get_ticks_usec() - t1) / 1000.0])
	t1 = Time.get_ticks_usec()
	e._capture()
	print("SONDE %s   _capture seul : %.2f ms" % [label, (Time.get_ticks_usec() - t1) / 1000.0])
	t1 = Time.get_ticks_usec()
	g._end_of_day()
	print("SONDE %s   _end_of_day (comme test_audit) : %.2f ms" % [label, (Time.get_ticks_usec() - t1) / 1000.0])


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	for k in 2:
		await process_frame
	await g._new_game(0, "Audit", 9000000.0)
	g._diag._auto_city()
	for i in 6000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 1e9
	g._compute_effects()
	g._compute_stats()
	await process_frame
	_mesure("J1")
	for d in 30:
		g._clock.run_days(1)
		await process_frame
	_mesure("J31")
	g._clock.run_days(1)
	await process_frame
	_mesure("J32")
	print("SONDE FIN")
	quit()
