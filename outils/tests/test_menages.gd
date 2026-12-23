extends SceneTree
## Phase 1 : ménages, population mixte (agents + groupes) et sauvegarde version 6.
## I-02-02 (D-12 A, 13 déc. 2026) : les groupes anonymes sont remplacés par des ménages pondérés ;
## mise en place par la demande d'installation ; 3 contrôles des groupes adaptés.
## godot --headless --path . -s res://outils/tests/test_menages.gd
## Doit finir par « TEST ménages : N réussis, 0 échecs ».
var g
var t := 0.0
var step := 0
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


## Invariants entre agents, ménages et compteurs.
func invariants(label: String) -> void:
	var c = g._citizens
	var H = c.hh
	var bad_link := 0
	var total_size := 0
	for h in H.n:
		total_size += H.size[h]
		for k in H.size[h]:
			var i: int = H.member(h, k)
			if i < 0 or i >= c.n_pers or c._hh[i] != h or c._home[i] != H.home[h]:
				bad_link += 1
	var adults := 0
	var emp := 0
	var home_sum := 0
	var empty := 0
	for i in c.count:   # agents (les premières personnes de la table)
		if c._age[i] == 1:
			adults += 1
			emp += int(c._job[i] == 1)
	for id in c._home_n.keys():
		home_sum += int(c._home_n[id])
	for h in H.n:
		empty += int(H.size[h] == 0)
	check(label + " : chaque habitant suivi appartient à un ménage", bad_link == 0 and total_size == c.n_pers and empty == 0,
		"(%d agents, %d ménages, %d liens faux, %d ménages vides)" % [c.count, H.n, bad_link, empty])
	check(label + " : compteurs des agents exacts", adults == c.ind_adults and emp == c.ind_employed and home_sum == c.total(),
		"(actifs %d/%d, employés %d/%d, logés %d/%d)" % [adults, c.ind_adults, emp, c.ind_employed, home_sum, c.total()])


## Revenus recalculés indépendamment : salaires + pensions + aides, plancher par ménage.
func incomes(label: String) -> void:
	var c = g._citizens
	var H = c.hh
	H.compute(c)
	var exp := PackedFloat32Array()
	exp.resize(H.n)
	var uc := PackedFloat32Array()   # I-05-04 : allocation enfant sous condition (revenu par UC)
	uc.resize(H.n)
	var kids := PackedInt32Array()
	kids.resize(H.n)
	var jour: int = c.today()
	for i in c.n_pers:
		var h: int = c._hh[i]
		var p: int = H.prof[h]
		if c._age[i] == 1:
			# L3 (T-ECO-07, T-ECO-16) : un actif en emploi reçoit le salaire de son poste ;
			# le salaire du profil ne sert qu'à une personne sans poste d'entreprise.
			var sal: float = c.post_wage(i) if c._firm[i] >= 0 else float(H.PROFILES[p].wage)
			var fin: bool = c._job[i] != 1 and int(c._unemp[i]) != -1 and jour - int(c._unemp[i]) > H.UNEMP_DAYS
			exp[h] += sal if c._job[i] == 1 else (0.0 if fin else H.AID_UNEMP)
		elif c._age[i] == 2:
			exp[h] += H.PENSION
		else:
			kids[h] += 1
		var ans: int = int(floor(float(jour - c._birth[i]) / float(c.DEMO_YEAR_DAYS)))
		uc[h] += (1.0 if uc[h] == 0.0 else 0.5) if ans >= 14 else 0.3
	var diff := 0.0
	var tot := 0.0
	for h in H.n:
		if kids[h] > 0 and H.child_aid_ok(exp[h], uc[h]):
			exp[h] += H.AID_CHILD * kids[h]
		var e := maxf(exp[h], H.AID_MIN)
		diff += absf(e - H.income[h])
		tot += e
	check(label + " : revenus = salaires + pensions + aides", diff < 1.0 and H.n > 0,
		"(écart %.2f € sur %s €/mois, médiane %d €, %d %% sous %d €)" % [diff, g._fmt(int(tot)), int(H.median_income),
			int(H.low_income_share * 100.0), int(H.LOW_INCOME)])


func snapshot() -> Dictionary:
	var c = g._citizens
	var H = c.hh
	var per_cell := {}
	for i in c.count:
		var b: Dictionary = g._bld[c._home[i]]
		var key := "%d,%d" % [b.x, b.z]
		per_cell[key] = int(per_cell.get(key, 0)) + 1
	var prof := [0, 0, 0, 0, 0, 0]
	for h in H.n:
		prof[H.prof[h]] += 1
	var ages := [0, 0, 0]
	for i in c.count:
		ages[c._age[i]] += 1
	return {"n": c.count, "np": c.n_pers, "hh": H.n, "emp": c.ind_employed, "prof": prof, "ages": ages, "cells": per_cell}


func _run() -> void:
	g._ui._close_menu()
	await g._new_game(0, "Ménages", 900000.0)
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0   # I-02-02 (D-12 A) : demande d'installation, au lieu de _residents
	g._compute_effects()
	g._compute_stats()
	g._set_speed(4.0)
	await create_timer(12.0).timeout
	var c = g._citizens
	print("TEST état : %d habitants (demande %d), %d agents, %d ménages, %d en ménages pondérés" % [g._pop, int(g._settle_demand), c.count, c.hh.n, int(c.grp_total)])
	check("des ménages se sont installés", c.hh.n > 300 and c.count > 1000, "(%d ménages, %d agents)" % [c.hh.n, c.count])
	invariants("ville entière en agents")
	incomes("ville entière en agents")
	var t0 := Time.get_ticks_usec()
	c.on_day()
	print("TEST coût du calcul quotidien des ménages : %.2f ms pour %d agents" % [(Time.get_ticks_usec() - t0) / 1000.0, c.count])

	# Coût par image du module (mise à jour d'un lot d'agents, emplois, groupes).
	var t1 := Time.get_ticks_usec()
	for k in 80:
		c._process_inner(0.016)
	print("TEST coût par image des habitants : %.3f ms en moyenne (%d agents, lot de 1/%d)" % [(Time.get_ticks_usec() - t1) / 80000.0, c.count, c.BATCHES])

	# Population mixte : plafond abaissé à 1 500 agents, le reste en ménages pondérés
	# (I-02-02, D-12 A : ils remplacent les groupes anonymes).
	c.indiv_max = 1500
	await create_timer(4.0).timeout
	var res: float = float(c.total())
	var sum_home := 0
	for id in g._bld.keys():
		if int(g._bld[id].kind) == g.Z_RES:
			sum_home += c.home_count(id)
	check("plafond respecté : agents ≤ 1 500 + un ménage", c.count <= 1500 + c.hh.MAX_MEM, "(%d agents)" % c.count)
	var pond := 0
	for h in c.hh.n:
		if not c.hh_has_agents(h):
			pond += int(c.hh.size[h]) * int(c.hh.weight[h])
	check("ménages pondérés = population − agents", absf(pond - (res - c.count)) < 1.0 and pond > 1000,
		"(ménages pondérés %d personnes, population %.0f, agents %d)" % [pond, res, c.count])
	check("habitants par immeuble : somme = population", absf(sum_home - res) < 1.0,
		"(somme %d, population %.0f)" % [sum_home, res])
	check("emplois cohérents (employés ≤ actifs, ≤ postes)", c.employed <= c.adults and c.employed <= int(g._jobs) + 1,
		"(employés %d, actifs %d, postes %d)" % [c.employed, c.adults, int(g._jobs)])
	var u_ind: float = 1.0 - float(c.ind_employed) / maxf(1.0, c.ind_adults)
	var u_grp: float = 1.0 - c.grp_employed / maxf(1.0, c.grp_adults)
	check("chômage comparable entre agents et ménages pondérés", absf(u_ind - u_grp) < 0.08, "(agents %d %%, ménages pondérés %d %%)" % [int(u_ind * 100.0), int(u_grp * 100.0)])
	invariants("population mixte")
	incomes("population mixte")

	# Départ des habitants d'un immeuble (démolition) : ménages relogés ailleurs ou retirés
	# proprement (depuis la phase 2, evict() ne compte que les personnes sans solution).
	var victim := -1
	for i in c.count:
		victim = c._home[i]
		break
	var before: int = c.home_count(victim)
	var n: int = c.evict(victim)
	check("expulsion : habitants retirés de l'immeuble", n <= before and c.home_count(victim) == 0, "(%d habitants, %d sans solution)" % [before, n])
	invariants("après expulsion")

	# Sauvegarde (version 6 ou plus) puis rechargement : mêmes agents, ménages et emplois.
	g._set_speed(0.0)
	c.indiv_max = c.count   # plus d'arrivées pendant la comparaison
	await process_frame
	var s0 := snapshot()
	g._save(9)
	var raw := FileAccess.get_file_as_string("user://ville_9.json")
	var d = JSON.parse_string(raw)
	check("sauvegarde au format 6 ou plus avec les habitants", int(d.version) >= 6 and int(d.people.n) == s0.np and int(d.people.hh_n) == s0.hh,
		"(version %s, %d agents, %d ménages, %d Ko)" % [str(d.version), int(d.people.n), int(d.people.hh_n), raw.length() / 1024])
	var okl: bool = await g._load(9)
	var s1 := snapshot()
	check("rechargement : mêmes habitants, ménages, profils, âges et emplois", okl and s1.n == s0.n and s1.hh == s0.hh
		and s1.prof == s0.prof and s1.ages == s0.ages and s1.emp == s0.emp,
		"(avant %d/%d/%d employés, après %d/%d/%d employés)" % [s0.n, s0.hh, s0.emp, s1.n, s1.hh, s1.emp])
	check("rechargement : chaque habitant dans le même immeuble", s1.cells == s0.cells)
	invariants("après rechargement")
	print("TEST ménages : %d réussis, %d échecs" % [ok, ko])
	quit()


func _process(d: float) -> bool:
	t += d
	if step == 0 and g != null and g._booted:
		step = 1
		_run()
	return t > 150.0
