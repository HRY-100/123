extends Control
## Carte en relief de la ville dans Gestion. Un seul maillage pour toute la ville ; les couleurs sont
## dans une petite image (un point par case), et un changement de calque passe de l'ancienne à la
## nouvelle en onde. Aucun calcul de la simulation : seulement ses valeurs du moment.

const Kit := preload("res://bench/ui/kit.gd")
const Briques := preload("res://bench/gestion/briques.gd")
const Chiffres := preload("res://bench/gestion/chiffres.gd")

const NON := Color("#f0693f")
const OUI := Color("#3d6ea8")
const SOL := Color("#1a2434")
const SOL_ZONE := Color("#202b3e")
const SOL_EAU := Color("#0c1b2f")
const SOL_RELIEF := Color("#232c3a")
const ROUTE := Color("#3a465c")
const MUET := Color("#2b3548")          # bâtiment sans avis sur ce calque
const HAUTEUR := 1.0 / 15.0             # hauteur du jeu → cases

## calque : [nom, légende [[mot, couleur], …], chiffre, vue de la ville (VIEWS, 0 : aucune), service mis en avant, rayon].
const CALQUES := {
	"moral": ["Satisfaction", [["Mécontents", Briques.DEUX_POLES[0]], ["Moyen", Briques.DEUX_POLES[1]], ["Contents", Briques.DEUX_POLES[2]]], "moral", 6, 0, 0],
	"elec": ["Électricité", [["Sans courant", NON], ["Alimenté", OUI]], "coupes", 1, 10, 0],
	"eau": ["Eau", [["Sans eau", NON], ["Alimenté", OUI]], "seau", 2, 11, 0],
	"dechets": ["Déchets", [["Pas ramassés", NON], ["Ramassés", OUI]], "sdechets", 12, 25, 0],
	"egouts": ["Eaux usées", [["Pas traitées", NON], ["Traitées", OUI]], "segouts", 13, 27, 0],
	"crime": ["Délinquance", [["Faible", Briques.CHAUD[0]], ["Forte", Briques.CHAUD[2]], ["Très forte", Briques.CHAUD[3]]], "crime", 7, 14, 12],
	"chomage": ["Chômage", [["Faible", Briques.CHAUD[0]], ["Fort", Briques.CHAUD[2]], ["Très fort", Briques.CHAUD[3]]], "chomage", 10, 0, 0],
	"entreprises": ["Entreprises", [["Caisse vide", Briques.DEUX_POLES[0]], ["Local vide", Briques.DEUX_POLES[1]], ["En bonne santé", Briques.DEUX_POLES[2]]], "difficulte", 0, 0, 0],
	"trajet": ["Trajet vers le travail", [["Court", Briques.CHAUD[0]], ["Long", Briques.CHAUD[2]], ["Très long", Briques.CHAUD[3]]], "trajet", 9, 0, 0],
	"pollution": ["Pollution", [["Air propre", Briques.CHAUD[0]], ["Pollué", Briques.CHAUD[2]], ["Très pollué", Briques.CHAUD[3]]], "pollution", 4, 0, 0],
	"sante": ["Cliniques", [["Trop loin", Briques.PORTEE[0]], ["Moyen", Briques.PORTEE[1]], ["Bien servi", Briques.PORTEE[2]]], "cov0", 3, 12, 10],
	"ecole": ["Écoles", [["Trop loin", Briques.PORTEE[0]], ["Moyen", Briques.PORTEE[1]], ["Bien servi", Briques.PORTEE[2]]], "cov1", 8, 13, 10],
	"police": ["Police", [["Trop loin", Briques.PORTEE[0]], ["Moyen", Briques.PORTEE[1]], ["Bien servi", Briques.PORTEE[2]]], "cov2", 3, 14, 12],
	"pompiers": ["Pompiers", [["Trop loin", Briques.PORTEE[0]], ["Moyen", Briques.PORTEE[1]], ["Bien servi", Briques.PORTEE[2]]], "cov3", 3, 15, 12],
	"bus": ["Bus", [["Trop loin", Briques.PORTEE[0]], ["Moyen", Briques.PORTEE[1]], ["Bien servi", Briques.PORTEE[2]]], "cov5", 9, 21, 0],
}
const COURT := ["moral", "elec", "eau", "dechets", "crime", "chomage"]
const RESEAUX := {"elec": "power", "eau": "water", "dechets": "waste", "egouts": "sewer"}
const PORTEES := {"sante": 0, "ecole": 1, "police": 2, "pompiers": 3, "bus": 5}

const OMBRE := "
shader_type canvas_item;
uniform sampler2D avant : filter_nearest;
uniform sampler2D apres : filter_nearest;
uniform vec2 cases = vec2(64.0, 65.0);
uniform vec2 centre = vec2(32.0);
uniform float etendue = 45.0;
uniform float onde = 1.0;
varying vec4 teinte;
void vertex() { teinte = COLOR; }
void fragment() {
	float r = distance(UV * cases, centre) / etendue;
	float u = clamp((onde * 1.6 - r * 0.9) / 0.7, 0.0, 1.0);
	vec3 c = mix(texture(avant, UV).rgb, texture(apres, UV).rgb, onde >= 1.0 ? 1.0 : u);
	float front = onde >= 1.0 ? 0.0 : smoothstep(0.0, 0.5, u) * smoothstep(1.0, 0.5, u);
	COLOR = vec4(c * teinte.rgb + vec3(0.10, 0.14, 0.17) * front * teinte.a, 1.0);
}
"

## Maillage partagé par toutes les cartes tant que la ville n'a pas changé.
static var _cle := ""
static var _mesh: ArrayMesh
static var _boites := PackedFloat32Array()   # par bâtiment, du fond vers l'avant : x0, z0, x1, z1, h
static var _ids := PackedInt32Array()
static var _cadre := Rect2(0, 0, 1, 1)
static var _milieu := Vector2(32, 32)

var ch                      # chiffres.gd
var calque := ""
var libre := false          # grande carte : molette, glisser, quartiers nommés
var zoom := 1.0
var _dec := Vector2.ZERO    # décalage de la caméra, en cases
var _ville: MeshInstance2D
var _dessus: Control
var _mat: ShaderMaterial
var _tex: ImageTexture
var _sur := -1              # bâtiment sous la souris
var _maj := ""
var _bulle: Briques.Bulle
var _glisse := false
var _bouge := 0.0


func _init(chiffres, grande := false) -> void:
	ch = chiffres
	libre = grande
	clip_contents = true
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP if grande else Control.MOUSE_FILTER_PASS
	_mat = ShaderMaterial.new()
	_mat.shader = Shader.new()
	_mat.shader.code = OMBRE
	_ville = MeshInstance2D.new()
	_ville.material = _mat
	add_child(_ville)
	_dessus = Control.new()
	_dessus.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dessus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dessus.draw.connect(_dessiner_dessus)
	add_child(_dessus)
	_bulle = Briques.Bulle.new()
	add_child(_bulle)
	resized.connect(_cadrer)
	mouse_exited.connect(func():
		_sur = -1
		_bulle.visible = false
		_dessus.queue_redraw())


## d : {calque}.
func regler(d: Dictionary) -> void:
	var g = ch.game
	var cle := "%d|%d|%d|%d|%d" % [g._map_seed, g.N, g._last_day, g._bld.size(), ch.passe.chantiers]
	if cle != _cle or _mesh == null:
		_cle = cle
		_batir(g)
	if _ville.mesh != _mesh:
		_ville.mesh = _mesh
		_cadrer()
	var maj := "%s|%s|%.2f" % [d.calque, cle, g._time]
	if maj == _maj:
		return
	_maj = maj
	var change: bool = calque != "" and d.calque != calque
	calque = d.calque
	var im := _colorer(g)
	var avant := _tex
	_tex = ImageTexture.create_from_image(im)
	_mat.set_shader_parameter("cases", Vector2(g.N, g.N + 1))
	_mat.set_shader_parameter("centre", _milieu)
	_mat.set_shader_parameter("etendue", maxf(12.0, _cadre.size.x * 0.5))
	_mat.set_shader_parameter("avant", avant if avant else _tex)
	_mat.set_shader_parameter("apres", _tex)
	if change:
		Briques.glisser(self, "fx_onde", func(k): _mat.set_shader_parameter("onde", k), 0.95, Tween.TRANS_SINE)
	else:
		_mat.set_shader_parameter("onde", 1.0)
	_dessus.queue_redraw()


# --- Maillage -----------------------------------------------------------------------------

static func _p(x: float, z: float, h := 0.0) -> Vector2:
	return Vector2(x - z, (x + z) * 0.5 - h)


static func _batir(g) -> void:
	var N: int = g.N
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()
	var cs := PackedColorArray()
	var blanc := Vector2(0.5 / N, (N + 0.5) / (N + 1))
	for z in N:
		var d := 0
		var avant := Color(0, 0, 0, 0)
		for x in N + 1:
			var c := Color(0, 0, 0, 0)
			if x < N:
				var i := z * N + x
				c = ROUTE if g._road[i] != 0 else (SOL_EAU if g._terrain[i] == g.T_WATER else (SOL_RELIEF if g._terrain[i] == g.T_HILL else (SOL_ZONE if g._zone[i] != 0 else SOL)))
			if c != avant:
				if avant.a > 0.0:
					pts.append_array([_p(d, z), _p(x, z), _p(x, z + 1.03), _p(d, z + 1.03)])
					for k in 4:
						uv.append(blanc)
						cs.append(Color(avant, 0.0))   # alpha 0 : pas d'éclat de l'onde sur le sol
				d = x
				avant = c
	var ordre := []
	for id in g._bld:
		var b: Dictionary = g._bld[id]
		ordre.append([b.x + b.w * 0.5 + b.z + b.d * 0.5, id])
	ordre.sort()
	var n0 := pts.size()
	var n := ordre.size()
	pts.resize(n0 + n * 12)
	uv.resize(n0 + n * 12)
	cs.resize(n0 + n * 12)
	_boites.resize(n * 5)
	_ids.resize(n)
	var bas := Color(0.7, 0.7, 0.7)
	var cote := Color(0.5, 0.5, 0.5)
	var c0 := Vector2(1e9, 1e9)
	var c1 := Vector2(-1e9, -1e9)
	var somme := Vector2.ZERO
	for k in n:
		var b: Dictionary = g._bld[ordre[k][1]]
		var h := maxf(0.35, float(b.h) * HAUTEUR) * (0.8 if int(b.kind) >= 10 else 1.0)
		if float(b.get("build", 0.0)) > 0.0:
			h = 0.3
		var x0 := float(b.x) + 0.1
		var z0 := float(b.z) + 0.1
		var x1 := float(b.x + b.w) - 0.1
		var z1 := float(b.z + b.d) - 0.1
		_ids[k] = ordre[k][1]
		var q := k * 5
		_boites[q] = x0
		_boites[q + 1] = z0
		_boites[q + 2] = x1
		_boites[q + 3] = z1
		_boites[q + 4] = h
		var A := _p(x0, z0, h)
		var B := _p(x1, z0, h)
		var C := _p(x1, z1, h)
		var D := _p(x0, z1, h)
		var Cb := _p(x1, z1)
		var Bb := _p(x1, z0)
		var Db := _p(x0, z1)
		var i := n0 + k * 12
		pts[i] = D
		pts[i + 1] = C
		pts[i + 2] = Cb
		pts[i + 3] = Db
		pts[i + 4] = C
		pts[i + 5] = B
		pts[i + 6] = Bb
		pts[i + 7] = Cb
		pts[i + 8] = A
		pts[i + 9] = B
		pts[i + 10] = C
		pts[i + 11] = D
		var u := Vector2((b.x + 0.5) / N, (b.z + 0.5) / (N + 1))
		for j in 12:
			uv[i + j] = u
			cs[i + j] = bas if j < 4 else (cote if j < 8 else Color.WHITE)
		c0 = c0.min(Vector2(D.x, A.y))
		c1 = c1.max(Vector2(B.x, Cb.y))
		somme += Vector2(x0, z0)
	if n < 3:   # ville vide ou presque : toute la carte
		c0 = Vector2(-N, 0)
		c1 = Vector2(N, N)
		somme = Vector2(N, N) * 0.5 * maxf(n, 1.0)
	_milieu = somme / maxf(n, 1.0)
	_cadre = Rect2(c0 - Vector2(1.5, 1.0), c1 - c0 + Vector2(3.0, 2.5))
	var idx := PackedInt32Array()
	@warning_ignore("integer_division")
	var quads := pts.size() / 4
	idx.resize(quads * 6)
	for k in quads:
		var i := k * 6
		var v := k * 4
		idx[i] = v
		idx[i + 1] = v + 1
		idx[i + 2] = v + 2
		idx[i + 3] = v
		idx[i + 4] = v + 2
		idx[i + 5] = v + 3
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = pts
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_COLOR] = cs
	a[Mesh.ARRAY_INDEX] = idx
	_mesh = ArrayMesh.new()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)


## Une couleur par bâtiment, posée sur la case de son coin ; la dernière ligne, blanche, sert au sol.
func _colorer(g) -> Image:
	var N: int = g.N
	var im := Image.create_empty(N, N + 1, false, Image.FORMAT_RGB8)
	im.fill_rect(Rect2i(0, N, N, 1), Color.WHITE)
	for id in g._bld:
		var b: Dictionary = g._bld[id]
		im.set_pixel(b.x, b.z, _couleur(g, b, N))
	return im


func _couleur(g, b: Dictionary, N: int) -> Color:
	var k := int(b.kind)
	if k >= 10:
		var phare: int = CALQUES[calque][4]
		return Kit.LIMBE if k == phare else Kit.IVOIRE.lerp(MUET, 0.62 if phare > 0 else 0.35)
	var i: int = int(b.z) * N + int(b.x)
	if RESEAUX.has(calque):
		return OUI if bool(b.get(RESEAUX[calque], true)) or (calque == "elec" and k == 5) else NON
	if PORTEES.has(calque):
		return Briques.rampe(Briques.PORTEE, g._cov[int(PORTEES[calque]) * N * N + i] / 0.7) if k == 1 else MUET
	match calque:
		"moral": return Briques.rampe(Briques.DEUX_POLES, float(b.sat) / 0.8)
		"crime": return Briques.rampe(Briques.CHAUD, g._crime[i])
		"pollution": return Briques.rampe(Briques.CHAUD, g._pollution[i] * 1.4)
		"chomage": return Briques.rampe(Briques.CHAUD, float(b.get("unemp", 0.0)) / 0.7) if k == 1 else MUET
		"trajet": return Briques.rampe(Briques.CHAUD, float(b.get("commute", 0.0)) / 45.0) if k == 1 else MUET
		"entreprises":
			if k == 1:
				return MUET
			return Briques.DEUX_POLES[1] if int(b.get("firm", 0)) <= 0 else (Briques.DEUX_POLES[0] if float(b.get("ec", 0.0)) < 0.0 else Briques.DEUX_POLES[2])
	return MUET


## Ce que la bulle dit d'un bâtiment sur ce calque.
func _dire(g, b: Dictionary) -> String:
	var N: int = g.N
	var i: int = int(b.z) * N + int(b.x)
	var k := int(b.kind)
	var l := "%s, quartier %s" % [ch.gestion._b_label(b), g._quarter_name((int(b.z) >> 3) * int(N / 8.0) + (int(b.x) >> 3))]
	if k < 10:
		l += "\nSatisfaction : %d %%" % roundi(float(b.sat) * 100.0)
		if RESEAUX.has(calque):
			var ok := bool(b.get(RESEAUX[calque], true))
			l += "\n%s : %s" % [CALQUES[calque][0], "oui" if ok else "non"]
		elif PORTEES.has(calque) and k == 1:
			l += "\nCouverture : %d %%" % roundi(g._cov[int(PORTEES[calque]) * N * N + i] * 100.0)
		else:
			match calque:
				"crime": l += "\nDélinquance : %d %%" % roundi(g._crime[i] * 100.0)
				"pollution": l += "\nPollution : %d %%" % roundi(minf(g._pollution[i], 1.0) * 100.0)
				"chomage": l += "\nChômage : %d %%" % roundi(float(b.get("unemp", 0.0)) * 100.0) if k == 1 else ""
				"trajet": l += "\nTrajet : %d min" % roundi(float(b.get("commute", 0.0))) if k == 1 else ""
	return l + "\nCliquez pour ouvrir sa fiche"


# --- Caméra -------------------------------------------------------------------------------

func _echelle() -> float:
	return minf(size.x / _cadre.size.x, size.y / _cadre.size.y) * zoom


func _cadrer() -> void:
	if size.x < 10.0:
		return
	var s := _echelle()
	_ville.scale = Vector2(s, s)
	_ville.position = size * 0.5 - (_cadre.get_center() + _dec) * s
	_dessus.queue_redraw()


func zoomer(f: float, p := size * 0.5) -> void:
	var avant := _echelle()
	zoom = clampf(zoom * f, 1.0, 7.0)
	_dec += (p - size * 0.5) * (1.0 / avant - 1.0 / _echelle())
	_borner()


func _borner() -> void:
	var m := _cadre.size * 0.5 * (1.0 - 1.0 / zoom)
	_dec = _dec.clamp(-m, m)
	_cadrer()


func _trouver(p: Vector2) -> int:
	var q := (p - _ville.position) / _ville.scale.x   # en cases du plan
	for k in range(_ids.size() - 1, -1, -1):
		var i := k * 5
		var x0 := _boites[i]
		var z0 := _boites[i + 1]
		var x1 := _boites[i + 2]
		var z1 := _boites[i + 3]
		if q.x < x0 - z1 or q.x > x1 - z0:
			continue
		var h := _boites[i + 4]
		if q.y > (x1 + z1) * 0.5 or q.y < (x0 + z0) * 0.5 - h:
			continue
		# hexagone : sous le toit et au-dessus du sol, à cette abscisse
		var bas := minf(x1 + z1, minf(2.0 * x1 - q.x, 2.0 * z1 + q.x)) * 0.5
		var haut := maxf(x0 + z0, maxf(2.0 * x0 - q.x, 2.0 * z0 + q.x)) * 0.5 - h
		if q.y <= bas and q.y >= haut:
			return k
	return -1


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		if _glisse and libre:
			_bouge += ev.relative.length()
			if _bouge > 6.0:
				_dec -= ev.relative / _echelle()
				_bulle.visible = false
				_borner()
			return
		var k := _trouver(ev.position)
		if k != _sur:
			_sur = k
			mouse_default_cursor_shape = Control.CURSOR_ARROW if k < 0 else Control.CURSOR_POINTING_HAND
			_dessus.queue_redraw()
		var g = ch.game
		_bulle.dire(_dire(g, g._bld[_ids[k]]) if k >= 0 and g._bld.has(_ids[k]) else "", ev.global_position)
	elif ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				_glisse = true
				_bouge = 0.0
			else:
				_glisse = false
				var k := _trouver(ev.position)
				if _bouge <= 6.0 and k >= 0:
					accept_event()
					ch.gestion._open_building(_ids[k])
		elif libre and ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			accept_event()
			zoomer(1.18 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.18, ev.position)
	elif ev is InputEventMagnifyGesture and libre:
		zoomer(ev.factor, ev.position)


# --- Par-dessus : portée des services, bâtiment visé, quartiers, légende -------------------

func _ecran(x: float, z: float, h := 0.0) -> Vector2:
	return _p(x, z, h) * _ville.scale.x + _ville.position


func _dessiner_dessus() -> void:
	if calque == "" or size.x < 10.0:
		return
	var g = ch.game
	var c: Array = CALQUES[calque]
	var s := _ville.scale.x
	if c[5] > 0:
		for id in g._bld:
			var b: Dictionary = g._bld[id]
			if int(b.kind) == c[4]:
				var o := _ecran(b.x + b.w * 0.5, b.z + b.d * 0.5)
				var pts := PackedVector2Array()
				for i in 49:
					pts.append(o + Vector2(cos(TAU * i / 48.0) * 1.414, sin(TAU * i / 48.0) * 0.707) * float(c[5]) * s)
				_dessus.draw_colored_polygon(pts.slice(0, 48), Color(Kit.LIMBE, 0.05))
				_dessus.draw_polyline(pts, Color(Kit.LIMBE, 0.4), 1.5, true)
	if _sur >= 0 and _sur < _ids.size():
		var i := _sur * 5
		var x0 := _boites[i]
		var z0 := _boites[i + 1]
		var x1 := _boites[i + 2]
		var z1 := _boites[i + 3]
		var h := _boites[i + 4]
		_dessus.draw_polyline([_ecran(x0, z0, h), _ecran(x1, z0, h), _ecran(x1, z0), _ecran(x1, z1), _ecran(x0, z1), _ecran(x0, z1, h), _ecran(x0, z0, h)], Kit.LIMBE, 2.5, true)
	var px := Briques.t(13)
	var ft := Kit.police("fort")
	if libre and s * 8.0 > 60.0:
		var qn := int(g.N / 8.0)
		for q in ch.passe.quartier.size():
			if ch.passe.quartier[q] > 0:
				var o := _ecran(q % qn * 8 + 4, int(q / float(qn)) * 8 + 4)
				var nom: String = g._quarter_name(q)
				var l := ft.get_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
				_dessus.draw_style_box(Briques.Ligne._boite(Color(Kit.FOND, 0.8)), Rect2(o.x - l * 0.5 - 8.0, o.y - px * 0.75, l + 16.0, px * 1.5))
				_dessus.draw_string(ft, Vector2(o.x - l * 0.5, o.y + px * 0.36), nom, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Kit.TEXTE)
	var leg: Array = c[1]
	var x := float(Briques.t(6))
	var y := size.y - Briques.t(12)
	var f := Kit.police("texte")
	for l in leg:
		var cote := float(Briques.t(11))
		_dessus.draw_style_box(Briques.Ligne._boite(l[1]), Rect2(x, y - cote * 0.5, cote, cote))
		x += cote + Briques.t(6)
		var lt := f.get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		for dx in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			_dessus.draw_string(f, Vector2(x, y + px * 0.36) + dx, l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, px, Kit.CARTE)
		_dessus.draw_string(f, Vector2(x, y + px * 0.36), l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, px, Kit.TEXTE)
		x += lt + Briques.t(16)
