extends Control
## Blocs épinglés sur l'écran de jeu, sous les pastilles de droite : les chiffres que le joueur a choisi
## de garder sous les yeux. Ils s'effacent quand un panneau ou une fiche a besoin de la place.

const Kit := preload("res://bench/ui/kit.gd")
const Orbite := preload("res://bench/ui/orbite.gd")
const Briques := preload("res://bench/gestion/briques.gd")
const Bloc := preload("res://bench/gestion/bloc.gd")
const LARGEUR := 250.0      # unités de la maquette
const CADENCE := 1.5        # s entre deux mises à jour

var gestion
var game
var a_calculer := true      # partie neuve ou chargée : les relevés du jour restent à faire
var _col: VBoxContainer
var _acc := CADENCE
var _e := 0.0
var _montres: Array = []


func _init(ge) -> void:
	gestion = ge
	game = ge.game
	name = "Epingles"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_col = Kit.pile(0)
	_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_col)


## Pose les blocs choisis ; ceux qui viennent d'être épinglés descendent se planter.
func poser() -> void:
	if get_parent() == null or not game._hud_root.is_visible_in_tree():
		return
	var e: float = game._cadran.e
	var change := e != _e
	_e = e
	if gestion.cockpit.batie == 0.0 or not gestion.visible_now():
		Briques.e = e
	var voulu: Array = gestion.cockpit.epingles
	if change:
		Kit.vider(_col)
		_montres.clear()
	_col.add_theme_constant_override("separation", Briques.t(10))
	for b in _col.get_children():
		if not b.is_queued_for_deletion() and not b.id in voulu:
			_montres.erase(b.id)
			b.queue_free()
	for id in voulu:
		if not id in _montres:
			_montres.append(id)
			var b := Bloc.new(gestion.cockpit, id, "s", true)
			_col.add_child(b)
			if not game._fx.reduce:
				b.se_poser(0.15)
	_acc = CADENCE


## Appelé à chaque image quand Gestion est fermée.
func suivre(delta: float) -> void:
	if not game._partie_active or gestion.cockpit.epingles.is_empty() or not game._booted:
		visible = false
		return
	if _e != game._cadran.e or _montres.size() != gestion.cockpit.epingles.size():
		poser()
	_placer()
	if not visible:
		return
	_acc += delta
	if _acc >= CADENCE:
		_acc = 0.0
		if a_calculer:
			a_calculer = false
			gestion.ch.calculer()
		for b in _col.get_children():
			if not b.is_queued_for_deletion():
				b.rafraichir()


## À droite, sous les pastilles, sans toucher les boutons du coin ; autant de blocs qu'il en tient.
func _placer() -> void:
	var c = game._cadran
	var pris: bool = c.panneau_ouvert(true) != null or game._ui._tutorial._i >= 0
	var l: float = LARGEUR * _e
	var m := 14.0 * _e
	var haut: float = c.haut_libre()
	var x := size.x - m - l
	var r := Rect2(x, haut, l, 0.0)
	var bas: float = c._coins[1][0].get_global_rect().position.y - m
	var y := 0.0
	for b in _col.get_children():
		if b.is_queued_for_deletion():
			continue
		b.custom_minimum_size.x = l
		var h: float = b.get_combined_minimum_size().y
		b.visible = haut + y + h <= bas
		if b.visible:
			y += h + 10.0 * _e
	r.size.y = maxf(0.0, y)
	var info = game._ui._info
	if info.visible and info.get_global_rect().grow(8.0).intersects(r):
		pris = true
	var v: bool = not pris and size.x > 900.0
	if v != visible:
		visible = v
	_col.position = r.position
	_col.size = Vector2(l, 0.0)
