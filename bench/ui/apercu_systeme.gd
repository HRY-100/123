extends Control
## Petit système planétaire animé : le vrai système solaire, ou celui de la graine donnée tel
## qu'il sera dans la partie (mêmes planètes, mêmes lunes). Les distances sont tassées pour tenir
## dans le cadre ; seul l'ordre des orbites compte.

const SystemeGen := preload("res://bench/planete/systeme_gen.gd")
const Gen := preload("res://bench/planete/planete_gen.gd")
const SOLAIRES := {"Mercure": Color(0.62, 0.58, 0.55), "Vénus": Color(0.93, 0.80, 0.55), "Terre": Color(0.30, 0.55, 0.92), "Mars": Color(0.83, 0.42, 0.27),
	"Pluton": Color(0.80, 0.72, 0.64)}
const GENRES := {"desert": Color(0.80, 0.55, 0.36), "glace": Color(0.72, 0.86, 0.95), "": Color(0.30, 0.62, 0.62)}

var graine := 0
var anime := true
var _corps: Array = []      # [rayon d'orbite 0..1, taille, couleur, vitesse, phase, anneaux, lunes]
var _soleil := Color(1.0, 0.9, 0.65)
var _t := 0.0


func _init(g := 0) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	montrer(g)


func montrer(g: int) -> void:
	graine = g
	_corps.clear()
	var s := SystemeGen.new(g, 8 if g == Gen.SOL else -1)
	var pl: Array = []
	for i in s.corps.size():
		if int(s.corps[i].parent) == 0:
			pl.append(i)
	_soleil = (s.corps[0].couleur as Color).lerp(Color(1.0, 0.86, 0.55), 0.35)
	for k in pl.size():
		var c: Dictionary = s.corps[pl[k]]
		var lunes := 0
		for d in s.corps:
			lunes += int(int(d.parent) == pl[k])
		var geante: bool = c.type == "geante"
		var col: Color = c.couleur if geante else (SOLAIRES.get(c.nom, Color.GRAY) if s.solaire else GENRES.get(str(c.genre), Color.GRAY))
		_corps.append([0.2 + 0.8 * (k + 1.0) / pl.size(), (9.0 if geante else 5.0) * (1.25 if c.nom == "Jupiter" else 1.0), col,
			0.5 / pow(k + 1.0, 0.7), fposmod(sin(g * 0.37 + k * 2.4) * 43758.5, 1.0) * TAU, bool(c.anneaux), mini(lunes, 3)])
	queue_redraw()


func _process(dt: float) -> void:
	if anime and is_visible_in_tree():
		_t += dt
		queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := Vector2(size.x * 0.46, size.y * 0.42)
	var u := minf(size.x / 460.0, size.y / 220.0)
	for k in 60:   # étoiles
		var p := Vector2(fposmod(sin(k * 12.9 + graine) * 43758.5, 1.0), fposmod(sin(k * 78.2 + graine) * 24634.6, 1.0)) * size
		draw_circle(p, 0.8 + 0.7 * fposmod(k * 0.37, 1.0), Color(1, 1, 1, 0.25 + 0.3 * absf(sin(_t * 0.6 + k))))
	for q in _corps:
		var pts := PackedVector2Array()
		for a in 73:
			pts.append(c + Vector2(cos(a * TAU / 72.0), sin(a * TAU / 72.0)) * r * float(q[0]))
		draw_polyline(pts, Color(0.55, 0.68, 0.9, 0.2), 1.2, true)
	var devant: Array = []
	for q in _corps:
		var a: float = q[4] + _t * q[3]
		if sin(a) < 0.0:
			_planete(c, r, u, q, a)
		else:
			devant.append([q, a])
	for h in 5:   # l'étoile et son halo
		draw_circle(c, u * (15.0 + 9.0 * (4 - h)), Color(_soleil, 0.05 + 0.03 * h))
	draw_circle(c, u * 13.0, _soleil, true, -1.0, true)
	for d in devant:
		_planete(c, r, u, d[0], d[1])


func _planete(c: Vector2, r: Vector2, u: float, q: Array, a: float) -> void:
	var p := c + Vector2(cos(a), sin(a)) * r * float(q[0])
	var t: float = q[1] * u * (0.85 + 0.25 * sin(a))   # plus grosse devant
	var col: Color = q[2]
	if q[5]:
		draw_set_transform(p, -0.35, Vector2(1.0, 0.32))
		draw_arc(Vector2.ZERO, t * 1.9, 0.0, TAU, 40, Color(col.lightened(0.25), 0.75), t * 0.55, true)
		draw_set_transform(Vector2.ZERO)
	draw_circle(p, t, col.darkened(0.55), true, -1.0, true)
	draw_circle(p + (c - p).normalized() * t * 0.22, t * 0.78, col, true, -1.0, true)   # côté éclairé
	for l in int(q[6]):
		var b := _t * (1.6 - 0.35 * l) + l * 2.1 + a
		draw_circle(p + Vector2(cos(b), sin(b) * 0.45) * t * (1.9 + 0.55 * l), maxf(1.1, u * 1.4), Color(0.82, 0.84, 0.88))
