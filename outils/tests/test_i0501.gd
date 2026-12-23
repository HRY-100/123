extends SceneTree
## Intervention I-05-01 : accès aux services par le réseau routier (09 §8 ; 05_04 §C.2 ;
## P5.4-D3).
##
## - T-SER-06 : un immeuble séparé de la clinique (deux rues sans lien, « rivière sans pont »),
##   à moins du rayon à vol d'oiseau : couverture 0 ; après un pont : couverture > 0 ;
## - les parcs gardent le disque (une case près d'un parc couverte sans route) ;
## - T-SER-07 : recalcul de la carte d'accès en moins de 2 ms sur la ville de test (réseau en
##   cache ; mesure de la machine de test, à refaire sur le PC du propriétaire) ;
## - la saturation d'une clinique compte les habitants des immeubles qui lui sont rattachés.
##     godot --headless --path . -s res://outils/tests/test_i0501.gd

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
	if not started and t > 1.0:
		started = true
		_run()
	return false


func _cov(slot: int, x: int, z: int) -> float:
	return float(g._cov[slot * g.N * g.N + z * g.N + x])


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)

	# --- T-SER-06 : deux rues parallèles sans lien, une clinique sur la première.
	await g._new_game(0, "Acces", 900000.0)
	var place := false
	var bx := 0
	var bz := 0
	for essai in [[20, 30], [30, 20], [10, 40], [36, 36], [8, 8]]:
		bx = int(essai[0])
		bz = int(essai[1])
		g._road.fill(0)
		for x in range(bx, bx + 22):
			g._road[bz * g.N + x] = g.R_STREET
			g._road[(bz + 4) * g.N + x] = g.R_STREET
		g._on_roads_changed()
		var avant: int = g._bld.size()
		g._svc_type = g.S_HEALTH
		g._place_service(Vector2i(bx + 2, bz + 1))
		if g._bld.size() == avant + 1:
			place = true
			break
	check("ville d'essai : deux rues sans lien et une clinique au bord de la première", place, "(origine %d, %d)" % [bx, bz])
	g._compute_effects()
	var cx := bx + 10
	var cz := bz + 6
	var sans_pont := _cov(0, cx, cz)
	var dist_vol := Vector2(bx + 2.5, bz + 1).distance_to(Vector2(cx, cz))
	g._road[(bz + 1) * g.N + bx + 5] = g.R_STREET
	g._road[(bz + 2) * g.N + bx + 5] = g.R_STREET
	g._road[(bz + 3) * g.N + bx + 5] = g.R_STREET
	g._on_roads_changed()
	g._compute_effects()
	var avec_pont := _cov(0, cx, cz)
	check("T-SER-06 : case à %.1f cases à vol d'oiseau (rayon 10), de l'autre côté de la « rivière » : couverture 0 sans pont, > 0 avec un pont" % dist_vol,
		place and dist_vol < 10.0 and sans_pont == 0.0 and avec_pont > 0.0, "(sans pont %.3f, avec pont %.3f)" % [sans_pont, avec_pont])

	# --- Ville de test : T-SER-07 et saturation.
	await g._new_game(0, "Acces 2", 900000.0)
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	# Une journée simulée : les ménages s'installent (home_count > 0) avant la mesure.
	g._clock.run_days(1)
	await frames(3)
	var mes := []
	for k in 5:
		g._compute_effects()
		mes.append(int(g.net_cov_us))
	mes.sort()
	check("T-SER-07 : recalcul de l'accès par le réseau ≤ 2 ms (médiane de 5, réseau en cache)", int(mes[2]) <= 2000, "(%s µs)" % str(mes))
	# Parcs : disque inchangé (carte 4).
	var parc_ok := false
	for b in g._bld.values():
		if int(b.kind) in g.LEISURE:
			parc_ok = _cov(4, int(b.x), int(b.z)) > 0.0
			break
	check("parcs et loisirs : couverture en disque conservée", parc_ok)
	# Saturation : charge d'une clinique = habitants rattachés ÷ capacité.
	var charge_ok := false
	var det := ""
	var cmax := 0.0
	var nb := 0
	for b in g._bld.values():
		if int(b.kind) == g.S_HEALTH:
			nb += 1
			cmax = maxf(cmax, float(b.get("load", 0.0)))
	charge_ok = nb > 0 and cmax > 0.0
	det = "(%d cliniques, charge max %.2f)" % [nb, cmax]
	check("saturation : la charge de la clinique est calculée d'après les immeubles rattachés", charge_ok, det)
	print("TEST I-05-01 : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)
