extends PanelContainer
## Un bloc : son titre (un clic l'agrandit), son épingle, son contenu (blocs.gd). Le même sert dans le
## volet de la Carte vivante et, épinglé en petit, sur l'écran de jeu.

const Kit := preload("res://bench/ui/kit.gd")
const Briques := preload("res://bench/gestion/briques.gd")
const Blocs := preload("res://bench/gestion/blocs.gd")
const Orbite := preload("res://bench/ui/orbite.gd")

var c                       # carte_ville.gd
var id := ""
var t := "m"
var boite: VBoxContainer
var _titre: Button
var _ep: Button


func _init(carte, nom: String, taille: String, sur_ville := false) -> void:
	c = carte
	id = nom
	t = taille
	var st := Kit.cadre(Color(Kit.CARTE, 0.94 if sur_ville else 1.0), Briques.t(18), Color(Kit.LIMBE, 0.1), Briques.t(14))
	st.content_margin_top = Briques.t(9)
	add_theme_stylebox_override("panel", st)
	mouse_filter = Control.MOUSE_FILTER_PASS if not sur_ville else Control.MOUSE_FILTER_STOP
	var v := Kit.pile(Briques.t(6))
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(v)
	var tete := Kit.rangee(Briques.t(4))
	tete.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(tete)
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
	_titre.pressed.connect(func(): c.agrandir(id, get_global_rect()))
	tete.add_child(_titre)
	_ep = Briques.rond("epingle", "Garder ce bloc sur l'écran de jeu")
	_ep.toggle_mode = true
	_ep.pressed.connect(func(): c.epingler(id, self))
	tete.add_child(_ep)
	boite = Kit.pile(Briques.t(8))
	boite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boite.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(boite)
	montrer_epingle()


func montrer_epingle() -> void:
	var mis: bool = id in c.epingles
	_ep.set_pressed_no_signal(mis)
	_ep.tooltip_text = "Retirer ce bloc de l'écran de jeu" if mis else "Garder ce bloc sur l'écran de jeu"
	_ep.accessibility_name = _ep.tooltip_text


## Met le contenu à jour sur place.
func rafraichir() -> void:
	montrer_epingle()
	Briques.poser(boite, Blocs.parts(id, t, c), c.brique)


func regler(_d: Dictionary) -> void:
	rafraichir()


# --- Mouvements ---------------------------------------------------------------------------

## Le bloc se pose.
func se_poser(attente: float) -> void:
	var tw := Orbite.elan(self)
	offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	offset_transform_position = Vector2(0.0, -Briques.t(26))
	offset_transform_scale = Vector2(1.05, 1.05)
	modulate.a = 0.0
	tw.tween_property(self, "offset_transform_position", Vector2.ZERO, 0.55).set_delay(attente).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "offset_transform_scale", Vector2.ONE, 0.5).set_delay(attente).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 1.0, 0.25).set_delay(attente)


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
