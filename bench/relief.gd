extends Node
## Construire sur les reliefs. La ville reste une grille ; chaque case construite reçoit une
## altitude : terrasse sous un bâtiment, plan incliné sous une route. Le relief naturel (_rh)
## n'est jamais modifié : tout se recalcule depuis « etat » et « niv », seuls sauvegardés.
## Aucune case aménagée : « actif » est faux et tout vaut 0, comme avant.

const NATUREL := 0
const DEFRICHE := 1       # arbres et rochers retirés, pente gardée
const TERRASSE := 2       # sol à l'altitude « niv »
const PENTE := 3.5        # dénivelé maximal d'une route entre deux cases (m pour 12 m) [PI]
const LARGEUR_TALUS := 2  # cases naturelles taillées autour d'une terrasse
const RAIDEUR := 1.1      # talus : mètres de haut par mètre [PI]
const COUT_PENTE := 60    # € par case de pente aménagée, route ou service [PI]

var game
var etat := PackedByteArray()
var niv := PackedFloat32Array()
var actif := false
# Plan de chaque case de route : altitude au centre, pentes en x et z (m par case).
var h0 := PackedFloat32Array()
var gx := PackedFloat32Array()
var gz := PackedFloat32Array()

var _decor := []          # [MultiMesh…, transforms d'origine, herbe ?]
var _index := {}          # case -> [[décor, instance]…]
var _indexe := false
var _sales := {}          # cases dont le sol affiché est à refaire
var _murs_sales := false
var _murs: MultiMeshInstance3D
var _hauteurs0 := PackedFloat32Array()
var _plans := {}          # plans des cases naturelles (aperçu, zones)
var _hmax := -1.0
var _plans_poses := false
var _etait_route := PackedByteArray()


func setup(g) -> void:
	game = g
	vider()


func vider() -> void:
	var nn: int = game.N * game.N
	etat.resize(nn)
	etat.fill(0)
	for a in [niv, h0, gx, gz]:
		a.resize(nn)
		a.fill(0.0)
	actif = false
	_sales.clear()
	_murs_sales = true
	_plans_poses = false
	_etait_route.resize(nn)
	_etait_route.fill(0)


## Nouveau terrain : décor et sol affiché repartent de l'état naturel.
func debut_terrain() -> void:
	vider()
	_decor.clear()
	_index.clear()
	_indexe = false
	_hauteurs0 = PackedFloat32Array()
	_plans.clear()
	_hmax = -1.0


## « herbe » : reste sur une case défrichée, disparaît sous une construction.
func ajouter_decor(mms: Array, xf: Array, herbe := false) -> void:
	_decor.append([mms, xf, herbe])


# --- Altitudes ---------------------------------------------------------------------------

func case_de(wx: float, wz: float) -> int:
	var half: float = (game.N - 1) * 0.5
	var x := roundi(wx / game.CELL + half)
	var z := roundi(wz / game.CELL + half)
	return z * game.N + x if x >= 0 and z >= 0 and x < game.N and z < game.N else -1


## Altitude naturelle d'une case (0 hors colline).
func naturel(i: int) -> float:
	if game._terrain[i] != game.T_HILL:
		return 0.0
	var m: int = game.MARGIN_CELLS
	@warning_ignore("integer_division")
	return snappedf(game._rh[(i / game.N + m) * game._rsize + i % game.N + m], 0.1)


## Altitude d'une case aménagée (0 si rien n'y est construit).
func alt(x: int, z: int) -> float:
	if not actif or x < 0 or z < 0 or x >= game.N or z >= game.N:
		return 0.0
	return niv[z * game.N + x]


func _sur_plan(i: int, wx: float, wz: float) -> float:
	var half: float = (game.N - 1) * 0.5
	@warning_ignore("integer_division")
	return h0[i] + gx[i] * (wx / game.CELL + half - i % game.N) + gz[i] * (wz / game.CELL + half - i / game.N)


## Hauteur de la chaussée en un point (0 hors route ou sur terrain plat).
func voie(wx: float, wz: float) -> float:
	if not actif:
		return 0.0
	var i := case_de(wx, wz)
	return _sur_plan(i, wx, wz) if i >= 0 else 0.0


## Pente de la route dans une direction (m par m).
func pente(wx: float, wz: float, dir: Vector3) -> float:
	if not actif:
		return 0.0
	var i := case_de(wx, wz)
	return (gx[i] * dir.x + gz[i] * dir.z) / game.CELL if i >= 0 else 0.0


## Sol aménagé en un point, ou NAN si le sol y est naturel.
func sol(wx: float, wz: float) -> float:
	if not actif:
		return NAN
	var i := case_de(wx, wz)
	if i < 0:
		return NAN
	if game._road[i] != 0:
		return _sur_plan(i, wx, wz) if etat[i] == TERRASSE or h0[i] != 0.0 or gx[i] != 0.0 or gz[i] != 0.0 else NAN
	return niv[i] if etat[i] == TERRASSE else NAN


## Plafond du sol naturel autour des terrasses : la colline est taillée en talus (INF : aucun).
func talus(wx: float, wz: float) -> float:
	var half: float = (game.N - 1) * 0.5
	var u: float = wx / game.CELL + half
	var v: float = wz / game.CELL + half
	var cx := roundi(u)
	var cz := roundi(v)
	var h := INF
	for z in range(maxi(cz - LARGEUR_TALUS, 0), mini(cz + LARGEUR_TALUS + 1, game.N)):
		for x in range(maxi(cx - LARGEUR_TALUS, 0), mini(cx + LARGEUR_TALUS + 1, game.N)):
			var i: int = z * game.N + x
			if etat[i] == TERRASSE:
				var d := Vector2(maxf(absf(u - x) - 0.5, 0.0), maxf(absf(v - z) - 0.5, 0.0)).length() * float(game.CELL)
				h = minf(h, niv[i] + d * RAIDEUR)
	return h


func hmax() -> float:
	if _hmax < 0.0:
		_hmax = 0.0
		for v in game._rh:
			_hmax = maxf(_hmax, v)
	return _hmax


## Transform d'un carré posé sur la case, incliné comme elle (aperçu, zones, vues).
func carre(x: int, z: int, y: float) -> Transform3D:
	var half: float = (game.N - 1) * 0.5
	var c := Vector3((x - half) * game.CELL, y, (z - half) * game.CELL)
	if x < 0 or z < 0 or x >= game.N or z >= game.N:
		return Transform3D(Basis(), c)
	var i := z * int(game.N) + x
	var p := Vector3.ZERO
	if game._road[i] != 0:
		p = Vector3(h0[i], gx[i], gz[i])
	elif etat[i] == TERRASSE:
		p.x = niv[i]
	elif game._terrain[i] == game.T_HILL:
		p = _plan_naturel(i, c)
	return Transform3D(Basis(Vector3(1, p.y / game.CELL, 0), Vector3.UP, Vector3(0, p.z / game.CELL, 1)), c + Vector3(0, p.x, 0))


func _plan_naturel(i: int, c: Vector3) -> Vector3:
	if not _plans.has(i):
		var r: float = game.CELL * 0.49
		var a: float = game._ground_h(c.x - r, c.z - r)
		var b: float = game._ground_h(c.x + r, c.z - r)
		var d: float = game._ground_h(c.x - r, c.z + r)
		var e: float = game._ground_h(c.x + r, c.z + r)
		var m: float = game._ground_h(c.x, c.z)
		var px := (b + e - a - d) * 0.5
		var pz := (d + e - a - b) * 0.5
		var base := (a + b + d + e) * 0.25
		# Remonté pour que le carré passe au-dessus du sol en tout point.
		var haut := maxf(absf(a - (base - (px + pz) * 0.5)), m - base)
		_plans[i] = Vector3(base + haut + 0.25, px, pz)
	return _plans[i]


# --- Aménagement ---------------------------------------------------------------------------

## Surcoût d'une construction sur ces cases : pentes encore naturelles.
func cout(cells) -> int:
	var n := 0
	for i in cells:
		n += int(game._terrain[i] == game.T_HILL and etat[i] != TERRASSE)
	return n * COUT_PENTE


## Arbres et rochers encore debout sur la case.
func a_decor(i: int) -> bool:
	if etat[i] != NATUREL or game._terrain[i] != game.T_HILL:
		return false
	_indexer()
	for p in _index.get(i, []):
		if not _decor[p[0]][2]:
			return true
	return false


## Copie de l'état des cases, pour « Annuler ».
func memo(cells) -> Array:
	var out := []
	for i in cells:
		out.append([i, etat[i], niv[i]])
	return out


## Annuler : état rendu, sauf là où quelque chose est encore construit.
func rendre(mem: Array) -> void:
	for e in mem:
		var i := int(e[0])
		if game._road[i] == 0 and game._lot[i] < 0:
			_poser(i, int(e[1]), float(e[2]))
	_recompter()


func defricher(cells) -> void:
	for i in cells:
		if a_decor(i):
			_poser(i, DEFRICHE, 0.0)


func _poser(i: int, e: int, h: float) -> void:
	h = snappedf(h, 0.1)
	if etat[i] == e and niv[i] == h:
		return
	_indexer()   # avant tout changement
	etat[i] = e
	niv[i] = h
	actif = actif or e == TERRASSE
	_sales[i] = true
	_plans.clear()   # le talus voisin change
	if _index.has(i):
		for p in _index[i]:
			var d: Array = _decor[p[0]]
			for mm in d[0]:
				if is_instance_valid(mm):
					mm.set_instance_transform(p[1], d[1][p[1]] if e == NATUREL or (e == DEFRICHE and d[2]) else Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), d[1][p[1]].origin - Vector3(0, 50, 0)))


func _recompter() -> void:
	actif = etat.has(TERRASSE)


## Routes neuves (déjà notées dans _road) : elles suivent la pente, sans dépasser PENTE.
func router(cells: Array) -> void:
	var h := {}
	for i in cells:
		if game._terrain[i] == game.T_HILL:
			h[i] = naturel(i)
		elif etat[i] == TERRASSE:
			h[i] = 0.0
	if h.is_empty():
		return
	for sens in 2:   # d'abord creuser sous les voisins bas, puis remonter vers les routes hautes
		var encore := true
		var tours := 0
		while encore and tours < 300:
			encore = false
			tours += 1
			for i in h:
				for v in _voisins(i):
					if game._road[v] == 0:
						continue
					var hv: float = h.get(v, niv[v])
					var but: float = minf(h[i], hv + PENTE) if sens == 0 else maxf(h[i], hv - PENTE)
					if absf(but - h[i]) > 0.001:
						h[i] = but
						encore = true
	for i in h:
		_poser(i, TERRASSE, h[i])


## Terrasse d'un bâtiment, au niveau de la rue qui le dessert. Rien sur un terrain plat.
func lotir(b: Dictionary) -> void:
	var cells := []
	var pente_ici := false
	var somme := 0.0
	for z in range(b.z, b.z + b.d):
		for x in range(b.x, b.x + b.w):
			var i: int = z * game.N + x
			cells.append(i)
			pente_ici = pente_ici or game._terrain[i] == game.T_HILL or etat[i] == TERRASSE
			somme += naturel(i)
	if not pente_ici:
		return
	var h := somme / cells.size()
	if int(b.get("road", -1)) >= 0:
		h = niv[int(b.road)]
	for i in cells:
		_poser(i, TERRASSE, h)


func _voisins(i: int) -> Array:
	var n: int = game.N
	var out := []
	if i % n + 1 < n:
		out.append(i + 1)
	if i % n > 0:
		out.append(i - 1)
	if i + n < n * n:
		out.append(i + n)
	if i >= n:
		out.append(i - n)
	return out


## Plans inclinés des routes, refaits quand le réseau change (avant le dessin).
func tracer_plans() -> void:
	if not actif and not _plans_poses:
		return
	_plans_poses = actif
	var n: int = game.N
	var nn := n * n
	var road: PackedByteArray = game._road
	for i in nn:
		var p := Vector3.ZERO
		if actif and road[i] != 0:
			var x := i % n
			var e := [NAN, NAN, NAN, NAN]   # hauteur du bord vers +x, −x, +z, −z
			var vs := [i + 1 if x + 1 < n else -1, i - 1 if x > 0 else -1, i + n if i + n < nn else -1, i - n]
			var plat := _croix(i)
			var ici := niv[i]
			for k in 4:
				var v: int = vs[k]
				if v < 0 or road[v] == 0:
					continue
				var cv := _croix(v)
				e[k] = (ici + niv[v]) * 0.5 if plat == cv else (ici if plat else niv[v])
			var ax: bool = not is_nan(e[0]) and not is_nan(e[1])
			var az: bool = not is_nan(e[2]) and not is_nan(e[3])
			p.x = ici
			if ax and az:
				pass   # carrefour à quatre branches : plat
			elif ax:
				p.x = (e[0] + e[1]) * 0.5
				p.y = e[0] - e[1]
				p.z = 2.0 * (e[2] - p.x) if not is_nan(e[2]) else (-2.0 * (e[3] - p.x) if not is_nan(e[3]) else 0.0)
			elif az:
				p.x = (e[2] + e[3]) * 0.5
				p.z = e[2] - e[3]
				p.y = 2.0 * (e[0] - p.x) if not is_nan(e[0]) else (-2.0 * (e[1] - p.x) if not is_nan(e[1]) else 0.0)
			else:
				p.y = 2.0 * (e[0] - p.x) if not is_nan(e[0]) else (-2.0 * (e[1] - p.x) if not is_nan(e[1]) else 0.0)
				p.z = 2.0 * (e[2] - p.x) if not is_nan(e[2]) else (-2.0 * (e[3] - p.x) if not is_nan(e[3]) else 0.0)
		var r := int(road[i] != 0)
		if h0[i] != p.x or gx[i] != p.y or gz[i] != p.z or (etat[i] == TERRASSE and r != _etait_route[i]):
			h0[i] = p.x
			gx[i] = p.y
			gz[i] = p.z
			_sales[i] = true
		_etait_route[i] = r


func _croix(i: int) -> bool:
	var n := 0
	for v in _voisins(i):
		n += int(game._road[v] != 0)
	return n == 4


## Décor de rue (dessiné à plat) posé sur les plans : incliné (chaussée, trottoirs, marquage)
## ou seulement relevé (lampadaires, bancs, arbres).
func incliner(liste: Array, incline: bool, virage := false) -> void:
	if not actif:
		return
	for k in liste.size():
		var t: Transform3D = liste[k]
		var c := t * Vector3(-6, 0, -6) if virage else t.origin
		var i := case_de(c.x, c.z)
		if i < 0:
			continue
		t.origin.y += _sur_plan(i, t.origin.x, t.origin.z)
		if incline:
			var sx: float = gx[i] / game.CELL
			var sz: float = gz[i] / game.CELL
			t.basis = Basis(Vector3(1, sx, 0), Vector3.UP, Vector3(0, sz, 1)) * t.basis
		liste[k] = t


# --- Sol affiché ----------------------------------------------------------------------------

func _process(_dt: float) -> void:
	if game != null and game._booted:
		appliquer()


func appliquer() -> void:
	if not _sales.is_empty():
		_refaire_sol(_sales.keys())
		_sales.clear()
		_murs_sales = true
		if game._environ:
			game._environ._terrain_sig = -1   # hauteurs lues par le risque d'inondation
	if _murs_sales:
		_murs_sales = false
		_refaire_murs()


## Hauteur d'un point du sol affiché. Le bord d'une terrasse prend le plus bas des deux niveaux :
## le talus ne mord jamais sur la case construite (le mur couvre le reste).
func _h_point(wx: float, wz: float, pas: float) -> float:
	var h := INF
	for d in [Vector2.ZERO, Vector2(pas, 0), Vector2(-pas, 0), Vector2(0, pas), Vector2(0, -pas), Vector2(pas, pas), Vector2(-pas, pas), Vector2(pas, -pas), Vector2(-pas, -pas)]:
		var i := case_de(wx + d.x, wz + d.y)
		if i >= 0 and etat[i] == TERRASSE:
			var v := niv[i]
			if game._road[i] != 0:
				v = maxf(_sur_plan(i, wx, wz) - 0.35, minf(niv[i], 0.0))
			h = minf(h, v)
	var ici := case_de(wx, wz)
	if ici >= 0 and etat[ici] == TERRASSE:
		return h
	var n: float = game._sol_naturel(wx, wz)
	return minf(h, minf(n, talus(wx, wz)) if n > 0.0 else n)


func _refaire_sol(cells: Array) -> void:
	var half: float = (game.N - 1) * 0.5
	var cote: float = game.CELL
	# Grille de 6 m : maillage de secours et calculs de hauteur.
	_replanter(_autour(cells))
	if _hauteurs0.is_empty():
		_hauteurs0 = game._heights.duplicate()
	var nv: int = game._hv_n
	for i in _autour(cells):
		@warning_ignore("integer_division")
		var c := Vector2((i % game.N - half) * cote, (i / game.N - half) * cote)
		var vx := roundi((c.x - game._hv_origin) / game.TERRAIN_STEP)
		var vz := roundi((c.y - game._hv_origin) / game.TERRAIN_STEP)
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var k := (vz + dz) * nv + vx + dx
				var h := INF
				for e in ([Vector2.ZERO] if dx == 0 and dz == 0 else [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]):
					var j := case_de(c.x + dx * 6.0 + e.x, c.y + dz * 6.0 + e.y)
					if j >= 0 and etat[j] == TERRASSE:
						h = minf(h, niv[j] if game._road[j] == 0 else _sur_plan(j, c.x + dx * 6.0, c.y + dz * 6.0) - 0.35)
				var seul: bool = dx == 0 and dz == 0 and h < INF
				if not seul:
					h = minf(h, _hauteurs0[k])
					if _hauteurs0[k] > 0.0:
						h = minf(h, talus(c.x + dx * 6.0, c.y + dz * 6.0))
				game._heights[k] = h
	if game._t3d_node == null or not is_instance_valid(game._t3d_node):
		_refaire_maillage()
		return
	var data: Object = game._t3d_node.get("data")
	if data == null:
		return
	cells = _autour(cells)
	var taille: float = game._rsize * cote
	var pas: float = taille / game.T3D_RES
	var faits := {}
	for i in cells:
		@warning_ignore("integer_division")
		var c := Vector2((i % game.N - half) * cote + taille * 0.5, (i / game.N - half) * cote + taille * 0.5)
		var r := cote * 0.5 + pas
		for pz in range(ceili((c.y - r) / pas), floori((c.y + r) / pas) + 1):
			for px in range(ceili((c.x - r) / pas), floori((c.x + r) / pas) + 1):
				var k: int = pz * int(game.T3D_RES) + px
				if faits.has(k):
					continue
				faits[k] = true
				var wx := px * pas - taille * 0.5
				var wz := pz * pas - taille * 0.5
				# Un quart de point plus loin : l'arrondi du module tombe toujours sur le bon point.
				data.call("set_height", Vector3(wx + pas * 0.25, 0, wz + pas * 0.25), _h_point(wx, wz, pas))
	data.call("update_maps", 0, true, false)


## Ces cases et les pentes naturelles voisines, que le talus peut tailler.
func _autour(cells: Array) -> Array:
	var vus := {}
	var n: int = game.N
	for i in cells:
		vus[i] = true
		var x: int = i % n
		@warning_ignore("integer_division")
		var z: int = i / n
		for dz in range(maxi(z - LARGEUR_TALUS, 0), mini(z + LARGEUR_TALUS + 1, n)):
			for dx in range(maxi(x - LARGEUR_TALUS, 0), mini(x + LARGEUR_TALUS + 1, n)):
				var j := dz * n + dx
				if game._terrain[j] == game.T_HILL and etat[j] != TERRASSE:
					vus[j] = true
	return vus.keys()


## Arbres, rochers et herbe encore en place : descendus avec le talus.
func _replanter(cells: Array) -> void:
	for i in cells:
		if etat[i] == TERRASSE:
			continue
		for p in _index.get(i, []):
			var d: Array = _decor[p[0]]
			if etat[i] == DEFRICHE and not d[2]:
				continue
			var t: Transform3D = d[1][p[1]]
			var n: float = game._sol_naturel(t.origin.x, t.origin.z)
			t.origin.y -= maxf(0.0, n - talus(t.origin.x, t.origin.z))
			for mm in d[0]:
				if is_instance_valid(mm):
					mm.set_instance_transform(p[1], t)


func _refaire_maillage() -> void:
	var mi: MeshInstance3D = game._terrain_root.get_node_or_null("Sol") if game._terrain_root else null
	if mi == null or mi.mesh == null:
		return
	var a: Array = mi.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for k in v.size():
		var x := roundi((v[k].x - game._hv_origin) / game.TERRAIN_STEP)
		var z := roundi((v[k].z - game._hv_origin) / game.TERRAIN_STEP)
		v[k].y = game._heights[z * game._hv_n + x]
	a[Mesh.ARRAY_VERTEX] = v
	var brut := ArrayMesh.new()
	brut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var st := SurfaceTool.new()
	st.create_from(brut, 0)
	st.generate_normals()
	mi.mesh = st.commit()


## Murs de soutènement : un bloc sous chaque case construite en hauteur.
func _refaire_murs() -> void:
	if _murs == null:
		_murs = MultiMeshInstance3D.new()
		_murs.name = "Soutenements"
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = BoxMesh.new()
		_murs.multimesh = mm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.47, 0.43, 0.38)
		mat.roughness = 0.95
		_murs.material_override = mat
		add_child(_murs)
	var xf: Array[Transform3D] = []
	if actif:
		var n: int = game.N
		for i in n * n:
			var r: bool = game._road[i] != 0
			if game._terrain[i] == game.T_WATER or not (etat[i] == TERRASSE and niv[i] > 0.05 or r and (h0[i] != 0.0 or gx[i] != 0.0 or gz[i] != 0.0)):
				continue
			var haut := h0[i] if r else niv[i]
			var bas := haut
			var x := i % n
			@warning_ignore("integer_division")
			var z := i / n
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					if x + dx < 0 or z + dz < 0 or x + dx >= n or z + dz >= n:
						continue
					var j := (z + dz) * n + x + dx
					bas = minf(bas, niv[j] if etat[j] == TERRASSE else naturel(j) * 0.5)
			var ep := haut - bas + 1.0 + (absf(gx[i]) + absf(gz[i])) * 0.5
			var t := carre(x, z, -0.02)
			t.basis = t.basis * Basis.from_scale(Vector3(game.CELL, ep, game.CELL))
			t.origin.y -= ep * 0.5
			xf.append(t)
	_murs.multimesh.instance_count = xf.size()
	for k in xf.size():
		_murs.multimesh.set_instance_transform(k, xf[k])


func _indexer() -> void:
	if _indexe:
		return
	_indexe = true
	for d in _decor.size():
		var xf: Array = _decor[d][1]
		for k in xf.size():
			var i := case_de(xf[k].origin.x, xf[k].origin.z)
			if i >= 0:
				if not _index.has(i):
					_index[i] = []
				_index[i].append([d, k])


# --- Sauvegarde -------------------------------------------------------------------------------

## [case, état, altitude en décimètres…], vide si rien n'est aménagé.
func save_data() -> Array:
	var out := []
	for i in etat.size():
		if etat[i] != NATUREL:
			out.append_array([i, int(etat[i]), roundi(niv[i] * 10.0)])
	return out


func load_data(d) -> void:
	for i in etat.size():
		if etat[i] != NATUREL:
			_poser(i, NATUREL, 0.0)
	if typeof(d) == TYPE_ARRAY:
		for k in range(0, d.size() - 2, 3):
			var i := int(d[k])
			if i >= 0 and i < etat.size() and game._terrain[i] != game.T_WATER:
				_poser(i, clampi(int(d[k + 1]), 0, 2), clampf(float(d[k + 2]) / 10.0, 0.0, 400.0))
	_recompter()
