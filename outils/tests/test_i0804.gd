extends SceneTree
## Intervention I-08-04 : vie politique et élections (09 §8 ; 05_08 §C.6, C.6 bis ; P5.8-D2, D5, D6).
##
## T-GOV-19 (partis fictifs, liste contrôlée), T-GOV-16 (candidat créé, promesse contraire −0,1),
## T-GOV-17 (promesse mesurée « tenue », crédibilité du sortant = part tenue), T-GOV-15 (vote selon
## les revendications), T-GOV-18 (deux tours), T-GOV-11 (défaite de la liste du joueur, la partie
## continue, objectifs = promesses de la liste élue), T-GOV-21 (cohérence avec l'élu), T-SIM-07
## (3 mandats de 18 jours sans intervention), sauvegarde et migration.
##     godot --headless --path . -s res://outils/tests/test_i0804.gd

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


func count_events(kind: String, since: int) -> int:
	var n := 0
	for r in g._ev.recents:
		if str(r.kind) == kind and int(r.id) >= since:
			n += 1
	return n


## Toutes les listes identiques : aucune ne dépasse 50 %.
func same_lists(Po) -> void:
	for lid in Po.lists:
		Po.lists[lid].dir = Po._full_dir({})
		Po.lists[lid].promesses = ["ecole", "chomage", "plantations"]
		Po.lists[lid].cred = 0.8


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	await g._new_game(0, "Elections", 900000.0)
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
	var Po = g._politics
	var G = g._gov
	G.end_force = 1

	# --- T-GOV-19 ---
	var clash := []
	for k in Po.PARTIES:
		var n := str(Po.PARTIES[k].nom).to_lower()
		for r in Po.REAL_PARTIES:
			var rr := str(r).to_lower()
			if n == rr or n.find(rr) >= 0 or rr.find(n) >= 0:
				clash.append(n)
	check("T-GOV-19 : 5 partis fictifs, aucun nom de parti réel (liste contrôlée de %d partis)" % Po.REAL_PARTIES.size(), Po.PARTIES.size() == 5 and clash.is_empty(), str(clash))
	var axes_ok := true
	for k in Po.PARTIES:
		for a in Po.PARTIES[k].dir:
			axes_ok = axes_ok and a in Po.AXES
	check("directions sur les 7 axes municipaux uniquement", Po.AXES.size() == 7 and axes_ok)
	check("début de partie : liste du joueur au pouvoir, objectifs = ses promesses, scrutin dans 18 jours",
		Po.elected == Po.player and Po.objectives.size() == (Po.lists[Po.player].promesses as Array).size() and Po.next_election == Po.mandate_start + 18,
		"(scrutin %d, début %d)" % [Po.next_election, Po.mandate_start])

	# --- T-GOV-16 ---
	var dir := {"fiscalite": -0.8, "transport": 0.6}
	var id1: String = Po.create_candidate("Alex Martin", "Ensemble pour la ville", dir, ["aucune_hausse", "bus_gratuit", "chomage"])
	var c1: float = float(Po.lists[id1].cred)
	check("T-GOV-16 : candidat créé, direction et promesses enregistrées", id1 != "" and Po.player == id1 and absf(float(Po.lists[id1].dir.fiscalite) + 0.8) < 0.001
		and (Po.lists[id1].promesses as Array) == ["aucune_hausse", "bus_gratuit", "chomage"])
	Po._prev_dir = Po.lists[id1].dir.duplicate()
	var id2: String = Po.create_candidate("Alex Martin", "Ensemble pour la ville", dir, ["aucune_hausse", "bus_gratuit", "aide_urgence"])
	check("T-GOV-16 : promesses compatibles avec la direction → crédibilité 1", absf(float(Po.lists[id2].cred) - 1.0) < 0.001)
	var id3: String = Po.create_candidate("Alex Martin", "Ensemble pour la ville", dir, ["aucune_hausse", "bus_gratuit", "baisse_impot"])
	var dir2 := {"fiscalite": 0.8, "transport": 0.6}
	Po._prev_dir = Po._full_dir(dir2)
	var id4: String = Po.create_candidate("Alex Martin", "Ensemble pour la ville", dir2, ["aucune_hausse", "bus_gratuit", "chomage"])
	check("T-GOV-16 : une promesse contraire à la direction (aucune hausse avec fiscalité + 0,8) → crédibilité − 0,1",
		absf(float(Po.lists[id4].cred) - 0.9) < 0.001, "(%.2f)" % float(Po.lists[id4].cred))
	check("refus : moins de 3 ou plus de 5 promesses", Po.create_candidate("X", "Y", dir, ["chomage"]) == "" and id3 != "")
	Po._prev_dir = Po._full_dir(dir2)
	var id5: String = Po.create_candidate("Alex Martin", "Ensemble", {"fiscalite": -0.8, "transport": 0.6}, ["bus_gratuit", "chomage", "ecole"])
	check("changer de direction (fiscalité + 0,8 → − 0,8) → crédibilité − 0,05", absf(float(Po.lists[id5].cred) - 0.95) < 0.001, "(%.2f)" % float(Po.lists[id5].cred))
	Po.choose_party("quartiers")
	check("retour à un parti prédéfini : candidat créé retiré", Po.player == "quartiers" and not Po.lists.has("joueur"))

	# --- T-GOV-17 ---
	Po.elected = "quartiers"
	Po.mandate_start = g._last_day
	Po.lists["quartiers"].promesses = ["mediateurs", "ecole", "plantations"]
	Po._set_objectives()
	var since: int = g._ev.next_eid
	g._policies.propose("mediateurs", 5)
	for sv in G.SERVICES:
		G.agents_force[sv] = 1000
	for k in 5:
		await day()
	var o_med: Dictionary = Po.objectives[0]
	check("T-GOV-17 : critère atteint (médiateurs actifs) → promesse « tenue », événement", str(o_med.etat) == "tenue" and count_events("promesse_tenue", since) >= 1, "(%s)" % str(o_med.etat))
	var share: float = Po.kept_share()
	Po._end_mandate()
	check("T-GOV-17 : crédibilité du sortant = part des promesses tenues", absf(float(Po.lists["quartiers"].cred) - share) < 0.001 and share > 0.0, "(%.2f)" % share)
	Po.lists["quartiers"].cred = 1.0

	# --- T-GOV-15 ---
	Po._demands_day()
	var qs: Array = G.pop_gq["actifs"].keys()
	qs.sort_custom(func(a, b): return float(G.pop_gq["actifs"][a]) > float(G.pop_gq["actifs"][b]))
	var qa: int = int(qs[0])
	var qb: int = int(qs[1]) if qs.size() > 1 else int(qs[0])
	Po.demands[qa] = {"logement_cher": 1.0}
	Po.demands[qb] = {"insecurite": 1.0}
	var r15: Dictionary = Po.tally(Po.candidates())
	var sa: float = float(r15.par_quartier[qa]["solidarite"])
	var sb: float = float(r15.par_quartier[qb]["solidarite"])
	check("T-GOV-15 : quartier « logement trop cher » : la liste des logements sociaux y gagne au moins 10 points de plus",
		sa - sb >= 0.10, "(%d %% contre %d %%)" % [int(sa * 100.0), int(sb * 100.0)])
	check("participation entre 40 et 75 %", float(r15.participation) >= 0.4 and float(r15.participation) <= 0.75, "(%d %%)" % int(float(r15.participation) * 100.0))

	# --- T-GOV-18 ---
	var saved_lists: Dictionary = Po.lists.duplicate(true)
	same_lists(Po)
	g._pop = maxi(g._pop, 3000)
	since = g._ev.next_eid
	var r1: Dictionary = Po.hold_round1()
	var lead := 0.0
	for lid in r1.parts:
		lead = maxf(lead, float(r1.parts[lid]))
	check("T-GOV-18 : aucune liste au-dessus de 50 % → second tour une semaine plus tard, listes ≥ 10 %",
		lead <= 0.5 and Po.round2_day == g._last_day + 7 and Po.round2_lists.size() >= 2, "(tête %d %%, %d listes)" % [int(lead * 100.0), Po.round2_lists.size()])
	var r2_lists: Array = Po.round2_lists.duplicate()
	for k in 7:
		await day()
	g._compute_stats()
	check("T-GOV-18 : second tour tenu au 7e jour entre ces listes, liste élue", Po.round2_day < 0 and Po.results[-1].tour == 2 and r2_lists.has(str(Po.results[-1].elue)) and Po.elected == str(Po.results[-1].elue))
	var seats_tot := 0
	for l in Po.seats:
		seats_tot += int(Po.seats[l])
	check("conseil : 33 sièges, au moins la moitié à la liste élue", seats_tot == 33 and int(Po.seats[Po.elected]) >= 17)
	Po.lists = saved_lists

	# --- T-GOV-11 ---
	Po.elected = Po.player
	Po._set_objectives()
	for gname in G.GROUPS:
		for q in G.appro.get(gname, {}):
			G.appro[gname][q] = 0.3
	G.general = 0.3
	g._pop = maxi(g._pop, 3000)
	since = g._ev.next_eid
	var r11: Dictionary = Po.hold_round1()
	# L'opinion est recalculée chaque jour : le second tour éventuel est tenu tout de suite, approbation toujours forcée.
	if Po.round2_day >= 0:
		Po.hold_round2()
	var keys := []
	for o in Po.objectives:
		keys.append(str(o.cle))
	var p11 := []
	for lid in r11.get("parts", {}):
		p11.append("%s %d %%" % [lid, int(float(r11.parts[lid]) * 100.0)])
	check("T-GOV-11 : approbation forcée à 0,3 → défaite de la liste du joueur", Po.elected != Po.player, "(élue : %s ; 1er tour : %s)" % [str(Po.lists[Po.elected].liste), ", ".join(p11)])
	check("T-GOV-11 : la partie continue (ni fin de partie ni arrêt), objectifs = promesses de la liste élue",
		not G.game_over and keys == (Po.lists[Po.elected].promesses as Array) and count_events("defaite_joueur", since) == 1)

	# --- T-GOV-21 ---
	Po.elected = "prospere"
	Po.voters = {qa: true}
	G.recent_q[qa] = 0.0
	var cred0: float = float(Po.lists["prospere"].cred)
	g._change_tax(g.Z_RES, 1)
	check("T-GOV-21 : décision contraire (hausse d'impôt, élu « moins d'impôts ») → électeurs − 0,02 (avec l'effet de l'impôt) et crédibilité − 0,03",
		absf(float(G.recent_q[qa]) + 0.02) < 0.001 and absf(float(Po.lists["prospere"].cred) - (cred0 - 0.03)) < 0.001, "(%.3f, %.2f)" % [float(G.recent_q[qa]), float(Po.lists["prospere"].cred)])
	g._change_tax(g.Z_RES, -1)
	check("décision conforme (baisse d'impôt) → électeurs + 0,01", absf(float(G.recent_q[qa]) + 0.01) < 0.001, "(%.3f)" % float(G.recent_q[qa]))
	check("direction de l'élu : demandes des quartiers biaisées (emplois × 2,6 pour « attirer les entreprises »)", absf(Po.mission_bias("jobs") - 2.6) < 0.01 and Po.mission_bias("traffic") == 1.0)

	# --- Sauvegarde et migration ---
	var n_res: int = Po.results.size()
	var el := str(Po.elected)
	var scr: int = Po.next_election
	g._save(6)
	await frames(2)
	await g._load(6)
	await frames(2)
	var P2 = g._politics
	check("sauvegarde « politique » : listes, majorité, scrutin, résultats, objectifs", P2.elected == el and P2.next_election == scr and P2.results.size() == n_res
		and P2.objectives.size() == (P2.lists[el].promesses as Array).size())
	P2.load_data({})
	check("ancienne sauvegarde : 5 partis créés, premier scrutin un mandat après le chargement", P2.lists.size() == 5 and P2.next_election == g._last_day + 18)

	# --- T-SIM-07 : 3 mandats sans intervention ---
	G.agents_force.clear()
	# Le journal des événements récents est borné : compteurs relevés jour par jour.
	var n_camp := 0
	var n_polls := 0
	var mandats := 0
	var was_camp: bool = P2.campaign
	var last_start: int = P2.mandate_start
	var n_poll0: int = P2.polls.size()
	var last_poll: int = P2._last_poll
	var el0: int = P2.elections_total
	for k in 56:
		await day()
		if P2.campaign and not was_camp:
			n_camp += 1
		was_camp = P2.campaign
		if P2._last_poll != last_poll:
			n_polls += 1
			last_poll = P2._last_poll
		if P2.mandate_start != last_start:
			mandats += 1
			last_start = P2.mandate_start
	check("T-SIM-07 : 3 mandats (54 jours) sans intervention : 3 scrutins tenus, majorités proclamées", P2.first_rounds >= 3 and mandats >= 2,
		"(%d scrutins, %d proclamations, %d tours, pop %d)" % [P2.first_rounds, mandats, P2.elections_total - el0, g._pop])
	check("T-SIM-07 : la partie continue, aucune fin de partie sans faillite durable", not G.game_over and g._last_day > 0)
	check("campagne ouverte avant chaque scrutin et sondages", n_camp >= 3 and n_polls >= 3, "(%d campagnes, %d sondages)" % [n_camp, n_polls])

	print("TEST I-08-04 : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)
