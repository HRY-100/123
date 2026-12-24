extends Control
## Accueil de l'Âge I : la paroi d'une grotte, éclairée à la torche, ouverte sur la steppe. Le menu
## est peint sur la roche ; à côté, une peinture se trace pour le bouton visé. Une fenêtre qui
## s'ouvre est portée par une dalle de pierre. La torche suit la souris.
## Toutes les places sont données à la paroi dans une image de 900 de haut.

const Kit := preload("res://bench/ui/kit.gd")
const Paysage := preload("res://bench/accueil/ages/paysage.gd")
const IMAGES := "res://bench/accueil/ages/images/peinture_%d_%s.png"
const H := 900.0
const DALLE_S := 0.52                # la dalle sort du mur [PI]
const TRACE_S := 1.75                # une peinture se trace

signal prete                         # la roche est calculée : l'image peut se montrer

## Le menu gravé : rouge, le titre ; vert, les mots et les encoches qui les numérotent.
class Mots extends Control:
	var menu
	func _draw() -> void:
		if menu:
			menu.graver(self, Color(1, 0, 0), Color(0, 1, 0))


## Poussières dans la lumière, braises du foyer, pigment soufflé.
class Grains extends Control:
	var paroi
	var tache: Texture2D
	func _draw() -> void:
		paroi.semer(self)


var menu                             # ui/menu_accueil.gd
var fixe := false
var _paysage: Paysage
var _roche: ColorRect
var _m: ShaderMaterial
var _grains: Grains
var _vues: Array[SubViewport] = []
var _mots: SubViewport
var _calcul := 0                     # numéro du dernier calcul de la roche demandé
var _t := 0.0
var _vise := -1
var _avant := -1
var _depuis := 9.0                   # secondes depuis le changement de choix
var _torche := Vector3(200, 700, 70)
var _eclat := 0.0
var _foyer := 0.0
var _allume := 0.0
var _passage := 1.0
var _trace := 0.0
var _trace_avant := 1.0
var _dalle := 0.0
var _d := Vector4(0, 0, 1, 1)
var _souris := Vector2(-1, -1)
var _souris_t := -9.0
var _bouffees := []                  # [centre, étendue, nombre, couleur, âge, poids]
var _doigts := PackedVector4Array()
var _doigt := 0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_doigts.resize(12)
	_paysage = Paysage.new(1)
	_paysage.horizon = Vector2(0.77, 0.37)
	_paysage.echelle = 0.56
	add_child(_paysage)
	_roche = ColorRect.new()
	_roche.set_anchors_preset(Control.PRESET_FULL_RECT)
	_roche.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_m = ShaderMaterial.new()
	_m.shader = load("res://bench/accueil/ages/paroi.gdshader")
	_roche.material = _m
	_roche.visible = false
	add_child(_roche)
	_grains = Grains.new()
	_grains.paroi = self
	_grains.set_anchors_preset(Control.PRESET_FULL_RECT)
	_grains.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_grains.material = add
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = [Color.WHITE, Color(1, 1, 1, 0)]
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.width = 16
	g.height = 16
	_grains.tache = g
	add_child(_grains)
	_mots = SubViewport.new()
	_mots.transparent_bg = true
	_mots.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var mots := Mots.new()
	mots.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mots.add_child(mots)
	add_child(_mots)


func _largeur() -> float:
	return H * size.x / maxf(size.y, 1.0)


func _u() -> float:
	return H / maxf(size.y, 1.0)


func _ouverture() -> Vector4:
	return Vector4(_largeur() * 0.815, H * 0.35, _largeur() * 0.2, H * 0.3)


## Place de la peinture : entre le menu et l'ouverture.
func _cadre() -> Vector4:
	var s := minf(_largeur() * 0.33 / 300.0, H * 0.42 / 180.0)
	return Vector4(_largeur() * 0.462 - 150.0 * s, H * 0.60 - 90.0 * s, 300.0 * s, 180.0 * s)


func _rect(i: int) -> Vector4:
	var r: Rect2 = menu.place(i)
	return Vector4(r.position.x - 24.0, r.position.y + 5.0, maxf(r.size.x + 90.0, size.y * 0.42), r.size.y - 10.0) * _u()   # le trait dépasse les mots


## Le menu a changé de place ou de texte : on regrave, et la roche se refait si l'écran a changé.
func poser() -> void:
	if size.x < 10.0 or menu == null:
		return
	var px := Vector2i(get_window().size).clamp(Vector2i(64, 64), Vector2i(2560, 1440))
	_paysage.position = Vector2(size.x * 0.44, 0.0)
	_paysage.size = Vector2(size.x * 0.56, size.y * 0.74)
	var mots: Mots = _mots.get_child(0)
	mots.menu = menu
	_mots.size = px
	_mots.size_2d_override = Vector2i(size)
	_mots.size_2d_override_stretch = true
	mots.queue_redraw()
	_mots.render_target_update_mode = SubViewport.UPDATE_ONCE
	_m.set_shader_parameter("mots", _mots.get_texture())
	_m.set_shader_parameter("R", Vector2(_largeur(), H))
	_m.set_shader_parameter("TR", _ouverture())
	_m.set_shader_parameter("cadre", _cadre())
	if _vise >= 0:
		_m.set_shader_parameter("choix", _rect(_vise))
		_m.set_shader_parameter("choix_avant", _rect(maxi(_avant, 0)))
	_tailler(px)


func _tailler(px: Vector2i) -> void:
	px = px.clamp(Vector2i(64, 64), Vector2i(1920, 1080))
	if get_meta("taille", Vector2i.ZERO) == px:
		return
	set_meta("taille", px)
	_calcul += 1
	var ce := _calcul
	for v in _vues:
		v.queue_free()
	_vues = []
	var menu_haut := _rect(0)
	var menu_bas := _rect(menu.combien() - 1)
	for sortie in 2:
		var v := SubViewport.new()
		v.size = px
		v.use_hdr_2d = true
		v.transparent_bg = true
		v.render_target_update_mode = SubViewport.UPDATE_ONCE
		var c := ColorRect.new()
		c.size = px
		var m := ShaderMaterial.new()
		m.shader = load("res://bench/accueil/ages/taille.gdshader")
		m.set_shader_parameter("sortie", sortie)
		m.set_shader_parameter("R", Vector2(_largeur(), H))
		m.set_shader_parameter("S", maxf(400.0, H * 0.72))
		m.set_shader_parameter("TR", _ouverture())
		m.set_shader_parameter("PA", _cadre())
		m.set_shader_parameter("ME", Vector4(menu_haut.x, menu_haut.y, 420.0, menu_bas.y + menu_bas.w - menu_haut.y))
		c.material = m
		v.add_child(c)
		add_child(v)
		_vues.append(v)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if ce != _calcul or not is_inside_tree():
		return
	for i in 2:
		var im := _vues[i].get_texture().get_image()
		if i == 0:
			im.generate_mipmaps()   # la hauteur se lit aussi en plus flou : ombres et grandes pentes
		_m.set_shader_parameter(["relief", "couleur"][i], ImageTexture.create_from_image(im))
		_vues[i].queue_free()
	_vues = []
	_roche.visible = true
	prete.emit()


## Le bouton visé change : le trait d'ocre passe de l'un à l'autre, puis sa peinture se trace.
func viser(i: int, figure: int) -> void:
	if i == _vise or menu == null or size.x < 10.0:
		return
	_avant = i if _vise < 0 else _vise
	_vise = i
	_depuis = 0.0
	_passage = 0.0 if _avant != i else 1.0
	_m.set_shader_parameter("choix_avant", _rect(_avant))
	_m.set_shader_parameter("choix", _rect(i))
	var f0: int = get_meta("figure", figure)
	set_meta("figure", figure)
	if f0 != figure and _trace > 0.2:
		_trace_avant = 0.0
		var c := _cadre()
		_souffler(Vector2(c.x + c.z * 0.5, c.y + c.w * 0.5), Vector2(c.z * 0.72, c.w * 0.6), 110, Color(0.42, 0.15, 0.07), 90.0)
	if f0 != figure or _trace == 0.0:
		_trace = 0.0
	for k in 2:
		_m.set_shader_parameter(["encre_avant", "encre"][k], load(IMAGES % [[f0, figure][k], "encre"]))
		_m.set_shader_parameter(["ordre_avant", "ordre"][k], load(IMAGES % [[f0, figure][k], "ordre"]))
	if fixe:
		_passage = 1.0
		_trace = 1.0
		_trace_avant = 1.0


func _souffler(c: Vector2, etendue: Vector2, n: int, col: Color, poids: float) -> void:
	if fixe:
		return
	_bouffees.append([c, etendue, n, col, 0.0, poids, randf() * 100.0])
	if _bouffees.size() > 6:
		_bouffees.pop_front()


## Clic : une trace de doigt sur la roche, une rafale dehors.
func toucher(p: Vector2) -> void:
	var o := _ouverture()
	var q := p * _u()
	if ((q - Vector2(o.x, o.y)) / Vector2(o.z, o.w)).length() < 0.95:
		_paysage.toucher(p)
		return
	_doigts[_doigt % 12] = Vector4(q.x, q.y, randf_range(8.5, 11.5), 1.0)
	_doigt += 1
	_souffler(q, Vector2(12, 12), 50, Color(0.62, 0.2, 0.07), 40.0)


## Où va la torche : vers la fenêtre, la souris, le bouton visé, le tracé, ou elle erre.
func _cible() -> Array:
	var c := _cadre()
	if _dalle > 0.0 and menu.dalle().has_area():
		return [Vector3(_d.x + sin(_t * 0.5) * _d.z * 0.45, _d.y - _d.w * 0.42 + cos(_t * 0.37) * 14.0, 232.0), 3.6]
	if _t - _souris_t < 2.0:
		return [Vector3(_souris.x * _u(), _souris.y * _u() - 26.0, 118.0), 11.0]
	if _depuis < 0.28 and _vise >= 0:
		var r := _rect(_vise)
		return [Vector3(r.x + r.z * 0.5, r.y - 6.0, 92.0), 13.0]
	if _trace < 1.0:
		return [Vector3(c.x + c.z * (0.5 + 0.36 * sin(_trace * 7.4 - 1.2)), c.y + c.w * (0.42 + 0.26 * cos(_trace * 5.1)), 104.0), 7.0]
	return [Vector3(c.x + c.z * (0.5 + 0.2 * sin(_t * 0.33)), c.y + c.w * (0.62 + 0.12 * sin(_t * 0.47)), 138.0), 2.2]


static func _flamme(t: float) -> float:
	return 0.9 + 0.05 * sin(t * 11.0) + 0.04 * sin(t * 23.7) + 0.03 * sin(t * 5.3)


func _process(dt: float) -> void:
	if not _roche.visible:
		return
	_t += dt
	_depuis += dt
	var s := get_viewport().get_mouse_position()
	if s.distance_to(_souris) > 1.0:
		_souris_t = _t if _souris.x >= 0.0 else -9.0
		_souris = s
	var regard := ((s / size - Vector2(0.5, 0.5)) * 2.0).clampf(-1.0, 1.0)
	_paysage.fixe = fixe
	_paysage.regard = _paysage.regard.lerp(Vector2.ZERO if fixe else regard, 1.0 - exp(-dt * 3.0))
	_allume = minf(1.0, _allume + dt / 1.1)
	_passage = minf(1.0, _passage + dt / 0.42)
	_trace_avant = minf(1.0, _trace_avant + dt / 0.75)
	if _depuis > 0.24:
		_trace = minf(1.0, _trace + dt / TRACE_S)
	_eclat = lerpf(_eclat, 1.0, 1.0 - exp(-dt * 3.2))
	_foyer = lerpf(_foyer, 1.0, 1.0 - exp(-dt * 1.4))
	for i in 12:
		_doigts[i].w = maxf(0.0, _doigts[i].w - dt / 26.0)
	var r: Rect2 = menu.dalle()
	if r.has_area():
		var c := r.get_center() * _u()
		_d = Vector4(c.x, c.y, r.size.x * 0.5 * _u() + 14.0, r.size.y * 0.5 * _u() + 14.0)
	_dalle = 1.0 if fixe and r.has_area() else clampf(_dalle + (dt if r.has_area() else -dt * 1.3) / DALLE_S, 0.0, 1.0)
	var but := _cible()
	for i in 3:
		_torche[i] = lerpf(_torche[i], but[0][i], 1.0 - exp(-dt * but[1]))
	var t := 0.0 if fixe else _t
	var flamme := _flamme(t) * (0.96 + 0.05 * sin(t * 2.1))
	var p := 0.5 + 0.5 * sin(t * 4.6 + sin(t * 1.7) * 1.2)
	var dedans := 1.0 - pow(1.0 - _dalle, 3.0)
	# Une goutte se forme au bout d'une concrétion, puis tombe.
	var o := _ouverture()
	var chute := maxf(0.0, fmod(t + 2.0, 7.4) - 1.6)
	var gy := o.y - o.w * 0.42 + minf(chute, 2.0) ** 2.0 * 420.0
	var v := {"decalage": Vector2(_paysage.regard.x * 6.0 + sin(t * 0.27) * 2.2, _paysage.regard.y * 5.0 + cos(t * 0.21) * 1.6),
		"torche": _torche + Vector3(sin(t * 7.3) * 2.6 + sin(t * 13.1) * 1.3, sin(t * 9.1) * 2.4, sin(t * 5.7) * 5.0),
		"eclat": _eclat * flamme, "portee": 104.0 + dedans * 46.0, "foyer": _foyer * (0.8 + 0.2 * _flamme(t * 0.8 + 4.0)), "temps": fmod(t, 97.0),
		"allume": _allume, "trace_avant": _trace_avant, "trace": _trace, "posture": smoothstep(0.0, 1.0, p), "passage": smoothstep(0.0, 1.0, _passage),
		"dalle": dedans, "lune": 0.35 + 0.65 * _allume, "D": _d, "doigts": _doigts,
		"goutte": Vector4(o.x - o.z * 0.31, gy, 3.0 + minf(9.0, chute * 16.0), 0.85 if chute > 0.0 and gy < o.y + o.w * 0.8 else 0.0)}
	for nom in v:
		_m.set_shader_parameter(nom, v[nom])
	for b in _bouffees.duplicate():
		b[4] += dt
		if b[4] > 1.5:
			_bouffees.erase(b)
	if not fixe:
		_grains.queue_redraw()


static func _h(n: float) -> float:
	return fposmod(sin(n * 127.1) * 43758.5453, 1.0)


## Poussières (dans la torche et le rai de lune), braises qui montent du foyer, pigment soufflé.
func semer(c: Grains) -> void:
	if not _roche.visible:
		return
	var k := 1.0 / _u()
	var R := Vector2(_largeur(), H)
	var o := _ouverture()
	var pose := func(q: Vector2, taille: float, col: Color, a: float) -> void:
		if a > 0.01:
			c.draw_texture_rect(c.tache, Rect2((q - Vector2.ONE * taille) * k, Vector2.ONE * taille * 2.0 * k), false, Color(col, minf(a, 1.0)))
	for i in 200:
		var f := float(i)
		var va := Vector2(_h(f) - 0.5, _h(f + 9.0) - 0.4) * Vector2(10, 6)
		var q := (Vector2(_h(f + 1.0), _h(f + 2.0)) * R + va * _t + Vector2(sin(_t * 0.31 + f), cos(_t * 0.23 + f * 2.0)) * 15.0).posmodv(R)
		var z := _h(f + 3.0)
		var d := q.distance_to(Vector2(_torche.x, _torche.y))
		var l := _eclat / (1.0 + d * d / 8000.0)
		var r := (q - Vector2(o.x - o.w * 0.3, o.y + o.w * 0.7)) / Vector2(o.z * 0.8, o.w * 1.5)
		var m := exp(-r.length_squared()) * 0.5
		pose.call(q, 0.9 + z * 1.9, Color(0.55, 0.72, 1.0).lerp(Color(1.0, 0.66, 0.34), l / (l + m + 0.001)), (l * 0.62 + m) * (0.25 + 0.75 * sin(_t * (0.5 + z) + f) ** 2.0) * (0.35 + 0.65 * z))
	for i in 60:
		var f := float(i)
		var u := _t / (2.6 + _h(f) * 3.8) + _h(f + 1.0)
		var l := fposmod(u, 1.0)
		var j := floorf(u) * 13.0 + f
		var q := Vector2(R.x * (0.04 + 0.92 * _h(j)) + sin(l * 8.0 + f) * 17.0 * l + sin(_t * 1.3 + l * 5.0) * 8.0 * l, H + 8.0 - l * H * (0.22 + 0.62 * _h(j + 5.0)))
		pose.call(q, 1.1 + _h(j + 2.0) * 1.8, Color(1.0, 0.72, 0.32).lerp(Color(1.0, 0.17, 0.03), l), pow(1.0 - l, 1.4) * smoothstep(0.0, 0.04, l) * (0.55 + 0.45 * sin(_t * 17.0 + f * 3.0)) * _foyer)
	for b in _bouffees:
		for i in b[2]:
			var f: float = i + b[6]
			var an := _h(f + 3.0) * TAU
			var fr := (1.0 - exp(-b[4] * 2.4)) / 2.4
			var q: Vector2 = b[0] + (Vector2(_h(f + 1.0), _h(f + 2.0)) - Vector2(0.5, 0.5)) * b[1] + Vector2(cos(an), sin(an) * 0.75) * (14.0 + 96.0 * _h(f + 4.0) ** 2.0) * fr * 1.7 + Vector2(0.0, 0.5 * b[5] * b[4] * b[4])
			var vie := 0.55 + _h(f + 5.0) * 0.85
			pose.call(q, 0.8 + 2.4 * _h(f + 8.0) ** 2.0, b[3], smoothstep(0.0, 0.05, b[4]) * (1.0 - smoothstep(vie * 0.45, vie, b[4])) * (0.35 + 0.6 * _h(f + 6.0)))
