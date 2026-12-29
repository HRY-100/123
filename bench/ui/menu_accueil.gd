extends Control
## Écran d'accueil : le titre, les boutons, ce que « Continuer » reprend, et leurs fenêtres. Couleurs,
## polices et mise en place sont celles de l'âge en cours (ui/kit.gd). Le décor derrière est à part
## (accueil/accueil.gd) : il peut graver lui-même le menu dans la pierre (peindre()) et montre le
## bouton visé à sa façon. Ce menu marche aussi seul, devant n'importe quelle scène.

const Kit := preload("res://bench/ui/kit.gd")
const Preferences := preload("res://bench/ui/preferences.gd")
const Reglages := preload("res://bench/ui/reglages.gd")
const Nouvelle := preload("res://bench/ui/nouvelle.gd")
const Charger := preload("res://bench/ui/charger.gd")
const Credits := preload("res://bench/ui/credits.gd")
const Confirmation := preload("res://bench/ui/confirmation.gd")
const Essais := preload("res://bench/ui/essais.gd")
const Parties := preload("res://bench/parties.gd")
const Camp := preload("res://bench/ages/sauvegarde.gd")
const Lien := preload("res://bench/planete/planete_lien.gd")
const Fx := preload("res://bench/ui_fx.gd")
const Orbite := preload("res://bench/ui/orbite.gd")
const VERSION := "age-of-serenity_v0.6"   # 0.6 : l'Âge VI est complet. Le même nom dans project.godot [PI]
const ACCUEIL := "res://bench/accueil/accueil.tscn"
const JEU := "res://bench/game_scene.tscn"
const CAMP := "res://bench/ages/camp.tscn"
## Mise en place par âge, en px à 1080 : [titre, bouton, pas des boutons, marge, haut du titre,
## haut de la liste en part de la hauteur (0 : la liste est posée sur la ligne du bas)].
const PLACES := {1: [66, 30, 68, 88, 58, 0.36], 2: [66, 32, 66, 104, 64, 0.29],
	3: [58, 29, 66, 48, 56, 0.33], 4: [66, 40, 104, 108, 40, 0.0], 5: [60, 38, 108, 0, 74, 0.0], 6: [46, 31, 87, 44, 16, 0.0],
	7: [50, 31, 80, 44, 14, 0.0], 9: [54, 40, 68, 56, 36, 0.0]}

const RETRAITS := [2.6, 3.7, 2.3, 3.9, 2.9, 4.1]   # Âge V : les noms suivent la côte ; en tailles de lettre

signal depart                        # une partie s'ouvre : l'accueil va disparaître
signal vise_change(i: int)           # le bouton visé
signal pose                          # places ou textes ont changé : à regraver

var cfg: ConfigFile                  # réglages ; ceux de la partie si elle en a déjà
var apres_reglage := Callable()      # appelée après chaque changement de réglage
var fx: Fx
var nouvelle: Nouvelle
var charger: Charger
var reglages: Reglages
var credits: Credits
var confirmation: Confirmation
var essais: Essais                   # environnement de test
var boutons := {}                    # nom → Button
var peint := false                   # le décor grave lui-même le titre et les boutons
var capitales := Kit.age == 3        # Antiquité : mots en capitales espacées, au milieu d'un mur
var plaques := Kit.age == 6          # Révolution industrielle : un mot au milieu de chaque plaque de fonte
var poste := Kit.age == 7            # Ère moderne : le menu est écrit sur le cadran d'un poste de radio
var bandeau := plaques or poste      # le titre en haut à gauche, le nom de l'âge à droite, une étiquette en bas
var _vise: Button                    # bouton visé
var _voile: TextureRect
var _colonne: Control
var _titre: Label
var _devise: Label
var _info: Label                     # ce que « Continuer » reprend
var _liste: VBoxContainer
var _version: Label
var _essais: Button                  # ouvre l'environnement de test
var _large: FontVariation            # lettres espacées des mots gravés
var _noir: ColorRect
var _attente: Label
var _derniere := {}
var _parti := false


func _init(c: ConfigFile = null) -> void:
	cfg = c if c else Preferences.charger()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = Kit.theme()


func _ready() -> void:
	fx = Fx.new()
	add_child(fx)
	fx.setup(self)
	fx.reduce = not bool(Preferences.lire(cfg, "animations", true))
	# Voile à gauche : le décor reste visible à droite.
	_voile = TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(Kit.FOND, 0.88))
	g.set_color(1, Color(Kit.FOND, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 1024
	gt.height = 1
	gt.fill_to = Vector2(1.0, 0.0)
	_voile.texture = gt
	_voile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_voile.stretch_mode = TextureRect.STRETCH_SCALE
	_voile.anchor_right = 0.55
	_voile.anchor_bottom = 1.0
	_voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_voile)
	_colonne = Control.new()
	_colonne.set_anchors_preset(Control.PRESET_FULL_RECT)
	_colonne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_colonne)
	_titre = Kit.titre(66, "Age Of Serenity")
	_devise = Kit.texte(26, Kit.NOMS[Kit.age], Kit.DOUX)
	_info = Kit.texte(24, "", Kit.DOUX)
	_info.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if bandeau:
		_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if plaques else HORIZONTAL_ALIGNMENT_LEFT
		_info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_info.add_theme_constant_override("line_spacing", -2)
		var marge := StyleBoxEmpty.new()
		marge.content_margin_left = 16
		marge.content_margin_right = 16
		_info.add_theme_stylebox_override("normal", marge)
	_liste = Kit.pile(0)
	for c in [_titre, _devise, _liste, _info]:
		_colonne.add_child(c)
	for b in [["Continuer", continuer], ["Nouvelle partie", func(): nouvelle.ouvrir()], ["Charger une partie", func(): charger.ouvrir()],
			["Paramètres", func(): reglages.ouvrir()], ["Crédits", func(): credits.ouvrir()], ["Quitter", quitter]]:
		_liste.add_child(_bouton(b[0], b[1]))
	_liste.sort_children.connect(func(): pose.emit())
	var encre := Kit.FOND if poste else Kit.TEXTE   # thème clair, mais décor sombre : les deux s'échangent
	var fond := Kit.TEXTE if poste else Kit.FOND
	_version = Kit.texte(18, VERSION + " · Godot 4.7", Color(encre, 0.7))
	_version.add_theme_color_override("font_shadow_color", Color(fond, 0.8))
	_version.add_theme_constant_override("shadow_outline_size", 6)
	_version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	_version.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_version.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_version)
	nouvelle = Nouvelle.new()
	charger = Charger.new()
	reglages = Reglages.new(func(k, d): return Preferences.lire(cfg, k, d), _regler)
	credits = Credits.new()
	confirmation = Confirmation.new()
	essais = Essais.new()
	var be := Kit.bouton("Environnement de test", func(): essais.ouvrir(), 0.0, 44.0)   # dans un coin : le décor ne compte que les boutons de la liste
	be.tooltip_text = "Une ville prête à chaque âge, pour essayer (F9)"
	be.add_theme_font_size_override("font_size", 18)
	Kit.discret(be, Color(encre, 0.8))
	be.add_theme_color_override("font_hover_color", encre)
	be.add_theme_stylebox_override("normal", Kit.pilule(Color(fond, 0.45), Kit.ROND, Color(encre, 0.25)))
	be.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	be.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	be.grow_vertical = Control.GROW_DIRECTION_BEGIN
	be.offset_top -= 34.0
	be.offset_bottom -= 34.0
	add_child(be)
	_essais = be
	for f in _fenetres():
		f.fx = fx
		add_child(f)
		f.visibility_changed.connect(_fenetre_changee)
	charger.confirmation = confirmation
	charger.fermee.connect(rafraichir)
	nouvelle.lancee.connect(func(s: String, d: int, g_: int): partir(func(): return Parties.reprise(Parties.creer(s, d, g_, true))))
	charger.partie_choisie.connect(reprendre)
	charger.camp_choisi.connect(_partir_au_camp)
	charger.ville_choisie.connect(_charger_ville)
	essais.lancee.connect(func(d: Dictionary): partir(func(): return [d, CAMP]))
	_noir = ColorRect.new()
	_noir.color = Color(0, 0, 0, 0)
	_noir.set_anchors_preset(Control.PRESET_FULL_RECT)
	_noir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_noir)
	_attente = Kit.texte(28, "Ouverture…", Kit.DOUX)
	_attente.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_attente.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_attente.visible = false
	add_child(_attente)
	resized.connect(_adapter)
	_adapter()
	rafraichir()
	if not fx.reduce:   # l'entrée en scène : le titre se lève, puis les boutons un par un
		Orbite.lever_contenu([_titre, _devise] + _liste.get_children() + [_info], 0.35)
	_viser.call_deferred(_premier())


func _bouton(nom: String, action: Callable) -> Button:
	var b := Kit.bouton(nom, action)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER if capitales or plaques else HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_ALL
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, Kit.cadre(Kit.RIEN, 10, Kit.RIEN, 6))
	b.add_theme_font_override("font", Kit.police("titre" if Kit.age < 8 else "texte"))
	b.size_flags_horizontal = Control.SIZE_FILL if capitales or bandeau else Control.SIZE_SHRINK_BEGIN
	b.offset_transform_pivot_ratio = Vector2(0.0, 0.5)
	b.mouse_entered.connect(_viser.bind(b))
	b.focus_entered.connect(_viser.bind(b))
	boutons[nom] = b
	return b


## Premier bouton utilisable : « Continuer », ou « Nouvelle partie » sans partie enregistrée.
func _premier() -> Button:
	return boutons["Nouvelle partie" if boutons["Continuer"].disabled else "Continuer"]


## Le bouton visé s'éclaire et s'avance un peu ; l'ancien reprend sa place.
func _viser(b: Button) -> void:
	if b.disabled:
		return
	if not b.has_focus() and b.is_inside_tree() and not fenetre_ouverte():
		b.grab_focus(true)   # les flèches partent de là ; l'anneau attend la première touche
	if b == _vise:
		return
	var avant := _vise
	_vise = b
	_colorer()
	for x in [avant, b]:
		if x:
			var tw: Tween = Orbite.elan(x, false)
			tw.tween_property(x, "offset_transform_position", Vector2(5.0 if x == b and not peint else 0.0, 0.0), 0.01 if fx.reduce else 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(x, "modulate:a", 1.0, 0.25)
	vise_change.emit(vise())


func _colorer() -> void:
	for n in boutons:
		var b: Button = boutons[n]
		var c := Color(Kit.TEXTE, 0.0) if peint else (Kit.TEXTE if b == _vise else Kit.DISCRET)
		for e in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(e, c)
		b.add_theme_color_override("font_disabled_color", Color(Kit.DISCRET, 0.0 if peint else 0.5))
	_titre.self_modulate.a = 0.0 if peint else 1.0
	_devise.self_modulate.a = 0.0 if peint and bandeau else 1.0
	_info.add_theme_color_override("font_color", Color("141a26" if plaques else "1c1610") if peint and bandeau else Kit.DOUX)


# --- Ce que le décor en lit ---------------------------------------------------------------

func combien() -> int:
	return _liste.get_child_count()


func vise() -> int:
	return maxi(0, _liste.get_children().find(_vise))


## Place du bouton i à l'écran, sans l'avance du bouton visé.
func place(i: int) -> Rect2:
	var b: Button = _liste.get_child(i)
	return Rect2(_colonne.position + _liste.position + b.position, b.size)


## Antiquité. Largeur du mur : assez pour le mot le plus long ; place du mot gravé du bouton i.
func mur() -> float:
	var l := size.x * 0.34
	for b: Button in boutons.values():
		l = maxf(l, _taille(b).x + size.y * 0.13)
	return l


func mot(i: int) -> Rect2:
	var r := place(i)
	var b: Button = _liste.get_child(i)
	if not capitales:
		var l := Vector2(_taille_du_mot(b), b.get_theme_font_size("font_size") * 1.24)
		var gauche: float = r.get_center().x - l.x * 0.5 if plaques else r.position.x + b.get_theme_stylebox("normal").content_margin_left
		return Rect2(gauche, r.get_center().y - l.y * 0.5, l.x, l.y)
	var t := _taille(b)
	return Rect2(r.get_center() - t * 0.5, t)


func _taille(b: Button) -> Vector2:
	var corps := b.get_theme_font_size("font_size")
	return Vector2(_gravure(corps).get_string_size(b.text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, corps).x, corps * 1.24)


func _taille_du_mot(b: Button) -> float:
	return b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x


## Capitales espacées d'un cinquième de leur corps.
func _gravure(corps: int) -> Font:
	if _large == null:
		_large = Kit.police("titre").duplicate()
	if _large.spacing_glyph != int(corps * 0.2):
		_large.spacing_glyph = int(corps * 0.2)
	return _large


## Place du titre et du nom de l'âge ; place de la ligne du bas.
func entete() -> Rect2:
	return Rect2(_titre.position, _titre.size).merge(Rect2(_devise.position, _devise.size))


func pied() -> Rect2:
	return Rect2(_info.position, Vector2(_info.size.x if bandeau else minf(_info.size.x, 620.0), _info.size.y))


## Une partie est à reprendre : la ligne du bas a son texte.
func reprend() -> bool:
	return _info.text != ""


## Âges VI et VII : bas du bandeau où sont écrits le titre et le nom de l'âge.
func fronton() -> float:
	return entete().end.y + _titre.position.y


## Âge VII : la caisse du poste de radio, autour des boutons et de l'étiquette ; à droite, la place de ses lampes.
func coffre() -> Rect2:
	var k := _maille()
	return Rect2(_liste.position, _liste.size).merge(pied()).grow_individual(19.0 * k, 29.0 * k, 17.0 * k, 17.0 * k)


## Âge VII : la mesure de base du décor, à l'écran. Une fenêtre étroite resserre tout.
func _maille() -> float:
	return clampf(size.x / maxf(size.y, 1.0) * 1.125, 1.3, 2.0) * size.y / 900.0


## Place de la version et du bouton des essais, dans leur coin.
func coin() -> Rect2:
	return Rect2(_version.position, _version.size).merge(Rect2(_essais.position, _essais.size))


## Place de la fenêtre ouverte, ou rien.
func dalle() -> Rect2:
	for f in _fenetres():
		if f.visible:
			return f.cadre.get_global_rect()
	return Rect2()


## Le décor grave le titre et les mots : les siens se cachent ; sur_pierre : les fenêtres laissent
## voir la dalle que porte le décor.
func peindre(sur_pierre := true) -> void:
	peint = true
	_voile.visible = false
	_colorer()
	if sur_pierre:
		for f in _fenetres():
			f.poser_sur_pierre()
	pose.emit()


## Titre d'une couleur, boutons de l'autre ; aux Âges I et II, des encoches numérotent les boutons.
func graver(c: CanvasItem, titre: Color, mots: Color) -> void:
	_ecrire(c, _titre.get_theme_font("font"), _titre.get_theme_font_size("font_size"), _titre.text, Rect2(_titre.position, _titre.size), titre)
	if bandeau:
		_ecrire(c, _devise.get_theme_font("font"), _devise.get_theme_font_size("font_size"), _devise.text, Rect2(_devise.position, _devise.size), titre)
	if capitales:   # le filet sous le nom de l'âge
		c.draw_rect(Rect2(_devise.position.x, entete().end.y + 10.0, _liste.size.x, 1.4), Color(mots, 0.45))
	for i in combien():
		var b: Button = _liste.get_child(i)
		var r := place(i)
		if capitales:
			var t := b.get_theme_font_size("font_size")
			_ecrire(c, _gravure(t), t, b.text.to_upper(), Rect2(mot(i).position + Vector2(t * 0.1, 0.0), mot(i).size), Color(mots, 0.4 if b.disabled else 1.0))
			continue
		var marge := b.get_theme_stylebox("normal").content_margin_left
		var col := Color(mots, 0.4 if b.disabled else 1.0)
		r.position.x += marge
		var corps := b.get_theme_font_size("font_size")
		if plaques:
			r.position.x = r.get_center().x - marge - mot(i).size.x * 0.5
		var x := r.position.x + _ecrire(c, b.get_theme_font("font"), corps, b.text, r, col) + corps * 0.62
		for j in i + 1 if Kit.age < 3 else 0:
			c.draw_set_transform(Vector2(x + j * corps * 0.27, r.get_center().y + (1.0 if j % 2 else -1.0)), (j % 3 - 1) * 0.1, Vector2(0.2, 1.0))
			c.draw_circle(Vector2.ZERO, corps * 0.28, col, true, -1.0, true)
		c.draw_set_transform(Vector2.ZERO)


func _ecrire(c: CanvasItem, f: Font, corps: int, t: String, r: Rect2, col: Color) -> float:
	c.draw_string(f, Vector2(r.position.x, r.get_center().y + (f.get_ascent(corps) - f.get_descent(corps)) * 0.5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, corps, col)
	return f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, corps).x


func _fenetres() -> Array:
	return [nouvelle, charger, reglages, credits, confirmation, essais].filter(func(f): return f != null)


func _unhandled_key_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_F9 and not _parti and not fenetre_ouverte():
		essais.ouvrir()
		get_viewport().set_input_as_handled()


func fenetre_ouverte() -> bool:
	return _fenetres().any(func(f): return f.visible)


## Une fenêtre est ouverte : le menu reste derrière le voile, sans clavier ; il le reprend après.
func _fenetre_changee() -> void:
	var o := fenetre_ouverte()
	_colonne.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED if o else Control.FOCUS_BEHAVIOR_INHERITED
	if not o and _vise and not _parti and is_inside_tree():
		_vise.grab_focus(true)


## Tailles selon la place : titre, boutons et ligne du bas tiennent toujours entiers à l'écran.
func _adapter() -> void:
	var vu := size
	if vu.y <= 0.0:
		return
	var p: Array = PLACES.get(Kit.age, PLACES[9])
	var k := clampf(vu.y / 1080.0, 0.5, 1.3)
	var carte := Kit.age == 5            # Renaissance : le menu est une carte posée à droite de la fenêtre
	var x: float = vu.x * 0.345 if carte else p[3] * minf(k, vu.x / 1300.0)
	_titre.add_theme_font_size_override("font_size", int(p[0] * k))
	_devise.add_theme_font_size_override("font_size", int(26 * maxf(k, 0.7)))
	_info.add_theme_font_size_override("font_size", int((21 if bandeau else 24) * maxf(k, 0.75)))
	for n in boutons:
		var b: Button = boutons[n]
		b.custom_minimum_size.y = p[2] * k
		b.add_theme_font_size_override("font_size", int(p[1] * maxf(k, 0.7)))
	_titre.reset_size()
	_devise.reset_size()
	_titre.position = Vector2(x, p[4] * k)
	_devise.position = Vector2(x, _titre.position.y + _titre.size.y - 4.0 * k)
	var info_y := vu.y - (88.0 if carte else 34.0) * k - _info.get_combined_minimum_size().y
	_info.position = Vector2(x, info_y)
	_info.size.x = vu.x * (0.7 if carte else 0.5) - x
	if carte:
		_devise.position.x += (_titre.size.x - _devise.size.x) * 0.5
		for i in combien():
			var b: Button = _liste.get_child(i)
			for st in ["normal", "hover", "pressed", "disabled"]:
				b.get_theme_stylebox(st).content_margin_left = RETRAITS[i] * b.get_theme_font_size("font_size")
		for c: Control in [_version, _essais]:   # sur la feuille, à l'intérieur du cadre
			c.offset_right = -vu.x * 0.026 - 34.0 * k
			c.offset_bottom = -vu.y * 0.045 - (34.0 * k if c == _version else 34.0 * k + 32.0)
	var h: float = p[2] * k * boutons.size()
	var bas := info_y - (30.0 if carte else 14.0) * k
	_liste.position = Vector2(x - 6.0, minf(vu.y * p[5], bas - h) if p[5] > 0.0 else bas - h)
	_liste.size = Vector2(vu.x * 0.42, h)
	if capitales:
		var large := mur() - x * 2.0
		_liste.position.x = x
		_liste.size.x = large
		_info.size.x = large
	if bandeau:   # le nom de l'âge à droite
		_devise.position = Vector2(vu.x - x - _devise.size.x, _titre.position.y + (_titre.size.y - _devise.size.y) * 0.6)
	if plaques:   # les plaques entre le fronton et l'étiquette du bas
		_liste.size.x = minf(vu.x * 0.29, 540.0 * k)
		_liste.position = Vector2(x, 0.0)
		_info.size = Vector2(_liste.size.x, 62.0 * k)
		_info.size.y = maxf(_info.size.y, _info.get_line_count() * _info.get_line_height())   # deux lignes sur un écran étroit
		_info.position.y = vu.y - 40.0 * k - _info.size.y
		_liste.position.y = (fronton() + _info.position.y - h) * 0.5
	if poste:   # le cadran et l'étiquette dans la caisse, elle-même au milieu de ce que laisse le bandeau
		var m := _maille()
		for b: Button in boutons.values():
			for st in ["normal", "hover", "pressed", "disabled"]:
				b.get_theme_stylebox(st).content_margin_left = 28.0 * m
		_liste.position.x = 38.0 * m
		_liste.size.x = maxf(196.0 * m, boutons.values().map(func(b): return _taille_du_mot(b)).max() + 64.0 * m)   # et la longueur d'onde à droite
		_info.size = Vector2(_liste.size.x + 102.0 * m, 25.0 * m)
		_info.size.y = maxf(_info.size.y, _info.get_line_count() * _info.get_line_height())
		var tout := 29.0 * m + h + 19.0 * m + _info.size.y + 17.0 * m
		_liste.position.y = fronton() + maxf(0.0, (vu.y - fronton() - tout) * 0.55) + 29.0 * m
		_info.position = Vector2(_liste.position.x, _liste.position.y + h + 19.0 * m)
	pose.emit()


## La partie la plus récente : ville, planète, camp ou village ; {} sans partie.
static func reprise() -> Dictionary:
	var d := Parties.derniere()
	var t := int(d.partie.maj) if d.has("partie") else (int(d.sauvegarde.maj) if d.has("sauvegarde") else -1)
	if FileAccess.file_exists(Camp.chemin) and int(FileAccess.get_modified_time(Camp.chemin)) >= t:
		var c := Camp.lire()
		if not c.is_empty():
			return {"camp": true, "age": Camp.age(c), "texte": Parties.dire_camp({"age": Camp.age(c), "jour": c.get("jour", 1), "pop": (c.gens as Array).size()})}
	return d


## Âge de l'accueil : celui de la dernière partie ; sans partie, le jeu commence à l'Âge I.
static func age_en_cours() -> int:
	var d := reprise()
	return 1 if d.is_empty() else int(d.get("age", Kit.AGE_VILLE))


## La ligne du bas dit ce que « Continuer » reprend ; sans partie enregistrée, il est grisé.
func rafraichir() -> void:
	_derniere = reprise()
	var b: Button = boutons["Continuer"]
	b.disabled = _derniere.is_empty()
	b.focus_mode = Control.FOCUS_NONE if b.disabled else Control.FOCUS_ALL
	_info.text = "" if _derniere.is_empty() else "Reprendre : %s" % _derniere.texte
	b.tooltip_text = _info.text
	if _vise and _vise.disabled:
		_viser(_premier())
	_colorer()
	pose.emit()


func continuer() -> void:
	if _derniere.has("camp"):
		_partir_au_camp()
	elif _derniere.has("partie"):
		reprendre(_derniere.partie)
	elif _derniere.has("sauvegarde"):
		_charger_ville(int(_derniere.sauvegarde.slot))


## Ouvre une partie là où elle en était.
func reprendre(p: Dictionary) -> void:
	if not Parties.existe(p):
		confirmation.demander("Partie introuvable", "Son dossier n'existe plus.", "Fermer", rafraichir, false)
		return
	partir(func(): return Parties.reprise(Parties.courante) if Parties.ouvrir(p) else [{}, ACCUEIL])


func _charger_ville(slot: int) -> void:
	partir(func(): return [{"action": "charger", "slot": slot}, JEU])


## Le camp commencé avant les planètes a son propre fichier.
func _partir_au_camp() -> void:
	partir(func(): return [{"action": "reprendre"}, CAMP])


## « Départ » : les étoiles s'étirent jusqu'au noir, puis la scène suivante. preparer() →
## [demande, scène] : appelé une fois le décor parti, car il change le dossier où sont lues les
## villes.
func partir(preparer: Callable) -> void:
	if _parti:
		return
	_parti = true
	_noir.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	if fx.reduce:
		tw.tween_property(_noir, "color:a", 1.0, 0.13)
	else:
		var m := Orbite.matiere(Orbite.ETOILES)
		m.set_shader_parameter("ratio", size.x / maxf(1.0, size.y))
		_noir.material = m
		tw.tween_method(func(t: float): m.set_shader_parameter("t", t), 0.0, 1.0, Orbite.DEPART)
	await tw.finished
	_noir.material = null
	_noir.color = Color.BLACK
	_attente.visible = true
	depart.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	var r: Array = preparer.call()
	Lien.demande = r[0]
	get_tree().change_scene_to_file(r[1])


func quitter() -> void:
	get_tree().quit()


func _regler(cle: String, valeur) -> void:
	cfg.load(Preferences.chemin)   # le jeu y note aussi le niveau de qualité
	cfg.set_value("jeu", cle, valeur)
	cfg.save(Preferences.chemin)
	Preferences.appliquer(cfg, get_tree().root)
	fx.reduce = not bool(Preferences.lire(cfg, "animations", true))
	if apres_reglage.is_valid():
		apres_reglage.call()
