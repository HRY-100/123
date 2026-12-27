extends RefCounted
## Planète (prototype, étape 3 de 10_PLANETE_ZOOM_CONTINU.md) : géométrie du cube gonflé,
## adresses des carrés de ville et relief tiré de la graine. Aucun lien avec la simulation.
##
## Face f : normale N, axes U et V (U × V = N). Coordonnées de face (s, t) dans [0, 1].
## Projection « à angle égal » : a = 2s − 1 ; point du cube N + U·tan(aπ/4) + V·tan(bπ/4).
## Les carrés de ville sont les cases du niveau L : 2^L × 2^L par face, 6 × 4^L en tout.

const CARRE_M := 1536.0          # côté d'un carré de ville (128 cases de 12 m)
const NIVEAU_MIN := 5
const NIVEAU_MAX := 8

const N := [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]
const U := [Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 0), Vector3(-1, 0, 0)]
const V := [Vector3(0, 1, 0), Vector3(0, 1, 0), Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(0, 1, 0)]

var graine := 0
var niveau := 6                  # L : niveau des carrés de ville
## Système planétaire : genre du corps. "" (ou "tellurique") : terre et océans, comme avant ;
## "desert" : planète chaude, presque sans eau ; "glace" : planète froide, mers gelées ;
## "lune" : sol gris à cratères, sans eau ni air.
var genre := ""
const GENRES := ["", "tellurique", "desert", "glace", "lune"]
var _crat := FastNoiseLite.new()

# --- Système solaire (mode « Système solaire ») ---
# Les corps du vrai système solaire ont des graines réservées, à partir de SOL (la Terre). Leur
# genre, leurs couleurs et leurs noms de biomes viennent de cette table, jamais de l'appelant.
# [genre, couleur basse, couleur variée, couleur des hauteurs, plaine, relief, cratères 0..1, sec, air]
const SOL := 2000000
const SOLAIRES := {
	2000000: ["", Color.WHITE, Color.WHITE, Color.WHITE, "", "", 0.0, false, true],   # Terre
	2000001: ["lune", Color(0.48, 0.44, 0.40), Color(0.35, 0.32, 0.30), Color(0.62, 0.58, 0.53), "plaine de roche", "hautes terres", 1.0, true, false],   # Mercure
	2000002: ["desert", Color(0.80, 0.62, 0.34), Color(0.70, 0.48, 0.24), Color(0.90, 0.78, 0.52), "plaine de lave", "massif rocheux", 0.0, true, true],   # Vénus
	2000003: ["lune", Color(0.52, 0.51, 0.49), Color(0.34, 0.34, 0.34), Color(0.68, 0.67, 0.64), "mer lunaire", "hautes terres", 1.0, true, false],   # Lune
	2000004: ["desert", Color(0.72, 0.36, 0.20), Color(0.56, 0.27, 0.16), Color(0.82, 0.54, 0.36), "désert de rouille", "massif rocheux", 0.0, true, true],   # Mars
	2000005: ["lune", Color(0.86, 0.78, 0.36), Color(0.78, 0.52, 0.20), Color(0.92, 0.90, 0.66), "plaine de soufre", "massif de soufre", 0.25, true, false],   # Io
	2000006: ["glace", Color(0.88, 0.87, 0.83), Color(0.72, 0.62, 0.52), Color(0.94, 0.95, 0.96), "plaine de glace", "crête de glace", 0.0, true, false],   # Europe
	2000007: ["lune", Color(0.56, 0.52, 0.46), Color(0.40, 0.37, 0.33), Color(0.74, 0.72, 0.68), "plaine glacée", "terrain rainuré", 0.7, true, false],   # Ganymède
	2000008: ["lune", Color(0.38, 0.34, 0.30), Color(0.28, 0.26, 0.24), Color(0.60, 0.57, 0.52), "plaine sombre", "hautes terres", 1.0, true, false],   # Callisto
	2000009: ["desert", Color(0.72, 0.52, 0.22), Color(0.52, 0.36, 0.16), Color(0.82, 0.66, 0.36), "dunes sombres", "collines de glace", 0.0, false, true],   # Titan
	2000010: ["glace", Color(0.86, 0.80, 0.78), Color(0.76, 0.72, 0.72), Color(0.92, 0.90, 0.88), "plaine d'azote gelé", "crête de glace", 0.0, true, false],   # Triton
	2000011: ["glace", Color(0.86, 0.78, 0.68), Color(0.52, 0.36, 0.26), Color(0.94, 0.90, 0.84), "plaine d'azote gelé", "monts de glace", 0.0, true, false],   # Pluton
}
var _sol: Array = []             # ligne de SOLAIRES, ou vide
var terre := false               # la vraie Terre : contours réels des continents
var air := true                  # atmosphère visible (ciel coloré près du sol)
# Distance signée à la côte (outils/donnees/cotes_terre.py, Natural Earth, domaine public).
const COTES := "res://bench/planete/terre_cotes.bin"
const COTES_L := 1440
const COTES_H := 720
static var _cotes := PackedByteArray()
# --- Sol réel (outils/donnees/sol_reel.py) : altitudes, rugosité et couleurs des vraies cartes.
# version 1 : ancien sol inventé, gardé pour les villes fondées avant (leur terrain ne bouge pas).
const VERSION := 2
const SOLS := ["terre", "mercure", "venus", "lune", "mars", "io", "europe", "ganymede", "callisto", "titan", "triton", "pluton"]
const SOL_L := 2048
const SOL_H := 1024
const TEINTE_L := 1024
const TEINTE_H := 512
static var _sols := {}           # nom → {relief, maxi, lum, d (octets), r0 (rugosité), c0 (couleurs)}
var version := VERSION
var _reel := {}                  # sol réel de ce corps, ou vide
# Lacs de méthane de Titan : latitude, longitude est, rayon en degrés (Kraken, Ligeia, Punga, Ontario).
const LACS_TITAN := [[68.0, 50.0, 9.0], [79.0, 112.0, 5.0], [85.0, 20.0, 3.5], [-72.0, 177.0, 3.0]]
var rayon := 0.0                 # m
var _cont := FastNoiseLite.new()
var _crete := FastNoiseLite.new()
var _coll := FastNoiseLite.new()
var _det := FastNoiseLite.new()
var _hum := FastNoiseLite.new()
var _tmp := FastNoiseLite.new()


## niveau_force < 0 : niveau tiré de la graine entre NIVEAU_MIN et NIVEAU_MAX.
func _init(g: int, niveau_force := -1, genre_ := "", version_ := VERSION) -> void:
	graine = g
	version = version_
	genre = genre_ if genre_ in GENRES and genre_ != "tellurique" else ""
	if SOLAIRES.has(g):
		_sol = SOLAIRES[g]
		genre = _sol[0]
		terre = g == SOL
		if terre and _cotes.is_empty():
			_cotes = FileAccess.get_file_as_bytes(COTES).decompress(COTES_L * COTES_H * 2, FileAccess.COMPRESSION_DEFLATE)
			if _cotes.size() != COTES_L * COTES_H * 2:
				push_error("Côtes de la Terre illisibles : %s" % COTES)
				_cotes = PackedByteArray()
		terre = terre and not _cotes.is_empty()
		if version >= 2:
			_reel = _lire_sol(SOLS[g - SOL])
	air = _sol[8] if not _sol.is_empty() else genre != "lune"
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(g)
	niveau = niveau_force if niveau_force >= 0 else rng.randi_range(NIVEAU_MIN, NIVEAU_MAX)
	# Bord d'une face = 2^L carrés = quart de méridien : R = 2^L × 1 536 m × 2 / π.
	rayon = CARRE_M * float(1 << niveau) * 2.0 / PI
	_reg(_cont, g, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, FastNoiseLite.FRACTAL_FBM, 6)
	_reg(_crete, g + 11, FastNoiseLite.TYPE_SIMPLEX, FastNoiseLite.FRACTAL_RIDGED, 5)
	_reg(_coll, g + 23, FastNoiseLite.TYPE_SIMPLEX, FastNoiseLite.FRACTAL_FBM, 4)
	_reg(_det, g + 37, FastNoiseLite.TYPE_SIMPLEX, FastNoiseLite.FRACTAL_FBM, 3)
	_reg(_hum, g + 41, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, FastNoiseLite.FRACTAL_FBM, 3)
	_reg(_tmp, g + 53, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, FastNoiseLite.FRACTAL_FBM, 2)
	if genre == "lune":
		_reg(_crat, g + 67, FastNoiseLite.TYPE_CELLULAR, FastNoiseLite.FRACTAL_NONE, 1)
		_crat.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
		_crat.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN


func _reg(n: FastNoiseLite, s: int, t: int, f: int, oct: int) -> void:
	n.seed = s
	n.noise_type = t
	n.fractal_type = f
	n.fractal_octaves = oct
	n.frequency = 1.0


static func _lire_sol(nom: String) -> Dictionary:
	if _sols.has(nom):
		return _sols[nom]
	var out := {}
	var p := "res://bench/planete/sol/%s.bin" % nom
	var brut := FileAccess.get_file_as_bytes(p)
	var c := TEINTE_L * TEINTE_H * 3
	var a := SOL_L * SOL_H * 3
	var d := brut.decompress_dynamic(16 + a + c, FileAccess.COMPRESSION_DEFLATE) if not brut.is_empty() else PackedByteArray()
	if d.size() == 16 + c or d.size() == 16 + a + c:
		var rel: bool = d.size() > 16 + c
		out = {"relief": rel, "maxi": float(d.decode_s32(4)), "lum": d.decode_s32(8) / 255.0, "d": d,
			"r0": 16 + SOL_L * SOL_H * 2, "c0": 16 + (a if rel else 0)}
	else:
		push_error("Sol réel illisible : %s" % p)
	_sols[nom] = out
	return out


## Le sol suit-il une vraie carte ? et un vrai relief ?
func sol_reel() -> bool:
	return not _reel.is_empty()


func relief_reel() -> bool:
	return not _reel.is_empty() and bool(_reel.relief)


## Altitude (m, échelle du jeu) et rugosité (0 plaine … 1 montagne) de la vraie carte, interpolées.
func _carte(d: Vector3) -> Vector2:
	var x := (atan2(d.x, d.z) / TAU + 0.5) * SOL_L - 0.5
	var y := clampf((0.5 - asin(clampf(d.y, -1.0, 1.0)) / PI) * SOL_H - 0.5, 0.0, SOL_H - 1.001)
	var x0 := floori(x)
	var y0 := floori(y)
	var fx := x - x0
	var fy := y - y0
	var a := y0 * SOL_L + posmod(x0, SOL_L)
	var b := y0 * SOL_L + posmod(x0 + 1, SOL_L)
	var o: PackedByteArray = _reel.d
	var r0: int = _reel.r0
	return Vector2(lerpf(lerpf(o.decode_s16(16 + a * 2), o.decode_s16(16 + b * 2), fx),
			lerpf(o.decode_s16(16 + (a + SOL_L) * 2), o.decode_s16(16 + (b + SOL_L) * 2), fx), fy),
		lerpf(lerpf(o[r0 + a], o[r0 + b], fx), lerpf(o[r0 + a + SOL_L], o[r0 + b + SOL_L], fx), fy) / 255.0)


## Couleur (sRGB) de la vraie carte.
func teinte(d: Vector3) -> Color:
	var x := (atan2(d.x, d.z) / TAU + 0.5) * TEINTE_L - 0.5
	var y := clampf((0.5 - asin(clampf(d.y, -1.0, 1.0)) / PI) * TEINTE_H - 0.5, 0.0, TEINTE_H - 1.001)
	var x0 := floori(x)
	var y0 := floori(y)
	var o: PackedByteArray = _reel.d
	var c0: int = _reel.c0
	var v := [Color(), Color(), Color(), Color()]
	for k in 4:
		var i: int = c0 + ((y0 + (k >> 1)) * TEINTE_L + posmod(x0 + (k & 1), TEINTE_L)) * 3
		v[k] = Color(o[i] / 255.0, o[i + 1] / 255.0, o[i + 2] / 255.0)
	return (v[0] as Color).lerp(v[1], x - x0).lerp((v[2] as Color).lerp(v[3], x - x0), y - y0)


## Part de l'altitude qui vient de la vraie carte. À l'échelle d'une ville c'est une pente
## régulière : la ville est aménagée à plat dessus, seul le relief plus fin y fait des collines.
func regional(d: Vector3) -> float:
	if not relief_reel():
		return 0.0
	var c := _carte(d)
	if terre:
		return 2.0 + maxf(c.x, 0.0) * smoothstep(0.0, 0.8, cote(d))
	return c.x


func _altitude_reelle(d: Vector3, cr: float, co: float, de: float) -> float:
	var c := _carte(d)
	var r := c.y
	var fin := co * (16.0 + 110.0 * r) + cr * cr * 420.0 * r * r + de * 5.0
	if terre:
		var s := cote(d) + co * 0.05 + de * 0.004   # petites découpes de la côte
		if s < 0.0:
			return -1.0 - 60.0 * smoothstep(0.0, 0.4, -s) + minf(c.x, 0.0) * smoothstep(0.0, 1.5, -s)
		return maxf(2.0 + maxf(c.x, 0.0) * smoothstep(0.0, 0.8, cote(d)) + fin * smoothstep(0.0, 1.0, s), 0.5)
	if genre == "lune":   # petits cratères, plus fins que la carte
		fin += _cratere(d, rayon / 2500.0) * (25.0 + 110.0 * r)
	return maxf(c.x + fin, 1.0)


## Relief réduit sur les petites planètes (montagnes de 0,8 km au niveau 5, 2,6 km au niveau 8) [PI].
func echelle() -> float:
	return clampf(rayon / 250000.0, 0.3, 1.0)


## Altitude la plus haute possible (m), pour l'horizon.
func relief_max() -> float:
	if relief_reel():
		return float(_reel.maxi) + 600.0
	return (1400.0 * 0.7 + 2600.0) * echelle() + 160.0 + _decalage()


## Désert et lune : sol relevé pour que la mer disparaisse (presque toute pour le désert) [PI].
func _decalage() -> float:
	if genre == "desert":
		return 2300.0 * echelle()
	if genre == "lune":
		return 2600.0
	if _sec():
		return 2300.0 * echelle()
	return 0.0


## Corps du système solaire sans aucune étendue liquide ?
func _sec() -> bool:
	return not _sol.is_empty() and bool(_sol[7])


## Distance signée à la côte en degrés (> 0 sur terre, bornée à ±10), interpolée.
func cote(d: Vector3) -> float:
	var x := (atan2(d.x, d.z) / TAU + 0.5) * COTES_L - 0.5
	var y := (0.5 - asin(clampf(d.y, -1.0, 1.0)) / PI) * COTES_H - 0.5
	var x0 := floori(x)
	var y0 := floori(y)
	var fx := x - x0
	var fy := y - y0
	var xa := posmod(x0, COTES_L)
	var xb := posmod(x0 + 1, COTES_L)
	var ya := clampi(y0, 0, COTES_H - 1) * COTES_L
	var yb := clampi(y0 + 1, 0, COTES_H - 1) * COTES_L
	var h := lerpf(_cotes.decode_s16((ya + xa) * 2), _cotes.decode_s16((ya + xb) * 2), fx)
	var b := lerpf(_cotes.decode_s16((yb + xa) * 2), _cotes.decode_s16((yb + xb) * 2), fx)
	return lerpf(h, b, fy) / 3000.0


## Terre : la côte réelle sépare mer et terres ; plaines, collines et montagnes sont inventées.
func _altitude_terre(d: Vector3, c: float, cr: float, co: float, de: float) -> float:
	var s := cote(d) + co * 0.05 + de * 0.004   # petites découpes de la côte
	if s < 0.0:
		return -1.0 - 120.0 * smoothstep(0.0, 0.6, -s) - 3200.0 * smoothstep(0.4, 7.0, -s) * (0.8 + c)
	var bord := smoothstep(0.0, 1.2, s)
	var masque := smoothstep(0.05, 0.35, c + 0.12) * smoothstep(0.3, 3.0, s)
	return maxf(2.0 + 90.0 * smoothstep(0.0, 4.0, s) + cr * cr * 2600.0 * masque
		+ co * 110.0 * (0.35 + masque) * bord + de * 7.0 * bord, 0.5)


func nb_carres() -> int:
	return 6 * (1 << niveau) * (1 << niveau)


func carres_par_face() -> int:
	return 1 << niveau


# --- Géométrie ----------------------------------------------------------------------

## Direction (unitaire) du point (s, t) de la face f.
static func dir_de(f: int, s: float, t: float) -> Vector3:
	var a := tan((2.0 * s - 1.0) * PI * 0.25)
	var b := tan((2.0 * t - 1.0) * PI * 0.25)
	return (N[f] + U[f] * a + V[f] * b).normalized()


## Face et coordonnées (s, t) d'une direction : Vector3(f, s, t).
static func face_de(d: Vector3) -> Vector3:
	var ax := absf(d.x)
	var ay := absf(d.y)
	var az := absf(d.z)
	var f := 0
	if ax >= ay and ax >= az:
		f = 0 if d.x > 0.0 else 1
	elif ay >= az:
		f = 2 if d.y > 0.0 else 3
	else:
		f = 4 if d.z > 0.0 else 5
	var p := d / d.dot(N[f])
	var s := (atan(p.dot(U[f])) * 4.0 / PI + 1.0) * 0.5
	var t := (atan(p.dot(V[f])) * 4.0 / PI + 1.0) * 0.5
	return Vector3(f, clampf(s, 0.0, 1.0), clampf(t, 0.0, 1.0))


## Adresse du carré de ville qui contient la direction : Vector3i(face, x, y).
func carre_de(d: Vector3) -> Vector3i:
	var fst := face_de(d)
	var n := carres_par_face()
	return Vector3i(int(fst.x), mini(int(fst.y * n), n - 1), mini(int(fst.z * n), n - 1))


## Direction du centre d'un carré de ville.
func centre_carre(f: int, x: int, y: int) -> Vector3:
	var n := float(carres_par_face())
	return dir_de(f, (x + 0.5) / n, (y + 0.5) / n)


# --- Relief et climat ----------------------------------------------------------------

## Altitude en mètres (négative sous la mer) de la direction d.
func altitude(d: Vector3) -> float:
	var c := _cont.get_noise_3d(d.x * 1.6, d.y * 1.6, d.z * 1.6) - 0.03
	var k := rayon / 12000.0
	var cr := _crete.get_noise_3d(d.x * k, d.y * k, d.z * k) * 0.5 + 0.5
	k = rayon / 3000.0
	var co := _coll.get_noise_3d(d.x * k, d.y * k, d.z * k)
	k = rayon / 250.0
	var de := _det.get_noise_3d(d.x * k, d.y * k, d.z * k)
	if relief_reel():
		return _altitude_reelle(d, cr, co, de)
	if terre:
		return _altitude_terre(d, c, cr, co, de)
	if version >= 2 and graine == SOL + 9:
		for q in LACS_TITAN:
			var la := deg_to_rad(q[0])
			var lo := deg_to_rad(q[1])
			var e2 := d.angle_to(Vector3(cos(la) * sin(lo), sin(la), cos(la) * cos(lo))) - deg_to_rad(float(q[2])) * (1.0 + c + co * 0.12)
			if e2 < 0.0:
				return -2.0 - 60.0 * smoothstep(0.0, 0.05, -e2)
	var masque := smoothstep(0.06, 0.32, c)
	var e := echelle()
	var h := c * (5000.0 if c < 0.0 else 1400.0) * e
	h += cr * cr * 2600.0 * masque * e
	h += co * 110.0 * (0.35 + masque)
	h += de * 7.0
	if genre == "":
		return h
	if genre == "lune":
		# Cratères : cuvette et rebord autour des points d'une grille cellulaire (2 tailles).
		var cr1 := _cratere(d, rayon / 9000.0) * 1700.0 + _cratere(d, rayon / 2500.0) * 420.0
		# Pas d'eau sur une lune : le fond des cratères reste au-dessus de zéro.
		if not _sol.is_empty():
			cr1 *= float(_sol[6])
		return maxf(c * 2000.0 * e + cr * 600.0 * e + cr1 * maxf(e, 0.6) + co * 60.0 + de * 4.0 + _decalage(), 1.0)
	if _sec() or not _reel.is_empty():
		h += maxf(-c, 0.0) * 3600.0 * e   # sans mer : pas de fosses océaniques
		return maxf(h + _decalage(), 1.0)
	return h + _decalage()


## Profil d'un cratère (−1 au fond, +0,35 sur le rebord, 0 au loin) à la fréquence k.
func _cratere(d: Vector3, k: float) -> float:
	var r := (_crat.get_noise_3d(d.x * k, d.y * k, d.z * k) + 1.0) * 0.5   # distance au centre ~0..1
	if r < 0.45:
		var u := r / 0.45
		return -1.0 + u * u * 1.35
	return 0.35 * (1.0 - smoothstep(0.45, 0.7, r))


## Température (0 froid … 1 chaud) et humidité (0 … 1).
func climat(d: Vector3, h: float) -> Vector2:
	var lat := absf(asin(clampf(d.y, -1.0, 1.0))) / (PI * 0.5)
	var t := 1.05 - lat * 1.2 - maxf(h, 0.0) / 3600.0 + _tmp.get_noise_3d(d.x * 3.0, d.y * 3.0, d.z * 3.0) * 0.18
	var u := _hum.get_noise_3d(d.x * 2.5, d.y * 2.5, d.z * 2.5) * 0.9 + 0.5
	if terre:
		# Climat réel simplifié : équateur humide, déserts vers 20-25° (moins en Asie des moussons
		# et en Amérique), Antarctique et Groenland gelés.
		var la := rad_to_deg(asin(clampf(d.y, -1.0, 1.0)))
		var lo := rad_to_deg(atan2(d.x, d.z))
		var arid := 0.55 * exp(-pow((absf(la) - 23.0) / 9.0, 2.0))
		if (la > 0.0 and lo > 88.0) or (lo > -100.0 and lo < -30.0):
			arid *= 0.25
		u = 0.5 + (u - 0.5) * 0.6 + 0.3 * exp(-pow(la / 10.0, 2.0)) - arid
		t += 0.2 * exp(-pow(la / 32.0, 2.0))
		if la < -62.0 or (la > 60.0 and lo > -58.0 and lo < -18.0):
			t -= 0.35
	return Vector2(t, clampf(u, 0.0, 1.0))


## Couleur du sol (alpha = 1 terre, 0 eau libre).
func couleur(d: Vector3, h: float) -> Color:
	if not _reel.is_empty() and (h >= 0.0 or not (terre or graine == SOL + 9)):
		var kt := rayon / 90.0
		var t2 := teinte(d) * (1.0 + _det.get_noise_3d(d.x * kt, d.y * kt, d.z * kt) * 0.10)
		t2.a = 1.0
		return t2
	if genre != "":
		return _couleur_genre(d, h)
	var cl := climat(d, h)
	var t := cl.x
	var u := cl.y
	if h < 0.0:
		if t < 0.02:
			return Color(0.78, 0.84, 0.9, 1.0)          # banquise
		var p := smoothstep(0.0, 1800.0, -h)
		return Color(0.09, 0.36, 0.45, 0.0).lerp(Color(0.015, 0.06, 0.17, 0.0), p)
	var herbe := Color(0.30, 0.45, 0.17)
	var foret := Color(0.11, 0.27, 0.10).lerp(Color(0.10, 0.20, 0.13), clampf(0.6 - t, 0.0, 1.0))
	var desert := Color(0.80, 0.68, 0.43)
	var c := herbe.lerp(foret, smoothstep(0.5, 0.7, u))
	c = c.lerp(desert, smoothstep(0.58, 0.72, t) * (1.0 - smoothstep(0.25, 0.4, u)))
	c = c.lerp(Color(0.55, 0.55, 0.42), smoothstep(0.25, 0.1, t))          # toundra
	c = c.lerp(Color(0.43, 0.40, 0.37), smoothstep(1500.0, 2300.0, h / echelle()))   # roche
	c = c.lerp(Color(0.92, 0.94, 0.97), smoothstep(0.1, 0.0, t))          # neige
	c = c.lerp(Color(0.62, 0.58, 0.42), 1.0 - smoothstep(1.0, 4.0, h))    # plage
	# Variation fine (taches de sol, ±8 %).
	var k := rayon / 90.0
	c = c * (1.0 + _det.get_noise_3d(d.x * k, d.y * k, d.z * k) * 0.08)
	c.a = 1.0
	return c


## Couleurs du désert, de la glace et de la lune (alpha = 1 terre, 0 eau libre).
func _couleur_genre(d: Vector3, h: float) -> Color:
	var k := rayon / 90.0
	var tache := 1.0 + _det.get_noise_3d(d.x * k, d.y * k, d.z * k) * 0.08
	var u := _hum.get_noise_3d(d.x * 2.5, d.y * 2.5, d.z * 2.5) * 0.5 + 0.5
	var r := (h - _decalage()) / echelle()
	var c: Color
	if not _sol.is_empty():
		if h < 0.0:
			return Color(0.10, 0.08, 0.05, 0.0)   # Titan : lacs de méthane
		var v := smoothstep(0.35, 0.65, u)
		c = (_sol[1] as Color).lerp(_sol[2], v).lerp(_sol[3], smoothstep(100.0, 1600.0, r) * 0.8)
		if graine == SOL + 4:   # calottes polaires de Mars
			c = c.lerp(Color(0.93, 0.93, 0.95), smoothstep(0.955, 0.975, absf(d.y) + (u - 0.5) * 0.03))
		c = c * tache
		c.a = 1.0
		return c
	match genre:
		"desert":
			if h < 0.0:
				return Color(0.18, 0.33, 0.33, 0.0)          # lac salé
			c = Color(0.78, 0.52, 0.30).lerp(Color(0.86, 0.72, 0.48), u)
			c = c.lerp(Color(0.50, 0.30, 0.20), smoothstep(800.0, 2000.0, r))   # roche rouge
			c = c.lerp(Color(0.92, 0.88, 0.78), 1.0 - smoothstep(1.0, 6.0, h))  # salines
		"glace":
			if h < 0.0:
				var p := smoothstep(0.0, 1800.0, -h)
				return Color(0.62, 0.74, 0.84, 1.0).lerp(Color(0.48, 0.60, 0.74, 1.0), p)   # mer gelée
			c = Color(0.90, 0.93, 0.97).lerp(Color(0.70, 0.78, 0.86), u * 0.7)
			c = c.lerp(Color(0.42, 0.44, 0.48), smoothstep(1200.0, 2300.0, r))   # roche nue
		_:   # lune
			c = Color(0.52, 0.51, 0.49).lerp(Color(0.36, 0.35, 0.34), u)
			c = c.lerp(Color(0.66, 0.65, 0.62), smoothstep(-200.0, 600.0, r) * 0.5)   # hautes terres claires
	c = c * tache
	c.a = 1.0
	return c


## Résumé lisible d'un point (biome dominant), pour l'affichage.
func biome(d: Vector3) -> String:
	var h := altitude(d)
	if not _reel.is_empty() and h >= 0.0:
		return _biome_reel(d, h)
	if not _sol.is_empty() and not terre:
		if h < 0.0:
			return "lac de méthane"
		return _sol[5] if (h - _decalage()) / echelle() > 700.0 else _sol[4]
	if genre == "desert":
		return "lac salé" if h < 0.0 else ("massif rocheux" if (h - _decalage()) / echelle() > 1200.0 else "désert")
	if genre == "glace":
		return "mer gelée" if h < 0.0 else ("montagne" if (h - _decalage()) / echelle() > 1500.0 else "inlandsis")
	if genre == "lune":
		return "hautes terres" if h - _decalage() > 300.0 else "plaine lunaire"
	var cl := climat(d, h)
	if h < 0.0:
		return "banquise" if cl.x < 0.02 else ("mer" if h > -200.0 else "océan")
	if cl.x < 0.05:
		return "glacier"
	if h / echelle() > 1900.0:
		return "montagne"
	if cl.x < 0.2:
		return "toundra"
	if cl.x > 0.65 and cl.y < 0.33:
		return "désert"
	if cl.y > 0.6:
		return "forêt"
	return "plaine"


## Biome lu sur la vraie carte : couleur du sol, altitude et rugosité.
func _biome_reel(d: Vector3, h: float) -> String:
	var c := teinte(d)
	var lum := c.get_luminance()
	if terre:
		var blanc := minf(c.r, minf(c.g, c.b))
		if blanc > 0.62:
			return "glacier"
		if regional(d) > 1000.0:
			return "montagne"
		if c.r > c.g * 1.12 and lum > 0.36:
			return "désert"
		if absf(rad_to_deg(asin(clampf(d.y, -1.0, 1.0)))) > 64.0:
			return "toundra"
		return "forêt" if lum < 0.24 and c.g > c.r * 1.15 else "plaine"
	if graine == SOL + 4 and minf(c.r, c.b) > 0.55:
		return "calotte de glace"
	if genre == "lune":
		return _sol[5] if lum > float(_reel.lum) else _sol[4]
	if relief_reel():
		return _sol[5] if _carte(d).y > 0.5 else _sol[4]
	return _sol[5] if (h - _decalage()) / echelle() > 700.0 else _sol[4]


# --- Aspect du sol et terraformation -------------------------------------------------------
# Un corps inhabitable reste nu (ni herbe, ni arbre, sol de sa carte) tant que la zone ou la
# planète n'est pas terraformée. Terre et mondes telluriques : la végétation suit le biome.

func habitable() -> bool:
	return genre == ""


## Aspect au point d : {"vert": bool, "couleur": Color du sol nu}.
func aspect(d: Vector3, terraforme: bool) -> Dictionary:
	var c := couleur(d, maxf(altitude(d), 5.0))
	if not habitable():
		return {"vert": terraforme, "couleur": c}
	# Les anciennes planètes tirées au sort gardent leur décor.
	return {"vert": terraforme or not sol_reel() or not biome(d) in ["désert", "glacier"], "couleur": c}


# --- Raccord à une partie CITÉ (étape 4) -------------------------------------------------
# Un carré de ville = 128 cases de 12 m. Une carte de N cases (64, 96, 128) occupe le
# centre du carré, à l'échelle réelle ; la marge décorative déborde sur les carrés voisins.

const CASES_CARRE := 128
const CASE_M := 12.0
const RELIEF_SEUIL := 14.0       # m au-dessus de la base : colline non constructible [PI]
const TERRE := 0
const EAU := 1
const RELIEF := 2


## Direction du centre de la case (cx, cz) d'une carte de n_cases, au centre du carré (f, x, y).
## cx et cz peuvent sortir de la carte (marge). endroit : voir dir_metres.
func dir_case(f: int, x: int, y: int, cx: int, cz: int, n_cases: int, endroit := false) -> Vector3:
	return dir_metres(f, x, y, ((cx + 0.5) - n_cases * 0.5) * CASE_M, ((cz + 0.5) - n_cases * 0.5) * CASE_M, endroit)


## Direction du point (mx, mz), en mètres depuis le centre du carré, dans le repère de la ville.
## endroit = false : villes fondées avant le raccord des vues, dont la carte est l'image miroir
## du carré ; gardé pour elles, leur terrain ne bouge pas.
func dir_metres(f: int, x: int, y: int, mx: float, mz: float, endroit: bool) -> Vector3:
	var n := float(carres_par_face())
	return dir_de(f, (x + 0.5 + mx / CARRE_M) / n, (y + 0.5 + (-mz if endroit else mz) / CARRE_M) / n)


## Altitude de référence du carré, au-dessus de la pente régionale : premier quart des
## altitudes des terres (1 024 points du carré).
func base_carre(f: int, x: int, y: int) -> float:
	var hs: Array = []
	for j in 32:
		for i in 32:
			var d := dir_case(f, x, y, i * 4 + 2, j * 4 + 2, CASES_CARRE)
			var h := altitude(d)
			if h >= 0.0:
				hs.append(h - regional(d))
	if hs.is_empty():
		return 0.0
	hs.sort()
	return hs[int(hs.size() * 0.25)]


## Type et hauteur de relief (m) d'une case à l'altitude h : [TERRE|EAU|RELIEF, hauteur].
## dedans : case de la carte (relief borné à 50 m) ; marge : jusqu'à 190 m.
static func type_case(h: float, base: float, dedans: bool) -> Array:
	if h < 0.0:
		return [EAU, 0.0]
	var r := h - base
	if r > RELIEF_SEUIL:
		return [RELIEF, clampf(7.0 + (r - RELIEF_SEUIL) * 0.8, 7.0, 50.0 if dedans else 190.0)]
	return [TERRE, 0.0]


## Résumé d'un carré pour le choix de l'emplacement (1 024 points) : parts d'eau, de relief,
## de terrain constructible, biome au centre.
func resume_carre(f: int, x: int, y: int) -> Dictionary:
	var base := base_carre(f, x, y)
	var nb := [0, 0, 0]
	var types := PackedByteArray()   # 32 rangées de 32 points, une case sur quatre
	for j in 32:
		for i in 32:
			var dc := dir_case(f, x, y, i * 4 + 2, j * 4 + 2, CASES_CARRE)
			var t: int = type_case(altitude(dc), base + regional(dc), true)[0]
			types.append(t)
			nb[t] += 1
	var d := centre_carre(f, x, y)
	return {"eau": nb[EAU] / 10.24, "relief": nb[RELIEF] / 10.24, "terre": nb[TERRE] / 10.24,
		"biome": biome(d), "altitude": maxf(altitude(d), 0.0), "base": base, "types": types}
