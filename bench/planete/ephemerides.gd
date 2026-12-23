extends RefCounted
## Positions et rotations réelles des corps du système solaire à une date donnée.
##
## Sources (données publiques) :
## - planètes : éléments moyens de Standish (JPL, « Approximate Positions of the Planets »,
##   valables de 1800 à 2050 ; au-delà la précision baisse lentement) ;
## - Lune : principaux termes de la théorie lunaire (Meeus, Astronomical Algorithms, ch. 47) ;
## - pôles et rotations : groupe de travail de l'UAI sur les coordonnées cartographiques ;
## - Io, Europe, Ganymède, Callisto, Titan, Triton : toujours la même face vers leur planète,
##   leur direction est donc déduite de leur rotation (orbites rondes) ;
## - comètes : éléments d'orbite publiés, sans les perturbations des planètes.
##
## Repère : écliptique J2000, x vers le point vernal, y vers le nord, z = −y écliptique
## (celui de la vue système). Nombres 64 bits : tableaux de float.

const J2000 := 946728000.0        # 1er janvier 2000, 12 h TU (temps Unix)
const JOUR := 86400.0
const OBLIQ := 23.43928           # inclinaison de l'écliptique J2000 (°)
const IDENTITE := [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0]

# a (UA), e, i, longitude moyenne, longitude du périhélie, nœud (°), puis variations par siècle.
const PLANETES := {
	"Mercure": [0.38709927, 0.20563593, 7.00497902, 252.25032350, 77.45779628, 48.33076593, 0.00000037, 0.00001906, -0.00594749, 149472.67411175, 0.16047689, -0.12534081],
	"Vénus": [0.72333566, 0.00677672, 3.39467605, 181.97909950, 131.60246718, 76.67984255, 0.00000390, -0.00004107, -0.00078890, 58517.81538729, 0.00268329, -0.27769418],
	"Terre": [1.00000261, 0.01671123, -0.00001531, 100.46457166, 102.93768193, 0.0, 0.00000562, -0.00004392, -0.01294668, 35999.37244981, 0.32327364, 0.0],
	"Mars": [1.52371034, 0.09339410, 1.84969142, -4.55343205, -23.94362959, 49.55953891, 0.00001847, 0.00007882, -0.00813131, 19140.30268499, 0.44441088, -0.29257343],
	"Jupiter": [5.20288700, 0.04838624, 1.30439695, 34.39644051, 14.72847983, 100.47390909, -0.00011607, -0.00013253, -0.00183714, 3034.74612775, 0.21252668, 0.20469106],
	"Saturne": [9.53667594, 0.05386179, 2.48599187, 49.95424423, 92.59887831, 113.66242448, -0.00125060, -0.00050991, 0.00193609, 1222.49362201, -0.41897216, -0.28867794],
	"Uranus": [19.18916464, 0.04725744, 0.77263783, 313.23810451, 170.95427630, 74.01692503, -0.00196176, -0.00004397, -0.00242939, 428.48202785, 0.40805281, 0.04240589],
	"Neptune": [30.06992276, 0.00859048, 1.77004347, -55.12002969, 44.96476227, 131.78422574, 0.00026291, 0.00005105, 0.00035372, 218.45945325, -0.32241464, -0.00508664],
	"Pluton": [39.48211675, 0.24882730, 17.14001206, 238.92903833, 224.06891629, 110.30393684, -0.00031596, 0.00005170, 0.00004818, 145.20780515, -0.04062942, -0.01183482],
}
# Pôle nord (ascension droite, déclinaison) et leur variation par siècle, méridien origine à
# J2000, rotation en degrés par jour (< 0 : rétrograde).
const ROTATIONS := {
	"Soleil": [286.13, 0.0, 63.87, 0.0, 84.176, 14.1844],
	"Mercure": [281.0103, -0.0328, 61.4155, -0.0049, 329.5988, 6.1385108],
	"Vénus": [272.76, 0.0, 67.16, 0.0, 160.20, -1.4813688],
	"Terre": [0.0, -0.641, 90.0, -0.557, 190.46062, 360.98562984],
	"Lune": [269.9949, 0.0031, 66.5392, 0.0130, 38.3213, 13.17635815],
	"Mars": [317.68143, -0.1061, 52.88650, -0.0609, 176.630, 350.89198226],
	"Jupiter": [268.056595, -0.006499, 64.495303, 0.002413, 284.95, 870.5360],
	"Io": [268.05, -0.009, 64.50, 0.003, 200.39, 203.4889538],
	"Europe": [268.08, -0.009, 64.51, 0.003, 36.022, 101.3747235],
	"Ganymède": [268.20, -0.009, 64.57, 0.003, 44.064, 50.3176081],
	"Callisto": [268.72, -0.009, 64.83, 0.003, 259.51, 21.5710715],
	"Saturne": [40.589, -0.036, 83.537, -0.004, 38.90, 810.7939024],
	"Titan": [39.4827, 0.0, 83.4279, 0.0, 186.5855, 22.5769768],
	"Uranus": [257.311, 0.0, -15.175, 0.0, 203.81, -501.1600928],
	"Neptune": [299.36, 0.0, 43.46, 0.0, 249.978, 541.1397757],
	"Triton": [299.36, 0.0, 41.17, 0.0, 296.53, -61.2572637],
	"Pluton": [132.993, 0.0, -6.163, 0.0, 302.695, 56.3625225],
}
# Périhélie (UA), excentricité, inclinaison, nœud, argument du périhélie (°), passage au
# périhélie (temps Unix), tour (jours).
const COMETES := {
	"Halley": [0.586, 0.9671, 162.26, 58.42, 111.33, 508288000.0, 27563.0],
	"Encke": [0.336, 0.8483, 11.78, 334.57, 186.54, 1697976000.0, 1204.0],
	"Tchourioumov-Guérassimenko": [1.211, 0.6497, 3.87, 36.33, 22.13, 1635811200.0, 2349.0],
}


static func jours(t: float) -> float:
	return (t - J2000) / JOUR


static func _kepler(m: float, e: float) -> float:
	m = fposmod(m + PI, TAU) - PI
	var ea := m if e < 0.8 else (PI * signf(m) if absf(m) > 0.3 else m)
	for _it in 30:
		var d := (ea - e * sin(ea) - m) / (1.0 - e * cos(ea))
		ea -= d
		if absf(d) < 1e-12:
			break
	return ea


## Point de l'orbite (anomalie excentrique ea) dans le repère de la vue, en UA.
static func _orbite(a: float, e: float, inc: float, om: float, w: float, ea: float) -> Array:
	var px := a * (cos(ea) - e)
	var py := a * sqrt(maxf(1.0 - e * e, 0.0)) * sin(ea)
	var x1 := px * cos(w) - py * sin(w)
	var y1 := px * sin(w) + py * cos(w)
	var y2 := y1 * cos(inc)
	var x := x1 * cos(om) - y2 * sin(om)
	var y := x1 * sin(om) + y2 * cos(om)
	return [x, y1 * sin(inc), -y]


static func _elements(nom: String, t: float) -> Array:
	var q: Array = PLANETES[nom]
	var s := jours(t) / 36525.0
	var o := []
	for k in 6:
		o.append(float(q[k]) + float(q[k + 6]) * s)
	return o


## Planète, Soleil à l'origine, en UA.
static func planete(nom: String, t: float) -> Array:
	var q := _elements(nom, t)
	var ea := _kepler(deg_to_rad(q[3] - q[4]), q[1])
	return _orbite(q[0], q[1], deg_to_rad(q[2]), deg_to_rad(q[5]), deg_to_rad(q[4] - q[5]), ea)


## Tracé de l'orbite d'une planète (n points, UA).
static func trace(nom: String, t: float, n: int) -> Array:
	var q := _elements(nom, t)
	var o := []
	for k in n:
		o.append(_orbite(q[0], q[1], deg_to_rad(q[2]), deg_to_rad(q[5]), deg_to_rad(q[4] - q[5]), TAU * k / (n - 1)))
	return o


static func comete(nom: String, t: float) -> Array:
	var q: Array = COMETES[nom]
	var m := TAU * fposmod((t - float(q[5])) / JOUR / float(q[6]), 1.0)
	var e: float = q[1]
	return _orbite(float(q[0]) / (1.0 - e), e, deg_to_rad(q[2]), deg_to_rad(q[3]), deg_to_rad(q[4]), _kepler(m, e))


## Direction de la Lune vue de la Terre (vecteur unité).
static func lune(t: float) -> Array:
	var s := jours(t + 69.0) / 36525.0        # temps des éphémérides : 69 s d'avance sur le temps civil
	var l := 218.3164477 + 481267.88123421 * s
	var d := deg_to_rad(297.8501921 + 445267.1114034 * s)
	var m := deg_to_rad(357.5291092 + 35999.0502909 * s)
	var n := deg_to_rad(134.9633964 + 477198.8675055 * s)
	var f := deg_to_rad(93.2720950 + 483202.0175233 * s)
	l += 6.288774 * sin(n) + 1.274027 * sin(2.0 * d - n) + 0.658314 * sin(2.0 * d) + 0.213618 * sin(2.0 * n)
	l += -0.185116 * sin(m) - 0.114332 * sin(2.0 * f) + 0.058793 * sin(2.0 * d - 2.0 * n) + 0.057066 * sin(2.0 * d - m - n)
	l += 0.053322 * sin(2.0 * d + n) + 0.045758 * sin(2.0 * d - m) - 0.040923 * sin(m - n) - 0.034720 * sin(d) - 0.030383 * sin(m + n)
	var b := 5.128122 * sin(f) + 0.280602 * sin(n + f) + 0.277693 * sin(n - f) + 0.173237 * sin(2.0 * d - f)
	b += 0.055413 * sin(2.0 * d - n + f) + 0.046271 * sin(2.0 * d - n - f) + 0.032573 * sin(2.0 * d + f)
	var lo := deg_to_rad(l - 1.396971 * s)    # équinoxe de la date → J2000
	var la := deg_to_rad(b)
	return [cos(la) * cos(lo), sin(la), -cos(la) * sin(lo)]


## Direction équatoriale J2000 → repère de la vue.
static func _equ(x: float, y: float, z: float) -> Array:
	var o := deg_to_rad(OBLIQ)
	return [x, z * cos(o) - y * sin(o), -(y * cos(o) + z * sin(o))]


## Axes du corps dans le repère de la vue : est (longitude 90° E), nord, méridien origine
## (9 float). Ce sont les axes x, y, z des planètes de planete_gen.gd.
static func axes(nom: String, t: float) -> Array:
	var q: Array = ROTATIONS[nom]
	var d := jours(t if nom == "Terre" else t + 69.0)   # temps des éphémérides, sauf la Terre
	var s := d / 36525.0
	var ra: float = float(q[0]) + float(q[1]) * s
	var de: float = float(q[2]) + float(q[3]) * s
	var w: float = float(q[4]) + fmod(float(q[5]) * d, 360.0)
	if nom == "Neptune" or nom == "Triton":
		var n := deg_to_rad((357.85 if nom == "Neptune" else 177.85) + 52.316 * s)
		if nom == "Neptune":
			ra += 0.70 * sin(n)
			de -= 0.51 * cos(n)
			w -= 0.48 * sin(n)
		else:
			ra += -32.35 * sin(n) - 6.28 * sin(2.0 * n) - 2.08 * sin(3.0 * n) - 0.74 * sin(4.0 * n)
			de += 22.55 * cos(n) + 2.10 * cos(2.0 * n) + 0.55 * cos(3.0 * n)
			w += 22.25 * sin(n) + 6.73 * sin(2.0 * n) + 2.05 * sin(3.0 * n) + 0.74 * sin(4.0 * n)
	elif nom == "Lune":
		var e1 := deg_to_rad(125.045 - 0.0529921 * d)
		var e2 := deg_to_rad(250.089 - 0.1059842 * d)
		var e3 := deg_to_rad(260.008 + 13.0120009 * d)
		ra += -3.8787 * sin(e1) - 0.1204 * sin(e2) + 0.0700 * sin(e3)
		de += 1.5419 * cos(e1) + 0.0239 * cos(e2) - 0.0278 * cos(e3)
		w += 3.5610 * sin(e1) + 0.1208 * sin(e2) - 0.0642 * sin(e3)
	var a := deg_to_rad(ra)
	var b := deg_to_rad(de)
	var c := deg_to_rad(w)
	# Nœud ascendant de l'équateur du corps, puis 90° plus loin ; le méridien est à w du nœud.
	var nx := -sin(a)
	var ny := cos(a)
	var qx := -sin(b) * cos(a)
	var qy := -sin(b) * sin(a)
	var qz := cos(b)
	var nord := _equ(cos(b) * cos(a), cos(b) * sin(a), sin(b))
	var mer := _equ(nx * cos(c) + qx * sin(c), ny * cos(c) + qy * sin(c), qz * sin(c))
	var est := _equ(-nx * sin(c) + qx * cos(c), -ny * sin(c) + qy * cos(c), qz * cos(c))
	return est + nord + mer


## Durée d'un tour sur soi-même (s), par rapport aux étoiles.
static func tour(nom: String) -> float:
	return 360.0 / absf(float(ROTATIONS[nom][5])) * JOUR


## Nord du plan où tourne une lune (repère de la vue).
static func nord_orbite(nom: String, t: float) -> Array:
	if nom == "Lune":
		var o := deg_to_rad(125.0445 - 0.0529538 * jours(t))
		var i := deg_to_rad(5.145)
		return [sin(i) * sin(o), cos(i), sin(i) * cos(o)]
	var m := axes(nom, t)
	return [m[3], m[4], m[5]]


## Direction d'une lune vue de sa planète (vecteur unité).
static func satellite(nom: String, t: float) -> Array:
	if nom == "Lune":
		return lune(t)
	var m := axes(nom, t)                     # même face vers la planète : méridien origine tourné vers elle
	return [-float(m[6]), -float(m[7]), -float(m[8])]


## v (repère de la vue) dans les axes m, et l'inverse.
static func vers_corps(m: Array, v: Array) -> Array:
	return [m[0] * v[0] + m[1] * v[1] + m[2] * v[2], m[3] * v[0] + m[4] * v[1] + m[5] * v[2], m[6] * v[0] + m[7] * v[1] + m[8] * v[2]]


static func vers_vue(m: Array, v: Array) -> Array:
	return [m[0] * v[0] + m[3] * v[1] + m[6] * v[2], m[1] * v[0] + m[4] * v[1] + m[7] * v[2], m[2] * v[0] + m[5] * v[1] + m[8] * v[2]]


static func base(m: Array) -> Basis:
	return Basis(Vector3(m[0], m[1], m[2]), Vector3(m[3], m[4], m[5]), Vector3(m[6], m[7], m[8]))
