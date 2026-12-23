extends RefCounted
## Age Of Serenity : bâtiments militaires de la catégorie « Défense » (types 33 à 39).
##
## Les noms viennent du référentiel des 12 âges (civ-1) : Tour (âges III et IV), Caserne permanente et
## Fort moderne (VI), Arsenal, Terrain d'exercice (V), Poste radar et Base aérienne (VII). Prix,
## entretien, effectifs et paliers sont proposés [PI] : le référentiel n'en donne pas.
## Les données sont avec celles des services (city_data.gd SVC, institutions.gd NEED) ; ici, le dessin.

const Kit := preload("res://bench/building_kit.gd")

const PIERRE := Color(0.66, 0.62, 0.54)
const BETON := Color(0.56, 0.57, 0.55)
const KAKI := Color(0.42, 0.44, 0.32)
const TOLE := Color(0.47, 0.52, 0.47)
const TERRE := Color(0.5, 0.42, 0.31)
const ENROBE := Color(0.2, 0.21, 0.23)
const BLANC := Color(0.9, 0.9, 0.86)


## g : la ville (city_build.gd et ses outils de dessin). A : longueur le long de la rue, P : profondeur ;
## p > 0 vers la rue.
static func dessiner(g, b: Dictionary, center: Vector3, lw: float, ld: float, mods: Dictionary) -> void:
	var f: Vector3 = b.face if b.face != Vector3.ZERO else Vector3.BACK
	var en_z := absf(f.z) > 0.5
	var A := (lw if en_z else ld) - 2.0
	var P := (ld if en_z else lw) - 2.0
	var rot := Basis(Vector3.UP, atan2(f.x, f.z))
	match int(b.kind):
		g.D_TOUR:
			_bloc(g, center, f, 0, 0, 5.4, 5.4, 13.0, PIERRE)
			_bloc(g, center, f, 0, 0, 6.6, 6.6, 1.2, PIERRE.darkened(0.12))
			_bloc(g, center, f, 0, 0, 7.0, 7.0, 1.0, PIERRE.darkened(0.08), 12.6)   # chemin de ronde
			for k in 4:
				var a := 3.0 if k % 2 == 0 else -3.0
				var p := 3.0 if k < 2 else -3.0
				_bloc(g, center, f, a, p, 0.7, 0.7, 3.4, KAKI.darkened(0.25), 13.6)
			g._lroof(center, f, 0, 0, 6.6, 6.6, 17.0, "roof_tile", 0.35)
			g._push(mods.door, rot * Basis.from_scale(Vector3(0.45, 0.6, 1.0)), g._lp(center, f, 0, 2.72) + Vector3(0, 0.2, 0), 0.0)
		g.D_CASERNE:
			g._lbox(center, f, 0, -P * 0.32, A, P * 0.34, 9.5, PIERRE.lightened(0.12), mods, "off")   # chambrées
			g._lroof(center, f, 0, -P * 0.32, A, P * 0.34, 9.5, "roof_slate", 0.3)
			g._lbox(center, f, -A * 0.36, P * 0.14, A * 0.26, P * 0.5, 6.5, PIERRE.lightened(0.06), mods, "off")
			g._lroof(center, f, -A * 0.36, P * 0.14, A * 0.26, P * 0.5, 6.5, "roof_slate", 0.3)
			_sol(g, center, f, A * 0.13, P * 0.14, A * 0.68, P * 0.54, TERRE.lightened(0.15))   # place d'armes
			_mur(g, center, f, -A * 0.3, P * 0.47, A * 0.4, 0.7, 2.6)
			_mur(g, center, f, A * 0.33, P * 0.47, A * 0.34, 0.7, 2.6)
			_mur(g, center, f, A * 0.49, P * 0.16, 0.7, P * 0.6, 2.6)
			_drapeau(g, center, f, A * 0.16, P * 0.12, mods, rot)
		g.D_TERRAIN:
			_sol(g, center, f, 0, 0, A, P, TERRE)
			_sol(g, center, f, 0, -P * 0.1, A * 0.86, P * 0.5, KAKI.lightened(0.05), 0.2)
			for k in 5:   # obstacles, puis cibles au fond
				_bloc(g, center, f, (k - 2) * A * 0.15, P * 0.02, A * 0.09, 0.5, [1.2, 2.4, 0.8, 2.4, 1.2][k], KAKI.darkened(0.3))
				_bloc(g, center, f, (k - 2) * A * 0.15, -P * 0.38, 1.4, 0.3, 2.0, BLANC)
			_bloc(g, center, f, -A * 0.38, P * 0.36, A * 0.18, P * 0.2, 3.4, PIERRE)   # poste de l'instructeur
			for s in [-1.0, 1.0]:
				_mur(g, center, f, s * A * 0.49, 0, 0.4, P * 0.96, 1.4)
			_mur(g, center, f, 0, -P * 0.48, A * 0.98, 0.4, 1.4)
			_drapeau(g, center, f, -A * 0.22, P * 0.36, mods, rot)
		g.D_ARSENAL:
			g._libox(center, f, -A * 0.16, -P * 0.14, A * 0.66, P * 0.66, 8.5, TOLE)
			for k in 3:   # soutes séparées, couvertes de terre
				_bloc(g, center, f, A * 0.36, -P * 0.34 + k * P * 0.27, A * 0.22, P * 0.17, 3.2, KAKI.darkened(0.1))
			_mur(g, center, f, -A * 0.3, P * 0.48, A * 0.38, 0.6, 2.8)
			_mur(g, center, f, A * 0.3, P * 0.48, A * 0.38, 0.6, 2.8)
			for s in [-1.0, 1.0]:
				_mur(g, center, f, s * A * 0.49, 0, 0.6, P * 0.96, 2.8)
			_bande(g, center, f, -A * 0.16, P * 0.19, A * 0.4, 6.8, mods.band_red, rot)
		g.D_FORT:
			for s in [-1.0, 1.0]:
				_mur(g, center, f, s * A * 0.44, 0, 3.0, P * 0.8, 6.5)
				_mur(g, center, f, s * A * 0.27, P * 0.44, A * 0.36, 3.0, 6.5)   # façade, ouverte au milieu
				for t in [-1.0, 1.0]:
					_bloc(g, center, f, s * A * 0.42, t * P * 0.42, 6.4, 6.4, 8.5, PIERRE.darkened(0.06))   # bastions
					_bloc(g, center, f, s * A * 0.42, t * P * 0.42, 3.0, 3.0, 9.6, BETON.darkened(0.2))
			_mur(g, center, f, 0, -P * 0.44, A * 0.8, 3.0, 6.5)
			_sol(g, center, f, 0, 0, A * 0.8, P * 0.8, TERRE.lightened(0.1))
			_bloc(g, center, f, 0, P * 0.44, 7.4, 4.0, 8.4, PIERRE, 0.0)   # porte
			g._push(mods.door, rot, g._lp(center, f, 0, P * 0.44 + 2.05) + Vector3(0, 0.2, 0), 0.0)
			g._lbox(center, f, 0, -P * 0.12, A * 0.44, P * 0.26, 9.0, PIERRE.lightened(0.08), mods, "off")   # réduit
			g._lflat(center, f, 0, -P * 0.12, A * 0.44, P * 0.26, 9.0)
			_drapeau(g, center, f, 0, P * 0.16, mods, rot)
		g.D_RADAR:
			_bloc(g, center, f, 0, P * 0.2, A * 0.8, P * 0.4, 3.6, BETON)
			_bloc(g, center, f, 0, -P * 0.2, 2.6, 2.6, 9.0, BETON.darkened(0.12))
			_bloc(g, center, f, 0, -P * 0.2, 3.6, 3.6, 0.6, BETON.darkened(0.2), 9.0)
			var incline := rot * Basis(Vector3.RIGHT, deg_to_rad(62.0))
			var haut: Vector3 = g._lp(center, f, 0, -P * 0.2) + Vector3(0, 12.0, 0)
			g._push(mods.parabole, incline, haut, 0.0)
			_drapeau(g, center, f, A * 0.4, P * 0.42, mods, rot)
		g.D_AIR:
			_sol(g, center, f, 0, -P * 0.27, A, P * 0.34, ENROBE)   # piste
			for k in 9:
				_sol(g, center, f, (k - 4) * A * 0.105, -P * 0.27, A * 0.05, 0.5, BLANC, 0.2)
			for s in [-1.0, 1.0]:
				_sol(g, center, f, 0, -P * 0.27 + s * P * 0.155, A * 0.98, 0.25, BLANC, 0.2)
			_sol(g, center, f, -A * 0.08, P * 0.02, A * 0.8, P * 0.24, ENROBE.lightened(0.12))   # aire de stationnement
			for k in 2:   # hangars, portes vers la piste
				var a := -A * 0.33 + k * A * 0.3
				_bloc(g, center, f, a, P * 0.31, A * 0.26, P * 0.32, 8.0, TOLE)
				g._lroof(center, f, a, P * 0.31, A * 0.26, P * 0.32, 8.0, "roof_slate", 0.18)
				for d in [-1.0, 1.0]:
					g._push(mods.door, rot * Basis(Vector3.UP, PI), g._lp(center, f, a + d * 2.3, P * 0.15 - 0.05) + Vector3(0, 0.2, 0), 0.0)
			g._lbox(center, f, A * 0.32, P * 0.33, A * 0.26, P * 0.24, 6.0, BETON.lightened(0.25), mods, "off")
			g._lflat(center, f, A * 0.32, P * 0.33, A * 0.26, P * 0.24, 6.0)
			_bloc(g, center, f, A * 0.4, P * 0.1, 3.6, 3.6, 13.0, BETON.lightened(0.3))   # tour de contrôle
			_bloc(g, center, f, A * 0.4, P * 0.1, 5.4, 5.4, 3.0, Color(0.32, 0.44, 0.52), 13.0)
			_bloc(g, center, f, A * 0.4, P * 0.1, 6.0, 6.0, 0.5, BETON.lightened(0.3), 16.0)


## Listes à remplir pendant le dessin d'un bloc de ville.
static func volumes() -> Dictionary:
	var p: Array[Transform3D] = []
	var pc: Array[Color] = []
	var s: Array[Transform3D] = []
	var sc: Array[Color] = []
	return {"pierres": p, "pierres_col": pc, "sols": s, "sols_col": sc}


## Volume plein, sans fenêtres : pierre ou béton teintés, ou matière lisse (sols).
static func _bloc(g, center: Vector3, f: Vector3, a: float, p: float, al: float, pl: float, h: float, col: Color, base := 0.0, lisse := false) -> void:
	var en_z := absf(f.z) > 0.5
	var t := Transform3D(Basis.from_scale(Vector3(al if en_z else pl, h, pl if en_z else al)), g._lp(center, f, a, p) + Vector3(0, 0.2 + base, 0))
	g._arch_ctx["sols" if lisse else "pierres"].append(t)
	g._arch_ctx["sols_col" if lisse else "pierres_col"].append(col)


## Dessine les volumes du bloc de ville en cours ; rien s'il n'a pas de bâtiment militaire.
static func monter(g, racine: Node3D, ctx: Dictionary) -> void:
	for n in ["pierres", "sols"]:
		if not ctx[n].is_empty():
			racine.add_child(g._make_mmi(_cube(g), _matiere(g, n), ctx[n], ctx[n + "_col"], 0.0, 0.0, true, "Defense_" + n))


static func _cube(g) -> Mesh:
	if not g._kit_mats.has("def_cube"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		Kit._box(st, Vector3(0, 0.5, 0), Vector3.ONE)
		g._kit_mats.def_cube = st.commit()
	return g._kit_mats.def_cube


static func _matiere(g, n: String) -> Material:
	var k := "def_" + n
	if not g._kit_mats.has(k):
		var m: StandardMaterial3D = g._kit_mats.stone.duplicate() if n == "pierres" else StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		if n == "sols":
			m.roughness = 0.95
		else:
			m.albedo_color = Color(1.35, 1.35, 1.35)   # la teinte assombrit la texture
		g._kit_mats[k] = m
	return g._kit_mats[k]


## Parabole du radar (6 m), creuse, avec sa source sur trois bras. Origine : son dos ; axe : +Y.
static func parabole(m: Dictionary) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 24
	for i in 4:
		for k in n:
			var q := []
			for r in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
				var d: float = 3.0 * r[0] / 4.0
				var a: float = TAU * r[1] / n
				q.append(Vector3(cos(a) * d, d * d * 0.12, sin(a) * d))
			_quad(st, q)
	var surfs := {m.silo_metal: st}
	var bras := SurfaceTool.new()
	bras.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var a := TAU * k / 3.0
		var bas := Vector3(cos(a) * 2.4, 0.7, sin(a) * 2.4)
		var haut := Vector3(0, 2.6, 0)
		var y := (haut - bas).normalized()
		var x := y.cross(Vector3.UP).normalized()
		var b := BoxMesh.new()
		b.size = Vector3(0.1, bas.distance_to(haut), 0.1)
		Kit._add_mesh(bras, b, Transform3D(Basis(x, y, x.cross(y)), (bas + haut) * 0.5))
	Kit._box(bras, Vector3(0, 2.6, 0), Vector3(0.5, 0.5, 0.5))
	Kit._box(bras, Vector3(0, -0.4, 0), Vector3(1.0, 0.9, 1.0))
	surfs[m.frame] = bras
	return Kit._commit(surfs)


static func _quad(st: SurfaceTool, q: Array) -> void:
	for t in [[0, 1, 2], [0, 2, 3]]:
		for i in t:
			st.set_normal(Vector3(-q[i].x * 0.24, 1.0, -q[i].z * 0.24).normalized())
			st.add_vertex(q[i])


## Sol plat : terre, enrobé, marquage (h plus haut pour passer devant).
static func _sol(g, center: Vector3, f: Vector3, a: float, p: float, al: float, pl: float, col: Color, h := 0.1) -> void:
	_bloc(g, center, f, a, p, al, pl, h, col, 0.0, true)


static func _mur(g, center: Vector3, f: Vector3, a: float, p: float, al: float, pl: float, h: float) -> void:
	_bloc(g, center, f, a, p, al, pl, h, PIERRE.darkened(0.05))


static func _drapeau(g, center: Vector3, f: Vector3, a: float, p: float, mods: Dictionary, rot: Basis) -> void:
	g._push(mods.ubox, Basis.from_scale(Vector3(0.18, 9.0, 0.18)), g._lp(center, f, a, p) + Vector3(0, 0.2, 0), 0.0)
	g._push(mods.band_red, rot * Basis.from_scale(Vector3(2.4, 1.6, 0.5)), g._lp(center, f, a + 1.3, p) + Vector3(0, 8.0, 0), 0.0)


static func _bande(g, center: Vector3, f: Vector3, a: float, p: float, large: float, y: float, m: Dictionary, rot: Basis) -> void:
	g._push(m, rot * Basis.from_scale(Vector3(large, 1.0, 1.0)), g._lp(center, f, a, p) + Vector3(0, y, 0), 0.0)
