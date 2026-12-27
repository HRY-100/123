extends RefCounted
## Style commun de l'interface : couleurs et polices de l'âge en cours, puis cadres, textes, boutons,
## thème. Sans lien avec une partie : l'écran d'accueil, le camp, la planète et la ville s'en
## servent (la ville par city_data.gd). Chaque écran appelle prendre(âge) avant de créer ses nœuds.
## Un âge clair (terre cuite, marbre, papier…) écrit en sombre : ne jamais supposer un texte blanc.

## Âge → [police du texte, forte, des titres, fond, texte, texte secondaire, couleur vive, lumière],
## d'après les maquettes « Douze interfaces » ; les fonds II et III y sont plus sombres, éclaircis ici
## pour que tout texte se lise (outils/tests/test_themes.gd). Les polices de graisse variable servent deux fois.
const AGES := {
	1: ["AlegreyaSans-Medium", "AlegreyaSans-Bold", "AlegreyaSans-Bold", "1a1411", "f3e8d8", "cdbba3", "a8431a", "ee9a5c"],
	2: ["SourceSans3", "SourceSans3", "Marcellus", "c79d76", "25130a", "432919", "7c2a15", "6b1f0f"],
	3: ["SourceSans3", "SourceSans3", "Cinzel", "cfb282", "21150b", "452f1c", "8c2a17", "7d2312"],
	4: ["SourceSans3", "SourceSans3", "Grenze", "241a11", "efe6d4", "cdbd9f", "c79a4a", "e2bb74"],
	5: ["IMFellEnglish", "IMFellEnglish", "IMFellEnglish", "e4d9bd", "1e140c", "4a3827", "7e1a12", "7e1a12"],
	6: ["Besley", "Besley", "Besley", "232527", "f1e8d5", "cbbfa8", "d9a34a", "e3b25c"],
	7: ["CourierPrime", "CourierPrime-Bold", "Jost", "d9cdae", "1c1610", "4b3e2f", "b3261a", "8a1c12"],
	8: ["Saira", "Saira", "Saira", "0b1a12", "cbffde", "8fdcab", "7df0a4", "7df0a4"],
	9: ["Inter", "Inter", "Inter", "0c0e11", "f4f6f8", "b1b7bf", "ff5a3a", "ff7a5e"],
	10: ["B612", "B612-Bold", "B612-Bold", "cfd3d6", "12161a", "3a434b", "cb4407", "8a2f06"],
	11: ["BarlowSemiCondensed", "BarlowSemiCondensed-SemiBold", "BarlowSemiCondensed-SemiBold", "24140d", "f7ecdf", "d9c3ad", "ffb46b", "ffb46b"],
	12: ["Spectral", "Spectral-SemiBold", "Spectral-SemiBold", "070b14", "eef3fb", "b4c1d6", "a9c8ff", "a9c8ff"],
}
const NOMS := ["", "Préhistoire", "Néolithique", "Antiquité", "Moyen Âge", "Renaissance", "Révolution industrielle", "Ère moderne", "Ère atomique",
	"Ère numérique", "Ère orbitale", "Ère martienne", "Ère interstellaire"]
const ROMAINS := ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII"]
const AGE_VILLE := 9                 # la ville de CITÉ est celle d'aujourd'hui (1991-2026) [PI]

static var age := 0
static var CLAIR := false            # fond clair, écriture sombre
static var FOND: Color               # panneaux
static var UI_BG: Color              # panneaux de la ville
static var CARTE: Color              # cartes
static var LISERE: Color             # liserés
static var BOUTON: Color             # boutons
static var CREUX: Color              # fond d'un réglage, ombre au bas des fenêtres
static var CHOISI: Color             # fond de ce qui est choisi
static var ACCENT: Color             # aplats vifs, sous un texte clair ou sombre : voir sur_fond()
static var LIMBE: Color              # lumière de l'âge : traits, lueurs, titres mis en avant
static var IVOIRE: Color             # action principale
static var ENCRE: Color              # texte sur l'action principale
static var TEXTE: Color
static var DOUX: Color
static var DISCRET: Color            # texte secondaire
static var BON: Color
static var MAUVAIS: Color
const RIEN := Color(0, 0, 0, 0)
const ROND := 60                                    # rayon des boutons : la pilule

static var _polices := {}


static func _static_init() -> void:
	prendre(AGE_VILLE)


## Prend les couleurs et les polices d'un âge. Les nœuds déjà créés gardent les leurs.
static func prendre(n: int) -> void:
	if n == age:
		return
	age = n
	var a: Array = AGES[n]
	FOND = Color(a[3])
	TEXTE = Color(a[4])
	DISCRET = Color(a[5])
	ACCENT = Color(a[6])
	LIMBE = Color(a[7])
	CLAIR = FOND.get_luminance() > 0.2
	UI_BG = Color(FOND, 0.92)
	CARTE = FOND.lerp(Color.WHITE if CLAIR else TEXTE, 0.3 if CLAIR else 0.06)
	BOUTON = FOND.lerp(Color.WHITE if CLAIR else TEXTE, 0.18 if CLAIR else 0.035)
	CREUX = FOND.lerp(Color.BLACK, 0.08 if CLAIR else 0.4)
	CHOISI = FOND.lerp(ACCENT, 0.13 if CLAIR else 0.2)
	LISERE = Color(TEXTE, 0.34 if CLAIR else 0.2)
	IVOIRE = TEXTE
	ENCRE = FOND.lerp(Color.WHITE, 0.6) if CLAIR else FOND
	DOUX = TEXTE.lerp(DISCRET, 0.45)
	BON = Color(0.03, 0.24, 0.09) if CLAIR else Color(0.29, 0.87, 0.5)
	MAUVAIS = Color(0.43, 0.03, 0.02) if CLAIR else Color(0.97, 0.44, 0.44)
	_polices = {}


## Couleur d'écriture qui se lit sur cet aplat.
static func sur_fond(c: Color) -> Color:
	if c.is_equal_approx(IVOIRE):
		return ENCRE
	var l := c.srgb_to_linear()
	return Color(0.05, 0.045, 0.04) if 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b > 0.185 else Color.WHITE


## Couleur d'un état dans Gestion : 0 bon, 1 à surveiller, 2 mauvais.
static func statut(i: int) -> Color:
	return [BON, Color("6b4300") if CLAIR else Color("f5bd4a"), MAUVAIS if CLAIR else Color("ff8f73")][i]


## Police de l'âge : « texte », « fort » (demi-grasse), « titre ». Un signe absent est pris dans Figtree.
static func police(nom := "texte") -> Font:
	if not _polices.has(nom):
		var f := FontVariation.new()
		f.base_font = load("res://bench/ui/polices/%s.ttf" % AGES[age][{"texte": 0, "fort": 1, "titre": 2}[nom]])
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): {"texte": 400, "fort": 600, "titre": 600}[nom]}
		f.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("lnum"): 1}   # chiffres de même hauteur
		f.spacing_space = 3 if age == 1 else 0   # Alegreya Sans serre trop les mots
		f.fallbacks = [load("res://bench/ui/polices/Figtree.ttf"), ThemeDB.fallback_font]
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
	var ecrit := sur_fond(c)
	b.add_theme_stylebox_override("normal", pilule(c))
	b.add_theme_stylebox_override("hover", pilule(c if clair else c.lightened(0.1)))
	b.add_theme_stylebox_override("pressed", pilule(c.darkened(0.12)))
	b.add_theme_stylebox_override("disabled", pilule(Color(c, 0.35)))
	for e in ["", "_hover", "_pressed", "_focus"]:
		b.add_theme_color_override("font%s_color" % e, ecrit)
	teinter_icone(b, ecrit)
	return b


## Les icônes des boutons sont dessinées en blanc ; c'est le bouton qui leur donne leur couleur.
static func teinter_icone(b: Button, c: Color, presse := c) -> void:
	for e in ["normal", "hover", "focus"]:
		b.add_theme_color_override("icon_%s_color" % e, c)
	for e in ["pressed", "hover_pressed"]:
		b.add_theme_color_override("icon_%s_color" % e, presse)


## Annule principal() ou discret().
static func ordinaire(b: Button) -> Button:
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.remove_theme_stylebox_override(st)
	for e in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color",
			"icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
		b.remove_theme_color_override(e)
	return b


## Bouton discret (contour seul).
static func discret(b: Button, c := TEXTE) -> Button:
	b.add_theme_stylebox_override("normal", pilule(RIEN, ROND, LISERE))
	b.add_theme_stylebox_override("hover", pilule(Color(TEXTE, 0.05), ROND, LISERE))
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
		o = "\u00a0" + s.right(3) + o   # insécable : un nombre ne se coupe pas en fin de ligne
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
	th.set_stylebox("disabled", "Button", pilule(Color(FOND, 0.8), rayon, Color(LIMBE, 0.08)))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())   # l'anneau de focus : effets_boutons.gd
	th.set_color("font_color", "Button", TEXTE)
	for e in ["pressed", "hover", "hover_pressed", "focus"]:
		th.set_color("font_%s_color" % e, "Button", TEXTE)
	th.set_color("font_disabled_color", "Button", Color(DISCRET, 0.6))
	for e in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		th.set_color("icon_%s_color" % e, "Button", TEXTE)
	th.set_color("icon_disabled_color", "Button", Color(TEXTE, 0.4))
	th.set_color("font_color", "Label", TEXTE)
	th.set_stylebox("panel", "PanelContainer", cadre_panneau(UI_BG, 24))
	th.set_stylebox("background", "ProgressBar", cadre(Color(TEXTE, 0.1), 4, RIEN, 0))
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
