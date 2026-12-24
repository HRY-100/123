extends Control
## Écran de jeu « Cadran » : une planète se lève en bas de l'écran. Les outils suivent son bord,
## leurs options se placent sur une seconde orbite, les actions sont dans les deux coins.
## Ce fichier dessine et place ; game_scene.gd crée les boutons et leurs actions.
##   choisir un outil    le satellite fait le tour du bord et s'arrête devant lui, avec un rebond
##   ouvrir ses options  elles partent de l'outil et rejoignent leur place, les plus proches d'abord
##   passer à un autre   l'orbite des options tourne, dans le sens du déplacement
##   fermer              elle s'enfonce derrière la planète
## La lumière du bord suit l'heure de la ville : à gauche le matin, en haut à midi, à droite le soir.

const Kit := preload("res://bench/ui/kit.gd")

# Dessin, en unités de la maquette (1600 × 900) ; e les convertit en unités d'interface.
const R := 1100.0            # rayon de la planète
const VUE := 192.0           # ce qui dépasse du bas de l'écran
const RETRAIT := 54.0        # outils : sous le bord ; options : au-dessus
const PAS := 90.0            # d'un outil au suivant, au plus
const ETENDUE := 900.0       # du premier outil au dernier : plus loin, la planète descend sous l'écran
const COIN := 94.0           # colonne d'un coin, marges comprises
const E_MAX := 1.4625        # 2340 / 1600

const VOL := 0.46            # s [PI] : une option rejoint sa place
const TOURNE := 0.52
const PLONGE := 0.26
const LEVE := 1.1            # la planète se lève
const ANGLE := 11.0          # degrés

signal range_               # les places viennent de changer

const SHADER := "
shader_type canvas_item;
uniform vec2 centre;
uniform float rayon = 1000.0;
uniform float soleil = 0.0;
uniform float jour = 1.0;
uniform vec3 fond : source_color = vec3(0.05);
uniform vec3 lumiere : source_color = vec3(1.0);
uniform sampler2D matiere : source_color, repeat_enable, filter_linear_mipmap;
uniform float grain = 0.0;
varying vec2 p;
void vertex() { p = VERTEX; }
void fragment() {
	vec2 q = p - centre;
	float d = length(q);
	float w = max(fwidth(d), 0.001);
	float a = atan(q.x, -q.y);
	float t = d / rayon;
	float dedans = smoothstep(w, -w, d - rayon);
	vec3 c = fond * mix(0.7, 1.05, smoothstep(0.86, 0.95, t));
	c *= mix(vec3(1.0), texture(matiere, q / 760.0).rgb * 7.0, grain);
	float l = mix(0.5, 0.62 + 0.38 * exp(-pow((a - soleil) / 0.2, 2.0)), jour);
	c = mix(c, c * 1.35 + lumiere * 0.16 * (0.55 + 0.75 * l), smoothstep(0.945, 1.0, t));
	float bord = smoothstep(1.3 + w, 1.3 - w, abs(d - rayon));
	float lueur = (1.0 - dedans) * 0.46 * l * exp(-max(d - rayon, 0.0) / 26.0);
	vec3 f = mix(lumiere, c, dedans);
	f = mix(f, mix(lumiere, vec3(1.0), l * 0.6), bord);
	COLOR = vec4(f, max(max(dedans * 0.97, bord * (0.35 + 0.65 * l)), lueur));
}
"


## La planète. Elle arrête les clics, le ciel autour les laisse passer jusqu'à la carte.
class Disque extends ColorRect:
	var centre := Vector2.ZERO
	var rayon := 1.0
	func _has_point(p: Vector2) -> bool:
		return p.distance_to(centre) < rayon


## L'orbite des options, en tirets, derrière elles.
class Trace extends Control:
	var centre := Vector2.ZERO
	var rayon := 1.0
	func _draw() -> void:
		var pts := PackedVector2Array()
		var demi := asin(clampf(size.x * 0.5 / rayon, 0.0, 1.0))
		var pas := 7.0 / rayon
		var a := -demi
		while a < demi:
			pts.append(centre + Vector2(sin(a), -cos(a)) * rayon)
			a += pas
		if pts.size() % 2 == 1:
			pts.resize(pts.size() - 1)
		if pts.size() > 1:
			draw_multiline(pts, Color(Kit.LIMBE, 0.5), 2.0, true)


## Point ivoire posé sur le bord, devant l'outil choisi.
class Satellite extends Control:
	var centre := Vector2.ZERO
	var rayon := 1.0
	var grosseur := 9.0
	var depuis := 0.0:
		set(v):
			depuis = v
			queue_redraw()
	var angle := 0.0:
		set(v):
			angle = v
			queue_redraw()
	func _draw() -> void:
		if absf(depuis - angle) * rayon > 2.0:   # traînée le long du bord
			var pts := PackedVector2Array()
			var cs := PackedColorArray()
			for i in 13:
				var a := lerpf(depuis, angle, i / 12.0)
				pts.append(centre + Vector2(sin(a), -cos(a)) * rayon)
				cs.append(Color(1, 1, 1, i / 12.0))
			draw_polyline_colors(pts, cs, 4.0, true)
		var p := centre + Vector2(sin(angle), -cos(angle)) * rayon
		draw_circle(p, grosseur * 1.65, Color(Kit.LIMBE, 0.35), true, -1.0, true)
		draw_circle(p, grosseur, Kit.IVOIRE, true, -1.0, true)


var fx                          # ui_fx.gd
var e := E_MAX                  # unités d'interface par unité de la maquette
var disque: Disque
var bas: Control                # tout ce qui se lève avec la planète
var temps: HBoxContainer        # date, météo, vitesses
var outils: Array[Button] = []
var orbites := {}               # outil → Control qui porte ses options
var outil := 0
var ouvert := -1                # outil dont les options sont montrées, -1 sinon
var _sat: Satellite
var _trace: Trace
var _coins := []                # [cadre, colonne] : gauche, droite
var _panneaux := [[], []]       # panneaux de coin : à gauche, à droite (un seul ouvert par côté)
var _m: ShaderMaterial
var _opt_rayon := 0.0           # bord extérieur des options ouvertes, et leur demi-largeur
var _opt_demi := 0.0
var _heure := -1.0


func _init(f) -> void:
	fx = f
	name = "Cadran"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	bas = _calque()
	add_child(bas)
	disque = Disque.new()
	disque.color = Color.WHITE
	_m = ShaderMaterial.new()
	_m.shader = Shader.new()
	_m.shader.code = SHADER
	disque.material = _m
	_m.set_shader_parameter("fond", Kit.FOND)
	_m.set_shader_parameter("lumiere", Kit.LIMBE)
	bas.add_child(disque)
	_trace = Trace.new()
	_trace.set_anchors_preset(Control.PRESET_FULL_RECT)
	_trace.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trace.modulate.a = 0.0
	bas.add_child(_trace)
	bas.move_child(_trace, 0)
	temps = Kit.rangee(26)
	temps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	temps.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	temps.grow_horizontal = Control.GROW_DIRECTION_BOTH
	temps.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bas.add_child(temps)
	_sat = Satellite.new()
	_sat.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bas.add_child(_sat)


## Le disque est fait de cette matière : pierre à la Préhistoire.
func matiere(t: Texture2D, grain: float) -> void:
	_m.set_shader_parameter("matiere", t)
	_m.set_shader_parameter("grain", grain)


func _calque() -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


# --- Ce que game_scene.gd y pose -----------------------------------------------------------

## Outil sur le bord : une icône et son nom, sans cadre ; choisi, il prend la lumière du bord.
func ajouter_outil(b: Button, icone: String, couleur := Kit.TEXTE) -> void:
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(st, Kit.cadre(Kit.RIEN, 22, Kit.RIEN, 2))
	b.add_theme_color_override("font_pressed_color", Kit.LIMBE)
	b.add_theme_color_override("font_hover_pressed_color", Kit.LIMBE)
	Kit.teinter_icone(b, couleur, Kit.LIMBE if couleur == Kit.TEXTE else couleur)
	b.add_theme_color_override("icon_disabled_color", Color(couleur, 0.35))
	b.set_meta("icone", icone)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.clip_text = true
	bas.add_child(b)
	outils.append(b)


## Orbite d'options d'un outil ; ses enfants sont les options.
func ajouter_orbite(t: int) -> Control:
	var o := Control.new()
	o.mouse_filter = Control.MOUSE_FILTER_IGNORE
	o.visible = false
	o.offset_transform_pivot_ratio = Vector2.ZERO
	o.child_entered_tree.connect(func(b: Node): _habiller_option(b as Button))
	bas.add_child(o)
	bas.move_child(o, 1)   # derrière la planète : elles s'y enfoncent en se fermant
	orbites[t] = o
	return o


func _habiller_option(b: Button) -> void:
	if b == null or b.has_meta("option"):
		return
	b.set_meta("option", true)
	b.add_theme_stylebox_override("normal", _pilule(Color(Kit.FOND, 0.93), Color(Kit.LIMBE, 0.16)))
	b.add_theme_stylebox_override("hover", _pilule(Kit.BOUTON.lightened(0.05), Color(Kit.LIMBE, 0.6)))
	b.add_theme_stylebox_override("disabled", _pilule(Color(Kit.FOND, 0.9), Color(Kit.LIMBE, 0.06)))
	for st in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, _pilule(Kit.IVOIRE, Kit.RIEN))
	for c in ["font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, Kit.ENCRE)


static func _pilule(fond: Color, bord: Color) -> StyleBoxFlat:
	var st := Kit.cadre(fond, 26, bord, 4)
	st.content_margin_left = 6
	st.content_margin_right = 6
	return st


## Colonne de boutons ronds d'un coin.
func coin(droite: bool) -> VBoxContainer:
	var p := PanelContainer.new()
	p.anchor_top = 1.0
	p.anchor_bottom = 1.0
	p.anchor_left = 1.0 if droite else 0.0
	p.anchor_right = p.anchor_left
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN if droite else Control.GROW_DIRECTION_END
	p.add_theme_stylebox_override("panel", cadre_pilule())
	add_child(p)
	var v := Kit.pile(4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	_coins.append([p, v])
	return v


static func cadre_pilule(marge := 7) -> StyleBoxFlat:
	return Kit.cadre(Color(Kit.FOND, 0.86), 60, Color(Kit.LIMBE, 0.14), marge)


## Bouton rond à icône : son nom et son raccourci apparaissent à côté dès qu'on s'approche.
func rond(b: Button, icone: String, nom: String, touche := "", a_gauche := false) -> Button:
	b.text = ""
	b.tooltip_text = ""
	b.set_meta("icone", icone)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(st, Kit.cadre({"normal": Kit.RIEN, "disabled": Kit.RIEN, "hover": Color(Kit.LIMBE, 0.1)}.get(st, Kit.CHOISI), 60, Kit.RIEN, 0))
	var et := PanelContainer.new()
	et.add_theme_stylebox_override("panel", Kit.cadre(Kit.IVOIRE, 14, Kit.RIEN, 9))
	et.mouse_filter = Control.MOUSE_FILTER_IGNORE
	et.visible = false
	et.z_index = 5
	var l := Kit.texte(22, nom + ("  ·  " + touche if touche != "" else ""), Kit.ENCRE)
	l.add_theme_font_override("font", Kit.police("fort"))
	et.add_child(l)
	b.add_child(et)
	b.set_meta("etiquette", [et, a_gauche, l])
	var montrer := func(oui: bool):
		et.reset_size()
		et.position = Vector2(-et.size.x - 12.0 if a_gauche else b.size.x + 12.0, (b.size.y - et.size.y) * 0.5)
		et.visible = oui
		if oui and not fx.reduce:
			et.modulate.a = 0.0
			fx._tween(et, "fx_appear").tween_property(et, "modulate:a", 1.0, 0.15)
	b.mouse_entered.connect(montrer.bind(true))
	b.mouse_exited.connect(montrer.bind(false))
	b.focus_entered.connect(montrer.bind(true))
	b.focus_exited.connect(montrer.bind(false))
	return b


## Panneau d'un coin, vide : {cadre, titre, defil, boite}. Il s'ouvre et se ferme par « visible » ;
## l'ouvrir ferme celui qui était à sa place.
func panneau(titre: String, droite: bool, largeur := 430.0) -> Dictionary:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Kit.cadre(Color(Kit.FOND, 0.94), 30, Color(Kit.LIMBE, 0.16), 22))
	p.visible = false
	var v := Kit.pile(12)
	p.add_child(v)
	var tete := Kit.rangee(10)
	v.add_child(tete)
	var t := Kit.titre(25, titre)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.clip_text = true
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tete.add_child(t)
	tete.add_child(fermer(func(): p.visible = false))
	var defil := ScrollContainer.new()
	defil.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(defil)
	var boite := Kit.pile(12)
	boite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	defil.add_child(boite)
	var placer := func(): poser_panneau(p, defil, boite, droite, largeur)
	boite.minimum_size_changed.connect(placer)
	range_.connect(placer)
	p.ready.connect(placer, CONNECT_DEFERRED)
	p.visibility_changed.connect(func():
		if not p.is_visible_in_tree():
			return
		for autre in _panneaux[int(droite)]:
			if autre != p:
				autre.visible = false
		placer.call()
		monter_panneau(p, droite))
	_panneaux[int(droite)].append(p)
	return {"cadre": p, "titre": t, "defil": defil, "boite": boite}


## Croix ronde d'une fiche ou d'un panneau.
func fermer(action: Callable) -> Button:
	var b := Kit.bouton("", action, 48, 48)
	fx.set_icon(b, "close", 24)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for st in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, Kit.cadre(Color(Kit.LIMBE, 0.0 if st == "normal" else 0.12), 60, Kit.RIEN, 0))
	b.tooltip_text = "Fermer"
	return b


## Panneau ouvert de ce côté, null sinon.
func panneau_ouvert(droite: bool) -> Control:
	for p: Control in _panneaux[int(droite)]:
		if p.is_visible_in_tree():
			return p
	return null


## Nombre à voir (demandes en cours, conseils) sur un bouton rond ; 0 : rien.
func pastille(b: Button, n: int) -> void:
	var l: Label = b.get_meta("pastille") if b.has_meta("pastille") else null
	if l == null:
		if n <= 0:
			return
		l = Kit.texte(17, "", Kit.ENCRE)
		l.add_theme_font_override("font", Kit.police("fort"))
		var st := Kit.cadre(Kit.LIMBE, 60, Kit.RIEN, 0)
		st.content_margin_left = 7
		st.content_margin_right = 7
		l.add_theme_stylebox_override("normal", st)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size.x = 24
		l.anchor_left = 1.0
		l.anchor_right = 1.0
		l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		l.offset_right = 4
		l.offset_top = -4
		l.offset_bottom = 20
		b.add_child(l)
		b.set_meta("pastille", l)
	var avant := int(l.text) if l.text != "" else 0
	l.text = str(n)
	l.visible = n > 0
	if n > avant:
		fx.pulse(l, 1)


# --- Géométrie -----------------------------------------------------------------------------

func centre() -> Vector2:
	return Vector2(size.x * 0.5, size.y + (R - VUE) * e)


func sur(rayon: float, a: float) -> Vector2:
	return centre() + Vector2(sin(a), -cos(a)) * rayon


func pas_outil() -> float:
	return minf(minf(PAS, ETENDUE / maxi(outils.size() - 1, 1)) * e, (size.x - 2.0 * (COIN - 4.0) * e) / maxi(outils.size(), 1))


## Une seule taille pour tous les noms d'outils : les polices larges se réduisent jusqu'à tenir.
func _taille_noms() -> int:
	var t := roundi(15.5 * e)
	var large := 0.0
	for b in outils:
		large = maxf(large, b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, t).x)
	return mini(t, floori(t * (pas_outil() - 12.0) / maxf(large, 1.0)))


func angle_outil(i: int) -> float:
	return (i - (outils.size() - 1) * 0.5) * pas_outil() / ((R - RETRAIT) * e)


## Ordonnée au-dessus de laquelle aucune option d'une rangée, ouverte ou non, ne monte à partir de x.
## Une option de 92 × 76 qui touche x a son milieu, donc son point le plus haut, une demi-largeur plus près du centre.
func haut_options(x: float) -> float:
	return _hauteur((R + RETRAIT) * e, maxf(0.0, absf(x - centre().x) - 46.0 * e)) - 38.0 * e


## Ordonnée du haut d'une colonne de boutons.
func haut_coin(droite: bool) -> float:
	return size.y - 16.0 * e - (_coins[int(droite)][0] as Control).get_combined_minimum_size().y


## Ordonnée la plus haute de la planète (et des options ouvertes) entre deux abscisses.
func bord(x0: float, x1: float) -> float:
	var c := centre()
	var d := 0.0 if x0 <= c.x and x1 >= c.x else minf(absf(x0 - c.x), absf(x1 - c.x))
	var y := _hauteur(R * e, d)
	if ouvert >= 0 and d < _opt_demi:
		y = minf(y, _hauteur(_opt_rayon, d))
	return y


func _hauteur(r: float, d: float) -> float:
	return size.y if d >= r else minf(centre().y - sqrt(r * r - d * d), size.y)


## Bas des pastilles du haut.
func haut_libre() -> float:
	return 90.0 * e


## Place d'un panneau à côté d'une colonne : au-dessus de la planète, sous les pastilles.
func zone_panneau(droite: bool, largeur := 430.0) -> Rect2:
	var l := minf(largeur * e, (size.x - 2.0 * COIN * e) * 0.62)
	var x := size.x - COIN * e - l if droite else COIN * e
	var y1 := minf(bord(x, x + l) - 14.0 * e, size.y - 16.0 * e)
	return Rect2(x, haut_libre(), l, y1 - haut_libre())


## Pose un panneau à sa place : il grandit vers le haut avec son contenu, puis défile.
func poser_panneau(p: PanelContainer, defil: ScrollContainer, contenu: Control, droite: bool, largeur := 430.0) -> void:
	var z := zone_panneau(droite, largeur)
	p.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.offset_left = z.position.x
	p.offset_right = z.end.x
	p.offset_bottom = z.end.y - size.y
	var autres := p.get_combined_minimum_size().y - defil.custom_minimum_size.y
	defil.custom_minimum_size.y = clampf(contenu.get_combined_minimum_size().y, 0.0, maxf(z.size.y - autres, 60.0))
	p.offset_top = p.offset_bottom - 1.0   # une marge inchangée ne referait pas la taille du cadre
	p.offset_top = p.offset_bottom


# --- Mise en place -------------------------------------------------------------------------

func ranger() -> void:
	if size.x < 10.0:
		return
	e = clampf(minf(size.x / 1140.0, size.y / 640.0), 1.0, E_MAX)
	var c := centre()
	var y0 := size.y - (VUE + 90.0) * e
	disque.position = Vector2(0, y0)
	disque.size = Vector2(size.x, size.y - y0)
	disque.centre = c - disque.position
	disque.rayon = R * e
	_m.set_shader_parameter("centre", disque.centre)
	_m.set_shader_parameter("rayon", R * e)
	var ecrit := _taille_noms()
	for i in outils.size():
		var b := outils[i]
		_icone(b, 27.0)
		b.add_theme_font_size_override("font_size", ecrit)
		b.add_theme_constant_override("icon_max_width", 0)
		var s := Vector2(pas_outil() - 2.0, 72.0 * e)
		b.custom_minimum_size = Vector2.ZERO
		b.size = s
		b.position = sur((R - RETRAIT) * e, angle_outil(i)) - s * 0.5
	temps.add_theme_constant_override("separation", roundi(22 * e))
	temps.offset_bottom = -10.0 * e
	temps.offset_top = temps.offset_bottom
	temps.offset_left = 0.0
	temps.offset_right = 0.0
	_trace.centre = c
	_trace.rayon = (R + RETRAIT) * e
	_trace.queue_redraw()
	_sat.centre = c
	_sat.rayon = R * e
	_sat.grosseur = 9.0 * e
	_sat.depuis = angle_outil(outil)
	_sat.angle = angle_outil(outil)
	for i in _coins.size():
		for b in _coins[i][1].get_children():
			if b is Button:
				taille_ronde(b)
		var p: PanelContainer = _coins[i][0]
		p.reset_size()   # après ses boutons : elle peut avoir rétréci
		p.offset_left = -16.0 * e if i == 1 else 16.0 * e
		p.offset_right = p.offset_left
		p.offset_bottom = -16.0 * e
		p.offset_top = p.offset_bottom
	for t in orbites:
		_placer_options(t)
	range_.emit()


func taille_ronde(b: Button) -> void:
	b.custom_minimum_size = Vector2.ONE * 52.0 * e
	_icone(b, 24.0)
	if b.has_meta("etiquette"):
		(b.get_meta("etiquette")[2] as Label).add_theme_font_size_override("font_size", roundi(16.0 * e))


func _icone(b: Button, cote: float) -> void:
	b.icon = fx.icon(b.get_meta("icone"), roundi(cote * e), Color.WHITE)


## Options d'un outil : à la suite sur une orbite ; sur deux si elles n'y tiennent pas.
func _placer_options(t: int) -> void:
	var o: Control = orbites[t]
	var bs := []
	for b in o.get_children():
		if b is Button and (b as Button).visible:
			bs.append(b)
	var n := bs.size()
	if n == 0:
		return
	var police := Kit.police("fort")
	var fs := roundi(float(o.get_meta("police", 15.5)) * e)
	var l := (90.0 if n > 6 else 118.0) * e
	for b: Button in bs:
		b.add_theme_font_size_override("font_size", fs)
		for ligne in b.text.split("\n"):
			l = maxf(l, police.get_string_size(ligne, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 18.0)
	var h := float(o.get_meta("haut", 58.0)) * e
	var saut := l + (4.0 if n > 6 else 8.0) * e   # d'une option à la suivante, en largeur
	var demi := size.x * 0.5 - (COIN - 8.0) * e - l * 0.5
	var par_rang := maxi(int(2.0 * demi / saut) + 1, 1)
	var m := ceili(float(n) / par_rang)
	var q := ceili(float(n) / m)
	# D'une orbite à la suivante : de quoi ne pas se toucher, même en quinconce sur la pente.
	var pas := h + 6.0 * e
	if m > 1 and (q - (n - q * (m - 1))) % 2 == 1:
		pas += tan(asin(clampf((q - 1) * 0.5 * saut / ((R + RETRAIT) * e), 0.0, 0.9))) * saut * 0.5
	var cadre := Rect2()
	var places := []
	for i in n:
		var rang := i / q
		var r := (R + RETRAIT) * e + pas * (m - 1 - rang)
		var x := (i % q - (mini(q, n - rang * q) - 1) * 0.5) * saut
		var p := centre() + Vector2(x, -sqrt(r * r - x * x)) - Vector2(l, h) * 0.5
		places.append(p)
		cadre = Rect2(p, Vector2(l, h)) if i == 0 else cadre.merge(Rect2(p, Vector2(l, h)))
	cadre = cadre.grow(6.0)
	o.position = cadre.position
	o.size = cadre.size
	o.offset_transform_pivot = centre() - o.position
	for i in n:
		var b: Button = bs[i]
		b.custom_minimum_size = Vector2.ZERO
		b.size = Vector2(l, h)
		b.position = places[i] - o.position
	if t == ouvert:
		_opt_rayon = (R + RETRAIT) * e + pas * (m - 1) + h * 0.5
		_opt_demi = cadre.size.x * 0.5


# --- Mouvements ----------------------------------------------------------------------------

func choisir(t: int) -> void:
	var avant := outil
	outil = t
	var a := angle_outil(t)
	_sat.depuis = _sat.angle
	if fx.reduce or not is_visible_in_tree():
		_sat.depuis = a
		_sat.angle = a
	elif t != avant:
		var tw: Tween = fx._tween(_sat, "fx_sat")
		tw.tween_property(_sat, "angle", a, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(_sat, "depuis", a, 0.4).set_delay(0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var suite := t if orbites.has(t) else -1
	if suite == ouvert:
		return
	var sens := signf(t - avant) if suite >= 0 and ouvert >= 0 else 0.0
	if ouvert >= 0:
		_fermer(orbites[ouvert], sens)
	ouvert = suite
	if ouvert >= 0:
		_placer_options(ouvert)
		_ouvrir(orbites[ouvert], sens)
	_tracer(1.0 if ouvert >= 0 else 0.0)


func _tracer(v: float) -> void:
	fx._tween(_trace, "fx_trace").tween_property(_trace, "modulate:a", v, fx.dur(0.5) + 0.001)


func _ouvrir(o: Control, sens: float) -> void:
	fx.arreter(o, "fx_orbite")
	o.offset_transform_enabled = true
	o.offset_transform_position = Vector2.ZERO
	o.offset_transform_rotation = 0.0
	o.modulate.a = 1.0
	o.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	o.visible = true
	for b in o.get_children():
		(b as Control).offset_transform_enabled = false
		(b as Control).modulate.a = 1.0
	if fx.reduce or not is_visible_in_tree():
		return
	var tw: Tween = fx._tween(o, "fx_orbite")
	tw.set_parallel(true)
	if sens != 0.0:
		o.offset_transform_rotation = deg_to_rad(sens * ANGLE)
		o.modulate.a = 0.0
		tw.tween_property(o, "offset_transform_rotation", 0.0, TOURNE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(o, "modulate:a", 1.0, TOURNE * 0.6)
		return
	var d := sur((R - 20.0) * e, angle_outil(outil)) - o.position
	for b: Control in o.get_children():
		var ici := b.position + b.size * 0.5
		var attente := minf(absf(ici.x - d.x) / e * 0.00032, 0.24)
		b.offset_transform_enabled = true
		b.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
		b.offset_transform_position = d - ici
		b.offset_transform_scale = Vector2.ONE * 0.2
		b.modulate.a = 0.0
		tw.tween_property(b, "offset_transform_position", Vector2.ZERO, VOL).set_delay(attente).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "offset_transform_scale", Vector2.ONE, VOL).set_delay(attente).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "modulate:a", 1.0, VOL * 0.5).set_delay(attente)


func _fermer(o: Control, sens: float) -> void:
	fx.arreter(o, "fx_orbite")
	if fx.reduce or not is_visible_in_tree():
		o.visible = false
		return
	var tw: Tween = fx._tween(o, "fx_orbite")
	o.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	o.offset_transform_enabled = true
	tw.set_parallel(true)
	if sens != 0.0:
		tw.tween_property(o, "offset_transform_rotation", deg_to_rad(-sens * ANGLE), PLONGE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	else:
		tw.tween_property(o, "offset_transform_position", Vector2(0, 80.0 * e), PLONGE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(o, "modulate:a", 0.0, PLONGE)
	tw.chain().tween_callback(o.set_visible.bind(false))


## Lever de planète : à l'arrivée dans la ville et au retour d'une promenade.
func lever() -> void:
	if fx.reduce:
		return
	bas.offset_transform_enabled = true
	bas.offset_transform_position = Vector2(0, (VUE + 30.0) * e)
	var tw: Tween = fx._tween(bas, "fx_lever")
	tw.tween_property(bas, "offset_transform_position", Vector2.ZERO, LEVE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Un panneau de coin se lève : il monte en se redressant autour de son coin.
func monter_panneau(p: Control, droite: bool) -> void:
	if fx.reduce:
		p.modulate.a = 1.0
		return
	p.offset_transform_enabled = true
	p.offset_transform_pivot_ratio = Vector2(1.0 if droite else 0.0, 1.0)
	p.offset_transform_position = Vector2(0, 60.0 * e)
	p.offset_transform_rotation = deg_to_rad(2.0 if droite else -2.0)
	p.modulate.a = 0.0
	var tw: Tween = fx._tween(p, "fx_slide")
	tw.set_parallel(true)
	tw.tween_property(p, "offset_transform_position", Vector2.ZERO, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "offset_transform_rotation", 0.0, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "modulate:a", 1.0, 0.22)


## Heure de la ville (0 à 24) : place de la lumière sur le bord, plus faible la nuit.
func eclairer(h: float) -> void:
	if absf(h - _heure) < 0.05:
		return
	_heure = h
	_m.set_shader_parameter("soleil", (h - 12.0) / 6.5 * 0.52)
	_m.set_shader_parameter("jour", clampf(minf(h - 5.0, 21.0 - h) / 2.0, 0.0, 1.0))
