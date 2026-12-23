extends PanelContainer
## Fiche d'un bâtiment, posée à côté de lui et reliée par un trait : trois jauges, ce qui ne va
## pas avec le moyen d'y remédier, un avis, les actions. « Tout voir » déplie le détail.
## Elle ne bouge pas quand la caméra bouge : le trait suit le bâtiment. Si le bâtiment passe
## dessous, elle change de côté. game_ui.gd fournit le contenu.

const Kit := preload("res://bench/ui/kit.gd")
const LARGEUR := 400.0        # unités de la maquette
const ECART := 110.0          # distance au bâtiment
const VISIBLES := 3           # problèmes montrés avant « Tout voir »

var game
var fx
var cadran
var titre: Label
var sorte: Label
var detail: Label             # texte complet
var avis: Label
var amelio: Button            # agrandir, logement social
var tout: Button
var deplie := false
var _defil: ScrollContainer
var _anneaux := []            # Anneau × 3
var _pb: VBoxContainer
var _pb_vus := []
var _fil: Fil
var _acts: Array[Button] = []
var _point := Vector3.ZERO    # le bâtiment, dans la ville
var _droite := true           # la fiche est à droite du bâtiment
var _calme := 0.0


## Le trait entre le bâtiment et la fiche ; part (0 à 1) : ce qui en est tracé.
class Fil extends Control:
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	var part := 1.0
	var force := 1.0
	func _draw() -> void:
		if force <= 0.0:
			return
		var m := Vector2((a.x + b.x) * 0.5, b.y)
		var l1 := a.distance_to(m)
		var l := (l1 + m.distance_to(b)) * part
		var pts := PackedVector2Array([a])
		if l > l1:
			pts.append(m)
			pts.append(m.move_toward(b, l - l1))
		else:
			pts.append(a.move_toward(m, l))
		draw_polyline(pts, Color(Kit.LIMBE, force), 3.0, true)
		draw_circle(a, 12.0, Color(Kit.LIMBE, 0.3 * force), true, -1.0, true)
		draw_circle(a, 7.0, Color(Kit.IVOIRE, force), true, -1.0, true)


## Jauge ronde : la valeur au centre, son nom dessous.
class Anneau extends VBoxContainer:
	var valeur := 0.0:
		set(v):
			valeur = v
			_rond.queue_redraw()
	var couleur := Kit.LIMBE
	var nom: Label
	var chiffre: Label
	var _rond: Control
	func _init() -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_theme_constant_override("separation", 6)
		_rond = Control.new()
		_rond.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rond.draw.connect(_dessiner)
		add_child(_rond)
		chiffre = Kit.texte(24, "")
		chiffre.add_theme_font_override("font", Kit.police("fort"))
		chiffre.set_anchors_preset(Control.PRESET_FULL_RECT)
		chiffre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		chiffre.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_rond.add_child(chiffre)
		nom = Kit.texte(21, "", Kit.DISCRET)
		nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nom.clip_text = true
		add_child(nom)
	func _dessiner() -> void:
		var c := _rond.size * 0.5
		var r := minf(c.x, c.y) - 6.0
		_rond.draw_arc(c, r, 0.0, TAU, 64, Color(Kit.LIMBE, 0.16), 9.0, true)
		if valeur > 0.004:
			_rond.draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * minf(valeur, 1.0), 64, couleur, 9.0, true)


func _init(g) -> void:
	game = g
	fx = g._fx
	cadran = g._cadran
	visible = false
	add_theme_stylebox_override("panel", Kit.cadre(Color(Kit.FOND, 0.94), 30, Color(Kit.LIMBE, 0.2), 22))
	_fil = Fil.new()
	_fil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fil.visible = false
	var v := Kit.pile(12)
	add_child(v)
	var tete := Kit.rangee(10)
	v.add_child(tete)
	var noms := Kit.pile(0)
	noms.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(noms)
	titre = Kit.titre(25, "")
	sorte = Kit.texte(21, "", Kit.DISCRET)
	for l in [titre, sorte]:
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		noms.add_child(l)
	tete.add_child(cadran.fermer(func(): game._ui.hide_info()))
	var trois := Kit.rangee(8)
	v.add_child(trois)
	for i in 3:
		var a := Anneau.new()
		trois.add_child(a)
		_anneaux.append(a)
	_defil = ScrollContainer.new()
	_defil.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_defil)
	var corps := Kit.pile(12)
	corps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_defil.add_child(corps)
	_pb = Kit.pile(6)
	corps.add_child(_pb)
	detail = Kit.texte(20, "", Kit.DOUX, true)
	corps.add_child(detail)
	avis = Kit.texte(21, "", Color(0.95, 0.87, 0.7), true)
	corps.add_child(avis)
	corps.minimum_size_changed.connect(_hauteur)
	amelio = Kit.bouton("", Callable(), 0, 58)
	amelio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	amelio.add_theme_font_size_override("font_size", 21)
	v.add_child(amelio)
	var acts := Kit.rangee(8)
	v.add_child(acts)
	for r in [["Centrer", "target", func(): game._ui._center_info()], ["Démolir", "trash", func(): game._ui._ask_demolish()], ["Tout voir", "chev_down", _deplier]]:
		var b := Kit.bouton(r[0], r[2], 0, 56)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 20)
		fx.set_icon(b, r[1], 22)
		b.clip_text = true
		for st in ["normal", "hover", "pressed"]:
			var f := Kit.pilule({"normal": Color(Kit.BOUTON, 0.95), "hover": Kit.BOUTON.lightened(0.06)}.get(st, Kit.CHOISI), 22, Color(Kit.LIMBE, 0.25))
			f.content_margin_left = 8
			f.content_margin_right = 8
			b.add_theme_stylebox_override(st, f)
		acts.add_child(b)
		_acts.append(b)
	_acts[1].add_theme_color_override("font_color", Kit.MAUVAIS)
	tout = _acts[2]
	cadran.range_.connect(_placer.bind(false))


func _enter_tree() -> void:
	if _fil.get_parent() == null:   # le trait passe sous la fiche
		get_parent().add_child.call_deferred(_fil)
		get_parent().move_child.call_deferred(_fil, get_index())


# --- Contenu -------------------------------------------------------------------------------

## f : {id, titre, sorte, jauges [[nom, texte, 0 à 1, état 0 bon, 1 moyen, 2 mauvais, -1 neutre]],
## problemes [[texte, action ou null]], lignes, avis}
func remplir(f: Dictionary) -> void:
	titre.text = f.titre
	sorte.text = f.sorte
	for i in 3:
		var j: Array = f.jauges[i]
		var a: Anneau = _anneaux[i]
		a.nom.text = j[0]
		a.chiffre.text = j[1]
		a.couleur = [Kit.BON, Color(0.98, 0.75, 0.14), Kit.MAUVAIS, Kit.LIMBE][j[3]]
		if absf(a.valeur - float(j[2])) > 0.004 and not a.has_meta("monte"):
			a.valeur = float(j[2])
	detail.text = "\n".join(f.lignes)
	avis.text = "\n".join(f.avis if deplie else f.avis.slice(0, 1))
	avis.visible = avis.text != ""
	detail.visible = deplie
	var pb: Array = f.problemes
	var n := pb.size() if deplie else mini(pb.size(), VISIBLES)
	var vus := [f.id, n, deplie]
	for p in pb:
		vus.append(p[0])
	# Sous la souris, la liste attend : un « Régler » ne change pas au moment du clic.
	var tenue: bool = visible and not _pb_vus.is_empty() and _pb_vus[0] == f.id and _pb_vus[2] == deplie \
		and _pb.get_global_rect().has_point(get_global_mouse_position())
	if vus != _pb_vus and not tenue:
		_pb_vus = vus
		Kit.vider(_pb)
		if pb.is_empty():
			_pb.add_child(_ligne("Rien à signaler", "check", Kit.BON, Callable()))
		for i in n:
			_pb.add_child(_ligne(str(pb[i][0]), "alert", Kit.MAUVAIS if i == 0 else Color(0.98, 0.75, 0.14), pb[i][1] if pb[i][1] is Callable else Callable()))
		if n < pb.size():
			_pb.add_child(Kit.texte(20, "et %d autre%s" % [pb.size() - n, "s" if pb.size() - n > 1 else ""], Kit.DISCRET))


func _ligne(t: String, icone: String, c: Color, action: Callable) -> Control:
	var r := Kit.rangee(10)
	var i := TextureRect.new()
	i.texture = fx.icon(icone, 24, c)
	i.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(i)
	var l := Kit.texte(21, t, Kit.TEXTE, true)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(l)
	if action.is_valid():
		var b := Kit.bouton("Régler", action, 104, 42)
		b.add_theme_font_size_override("font_size", 19)
		r.add_child(b)
	return r


func _deplier() -> void:
	deplie = not deplie
	tout.text = "Réduire" if deplie else "Tout voir"
	game._ui._refresh_info()
	_placer(false)


# --- Place ---------------------------------------------------------------------------------

## Ouvre la fiche à côté de ce point de la ville : le trait se tire, puis elle grandit depuis
## le bâtiment, et les jauges se remplissent.
func ouvrir(p: Vector3) -> void:
	var neuf := not visible
	_point = p
	visible = true
	_fil.visible = true
	_placer(false, true)
	fx.arreter(_fil, "fx_fil")
	fx.arreter(self, "fx_slide")
	_fil.part = 1.0
	offset_transform_enabled = true
	offset_transform_scale = Vector2.ONE
	modulate.a = 1.0
	if fx.reduce or not is_visible_in_tree():
		return
	var b := _ecran()
	_fil.part = 0.0
	fx._tween(_fil, "fx_fil").tween_method(func(v: float): _fil.part = v; _fil.queue_redraw(), 0.0, 1.0, 0.26)
	offset_transform_pivot_ratio = Vector2.ZERO
	offset_transform_pivot = b - position
	offset_transform_scale = Vector2.ONE * (0.55 if neuf else 0.9)
	modulate.a = 0.0
	var tw: Tween = fx._tween(self, "fx_slide")
	tw.set_parallel(true)
	tw.tween_property(self, "offset_transform_scale", Vector2.ONE, 0.38).set_delay(0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 1.0, 0.2).set_delay(0.12)
	for i in 3:
		var a: Anneau = _anneaux[i]
		var but := a.valeur
		a.valeur = 0.0
		a.set_meta("monte", true)
		var t2: Tween = fx._tween(a, "fx_fill")
		t2.tween_property(a, "valeur", but, 0.6).set_delay(0.25 + 0.08 * i).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		t2.tween_callback(a.remove_meta.bind("monte"))


func fermer() -> void:
	visible = false
	_fil.visible = false


## Le bâtiment à l'écran ; hors du champ : un point très loin.
func _ecran() -> Vector2:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(_point):
		return Vector2(-1e5, -1e5)
	return cam.unproject_position(_point)


## Place disponible : entre les deux coins, et à côté d'un panneau ouvert.
func _libre() -> Rect2:
	var t: Vector2 = cadran.size
	var x0: float = cadran.COIN * cadran.e
	var x1: float = t.x - x0
	var y0: float = cadran.haut_libre()
	for droite in [false, true]:
		var p: Control = cadran.panneau_ouvert(droite)
		if p and droite:
			x1 = minf(x1, p.position.x - 14.0)
		elif p:
			x0 = maxf(x0, p.position.x + p.size.x + 14.0)
	return Rect2(x0, y0, x1 - x0, t.y - y0)


func _hauteur() -> void:
	if visible:
		_placer(false)


func _placer(glisse: bool, choisir := false) -> void:
	if not visible or cadran.size.x < 10.0:
		return
	var e: float = cadran.e
	var l := LARGEUR * e
	for a: Anneau in _anneaux:
		a._rond.custom_minimum_size = Vector2(0, 84.0 * e)
	var z := _libre()
	if z.size.x < l + 20.0:   # pas la place à côté d'un panneau : il se ferme
		for droite in [false, true]:
			var p: Control = cadran.panneau_ouvert(droite)
			if p:
				p.visible = false
		z = _libre()
	l = minf(l, z.size.x)
	var b := _ecran()
	if choisir:
		_droite = b.x < z.position.x + z.size.x * 0.55
	var x := clampf(b.x + ECART * e if _droite else b.x - ECART * e - l, z.position.x, z.end.x - l)
	if not choisir:
		x = clampf(position.x, z.position.x, z.end.x - l) if not glisse else x
	var bas: float = cadran.bord(x, x + l) - 14.0 * e
	_serrer(bas - z.position.y < 420.0 + 40.0 * e)
	var autres := get_combined_minimum_size().y - _defil.custom_minimum_size.y
	_defil.custom_minimum_size.y = clampf((_defil.get_child(0) as Control).get_combined_minimum_size().y, 0.0, maxf(bas - z.position.y - autres, 60.0))
	custom_minimum_size.x = l
	var h := get_combined_minimum_size().y
	var y := b.y - h * 0.45 if choisir else position.y
	y = clampf(y, z.position.y, maxf(bas - h, z.position.y))
	size = Vector2(l, h)
	var but := Vector2(x, y)
	if glisse and not fx.reduce:
		fx._tween(self, "fx_place").tween_property(self, "position", but, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	else:
		position = but
	_tirer()


## Fenêtre basse : le bouton d'amélioration défile avec le reste, les actions restent visibles.
func _serrer(oui: bool) -> void:
	var corps := _defil.get_child(0)
	var chez: Node = corps if oui else corps.get_parent().get_parent()
	if amelio.get_parent() == chez:
		return
	amelio.reparent(chez, false)
	if not oui:
		chez.move_child(amelio, _defil.get_index() + 1)


func _tirer() -> void:
	var b := _ecran()
	var ecran := Rect2(Vector2.ZERO, cadran.size)
	_fil.a = b
	_fil.b = Vector2(position.x if b.x < position.x + size.x * 0.5 else position.x + size.x, clampf(b.y, position.y + 40.0, position.y + size.y - 40.0))
	_fil.force = 1.0 if ecran.has_point(b) and not Rect2(position, size).has_point(b) else 0.0
	_fil.queue_redraw()


func _process(dt: float) -> void:
	if not visible or not is_visible_in_tree():
		return
	var b := _ecran()
	if b.distance_squared_to(_fil.a) < 0.04 and not has_meta("fx_place"):
		return
	_tirer()
	# Le bâtiment est passé sous la fiche : elle va de l'autre côté.
	_calme = maxf(_calme - dt, 0.0)
	if _calme <= 0.0 and Rect2(position, size).grow(-6.0).has_point(b):
		_calme = 0.8
		_droite = b.x < cadran.size.x * 0.5
		_placer(true)
