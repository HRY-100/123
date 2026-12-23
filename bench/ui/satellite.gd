extends Control
## Le satellite du style Orbite : il se pose sur ce qui est choisi et passe d'un choix à l'autre
## sur une courbe, en laissant une traînée. À placer au-dessus des choix, n'importe où dans la
## même fenêtre : il suit sa cible même si elle défile ou change de taille.

const Kit := preload("res://bench/ui/kit.gd")
enum {HAUT, GAUCHE, ARC}

var fx                          # ui_fx.gd : animations réduites
var lumiere := Kit.LIMBE        # couleur de la traînée
var rayon := 13.0
var cote := HAUT                # où il se pose
var retrait := 0.0              # GAUCHE : distance au bord
var courbe := Callable()        # ARC : ordonnée dans la liste → abscisse
var liste: Control              # ARC : la liste
var zone: Control               # il ne se montre que devant cette zone (liste qui défile)
var cible: Control
var en_route := false
var _de := Vector2.ZERO
var _t := 1.0
var _duree := 0.5


func _init(cote_ := HAUT) -> void:
	cote = cote_
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## Va sur ce choix ; tout de suite si rien n'était choisi ou si les animations sont réduites.
func viser(c: Control, glisse := true) -> void:
	if c == cible and visible:
		return
	var part: bool = visible and glisse and is_instance_valid(cible) and not (fx and fx.reduce)
	var d := _place(_t) if part else Vector2.ZERO
	cible = c
	visible = c != null
	en_route = part
	_t = 0.0 if part else 1.25
	if part:
		_de = d
		_duree = 0.42 + minf(0.26, d.distance_to(_but()) * 0.0005)
	queue_redraw()


## Point où il se pose, dans son propre repère.
func _but() -> Vector2:
	if not is_instance_valid(cible) or not cible.is_inside_tree():
		return _de
	var r := cible.get_global_rect()
	var p := Vector2(r.position.x + r.size.x * 0.5, r.position.y)
	match cote:
		GAUCHE:
			p = Vector2(r.position.x + retrait, r.position.y + r.size.y * 0.5)
		ARC:
			var l := liste.get_global_rect().position
			p = Vector2(l.x + courbe.call(r.position.y + r.size.y * 0.5 - l.y), r.position.y + r.size.y * 0.5)
	return get_global_transform().affine_inverse() * p


## Place à l'instant t (0 à 1) : douce au départ et à l'arrivée, sur une courbe.
func _place(t: float) -> Vector2:
	var b := _but()
	if t >= 1.0:
		return b
	var e := clampf(t, 0.0, 1.0)
	e = 4.0 * e * e * e if e < 0.5 else 1.0 - pow(-2.0 * e + 2.0, 3.0) * 0.5
	var p := _de.lerp(b, e)
	var creux := sin(PI * e) * minf(34.0, _de.distance_to(b) * 0.16)
	match cote:
		HAUT:
			p.y -= creux
		GAUCHE:
			p.x -= creux * 0.4
		ARC:
			var l := liste.get_global_rect().position
			var g := get_global_transform() * p
			p.x = (get_global_transform().affine_inverse() * Vector2(l.x + courbe.call(g.y - l.y), g.y)).x
	return p


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	if _t < 1.25:
		_t += dt / _duree
		if _t >= 1.0:
			en_route = false
	if not is_instance_valid(cible) or not cible.is_visible_in_tree():
		_t = 1.25
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(cible) or not cible.is_visible_in_tree():
		return
	if zone and not zone.get_global_rect().grow(rayon).has_point(get_global_transform() * _but()):
		return
	if _t < 1.25:   # traînée : elle rattrape le satellite après l'arrivée
		var pts := PackedVector2Array()
		var cs := PackedColorArray()
		var fin := minf(_t, 1.0)
		var debut := clampf((_t - 0.45) if _t < 1.0 else lerpf(0.55, 1.0, (_t - 1.0) / 0.25), 0.0, fin)
		for i in 15:
			pts.append(_place(lerpf(debut, fin, i / 14.0)))
			cs.append(Color(lumiere, i / 14.0))
		if fin - debut > 0.01:
			draw_polyline_colors(pts, cs, 4.0, true)
	var p := _place(_t)
	var r := rayon * (1.0 + 0.45 * sin(PI * clampf(_t, 0.0, 1.0)))
	draw_circle(p, r * 1.62, Color(lumiere, 0.18), true, -1.0, true)
	draw_circle(p, r, Color(0.42, 0.45, 0.5), true, -1.0, true)
	draw_circle(p + Vector2(-0.12, -0.12) * r, r * 0.84, Color(0.8, 0.83, 0.87), true, -1.0, true)
	draw_circle(p + Vector2(-0.24, -0.26) * r, r * 0.5, Color.WHITE, true, -1.0, true)
