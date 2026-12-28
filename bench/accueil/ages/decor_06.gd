extends Control
## Accueil de l'Âge VI : la halle d'une machine à vapeur à balancier, la ville industrielle derrière la verrière.
## Le menu est une rangée de plaques de fonte aux lettres de laiton ; la plaque visée rougit et le levier du
## transmetteur d'ordres va à son numéro. Un clic lance le volant, fait cracher la machine, ouvre le robinet, ou
## appelle l'express derrière la verrière. Places données dans une image de 900 de haut.
## La halle se calcule une fois ; la machine se dessine dans une vue à part, plus petite si la carte graphique peine.

const Paysage := preload("res://bench/accueil/ages/paysage.gd")
const Kit := preload("res://bench/ui/kit.gd")
const H := 900.0
const BALANCIER := 148.0             # demi-longueur, en unités de la machine
const BIELLE := 135.0
const MANIVELLE := 40.0
const VOLANT := Vector2(148, 135)    # son axe, depuis le pivot du balancier
const RAYON := 118.0                 # du volant
const PAS := 44.0                    # du cadran, en degrés : six secteurs, de -110 à 110

signal prete

var menu                             # ui/menu_accueil.gd
var fixe := false
var finesse := 1.0                   # part de la taille de l'écran où se dessine la machine
var _paysage: Paysage
var _scene: SubViewport
var _encre: SubViewport
var _lettres: Control
var _machine: ShaderMaterial
var _relief: Array[SubViewport] = []
var _fait := []                      # ce pour quoi la halle a été calculée
var _plaques: Array[Vector4] = []
var _pivot := Vector2.ZERO
var _ech := 1.0
var _verriere := Vector4.ZERO
var _cadran := Vector4.ZERO
var _robinet := Vector4.ZERO
var _vise := -1
var _quittee := Vector4.ZERO
var _q := 1.0
var _jour := 0.0
var _sombre := 0.0
var _regard := Vector2.ZERO
var _angle := -0.9                   # volant
var _vitesse := 0.0                  # tours, en radians par seconde
var _penche := 0.0                   # balancier
var _sens := 0.0
var _boules := 0.45                  # régulateur : écart, tour
var _tour := 0.0
var _levier := 0.0
var _ressort := 0.0
var _aiguille := 0.0
var _vanne := 0.0
var _elan := 0.0
var _jets: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]   # bouche, âge, force ; 0 : la fuite du robinet
var _sorties: Array[Vector4] = [Vector4(0, -1, 60, 10), Vector4(0, -1, 60, 10), Vector4(0, -1, 60, 10), Vector4(0, -1, 60, 10), Vector4(0, -1, 60, 10)]   # sens, longueur, largeur
var _jet := 0
var _t := 0.0
var _lent := 0.0
var _images := 0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paysage = Paysage.new(6)
	_paysage.horizon = Vector2(0.68, 0.5)
	_paysage.echelle = 0.64
	add_child(_paysage)
	_encre = _vue_neuve()
	_encre.size_2d_override_stretch = true
	_encre.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_lettres = Control.new()
	_lettres.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lettres.draw.connect(_ecrire)
	_encre.add_child(_lettres)
	_scene = _vue_neuve()
	_scene.transparent_bg = true
	_scene.size_2d_override_stretch = true
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	_machine = _matiere("machine_06")
	_machine.set_shader_parameter("lettres", _encre.get_texture())
	r.material = _machine
	_scene.add_child(r)
	var image := TextureRect.new()
	image.set_anchors_preset(Control.PRESET_FULL_RECT)
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.texture = _scene.get_texture()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	image.material = m
	add_child(image)


func _vue_neuve() -> SubViewport:
	var v := SubViewport.new()
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	return v


func _matiere(nom: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://bench/accueil/ages/%s.gdshader" % nom)
	m.set_shader_parameter("tN", Paysage._hasard())
	return m


func _ready() -> void:
	for i in 4:
		await get_tree().process_frame
	prete.emit()


func _u() -> float:
	return H / maxf(size.y, 1.0)


func _milieu(r: Rect2) -> Vector4:
	var c := r.get_center() * _u()
	return Vector4(c.x, c.y, r.size.x * 0.5 * _u(), r.size.y * 0.5 * _u())


## Le menu a changé de place ou de texte, ou la fenêtre de taille. La machine prend ce que laissent les plaques.
func poser() -> void:
	if size.x < 10.0 or menu == null:
		return
	var l := size.x * _u()
	var bas: float = menu.fronton() * _u()
	_plaques = []
	for i: int in menu.combien():
		_plaques.append(_milieu(menu.place(i)) - Vector4(0, 0, 0, 9))
	while _plaques.size() < 6:
		_plaques.append(Vector4.ZERO)
	_plaques.append(_milieu(menu.pied()) if menu.reprend() else Vector4.ZERO)
	_ech = minf(l * 0.57 / 418.0, (H - bas - 8.0) / 300.0)
	_pivot = Vector2(l - 208.0 * _ech, bas + 58.0 * _ech)
	var haut := bas + 7.0 * _ech
	var seuil := _pivot.y + 182.0 * _ech
	_verriere = Vector4(_pivot.x, (haut + seuil) * 0.5, 184.0 * _ech, (seuil - haut) * 0.5)
	var x1 := _plaques[0].x + _plaques[0].z
	var x2 := _pivot.x - 208.0 * _ech
	var r := clampf((x2 - x1) * 0.5 - 14.0, 24.0, 86.0)
	_cadran = Vector4((x1 + x2) * 0.5, bas + (H - bas) * 0.40, r, 0.0)
	_robinet = Vector4(_cadran.x, minf(H - r * 0.62, _cadran.y + r * 2.2), r * 0.44, 0.0)
	_paysage.position = Vector2(_verriere.x - _verriere.z, haut) / _u() - Vector2(4, 4)
	_paysage.size = Vector2(_verriere.z * 2.0, seuil - haut) / _u() + Vector2(8, 8)
	var px := Vector2i(get_window().size).clamp(Vector2i(64, 64), Vector2i(2560, 1440))
	_encre.size = px
	_encre.size_2d_override = Vector2i(size)
	_lettres.queue_redraw()
	_encre.render_target_update_mode = SubViewport.UPDATE_ONCE
	var places := {"R": Vector2(l, H), "PV": _pivot, "ES": _ech, "TI": bas, "WN": _verriere, "TL": _cadran, "VA": _robinet}
	for nom in places:
		_machine.set_shader_parameter(nom, places[nom])
	_tailler()
	_calculer(px.min(Vector2i(1920, 1080)), places)
	if _vise >= 0:
		_quittee = _rouge(_vise)
		_q = 1.0


func _tailler() -> void:
	_scene.size = Vector2i(Vector2(get_window().size) * finesse).clamp(Vector2i(64, 64), Vector2i(2560, 1440))
	_scene.size_2d_override = Vector2i(size)


## La halle, calculée une fois, refaite si l'écran ou les plaques ont changé.
func _calculer(px: Vector2i, places: Dictionary) -> void:
	var pour := [px, _plaques.duplicate(), places]
	if pour == _fait:
		return
	_fait = pour
	for v in _relief:
		v.queue_free()
	_relief = []
	for sortie in 2:
		var v := _vue_neuve()
		v.size = px
		v.use_hdr_2d = true          # couleurs très sombres et plans négatifs
		v.transparent_bg = true
		v.render_target_update_mode = SubViewport.UPDATE_ONCE
		var c := ColorRect.new()
		c.size = px
		var m := _matiere("taille_06")
		m.set_shader_parameter("sortie", sortie)
		m.set_shader_parameter("PL", _plaques)
		for nom in places:
			m.set_shader_parameter(nom, places[nom])
		c.material = m
		v.add_child(c)
		_relief.append(v)
		_machine.set_shader_parameter(["relief", "couleur"][sortie], v.get_texture())


## En rouge les lettres, en bleu les traits et les chiffres du cadran.
func _ecrire() -> void:
	if menu == null or _cadran.z <= 0.0:
		return
	menu.graver(_lettres, Color(1, 0, 0), Color(1, 0, 0))
	var bleu := Color(0, 0, 1)
	var r := _cadran.z / _u()
	var c := Vector2(_cadran.x, _cadran.y) / _u()
	var f: Font = Kit.police("titre")
	for q: float in [0.90, 0.30]:
		_lettres.draw_arc(c, r * q, deg_to_rad(-132.0 - 90.0), deg_to_rad(132.0 - 90.0), 64, bleu, maxf(0.8, r * 0.022), true)
	for i in 7:
		var d := Vector2.from_angle(deg_to_rad(-132.0 + i * PAS - 90.0))
		_lettres.draw_line(c + d * r * 0.30, c + d * r * 0.90, bleu, maxf(0.8, r * 0.022), true)
	for i in 6:
		_lettres.draw_set_transform(c, deg_to_rad(-110.0 + i * PAS))
		_au_milieu(f, int(r * 0.27), str(i + 1), -r * 0.62, bleu)
	_lettres.draw_set_transform(Vector2.ZERO)
	_lettres.draw_set_transform(c)
	_au_milieu(f, maxi(7, int(r * 0.135)), "ORDRES", r * 0.75, bleu)
	_lettres.draw_set_transform(Vector2.ZERO)


func _au_milieu(f: Font, corps: int, t: String, y: float, col: Color) -> void:
	_lettres.draw_string(f, Vector2(-f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, corps).x * 0.5, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, corps, col)


## L'intérieur du filet de laiton : ce qui rougit.
func _rouge(i: int) -> Vector4:
	return _plaques[i] - Vector4(0, 0, 7, 7)


func _souffler(ou: Vector2, vers: Vector2, longueur: float, largeur: float, force := 1.0) -> void:
	_jet = _jet % 4 + 1
	var s := vers.normalized()
	_jets[_jet] = Vector4(ou.x, ou.y, 0.0, force)
	_sorties[_jet] = Vector4(s.x, s.y, longueur, largeur)


## Le bouton visé change : le levier bascule jusqu'à son numéro, le robinet tourne et lâche un peu de vapeur.
func viser(i: int, _figure: int) -> void:
	if i == _vise:
		return
	var de := _vise
	_vise = i
	if de < 0 or _plaques.is_empty():
		_levier = i
		_aiguille = i
		if not _plaques.is_empty():
			_quittee = _rouge(i)
		return
	_quittee = _rouge(de)
	_q = 0.0
	_elan += (i - de) * 2.4
	if not fixe:
		_souffler(Vector2(_robinet.x + _robinet.z * 0.5, _robinet.y - _robinet.z * 1.1), Vector2(0.55, -1.0), 90.0, 9.0, 0.55)


func toucher(p: Vector2) -> void:
	if _plaques.is_empty() or fixe:
		return
	var q := p * _u()
	var e := (q - _pivot) / _ech
	var robinet := Vector2(_robinet.x, _robinet.y)
	if e.distance_to(VOLANT) < RAYON:
		_vitesse = minf(9.0, _vitesse + 1.9)
	elif absf(e.x) < 190.0 and e.y > -50.0 and e.y < 190.0:
		_vitesse = minf(9.0, _vitesse + 1.1)
		_souffler(_pivot + Vector2(-148, 80) * _ech, Vector2(-0.35, -1.0), 130.0 * _ech, 15.0 * _ech, 0.95)
		_souffler(_pivot + Vector2(-120, 176) * _ech, Vector2(1.0, -0.12), 95.0 * _ech, 11.0 * _ech, 0.8)
		_paysage.toucher(p)
	elif q.distance_to(robinet) < _robinet.z * 1.5:
		_elan += 6.0
		_souffler(robinet, Vector2(-0.2, -1.0), 120.0, 16.0)


static func _vers(a: float, b: float, dt: float, k: float) -> float:
	return lerpf(a, b, 1.0 - exp(-dt * k))


## Inclinaison du balancier pour un angle du volant : la bielle garde sa longueur.
static func incliner(angle: float) -> float:
	var m := VOLANT + Vector2.from_angle(angle) * MANIVELLE
	var d := m.length()
	return m.angle() - acos((BALANCIER * BALANCIER + d * d - BIELLE * BIELLE) / (2.0 * BALANCIER * d))


## Volant, balancier, régulateur, levier et vapeurs.
func _tourner(dt: float) -> void:
	_vitesse = _vers(_vitesse, (1.25 if menu.fenetre_ouverte() else 2.0) * clampf(_jour * 1.6 - 0.5, 0.0, 1.0), dt, 0.55)
	_angle = fmod(_angle + _vitesse * dt, TAU)
	var avant := _penche
	_penche = incliner(_angle)
	var sens := signf(_penche - avant)
	if sens != 0.0:
		if _sens != 0.0 and sens != _sens and _jour > 0.45 and _vitesse > 0.5:   # fin de course : le tiroir lâche une bouffée
			var haut := sens > 0.0
			_souffler(_pivot + (Vector2(-186, 92) if haut else Vector2(-112, 176)) * _ech, Vector2(-1.0 if haut else 0.9, -0.42), (58.0 + _vitesse * 9.0) * _ech, 9.0 * _ech, minf(1.0, 0.35 + _vitesse * 0.16))
		_sens = sens
	_boules = _vers(_boules, 0.36 + minf(0.85, _vitesse * 0.135), dt, 2.4)
	_tour = fmod(_tour + _vitesse * 2.4 * dt, TAU)
	var pas := minf(dt, 0.03)
	_ressort += ((_vise - _levier) * 210.0 - _ressort * 17.0) * pas
	_levier += _ressort * pas
	_aiguille = _vers(_aiguille, _vise, dt, 3.2)
	_vanne = fmod(_vanne + _elan * dt * 3.0, TAU)
	_elan = _vers(_elan, 0.0, dt, 3.0)
	_jets[0] = Vector4(_robinet.x - _robinet.z * 0.2, _robinet.y + _robinet.z * 1.25, fmod(_t, 97.0), 0.30 * _jour)
	_sorties[0] = Vector4(-0.62, -0.78, 46.0, 6.0)
	for i in range(1, 5):
		if _jets[i].w > 0.0:
			_jets[i].z += dt
			_jets[i].w = maxf(0.0, _jets[i].w - (dt * 0.62 if _jets[i].z > 0.18 else 0.0))


func _process(dt: float) -> void:
	if menu == null or size.x < 10.0 or _vise < 0 or _plaques.is_empty():
		return
	_peiner(dt)
	if fixe:
		_jour = 1.0
		_q = 1.0
		_penche = incliner(_angle)
		_levier = _vise
		_aiguille = _vise
		_jets.fill(Vector4.ZERO)
	else:
		_t += dt
		_jour = minf(1.0, _jour + dt / 2.2)
		_q = minf(1.0, _q + dt / 0.42)
		_tourner(dt)
	_sombre = _vers(_sombre, 1.0 if menu.fenetre_ouverte() else 0.0, dt, 5.0)
	_regard = _regard.lerp(Vector2.ZERO if fixe else ((get_viewport().get_mouse_position() / size).clampf(0.0, 1.0) - Vector2(0.5, 0.5)) * 2.0, 1.0 - exp(-dt * 3.0))
	_paysage.fixe = fixe
	_paysage.regard = _regard
	var valeurs := {"T": fmod(_t, 307.0), "EN": _jour, "DT": _sombre, "Q": _q * _q * (3.0 - 2.0 * _q), "TH": _angle, "PH": _penche, "GS": _boules, "GA": _tour,
		"LE": float(_vise), "TR": _levier - _vise, "AI": _aiguille, "VT": _vanne, "S0": _quittee, "S1": _rouge(_vise), "VP": _jets, "VD": _sorties,
		"CAM": _regard * Vector2(4, 3)}
	for nom in valeurs:
		_machine.set_shader_parameter(nom, valeurs[nom])


## Images trop lentes pendant quelques secondes : la machine se dessine un cran plus petite.
func _peiner(dt: float) -> void:
	var limite := maxf(0.0215, 1.3 / Engine.max_fps if Engine.max_fps > 0 else 0.0)
	_lent = _lent * 0.97 + (0.03 if dt > limite else 0.0)
	_images += 1
	if _images > 150 and _lent > 0.55 and finesse > 0.5:
		finesse -= 0.25
		_images = 0
		_lent = 0.0
		_tailler()
