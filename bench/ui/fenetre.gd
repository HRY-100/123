extends Control
## Fenêtre popup de l'interface : voile, cadre centré, en-tête, contenu qui défile, pied de
## boutons. Elle prend la largeur et la hauteur demandées si l'écran les offre ; sinon elle se
## réduit et son contenu défile, l'en-tête et les boutons restant toujours visibles.
## Elle s'ouvre par un cercle de lumière et se ferme par une éclipse (orbite.gd). Fermée, elle est
## cachée tout de suite : l'éclipse se joue à part, sans retenir le jeu.

const Kit := preload("res://bench/ui/kit.gd")
const Orbite := preload("res://bench/ui/orbite.gd")
const MARGE := 36.0

signal fermee

var largeur := 1100.0
var hauteur := 0.0          # 0 : selon le contenu
var teinte := Kit.LIMBE     # lumière du bord de planète, au bas de la fenêtre
var voile: ColorRect
var cadre: PanelContainer
var tete: HBoxContainer
var corps: VBoxContainer
var pied: HBoxContainer
var defil: ScrollContainer
var fx                       # ui_fx.gd : effets et réglage « Animations », ou null
var sur_pierre := false      # portée par le décor de l'accueil : ni voile, ni fond plein
var sur_echap := Callable()  # Échap ; sinon la fenêtre se ferme
var _titre: Label
var _sous: Label
var _centre: CenterContainer
var _pile: VBoxContainer
var _limbe: ShaderMaterial


func _init(l := 1100.0, h := 0.0) -> void:
	largeur = l
	hauteur = h
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP   # rien ne passe à ce qui est dessous
	visible = false
	voile = ColorRect.new()
	voile.color = Color(Kit.FOND.darkened(0.55), 0.62)
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(voile)
	_centre = CenterContainer.new()
	_centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_centre)
	cadre = PanelContainer.new()
	var st := Kit.cadre(Kit.FOND, 34, Color(Kit.LISERE, 0.26), 34)
	st.content_margin_bottom = 30
	cadre.add_theme_stylebox_override("panel", st)
	_limbe = Orbite.matiere(Orbite.LIMBE)
	cadre.material = _limbe
	_centre.add_child(cadre)
	_pile = Kit.pile(24)
	cadre.add_child(_pile)
	tete = Kit.rangee(18)
	_pile.add_child(tete)
	var tv := Kit.pile(6)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(tv)
	_titre = Kit.titre(34, "", Kit.TEXTE, true)
	tv.add_child(_titre)
	_sous = Kit.texte(21, "", Kit.DISCRET, true)
	tv.add_child(_sous)
	defil = ScrollContainer.new()
	defil.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	defil.follow_focus = true
	_pile.add_child(defil)
	corps = Kit.pile(18)
	corps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	corps.size_flags_vertical = Control.SIZE_EXPAND_FILL
	defil.add_child(corps)
	pied = Kit.rangee(18)
	_pile.add_child(pied)
	for p in [corps, tete, pied]:   # un texte long ne connaît sa hauteur qu'une fois sa largeur donnée
		p.minimum_size_changed.connect(ajuster)
	resized.connect(ajuster)
	visibility_changed.connect(ajuster)
	cadre.resized.connect(_eclairer)


func poser_sur_pierre() -> void:
	sur_pierre = true
	voile.color.a = 0.0
	(cadre.get_theme_stylebox("panel") as StyleBoxFlat).bg_color.a = 0.5


func titrer(titre: String, sous := "") -> void:
	_titre.text = titre
	_sous.text = sous
	_sous.visible = sous != ""


## Le bord de planète monte jusqu'aux boutons du pied ; sans pied, il reste sous le contenu.
func _eclairer() -> void:
	_limbe.set_shader_parameter("taille", cadre.size)
	_limbe.set_shader_parameter("bosse", 104.0 if pied.visible else 12.0)
	_limbe.set_shader_parameter("teinte", teinte)
	_limbe.set_shader_parameter("nuit", Kit.CREUX)


## La place manque-t-elle en largeur ? (les contenus passent alors sur une colonne)
func etroite() -> bool:
	return largeur_reelle() < 1000.0


func largeur_reelle() -> float:
	return minf(largeur, _vue().x - 2.0 * MARGE)


func _vue() -> Vector2:
	return get_viewport_rect().size if is_inside_tree() else Vector2(2340, 1080)


func ajuster() -> void:
	if not is_visible_in_tree():
		return
	pied.visible = pied.get_child_count() > 0
	var st := cadre.get_theme_stylebox("panel")
	var bords := st.content_margin_top + st.content_margin_bottom
	var l := largeur_reelle()
	cadre.custom_minimum_size.x = l
	var reste := _vue().y - 2.0 * MARGE - bords - tete.get_combined_minimum_size().y - 24.0
	if pied.visible:
		reste -= pied.get_combined_minimum_size().y + 24.0
	var voulu := corps.get_combined_minimum_size().y
	if hauteur > 0.0:
		voulu = hauteur
	defil.custom_minimum_size.y = maxf(120.0, minf(voulu, reste))
	_eclairer()


func ouvrir() -> void:
	Orbite.revenir(self)   # une éclipse encore en cours s'arrête là
	visible = true
	ajuster()
	voile.modulate.a = 1.0
	Kit.focaliser(self)
	if fx == null or fx.reduce or not is_inside_tree():
		if fx and is_inside_tree():
			fx.appear(_centre, 0.0, 1.0)
		_viser_clavier()
		return
	voile.modulate.a = 0.0
	Orbite.voiler(voile, 1.0, 0.3)
	Orbite.ouvrir(_centre, cadre.get_global_rect, fx.origine(size * 0.5))
	Orbite.lever_contenu([tete] + _elements() + pied.get_children())
	_viser_clavier()


## Ce qui se lève un par un à l'ouverture.
func _elements() -> Array:
	return corps.get_children()


## Bouton où le clavier commence. L'anneau ne se montre qu'à la première touche.
func _depart_clavier() -> Control:
	return pied.get_child(pied.get_child_count() - 1) if pied.get_child_count() > 0 else null


func _viser_clavier() -> void:
	var c := _depart_clavier()
	if c and c.is_visible_in_tree() and c.focus_mode != Control.FOCUS_NONE:
		c.grab_focus(true)


func fermer() -> void:
	if not visible:
		return
	if fx and not fx.reduce and is_visible_in_tree():
		Orbite.eclipser(self, _centre, cadre.get_global_rect, voile)
	else:
		visible = false
	fermee.emit()


func _unhandled_key_input(ev: InputEvent) -> void:
	if not is_visible_in_tree() or not (ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE):
		return
	get_viewport().set_input_as_handled()
	if sur_echap.is_valid():
		sur_echap.call()
	else:
		fermer()
