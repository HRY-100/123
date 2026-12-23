extends SceneTree
## Sonde I-02-04c (copie seulement) : où part le temps du traitement démographique quotidien.
## Demande, dans la copie, des chronomètres dans demography.gd (prof, profn, _pt) autour du
## relevé, du traitement de chaque ménage, des décès, passages d'âge, naissances, transitions,
## départs du foyer, mises en couple et séparations.
var g
var c
var d
var t := 0.0
var started := false

func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)

func frames(n: int) -> void:
	for k in n:
		await process_frame

func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	await g._new_game(0, "Coût", 900000.0)
	c = g._citizens
	d = g._demography
	c.indiv_max = 10000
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
	for k in 3:
		g._clock.run_days(1)
		await frames(2)
	d.prof.clear()
	d.profn.clear()
	var cout := 0
	var maxj := 0
	for k in 12:
		g._clock.run_days(1)
		await frames(2)
		cout += d.cost_us
		maxj = maxi(maxj, d.cost_us)
	var pop: int = c.total()
	print("SONDE %d personnes, %d ménages, %d agents" % [pop, c.hh.n, c.count])
	print("SONDE total %.2f ms par jour en moyenne, %.2f ms au plus, soit %.2f ms à 10 000" % [cout / 12000.0, maxj / 1000.0, cout / 12000.0 * 10000.0 / pop])
	var ks: Array = d.prof.keys()
	ks.sort()
	for k in ks:
		print("SONDE %-14s %8.3f ms par jour  %6d appels  %8.1f µs par appel" % [k, d.prof[k] / 12000.0, d.profn[k], float(d.prof[k]) / maxf(1.0, float(d.profn[k]))])
	quit()

func _process(dt: float) -> bool:
	t += dt
	if not started and g != null and g._booted:
		started = true
		_run()
	return t > 900.0
