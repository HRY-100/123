extends Control
## Accueil de l'Âge III : la nef d'un temple ouverte sur la baie. Le menu est gravé dans le mur de
## marbre ; le choix est une bande de porphyre à lettres d'or, et une mosaïque se retourne au sol,
## tesselle par tesselle. Le soleil suit la souris. Places données dans une image de 900 de haut.
## Le paysage et la nef se dessinent dans une vue à part, plus petite si la carte graphique peine.

const Paysage := preload("res://bench/accueil/ages/paysage.gd")
const MOSAIQUES := [0, 1, 4, 2, 3, 4, 5]   # une par bouton : galère, olivier, casque, amphores, lyre, casque, dauphin
const PAS := [-0.55, -0.36, -0.18, 0.0, 0.18, 0.36, 0.55]   # pas de côté des yeux pour chaque bouton
const GRAINS := 274                  # poussière et feuilles
const H := 900.0

signal prete

## Le menu gravé : rouge, le titre ; vert, les mots.
class Mots extends Control:
	var menu
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
		if menu:
			menu.graver(self, Color(1, 0, 0), Color(0, 1, 0))


var menu                             # ui/menu_accueil.gd
var fixe := false
var finesse := 1.0                   # part de la taille de l'écran où se dessine la nef
var _scene: SubViewport
var _image: TextureRect
var _paysage: Paysage
var _nef: ShaderMaterial
var _poussiere: ShaderMaterial
var _grains: MultiMeshInstance2D
var _mur: ColorRect
var _marbre: ShaderMaterial
var _mots: SubViewport
var _vise := -1
var _q := 1.0                        # passage de l'ancien choix au nouveau
var _tesselles := 1.0
var _aube := 0.0
var _t := 0.0
var _az := 1.1                       # soleil : côté, hauteur
var _el := 0.12
var _souris := 9.0                   # secondes depuis le dernier mouvement de la souris
var _avant := Vector2(-1, -1)
var _regard := Vector2.ZERO
var _elan := 0.0                     # petite avancée à chaque choix
var _yeux := Vector3(0, 0, -2.2)
var _feuilles := Vector3.ZERO
var _onde := Vector3(0, 0, 9)
var _v := Vector3(1, 1, 1)           # point de fuite et focale
var _lent := 0.0
var _images := 0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scene = SubViewport.new()
	_scene.size_2d_override_stretch = true
	_scene.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_scene)
	_paysage = Paysage.new(3)
	_paysage.echelle = 0.6
	_scene.add_child(_paysage)
	var tn: Texture2D = Paysage._hasard()
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	_nef = _matiere("nef_03", tn)
	_nef.set_shader_parameter("mosaiques", load("res://bench/accueil/ages/images/mosaiques.png"))
	r.material = _nef
	_scene.add_child(r)
	_grains = MultiMeshInstance2D.new()
	var mm := MultiMesh.new()
	mm.mesh = QuadMesh.new()
	mm.instance_count = GRAINS
	_grains.multimesh = mm
	_poussiere = _matiere("poussiere_03", null)
	_grains.material = _poussiere
	RenderingServer.canvas_item_set_custom_rect(_grains.get_canvas_item(), true, Rect2(0, 0, 4000, 2000))   # sinon jugés hors de l'écran
	_scene.add_child(_grains)
	_image = TextureRect.new()
	_image.set_anchors_preset(Control.PRESET_FULL_RECT)
	_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.texture = _scene.get_texture()
	add_child(_image)
	_mots = SubViewport.new()
	_mots.size_2d_override_stretch = true
	_mots.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var m := Mots.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mots.add_child(m)
	add_child(_mots)
	_mur = ColorRect.new()
	_mur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marbre = _matiere("mur_03", tn)
	_marbre.set_shader_parameter("mots", _mots.get_texture())
	_mur.material = _marbre
	add_child(_mur)


func _matiere(nom: String, tn: Texture2D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://bench/accueil/ages/%s.gdshader" % nom)
	if tn:
		m.set_shader_parameter("tN", tn)
	return m


func _ready() -> void:
	for i in 3:
		await get_tree().process_frame
	prete.emit()


func _u() -> float:
	return H / maxf(size.y, 1.0)


## Le menu a changé de place ou de texte, ou la fenêtre de taille.
func poser() -> void:
	if size.x < 10.0 or menu == null:
		return
	var l := size.x * _u()
	var mur: float = menu.mur() * _u()
	_mur.position = Vector2.ZERO
	_mur.size = Vector2(menu.mur(), size.y)
	var f := minf(H * 0.66, (l - mur) * 0.62)
	_v = Vector3(mur + (l - mur) * 0.5, H * 0.31, f)
	var cadre := Rect2(size.x * 0.2, 0.0, size.x * 0.8, size.y * 0.6)
	_paysage.position = cadre.position
	_paysage.size = cadre.size
	_paysage.horizon = Vector2(_v.x / l - 0.03, 0.31)
	_grains.scale = Vector2.ONE / _u()
	for m: ShaderMaterial in [_nef, _marbre, _poussiere]:
		m.set_shader_parameter("R", Vector2(l, H))
		m.set_shader_parameter("MUR", mur)
		m.set_shader_parameter("V", _v)
	_nef.set_shader_parameter("FD", Vector4(cadre.position.x, 0.0, cadre.size.x, cadre.size.y) * _u())
	_nef.set_shader_parameter("FE", f * 4.0 / (H - _v.y) + 0.5)
	_tailler()
	var mots: Mots = _mots.get_child(0)
	mots.menu = menu
	_mots.size = Vector2i(get_window().size).clamp(Vector2i(64, 64), Vector2i(2560, 1440))
	_mots.size_2d_override = Vector2i(size)
	mots.queue_redraw()
	_mots.render_target_update_mode = SubViewport.UPDATE_ONCE
	if _vise >= 0:
		_choisir(_vise, _vise)
		_feuilles = _places_feuilles()


func _tailler() -> void:
	_scene.size = Vector2i(Vector2(get_window().size) * finesse).clamp(Vector2i(64, 64), Vector2i(2560, 1440))
	_scene.size_2d_override = Vector2i(size)


func _bande(i: int) -> Vector4:
	var r: Rect2 = menu.mot(i)
	return Vector4(r.position.x - 5.0, r.position.y - 3.0, r.size.x + 10.0, r.size.y + 6.0) * _u()


func _places_feuilles() -> Vector3:
	var b := _bande(_vise)
	return Vector3(b.x - 11.0, b.y + b.w * 0.5, b.x + b.z + 11.0)


func _choisir(de: int, a: int) -> void:
	_marbre.set_shader_parameter("S0", _bande(de))
	_marbre.set_shader_parameter("S1", _bande(a))
	_nef.set_shader_parameter("M0", MOSAIQUES[de])
	_nef.set_shader_parameter("M1", MOSAIQUES[a])


func viser(i: int, _figure: int) -> void:
	if i == _vise or menu == null or size.x < 10.0:
		return
	var premier := _vise < 0
	_choisir(i if premier else _vise, i)
	_nef.set_shader_parameter("FO", Vector2(0.5 if premier else randf_range(0.15, 0.85), 1.05))
	_q = 1.0 if fixe or premier else 0.0
	_tesselles = 1.0 if fixe or premier else 0.0
	_elan = 0.0 if fixe or premier else 0.55
	_vise = i
	if premier:
		_feuilles = _places_feuilles()


## Un clic au sol : une onde court sur les dalles et la mosaïque ; dans la baie, des oiseaux s'envolent.
func toucher(p: Vector2) -> void:
	var q := p * _u()
	if p.x < _mur.size.x:
		return
	if q.y > _v.y + 8.0:
		var z := _v.z * 4.0 / (q.y - _v.y)
		_onde = Vector3((q.x - _v.x) / _v.z * z + _yeux.x, z + _yeux.z, 0.0)
	else:
		_paysage.toucher(p)


static func _vers(a: float, b: float, dt: float, k: float) -> float:
	return lerpf(a, b, 1.0 - exp(-dt * k))


func _process(dt: float) -> void:
	if menu == null or size.x < 10.0:
		return
	_peiner(dt)
	if fixe:
		_aube = 1.0
	else:
		_t += dt
	_aube = minf(1.0, _aube + dt / 2.0)
	_q = minf(1.0, _q + dt / 0.75)
	_tesselles = minf(1.0, _tesselles + dt / 1.35)
	_onde.z += dt
	var ici := get_viewport().get_mouse_position()
	_souris = 0.0 if ici != _avant and _avant.x >= 0.0 else _souris + dt
	_avant = ici
	var part := (ici / size).clampf(0.0, 1.0)
	_regard = _regard.lerp(Vector2.ZERO if fixe else (part - Vector2(0.5, 0.5)) * 2.0, 1.0 - exp(-dt * 3.0))
	var suit: bool = _souris < 2.5 and not fixe and not menu.fenetre_ouverte()
	var az := (part.x - 0.5) * 1.5 if suit else -0.12 + sin(_t * 0.06) * 0.42
	var el := 0.30 + (1.0 - part.y) * 0.42 if suit else 0.43 + 0.07 * sin(_t * 0.041)
	_az = _vers(_az, az + _regard.x * 0.12, dt, 4.0 if suit else 1.3)
	_el = _vers(_el, el * lerpf(0.35, 1.0, _aube), dt, 4.0 if suit else 2.0)
	_elan = _vers(_elan, 0.0, dt, 2.2)
	var but := Vector3(PAS[maxi(_vise, 0)] + _regard.x * 0.5 + sin(_t * 0.19) * 0.10, 0.06 * sin(_t * 0.27) - _regard.y * 0.16, 0.35 * sin(_t * 0.11) + _elan - (1.0 - _aube) * 2.2)
	_yeux = Vector3(_vers(_yeux.x, but.x, dt, 2.4), _vers(_yeux.y, but.y, dt, 2.4), _vers(_yeux.z, but.z, dt, 3.0))
	if _vise >= 0:
		_feuilles = _feuilles.lerp(_places_feuilles(), 1.0 - exp(-dt * 7.0))
	_paysage.fixe = fixe
	_paysage.regard = _regard
	var chaud := Vector3(1.0, 0.52, 0.26).lerp(Vector3(1.0, 0.80, 0.56), smoothstep(0.2, 1.0, _aube)) * smoothstep(0.02, 0.6, _aube)
	var flamme := (0.9 + 0.05 * sin(_t * 9.9) + 0.04 * sin(_t * 21.3) + 0.03 * sin(_t * 4.8)) * (0.35 + 0.65 * _aube)
	var valeurs := {"SO": Vector3(-1.0, _el, -_az).normalized(), "SU": chaud, "FC": Vector3(1.0, 0.42, 0.14) * flamme, "FL": flamme, "CA": _yeux, "ON": _onde,
		"T": fmod(_t, 211.0), "EN": _aube, "FP": _tesselles, "Q": _q, "LI": _feuilles}
	for m: ShaderMaterial in [_nef, _marbre, _poussiere]:
		for nom in valeurs:
			m.set_shader_parameter(nom, valeurs[nom])


## Images trop lentes pendant quelques secondes : la nef se dessine un cran plus petite.
func _peiner(dt: float) -> void:
	var limite := maxf(0.0215, 1.3 / Engine.max_fps if Engine.max_fps > 0 else 0.0)
	_lent = _lent * 0.97 + (0.03 if dt > limite else 0.0)
	_images += 1
	if _images > 150 and _lent > 0.55 and finesse > 0.5:
		finesse -= 0.25
		_images = 0
		_lent = 0.0
		_tailler()
