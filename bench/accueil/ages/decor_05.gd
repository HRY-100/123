extends Control
## Accueil de l'Âge V : la table du cartographe, devant une fenêtre ouverte sur un port au crépuscule. Le
## menu est une carte marine : un port par bouton, au bord d'une côte. La loupe de laiton grave une vignette
## pour le port visé, un compas marche de l'un à l'autre ; la souris promène la loupe sur la mer, un clic
## fait tomber une tache d'encre. Places données dans une image de 900 de haut.
## La table, la feuille et la carte se calculent une fois ; le reste se dessine dans une vue à part, plus
## petite si la carte graphique peine.

const Paysage := preload("res://bench/accueil/ages/paysage.gd")
const Plume := preload("res://bench/accueil/ages/plume_05.gd")
const GRAVURES := "res://bench/accueil/ages/images/gravure_%d.jpg"   # coupole, galion, presse, rouages, sphère, phare : une par bouton
const LUNETTE := [-0.06, -0.03, 0.0, 0.03, 0.05, 0.08]              # où elle pointe pour chaque bouton
const H := 900.0
const BORD := 0.235                  # part de la largeur laissée à la fenêtre
const RAYON := 0.235                 # de la loupe, en parts de la hauteur

signal prete

var menu                             # ui/menu_accueil.gd
var fixe := false
var finesse := 1.0                   # part de la taille de l'écran où se dessine la table
var _paysage: Paysage
var _scene: SubViewport
var _image: TextureRect
var _encre: SubViewport
var _plume: Plume
var _rivage: SubViewport
var _cote: ShaderMaterial
var _table: ShaderMaterial
var _relief: Array[SubViewport] = []
var _fait := []                      # ce pour quoi la table a été calculée
var _feuille := Rect2()
var _coin := Rect2()                 # version et bouton des essais : la loupe ne s'y pose pas
var _r := 100.0
var _vise := -1
var _noms := [Vector4(0, 0, 1, 1), Vector4(0, 0, 1, 1)]   # nom quitté, nom choisi
var _q := 1.0
var _vg := 0.0
var _lo := Vector2.ZERO
var _pas := {}                       # le compas en marche : départ, arrivée, secondes, piqûres
var _piqures: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _taches: Array[Vector4] = []
var _tache := 0
var _lu := 0.0
var _jour := 0.0                     # la lumière gagne la table
var _sombre := 0.0
var _regard := Vector2.ZERO
var _souris := 9.0                   # secondes depuis le dernier mouvement de la souris
var _avant := Vector2(-1, -1)
var _t := 0.0
var _lent := 0.0
var _images := 0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_taches.resize(8)
	_paysage = Paysage.new(5)
	_paysage.horizon = Vector2(0.14, 0.60)
	_paysage.echelle = 0.5
	add_child(_paysage)
	_encre = _vue_neuve()
	_encre.size_2d_override_stretch = true
	_encre.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_plume = Plume.new()
	_plume.set_anchors_preset(Control.PRESET_FULL_RECT)
	_encre.add_child(_plume)
	_rivage = _vue_neuve()
	_rivage.use_hdr_2d = true
	_rivage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var c := ColorRect.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cote = _matiere("cote_05")
	c.material = _cote
	_rivage.add_child(c)
	_scene = _vue_neuve()
	_scene.transparent_bg = true
	_scene.size_2d_override_stretch = true
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	_table = _matiere("carte_05")
	_table.set_shader_parameter("plume", _encre.get_texture())
	_table.set_shader_parameter("cote", _rivage.get_texture())
	_table.set_shader_parameter("navire", load(GRAVURES % 1))
	r.material = _table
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
	return m


func _ready() -> void:
	for i in 4:
		await get_tree().process_frame
	prete.emit()


func _u() -> float:
	return H / maxf(size.y, 1.0)


func _a(r: Rect2) -> Rect2:
	return Rect2(r.position * _u(), r.size * _u())


func _milieu(r: Rect2) -> Vector4:
	var c := r.get_center()
	return Vector4(c.x, c.y, r.size.x * 0.5, r.size.y * 0.5)


## Le menu a changé de place ou de texte, ou la fenêtre de taille.
func poser() -> void:
	if size.x < 10.0 or menu == null:
		return
	var l := size.x * _u()
	var titre := _a(menu.entete())
	_feuille = Rect2(titre.position.x - 58.0, H * 0.045, 0.0, H * 0.91)
	_feuille.end.x = l * 0.974
	_coin = _a(menu.coin())
	_r = minf(H * RAYON, l * 0.105)
	_paysage.position = Vector2.ZERO
	_paysage.size = Vector2(ceilf(size.x * BORD) + 4.0, size.y)
	var ports := PackedVector2Array()
	var muets: Array[Vector4] = [_milieu(titre.grow(16.0)), _milieu(_a(menu.pied()).grow(9.0)), _milieu(_coin.grow(6.0))]
	for i: int in menu.combien():
		var m := _a(menu.mot(i))
		ports.append(Vector2(m.position.x - 20.0, m.get_center().y))
		muets.append(_milieu(m.grow_individual(8.0, 0.0, 8.0, 0.0)))
	while muets.size() < 9:
		muets.append(Vector4(-900, 0, 1, 1))
	_plume.menu = menu
	_plume.u = _u()
	_plume.tracer(_feuille, titre.grow_individual(24.0, 8.0, 24.0, 9.0), ports)
	var px := Vector2i(get_window().size).clamp(Vector2i(64, 64), Vector2i(2560, 1440))
	_encre.size = px
	_encre.size_2d_override = Vector2i(size)
	_plume.queue_redraw()
	_encre.render_target_update_mode = SubViewport.UPDATE_ONCE
	var pts := _plume.points()
	_cote.set_shader_parameter("points", ImageTexture.create_from_image(Image.create_from_data(pts.size(), 1, false, Image.FORMAT_RGBF, pts.to_byte_array())))
	_cote.set_shader_parameter("NP", pts.size())
	_cote.set_shader_parameter("R", Vector2(l, H))
	_rivage.size = Vector2i(roundi(l * 0.5), roundi(H * 0.5)).clamp(Vector2i(64, 64), Vector2i(1280, 720))
	_rivage.render_target_update_mode = SubViewport.UPDATE_ONCE
	var places := {"R": Vector2(l, H), "MA": _milieu(_feuille), "BT": l * BORD, "VI": muets, "CT": _milieu(_plume.cartouche.grow(7.0)), "KE": _plume.k}
	for nom in places:
		_table.set_shader_parameter(nom, places[nom])
	_tailler()
	_calculer(px.min(Vector2i(1920, 1080)))
	if _vise >= 0:
		_noms = [_nom(_vise), _nom(_vise)]
		if _lo == Vector2.ZERO:
			_lo = _halte(_vise)


func _tailler() -> void:
	_scene.size = Vector2i(Vector2(get_window().size) * finesse).clamp(Vector2i(64, 64), Vector2i(2560, 1440))
	_scene.size_2d_override = Vector2i(size)


## Table et feuille : calculées une fois, refaites si l'écran ou la feuille ont changé.
func _calculer(px: Vector2i) -> void:
	var pour := [px, _feuille]
	if pour == _fait:
		return
	_fait = pour
	for v in _relief:
		v.queue_free()
	_relief = []
	for sortie in 2:
		var v := _vue_neuve()
		v.size = px
		v.use_hdr_2d = sortie == 0
		v.transparent_bg = true
		v.render_target_update_mode = SubViewport.UPDATE_ONCE
		var c := ColorRect.new()
		c.size = px
		var m := _matiere("taille_05")
		m.set_shader_parameter("sortie", sortie)
		for nom in ["R", "MA", "BT"]:
			m.set_shader_parameter(nom, _table.get_shader_parameter(nom))
		c.material = m
		v.add_child(c)
		_relief.append(v)
		_table.set_shader_parameter(["relief", "couleur"][sortie], v.get_texture())


func _nom(i: int) -> Vector4:
	var m := _a(menu.mot(i))
	return Vector4(m.position.x - 3.0, m.position.y + 1.0, m.size.x + 8.0, m.size.y - 3.0)


func _port(i: int) -> Vector2:
	var m := _a(menu.mot(i))
	return Vector2(m.position.x - 20.0, m.get_center().y)


## Place de la loupe : à droite du port choisi, sans couvrir de nom.
func _halte(i: int) -> Vector2:
	return Vector2(_feuille.position.x + _feuille.size.x * 0.72, clampf(_port(i).y, _feuille.position.y + _r + 24.0, minf(_feuille.end.y, _coin.position.y) - _r - 16.0))


## Le bouton visé change : le compas marche jusqu'à lui, la loupe le rejoint et grave sa vignette.
func viser(i: int, _figure: int) -> void:
	if i == _vise or menu == null or size.x < 10.0:
		return
	var de := _vise
	_vise = i
	_table.set_shader_parameter("vignette", load(GRAVURES % i))
	_noms = [_nom(maxi(de, 0)), _nom(i)]
	_vg = 0.0
	if de < 0:
		_noms[0] = _noms[1]
		_lo = _halte(i)
		return
	_q = 0.0
	_pas = {"a": _port(de), "b": _port(i), "t": 0.0, "n": 0}
	_piqures.fill(Vector3.ZERO)


## Un clic sur la feuille : une goutte d'encre ; dehors : une étoile filante ; ailleurs, la lunette bouge.
func toucher(p: Vector2) -> void:
	var q := p * _u()
	if _feuille.has_point(q):
		_tache = (_tache + 1) % 8
		_taches[_tache] = Vector4(q.x, q.y, randf_range(5.0, 9.0), 1.0)
	elif q.x < size.x * _u() * BORD:
		_paysage.toucher(p)
	else:
		_lu += 0.12


static func _vers(a: float, b: float, dt: float, k: float) -> float:
	return lerpf(a, b, 1.0 - exp(-dt * k))


## Trois enjambées d'un port à l'autre, puis le compas se lève et s'en va.
func _marcher(dt: float) -> void:
	var pointes := Vector4.ZERO
	var tete := Vector4.ZERO
	if not _pas.is_empty():
		_pas.t += dt
		var u := minf(3.0, _pas.t / 0.30)
		var n := mini(2, int(u))
		var w := minf(1.0, u - n)
		var e := w * w * (3.0 - 2.0 * w)
		var x: Vector2 = (_pas.b - _pas.a) / 3.0
		var fixee: Vector2 = _pas.a + x * n
		var an := PI * (1.0 - e) * (-1.0 if n % 2 else 1.0)
		var plat := 1.0 if x.length() < 30.0 else minf(1.0, 58.0 / x.length())   # vue rasante : l'arc s'aplatit
		var libre := fixee + Vector2(x.x * cos(an) - x.y * sin(an) * plat, x.x * sin(an) * plat * 0.8 + x.y * cos(an))
		var leve := sin(PI * w)
		var fin := maxf(0.0, _pas.t - 1.15) / 0.45
		var m := (fixee + libre) * 0.5
		pointes = Vector4(fixee.x, fixee.y, libre.x, libre.y)
		tete = Vector4(m.x + 34.0, m.y - 56.0 - leve * 6.0 - fin * 50.0, leve, clampf(minf(1.0, _pas.t * 9.0) - fin, 0.0, 1.0))
		if _pas.n < 4 and _pas.n < n + (1 if w > 0.95 else 0):
			var ici: Vector2 = _pas.a + x * (_pas.n + 1)
			_piqures[_pas.n] = Vector3(ici.x, ici.y, 1.0)
			_pas.n += 1
		if fin >= 1.0:
			_pas = {}
	else:
		for i in 4:
			_piqures[i].z = maxf(0.0, _piqures[i].z - dt * 0.5)
	_table.set_shader_parameter("DV", pointes)
	_table.set_shader_parameter("DW", tete)
	_table.set_shader_parameter("PR", _piqures)


func _process(dt: float) -> void:
	if menu == null or size.x < 10.0 or _vise < 0:
		return
	_peiner(dt)
	if fixe:
		_jour = 1.0
		_q = 1.0
		_vg = 1.0
		_pas = {}
	else:
		_t += dt
	_jour = minf(1.0, _jour + dt / 2.0)
	_q = minf(1.0, _q + dt / 0.8)
	_sombre = _vers(_sombre, 1.0 if menu.fenetre_ouverte() else 0.0, dt, 5.0)
	var ici := get_viewport().get_mouse_position()
	_souris = 0.0 if ici != _avant and _avant.x >= 0.0 else _souris + dt
	_avant = ici
	_regard = _regard.lerp(Vector2.ZERO if fixe else ((ici / size).clampf(0.0, 1.0) - Vector2(0.5, 0.5)) * 2.0, 1.0 - exp(-dt * 3.0))
	# la loupe suit la souris sur la mer ; sinon elle rejoint le port visé
	var halte := _halte(_vise)
	var q := ici * _u()
	var suit: bool = _souris < 1.7 and not fixe and not menu.fenetre_ouverte() and q.x > halte.x - _r * 1.5 and _feuille.has_point(q)
	var but := Vector2(clampf(q.x, _feuille.position.x + _r * 0.7, _feuille.end.x - _r * 0.7), maxf(_feuille.position.y + _r, q.y)) if suit else halte + Vector2(sin(_t * 0.4) * 2.5, cos(_t * 0.33) * 2.0)
	_lo = but if fixe else _lo.lerp(but, 1.0 - exp(-dt * (11.0 if suit else 4.2)))
	_vg = _vers(_vg, 1.0 if not suit and _lo.distance_to(halte) < 26.0 and _jour > 0.5 else 0.0, dt, 9.0 if suit else 2.6)
	_marcher(dt)
	for i in 8:   # l'encre sèche en vingt secondes
		if _taches[i].w > 0.0:
			_taches[i].z += dt * maxf(0.0, _taches[i].w - 0.95) * 80.0
			_taches[i].w = maxf(0.0, _taches[i].w - dt / 22.0)
	var l := size.x * _u()
	_lu = _vers(_lu, LUNETTE[_vise] + sin(_t * 0.07) * 0.03 + _regard.x * 0.05, 9.0 if fixe else dt, 1.5)
	var pied := Vector2(l * (BORD + 0.085), H * 1.06)
	var bout := pied + Vector2.from_angle(-1.86 + _lu) * H * 0.86
	var m := _feuille.get_center()
	var d := _feuille.size * 0.5
	_paysage.fixe = fixe
	_paysage.regard = _regard
	var valeurs := {"T": fmod(_t, 211.0), "EN": _jour, "SO": _sombre, "VG": _vg, "Q": _q * _q * (3.0 - 2.0 * _q), "S0": _noms[0], "S1": _noms[1],
		"LO": Vector3(_lo.x, _lo.y, _r), "BL": _taches, "LU": Vector4(pied.x, pied.y, bout.x, bout.y),
		"NA": Vector3(m.x + d.x * (0.42 + 0.26 * sin(_t * 0.037)), m.y + d.y * (0.10 + 0.5 * sin(_t * 0.053 + 1.0)), 27.0 * _plume.k),
		"CAM": Vector2.ZERO if fixe else Vector2(_regard.x * 3.0 + sin(_t * 0.2) * 0.8, _regard.y * 2.4)}
	for nom in valeurs:
		_table.set_shader_parameter(nom, valeurs[nom])


## Images trop lentes pendant quelques secondes : la table se dessine un cran plus petite.
func _peiner(dt: float) -> void:
	var limite := maxf(0.0215, 1.3 / Engine.max_fps if Engine.max_fps > 0 else 0.0)
	_lent = _lent * 0.97 + (0.03 if dt > limite else 0.0)
	_images += 1
	if _images > 150 and _lent > 0.55 and finesse > 0.5:
		finesse -= 0.25
		_images = 0
		_lent = 0.0
		_tailler()
