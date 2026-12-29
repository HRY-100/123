extends Node3D
## Les équipes de la ville et ce qui les appelle : la pompe, l'ambulance et le tombereau, leur cheval et qui les mène ;
## la maison qui brûle, le jet d'eau, le malade, le voleur ; les ordures devant les portes. Rien que du dessin : les
## règles sont dans equipes.gd.

const Corps := preload("res://bench/ages/corps.gd")
const Age6 := preload("res://bench/ages/age6.gd")
const Equipes := preload("res://bench/ages/equipes.gd")
## Voiture → son modèle, ses roues [modèle, rayon, essieu : m vers l'avant], et là où sont les pieds de qui la mène.
const VOITURES := {
	"pompe": {"modele": "age_06/AGE06_POMPE", "roues": [["age_06/AGE06_ROUE_045", 0.45, 0.95], ["age_06/AGE06_ROUE_062", 0.62, -0.95]], "siege": Vector3(0.0, 1.12, 1.27)},
	"ambulance": {"modele": "age_06/AGE06_AMBULANCE", "roues": [["age_06/AGE06_ROUE_045", 0.45, 0.95], ["age_06/AGE06_ROUE_058", 0.58, -1.0]], "siege": Vector3(0.0, 1.03, 0.93)},
	"tombereau": {"modele": "age_06/AGE06_TOMBEREAU", "roues": [["age_06/AGE06_ROUE_070", 0.7, -0.35]], "siege": Vector3(0.0, 0.9, 1.25)},
}
const CHARGE := "age_06/AGE06_CHARGE_ORDURES"
const FOND := Vector3(0.0, 0.92, -0.33)   # la charge, dans la caisse vide du tombereau
const COMBLE := 0.5                    # m dont elle monte, plein
const ORDURES := "age_06/AGE06_ORDURES"
const LOIN := 6.0                      # m entre celui qui va devant et sa voiture : le cheval tient entre les deux
const CHEVAL := 2.45                   # m devant la voiture
const TAILLE := 1.16
const MONTER_S := 0.9                  # s pour monter sur le siège, ou en descendre
const CHEZ_EUX := 3.0                  # m : à sa place devant son bâtiment, la voiture est remisée
const JOUR_1 := 1.0                    # jours d'ordures à partir desquels on les voit
const PAS := 1.0                       # s entre deux regards aux portes
const VUES := 300.0                    # m : au-delà, on ne verrait plus un tas d'ordures
const BRAISE := [Color(1.0, 0.75, 0.3, 0.0), Color(1.0, 0.5, 0.12, 0.85), Color(0.95, 0.2, 0.03, 0.6), Color(0.35, 0.04, 0.01, 0.0)]
const SUIE := [Color(0.12, 0.1, 0.09, 0.0), Color(0.1, 0.09, 0.09, 0.75), Color(0.18, 0.17, 0.17, 0.5), Color(0.3, 0.3, 0.3, 0.0)]
const EAU := [Color(0.85, 0.93, 1.0, 0.9), Color(0.8, 0.9, 1.0, 0.75), Color(0.85, 0.92, 1.0, 0.45), Color(0.95, 0.97, 1.0, 0.0)]

var dessin                             # dessin.gd
var camp
var _voitures := {}                    # personne → {noeud, roues, cheval, charge, pos, tour, monte : 0 à pied, 1 sur le siège}
var _jets := {}                        # pompier → son jet d'eau
var _feux := {}                        # incident → {noeud, flammes, fumee, lueur}
var _gens := {}                        # incident → le malade ou le voleur
var _tas: MultiMeshInstance3D
var _depuis := 0.0
var _t := 0.0


func preparer(d) -> void:
	dessin = d
	camp = d.camp
	name = "Equipes"


static func modeles() -> Array:
	return [CHARGE, ORDURES] + VOITURES.values().reduce(func(l, v): return l + [v.modele] + v.roues.map(func(r): return r[0]), [])


# --- Une personne ---------------------------------------------------------------------------------------------

## Là où on la voit : sur le siège de sa voiture, ou à pied.
func ou(p) -> Vector2:
	if not _voitures.has(p.n) or not dessin._figures.has(p.n):
		return p.pos
	var f: Node3D = dessin._figures[p.n]
	return Vector2(f.position.x, f.position.z)


func en_voiture(p) -> bool:
	return _voitures.has(p.n) and _voitures[p.n].monte > 0.5


## Ce qu'elle tient et ce qu'elle fait : [outil, geste].
func geste(p) -> Array:
	var la: bool = p.etat == "travail" and p.vitesse <= 0.4
	match p.equipe:
		"police": return ["baton", "parler" if la and p.ordre.get("type", "") == "secourir" else ""]
		"pompiers": return ["lance_eau", "arroser"] if la and p.ordre.get("type", "") == "secourir" else ["", ""]
		"hopital": return ["", "cueillir" if la and p.ordre.get("type", "") == "secourir" else ""]
		"eboueurs": return ["pelle", "pic" if la and p.ordre.get("type", "") == "tournee" else ""]
	return ["", ""]


## La voiture suit celui qui la mène ; à l'arrêt, il en descend. Rend vrai s'il est sur le siège, ou s'il y monte.
func mener(p, f: Node3D, dt: float) -> bool:
	var genre: String = Age6.EQUIPES[p.equipe].voiture
	if genre == "":
		return false
	var b: Dictionary = camp.village.batiments.get(p.depart, {})
	var remise: bool = not b.is_empty() and p.vitesse <= 0.4 and p.etat != "travail" and p.garde == Vector2.INF and p.pos.distance_to(camp.village.equipes.poste(p)) < CHEZ_EUX
	if not _voitures.has(p.n):
		if remise or b.is_empty():
			return false
		_voitures[p.n] = _atteler(genre, p.n, b.pos)
	var o: Dictionary = _voitures[p.n]
	var roule: bool = p.vitesse > 0.4
	var avant: Vector2 = o.pos
	if remise:   # elle rentre sous la porte, puis on ne la voit plus
		o.pos = o.pos.move_toward(b.pos, dt * 4.0)
		if o.pos.distance_to(b.pos) < 1.5:
			_retirer(p.n)
			return false
	else:
		var d: Vector2 = p.pos - o.pos
		if d.length() > 40.0:          # posée ailleurs
			o.pos = p.pos - Vector2(sin(p.cap), cos(p.cap)) * LOIN
			o.trace.clear()
		_suivre(o, p.pos)
	var avance: float = avant.distance_to(o.pos)
	var devant: Vector2 = p.pos
	for q: Vector2 in o.trace:
		if q.distance_to(o.pos) > CHEVAL:
			devant = q
			break
	var vers: Vector2 = (b.pos if remise else devant) - o.pos
	if vers.length() > 0.5 and (avance > 0.0005 or not o.pose):
		o.cap = lerp_angle(o.cap, atan2(vers.x, vers.y), 1.0 if not o.pose else 1.0 - exp(-6.0 * dt))
	o.pose = true
	var u := Vector2(sin(o.cap), cos(o.cap))
	var h: float = camp.hauteur(o.pos)
	o.noeud.position = Vector3(o.pos.x, h, o.pos.y)
	o.noeud.rotation = Vector3(-atan((camp.hauteur(o.pos + u) - camp.hauteur(o.pos - u)) * 0.5), o.cap, 0.0)
	o.tour += avance
	for k in o.roues.size():
		o.roues[k].rotation.x = o.tour / float(VOITURES[genre].roues[k][1])
	if o.charge:
		o.charge.visible = p.bord > 1.0
		o.charge.position.y = FOND.y + COMBLE * clampf(p.bord / Age6.TOMBEREAU, 0.0, 1.0)
	if dt > 0.0:
		o.cheval.poser(_t, avance / dt if avance < 5.0 else 0.0, avance < 0.0005, false, dt)
	o.monte = move_toward(o.monte, 1.0 if roule else 0.0, dt / MONTER_S)
	if o.monte <= 0.0:
		return false
	var siege: Vector3 = o.noeud.transform * (VOITURES[genre].siege as Vector3)
	var a_terre := Vector3(p.pos.x, camp.hauteur(p.pos), p.pos.y)
	f.position = a_terre.lerp(siege, smoothstep(0.0, 1.0, o.monte))
	f.rotation.y = o.cap
	return true


## Elle passe là où il est passé, sans couper par les maisons, et s'arrête à LOIN mètres de lui.
func _suivre(o: Dictionary, q: Vector2) -> void:
	var l: Array = o.trace
	if (l[-1] if not l.is_empty() else o.pos).distance_to(q) > 0.4:
		l.append(q)
	var long := 0.0
	var ici: Vector2 = o.pos
	for x: Vector2 in l + [q]:
		long += ici.distance_to(x)
		ici = x
	var reste := long - LOIN
	while reste > 0.0:
		var x: Vector2 = l[0] if not l.is_empty() else q
		var d: float = o.pos.distance_to(x)
		o.pos = o.pos.move_toward(x, reste)
		reste -= d
		if reste >= 0.0:
			if l.is_empty():
				return
			l.pop_front()


func _atteler(genre: String, n: int, pos: Vector2) -> Dictionary:
	var v: Dictionary = VOITURES[genre]
	var caisse := _piece(v.modele, self)
	var cheval := Corps.Cerf.new("trait", true, n)
	cheval.position.z = CHEVAL
	cheval.sk.scale = Vector3.ONE * TAILLE
	caisse.add_child(cheval)
	return {"noeud": caisse, "roues": v.roues.map(func(r): return _piece(r[0], caisse, Vector3(0.0, r[1], r[2]))), "cheval": cheval,
		"charge": _piece(CHARGE, caisse, FOND) if genre == "tombereau" else null, "pos": pos, "trace": [], "cap": 0.0, "tour": 0.0, "monte": 0.0, "pose": false}


func _piece(modele: String, dans: Node3D, ici := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = dessin._maille(modele)
	mi.position = ici
	dans.add_child(mi)
	return mi


func _retirer(n: int) -> void:
	_voitures[n].noeud.queue_free()
	_voitures.erase(n)


## Le jet : il part de la lance et retombe sur le feu.
func arroser(p, f: Node3D, oui: bool) -> void:
	if not _jets.has(p.n):
		if not oui:
			return
		var g: GPUParticles3D = dessin._particules(70, 1.0, 9.5, 0.34, EAU, false)
		var pm := g.process_material as ParticleProcessMaterial
		pm.direction = Vector3(0.0, 0.62, 1.0)
		pm.spread = 2.5
		pm.gravity = Vector3(0.0, -9.0, 0.0)
		pm.emission_sphere_radius = 0.03
		g.preprocess = 0.0
		g.visibility_aabb = AABB(Vector3(-3, -3, -1), Vector3(6, 8, 14))
		add_child(g)
		_jets[p.n] = g
	var g: GPUParticles3D = _jets[p.n]
	g.emitting = oui
	g.global_transform = f.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.05, 1.62, 0.95))


# --- Ce qui arrive en ville -------------------------------------------------------------------------------------

func montrer(dt: float) -> void:
	_t += dt
	var e = camp.village.equipes
	for n in _voitures.keys() + _jets.keys():
		if camp.gens.personne(n) == null:
			if _voitures.has(n):
				_retirer(n)
			if _jets.has(n):
				_jets[n].queue_free()
				_jets.erase(n)
	var la := {}
	for i in e.incidents:
		if not camp.village.batiments.has(i.b):
			continue
		la[i.n] = true
		if i.genre == "incendie":
			_bruler(i, camp.village.batiments[i.b])
		else:
			_quelqu_un(i, dt)
	for n in _feux.keys():
		if not la.has(n):
			_feux[n].noeud.queue_free()
			_feux.erase(n)
	for n in _gens.keys():
		if not la.has(n):
			_gens[n].queue_free()
			_gens.erase(n)
	_depuis -= dt
	if _depuis <= 0.0:
		_depuis = PAS
		_montrer_les_ordures()


## Des flammes aux fenêtres, d'une puis de toutes, et la fumée sur le toit.
func _bruler(i: Dictionary, b: Dictionary) -> void:
	if not _feux.has(i.n):
		var info: Dictionary = camp.village.infos(b)
		var c := Vector2(info.get("front", info.demi), info.demi)
		var haut: float = minf(float(info.haut), 16.0)
		var n := Node3D.new()
		n.position = Vector3(b.pos.x, camp.hauteur(b.pos), b.pos.y)
		n.rotation.y = b.tour
		add_child(n)
		var l := []
		for q in [Vector3(-0.45, 0.3, 1.0), Vector3(0.4, 0.55, 1.0), Vector3(0.0, 0.8, 0.9), Vector3(0.1, 0.95, 0.0)]:
			var g: GPUParticles3D = dessin._particules(30, 0.9, 1.9, 1.5, BRAISE, true)
			(g.process_material as ParticleProcessMaterial).emission_sphere_radius = 0.7
			g.position = Vector3(q.x * c.x, q.y * haut, q.z * c.y)
			n.add_child(g)
			l.append(g)
		var fumee: GPUParticles3D = dessin._particules(46, 6.0, 2.2, 3.2, SUIE, false)
		(fumee.process_material as ParticleProcessMaterial).emission_sphere_radius = c.x * 0.5
		fumee.position.y = haut * 0.9
		fumee.visibility_aabb = AABB(Vector3(-12, -2, -12), Vector3(24, 34, 24))
		n.add_child(fumee)
		var lueur := OmniLight3D.new()
		lueur.light_color = Color(1.0, 0.5, 0.18)
		lueur.omni_range = 16.0
		lueur.position = Vector3(0.0, haut * 0.5, c.y + 2.5)
		n.add_child(lueur)
		_feux[i.n] = {"noeud": n, "flammes": l, "fumee": fumee, "lueur": lueur}
	var f: Dictionary = _feux[i.n]
	for k in f.flammes.size():
		f.flammes[k].emitting = i.feu > [0.0, 0.3, 0.5, 0.7][k]
	f.fumee.amount_ratio = clampf(0.35 + i.feu, 0.0, 1.0)
	f.lueur.light_energy = (1.0 + 3.0 * i.feu) * (1.0 + 0.2 * sin(_t * 13.0) + 0.12 * sin(_t * 19.7))


## Le malade, à terre devant sa porte ; le voleur, un sac dans les bras.
func _quelqu_un(i: Dictionary, dt: float) -> void:
	var malade: bool = i.genre == "malaise"
	if not _gens.has(i.n):
		var b: Dictionary = camp.village.batiments[i.b]
		var f := Corps.Figure.new(malade and i.n % 2 == 0, i.n * 5 + 2, camp.village.age, false, "citadin" if malade else "")
		var q: Vector2 = i.pos + Vector2(cos(b.tour), -sin(b.tour)) * (1.3 if malade else -0.4) + Vector2(sin(b.tour), cos(b.tour)) * (0.5 if malade else 0.2)
		f.position = Vector3(q.x, camp.hauteur(q), q.y)
		f.rotation.y = b.tour + (PI * 0.5 if malade else 0.0)
		add_child(f)
		if malade:
			f.coucher()
		else:
			f.porter("grain")
		_gens[i.n] = f
	if not malade and dt > 0.0:
		_gens[i.n].poser("", _t, 0.0, dt)


## Un tas devant chaque porte que les éboueurs oublient, plus gros de jour en jour.
func _montrer_les_ordures() -> void:
	var l: Array = camp.village.batiments.values().filter(func(b): return b.get("ordures", 0.0) > 0.0 and Equipes.jours(b) >= JOUR_1) if camp.village.age > 5 else []
	if _tas == null:
		if l.is_empty():
			return
		_tas = MultiMeshInstance3D.new()
		_tas.multimesh = MultiMesh.new()
		_tas.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		_tas.multimesh.mesh = dessin._maille(ORDURES)
		_tas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_tas)
	var mm := _tas.multimesh
	if mm.instance_count < l.size():
		mm.instance_count = l.size() + 16
	mm.visible_instance_count = l.size()
	for k in l.size():
		mm.set_instance_transform(k, place_des_ordures(l[k]))


## Contre la façade, à côté de la porte.
func place_des_ordures(b: Dictionary) -> Transform3D:
	var info: Dictionary = camp.village.infos(b)
	var u := Vector2(sin(b.tour), cos(b.tour))
	var q: Vector2 = b.pos + u * (float(info.demi) + 0.45) + Vector2(u.y, -u.x) * float(info.get("front", info.demi)) * 0.62
	var t := clampf(0.6 + 0.16 * Equipes.jours(b), 0.7, 1.35)
	return Transform3D(Basis(Vector3.UP, b.tour).scaled(Vector3(t, t, t)), Vector3(q.x, camp.hauteur(q), q.y))
