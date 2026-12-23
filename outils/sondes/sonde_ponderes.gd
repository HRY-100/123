extends SceneTree
## Sonde L3 (pas un test) : nombre de ménages pondérés après fusion selon le plafond d'agents
## (villes de test_i0203 et test_i0204 : 3 000 arrivées, 10 s à ×4).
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

func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	for k in 2:
		await process_frame
	for plafond in [500]:
		seed(1)
		await g._new_game(0, "Pondérés", 900000.0)
		c = g._citizens
		c.indiv_max = plafond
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
		c.fuse()
		var pop0: int = c.total()
		var f := _fabriquer_ponderes(15)
		print("SONDE fabriqués %d ; population %d → %d ; INV-01 %s" % [f, pop0, c.total(), str(c.total() == c.households_total() and g._pop == pop0)])
		var lourds := 0
		var copies := 0
		var seuls := 0
		for h in c.hh.n:
			if int(c.hh.weight[h]) > 1:
				lourds += 1
				copies += int(c.hh.weight[h])
				var ad := 0
				for m in c.hh.size[h]:
					ad += int(int(c._age[c.hh.member(h, m)]) == 1)
				seuls += int(ad == 1)
		print("SONDE plafond %d : %d ménages, %d agents, %d pondérés (%d copies, %d à un seul adulte)" % [plafond, c.hh.n, c.count, lourds, copies, seuls])
	print("SONDE FIN")
	quit()


## Copie de l'aide de test_i0203 et test_i0204 (option A).
func _fabriquer_ponderes(objectif: int) -> int:
	var vus := {}
	var formes := 0
	var h := 0
	while h < c.hh.n and formes < objectif:
		if c.hh_has_agents(h) or int(c.hh.weight[h]) != 1:
			h += 1
			continue
		var sig := []
		var poste := false
		for k in c.hh.size[h]:
			var i: int = c.hh.member(h, k)
			poste = poste or int(c._firm[i]) >= 0
			sig.append(int(c._age[i]) * 16 + int(c._status[i]))
		if poste:
			h += 1
			continue
		sig.sort()
		var cle := [c.hh.home[h], int(c.hh.prof[h]), sig]
		var into: int = int(c.hh.index_of_hid.get(int(vus.get(cle, -1)), -1))
		if into < 0 or into == h or int(c.hh.weight[into]) >= 3:
			vus[cle] = c.hh.hid[h]
			h += 1
			continue
		var hid_into: int = int(c.hh.hid[into])
		if int(c.hh.weight[into]) == 1:
			formes += 1
		c._remove_household(h)   # le dernier ménage prend la place de h : h n'avance pas
		into = int(c.hh.index_of_hid.get(hid_into, -1))
		c._reweight(into, int(c.hh.weight[into]) + 1)
	return formes
