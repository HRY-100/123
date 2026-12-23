extends "res://bench/city_data.gd"
## Terrain : relief, eau, Terrain3D, horizon, ciel et atmosphère, rendu.
## (Partie de la scène de jeu ; voir city_data.gd.)

const Fils := preload("res://bench/fils.gd")


## Rendu : anticrénelage, ombres, sonde de reflets pour les façades vitrées.
func _setup_render() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	RenderingServer.directional_shadow_atlas_set_size(4096, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS   # 2 cascades : ~moitié du coût des ombres sur mobile
	_sun.directional_shadow_blend_splits = true
	_sun.shadow_bias = 0.04
	_sun.shadow_normal_bias = 1.2
	_probe = ReflectionProbe.new()
	_probe.name = "Reflets"
	_probe.size = Vector3(520, 180, 520)
	_probe.update_mode = ReflectionProbe.UPDATE_ONCE   # recalculée quand on la déplace
	_probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	_probe.max_distance = 900.0
	_probe.position = Vector3(0, 40, 0)
	_probe.visible = use_probe
	add_child(_probe)


# --- Remplacement des étapes du benchmark --------------------------------------------

func _build_ground() -> void:
	var tm := Kit.make_tree_materials()
	_tree0 = Kit.tree_lod0(tm)
	_tree1 = Kit.tree_lod1(tm)
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.5, 0.48, 0.45)
	rock_mat.roughness = 0.95
	var ra := _tex("terrain/rock", "albedo")
	if ra:
		rock_mat.albedo_texture = ra
		rock_mat.albedo_color = Color(0.85, 0.85, 0.85)
		rock_mat.uv1_triplanar = true
		rock_mat.uv1_world_triplanar = true
		rock_mat.uv1_scale = Vector3.ONE / 3.0
		var rn := _tex("terrain/rock", "normal")
		if rn:
			rock_mat.normal_enabled = true
			rock_mat.normal_texture = rn
	_rock_mesh = Kit.rock_mesh(rock_mat)
	_bush_mesh = Kit.bush_mesh(tm)
	_terrain.resize(N * N)
	_rtype.resize(1)   # le terrain est généré ensuite, avec l'écran de chargement


# --- Terrain ---------------------------------------------------------------------------

## Type de terrain d'une case, y compris hors de la carte (le décor prolonge rivière,
## mer et collines). Renvoie [type, hauteur de colline].
func _terrain_at(cx: int, cz: int, na: FastNoiseLite, nb: FastNoiseLite) -> Array:
	var inside := cx >= 0 and cz >= 0 and cx < N and cz < N
	if _map_type == MAP_PLANETE and _pgen != null:
		return _planete_cell(cx, cz, inside)
	var center_row := inside and absi(cz - (N >> 1)) <= 1
	var hill_n := nb.get_noise_2d(cx * 1.0, cz * 1.0)
	var hill_thr := 2.0
	var water := false
	match _map_type:
		0:  # Plaine : relief seulement hors de la carte
			hill_thr = 0.35 if not inside else 2.0
		1:  # Rivière nord-sud qui serpente
			var xr := N * 0.5 + 9.0 + na.get_noise_1d(cz * 1.0) * 16.0
			var w := 1.4 + (na.get_noise_1d(cz * 1.0 + 500.0) + 1.0) * 0.6
			water = absf(cx - xr) < w
			hill_thr = 0.55
		2:  # Littoral : mer à l'est
			var xs := N * 0.72 + na.get_noise_1d(cz * 1.0) * 7.0
			water = cx > xs
			hill_thr = 0.45 if cx < N * 0.4 else 2.0
		3:  # Collines
			hill_thr = 0.18
		4:  # Lacs
			water = na.get_noise_2d(cx * 1.0, cz * 1.0) > 0.42
			hill_thr = 0.5
		5:  # Montagnes : vallée constructible cernée de sommets
			hill_thr = 0.3
	if not inside and hill_thr > 1.0:
		hill_thr = 0.35
	if water:
		return [T_WATER, 0.0]
	var hh := 0.0
	if hill_n > hill_thr and not center_row:
		hh = 6.0 + clampf((hill_n - hill_thr) / 0.35, 0.0, 1.0) * (44.0 if _map_type == 5 else 26.0)
	if not inside:
		# Montagnes de la marge : crêtes qui montent en s'éloignant de la carte.
		var dout := maxi(maxi(-cx, cx - (N - 1)), maxi(-cz, cz - (N - 1)))
		var ridge := 1.0 - absf(_mtn_noise.get_noise_2d(cx * 1.0, cz * 1.0))
		var mtn := pow(ridge, 2.2) * 150.0 * smoothstep(3.0, 22.0, float(dout))
		if _map_type == 5:
			mtn = pow(ridge, 1.8) * 190.0 * smoothstep(1.0, 14.0, float(dout))
		elif _map_type == 0:
			mtn *= 0.45
		if mtn > hh:
			hh = mtn
	if hh > 7.0:
		return [T_HILL, hh]
	return [T_LAND, 0.0]


## Case de la carte « Planète » : altitude du carré de la planète, convertie en eau, terrain
## plat ou relief (étape 4). La rangée du milieu reste sans relief (première route).
func _planete_cell(cx: int, cz: int, inside: bool) -> Array:
	var d: Vector3 = _pgen.dir_case(int(_planete.face), int(_planete.x), int(_planete.y), cx, cz, N, bool(_planete.get("endroit", false)))
	var t: Array = PlaneteGen.type_case(_pgen.altitude(d), _pbase + _pgen.regional(d), inside)
	match int(t[0]):
		PlaneteGen.EAU:
			return [T_WATER, 0.0]
		PlaneteGen.RELIEF:
			if inside and absi(cz - (N >> 1)) <= 1:
				return [T_LAND, 0.0]
			return [T_HILL, t[1]]
	return [T_LAND, 0.0]


var _terraformee := false   # l'aspect avec lequel le sol a été fait


## Aspect du carré : sol nu de la vraie carte tant que la zone n'est pas terraformée.
func _aspect_du_corps() -> void:
	var g = _pgen if _pgen.version == PlaneteGen.VERSION else PlaneteGen.new(int(_planete.graine), int(_planete.niveau), str(_planete.get("genre", "")))
	var d: Vector3 = g.centre_carre(int(_planete.face), int(_planete.x), int(_planete.y))
	var fiche := PlaneteTerra.Registre.lire(int(_planete.graine), int(_planete.niveau))
	_terraformee = PlaneteTerra.terraformee(fiche, g, d)
	var a: Dictionary = g.aspect(d, _terraformee)
	_sol_nu = not a.vert
	# Un peu moins saturé, et relevé quand la carte est très sombre : lisible de près.
	var c: Color = a.couleur
	var l := c.get_luminance()
	c = c.lerp(Color(l, l, l), 0.2) * maxf(1.0, minf(0.42 / maxf(l, 0.05), 1.8))
	_sol_couleur = Color(minf(c.r, 1.0), minf(c.g, 1.0), minf(c.b, 1.0))
	if _sol_nu and not g.habitable():
		var h: Color = (_sol_couleur as Color).lerp(Color(0.85, 0.68, 0.5), 0.55)
		_ciel = {"vide": 0.0, "zenith": h.darkened(0.35), "horizon": h} if g.air else {"vide": 1.0, "zenith": Color.BLACK, "horizon": Color(0.004, 0.004, 0.006)}


## Ciel terrestre, ou celui du corps : noir et étoilé sans air, teinté de poussière avec air.
func _ciel_du_corps() -> void:
	if _sky_mat == null:
		return
	_sky_mat.set_shader_parameter("vide", _ciel.get("vide", 0.0))
	_sky_mat.set_shader_parameter("nuages", 1.0 if _ciel.is_empty() else 0.0)
	_sky_mat.set_shader_parameter("zenith_day", _ciel.get("zenith", Color(0.16, 0.35, 0.72)))
	_sky_mat.set_shader_parameter("horizon_day", _ciel.get("horizon", Color(0.62, 0.74, 0.87)))


func _generate_terrain() -> void:
	_relief.debut_terrain()
	_pgen = null
	_sol_nu = false
	_ciel = {}
	if _map_type == MAP_PLANETE and not _planete.is_empty():
		_pgen = PlaneteGen.new(int(_planete.graine), int(_planete.niveau), str(_planete.get("genre", "")), int(_planete.get("sol", PlaneteGen.VERSION)))
		_pbase = _pgen.base_carre(int(_planete.face), int(_planete.x), int(_planete.y))
		_aspect_du_corps()
	_ciel_du_corps()
	var na := FastNoiseLite.new()
	na.seed = _map_seed
	na.frequency = 0.035
	var nb := FastNoiseLite.new()
	nb.seed = _map_seed + 77
	nb.frequency = 0.06
	nb.fractal_octaves = 3
	var nc := FastNoiseLite.new()
	nc.seed = _map_seed + 151
	nc.frequency = 0.004
	_mtn_noise = FastNoiseLite.new()
	_mtn_noise.seed = _map_seed + 999
	_mtn_noise.frequency = 0.045
	_mtn_noise.fractal_octaves = 4

	_slice_us = Time.get_ticks_usec()
	if _loading:
		_loading.step("Relief, rivières et littoral…", 0.15)
	# Les calculs se font sur les autres cœurs (fils.gd) ; ici, seulement les nœuds et les images.
	# 1. Types et hauteurs sur la carte + marge décorative.
	var M := MARGIN_CELLS
	var R := N + 2 * M
	var rtype := PackedByteArray()
	var rh := PackedFloat32Array()
	for b in await Fils.tous(self, Fils.bandes(R, _calcul_types.bind(na, nb))):
		rtype.append_array(b[0])
		rh.append_array(b[1])
	for z in N:
		for x in N:
			_terrain[z * N + x] = rtype[(z + M) * R + x + M]
	# 2. Collines adoucies ; profondeur de l'eau par case, pour sa couleur et l'écume.
	var r: Array = await Fils.tous(self, [_calcul_pentes.bind(rtype, rh, R), _calcul_profondeur.bind(rtype, R)])
	rh = r[0]
	var depth_img: Image = r[1]
	_rtype = rtype
	_rh = rh
	_rsize = R

	if _loading:
		_loading.step("Modelage du terrain…", 0.25)
	# 3. Hauteurs : un sommet tous les 6 m (centres et bords des cases), et le sol de Terrain3D.
	#    En même temps : forêts, rochers et haies, horizon, textures de sol.
	var extent := (N * 0.5 + M) * CELL
	_hv_n = int(extent * 2.0 / TERRAIN_STEP) + 1
	_hv_origin = -extent
	_ht_on = use_terrain3d and ClassDB.class_exists("Terrain3D")
	_ht_noise = nc
	var secours := not _ht_on   # avec Terrain3D, seules les hauteurs servent : pas de maillage
	var sommets := Fils.bandes(_hv_n, _calcul_sommets.bind(R, nc, secours))
	_an_radii = _rayons_horizon()
	var horizon := Fils.bandes(_an_radii.size(), _calcul_horizon.bind(_bruit(4242, 0.0006, 5), _ref_planete()))
	var vegetation := _calcul_vegetation.bind(_bruit(41, 0.08))
	var bruits := {"zones": _bruit(303, 0.02), "chemins": _bruit(505, 0.0035, 2), "bois": _bruit(41, 0.08)}
	var hauteurs: Array = []
	var textures: Array = []
	if _ht_on:
		hauteurs = Fils.bandes(T3D_RES, _calcul_sol.bind(bruits))
		textures = _textures_a_faire()
	var lot: Array = sommets + hauteurs + textures
	var suite: Array = horizon + [vegetation]
	if _ht_on:
		lot += [_calcul_berges] + suite
	r = await Fils.tous(self, lot)
	var cols := PackedColorArray()
	_heights = PackedFloat32Array()
	for b in r.slice(0, sommets.size()):
		_heights.append_array(b[0])
		cols.append_array(b[1])
	if secours:   # leur hauteur se lit sur ces sommets
		r.append_array(await Fils.tous(self, suite))
	var plantes: Dictionary = r.pop_back()
	_an_h = PackedFloat32Array()
	_an_col = PackedColorArray()
	for b in r.slice(r.size() - horizon.size()):
		_an_h.append_array(b[0])
		_an_col.append_array(b[1])
	# 4. Ce qui dépend des hauteurs : textures et herbe du sol, bande qui joint l'horizon.
	if _loading:
		_loading.step("Herbe, roche, sable et neige…", 0.45)
	var h := PackedFloat32Array()
	var water := PackedByteArray()
	var pousses := PackedFloat64Array()
	var fin: Array = [_calcul_anneau]
	if _pgen:
		fin.append(_calcul_bordure)
	var nb_fin := fin.size()
	if _ht_on:
		var k0 := sommets.size()
		for b in r.slice(k0, k0 + hauteurs.size()):
			h.append_array(b[0])
			water.append_array(b[1])
			pousses.append_array(b[2])
		_garder_textures(r.slice(k0 + hauteurs.size(), k0 + hauteurs.size() + textures.size()))
		var berges: PackedByteArray = r[k0 + hauteurs.size() + textures.size()]
		fin += [_calcul_herbe.bind(pousses)] + Fils.bandes(T3D_RES, _calcul_teintes.bind(h, water, berges, bruits))
	var f: Array = await Fils.tous(self, fin)
	_slice_us = Time.get_ticks_usec()

	if _terrain_root:
		_terrain_root.queue_free()
	_terrain_root = Node3D.new()
	_terrain_root.name = "Terrain"
	add_child(_terrain_root)
	if _ht_on:
		var t0 := Time.get_ticks_usec()
		await _t3d_build(h, f.slice(nb_fin + 1), f[nb_fin])
		print("Terrain Terrain3D posé en %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	else:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 0.95
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var ground := MeshInstance3D.new()
		ground.name = "Sol"
		ground.mesh = _maillage_secours(cols)
		ground.material_override = mat
		_terrain_root.add_child(ground)
	var wplane := PlaneMesh.new()
	wplane.size = Vector2(14000.0, 14000.0)   # jusqu'à l'horizon (mer, lacs du décor lointain)
	wplane.subdivide_width = 220
	wplane.subdivide_depth = 220
	var wmat := ShaderMaterial.new()
	var wsh := Shader.new()
	wsh.code = WATER_SHADER
	wmat.shader = wsh
	wmat.set_shader_parameter("depth_map", ImageTexture.create_from_image(depth_img))
	wmat.set_shader_parameter("map_origin", Vector2(-R * CELL * 0.5, -R * CELL * 0.5))
	wmat.set_shader_parameter("map_size", R * CELL)
	wmat.set_shader_parameter("wave_amp", 0.35 if _map_type == 2 else 0.12)
	if int(_planete.get("graine", 0)) == PlaneteGen.SOL + 9 and _map_type == MAP_PLANETE and _sol_nu:
		wmat.set_shader_parameter("shallow", Color(0.20, 0.13, 0.06))   # Titan : méthane
		wmat.set_shader_parameter("deep", Color(0.05, 0.03, 0.015))
	_water_mat = wmat
	var water_mi := MeshInstance3D.new()
	water_mi.name = "Eau"
	water_mi.mesh = wplane
	water_mi.material_override = wmat
	water_mi.position = Vector3(0, WATER_Y, 0)
	water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_terrain_root.add_child(water_mi)

	if _loading:
		_loading.step("Plantation des forêts et des rochers…", 0.85)
	var n_bush := 0
	for e: Array in (plantes.buissons as Dictionary).values():
		await _souffler()
		n_bush += e[0].size()
		_terrain_root.add_child(_make_mmi(_bush_mesh, null, e[0], e[1], 0.0, 380.0, true, "Buissons"))
	print("Décor : %d buissons (haies et lisières)" % n_bush)
	for e: Array in (plantes.arbres as Dictionary).values():
		await _souffler()
		var pres := _make_mmi(_tree0, null, e[0], e[1], 0.0, 90.0, true, "Foret")
		var loin := _make_mmi(_tree1, null, e[0], e[1], 90.0, 1100.0, false, "ForetLoin")
		_terrain_root.add_child(pres)
		_terrain_root.add_child(loin)
		_relief.ajouter_decor([pres.multimesh, loin.multimesh], e[0])
	var no_col: Array[Color] = []
	for xf: Array[Transform3D] in (plantes.rochers as Dictionary).values():
		await _souffler()
		var rochers := _make_mmi(_rock_mesh, null, xf, no_col, 0.0, 500.0, true, "Rochers")
		_terrain_root.add_child(rochers)
		_relief.ajouter_decor([rochers.multimesh], xf)
	if _loading:
		_loading.step("Montagnes de l'horizon…", 0.95)
	await _souffler()
	_poser_horizon(f.slice(0, nb_fin))


## Bruit du terrain : graine de la carte + s.
func _bruit(s: int, frequence: float, octaves := 0) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = _map_seed + s
	n.frequency = frequence
	if octaves > 0:
		n.fractal_octaves = octaves
	return n


# --- Calculs du sol (autres cœurs) -----------------------------------------------------
# Appelés par Fils.tous() hors du fil principal : ni nœud, ni texture, ni donnée de la partie
# en cours ; seulement la carte (N, _rtype, _rh, _pgen), qui ne change pas pendant ce temps.

## Types et hauteurs des rangées a à b (carte + marge).
func _calcul_types(a: int, b: int, na: FastNoiseLite, nb: FastNoiseLite) -> Array:
	var R := N + 2 * MARGIN_CELLS
	var types := PackedByteArray()
	var hauts := PackedFloat32Array()
	types.resize((b - a) * R)
	hauts.resize((b - a) * R)
	for rz in range(a, b):
		for rx in R:
			var t: Array = _terrain_at(rx - MARGIN_CELLS, rz - MARGIN_CELLS, na, nb)
			types[(rz - a) * R + rx] = t[0]
			hauts[(rz - a) * R + rx] = t[1]
	return [types, hauts]


## Distance (en cases) de chaque case de ce type à la plus proche d'un autre type ; 0 ailleurs.
static func _distances(rtype: PackedByteArray, R: int, type: int) -> PackedInt32Array:
	var dist := PackedInt32Array()
	dist.resize(R * R)
	dist.fill(99)
	var q := PackedInt32Array()
	for i in R * R:
		if rtype[i] != type:
			dist[i] = 0
			q.append(i)
	var head := 0
	while head < q.size():
		var i := q[head]
		head += 1
		var x := i % R
		@warning_ignore("integer_division")
		var z := i / R
		for nbi in [i + 1 if x + 1 < R else -1, i - 1 if x > 0 else -1, i + R if z + 1 < R else -1, i - R if z > 0 else -1]:
			if nbi >= 0 and dist[nbi] > dist[i] + 1:
				dist[nbi] = dist[i] + 1
				q.append(nbi)
	return dist


## Adoucit les collines : hauteur pleine à 3 cases du terrain plat.
func _calcul_pentes(rtype: PackedByteArray, rh: PackedFloat32Array, R: int) -> PackedFloat32Array:
	var dist := _distances(rtype, R, T_HILL)
	for i in R * R:
		if rtype[i] == T_HILL:
			rh[i] *= clampf(dist[i] / 3.0, 0.34, 1.0)
	return rh


## Eau : profondeur par case (distance à la rive).
func _calcul_profondeur(rtype: PackedByteArray, R: int) -> Image:
	var depth_img := Image.create(R, R, false, Image.FORMAT_L8)
	var wdist := _distances(rtype, R, T_WATER)
	for i in R * R:
		var dv := 0.0 if rtype[i] != T_WATER else clampf(wdist[i] / 8.0, 0.12, 1.0)
		@warning_ignore("integer_division")
		depth_img.set_pixel(i % R, i / R, Color(dv, dv, dv))
	return depth_img


## Sommets du maillage, rangées a à b : hauteurs, et couleurs si ce maillage est affiché.
func _calcul_sommets(a: int, b: int, R: int, nc: FastNoiseLite, couleurs: bool) -> Array:
	var half_cells := (N - 1) * 0.5
	var map_half := N * CELL * 0.5
	var hauts := PackedFloat32Array()
	var teintes := PackedColorArray()
	for vz in range(a, b):
		for vx in _hv_n:
			var wx := _hv_origin + vx * TERRAIN_STEP
			var wz := _hv_origin + vz * TERRAIN_STEP
			var u := wx / CELL + half_cells + MARGIN_CELLS
			var v := wz / CELL + half_cells + MARGIN_CELLS
			var xs := [roundi(u)] if absf(u - roundf(u)) < 0.01 else [floori(u), ceili(u)]
			var zs := [roundi(v)] if absf(v - roundf(v)) < 0.01 else [floori(v), ceili(v)]
			var any_land := false
			var any_water := false
			var hsum := 0.0
			var hn := 0
			for cz in zs:
				for cx in xs:
					var ccx := clampi(cx, 0, R - 1)
					var ccz := clampi(cz, 0, R - 1)
					var t := _rtype[ccz * R + ccx]
					if t == T_LAND:
						any_land = true
					elif t == T_WATER:
						any_water = true
					else:
						hsum += _rh[ccz * R + ccx]
						hn += 1
			var out_d := maxf(absf(wx), absf(wz)) - map_half
			var h := 0.0
			var col := Color(0.27, 0.35, 0.2)
			if any_land:
				if out_d > 0.0:  # douces ondulations hors de la carte
					h = maxf(0.0, nc.get_noise_2d(wx, wz)) * 10.0 * smoothstep(0.0, 90.0, out_d)
				if any_water:
					col = Color(0.55, 0.5, 0.36)  # rive sableuse
			elif any_water:
				h = -3.0
				col = Color(0.32, 0.3, 0.22)
			else:
				h = hsum / hn
				col = Color(0.27, 0.35, 0.2).lerp(Color(0.42, 0.4, 0.36), smoothstep(10.0, 26.0, h))
			hauts.append(h)
			if not couleurs:
				continue
			if _sol_nu:
				col = _sol_couleur.srgb_to_linear() if h > -2.0 else col
			var g := 0.92 + nc.get_noise_2d(wx * 9.0, wz * 9.0) * 0.12
			teintes.append(Color(col.r * g, col.g * g, col.b * g))
	return [hauts, teintes]


## Maillage affiché sans le module Terrain3D.
func _maillage_secours(cols: PackedColorArray) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for vz in _hv_n:
		for vx in _hv_n:
			var wx := _hv_origin + vx * TERRAIN_STEP
			var wz := _hv_origin + vz * TERRAIN_STEP
			st.set_color(cols[vz * _hv_n + vx])
			st.set_uv(Vector2(wx, wz))
			st.add_vertex(Vector3(wx, _heights[vz * _hv_n + vx], wz))
	for vz in _hv_n - 1:
		for vx in _hv_n - 1:
			var i0 := vz * _hv_n + vx
			# Sens horaire vu du dessus = face avant (Godot).
			for k in [0, 1, _hv_n, 1, _hv_n + 1, _hv_n]:
				st.add_index(i0 + k)
	st.generate_normals()
	return st.commit()


## Forêts, rochers, haies et lisières : {"arbres": {carré de 96 m: [places, couleurs]}, "rochers":
## {carré: places}, "buissons": comme les arbres}.
func _calcul_vegetation(forest: FastNoiseLite) -> Dictionary:
	var M := MARGIN_CELLS
	var R := _rsize
	var rtype := _rtype
	var rh := _rh
	var half_cells := (N - 1) * 0.5
	var map_half := N * CELL * 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = _map_seed + 9
	var bins := {}
	var rock_bins := {}
	for rz in R:
		for rx in R:
			var t := rtype[rz * R + rx]
			if t == T_WATER:
				continue
			# Rochers : éboulis en montagne, quelques blocs dans les prés hors de la ville.
			var rock_n := 0
			var rhh := rh[rz * R + rx]
			var inside_map := rx >= M and rz >= M and rx < M + N and rz < M + N
			if t == T_HILL and rhh > 15.0:
				rock_n = int(rng.randf() * (2.5 if rhh > 50.0 else 1.4))
			elif t == T_LAND and not inside_map and rng.randf() < 0.05:
				rock_n = 1
			for _r in rock_n:
				var wx := (rx - M - half_cells) * CELL + rng.randf_range(-5.5, 5.5)
				var wz := (rz - M - half_cells) * CELL + rng.randf_range(-5.5, 5.5)
				var sc := rng.randf_range(0.6, 3.2) if t == T_HILL else rng.randf_range(0.4, 1.2)
				var key := Vector2i(floori(wx / 96.0), floori(wz / 96.0))
				if not rock_bins.has(key):
					var xa: Array[Transform3D] = []
					rock_bins[key] = xa
				var rb := Basis.from_scale(Vector3(sc * rng.randf_range(0.8, 1.4), sc * rng.randf_range(0.5, 0.9), sc))
				rock_bins[key].append(Transform3D(rb.rotated(Vector3.UP, rng.randf() * TAU), Vector3(wx, _sol_naturel(wx, wz) - 0.15 * sc, wz)))
			var inside := rx >= M and rz >= M and rx < M + N and rz < M + N
			var n := 0
			# Forêts en massifs (bruit), pas d'arbres au-dessus de 60 m (rochers, neige).
			var dens := smoothstep(-0.25, 0.35, forest.get_noise_2d(rx * 1.0, rz * 1.0))
			if t == T_HILL:
				if rh[rz * R + rx] < 60.0:
					n = int(dens * 4.0 + rng.randf())
			elif not inside and rng.randf() < 0.08 + 0.55 * dens:
				n = 1 + int(dens * 2.0 + rng.randf())
			if (inside and t == T_LAND) or _sol_nu:
				continue
			for _k in n:
				var wx := (rx - M - half_cells) * CELL + rng.randf_range(-5.0, 5.0)
				var wz := (rz - M - half_cells) * CELL + rng.randf_range(-5.0, 5.0)
				# Pas d'arbre sur la carte constructible ni juste au bord.
				if absf(wx) < map_half + 4.0 and absf(wz) < map_half + 4.0 and t != T_HILL:
					continue
				var key := Vector2i(floori(wx / 96.0), floori(wz / 96.0))
				if not bins.has(key):
					var xa: Array[Transform3D] = []
					var ca: Array[Color] = []
					bins[key] = [xa, ca]
				var sc := rng.randf_range(0.8, 1.5)
				bins[key][0].append(Transform3D(Basis.from_scale(Vector3(sc, sc, sc)).rotated(Vector3.UP, rng.randf() * TAU),
					Vector3(wx, _sol_naturel(wx, wz) - 0.1, wz)))
				var g := rng.randf_range(0.75, 1.1)
				bins[key][1].append(Color(0.18 * g, 0.33 * g, 0.14 * g))
	# Haies : le long des bords des parcelles de la campagne (mêmes parcelles que la teinte du sol).
	var bush_bins := {}
	var add_bush := func(wx: float, wz: float, col: Color, sc: float) -> void:
		var key := Vector2i(floori(wx / 96.0), floori(wz / 96.0))
		if not bush_bins.has(key):
			var xa: Array[Transform3D] = []
			var ca: Array[Color] = []
			bush_bins[key] = [xa, ca]
		var bb := Basis.from_scale(Vector3(sc * rng.randf_range(0.9, 1.4), sc * rng.randf_range(0.7, 1.1), sc)).rotated(Vector3.UP, rng.randf() * TAU)
		bush_bins[key][0].append(Transform3D(bb, Vector3(wx, _sol_naturel(wx, wz) - 0.1, wz)))
		bush_bins[key][1].append(col)
	var ext := (N * 0.5 + M) * CELL
	var fa := 0.35
	var ca2 := cos(fa)
	var sa2 := sin(fa)
	for pu in range(floori(-ext * 1.5 / 45.0), ceili(ext * 1.5 / 45.0)):
		for pv in range(floori(-ext * 1.5 / 30.0), ceili(ext * 1.5 / 30.0)):
			if _sol_nu or _rng_hash(pu, pv, 77) >= 0.75:
				continue   # pas un champ : pas de haie
			for side in 2:
				var length := 45.0 if side == 0 else 30.0
				var steps := int(length / 2.6)
				for s in steps:
					if rng.randf() > HEDGE_FILL:
						continue
					var u := pu * 45.0 + (s * 2.6 if side == 0 else 0.0)
					var v := pv * 30.0 + (0.0 if side == 0 else s * 2.6)
					var wx := u * ca2 + v * sa2
					var wz := -u * sa2 + v * ca2
					if absf(wx) > ext - 4.0 or absf(wz) > ext - 4.0:
						continue
					if absf(wx) < map_half + 14.0 and absf(wz) < map_half + 14.0:
						continue
					var cu := roundi(wx / CELL + half_cells + M)
					var cv := roundi(wz / CELL + half_cells + M)
					if _ht_type(cu, cv) != T_LAND or _sol_naturel(wx, wz) > 9.0:
						continue
					var g := rng.randf_range(0.7, 1.0)
					add_bush.call(wx, wz, Color(0.16 * g, 0.29 * g, 0.12 * g), rng.randf_range(0.8, 1.2))
	# Lisières : buissons là où la forêt s'éclaircit.
	for rz in R:
		for rx in R:
			if _sol_nu or rtype[rz * R + rx] != T_LAND:
				continue
			if rx >= M - 1 and rz >= M - 1 and rx <= M + N and rz <= M + N:
				continue
			var dens2 := smoothstep(-0.25, 0.35, forest.get_noise_2d(rx * 1.0, rz * 1.0))
			if dens2 < 0.15 or dens2 > 0.55:
				continue
			for _b in int(rng.randf() * 3.0):
				var wx := (rx - M - half_cells) * CELL + rng.randf_range(-5.5, 5.5)
				var wz := (rz - M - half_cells) * CELL + rng.randf_range(-5.5, 5.5)
				var g2 := rng.randf_range(0.75, 1.15)
				add_bush.call(wx, wz, Color(0.2 * g2, 0.33 * g2, 0.13 * g2), rng.randf_range(0.6, 1.3))
	return {"arbres": bins, "rochers": rock_bins, "buissons": bush_bins}


## Berges : cases à une case au plus de l'eau.
func _calcul_berges() -> PackedByteArray:
	var near_w := PackedByteArray()
	near_w.resize(_rsize * _rsize)
	for cz in _rsize:
		for cx in _rsize:
			var nw := 0
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					if _ht_type(cx + dx, cz + dz) == T_WATER:
						nw = 1
			near_w[cz * _rsize + cx] = nw
	return near_w


## Sol de Terrain3D, rangées a à b : hauteurs, eau, et points où l'herbe peut pousser, quatre
## nombres chacun (x, z, chance d'une touffe, chance d'une fleur ou −1).
func _calcul_sol(a: int, b: int, bruits: Dictionary) -> Array:
	var patches: FastNoiseLite = bruits.zones
	var path_n: FastNoiseLite = bruits.chemins
	var extent := float(_rsize * CELL)
	var px_m := extent / T3D_RES
	var half := extent * 0.5
	var map_half := N * CELL * 0.5
	var half_cells := (N - 1) * 0.5
	var h := PackedFloat32Array()
	h.resize((b - a) * T3D_RES)
	var water := PackedByteArray()
	water.resize((b - a) * T3D_RES)
	var pousses := PackedFloat64Array()
	for pz in range(a, b):
		for px in T3D_RES:
			var wx := px * px_m - half
			var wz := pz * px_m - half
			var i := (pz - a) * T3D_RES + px
			h[i] = _sol_naturel(wx, wz)
			var own := _ht_type(roundi(wx / CELL + half_cells + MARGIN_CELLS), roundi(wz / CELL + half_cells + MARGIN_CELLS))
			water[i] = int(own == T_WATER)
			var outside := absf(wx) > map_half + 6.0 or absf(wz) > map_half + 6.0
			if terrain_grass and not _sol_nu and own != T_WATER and (own == T_HILL or outside) and absf(path_n.get_noise_2d(wx, wz)) > 0.03:
				var pn := patches.get_noise_2d(wx, wz)
				var dens := clampf(0.6 + pn, 0.0, 1.0)
				pousses.append(wx)
				pousses.append(wz)
				pousses.append(dens * GRASS_PER_PX)
				pousses.append(FLOWERS_PER_PX * pn if own == T_LAND and pn > 0.0 else -1.0)
	return [h, water, pousses]


## Touffes d'herbe et fleurs, tirées dans l'ordre des points.
func _calcul_herbe(pousses: PackedFloat64Array) -> Dictionary:
	var px_m := float(_rsize * CELL) / T3D_RES
	var map_half := N * CELL * 0.5
	var grng := RandomNumberGenerator.new()
	grng.seed = _map_seed + 404
	var grass_pts := []
	var flower_pts := []
	for k in range(0, pousses.size(), 4):
		var wx := pousses[k]
		var wz := pousses[k + 1]
		if grng.randf() < pousses[k + 2]:
			grass_pts.append(Vector2(wx + grng.randf() * px_m, wz + grng.randf() * px_m))
		if pousses[k + 3] >= 0.0 and grng.randf() < pousses[k + 3]:
			flower_pts.append(Vector2(wx + grng.randf() * px_m, wz + grng.randf() * px_m))
	var xf: Array[Transform3D] = []
	var fx: Array[Transform3D] = []
	var pentes := {}   # herbe des pentes de la carte : à part, retirée case par case (relief.gd)
	if grass_pts.is_empty():
		return {"herbe": xf, "pentes": pentes, "fleurs": fx, "a_fleurs": not flower_pts.is_empty()}
	for gp: Vector2 in grass_pts:
		var y := _sol_naturel(gp.x, gp.y)
		var b := Basis(Vector3.UP, grng.randf() * TAU).scaled(Vector3.ONE * grng.randf_range(0.7, 1.3))
		if absf(gp.x) < map_half and absf(gp.y) < map_half:
			var cle := Vector2i(floori(gp.x / 48.0), floori(gp.y / 48.0))
			if not pentes.has(cle):
				var xa: Array[Transform3D] = []
				pentes[cle] = xa
			pentes[cle].append(Transform3D(b, Vector3(gp.x, y + 0.4, gp.y)))
			continue
		xf.append(Transform3D(b, Vector3(gp.x, y, gp.y)))
	for fp: Vector2 in flower_pts:
		var b2 := Basis(Vector3.UP, grng.randf() * TAU).scaled(Vector3.ONE * grng.randf_range(0.7, 1.2))
		fx.append(Transform3D(b2, Vector3(fp.x, _sol_naturel(fp.x, fp.y), fp.y)))
	return {"herbe": xf, "pentes": pentes, "fleurs": fx, "a_fleurs": not flower_pts.is_empty()}


## Textures et teintes du sol de Terrain3D, rangées a à b : [teintes, choix des textures].
func _calcul_teintes(a: int, b: int, h: PackedFloat32Array, water: PackedByteArray, near_w: PackedByteArray, bruits: Dictionary) -> Array:
	var patches: FastNoiseLite = bruits.zones
	var path_n: FastNoiseLite = bruits.chemins    # chemins de terre dans la campagne
	var forest_n: FastNoiseLite = bruits.bois     # même bruit que les forêts : sous-bois
	var extent := float(_rsize * CELL)
	var px_m := extent / T3D_RES
	var half := extent * 0.5
	var map_half := N * CELL * 0.5
	var half_cells := (N - 1) * 0.5
	var cols := PackedByteArray()
	cols.resize((b - a) * T3D_RES * 4)
	var ctrl := PackedInt32Array()
	ctrl.resize((b - a) * T3D_RES)
	for pz in range(a, b):
		for px in T3D_RES:
			var i := pz * T3D_RES + px
			var o := i - a * T3D_RES
			var hl := h[pz * T3D_RES + maxi(px - 1, 0)]
			var hr := h[pz * T3D_RES + mini(px + 1, T3D_RES - 1)]
			var hd := h[maxi(pz - 1, 0) * T3D_RES + px]
			var hu := h[mini(pz + 1, T3D_RES - 1) * T3D_RES + px]
			var n := Vector3(hl - hr, 2.0 * px_m, hd - hu).normalized()
			var slope := 1.0 - n.y
			var wx := px * px_m - half
			var wz := pz * px_m - half
			# Textures : herbe (0), roche (1) sur les pentes et en altitude, sable (2) sous
			# l'eau et sur les berges, neige (3) au sommet des montagnes.
			var rock := clampf(smoothstep(0.12, 0.3, slope) + smoothstep(30.0, 55.0, h[i]) * 0.7, 0.0, 1.0)
			var snow := clampf(smoothstep(70.0, 92.0, h[i] + patches.get_noise_2d(wx, wz) * 12.0) * (1.0 - smoothstep(0.35, 0.6, slope)), 0.0, 1.0)
			var cu := roundi(wx / CELL + half_cells + MARGIN_CELLS)
			var cv := roundi(wz / CELL + half_cells + MARGIN_CELLS)
			var bank := near_w[clampi(cv, 0, _rsize - 1) * _rsize + clampi(cu, 0, _rsize - 1)] == 1
			var in_map := absf(wx) < map_half and absf(wz) < map_half
			var fdens := 0.0 if in_map else smoothstep(-0.25, 0.35, forest_n.get_noise_2d(wx / CELL + half_cells + MARGIN_CELLS, wz / CELL + half_cells + MARGIN_CELLS))
			var path := not in_map and slope < 0.08 and absf(path_n.get_noise_2d(wx, wz)) < 0.03 and water[i] == 0
			var base := 0
			var over := 3 if snow > rock else 1
			var blend := maxf(rock, snow)
			if water[i] == 1 or h[i] < -0.2:
				base = 2                       # fond sableux sous l'eau
				over = 4
				blend = 0.35 * patches.get_noise_2d(wx * 2.0, wz * 2.0) + 0.3   # vase par endroits
			elif bank:
				base = 4 if _map_type != 2 else 2   # berges de terre (sable sur le littoral)
				over = 0
				blend = clampf(0.45 + patches.get_noise_2d(wx * 3.0, wz * 3.0), 0.0, 1.0)
			elif path:
				base = 4
				over = 0
				blend = 0.15
			elif fdens > 0.35 and rock < 0.5 and snow < 0.3:
				over = 4                       # sous-bois : terre et feuilles mortes
				blend = maxf(blend, (fdens - 0.35) * 0.9)
			if _sol_nu:                        # sol nu : poussière ou glace (5), roche sur les pentes
				base = 5
				over = 1
				blend = rock * 0.6 if water[i] == 0 else 0.0
			ctrl[o] = (base << 27) | (over << 22) | (int(round(clampf(blend, 0.0, 1.0) * 255.0)) << 14)
			var tint := _ht_tint(wx, wz, h[i], slope, patches)
			if fdens > 0.2:
				tint = tint.lerp(Color(0.62, 0.6, 0.5), (fdens - 0.2) * 0.5)   # sol plus sombre sous les arbres
			if _sol_nu:
				tint = _sol_couleur * (1.0 + patches.get_noise_2d(wx * 1.3, wz * 1.3) * 0.14)
				if water[i] == 1:
					tint = tint.darkened(0.35)
			if bank and water[i] == 0:
				tint = tint.darkened(0.12)           # terre humide
			cols[o * 4] = tint.r8
			cols[o * 4 + 1] = tint.g8
			cols[o * 4 + 2] = tint.b8
			cols[o * 4 + 3] = 90 if bank else 128   # berges humides plus brillantes
	return [cols, ctrl]


## Hauteur du sol affiché (Terrain3D ou maillage de secours) en un point.
func _ground_h(wx: float, wz: float) -> float:
	if _relief.actif:
		var a: float = _relief.sol(wx, wz)
		if not is_nan(a):
			return a
		var n := _sol_naturel(wx, wz)
		return minf(n, _relief.talus(wx, wz)) if n > 0.0 else n
	return _sol_naturel(wx, wz)


## Même hauteur, sans les terrasses ni les routes construites.
func _sol_naturel(wx: float, wz: float) -> float:
	if not _ht_on:
		return _terrain_h(wx, wz)
	var half_cells := (N - 1) * 0.5
	var u := wx / CELL + half_cells + MARGIN_CELLS
	var v := wz / CELL + half_cells + MARGIN_CELLS
	if _ht_type(roundi(u), roundi(v)) == T_LAND:
		var out_d := maxf(absf(wx), absf(wz)) - N * CELL * 0.5
		if out_d > 0.0:
			return maxf(0.0, _ht_noise.get_noise_2d(wx, wz)) * 10.0 * smoothstep(0.0, 90.0, out_d)
		return 0.0
	var x0 := floori(u)
	var z0 := floori(v)
	var tx := u - x0
	var tz := v - z0
	return lerpf(lerpf(_ht_cell_h(x0, z0), _ht_cell_h(x0 + 1, z0), tx),
		lerpf(_ht_cell_h(x0, z0 + 1), _ht_cell_h(x0 + 1, z0 + 1), tx), tz)


func _ht_type(cx: int, cz: int) -> int:
	return _rtype[clampi(cz, 0, _rsize - 1) * _rsize + clampi(cx, 0, _rsize - 1)]


func _ht_cell_h(cx: int, cz: int) -> float:
	var i := clampi(cz, 0, _rsize - 1) * _rsize + clampi(cx, 0, _rsize - 1)
	match int(_rtype[i]):
		T_WATER:
			return -3.0
		T_HILL:
			return _rh[i]
	return 0.0


## Sol Terrain3D : hauteurs, mélange herbe / roche / sable / neige, teintes, herbe en 3D.
## Les cases constructibles restent exactement à 0 m. Créé par ClassDB : le jeu se lance
## aussi sans le module (maillage de secours).
func _t3d_build(h: PackedFloat32Array, teintes: Array, plantes: Dictionary) -> void:
	var extent := float(_rsize * CELL)
	var px_m := extent / T3D_RES
	var half := extent * 0.5
	var cols := PackedByteArray()
	var ctrl := PackedInt32Array()
	for b in teintes:
		cols.append_array(b[0])
		ctrl.append_array(b[1])
	if _pgen:   # lus par planete/raccord.gd
		_ht_cols = cols
		_ht_ctrl = ctrl
	var heightmap := Image.create_from_data(T3D_RES, T3D_RES, false, Image.FORMAT_RF, h.to_byte_array())
	var colormap := Image.create_from_data(T3D_RES, T3D_RES, false, Image.FORMAT_RGBA8, cols)
	var ctrlmap := Image.create_from_data(T3D_RES, T3D_RES, false, Image.FORMAT_RF, ctrl.to_byte_array())

	var t3d: Node3D = ClassDB.instantiate("Terrain3D")
	t3d.name = "Terrain3D"
	t3d.set("debug_level", 0)
	t3d.set("free_editor_textures", false)
	t3d.set("collision_mode", 0)        # pas de collision : le jeu lit les hauteurs lui-même
	t3d.set("region_size", 256)
	t3d.set("vertex_spacing", px_m)
	t3d.set("mesh_lods", 6)
	t3d.set("mesh_size", 32)
	var mat: Resource = ClassDB.instantiate("Terrain3DMaterial")
	mat.set("world_background", 0)       # rien au-delà : l'anneau lointain prend le relais
	mat.set("auto_shader_enabled", false)
	t3d.set("material", mat)
	var assets: Resource = ClassDB.instantiate("Terrain3DAssets")
	var flat_n := Image.create(T3D_TEX, T3D_TEX, false, Image.FORMAT_RGBA8)
	flat_n.fill(Color(0.5, 0.5, 1.0, 0.85))   # normale à plat, rugosité 0,85 dans l'alpha
	flat_n.generate_mipmaps()
	var normal_tex := ImageTexture.create_from_image(flat_n)
	var specs := _textures_sol()
	for k in specs.size():
		await _souffler()
		var ta: Resource = ClassDB.instantiate("Terrain3DTextureAsset")
		ta.set("name", specs[k][0])
		ta.set("albedo_texture", _t3d_cache["a_" + specs[k][0]])
		ta.set("normal_texture", _t3d_cache.get("n_" + specs[k][0], normal_tex))
		ta.set("detiling_rotation", 0.25)
		ta.set("detiling_shift", 0.15)
		ta.set("uv_scale", 0.25)            # une répétition tous les ~4 m
		assets.call("set_texture_asset", k, ta)
	var grass_asset: Resource = null
	if terrain_grass:
		grass_asset = ClassDB.instantiate("Terrain3DMeshAsset")
		grass_asset.set("name", "herbe")
		grass_asset.set("generated_type", 1)   # carte texturée générée par le module
		grass_asset.set("generated_faces", 2)
		grass_asset.set("generated_size", Vector2(1.1, 0.9))
		grass_asset.set("height_offset", 0.4)
		grass_asset.set("cast_shadows", 0)
		grass_asset.set("lod0_range", 90.0)
		var gm := StandardMaterial3D.new()
		gm.albedo_texture = _ht_grass_texture()
		gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		gm.alpha_scissor_threshold = 0.5
		gm.cull_mode = BaseMaterial3D.CULL_DISABLED
		gm.roughness = 1.0
		grass_asset.set("material_override", gm)
		assets.call("set_mesh_asset", 0, grass_asset)
	if terrain_grass and bool(plantes.a_fleurs):
		var fl: Resource = ClassDB.instantiate("Terrain3DMeshAsset")
		fl.set("name", "fleurs")
		fl.set("generated_type", 1)
		fl.set("generated_faces", 2)
		fl.set("generated_size", Vector2(0.7, 0.5))
		fl.set("height_offset", 0.22)
		fl.set("cast_shadows", 0)
		fl.set("lod0_range", 70.0)
		var fm := StandardMaterial3D.new()
		fm.albedo_texture = _flower_texture()
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		fm.alpha_scissor_threshold = 0.5
		fm.cull_mode = BaseMaterial3D.CULL_DISABLED
		fm.roughness = 0.9
		fl.set("material_override", fm)
		assets.call("set_mesh_asset", 1, fl)
		_flower_asset = fl
	await _souffler()
	t3d.set("assets", assets)
	_terrain_root.add_child(t3d)
	var data: Object = t3d.get("data")
	data.call("import_images", [heightmap, ctrlmap, colormap], Vector3(-half, 0.0, -half), 0.0, 1.0)
	var xf: Array[Transform3D] = plantes.herbe
	var fx: Array[Transform3D] = plantes.fleurs
	var pentes: Dictionary = plantes.pentes
	if grass_asset and not (xf.is_empty() and pentes.is_empty()):
		var sans: Array[Color] = []
		var touffe: Mesh = grass_asset.call("get_mesh", 0)
		var matiere: Material = grass_asset.get("material_override")
		for cle in pentes:
			await _souffler()
			var mi := _make_mmi(touffe, matiere, pentes[cle], sans, 0.0, 90.0, false, "HerbePente")
			mi.add_to_group("herbe_pente")
			_terrain_root.add_child(mi)
			_relief.ajouter_decor([mi.multimesh], pentes[cle], true)
		await _planter(t3d, 0, xf)
		_grass_asset = grass_asset
		print("Terrain3D : %d touffes d'herbe, %d fleurs" % [xf.size(), fx.size()])
		if _flower_asset:
			await _planter(t3d, 1, fx)
		_set_grass_visible(terrain_grass and (_diag == null or _diag.quality < 2))
	_t3d_node = t3d


## Confie les touffes au module : d'un coup, ou par paquets pendant une préparation en fond.
func _planter(t3d: Node3D, genre: int, xf: Array[Transform3D]) -> void:
	var pas := 1500 if _fond else maxi(xf.size(), 1)
	for k in range(0, xf.size(), pas):
		await _souffler()
		t3d.get("instancer").call("add_transforms", genre, xf.slice(k, k + pas))


## Herbe en 3D affichée ou non (réglage « Herbe » et qualité graphique).
func _set_grass_visible(v: bool) -> void:
	if _grass_asset:
		_grass_asset.set("enabled", v)
	if _flower_asset:
		_flower_asset.set("enabled", v)
	for mi in get_tree().get_nodes_in_group("herbe_pente"):
		mi.visible = v


## Textures du sol, dans l'ordre de leurs numéros : nom, teintes de secours sombre et claire.
func _textures_sol() -> Array:
	var specs := [
		["grass", Color(0.25, 0.36, 0.17), Color(0.36, 0.45, 0.22)],
		["rock", Color(0.36, 0.34, 0.31), Color(0.55, 0.53, 0.49)],
		["sand", Color(0.55, 0.5, 0.37), Color(0.7, 0.65, 0.5)],
		["snow", Color(0.82, 0.86, 0.92), Color(0.97, 0.98, 1.0)],
		["dirt", Color(0.27, 0.21, 0.14), Color(0.42, 0.34, 0.24)],
	]
	if _sol_nu:
		specs.append(["sol_nu", Color(0.72, 0.72, 0.72), Color(1.0, 1.0, 1.0)])   # gris clair, teinté par la carte
	return specs


## Calculs des textures de sol qui manquent (Fils.tous) : [clé, image, teinte moyenne ou null].
func _textures_a_faire() -> Array:
	var out: Array = []
	var specs := _textures_sol()
	for k in specs.size():
		var nom: String = specs[k][0]
		if not _t3d_cache.has("a_" + nom):
			var a := _tex("terrain/" + nom, "albedo")
			out.append(_calcul_albedo.bind(nom, a.get_image() if a else null, specs[k][1], specs[k][2], k))
		if not _t3d_cache.has("n_" + nom):
			var n := _tex("terrain/" + nom, "normal")
			var r := _tex("terrain/" + nom, "rough")
			if n:
				out.append(_calcul_normale.bind(nom, n.get_image(), r.get_image() if r else null))
	return out


func _garder_textures(faites: Array) -> void:
	for f: Array in faites:
		_t3d_cache[f[0]] = ImageTexture.create_from_image(f[1])
		if f[2] != null:
			_t3d_cache["m_" + str(f[0]).substr(2)] = f[2]


## Normale d'une texture de sol (textures/terrain/<nom>/normal), à la taille commune.
static func _calcul_normale(nom: String, img: Image, rimg: Image) -> Array:
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	if img.get_width() != T3D_TEX:
		img.resize(T3D_TEX, T3D_TEX)
	if rimg:
		if rimg.is_compressed():
			rimg.decompress()
		rimg.convert(Image.FORMAT_L8)
		rimg.resize(img.get_width(), img.get_height())
	# Terrain3D lit la rugosité dans l'alpha de la normale.
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			c.a = rimg.get_pixel(x, y).r if rimg else 0.85
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ["n_" + nom, img, null]


## Texture de sol : photo si res://textures/terrain/<nom>/albedo.jpg existe, sinon bruit coloré.
static func _calcul_albedo(nom: String, img: Image, dark: Color, light: Color, salt: int) -> Array:
	if img:
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
	else:
		var n := FastNoiseLite.new()
		n.seed = 1000 + salt
		n.frequency = 0.03
		n.fractal_octaves = 4
		var src := n.get_seamless_image(256, 256)
		img = Image.create(256, 256, false, Image.FORMAT_RGBA8)
		for y in 256:
			for x in 256:
				var c := dark.lerp(light, src.get_pixel(x, y).r)
				img.set_pixel(x, y, Color(c.r, c.g, c.b, 0.5))
	if img.get_width() != T3D_TEX or img.get_height() != T3D_TEX:
		img.resize(T3D_TEX, T3D_TEX)   # Terrain3D exige la même taille pour toutes
	img.generate_mipmaps()
	var pts := img.get_data()   # dernier niveau réduit : un seul point, la couleur moyenne
	var np := pts.size()
	return ["a_" + nom, img, Color8(pts[np - 4], pts[np - 3], pts[np - 2])]


## Fleurs des prés (coquelicots, marguerites, boutons d'or) sur tiges, avec transparence.
func _flower_texture() -> Texture2D:
	var w := 64
	var hgt := 64
	var img := Image.create(w, hgt, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var petals := [Color(0.85, 0.12, 0.1), Color(0.97, 0.97, 0.92), Color(0.98, 0.85, 0.15), Color(0.62, 0.45, 0.85)]
	for _f in 9:
		var x0 := rng.randi_range(6, w - 7)
		var top := rng.randi_range(6, 34)
		for y in range(top, hgt):
			img.set_pixel(x0, y, Color(0.2, 0.38, 0.12))
		var pc: Color = petals[rng.randi() % petals.size()]
		var r := rng.randi_range(2, 4)
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if dx * dx + dy * dy <= r * r:
					var cc := Color(0.95, 0.75, 0.1) if dx * dx + dy * dy <= 1 else pc
					img.set_pixel(clampi(x0 + dx, 0, w - 1), clampi(top + dy, 0, hgt - 1), cc)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Teinte du sol (multipliée à la texture) : prairies plus ou moins vertes ou sèches,
## mosaïque de champs dans la campagne plate autour de la carte.
func _ht_tint(wx: float, wz: float, y: float, slope: float, patches: FastNoiseLite) -> Color:
	var lush := patches.get_noise_2d(wx * 0.35, wz * 0.35)
	var c := Color(0.82, 0.82, 0.82).lerp(Color(0.95, 0.9, 0.62), clampf(-lush, 0.0, 1.0) * 0.7)
	c = c.lerp(Color(0.68, 0.8, 0.64), clampf(lush, 0.0, 1.0) * 0.6)
	var out_d := maxf(absf(wx), absf(wz)) - N * CELL * 0.5
	if out_d > 12.0 and y < 10.0 and y > -0.5 and slope < 0.06:
		# Parcelles de ~45 × 30 m, légèrement tournées.
		var a := 0.35
		var u := wx * cos(a) - wz * sin(a)
		var v := wx * sin(a) + wz * cos(a)
		var cell := Vector2i(floori(u / 45.0), floori(v / 30.0))
		var hsh := _rng_hash(cell.x, cell.y, 77)
		if hsh < 0.75:
			var field: Color = [Color(1.0, 0.9, 0.5), Color(0.75, 0.9, 0.6), Color(0.8, 0.66, 0.5), Color(0.92, 0.95, 0.62)][int(hsh * 5.33) % 4]
			var edge := minf(absf(fposmod(u, 45.0) - 22.5) - 21.0, absf(fposmod(v, 30.0) - 15.0) - 13.5)
			c = field if edge < 0.0 else c.darkened(0.25)  # haies sombres entre parcelles
	return c


var _ht_cols := PackedByteArray()   # teinte et textures du sol d'une ville de planète
var _ht_ctrl := PackedInt32Array()

const ANNEAU_SEGS := 160
const SOL_BORD := Color(0.038, 0.058, 0.009)   # sol moyen au bord d'une carte boisée (linéaire, mesuré)
const BORDURE := 90.0               # m : bande qui joint le bord du terrain au décor lointain
var _an_radii: Array[float] = []    # décor lointain : rayons, hauteurs, couleurs (linéaires)
var _an_h := PackedFloat32Array()
var _an_col := PackedColorArray()


## Décor lointain au point (x, z) : [hauteur, couleur sRGB].
func _lointain(x: float, z: float) -> Array:
	var r := sqrt(x * x + z * z)
	var i := clampi(_an_radii.bsearch(r) - 1, 0, _an_radii.size() - 2)
	var fr := clampf((r - _an_radii[i]) / (_an_radii[i + 1] - _an_radii[i]), 0.0, 1.0)
	var a := fposmod(atan2(z, x) / TAU, 1.0) * ANNEAU_SEGS
	var s0 := int(a) % ANNEAU_SEGS
	var s1 := (s0 + 1) % ANNEAU_SEGS
	var fa := a - floorf(a)
	var k := i * ANNEAU_SEGS
	var q := k + ANNEAU_SEGS
	var h := lerpf(lerpf(_an_h[k + s0], _an_h[k + s1], fa), lerpf(_an_h[q + s0], _an_h[q + s1], fa), fr)
	var b := _rsize * CELL * 0.5 - 4.0
	var bx := clampf(x, -b, b)
	var bz := clampf(z, -b, b)
	var hors := Vector2(x - bx, z - bz).length()
	if hors < BORDURE:   # raccordé au bord du terrain (jamais aménagé : il est hors de la carte)
		h = maxf(h, lerpf(_sol_naturel(bx, bz), h, hors / BORDURE))
	return [h,
		_an_col[k + s0].lerp(_an_col[k + s1], fa).lerp(_an_col[q + s0].lerp(_an_col[q + s1], fa), fr).linear_to_srgb()]


## Relief de la planète au loin (m au-dessus de la ville) ; -25 : mer.
func _lointain_planete(x: float, z: float, ref: float) -> float:
	var h: float = _pgen.altitude(_pgen.dir_metres(int(_planete.face), int(_planete.x), int(_planete.y), x, z, bool(_planete.get("endroit", false))))
	return -25.0 if h < 0.0 else maxf(h - ref, 1.0)


# Décor lointain : anneau de relief jusqu'à 7 km (montagnes enneigées, ou mer côté large
# sur le littoral), raccordé au bord du terrain et noyé dans la brume.

func _rayons_horizon() -> Array[float]:
	var radii: Array[float] = []
	var r := _rsize * CELL * 0.5 - 60.0
	while r < 7000.0:
		radii.append(r)
		r += maxf(40.0, r * 0.08)
	return radii


## Altitude de la ville sur sa planète (0 hors planète) : le vrai relief d'alentour s'y mesure.
func _ref_planete() -> float:
	return _pbase + _pgen.regional(_pgen.centre_carre(int(_planete.face), int(_planete.x), int(_planete.y))) if _pgen else 0.0


## Anneau, rayons a à b (fil de calcul) : [hauteurs, couleurs linéaires].
func _calcul_horizon(a: int, b: int, big: FastNoiseLite, ref: float) -> Array:
	var half := _rsize * CELL * 0.5
	var hauts := PackedFloat32Array()
	var teintes := PackedColorArray()
	for ri in range(a, b):
		for si in ANNEAU_SEGS:
			var ang := TAU * si / ANNEAU_SEGS
			var d := Vector2(cos(ang), sin(ang))
			var p := d * _an_radii[ri]
			var inside := absf(p.x) < half - 4.0 and absf(p.y) < half - 4.0
			var h := 0.0
			if inside:
				h = _sol_naturel(p.x, p.y) - 4.0   # caché sous le terrain
			else:
				var q := Vector2(clampf(p.x, -half + 4.0, half - 4.0), clampf(p.y, -half + 4.0, half - 4.0))
				var he := _sol_naturel(q.x, q.y)
				var far := (1.0 - absf(big.get_noise_2d(p.x, p.y))) * 520.0 * smoothstep(300.0, 2500.0, _an_radii[ri]) + 20.0
				if _map_type == 2 and p.x > 0.0:
					far = -25.0  # le large
				if _pgen:
					far = _lointain_planete(p.x, p.y, ref)
				h = lerpf(he, far, smoothstep(0.0, 450.0, p.distance_to(q)))
			var col := Color(0.2, 0.3, 0.17)
			var vraie := _pgen != null and not _sol_nu and (inside or h > -0.5)
			if vraie:   # la couleur de la planète à cet endroit, fondue dans celle du sol au bord de la carte
				var dp: Vector3 = _pgen.dir_metres(int(_planete.face), int(_planete.x), int(_planete.y), p.x, p.y, bool(_planete.get("endroit", false)))
				var hors := Vector2(maxf(absf(p.x) - half, 0.0), maxf(absf(p.y) - half, 0.0)).length()   # 0 sous la carte
				col = SOL_BORD.lerp((_pgen.couleur(dp, maxf(_pgen.altitude(dp), 5.0)) as Color).srgb_to_linear(), smoothstep(0.0, 900.0, hors))
			if h > 120.0 and not vraie:
				col = col.lerp(Color(0.42, 0.41, 0.4), smoothstep(120.0, 260.0, h))
			if h > 300.0 and not vraie:
				col = col.lerp(Color(0.93, 0.95, 0.98), smoothstep(300.0, 380.0, h))
			if h < -0.5 and not vraie:
				col = Color(0.3, 0.28, 0.2)
			if _sol_nu:
				col = _sol_couleur.srgb_to_linear() * lerpf(0.85, 1.05, clampf(h / 400.0, 0.0, 1.0))
			hauts.append(h)
			teintes.append(col)
	return [hauts, teintes]


## Maillage de l'anneau (fil de calcul).
func _calcul_anneau() -> Array:
	var segs := ANNEAU_SEGS
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ri in _an_radii.size():
		for si in segs:
			var a := TAU * si / segs
			var p := Vector2(cos(a), sin(a)) * _an_radii[ri]
			st.set_color(_an_col[ri * segs + si])
			st.add_vertex(Vector3(p.x, _an_h[ri * segs + si], p.y))
	for ri in _an_radii.size() - 1:
		for si in segs:
			var a0 := ri * segs + si
			var a1 := ri * segs + (si + 1) % segs
			var b0 := a0 + segs
			var b1 := a1 + segs
			st.add_index(a0)
			st.add_index(b0)
			st.add_index(a1)
			st.add_index(a1)
			st.add_index(b0)
			st.add_index(b1)
	st.generate_normals()
	return st.commit_to_arrays()


## Bande entre le bord du terrain et le décor lointain, trop grossier pour le suivre (fil de calcul).
func _calcul_bordure() -> Array:
	var b := _rsize * CELL * 0.5 - 4.0
	var n := int(b * 2.0 / CELL)
	# Commence loin sous le terrain : vu de haut, Terrain3D simplifie son bord et le recule.
	var rangs := [b - 60.0, b - 48.0, b - 36.0, b - 24.0, b - 12.0, b, b + BORDURE]
	var m := rangs.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cote in 4:
		for i in n + 1:
			var a := lerpf(-b, b, float(i) / n)
			for loin: float in rangs:
				var p := Vector2(a * loin / b, loin).rotated(cote * PI * 0.5)
				var l := _lointain(p.x, p.y)
				var h := float(l[0]) - 0.15
				if loin < b - 12.0:   # au plus bas des alentours : ne perce jamais le terrain
					h = _sol_naturel(p.x, p.y)
					for v in [Vector2(9, 0), Vector2(-9, 0), Vector2(0, 9), Vector2(0, -9)]:
						h = minf(h, _sol_naturel(p.x + v.x, p.y + v.y))
					h -= 0.3
				st.set_color((l[1] as Color).srgb_to_linear())
				st.add_vertex(Vector3(p.x, h, p.y))
		var o := cote * (n + 1) * m
		for i in n:
			for r in m - 1:
				for q in [0, 1, m, m, 1, m + 1]:
					st.add_index(o + i * m + r + q)
	st.generate_normals()
	return st.commit_to_arrays()


## maillages : celui de l'anneau, puis celui de la bande de raccord (ville de planète).
func _poser_horizon(maillages: Array) -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for k in maillages.size():
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, maillages[k])
		var mi := MeshInstance3D.new()
		mi.name = ["DecorLointain", "Bordure"][k]
		mi.mesh = mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_terrain_root.add_child(mi)
	# Corps sans liquide alentour : pas de nappe d'eau sous le décor.
	if _pgen and not _rtype.has(T_WATER) and Array(_an_h).min() > -20.0:
		(_terrain_root.get_node("Eau") as Node3D).visible = false


# --- Ciel et atmosphère --------------------------------------------------------------

func _build_environment() -> void:
	super._build_environment()
	var sh := Shader.new()
	sh.code = SKY_SHADER
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = sh
	_env.sky.sky_material = _sky_mat
	_env.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL  # nuages animés : reflets mis à jour par étapes
	_env.sky.radiance_size = Sky.RADIANCE_SIZE_64
	_env.tonemap_mode = Environment.TONE_MAPPER_AGX
	_env.fog_density = 0.00045
	_env.fog_sky_affect = 0.25
	_env.fog_aerial_perspective = 0.75
	_env.fog_sun_scatter = 0.25
	_env.fog_height = 15.0
	_env.fog_height_density = 0.002
	# Étalonnage : un peu plus de contraste et de saturation, rendu « photo ».
	_env.adjustment_enabled = true
	_env.adjustment_contrast = 1.07
	_env.adjustment_saturation = 1.08
	_env.adjustment_brightness = 1.0
	# Réalisme (choix du propriétaire : réalisme maximal). Coupés par la qualité automatique.
	_env.ssao_enabled = true             # ombre de contact dans les angles, sous les toits
	_env.ssao_radius = 1.6
	_env.ssao_intensity = 2.2
	_env.ssao_power = 1.6
	_env.ssao_detail = 0.6
	_env.ssao_light_affect = 0.15
	_env.ssil_enabled = true             # lumière renvoyée par les murs et le sol voisins
	_env.ssil_radius = 6.0
	_env.ssil_intensity = 0.8
	_env.ssr_enabled = true              # reflets des vitres, de l'eau et des routes mouillées
	_env.ssr_max_steps = 48
	_env.ssr_fade_in = 0.15
	_env.ssr_fade_out = 2.0
	_env.tonemap_exposure = 1.05
	_env.tonemap_white = 6.0
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	_sun.light_angular_distance = 0.6    # pénombre des ombres (ombres douces)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)


## Brume selon la hauteur de la caméra : seulement dans une ville de planète (raccord.gd).
func brume_k() -> float:
	return Raccord.brume(_dist_cam) * brume_vitrine(_dist_cam) if _pgen else 1.0


## Écran d'accueil : air plus clair en altitude, pour voir la côte et la ville en arrivant [PI].
func brume_vitrine(d: float) -> float:
	return lerpf(1.0, 0.3, smoothstep(300.0, 900.0, d)) if get("_vitrine") else 1.0


func _update_day_night() -> void:
	super._update_day_night()
	if _sky_mat == null:
		return
	_sky_mat.set_shader_parameter("night", _night)
	_env.background_mode = Environment.BG_SKY   # étoiles la nuit au lieu d'un fond uni
	# Halo lumineux aussi de jour (reflets du soleil sur vitres et eau), plus fort la nuit.
	_env.glow_enabled = glow
	_env.glow_intensity = lerpf(0.22, 0.6, _night)
	_env.glow_hdr_threshold = lerpf(1.4, 1.0, _night)
	# Heure dorée : soleil orangé et bas, brume chaude ; ciel du jour plus froid à midi.
	var phase := fmod(start_time_of_day + _time / day_cycle_s, 1.0)
	var elev := sin(phase * TAU)
	if elev > 0.0:
		var gold := 1.0 - smoothstep(0.08, 0.7, elev)
		_sun.light_color = Color(1.0, 0.96, 0.9).lerp(Color(1.0, 0.5, 0.24), gold)
		_sun.light_energy = lerpf(1.45, 1.6, gold) * clampf(elev * 6.0, 0.0, 1.0)
		var fog_day := Color(0.66, 0.74, 0.85).lerp(Color(0.95, 0.72, 0.52), gold * 0.8)
		_env.fog_light_color = fog_day.lerp(Color(0.02, 0.03, 0.05), _night)
		_env.ambient_light_energy = lerpf(1.0, 0.55, gold)
		_env.ambient_light_sky_contribution = lerpf(1.0, 0.6, gold)   # moins de bleu du ciel dans les ombres
		_env.ambient_light_color = Color(0.95, 0.75, 0.6)
	else:
		_env.fog_light_color = Color(0.64, 0.72, 0.82).lerp(Color(0.02, 0.03, 0.05), _night)
	if not _ciel.is_empty():
		_env.fog_light_color = (_ciel.horizon as Color).lerp(Color(0.01, 0.01, 0.015), _night)
	if float(_ciel.get("vide", 0.0)) > 0.0:
		# Sans air : soleil blanc jusqu'à l'horizon, ombres éclaircies par le sol, pas par le ciel.
		_sun.light_color = Color(1.0, 0.98, 0.95)
		_env.ambient_light_sky_contribution = 0.0
		_env.ambient_light_color = Color(0.62, 0.62, 0.66)
		_env.ambient_light_energy = 0.55
	_env.fog_density = 0.00045 * brume_k() if _ciel.get("vide", 0.0) == 0.0 else 0.0   # sans air, pas de brume


## Brins d'herbe (texture avec transparence) pour la couche de détail.
func _ht_grass_texture() -> Texture2D:
	var w := 64
	var hgt := 128
	var img := Image.create(w, hgt, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for _b in 14:
		var x0 := rng.randf_range(4.0, w - 4.0)
		var lean := rng.randf_range(-10.0, 10.0)
		var top := rng.randf_range(0.0, hgt * 0.45)
		var col := Color(0.22, 0.38, 0.12).lerp(Color(0.45, 0.55, 0.2), rng.randf())
		for y in range(int(top), hgt):
			var t := (y - top) / (hgt - top)
			var cx := x0 + lean * (1.0 - t) * (1.0 - t)
			var half_w := 0.5 + 2.2 * t
			for x in range(maxi(0, int(cx - half_w)), mini(w, int(cx + half_w) + 1)):
				img.set_pixel(x, y, Color(col.r * (0.6 + 0.4 * t), col.g * (0.6 + 0.4 * t), col.b, 1.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Hauteur du terrain en un point (interpolation des sommets).
func _terrain_h(wx: float, wz: float) -> float:
	var fx := clampf((wx - _hv_origin) / TERRAIN_STEP, 0.0, _hv_n - 1.001)
	var fz := clampf((wz - _hv_origin) / TERRAIN_STEP, 0.0, _hv_n - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - ix
	var tz := fz - iz
	var i := iz * _hv_n + ix
	var a := lerpf(_heights[i], _heights[i + 1], tx)
	var b := lerpf(_heights[i + _hv_n], _heights[i + _hv_n + 1], tx)
	return lerpf(a, b, tz)


## Virage arrondi : trottoirs extérieur (r ≥ 10 m) et intérieur (r ≤ 2 m) autour du coin
## (0, 0) ; la case occupe [-12, 0] × [-12, 0]. Origine = coin intérieur du virage.
func _build_curve_meshes() -> void:
	var y := 0.15
	var segs := 10
	var outer := SurfaceTool.new()
	outer.begin(Mesh.PRIMITIVE_TRIANGLES)
	var arc_o: Array[Vector3] = []
	var arc_i: Array[Vector3] = []
	for k in segs + 1:
		var a := PI * 0.5 * k / segs   # de -X (k = 0) vers -Z (k = segs)
		var dir := Vector3(-cos(a), 0, -sin(a))
		arc_o.append(dir * 10.0)
		arc_i.append(dir * 2.0)
	var far := Vector3(-12, y, -12)
	var ring: Array[Vector3] = [Vector3(-12, y, 0), Vector3(-10, y, 0)]
	for k in range(1, segs):
		ring.append(arc_o[k] + Vector3(0, y, 0))
	ring.append(Vector3(0, y, -10))
	ring.append(Vector3(0, y, -12))
	for k in ring.size() - 1:
		_tri(outer, far, ring[k], ring[k + 1], Vector3.UP)
	for k in segs:  # bordure côté chaussée (vers le coin)
		var p0 := arc_o[k]
		var p1 := arc_o[k + 1]
		var n := -((p0 + p1) * 0.5).normalized()
		_tri(outer, p0, p1, p1 + Vector3(0, y, 0), n)
		_tri(outer, p0, p1 + Vector3(0, y, 0), p0 + Vector3(0, y, 0), n)
	for e in [[Vector3(-12, 0, 0), Vector3(-12, 0, -12), Vector3.LEFT], [Vector3(0, 0, -12), Vector3(-12, 0, -12), Vector3.FORWARD]]:
		var p0: Vector3 = e[0]
		var p1: Vector3 = e[1]
		_tri(outer, p0, p1, p1 + Vector3(0, y, 0), e[2])
		_tri(outer, p0, p1 + Vector3(0, y, 0), p0 + Vector3(0, y, 0), e[2])
	_curve_outer = outer.commit()
	var inner := SurfaceTool.new()
	inner.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in segs:
		_tri(inner, Vector3(0, y, 0), arc_i[k] + Vector3(0, y, 0), arc_i[k + 1] + Vector3(0, y, 0), Vector3.UP)
		var n := ((arc_i[k] + arc_i[k + 1]) * 0.5).normalized()
		_tri(inner, arc_i[k], arc_i[k + 1], arc_i[k + 1] + Vector3(0, y, 0), n)
		_tri(inner, arc_i[k], arc_i[k + 1] + Vector3(0, y, 0), arc_i[k] + Vector3(0, y, 0), n)
	_curve_inner = inner.commit()


## Triangle orienté selon sa normale (face avant = sens horaire vu de l'extérieur).
func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	var verts := [a, b, c]
	if (b - a).cross(c - a).dot(n) > 0.0:
		verts = [a, c, b]
	for v in verts:
		st.set_normal(n)
		st.add_vertex(v)
