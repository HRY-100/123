extends Node3D
## Les machines de siège et le repaire des pillards. Un bélier roule devant celui qui le pousse et balance sa
## poutre à chaque coup ; une bombarde recule et fume quand elle tire, un canon recule tout entier sur ses roues ; les
## armes à feu laissent leur fumée. L'enceinte du repaire penche sous les coups, tombe là où la brèche s'ouvre, et tout
## s'écroule avec la maison du chef. Lit gens.gd et repaire.gd ; n'y change rien.

const Monde := preload("res://bench/ages/monde.gd")
const Repaire := preload("res://bench/ages/repaire.gd")
const Combat := preload("res://bench/ages/combat.gd")
const MODELE := "age_03/AGE03_"
const ROUE := "age_02/AGE02_ROUE"
const RAYON_ROUE := 0.55             # rayon du modèle
const ROUES := 0.42                  # celles du bélier (m)
const DERRIERE := 2.0                # celui qui le pousse (m)
const POUTRE := Vector3(0.0, 1.4, 0.3)
const BOMBARDE := "age_04/AGE04_BOMBARDE"
const FORT := "age_04/AGE04_FORT_"   # le repaire, rebâti en pierre
const ROUES_B := 0.62                # celles de la bombarde, et leur essieu
const ESSIEU_B := 0.25
const DERRIERE_B := 2.7
const TUBE := Vector3(0.0, 1.1, 0.2)
const RECUL := 0.45                  # m
const BOUCHE := 2.4                  # bout du tube, devant le milieu (m)
const CANON := "age_05/AGE05_CANON"
const BASTIONS := "age_05/AGE05_FORT_"    # le repaire de l'Âge V
const CANON_ACIER := "age_06/AGE06_CANON"    # celui de la ville à l'Âge VI ; les pillards gardent le leur
const RETRANCHE := "age_06/AGE06_FORT_"      # leur fort de l'Âge VI : rondins, terre et tôle
const ROUES_C := 0.68                # celles du canon, et leur essieu
const ESSIEU_C := 0.1
const TUBE_C := Vector3(0.0, 0.98, 0.12)
const DERRIERE_C := 2.3
const RECUL_C := 0.9
const BOUCHE_C := 2.1
const LEVE := 0.13                   # la flèche, soulevée pour avancer
const FUMEES := 24                   # coups de feu fumant en même temps, au plus
const FUMEE := [Color(0.82, 0.8, 0.76, 0.0), Color(0.8, 0.78, 0.74, 0.65), Color(0.72, 0.71, 0.69, 0.35), Color(0.7, 0.7, 0.7, 0.0)]
const POUSSIERE := [Color(0.55, 0.48, 0.38, 0.0), Color(0.55, 0.48, 0.38, 0.5), Color(0.6, 0.55, 0.47, 0.25), Color(0.65, 0.62, 0.56, 0.0)]
const DEMI := 11.0                   # demi-côté de la terre battue du repaire (m)
const TERRE := "res://modeles/commun/tex_terre_battue%s.jpg"
const RUINES_S := 14.0               # ce qui est tombé s'enfonce après… (s) [PI]

var camp
var dessin
var pret := false                    # les modèles de l'Âge III sont lus
var _machines := {}                  # personne, ou − pillard → {noeud, poutre, roues, pos, tour}
var _coups := 0                      # coups de feu qui fument encore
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
	if camp.village.age >= 4:
		for m in [BOMBARDE, BOMBARDE + "_TUBE", FORT + "MUR", FORT + "PORTE", FORT + "TOUR", FORT + "DONJON"]:
			dessin._maille(m)
	if camp.village.age >= 5:
		for m in [CANON, CANON + "_TUBE", CANON + "_ROUE", BASTIONS + "MUR", BASTIONS + "PORTE", BASTIONS + "TOUR", BASTIONS + "DONJON"]:
			dessin._maille(m)
	if camp.village.age >= 6:
		for m in [CANON_ACIER, CANON_ACIER + "_TUBE", CANON_ACIER + "_ROUE", RETRANCHE + "MUR", RETRANCHE + "PORTE", RETRANCHE + "TOUR", RETRANCHE + "DONJON"]:
			dessin._maille(m)
	pret = true


## À l'âge suivant, les machines de la ville se refont sur le nouveau modèle.
func changer_d_age() -> void:
	for n in _machines:
		_machines[n].noeud.queue_free()
	_machines.clear()


func _piece(modele: String, ou: Node3D, p := Vector3.ZERO, tour := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = dessin._maille(modele)
	mi.position = p
	mi.rotation.y = tour
	ou.add_child(mi)
	return mi


# --- Machines de siège ---------------------------------------------------------------------------------

func _machine(arme: String, a_nous := true) -> Dictionary:
	var n := Node3D.new()
	add_child(n)
	if arme == "bombarde":
		return _bombarde(n)
	if arme == "canon":
		return _canon(n, CANON_ACIER if a_nous and camp.village.age > 5 else CANON)
	_piece(MODELE + "BELIER", n)
	var o := {"noeud": n, "poutre": _piece(MODELE + "BELIER_POUTRE", n, POUTRE), "roues": [], "pos": Vector2.INF, "tour": 0.0}
	for x in [-0.9, 0.9]:
		for z in [-0.95, 0.95]:
			var r := _piece(ROUE, n, Vector3(x, ROUES, z))
			r.scale = Vector3(1.0, ROUES / RAYON_ROUE, ROUES / RAYON_ROUE)
			o.roues.append(r)
	return o


## Une bombarde : l'affût, le tube, ses deux roues.
func _bombarde(n: Node3D) -> Dictionary:
	_piece(BOMBARDE, n)
	var o := {"noeud": n, "tube": _piece(BOMBARDE + "_TUBE", n, TUBE), "roues": [], "pos": Vector2.INF, "tour": 0.0, "recul": 0.0, "bouche": Vector2(BOUCHE, 1.35)}
	for x in [-0.78, 0.78]:
		var r := _piece(ROUE, n, Vector3(x, ROUES_B, ESSIEU_B))
		r.scale = Vector3(1.3, ROUES_B / RAYON_ROUE, ROUES_B / RAYON_ROUE)
		o.roues.append(r)
	return o


## Un canon de campagne : l'affût et son tube basculent sur l'essieu, entre deux grandes roues.
func _canon(n: Node3D, modele: String) -> Dictionary:
	var essieu := Vector3(0.0, ROUES_C, ESSIEU_C)
	var affut := Node3D.new()
	affut.position = essieu
	n.add_child(affut)
	_piece(modele, affut, -essieu)
	_piece(modele + "_TUBE", affut, TUBE_C - essieu)
	var o := {"noeud": n, "affut": affut, "roues": [], "pos": Vector2.INF, "tour": 0.0, "recul": 0.0, "bouche": Vector2(BOUCHE_C + (0.6 if modele == CANON_ACIER else 0.0), 1.15)}
	for x in [-0.72, 0.72]:
		o.roues.append(_piece(modele + "_ROUE", n, essieu + Vector3(x, 0.0, 0.0)))
	return o


## Une personne et un pillard peuvent porter le même numéro.
static func _clef(p) -> int:
	return -p.n if p is Combat.Pillard else p.n


## Elle tire : le tube recule dans la fumée ; un canon, lui, recule tout entier.
func tirer(p) -> void:
	if not _machines.has(_clef(p)):
		return
	var o: Dictionary = _machines[_clef(p)]
	o.recul = 1.0
	var u := Vector2(sin(p.cap), cos(p.cap))
	var q: Vector2 = p.pos + u * o.bouche.x
	var ici := Vector3(q.x, camp.hauteur(q) + o.bouche.y, q.y)
	_souffler(ici, 0.5, 36, 2.6, 1.6, FUMEE)
	var l := OmniLight3D.new()   # l'éclair
	l.light_color = Color(1.0, 0.7, 0.35)
	l.light_energy = 7.0
	l.omni_range = 11.0
	l.position = ici
	add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.18)
	tw.tween_callback(l.queue_free)


## La fumée d'un coup de feu, au bout de l'arme.
func fumer(l: Dictionary) -> void:
	var vers: Vector2 = camp.combat.but_du_tir(l)
	if _coups >= FUMEES or vers == Vector2.INF:
		return
	var du_haut: bool = l.has("haut")   # d'un bastion : du parapet
	var q: Vector2 = l.de + (vers - l.de).normalized() * (10.0 if du_haut else 1.25)
	_coups += 1
	_souffler(Vector3(q.x, camp.hauteur(q) + float(l.get("haut", 1.4)), q.y), 0.12, 9, 1.3, 0.55, FUMEE).finished.connect(func() -> void: _coups -= 1)


## Un nuage qui s'ouvre d'un coup, puis se perd.
func _souffler(ou: Vector3, rayon: float, nb: int, duree: float, taille: float, teintes: Array) -> GPUParticles3D:
	var g: GPUParticles3D = dessin._particules(nb, duree, 1.6, taille, teintes, false)
	g.preprocess = 0.0
	g.one_shot = true
	g.explosiveness = 0.85
	(g.process_material as ParticleProcessMaterial).emission_sphere_radius = rayon
	g.position = ou
	g.visibility_aabb = AABB(Vector3(-14, -2, -14), Vector3(28, 22, 28))
	add_child(g)
	g.finished.connect(g.queue_free)
	return g


## Place la machine de cette personne et rend l'endroit d'où elle la pousse.
func pousser(p, frappe: bool) -> Vector3:
	if not _machines.has(_clef(p)):
		_machines[_clef(p)] = _machine("canon", false) if p is Combat.Pillard else _machine(p.arme)
	var o: Dictionary = _machines[_clef(p)]
	var u := Vector2(sin(p.cap), cos(p.cap))
	if o.pos != Vector2.INF:
		o.tour += (p.pos - o.pos).dot(u) / (ROUES_B if o.has("tube") else (ROUES_C if o.has("affut") else ROUES))
	o.pos = p.pos
	o.noeud.position = Vector3(p.pos.x, camp.hauteur(p.pos), p.pos.y)
	o.noeud.rotation = Vector3(-atan((camp.hauteur(p.pos + u) - camp.hauteur(p.pos - u)) * 0.5), p.cap, 0.0)
	var arriere := 0.0
	if o.has("recul"):
		o.recul = maxf(0.0, o.recul - get_process_delta_time() * 0.9)
		arriere = minf((1.0 - float(o.recul)) * 9.0, 1.0) * smoothstep(0.0, 0.75, o.recul)   # vif en arrière, lent à revenir
	if o.has("affut"):
		o.noeud.position -= o.noeud.basis.z * arriere * RECUL_C
		o.affut.rotation.x = lerpf(o.affut.rotation.x, 0.0 if frappe else LEVE, 1.0 - exp(-6.0 * get_process_delta_time()))
	for r in o.roues:
		r.rotation.x = o.tour - (arriere * RECUL_C / ROUES_C if o.has("affut") else 0.0)
	if o.has("recul"):
		if o.has("tube"):
			o.tube.position = TUBE + Vector3(0.0, 0.0, -RECUL * arriere)
		var d: Vector2 = p.pos - u * (DERRIERE_B if o.has("tube") else DERRIERE_C) + Vector2(-u.y, u.x) * (0.95 if frappe else 0.0)   # il se met de côté pour tirer
		return Vector3(d.x, camp.hauteur(d), d.y)
	var z := balancer(p.temps / camp.combat.coup_s(p)) if frappe else 0.0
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
		var modele: String = {"maison": "DONJON" if r.pierre else "MAISON", "porte": "PORTE"}.get(m.type, "TOUR" if coin else "MUR")
		var tour: float = m.tour
		if coin and r.bastion:   # la pointe du bastion vers le dehors
			tour = atan2(c.x, c.y) - PI * 0.25
		if m.type != "maison" and not coin:   # le côté des pointes vers l'extérieur
			tour = atan2(float(signi(c.x)) if absi(c.x) == Repaire.RANG else 0.0, float(signi(c.y)) if absi(c.y) == Repaire.RANG else 0.0)
		_pieces[m.n] = _piece((RETRANCHE if r.retranche else (BASTIONS if r.bastion else (FORT if r.pierre else MODELE + "REPAIRE_"))) + modele, self, _au_sol(m.pos), tour)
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


## Il a été rebâti, au même endroit ou ailleurs : on le redessine en entier.
func refaire() -> void:
	for n in _pieces:
		_pieces[n].queue_free()
	_pieces.clear()
	for x in [_decor, _sol]:
		if x:
			x.queue_free()
	_decor = null
	_sol = null


## Un boulet frappe la pierre.
func eclater(ou: Vector2) -> void:
	_souffler(Vector3(ou.x, camp.hauteur(ou) + 1.8, ou.y), 0.6, 18, 1.6, 1.3, POUSSIERE)


## Des murs entiers s'abattent : le château, sous les boulets.
func effondrer(ou: Vector2) -> void:
	_souffler(_au_sol(ou) + Vector3.UP * 2.0, 6.0, 90, 4.5, 6.0, POUSSIERE)


## La longueur bascule vers l'intérieur et reste un moment à terre ; un mur de pierre s'effondre sur place.
func ouvrir(n: int) -> void:
	if not _pieces.has(n):
		return
	var m: Node3D = _pieces[n]
	_pieces.erase(n)
	var tw := m.create_tween()
	if camp.combat.repaire.pierre:
		_souffler(m.position + Vector3.UP, 1.2, 40, 3.2, 2.6, POUSSIERE)
		tw.tween_property(m, "scale:y", 0.13, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_enfoncer(m, tw)
		return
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
	_souffler(chef.position, 4.0, 70, 4.0, 5.0, POUSSIERE)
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
