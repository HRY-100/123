extends Node
## Écran d'accueil : le menu (ui/menu_accueil.gd) devant un décor en mouvement (decor.gd). Le
## menu répond dès la première image ; le décor s'ouvre derrière lui, par tranches, puis le
## rideau noir se lève.

const Preferences := preload("res://bench/ui/preferences.gd")
const Parties := preload("res://bench/parties.gd")
const Menu := preload("res://bench/ui/menu_accueil.gd")
const Musique := preload("res://bench/ui/musique.gd")
const Decor := preload("res://bench/accueil/decor.gd")

static var decor_actif := DisplayServer.get_name() != "headless"   # les tests sans écran s'en passent

var menu: Menu
var decor: Decor
var _rideau: ColorRect
var _plans: ColorRect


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
	_plans = _noir(0.0)
	cl.add_child(_plans)
	_rideau = _noir(1.0)
	cl.add_child(_rideau)
	cl.add_child(menu)
	if not decor_actif:
		return
	await get_tree().process_frame   # le menu d'abord
	await get_tree().process_frame
	decor = Decor.new()
	decor.fixe = menu.fx.reduce
	decor.rideau = _plans
	decor.image_prete.connect(_lever)
	menu.apres_reglage = decor.regler
	add_child(decor)


func _noir(a: float) -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(0.004, 0.006, 0.012, a)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _fenetre_changee() -> void:
	Preferences.Echelle.reappliquer(get_tree().root)


func _lever() -> void:
	var tw := create_tween()
	tw.tween_interval(0.3)
	tw.tween_property(_rideau, "color:a", 0.0, 2.2).set_trans(Tween.TRANS_SINE)


## Une partie s'ouvre : le décor s'en va ; l'accueil suit quand la scène change.
func _depart() -> void:
	if decor:
		_rideau.color.a = 1.0
		decor.fermer()
	if get_tree().current_scene != self:
		get_tree().node_added.connect(_scene_changee)


func _scene_changee(n: Node) -> void:
	if n.get_parent() == get_tree().root and n != self:
		get_tree().node_added.disconnect(_scene_changee)
		queue_free()
