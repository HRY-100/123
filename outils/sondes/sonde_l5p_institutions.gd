extends SceneTree
## Sonde I-05-02 : effectifs publics au premier jour et sur 6 jours dans la ville de test.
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

func _etat(tag: String) -> void:
	var nd := 0
	var hd := 0
	var rates := []
	for f in g._economy.firms.values():
		if bool(f.get("pub", false)):
			var n := int(f.need[0]) + int(f.need[1]) + int(f.need[2])
			nd += n
			hd += int(f.held[0]) + int(f.held[1]) + int(f.held[2])
			rates.append("%d:%.2f" % [int(f.kind), g._institutions.rate_at(int(f.bld))])
	print("SONDE %s jour %d pop %d emplois %d chômage %.3f public %d/%d init %d manque %d attente %d" % [tag, g._citizens.today(), g._citizens.total(), g._jobs, g._unemployment, hd, nd, g._institutions.staffed_initial, g._institutions.missing_initial, g._institutions.waiting_total()])
	var gi = g._institutions
	var smoy := 0.0
	var sn := 0
	for i in g._citizens.n_pers:
		smoy += g._citizens.sante(i, g._citizens.today()) * g._citizens._w(i)
		sn += g._citizens._w(i)
	print("SONDE   santé moyenne %.3f besoins %d consultations %d sans accès %d malaises %d hospitalisés %d décès %d (incidents %d) coût %s besoins %d µs personnes %d" % [smoy / maxi(1, sn), gi.needs_day, gi.served_day, gi.no_access_day, gi.malaises_day, g._dispatch.hospitalised, g._demography.total_deaths, g._demography.total_inc_deaths, str(g._prof.get("institutions (jour)", "?")), gi.needs_us, g._citizens.n_pers])
	var cov := []
	for s in 4:
		var tot := 0.0
		for v in g._cov.slice(s * g.N * g.N, (s + 1) * g.N * g.N):
			tot += v
		cov.append(snappedf(tot / (g.N * g.N), 0.001))
	print("SONDE   couverture ", cov, " solde ", int(g._last_net))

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
	_etat("avant")
	for k in 12:
		g._clock.run_days(1)
		await process_frame
		g._compute_effects()
		_etat("après")
	print("SONDE FIN")
	quit(0)
