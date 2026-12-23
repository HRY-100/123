extends SceneTree
## Construire sur les reliefs : altitudes, pentes des routes, terrasses, arbres et rochers
## retirés, prix, annulation, sauvegarde. Carte « Collines », sans affichage.
## Lancer : godot --headless --path . -s res://outils/tests/test_relief.gd
## IMAGES=dossier : prend aussi des captures (avec affichage).

var g
var ok := 0
var ko := 0
var lance := false


func check(nom: String, bon: bool, detail: String = "") -> void:
	ok += int(bon)
	ko += int(not bon)
	print("  %s %s%s" % ["ok   " if bon else "ÉCHEC", nom, " : " + detail if detail != "" else ""])


func _initialize() -> void:
	g = load("res://bench/game_scene.tscn").instantiate()
	if OS.get_environment("IMAGES") != "":   # captures : effets coûteux coupés
		g.terrain_grass = false
		g._map_type = 3   # une seule carte : le rendu sans carte graphique plante au changement
		g.use_probe = false
		root.msaa_3d = Viewport.MSAA_DISABLED
	root.add_child(g)


func _process(_dt: float) -> bool:
	if g._booted and not lance:
		lance = true
		_essais()
	return false


func tracer(type: int, a: Vector2i, b: Vector2i) -> void:
	g._tool = g.Tool.ROAD
	g._road_type = type
	g._drag_a = a
	g._drag_b = b
	g._tool_end()


func outil(t: int, a: Vector2i, b: Vector2i) -> void:
	g._tool = t
	g._drag_a = a
	g._drag_b = b
	g._tool_end()


func image(nom: String, but: Vector3, recul: float, cap: float) -> void:
	var d := OS.get_environment("IMAGES")
	if d == "":
		return
	g._ui_layer.visible = false
	g._goal_target = but * Vector3(1, 0, 1)
	g._target = g._goal_target
	g._goal_dist = recul
	g._dist_cam = recul
	g._goal_yaw = cap
	g._yaw = cap
	for _i in 60:
		g._update_camera(0.1)
	for _i in 4:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [d, nom])


func _essais() -> void:
	seed(5)
	if OS.get_environment("IMAGES") == "":
		await g._new_game(3, "Relief", 5000000.0, 64)
	else:
		g._ledger.open(5000000.0)
		g._ui._close_menu()
	g._set_speed(0.0)
	if OS.get_environment("IMAGES") != "":
		for e in ["ssao_enabled", "ssil_enabled", "ssr_enabled", "glow_enabled"]:
			g._env.set(e, false)
		g._sun.shadow_enabled = false
		g._probe.visible = false
	var N: int = g.N
	var R = g._relief
	check("rien d'aménagé au départ", not R.actif and R.save_data().is_empty() and not g._save_dict().has("relief"))
	# Colonne qui part de la première route et monte le plus haut.
	var mz := N >> 1
	var best := Vector2i(-1, 0)
	var haut := 0.0
	for x in range(8, N - 8):
		if g._road[mz * N + x] == 0:
			continue
		for s in [-1, 1]:
			var h := 0.0
			var sec := true
			for k in range(1, 24):
				var i: int = (mz + s * k) * N + x
				sec = sec and g._terrain[i] != g.T_WATER
				h = maxf(h, R.naturel(i))
			if sec and h > haut:
				haut = h
				best = Vector2i(x, s)
	check("colline trouvée près de la route", haut > 12.0, "%.1f m" % haut)
	var x0 := best.x
	var bout := Vector2i(x0, mz + best.y * 23)
	var cells: Array[Vector2i] = g._road_path(Vector2i(x0, mz), bout)
	var idx := cells.map(func(c): return c.y * N + c.x)
	var pentes := 0
	var boises := 0
	for i in idx:
		pentes += int(g._terrain[i] == g.T_HILL)
		boises += int(R.a_decor(i))
	# Prix annoncé = prix payé.
	g._tool = g.Tool.ROAD
	g._road_type = g.R_STREET
	g._drag_a = cells[0]
	g._drag_b = bout
	var prevu: int = g._preview_cost()
	var avant: float = g._money
	var t0 := Time.get_ticks_usec()
	g._tool_end()
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	check("prix annoncé = prix payé, terrassement compris", is_equal_approx(avant - g._money, prevu) and prevu == 23 * int(g.ROAD_COST[1]) + pentes * R.COUT_PENTE, "%d € pour %d cases en pente" % [prevu, pentes])
	var monte := 0.0
	var pmax := 0.0
	var trous := 0
	for k in idx.size():
		trous += int(g._road[idx[k]] == 0)
		monte = maxf(monte, R.niv[idx[k]])
		if k > 0:
			pmax = maxf(pmax, absf(R.niv[idx[k]] - R.niv[idx[k - 1]]))
	check("la route passe sur la colline, à sa hauteur", trous == 0 and monte > 8.0, "jusqu'à %.1f m (sommet %.1f)" % [monte, haut])
	check("pente limitée", pmax <= R.PENTE + 0.11, "%.1f m par case" % pmax)
	# Continuité de la chaussée d'une case à l'autre.
	var saut := 0.0
	for k in range(1, idx.size()):
		var c: Vector3 = (g._cell_pos(cells[k - 1].x, cells[k - 1].y) + g._cell_pos(cells[k].x, cells[k].y)) * 0.5
		saut = maxf(saut, absf(R.voie(c.x, c.z - 0.01) - R.voie(c.x, c.z + 0.01)))
	check("chaussée continue, sans marche", saut < 0.06, "%.3f m" % saut)
	var reste := 0
	for i in idx:
		reste += int(R.a_decor(i))
	check("arbres et rochers de la route retirés", boises > 0 and reste == 0, "%d case(s) boisée(s)" % boises)
	await process_frame
	R.appliquer()
	t0 = Time.get_ticks_usec()
	R._refaire_sol(idx)
	print("  mesure : tracé %.0f ms, sol de %d cases %.0f ms" % [ms, idx.size(), (Time.get_ticks_usec() - t0) / 1000.0])
	# Le sol affiché ne traverse jamais la chaussée.
	var perce := 0
	if g._t3d_node:
		var data: Object = g._t3d_node.get("data")
		var pas: float = g._rsize * g.CELL / g.T3D_RES
		var lu := func(kx: float, kz: float) -> float:
			return data.call("get_height", Vector3((kx + 0.25) * pas - g._rsize * 6.0, 0, (kz + 0.25) * pas - g._rsize * 6.0))
		for i in idx:
			var c: Vector3 = g._cell_pos(i % N, i / N)
			for dx in [-5.9, -5.0, -2.0, 0.0, 2.0, 5.0, 5.9]:
				for dz in [-5.9, -5.0, -2.0, 0.0, 2.0, 5.0, 5.9]:
					var u: float = (c.x + dx + g._rsize * 6.0) / pas
					var v: float = (c.z + dz + g._rsize * 6.0) / pas
					var h: float = lerpf(lerpf(lu.call(floorf(u), floorf(v)), lu.call(floorf(u) + 1, floorf(v)), u - floorf(u)),
						lerpf(lu.call(floorf(u), floorf(v) + 1), lu.call(floorf(u) + 1, floorf(v) + 1), u - floorf(u)), v - floorf(v))
					perce += int(h > R.voie(c.x + dx, c.z + dz) + 0.02)
		check("le sol ne perce pas la chaussée", perce == 0, "%d point(s)" % perce)
	# Autour de la route, la colline est taillée : pas de paroi au-dessus de la chaussée.
	var paroi := 0.0
	for i in idx:
		var c: Vector3 = g._cell_pos(i % N, i / N)
		paroi = maxf(paroi, g._ground_h(c.x + 9.0, c.z) - R.niv[i])
	check("bords taillés en talus", paroi <= 3.0 * R.RAIDEUR + 0.1, "%.1f m à 3 m du bord" % paroi)
	# Zones sur la pente, puis bâtiments.
	var ha := -1
	for k in range(idx.size() - 1, 0, -1):
		if R.niv[idx[k]] > monte - 1.0:
			ha = k
	var za := Vector2i(x0 + 1, mini(cells[1].y, bout.y))
	var zb := Vector2i(x0 + 3, maxi(cells[1].y, bout.y))
	var n0 := 0
	outil(g.Tool.RES, za, zb)
	for i in g._cases(za, zb - za + Vector2i.ONE):
		n0 += int(g._zone[i] == g.Z_RES and g._terrain[i] == g.T_HILL)
	check("zones acceptées sur la pente", n0 > 10, "%d cases" % n0)
	var poses := 0
	for k in range(1, idx.size()):
		var i: int = cells[k].y * N + x0 + 1
		if g._zone[i] == g.Z_RES and g._lot[i] < 0 and g._place_lot(i, g.Z_RES):
			poses += 1
	var faux := 0
	var hauts := 0
	var decor := 0
	for b in g._bld.values():
		for i in g._cases(Vector2i(b.x, b.z), Vector2i(b.w, b.d)):
			faux += int(absf(R.niv[i] - (R.niv[int(b.road)] if R.etat[i] == R.TERRASSE else 0.0)) > 0.05)
			decor += int(R.a_decor(i))
		hauts += int(g._cell_pos(b.x + (b.w - 1) * 0.5, b.z + (b.d - 1) * 0.5).y > 5.0)
		b.build = 0.0
	check("bâtiments posés en hauteur, au niveau de leur rue", poses > 3 and hauts > 0 and faux == 0, "%d posés, %d au-dessus de 5 m, %d faux" % [poses, hauts, faux])
	check("arbres et rochers des lots retirés", decor == 0)
	# Service sur la pente.
	g._svc_type = g.S_PARK
	var sv := Vector2i(x0 - 1, cells[ha].y)
	var nb: int = g._bld.size()
	var pc: int = R.cout([sv.y * N + sv.x])
	avant = g._money
	outil(g.Tool.SERVICE, sv, sv)
	check("service posé sur la pente", g._bld.size() == nb + 1 and absf(g._cell_pos(sv.x, sv.y).y - R.niv[idx[ha]]) < 0.05 and is_equal_approx(avant - g._money, g.SVC[g.S_PARK].cost + pc))
	g._undo_last()
	check("annuler rend la pente et ses arbres", g._bld.size() == nb and R.etat[sv.y * N + sv.x] == R.NATUREL and is_equal_approx(g._money, avant))
	outil(g.Tool.SERVICE, sv, sv)
	# Défricher sans construire.
	var boise := -1
	for i in N * N:
		if R.a_decor(i):
			boise = i
			break
	var cb := Vector2i(boise % N, boise / N)
	avant = g._money
	outil(g.Tool.ERASE, cb, cb)
	check("« Effacer » retire arbres et rochers", boise >= 0 and not R.a_decor(boise) and R.etat[boise] == R.DEFRICHE and is_equal_approx(avant - g._money, g.COST_ERASE))
	g._undo_last()
	check("annuler les replante", R.a_decor(boise))
	outil(g.Tool.ERASE, cb, cb)
	# Hauteur vue par la souris : viser le haut de la route donne sa case.
	g._goal_target = g._cell_pos(cells[ha].x, cells[ha].y) * Vector3(1, 0, 1)
	g._target = g._goal_target
	g._goal_dist = 260.0
	g._dist_cam = 260.0
	for _i in 60:
		g._update_camera(0.1)
	var cc: Vector3 = g._cell_pos(cells[ha].x, cells[ha].y)
	cc.y = R.voie(cc.x, cc.z)
	check("case visée = case sous le curseur, en hauteur", g._cell_at(g._cam.unproject_position(cc)) == cells[ha], "%s / %s" % [g._cell_at(g._cam.unproject_position(cc)), cells[ha]])
	# Véhicules : hauteur et pente.
	g._sync_traffic(true)
	g._sim.set_relief([R.h0.duplicate(), R.gx.duplicate(), R.gz.duplicate()], R.hmax())
	for _i in (60 if OS.get_environment("IMAGES") == "" else 12):
		await process_frame
	check("réseau des voitures à la bonne hauteur", g._sim._relief.size() == 3 and g._sim._relief[0] == R.h0)
	await image("relief_vue", g._cell_pos(x0, cells[ha].y), 230.0, 0.9)
	await image("relief_rue", g._cell_pos(x0, cells[ha].y), 70.0, 0.5)
	await image("relief_large", g._cell_pos(x0, cells[ha].y), 520.0, 0.9)
	if OS.get_environment("IMAGES") != "":
		quit()
		return
	# Sauvegarde et chargement.
	var sauve: Array = R.save_data()
	var plans: PackedFloat32Array = R.h0.duplicate()
	check("sauvegarde écrite", g._save(4) and not sauve.is_empty(), "%d cases" % (sauve.size() / 3))
	await g._new_game(3, "Autre", 50000.0, 64)
	check("nouvelle partie : relief vierge", not R.actif and R.save_data().is_empty())
	await g._load(4)
	await process_frame
	check("chargement : mêmes terrasses, mêmes routes", R.save_data() == sauve and R.h0 == plans)
	print("TEST RELIEF : %d réussis, %d échecs" % [ok, ko])
	quit(int(ko > 0))
