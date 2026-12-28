extends Control
## Carte marine de l'Âge V, dessinée à la plume dans une image de 900 de haut : cadre gradué, côte par
## les ports (un par bouton), îles, monts et bosquets, rhumbs, rose des vents, cartouche, échelle des lieues.
## Rouge : encre brune ; vert : les mots ; bleu : encre rouge. La côte sert aussi à cote_05.gdshader.

const ENCRE := Color(1, 0, 0)
const ROUGE := Color(0, 0, 1)

var menu
var u := 1.0                         # de l'écran à l'image de 900
var k := 1.5                         # taille du dessin
var feuille := Rect2()
var cartouche := Rect2()
var ports: PackedVector2Array = []
var cote: PackedVector2Array = []
var iles: Array[PackedVector2Array] = []
var _s := 41
var _dedans := Rect2()


## Suite de hasards toujours la même : la carte ne change pas d'une image à l'autre.
func _al() -> float:
	_s = (_s * 16807) % 2147483647
	return _s / 2147483647.0


## Places de la feuille et des ports : la côte et les îles en découlent.
func tracer(f: Rect2, c: Rect2, p: PackedVector2Array) -> void:
	feuille = f
	cartouche = c
	ports = p
	_dedans = f.grow(-23.0)
	_s = 41
	var dep := c.end.y + 4.0
	var fin := ports[ports.size() - 1]
	var pts := PackedVector2Array([Vector2(ports[0].x - 26.0 * k, dep - 60.0), Vector2(ports[0].x - 8.0, (dep + ports[0].y) * 0.5 - 6.0)])
	pts.append_array(ports)
	pts.append_array([Vector2(fin.x - 30.0 * k, fin.y + 15.0 * k), Vector2(f.position.x + 16.0, fin.y + 22.0 * k), Vector2(f.position.x - 40.0, fin.y + 25.0 * k)])
	for n in 5:   # côte fractale
		var q := PackedVector2Array([pts[0]])
		for i in range(1, pts.size()):
			var a := pts[i - 1]
			var b := pts[i]
			q.append((a + b) * 0.5 + (b - a).orthogonal() * (_al() - 0.5) * 0.40)
			q.append(b)
		pts = q
	cote = pts
	iles = []
	var m := f.get_center()
	var d := f.size * 0.5
	for e: Vector3 in [Vector3(m.x + d.x * 0.12, f.position.y + d.y * 0.44, 17.0), Vector3(m.x + d.x * 0.80, f.position.y + d.y * 0.34, 22.0),
			Vector3(m.x + d.x * 0.10, f.end.y - d.y * 0.36, 14.0), Vector3(m.x + d.x * 0.22, f.end.y - d.y * 0.72, 10.0)]:
		var l := PackedVector2Array()
		for i in 45:
			var t := i / 44.0 * TAU
			var r := e.z * k * (1.0 + 0.42 * (sin(t * 3.0 + e.x) * 0.5 + sin(t * 7.0 + e.x * 2.3) * 0.28 + sin(t * 13.0 + e.x * 1.7) * 0.16))
			l.append(Vector2(e.x + cos(t) * r * 1.35, e.y + sin(t) * r))
		l[44] = l[0]
		iles.append(l)


## Points pour cote_05.gdshader : z vaut 1 pour un trait de côte, 2 pour un trait qui ferme la terre hors de la feuille.
func points() -> PackedVector3Array:
	var p := PackedVector3Array()
	for v in cote:
		p.append(Vector3(v.x, v.y, 1.0))
	p[p.size() - 1].z = 2.0
	for v in [Vector2(feuille.position.x - 60.0, cote[cote.size() - 1].y), feuille.position - Vector2(60, 60)]:
		p.append(Vector3(v.x, v.y, 2.0))
	p.append(Vector3(cote[0].x, cote[0].y, 0.0))
	for l in iles:
		for v in l:
			p.append(Vector3(v.x, v.y, 1.0))
		p[p.size() - 1].z = 0.0
	return p


func _trait(a: Vector2, b: Vector2, l := 0.9, c := ENCRE) -> void:
	draw_line(a, b, c, l, true)


func _courbe(p: PackedVector2Array, l := 0.9, c := ENCRE) -> void:
	draw_polyline(p, c, l, true)


## Courbe tirée vers un point (a, b) ou deux (a, b, c).
static func _arc(a: Vector2, b: Vector2, c: Vector2, d := Vector2.INF) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 11:
		var t := i / 10.0
		p.append(a.lerp(b, t).lerp(b.lerp(c, t), t) if d == Vector2.INF else a.bezier_interpolate(b, c, d, t))
	return p


func _cercle(c: Vector2, r: float, l := 0.9, t := ENCRE) -> void:
	draw_arc(c, r, 0.0, TAU, 40, t, l, true)


## Trait coupé au bord du cadre.
func _dans_le_cadre(a: Vector2, b: Vector2, l: float, c: Color) -> void:
	var t0 := 0.0
	var t1 := 1.0
	var d := b - a
	for x in 2:
		if absf(d[x]) < 1e-6:
			if a[x] < _dedans.position[x] or a[x] > _dedans.end[x]:
				return
			continue
		var p := (_dedans.position[x] - a[x]) / d[x]
		var q := (_dedans.end[x] - a[x]) / d[x]
		t0 = maxf(t0, minf(p, q))
		t1 = minf(t1, maxf(p, q))
	if t0 < t1:
		_trait(a + d * t0, a + d * t1, l, c)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	if menu == null or ports.is_empty():
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE / u)
	_s = 9001
	_cadre()
	_rhumbs()
	_terre()
	for l in [cote] + iles:
		_en_vue(l, 1.45 if l == cote else 1.3)
	_rose(Vector2(feuille.end.x - feuille.size.x * 0.05 - 34.0, feuille.end.y - feuille.size.y * 0.24), 34.0 * k)
	_cartouche()
	_lieues()
	for p in ports:
		_port(p)
	draw_set_transform(Vector2.ZERO)
	menu.graver(self, Color(0, 1, 0), Color(0, 1, 0))


func _en_vue(l: PackedVector2Array, e: float) -> void:
	for i in l.size() - 1:
		_dans_le_cadre(l[i], l[i + 1], e, ENCRE)


func _cadre() -> void:
	var f := feuille.grow(-12.0)
	for e: Array in [[0.0, 1.1], [7.0, 1.8], [10.0, 0.7]]:
		draw_rect(f.grow(-e[0]), ENCRE, false, e[1], true)
	for x in 2:   # degrés de longitude, puis de latitude
		var n := roundi(f.size[x] / 19.0)
		for i in range(0, n, 2):
			for bout: float in [f.position[1 - x] + 1.0, f.end[1 - x] - 6.0]:
				var p := Vector2()
				var t := Vector2()
				p[x] = f.position[x] + i * f.size[x] / n
				p[1 - x] = bout
				t[x] = f.size[x] / n
				t[1 - x] = 5.0
				draw_rect(Rect2(p, t), ENCRE)


## Trente-deux aires de vent depuis seize points en cercle.
func _rhumbs() -> void:
	var c := feuille.get_center() + Vector2(feuille.size.x * 0.09, 0.0)
	var r := feuille.size.length() * 0.51
	for i in 16:
		var o := c + Vector2.from_angle(i * PI / 8.0) * r * 0.62
		for j in 32:
			if (i * 3 + j) % 4 == 0:
				_dans_le_cadre(o, o + Vector2.from_angle(j * PI / 16.0) * r * 1.3, 0.7, Color(ROUGE, 0.24) if j % 8 == 4 else Color(ENCRE, 0.20 if j % 8 == 0 else 0.10))


## Bord de mer le plus à gauche à cette hauteur.
func _rivage(y: float) -> float:
	var x := INF
	for p in cote:
		if absf(p.y - y) < 7.0:
			x = minf(x, p.x)
	return feuille.position.x if x == INF else x


## Monts en taupinières, bosquets, grèves pointillées.
func _terre() -> void:
	var haut := cartouche.end.y + 4.0
	var fin := ports[ports.size() - 1].y
	var pris := PackedVector2Array()
	for i in 300:
		var y := haut + _al() * (fin + 6.0 * k - haut)
		var x := _dedans.position.x + 6.0 + _al() * maxf(0.0, _rivage(y) - _dedans.position.x - 26.0 * k)
		var r := (5.0 + _al() * 5.0) * k
		var ici := Vector2(x, y)
		var bois := _al() > 0.62
		if x > _rivage(y) - 16.0 * k or y - r * 1.5 < haut or x - r < _dedans.position.x:
			continue
		var libre := true
		for p in ports:
			libre = libre and p.distance_to(ici) > 26.0 * k
		for p in pris:
			libre = libre and (p - ici).length_squared() > 225.0 * k * k
		if not libre:
			continue
		pris.append(ici)
		if bois:
			for j in 3:
				var o := ici + Vector2((j - 1) * 4.6 * k, -(j % 2) * 3.0 * k)
				_cercle(o - Vector2(0.0, 4.0 * k), 2.3 * k)
				_trait(o - Vector2(0.0, 1.6 * k), o + Vector2(0.0, 0.6))
		else:
			_courbe(_arc(ici - Vector2(r * 1.15, 0.0), ici + Vector2(-r * 0.5, -r * 1.5), ici - Vector2(0.0, r * 1.45)), 1.05)
			_courbe(_arc(ici - Vector2(0.0, r * 1.45), ici + Vector2(r * 0.6, -r * 1.35), ici + Vector2(r * 1.15, 0.0)), 1.05)
			for j in 4:
				_trait(ici + Vector2(r * (0.15 + j * 0.2), -r * (1.2 - j * 0.26)), ici + Vector2(r * (0.02 + j * 0.2), -r * 0.12), 0.7)
	for i in 46:
		var y := haut + _al() * (fin + 10.0 * k - haut)
		var p := Vector2(_rivage(y) + (18.0 + _al() * 70.0) * k, y)
		draw_circle(p, 0.8, Color(ENCRE, 0.55), true, -1.0, true)


func _rose(c: Vector2, r: float) -> void:
	for q: float in [1.0, 0.93, 0.56]:
		_cercle(c, r * q)
	for i in 64:
		var d := Vector2.from_angle(i * PI / 32.0)
		_trait(c + d * r * 0.93, c + d * r, 0.6)
	for e: Array in [[8, PI / 8.0, 0.70, 0.10], [4, PI / 4.0, 0.86, 0.15], [4, 0.0, 1.12, 0.19]]:   # branches, départ, longueur, largeur
		for i: int in e[0]:
			var d := Vector2.from_angle(e[1] + i * TAU / e[0] - PI * 0.5)
			var n := Vector2(-d.y, d.x) * r * float(e[3])
			var bout := c + d * r * float(e[2])
			draw_colored_polygon(PackedVector2Array([bout, c + n, c]), ENCRE)
			draw_colored_polygon(PackedVector2Array([bout, c - n, c]), Color.BLACK)
			_courbe(PackedVector2Array([c, bout, c - n, c]), 0.8)
	var lys := _arc(c - Vector2(0, r * 1.52), c + Vector2(r * 0.26, -r * 1.25), c - Vector2(0, r * 1.1))   # la fleur de lys montre le nord
	lys.append_array(_arc(c - Vector2(0, r * 1.1), c + Vector2(-r * 0.26, -r * 1.25), c - Vector2(0, r * 1.52)).slice(1, 10))
	draw_colored_polygon(lys, ROUGE)
	for s: float in [-1.0, 1.0]:
		_courbe(_arc(c - Vector2(0, r * 1.14), c + Vector2(s * r * 0.34, -r * 1.18), c + Vector2(s * r * 0.36, -r * 1.36)), 2.6, ROUGE)


## Le titre dans son cartouche à cuirs découpés.
func _cartouche() -> void:
	var c := cartouche
	draw_rect(c.grow(7.0), Color.BLACK)
	draw_rect(c, ENCRE, false, 1.5, true)
	draw_rect(c.grow(-3.5), ENCRE, false, 0.8, true)
	for i in int(c.size.x / 3.2) - 2:
		_trait(Vector2(c.position.x + 5.0 + i * 3.2, c.end.y), Vector2(c.position.x + 3.8 + i * 3.2, c.end.y + 3.4), 0.6)
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			var o := Vector2(c.position.x if x < 0.0 else c.end.x, c.position.y if y < 0.0 else c.end.y)
			var d := Vector2(x, y)
			_courbe(_arc(o + d * Vector2(0, -13), o + d * Vector2(9, -12), o + d * Vector2(10, 3), o + d * Vector2(2, 5)), 1.5)
			_courbe(_arc(o + d * Vector2(2, 5), o + d * Vector2(-3, 6), o + d * Vector2(-3, -1), o + d * Vector2(1.5, 0)), 1.5)
			_courbe(_arc(o + d * Vector2(-15, 0), o + d * Vector2(-13, 8), o + d * Vector2(1, 10), o + d * Vector2(2, 5)), 1.5)
			for i in 5:
				_trait(o + d * Vector2(1.0 + i * 1.4, -(9.0 - i * 2.4)), o + d * Vector2(4.0 + i * 1.1, -(8.0 - i * 2.4)), 0.6)


func _lieues() -> void:
	var p: Rect2 = menu.pied()
	var c := Rect2(p.position * u - Vector2(0.0, 9.0), Vector2(150.0 * k, 4.5))
	draw_rect(c, ENCRE, false, 0.9, true)
	for i in range(0, 6, 2):
		draw_rect(Rect2(c.position + Vector2(i * c.size.x / 6.0, 0.0), Vector2(c.size.x / 6.0, c.size.y)), ENCRE)


## Un port : son enceinte à l'encre rouge, des maisons et un clocher.
func _port(p: Vector2) -> void:
	draw_circle(p, 5.4 * k, Color.BLACK)
	_cercle(p, 4.6 * k, 1.6, ROUGE)
	draw_circle(p, 1.7 * k, ROUGE, true, -1.0, true)
	var o := p - Vector2(13.0, 3.0) * k
	draw_rect(Rect2(o - Vector2(9, 9) * k, Vector2(15, 12) * k), Color.BLACK)
	for l: PackedVector2Array in [PackedVector2Array([Vector2(-9, 2), Vector2(-9, -3), Vector2(-7, -5.5), Vector2(-5, -3)]),
			PackedVector2Array([Vector2(-5, 2), Vector2(-5, -4), Vector2(0, -4), Vector2(0, 2), Vector2(-5, 2)]),
			PackedVector2Array([Vector2(0, 2), Vector2(0, -8), Vector2(2.5, -14), Vector2(5, -8), Vector2(5, 2), Vector2(0, 2)]),
			PackedVector2Array([Vector2(2.5, -14), Vector2(2.5, -17)]), PackedVector2Array([Vector2(1.2, -15.8), Vector2(3.8, -15.8)])]:
		_courbe(Transform2D(0.0, Vector2(k, k), 0.0, o) * l)
	for j in 4:
		_trait(o + Vector2(-4.2 + j * 1.3, 1.4) * k, o + Vector2(-4.2 + j * 1.3, -3.4) * k, 0.7)
