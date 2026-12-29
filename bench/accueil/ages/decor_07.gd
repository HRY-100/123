extends Control
## Accueil de l'Âge VII : le poste de commandement, la ville dans le noir derrière l'embrasure de béton.
## Le menu est écrit sur le cadran de verre d'un poste à lampes : l'aiguille rouge va à la station visée, le bouton
## d'accord tourne, l'œil magique se referme quand elle est accordée. Un clic dehors lance une fusée éclairante ;
## ailleurs, la terre tremble. Places données dans une image de 900 de haut.
## Le décor se calcule une fois ; sa lumière, dans une vue à part, plus petite si la carte graphique peine.

const Paysage := preload("res://bench/accueil/ages/paysage.gd")
const Kit := preload("res://bench/ui/kit.gd")
const H := 900.0
const STATIONS := [550, 490, 430, 375, 320, 260]   # mètres, écrits à droite du cadran

signal prete

var menu                             # ui/menu_accueil.gd
var fixe := false
var finesse := 1.0                   # part de la taille de l'écran où se dessine la lumière
var _paysage: Paysage
var _scene: SubViewport
var _image: TextureRect
var _encre: SubViewport
var _lettres: Control
var _poste: ShaderMaterial
var _relief: Array[SubViewport] = []
var _fait := []                      # ce pour quoi le décor a été calculé
var _k := 2.0
var _bandeau := 80.0
var _embrasure := Vector4.ZERO
var _cadran := Vector4.ZERO
var _oeil := Vector4.ZERO
var _bouton := Vector4.ZERO
var _stations: Array[Vector4] = []
var _vise := -1
var _jour := 0.0
var _chauffe := 0.0
var _aiguille := 0.0                 # sa hauteur, sa vitesse
var _elan := 0.0
var _ouvert := 1.0                   # œil magique
var _penche := 0.10                  # lampe : son angle, son élan
var _balance := 0.5
var _tremble := 0.0
var _sombre := 0.0
var _fusee := 99.0                   # secondes depuis la dernière
var _regard := Vector2.ZERO
var _t := 0.0
var _lent := 0.0
var _images := 0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paysage = Paysage.new(7)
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
	_poste = _matiere("poste_07")
	_poste.set_shader_parameter("lettres", _encre.get_texture())
	r.material = _poste
	_scene.add_child(r)
	_image = TextureRect.new()
	_image.set_anchors_preset(Control.PRESET_FULL_RECT)
	_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.texture = _scene.get_texture()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_image.material = m
	add_child(_image)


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


## Le menu a changé de place ou de texte, ou la fenêtre de taille. L'embrasure prend ce que laisse le poste.
func poser() -> void:
	if size.x < 10.0 or menu == null:
		return
	var l := size.x * _u()
	_k = clampf(l / 800.0, 1.3, 2.0)
	var k := _k
	_bandeau = menu.fronton() * _u()
	var coffre := _milieu(menu.coffre())
	_stations = []
	for i: int in menu.combien():
		_stations.append(_milieu(menu.place(i)))
	var haut := _stations[0].y - _stations[0].w - 10.0 * k
	var bas := _stations[-1].y + _stations[-1].w + 10.0 * k
	_cadran = Vector4(_stations[0].x, (haut + bas) * 0.5, _stations[0].z, (bas - haut) * 0.5)
	var x1 := _cadran.x + _cadran.z                       # à droite du cadran : l'œil, les lampes, le haut-parleur, le bouton
	var x2 := coffre.x + coffre.z
	var xr := (x1 + 12.0 * k + x2 - 15.0 * k) * 0.5
	var lr := (x2 - 15.0 * k - x1 - 12.0 * k) * 0.5 - 6.0 * k
	var oy := haut + 24.0 * k
	_oeil = Vector4(xr - lr + 20.0 * k, oy, 17.0 * k, 0.0)
	var lampes := Vector4(xr + 17.0 * k, oy, maxf(10.0, lr - 23.0 * k), 21.0 * k)
	var rayon := minf(lr * 0.86, 42.0 * k)
	_bouton = Vector4(xr, bas - rayon - 4.0 * k, rayon, 0.0)
	var y0 := oy + 34.0 * k
	var y1 := _bouton.y - rayon - 15.0 * k
	var toile := Vector4(xr, (y0 + y1) * 0.5, lr, (y1 - y0) * 0.5) if y1 - y0 > 30.0 else Vector4.ZERO
	var x3 := coffre.x + coffre.z + 16.0 * k
	var x4 := l - 18.0 * k
	_embrasure = Vector4((x3 + x4) * 0.5, _bandeau + 8.0 * k + (H * 0.80 - _bandeau - 12.0 * k) * 0.5, (x4 - x3) * 0.5 - 4.0 * k, (H * 0.80 - _bandeau - 12.0 * k) * 0.5)
	_paysage.position = Vector2(_embrasure.x - _embrasure.z, _embrasure.y - _embrasure.w) / _u() - Vector2(12, 12)
	_paysage.size = Vector2(_embrasure.z, _embrasure.w) * 2.0 / _u() + Vector2(24, 24)
	_paysage.horizon = Vector2((_embrasure.x - _embrasure.z * 0.24) / l, (_embrasure.y + _embrasure.w * 0.12) / H)
	_paysage.echelle = _embrasure.w * 1.93 / H
	var px := Vector2i(get_window().size).clamp(Vector2i(64, 64), Vector2i(2560, 1440))
	_encre.size = px
	_encre.size_2d_override = Vector2i(size)
	_lettres.queue_redraw()
	_encre.render_target_update_mode = SubViewport.UPDATE_ONCE
	var places := {"R": Vector2(l, H), "K": k, "TI": _bandeau, "YT": _embrasure.y + _embrasure.w + 10.0 * k, "EM": _embrasure, "RA": coffre, "VE": _cadran,
		"OE": _oeil, "TU": lampes, "HA": toile, "IN": _milieu(menu.pied())}
	for nom in places:
		_poste.set_shader_parameter(nom, places[nom])
	_tailler()
	_calculer(px.min(Vector2i(1920, 1080)), places)
	if _vise >= 0:
		_aiguille = _but()


func _tailler() -> void:
	_scene.size = Vector2i(Vector2(get_window().size) * finesse).clamp(Vector2i(64, 64), Vector2i(2560, 1440))
	_scene.size_2d_override = Vector2i(size)


## Le décor, calculé une fois, refait si l'écran ou le menu ont changé.
func _calculer(px: Vector2i, places: Dictionary) -> void:
	var pour := [px, places]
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
		var m := _matiere("taille_07")
		m.set_shader_parameter("sortie", sortie)
		for nom in places:
			m.set_shader_parameter(nom, places[nom])
		c.material = m
		v.add_child(c)
		_relief.append(v)
		_poste.set_shader_parameter(["relief", "couleur"][sortie], v.get_texture())


## En rouge les lettres, en bleu les graduations et les longueurs d'onde.
func _ecrire() -> void:
	if menu == null or _stations.is_empty():
		return
	menu.graver(_lettres, Color(1, 0, 0), Color(1, 0, 0))
	var bleu := Color(0, 0, 1)
	var u := _u()
	var k := _k / u
	var x := (_cadran.x - _cadran.z) / u + 9.0 * k
	var y0 := (_cadran.y - _cadran.w) / u + 8.0 * k
	var y1 := (_cadran.y + _cadran.w) / u - 8.0 * k
	var n := roundi((y1 - y0) / (5.4 * k))
	for i in n + 1:
		var y := lerpf(y0, y1, i / float(n))
		_lettres.draw_line(Vector2(x, y), Vector2(x + (5.0 if i % 5 else 10.0) * k, y), bleu, 0.9 * k, true)
	_lettres.draw_line(Vector2(x, y0), Vector2(x, y1), bleu, 0.9 * k, true)
	var f: Font = Kit.police("texte")
	var corps := maxi(8, int(9.5 * k))
	for i in _stations.size():
		var t := str(STATIONS[i % STATIONS.size()])
		var ou := Vector2((_cadran.x + _cadran.z) / u - 9.0 * k - f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, corps).x, _stations[i].y / u + corps * 0.36)
		_lettres.draw_string(f, ou, t, HORIZONTAL_ALIGNMENT_LEFT, -1, corps, bleu)


## L'aiguille s'arrête sous le mot choisi.
func _but() -> float:
	return _stations[_vise].y + _stations[_vise].w * 0.62


func viser(i: int, _figure: int) -> void:
	var premier := _vise < 0
	_vise = i
	if premier and not _stations.is_empty():
		_aiguille = _but()


func _dehors(q: Vector2) -> bool:
	return absf(q.x - _embrasure.x) < _embrasure.z and absf(q.y - _embrasure.y) < _embrasure.w


func toucher(p: Vector2) -> void:
	if fixe:
		return
	if _dehors(p * _u()):
		_fusee = 0.0
		_paysage.toucher(p)
	else:
		_trembler(0.8)


## Une bombe tombe près d'ici : la lampe balance, l'image tremble.
func _trembler(f: float) -> void:
	_tremble = maxf(_tremble, f)
	_balance += f * 0.9 * (-1.0 if randf() < 0.5 else 1.0)


static func _vers(a: float, b: float, dt: float, k: float) -> float:
	return lerpf(a, b, 1.0 - exp(-dt * k))


func _process(dt: float) -> void:
	if menu == null or size.x < 10.0 or _vise < 0 or _stations.is_empty():
		return
	_peiner(dt)
	var but := _but()
	var ouverte: bool = menu.fenetre_ouverte()
	if fixe:
		_jour = 1.0
		_chauffe = 1.0
		_aiguille = but
		_ouvert = 0.10
		_penche = 0.0
		_tremble = 0.0
		_fusee = 99.0
	else:
		_t += dt
		_jour = minf(1.0, _jour + dt / 2.0)
		_chauffe = _vers(_chauffe, 1.0 if _jour > 0.25 else 0.0, dt, 2.2)
		var pas := minf(dt, 0.03)
		_elan += ((but - _aiguille) * 150.0 - _elan * 15.0) * pas
		_aiguille += _elan * pas
		_ouvert = _vers(_ouvert, minf(1.0, absf(but - _aiguille) / (26.0 * _k)) * 0.9 + 0.10 + 0.05 * sin(_t * 7.0) * sin(_t * 2.3), dt, 14.0)
		_balance += (-_penche * 9.0 - _balance * 0.9) * pas
		_penche += _balance * pas
		_tremble = maxf(0.0, _tremble - dt * 2.6)
		_fusee += dt
	_sombre = _vers(_sombre, 1.0 if ouverte else 0.0, dt, 5.0)
	_regard = _regard.lerp(Vector2.ZERO if fixe else ((get_viewport().get_mouse_position() / size).clampf(0.0, 1.0) - Vector2(0.5, 0.5)) * 2.0, 1.0 - exp(-dt * 3.0))
	_paysage.fixe = fixe
	_paysage.regard = _regard
	var secousse := Vector2(sin(_t * 61.0) * 2.4, cos(_t * 53.0) * 3.0) * _tremble * _tremble
	_image.position = secousse
	var vacille := 0.45 if _tremble > 0.25 and randf() < 0.5 else 1.0
	var lampe := Vector4(_embrasure.x + _embrasure.z * 0.66 + sin(_penche) * 90.0 * _k, _bandeau + 58.0 * _k, _penche, vacille * minf(1.0, _chauffe * 1.1))
	var valeurs := {"T": fmod(_t, 311.0), "EN": _jour, "DT": _sombre, "ACC": _chauffe, "YN": _aiguille, "OUV": _ouvert, "EC": _tremble * 0.35,
		"LF": exp(-_fusee * 0.32) * smoothstep(0.0, 0.25, _fusee) if _fusee < 12.0 else 0.0, "LA": lampe, "S1": _stations[_vise],
		"BO": Vector4(_bouton.x, _bouton.y, _bouton.z, (_aiguille - _stations[0].y) / _k * 0.032)}
	for nom in valeurs:
		_poste.set_shader_parameter(nom, valeurs[nom])


## Images trop lentes pendant quelques secondes : la lumière se dessine un cran plus petite.
func _peiner(dt: float) -> void:
	var limite := maxf(0.0215, 1.3 / Engine.max_fps if Engine.max_fps > 0 else 0.0)
	_lent = _lent * 0.97 + (0.03 if dt > limite else 0.0)
	_images += 1
	if _images > 150 and _lent > 0.55 and finesse > 0.5:
		finesse -= 0.25
		_images = 0
		_lent = 0.0
		_tailler()
