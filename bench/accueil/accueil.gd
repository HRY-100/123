extends Node
## Écran d'accueil : le menu (ui/menu_accueil.gd) devant le décor de l'âge en cours (ages/), celui de
## la partie la plus récente. Le menu répond dès la première image ; quand le décor est prêt, le
## rideau noir se lève.

const Preferences := preload("res://bench/ui/preferences.gd")
const Parties := preload("res://bench/parties.gd")
const Menu := preload("res://bench/ui/menu_accueil.gd")
const Musique := preload("res://bench/ui/musique.gd")
const Kit := preload("res://bench/ui/kit.gd")
const DECORS := {1: "res://bench/accueil/ages/decor_01.gd", 2: "res://bench/accueil/ages/decor_02.gd",
	3: "res://bench/accueil/ages/decor_03.gd", 4: "res://bench/accueil/ages/decor_04.gd", 5: "res://bench/accueil/ages/decor_05.gd",
	6: "res://bench/accueil/ages/decor_06.gd", 7: "res://bench/accueil/ages/decor_07.gd",
	9: "res://bench/accueil/ages/decor_09.gd"}
const FIGURES := [0, 4, 1, 2, 3, 0, 5]   # peinture de l'Âge I pour chaque bouton : mains, bison, cheval, points, signes, mains, cerf

static var decor_actif := DisplayServer.get_name() != "headless"   # les tests sans écran s'en passent

var menu: Menu
var decor: Control
var _rideau: ColorRect


func _init() -> void:
	Kit.prendre(Menu.age_en_cours())   # avant de créer le menu


func _ready() -> void:
	Parties.fermer()
	get_tree().root.disable_3d = false
	get_tree().root.size_changed.connect(_fenetre_changee)
	menu = Menu.new()
	Preferences.appliquer(menu.cfg, get_tree().root)
	Musique.jouer(get_tree().root, Musique.ACCUEIL)
	menu.depart.connect(_depart)
	var cl := CanvasLayer.new()
	cl.layer = 210   # au-dessus de l'image de la planète pendant la descente (200)
	add_child(cl)
	_rideau = _noir(1.0)
	if decor_actif:
		_ouvrir_decor(cl)
	cl.add_child(_rideau)
	cl.add_child(menu)


func _ouvrir_decor(cl: CanvasLayer) -> void:
	decor = load(DECORS[Kit.age]).new()
	decor.menu = menu
	cl.add_child(decor)
	menu.pose.connect(decor.poser)
	menu.vise_change.connect(func(i: int): decor.viser(i, FIGURES[i]))
	menu.apres_reglage = func(): decor.fixe = menu.fx.reduce
	decor.prete.connect(_lever, CONNECT_ONE_SHOT)
	menu.ready.connect(func(): decor.fixe = menu.fx.reduce)


func _unhandled_input(ev: InputEvent) -> void:
	if decor and ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and not menu.fenetre_ouverte():
		decor.toucher(ev.position)


func _noir(a: float) -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(0, 0, 0, a)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _fenetre_changee() -> void:
	Preferences.Echelle.reappliquer(get_tree().root)


func _lever() -> void:
	if Kit.age < 8:
		menu.peindre(Kit.age == 1)
	var tw := create_tween()
	tw.tween_property(_rideau, "color:a", 0.0, 0.2 if menu.fx.reduce else 1.4).set_trans(Tween.TRANS_SINE)


## Une partie s'ouvre : le décor s'en va ; l'accueil suit quand la scène change.
func _depart() -> void:
	if decor:
		_rideau.color.a = 1.0
		decor.queue_free()
		decor = null
	if get_tree().current_scene != self:
		get_tree().node_added.connect(_scene_changee)


func _scene_changee(n: Node) -> void:
	if n.get_parent() == get_tree().root and n != self:
		get_tree().node_added.disconnect(_scene_changee)
		queue_free()
