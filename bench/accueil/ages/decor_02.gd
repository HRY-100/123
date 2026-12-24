extends Control
## Accueil de l'Âge II : un mur de brique crue au soleil du matin, ouvert sur la vallée du fleuve.
## Le menu est écrit au calame sur une tablette d'argile ; le bouton visé est un registre d'argile
## mouillée. Le soleil suit un peu la souris, des palmes balancent leur ombre.
## Toutes les places sont données au mur dans une image de 900 de haut.

const Kit := preload("res://bench/ui/kit.gd")
const Paysage := preload("res://bench/accueil/ages/paysage.gd")
const H := 900.0

signal prete                         # le mur est calculé : l'image peut se montrer

## Le menu écrit : rouge, le titre ; vert, les mots et les empreintes qui les numérotent.
class Mots extends Control:
	var menu
	func _draw() -> void:
		if menu:
			menu.graver(self, Color(1, 0, 0), Color(0, 1, 0))


## Ombre de cinq palmes, dessinée une fois en petit : agrandie, elle est douce.
class Palmes extends Control:
	const TIGES := [[-30.0, 40.0, 430.0, 0.42, 0.5], [60.0, -40.0, 400.0, 1.02, 0.35], [540.0, -20.0, 380.0, 2.35, -0.45], [-20.0, 330.0, 300.0, -0.12, 0.6], [530.0, 300.0, 260.0, 3.3, -0.5]]
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 512, 512), Color.BLACK)
		var alea := RandomNumberGenerator.new()
		alea.seed = 5
		for t in TIGES:
			var p := Vector2(t[0], t[1])
			var an: float = t[3]
			for i in 46:
				var u := i / 46.0
				var q: Vector2 = p + Vector2.from_angle(an) * float(t[2]) / 46.0
				draw_line(p, q, Color.WHITE, 5.0 * (1.0 - u) + 1.4)
				if i > 5 and i % 2:
					for c in [-1.0, 1.0]:
						var w := (96.0 * sin(minf(1.0, u * 1.25) * 2.7) + 16.0) * alea.randf_range(0.85, 1.15)
						var a: Vector2 = q + Vector2.from_angle(an + c * 0.8) * w * 0.55
						var b: Vector2 = q + Vector2.from_angle(an + c * 0.55) * w + Vector2(0, w * 0.12)
						var pts := PackedVector2Array()
						for j in 7:
							pts.append(q.lerp(a, j / 6.0).lerp(a.lerp(b, j / 6.0), j / 6.0))
						draw_polyline(pts, Color.WHITE, 3.6)
				p = q
				an += float(t[4]) / 46.0


var menu                             # ui/menu_accueil.gd
var fixe := false
var _paysage: Paysage
var _mur: ColorRect
var _m: ShaderMaterial
var _mots: SubViewport
var _palmes: SubViewport
var _vues: Array[SubViewport] = []
var _calcul := 0                     # numéro du dernier calcul du mur demandé
var _vise := -1
var _passage := 1.0
var _jour := 0.0
var _t := 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paysage = Paysage.new(2)
	_paysage.horizon = Vector2(0.76, 0.31)
	_paysage.echelle = 0.66
	add_child(_paysage)
	_mur = ColorRect.new()
	_mur.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_m = ShaderMaterial.new()
	_m.shader = load("res://bench/accueil/ages/tablette_02.gdshader")
	_mur.material = _m
	_mur.visible = false
	add_child(_mur)
	_mots = _vue(Mots.new(), true)
	_palmes = _vue(Palmes.new(), false)
	_palmes.size = Vector2i(256, 256)
	_palmes.size_2d_override = Vector2i(512, 512)
	_palmes.size_2d_override_stretch = true
	_palmes.render_target_update_mode = SubViewport.UPDATE_ONCE
	_m.set_shader_parameter("mots", _mots.get_texture())
	_m.set_shader_parameter("palmes", _palmes.get_texture())


func _vue(c: Control, transparente: bool) -> SubViewport:
	var v := SubViewport.new()
	v.transparent_bg = transparente
	v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.add_child(c)
	add_child(v)
	return v


func _u() -> float:
	return H / maxf(size.y, 1.0)


func _largeur() -> float:
	return size.x * _u()


## Le menu tient sur la tablette : la plus longue ligne, plus une marge.
func _tablette() -> Rect2:
	var haut: Rect2 = menu.place(0)
	var bas: Rect2 = menu.place(menu.combien() - 1)
	var large := size.x * 0.34
	for i in menu.combien():
		large = maxf(large, menu.place(i).size.x + size.y * 0.16)
	return Rect2((haut.position - Vector2(44, 20)) * _u(), Vector2(large, bas.end.y - haut.position.y + 40.0) * _u())


func _registre(i: int) -> Vector4:
	var r: Rect2 = menu.place(i)
	var t := _tablette()
	return Vector4(t.position.x + 16.0, r.position.y * _u() + 3.0, t.size.x - 32.0, r.size.y * _u() - 6.0)


## Le menu a changé de place ou de texte : on le récrit, et le mur se refait si l'écran a changé.
func poser() -> void:
	if size.x < 10.0 or menu == null:
		return
	_paysage.position = Vector2(size.x * 0.38, 0.0)
	_paysage.size = Vector2(size.x * 0.62, size.y * 0.72)
	var mots: Mots = _mots.get_child(0)
	mots.menu = menu
	_mots.size = Vector2i(get_window().size).clamp(Vector2i(64, 64), Vector2i(2560, 1440))
	_mots.size_2d_override = Vector2i(size)
	_mots.size_2d_override_stretch = true
	mots.queue_redraw()
	_mots.render_target_update_mode = SubViewport.UPDATE_ONCE
	_m.set_shader_parameter("R", Vector2(_largeur(), H))
	if _vise >= 0:
		_m.set_shader_parameter("choix", _registre(_vise))
		_m.set_shader_parameter("choix_avant", _registre(_vise))
	_batir()


func _batir() -> void:
	var px := Vector2i(get_window().size).clamp(Vector2i(64, 64), Vector2i(1920, 1080))
	var t := _tablette()
	if get_meta("mur", []) == [px, t]:
		return
	set_meta("mur", [px, t])
	_calcul += 1
	var ce := _calcul
	for v in _vues:
		v.queue_free()
	_vues = []
	var l := _largeur()
	var titre: Rect2 = menu.entete()
	var bas: Rect2 = menu.pied()
	for sortie in 2:
		var c := ColorRect.new()
		var m := ShaderMaterial.new()
		m.shader = load("res://bench/accueil/ages/mur_02.gdshader")
		var valeurs := {"sortie": sortie, "R": Vector2(l, H), "S": H * 0.72, "MU": Vector3(-60.0, H * 0.27, H * 0.62),
			"MX": Vector2(maxf(l * 0.44, t.end.x + 26.0), maxf(l * 0.60, t.end.x + 160.0)),
			"TA": Vector4(t.get_center().x, t.get_center().y, t.size.x * 0.5, t.size.y * 0.5), "TI": _enduit(titre), "TJ": _enduit(bas)}
		for nom in valeurs:
			m.set_shader_parameter(nom, valeurs[nom])
		c.material = m
		var v := _vue(c, true)
		v.size = px
		v.use_hdr_2d = true
		v.render_target_update_mode = SubViewport.UPDATE_ONCE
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
	_mur.visible = true
	prete.emit()


func _enduit(r: Rect2) -> Vector4:
	return Vector4(r.position.x - 24.0, r.position.y - 6.0, r.size.x + 48.0, r.size.y + 12.0) * _u()


func viser(i: int, _figure: int) -> void:
	if i == _vise or menu == null or size.x < 10.0:
		return
	_m.set_shader_parameter("choix_avant", _registre(i if _vise < 0 else _vise))
	_m.set_shader_parameter("choix", _registre(i))
	_passage = 1.0 if fixe or _vise < 0 else 0.0
	_vise = i


## Un clic dehors : des oiseaux s'envolent.
func toucher(p: Vector2) -> void:
	if p.x > size.x * 0.46:
		_paysage.toucher(p)


func _process(dt: float) -> void:
	if not _mur.visible:
		return
	if not fixe:
		_t += dt
	var regard := ((get_viewport().get_mouse_position() / size - Vector2(0.5, 0.5)) * 2.0).clampf(-1.0, 1.0)
	_paysage.fixe = fixe
	_paysage.regard = _paysage.regard.lerp(Vector2.ZERO if fixe else regard, 1.0 - exp(-dt * 3.0))
	_jour = 1.0 if fixe else minf(1.0, _jour + dt / 2.2)
	_passage = minf(1.0, _passage + dt / 0.28)
	var valeurs := {"soleil": Vector3(-0.72 + 0.22 * _paysage.regard.x, -0.42 + 0.12 * _paysage.regard.y, 0.46).normalized(),
		"T": fmod(_t, 3600.0), "jour": smoothstep(0.0, 1.0, _jour), "passage": smoothstep(0.0, 1.0, _passage)}
	for nom in valeurs:
		_m.set_shader_parameter(nom, valeurs[nom])
