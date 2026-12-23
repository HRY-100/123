extends SceneTree
## Sonde (pas un test) pour T-ECO-11 : ville de test (4 000 habitants), puis démolition de
## locaux d'emploi tirés au hasard jusqu'à ce que les postes ouverts égalent environ 1,1 fois
## les actifs ; 120 jours sans action ; chômage chaque jour.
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

func _jour() -> void:
	g._clock.run_days(1)
	for k in 2:
		await process_frame

func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	for k in 2:
		await process_frame
	seed(4)
	await g._new_game(0, "Equilibre", 900000.0)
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
	for d in 12:
		await _jour()
	var c = g._citizens
	var e = g._economy
	var ids := []
	for id in g._bld.keys():
		if e.is_business(int(g._bld[id].kind)):
			ids.append(id)
	ids.shuffle()
	var dem := 0
	while e.open_total > 1.1 * c.adults and not ids.is_empty():
		var id: int = ids.pop_back()
		if g._bld.has(id):
			g._demolish(id)
			dem += 1
		e._drop_lost()
		e._sum_open()
	await _jour()
	print("SONDE après démolition de %d locaux : %d postes ouverts, %d actifs" % [dem, e.open_total, c.adults])
	var serie := []
	for d in 120:
		await _jour()
		var ch: float = 1.0 - float(c.employed) / float(c.adults) if c.adults > 0 else 0.0
		serie.append(ch)
		if d % 10 == 9:
			print("SONDE jour %d : chômage %.1f %% ; postes %d ; actifs %d ; habitants %d ; entreprises %d ; fermetures %d" % [d + 1, ch * 100.0, e.open_total, c.adults, c.total(), e.firms.size(), e.total_closed])
	var hors := 0
	for k in range(20, serie.size()):
		hors += int(serie[k] < 0.03 or serie[k] > 0.20)
	print("SONDE jours 20 à 120 hors de [3 ; 20] %% : %d" % hors)
	quit()
