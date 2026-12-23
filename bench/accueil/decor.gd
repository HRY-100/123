extends Node
## Décor de l'écran d'accueil, sans coupure : au ras de la Lune, la Terre se lève ; la caméra la
## rejoint, puis descend jusqu'à un quartier bâti pour cet écran (quartier/, construit par
## outils/gen_quartier_accueil.gd), qu'elle visite par plans lents. Le quartier se prépare par
## tranches pendant le voyage ; s'il n'est pas prêt, la caméra ralentit au-dessus de la côte.
##
## Animations réduites : la Lune et la Terre seulement, image fixe.

const Descente := preload("res://bench/planete/descente.gd")
const Arrivee := preload("res://bench/accueil/arrivee.gd")
const Raccord := preload("res://bench/planete/raccord.gd")
const Registre := preload("res://bench/planete/planete_registre.gd")
const Parties := preload("res://bench/parties.gd")
const Lien := preload("res://bench/planete/planete_lien.gd")
const Eph := preload("res://bench/planete/ephemerides.gd")
const PLANETE := "res://bench/planete/planete.tscn"

# Le quartier : une baie de la côte ouest de la Corse.
const RACINE := "res://bench/accueil/quartier/"
const GRAINE := 2000000            # planete_gen.gd : SOL (la Terre du système solaire)
const NIVEAU := 8
const CARRE := Vector3i(4, 152, 249)
const TAILLE := 64
const PHASE_HAUT := 0.13           # heure à l'arrivée : plein jour, la côte se voit de loin [PI]
const PHASE := 0.045               # heure des plans : soleil bas, lumière dorée
const JOURNEE := 1800.0            # s : une journée du décor (120 s en jeu) ; la lumière change lentement [PI]
## Date du voyage : 18 juillet 2026, 17 h TU. La Corse est au soleil, et la Lune est placée de
## façon que son côté éclairé regarde la Terre.
const DATE := 1784394000.0

const T_LUNE := 9.0                # s : lever de Terre [PI]
const T_TRAJET := 11.0             # s : de la Lune à la Terre [PI]
const LOIN := 2.0                  # × le rayon de la Terre : hauteur à la fin du trajet
const PALIER := 260000.0           # m : la caméra attend là, l'Europe sous elle, si le quartier n'est pas prêt [PI]
const VITESSE := 0.5               # descente : la hauteur est divisée par e toutes les 2 s, au plus vite [PI]
const LACET := 0.2                 # rad : le sujet passe à droite du menu
const CAP_VILLE := -1.2            # rad : arrivée face au quartier, la mer derrière soi

enum {LECTURE, OUVERTURE, LUNE, TRAJET, DESCENTE, VILLE}

signal image_prete                 # quelque chose à montrer : le rideau peut s'ouvrir

var etat := LECTURE
var fixe := false                  # animations réduites
var planete: Node3D
var descente: Node
var jeu: Node3D
var rideau: ColorRect              # noir entre deux plans (sous le menu)
var _a_lire: Array = []
var _en_cours: Array = []
var _t := 0.0
var _lune := -1
var _dir0 := Vector3.UP            # direction de la caméra au départ du trajet, puis à l'arrivée
var _h0 := 0.0
var _centre := Vector3.UP          # direction du quartier
var _cap_fin := 0.0
var _log_h := 0.0
var _v := 0.0


func _ready() -> void:
	process_priority = -10   # avant la planète
	_a_lire = [PLANETE]
	Descente._lister("res://textures/planete/", _a_lire)


func _process(dt: float) -> void:
	dt = minf(dt, 0.05)   # une image longue ne fait pas sauter la caméra
	match etat:
		LECTURE:
			if Descente._lire_un_pas(_a_lire, _en_cours):
				_ouvrir()
		LUNE:
			_t += 0.0 if fixe else dt
			if _t >= T_LUNE:
				_partir()
		TRAJET:
			_t += dt
			_trajet()
		DESCENTE:
			_t += dt
			_descendre(dt)
		VILLE:
			_t += dt
			_filmer()


# --- Ouverture -----------------------------------------------------------------------------

func _ouvrir() -> void:
	etat = OUVERTURE
	Registre.racine = RACINE
	Lien.demande = {"action": "planete", "graine": GRAINE, "niveau": NIVEAU, "face": CARRE.x, "x": CARRE.y, "y": CARRE.z,
		"systeme": [GRAINE, NIVEAU], "fond": true}
	planete = (Descente._garde[PLANETE] as PackedScene).instantiate()
	planete.vitrine = true
	planete.ouverte.connect(_ouverte, CONNECT_ONE_SHOT)
	get_tree().root.add_child(planete)


func _ouverte() -> void:
	for f in Descente._garde.keys():   # la planète tient désormais les images dont elle se sert
		if str(f).begins_with("res://textures/planete/"):
			Descente._garde.erase(f)
	planete.masquer()
	planete._b_menu.visible = false
	for c in planete._cometes:   # leur queue, vue de près, passerait devant la Lune
		c.visible = false
	planete._avance = DATE - Time.get_unix_time_from_system()
	planete._temps = DATE
	planete._positions()
	for i in planete.sys.corps.size():
		if planete.sys.corps[i].nom == "Lune":
			_lune = i
	planete.affiner(_lune)
	_centre = planete.gen.centre_carre(CARRE.x, CARRE.y, CARRE.z)
	_cap_fin = _cap_vers(CAP_VILLE)
	planete.viser(_vers_terre(_pos_lune(0.0)), 1.0e6)
	planete.plan_camera = _plan_lune
	planete.lacet = LACET
	planete._mat.set_shader_parameter("marques", 0.0)
	planete._cam.make_current()
	planete.set_process(true)
	_t = T_LUNE * 0.8 if fixe else 0.0
	etat = LUNE
	image_prete.emit()


## Cap de la planète qui donne à la ville la vue de cap « yaw » (voir planete.cap_planete).
func _cap_vers(yaw: float) -> float:
	var g = planete.gen
	var c := CARRE
	var ax: Vector3 = (g.dir_metres(c.x, c.y, c.z, 60.0, 0.0, true) - g.dir_metres(c.x, c.y, c.z, -60.0, 0.0, true)).normalized()
	var az: Vector3 = (g.dir_metres(c.x, c.y, c.z, 0.0, 60.0, true) - g.dir_metres(c.x, c.y, c.z, 0.0, -60.0, true)).normalized()
	ax = (ax + _centre.cross(az)).normalized()   # même base que planete.preparer_raccord
	az = ax.cross(_centre)
	var avant := -(ax * sin(yaw) + az * cos(yaw))
	var nord := (Vector3.UP - _centre * _centre.y).normalized()
	var est := nord.cross(_centre)
	return atan2(avant.dot(est), avant.dot(nord))


# --- La Lune, puis le trajet ----------------------------------------------------------------

func _v3(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


## Caméra au ras de la Lune, dans le repère de la Terre (m) : elle prend de la hauteur, du côté
## éclairé, et la Terre sort de l'horizon.
func _pos_lune(t: float) -> Vector3:
	var m := _v3(planete._rel[_lune])
	var r: float = planete.sys.corps[_lune].rayon
	var e := -m.normalized()                                # de la Lune vers la Terre
	var s := (_v3(planete._rel[0]) - m).normalized()
	var p := (s - e * s.dot(e)).normalized()                # vers le Soleil, à angle droit
	var u := t / T_LUNE
	var a := deg_to_rad(lerpf(-29.0, -31.0, u))
	return m + (p * cos(a) + e * sin(a)) * r * lerpf(1.13, 1.42, u * u * (3.0 - 2.0 * u) * 0.6 + u * 0.4)


func _vers_terre(pos: Vector3) -> Vector3:
	return pos.normalized()   # direction sous la caméra, vue de la Terre


## Regard au départ : la Terre un peu au-dessus du milieu, l'horizon de la Lune au-dessous.
func _base_lune(pos: Vector3) -> Basis:
	var haut := (pos - _v3(planete._rel[_lune])).normalized()
	var b := Basis.looking_at(-pos.normalized(), haut)
	return b * Basis(Vector3.RIGHT, deg_to_rad(-9.0))


func _plan_lune(_cible: Array, _off: Vector3, _haut: Vector3) -> Array:
	var pos := _pos_lune(minf(_t, T_LUNE))
	return _plan(pos, _base_lune(pos), pos.length())


func _plan(pos: Vector3, b: Basis, loin: float) -> Array:
	var av := -b.z
	var c := pos + av * loin
	return [[float(c.x), float(c.y), float(c.z)], -av * loin, b.y]


## La Terre approche : la caméra garde sa place, son regard glisse vers celui de la planète.
func _partir() -> void:
	etat = TRAJET
	_t = 0.0
	var pos := _pos_lune(T_LUNE)
	_dir0 = pos.normalized()
	_h0 = pos.length() - float(planete.gen.rayon)
	planete.plan_camera = _plan_trajet
	_trajet()
	# Le quartier commence à se préparer.
	descente = Arrivee.new()
	descente.name = "Descente"
	descente.planete = planete
	descente.demande = {"action": "entrer", "graine": GRAINE, "niveau": NIVEAU, "face": CARRE.x, "x": CARRE.y, "y": CARRE.z, "taille": TAILLE,
		"systeme": [GRAINE, NIVEAU], "genre": "", "vitrine": true}
	descente.nom = "Le quartier"
	descente.choisie = true
	descente.carre = CARRE
	descente.centre = _centre
	descente.fin = Raccord.relais(TAILLE)
	descente.bord = TAILLE * 6.0
	planete._b_renoncer = Button.new()   # jamais montré
	planete._b_renoncer.visible = false
	planete._hud.add_child(planete._b_renoncer)
	planete.descente = descente
	get_tree().root.add_child(descente)


func _doux(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * u * (u * (u * 6.0 - 15.0) + 10.0)


func _trajet() -> void:
	var u := _t / T_TRAJET
	var R: float = planete.gen.rayon
	# Hauteur : départ doux ; la vitesse à l'arrivée est celle de la descente.
	var l0 := log(_h0)
	var l1 := log(R * LOIN)
	_log_h = lerpf(l0, l1, _doux(u * 0.5) * 2.0 * u if u < 1.0 else 1.0)
	if u >= 1.0:
		_log_h = l1
		_v = 2.875 * (l1 - l0) / T_TRAJET   # la pente de la courbe ci-dessus à u = 1
		_t = 0.0
		etat = DESCENTE
	_poser()


## Direction et cap selon la hauteur seule : au-dessus du quartier avant 25 km.
func _poser() -> void:
	var R: float = planete.gen.rayon
	var h := exp(_log_h)
	var k := 1.0 - smoothstep(log(25000.0), log(_h0), _log_h)
	planete._dir = _dir0.slerp(_centre, k).normalized()
	planete._recul = h
	planete._recul_but = h
	planete._cap = _cap_fin * (1.0 - smoothstep(log(12000.0), log(R * 1.5), _log_h))
	planete.lacet = LACET * smoothstep(log(4000.0), log(R * 0.4), _log_h)


## Trajet : à la verticale de la Terre. (De si loin, la planète montrerait la vue d'ensemble de
## son système ; à l'arrivée, sa vue et celle-ci sont les mêmes.)
func _plan_trajet(cible: Array, off: Vector3, haut: Vector3) -> Array:
	if etat != TRAJET:
		return [cible, off, haut]
	var d: Vector3 = planete._dir
	var pos := d * (float(planete.gen.rayon) + exp(_log_h))
	var q0 := _base_lune(pos).get_rotation_quaternion()
	var q1 := Basis.looking_at(-d, (Vector3.UP - d * d.y).normalized()).get_rotation_quaternion()
	return _plan(pos, Basis(q0.slerp(q1, _doux(_t / 8.0))), exp(_log_h))


# --- Vers le quartier -----------------------------------------------------------------------

func _descendre(dt: float) -> void:
	if descente == null or not is_instance_valid(descente):
		return
	if descente.etat >= Descente.FONDU and descente.jeu != null:
		_entrer()
		return
	var pret: bool = descente.etat >= Descente.PRETE
	var but := log(float(descente.fin) * 0.97) if pret else log(PALIER)
	# Vitesse limitée, puis freinage régulier jusqu'au but.
	if descente.etat == Descente.PREPARATION and descente.jeu:
		descente.jeu.presse = _log_h < but + 0.15   # caméra presque arrêtée : le quartier avance plus vite
	var veut := clampf((but - _log_h) * 0.8, -VITESSE, VITESSE)
	_v = lerpf(_v, veut, 1.0 - exp(-1.6 * dt))
	_log_h += _v * dt
	_poser()


## La ville a l'écran, sous la même caméra ; la planète finit de s'effacer.
func _entrer() -> void:
	jeu = descente.jeu
	etat = VILLE
	jeu._flan.active = true          # la caméra n'obéit plus qu'au décor
	jeu._flan.set_process(false)
	jeu.set_process_unhandled_input(false)
	jeu.set_process_input(false)
	for k in jeu.ALERT_KINDS:        # pas de pictogrammes d'alerte
		(jeu.get_node("Alerte_" + k) as Node3D).visible = false
	jeu.day_cycle_s = JOURNEE
	_heure(PHASE_HAUT)
	jeu._clock.cale(1)
	jeu._set_speed(1.0)
	_depart_cam = jeu._cam.global_transform
	_plan_n = -1
	_t = 0.0
	planete = null
	process_priority = 10            # après la ville


# --- Plans du quartier ----------------------------------------------------------------------

## Un plan : [durée, position du début, de la fin, point regardé au début, à la fin] (m, depuis
## le centre de la carte ; x : vers les terres, z : le long de la côte).
const PLANS := [
	[20.0, Vector3(-300, 62, 190), Vector3(-330, 40, 60), Vector3(70, 26, -30), Vector3(80, 26, -40)],
	[18.0, Vector3(-150, 44, 120), Vector3(-70, 52, 150), Vector3(0, 12, 20), Vector3(10, 12, 10)],
	[18.0, Vector3(-200, 15, -6), Vector3(-95, 17, -6), Vector3(120, 27, -6), Vector3(120, 27, -6)],
	[20.0, Vector3(250, 118, -190), Vector3(230, 104, -90), Vector3(-160, 0, 70), Vector3(-170, 0, 60)],
	[18.0, Vector3(60, 32, 34), Vector3(-20, 26, 62), Vector3(18, 5, -6), Vector3(20, 5, -8)],
]
const T_ARRIVEE := 13.0            # s : de la vue de haut au premier plan [PI]
const T_NOIR := 0.9                # s : noir entre deux plans [PI]

var _depart_cam := Transform3D.IDENTITY
var _plan_n := -1                  # −1 : arrivée


func _regard(pos: Vector3, vers: Vector3) -> Transform3D:
	return Transform3D(Basis.looking_at(vers - pos, Vector3.UP) * Basis(Vector3.UP, LACET * 0.8), pos)


func _filmer() -> void:
	if not is_instance_valid(jeu):
		return
	jeu._ui_layer.visible = false
	jeu._ui.visible = false
	if jeu._sim_speed != 1.0:
		jeu._set_speed(1.0)
	var x: Transform3D
	if _plan_n < 0:
		# Un seul mouvement : la vue de haut s'incline et vient au ras de l'eau.
		var u := _doux(_t / T_ARRIVEE)
		_heure(lerpf(PHASE_HAUT, PHASE, u))
		var fin := _regard(PLANS[0][1], PLANS[0][3])
		x = _depart_cam.interpolate_with(fin, u)
		x.origin.y = exp(lerpf(log(_depart_cam.origin.y), log(fin.origin.y), u))
		if _t >= T_ARRIVEE:
			_plan_n = 0
			_t = 0.0
	else:
		var p: Array = PLANS[_plan_n]
		var u := _t / float(p[0])
		x = _regard((p[1] as Vector3).lerp(p[2], u if _plan_n > 0 or _tours > 0 else u * u * (2.0 - u)), (p[3] as Vector3).lerp(p[4], u))
		if rideau:
			rideau.color.a = maxf(smoothstep(float(p[0]) - T_NOIR, float(p[0]), _t), 0.0 if _plan_n == 0 and _tours == 0 else 1.0 - smoothstep(0.0, T_NOIR, _t))
		if u >= 1.0:
			_t = 0.0
			_plan_n += 1
			if _plan_n >= PLANS.size():
				_plan_n = 0
				_tours += 1
	jeu._cam.global_transform = x
	jeu._cam.fov = move_toward(jeu._cam.fov, 50.0, 0.1)
	var sol := Vector3(x.origin.x, 0.0, x.origin.z)
	jeu._target = sol
	jeu._goal_target = sol
	jeu._dist_cam = maxf(x.origin.y * 1.6, 60.0)
	jeu._goal_dist = jeu._dist_cam
	jeu._sun.directional_shadow_max_distance = 520.0


var _tours := 0


## Règle l'heure du quartier (phase de la journée), toujours le même jour.
func _heure(phase: float) -> void:
	jeu._time = JOURNEE + fposmod(phase - jeu.start_time_of_day, 1.0) * JOURNEE


## Le quartier suit les réglages changés dans le menu.
func regler() -> void:
	if jeu and is_instance_valid(jeu):
		jeu._ui._load_settings()


## Le joueur quitte l'accueil : tout le décor disparaît.
func fermer() -> void:
	set_process(false)
	for n in [descente, planete, jeu]:
		if n != null and is_instance_valid(n) and n != get_tree().current_scene:
			n.queue_free()
	Lien.demande = {}
	Registre.racine = Parties.AVANT
	get_tree().root.disable_3d = false
