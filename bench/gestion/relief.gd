extends Control
## Plan en relief de la Carte vivante : la vue (molette, glisser), ce que la souris touche, les noms des
## quartiers et ce qui est choisi. plan.gd y met la ville, ages/plan_camp.gd le camp.
## Un premier clic choisit un quartier ; un second, dans ce quartier, choisit ce qui s'y trouve.

const Kit := preload("res://bench/ui/kit.gd")
const Briques := preload("res://bench/gestion/briques.gd")

signal quartier_touche(q: int)    # -1 : tout le plan
signal objet_touche(o: int)

var zoom := 1.0
var zoom_min := 1.0
var zoom_max := 7.0
var quartier := -1                # choisi
var objet := -1                   # choisi : numéro propre à chaque plan
var libre := true                 # faux : un jour passé, rien à ouvrir
var cote_q := 8.0                 # côté d'un quartier, en unités du plan
var par_cote := 8                 # quartiers sur un côté
var nom_bas := 0.0                # étiquette plus bas que le milieu du quartier, en part de son côté
var origine := Vector2.ZERO       # coin du premier quartier, en unités du sol
var _cadre := Rect2(0, 0, 1, 1)   # ce que la vue montre en entier, au départ
var _etendue := Rect2()           # tout le plan, s'il est plus grand que ce cadre
var _dec := Vector2.ZERO          # décalage de la vue, en unités du plan
var _fond: Node2D                 # suit la vue
var _dessus: Control
var _sur := -1                    # objet sous la souris
var _bulle: Briques.Bulle
var _noms: Array = []             # étiquettes à l'écran : [rectangle, quartier]
var _glisse := false
var _bouge := 0.0


func _init(fond: Node2D) -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_fond = fond
	add_child(_fond)
	_dessus = Control.new()
	_dessus.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dessus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dessus.draw.connect(_dessiner)
	add_child(_dessus)
	_bulle = Briques.Bulle.new()
	add_child(_bulle)
	resized.connect(_cadrer)
	mouse_exited.connect(func():
		_sur = -1
		_bulle.visible = false
		_dessus.queue_redraw())


# --- À fournir par chaque plan ------------------------------------------------------------

## Objet sous ce point du plan, ou -1.
func _trouver(_q: Vector2) -> int:
	return -1


func _dire(_o: int) -> String:
	return ""


func _quartier_de(_o: int) -> int:
	return -1


## Contour d'un objet, en points du plan.
func _contour(_o: int) -> PackedVector2Array:
	return PackedVector2Array()


## [quartier, nom] de ceux qui portent une étiquette.
func _etiquettes() -> Array:
	return []


func _habite(_q: int) -> bool:
	return true


## Sous les étiquettes : portée des services, repères.
func _dessiner_plus() -> void:
	pass


# --- La vue -------------------------------------------------------------------------------

## Du sol (x, z) au plan : vue de trois quarts.
static func _p(x: float, z: float, h := 0.0) -> Vector2:
	return Vector2(x - z, (x + z) * 0.5 - h)


func _ecran(x: float, z: float, h := 0.0) -> Vector2:
	return _p(x, z, h) * _fond.scale.x + _fond.position


func _echelle() -> float:
	return minf(size.x / _cadre.size.x, size.y / _cadre.size.y) * zoom


func _cadrer() -> void:
	if size.x < 10.0:
		return
	var s := _echelle()
	_fond.scale = Vector2(s, s)
	_fond.position = size * 0.5 - (_cadre.get_center() + _dec) * s
	_dessus.queue_redraw()


func zoomer(f: float, p := size * 0.5) -> void:
	var avant := _echelle()
	zoom = clampf(zoom * f, zoom_min, zoom_max)
	_dec += (p - size * 0.5) * (1.0 / avant - 1.0 / _echelle())
	_borner()


func _borner() -> void:
	var tout := _etendue if _etendue.has_area() else _cadre
	var c := _cadre.get_center() + _dec
	var demi := size / _echelle() * 0.5
	for a in 2:
		var bas := tout.position[a] + demi[a]
		var haut := tout.end[a] - demi[a]
		c[a] = clampf(c[a], bas, haut) if bas < haut else tout.get_center()[a]
	_dec = c - _cadre.get_center()
	_cadrer()


func _coin(q: int) -> Vector2:
	return origine + Vector2(q % par_cote, int(q / float(par_cote))) * cote_q


func _quartier_sous(p: Vector2) -> int:
	for x in _noms:
		if x[0].has_point(p):
			return x[1]
	var o := (p - _fond.position) / _fond.scale.x
	var q := quartier_en(Vector2(o.y + o.x * 0.5, o.y - o.x * 0.5))   # du plan au sol
	return q if q >= 0 and _habite(q) else -1


## Quartier de ce point du sol, ou -1.
func quartier_en(p: Vector2) -> int:
	var c := (p - origine) / cote_q
	return int(c.y) * par_cote + int(c.x) if c.x >= 0.0 and c.y >= 0.0 and c.x < par_cote and c.y < par_cote else -1


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		if _glisse:
			_bouge += ev.relative.length()
			if _bouge > 6.0:
				_dec -= ev.relative / _echelle()
				_bulle.visible = false
				_borner()
			return
		var o := _trouver((ev.position - _fond.position) / _fond.scale.x) if libre else -1
		if o != _sur:
			_sur = o
			_dessus.queue_redraw()
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if o >= 0 or _quartier_sous(ev.position) >= 0 else Control.CURSOR_ARROW
		_bulle.dire(_dire(o) if o >= 0 else "", ev.global_position)
	elif ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				_glisse = true
				_bouge = 0.0
				return
			_glisse = false
			if _bouge > 6.0:
				return
			accept_event()
			toucher(ev.position)
		elif ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			accept_event()
			zoomer(1.18 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.18, ev.position)
	elif ev is InputEventMagnifyGesture:
		zoomer(ev.factor, ev.position)


func toucher(p: Vector2) -> void:
	var sur_nom := _noms.any(func(x): return x[0].has_point(p))
	var o := _trouver((p - _fond.position) / _fond.scale.x) if libre and not sur_nom else -1
	var q := _quartier_de(o) if o >= 0 else _quartier_sous(p)
	if o >= 0 and (q == quartier or q < 0):
		objet_touche.emit(o)
	else:
		quartier_touche.emit(q)


# --- Par-dessus ---------------------------------------------------------------------------

func _dessiner() -> void:
	if size.x < 10.0:
		return
	_dessiner_plus()
	if quartier >= 0:
		var c := _coin(quartier)
		var pts := PackedVector2Array()
		for k in [[0, 0], [1, 0], [1, 1], [0, 1], [0, 0]]:
			pts.append(_ecran(c.x + k[0] * cote_q, c.y + k[1] * cote_q))
		_dessus.draw_colored_polygon(pts.slice(0, 4), Color(Kit.LIMBE, 0.07))
		_dessus.draw_polyline(pts, Color(Kit.LIMBE, 0.85), 2.5, true)
	for x in [[_sur, Kit.LIMBE, 2.5], [objet, Kit.IVOIRE, 3.5]]:
		var l := _contour(x[0]) if x[0] >= 0 else PackedVector2Array()
		if l.size() > 1:
			for i in l.size():
				l[i] = l[i] * _fond.scale.x + _fond.position
			_dessus.draw_polyline(l, x[1], x[2], true)
	_noms = []
	if _fond.scale.x * cote_q < 34.0 * Briques.e:
		return
	var px := Briques.t(12.5)
	var ft := Kit.police("fort")
	for x in _etiquettes():
		var c := _coin(x[0]) + Vector2.ONE * cote_q * (0.5 + nom_bas)
		var o := _ecran(c.x, c.y)
		var l := ft.get_string_size(x[1], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var r := Rect2(o.x - l * 0.5 - Briques.t(8), o.y - px * 0.8, l + Briques.t(16), px * 1.6)
		var choisi: bool = x[0] == quartier
		_dessus.draw_style_box(_pilule(choisi), r)
		_dessus.draw_string(ft, Vector2(o.x - l * 0.5, o.y + px * 0.36), x[1], HORIZONTAL_ALIGNMENT_LEFT, -1, px, Kit.ENCRE if choisi else Kit.TEXTE)
		_noms.append([r, x[0]])


var _pilules := {}
func _pilule(choisi: bool) -> StyleBoxFlat:
	if not _pilules.has(choisi):
		_pilules[choisi] = Kit.cadre(Kit.IVOIRE if choisi else Color(Kit.FOND, 0.84), Briques.t(12), Kit.RIEN, 0)
	return _pilules[choisi]
