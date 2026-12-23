extends SceneTree
## Sonde de fin de lot L4 (pas un test) : coût des parties de l'étape « ménages ».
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


func _t(label: String, f: Callable) -> void:
	var t0 := Time.get_ticks_usec()
	f.call()
	print("SONDE   %s : %.2f ms" % [label, (Time.get_ticks_usec() - t0) / 1000.0])


func _mesure(label: String) -> void:
	var c = g._citizens
	print("SONDE %s : jour %d, ménages %d" % [label, c.today(), c.hh.n])
	_t("_housing_market_day", func(): c._housing_market_day())
	_t("hh.compute", func(): c.hh.compute(c))
	_t("budget_day", func(): c.hh.budget_day(30))
	_t("_precarity_day", func(): c._precarity_day())
	_t("_resolve_overflow", func(): c._resolve_overflow())
	_t("_daily_moves", func(): c._daily_moves())
	_t("fuse", func(): c.fuse())
	_t("_daily_wear (événements, étape 60)", func(): g._daily_wear(1.0))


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
