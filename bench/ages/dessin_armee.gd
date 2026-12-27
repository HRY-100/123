extends Node3D
## Les machines de siège et le repaire des pillards. Un bélier roule devant celui qui le pousse et balance sa
## poutre à chaque coup. L'enceinte du repaire penche sous les coups, tombe là où la brèche s'ouvre, et tout
## s'écroule avec la maison du chef. Lit gens.gd et repaire.gd ; n'y change rien.

const Monde := preload("res://bench/ages/monde.gd")
const Repaire := preload("res://bench/ages/repaire.gd")
const MODELE := "age_03/AGE03_"
const ROUE := "age_02/AGE02_ROUE"
const RAYON_ROUE := 0.55             # rayon du modèle
const ROUES := 0.42                  # celles du bélier (m)
const DERRIERE := 2.0                # celui qui le pousse (m)
const POUTRE := Vector3(0.0, 1.4, 0.3)
const DEMI := 11.0                   # demi-côté de la terre battue du repaire (m)
const TERRE := "res://modeles/age_03/tex_terre_battue%s.jpg"
const RUINES_S := 14.0               # ce qui est tombé s'enfonce après… (s) [PI]

var camp
var dessin
var pret := false                    # les modèles de l'Âge III sont lus
var _machines := {}                  # personne → {noeud, poutre, roues, pos, tour}
var _pieces := {}                    # n° → nœud d'un mur, d'une porte ou de la maison du chef
var _decor: Node3D                   # tentes, feu
var _sol: MeshInstance3D


func preparer(d) -> void:
	dessin = d
	camp = d.camp
	name = "Armee"


## Lus d'avance, comme les bâtiments de l'âge.
func lire_modeles() -> void:
	for m in ["BELIER", "BELIER_POUTRE", "REPAIRE_MUR", "REPAIRE_PORTE", "REPAIRE_TOUR", "REPAIRE_MAISON", "REPAIRE_TENTE", "REPAIRE_FEU"]:
		dessin._maille(MODELE + m)
	dessin._maille(ROUE)
	pret = true


func _piece(modele: String, ou: Node3D, p := Vector3.ZERO, tour := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = dessin._maille(modele)
	mi.position = p
	mi.rotation.y = tour
	ou.add_child(mi)
	return mi


# --- Machines de siège ---------------------------------------------------------------------------------

func _machine() -> Dictionary:
	var n := Node3D.new()
	add_child(n)
	_piece(MODELE + "BELIER", n)
	var o := {"noeud": n, "poutre": _piece(MODELE + "BELIER_POUTRE", n, POUTRE), "roues": [], "pos": Vector2.INF, "tour": 0.0}
	for x in [-0.9, 0.9]:
		for z in [-0.95, 0.95]:
			var r := _piece(ROUE, n, Vector3(x, ROUES, z))
			r.scale = Vector3(1.0, ROUES / RAYON_ROUE, ROUES / RAYON_ROUE)
			o.roues.append(r)
	return o


## Place la machine de cette personne et rend l'endroit d'où elle la pousse.
func pousser(p, frappe: bool) -> Vector3:
	if not _machines.has(p.n):
		_machines[p.n] = _machine()
	var o: Dictionary = _machines[p.n]
	var u := Vector2(sin(p.cap), cos(p.cap))
	if o.pos != Vector2.INF:
		o.tour += (p.pos - o.pos).dot(u) / ROUES
	o.pos = p.pos
	o.noeud.position = Vector3(p.pos.x, camp.hauteur(p.pos), p.pos.y)
	o.noeud.rotation = Vector3(-atan((camp.hauteur(p.pos + u) - camp.hauteur(p.pos - u)) * 0.5), p.cap, 0.0)
	for r in o.roues:
		r.rotation.x = o.tour
	var z := balancer(p.temps / float(camp.combat.arme(p).coup_s)) if frappe else 0.0
	o.poutre.position = POUTRE + Vector3(0.0, z * z * 0.12, z)
	var q: Vector2 = p.pos - u * DERRIERE
	return Vector3(q.x, camp.hauteur(q), q.y)


## Où en est la poutre (m vers l'avant), selon la part du temps entre deux coups : le coup porte à 1.
static func balancer(t: float) -> float:
	var f := fposmod(t, 1.0)
	if f < 0.3:
		return lerpf(0.55, 0.0, smoothstep(0.0, 0.3, f))
	if f < 0.8:
		return lerpf(0.0, -0.75, smoothstep(0.3, 0.8, f))
	return lerpf(-0.75, 0.55, pow((f - 0.8) / 0.2, 2.0))


## Celui qui la poussait n'est plus là : elle s'affaisse, ou part avec lui.
func perdre(n: int, brisee: bool) -> void:
	if not _machines.has(n):
		return
	var m: Node3D = _machines[n].noeud
	_machines.erase(n)
	if not brisee:
		m.queue_free()
		return
	var tw := m.create_tween()
	tw.tween_property(m, "rotation:z", 0.3, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_enfoncer(m, tw)


func _enfoncer(m: Node3D, tw: Tween) -> void:
	tw.tween_interval(RUINES_S)
	tw.tween_property(m, "position:y", m.position.y - 5.0, 4.0)
	tw.tween_callback(m.queue_free)


# --- Le repaire ------------------------------------------------------------------------------------------

func montrer() -> void:
	var r = camp.combat.repaire
	if not pret or not (r.debout() or r.detruit):
		return
	if _sol == null:
		_etaler(r.pos)
	if r.debout() and _decor == null:
		_monter(r)
	for n in _pieces:   # une longueur penche à mesure qu'on la frappe
		if r.pieces.has(n) and r.pieces[n].type != "maison":
			_pieces[n].rotation.x = (r.pieces[n].vie / Repaire.plein(r.pieces[n]) - 1.0) * 0.14


func _monter(r) -> void:
	for m in r.pieces.values():
		var c := Vector2i(((m.pos - r.pos) / Monde.PAS).round())
		var coin: bool = absi(c.x) == Repaire.RANG and absi(c.y) == Repaire.RANG
		var modele: String = {"maison": "REPAIRE_MAISON", "porte": "REPAIRE_PORTE"}.get(m.type, "REPAIRE_TOUR" if coin else "REPAIRE_MUR")
		var tour: float = m.tour
		if m.type != "maison" and not coin:   # le côté des pointes vers l'extérieur
			tour = atan2(float(signi(c.x)) if absi(c.x) == Repaire.RANG else 0.0, float(signi(c.y)) if absi(c.y) == Repaire.RANG else 0.0)
		_pieces[m.n] = _piece(MODELE + modele, self, _au_sol(m.pos), tour)
		_pieces[m.n].rotation_order = EULER_ORDER_YXZ
	_decor = Node3D.new()
	add_child(_decor)
	for s in [Vector2(7, 7), Vector2(7, -7), Vector2(-7, 7), Vector2(-7, -7)]:
		_piece(MODELE + "REPAIRE_TENTE", _decor, _au_sol(r.pos + s), atan2(-s.x, -s.y))
	var foyer := _piece(MODELE + "REPAIRE_FEU", _decor, _au_sol(r.pos + Vector2(r.sens) * 6.2))
	foyer.add_child(dessin._particules(26, 0.8, 1.1, 0.6, [Color(1.0, 0.62, 0.2, 0.0), Color(1.0, 0.45, 0.1, 0.8), Color(0.9, 0.18, 0.03, 0.55), Color(0.4, 0.04, 0.01, 0.0)], true))
	foyer.get_child(0).position.y = 0.2
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.56, 0.24)
	l.light_energy = 1.6
	l.omni_range = 13.0
	l.position.y = 1.2
	foyer.add_child(l)


func _au_sol(q: Vector2) -> Vector3:
	return Vector3(q.x, camp.hauteur(q), q.y)


## La longueur bascule vers l'intérieur et reste un moment à terre.
func ouvrir(n: int) -> void:
	if not _pieces.has(n):
		return
	var m: Node3D = _pieces[n]
	_pieces.erase(n)
	var tw := m.create_tween()
	tw.tween_property(m, "rotation:x", -PI * 0.47, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_enfoncer(m, tw)


## La maison du chef s'effondre dans la poussière, et l'enceinte tombe tout autour.
func ecrouler() -> void:
	if _decor == null:
		return
	var maison: int = _pieces.keys()[0]
	var chef: Node3D = _pieces[maison]
	_pieces.erase(maison)
	for n in _pieces.keys():
		ouvrir(n)
	var tw := chef.create_tween()
	tw.tween_property(chef, "scale:y", 0.12, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_enfoncer(chef, tw)
	var poudre: GPUParticles3D = dessin._particules(70, 4.0, 2.2, 5.0, [Color(0.55, 0.48, 0.38, 0.0), Color(0.55, 0.48, 0.38, 0.5), Color(0.6, 0.55, 0.47, 0.25), Color(0.65, 0.62, 0.56, 0.0)], false)
	poudre.preprocess = 0.0
	poudre.one_shot = true
	poudre.explosiveness = 0.7
	(poudre.process_material as ParticleProcessMaterial).emission_sphere_radius = 4.0
	poudre.position = chef.position
	poudre.visibility_aabb = AABB(Vector3(-14, -2, -14), Vector3(28, 22, 28))
	add_child(poudre)
	poudre.finished.connect(poudre.queue_free)
	_enfoncer(_decor, _decor.create_tween())
	_decor = null


## Terre battue sous tout le repaire, aux bords perdus dans l'herbe ; elle reste quand il est détruit.
func _etaler(milieu: Vector2) -> void:
	var n := int(DEMI + 3.0)
	var bruit := FastNoiseLite.new()
	bruit.frequency = 0.16
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	st.set_tangent(Plane(1.0, 0.0, 0.0, 1.0))
	for y in range(-n, n + 1):
		for x in range(-n, n + 1):
			var q := milieu + Vector2(x, y)
			var loin := maxf(absf(x), absf(y)) - DEMI + bruit.get_noise_2dv(q) * 1.6
			var clair := 0.92 + bruit.get_noise_2d(q.x + 90.0, q.y) * 0.3
			st.set_color(Color(clair, clair, clair, 1.0 - smoothstep(-0.6, 1.4, loin)))
			st.set_uv(Vector2(x, y) / 4.0)
			st.add_vertex(Vector3(x, camp.monde.sol.call(q.x, q.y) + 0.05, y))
	var l := 2 * n + 1
	for y in l - 1:
		for x in l - 1:
			var i := y * l + x
			for k in [i, i + 1, i + l, i + 1, i + l + 1, i + l]:
				st.add_index(k)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	m.albedo_texture = load(TERRE % "")
	m.normal_enabled = true
	m.normal_texture = load(TERRE % "_normal")
	m.render_priority = -1       # sous les anneaux de choix
	st.set_material(m)
	_sol = MeshInstance3D.new()
	_sol.mesh = st.commit()
	_sol.position = Vector3(milieu.x, 0.0, milieu.y)
	_sol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sol)
