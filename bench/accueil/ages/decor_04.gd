extends Control
## Accueil de l'Âge IV : la grande salle d'un château, la nuit, sous l'orage. Le menu est une porte de
## chêne ferrée : la penture du bouton visé rougit, et le vitrail se recompose pour lui. La lune suit la
## souris. Places données dans une image de 900 de haut.
## La pierre et le bois se calculent une fois ; la salle se dessine dans une vue à part, plus petite
## si la carte graphique peine.

const Paysage := preload("res://bench/accueil/ages/paysage.gd")
const IMAGES := "res://bench/accueil/ages/images/vitrail_%d_%s.png"
const VITRAUX := [0, 4, 1, 2, 3, 4, 5]   # un par bouton : château, épée, moulin, livre, enclume, épée, faucon
const POUSSIERE := 200
const GERBES := 4                    # comme dans eclats_04.gdshader
const PAR := 72
const H := 900.0

signal prete


## Le menu forgé : rouge, les pentures ; vert, les mots ; bleu, le titre.
class Mots extends Control:
	var decor
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
		if decor and decor.menu:
			decor.forger(self)
			decor.menu.graver(self, Color(0, 0, 1), Color(1, 1, 0))


var menu                             # ui/menu_accueil.gd
var fixe := false
var finesse := 1.0                   # part de la taille de l'écran où se dessine la salle
var _scene: SubViewport
var _image: TextureRect
var _dehors: SubViewport
var _paysage: Paysage
var _salle: ShaderMaterial
var _eclats: ShaderMaterial
var _grains: MultiMeshInstance2D
var _mots: SubViewport
var _relief: Array[SubViewport] = []
var _fait := []                      # ce pour quoi le relief a été calculé
var _porte := Rect2()
var _fenetre := Vector3.ONE          # milieu, haut, échelle
var _vue := Rect2(0, 0, 1, 1)        # place du paysage
var _vise := -1
var _k0 := 0                         # vitrail qui s'en va, vitrail qui vient
var _k1 := 0
var _pg := -0.25
var _lune := 0.0
var _chaud := PackedFloat32Array([1.1, 1.05, 1.0, 0.92, 0.86, 0.8, 0.74, 0.7])
var _front := 9999.0                 # jusqu'où la penture visée a chauffé
var _flammes := Vector2.ZERO
var _lp := Vector2.ZERO
var _regard := Vector2.ZERO
var _souris := 9.0                   # secondes depuis le dernier mouvement de la souris
var _avant := Vector2(-1, -1)
var _gerbes: Array[Vector4] = [Vector4(0, 0, 9, 0), Vector4(0, 0, 9, 1), Vector4(0, 0, 9, 2), Vector4(0, 0, 9, 3)]
var _gerbe := 0
var _orage := Vector3(-3.0, 0.8, 0.5)   # l'éclair : secondes depuis lui, force, place
var _t := 0.0
var _lent := 0.0
var _images := 0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dehors = _vue_neuve()
	_paysage = Paysage.new(4)
	_paysage.horizon = Vector2(0.5, 0.80)
	_paysage.echelle = 1.24
	_paysage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dehors.add_child(_paysage)
	_mots = _vue_neuve()
	_mots.size_2d_override_stretch = true
	_mots.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var m := Mots.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.decor = self
	_mots.add_child(m)
	_scene = _vue_neuve()
	_scene.size_2d_override_stretch = true
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	_salle = _matiere("salle_04")
	_salle.set_shader_parameter("dehors", _dehors.get_texture())
	_salle.set_shader_parameter("mots", _mots.get_texture())
	r.material = _salle
	_scene.add_child(r)
	_grains = MultiMeshInstance2D.new()
	var mm := MultiMesh.new()
	mm.mesh = QuadMesh.new()
	mm.instance_count = GERBES * PAR + POUSSIERE
	_grains.multimesh = mm
	_eclats = _matiere("eclats_04")
	_grains.material = _eclats
	RenderingServer.canvas_item_set_custom_rect(_grains.get_canvas_item(), true, Rect2(0, 0, 4000, 2000))   # sinon jugés hors de l'écran
	_scene.add_child(_grains)
	_image = TextureRect.new()
	_image.set_anchors_preset(Control.PRESET_FULL_RECT)
	_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.texture = _scene.get_texture()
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


func _pour_tous(valeurs: Dictionary) -> void:
	for m: ShaderMaterial in [_salle, _eclats]:
		for nom in valeurs:
			m.set_shader_parameter(nom, valeurs[nom])


## Le menu a changé de place ou de texte, ou la fenêtre de taille.
func poser() -> void:
	if size.x < 10.0 or menu == null:
		return
	var l := size.x * _u()
	var mur: float = menu.mur() * _u()
	var liste := _liste()
	_porte = Rect2(liste.position.x * 0.36, (menu.entete().end.y + 12.0) * _u(), 0.0, 0.0)
	_porte.end = Vector2(mur, H + 20.0)
	var k := minf((l - mur) / 344.0, H / 392.0)
	_fenetre = Vector3(mur + (l - mur) * 0.5, (H - 374.0 * k) * 0.55, k)
	var hs := 248.0 * k   # la ville se place au cœur de la rose
	_vue = Rect2(_fenetre.x - hs * 16.0 / 9.0 * 0.611, _fenetre.y + 88.0 * k - hs * 0.342, hs * 16.0 / 9.0, hs)
	_dehors.size = Vector2i(_vue.size * size.y / H).clamp(Vector2i(64, 36), Vector2i(1280, 720))
	_grains.scale = Vector2.ONE / _u()
	var cote := minf(196.0 * k, (l - mur) * 0.5 - 26.0)
	var milieu := _porte.get_center()
	var large := maxf(_porte.size.x, _porte.size.y)
	_pour_tous({"R": Vector2(l, H), "WI": _fenetre, "PO": Vector4(milieu.x, milieu.y, _porte.size.x * 0.5, _porte.size.y * 0.5)})
	var places := {"LR": Vector4(liste.position.x, liste.position.y, liste.size.x, liste.size.y), "NB": menu.combien(),
		"FD": Vector4(_vue.position.x, _vue.position.y, _vue.size.x, _vue.size.y),
		"CD": Vector4(_fenetre.x - cote, _fenetre.y + 262.0 * k, _fenetre.x + cote, _fenetre.y + 262.0 * k),
		"PJ": Vector4(milieu.x, milieu.y, large * 1.1, large)}
	for nom in places:
		_salle.set_shader_parameter(nom, places[nom])
	if _lp == Vector2.ZERO:
		_lp = Vector2(_fenetre.x, _fenetre.y - 120.0 * k)
	_tailler()
	_mots.size = Vector2i(get_window().size).clamp(Vector2i(64, 64), Vector2i(2560, 1440))
	_mots.size_2d_override = Vector2i(size)
	_mots.get_child(0).queue_redraw()
	_mots.render_target_update_mode = SubViewport.UPDATE_ONCE
	_calculer(Vector2i(get_window().size).clamp(Vector2i(64, 64), Vector2i(1920, 1080)))


func _tailler() -> void:
	_scene.size = Vector2i(Vector2(get_window().size) * finesse).clamp(Vector2i(64, 64), Vector2i(2560, 1440))
	_scene.size_2d_override = Vector2i(size)


## Pierre, remplage et chêne : calculés une fois, refaits si l'écran ou la porte ont changé.
func _calculer(px: Vector2i) -> void:
	var pour := [px, _porte, _fenetre]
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
		var m := _matiere("taille_04")
		m.set_shader_parameter("sortie", sortie)
		for nom in ["R", "WI", "PO"]:
			m.set_shader_parameter(nom, _salle.get_shader_parameter(nom))
		c.material = m
		v.add_child(c)
		_relief.append(v)
		_salle.set_shader_parameter(["relief", "couleur"][sortie], v.get_texture())


func _liste() -> Rect2:
	var r: Rect2 = menu.place(0)
	r = r.merge(menu.place(menu.combien() - 1))
	return Rect2(r.position * _u(), r.size * _u())


## Les pentures, dans le repère du menu : une bande qui s'amincit, deux volutes, une fourche.
func forger(c: CanvasItem) -> void:
	var x0 := _porte.position.x / _u() + 3.0
	for i in menu.combien():
		var r: Rect2 = menu.place(i)
		var y := r.get_center().y
		var h := minf(34.0 / _u(), r.size.y * 0.66)
		var e := h / 34.0
		var x1 := _porte.end.x / _u() - (34.0 if i % 2 else 10.0) * e - 8.0 * e
		var bande := PackedVector2Array([Vector2(x0, y - h * 0.56), Vector2(x0 + 22.0 * e, y - h * 0.5), Vector2(x1 - 46.0 * e, y - h * 0.40), Vector2(x1 - 14.0 * e, y - h * 0.18), Vector2(x1 + 6.0 * e, y),
			Vector2(x1 - 14.0 * e, y + h * 0.18), Vector2(x1 - 46.0 * e, y + h * 0.40), Vector2(x0 + 22.0 * e, y + h * 0.5), Vector2(x0, y + h * 0.56)])
		c.draw_colored_polygon(bande, Color.RED)
		bande.append(bande[0])
		c.draw_polyline(bande, Color(1, 0, 0, 0.5), 2.0 * e, true)
		var rayon := minf(8.5 * e, (r.size.y - h * 0.6) * 0.24)
		for s: float in [-1.0, 1.0]:
			var volute := PackedVector2Array()
			for n in 35:
				var a := n / 34.0 * 5.2
				var q := rayon * (1.0 - n / 34.0 * 0.80)
				volute.append(Vector2(x1 - 40.0 * e + sin(a) * q, y + s * (h * 0.34 + rayon - cos(a) * q)))
			c.draw_polyline(volute, Color.RED, 3.4 * e, true)
			var fourche := PackedVector2Array()
			for n in 9:
				var t := n / 8.0
				fourche.append(Vector2(x1 - 14.0 * e, y + s * 3.0 * e).lerp(Vector2(x1 - 2.0 * e, y + s * h * 0.5), t).lerp(Vector2(x1 - 2.0 * e, y + s * h * 0.5).lerp(Vector2(x1 + 8.0 * e, y + s * h * 0.30), t), t))
			c.draw_polyline(fourche, Color.RED, 3.0 * e, true)


func _gerbe_en(p: Vector2) -> void:
	if fixe:
		return
	_gerbe = (_gerbe + 1) % GERBES
	_gerbes[_gerbe] = Vector4(p.x, p.y, 0.0, randf_range(0.0, 60.0))


func _poser_vitraux() -> void:
	for n in 2:
		var k: int = [_k0, _k1][n]
		var verre: Texture2D = load(IMAGES % [k, "verre"])
		for m: ShaderMaterial in [_salle, _eclats]:
			m.set_shader_parameter("verre%d" % n, verre)
		_salle.set_shader_parameter("plomb%d" % n, load(IMAGES % [k, "plomb"]))


## Le bouton visé change : sa penture rougit depuis le gond, et le vitrail se recompose.
func viser(i: int, _figure: int) -> void:
	if i == _vise or menu == null or size.x < 10.0:
		return
	var premier := _vise < 0
	_vise = i
	var k: int = VITRAUX[i]
	if premier:
		_k0 = (k + 3) % 6
		_k1 = k
		_poser_vitraux()
		return
	_front = _porte.position.x - 20.0
	_gerbe_en(Vector2(_porte.position.x + 16.0, menu.place(i).get_center().y * _u()))
	if k != _k1:
		if _pg > 0.5:
			_k0 = _k1
			_pg = 0.0
		_k1 = k
		_poser_vitraux()


## Un clic : la porte sonne sous le marteau ; dans la rose, la foudre tombe.
func toucher(p: Vector2) -> void:
	var q := p * _u()
	if _porte.has_point(q):
		_gerbe_en(q)
		var l := _liste()
		var i := clampi(int((q.y - l.position.y) / l.size.y * menu.combien()), 0, menu.combien() - 1)
		_chaud[i] = maxf(_chaud[i], 0.62)
	elif Vector2(q.x - _fenetre.x, q.y - _fenetre.y - 88.0 * _fenetre.z).length() < 60.0 * _fenetre.z:
		_orage = Vector3(0.0, randf_range(0.9, 1.3), ((q.x - _vue.position.x) / _vue.size.x - 0.5) * 16.0 / 9.0 / 1.24)
	else:
		_gerbe_en(q)


static func _vers(a: float, b: float, dt: float, k: float) -> float:
	return lerpf(a, b, 1.0 - exp(-dt * k))


## La foudre éclaire en trois coups de plus en plus faibles, puis se tait quelques secondes.
func _foudre(dt: float) -> float:
	_orage.x += dt
	var x := _orage.x
	if x > 1.2:
		_orage = Vector3(-randf_range(3.0, 10.0), randf_range(0.55, 1.0), randf_range(-1.0, 1.0))
	if x <= 0.0 or fixe:
		return 0.0
	return _orage.y * maxf(exp(-x * 11.0), maxf(0.75 * exp(-(x - 0.13) * 13.0) if x > 0.13 else 0.0, 0.55 * exp(-(x - 0.34) * 5.0) if x > 0.34 else 0.0))


func _process(dt: float) -> void:
	if menu == null or size.x < 10.0:
		return
	_peiner(dt)
	if fixe:
		_lune = 1.0
		_pg = 1.0
		_front = 9999.0
	else:
		_t += dt
	_lune = minf(1.0, _lune + dt / 2.2)
	_pg = minf(1.0, _pg + dt / 1.5)
	_front = minf(9999.0, _front + dt * 1100.0)
	for i in menu.combien():
		_chaud[i] = _vers(_chaud[i], 0.70 + 0.04 * sin(_t * 2.1), 9.0 if fixe else dt, 3.2) if i == _vise else _vers(_chaud[i], 0.0, 9.0 if fixe else dt, 0.95)
	for i in GERBES:
		_gerbes[i].z += dt
	for i in 2:
		var vacille := 0.9 + 0.05 * sin(_t * (8.8 + i) + i * 7.0) + 0.04 * sin(_t * 19.0 + i * 5.0) + 0.03 * sin(_t * 4.2 + i)
		_flammes[i] = _vers(_flammes[i], vacille if _lune > [0.04, 0.16][i] else 0.0, 9.0 if fixe else dt, 9.0)
	var ici := get_viewport().get_mouse_position()
	_souris = 0.0 if ici != _avant and _avant.x >= 0.0 else _souris + dt
	_avant = ici
	var part := (ici / size).clampf(0.0, 1.0)
	_regard = _regard.lerp(Vector2.ZERO if fixe else (part - Vector2(0.5, 0.5)) * 2.0, 1.0 - exp(-dt * 3.0))
	var suit: bool = _souris < 2.5 and not fixe and not menu.fenetre_ouverte()
	var k := _fenetre.z
	var but := Vector2(ici.x * _u(), _fenetre.y + (-170.0 + part.y * 150.0) * k) if suit else Vector2(_fenetre.x + sin(_t * 0.07) * 120.0 * k + _regard.x * 60.0, _fenetre.y + (-120.0 + 22.0 * sin(_t * 0.05)) * k)
	_lp = _lp.lerp(but, 1.0 - exp(-dt * (4.0 if suit else 1.2)))
	_paysage.fixe = fixe
	_paysage.regard = _regard
	_paysage.material.set_shader_parameter("FO", Vector2(_foudre(dt), _orage.z))
	_pour_tous({"T": fmod(_t, 211.0), "EN": _lune * _lune, "PG": _pg, "LP": _lp})
	_eclats.set_shader_parameter("GE", _gerbes)
	_salle.set_shader_parameter("CH", _chaud)
	_salle.set_shader_parameter("XF", Vector2(_vise, _front))
	_salle.set_shader_parameter("TI", _flammes)
	_salle.set_shader_parameter("CAM", Vector2.ZERO if fixe else Vector2(_regard.x * 4.0 + sin(_t * 0.2), _regard.y * 3.0 + cos(_t * 0.17)))


## Images trop lentes pendant quelques secondes : la salle se dessine un cran plus petite.
func _peiner(dt: float) -> void:
	var limite := maxf(0.0215, 1.3 / Engine.max_fps if Engine.max_fps > 0 else 0.0)
	_lent = _lent * 0.97 + (0.03 if dt > limite else 0.0)
	_images += 1
	if _images > 150 and _lent > 0.55 and finesse > 0.5:
		finesse -= 0.25
		_images = 0
		_lent = 0.0
		_tailler()
