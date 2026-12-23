extends SceneTree
## Sonde du lot 5+ (I-04-06, D-127 A) : arrivées en copie d'un ménage identique. Même ville que
## sonde_l4_fusion.gd (plafond de 500 agents) ; ménages, copies, poids et population.

var g
var c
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


func _groupes(sans: int) -> Array:
	var day: int = c.today()
	var seen := {}
	var n := 0
	var dbl := 0
	for h in c.hh.n:
		if c.hh_has_agents(h):
			continue
		n += 1
		var sig := []
		for k in c.hh.size[h]:
			var i: int = c.hh.member(h, k)
			var a5 := int(floor(float(day - c._birth[i]) / float(c.DEMO_YEAR_DAYS * 5)))
			var parts := [int(c._firm[i]), a5, int(c._status[i]), int(c._plevel[i]), int(c._skill[i])]
			if sans >= 10:
				parts[sans - 10] = 0
			sig.append(str(parts))
		sig.sort()
		var key := [c.hh.home[h], int(c.hh.prof[h]), int(c.hh.unit[h]), int(c.hh.hstate[h]) * 2 + int(c.hh.lodge[h]), sig]
		if sans < 4:
			key[sans] = 0
		var k2 := str(key)
		if seen.has(k2):
			dbl += 1
		seen[k2] = true
	return [n, dbl]


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await g._new_game(0, "Fusion", 900000.0)
	c = g._citizens
	c.indiv_max = 500
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	g._set_speed(4.0)
	await create_timer(14.0).timeout
	g._set_speed(0.0)
	var pond := 0
	var copies := 0
	for h in c.hh.n:
		if int(c.hh.weight[h]) > 1:
			pond += 1
			copies += int(c.hh.weight[h])
	print("SONDE ménages %d (enregistrements), agents %d, personnes %d, population %d" % [c.hh.n, c.count, c.n_pers, c.total()])
	print("SONDE arrivées en copie %d ; ménages pondérés %d (%d copies) ; fusion du jeu : %d de plus" % [c.joined_total, pond, copies, c.fuse()])
	print("SONDE invariants : %s" % str(load("res://outils/tests/invariants.gd").check_all(g).slice(0, 4)))
	var noms := ["logement", "profil", "type", "état", "complète", "", "", "", "", "", "entreprise", "âge (5 ans)", "statut", "niveau", "qualification"]
	for sans in [4, 0, 1, 2, 3, 10, 11, 12, 13, 14]:
		var r := _groupes(sans)
		print("SONDE sans %s : %d ménages sans agent, %d regroupables" % [noms[sans], r[0], r[1]])
	quit()
