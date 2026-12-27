extends Node3D
## Les routes sur le sol : de la terre tassée, aux bords irréguliers dans l'herbe, et qui vient toucher le terrain
## des bâtiments qu'elle longe, sans rien entre les deux. Un maillage par carré de 16 m, refait quand une route ou un bâtiment y change. Avec l'Ingénierie
## civile (Âge III) : des pavés aux bords nets, et des ponts de pierre.

const Monde := preload("res://bench/ages/monde.gd")
const Routes := preload("res://bench/ages/routes.gd")
const TRAVEE := 4.0                    # longueur du modèle du pont (m)
const PONT := "res://modeles/age_03/AGE03_PONT.gltf"
const PAVES := "res://modeles/age_03/tex_sol%s.jpg"
const CARRE := 16.0                    # m
const FIN := 2.0                       # points du maillage par mètre
const DEMI := 0.95                     # demi-largeur de la route (m) [PI]
const SOUS := 0.5                      # la terre passe sous le bord du terrain qu'elle touche (m)
const FLOU := 0.3                      # m : la terre se perd dans l'herbe
const TERRE := "res://modeles/age_01/tex_terre_battue%s.jpg"
const POSER := Color(0.55, 0.95, 0.62, 0.5)
const OTER := Color(1.0, 0.3, 0.24, 0.6)
const VOILE_MAX := 512

var camp
var _carres := {}                      # carré → {noeud, terre : points sans herbe}
var _a_refaire := {}
var _matiere: StandardMaterial3D
var _paves := false                    # les routes sont pavées
var _ponts := {}                       # pont (ses mailles, en texte) → son nœud
var _travee: Mesh
var _bord := FastNoiseLite.new()
var _voile: MultiMeshInstance3D        # ce que l'on trace ou efface


func preparer(c) -> void:
	camp = c
	name = "Routes"
	_bord.seed = 11
	_bord.frequency = 0.45
	_matiere = StandardMaterial3D.new()
	_matiere.normal_enabled = true
	paver()
	_matiere.roughness = 1.0
	_matiere.vertex_color_use_as_albedo = true
	_matiere.render_priority = -1       # sous les anneaux de choix
	changer(camp.village.routes.mailles.keys())
	montrer()


## La terre ou les pavés, selon ce que l'on sait ; toutes les routes sont à refaire.
func paver() -> void:
	_paves = camp.village.sait("3D1")
	_matiere.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR if _paves else BaseMaterial3D.TRANSPARENCY_ALPHA
	_matiere.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE if _paves else BaseMaterial3D.ALPHA_ANTIALIASING_OFF
	_matiere.albedo_texture = load((PAVES if _paves else TERRE) % "")
	_matiere.normal_texture = load((PAVES if _paves else TERRE) % "_normal")
	for ici in _carres:
		_a_refaire[ici] = true


## Ces mailles de route ont changé.
func changer(mailles: Array) -> void:
	for c in mailles:
		_marquer(camp.monde.centre(c), Monde.PAS * 1.5)
	var la := {}
	for p in camp.village.routes.ponts:
		var cle := str([p.a, p.b, p.mailles])
		la[cle] = true
		if not _ponts.has(cle):
			_ponts[cle] = _batir_pont(p)
	for cle in _ponts.keys():
		if not la.has(cle):
			_ponts[cle].queue_free()
			_ponts.erase(cle)


## Des travées bout à bout, un peu étirées pour tomber juste d'une rive à l'autre.
func _batir_pont(p: Dictionary) -> Node3D:
	if _travee == null:
		var x: Node = load(PONT).instantiate()
		_travee = (x.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		x.free()
	var n := Node3D.new()
	add_child(n)
	var nb := maxi(2, roundi(p.long / TRAVEE))
	for k in nb:
		var h0 := Routes.tablier(p, float(k) / nb)
		var h1 := Routes.tablier(p, float(k + 1) / nb)
		var c: Vector2 = p.de + p.u * p.long * (k + 0.5) / nb
		var l: float = p.long / nb
		var mi := MeshInstance3D.new()
		mi.mesh = _travee
		mi.transform = Transform3D(Basis(Vector3(p.u.x * l, h1 - h0, p.u.y * l) / TRAVEE, Vector3.UP, Vector3(-p.u.y, 0.0, p.u.x)), Vector3(c.x, (h0 + h1) * 0.5, c.y))
		n.add_child(mi)
	return n


func _sol(q: Vector2) -> float:
	return camp.monde.sol.call(q.x, q.y)


## Un bâtiment est apparu ou parti : la route qui le longe va jusqu'à lui, ou n'y va plus.
func autour_de(b: Dictionary) -> void:
	var c: Vector2 = camp.village.cotes(b)
	_marquer(b.pos, maxf(c.x, c.y) + Monde.PAS * 2.0)


func _marquer(p: Vector2, r: float) -> void:
	for y in range(floori((p.y - r) / CARRE), floori((p.y + r) / CARRE) + 1):
		for x in range(floori((p.x - r) / CARRE), floori((p.x + r) / CARRE) + 1):
			_a_refaire[Vector2i(x, y)] = true


func montrer() -> void:
	for ici in _a_refaire:
		_refaire(ici)
	_a_refaire.clear()


## Points du sol sans herbe dans le carré de prairie (coin, cote), à FIN points par mètre.
func sans_herbe(coin: Vector2, cote: float) -> Dictionary:
	montrer()
	var out := {}
	for y in range(floori(coin.y / CARRE), floori((coin.y + cote - 0.1) / CARRE) + 1):
		for x in range(floori(coin.x / CARRE), floori((coin.x + cote - 0.1) / CARRE) + 1):
			if _carres.has(Vector2i(x, y)):
				out.merge(_carres[Vector2i(x, y)].terre)
	return out


## Traits de terre qui passent dans ce rectangle, d'une maille à la voisine.
func _traits(r: Rect2) -> Array:
	var l := []
	var monde: Monde = camp.monde
	var m: Dictionary = camp.village.routes.mailles
	var a := monde.maille(r.position)
	var b := monde.maille(r.end)
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			var c := Vector2i(x, y)
			if not m.has(c) or monde.ponts.has(c):
				continue
			var seule := true
			for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1)]:
				if m.has(c + d) and not monde.ponts.has(c + d) and (d.x == 0 or d.y == 0 or not (m.has(c + Vector2i(d.x, 0)) or m.has(c + Vector2i(0, d.y)))):
					l.append([monde.centre(c), monde.centre(c + d)])
					seule = false
			if seule:
				l.append([monde.centre(c), monde.centre(c)])
	return l


## Le long des bâtiments, la terre remplit la maille, de l'axe de la route jusque sous le bord de leur terrain.
func _bandes(r: Rect2) -> Array[Rect2]:
	var l: Array[Rect2] = []
	var monde: Monde = camp.monde
	var m: Dictionary = camp.village.routes.mailles
	for e in camp.village.batiments.values():
		var c: Vector2 = camp.village.cotes(e) if e.type != "palissade" else Vector2.ZERO
		if c == Vector2.ZERO or not r.grow(maxf(c.x, c.y) + Monde.PAS).has_point(e.pos):
			continue
		for x: Vector2i in camp.village.routes.terrain(e, 1):
			var q := monde.centre(x)
			var d: Vector2 = q - e.pos
			if not m.has(x) or monde.ponts.has(x) or (absf(d.x) >= c.x and absf(d.y) >= c.y):
				continue
			var u := Vector2(0.0, -signf(d.y)) if absf(d.x) < c.x else Vector2(-signf(d.x), 0.0)
			var v := u.orthogonal().abs() * Monde.PAS * 0.5
			l.append(Rect2(q - v, Vector2.ZERO).expand(q + v).expand(q + v + u * (Monde.PAS * 0.5 + SOUS)))
	return l


func _refaire(ici: Vector2i) -> void:
	var coin := Vector2(ici) * CARRE
	var n := int(CARRE * FIN) + 1
	var loin := PackedFloat32Array()     # du trait le plus proche, à chaque point
	loin.resize(n * n)
	loin.fill(INF)
	var bord := DEMI + 0.3 + FLOU
	for t in _traits(Rect2(coin, Vector2.ONE * CARRE).grow(Monde.PAS * 2.0)):
		var a: Vector2 = t[0] - coin
		var b: Vector2 = t[1] - coin
		var bas := ((a.min(b) - Vector2.ONE * bord) * FIN).ceil().max(Vector2.ZERO)
		var haut := ((a.max(b) + Vector2.ONE * bord) * FIN).floor().min(Vector2.ONE * (n - 1))
		for y in range(int(bas.y), int(haut.y) + 1):
			for x in range(int(bas.x), int(haut.x) + 1):
				var q := Vector2(x, y) / FIN
				loin[y * n + x] = minf(loin[y * n + x], q.distance_to(Geometry2D.get_closest_point_to_segment(q, a, b)))
	for r in _bandes(Rect2(coin, Vector2.ONE * CARRE).grow(Monde.PAS)):
		var bas := ((r.position - coin) * FIN).ceil().max(Vector2.ZERO)
		var haut := ((r.end - coin) * FIN).floor().min(Vector2.ONE * (n - 1))
		for y in range(int(bas.y), int(haut.y) + 1):
			for x in range(int(bas.x), int(haut.x) + 1):
				loin[y * n + x] = 0.0
	var rang := {}
	var pts := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var fort := PackedFloat32Array()
	fort.resize(n * n)
	var terre := {}
	for i in n * n:
		if loin[i] < bord:
			@warning_ignore("integer_division")
			var q := coin + Vector2(i % n, i / n) / FIN
			if _paves:   # une pente régulière, que la carte graphique coupe net au milieu
				fort[i] = clampf(0.5 - (loin[i] - DEMI - _bord.get_noise_2d(q.x, q.y) * 0.1) / 1.6, 0.0, 1.0)
			else:
				fort[i] = 1.0 - smoothstep(-FLOU, FLOU, loin[i] - DEMI - _bord.get_noise_2d(q.x, q.y) * 0.45)
			if fort[i] > 0.35:
				terre[Vector2i((q * FIN).floor())] = true
	for y in n - 1:
		for x in n - 1:
			var i := y * n + x
			if fort[i] + fort[i + 1] + fort[i + n] + fort[i + n + 1] <= 0.0:
				continue
			for k in [i, i + 1, i + n, i + 1, i + n + 1, i + n]:
				if not rang.has(k):
					rang[k] = pts.size()
					@warning_ignore("integer_division")
					var d := Vector2(k % n, k / n) / FIN
					var q := coin + d
					pts.append(Vector3(d.x, _sol(q) + 0.045, d.y))
					var clair := 1.02 - 0.2 * smoothstep(0.2, DEMI, loin[k]) + _bord.get_noise_2d(q.x * 0.35 + 90.0, q.y * 0.35) * 0.16
					clair = lerpf(clair, 0.62, 0.6) if _paves else clair
					cols.append(Color(clair, clair, clair, fort[k]))
					uvs.append(d / 4.0)
				idx.append(rang[k])
	if idx.is_empty():
		if _carres.has(ici):
			_carres[ici].noeud.queue_free()
			_carres.erase(ici)
		return
	var normales := PackedVector3Array()
	normales.resize(pts.size())
	normales.fill(Vector3.UP)
	var tangentes := PackedFloat32Array()
	for _k in pts.size():
		tangentes.append_array([1.0, 0.0, 0.0, 1.0])
	var tab := []
	tab.resize(Mesh.ARRAY_MAX)
	tab[Mesh.ARRAY_VERTEX] = pts
	tab[Mesh.ARRAY_NORMAL] = normales
	tab[Mesh.ARRAY_TANGENT] = tangentes
	tab[Mesh.ARRAY_COLOR] = cols
	tab[Mesh.ARRAY_TEX_UV] = uvs
	tab[Mesh.ARRAY_INDEX] = idx
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tab)
	me.surface_set_material(0, _matiere)
	if not _carres.has(ici):
		var mi := MeshInstance3D.new()
		mi.position = Vector3(coin.x, 0.0, coin.y)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_carres[ici] = {"noeud": mi}
	_carres[ici].noeud.mesh = me
	_carres[ici].terre = terre


## Ce qui sera tracé, ou effacé, si l'on relâche ici.
func projeter(mailles: Array, efface: bool) -> void:
	if mailles.is_empty() and _voile == null:
		return
	if _voile == null:
		var q := QuadMesh.new()
		q.size = Vector2.ONE * Monde.PAS * 0.92
		q.orientation = PlaneMesh.FACE_Y
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		q.material = m
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = q
		mm.instance_count = VOILE_MAX
		_voile = MultiMeshInstance3D.new()
		_voile.multimesh = mm
		_voile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_voile)
	_voile.visible = not mailles.is_empty()
	_voile.multimesh.visible_instance_count = mini(mailles.size(), VOILE_MAX)
	(_voile.multimesh.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = OTER if efface else POSER
	for k in mini(mailles.size(), VOILE_MAX):
		var p: Vector2 = camp.monde.centre(mailles[k])
		_voile.multimesh.set_instance_transform(k, Transform3D(Basis.IDENTITY, Vector3(p.x, maxf(camp.hauteur(p), camp.WATER_Y) + 0.13, p.y)))
