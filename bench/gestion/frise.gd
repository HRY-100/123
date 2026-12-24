extends Control
## Frise des jours, au bas de la Carte vivante : la courbe d'un chiffre depuis le premier jour gardé, un
## repère par construction, et une tête que l'on tire pour revoir un autre jour. Au clavier : flèches,
## Début et Fin.

const Kit := preload("res://bench/ui/kit.gd")
const Briques := preload("res://bench/gestion/briques.gd")

signal tiree(jour: int)

var d := {}          # {v: une valeur par jour jusqu'à aujourd'hui, jour: aujourd'hui, premier, vu (jour montré), actes: [[jour, icône, nom], …], dire (Callable)}
var _tenue := false
var _bulle: Briques.Bulle


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_HSIZE
	custom_minimum_size.y = Briques.t(60)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bulle = Briques.Bulle.new()
	add_child(_bulle)
	mouse_exited.connect(func(): _bulle.visible = false)


func regler(n: Dictionary) -> void:
	d = n
	accessibility_name = "Jour montré : %s. Flèches gauche et droite pour en changer." % d.dire.call(d.vu)
	queue_redraw()


func _m() -> float:
	return float(Briques.t(10))


## Six jours au moins : au début d'une partie, la tête n'est pas collée au bord.
func _dernier() -> int:
	return maxi(d.jour, d.premier + 6)


func _x(j: float) -> float:
	return _m() + (j - d.premier) / float(_dernier() - d.premier) * (size.x - 2.0 * _m())


func _jour(x: float) -> int:
	return clampi(roundi(d.premier + (x - _m()) / maxf(1.0, size.x - 2.0 * _m()) * (_dernier() - d.premier)), d.premier, d.jour)


func _draw() -> void:
	if d.is_empty() or size.x < 40.0:
		return
	var bas := size.y - Briques.t(15)
	var haut := float(Briques.t(8))
	var v: PackedFloat32Array = d.v
	var n := mini(v.size(), d.jour - d.premier + 1)
	var a := INF
	var b := -INF
	for i in range(v.size() - n, v.size()):
		a = minf(a, v[i])
		b = maxf(b, v[i])
	var ec := maxf(maxf(b - a, absf(b) * 0.25), 1.0)   # une petite variation reste petite
	a = maxf(0.0, (a + b - ec) * 0.5 - ec * 0.35) if a >= 0.0 else (a + b - ec) * 0.5
	b = a + ec * 1.35
	draw_line(Vector2(_m(), bas), Vector2(size.x - _m(), bas), Color(Kit.LIMBE, 0.16), 1.0)
	var pts := PackedVector2Array()
	for i in n:
		pts.append(Vector2(_x(d.jour - n + 1 + i), lerpf(bas, haut, clampf((v[v.size() - n + i] - a) / (b - a), 0.0, 1.0))))
	for i in pts.size() - 1:
		draw_colored_polygon([pts[i], pts[i + 1], Vector2(pts[i + 1].x, bas + 0.5), Vector2(pts[i].x, bas + 0.5)], Color(Kit.LIMBE, 0.15))
	if pts.size() > 1:
		draw_polyline(pts, Kit.LIMBE, 2.0 * Briques.e, true)
	var pris := -INF
	for x in d.actes:
		if x[0] >= d.premier and x[0] <= d.jour and _x(x[0]) - pris > Briques.t(15):
			pris = _x(x[0])
			var im: Texture2D = Briques.fx.icon(x[1], Briques.t(14), Kit.LIMBE)
			draw_texture(im, Vector2(pris - im.get_width() * 0.5, size.y - im.get_height()))
	var t := _x(d.vu)
	draw_line(Vector2(t, haut - Briques.t(2)), Vector2(t, bas), Kit.IVOIRE, 2.0 * Briques.e)
	draw_circle(Vector2(t, haut - Briques.t(1)), Briques.t(7), Kit.IVOIRE, true, -1.0, true)
	if has_focus(true):
		draw_rect(Rect2(Vector2.ZERO, size), Color(Kit.LIMBE, 0.8), false, 2.0)


func _gui_input(ev: InputEvent) -> void:
	if d.is_empty():
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		_tenue = ev.pressed
		if ev.pressed:
			_aller(_jour(ev.position.x))
	elif ev is InputEventMouseMotion:
		var j := _jour(ev.position.x)
		if _tenue:
			_aller(j)
		var l: Array = [d.dire.call(j)]
		for x in d.actes:
			if x[0] == j:
				l.append(x[2])
		_bulle.dire("\n".join(l), get_global_transform() * Vector2(_x(j), -Briques.t(20)))
	elif ev is InputEventKey and ev.pressed and ev.keycode in [KEY_LEFT, KEY_RIGHT, KEY_HOME, KEY_END]:
		accept_event()
		_aller({KEY_LEFT: maxi(d.vu - 1, d.premier), KEY_RIGHT: mini(d.vu + 1, d.jour), KEY_HOME: d.premier, KEY_END: d.jour}[ev.keycode])


func _aller(j: int) -> void:
	if j != d.vu:
		d.vu = j
		queue_redraw()
		tiree.emit(j)
