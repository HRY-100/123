extends Node3D
## Ce que l'Âge VI met en mouvement : les voies ferrées sur le sol, le train et ses wagons, les camions, les molettes de
## la mine et le balancier du puits. Rien que du dessin : les règles sont dans vapeur.gd et cite.gd.

const Corps := preload("res://bench/ages/corps.gd")
const Chemins := preload("res://bench/ages/dessin_routes.gd")
const Age6 := preload("res://bench/ages/age6.gd")
const VOIE := "age_06/AGE06_VOIE"
const HEURTOIR := "age_06/AGE06_HEURTOIR"
const PETROLE := "age_06/AGE06_PETROLE"
const CHARGE := "age_06/AGE06_CHARGE_PETROLE"
const CAMION := "age_06/AGE06_CAMION"
const CAMION_ROUE := "age_06/AGE06_CAMION_ROUE"
const ESSIEUX := [1.45, -1.35]         # du camion, d'avant en arrière
const R_CAMION := 0.48
const SIEGE := Vector3(-0.3, 1.1, 0.3)   # là où s'assoit qui conduit : les pieds de son corps debout
## Modèle, milieu à tant de mètres derrière la tête du train, demi-écart des essieux qui le portent sur la voie.
const RAME := [["age_06/AGE06_LOCOMOTIVE", 3.8, 2.2], ["age_06/AGE06_TENDER", 9.95, 1.2], ["age_06/AGE06_VOITURE", 15.95, 2.4], ["age_06/AGE06_WAGON", 23.45, 2.4]]
const MOTRICE := "age_06/AGE06_LOCO_ROUE"
const BIELLE := "age_06/AGE06_LOCO_BIELLE"
const MOTRICES := [-0.2, -2.1]         # essieux moteurs de la locomotive
const RAIL := 0.34                     # dessus du rail
const R_MOTRICE := 0.82
const MANIVELLE := 0.3
const CHEMINEE := Vector3(0.0, 4.35, 3.2)
const CABINE := Vector3(0.45, 1.75, -2.35)
const MOLETTE := "age_06/AGE06_MOLETTE"
const MOLETTES := [Vector3(-3.0, 12.98, -2.7), Vector3(-2.2, 12.98, -2.7)]
const BALANCIER := "age_06/AGE06_BALANCIER"
const PIVOT := Vector3(1.35, 3.64, -1.7)
const TRONCON := 20                    # longueurs de voie dans un même maillage
const VISIBLE := 700.0                 # m : au-delà, on ne verrait plus les rails
const LARGE := 1.75                    # m sans herbe de part et d'autre
const TRAVERSE := 1.3                  # m du milieu de la voie au bord de son ballast
const VAPEUR := [Color(0.35, 0.34, 0.34, 0.75), Color(0.62, 0.61, 0.6, 0.7), Color(0.85, 0.85, 0.85, 0.4), Color(0.95, 0.95, 0.95, 0.0)]

var dessin                             # dessin.gd
var camp
var _voies := {}                       # gare → {noeud, pts, hauts : hauteur du sol à chaque point}
var _trains := {}                      # convoi → {rame, roues, bielle, fumee, tour, s, chauffeur}
var _camions := {}                     # convoi → {noeud, roues, tour, cap, pos, chauffeur}
var _t := 0.0


func preparer(d) -> void:
	dessin = d
	camp = d.camp
	name = "Vapeur"
	for n in camp.village.vapeur.voies:
		poser(n)


static func modeles() -> Array:
	return [VOIE, HEURTOIR, PETROLE, CHARGE, CAMION, CAMION_ROUE, MOTRICE, BIELLE, MOLETTE, BALANCIER] + RAME.map(func(r): return r[0])


# --- Les voies ------------------------------------------------------------------------------------------------

## La voie de cette gare vient d'être tracée.
func poser(n: int) -> void:
	oter(n)
	var pts: PackedVector2Array = camp.village.vapeur.voies[n].pts
	var noeud := Node3D.new()
	add_child(noeud)
	_voies[n] = {"noeud": noeud, "pts": pts, "hauts": _niveler(n, pts)}
	for de in range(0, pts.size() - 1, TRONCON):
		var nb := mini(TRONCON, pts.size() - 1 - de)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = dessin._maille(VOIE)
		mm.instance_count = nb
		var coin := _point(n, de)
		for k in nb:
			var a := _point(n, de + k)
			var b := _point(n, de + k + 1)
			mm.set_instance_transform(k, Transform3D(_droit(b - a, a.distance_to(b) / 2.0), (a + b) * 0.5 - coin))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.position = coin
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = VISIBLE
		mi.visibility_range_end_margin = 30.0
		noeud.add_child(mi)
	if not camp.village.vapeur.voies[n].boucle:   # la voie finit à la gare
		var bout := MeshInstance3D.new()
		bout.mesh = dessin._maille(HEURTOIR)
		bout.transform = Transform3D(_droit(_point(n, 1) - _point(n, 0)), _point(n, 0))
		noeud.add_child(bout)
	for p in pts:
		dessin.tondre(p, Vector2.ONE * LARGE)


func oter(n: int) -> void:
	if _voies.has(n):
		_voies[n].noeud.queue_free()
		for p in _voies[n].pts:        # l'herbe repousse là où elle passait
			dessin.tondre(p, Vector2.ONE * LARGE)
		_voies.erase(n)


## Hauteurs de la voie : celles du sol, adoucies ; à plat dans la gare. En travers d'une pente, le côté le plus haut.
func _niveler(n: int, pts: PackedVector2Array) -> PackedFloat32Array:
	var b: Dictionary = camp.village.batiments.get(n, {})
	var sol := PackedFloat32Array()
	for k in pts.size():
		var p := pts[k]
		var d: Vector2 = (p - b.get("pos", Vector2.INF)).abs()
		if maxf(d.x, d.y) < Age6.BATS.gare.demi + 1.0:
			sol.append(camp.hauteur(b.pos) + 0.06)
			continue
		var travers := (pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]).orthogonal().normalized() * TRAVERSE
		sol.append(maxf(camp.hauteur(p), maxf(camp.hauteur(p + travers), camp.hauteur(p - travers))))
	var out := PackedFloat32Array()
	for k in pts.size():
		var h := 0.0
		for i in range(k - 2, k + 3):
			h += sol[clampi(i, 0, pts.size() - 1)]
		out.append(maxf(h / 5.0, sol[k] - 0.08))
	return out


func _point(n: int, k: int) -> Vector3:
	var p: Vector2 = _voies[n].pts[k]
	return Vector3(p.x, _voies[n].hauts[k], p.y)


## La place sur la voie, à s m de son début ; INF au-delà de ses bouts.
func _sur_la_voie(n: int, s: float) -> Vector3:
	if s < 0.0 or s >= camp.village.vapeur.long(n):
		return Vector3.INF
	var k := int(s / 2.0)
	return _point(n, k).lerp(_point(n, k + 1), s / 2.0 - k)


## Tourné vers là, sans pencher sur le côté.
static func _droit(vers: Vector3, long := 1.0) -> Basis:
	var z := vers.normalized()
	var x := Vector3.UP.cross(z).normalized()
	return Basis(x, z.cross(x), z * long)


## Points du sol sans herbe dans ce carré de prairie, comme dans dessin_routes.gd.
func sans_herbe(coin: Vector2, cote: float) -> Dictionary:
	var out := {}
	var r := Rect2(coin, Vector2.ONE * cote)
	for n in _voies:
		var pts: PackedVector2Array = _voies[n].pts
		for k in pts.size() - 1:
			if not r.grow(4.0).has_point(pts[k]):
				continue
			var a := ((pts[k].min(pts[k + 1]) - Vector2.ONE * LARGE) * Chemins.FIN).floor()
			var b := ((pts[k].max(pts[k + 1]) + Vector2.ONE * LARGE) * Chemins.FIN).floor()
			for y in range(int(a.y), int(b.y) + 1):
				for x in range(int(a.x), int(b.x) + 1):
					var q := (Vector2(x, y) + Vector2.ONE * 0.5) / Chemins.FIN
					if q.distance_to(Geometry2D.get_closest_point_to_segment(q, pts[k], pts[k + 1])) < LARGE:
						out[Vector2i(x, y)] = true
	return out


# --- La mine et le puits ----------------------------------------------------------------------------------------

## Les pièces qui bougent, posées avec le bâtiment.
func garnir(b: Dictionary, v: Dictionary) -> void:
	v["pieces"] = []
	for p in MOLETTES if b.type == "mine" else [PIVOT]:
		var mi := MeshInstance3D.new()
		mi.mesh = dessin._maille(MOLETTE if b.type == "mine" else BALANCIER)
		mi.position = p
		v.noeud.add_child(mi)
		v.pieces.append(mi)


## La cage monte et descend, les deux molettes en sens contraires ; la poutre du puits bascule.
func _animer(b: Dictionary, dt: float) -> void:
	var v: Dictionary = dessin._batis.get(b.n, {})
	if v.get("pieces", []).is_empty() or camp.gens.occupes(b.n, "fabriquer") == 0:
		return
	if b.type == "mine":
		var w := clampf(sin(_t * 0.45 + b.n) * 2.2, -1.0, 1.0) * 5.0 * dt
		v.pieces[0].rotation.x += w
		v.pieces[1].rotation.x -= w
	else:
		v.pieces[0].rotation.z = sin(_t * 1.5 + b.n) * 0.2


# --- À chaque image -----------------------------------------------------------------------------------------------

func montrer(dt: float) -> void:
	_t += dt
	var la := {}
	for c in camp.village.convois():
		la[c.n] = true
		match c.get("genre", ""):
			"train": _train(c, dt)
			"camion": _camion(c, dt)
	for l in [_trains, _camions]:
		for n in l.keys():
			if not la.has(n):
				for x in l[n].noeuds:
					x.queue_free()
				l.erase(n)
	for type in ["mine", "puits"]:
		for b in camp.village.actifs(type):
			_animer(b, dt)


func _piece(nom: String, chez: Node, ou := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = dessin._maille(nom)
	mi.position = ou
	chez.add_child(mi)
	return mi


func _train(c: Dictionary, dt: float) -> void:
	if not _voies.has(c.m):
		return
	if not _trains.has(c.n):
		var rame: Array = RAME.map(func(r): return _piece(r[0], self))
		var o := {"noeuds": rame, "roues": MOTRICES.map(func(z): return _piece(MOTRICE, rame[0], Vector3(0.0, RAIL + R_MOTRICE, z))), "tour": 0.0, "s": c.s}
		o["bielle"] = _piece(BIELLE, rame[0])
		o["fumee"] = dessin._particules(60, 4.5, 1.6, 1.3, VAPEUR, false)
		o.fumee.position = CHEMINEE
		o.fumee.preprocess = 0.0
		o.fumee.visibility_aabb = AABB(Vector3(-30, -4, -30), Vector3(60, 24, 60))
		rame[0].add_child(o.fumee)
		var f := Corps.Figure.new(c.n % 2 == 1, c.n + 60, camp.village.age)
		f.position = CABINE
		f.en_voiture()
		rame[0].add_child(f)
		o["chauffeur"] = f
		_trains[c.n] = o
	var t: Dictionary = _trains[c.n]
	var fait: float = c.s - t.s
	t.s = c.s
	t.tour += fait / R_MOTRICE if absf(fait) < 20.0 else 0.0
	for k in RAME.size():
		var a := _sur_la_voie(c.m, c.s - RAME[k][1] + RAME[k][2]) if c.etat != "loin" else Vector3.INF
		var b := _sur_la_voie(c.m, c.s - RAME[k][1] - RAME[k][2]) if c.etat != "loin" else Vector3.INF
		t.noeuds[k].visible = a.is_finite() and b.is_finite()
		if t.noeuds[k].visible:
			t.noeuds[k].transform = Transform3D(_droit(a - b), (a + b) * 0.5)
	for r in t.roues:
		r.rotation.x = t.tour
	t.bielle.position = Vector3(0.0, RAIL + R_MOTRICE + MANIVELLE * cos(t.tour), (MOTRICES[0] + MOTRICES[1]) * 0.5 + MANIVELLE * sin(t.tour))
	t.fumee.emitting = t.noeuds[0].visible
	t.fumee.amount_ratio = 1.0 if c.vitesse > 0.5 else 0.3
	t.chauffeur.poser("parler", _t, 0.0, dt)


func _camion(c: Dictionary, dt: float) -> void:
	if not _camions.has(c.n):
		var corps := _piece(CAMION, self)
		var o := {"noeuds": [corps], "roues": ESSIEUX.map(func(z): return _piece(CAMION_ROUE, corps, Vector3(0.0, R_CAMION, z))), "tour": 0.0, "cap": c.cap, "pos": c.pos}
		var f := Corps.Figure.new(c.n % 2 == 0, c.n + 50, camp.village.age)
		f.position = SIEGE
		f.en_voiture()
		corps.add_child(f)
		o["chauffeur"] = f
		_camions[c.n] = o
	var v: Dictionary = _camions[c.n]
	var n: Node3D = v.noeuds[0]
	n.visible = c.etat != "loin"
	var avance: float = v.pos.distance_to(c.pos)
	v.pos = c.pos
	v.tour += avance / R_CAMION if avance < 20.0 else 0.0
	var vire := wrapf(c.cap - v.cap, -PI, PI)
	v.cap = lerp_angle(v.cap, c.cap, 1.0 - exp(-5.0 * dt))
	var u := Vector2(sin(v.cap), cos(v.cap))
	var hauts: Array = ESSIEUX.map(func(z): return camp.hauteur(c.pos + u * z))
	n.position = Vector3(c.pos.x, (hauts[0] + hauts[1]) * 0.5, c.pos.y)
	n.rotation = Vector3(-atan((hauts[0] - hauts[1]) / (ESSIEUX[0] - ESSIEUX[1])), v.cap, 0.0)
	for k in 2:
		v.roues[k].rotation = Vector3(v.tour, clampf(vire, -0.5, 0.5) if k == 0 else 0.0, 0.0)
	v.chauffeur.poser("conduire", _t, 0.0, dt)
