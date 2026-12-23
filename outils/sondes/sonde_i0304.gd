extends SceneTree
## Sonde de calibrage I-03-04 (pas un test) : ville de 4 000 habitants, 40 jours ; recettes
## captées des commerces contre l'ancienne règle, chômage, fermetures, prix, budget.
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
	var e = g._economy
	var hh = g._citizens.hh
	for d in 40:
		g._clock.run_days(1)
		await process_frame
		if d % 4 == 0 or d == 39:
			var com := 0.0
			var ncom := 0
			for f in e.firms.values():
				var b = g._bld.get(int(f.bld))
				if b != null and int(b.kind) == 2:
					com += float(b.get("er", 0.0)); ncom += 1
			var old_tax := 0.0
			var ca := 0.0
			for id in g._bld.keys():
				var bb = g._bld[id]
				if Eco_is(bb) and int(bb.get("firm", -1)) > 0:
					old_tax += g._business_tax(bb)
					ca += float(bb.get("er", 0.0))
			print("   impôt ancien %.0f ; CA %.0f ; 0,35 × taux × CA = %.0f" % [old_tax, ca, ca * 0.35 * float(g._tax[2]) / 100.0])
			print("J%02d pop %d chom %.1f%% ent %d com %d recCom %.0f dep %.0f capt %.0f ferm %d pg %.3f pf %.3f sg %.0f sf %.0f dette %.1f%% menace %.1f%% reste/uc %.0f inv %s" % [d, g._pop, g._unemployment * 100.0, e.firms.size(), ncom, com, e.spend_total, e.captured_total, e.total_closed, e.price_goods, e.price_food, e.stock_goods, e.stock_food, hh.in_debt_share * 100.0, hh.threatened_share * 100.0, hh.median_rest_uc, str(e.inv09()) + "/" + str(hh.inv09())])
	quit()


func Eco_is(b) -> bool:
	return int(b.kind) >= 2 and int(b.kind) <= 5
