extends SceneTree
## Intervention I-09-01 : rattrapage d'absence (09 §7 ; 07_02 §9.2 ; 07_01 §8).
##
## T-SAV-11 (saved_unix reculé de 2 h → 30 jours ; de − 1 h → aucun ; sauvegarde écrite pendant un
## rattrapage → reste repris), T-SIM-09 (30 jours rattrapés : invariants chaque jour ; aucune
## canicule, crise, dilemme, demande ni scrutin démarré ; résumé produit), réglage désactivé,
## T-PERF-06 (durée mesurée ici à titre indicatif ; la mesure qui compte est faite sur le PC).
##     godot --headless --path . -s res://outils/tests/test_i0901.gd

var g
var t := 0.0
var started := false
var ok := 0
var ko := 0
var bad_days := []
var declared_during := 0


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


func count_kind(kind: String, since: int) -> int:
	var n := 0
	for r in g._ev.recents:
		if str(r.kind) == kind and int(r.id) >= since:
			n += 1
	return n


## Invariants vérifiés après chaque jour rattrapé : population = Σ ménages, liens ménage ↔ habitant,
## solde du grand livre fini, pas de rattrapage imbriqué.
func daily(k: int) -> void:
	var c = g._citizens
	var H = c.hh
	var total_size := 0
	var empty := 0
	for h in H.n:
		total_size += H.size[h]
		empty += int(H.size[h] == 0)
	var ok_day: bool = total_size == c.n_pers and empty == 0 and c.total() == g._pop and is_finite(float(g._money)) and g._catching_up
	if not ok_day:
		bad_days.append(k)
	if k == 2 and g._gov.declare("finances"):
		declared_during += 1


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	await g._new_game(0, "Rattrapage", 900000.0)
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
	check("nouvelle partie : aucun rattrapage", g.absence_days() == 0)

	# --- T-SAV-11 ---
	g._save(6)
	await frames(2)
	await g._load(6)
	await frames(2)
	var now := int(Time.get_unix_time_from_system())
	check("T-SAV-11 : saved_unix lu au chargement", absi(g._saved_unix - now) < 120, "(%d s d'écart)" % (now - g._saved_unix))
	check("T-SAV-11 : absence de 2 h → 30 jours (plafond)", g.absence_days(g._saved_unix + 7200) == 30)
	check("T-SAV-11 : absence de 12 min → 12 jours (1 jour par minute)", g.absence_days(g._saved_unix + 720) == 12)
	check("T-SAV-11 : horloge reculée d'1 h → aucun jour", g.absence_days(g._saved_unix - 3600) == 0)
	g._catchup_left = 9
	g._save(6)
	g._catchup_left = 0
	await frames(2)
	await g._load(6)
	await frames(2)
	check("T-SAV-11 : sauvegarde écrite pendant un rattrapage → le reste (9 jours) est repris au chargement", g._catchup_left == 9 and g.absence_days(g._saved_unix) == 9)
	g._catchup_left = 0

	# --- T-SIM-09 ---
	var cl = g._climate
	cl.level_force = 2
	var d0: int = g._last_day
	cl.force_heatwave(d0 + 5, 4)
	g._money = -1000.0   # « crise financière » déclarable hors rattrapage
	var M = g._missions
	M._dilemma = {}
	M._next_dilemma_day = 0
	M._next_mission_day = 0
	var n_mis: int = M.missions.size()
	var Po = g._politics
	Po.next_election = d0 + 10
	var since: int = g._ev.next_eid
	var ep0: int = cl.episodes_total
	g.catchup_on_day = daily
	var r: Dictionary = await g.catch_up(30)
	g.catchup_on_day = Callable()
	check("T-SIM-09 : 30 jours rattrapés (horloge + 30)", g._last_day == d0 + 30 and int(r.get("jours", 0)) == 30, "(jour %d → %d)" % [d0, g._last_day])
	check("T-SIM-09 : invariants respectés chaque jour (population = Σ ménages, liens, solde)", bad_days.is_empty(), str(bad_days))
	check("T-SIM-09 : aucune canicule ni autre épisode démarré (canicule imposée au 5e jour)", cl.episodes_total == ep0 and count_kind("canicule", since) == 0 and not cl.heatwave)
	check("T-SIM-09 : aucun dilemme ni nouvelle demande", M._dilemma.is_empty() and M.missions.size() <= n_mis)
	check("T-SIM-09 : aucune crise déclarée, déclaration refusée pendant le rattrapage", g._gov.crisis.is_empty() and declared_during == 0)
	check("aucun scrutin pendant le rattrapage (reporté au premier jour joué)", Po.first_rounds == 0)
	check("T-SIM-09 : résumé produit (journal et événement « rattrapage »)", count_kind("rattrapage", since) >= 1 and r.has("lignes") and r.has("pop") and r.has("solde"),
		"(population %+d, trésorerie %+d €, %s)" % [int(r.pop), int(r.solde), ", ".join(r.lignes)])
	await day()
	check("scrutin reporté tenu au premier jour joué", Po.first_rounds == 1)
	check("rattrapage terminé : drapeau levé, aucun jour restant", not g._catching_up and g._catchup_left == 0)
	print("MESURE T-PERF-06 (indicative, ce conteneur) : 30 jours rattrapés en %d ms ; cible ≤ 10 000 ms sur le PC du propriétaire" % int(r.ms))
	g._money = 900000.0

	# --- Réglage désactivé ---
	g._ui._cfg.set_value("jeu", "rattrapage", 0)
	var dd: int = g._last_day
	var r2: Dictionary = await g.catch_up(5)
	check("réglage « Rattrapage d'absence » désactivé : rien n'est rattrapé", r2.is_empty() and g._last_day == dd)
	g._ui._cfg.set_value("jeu", "rattrapage", 1)

	print("TEST I-09-01 : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)
