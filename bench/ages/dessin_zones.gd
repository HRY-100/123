extends Node3D
## Les zones sur le sol : un liseré toujours visible, pâle, et une teinte rayée quand on trace, quand la zone est
## choisie ou quand des travailleurs peuvent s'y installer. Un maillage par carré de 16 m, refait quand la zone y
## change. Dessine aussi ce que l'on trace, et les parcelles où quelqu'un peut s'installer.

const Monde := preload("res://bench/ages/monde.gd")
const Zones := preload("res://bench/ages/zones.gd")
const Age3 := preload("res://bench/ages/age3.gd")
const CARRE := 8                       # mailles
const LISERE := 0.24                   # m
const HAUT := 0.075                    # au-dessus du sol et des routes (m)
const COTES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const OTER := Color(1.0, 0.3, 0.24)
const CODE := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform float force = 0.0;
uniform float nuit = 0.0;
varying vec2 ici;
void vertex() { ici = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	float raie = smoothstep(0.30, 0.36, abs(fract((ici.x + ici.y) * 0.25) - 0.5));
	ALBEDO = COLOR.rgb * mix(1.0, 0.3, nuit * (1.0 - force));
	ALPHA = mix((0.08 + 0.08 * raie) * force, mix(0.4, 0.95, force), COLOR.a);
}
"""

var camp
var _carres := {}                      # carré → maillage
var _a_refaire := {}
var _matiere: ShaderMaterial
var _force := 0.0
var _trace: MultiMeshInstance3D        # ce que l'on trace ou efface
var _cadres := {}                      # type → contours des parcelles
var _points := {}                      # hauteurs aux points du sol affiché, gardées


func preparer(c) -> void:
	camp = c
	name = "Zones"
	var sh := Shader.new()
	sh.code = CODE
	_matiere = ShaderMaterial.new()
	_matiere.shader = sh
	_matiere.render_priority = -1       # sous les anneaux de choix
	changer(camp.village.zones.mailles.keys())


## Ces mailles ont changé de zone ; leurs voisines ont peut-être un bord de plus ou de moins.
func changer(mailles: Array) -> void:
	for c: Vector2i in mailles:
		for d: Vector2i in COTES:
			_a_refaire[_carre(c + d)] = true
		_a_refaire[_carre(c)] = true


static func _carre(c: Vector2i) -> Vector2i:
	return Vector2i(floori(float(c.x) / CARRE), floori(float(c.y) / CARRE))


## À chaque image. fort : toute la zone se voit ; type : montrer ses parcelles libres.
func montrer(fort: bool, type: String, dt: float) -> void:
	for ici in _a_refaire:
		_refaire(ici)
	_a_refaire.clear()
	_force = move_toward(_force, float(fort), dt * 5.0)
	_matiere.set_shader_parameter("force", _force)
	_matiere.set_shader_parameter("nuit", camp._night)
	for t in Age3.ZONES:
		encadrer(t, camp.village.zones.libres(t) if t == type else [])


## La hauteur du sol affiché : il n'a qu'un point tous les 2,7 m et va droit de l'un à l'autre, quand le sol calculé
## saute d'un coup au pied d'une colline ou sur une berge.
func _sol(q: Vector2) -> float:
	if camp._t3d_node == null:
		return maxf(camp.monde.sol.call(q.x, q.y), camp.WATER_Y)
	var large: float = camp._rsize * camp.CELL
	var pas: float = large / camp.T3D_RES
	var p := (q + Vector2.ONE * large * 0.5) / pas
	var a := Vector2i(p.floor())
	var t := p - p.floor()
	return maxf(lerpf(lerpf(_point(a, pas, large), _point(a + Vector2i(1, 0), pas, large), t.x),
		lerpf(_point(a + Vector2i(0, 1), pas, large), _point(a + Vector2i(1, 1), pas, large), t.x), t.y), camp.WATER_Y)


func _point(a: Vector2i, pas: float, large: float) -> float:
	if not _points.has(a):
		_points[a] = float(camp.monde.sol.call(a.x * pas - large * 0.5, a.y * pas - large * 0.5))
	return _points[a]


func _refaire(ici: Vector2i) -> void:
	var m: Dictionary = camp.village.zones.mailles
	var pts := PackedVector3Array()
	var cols := PackedColorArray()
	for y in range(ici.y * CARRE, (ici.y + 1) * CARRE):
		for x in range(ici.x * CARRE, (ici.x + 1) * CARRE):
			var c := Vector2i(x, y)
			if not m.has(c):
				continue
			var col: Color = (Age3.ZONES[m[c]].couleur as Color).srgb_to_linear()
			var o: Vector2 = camp.monde.centre(c)
			var r := Monde.PAS * 0.5
			for a in [Vector2(-r, -r), Vector2(0, -r), Vector2(-r, 0), Vector2.ZERO]:   # quatre morceaux : le sol n'est pas plat
				_plaque(pts, cols, o + a, o + a + Vector2.ONE * r, HAUT, Color(col, 0.0))
			for d: Vector2i in COTES:
				if m.get(c + d, "") == m[c]:
					continue
				var u := Vector2(d)
				var v := Vector2(u.y, u.x)
				for k: float in [-1.0, 0.0]:
					var p := o + u * r + v * r * k
					var q := o + u * (r - LISERE) + v * r * (k + 1.0)
					_plaque(pts, cols, p.min(q), p.max(q), HAUT + 0.012, Color(col, 1.0))
	if pts.is_empty():
		if _carres.has(ici):
			_carres[ici].queue_free()
			_carres.erase(ici)
		return
	var tab := []
	tab.resize(Mesh.ARRAY_MAX)
	tab[Mesh.ARRAY_VERTEX] = pts
	tab[Mesh.ARRAY_COLOR] = cols
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tab)
	me.surface_set_material(0, _matiere)
	if not _carres.has(ici):
		var mi := MeshInstance3D.new()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_carres[ici] = mi
	_carres[ici].mesh = me


func _plaque(pts: PackedVector3Array, cols: PackedColorArray, a: Vector2, b: Vector2, haut: float, col: Color) -> void:
	var l := []
	for q in [a, Vector2(b.x, a.y), Vector2(a.x, b.y), b]:
		l.append(Vector3(q.x, _sol(q) + haut, q.y))
	for k in [0, 1, 2, 1, 3, 2]:
		pts.append(l[k])
		cols.append(col)


# --- Ce que l'on trace ------------------------------------------------------------------------

func _nuee(maille: Mesh) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = maille
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


static func _voile(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	return m


## Mailles qui changeront si l'on relâche ici, et parcelles qui y tiendront. Type vide : on efface.
func projeter(mailles: Array, type: String, lots: Array) -> void:
	if _trace == null:
		if mailles.is_empty():
			return
		var q := QuadMesh.new()
		q.size = Vector2.ONE * Monde.PAS * 0.94
		q.orientation = PlaneMesh.FACE_Y
		q.material = _voile(Color.WHITE)
		_trace = _nuee(q)
	_trace.visible = not mailles.is_empty()
	if mailles.is_empty():
		return
	var mm := _trace.multimesh
	(mm.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = Color(Age3.ZONES[type].couleur if type != "" else OTER, 0.42)
	if mm.instance_count < mailles.size():
		mm.instance_count = mailles.size() * 2
	mm.visible_instance_count = mailles.size()
	for k in mailles.size():
		var p: Vector2 = camp.monde.centre(mailles[k])
		mm.set_instance_transform(k, Transform3D(Basis.IDENTITY, Vector3(p.x, _sol(p) + 0.13, p.y)))
	if type != "":
		encadrer(type, lots)


## Le contour de ces parcelles, ouvert du côté de la route.
func encadrer(type: String, lots: Array) -> void:
	if not _cadres.has(type):
		if lots.is_empty():
			return
		_cadres[type] = _nuee(_cadre(Vector2(Zones.FACE * 2 + 1, Zones.FOND[type]) * Monde.PAS - Vector2.ONE * 0.5))
	var mi: MultiMeshInstance3D = _cadres[type]
	mi.visible = not lots.is_empty()
	if mi.multimesh.instance_count < lots.size():
		mi.multimesh.instance_count = lots.size() * 2
	mi.multimesh.visible_instance_count = lots.size()
	for k in lots.size():
		var c := Zones.milieu(type, lots[k])
		mi.multimesh.set_instance_transform(k, Transform3D(Basis(Vector3.UP, lots[k].tour), Vector3(c.x, _sol(c) + 0.3, c.y)))


static func _cadre(t: Vector2) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var e := 0.16
	var a := t * 0.5
	for r in [Rect2(-a.x, -a.y, t.x, e), Rect2(-a.x, -a.y, e, t.y), Rect2(a.x - e, -a.y, e, t.y), Rect2(-a.x, a.y - e, t.x * 0.3, e), Rect2(a.x - t.x * 0.3, a.y - e, t.x * 0.3, e)]:
		for q in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			st.add_vertex(Vector3(q.x, 0.0, q.y))
	var m := _voile(Color(1.0, 0.98, 0.9, 0.85))
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(m)
	return st.commit()
