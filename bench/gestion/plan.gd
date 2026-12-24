extends "res://bench/gestion/relief.gd"
## Plan de la ville dans Gestion. Un seul maillage pour toute la ville ; les couleurs sont dans une
## petite image (un point par case), et un changement d'information passe de l'ancienne à la nouvelle
## en onde. Aucun calcul de la simulation : seulement ses valeurs du moment, ou, pour un jour passé,
## celles que la mémoire des quartiers a gardées.

const NON := Color("#f0693f")
const OUI := Color("#3d6ea8")
const HAUTEUR := 1.0 / 15.0             # hauteur du jeu → cases

## information : [nom, légende [[mot, couleur], …], chiffre, vue de la ville (VIEWS, 0 : aucune), service mis en avant, rayon,
## icône, sens (« compte » : bâtiments touchés ; « haut » : plus haut = pire ; « bas » : plus bas = pire), un quartier va mal à partir de…].
const CALQUES := {
	"moral": ["Satisfaction", [["Mécontents", Briques.DEUX_POLES[0]], ["Moyen", Briques.DEUX_POLES[1]], ["Contents", Briques.DEUX_POLES[2]]], "moral", 6, 0, 0, "moral", "bas", 35.0],
	"effort": ["Poids du loyer", [["Léger", Briques.CHAUD[0]], ["Lourd", Briques.CHAUD[2]], ["Trop lourd", Briques.CHAUD[3]]], "effort", 0, 0, 0, "home", "haut", 33.0],
	"elec": ["Électricité", [["Sans courant", NON], ["Alimenté", OUI]], "coupes", 1, 10, 0, "elec", "compte", 1.0],
	"eau": ["Eau", [["Sans eau", NON], ["Alimenté", OUI]], "seau", 2, 11, 0, "eau", "compte", 1.0],
	"dechets": ["Déchets", [["Pas ramassés", NON], ["Ramassés", OUI]], "sdechets", 12, 25, 0, "trash", "compte", 1.0],
	"egouts": ["Eaux usées", [["Pas traitées", NON], ["Traitées", OUI]], "segouts", 13, 27, 0, "vagues", "compte", 1.0],
	"crime": ["Délinquance", [["Faible", Briques.CHAUD[0]], ["Forte", Briques.CHAUD[2]], ["Très forte", Briques.CHAUD[3]]], "crime", 7, 14, 12, "alert", "haut", 40.0],
	"police": ["Police", [["Trop loin", Briques.PORTEE[0]], ["Moyen", Briques.PORTEE[1]], ["Bien servi", Briques.PORTEE[2]]], "cov2", 3, 14, 12, "service", "bas", 20.0],
	"pompiers": ["Pompiers", [["Trop loin", Briques.PORTEE[0]], ["Moyen", Briques.PORTEE[1]], ["Bien servi", Briques.PORTEE[2]]], "cov3", 3, 15, 12, "feu", "bas", 20.0],
	"sante": ["Cliniques", [["Trop loin", Briques.PORTEE[0]], ["Moyen", Briques.PORTEE[1]], ["Bien servi", Briques.PORTEE[2]]], "cov0", 3, 12, 10, "sante", "bas", 20.0],
	"pollution": ["Pollution", [["Air propre", Briques.CHAUD[0]], ["Pollué", Briques.CHAUD[2]], ["Très pollué", Briques.CHAUD[3]]], "pollution", 4, 0, 0, "factory", "haut", 40.0],
	"ecole": ["Écoles", [["Trop loin", Briques.PORTEE[0]], ["Moyen", Briques.PORTEE[1]], ["Bien servi", Briques.PORTEE[2]]], "cov1", 8, 13, 10, "ecole", "bas", 20.0],
	"chomage": ["Chômage", [["Faible", Briques.CHAUD[0]], ["Fort", Briques.CHAUD[2]], ["Très fort", Briques.CHAUD[3]]], "chomage", 10, 0, 0, "travail", "haut", 12.0],
	"entreprises": ["Entreprises", [["Caisse vide", Briques.DEUX_POLES[0]], ["Local vide", Briques.DEUX_POLES[1]], ["En bonne santé", Briques.DEUX_POLES[2]]], "difficulte", 0, 0, 0, "office", "haut", 25.0],
	"trajet": ["Trajet vers le travail", [["Court", Briques.CHAUD[0]], ["Long", Briques.CHAUD[2]], ["Très long", Briques.CHAUD[3]]], "trajet", 9, 0, 0, "walk", "haut", 40.0],
	"bus": ["Bus", [["Trop loin", Briques.PORTEE[0]], ["Moyen", Briques.PORTEE[1]], ["Bien servi", Briques.PORTEE[2]]], "cov5", 9, 21, 0, "bus", "bas", 20.0],
}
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
	vec4 t = mix(texture(avant, UV), texture(apres, UV), onde >= 1.0 ? 1.0 : u);   // t.a : 0 pour un bâtiment pas encore bâti
	float front = onde >= 1.0 ? 0.0 : smoothstep(0.0, 0.5, u) * smoothstep(1.0, 0.5, u);
	COLOR = vec4(t.rgb * teinte.rgb + vec3(0.10, 0.14, 0.17) * front * teinte.a, t.a);
}
"

## Maillage partagé par toutes les cartes tant que la ville n'a pas changé.
static var _cle := ""
static var _mesh: ArrayMesh
static var _boites := PackedFloat32Array()   # par bâtiment, du fond vers l'avant : x0, z0, x1, z1, h
static var _ids := PackedInt32Array()
static var _tout := Rect2(0, 0, 1, 1)
static var _milieu := Vector2(32, 32)

var ch                      # chiffres.gd
var calque := ""
var efforts := {}           # logement → part du revenu qui part dans le loyer (%)
var _mat: ShaderMaterial
var _tex: ImageTexture
var _maj := ""


func _init(chiffres) -> void:
	ch = chiffres
	_mat = ShaderMaterial.new()
	_mat.shader = Shader.new()
	_mat.shader.code = OMBRE
	var ville := MeshInstance2D.new()
	ville.material = _mat
	super(ville)


## d : {calque, quartier, objet (bâtiment)} et, pour un jour passé, {valeurs, bati (par quartier), debout (Callable)}.
func regler(d: Dictionary) -> void:
	var g = ch.game
	par_cote = int(g.N / float(g.Q_SIZE))
	quartier = d.quartier
	libre = not d.has("valeurs")
	var cle := "%d|%d|%d|%d|%d|%d" % [g._map_seed, g.N, g._last_day, g._bld.size(), ch.passe.chantiers, Kit.age]
	if cle != _cle or _mesh == null:
		_cle = cle
		_batir(g)
	if _fond.mesh != _mesh:
		_fond.mesh = _mesh
		_cadre = _tout
		_cadrer()
	objet = _ids.find(d.objet) if d.objet >= 0 else -1
	_dessus.queue_redraw()
	var maj := "%s|%s|%.2f|%s" % [d.calque, cle, g._time, d.get("jour", "")]
	if maj == _maj:
		return
	_maj = maj
	var change: bool = calque != "" and d.calque != calque
	calque = d.calque
	efforts = par_logement(g) if calque == "effort" and libre else {}
	var im := _colorer(g, d)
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


# --- Ce que vaut une information ----------------------------------------------------------

## Pour un bâtiment, dans l'unité affichée (réseaux : 1 s'il n'est pas servi) ; NAN s'il n'est pas concerné.
func mesure(id: int, b: Dictionary) -> float:
	var g = ch.game
	var k := int(b.kind)
	var i: int = int(b.z) * g.N + int(b.x)
	if k >= 10:
		return NAN
	if RESEAUX.has(calque):
		return 0.0 if bool(b.get(RESEAUX[calque], true)) or (calque == "elec" and k == 5) else 1.0
	if PORTEES.has(calque):
		return g._cov[int(PORTEES[calque]) * g.N * g.N + i] * 100.0 if k == 1 else NAN
	match calque:
		"moral": return float(b.sat) * 100.0
		"effort": return efforts.get(id, NAN)
		"crime": return g._crime[i] * 100.0
		"pollution": return minf(g._pollution[i], 1.0) * 100.0
		"chomage": return float(b.get("unemp", 0.0)) * 100.0 if k == 1 else NAN
		"trajet": return float(b.get("commute", 0.0)) if k == 1 else NAN
		"entreprises": return NAN if k == 1 or int(b.get("firm", 0)) <= 0 else (100.0 if float(b.get("ec", 0.0)) < 0.0 else 0.0)
	return NAN


## Couleur d'une valeur. Réseaux : v est la part des bâtiments pas servis (0 à 1).
static func teinte(k: String, v: float) -> Color:
	if RESEAUX.has(k):
		return OUI.lerp(NON, v)
	if PORTEES.has(k):
		return Briques.rampe(Briques.PORTEE, v / 70.0)
	match k:
		"moral": return Briques.rampe(Briques.DEUX_POLES, v / 80.0)
		"entreprises": return Briques.rampe(Briques.DEUX_POLES, 1.0 - v / 100.0)
	return Briques.rampe(Briques.CHAUD, v / float({"crime": 100.0, "pollution": 71.0, "chomage": 70.0, "trajet": 45.0, "effort": 60.0}[k]))


## Logement → part du revenu de ses ménages qui part dans le loyer (%).
static func par_logement(g) -> Dictionary:
	var o := {}
	if g._citizens == null:
		return o
	var hh = g._citizens.hh
	var paye := {}
	var gagne := {}
	for h in hh.n:
		var id: int = hh.home[h]
		if id >= 0:
			paye[id] = float(paye.get(id, 0.0)) + hh.rent[h] * hh.weight[h]
			gagne[id] = float(gagne.get(id, 0.0)) + hh.income[h] * hh.weight[h]
	for id in paye:
		if gagne[id] > 0.0:
			o[id] = minf(paye[id] / gagne[id] * 100.0, 100.0)
	return o


## Toutes les informations, une valeur par quartier (NAN : rien à dire), en un tour des bâtiments ;
## « bati » : leur nombre. Réseaux : bâtiments pas servis.
static func par_quartier(g, loyers: Dictionary) -> Dictionary:
	var N: int = g.N
	var nn := N * N
	var qn := N >> 3
	var nq := qn * qn
	var cov: PackedFloat32Array = g._cov
	var t := []
	for i in 21:
		var a := PackedFloat32Array()
		a.resize(nq)
		t.append(a)
	var actifs: PackedFloat32Array = t[0]   # finis, hors services : ceux dont on fait les moyennes
	var logs: PackedFloat32Array = t[1]
	var firmes: PackedFloat32Array = t[2]
	var payeurs: PackedFloat32Array = t[3]
	var moral: PackedFloat32Array = t[4]
	var effort: PackedFloat32Array = t[5]
	var elec: PackedFloat32Array = t[6]
	var eau: PackedFloat32Array = t[7]
	var dechets: PackedFloat32Array = t[8]
	var egouts: PackedFloat32Array = t[9]
	var crime: PackedFloat32Array = t[10]
	var pollution: PackedFloat32Array = t[11]
	var chomage: PackedFloat32Array = t[12]
	var trajet: PackedFloat32Array = t[13]
	var mal: PackedFloat32Array = t[14]
	var c0: PackedFloat32Array = t[15]
	var c1: PackedFloat32Array = t[16]
	var c2: PackedFloat32Array = t[17]
	var c3: PackedFloat32Array = t[18]
	var c5: PackedFloat32Array = t[19]
	var bati: PackedFloat32Array = t[20]
	for id in g._bld:
		var b: Dictionary = g._bld[id]
		var k: int = b.kind
		var x: int = b.x
		var z: int = b.z
		var q := (z >> 3) * qn + (x >> 3)
		bati[q] += 1.0
		if k >= 10 or float(b.get("build", 0.0)) > 0.0:
			continue
		var i := z * N + x
		actifs[q] += 1.0
		if not b.power and k != 5:
			elec[q] += 1.0
		if not b.water:
			eau[q] += 1.0
		if not b.get("waste", true):
			dechets[q] += 1.0
		if not b.get("sewer", true):
			egouts[q] += 1.0
		crime[q] += g._crime[i]
		pollution[q] += minf(g._pollution[i], 1.0)
		if k == 1:
			logs[q] += 1.0
			moral[q] += b.sat
			chomage[q] += b.get("unemp", 0.0)
			trajet[q] += b.get("commute", 0.0)
			c0[q] += cov[i]
			c1[q] += cov[nn + i]
			c2[q] += cov[2 * nn + i]
			c3[q] += cov[3 * nn + i]
			c5[q] += cov[5 * nn + i]
			if loyers.has(id):
				payeurs[q] += 1.0
				effort[q] += loyers[id]
		elif int(b.get("firm", 0)) > 0:
			firmes[q] += 1.0
			if float(b.get("ec", 0.0)) < 0.0:
				mal[q] += 1.0
	for q in nq:
		var n := actifs[q]
		for a in [elec, eau, dechets, egouts]:
			if n == 0.0:
				a[q] = NAN
		crime[q] = crime[q] / n * 100.0 if n > 0.0 else NAN
		pollution[q] = pollution[q] / n * 100.0 if n > 0.0 else NAN
		mal[q] = mal[q] / firmes[q] * 100.0 if firmes[q] > 0.0 else NAN
		effort[q] = effort[q] / payeurs[q] if payeurs[q] > 0.0 else NAN
		var l := logs[q]
		trajet[q] = trajet[q] / l if l > 0.0 else NAN
		for a in [moral, chomage, c0, c1, c2, c3, c5]:
			a[q] = a[q] / l * 100.0 if l > 0.0 else NAN
	return {"bati": bati, "moral": moral, "effort": effort, "elec": elec, "eau": eau, "dechets": dechets, "egouts": egouts, "crime": crime, "police": c2, "pompiers": c3,
		"sante": c0, "pollution": pollution, "ecole": c1, "chomage": chomage, "entreprises": mal, "trajet": trajet, "bus": c5}


# --- Maillage -----------------------------------------------------------------------------

static func _batir(g) -> void:
	var N: int = g.N
	# Le sol prend les couleurs de l'âge.
	var sol := Kit.FOND.lerp(Kit.TEXTE, 0.07)
	var sol_zone := Kit.FOND.lerp(Kit.TEXTE, 0.105)
	var sol_relief := Kit.FOND.lerp(Kit.TEXTE, 0.13)
	var sol_eau := Kit.FOND.lerp(Color("#1f5f9c"), 0.3)
	var route := Kit.FOND.lerp(Kit.TEXTE, 0.24)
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
				c = route if g._road[i] != 0 else (sol_eau if g._terrain[i] == g.T_WATER else (sol_relief if g._terrain[i] == g.T_HILL else (sol_zone if g._zone[i] != 0 else sol)))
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
	_tout = Rect2(c0 - Vector2(1.5, 1.0), c1 - c0 + Vector2(3.0, 2.5))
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
## Un jour passé : la couleur de son quartier ce jour-là, et rien là où il n'était pas encore bâti.
func _colorer(g, d: Dictionary) -> Image:
	var N: int = g.N
	var im := Image.create_empty(N, N + 1, false, Image.FORMAT_RGBA8)
	im.fill_rect(Rect2i(0, N, N, 1), Color.WHITE)
	var phare: int = CALQUES[calque][4]
	var muet := Kit.FOND.lerp(Kit.TEXTE, 0.17)            # bâtiment sans avis sur cette information
	var service := Kit.TEXTE.lerp(muet, 0.62 if phare > 0 else 0.35)
	for id in g._bld:
		var b: Dictionary = g._bld[id]
		var c := muet
		if int(b.kind) >= 10:
			c = Kit.IVOIRE if int(b.kind) == phare else service
		elif libre:
			var v := mesure(id, b)
			if not is_nan(v):
				c = teinte(calque, v)
			elif calque == "entreprises" and int(b.kind) != 1:
				c = Briques.DEUX_POLES[1]
		else:
			var q := (int(b.z) >> 3) * par_cote + (int(b.x) >> 3)
			var v: float = d.valeurs[q] if q < d.valeurs.size() else NAN
			if not is_nan(v):
				c = teinte(calque, v / maxf(1.0, d.bati[q]) if RESEAUX.has(calque) else v)
		if not libre and not d.debout.call(id):
			c.a = 0.0
		im.set_pixel(b.x, b.z, c)
	return im


## Ce que la bulle dit d'un bâtiment.
func _dire(o: int) -> String:
	var g = ch.game
	var id := _ids[o]
	if not g._bld.has(id):
		return ""
	var b: Dictionary = g._bld[id]
	var l := "%s, quartier %s" % [ch.gestion._b_label(b), g._quarter_name(_quartier_de(o))]
	if int(b.kind) < 10:
		l += "\nSatisfaction : %s" % ch.ecrire("p", float(b.sat) * 100.0)
	var v := mesure(id, b)
	if not is_nan(v) and calque != "moral":
		l += "\n%s : %s" % [CALQUES[calque][0], ("non" if v > 0.0 else "oui") if RESEAUX.has(calque) else ch.ecrire("m" if calque == "trajet" else "p", v)]
	return l + "\n" + ("Cliquez pour en savoir plus" if _quartier_de(o) == quartier else "Cliquez pour voir son quartier")


# --- Ce que la souris touche ---------------------------------------------------------------

func batiment(o: int) -> int:
	return _ids[o]


func _quartier_de(o: int) -> int:
	return (int(_boites[o * 5 + 1]) >> 3) * par_cote + (int(_boites[o * 5]) >> 3)


func _habite(q: int) -> bool:
	return q < ch.passe.quartier.size() and ch.passe.quartier[q] > 0


func _etiquettes() -> Array:
	var o := []
	for q in ch.passe.quartier.size():
		if ch.passe.quartier[q] > 0:
			o.append([q, ch.game._quarter_name(q)])
	return o


func _trouver(q: Vector2) -> int:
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


func _contour(o: int) -> PackedVector2Array:
	var i := o * 5
	if i + 4 >= _boites.size():
		return PackedVector2Array()
	var x0 := _boites[i]
	var z0 := _boites[i + 1]
	var x1 := _boites[i + 2]
	var z1 := _boites[i + 3]
	var h := _boites[i + 4]
	return [_p(x0, z0, h), _p(x1, z0, h), _p(x1, z0), _p(x1, z1), _p(x0, z1), _p(x0, z1, h), _p(x0, z0, h)]


## Portée de chaque service qui agit autour de lui.
func _dessiner_plus() -> void:
	if calque == "" or CALQUES[calque][5] == 0:
		return
	var g = ch.game
	for id in g._bld:
		var b: Dictionary = g._bld[id]
		if int(b.kind) == CALQUES[calque][4]:
			var o := _ecran(b.x + b.w * 0.5, b.z + b.d * 0.5)
			var pts := PackedVector2Array()
			for i in 49:
				pts.append(o + Vector2(cos(TAU * i / 48.0) * 1.414, sin(TAU * i / 48.0) * 0.707) * float(CALQUES[calque][5]) * _fond.scale.x)
			_dessus.draw_colored_polygon(pts.slice(0, 48), Color(Kit.LIMBE, 0.05))
			_dessus.draw_polyline(pts, Color(Kit.LIMBE, 0.4), 1.5, true)
