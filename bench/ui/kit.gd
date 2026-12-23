extends RefCounted
## Style commun de l'interface, « Orbite » : encre presque noire, textes ivoire, lumière bleue
## d'atmosphère. Couleurs, cadres, textes, boutons, thème. Sans lien avec une partie : l'écran
## d'accueil, la planète et la ville s'en servent (la ville par city_data.gd).

const FOND := Color(0.035, 0.047, 0.078)            # panneaux (#090c14)
const UI_BG := Color(0.035, 0.047, 0.078, 0.92)     # panneaux de la ville
const CARTE := Color(0.063, 0.086, 0.141, 1.0)      # cartes (#101624)
const LISERE := Color(0.804, 0.886, 1.0, 0.2)       # liserés : lumière très faible
const BOUTON := Color(0.051, 0.071, 0.125)          # boutons (#0d1220)
const CHOISI := Color(0.09, 0.125, 0.227)           # fond de ce qui est choisi (#17203a)
const ACCENT := Color(0.22, 0.455, 0.71)            # aplats bleus, sous un texte blanc (#3874b5)
const LIMBE := Color(0.663, 0.847, 1.0)             # lumière d'atmosphère (#a9d8ff) : traits, lueurs
const IVOIRE := Color(0.961, 0.945, 0.918)          # action principale (#f5f1ea)
const ENCRE := Color(0.039, 0.051, 0.082)           # texte sur ivoire (#0a0d15)
const TEXTE := Color(0.961, 0.945, 0.918)
const DOUX := Color(0.835, 0.847, 0.878)
const DISCRET := Color(0.659, 0.694, 0.757)         # texte secondaire (#a8b1c1)
const BON := Color(0.29, 0.87, 0.5)
const MAUVAIS := Color(0.97, 0.44, 0.44)
const RIEN := Color(0, 0, 0, 0)
const ROND := 60                                    # rayon des boutons : la pilule

static var _polices := {}


## Police du jeu : « texte » (Figtree), « fort » (la même, demi-grasse), « titre » (Unbounded).
## Un signe absent est pris dans la police de Godot.
static func police(nom := "texte") -> Font:
	if not _polices.has(nom):
		var f := FontVariation.new()
		f.base_font = load("res://bench/ui/polices/%s.ttf" % ("Unbounded" if nom == "titre" else "Figtree"))
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): {"texte": 400, "fort": 600, "titre": 600}[nom]}
		f.fallbacks = [ThemeDB.fallback_font]
		_polices[nom] = f
	return _polices[nom]


## Titre de fenêtre ou de menu.
static func titre(taille: int, t: String, couleur := TEXTE, plie := false) -> Label:
	var l := texte(taille, t, couleur, plie)
	l.add_theme_font_override("font", police("titre"))
	return l


static func cadre(fond: Color, rayon := 18, bord := RIEN, marge := 18) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = fond
	st.set_corner_radius_all(rayon)
	if bord.a > 0.0:
		st.set_border_width_all(2)
		st.border_color = bord
	st.set_content_margin_all(marge)
	return st


## Fond de bouton : le texte reste à l'écart des bouts arrondis.
static func pilule(fond: Color, rayon := ROND, bord := RIEN) -> StyleBoxFlat:
	var st := cadre(fond, rayon, bord, 10)
	st.content_margin_left = 24.0 if rayon >= ROND else 15.0
	st.content_margin_right = st.content_margin_left
	return st


static func cadre_panneau(fond: Color, rayon: int) -> StyleBoxFlat:
	var st := cadre(fond, rayon, RIEN, 14)
	st.content_margin_left = 18
	st.content_margin_right = 18
	return st


static func texte(taille: int, t: String, couleur := TEXTE, plie := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if plie:   # revient à la ligne selon la largeur disponible
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func bouton(t: String, action := Callable(), largeur := 0.0, hauteur := 72.0) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(largeur, hauteur)
	b.focus_mode = Control.FOCUS_NONE
	if action.is_valid():
		b.pressed.connect(action)
	return b


## Bouton d'action principal : ivoire, texte sombre ; ou la couleur donnée.
static func principal(b: Button, c := IVOIRE) -> Button:
	var clair := c.get_luminance() > 0.5
	b.add_theme_stylebox_override("normal", pilule(c))
	b.add_theme_stylebox_override("hover", pilule(c if clair else c.lightened(0.1)))
	b.add_theme_stylebox_override("pressed", pilule(c.darkened(0.12)))
	b.add_theme_stylebox_override("disabled", pilule(Color(c, 0.35)))
	for e in ["", "_hover", "_pressed", "_focus"]:
		b.add_theme_color_override("font%s_color" % e, ENCRE if clair else Color.WHITE)
	for e in ["normal", "hover", "pressed", "focus"]:   # les icônes sont claires : teintées
		b.add_theme_color_override("icon_%s_color" % e, ENCRE if clair else Color.WHITE)
	return b


## Annule principal() ou discret().
static func ordinaire(b: Button) -> Button:
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.remove_theme_stylebox_override(st)
	for e in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color",
			"icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
		b.remove_theme_color_override(e)
	return b


## Bouton discret (contour seul).
static func discret(b: Button, c := TEXTE) -> Button:
	b.add_theme_stylebox_override("normal", pilule(RIEN, ROND, LISERE))
	b.add_theme_stylebox_override("hover", pilule(Color(1, 1, 1, 0.05), ROND, LISERE))
	b.add_theme_color_override("font_color", c)
	return b


## Carte à choisir : le contenu, et par-dessus un bouton qui montre le survol et le choix.
## Renvoie [carte, bouton].
static func carte_choix(contenu: Control, groupe: ButtonGroup, action: Callable, opacite := 1.0) -> Array:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", cadre(Color(CARTE, opacite), 30, LISERE, 0))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var m := MarginContainer.new()
	for c in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + c, 20)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(contenu)
	p.add_child(m)
	var b := Button.new()
	b.toggle_mode = true
	b.button_group = groupe
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	b.set_meta("carte", true)   # l'anneau de focus suit le bord de la carte
	teinter_choix(b, LIMBE)
	p.add_child(b)
	return [p, b]


static func teinter_choix(b: Button, c: Color) -> void:
	b.add_theme_stylebox_override("normal", cadre(RIEN, 30, RIEN, 0))
	b.add_theme_stylebox_override("hover", cadre(RIEN, 30, Color(LIMBE, 0.35), 0))
	for st in ["pressed", "hover_pressed"]:
		var s := cadre(Color(c, 0.03), 30, c, 0)
		s.set_border_width_all(3)
		b.add_theme_stylebox_override(st, s)


## Les boutons d'une fenêtre s'atteignent au clavier (flèches, Tab, Entrée, Espace).
static func focaliser(n: Node) -> void:
	for c in n.get_children():
		if c is BaseButton:
			(c as BaseButton).focus_mode = Control.FOCUS_ALL
		focaliser(c)


static func rangee(ecart := 12) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", ecart)
	return h


static func pile(ecart := 12) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", ecart)
	return v


## Rangée qui passe à la ligne quand la place manque.
static func flot(ecart := 12) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", ecart)
	f.add_theme_constant_override("v_separation", ecart)
	return f


static func vide_extensible() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func vider(boite: Node) -> void:
	for c in boite.get_children():
		boite.remove_child(c)
		c.queue_free()


## « 12 400 »
static func nombre(v: int) -> String:
	var s := str(absi(v))
	var o := ""
	while s.length() > 3:
		o = " " + s.right(3) + o
		s = s.left(-3)
	return ("-" if v < 0 else "") + s + o


## « 2026-12-04T16:40:01 » → « 4 déc. 2026 à 16 h 40 ».
static func date_lisible(iso: String) -> String:
	var m := ["janv.", "févr.", "mars", "avr.", "mai", "juin", "juil.", "août", "sept.", "oct.", "nov.", "déc."]
	var p := iso.replace("T", " ").split(" ")
	if p.size() < 2:
		return iso
	var d := p[0].split("-")
	var t := p[1].split(":")
	if d.size() < 3 or t.size() < 2:
		return iso
	return "%d %s %s à %s h %s" % [int(d[2]), m[clampi(int(d[1]) - 1, 0, 11)], d[0], t[0], t[1]]


## Heure de l'ordinateur au format ci-dessus, depuis un temps Unix.
static func date_unix(t: int) -> String:
	return date_lisible(Time.get_datetime_string_from_unix_time(t + int(Time.get_time_zone_from_system().bias) * 60))


## Thème commun. rayon : arrondi des boutons (la ville, aux boutons plus hauts, en prend un petit).
static func theme(rayon := ROND) -> Theme:
	var th := Theme.new()
	th.default_font = police()
	th.default_font_size = 26
	th.set_font("font", "Button", police("fort"))
	th.set_stylebox("normal", "Button", pilule(Color(BOUTON, 0.95), rayon, Color(LIMBE, 0.3)))
	th.set_stylebox("hover", "Button", pilule(BOUTON.lightened(0.06), rayon, Color(LIMBE, 0.6)))
	th.set_stylebox("pressed", "Button", pilule(CHOISI, rayon, LIMBE))
	th.set_stylebox("hover_pressed", "Button", pilule(CHOISI.lightened(0.05), rayon, LIMBE))
	th.set_stylebox("disabled", "Button", pilule(Color(0.05, 0.063, 0.095, 0.8), rayon, Color(LIMBE, 0.08)))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())   # l'anneau de focus : effets_boutons.gd
	th.set_color("font_color", "Button", TEXTE)
	for e in ["pressed", "hover", "hover_pressed", "focus"]:
		th.set_color("font_%s_color" % e, "Button", Color.WHITE)
	th.set_color("font_disabled_color", "Button", Color(0.5, 0.54, 0.61))
	th.set_color("font_color", "Label", TEXTE)
	th.set_stylebox("panel", "PanelContainer", cadre_panneau(UI_BG, 24))
	th.set_stylebox("background", "ProgressBar", cadre(Color(1, 1, 1, 0.08), 4, RIEN, 0))
	th.set_stylebox("normal", "LineEdit", cadre(CARTE, 14, LISERE, 10))
	th.set_stylebox("focus", "LineEdit", cadre(CARTE, 14, LIMBE, 10))
	th.set_color("font_color", "LineEdit", TEXTE)
	# Barres de défilement : fines, un trait de lumière.
	for t in ["VScrollBar", "HScrollBar"]:
		th.set_stylebox("scroll", t, cadre(Color(LIMBE, 0.06), 5, RIEN, 5))
		th.set_stylebox("grabber", t, cadre(Color(LIMBE, 0.3), 5, RIEN, 5))
		th.set_stylebox("grabber_highlight", t, cadre(Color(LIMBE, 0.55), 5, RIEN, 5))
		th.set_stylebox("grabber_pressed", t, cadre(LIMBE, 5, RIEN, 5))
	# Infobulles (PC).
	th.set_stylebox("panel", "TooltipPanel", cadre(Color(FOND, 0.96), 14, LISERE, 12))
	th.set_color("font_color", "TooltipLabel", TEXTE)
	th.set_font_size("font_size", "TooltipLabel", 20)
	return th
