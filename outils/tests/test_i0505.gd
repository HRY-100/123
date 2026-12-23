extends SceneTree
## Intervention I-05-05 : pannes des réseaux et secours plafonnés par les effectifs (09 §8 ;
## 05_04 §C.7 ; P5.4-D5 A).
##
## - T-SER-12 : commissariat à 50 % d'effectif → véhicules disponibles divisés par 2 ; sans
##   personnel, aucun véhicule (la station n'est plus choisie) ;
## - T-SER-14 : réglage « Désactivées » : aucune panne en 60 jours ; « Normales » : au moins une
##   sur une installation à hp < 30 ; « Réduites » : probabilité divisée par 2 ;
## - une installation en panne retire sa capacité au réseau ; événements « panne » et
##   « panne_fin » ;
## - priorité de desserte : logements avant entreprises quand l'électricité manque ;
## - pannes en cours relues après une sauvegarde.
##     godot --headless --path . -s res://outils/tests/test_i0505.gd

var g
var t := 0.0
var started := false
var ok := 0
var ko := 0


func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)


func check(name: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", name, detail])


func frames(n: int) -> void:
	for k in n:
		await process_frame


func _process(delta: float) -> bool:
	t += delta
	if not started and g != null and g._booted and t > 1.0:
		started = true
		_run()
	return false


func day() -> void:
	g._clock.run_days(1)
	await frames(2)


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	await g._new_game(0, "Pannes", 900000.0)
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	for k in 3:
		await day()
	var gi = g._institutions
	var dp = g._dispatch
	var eco = g._economy

	# --- T-SER-12 : véhicules × taux d'effectif.
	var pb := {}
	var pf := {}
	for f in eco.firms.values():
		if bool(f.get("pub", false)) and int(f.kind) == g.S_POLICE and pb.is_empty():
			pf = f
			pb = g._bld[int(f.bld)]
	check("un commissariat avec son institution", not pb.is_empty())
	if not pb.is_empty():
		var held0: Array = (pf.held as Array).duplicate()
		var ext0: Array = (pf.ext as Array).duplicate()
		pf.held = [0, 0, 0]
		pf.ext = (pf.need as Array).duplicate()
		var plein: int = dp.units_of(pb)
		var need: Array = pf.need
		var moitie := [int(need[0]) / 2, int(need[1]) / 2, int(need[2]) / 2]
		pf.ext = moitie
		var r50: float = gi.rate_of(pb)
		var demi: int = dp.units_of(pb)
		pf.ext = [0, 0, 0]
		var zero: int = dp.units_of(pb)
		var st: int = dp._station(dp.K_POLICE, int(pb.road))
		check("T-SER-12 : commissariat à 50 % d'effectif → véhicules divisés par 2", absf(r50 - 0.5) < 0.01 and demi * 2 == plein or (plein == 1 and demi == 1),
			"(taux %.2f : %d → %d véhicules)" % [r50, plein, demi])
		check("sans personnel : aucun véhicule, station jamais choisie", zero == 0 and st != _id_of(pb),
			"(%d véhicules ; station choisie %d)" % [zero, st])
		pf.held = held0
		pf.ext = ext0

	# --- T-SER-14 : réglages des pannes.
	var inst := []
	for id in g._bld.keys():
		if int(g._bld[id].kind) in gi.OUTAGE_KINDS:
			inst.append(id)
	check("installations de réseau présentes (électricité, eau, incinérateur, épuration)", inst.size() >= 2, "(%d)" % inst.size())
	for id in inst:
		g._bld[id].hp = 20.0
	var b0: Dictionary = g._bld[inst[0]]
	var bt: float = maxf(gi.OUTAGE_BUDGET_MIN, 1.0 + 2.0 * (1.0 - float(g._budget_f(int(b0.kind)))))   # la ville de test met certains budgets à 150 %
	gi.outage_level_test = 2
	var p2: float = gi.outage_p(b0)
	gi.outage_level_test = 1
	var p1: float = gi.outage_p(b0)
	check("probabilité : 0,002 × (1 + 3 × (1 − état)) × 2 sous hp 30 ; « Réduites » = moitié de « Normales »",
		absf(p2 - 0.002 * (1.0 + 3.0 * 0.8) * bt * 2.0) < 1e-6 and absf(p1 - p2 * 0.5) < 1e-9, "(%.4f / %.4f ; terme budget %.2f)" % [p2, p1, bt])
	var j0: int = int(g._last_day)
	gi.outages.clear()
	gi.outages_total = 0
	gi.outage_level_test = 0
	for k in 60:
		gi.outage_day(j0 + k)
	check("T-SER-14 : « Désactivées » → aucune panne en 60 jours", gi.outages_total == 0 and gi.outages.is_empty())
	g._budget[g.S_POWER] = 50
	g._budget[g.S_WATER] = 50
	g._budget[g.S_INCIN] = 50
	g._budget[g.S_SEWAGE] = 50
	gi.outage_level_test = 2
	var ev0: int = int(g._ev.total.get("panne", 0))
	var fin0: int = int(g._ev.total.get("panne_fin", 0))
	var durees_ok := true
	for k in 60:
		gi.outage_day(j0 + k)
		for id in gi.outages:
			var reste := int(gi.outages[id]) - (j0 + k)
			durees_ok = durees_ok and reste >= 0 and reste <= 1
	check("T-SER-14 : « Normales » → au moins une panne sur une installation à hp < 30 (60 jours)", gi.outages_total >= 1 and int(g._ev.total.get("panne", 0)) - ev0 == gi.outages_total,
		"(%d pannes sur %d installations)" % [gi.outages_total, inst.size()])
	check("durée d'une panne : 1 ou 2 jours ; événements « panne_fin »", durees_ok and int(g._ev.total.get("panne_fin", 0)) > fin0)
	for k in [g.S_POWER, g.S_WATER, g.S_INCIN, g.S_SEWAGE]:
		g._budget[k] = 100
	gi.outage_level_test = 0
	gi.outages.clear()

	# --- Capacité retirée.
	var pw := -1
	for id in inst:
		if pw < 0 and int(g._bld[id].kind) == g.S_POWER:
			pw = id
	g._fx_networks()
	var cap0: int = g._power_cap
	if pw >= 0:
		gi.outages[pw] = int(g._last_day) + 1
	g._fx_networks()
	var cap1: int = g._power_cap
	check("installation en panne : sa capacité manque au réseau", pw >= 0 and cap1 < cap0, "(électricité %d → %d)" % [cap0, cap1])

	# --- Priorité de desserte : toutes les centrales en panne sauf une, capacité réduite.
	var centrales := []
	for id in inst:
		if int(g._bld[id].kind) == g.S_POWER:
			centrales.append(id)
	gi.outages.clear()
	for id in centrales.slice(1):
		gi.outages[id] = int(g._last_day) + 1
	g._budget[g.S_POWER] = 50
	g._fx_networks()
	var res := [0, 0]
	var ent := [0, 0]
	for b in g._bld.values():
		var k := int(b.kind)
		if k >= g.S_POWER or float(b.get("build", 0.0)) > 0.0 or int(b.road) < 0:
			continue
		if k == g.Z_RES:
			res[0] += 1
			res[1] += int(bool(b.power))
		else:
			ent[0] += 1
			ent[1] += int(bool(b.power))
	var sr := float(res[1]) / maxf(1.0, res[0])
	var se := float(ent[1]) / maxf(1.0, ent[0])
	check("priorité de desserte : logements servis avant les entreprises quand l'électricité manque", (sr >= se and se < 1.0) or (sr == 1.0 and se == 1.0),
		"(logements %d / %d, entreprises %d / %d)" % [res[1], res[0], ent[1], ent[0]])
	g._budget[g.S_POWER] = 100

	# --- Sauvegarde.
	gi.outages.clear()
	if pw >= 0:
		gi.outages[pw] = int(g._last_day) + 5
	var jour_sauve: int = int(g._last_day)
	g._save(6)
	await frames(2)
	await g._load(6)
	await frames(2)
	gi = g._institutions
	var fin_attendue: int = jour_sauve + 5
	check("sauvegarde : pannes en cours relues", pw >= 0 and gi.outages.has(pw) and int(gi.outages[pw]) == fin_attendue)
	gi.outage_level_test = 0
	await day()
	check("journée après rechargement sans erreur ; invariants", g._economy.inv03().is_empty())
	print("TEST I-05-05 : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)


func _id_of(b: Dictionary) -> int:
	for id in g._bld.keys():
		if g._bld[id] == b:
			return id
	return -1
