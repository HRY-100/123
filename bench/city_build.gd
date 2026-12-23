extends "res://bench/city_terrain.gd"
## Construction : routes et leur habillage, lots et bâtiments, services, chantiers, pastilles.
## (Partie de la scène de jeu ; voir city_data.gd.)

const Defense := preload("res://bench/defense.gd")   # Age Of Serenity : bâtiments militaires


## Une première route gratuite pour démarrer (ponts compris ; la rangée centrale ne
## traverse jamais de colline).
func _start_roads() -> void:
	var row := (N >> 1) * N
	var x0 := 0
	var x1 := N - 1
	while x0 < N and _terrain[row + x0] == T_WATER:  # pas de pont vers le large
		x0 += 1
	while x1 > x0 and _terrain[row + x1] == T_WATER:
		x1 -= 1
	for x in range(x0, x1 + 1):
		_road[row + x] = R_STREET   # route communale (l'avenue se débloque au palier Bourg)
	_on_roads_changed()


func _build_city() -> void:
	_relief = preload("res://bench/relief.gd").new()
	_relief.name = "Relief"
	_relief.game = self
	add_child(_relief)
	_alloc_grids()
	_build_curve_meshes()
	await _souffler()
	_meshes = [_building_mesh(0), _building_mesh(1), _building_mesh(2)]
	await _souffler()
	await _build_city_rest()


## Grilles de la carte (N × N) et tableaux par quartier : au démarrage et à chaque
## changement de taille de carte (_set_map_size).
func _alloc_grids() -> void:
	_terrain.resize(N * N)   # rempli par _generate_terrain
	_relief.vider()
	_road.resize(N * N)
	_road.fill(0)
	_zone.resize(N * N)
	_zone.fill(0)
	_zdens.resize(N * N)
	_zdens.fill(0)
	_oneway.resize(N * N)
	_oneway.fill(0)
	_rbt.resize(N * N)
	_rbt.fill(0)
	_lot.resize(N * N)
	_lot.fill(-1)
	_dist.resize(N * N)
	_dist.fill(99)
	_cov.resize(COV_SLOTS * N * N)
	_crime.resize(N * N)
	_lit.resize(N * N)
	_lit.fill(1.0)
	@warning_ignore("integer_division")
	var qn := (N / Q_SIZE) * (N / Q_SIZE)
	_q_unemp.resize(qn)
	_q_crime.resize(qn)
	_q_relief.resize(qn)
	_q_relief.fill(0.0)
	_misery.resize(N * N)
	_pollution.resize(N * N)
	_air_src.resize(N * N)   # I-07-05
	_noise.resize(N * N)
	_land.resize(N * N)
	_land_use.resize(N * N)   # I-04-03 : valeur d'usage (avant le terme de tension)
	_land_m.resize(qn)
	_land_m.fill(1.0)


func _build_city_rest() -> void:
	var km := _kit_mats
	_mod_meshes = {
		"window": Kit.window_module(km), "balcony": Kit.balcony_module(km), "shop": Kit.shopfront_module(km),
		"lobby": Kit.lobby_module(km), "hvac": Kit.hvac_module(km),
		"door": Kit.roller_door_module(km), "ribbon": Kit.ribbon_window_module(km),
		"chimney": Kit.chimney_module(km), "tank": Kit.tank_module(km), "skylight": Kit.skylight_module(km),
		"barn": Kit.barn_module(km), "silo": Kit.silo_module(km), "greenhouse": Kit.greenhouse_module(km),
		"lamp": Kit.lamp_module(km), "pool": Kit.lamp_pool(km),
		"water_tower": Kit.water_tower_module(km), "cross": Kit.cross_sign_module(km),
		"band_blue": Kit.band_sign_module(km, "sign_blue"), "band_red": Kit.band_sign_module(km, "sign_red"),
		"band_white": Kit.band_sign_module(km, "sign_white"), "park": Kit.park_module(km),
		"roof_tile": Kit.gable_roof_module(km, "roof_tile"), "roof_slate": Kit.gable_roof_module(km, "roof_slate"),
		"clock": Kit.clock_tower_module(km), "stadium": Kit.stadium_module(km), "plaza": Kit.plaza_module(km),
		"big_park": Kit.big_park_module(km), "bench": Kit.street_bench_module(km), "bin": Kit.bin_module(km),
		"bus": Kit.bus_stop_module(km), "barrier": Kit.barrier_module(km), "median": Kit.median_module(km), "rbt": Kit.roundabout_module(km),
		"bridge": Kit.bridge_module(km), "railing": Kit.railing_module(km), "fire": Kit.fire_module(km),
		"ubox": Kit.unit_box_module(km), "scaffold": Kit.scaffold_module(km), "crane": Kit.crane_module(km),
		"tent": Kit.tent_module(km), "soup": Kit.soup_kitchen_module(km), "parabole": Defense.parabole(km),
	}
	await _souffler()
	_load_extra_textures()
	await _souffler()
	# Grues de chantier : dessinées à part pour pouvoir tourner (voir _update_cranes).
	_crane_mm = MultiMesh.new()
	_crane_mm.transform_format = MultiMesh.TRANSFORM_3D
	_crane_mm.use_custom_data = true
	_crane_mm.mesh = _mod_meshes.crane
	_crane_mm.instance_count = 64
	_crane_mm.visible_instance_count = 0
	var cmmi := MultiMeshInstance3D.new()
	cmmi.name = "Grues"
	cmmi.multimesh = _crane_mm
	cmmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(cmmi)
	var rsh := Shader.new()
	rsh.code = ROAD_SHADER
	var rmat := ShaderMaterial.new()
	rmat.shader = rsh
	var ra := _tex("road", "albedo")
	var rn := _tex("road", "normal")
	var rr := _tex("road", "rough")
	rmat.set_shader_parameter("has_tex", ra != null and rn != null and rr != null)
	if ra and rn and rr:
		rmat.set_shader_parameter("albedo_tex", ra)
		rmat.set_shader_parameter("normal_tex", rn)
		rmat.set_shader_parameter("rough_tex", rr)
	rmat.set_shader_parameter("tile", road_tile_m)
	_road_mat = rmat
	var csh := Shader.new()
	csh.code = CONTACT_SHADER
	_contact_mat = ShaderMaterial.new()
	_contact_mat.shader = csh
	_curb_mat = StandardMaterial3D.new()
	_curb_mat.albedo_color = Color(0.68, 0.67, 0.64)
	_curb_mat.roughness = 0.85
	await _souffler()
	_slab_mat = _pbr_material("sidewalk", sidewalk_tile_m, Color(0.55, 0.55, 0.53), 0.9)
	_mark_mat = StandardMaterial3D.new()
	_mark_mat.albedo_color = Color(0.92, 0.92, 0.88)
	_mark_mat.roughness = 0.7
	_overlay_mat = StandardMaterial3D.new()
	_overlay_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_overlay_mat.vertex_color_use_as_albedo = true
	_overlay_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var zsh := Shader.new()
	zsh.code = ZONE_LOT_SHADER
	var zmat := ShaderMaterial.new()
	zmat.shader = zsh
	_zone_mmi = _plain_mmi("Zones", zmat)
	var preview_mat: StandardMaterial3D = _overlay_mat.duplicate()
	preview_mat.no_depth_test = true  # l'aperçu reste visible même par-dessus les bâtiments
	preview_mat.render_priority = 10
	_preview_mmi = _plain_mmi("Apercu", preview_mat)
	var view_mat: StandardMaterial3D = preview_mat.duplicate()
	view_mat.render_priority = 5
	_view_mmi = _plain_mmi("VueThematique", view_mat)
	var tuto_mat: StandardMaterial3D = preview_mat.duplicate()
	tuto_mat.render_priority = 9
	_tuto_mmi = _plain_mmi("CasesTutoriel", tuto_mat)


func _plain_mmi(node_name: String, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var plane := PlaneMesh.new()
	plane.size = Vector2(CELL, CELL)
	mm.mesh = plane
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var size := N * CELL
	mmi.custom_aabb = AABB(Vector3(-size, -1.0, -size), Vector3(size * 2.0, 400.0, size * 2.0))
	add_child(mmi)
	return mmi


func _road_path(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var dx := absi(b.x - a.x)
	var dz := absi(b.y - a.y)
	if mini(dx, dz) >= 2:
		# Tracé en biais : escalier de cases au plus près de la droite A → B (les virages
		# arrondis lissent l'aspect ; les voitures suivent les cases).
		var out_d: Array[Vector2i] = [a]
		var p := a
		while p != b:
			var best := p
			var best_e := INF
			for step in [Vector2i(signi(b.x - a.x), 0), Vector2i(0, signi(b.y - a.y))]:
				var c: Vector2i = p + step
				if step == Vector2i.ZERO or (step.x != 0 and p.x == b.x) or (step.y != 0 and p.y == b.y):
					continue
				var e := absf(float((c.x - a.x) * (b.y - a.y) - (c.y - a.y) * (b.x - a.x)))
				if e < best_e:
					best_e = e
					best = c
			p = best
			out_d.append(p)
		return out_d
	var out: Array[Vector2i] = [a]
	var x := a.x
	while x != b.x:
		x += signi(b.x - a.x)
		out.append(Vector2i(x, a.y))
	var z := a.y
	while z != b.y:
		z += signi(b.y - a.y)
		out.append(Vector2i(b.x, z))
	return out


## Indices des cases d'une emprise.
func _cases(origin: Vector2i, size: Vector2i) -> Array:
	var out := []
	for z in range(maxi(0, origin.y), mini(N, origin.y + size.y)):
		for x in range(maxi(0, origin.x), mini(N, origin.x + size.x)):
			out.append(z * N + x)
	return out


func _fill_plain(mmi: MultiMeshInstance3D, cells: Array[Vector2i], col: Variant, y: float) -> void:
	var mm := mmi.multimesh
	mm.instance_count = 0
	mm.instance_count = cells.size()
	for i in cells.size():
		var c := cells[i]
		mm.set_instance_transform(i, _relief.carre(c.x, c.y, y))
		mm.set_instance_color(i, col if col is Color else col[i])


func _on_roads_changed() -> void:
	_clean_road_rules()
	_relief.tracer_plans()
	_road_fx_dirty = true
	if _routes:
		_routes.rebuild()   # itinéraires recalculés à la demande
	_road_count = 0
	for idx in N * N:
		if _road[idx] != 0:
			_road_count += 1
	_build_road_decor()
	if _fleet:
		_fleet.rebuild()
	_compute_access()
	_on_zones_changed()
	_sync_traffic(true)


# --- Sens uniques et ronds-points (phase 3b) ------------------------------------------------

func _zero_grid() -> PackedByteArray:
	var g := PackedByteArray()
	g.resize(N * N)
	g.fill(0)
	return g


## Nombre de routes voisines d'une case.
func _road_degree(idx: int) -> int:
	var x := idx % N
	@warning_ignore("integer_division")
	var z := idx / N
	return int(_has_road(x + 1, z)) + int(_has_road(x - 1, z)) + int(_has_road(x, z + 1)) + int(_has_road(x, z - 1))


## Un rond-point se pose sur un carrefour (3 branches ou plus) de rues ou d'avenues, sans
## autoroute qui y arrive.
func _roundabout_ok(idx: int) -> bool:
	var t := int(_road[idx])
	if (t != R_STREET and t != R_AVENUE) or _road_degree(idx) < 3:
		return false
	var x := idx % N
	@warning_ignore("integer_division")
	var z := idx / N
	for d in 4:
		var nx: int = x + [1, 0, -1, 0][d]
		var nz: int = z + [0, 1, 0, -1][d]
		if _has_road(nx, nz) and int(_road[nz * N + nx]) == R_HIGHWAY:
			return false
	return true


## Un sens unique se pose sur une case de rue qui n'est pas un carrefour.
func _oneway_ok(idx: int) -> bool:
	return int(_road[idx]) == R_STREET and _road_degree(idx) < 3


## Retire les règles devenues impossibles (route effacée ou changée, carrefour disparu).
func _clean_road_rules() -> void:
	if _oneway.size() != N * N:
		_oneway = _zero_grid()
	if _rbt.size() != N * N:
		_rbt = _zero_grid()
	for idx in N * N:
		if _oneway[idx] != 0 and not _oneway_ok(idx):
			_oneway[idx] = 0
		if _rbt[idx] != 0 and not _roundabout_ok(idx):
			_rbt[idx] = 0


## Cases d'un tracé de sens unique avec leur direction : [[case, direction], …] (rues
## hors carrefours seulement). La direction d'une case est celle du pas qui la quitte (la
## dernière case reprend celle du pas précédent).
func _oneway_plan(a: Vector2i, b: Vector2i) -> Array:
	var path := _road_path(a, b)
	var out := []
	for k in path.size():
		var p: Vector2i = path[k]
		var step: Vector2i = (path[k + 1] - p) if k + 1 < path.size() else (p - path[k - 1] if k > 0 else Vector2i.ZERO)
		if step == Vector2i.ZERO:
			continue
		var d := 0 if step.x > 0 else (2 if step.x < 0 else (1 if step.y > 0 else 3))
		var idx := p.y * N + p.x
		if _oneway_ok(idx):
			out.append([idx, d])
	return out


## Applique un tracé de sens unique. Si toutes les cases avaient déjà ce sens, le tracé
## rend le double sens. Renvoie le coût payé (-1 si rien à faire ou fonds insuffisants).
func _apply_oneway(a: Vector2i, b: Vector2i) -> int:
	var plan := _oneway_plan(a, b)
	if plan.is_empty():
		_show_toast("Sens unique : tracez le long d'une rue (pas sur une avenue, une autoroute ni un carrefour)")
		return -1
	var same := true
	for e in plan:
		same = same and int(_oneway[int(e[0])]) == int(e[1]) + 1
	var cost := plan.size() * int(ROAD_COST[R_ONEWAY])
	if same:
		cost = 0
	if not _pay(cost, "sens unique sur %d cases" % plan.size()):
		return -1
	var rec := _undo_begin("sens unique", cost)
	for e in plan:
		_oneway[int(e[0])] = 0 if same else int(e[1]) + 1
	_undo_push(rec)
	if same:
		_show_toast("Double sens rétabli sur %d cases" % plan.size())
	_on_roads_changed()
	return cost


## Pose ou retire un rond-point sur le carrefour cliqué.
func _toggle_roundabout(c: Vector2i) -> void:
	var idx := c.y * N + c.x
	if idx < 0 or idx >= N * N:
		return
	if _rbt[idx] != 0:
		var rec0 := _undo_begin("retrait du rond-point", 0)
		_rbt[idx] = 0
		_undo_push(rec0)
		_show_toast("Rond-point retiré : le carrefour reprend sa règle (feux, stop ou priorité à droite)")
		_on_roads_changed()
		return
	if not _roundabout_ok(idx):
		_show_toast("Rond-point : cliquez sur un carrefour de rues ou d'avenues (3 branches ou plus, sans autoroute)")
		return
	if not _pay(int(ROAD_COST[R_ROUNDABOUT]), "rond-point"):
		return
	var rec := _undo_begin("rond-point", int(ROAD_COST[R_ROUNDABOUT]))
	_rbt[idx] = 1
	_undo_push(rec)
	_on_roads_changed()


## Distance de chaque case à la route la plus proche (parcours en largeur).
func _compute_access() -> void:
	_dist.fill(99)
	var q: Array[int] = []
	for idx in N * N:
		if _road[idx] == R_STREET or _road[idx] == R_AVENUE:
			_dist[idx] = 0
			q.append(idx)
	var head := 0
	while head < q.size():
		var i := q[head]
		head += 1
		var d := _dist[i]
		if d >= ACCESS:
			continue
		var x := i % N
		@warning_ignore("integer_division")
		var z := i / N
		for nb in [Vector2i(x + 1, z), Vector2i(x - 1, z), Vector2i(x, z + 1), Vector2i(x, z - 1)]:
			if nb.x < 0 or nb.y < 0 or nb.x >= N or nb.y >= N:
				continue
			var j: int = nb.y * N + nb.x
			if _dist[j] > d + 1:
				_dist[j] = d + 1
				q.append(j)


func _on_zones_changed() -> void:
	var cells: Array[Vector2i] = []
	var cols: Array[Color] = []
	_candidates.clear()
	for idx in N * N:
		if _zone[idx] == 0 or _road[idx] != 0 or _lot[idx] >= 0:
			continue
		@warning_ignore("integer_division")
		cells.append(Vector2i(idx % N, idx / N))
		if _dist[idx] > ACCESS:
			cols.append(NO_ACCESS)   # non desservie : rien ne poussera ici
		else:
			var zc: Color = ZONE_COLORS[_zone[idx]]
			zc.a *= [0.65, 1.0, 1.45][int(_zdens[idx])]   # plus la zone est dense, plus la teinte est soutenue
			cols.append(zc)
			_candidates.append(idx)
	_fill_plain(_zone_mmi, cells, cols, 0.04)


## Empreinte des cases de route allumées (phase 4) : les lampadaires sont redessinés quand
## elle change.
func _lit_signature() -> int:
	var sig := 7
	var sized := _lit.size() == N * N
	for idx in N * N:
		if _road[idx] != 0 and (not sized or _lit[idx] > 0.0):
			sig = (sig * 31 + idx + 1) & 0x3FFFFFFF
	return sig


## Habillage des routes : asphalte, trottoirs (virages arrondis), marquage, passages
## piétons, lampadaires ; terre-plein planté des avenues ; séparateurs d'autoroute ; ponts ;
## mobilier urbain (bancs, corbeilles, abribus, arbres d'alignement).
func _build_road_decor() -> void:
	_lit_sig = _lit_signature()
	if _road_root:
		_road_root.queue_free()
	_road_root = Node3D.new()
	_road_root.name = "Routes"
	add_child(_road_root)
	var asphalt: Array[Transform3D] = []
	var asphalt_col: Array[Color] = []
	var curbs: Array[Transform3D] = []
	var walks: Array[Transform3D] = []
	var curves_o: Array[Transform3D] = []
	var curves_i: Array[Transform3D] = []
	var marks: Array[Transform3D] = []
	var none: Array[Color] = []
	var mods := {}
	for key in ["lamp", "pool", "barrier", "median", "bridge", "railing", "bench", "bin", "bus", "rbt"]:
		var xs: Array[Transform3D] = []
		var ls: Array[float] = []
		mods[key] = {"xf": xs, "lit": ls}
	var tree_bins := {}
	var sides := [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT]
	var along_x := Basis()                          # module de 1 m le long de X
	var along_z := Basis(Vector3.UP, PI * 0.5)      # … tourné le long de Z
	for idx in N * N:
		var t := int(_road[idx])
		if t == 0:
			continue
		var x := idx % N
		@warning_ignore("integer_division")
		var z := idx / N
		var c := _cell_pos(x, z)
		c.y = 0.0   # dessiné à plat, posé sur la pente à la fin (relief.gd)
		var bridge := _terrain[idx] == T_WATER
		asphalt.append(Transform3D(Basis.from_scale(Vector3(CELL, 1.0, CELL)), c + Vector3(0, 0.02, 0)))
		var sz := _has_road(x, z + 1) and _has_road(x, z - 1) and not _has_road(x + 1, z) and not _has_road(x - 1, z)
		var sx := _has_road(x + 1, z) and _has_road(x - 1, z) and not _has_road(x, z + 1) and not _has_road(x, z - 1)
		asphalt_col.append(Color(1.0 if sz else 0.0, 1.0 if sx else 0.0, 1.0 if t >= R_AVENUE else 0.0))
		if bridge:
			_push(mods.bridge, Basis(), c, 0.0)
		var nb := [_has_road(x, z + 1), _has_road(x, z - 1), _has_road(x + 1, z), _has_road(x - 1, z)]
		var count := int(nb[0]) + int(nb[1]) + int(nb[2]) + int(nb[3])
		var straight_z: bool = nb[0] and nb[1] and not nb[2] and not nb[3]
		var straight_x: bool = nb[2] and nb[3] and not nb[0] and not nb[1]
		var corner: bool = count == 2 and not straight_x and not straight_z
		var axis := along_z if straight_z else along_x

		if t == R_HIGHWAY:
			# Autoroute : pas de trottoir ; séparateurs béton sur les bords libres et au centre.
			for sd in 4:
				if nb[sd]:
					continue
				var dir: Vector3 = sides[sd]
				var b := along_x if absf(dir.z) > 0.5 else along_z
				_push(mods.barrier, b * Basis.from_scale(Vector3(CELL, 1, 1)), c + dir * 5.6, 0.0)
			if straight_x or straight_z:
				_push(mods.barrier, axis * Basis.from_scale(Vector3(CELL, 1, 1)), c, 0.0)
				for o in [-4.6, 4.6]:  # lignes de rive continues
					var size := Vector3(0.15, 0.02, CELL) if straight_z else Vector3(CELL, 0.02, 0.15)
					var off := Vector3(o, 0.035, 0) if straight_z else Vector3(0, 0.035, o)
					marks.append(Transform3D(Basis.from_scale(size), c + off))
				for o in [-2.3, 2.3]:  # lignes de voie discontinues
					for k in [-3.0, 3.0]:
						var size := Vector3(0.12, 0.02, 3.0) if straight_z else Vector3(3.0, 0.02, 0.12)
						var off := Vector3(o, 0.035, k) if straight_z else Vector3(k, 0.035, o)
						marks.append(Transform3D(Basis.from_scale(size), c + off))
			continue

		# Rue et avenue.
		var walk_side := Vector3.ZERO
		if corner:
			# Virage arrondi.
			var dx := Vector3.RIGHT if nb[2] else Vector3.LEFT
			var dz := Vector3.BACK if nb[0] else Vector3.FORWARD
			var ang := 0.0
			if dx == Vector3.RIGHT and dz == Vector3.FORWARD:
				ang = PI * 0.5
			elif dx == Vector3.LEFT and dz == Vector3.FORWARD:
				ang = PI
			elif dx == Vector3.LEFT and dz == Vector3.BACK:
				ang = PI * 1.5
			var r := Basis(Vector3.UP, ang)
			var xf := Transform3D(r, c + r * Vector3(6, 0, 6))
			curves_o.append(xf)
			curves_i.append(xf)
			var lamp_pos := c + r * Vector3(-1.8, 0.15, -1.8)
			_push(mods.lamp, r * Basis(Vector3.UP, PI * 0.25), lamp_pos, 1.0)
			_push(mods.pool, Basis(), c + r * Vector3(-0.6, 0.0, -0.6), 0.0)
			if bridge:
				for e in [[Vector3(-6, 0, 0), along_z], [Vector3(0, 0, -6), along_x]]:
					_push(mods.railing, r * e[1] * Basis.from_scale(Vector3(CELL, 1, 1)), c + r * (e[0] + Vector3(0, 0.15, 0)) - r * Vector3(0.05, 0, 0.05), 0.0)
		else:
			for sd in 4:
				if nb[sd]:
					continue
				# Trottoir le long des bords qui ne donnent pas sur une autre route.
				var dir: Vector3 = sides[sd]
				var along := Vector3(absf(dir.z), 0, absf(dir.x))
				# Avenue (phase 3b) : chaussée élargie à 2 voies par sens, trottoir de 0,9 m.
				var ww := 0.9 if t == R_AVENUE else 2.0
				var wc := 5.55 if t == R_AVENUE else 5.0
				var size := along * CELL + Vector3(absf(dir.x), 0, absf(dir.z)) * ww + Vector3(0, 0.15, 0)
				walks.append(Transform3D(Basis.from_scale(size), c + dir * wc + Vector3(0, 0.075, 0)))
				# Bordure de trottoir (pierre claire) côté chaussée.
				var csize := along * CELL + Vector3(absf(dir.x), 0, absf(dir.z)) * 0.25 + Vector3(0, 0.17, 0)
				curbs.append(Transform3D(Basis.from_scale(csize), c + dir * (5.05 if t == R_AVENUE else 4.1) + Vector3(0, 0.085, 0)))
				if bridge:
					var b := along_x if absf(dir.z) > 0.5 else along_z
					_push(mods.railing, b * Basis.from_scale(Vector3(CELL, 1, 1)), c + dir * 5.95 + Vector3(0, 0.15, 0), 0.0)
				if walk_side == Vector3.ZERO or _rng_hash(x, z, sd) < 0.5:
					walk_side = dir
		if straight_z or straight_x:
			if t == R_AVENUE:
				# Terre-plein central étroit (1 m), planté une case sur deux ; 2 voies par sens
				# séparées par une ligne discontinue.
				_push(mods.median, axis * Basis.from_scale(Vector3(CELL, 1, 0.42)), c, 0.0)
				if not bridge and (x + z) % 2 == 0:
					_add_tree(tree_bins, x, z, c + Vector3(0, 0.25, 0), 0.7)
				for o in [-2.7, 2.7]:
					for k in [-3.0, 3.0]:
						var size := Vector3(0.12, 0.02, 3.0) if straight_z else Vector3(3.0, 0.02, 0.12)
						var off := Vector3(o, 0.035, k) if straight_z else Vector3(k, 0.035, o)
						marks.append(Transform3D(Basis.from_scale(size), c + off))
			elif _oneway.size() == N * N and _oneway[idx] != 0:
				# Sens unique : deux flèches au sol dans le sens permis, pas de ligne médiane.
				_oneway_arrows(marks, c, int(_oneway[idx]) - 1)
			else:
				for o in [-3.0, 3.0]:  # ligne médiane discontinue
					var size := Vector3(0.15, 0.02, 2.5) if straight_z else Vector3(2.5, 0.02, 0.15)
					var off := Vector3(0, 0.035, o) if straight_z else Vector3(o, 0.035, 0)
					marks.append(Transform3D(Basis.from_scale(size), c + off))
		elif count >= 3:
			if _rbt.size() == N * N and _rbt[idx] != 0:
				# Rond-point : îlot central planté et anneau peint.
				_push(mods.rbt, Basis(), c, 0.0)
				if not bridge:
					_add_tree(tree_bins, x, z, c + Vector3(0, 0.28, 0), 0.6)
				for k in 12:
					var ang := k * TAU / 12.0
					var p := c + Vector3(cos(ang), 0, sin(ang)) * 3.3 + Vector3(0, 0.035, 0)
					marks.append(Transform3D(Basis(Vector3.UP, -ang) * Basis.from_scale(Vector3(0.12, 0.02, 1.0)), p))
			# Carrefour : passages piétons sur chaque branche (sauf vers une autoroute).
			for sd in 4:
				if not nb[sd]:
					continue
				var dir: Vector3 = sides[sd]
				var ni := (z + int(dir.z)) * N + x + int(dir.x)
				if _road[ni] == R_HIGHWAY:
					continue
				var across := Vector3(absf(dir.z), 0, absf(dir.x))
				for k in 5:
					var size := across * 0.5 + Vector3(absf(dir.x), 0, absf(dir.z)) * 2.2 + Vector3(0, 0.02, 0)
					marks.append(Transform3D(Basis.from_scale(size), c + dir * 4.6 + across * (-3.0 + k * 1.5) + Vector3(0, 0.035, 0)))
		if walk_side == Vector3.ZERO:
			continue
		# Lampadaires (une case sur deux ; des deux côtés sur les avenues).
		var face_road := Basis(Vector3.UP, atan2(-walk_side.x, -walk_side.z))  # +Z vers la chaussée
		var lamp_sides := [walk_side]
		if t == R_AVENUE and (straight_x or straight_z):
			lamp_sides.append(-walk_side)
		if (x + z) % 2 == 0:
			for ws in lamp_sides:
				var w: Vector3 = ws
				var lw := 5.55 if t == R_AVENUE else 5.0
				var on := _lit.size() != N * N or _lit[idx] > 0.0   # phase 4 : rue sans courant, lampadaire éteint
				_push(mods.lamp, Basis(Vector3.UP, atan2(-w.x, -w.z)), c + w * lw + Vector3(0, 0.15, 0), 1.0 if on else 0.0)
				if on:
					_push(mods.pool, Basis(), c + w * (lw - 1.25), 0.0)
		elif not bridge:
			# Mobilier urbain sur les cases sans lampadaire.
			var along := Vector3(absf(walk_side.z), 0, absf(walk_side.x))
			var hsh := _rng_hash(x, z, 7)
			var fw := 5.75 if t == R_AVENUE else 5.3
			if t == R_AVENUE and hsh < 0.18:
				_push(mods.bus, face_road, c + walk_side * (fw + 0.1) + Vector3(0, 0.15, 0), 0.0)
			elif hsh < 0.45:
				_push(mods.bench, face_road, c + walk_side * fw + along * 2.0 + Vector3(0, 0.15, 0), 0.0)
				_push(mods.bin, Basis(), c + walk_side * fw - along * 1.2 + Vector3(0, 0.15, 0), 0.0)
			elif t == R_STREET and hsh < 0.8:
				_add_tree(tree_bins, x, z, c + walk_side * 5.1 + Vector3(0, 0.15, 0), 0.75)
	if _relief.actif:
		for l in [asphalt, curbs, walks, marks]:
			_relief.incliner(l, true)
		_relief.incliner(curves_o, true, true)
		_relief.incliner(curves_i, true, true)
		for key in mods.keys():
			_relief.incliner(mods[key].xf, key in ["pool", "barrier", "median", "bridge", "railing", "rbt"])
		for key in tree_bins.keys():
			_relief.incliner(tree_bins[key][0], false)
	var unit := BoxMesh.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.0, 1.0)
	if not asphalt.is_empty():
		_road_root.add_child(_make_mmi(plane, _road_mat, asphalt, asphalt_col, 0.0, 0.0, false, "Asphalte"))
	if not curbs.is_empty():
		_road_root.add_child(_make_mmi(unit, _curb_mat, curbs, none, 0.0, 250.0, false, "Bordures"))
	if not walks.is_empty():
		_road_root.add_child(_make_mmi(unit, _slab_mat, walks, none, 0.0, 0.0, false, "Trottoirs"))
	if not curves_o.is_empty():
		_road_root.add_child(_make_mmi(_curve_outer, _slab_mat, curves_o, none, 0.0, 0.0, false, "Virages"))
		_road_root.add_child(_make_mmi(_curve_inner, _slab_mat, curves_i, none, 0.0, 0.0, false, "ViragesInt"))
	if not marks.is_empty():
		_road_root.add_child(_make_mmi(unit, _mark_mat, marks, none, 0.0, 400.0, false, "Marquage"))
	var ranges := {"lamp": 350.0, "pool": 250.0, "barrier": 500.0, "median": 0.0, "bridge": 0.0, "railing": 300.0,
		"bench": 150.0, "bin": 120.0, "bus": 200.0, "rbt": 0.0}
	for key in mods.keys():
		if not mods[key].xf.is_empty():
			_road_root.add_child(_make_module_mmi(_mod_meshes[key], mods[key].xf, mods[key].lit, "Rue_" + key, ranges[key]))
	for key in tree_bins.keys():
		if _sol_nu:
			break   # corps non terraformé : pas d'arbre
		var e: Array = tree_bins[key]
		_road_root.add_child(_make_mmi(_tree0, null, e[0], e[1], 0.0, 90.0, true, "Alignement"))
		_road_root.add_child(_make_mmi(_tree1, null, e[0], e[1], 90.0, 350.0, false, "AlignementLoin"))


## Deux flèches peintes au sol dans la direction « d » (0 +x, 1 +z, 2 −x, 3 −z) : sens unique.
func _oneway_arrows(marks: Array[Transform3D], c: Vector3, d: int) -> void:
	var fwd := Vector3([1.0, 0.0, -1.0, 0.0][d], 0, [0.0, 1.0, 0.0, -1.0][d])
	var side := Vector3(-fwd.z, 0, fwd.x)
	var yaw := atan2(fwd.x, fwd.z)
	for lane in [-1.6, 1.6]:
		var base: Vector3 = c + side * float(lane) + Vector3(0, 0.036, 0)
		marks.append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(0.18, 0.02, 2.2)), base - fwd * 0.6))
		for sg in [-1.0, 1.0]:
			var hb := Basis(Vector3.UP, yaw + sg * 0.6) * Basis.from_scale(Vector3(0.18, 0.02, 1.1))
			marks.append(Transform3D(hb, base + fwd * 0.75 - (Basis(Vector3.UP, yaw + sg * 0.6) * Vector3(0, 0, 0.5))))


## Arbre d'alignement, regroupé par bloc pour que les niveaux de détail restent locaux.
func _add_tree(bins: Dictionary, x: int, z: int, pos: Vector3, size_mul: float) -> void:
	@warning_ignore("integer_division")
	var key := Vector2i(x / CHUNK, z / CHUNK)
	if not bins.has(key):
		var xa: Array[Transform3D] = []
		var ca: Array[Color] = []
		bins[key] = [xa, ca]
	var sc := size_mul * (0.9 + _rng_hash(x, z, 3) * 0.25)
	bins[key][0].append(Transform3D(Basis.from_scale(Vector3(sc, sc, sc)).rotated(Vector3.UP, _rng_hash(x, z, 5) * TAU), pos))
	var g := 0.85 + _rng_hash(x, z, 9) * 0.3
	bins[key][1].append(Color(0.2 * g, 0.36 * g, 0.15 * g))


# --- Croissance de la ville --------------------------------------------------------

func _spawn_one() -> void:
	for _attempt in 10:
		if _candidates.is_empty():
			return
		var i := _rng_croissance.randi() % _candidates.size()
		var idx := _candidates[i]
		var kind := int(_zone[idx])
		if kind == 0 or _road[idx] != 0 or _lot[idx] >= 0 or _dist[idx] > ACCESS:
			_drop_candidate(i)
			continue
		# La demande de la zone décide si quelqu'un veut construire ici.
		if _rng_croissance.randf() > maxf(_demand[kind], 0.06):
			continue
		if _place_lot(idx, kind):
			return
		_drop_candidate(i)  # aucune forme ne rentre avec une façade sur rue


func _drop_candidate(i: int) -> void:
	_candidates[i] = _candidates[_candidates.size() - 1]
	_candidates.pop_back()


## Cherche un lot (1×1, 2×1, 2×2 ou 2×3, dans les deux sens) contenant la case,
## entièrement libre, de la même zone, avec au moins un côté sur une route.
func _place_lot(idx: int, kind: int) -> bool:
	var cx := idx % N
	@warning_ignore("integer_division")
	var cz := idx / N
	var base_w: Array = SHAPE_WEIGHTS[kind]
	var dmul: Array = DENS_SHAPE_MUL[int(_zdens[idx])]
	var weights: Array[int] = []
	for s_i in 4:
		weights.append(maxi(1, int(round(base_w[s_i] * dmul[s_i] * 10.0))))
	var order: Array[int] = []
	var pool := [0, 1, 2, 3]
	while not pool.is_empty():  # tirage pondéré sans remise
		var total := 0
		for s in pool:
			total += weights[s]
		var r := _rng_croissance.randi() % maxi(total, 1)
		for s in pool:
			r -= weights[s]
			if r < 0:
				order.append(s)
				pool.erase(s)
				break
	for s in order:
		var shape: Vector2i = SHAPES[s]
		for flip in [false, true]:
			var w := shape.y if flip else shape.x
			var d := shape.x if flip else shape.y
			for oz in d:
				for ox in w:
					var x0 := cx - ox
					var z0 := cz - oz
					var face := _lot_frontage(x0, z0, w, d, kind)
					if face != Vector3.ZERO:
						_create_building(kind, x0, z0, w, d, face)
						return true
			if shape.x == shape.y:
				break
	return false


## Renvoie la direction de la rue bordant le lot (côté le plus desservi), ou ZERO si
## le lot n'est pas constructible.
func _lot_frontage(x0: int, z0: int, w: int, d: int, kind: int) -> Vector3:
	if x0 < 0 or z0 < 0 or x0 + w > N or z0 + d > N:
		return Vector3.ZERO
	var dens := int(_zdens[z0 * N + x0])
	for z in range(z0, z0 + d):
		for x in range(x0, x0 + w):
			var i := z * N + x
			if _zone[i] != kind or _road[i] != 0 or _lot[i] >= 0 or int(_zdens[i]) != dens:
				return Vector3.ZERO
			if kind == Z_RES and _environ and _environ.soil_blocked(i):   # I-07-05 : sol pollué (05_07 §C.3)
				return Vector3.ZERO
	var best := Vector3.ZERO
	var best_n := 0
	var n := 0
	for x in range(x0, x0 + w):
		n += int(_has_street(x, z0 + d))
	if n > best_n:
		best_n = n
		best = Vector3.BACK
	n = 0
	for x in range(x0, x0 + w):
		n += int(_has_street(x, z0 - 1))
	if n > best_n:
		best_n = n
		best = Vector3.FORWARD
	n = 0
	for z in range(z0, z0 + d):
		n += int(_has_street(x0 + w, z))
	if n > best_n:
		best_n = n
		best = Vector3.RIGHT
	n = 0
	for z in range(z0, z0 + d):
		n += int(_has_street(x0 - 1, z))
	if n > best_n:
		best = Vector3.LEFT
	return best


func _create_building(kind: int, x0: int, z0: int, w: int, d: int, face: Vector3) -> void:
	var cells := w * d
	var dens := int(_zdens[z0 * N + x0])
	var floors := _floors_for(kind, dens, cells, _land[z0 * N + x0])
	var pal: Array = PALETTE
	if kind == Z_OFF:
		pal = OFFICE_PALETTE
	elif kind == Z_IND:
		pal = IND_PALETTE
	elif kind == Z_AGRI:
		pal = CROP_COLORS
	var base: Color = pal[_rng_croissance.randi() % pal.size()]
	var k := _rng_croissance.randf_range(0.9, 1.05)
	var h := floors * 3.0 + 0.6
	if kind == Z_IND:
		var hr: Array = FLOOR_RANGE[Z_IND][dens]
		h = _rng_croissance.randf_range(float(hr[0]), float(hr[1]))
		floors = dens + 1
	var id: int = _registry.new_id("bid")
	var col := Color(base.r * k, base.g * k, base.b * k)
	_bld[id] = {"kind": kind, "x": x0, "z": z0, "w": w, "d": d, "floors": floors, "h": h,
		"face": face, "col": col, "base": col, "level": 1, "occ": OCC_OCCUPIED, "vacant_since": -1, "condemned_on": -1, "sat": 0.5,
		"power": false, "water": false, "road": -1, "dens": dens,
		"build": _build_days(kind, floors) * DAY_LENGTH}  # chantier : quelques jours
	_bld[id].build0 = _bld[id].build
	_bld[id].road = _frontage_road(_bld[id])
	_relief.lotir(_bld[id])   # terrasse et défrichage si le terrain est en pente
	for z in range(z0, z0 + d):
		for x in range(x0, x0 + w):
			_lot[z * N + x] = id
	_mark_dirty_cell(x0, z0)
	if _social:
		_social.on_built(id)


## Étages selon la zone, la densité, la taille du lot et la valeur foncière.
func _floors_for(kind: int, dens: int, cells: int, land: float) -> int:
	if kind == Z_AGRI or kind == Z_IND:
		return 1
	var r: Array = FLOOR_RANGE[kind][dens]
	var lo := int(r[0])
	var hi := int(r[1])
	var f := _rng_croissance.randi_range(lo, hi)
	# Grands lots un peu plus hauts, valeur foncière élevée : on construit plus haut.
	f = int(round(f * (0.85 + 0.08 * _shape_index(cells)) * (0.8 + 0.4 * land)))
	return clampi(f, lo, hi)


## Durée de chantier (jours de jeu) : quelques jours pour une maison, deux semaines pour une tour.
func _build_days(kind: int, floors: int) -> float:
	if kind == Z_AGRI:
		return 2.0
	if kind == Z_IND:
		return 4.0 + 1.5 * floors
	return 2.5 + 0.6 * floors


## Avancement d'un chantier (0 → 1).
func _build_progress(b: Dictionary) -> float:
	var total := maxf(float(b.get("build0", 0.0)), float(b.get("build", 0.0)))
	if total <= 0.0:
		return 1.0
	return clampf(1.0 - float(b.get("build", 0.0)) / total, 0.0, 1.0)


func _shape_index(cells: int) -> int:
	match cells:
		1: return 0
		2: return 1
		4: return 2
	return 3


func _remove_building(id: int) -> void:
	if not _bld.has(id):
		return
	var b: Dictionary = _bld[id]
	if int(b.kind) == Z_RES or int(b.kind) == S_SHELTER:   # I-04-04 : un foyer démoli renvoie ses hébergés à la rue
		_evict(id)
	for z in range(b.z, b.z + b.d):
		for x in range(b.x, b.x + b.w):
			_lot[z * N + x] = -1
	_mark_dirty_cell(b.x, b.z)
	_bld.erase(id)
	if _social:
		_social.on_removed(id, int(b.kind))


## Les habitants d'un logement perdu : relogés en ville, sinon foyer, tiers ou rue (I-04-02,
## 05_03 §C.8 ; citizens.evict). _homeless n'est plus touché ici : il est dérivé des ménages.
func _evict(id: int) -> void:
	if _citizens == null:
		return
	var n: int = _citizens.evict(id)
	_settle_demand = maxf(0.0, _settle_demand - n)


func _mark_dirty_cell(x: int, z: int) -> void:
	@warning_ignore("integer_division")
	_dirty[(z / CHUNK) * (N / CHUNK) + x / CHUNK] = true


## Reconstruit l'affichage d'un bloc (8 × 8 cases) : chaque bâtiment appartient au bloc
## de sa case d'origine.
func _rebuild_chunk(id: int) -> void:
	if _chunks.has(id):
		_chunks[id].queue_free()
		_chunks.erase(id)
	@warning_ignore("integer_division")
	var per := N / CHUNK
	var cx := id % per
	@warning_ignore("integer_division")
	var cz := id / per
	var bxf: Array[Transform3D] = []      # immeubles (façade)
	var bcol: Array[Color] = []
	var ixf: Array[Transform3D] = []      # bâtiments industriels (bardage)
	var icol: Array[Color] = []
	var slabs: Array[Transform3D] = []
	var fields: Array[Transform3D] = []
	var fcol: Array[Color] = []
	var none: Array[Color] = []
	var trees: Array[Transform3D] = []
	var tcol: Array[Color] = []
	var contact: Array[Transform3D] = []
	var contact_col: Array[Color] = []
	var mods := {}
	for key in _mod_meshes.keys():
		var xs: Array[Transform3D] = []
		var ls: Array[float] = []
		mods[key] = {"xf": xs, "lit": ls, "dmg": []}
	var bcus: Array[Color] = []           # état de chaque volume : x = dégâts, y = suie
	var cur_state := Color(0, 0, 0, 0)
	# Contexte des fonctions d'architecture (_lbox, _libox, _ltree…).
	_arch_ctx = {"bxf": bxf, "bcol": bcol, "ixf": ixf, "icol": icol, "trees": trees, "tcol": tcol, "fields": fields, "fcol": fcol}
	_arch_ctx.merge(Defense.volumes())
	_arch_mods = mods
	for bid in _bld.keys():
		var b: Dictionary = _bld[bid]
		if b.x / CHUNK != cx or b.z / CHUNK != cz:
			continue
		_pad_state(bcus, bxf.size(), mods, cur_state)
		cur_state = _bld_state(b)
		var center := _cell_pos(b.x + (b.w - 1) * 0.5, b.z + (b.d - 1) * 0.5)
		var lw: float = b.w * CELL
		var ld: float = b.d * CELL
		var saved := _rng.state
		_rng.seed = bid * 7919 + 17  # mêmes détails à chaque reconstruction
		if not (int(b.kind) in [Z_AGRI, S_PARK, L_PLAZA, L_BIGPARK, L_STADIUM, S_WATER]):
			var bw := lw - 2.0
			var bd := ld - 2.0
			contact.append(Transform3D(Basis.from_scale(Vector3(bw + 2.6, 1.0, bd + 2.6)), center + Vector3(0, 0.215, 0)))
			contact_col.append(Color(bw / 64.0, bd / 64.0, 0.0))
		var site := float(b.get("build", 0.0)) > 0.0 and int(b.kind) != Z_AGRI
		var reno := site and (bool(b.get("reno", false)) or int(b.kind) >= S_POWER)
		if site and not reno:
			# Chantier neuf, en 4 temps : terrassement → structure qui monte étage par étage
			# → façades sous échafaudage → démontage de l'échafaudage.
			var p := _build_progress(b)
			var cw := lw - 2.0
			var cd := ld - 2.0
			var bh: float = b.h
			_site_fence(b, center, lw, ld, mods)
			if p < 0.15:
				for z in range(b.z, b.z + b.d):
					for x in range(b.x, b.x + b.w):
						fields.append(Transform3D(Basis(), _cell_pos(x, z)))
						fcol.append(Color(0.36, 0.27, 0.18))   # terre retournée
				# Baraque de chantier et tas de terre.
				mods.ubox.xf.append(Transform3D(Basis.from_scale(Vector3(2.4, 2.6, 5.5)), center + Vector3(-cw * 0.3, 0.1, -cd * 0.3)))
				mods.ubox.lit.append(0.0)
				mods.ubox.xf.append(Transform3D(Basis.from_scale(Vector3(3.0, 1.2, 3.0)).rotated(Vector3.UP, 0.6), center + Vector3(cw * 0.25, 0.0, cd * 0.2)))
				mods.ubox.lit.append(0.0)
				_rng.state = saved
				continue
			if p < 0.75:
				var f := (p - 0.15) / 0.6
				var fl := maxi(1, int(ceil(f * float(b.floors))))
				var sh := maxf(3.0, minf(bh, fl * 3.0 + 0.6))
				slabs.append(Transform3D(Basis.from_scale(Vector3(lw - 0.3, 0.2, ld - 0.3)), center + Vector3(0, 0.1, 0)))
				# Ossature béton : planchers + noyau, un étage à la fois.
				mods.ubox.xf.append(Transform3D(Basis.from_scale(Vector3(cw * 0.92, sh, cd * 0.92)), center + Vector3(0, 0.2, 0)))
				mods.ubox.lit.append(0.0)
				mods.scaffold.xf.append(Transform3D(Basis.from_scale(Vector3(cw + 0.8, sh + 2.0, cd + 0.8)), center + Vector3(0, 0.2, 0)))
				mods.scaffold.lit.append(0.0)
				_rng.state = saved
				continue
			# Façades posées : le vrai bâtiment, l'échafaudage se démonte par le haut.
			var rest := 1.0 - (p - 0.75) / 0.25
			if rest > 0.05:
				mods.scaffold.xf.append(Transform3D(Basis.from_scale(Vector3(cw + 0.8, maxf(2.0, bh * rest + 1.0), cd + 0.8)), center + Vector3(0, 0.2, 0)))
				mods.scaffold.lit.append(0.0)
		elif reno:
			# Travaux sur un bâtiment existant (surélévation, agrandissement d'un service).
			var cw2 := lw - 2.0
			var cd2 := ld - 2.0
			mods.scaffold.xf.append(Transform3D(Basis.from_scale(Vector3(cw2 + 0.8, float(b.h) + 1.5, cd2 + 0.8)), center + Vector3(0, 0.2, 0)))
			mods.scaffold.lit.append(0.0)
			_site_fence(b, center, lw, ld, mods)
		if int(b.kind) >= S_POWER:
			_build_service(b, center, lw, ld, bxf, bcol, ixf, icol, slabs, trees, tcol, mods)
			_rng.state = saved
			continue
		if int(b.get("fire", 0)) > 0:
			_push(mods.fire, Basis(), center + Vector3(0, 0.2 + (0.5 if int(b.kind) == Z_AGRI else float(b.h)), 0), 0.0)
		match int(b.kind):
			Z_AGRI:
				_build_farm(b, center, fields, fcol, mods)
			Z_IND:
				slabs.append(Transform3D(Basis.from_scale(Vector3(lw - 0.3, 0.2, ld - 0.3)), center + Vector3(0, 0.1, 0)))
				_build_industry(b, center, lw - 2.0, ld - 2.0, mods)
			_:
				slabs.append(Transform3D(Basis.from_scale(Vector3(lw - 0.3, 0.2, ld - 0.3)), center + Vector3(0, 0.1, 0)))
				var W := lw - 2.0
				var D := ld - 2.0
				_add_building_variant(b, center, W, D, bxf, bcol, mods)
		_rng.state = saved
	_pad_state(bcus, bxf.size(), mods, cur_state)
	var root := Node3D.new()
	root.name = "Bloc_%d" % id
	add_child(root)
	if not bxf.is_empty():
		root.add_child(_make_mmi(_meshes[0], _wall_mat, bxf, bcol, 0.0, lod0_end, true, "LOD0", bcus))
		root.add_child(_make_mmi(_meshes[1], _facade_mat, bxf, bcol, lod0_end, 0.0, true, "LOD1", bcus))
	if not ixf.is_empty():
		root.add_child(_make_mmi(_meshes[1], _kit_mats.ind_wall, ixf, icol, 0.0, 0.0, true, "Industrie"))
	Defense.monter(self, root, _arch_ctx)
	if not slabs.is_empty():
		root.add_child(_make_mmi(BoxMesh.new(), _slab_mat, slabs, none, 0.0, 0.0, false, "Dalles"))
	if not fields.is_empty():
		root.add_child(_make_mmi(Kit.field_mesh(_kit_mats), null, fields, fcol, 0.0, 0.0, false, "Champs"))
	if not contact.is_empty():
		var cplane := PlaneMesh.new()
		cplane.size = Vector2(1.0, 1.0)
		root.add_child(_make_mmi(cplane, _contact_mat, contact, contact_col, 0.0, 300.0, false, "OmbresContact"))
	if not trees.is_empty() and not _sol_nu:
		root.add_child(_make_mmi(_tree0, null, trees, tcol, 0.0, 90.0, true, "Arbres"))
		root.add_child(_make_mmi(_tree1, null, trees, tcol, 90.0, 300.0, true, "ArbresSimples"))
	for key in mods.keys():
		if not mods[key].xf.is_empty():
			var far: bool = key in ["barn", "silo", "greenhouse", "chimney", "tank", "water_tower", "park", "fire",
				"roof_tile", "roof_slate", "clock", "stadium", "plaza", "big_park", "crane"]
			root.add_child(_make_module_mmi(_mod_meshes[key], mods[key].xf, mods[key].lit, "Modules_" + key, 0.0 if far else lod0_end, mods[key].dmg))
	_chunks[id] = root


## Palissade de chantier autour du lot.
func _site_fence(b: Dictionary, center: Vector3, lw: float, ld: float, mods: Dictionary) -> void:
	var hx := lw * 0.5 - 0.4
	var hz := ld * 0.5 - 0.4
	for side in [[Vector3(0, 0, hz), lw - 0.8, 0.0], [Vector3(0, 0, -hz), lw - 0.8, 0.0],
			[Vector3(hx, 0, 0), ld - 0.8, PI * 0.5], [Vector3(-hx, 0, 0), ld - 0.8, PI * 0.5]]:
		var bs := Basis(Vector3.UP, float(side[2])) * Basis.from_scale(Vector3(float(side[1]), 1.6, 0.3))
		mods.barrier.xf.append(Transform3D(bs, center + side[0] + Vector3(0, 0.15, 0)))
		mods.barrier.lit.append(0.0)


## Grues : une par chantier haut, pendant la phase de gros œuvre. Recalculées deux fois
## par seconde ; orientées à chaque image (la flèche pivote lentement, comme en vrai).
func _collect_cranes() -> void:
	_cranes.clear()
	for b in _bld.values():
		if float(b.get("build", 0.0)) <= 0.0 or int(b.kind) == Z_AGRI:
			continue
		var tall := float(b.h) >= 13.0
		if not tall:
			continue
		var reno := bool(b.get("reno", false)) or int(b.kind) >= S_POWER
		var p := _build_progress(b)
		if not reno and (p < 0.12 or p > 0.85):
			continue
		var center := _cell_pos(b.x + (b.w - 1) * 0.5, b.z + (b.d - 1) * 0.5)
		var off := Vector3((b.w * CELL) * 0.5 + 1.5, 0.2, 0.0)
		var phase := float((int(b.x) * 73 + int(b.z) * 31) % 628) / 100.0
		_cranes.append([center + off, phase, clampf((float(b.h) + 12.0) / 40.0, 0.7, 2.6)])
		if _cranes.size() >= _crane_mm.instance_count:
			break


func _update_cranes() -> void:
	if _crane_mm == null:
		return
	var t := _time * 0.6
	for i in _cranes.size():
		var c: Array = _cranes[i]
		# Rotation lente avec des pauses (levage) : sinus aplati.
		var a: float = float(c[1]) + 1.4 * sin(t * 0.35 + float(c[1]) * 3.0)
		var bs := Basis(Vector3.UP, a) * Basis.from_scale(Vector3(1.0, float(c[2]), 1.0))
		_crane_mm.set_instance_transform(i, Transform3D(bs, c[0]))
	_crane_mm.visible_instance_count = _cranes.size()


## Textures réalistes facultatives (pack de textures) : brique et enduit pour les façades,
## tuiles pour les toits. Absentes : le jeu garde les matériaux actuels.
func _load_extra_textures() -> void:
	for pair in [["facade_brick", "brick"], ["facade_plaster", "plaster"]]:
		var a := _tex(pair[0], "albedo")
		var n := _tex(pair[0], "normal")
		var ok := a != null and n != null
		for m in [_facade_mat, _wall_mat]:
			if m == null:
				continue
			m.set_shader_parameter("has_" + pair[1], ok)
			if ok:
				m.set_shader_parameter(pair[1] + "_albedo", a)
				m.set_shader_parameter(pair[1] + "_normal", n)
	# Lot 3 : textures réelles sur les matériaux unis du kit (balcons, socles, places, bois…)
	for spec in [["concrete", "concrete", 3.0, Color(1, 1, 1)], ["foundation", "concrete", 3.0, Color(0.62, 0.64, 0.66)],
			["barrier", "concrete", 3.0, Color(1, 1, 1)], ["stone", "stone", 2.4, Color(1, 1, 1)],
			["paving", "paving", 1.6, Color(1, 1, 1)], ["wood", "wood", 1.2, Color(0.55, 0.42, 0.34)],
			["barn_wood", "wood", 3.0, Color(1.1, 0.45, 0.35), 0.3], ["brick", "facade_brick", 2.5, Color(1, 1, 1)]]:
		# Grange : planches de 50 cm et relief à 30 % (à 1,5 m, le grain du bois grésillait).
		if _kit_mats.has(spec[0]):
			_apply_triplanar(_kit_mats[spec[0]], spec[1], spec[2], spec[3], spec[4] if spec.size() > 4 else 1.0)
	_apply_triplanar(_curb_mat, "concrete", 1.5, Color(1.05, 1.05, 1.05))
	var st := _tex("roof_slate", "albedo")
	if st:
		for key in ["roof_slate", "roof_dark"]:
			var sm: StandardMaterial3D = _kit_mats[key]
			sm.albedo_texture = st
			sm.albedo_color = Color(1.0, 1.0, 1.0) if key == "roof_slate" else Color(0.85, 0.85, 0.85)
			sm.uv1_triplanar = true
			sm.uv1_world_triplanar = true
			sm.uv1_scale = Vector3.ONE / 2.5
			var sn := _tex("roof_slate", "normal")
			if sn:
				sm.normal_enabled = true
				sm.normal_texture = sn
			var sr := _tex("roof_slate", "rough")
			if sr:
				sm.roughness_texture = sr
	var rt := _tex("roof_tile", "albedo")
	if rt:
		var rm: StandardMaterial3D = _kit_mats.roof_tile
		rm.albedo_texture = rt
		rm.albedo_color = Color.WHITE
		rm.uv1_triplanar = true
		rm.uv1_world_triplanar = true
		rm.uv1_scale = Vector3.ONE / 2.5
		var rn := _tex("roof_tile", "normal")
		if rn:
			rm.normal_enabled = true
			rm.normal_texture = rn


## Acrotère (muret de toit plat) et parfois un édicule technique.
func _parapet(center: Vector3, W: float, D: float, top: float, mods: Dictionary) -> void:
	var t := 0.3
	var h := 0.9
	for e in [[Vector3(0, 0, D * 0.5 - t * 0.5), Vector3(W, h, t)], [Vector3(0, 0, -D * 0.5 + t * 0.5), Vector3(W, h, t)],
			[Vector3(W * 0.5 - t * 0.5, 0, 0), Vector3(t, h, D)], [Vector3(-W * 0.5 + t * 0.5, 0, 0), Vector3(t, h, D)]]:
		mods.ubox.xf.append(Transform3D(Basis.from_scale(e[1]), center + e[0] + Vector3(0, top, 0)))
		mods.ubox.lit.append(0.0)
	if top > 15.0 and _rng.randf() < 0.5:
		var off := Vector3(_rng.randf_range(-0.25, 0.25) * W, top, _rng.randf_range(-0.25, 0.25) * D)
		mods.ubox.xf.append(Transform3D(Basis.from_scale(Vector3(3.0, 2.6, 3.0)), center + off))
		mods.ubox.lit.append(0.0)


## Matériau de façade (0 base, 1 brique, 2 enduit) et part des fenêtres allumées la nuit
## (0..4), codés dans l'alpha de la couleur (voir FACADE_SHADER).
const FACADE_TINTS := [Color(0.93, 0.89, 0.8), Color(0.86, 0.78, 0.62), Color(0.8, 0.72, 0.6),
	Color(0.9, 0.84, 0.72), Color(0.78, 0.6, 0.5), Color(0.72, 0.74, 0.74), Color(0.95, 0.94, 0.9),
	Color(0.84, 0.7, 0.52), Color(0.66, 0.7, 0.74), Color(0.88, 0.76, 0.7), Color(0.76, 0.73, 0.66)]


func _wall_choice(b: Dictionary, kind: int, floors: int, col: Color) -> Color:
	var r := _rng.randf()
	var mat := 0
	if kind == Z_RES:
		mat = 1 if (floors <= 6 and r < 0.5) else (2 if r < 0.85 else 0)
	elif kind == Z_COM:
		mat = 2 if r < 0.6 else (1 if r < 0.75 else 0)
	var lvl := _lit_level(b)
	b.lit_lvl = lvl
	# Teintes de façade réalistes (pierre, enduits, briques claires) mêlées à la couleur
	# du bâtiment ; l'assombrissement (incendie, abandon) est conservé.
	var pal: Color = FACADE_TINTS[posmod(int(b.x) * 37 + int(b.z) * 101 + kind * 7, FACADE_TINTS.size())]
	var base: Color = b.get("base", col)
	var keep := clampf(col.get_luminance() / maxf(0.05, base.get_luminance()), 0.2, 1.2)
	var mixed := base.lerp(pal, 0.6) * keep
	var jit := 0.94 + 0.12 * _rng.randf()
	return Color(clampf(mixed.r * jit, 0, 1), clampf(mixed.g * jit, 0, 1), clampf(mixed.b * jit, 0, 1), (mat * 5 + lvl + 0.5) / 15.0)


## Fenêtres allumées la nuit selon l'occupation : logements selon leurs habitants,
## commerces et bureaux en partie, rien dans un chantier, un immeuble abandonné ou en feu.
func _lit_level(b: Dictionary) -> int:
	var kind := int(b.kind)
	if float(b.get("build", 0.0)) > 0.0 or is_abandoned(b) or int(b.get("fire", 0)) > 0:
		return 0
	match kind:
		Z_RES:
			if _citizens == null:
				return 4
			var id := _lot[int(b.z) * N + int(b.x)]
			var cap: int = b.floors * b.w * b.d * 6
			return clampi(roundi(4.0 * _citizens.home_count(id) / maxf(1.0, float(cap))), 0, 4)
		Z_COM:
			return 3
		Z_OFF, Z_IND:
			return 2
	return 1


## Reconstruit les blocs dont l'éclairage des fenêtres a changé (emménagements, départs).
func _refresh_window_lights() -> void:
	var changed := 0
	for b in _bld.values():
		var k := int(b.kind)
		if k >= S_POWER or k == Z_AGRI or not b.has("lit_lvl"):
			continue
		if _lit_level(b) != int(b.lit_lvl):
			_mark_dirty_cell(b.x, b.z)
			changed += 1
			if changed > 12:   # quelques blocs par seconde au plus
				return


func _mods_sizes(mods: Dictionary) -> Dictionary:
	var out := {}
	for k in mods.keys():
		out[k] = mods[k].lit.size()
	return out


## Éteint une partie des fenêtres 3D ajoutées depuis « sizes » selon le niveau d'occupation.
func _dim_mods(mods: Dictionary, sizes: Dictionary, lvl: int, seed_v: int) -> void:
	if lvl >= 4:
		return
	var f := lvl / 4.0
	for k in mods.keys():
		var lit: Array = mods[k].lit
		for j in range(int(sizes.get(k, 0)), lit.size()):
			if lit[j] > 0.0 and _rng_hash(seed_v, j, 17) >= f:
				lit[j] = 0.0


## Variantes d'immeubles : maison ou petit collectif à toit à deux pentes, tour sur socle
## commercial, couronnement technique ; sinon, volume simple.
func _add_building_variant(b: Dictionary, center: Vector3, W: float, D: float, bxf: Array[Transform3D],
		bcol: Array[Color], mods: Dictionary) -> void:
	var sizes := _mods_sizes(mods)
	# Variantes stables par lot : largeur, profondeur (retrait) et hauteur, sans toucher
	# aux données du bâtiment (seul l'affichage change).
	var hs := int(b.x) * 92821 + int(b.z) * 68917 + int(b.kind) * 31
	var fw := 0.84 + 0.16 * _rng_hash(hs, 1, 3)
	var fd := 0.84 + 0.16 * _rng_hash(hs, 2, 5)
	var bb := b.duplicate()
	var dens := int(b.get("dens", 1))
	var dh := 0.0
	if int(b.kind) == Z_RES and dens == 0:
		dh = (_rng_hash(hs, 3, 7) - 0.5) * 1.2
	elif int(b.floors) >= 2:
		dh = floorf(_rng_hash(hs, 4, 11) * 2.0) * 3.0 - (3.0 if _rng_hash(hs, 5, 13) < 0.25 and int(b.floors) > 3 else 0.0)
	bb.h = maxf(3.0, float(b.h) + dh)
	_add_building_variant_inner(bb, center, W * fw, D * fd, bxf, bcol, mods)
	if bb.has("lit_lvl"):
		b.lit_lvl = bb.lit_lvl
	_dim_mods(mods, sizes, int(b.get("lit_lvl", 4)), int(b.x) * 131 + int(b.z))


## État visible d'un bâtiment (points de vie et suie), quantifié pour les shaders.
func _bld_state(b: Dictionary) -> Color:
	var hp := float(b.get("hp", 100.0))
	return Color(snappedf(1.0 - clampf(hp, 0.0, 100.0) / 100.0, 0.05), snappedf(clampf(float(b.get("soot", 0.0)), 0.0, 1.0), 0.05), 0, 0)


## Complète les tableaux d'état (volumes et modules) jusqu'à leur taille actuelle.
func _pad_state(bcus: Array[Color], n: int, mods: Dictionary, st: Color) -> void:
	while bcus.size() < n:
		bcus.append(st)
	for key in mods.keys():
		var dm: Array = mods[key].dmg
		var nx: int = mods[key].xf.size()
		while dm.size() < nx:
			dm.append(st)


## Variantes d'architecture : 3 dessins par zone et par densité (rural, ville, grande
## ville), choisis par lot. Le niveau (1 à 3) ajoute ensuite des détails (terrasse,
## extension, couronnement). Repère local : « a » le long de la rue, « p » vers la rue.
func _add_building_variant_inner(b: Dictionary, center: Vector3, W: float, D: float, bxf: Array[Transform3D],
		bcol: Array[Color], mods: Dictionary) -> void:
	var kind := int(b.kind)
	var col: Color = _wall_choice(b, kind, int(b.floors), b.col)
	var face: Vector3 = b.face if b.face != Vector3.ZERO else Vector3.BACK
	var A := W if absf(face.z) > 0.5 else D     # longueur sur rue
	var P := D if absf(face.z) > 0.5 else W     # profondeur
	var v := _variant(b)
	var dens := clampi(int(b.get("dens", 1)), 0, 2)
	var h: float = b.h
	var lv := clampi(int(b.level), 1, 3)
	var zk: String = ZONE_KIND[kind]
	match kind:
		Z_RES:
			match dens:
				0:
					match v:
						0:  # maison de bourg : volume simple, toit de tuiles
							_lbox(center, face, 0, 0, A, P, h, col, mods, "res")
							_lroof(center, face, 0, 0, A, P, h, "roof_tile")
						1:  # longère : volume bas et long sur rue, ardoise, jardin derrière
							_lbox(center, face, 0, P * 0.2, A, P * 0.6, h, col, mods, "res")
							_lroof(center, face, 0, P * 0.2, A, P * 0.6, h, "roof_slate")
							_ltree(center, face, A * 0.25, -P * 0.32, 0.9)
							_ltree(center, face, -A * 0.25, -P * 0.35, 1.1)
						_:  # pavillon contemporain : deux volumes décalés, toits plats
							_lbox(center, face, -A * 0.15, P * 0.05, A * 0.7, P * 0.8, h, col, mods, "res")
							_lbox(center, face, A * 0.35, P * 0.2, A * 0.3, P * 0.5, 3.2, col.darkened(0.15), mods, "res")
							_lflat(center, face, -A * 0.15, P * 0.05, A * 0.7, P * 0.8, h)
							_ltree(center, face, A * 0.32, -P * 0.3, 1.0)
				1:
					match v:
						0:  # immeuble de ville à combles d'ardoise
							_lbox(center, face, 0, 0, A, P, h, col, mods, "res")
							_lroof(center, face, 0, 0, A, P, h, "roof_slate", 0.22)
						1:  # résidence en L autour d'une cour plantée
							_lbox(center, face, 0, P * 0.25, A, P * 0.5, h, col, mods, "res")
							_lbox(center, face, -A * 0.3, -P * 0.25, A * 0.4, P * 0.5, h - 3.0, col.darkened(0.08), mods, "res")
							_lflat(center, face, 0, P * 0.25, A, P * 0.5, h)
							_lflat(center, face, -A * 0.3, -P * 0.25, A * 0.4, P * 0.5, h - 3.0)
							_ltree(center, face, A * 0.22, -P * 0.25, 1.0)
						_:  # immeuble à gradins : derniers étages en retrait, terrasses
							var hb := maxf(3.6, h - 6.0)
							_lbox(center, face, 0, 0, A, P, hb, col, mods, "res")
							_lbox(center, face, 0, -P * 0.1, A * 0.8, P * 0.7, h - hb, col.lightened(0.06), mods, "res", hb)
							_lflat(center, face, 0, 0, A, P, hb)
							_lflat(center, face, 0, -P * 0.1, A * 0.8, P * 0.7, h)
				_:
					if A < 14.0 and v == 2:
						v = 1
					match v:
						0:  # tour sur socle commercial
							_lbox(center, face, 0, 0, A, P, 6.6, col.darkened(0.2), mods, "com")
							_lbox(center, face, 0, -P * 0.05, A * 0.66, P * 0.66, h - 6.6, col, mods, "res", 6.6)
							_lflat(center, face, 0, -P * 0.05, A * 0.66, P * 0.66, h)
						1:  # barre : grand immeuble long, édicule technique
							_lbox(center, face, 0, P * 0.15, A, P * 0.65, h, col, mods, "res")
							_lflat(center, face, 0, P * 0.15, A, P * 0.65, h)
							_lbox(center, face, 0, P * 0.15, A * 0.3, P * 0.35, 3.0, col.darkened(0.25), mods, "", h, false)
						_:  # tours jumelles sur un socle commun
							_lbox(center, face, 0, 0, A, P, 6.6, col.darkened(0.2), mods, "com")
							_lbox(center, face, -A * 0.27, 0, A * 0.4, P * 0.7, h - 6.6, col, mods, "res", 6.6)
							_lbox(center, face, A * 0.27, 0, A * 0.4, P * 0.7, h * 0.78 - 6.6, col.lightened(0.05), mods, "res", 6.6)
							_lflat(center, face, -A * 0.27, 0, A * 0.4, P * 0.7, h)
							_lflat(center, face, A * 0.27, 0, A * 0.4, P * 0.7, h * 0.78)
		Z_COM:
			match dens:
				0:
					match v:
						0:  # boutique de bourg, toit de tuiles
							_lbox(center, face, 0, 0, A, P, h, col, mods, "com")
							_lroof(center, face, 0, 0, A, P, h, "roof_tile")
						1:  # halle de marché : grand volume bas, verrière, ardoise
							_lbox(center, face, 0, 0, A, P, 5.0, col, mods, "com")
							_lroof(center, face, 0, 0, A, P, 5.0, "roof_slate", 0.25)
						_:  # supérette : volume plat en retrait, parvis et auvent
							_lbox(center, face, 0, -P * 0.15, A, P * 0.7, 4.2, col, mods, "com")
							_lflat(center, face, 0, -P * 0.15, A, P * 0.7, 4.2)
							_lslab(center, face, 0, P * 0.35, A * 0.9, P * 0.25, 3.8, 0.25)
				1:
					match v:
						0:  # immeuble commerçant
							_lbox(center, face, 0, 0, A, P, h, col, mods, "com")
							_lflat(center, face, 0, 0, A, P, h)
						1:  # galerie : rez-de-chaussée vitré, étages en retrait
							_lbox(center, face, 0, 0, A, P, 4.5, col.darkened(0.15), mods, "com")
							_lbox(center, face, 0, -P * 0.12, A * 0.85, P * 0.75, maxf(3.0, h - 4.5), col, mods, "off", 4.5)
							_lflat(center, face, 0, -P * 0.12, A * 0.85, P * 0.75, maxf(h, 7.5))
						_:  # grand magasin d'angle avec rotonde vitrée
							_lbox(center, face, 0, 0, A, P, h, col, mods, "com")
							_lflat(center, face, 0, 0, A, P, h)
							_lbox(center, face, A * 0.5 - 2.5, P * 0.5 - 2.5, 5.0, 5.0, h + 4.0, col.lightened(0.1), mods, "off")
							_push(mods.skylight, Basis(), _lp(center, face, -A * 0.15, 0) + Vector3(0, 0.2 + h, 0), 0.0)
				_:
					match v:
						0:  # tour mixte sur socle
							_lbox(center, face, 0, 0, A, P, 6.6, col.darkened(0.2), mods, "com")
							_lbox(center, face, 0, -P * 0.05, A * 0.66, P * 0.66, maxf(3.0, h - 6.6), col, mods, "off", 6.6)
							_lflat(center, face, 0, -P * 0.05, A * 0.66, P * 0.66, maxf(h, 9.6))
						1:  # centre commercial : grand volume, verrières, parking en toiture
							_lbox(center, face, 0, 0, A, P, minf(h, 13.0), col, mods, "com")
							_lflat(center, face, 0, 0, A, P, minf(h, 13.0))
							for k in 3:
								_push(mods.skylight, Basis(Vector3.UP, atan2(face.x, face.z)), _lp(center, face, (k - 1) * A * 0.3, -P * 0.1) + Vector3(0, 0.2 + minf(h, 13.0), 0), 0.0)
						_:  # tour à couronnement
							_lbox(center, face, 0, 0, A, P, 6.6, col.darkened(0.2), mods, "com")
							_lbox(center, face, 0, 0, A * 0.7, P * 0.7, maxf(3.0, h - 6.6), col, mods, "off", 6.6)
							_lbox(center, face, 0, 0, A * 0.5, P * 0.5, 4.0, col.lightened(0.15), mods, "", maxf(h, 9.6), false)
		Z_OFF:
			match dens:
				0:
					match v:
						0:  # petit immeuble de bureaux
							_lbox(center, face, 0, 0, A, P, h, col, mods, "off")
							_lflat(center, face, 0, 0, A, P, h)
						1:  # agence sous toit d'ardoise
							_lbox(center, face, 0, 0, A, P, h, col, mods, "off")
							_lroof(center, face, 0, 0, A, P, h, "roof_slate", 0.2)
						_:  # bureaux en L, bas
							_lbox(center, face, 0, P * 0.25, A, P * 0.5, h, col, mods, "off")
							_lbox(center, face, A * 0.3, -P * 0.25, A * 0.4, P * 0.5, maxf(3.6, h - 3.0), col.darkened(0.1), mods, "off")
							_lflat(center, face, 0, P * 0.25, A, P * 0.5, h)
				1:
					match v:
						0:  # immeuble de bureaux classique
							_lbox(center, face, 0, 0, A, P, h, col, mods, "off")
							_lflat(center, face, 0, 0, A, P, h)
						1:  # bureaux à atrium : trois ailes autour d'une cour vitrée
							_lbox(center, face, 0, P * 0.32, A, P * 0.36, h, col, mods, "off")
							_lbox(center, face, -A * 0.36, -P * 0.18, A * 0.28, P * 0.64, h, col, mods, "off")
							_lbox(center, face, A * 0.36, -P * 0.18, A * 0.28, P * 0.64, h, col, mods, "off")
							_push(mods.skylight, Basis(Vector3.UP, atan2(face.x, face.z)), _lp(center, face, 0, -P * 0.15) + Vector3(0, 0.2 + h * 0.5, 0), 0.0)
							_lflat(center, face, 0, P * 0.32, A, P * 0.36, h)
						_:  # volumes décalés
							var h1 := h * 0.55
							_lbox(center, face, -A * 0.08, 0, A * 0.84, P, h1, col, mods, "off")
							_lbox(center, face, A * 0.08, -P * 0.06, A * 0.84, P * 0.88, h - h1, col.lightened(0.07), mods, "off", h1)
							_lflat(center, face, A * 0.08, -P * 0.06, A * 0.84, P * 0.88, h)
				_:
					match v:
						0:  # tour sur socle
							_lbox(center, face, 0, 0, A, P, 6.6, col.darkened(0.2), mods, "com")
							_lbox(center, face, 0, 0, A * 0.66, P * 0.66, maxf(3.0, h - 6.6), col, mods, "off", 6.6)
							_lflat(center, face, 0, 0, A * 0.66, P * 0.66, maxf(h, 9.6))
						1:  # gratte-ciel à redans et flèche
							var s1 := h * 0.5
							var s2 := h * 0.3
							_lbox(center, face, 0, 0, A, P, s1, col, mods, "off")
							_lbox(center, face, 0, 0, A * 0.8, P * 0.8, s2, col.lightened(0.05), mods, "off", s1)
							_lbox(center, face, 0, 0, A * 0.6, P * 0.6, h - s1 - s2, col.lightened(0.1), mods, "off", s1 + s2)
							mods.ubox.xf.append(Transform3D(Basis.from_scale(Vector3(0.6, 9.0, 0.6)), center + Vector3(0, 0.2 + h, 0)))
							mods.ubox.lit.append(0.0)
						_:  # tour élancée à couronne et antenne
							_lbox(center, face, 0, 0, A * 0.75, P * 0.75, h, col, mods, "off")
							_lbox(center, face, 0, 0, A * 0.6, P * 0.6, 4.5, col.darkened(0.3), mods, "", h, false)
							mods.ubox.xf.append(Transform3D(Basis.from_scale(Vector3(0.35, 14.0, 0.35)), center + Vector3(0, 4.7 + h, 0)))
							mods.ubox.lit.append(0.0)
	# Évolution : le niveau ajoute des détails visibles.
	if lv >= 2 and kind != Z_RES:
		_push(mods.hvac, Basis(), _lp(center, face, -A * 0.2, -P * 0.2) + Vector3(0, 0.2 + h, 0), 0.0)
	if lv >= 3 and kind == Z_RES and dens < 2:
		_ltree(center, face, -A * 0.35, -P * 0.4, 0.8)


## Variante stable d'un lot (0, 1 ou 2).
func _variant(b: Dictionary) -> int:
	return posmod(int(b.x) * 7 + int(b.z) * 13 + int(b.kind) * 5 + int(b.get("dens", 1)), 3)


## Point du repère local du lot (a : le long de la rue, p : vers la rue).
func _lp(center: Vector3, face: Vector3, a: float, p: float) -> Vector3:
	var side := Vector3(face.z, 0, -face.x)
	return center + side * a + face * p


## Volume à façades (fenêtres, vitrines, balcons) : a_len le long de la rue, p_len en profondeur.
func _lbox(center: Vector3, face: Vector3, a: float, p: float, a_len: float, p_len: float, h: float, col: Color,
		mods: Dictionary, kind: String, base := 0.0, windows := true) -> void:
	if h <= 0.3:
		return
	var pos := _lp(center, face, a, p)
	var xl := a_len if absf(face.z) > 0.5 else p_len
	var zl := p_len if absf(face.z) > 0.5 else a_len
	_arch_ctx.bxf.append(Transform3D(Basis.from_scale(Vector3(xl, h, zl)), pos + Vector3(0, 0.2 + base, 0)))
	_arch_ctx.bcol.append(col)
	if windows:
		_add_facade_modules(pos + Vector3(0, base, 0), xl, h, zl, mods, Vector3.ZERO, Vector2.ZERO, 0.0, face, kind)


## Toit à deux pentes posé sur un volume (faîtage dans le sens le plus long).
func _lroof(center: Vector3, face: Vector3, a: float, p: float, a_len: float, p_len: float, top: float, key: String,
		ratio := 0.3) -> void:
	var pos := _lp(center, face, a, p)
	var xl := a_len if absf(face.z) > 0.5 else p_len
	var zl := p_len if absf(face.z) > 0.5 else a_len
	var rh := clampf(minf(xl, zl) * ratio, 1.6, 5.0)
	var roof_b := Basis.from_scale(Vector3(xl + 0.8, rh, zl + 0.8))
	if zl > xl:
		roof_b = Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(zl + 0.8, rh, xl + 0.8))
	_mods_ref()[key].xf.append(Transform3D(roof_b, pos + Vector3(0, 0.2 + top, 0)))
	_mods_ref()[key].lit.append(0.0)


func _lflat(center: Vector3, face: Vector3, a: float, p: float, a_len: float, p_len: float, top: float) -> void:
	var pos := _lp(center, face, a, p)
	var xl := a_len if absf(face.z) > 0.5 else p_len
	var zl := p_len if absf(face.z) > 0.5 else a_len
	_parapet(pos, xl, zl, 0.2 + top, _mods_ref())


## Dalle mince (auvent, parvis couvert) portée à une hauteur donnée.
func _lslab(center: Vector3, face: Vector3, a: float, p: float, a_len: float, p_len: float, y: float, t: float) -> void:
	var pos := _lp(center, face, a, p)
	var xl := a_len if absf(face.z) > 0.5 else p_len
	var zl := p_len if absf(face.z) > 0.5 else a_len
	_mods_ref().ubox.xf.append(Transform3D(Basis.from_scale(Vector3(xl, t, zl)), pos + Vector3(0, y, 0)))
	_mods_ref().ubox.lit.append(0.0)


## Volume industriel (bardage) : a_len le long de la rue.
func _libox(center: Vector3, face: Vector3, a: float, p: float, a_len: float, p_len: float, h: float, col: Color,
		modules := true) -> void:
	var pos := _lp(center, face, a, p)
	var xl := a_len if absf(face.z) > 0.5 else p_len
	var zl := p_len if absf(face.z) > 0.5 else a_len
	_arch_ctx.ixf.append(Transform3D(Basis.from_scale(Vector3(xl, h, zl)), pos + Vector3(0, 0.2, 0)))
	_arch_ctx.icol.append(col)
	if modules:
		_add_industrial_modules(pos, xl, h, zl, face, _mods_ref())


func _ltree(center: Vector3, face: Vector3, a: float, p: float, sc: float) -> void:
	var s := sc * _rng.randf_range(0.85, 1.15)
	_arch_ctx.trees.append(Transform3D(Basis.from_scale(Vector3(s, s, s)).rotated(Vector3.UP, _rng.randf() * TAU), _lp(center, face, a, p) + Vector3(0, 0.2, 0)))
	var g := _rng.randf_range(0.85, 1.15)
	_arch_ctx.tcol.append(Color(0.2 * g, 0.36 * g, 0.15 * g))


func _mods_ref() -> Dictionary:
	return _arch_mods


## Industrie : 3 dessins par densité (atelier → usine → complexe).
func _build_industry(b: Dictionary, center: Vector3, W: float, D: float, mods: Dictionary) -> void:
	var face: Vector3 = b.face if b.face != Vector3.ZERO else Vector3.BACK
	var A := W if absf(face.z) > 0.5 else D
	var P := D if absf(face.z) > 0.5 else W
	var h: float = b.h
	var col: Color = b.col
	var v := _variant(b)
	var rot := Basis(Vector3.UP, atan2(face.x, face.z))
	match clampi(int(b.get("dens", 1)), 0, 2):
		0:
			match v:
				0:  # atelier artisanal sous toit à deux pentes
					_libox(center, face, 0, P * 0.1, A, P * 0.8, h * 0.8, col)
					_lroof(center, face, 0, P * 0.1, A, P * 0.8, h * 0.8, "roof_slate", 0.2)
				1:  # hangar et cour de stockage (piles de bois)
					_libox(center, face, -A * 0.15, -P * 0.1, A * 0.7, P * 0.8, h, col)
					for k in 3:
						_lslab(center, face, A * 0.38, P * 0.3 - k * 3.2, 2.4, 2.2, 0.2, 1.4)
				_:  # coopérative : hangar et deux silos
					_libox(center, face, -A * 0.12, 0, A * 0.75, P, h, col)
					_push(mods.silo, Basis(), _lp(center, face, A * 0.38, P * 0.2), 0.0)
					_push(mods.silo, Basis(), _lp(center, face, A * 0.38, -P * 0.25), 0.0)
		1:
			match v:
				0:  # usine classique
					_libox(center, face, 0, 0, A, P, h, col)
				1:  # usine à sheds (toiture en dents de scie) et cheminée de briques
					_libox(center, face, 0, 0, A, P, h, col)
					var n := maxi(2, int(P / 4.0))
					for k in n:
						_push(mods.skylight, rot, _lp(center, face, 0, (k - (n - 1) * 0.5) * 3.6) + Vector3(0, 0.2 + h, 0), 0.0)
					_push(mods.chimney, Basis(), _lp(center, face, A * 0.4, -P * 0.4) + Vector3(0, 0.2, 0), 0.0)
				_:  # entrepôt logistique : volume bas et large, quais, cuve
					_libox(center, face, 0, -P * 0.1, A, P * 0.8, h * 0.75, col.lightened(0.1))
					_lslab(center, face, 0, P * 0.4, A * 0.95, P * 0.18, 0.2, 0.15)
					_push(mods.tank, Basis(), _lp(center, face, -A * 0.35, P * 0.38) + Vector3(0, 0.2, 0), 0.0)
		_:
			match v:
				0:  # complexe chimique : cuves, cheminées, passerelle
					_libox(center, face, -A * 0.2, 0, A * 0.6, P, h, col)
					for k in 3:
						_push(mods.tank, Basis.from_scale(Vector3(1.2, 1.6, 1.2)), _lp(center, face, A * 0.36, (k - 1) * P * 0.3) + Vector3(0, 0.2, 0), 0.0)
					_push(mods.chimney, Basis.from_scale(Vector3(1.0, 1.8, 1.0)), _lp(center, face, -A * 0.2, -P * 0.3) + Vector3(0, 0.2 + h, 0), 0.0)
					_lslab(center, face, A * 0.1, 0, A * 0.25, 1.2, h * 0.7, 0.6)
				1:  # grande usine d'assemblage : très long volume, verrières
					_libox(center, face, 0, 0, A, P, h, col)
					for k in 2:
						_push(mods.skylight, rot, _lp(center, face, (k - 0.5) * A * 0.4, 0) + Vector3(0, 0.2 + h, 0), 0.0)
						_push(mods.skylight, rot, _lp(center, face, (k - 0.5) * A * 0.4, -P * 0.3) + Vector3(0, 0.2 + h, 0), 0.0)
				_:  # aciérie : halle haute, trois cheminées, convoyeur
					_libox(center, face, 0, -P * 0.1, A * 0.8, P * 0.8, h * 1.15, col.darkened(0.15))
					for k in 3:
						_push(mods.chimney, Basis.from_scale(Vector3(1.0, 2.2, 1.0)), _lp(center, face, (k - 1) * A * 0.25, -P * 0.42) + Vector3(0, 0.2, 0), 0.0)
					_lslab(center, face, A * 0.42, P * 0.25, 1.4, P * 0.5, h * 0.6, 0.8)


## Agriculture : 3 dessins par densité (maraîchage, céréales, exploitation intensive).
func _build_farm(b: Dictionary, center: Vector3, fields: Array[Transform3D], fcol: Array[Color], mods: Dictionary) -> void:
	var face: Vector3 = b.face if b.face != Vector3.ZERO else Vector3.BACK
	var rot := Basis(Vector3.UP, atan2(face.x, face.z))  # +Z local → la route
	var half_extent := Vector3(b.w * CELL * 0.5, 0, b.d * CELL * 0.5)
	var front := center + face * (absf(face.x) * half_extent.x + absf(face.z) * half_extent.z - CELL * 0.5)
	var yard_x := clampi(roundi(front.x / CELL + (N - 1) * 0.5), int(b.x), int(b.x) + int(b.w) - 1)
	var yard_z := clampi(roundi(front.z / CELL + (N - 1) * 0.5), int(b.z), int(b.z) + int(b.d) - 1)
	var dens := clampi(int(b.get("dens", 0)), 0, 2)
	var v := _variant(b)
	var orchard := dens == 0 and v == 2
	for z in range(b.z, b.z + b.d):
		for x in range(b.x, b.x + b.w):
			var p := _cell_pos(x, z)
			var yard := x == yard_x and z == yard_z
			if orchard and not yard:
				# Verger : rangées d'arbres fruitiers sur herbe.
				fields.append(Transform3D(Basis(), p))
				fcol.append(Color(0.33, 0.48, 0.22))
				for k in 4:
					_ltree(p, Vector3.BACK, (k % 2 - 0.5) * 6.0, (float(k >> 1) - 0.5) * 6.0, 0.55)
				continue
			if dens == 2 and v == 1 and not yard:
				# Serres industrielles sur toute la parcelle.
				_push(mods.greenhouse, rot, p, 0.0)
				continue
			fields.append(Transform3D(Basis(), p))
			fcol.append(Color(0.42, 0.32, 0.2) if yard else b.col)
	var yp := _cell_pos(yard_x, yard_z)
	match dens:
		0:
			match v:
				0:
					_push(mods.greenhouse, rot, yp, 0.0)
				1:  # deux petites serres
					_push(mods.greenhouse, rot * Basis.from_scale(Vector3(0.5, 0.8, 1.0)), yp + rot * Vector3(-2.3, 0, 0), 0.0)
					_push(mods.greenhouse, rot * Basis.from_scale(Vector3(0.5, 0.8, 1.0)), yp + rot * Vector3(2.3, 0, 0), 0.0)
				_:  # petite grange du verger
					_push(mods.barn, rot * Basis.from_scale(Vector3(0.6, 0.7, 0.6)), yp, 0.0)
		1:
			match v:
				0:
					_push(mods.barn, rot, yp + rot * Vector3(-1.5, 0, 0), 0.0)
					_push(mods.silo, Basis(), yp + rot * Vector3(4.2, 0, -2.0), 0.0)
				1:  # grange et silos jumeaux
					_push(mods.barn, rot, yp + rot * Vector3(-2.0, 0, 0), 0.0)
					_push(mods.silo, Basis(), yp + rot * Vector3(3.6, 0, -2.6), 0.0)
					_push(mods.silo, Basis(), yp + rot * Vector3(3.6, 0, 1.4), 0.0)
				_:  # hangar à machines
					_arch_ctx.ixf.append(Transform3D(rot * Basis.from_scale(Vector3(9.0, 5.0, 8.0)), yp + Vector3(0, 0.2, 0)))
					_arch_ctx.icol.append(Color(0.55, 0.58, 0.55))
		_:
			match v:
				0:  # grange et batterie de silos
					_push(mods.barn, rot, yp + rot * Vector3(-2.2, 0, 0), 0.0)
					for k in 3:
						_push(mods.silo, Basis(), yp + rot * Vector3(3.8, 0, -3.0 + k * 3.0), 0.0)
				1:
					_push(mods.barn, rot * Basis.from_scale(Vector3(0.8, 0.8, 0.8)), yp, 0.0)
				_:  # exploitation moderne : grand hangar et cuves
					_arch_ctx.ixf.append(Transform3D(rot * Basis.from_scale(Vector3(10.0, 7.0, 9.0)), yp + rot * Vector3(-0.8, 0.2, 0)))
					_arch_ctx.icol.append(Color(0.6, 0.62, 0.6))
					_push(mods.tank, Basis(), yp + rot * Vector3(4.6, 0.2, 3.5), 0.0)


## Bâtiment industriel : portes de quai côté rue, bandeaux vitrés, toiture équipée.
func _add_industrial_modules(c: Vector3, W: float, h: float, D: float, face: Vector3, mods: Dictionary) -> void:
	var faces := [[Vector3.BACK, D, W], [Vector3.FORWARD, D, W], [Vector3.RIGHT, W, D], [Vector3.LEFT, W, D]]
	for f in faces:
		var n: Vector3 = f[0]
		var depth: float = f[1]
		var length: float = f[2]
		var b := Basis(Vector3.UP, atan2(n.x, n.z))
		var wall := c + n * depth * 0.5
		var ribbon := Transform3D(b * Basis.from_scale(Vector3(length - 2.0, 1.0, 1.0)), wall + Vector3(0, h - 1.4, 0))
		mods.ribbon.xf.append(ribbon)
		mods.ribbon.lit.append(1.0 if _rng.randf() < 0.5 else 0.0)
		if n.is_equal_approx(face):
			var doors := maxi(1, int(length / 8.0))
			for i in doors:
				var off := (i - (doors - 1) * 0.5) * 7.0
				var side := b * Vector3(off, 0, 0)
				_push(mods.door, b, wall + side + Vector3(0, 0.2, 0), 0.0)
	var roof := c + Vector3(0, 0.2 + h, 0)
	for _i in 1 + _rng.randi() % 3:
		_push(mods.hvac, Basis(Vector3.UP, _rng.randf() * TAU), roof + Vector3(_rng.randf_range(-W, W) * 0.3, 0, _rng.randf_range(-D, D) * 0.3), 0.0)
	if W * D > 300.0:
		_push(mods.skylight, Basis(), roof + Vector3(0, 0, -D * 0.2), 0.0)
	if _rng.randf() < 0.5:
		_push(mods.chimney, Basis(), roof + Vector3(W * 0.3, 0, D * 0.25), 0.0)
	elif _rng.randf() < 0.6:
		_push(mods.tank, Basis(), roof + Vector3(-W * 0.25, 0, D * 0.2), 0.0)


# --- Services publics ----------------------------------------------------------------

## Case de route qui dessert le lot (côté façade en priorité), ou -1.
func _frontage_road(b: Dictionary) -> int:
	var x0: int = b.x
	var z0: int = b.z
	var w: int = b.w
	var d: int = b.d
	var face: Vector3 = b.face
	var ring := []
	for x in range(x0, x0 + w):
		ring.append([Vector2i(x, z0 + d), Vector3.BACK])
		ring.append([Vector2i(x, z0 - 1), Vector3.FORWARD])
	for z in range(z0, z0 + d):
		ring.append([Vector2i(x0 + w, z), Vector3.RIGHT])
		ring.append([Vector2i(x0 - 1, z), Vector3.LEFT])
	var fallback := -1
	for e in ring:
		var c: Vector2i = e[0]
		if _has_street(c.x, c.y):
			if e[1] == face:
				return c.y * N + c.x
			if fallback < 0:
				fallback = c.y * N + c.x
	return fallback


func _service_spot_ok(origin: Vector2i, size: Vector2i) -> bool:
	if origin.x < 0 or origin.y < 0 or origin.x + size.x > N or origin.y + size.y > N:
		return false
	for z in range(origin.y, origin.y + size.y):
		for x in range(origin.x, origin.x + size.x):
			var i := z * N + x
			# Comme une route, un service passe avant les zones : il peut remplacer des
			# bâtiments privés (démolis), mais pas une route ni un autre service.
			if _road[i] != 0 or _terrain[i] == T_WATER:
				return false
			if _lot[i] >= 0 and (not _bld.has(_lot[i]) or int(_bld[_lot[i]].kind) >= S_POWER):
				return false
	return _svc_type in NO_ROAD or _service_face(origin, size) != Vector3.ZERO


## Bâtiments privés qu'un service posé ici remplacerait.
func _service_victims(origin: Vector2i, size: Vector2i) -> Array:
	var v := {}
	for z in range(origin.y, mini(N, origin.y + size.y)):
		for x in range(origin.x, mini(N, origin.x + size.x)):
			var id := _lot[z * N + x]
			if id >= 0 and _bld.has(id) and int(_bld[id].kind) < S_POWER:
				v[id] = true
	return v.keys()


func _service_face(origin: Vector2i, size: Vector2i) -> Vector3:
	var best := Vector3.ZERO
	var best_n := 0
	var sides := [
		[Vector3.BACK, range(origin.x, origin.x + size.x), true, origin.y + size.y],
		[Vector3.FORWARD, range(origin.x, origin.x + size.x), true, origin.y - 1],
		[Vector3.RIGHT, range(origin.y, origin.y + size.y), false, origin.x + size.x],
		[Vector3.LEFT, range(origin.y, origin.y + size.y), false, origin.x - 1],
	]
	for sd in sides:
		var n := 0
		for v in sd[1]:
			n += int(_has_street(v, sd[3]) if sd[2] else _has_street(sd[3], v))
		if n > best_n:
			best_n = n
			best = sd[0]
	return best


## I-08-01 [PI] : durée du chantier d'un équipement neuf payé par tranches : 1 jour par 3 000,
## de 2 à 8 jours (centrale 3, incinérateur 4, stade 8).
static func new_works_days(cost: int) -> int:
	return clampi(int(ceil(float(cost) / 3000.0)), 2, 8)


func _place_service(origin: Vector2i) -> void:
	var info: Dictionary = SVC[_svc_type]
	var size: Vector2i = info.size
	if not _service_spot_ok(origin, size):
		_show_toast("Emplacement impossible : il faut des cases hors de l'eau, le long d'une route (pas sur une route ni un autre service)")
		return
	var victims := _service_victims(origin, size)
	var emprise := _cases(origin, size)
	var pente: int = _relief.cout(emprise)
	var cost: int = int(info.cost) + victims.size() * COST_ERASE + pente
	var what: String = info.full + (" + %d démolition(s)" % victims.size() if not victims.is_empty() else "") + (" + terrassement" if pente > 0 else "")
	# I-08-01 (05_08 §C.1) : au-delà de TRANCHE_MIN, l'équipement est payé par tranches pendant
	# un chantier de new_works_days() jours ; seules les démolitions sont payées tout de suite.
	var tranches: bool = int(info.cost) > _ledger.TRANCHE_MIN
	var jours := new_works_days(int(info.cost))
	if tranches and _gov and _gov.investments_frozen():   # I-08-03 : investissements gelés sous tutelle
		_show_toast("Ville sous tutelle : investissements de plus de %s € gelés" % _fmt(_ledger.TRANCHE_MIN))
		return
	if tranches:
		var dem := victims.size() * COST_ERASE + pente
		if _money < dem + float(info.cost) / jours:
			_show_toast("Fonds insuffisants pour %s : première tranche de %s € requise (%d tranches de chantier)." % [what, _fmt(dem + int(ceil(float(info.cost) / jours))), jours])
			return
		if not _pay(dem, "démolitions" if pente == 0 else "préparation du terrain"):
			return
		cost = dem
	elif not _pay(cost, what):
		return
	var face := _service_face(origin, size)
	if face == Vector3.ZERO:
		face = Vector3.BACK
	var id: int = _registry.new_id("bid")
	if tranches:
		_ledger.engage(id, float(info.cost), jours, info.full, true)
		_show_toast("%s : %s € engagés, payés en %d tranches pendant le chantier" % [info.full, _fmt(int(info.cost)), jours])
	var urec := _undo_begin(info.full, cost)
	urec.placed = id
	urec.sol = _relief.memo(emprise)
	if tranches:
		urec.engage = id
	for vid in victims:
		_undo_keep_building(urec, vid)
		_remove_building(vid)
	for z in range(origin.y, origin.y + size.y):
		for x in range(origin.x, origin.x + size.x):
			urec.cells.append([z * N + x, int(_road[z * N + x]), int(_zone[z * N + x])])
	_undo_push(urec)
	var col := Color(0.8, 0.8, 0.8)
	_bld[id] = {"kind": _svc_type, "x": origin.x, "z": origin.y, "w": size.x, "d": size.y, "floors": 2, "h": 9.0,
		"face": face, "col": col, "base": col, "level": 1, "occ": OCC_OCCUPIED, "vacant_since": -1, "condemned_on": -1, "sat": 1.0, "power": true, "water": true, "road": -1}
	if tranches:   # I-08-01 : chantier neuf, l'équipement n'est en service qu'à la fin
		_bld[id].build = jours * DAY_LENGTH
		_bld[id].build0 = _bld[id].build
		_bld[id].works = true
	_bld[id].road = _frontage_road(_bld[id])
	_relief.lotir(_bld[id])
	for z in range(origin.y, origin.y + size.y):
		for x in range(origin.x, origin.x + size.x):
			_lot[z * N + x] = id
			_zone[z * N + x] = 0
	_mark_dirty_cell(origin.x, origin.y)
	if _social:
		_social.on_built(id)
	_on_zones_changed()
	_compute_effects()
	if _svc_type == S_BUS:
		_fleet.rebuild()


## Services : un dessin par niveau, de plus en plus grand (le lot s'agrandit à chaque niveau).
## Renvoie faux pour les types sans niveaux (parcs, monuments…).
func _build_service_lv(b: Dictionary, center: Vector3, lw: float, ld: float, mods: Dictionary,
		fields: Array[Transform3D], fcol: Array[Color]) -> bool:
	var kind := int(b.kind)
	if not SVC_LV_NAMES.has(kind):
		return false
	var face: Vector3 = b.face if b.face != Vector3.ZERO else Vector3.BACK
	var W := lw - 2.0
	var D := ld - 2.0
	var A := W if absf(face.z) > 0.5 else D
	var P := D if absf(face.z) > 0.5 else W
	var rot := Basis(Vector3.UP, atan2(face.x, face.z))
	var lv := _svc_lv(b)
	var wall_p := P * 0.5
	match kind:
		S_POWER:
			var gray := Color(0.6, 0.62, 0.65)
			match lv:
				1:  # centrale thermique : halle, deux cheminées, cuve
					_libox(center, face, 0, 0, A, P, 10.0, gray)
					_push(mods.chimney, Basis(), _lp(center, face, A * 0.28, -P * 0.25) + Vector3(0, 10.2, 0), 0.0)
					_push(mods.chimney, Basis(), _lp(center, face, -A * 0.28, -P * 0.25) + Vector3(0, 10.2, 0), 0.0)
					_push(mods.tank, Basis(), _lp(center, face, 0, P * 0.2) + Vector3(0, 10.2, 0), 0.0)
				2:  # centrale à gaz : salle des turbines, trois cheminées fines, poste électrique
					_libox(center, face, -A * 0.12, -P * 0.1, A * 0.76, P * 0.6, 12.0, gray)
					for k in 3:
						_push(mods.chimney, Basis.from_scale(Vector3(0.8, 2.6, 0.8)), _lp(center, face, -A * 0.4 + k * A * 0.28, -P * 0.42) + Vector3(0, 0.2, 0), 0.0)
					for k in 3:
						_push(mods.tank, Basis(), _lp(center, face, A * 0.38, (k - 1) * P * 0.28) + Vector3(0, 0.2, 0), 0.0)
					for k in 4:   # transformateurs
						_lslab(center, face, -A * 0.3 + k * A * 0.16, P * 0.35, 2.0, 2.4, 0.2, 2.6)
				_:  # cycle combiné : deux tours de refroidissement, halle, salle de commande
					_libox(center, face, 0, P * 0.05, A * 0.55, P * 0.5, 15.0, gray)
					_push(mods.tank, Basis.from_scale(Vector3(3.2, 7.0, 3.2)), _lp(center, face, -A * 0.33, -P * 0.3) + Vector3(0, 0.2, 0), 0.0)
					_push(mods.tank, Basis.from_scale(Vector3(3.2, 7.0, 3.2)), _lp(center, face, A * 0.33, -P * 0.3) + Vector3(0, 0.2, 0), 0.0)
					_push(mods.chimney, Basis.from_scale(Vector3(1.2, 3.4, 1.2)), _lp(center, face, 0, -P * 0.3) + Vector3(0, 0.2, 0), 0.0)
					_lbox(center, face, -A * 0.36, P * 0.36, A * 0.26, P * 0.2, 7.0, Color(0.75, 0.77, 0.8), mods, "off")
		S_WATER:
			match lv:
				1:
					_push(mods.water_tower, Basis(), center + Vector3(0, 0.2, 0), 0.0)
				2:  # station de pompage : château d'eau, bâtiment des pompes, cuves
					_push(mods.water_tower, Basis(), _lp(center, face, -A * 0.25, 0) + Vector3(0, 0.2, 0), 0.0)
					_lbox(center, face, A * 0.25, P * 0.2, A * 0.42, P * 0.45, 5.0, Color(0.82, 0.8, 0.74), mods, "off")
					_push(mods.tank, Basis(), _lp(center, face, A * 0.25, -P * 0.25) + Vector3(0, 0.2, 0), 0.0)
				_:  # usine de traitement : bassins ronds, filtres, laboratoire, château d'eau
					for k in 4:
						var ka := (k % 2 - 0.5) * A * 0.42
						var kp := (float(k >> 1) - 0.5) * P * 0.42 - P * 0.08
						_push(mods.tank, Basis.from_scale(Vector3(2.4, 0.35, 2.4)), _lp(center, face, ka, kp) + Vector3(0, 0.2, 0), 0.0)
					_lbox(center, face, 0, P * 0.38, A * 0.6, P * 0.2, 6.0, Color(0.85, 0.85, 0.82), mods, "off")
					_push(mods.water_tower, Basis(), _lp(center, face, A * 0.4, P * 0.36) + Vector3(0, 0.2, 0), 0.0)
		S_HEALTH:
			var white := Color(0.92, 0.92, 0.9)
			match lv:
				1:  # clinique : deux étages, croix verte
					_lbox(center, face, 0, 0, A, P, 7.0, white, mods, "off")
					_lflat(center, face, 0, 0, A, P, 7.0)
					_push(mods.cross, rot, _lp(center, face, 0, wall_p) + Vector3(0, 5.4, 0), 0.0)
				2:  # centre médical en L : bâtiment principal et aile de consultations
					_lbox(center, face, 0, P * 0.22, A, P * 0.56, 13.0, white, mods, "off")
					_lbox(center, face, -A * 0.3, -P * 0.28, A * 0.4, P * 0.44, 7.0, white.darkened(0.06), mods, "off")
					_lflat(center, face, 0, P * 0.22, A, P * 0.56, 13.0)
					_push(mods.cross, rot, _lp(center, face, 0, wall_p) + Vector3(0, 11.4, 0), 0.0)
					_push(mods.hvac, Basis(), _lp(center, face, A * 0.25, P * 0.2) + Vector3(0, 13.2, 0), 0.0)
					_ltree(center, face, A * 0.28, -P * 0.3, 1.0)
				_:  # hôpital : socle, tour d'hospitalisation, hélistation, entrée des urgences
					_lbox(center, face, 0, 0, A, P, 7.0, white.darkened(0.05), mods, "off")
					_lbox(center, face, -A * 0.1, -P * 0.08, A * 0.5, P * 0.55, 21.0, white, mods, "off", 7.0)
					_lflat(center, face, -A * 0.1, -P * 0.08, A * 0.5, P * 0.55, 28.0)
					_push(mods.cross, Basis(Vector3.RIGHT, -PI * 0.5), _lp(center, face, -A * 0.1, -P * 0.08) + Vector3(0, 28.4, 0), 0.0)
					_push(mods.cross, rot, _lp(center, face, A * 0.3, wall_p) + Vector3(0, 5.4, 0), 0.0)
					_lslab(center, face, A * 0.3, wall_p + 1.5, A * 0.3, 3.0, 4.0, 0.3)   # auvent des urgences
					_lflat(center, face, 0, 0, A, P, 7.0)
		S_SCHOOL:
			var ochre := Color(0.9, 0.8, 0.55)
			match lv:
				1:  # école : bâtiment à toit de tuiles, cour plantée
					_lbox(center, face, 0, P * 0.2, A, P * 0.55, 7.0, ochre, mods, "off")
					_lroof(center, face, 0, P * 0.2, A, P * 0.55, 7.0, "roof_tile", 0.25)
					_ltree(center, face, -A * 0.25, -P * 0.3, 1.1)
					_ltree(center, face, A * 0.25, -P * 0.32, 0.9)
				2:  # groupe scolaire : bâtiment en U et gymnase
					_lbox(center, face, 0, P * 0.3, A, P * 0.4, 8.0, ochre, mods, "off")
					_lbox(center, face, -A * 0.36, -P * 0.18, A * 0.28, P * 0.56, 8.0, ochre, mods, "off")
					_libox(center, face, A * 0.3, -P * 0.22, A * 0.38, P * 0.48, 9.0, Color(0.7, 0.72, 0.75), false)
					_lflat(center, face, 0, P * 0.3, A, P * 0.4, 8.0)
					_ltree(center, face, -A * 0.02, -P * 0.2, 1.0)
				_:  # collège-lycée : bâtiment principal, ailes, gymnase, terrain de sport
					_lbox(center, face, 0, P * 0.34, A, P * 0.3, 11.0, ochre, mods, "off")
					_lbox(center, face, -A * 0.38, 0, A * 0.22, P * 0.36, 8.0, ochre.darkened(0.06), mods, "off")
					_libox(center, face, A * 0.32, P * 0.02, A * 0.34, P * 0.34, 10.0, Color(0.7, 0.72, 0.75), false)
					_lflat(center, face, 0, P * 0.34, A, P * 0.3, 11.0)
					fields.append(Transform3D(Basis.from_scale(Vector3(A * 0.06, 1.0, P * 0.025)) if absf(face.z) > 0.5 else Basis.from_scale(Vector3(P * 0.025, 1.0, A * 0.06)), _lp(center, face, 0, -P * 0.33)))
					fcol.append(Color(0.25, 0.5, 0.22))   # pelouse du terrain de sport
		S_POLICE:
			var blue := Color(0.55, 0.6, 0.7)
			match lv:
				1:
					_lbox(center, face, 0, 0, A, P, 9.0, blue, mods, "off")
					_lflat(center, face, 0, 0, A, P, 9.0)
					mods.band_blue.xf.append(Transform3D(rot * Basis.from_scale(Vector3(A * 0.8, 1.0, 1.0)), _lp(center, face, 0, wall_p) + Vector3(0, 7.4, 0)))
					mods.band_blue.lit.append(0.0)
				2:  # hôtel de police : bâtiment principal et garage des véhicules
					_lbox(center, face, -A * 0.18, 0, A * 0.64, P, 12.0, blue, mods, "off")
					_libox(center, face, A * 0.33, 0, A * 0.34, P * 0.8, 5.0, blue.darkened(0.2))
					_lflat(center, face, -A * 0.18, 0, A * 0.64, P, 12.0)
					mods.band_blue.xf.append(Transform3D(rot * Basis.from_scale(Vector3(A * 0.5, 1.0, 1.0)), _lp(center, face, -A * 0.18, wall_p) + Vector3(0, 10.4, 0)))
					mods.band_blue.lit.append(0.0)
				_:  # commissariat central : tour, socle, antenne radio
					_lbox(center, face, 0, 0, A, P, 7.0, blue.darkened(0.08), mods, "off")
					_lbox(center, face, 0, -P * 0.1, A * 0.55, P * 0.55, 15.0, blue, mods, "off", 7.0)
					_lflat(center, face, 0, -P * 0.1, A * 0.55, P * 0.55, 22.0)
					mods.ubox.xf.append(Transform3D(Basis.from_scale(Vector3(0.35, 10.0, 0.35)), _lp(center, face, A * 0.15, -P * 0.2) + Vector3(0, 22.2, 0)))
					mods.ubox.lit.append(0.0)
					mods.band_blue.xf.append(Transform3D(rot * Basis.from_scale(Vector3(A * 0.7, 1.0, 1.0)), _lp(center, face, 0, wall_p) + Vector3(0, 5.6, 0)))
					mods.band_blue.lit.append(0.0)
		S_FIRE:
			var red := Color(0.62, 0.24, 0.18)
			var doors := 2 * lv
			var hall_a := A if lv < 3 else A * 0.62
			var hall_off := 0.0 if lv < 3 else -A * 0.19
			_libox(center, face, hall_off, 0, hall_a, P * (1.0 if lv == 1 else 0.8), 8.0, red, false)
			for k in doors:
				var off := (k - (doors - 1) * 0.5) * minf(4.6, hall_a / doors)
				_push(mods.door, rot, _lp(center, face, hall_off + off, wall_p * (1.0 if lv == 1 else 0.8)) + Vector3(0, 0.2, 0), 0.0)
			mods.band_red.xf.append(Transform3D(rot * Basis.from_scale(Vector3(hall_a * 0.8, 1.0, 1.0)), _lp(center, face, hall_off, wall_p * (1.0 if lv == 1 else 0.8)) + Vector3(0, 6.6, 0)))
			mods.band_red.lit.append(0.0)
			if lv >= 2:   # tour de séchage des tuyaux
				_libox(center, face, -A * 0.42, -P * 0.4, 2.4, 2.4, 16.0, red, false)
			if lv >= 3:   # bureaux et tour de manœuvre
				_lbox(center, face, A * 0.32, P * 0.1, A * 0.3, P * 0.6, 10.0, Color(0.85, 0.82, 0.78), mods, "off")
				_libox(center, face, A * 0.35, -P * 0.38, 3.0, 3.0, 20.0, Color(0.75, 0.72, 0.68), false)
		S_BUS:
			var bus_c := Color(0.45, 0.55, 0.65)
			match lv:
				1:
					_libox(center, face, 0, 0, A, P, 7.0, bus_c)
				2:  # dépôt agrandi : halle plus longue et auvent de stationnement
					_libox(center, face, -A * 0.12, -P * 0.1, A * 0.76, P * 0.8, 8.5, bus_c)
					_lslab(center, face, A * 0.38, 0, A * 0.22, P * 0.9, 4.8, 0.3)
				_:  # centre des transports : grande halle, station de lavage, bureaux
					_libox(center, face, -A * 0.1, -P * 0.15, A * 0.8, P * 0.66, 10.0, bus_c)
					_lslab(center, face, A * 0.4, -P * 0.15, A * 0.16, P * 0.5, 5.0, 0.3)
					_lbox(center, face, -A * 0.25, P * 0.36, A * 0.5, P * 0.24, 9.0, Color(0.8, 0.82, 0.85), mods, "off")
			mods.band_blue.xf.append(Transform3D(rot * Basis.from_scale(Vector3(A * 0.5, 1.0, 1.0)), _lp(center, face, 0, wall_p) + Vector3(0, 6.0, 0)))
			mods.band_blue.lit.append(0.0)
		S_SHELTER:
			var beige := Color(0.8, 0.74, 0.62)
			match lv:
				1:
					_lbox(center, face, 0, 0, A, P, 7.0, beige, mods, "res")
					_lroof(center, face, 0, 0, A, P, 7.0, "roof_tile", 0.22)
				2:  # foyer agrandi : deux bâtiments autour d'un jardin
					_lbox(center, face, 0, P * 0.3, A, P * 0.4, 7.0, beige, mods, "res")
					_lbox(center, face, 0, -P * 0.32, A * 0.8, P * 0.36, 10.0, beige.darkened(0.06), mods, "res")
					_lflat(center, face, 0, -P * 0.32, A * 0.8, P * 0.36, 10.0)
					_lroof(center, face, 0, P * 0.3, A, P * 0.4, 7.0, "roof_tile", 0.22)
					_ltree(center, face, A * 0.3, 0, 0.9)
				_:  # centre d'hébergement : résidence en L, salle commune, jardin
					_lbox(center, face, 0, P * 0.3, A, P * 0.4, 13.0, beige, mods, "res")
					_lbox(center, face, -A * 0.35, -P * 0.2, A * 0.3, P * 0.6, 10.0, beige, mods, "res")
					_libox(center, face, A * 0.25, -P * 0.25, A * 0.3, P * 0.35, 4.5, Color(0.7, 0.66, 0.58), false)
					_lflat(center, face, 0, P * 0.3, A, P * 0.4, 13.0)
					_ltree(center, face, 0, -P * 0.35, 1.0)
					_ltree(center, face, A * 0.4, -P * 0.4, 0.8)
			mods.band_white.xf.append(Transform3D(rot * Basis.from_scale(Vector3(A * 0.4, 1.0, 1.0)), _lp(center, face, 0, wall_p) + Vector3(0, 5.6, 0)))
			mods.band_white.lit.append(0.0)
		S_DUMP:
			# Décharge (phase 5) : tas d'ordures, engin, clôture, bureau du gardien ; au niveau 2,
			# casiers bâchés ; au niveau 3, hall de tri.
			var dirt := Color(0.45, 0.4, 0.33)
			_libox(center, face, A * 0.36, P * 0.36, A * 0.22, P * 0.2, 3.2, Color(0.82, 0.8, 0.74), false)   # bureau
			var piles := 3 if lv == 1 else 4
			for k in piles:
				var ka := -A * 0.3 + (k % 2) * A * 0.38
				var kp := -P * 0.22 + float(k >> 1) * P * 0.36
				var col := dirt.lerp(Color(0.38, 0.42, 0.36), _rng.randf()) if lv == 1 else Color(0.3, 0.36, 0.3)   # bâche verte
				_libox(center, face, ka, kp, A * 0.3, P * 0.28, 1.6 + _rng.randf() * 1.6, col, false)
			if lv >= 3:
				_libox(center, face, A * 0.25, -P * 0.25, A * 0.4, P * 0.4, 8.0, Color(0.55, 0.6, 0.55))
			for sgn in [-1.0, 1.0]:   # clôture
				_lslab(center, face, 0, sgn * P * 0.48, A * 0.96, 0.12, 1.2, 1.0)
		S_SEWAGE:
			# Station d'épuration (phase 5) : bassins ronds, local technique ; plus de bassins
			# et un bâtiment de traitement aux niveaux supérieurs.
			var nb := 2 if lv == 1 else (4 if lv == 2 else 6)
			for k in nb:
				var cols_n := 2 if nb <= 4 else 3
				var ka := (float(k % cols_n) - (cols_n - 1) * 0.5) * A * (0.42 if cols_n == 2 else 0.3)
				var kp := (floorf(float(k) / cols_n) - 0.5) * P * 0.42 - P * 0.06 if nb > 2 else -P * 0.1
				_push(mods.tank, Basis.from_scale(Vector3(2.3, 0.3, 2.3)), _lp(center, face, ka, kp) + Vector3(0, 0.2, 0), 0.0)
			_libox(center, face, A * 0.3, P * 0.38, A * 0.32, P * 0.18, 4.0 + lv, Color(0.72, 0.76, 0.78), false)
			if lv >= 3:
				_libox(center, face, -A * 0.3, P * 0.38, A * 0.3, P * 0.18, 7.0, Color(0.78, 0.8, 0.8))
			_ltree(center, face, -A * 0.44, P * 0.44, 0.8)
		S_LIBRARY:
			# I-07-03 : bibliothèque, pierre claire et toit de tuiles ; médiathèque vitrée ensuite.
			var pierre := Color(0.86, 0.82, 0.72)
			_lbox(center, face, 0, P * 0.05, A * 0.9, P * 0.8, 7.0 + 2.0 * (lv - 1), pierre, mods, "off")
			_lroof(center, face, 0, P * 0.05, A * 0.9, P * 0.8, 7.0 + 2.0 * (lv - 1), "roof_tile", 0.2)
			if lv >= 2:
				_libox(center, face, A * 0.3, -P * 0.3, A * 0.35, P * 0.3, 4.5, Color(0.55, 0.68, 0.75), false)
			_ltree(center, face, -A * 0.42, -P * 0.4, 0.8)
			mods.band_white.xf.append(Transform3D(rot * Basis.from_scale(Vector3(A * 0.4, 1.0, 1.0)), _lp(center, face, 0, wall_p) + Vector3(0, 5.2, 0)))
			mods.band_white.lit.append(0.0)
		S_HALL:
			# Salle des fêtes : grande halle basse, auvent sur le parvis ; plus haute aux niveaux 2 et 3.
			var ocre := Color(0.85, 0.7, 0.5)
			var hh := 6.0 + 2.5 * (lv - 1)
			_lbox(center, face, 0, P * 0.1, A * 0.92, P * 0.7, hh, ocre, mods, "com")
			_lflat(center, face, 0, P * 0.1, A * 0.92, P * 0.7, hh)
			_libox(center, face, 0, -P * 0.33, A * 0.5, P * 0.12, 3.2, Color(0.6, 0.35, 0.25), false)
			_ltree(center, face, A * 0.42, -P * 0.42, 0.9)
			_ltree(center, face, -A * 0.42, -P * 0.42, 0.9)
			mods.band_red.xf.append(Transform3D(rot * Basis.from_scale(Vector3(A * 0.5, 1.0, 1.0)), _lp(center, face, 0, wall_p) + Vector3(0, hh - 1.2, 0)))
			mods.band_red.lit.append(0.0)
		S_ASSOC:
			# Maison des associations : petite maison à toit de tuiles, annexe au niveau 2 et plus.
			var enduit := Color(0.9, 0.86, 0.74)
			_lbox(center, face, 0, 0, A * 0.8, P * 0.7, 6.0, enduit, mods, "res")
			_lroof(center, face, 0, 0, A * 0.8, P * 0.7, 6.0, "roof_tile", 0.24)
			if lv >= 2:
				_libox(center, face, A * 0.38, -P * 0.3, A * 0.24, P * 0.3, 3.5, enduit.darkened(0.08), false)
			mods.band_blue.xf.append(Transform3D(rot * Basis.from_scale(Vector3(A * 0.35, 1.0, 1.0)), _lp(center, face, 0, wall_p) + Vector3(0, 4.6, 0)))
			mods.band_blue.lit.append(0.0)
	return true


## Apparence des services, à partir du kit.
func _build_service(b: Dictionary, center: Vector3, lw: float, ld: float, bxf: Array[Transform3D], bcol: Array[Color],
		ixf: Array[Transform3D], icol: Array[Color], slabs: Array[Transform3D], trees: Array[Transform3D],
		tcol: Array[Color], mods: Dictionary) -> void:
	var kind := int(b.kind)
	var face: Vector3 = b.face
	var rot := Basis(Vector3.UP, atan2(face.x, face.z))
	var W := lw - 2.0
	var D := ld - 2.0
	var depth := absf(face.x) * W + absf(face.z) * D
	var wall := center + face * depth * 0.5
	var lv := _svc_lv(b)
	var hm: float = [1.0, 1.4, 1.9][lv - 1]   # un service agrandi gagne des étages
	if not (kind in [S_PARK, L_PLAZA, L_BIGPARK, L_STADIUM, S_SOUP]):
		slabs.append(Transform3D(Basis.from_scale(Vector3(lw - 0.3, 0.2, ld - 0.3)), center + Vector3(0, 0.1, 0)))
	if _build_service_lv(b, center, lw, ld, mods, _arch_ctx.fields, _arch_ctx.fcol):
		return
	if kind in DEFENSE:
		Defense.dessiner(self, b, center, lw, ld, mods)
		return
	match kind:
		S_POWER:
			var ph := 10.0 + 2.0 * (lv - 1)
			ixf.append(Transform3D(Basis.from_scale(Vector3(W, ph, D)), center + Vector3(0, 0.2, 0)))
			icol.append(Color(0.6, 0.62, 0.65))
			_push(mods.chimney, Basis(), center + Vector3(W * 0.28, ph + 0.2, D * 0.25), 0.0)
			_push(mods.chimney, Basis(), center + Vector3(-W * 0.28, ph + 0.2, D * 0.25), 0.0)
			if lv >= 3:
				_push(mods.chimney, Basis(), center + Vector3(0, ph + 0.2, D * 0.25), 0.0)
			_push(mods.tank, Basis(), center + Vector3(0, ph + 0.2, -D * 0.25), 0.0)
			if lv >= 2:
				_push(mods.tank, Basis(), center + Vector3(W * 0.3, ph + 0.2, -D * 0.25), 0.0)
				_push(mods.tank, Basis(), center + Vector3(-W * 0.3, ph + 0.2, -D * 0.25), 0.0)
			_push(mods.door, rot, wall + Vector3(0, 0.2, 0), 0.0)
		S_WATER:
			_push(mods.water_tower, Basis(), center + Vector3(0, 0.2, 0), 0.0)
			if lv >= 2:   # station de pompage : bâtiment technique et cuves
				ixf.append(Transform3D(Basis.from_scale(Vector3(W * 0.45, 4.0, D * 0.35)), center + face * D * 0.3 + Vector3(0, 0.2, 0)))
				icol.append(Color(0.7, 0.72, 0.74))
			if lv >= 3:
				_push(mods.tank, Basis(), center - face * D * 0.3 + rot * Vector3(W * 0.3, 0.2, 0), 0.0)
				_push(mods.tank, Basis(), center - face * D * 0.3 + rot * Vector3(-W * 0.3, 0.2, 0), 0.0)
		S_HEALTH, S_SCHOOL, S_POLICE:
			var h := (10.0 if kind == S_HEALTH else (7.0 if kind == S_SCHOOL else 9.0)) * hm
			var col := Color(0.92, 0.92, 0.9) if kind == S_HEALTH else (Color(0.9, 0.8, 0.55) if kind == S_SCHOOL else Color(0.55, 0.6, 0.7))
			bxf.append(Transform3D(Basis.from_scale(Vector3(W, h, D)), center + Vector3(0, 0.2, 0)))
			bcol.append(col)
			_add_facade_modules(center, W, h, D, mods, Vector3.ZERO, Vector2.ZERO, 0.0, face, "off")
			var sign_pos := wall + Vector3(0, h - 1.6, 0)
			if kind == S_HEALTH:
				_push(mods.cross, rot, sign_pos, 0.0)
			else:
				var key := "band_white" if kind == S_SCHOOL else "band_blue"
				mods[key].xf.append(Transform3D(rot * Basis.from_scale(Vector3(W * 0.8, 1.0, 1.0)), sign_pos))
				mods[key].lit.append(0.0)
			if lv >= 2:
				_push(mods.hvac, Basis(), center + Vector3(W * 0.2, h + 0.2, -D * 0.2), 0.0)
			if kind == S_HEALTH and lv >= 3:   # hôpital : hélistation sur le toit
				_push(mods.cross, Basis(Vector3.RIGHT, -PI * 0.5), center + Vector3(0, h + 0.35, 0), 0.0)
		S_FIRE:
			var fh := 8.0 + 2.0 * (lv - 1)
			ixf.append(Transform3D(Basis.from_scale(Vector3(W, fh, D)), center + Vector3(0, 0.2, 0)))
			if lv >= 2:   # tour de séchage des tuyaux
				ixf.append(Transform3D(Basis.from_scale(Vector3(2.4, fh + 7.0, 2.4)), center - face * (D * 0.5 - 1.2) + rot * Vector3(W * 0.5 - 1.2, 0, 0) + Vector3(0, 0.2, 0)))
				icol.append(Color(0.62, 0.24, 0.18))
			icol.append(Color(0.62, 0.24, 0.18))
			for off in [-2.3, 2.3]:
				_push(mods.door, rot, wall + rot * Vector3(off, 0, 0) + Vector3(0, 0.2, 0), 0.0)
			mods.band_red.xf.append(Transform3D(rot * Basis.from_scale(Vector3(W * 0.8, 1.0, 1.0)), wall + Vector3(0, fh - 1.4, 0)))
			mods.band_red.lit.append(0.0)
		S_PARK:
			_push(mods.park, Basis(), center, 0.0)
			for o in [Vector3(3.6, 0, 3.6), Vector3(-3.6, 0, 3.6), Vector3(3.6, 0, -3.6), Vector3(-3.6, 0, -3.6)]:
				var sc := _rng.randf_range(0.85, 1.2)
				trees.append(Transform3D(Basis.from_scale(Vector3(sc, sc, sc)).rotated(Vector3.UP, _rng.randf() * TAU), center + o + Vector3(0, 0.2, 0)))
				var g := _rng.randf_range(0.85, 1.15)
				tcol.append(Color(0.2 * g, 0.36 * g, 0.15 * g))
		S_BUS:
			ixf.append(Transform3D(Basis.from_scale(Vector3(W, 7.0 + 1.5 * (lv - 1), D)), center + Vector3(0, 0.2, 0)))
			icol.append(Color(0.45, 0.55, 0.65))
			var along := rot * Vector3.RIGHT
			for off in [-W * 0.25, W * 0.25]:
				_push(mods.door, rot, wall + along * off + Vector3(0, 0.2, 0), 0.0)
			mods.band_blue.xf.append(Transform3D(rot * Basis.from_scale(Vector3(W * 0.6, 1.0, 1.0)), wall + Vector3(0, 6.0, 0)))
			mods.band_blue.lit.append(0.0)
		S_SHELTER:
			var sh := 7.0 * hm
			bxf.append(Transform3D(Basis.from_scale(Vector3(W, sh, D)), center + Vector3(0, 0.2, 0)))
			bcol.append(Color(0.8, 0.74, 0.62))
			_add_facade_modules(center, W, sh, D, mods, Vector3.ZERO, Vector2.ZERO, 0.0, face, "res")
			mods.band_white.xf.append(Transform3D(rot * Basis.from_scale(Vector3(W * 0.5, 1.0, 1.0)), wall + Vector3(0, 6.0, 0)))
			mods.band_white.lit.append(0.0)
		S_SOUP:
			_push(mods.soup, rot, center, 0.0)
		S_INCIN:
			# Incinérateur (phase 5) : halle, fosse de réception, haute cheminée.
			ixf.append(Transform3D(Basis.from_scale(Vector3(W, 11.0, D)), center + Vector3(0, 0.2, 0)))
			icol.append(Color(0.62, 0.64, 0.66))
			_push(mods.chimney, Basis.from_scale(Vector3(1.3, 3.6, 1.3)), center - face * (D * 0.3) + Vector3(0, 0.2, 0), 0.0)
			for off in [-W * 0.22, W * 0.22]:
				_push(mods.door, rot, wall + rot * Vector3(off, 0, 0) + Vector3(0, 0.2, 0), 0.0)
			mods.band_red.xf.append(Transform3D(rot * Basis.from_scale(Vector3(W * 0.5, 1.0, 1.0)), wall + Vector3(0, 9.6, 0)))
			mods.band_red.lit.append(0.0)
		S_PARKING:
			# Parking public : enrobé, places marquées en deux rangées, guérite à l'entrée.
			ixf.append(Transform3D(Basis.from_scale(Vector3(W, 0.12, D)), center + Vector3(0, 0.2, 0)))
			icol.append(Color(0.2, 0.21, 0.23))
			var along := rot * Vector3.RIGHT
			var long_side := absf(face.z) * W + absf(face.x) * D   # longueur le long de la rue
			var n_bays := maxi(3, int(long_side / 2.6))
			for k in n_bays + 1:
				var off := (float(k) / n_bays - 0.5) * (long_side - 1.0)
				for row in [-1.0, 1.0]:
					ixf.append(Transform3D(rot * Basis.from_scale(Vector3(0.12, 0.03, 2.2)), center + along * off - face * row * (depth * 0.25) + Vector3(0, 0.33, 0)))
					icol.append(Color(0.9, 0.9, 0.86))
			ixf.append(Transform3D(rot * Basis.from_scale(Vector3(1.6, 2.4, 1.6)), center + face * (depth * 0.5 - 1.0) + along * (long_side * 0.5 - 1.2) + Vector3(0, 0.2, 0)))
			icol.append(Color(0.85, 0.82, 0.74))
			mods.band_blue.xf.append(Transform3D(rot * Basis.from_scale(Vector3(0.9, 1.0, 1.0)), center + face * (depth * 0.5 - 0.15) + along * (long_side * 0.5 - 1.2) + Vector3(0, 2.2, 0)))
			mods.band_blue.lit.append(0.0)
		L_PLAZA:
			_push(mods.plaza, Basis(), center, 0.0)
		L_BIGPARK:
			_push(mods.big_park, Basis(), center, 0.0)
			for k in 10:  # bosquets autour de l'allée en anneau
				var a := TAU * k / 10.0 + _rng.randf() * 0.3
				var r := 4.9 if k % 2 == 0 else 10.8
				var sc := _rng.randf_range(0.9, 1.4)
				trees.append(Transform3D(Basis.from_scale(Vector3(sc, sc, sc)).rotated(Vector3.UP, _rng.randf() * TAU),
					center + Vector3(sin(a) * r, 0.2, cos(a) * r * (0.8 if r < 6.0 else 1.0))))
				var g := _rng.randf_range(0.85, 1.15)
				tcol.append(Color(0.2 * g, 0.36 * g, 0.15 * g))
		L_CLOCK:
			_push(mods.clock, Basis(), center + Vector3(0, 0.2, 0), 0.0)
		L_STADIUM:
			_push(mods.stadium, rot, center, 0.0)


## Numéro de composante connexe du réseau routier pour chaque case (-1 hors route).
func _road_components() -> PackedInt32Array:
	var comp := PackedInt32Array()
	comp.resize(N * N)
	comp.fill(-1)
	var next := 0
	var q := PackedInt32Array()
	for start in N * N:
		if _road[start] == 0 or comp[start] >= 0:
			continue
		q.clear()
		q.append(start)
		comp[start] = next
		var head := 0
		while head < q.size():
			var i := q[head]
			head += 1
			var x := i % N
			@warning_ignore("integer_division")
			var z := i / N
			for nb in [i + 1 if x + 1 < N else -1, i - 1 if x > 0 else -1, i + N if z + 1 < N else -1, i - N if z > 0 else -1]:
				if nb >= 0 and _road[nb] != 0 and comp[nb] < 0:
					comp[nb] = next
					q.append(nb)
		next += 1
	return comp


## Pictogrammes d'alerte au-dessus des bâtiments (visibles de près) : un cercle
## transparent cerclé de rouge contenant le symbole du manque :
## goutte = pas d'eau, éclair = pas d'électricité, insigne = manque de police,
## casque = incendie (pompiers), croix = malades (santé), point d'exclamation = abandon.
const ALERT_KINDS := ["eau", "elec", "police", "feu", "sante", "abandon"]
const ALERT_GLYPHS := {
	"eau": '<path d="M32 13 C26 23 20 30 20 37 a12 12 0 0 0 24 0 C44 30 38 23 32 13z" fill="#2f8cff" stroke="#0b2a55" stroke-width="2"/><path d="M26 38 a6 6 0 0 0 5 6" fill="none" stroke="#cfe6ff" stroke-width="2.5" stroke-linecap="round"/>',
	"elec": '<path d="M35 11 L20 35 H30 L27 53 L44 27 H34 Z" fill="#ffd21f" stroke="#4a3500" stroke-width="2" stroke-linejoin="round"/>',
	"police": '<path d="M32 12 L46 18 V30 C46 40 40 47 32 51 C24 47 18 40 18 30 V18 Z" fill="#1d4fb8" stroke="#0a1a3d" stroke-width="2"/><path d="M32 22 l3 6.5 7 .7 -5.3 4.6 1.6 6.9 -6.3 -3.7 -6.3 3.7 1.6 -6.9 -5.3 -4.6 7 -.7z" fill="#ffd21f"/>',
	"feu": '<path d="M15 41 C15 27 22 18 32 18 C42 18 49 27 49 41 Z" fill="#d62a1e" stroke="#3d0805" stroke-width="2"/><path d="M11 41 H53 V46 H11 Z" fill="#d62a1e" stroke="#3d0805" stroke-width="2"/><path d="M32 18 V41" stroke="#ffcf3a" stroke-width="3"/><path d="M27 33 h10 v-6 h-10z" fill="#ffcf3a"/>',
	"sante": '<path d="M27 15 H37 V27 H49 V37 H37 V49 H27 V37 H15 V27 H27 Z" fill="#ffffff" stroke="#c4121a" stroke-width="3" stroke-linejoin="round"/>',
	"abandon": '<path d="M32 15 V38" stroke="#333" stroke-width="7" stroke-linecap="round"/><circle cx="32" cy="48" r="4" fill="#333"/>',
}
var _alert_mm := {}
var _alert_low := false   # caméra près du sol : pictogrammes masqués par les murs


func _alert_texture(kind: String) -> ImageTexture:
	var ring := "#e01b1b" if kind != "abandon" else "#8a8a8a"
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64"><circle cx="32" cy="32" r="28" fill="#ffffff" fill-opacity="0.28" stroke="%s" stroke-width="5"/>%s</svg>' % [ring, ALERT_GLYPHS[kind]]
	var img := Image.new()
	if img.load_svg_from_string(svg, 2.0) != OK:
		img = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _build_markers() -> void:
	var size := N * CELL
	for kind in ALERT_KINDS:
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = _alert_texture(kind)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.billboard_keep_scale = true
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mat.no_depth_test = true
		mat.render_priority = 8
		var quad := QuadMesh.new()
		quad.size = Vector2(5.0, 5.0)
		quad.material = mat
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = quad
		mm.instance_count = 300
		mm.visible_instance_count = 0
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Alerte_" + kind
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.custom_aabb = AABB(Vector3(-size, -1, -size), Vector3(size * 2, 200, size * 2))
		add_child(mmi)
		_alert_mm[kind] = mm
	_markers = _alert_mm["eau"]   # compatibilité : les tests lisent encore _markers
	_build_site_fx()


## Liste des alertes d'un bâtiment, de la plus grave à la moins grave (2 au plus).
func _alerts_of(b: Dictionary) -> Array:
	var out := []
	var k := int(b.kind)
	if int(b.get("fire", 0)) > 0:
		out.append("feu")
	if k >= S_POWER:
		return out
	if is_abandoned(b):
		out.append("abandon")
		return out
	if float(b.get("build", 0.0)) > 0.0:
		return out
	if not b.power and k != Z_AGRI:
		out.append("elec")
	if not b.water:
		out.append("eau")
	var i: int = int(b.z) * N + int(b.x)
	var nn := N * N
	if _crime.size() > i and _cov.size() >= nn * 3 and _crime[i] > 0.45 and _cov[nn * 2 + i] < 0.25:
		out.append("police")
	if k == Z_RES and float(b.get("sick", 0.0)) > 0.45 and _cov.size() > i and _cov[i] < 0.25:
		out.append("sante")
	return out.slice(0, 2)


func _update_markers() -> void:
	if _alert_mm.is_empty():
		return
	var counts := {}
	for kind in ALERT_KINDS:
		counts[kind] = 0
	var show := _dist_cam < 700.0
	var t := Time.get_ticks_msec() * 0.001
	# Caméra basse (flânerie, vue rasante) : pictogrammes limités aux environs et cachés
	# derrière les murs ; sinon, les alertes lointaines formaient une ligne de points
	# roses à l'horizon, dessinée par-dessus les immeubles.
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var cam_pos: Vector3 = cam.global_position if cam else Vector3(0, 1e6, 0)
	var low := cam_pos.y < 40.0
	var reach := clampf(cam_pos.y * 4.0 + 100.0, 120.0, 1.0e6)
	if low != _alert_low:
		_alert_low = low
		for kind in ALERT_KINDS:
			var mat: StandardMaterial3D = (_alert_mm[kind] as MultiMesh).mesh.material
			mat.no_depth_test = not low
	if show:
		for b in _bld.values():
			var al := _alerts_of(b)
			if al.is_empty():
				continue
			var top: float = (b.h if int(b.kind) != Z_AGRI else 2.0) + (12.0 if int(b.get("fire", 0)) > 0 else 4.5) + sin(t * 2.4 + b.x) * 0.5
			var base := _cell_pos(b.x + (b.w - 1) * 0.5, b.z + (b.d - 1) * 0.5) + Vector3(0, top, 0)
			if base.distance_squared_to(cam_pos) > reach * reach:
				continue
			for j in al.size():
				var kind: String = al[j]
				var mm: MultiMesh = _alert_mm[kind]
				var n: int = counts[kind]
				if n >= mm.instance_count:
					continue
				# Pulsation pour l'incendie, décalage vertical si deux alertes.
				var sc := 1.0 + (0.12 * sin(t * 7.0) if kind == "feu" else 0.0)
				mm.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * sc), base + Vector3(0, 5.6 * j, 0)))
				counts[kind] = n + 1
	for kind in ALERT_KINDS:
		(_alert_mm[kind] as MultiMesh).visible_instance_count = counts[kind]
	_update_site_fx()


# --- Effets animés : poussière de chantier, flammes, braises et fumée ---------------
const FX_DUST_MAX := 20
const FX_FIRE_MAX := 12
var _fx_dust: Array[GPUParticles3D] = []
var _fx_fire: Array = []   # [flammes, fumée, braises, lumière]
var _fx_next := 0


func _soft_dot(c0: Color) -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length() / 31.5
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(c0.r, c0.g, c0.b, a * a * c0.a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _particle_mat(tex: Texture2D, additive: bool, lit: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	if not lit:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _ramp(cols: Array, offs: Array) -> GradientTexture1D:
	var g := Gradient.new()
	g.colors = PackedColorArray(cols)
	g.offsets = PackedFloat32Array(offs)
	var gt := GradientTexture1D.new()
	gt.gradient = g
	return gt


func _emitter(amount: int, life: float, tex: Texture2D, additive: bool, lit: bool, size: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.emitting = false
	p.visible = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-20, -2, -20), Vector3(40, 50, 40))
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = _particle_mat(tex, additive, lit)
	p.draw_pass_1 = q
	add_child(p)
	return p


func _build_site_fx() -> void:
	var dust_tex := _soft_dot(Color(0.78, 0.7, 0.58, 0.7))
	var flame_tex := _soft_dot(Color(1, 1, 1, 1))
	var smoke_tex := _soft_dot(Color(1, 1, 1, 0.8))
	for k in FX_DUST_MAX:
		var p := _emitter(26, 3.2, dust_tex, false, true, 2.2)
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(6, 0.5, 6)
		pm.direction = Vector3(0.3, 1, 0)
		pm.spread = 50.0
		pm.initial_velocity_min = 0.4
		pm.initial_velocity_max = 1.4
		pm.gravity = Vector3(0.25, 0.05, 0.1)
		pm.damping_min = 0.3
		pm.damping_max = 0.6
		pm.scale_min = 0.8
		pm.scale_max = 2.4
		pm.scale_curve = _curve_tex([0.4, 1.0, 1.4])
		pm.color_ramp = _ramp([Color(1, 1, 1, 0), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)], [0.0, 0.25, 1.0])
		p.process_material = pm
		_fx_dust.append(p)
	for k in FX_FIRE_MAX:
		var fl := _emitter(90, 1.1, flame_tex, true, false, 3.6)
		var fm := ParticleProcessMaterial.new()
		fm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		fm.emission_box_extents = Vector3(4, 0.4, 4)
		fm.direction = Vector3(0, 1, 0)
		fm.spread = 12.0
		fm.initial_velocity_min = 3.5
		fm.initial_velocity_max = 7.0
		fm.gravity = Vector3(0, 2.0, 0)
		fm.scale_min = 1.0
		fm.scale_max = 2.4
		fm.scale_curve = _curve_tex([1.0, 0.8, 0.15])
		fm.turbulence_enabled = true
		fm.turbulence_noise_strength = 1.5
		fm.color_ramp = _ramp([Color(1.0, 0.95, 0.6, 1), Color(1.0, 0.55, 0.1, 0.9), Color(0.85, 0.15, 0.03, 0.6), Color(0.2, 0.05, 0.02, 0)], [0.0, 0.25, 0.6, 1.0])
		fl.process_material = fm
		var sm := _emitter(60, 8.0, smoke_tex, false, true, 7.0)
		var smm := ParticleProcessMaterial.new()
		smm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		smm.emission_box_extents = Vector3(2.5, 0.5, 2.5)
		smm.direction = Vector3(0, 1, 0)
		smm.spread = 10.0
		smm.initial_velocity_min = 3.0
		smm.initial_velocity_max = 4.5
		smm.gravity = Vector3(1.2, 0.3, 0.6)
		smm.damping_min = 0.2
		smm.damping_max = 0.4
		smm.scale_min = 1.0
		smm.scale_max = 1.8
		smm.scale_curve = _curve_tex([0.6, 2.0, 3.5])
		smm.color_ramp = _ramp([Color(0.25, 0.22, 0.2, 0), Color(0.12, 0.11, 0.1, 0.75), Color(0.35, 0.34, 0.33, 0.35), Color(0.5, 0.5, 0.5, 0)], [0.0, 0.12, 0.6, 1.0])
		sm.process_material = smm
		var em := _emitter(40, 2.2, flame_tex, true, false, 0.35)
		var emm := ParticleProcessMaterial.new()
		emm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		emm.emission_box_extents = Vector3(3, 0.5, 3)
		emm.direction = Vector3(0, 1, 0)
		emm.spread = 35.0
		emm.initial_velocity_min = 4.0
		emm.initial_velocity_max = 8.0
		emm.gravity = Vector3(0.8, -1.0, 0.4)
		emm.turbulence_enabled = true
		emm.turbulence_noise_strength = 3.0
		emm.color_ramp = _ramp([Color(1, 0.8, 0.3, 1), Color(1, 0.35, 0.05, 0)], [0.0, 1.0])
		em.process_material = emm
		var li := OmniLight3D.new()
		li.light_color = Color(1.0, 0.5, 0.18)
		li.omni_range = 22.0
		li.light_energy = 0.0
		li.visible = false
		add_child(li)
		_fx_fire.append([fl, sm, em, li])


func _curve_tex(pts: Array) -> CurveTexture:
	var c := Curve.new()
	c.max_value = 4.0
	for j in pts.size():
		c.add_point(Vector2(float(j) / float(pts.size() - 1), pts[j]))
	var ct := CurveTexture.new()
	ct.curve = c
	return ct


func _fx_set(p: GPUParticles3D, on: bool, pos: Vector3) -> void:
	if on:
		p.global_position = pos
		if not p.visible:
			p.visible = true
			p.restart()
		p.emitting = true
	else:
		p.emitting = false
		p.visible = false


## Place les émetteurs sur les chantiers et les incendies les plus proches de la caméra.
func _update_site_fx() -> void:
	if _fx_dust.is_empty():
		return
	var t := Time.get_ticks_msec()
	# Scintillement des lueurs d'incendie à chaque image.
	for f in _fx_fire:
		var li: OmniLight3D = f[3]
		if li.visible:
			li.light_energy = 2.6 + 1.2 * sin(t * 0.021 + li.position.x) + 0.6 * sin(t * 0.047)
	if t < _fx_next:
		return
	_fx_next = t + 400
	var cam := get_viewport().get_camera_3d()
	var cpos := cam.global_position if cam else Vector3.ZERO
	var on := _dist_cam < 650.0
	var sites := []
	var fires := []
	if on:
		for b in _bld.values():
			var c := _cell_pos(b.x + (b.w - 1) * 0.5, b.z + (b.d - 1) * 0.5)
			var d2 := c.distance_squared_to(cpos)
			if d2 > 500.0 * 500.0:
				continue
			if int(b.get("fire", 0)) > 0:
				fires.append([d2, c + Vector3(0, (0.5 if int(b.kind) == Z_AGRI else float(b.h)) + 0.2, 0)])
			var p := float(b.get("build", 0.0))
			if p > 0.0 and p < 0.9 and not bool(b.get("reno", false)):
				sites.append([d2, c + Vector3(0, 0.3, 0)])
	sites.sort_custom(func(x, y): return x[0] < y[0])
	fires.sort_custom(func(x, y): return x[0] < y[0])
	for k in _fx_dust.size():
		_fx_set(_fx_dust[k], k < sites.size(), sites[k][1] if k < sites.size() else Vector3.ZERO)
	for k in _fx_fire.size():
		var hit := k < fires.size()
		var pos: Vector3 = fires[k][1] if hit else Vector3.ZERO
		_fx_set(_fx_fire[k][0], hit, pos)
		_fx_set(_fx_fire[k][1], hit, pos + Vector3(0, 2.5, 0))
		_fx_set(_fx_fire[k][2], hit, pos)
		var li: OmniLight3D = _fx_fire[k][3]
		li.visible = hit
		if hit:
			li.global_position = pos + Vector3(0, 3.0, 0)


# --- Fonctions redéfinies plus loin dans la chaîne (déclarées ici pour l'analyse) ---


func _compute_effects() -> void:
	pass


func _pay(amount: int, what: String) -> bool:
	return false


func _sync_traffic(force: bool) -> void:
	pass


func _undo_begin(what: String, cost: int) -> Dictionary:
	return {}


func _undo_keep_building(_rec: Dictionary, _id: int) -> void:
	pass


func _undo_push(rec: Dictionary) -> void:
	pass


## Lot 3 : applique albedo/normal/rugosité d'un dossier textures/ en triplanaire monde.
func _apply_triplanar(m: StandardMaterial3D, folder: String, size_m: float, tint: Color, normal_scale := 1.0) -> void:
	if m == null:
		return
	var a := _tex(folder, "albedo")
	if a == null:
		return
	m.albedo_texture = a
	m.albedo_color = tint
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / size_m
	var n := _tex(folder, "normal")
	if n:
		m.normal_enabled = true
		m.normal_texture = n
		m.normal_scale = normal_scale
	var r := _tex(folder, "rough")
	if r:
		m.roughness_texture = r
