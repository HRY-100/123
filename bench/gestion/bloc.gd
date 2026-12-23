extends PanelContainer
## Un bloc : son titre (un clic l'agrandit), son épingle, son contenu (blocs.gd). Le même sert sur le
## tableau, où il se déplace et change de taille, et sur l'écran de jeu, épinglé en petit.

const Kit := preload("res://bench/ui/kit.gd")
const Briques := preload("res://bench/gestion/briques.gd")
const Blocs := preload("res://bench/gestion/blocs.gd")
const Orbite := preload("res://bench/ui/orbite.gd")

signal tire(bloc, position)     # la poignée est saisie, en mouvement (position à l'écran)
signal lache(bloc)

var c                       # cockpit.gd
var id := ""
var t := "m"
var place := Rect2()        # dans la grille
var boite: VBoxContainer
var _tete: HBoxContainer
var _titre: Button
var _ep: Button
var _outils: HBoxContainer
var _prise: TextureRect
var _dimension: Button
var _tenu := false


func _init(cockpit, nom: String, taille: String, sur_ville := false) -> void:
	c = cockpit
	id = nom
	t = taille
	var st := Kit.cadre(Color(Kit.CARTE, 0.94 if sur_ville else 1.0), Briques.t(18), Color(Kit.LIMBE, 0.1), Briques.t(14))
	st.content_margin_top = Briques.t(9)
	add_theme_stylebox_override("panel", st)
	mouse_filter = Control.MOUSE_FILTER_PASS if not sur_ville else Control.MOUSE_FILTER_STOP
	var v := Kit.pile(Briques.t(6))
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(v)
	_tete = Kit.rangee(Briques.t(4))
	_tete.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_tete)
	_prise = Briques.icone("liste", 18, Kit.DISCRET)   # à la souris ; au clavier, les flèches du bloc
	_prise.custom_minimum_size = Vector2(Briques.t(32), Briques.t(32))
	_prise.mouse_filter = Control.MOUSE_FILTER_STOP
	_prise.tooltip_text = "Glissez pour déplacer ce bloc"
	_prise.mouse_default_cursor_shape = Control.CURSOR_MOVE
	_prise.gui_input.connect(_saisir)
	_prise.visible = false
	_tete.add_child(_prise)
	_titre = Button.new()
	_titre.text = Blocs.NOMS[id][0]
	_titre.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_titre.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_titre.clip_text = true
	_titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_titre.custom_minimum_size.y = Briques.t(32)
	_titre.focus_mode = Control.FOCUS_ALL
	_titre.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_titre.tooltip_text = "Agrandir"
	_titre.add_theme_font_override("font", Kit.police("fort"))
	_titre.add_theme_font_size_override("font_size", Briques.t(16))
	for s in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		_titre.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	_titre.add_theme_color_override("font_color", Kit.TEXTE)
	_titre.add_theme_color_override("font_hover_color", Kit.LIMBE)
	_titre.add_theme_color_override("font_disabled_color", Kit.TEXTE)
	_titre.pressed.connect(func(): c.agrandir(id, get_global_rect()))
	_tete.add_child(_titre)
	_ep = _bouton("epingle", "Garder ce bloc sur l'écran de jeu")
	_ep.toggle_mode = true
	_ep.pressed.connect(func(): c.epingler(id, self))
	_tete.add_child(_ep)
	boite = Kit.pile(Briques.t(8))
	boite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boite.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(boite)
	montrer_epingle()


static func _bouton(icone: String, aide: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(Briques.t(32), Briques.t(32))
	b.tooltip_text = aide
	b.accessibility_name = aide
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	Briques.fx.set_icon(b, icone, Briques.t(18))
	for s in ["normal", "disabled"]:
		b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	for s in ["hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(s, Kit.cadre(Color(Kit.LIMBE, 0.12), Briques.t(10), Kit.RIEN, 0))
	b.add_theme_color_override("icon_normal_color", Kit.DISCRET)
	b.add_theme_color_override("icon_disabled_color", Color(Kit.DISCRET, 0.3))
	b.add_theme_color_override("icon_hover_color", Kit.TEXTE)
	b.add_theme_color_override("icon_pressed_color", Kit.LIMBE)
	b.add_theme_color_override("icon_hover_pressed_color", Kit.LIMBE)
	return b


func montrer_epingle() -> void:
	var mis: bool = id in c.epingles
	_ep.set_pressed_no_signal(mis)
	_ep.tooltip_text = "Retirer ce bloc de l'écran de jeu" if mis else "Garder ce bloc sur l'écran de jeu"
	_ep.accessibility_name = _ep.tooltip_text


## Met le contenu à jour sur place.
func rafraichir() -> void:
	Briques.poser(boite, Blocs.parts(id, t, c), c.brique)


## Mode « Organiser » : poignée, déplacement au clavier, taille, retrait ; le contenu ne répond plus.
func organiser(oui: bool, rang: int, dernier: int) -> void:
	_prise.visible = oui
	_ep.visible = not oui
	_titre.disabled = oui
	boite.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED if oui else Control.MOUSE_BEHAVIOR_INHERITED
	boite.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED if oui else Control.FOCUS_BEHAVIOR_INHERITED
	boite.modulate.a = 0.55 if oui else 1.0
	if oui and _outils == null:
		_outils = Kit.rangee(Briques.t(2))
		_tete.add_child(_outils)
		var nom: String = Blocs.NOMS[id][0]
		for x in [["chev_gauche", "Avancer : " + nom, func(): c.deplacer(id, -1)], ["chev_droite", "Reculer : " + nom, func(): c.deplacer(id, 1)], ["", "Changer la taille : " + nom, func(): c.changer_taille(id)], ["close", "Retirer : " + nom, func(): c.retirer(id)]]:
			var b := _bouton("info" if x[0] == "" else x[0], x[1])
			b.pressed.connect(x[2])
			_outils.add_child(b)
			if x[0] == "":
				_dimension = b
				b.icon = null
				b.add_theme_font_override("font", Kit.police("fort"))
				b.add_theme_font_size_override("font_size", Briques.t(15))
	if _outils:
		_outils.visible = oui
		_dimension.text = {"s": "P", "m": "M", "g": "G"}[t]
		(_outils.get_child(0) as Button).disabled = rang == 0
		(_outils.get_child(1) as Button).disabled = rang == dernier


func _saisir(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		_tenu = ev.pressed
		if ev.pressed:
			z_index = 10
			tire.emit(self, ev.global_position)
		else:
			z_index = 0
			lache.emit(self)
	elif ev is InputEventMouseMotion and _tenu:
		tire.emit(self, ev.global_position)


# --- Mouvements ---------------------------------------------------------------------------

## Le bloc se pose sur le tableau.
func se_poser(attente: float) -> void:
	var tw := Orbite.elan(self)
	offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	offset_transform_position = Vector2(0.0, -Briques.t(26))
	offset_transform_scale = Vector2(1.05, 1.05)
	modulate.a = 0.0
	tw.tween_property(self, "offset_transform_position", Vector2.ZERO, 0.55).set_delay(attente).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "offset_transform_scale", Vector2.ONE, 0.5).set_delay(attente).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 1.0, 0.25).set_delay(attente)


## Il glisse de son ancienne place à la nouvelle.
func glisser_depuis(p: Vector2) -> void:
	if p.distance_to(position) < 2.0:
		return
	var tw := Orbite.elan(self)
	modulate.a = 1.0
	offset_transform_position = p - position
	tw.tween_property(self, "offset_transform_position", Vector2.ZERO, 0.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


## Il quitte le tableau : il se referme sur lui-même.
func s_en_aller() -> void:
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	var tw := Orbite.elan(self)
	offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	tw.tween_property(self, "offset_transform_scale", Vector2(0.85, 0.0), 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "modulate:a", 0.0, 0.24)
	tw.chain().tween_callback(queue_free)


## L'épingle se plante.
func planter() -> void:
	if Briques.fx.reduce:
		return
	var tw := Orbite.elan(_ep)
	_ep.offset_transform_pivot_ratio = Vector2(0.5, 0.9)
	_ep.offset_transform_position = Vector2(0.0, -Briques.t(20))
	_ep.offset_transform_rotation = deg_to_rad(-28.0)
	tw.tween_property(_ep, "offset_transform_position", Vector2.ZERO, 0.24).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	tw.chain().tween_property(_ep, "offset_transform_rotation", 0.0, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
