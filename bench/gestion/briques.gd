extends RefCounted
## Briques des blocs de Gestion. Chacune reçoit ce qu'elle montre par regler(d) et passe d'elle-même de
## l'ancien état au nouveau, avec son propre mouvement : le nombre roule, la barre s'étire, la ligne
## glisse à son nouveau rang. Rien n'est reconstruit tant que la forme du bloc ne change pas.

const Kit := preload("res://bench/ui/kit.gd")
const Ici := preload("res://bench/gestion/briques.gd")   # les classes internes ne voient pas les fonctions d'ici sans leur nom
const Chiffres := preload("res://bench/gestion/releve.gd")

const SERIES := [Color("#338ced"), Color("#e76624"), Color("#00a888")]   # sur Kit.CARTE, distinctes aussi pour un daltonien
const PLEIN_STATUT := [Color("#2f9e6e"), Color("#c98a1b"), Color("#e2593f")]

static var e := 1.4625      # unité de la maquette (1600 × 900) en unités d'interface
static var fx               # ui_fx.gd


static func t(px: float) -> int:
	return roundi(px * e)


static func etiquette(px: float, texte: String, c := Kit.TEXTE, fort := false) -> Label:
	var l := Kit.texte(t(px), texte, c)
	if fort:
		l.add_theme_font_override("font", Kit.police("fort"))
	return l


static func icone(nom: String, px: float, c: Color) -> TextureRect:
	var r := TextureRect.new()
	r.texture = fx.icon(nom, t(px), c)
	r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Interpole f(0 → 1) sur c ; remplace le mouvement du même nom.
static func glisser(c: Control, cle: String, f: Callable, duree: float, trans := Tween.TRANS_EXPO) -> void:
	if fx == null or fx.reduce or not c.is_inside_tree():
		if fx:
			fx.arreter(c, cle)
		f.call(1.0)
		return
	fx._tween(c, cle).tween_method(f, 0.0, 1.0, duree).set_trans(trans).set_ease(Tween.EASE_OUT)


## Grand nombre, son statut en toutes lettres et son changement : {v, f, st, mot, ec: [texte, sens], unite}.
class Grand extends HFlowContainer:
	var nombre: Label
	var _v := NAN
	var _d := {}
	var _st: HBoxContainer
	var _ec: HBoxContainer

	func _init() -> void:
		add_theme_constant_override("h_separation", Ici.t(12))
		add_theme_constant_override("v_separation", Ici.t(2))
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		nombre = Ici.etiquette(34, "", Kit.TEXTE, true)
		add_child(nombre)
		_st = Kit.rangee(Ici.t(6))
		_ec = Kit.rangee(Ici.t(5))
		for b in [_st, _ec]:
			b.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(b)

	func regler(d: Dictionary) -> void:
		var de := _v
		_v = float(d.v)
		var f: String = d.f
		if is_nan(de) or roundi(de * 10.0) == roundi(_v * 10.0):
			nombre.text = Chiffres.ecrire(f, _v)
		else:
			Ici.glisser(self, "fx_nombre", func(k): nombre.text = Chiffres.ecrire(f, lerpf(de, _v, k)), 0.6)
		if d.get("st", -1) != _d.get("st", -2):
			Kit.vider(_st)
			_st.visible = int(d.get("st", -1)) >= 0
			if _st.visible:
				_st.add_child(Ici.icone(Chiffres.STATUT_IC[d.st], 16, Kit.statut(d.st)))
				_st.add_child(Ici.etiquette(14.5, Chiffres.STATUTS[d.st], Kit.statut(d.st), true))
		if d.get("ec", []) != _d.get("ec", [null]):
			Kit.vider(_ec)
			var ec: Array = d.get("ec", [])
			_ec.visible = not ec.is_empty()
			if _ec.visible:
				if ec.size() > 2 and ec[2] != 0.0:
					_ec.add_child(Ici.icone("arrow_up" if ec[2] > 0.0 else "arrow_down", 14, [Kit.DISCRET, Kit.statut(0), Kit.statut(2)][int(ec[1])]))
				_ec.add_child(Ici.etiquette(14, ec[0], Kit.DISCRET))
		_d = d


## Phrase discrète sous un bloc, ou message quand il n'y a rien à montrer.
class Note extends Label:
	func _init() -> void:
		add_theme_font_size_override("font_size", Ici.t(13.5))
		add_theme_color_override("font_color", Kit.DISCRET)
		autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func regler(d: Dictionary) -> void:
		text = d.x


## Lignes : {genre, l: [{k, nom, …}]}. Une ligne se retrouve par sa clé k et glisse à son nouveau rang.
class Lignes extends VBoxContainer:
	var rangs := {}   # clé → Ligne

	func _init() -> void:
		add_theme_constant_override("separation", Ici.t(2))
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func regler(d: Dictionary) -> void:
		var vues := {}
		var avant := {}
		for k in rangs:
			avant[k] = rangs[k].position.y
		var i := 0
		for l in d.l:
			var k := str(l.k)
			vues[k] = true
			var r: Ligne = rangs.get(k)
			if r == null:
				r = Ligne.new(d.genre)
				rangs[k] = r
				add_child(r)
			if d.has("h"):
				r.custom_minimum_size.y = Ici.t(d.h)
			move_child(r, i)
			r.regler(l, i)
			i += 1
		for k in rangs.keys():
			if not vues.has(k):
				rangs[k].queue_free()
				remove_child(rangs[k])
				rangs.erase(k)
		if not avant.is_empty() and is_visible_in_tree():
			_glisser.call_deferred(avant)

	func _glisser(avant: Dictionary) -> void:
		for k in rangs:
			var r: Ligne = rangs[k]
			if not avant.has(k):
				r.offset_transform_enabled = true
				r.modulate.a = 0.0
				Ici.glisser(r, "fx_rang", func(x): r.offset_transform_position = Vector2(Ici.t(40) * (1.0 - x), 0.0); r.modulate.a = x, 0.45)
			elif absf(float(avant[k]) - r.position.y) > 1.0:
				var dy: float = float(avant[k]) - r.position.y
				r.offset_transform_enabled = true
				Ici.glisser(r, "fx_rang", func(x): r.offset_transform_position = Vector2(0.0, dy * (1.0 - x)), 0.55)


## Une ligne, entièrement dessinée. Genres :
##   barre    nom, valeur, barre dessous             prio  icône d'état, nom, points à gagner
##   reseau   icône, nom, « x sur y », barre, note   flux  nom, barre à gauche ou à droite de l'axe, valeur
##   fil      icône, phrase, jour                    fait  nom, valeur, état, changement
##   effet    icône, phrase, note dessous            aller icône, nom, valeur, flèche
##   info     icône, nom, valeur, état ; ce qui est choisi porte un trait de lumière à gauche
## Champs : nom, v, f (ou val), part (0 à 1), div (-1 à 1), ic, ic_c, coul, note, bout, st, a (Callable).
class Ligne extends Button:
	const HAUT := {"barre": 46.0, "prio": 42.0, "reseau": 68.0, "flux": 27.0, "fil": 40.0, "fait": 42.0, "aller": 44.0, "effet": 50.0, "info": 31.0}
	var genre: String
	var d := {}
	var _v := NAN           # valeur affichée
	var _p := 0.0           # barre affichée
	var _nom := TextLine.new()
	var _dessous := TextParagraph.new()   # la note d'un effet, sur autant de lignes qu'il en faut
	var _action := Callable()

	func _init(g: String) -> void:
		genre = g
		if g == "effet":
			resized.connect(_mesurer)
		custom_minimum_size.y = Ici.t(HAUT[g])
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		focus_mode = Control.FOCUS_NONE
		_nom.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		for s in ["normal", "disabled"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		for s in ["hover", "pressed", "hover_pressed"]:
			var st := Kit.cadre(Color(Kit.LIMBE, 0.07 if s == "hover" else 0.13), Ici.t(8), Kit.RIEN, 0)
			st.expand_margin_left = Ici.t(8)
			st.expand_margin_right = Ici.t(8)
			add_theme_stylebox_override(s, st)
		pressed.connect(func(): if _action.is_valid(): _action.call())

	func regler(n: Dictionary, rang := 0) -> void:
		var de := _v
		var dp := _p
		var vers := float(n.get("v", 0.0))
		var part := clampf(float(n.get("div", n.get("part", 0.0))), -1.0, 1.0)
		_action = n.get("a", Callable())
		var clic := _action.is_valid()
		mouse_filter = Control.MOUSE_FILTER_STOP if clic else Control.MOUSE_FILTER_IGNORE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if clic else Control.CURSOR_ARROW
		focus_mode = Control.FOCUS_ALL if clic else Control.FOCUS_NONE
		tooltip_text = n.get("bulle", "")
		accessibility_name = "%s %s" % [n.nom, n.get("val", Chiffres.ecrire(n.get("f", "n"), vers) if n.has("v") else "")]
		if n.nom != d.get("nom", "") or _nom.get_size().x < 1.0:
			_nom.clear()
			_nom.add_string(n.nom, Kit.police("texte"), Ici.t(15.5))
		var autre: bool = n.get("note", "") != d.get("note", "")
		d = n
		if autre and genre == "effet":
			_dessous.clear()
			_dessous.add_string(d.note, Kit.police("texte"), Ici.t(13.5))
			_mesurer()
		if is_nan(de):   # première fois : la barre pousse, les lignes l'une après l'autre
			_v = vers
			if part != 0.0:
				Ici.glisser(self, "fx_ligne", func(x): _p = part * clampf(x * 1.4 - 0.05 * mini(rang, 8), 0.0, 1.0); queue_redraw(), 0.9)
			else:
				_p = 0.0
		elif de != vers or dp != part:
			Ici.glisser(self, "fx_ligne", func(x): _v = lerpf(de, vers, x); _p = lerpf(dp, part, x); queue_redraw(), 0.6)
		queue_redraw()

	## Une phrase plus large que la ligne passe dessous au lieu d'être coupée : la ligne grandit d'autant.
	func _mesurer() -> void:
		_dessous.width = maxf(40.0, size.x - Ici.t((31 if d.has("ic") else 0) + (10 if d.has("choisie") else 0)))
		var de_plus: float = maxf(0.0, _dessous.get_size().y - _dessous.get_line_size(0).y) if _dessous.get_line_count() > 1 else 0.0
		custom_minimum_size.y = Ici.t(HAUT.effet) + de_plus
		queue_redraw()

	func _droite(texte: String, x: float, y: float, px: float, c: Color, fort := true) -> float:
		var f := Kit.police("fort" if fort else "texte")
		var l := f.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, Ici.t(px)).x
		draw_string(f, Vector2(x - l, y), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, Ici.t(px), c)
		return x - l

	func _img(nom: String, x: float, cy: float, px: float, c: Color) -> void:
		var im: Texture2D = Ici.fx.icon(nom, Ici.t(px), c)
		draw_texture(im, Vector2(x, cy - im.get_height() * 0.5))

	func _barre(x: float, y: float, l: float, c: Color) -> void:
		var h := float(Ici.t(6))
		draw_style_box(_boite(Color(Kit.LIMBE, 0.13)), Rect2(x, y, l, h))
		if _p > 0.0:
			draw_style_box(_boite(c), Rect2(x, y, maxf(l * _p, h), h))

	static var _boites := {}
	static func _boite(c: Color) -> StyleBoxFlat:
		if not _boites.has(c):
			_boites[c] = Kit.cadre(c, 4, Kit.RIEN, 0)
		return _boites[c]

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if d.get("choisie", false):
			draw_style_box(Kit.cadre(Kit.CHOISI, Ici.t(8), Kit.RIEN if genre == "info" else Kit.LIMBE, 0), Rect2(0, 0, w, h))
			if genre == "info":
				draw_style_box(_boite(Kit.LIMBE), Rect2(0, Ici.t(5), Ici.t(3), h - Ici.t(10)))
		var haut: float = {"barre": h * 0.38, "reseau": h * 0.26, "effet": Ici.t(HAUT.effet) * 0.34}.get(genre, h * 0.5)
		var base := haut + Ici.t(5.5)
		var x := 0.0
		if d.has("choisie"):
			x = Ici.t(10)
		if d.has("ic"):
			_img(d.ic, x, haut, 20, d.get("ic_c", Kit.TEXTE))
			x += Ici.t(31)
		var val: String = d.get("val", Chiffres.ecrire(d.f, _v) if d.has("v") else "")
		var fin := w - (Ici.t(28) if genre == "aller" else (Ici.t(10) if d.has("choisie") else 0))
		if genre != "fait" and d.has("st") and int(d.st) >= 0:
			fin -= Ici.t(20)
			_img(Chiffres.STATUT_IC[d.st], fin, haut, 17, Kit.statut(d.st))
			fin -= Ici.t(8)
		if d.has("bout"):
			var lb := Ici.t(150) if genre == "fait" else 0
			var g := _droite(d.bout, w, base, 13.5, Kit.DISCRET, false)
			if lb > 0:
				if d.has("st") and int(d.st) >= 0:
					_img(Chiffres.STATUT_IC[d.st], w - lb - Ici.t(20), haut, 17, Kit.statut(d.st))
				fin = w - lb - Ici.t(28)
			else:
				fin = g - Ici.t(10)
		if val != "":
			fin = _droite(val, fin, base, 15.5, Kit.TEXTE) - Ici.t(12)
		if genre == "flux":
			var ax := w * 0.60
			var demi := w * 0.16
			var ep := float(Ici.t(11))
			draw_line(Vector2(ax, haut - ep * 0.72), Vector2(ax, haut + ep * 0.72), Color(Kit.LIMBE, 0.35), 1.5)
			if absf(_p) > 0.001:
				var lg := maxf(absf(_p) * demi, 2.0)
				var neg := _p < 0.0
				var b := Kit.cadre(SERIES[1] if neg else SERIES[0], 0, Kit.RIEN, 0)
				var r := mini(4, int(lg * 0.5))
				if neg:
					b.corner_radius_top_left = r
					b.corner_radius_bottom_left = r
				else:
					b.corner_radius_top_right = r
					b.corner_radius_bottom_right = r
				draw_style_box(b, Rect2(ax - lg - 1.0 if neg else ax + 1.0, haut - ep * 0.5, lg, ep))
			fin = ax - demi - Ici.t(8)
		_nom.width = maxf(20.0, fin - x)
		_nom.draw(get_canvas_item(), Vector2(x, base - _nom.get_line_ascent()), Kit.TEXTE)
		if genre == "barre" or genre == "reseau":
			_barre(x, haut + Ici.t(15), w - x, d.get("coul", SERIES[0]))
		if d.has("note") and genre == "effet":
			_dessous.draw(get_canvas_item(), Vector2(x, haut + Ici.t(25) - _dessous.get_line_ascent(0)), Kit.DISCRET)
		elif d.has("note"):
			draw_string(Kit.police("texte"), Vector2(x, haut + Ici.t(39 if genre == "reseau" else 25)), d.note, HORIZONTAL_ALIGNMENT_LEFT, w - x, Ici.t(13.5), Kit.DISCRET)
		if genre == "aller":
			_img("chev_droite", w - Ici.t(20), haut, 18, Kit.DISCRET)


## Une part et le reste, sur une seule barre : {parts: [[valeur, couleur], …]}.
class Partage extends Control:
	var _p: Array = []
	var _c: Array = []

	func _init() -> void:
		custom_minimum_size.y = Ici.t(10)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func regler(d: Dictionary) -> void:
		var tot := 0.0
		for x in d.parts:
			tot += maxf(0.0, float(x[0]))
		var vers := []
		_c = []
		for x in d.parts:
			vers.append(maxf(0.0, float(x[0])) / maxf(tot, 0.001))
			_c.append(x[1])
		var de := _p if _p.size() == vers.size() else vers.map(func(_x): return 0.0)
		Ici.glisser(self, "fx_part", func(k):
			_p = []
			for i in vers.size():
				_p.append(lerpf(de[i], vers[i], k))
			queue_redraw(), 0.7)

	func _draw() -> void:
		var x := 0.0
		for i in _p.size():
			var l: float = _p[i] * size.x
			if l > 1.0:
				draw_style_box(Ligne._boite(_c[i]), Rect2(x, 0, maxf(2.0, l - 2.0), size.y))
			x += l


## Quartiers de la ville, colorés selon une valeur de 0 à 1 : {cote, v: [NAN ou valeur, …], nom, dire, a}.
class Damier extends Control:
	var d := {}
	var _x0 := 0
	var _z0 := 0
	var _nx := 1
	var _nz := 1
	var _sur := -1
	var _k := 1.0

	func _init() -> void:
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		custom_minimum_size.y = Ici.t(120)
		mouse_exited.connect(func(): _sur = -1; queue_redraw())

	func regler(n: Dictionary) -> void:
		var neuf := d.is_empty()
		d = n
		var c: int = d.cote
		_x0 = c
		_z0 = c
		var x1 := -1
		var z1 := -1
		for i in d.v.size():
			if not is_nan(d.v[i]):
				_x0 = mini(_x0, i % c)
				x1 = maxi(x1, i % c)
				_z0 = mini(_z0, int(i / float(c)))
				z1 = maxi(z1, int(i / float(c)))
		_nx = maxi(1, x1 - _x0 + 1)
		_nz = maxi(1, z1 - _z0 + 1)
		if neuf:
			Ici.glisser(self, "fx_damier", func(x): _k = x; queue_redraw(), 0.8)
		queue_redraw()

	func _case(i: int) -> Rect2:
		var ec := float(Ici.t(4))
		var l := (size.x + ec) / _nx
		var h := minf((size.y + ec) / _nz, l * 0.8)
		return Rect2((i % int(d.cote) - _x0) * l, (int(i / float(d.cote)) - _z0) * h, l - ec, h - ec)

	func _draw() -> void:
		if d.is_empty():
			return
		for i in d.v.size():
			if is_nan(d.v[i]):
				continue
			var r := _case(i)
			var k := clampf(_k * 2.2 - (r.position.x / maxf(1.0, size.x) + r.position.y / maxf(1.0, size.y)) * 0.6, 0.0, 1.0)   # les cases s'allument en diagonale
			var c := Ici.rampe(CHAUD, d.v[i])
			draw_style_box(Ligne._boite(Color(c, k)), r)
			if i == _sur:
				draw_style_box(Kit.cadre(Kit.RIEN, 4, Kit.LIMBE, 0), r.grow(2.0))
			var encre := Kit.ENCRE if c.get_luminance() > 0.22 else Kit.TEXTE
			var ft := Kit.police("fort")
			var px := Ici.t(13)
			if r.size.y > px * 1.5 and r.size.x > px * 2.0:
				var tx: String = d.nom.call(i)
				if r.size.x > px * 4.6:
					draw_string(Kit.police("texte"), Vector2(r.position.x + Ici.t(8), r.get_center().y + px * 0.36), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(encre, k))
					draw_string(ft, Vector2(r.position.x, r.get_center().y + px * 0.36), Chiffres.nb(d.v[i] * 100.0), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - Ici.t(8), px, Color(encre, k))
				else:
					draw_string(ft, Vector2(r.position.x, r.get_center().y + px * 0.36), Chiffres.nb(d.v[i] * 100.0), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, px, Color(encre, k))

	func _sous(p: Vector2) -> int:
		for i in d.get("v", []).size():
			if not is_nan(d.v[i]) and _case(i).has_point(p):
				return i
		return -1

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseMotion:
			var s := _sous(ev.position)
			if s != _sur:
				_sur = s
				tooltip_text = "" if s < 0 else d.dire.call(s)
				mouse_default_cursor_shape = Control.CURSOR_ARROW if s < 0 else Control.CURSOR_POINTING_HAND
				queue_redraw()
		elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			var s := _sous(ev.position)
			if s >= 0:
				accept_event()
				d.a.call(s)


## Tableau de nombres : {tete: [...], l: [[...], …]}.
class Tableau extends GridContainer:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_theme_constant_override("h_separation", Ici.t(14))
		add_theme_constant_override("v_separation", Ici.t(12))

	func regler(d: Dictionary) -> void:
		columns = d.tete.size()
		var tout: Array = d.tete.duplicate()
		for l in d.l:
			tout.append_array(l)
		if get_child_count() != tout.size():
			Kit.vider(self)
			for i in tout.size():
				var entete: bool = i < columns
				var l := Ici.etiquette(13.5 if entete else 15.5, "", Kit.DISCRET if entete else Kit.TEXTE, not entete and i % columns > 0)
				if i % columns == 0:
					l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				else:
					l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				add_child(l)
		for i in tout.size():
			(get_child(i) as Label).text = str(tout[i])


## Choix sur une rangée : {l: [[id, nom], …], choisi, a (Callable(id))}.
class Puces extends HFlowContainer:
	var serre := false   # garde la largeur de toutes ses puces : elles restent sur une rangée
	var _b := {}

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_theme_constant_override("h_separation", Ici.t(6))
		add_theme_constant_override("v_separation", Ici.t(6))

	func regler(d: Dictionary) -> void:
		var ids: Array = d.l.map(func(x): return x[0])
		if _b.keys() != ids:
			Kit.vider(self)
			_b.clear()
			for x in d.l:
				var b := Ici.puce(x[1])
				b.pressed.connect(func(): d.a.call(x[0]))
				add_child(b)
				_b[x[0]] = b
		for id in _b:
			_b[id].set_pressed_no_signal(id == d.get("choisi"))
		if serre:
			custom_minimum_size.x = Ici.t(6) * (_b.size() - 1) + _b.values().reduce(func(a, b): return a + b.get_combined_minimum_size().x, 0.0)


static func puce(nom: String, px := 15.0, haut := 38.0) -> Button:
	var b := Kit.bouton(nom, Callable(), 0.0, t(haut))
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", t(px))
	for s in ["normal", "hover", "pressed", "hover_pressed"]:
		var st := Kit.cadre({"normal": Kit.RIEN, "hover": Color(Kit.LIMBE, 0.07)}.get(s, Kit.CHOISI), t(24), {"normal": Color(Kit.LIMBE, 0.18), "hover": Color(Kit.LIMBE, 0.45)}.get(s, Kit.LIMBE), 0)
		st.content_margin_left = t(13)
		st.content_margin_right = t(13)
		b.add_theme_stylebox_override(s, st)
	return b


## En-tête d'un volet : image ronde ou flèche de retour, titre, précision : {ic ou retour (Callable), nom, sous}.
class Tete extends HBoxContainer:
	var _titre: Label
	var _sous: Label
	var _action := Callable()

	func _init(retour := false) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_theme_constant_override("separation", Ici.t(12))
		if retour:
			var b := Ici.rond("chev_gauche", "Revenir  ·  Échap")
			b.pressed.connect(func(): _action.call())
			add_child(b)
		else:
			var p := PanelContainer.new()
			p.custom_minimum_size = Vector2.ONE * Ici.t(44)
			p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			p.add_theme_stylebox_override("panel", Kit.cadre(Kit.CHOISI, Ici.t(22), Kit.RIEN, 0))
			add_child(p)
		var v := Kit.pile(0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		add_child(v)
		_titre = Kit.titre(Ici.t(21), "", Kit.TEXTE, true)
		_sous = Ici.etiquette(14, "", Kit.DISCRET)
		_sous.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(_titre)
		v.add_child(_sous)

	func regler(d: Dictionary) -> void:
		_titre.text = d.nom
		_sous.text = d.get("sous", "")
		_sous.visible = _sous.text != ""
		_action = d.get("retour", Callable())
		if d.has("ic"):
			var p := get_child(0)
			Kit.vider(p)
			var i := Ici.icone(d.ic, 22, Kit.LIMBE)
			i.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			p.add_child(i)


## Titre de partie, ou phrase d'un volet : {x, forme : « titre » (forte), « groupe » (discret), sinon texte}.
class Phrase extends Label:
	func _init(forme: String) -> void:
		add_theme_font_size_override("font_size", Ici.t({"titre": 16.0, "groupe": 13.5}.get(forme, 15.0)))
		add_theme_color_override("font_color", {"titre": Kit.TEXTE, "groupe": Kit.DISCRET}.get(forme, Kit.DOUX))
		if forme == "titre":
			add_theme_font_override("font", Kit.police("fort"))
		autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func regler(d: Dictionary) -> void:
		text = d.x.replace(" %", "\u00a0%")   # le signe reste avec son nombre


## Ce que l'on peut faire : une phrase et ses boutons : {x, l: [[nom, précision (prix), icône, Callable], …]} ; le premier est mis en avant.
class Faire extends PanelContainer:
	var _x: Phrase
	var _pile: VBoxContainer
	var _vu := []
	var _l := []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_theme_stylebox_override("panel", Kit.cadre(Kit.CREUX, Ici.t(12), Kit.RIEN, Ici.t(14)))
		_pile = Kit.pile(Ici.t(9))
		_pile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_pile)
		_x = Phrase.new("")
		_pile.add_child(_x)

	func regler(d: Dictionary) -> void:
		_x.regler(d)
		_x.visible = d.x != ""
		_l = d.l
		var noms := _l.map(func(b): return [b[0], b[1]])
		if noms == _vu:
			return
		_vu = noms
		while _pile.get_child_count() > 1:
			var c := _pile.get_child(1)
			_pile.remove_child(c)
			c.queue_free()
		for i in _l.size():
			var b := Kit.bouton(_l[i][0] + ("  ·  " + _l[i][1] if _l[i][1] != "" else ""), func(): _l[i][3].call(), 0.0, Ici.t(44))
			b.focus_mode = Control.FOCUS_ALL
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			if i == 0:
				Kit.principal(b)
			else:
				Kit.ordinaire(b)
			b.add_theme_font_size_override("font_size", Ici.t(15.5))
			if _l[i][2] != "":
				Ici.fx.set_icon(b, _l[i][2], Ici.t(18))
			_pile.add_child(b)


## Lien discret : {x, a (Callable)}.
class Lien extends Button:
	var _action := Callable()

	func _init() -> void:
		flat = true
		focus_mode = Control.FOCUS_ALL
		alignment = HORIZONTAL_ALIGNMENT_LEFT
		size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		custom_minimum_size.y = Ici.t(32)
		for s in ["normal", "hover", "pressed", "hover_pressed"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		add_theme_font_size_override("font_size", Ici.t(15))
		add_theme_color_override("font_color", Kit.LIMBE)
		add_theme_color_override("font_hover_color", Kit.TEXTE)
		pressed.connect(func(): _action.call())
		draw.connect(func(): draw_line(Vector2(0, size.y - Ici.t(6)), Vector2(size.x, size.y - Ici.t(6)), Color(Kit.LIMBE, 0.55), 1.5))

	func regler(d: Dictionary) -> void:
		text = d.x
		_action = d.a


## Bouton d'une seule image, sans fond.
static func rond(icone_: String, aide: String, cote := 32.0) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2.ONE * t(cote)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.tooltip_text = aide
	b.accessibility_name = aide
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	fx.set_icon(b, icone_, t(18))
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for s in ["normal", "disabled"]:
		b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	for s in ["hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(s, Kit.cadre(Color(Kit.LIMBE, 0.12), t(10), Kit.RIEN, 0))
	b.add_theme_color_override("icon_normal_color", Kit.DISCRET)
	b.add_theme_color_override("icon_disabled_color", Color(Kit.DISCRET, 0.3))
	b.add_theme_color_override("icon_hover_color", Kit.TEXTE)
	b.add_theme_color_override("icon_pressed_color", Kit.LIMBE)
	b.add_theme_color_override("icon_hover_pressed_color", Kit.LIMBE)
	return b


## Bulle posée près d'un point de l'écran, par-dessus tout le reste.
class Bulle extends PanelContainer:
	var texte: Label

	func _init() -> void:
		top_level = true
		z_index = 100
		visible = false
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_theme_stylebox_override("panel", Kit.cadre(Color(Kit.ENCRE, 0.96), 14, Color(Kit.LIMBE, 0.35), 14))
		texte = Ici.etiquette(14, "", Kit.TEXTE)
		add_child(texte)

	func dire(l: String, p: Vector2) -> void:
		texte.text = l
		visible = l != ""
		if not visible:
			return
		reset_size()
		var vue := get_viewport_rect().size
		var ec := float(Ici.t(14))
		global_position = Vector2(p.x + ec if p.x + ec + size.x < vue.x - 8.0 else p.x - ec - size.x, clampf(p.y - size.y * 0.3, 8.0, vue.y - size.y - 8.0))


# --- Couleurs des quantités ---------------------------------------------------------------

const CHAUD := [Color("#2f3b52"), Color("#8a5a3c"), Color("#f08a4b"), Color("#ffd3a0")]     # d'autant plus clair que c'est fort
const PORTEE := [Color("#39435a"), Color("#2f6cb0"), Color("#7dbcff")]
const PORTEE_CLAIR := [Color("#a3a7ad"), Color("#4f86bd"), Color("#0b4c93")]   # fond clair : le plus proche est le plus foncé
const DEUX_POLES := [Color("#e5533d"), Color("#8b909c"), Color("#4a9df0")]


## La même teinte sur le fond de l'âge en cours ; les légendes sont écrites pour un fond sombre.
static func vue(c: Color) -> Color:
	var i := PORTEE.find(c)
	return PORTEE_CLAIR[i] if Kit.CLAIR and i >= 0 else c


static func rampe(r: Array, v: float) -> Color:
	if Kit.CLAIR and r == PORTEE:
		r = PORTEE_CLAIR
	v = clampf(v, 0.0, 1.0) * (r.size() - 1)
	var i := mini(int(v), r.size() - 2)
	return (r[i] as Color).lerp(r[i + 1], v - i)


# --- Assemblage ---------------------------------------------------------------------------

## Met à jour les briques d'une boîte. parts : [{t: type, …}] ; même suite de types : mise à jour en place.
static func poser(boite: Container, parts: Array, faire: Callable) -> void:
	var forme := parts.map(func(p): return p.t + str(p.get("forme", "")))
	if boite.get_meta("forme", []) != forme:
		Kit.vider(boite)
		boite.set_meta("forme", forme)
		for p in parts:
			boite.add_child(faire.call(p))
	for i in parts.size():
		boite.get_child(i).regler(parts[i])


static func brique(p: Dictionary) -> Control:
	match p.t:
		"grand": return Grand.new()
		"lignes": return Lignes.new()
		"partage": return Partage.new()
		"damier": return Damier.new()
		"tableau": return Tableau.new()
		"puces": return Puces.new()
		"tete": return Tete.new(p.has("retour"))
		"phrase": return Phrase.new(p.get("forme", ""))
		"faire": return Faire.new()
		"lien": return Lien.new()
	return Note.new()
