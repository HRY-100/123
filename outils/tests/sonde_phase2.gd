extends SceneTree
## Sonde de calibrage de la phase 2 : 90 jours de jeu enchaînés dans une ville automatique,
## puis relevé des loyers, taux d'effort, entreprises et mouvements de population.
## Lignes « SONDE » : un relevé tous les 10 jours, les marges par zone (jours 6 et 61), puis
## les derniers événements et bandeaux. Sert à régler les montants (households.gd, economy.gd).
## godot --headless --path . -s res://outils/tests/sonde_phase2.gd
var g
var t := 0.0
var step := 0


func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)


func line(day: int) -> void:
	var c = g._citizens
	var H = c.hh
	var e = g._economy
	var ev = g._ev
	print("SONDE j%3d  hab %5d (agents %4d, ménages %4d)  loyer méd %3d €  revenu méd %4d €  effort méd %2d %%  >33 %% : %2d %%  soc %3d  | entr %3d, difficulté %3d, résultat %s €  | arrivées %d départs %d déménagements %d faillites %d générations %d" % [
		day, g._pop, c.count, H.n, int(H.median_rent), int(H.median_income), int(H.median_effort * 100.0), int(H.high_effort_share * 100.0),
		H.social_households, e.count, e.in_difficulty, g._fmt(int(e.profit)),
		int(ev.total.get("arrivee", 0)), int(ev.total.get("depart", 0)), int(ev.total.get("demenagement", 0)),
		int(ev.total.get("faillite", 0)), int(ev.total.get("generation", 0))])


func _margins() -> void:
	var rev := {2: 0.0, 3: 0.0, 4: 0.0, 5: 0.0}
	var cost := {2: 0.0, 3: 0.0, 4: 0.0, 5: 0.0}
	var wage := {2: 0.0, 3: 0.0, 4: 0.0, 5: 0.0}
	var act := {2: 0.0, 3: 0.0, 4: 0.0, 5: 0.0}
	var n := {2: 0, 3: 0, 4: 0, 5: 0}
	for b in g._bld.values():
		var k := int(b.kind)
		if b.has("er"):
			rev[k] += float(b.er)
			cost[k] += float(b.ek)
			wage[k] += float(b.ew) * float(g._economy.WAGE[k])
			act[k] += float(b.ea)
			n[k] += 1
	for k in [2, 3, 4, 5]:
		print("SONDE   zone %d : %d entreprises, CA/charges %.2f, salaires/charges %.2f, activité moy %.2f" % [k, n[k], rev[k] / maxf(1.0, cost[k]), wage[k] / maxf(1.0, cost[k]), act[k] / maxf(1, n[k])])
	print("SONDE   effort : >33 %% %d, >40 %% %d, >60 %% %d sur %d" % [_over(0.33), _over(0.4), _over(0.6), g._citizens.hh.n])


func _over(x: float) -> int:
	var H = g._citizens.hh
	var n := 0
	for h in H.n:
		n += int(H.effort(h) > x)
	return n


func _run() -> void:
	g._ui._close_menu()
	await g._new_game(0, "Sonde", 900000.0)
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	g._set_speed(1.0)
	await create_timer(3.0).timeout
	for d in 90:
		g._time += g.day_cycle_s
		await process_frame
		await process_frame
		if d % 10 == 9:
			line(d + 1)
		if d == 5 or d == 60:
			_margins()
	for e in g._ev.entries.slice(0, 8):
		print("SONDE   journal ", e)
	print("SONDE   bandeaux ", g._events)
	quit()


func _process(d: float) -> bool:
	t += d
	if step == 0 and g != null and g._booted:
		step = 1
		_run()
	return t > 280.0
