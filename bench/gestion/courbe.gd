extends VBoxContainer
## Courbe de Gestion : une valeur par jour, l'objectif nommé, un repère par construction. Elle se
## trace d'elle-même la première fois ; un changement de période étire le temps au lieu de tout
## remplacer. Un seul réticule pour toutes les courbes : elles montrent toujours le même jour.

const Kit := preload("res://bench/ui/kit.gd")
const Ici := preload("res://bench/gestion/courbe.gd")
const Briques := preload("res://bench/gestion/briques.gd")
const Chiffres := preload("res://bench/gestion/chiffres.gd")


## Le jour montré par toutes les courbes, et celle que la souris ou le clavier tient.
class Reticule extends RefCounted:
	signal change
	var jour := -1
	var source: Control

	func viser(j: int, c: Control) -> void:
		if j == jour and c == source:
			return
		jour = j
		source = c
		change.emit()


static var reticule := Reticule.new()

var ch            # chiffres.gd
var d := {}
var trace: Trace
var _leg: HFlowContainer
var _noms: Array[Label] = []


func _init(chiffres) -> void:
	ch = chiffres
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", Briques.t(6))
	_leg = HFlowContainer.new()
	_leg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_leg.add_theme_constant_override("h_separation", Briques.t(18))
	add_child(_leg)
	trace = Trace.new(self)
	add_child(trace)


## d : {s: [{nom, v (dernier point : aujourd'hui), c}], f, per (jours), cible, ciblet, min, max, aire,
##      actes (services repérés), nu (simple silhouette, sans axe), h}.
func regler(n: Dictionary) -> void:
	var avant := d
	d = n
	var plusieurs: bool = d.s.size() > 1
	_leg.visible = plusieurs
	if plusieurs:
		if _noms.size() != d.s.size():
			Kit.vider(_leg)
			_noms.clear()
			for i in d.s.size():
				var r := Kit.rangee(Briques.t(7))
				r.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var c := ColorRect.new()
				c.color = d.s[i].get("c", Briques.SERIES[i])
				c.custom_minimum_size = Vector2(Briques.t(14), Briques.t(3))
				c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				c.mouse_filter = Control.MOUSE_FILTER_IGNORE
				r.add_child(c)
				_noms.append(Briques.etiquette(13.5, "", Kit.DOUX))
				r.add_child(_noms[-1])
				_leg.add_child(r)
		for i in d.s.size():
			_noms[i].text = "%s %s" % [d.s[i].nom, Chiffres.ecrire("ec" if d.f == "e" else d.f, d.s[i].v[-1])]
	trace.custom_minimum_size.y = Briques.t(d.get("h", 150))
	trace.focus_mode = Control.FOCUS_NONE if d.get("nu", false) else Control.FOCUS_ALL
	trace.mouse_filter = Control.MOUSE_FILTER_IGNORE if d.get("nu", false) else Control.MOUSE_FILTER_PASS
	trace.accessibility_name = "%s : évolution. Flèches gauche et droite pour lire chaque jour." % ", ".join(d.s.map(func(x): return x.nom))
	trace.viser(avant.is_empty())


class Trace extends Control:
	var c               # la courbe
	var _x0 := 0.0      # premier jour montré, et bornes des valeurs ; animés
	var _x1 := 1.0
	var _a := 0.0
	var _b := 1.0
	var _pas := 1.0
	var _k := 1.0       # part déjà tracée
	var _bulle: Briques.Bulle

	func _init(courbe) -> void:
		c = courbe
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		clip_contents = false
		mouse_exited.connect(func():
			if Ici.reticule.source == self:
				Ici.reticule.viser(-1, null))
		focus_exited.connect(func():
			if Ici.reticule.source == self:
				Ici.reticule.viser(-1, null))
		Ici.reticule.change.connect(_reticule_change)
		tree_exiting.connect(func():
			if Ici.reticule.source == self:
				Ici.reticule.viser(-1, null))

	func _jour() -> int:
		return int(c.ch.game._last_day)

	static func _pas_rond(e: float) -> float:
		var p := pow(10.0, floorf(log(maxf(e, 1e-6)) / log(10.0)))
		var m := e / p
		return (10.0 if m > 5.0 else (5.0 if m > 2.0 else (2.0 if m > 1.0 else 1.0))) * p

	## Nouvelles bornes ; premiere : la courbe se trace, sinon l'échelle glisse.
	func viser(premiere: bool) -> void:
		var d: Dictionary = c.d
		var j := _jour()
		var n := 1
		for s in d.s:
			n = maxi(n, s.v.size())
		var x0 := float(maxi(j - n + 1, j - int(d.get("per", 30))))
		var x1 := maxf(x0 + 6.0, float(j))
		var a := INF
		var b := -INF
		for s in d.s:
			var v: PackedFloat32Array = s.v
			for i in range(maxi(0, v.size() - 1 - (j - int(x0))), v.size()):
				a = minf(a, v[i])
				b = maxf(b, v[i])
		if d.get("cible") != null:
			a = minf(a, d.cible)
			b = maxf(b, d.cible)
		if d.has("min"):
			a = minf(a, d.min)
		if d.has("max"):
			b = maxf(b, d.max)
		var nu: bool = d.get("nu", false)
		if nu and b - a < absf(b) * 0.15:   # une petite variation ne doit pas ressembler à une montagne
			var m := (a + b) * 0.5
			var ec := maxf(absf(b) * 0.09, 0.5)
			a = minf(a, m - ec)
			b = maxf(b, m + ec)
		if b - a < 0.001:
			a -= 1.0
			b += 1.0
		if not nu:
			_pas = _pas_rond((b - a) / 3.0)
			if d.f in ["n", "p"]:
				_pas = maxf(1.0, _pas)
			a = floorf(a / _pas + 0.001) * _pas
			b = ceilf(b / _pas - 0.001) * _pas
		if premiere:
			_x0 = x0
			_x1 = x1
			_a = a
			_b = b
			if d.s[0].v.size() > 1:
				Briques.glisser(self, "fx_trace", func(k): _k = k; queue_redraw(), 1.1, Tween.TRANS_CUBIC)
		else:
			var de := [_x0, _x1, _a, _b]
			Briques.glisser(self, "fx_echelle", func(k):
				_x0 = lerpf(de[0], x0, k)
				_x1 = lerpf(de[1], x1, k)
				_a = lerpf(de[2], a, k)
				_b = lerpf(de[3], b, k)
				queue_redraw(), 0.6)
		queue_redraw()

	func _marges() -> Array:   # gauche, droite, haut, bas
		return [2.0, float(Briques.t(6)), float(Briques.t(5)), float(Briques.t(4))] if c.d.get("nu", false) \
			else [float(Briques.t(48)), float(Briques.t(12)), float(Briques.t(10)), float(Briques.t(24))]

	func _px(j: float) -> float:
		var m := _marges()
		return m[0] + (j - _x0) / maxf(0.001, _x1 - _x0) * (size.x - m[0] - m[1])

	func _py(v: float) -> float:
		var m := _marges()
		return m[2] + (1.0 - (v - _a) / maxf(0.001, _b - _a)) * (size.y - m[2] - m[3])

	func _draw() -> void:
		var d: Dictionary = c.d
		if d.is_empty() or size.x < 20.0:
			return
		var m := _marges()
		var nu: bool = d.get("nu", false)
		var ft := Kit.police("texte")
		var px := Briques.t(12.5)
		var j := _jour()
		var droite: float = size.x - m[1]
		if not nu:
			var v := ceilf(_a / _pas - 0.001) * _pas
			while v <= _b + _pas * 0.01:
				var y := _py(v)
				draw_line(Vector2(m[0], y), Vector2(droite, y), Color(Kit.LIMBE, 0.09), 1.0)
				var tx := Chiffres.court(v) if d.f in ["e", "em"] else Chiffres.nb(v) + ("\u00a0%" if d.f == "p" else "")
				draw_string(ft, Vector2(m[0] - Briques.t(8) - ft.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x, y + px * 0.36), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Kit.DISCRET)
				v += _pas
			var bas := size.y - Briques.t(5)
			draw_string(ft, Vector2(m[0], bas), c.ch.jour_court(maxi(0, int(ceilf(_x0)))), HORIZONTAL_ALIGNMENT_LEFT, -1, px, Kit.DISCRET)
			var fin := "aujourd'hui"
			var lf := ft.get_string_size(fin, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			if j - int(_x0) >= 2:
				draw_string(ft, Vector2(clampf(_px(j) - lf * 0.5, m[0], size.x - lf), bas), fin, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Kit.DISCRET)
		if d.get("cible") != null:
			var y := _py(d.cible)
			draw_dashed_line(Vector2(m[0], y), Vector2(droite, y), Color(Kit.LIMBE, 0.65), 1.5, 7.0)
			if not nu and d.get("ciblet", "") != "":
				var lt := ft.get_string_size(d.ciblet, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
				var yt := y - Briques.t(6) if y > px * 1.8 else y + px * 1.3
				draw_string(ft, Vector2(droite - lt, yt), d.ciblet, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Kit.LIMBE)
		var x_fin := lerpf(_px(_x0), _px(j), _k)
		if d.has("actes") and not nu:
			for a in c.ch.suivi.actes:
				if a[1] in d.actes and a[0] >= _x0 and _px(a[0]) <= x_fin + 1.0:
					var x := _px(a[0])
					var yb: float = size.y - m[3]
					draw_line(Vector2(x, m[2]), Vector2(x, yb), Color(Kit.IVOIRE, 0.16), 1.0)
					var r := float(Briques.t(4.5))
					draw_colored_polygon([Vector2(x, yb - r), Vector2(x + r, yb), Vector2(x, yb + r), Vector2(x - r, yb)], Kit.IVOIRE)
		for i in range(d.s.size() - 1, -1, -1):
			_ligne(d.s[i].v, d.s[i].get("c", Briques.SERIES[i]), d.get("aire", false), x_fin, j, m)
		if Ici.reticule.jour >= 0 and not nu:
			var jr := clampi(Ici.reticule.jour, int(ceilf(_x0)), j)
			var x := _px(jr)
			draw_line(Vector2(x, m[2]), Vector2(x, size.y - m[3]), Color(Kit.LIMBE, 0.55), 1.5)
			for i in d.s.size():
				var v: PackedFloat32Array = d.s[i].v
				var k := v.size() - 1 - (j - jr)
				if k >= 0:
					draw_circle(Vector2(x, _py(v[k])), Briques.t(6), Kit.CARTE, true, -1.0, true)
					draw_circle(Vector2(x, _py(v[k])), Briques.t(4), d.s[i].get("c", Briques.SERIES[i]), true, -1.0, true)
		if has_focus(true):
			draw_rect(Rect2(Vector2.ZERO, size), Color(Kit.LIMBE, 0.8), false, 2.0)

	func _ligne(v: PackedFloat32Array, coul: Color, aire: bool, x_fin: float, j: int, m: Array) -> void:
		var n := v.size()
		var pts := PackedVector2Array()
		var i := maxi(0, n - 1 - (j - int(floorf(_x0))))
		while i < n:
			var p := Vector2(_px(j - (n - 1 - i)), _py(v[i]))
			if p.x > x_fin:
				if not pts.is_empty():
					var q := pts[-1]
					pts.append(q.lerp(p, clampf((x_fin - q.x) / maxf(0.001, p.x - q.x), 0.0, 1.0)))
				break
			pts.append(p)
			i += 1
		if pts.is_empty():
			return
		if pts.size() == 1:   # un seul jour connu : un point
			draw_circle(pts[0], Briques.t(4), coul, true, -1.0, true)
			return
		var bas: float = size.y - m[3]
		if aire:
			var hc := Color(coul, 0.26)
			for k in pts.size() - 1:
				if pts[k + 1].x - pts[k].x > 0.05:
					draw_primitive([pts[k], pts[k + 1], Vector2(pts[k + 1].x, bas), Vector2(pts[k].x, bas)], [hc, hc, Color(coul, 0.02), Color(coul, 0.02)], [])
		draw_polyline(pts, coul, 2.0 * Briques.e, true)
		draw_circle(pts[-1], Briques.t(3.5), coul, true, -1.0, true)

	func _gui_input(ev: InputEvent) -> void:
		var j := _jour()
		if ev is InputEventMouseMotion:
			var m := _marges()
			var u: float = (ev.position.x - m[0]) / maxf(1.0, size.x - m[0] - m[1])
			Ici.reticule.viser(clampi(roundi(lerpf(_x0, _x1, u)), int(ceilf(_x0)), j), self)
		elif ev is InputEventKey and ev.pressed and ev.keycode in [KEY_LEFT, KEY_RIGHT]:
			accept_event()
			var de: int = Ici.reticule.jour if Ici.reticule.jour >= 0 else j
			Ici.reticule.viser(clampi(de + (1 if ev.keycode == KEY_RIGHT else -1), int(ceilf(_x0)), j), self)

	func _reticule_change() -> void:
		if not is_visible_in_tree() or c.d.get("nu", false):
			return
		queue_redraw()
		if Ici.reticule.source == self and Ici.reticule.jour >= 0:
			_dire(Ici.reticule.jour)
		elif _bulle:
			_bulle.visible = false

	## Bulle : le jour, la valeur de chaque courbe, ce qui a été construit ce jour-là.
	func _dire(jr: int) -> void:
		var d: Dictionary = c.d
		var j := _jour()
		if _bulle == null:
			_bulle = Briques.Bulle.new()
			add_child(_bulle)
		var l: Array[String] = [c.ch.jour_long(jr)]
		for s in d.s:
			var k: int = s.v.size() - 1 - (j - jr)
			l.append("%s : %s" % [s.nom, Chiffres.ecrire(d.f, s.v[k]) if k >= 0 else "pas encore suivi"])
		var faits := []
		for a in c.ch.suivi.actes:
			if a[0] == jr:
				faits.append(("%d × " % a[2] if a[2] > 1 else "") + str(c.ch.game.SVC[a[1]].name))
		if not faits.is_empty():
			l.append("Construit : " + ", ".join(faits))
		_bulle.dire("\n".join(l), get_global_transform() * Vector2(_px(jr), 0.0))
