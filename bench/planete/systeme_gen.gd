extends RefCounted
## Système planétaire tiré d'une graine : une étoile, des planètes rocheuses et géantes, leurs
## lunes, une ceinture d'astéroïdes et des comètes.
##
## Échelle resserrée (choix du propriétaire) : les corps gardent leur vraie taille (planètes
## rocheuses de 31 à 250 km de rayon, celles de la vue planète), mais les orbites sont
## rapprochées (quelques millions de km) et les années durent quelques minutes de temps réel.
## La planète « maison » a la graine du système : les planètes déjà jouées restent les mêmes.
## Les positions sont calculées en nombres 64 bits (tableaux de 3 float, étoile à l'origine).

const Gen := preload("res://bench/planete/planete_gen.gd")
const Eph := preload("res://bench/planete/ephemerides.gd")

const ETOILE_R := 5.0e6           # m : rayon de l'étoile [PI]
const A_BASE := 6.0e8             # m : orbite de la première planète [PI]
const PAS_ORBITE := 1.62          # rapport entre deux orbites voisines [PI]
const ANNEE_REF := 360.0          # s : année d'une planète à A_REF (temps réel) [PI]
const A_REF := 1.0e9
const LUNE_ANNEE_MIN := 70.0      # s [PI]
const GEANTE_R_MIN := 1.4e6       # m [PI]
const GEANTE_R_MAX := 3.2e6

var graine := 0
var nom := ""
var solaire := false              # le vrai système solaire (graine Gen.SOL)
var corps: Array = []             # dictionnaires, l'étoile en premier (voir _corps())
var maison := -1                  # indice de la planète qui porte la graine du système
var ceinture := {}                # {a0, a1, n, graine}
var cometes: Array = []           # {a, e, periode, phase, omega, incl, nom}


## g : graine du système (= graine de la planète maison) ; niv_maison : niveau de la planète
## maison (< 0 : tiré de la graine, comme la vue planète).
func _init(g: int, niv_maison := -1) -> void:
	graine = g
	nom = "Système %d" % g
	if g == Gen.SOL:
		_solaire()
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([g, "systeme"])
	var teintes := [Color(1.0, 0.93, 0.80), Color(1.0, 0.82, 0.62), Color(0.88, 0.92, 1.0), Color(1.0, 0.97, 0.90)]
	corps.append(_corps("etoile", "Étoile %d" % g, -1, 0.0, ETOILE_R, 1.0))
	corps[0].couleur = teintes[rng.randi() % teintes.size()]
	var n_roche := rng.randi_range(3, 5)
	var n_geante := rng.randi_range(2, 3)
	var zone := rng.randi_range(1, mini(2, n_roche - 1))   # rang de la planète maison (zone tempérée)
	var a := A_BASE * rng.randf_range(0.85, 1.15)
	var noms := ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX"]
	var rang := 0
	for k in n_roche:
		var i := corps.size()
		var c := _corps("rocheuse", "Planète %s" % noms[rang], 0, a, 0.0, 0.0)
		if k == zone:
			var gm := Gen.new(g, niv_maison)
			c.graine = g
			c.niveau = gm.niveau
			c.genre = ""
			maison = i
		else:
			c.graine = _graine(g, i)
			c.niveau = rng.randi_range(Gen.NIVEAU_MIN, Gen.NIVEAU_MAX)
			c.genre = "desert" if k < zone else "glace"
		c.rayon = Gen.CARRE_M * float(1 << int(c.niveau)) * 2.0 / PI
		corps.append(c)
		_lunes(i, rng.randi_range(0, 2), rng)
		a *= PAS_ORBITE * rng.randf_range(0.95, 1.08)
		rang += 1
	# Ceinture d'astéroïdes entre les rocheuses et les géantes.
	ceinture = {"a0": a * 0.92, "a1": a * 1.28, "n": 3000, "graine": g + 101}
	a *= PAS_ORBITE * 1.15
	for k in n_geante:
		var i := corps.size()
		var c := _corps("geante", "Planète %s" % noms[rang], 0, a, rng.randf_range(GEANTE_R_MIN, GEANTE_R_MAX), 0.0)
		var tons := [[Color(0.82, 0.66, 0.48), Color(0.62, 0.42, 0.30)], [Color(0.86, 0.78, 0.58), Color(0.70, 0.58, 0.40)],
			[Color(0.55, 0.72, 0.86), Color(0.36, 0.52, 0.72)], [Color(0.72, 0.84, 0.86), Color(0.48, 0.66, 0.70)]]
		var t: Array = tons[(k * 2 + rng.randi()) % tons.size()] if k > 0 else tons[rng.randi() % 2]
		c.couleur = t[0]
		c.couleur2 = t[1]
		c.anneaux = rng.randf() < 0.6
		c.anneau_in = c.rayon * rng.randf_range(1.35, 1.6)
		c.anneau_out = c.anneau_in * rng.randf_range(1.5, 2.1)
		corps.append(c)
		_lunes(i, rng.randi_range(1, 4), rng)
		a *= PAS_ORBITE * rng.randf_range(1.0, 1.2)
		rang += 1
	# Comètes : orbites très allongées.
	for k in rng.randi_range(2, 4):
		var ac: float = rng.randf_range(A_BASE * 3.0, a * 0.7)
		cometes.append({"nom": "Comète %d" % (k + 1), "a": ac, "e": rng.randf_range(0.7, 0.92),
			"periode": _annee(ac), "phase": rng.randf() * TAU, "omega": rng.randf() * TAU, "incl": rng.randf_range(-0.35, 0.35)})
	# Phases et inclinaisons.
	for c in corps:
		if int(c.parent) >= 0:
			c.phase = rng.randf() * TAU
			c.incl = rng.randf_range(-0.04, 0.04) if c.type != "lune" else rng.randf_range(-0.15, 0.15)


func _corps(type: String, nom: String, parent: int, a: float, r: float, _x: float) -> Dictionary:
	return {"type": type, "nom": nom, "parent": parent, "a": a, "rayon": r, "periode": _annee(a) if type != "lune" else 0.0,
		"phase": 0.0, "incl": 0.0, "graine": 0, "niveau": 0, "genre": "", "couleur": Color(0.6, 0.6, 0.6),
		"couleur2": Color(0.4, 0.4, 0.4), "anneaux": false, "anneau_in": 0.0, "anneau_out": 0.0}


# --- Le système solaire --------------------------------------------------------------------
# Échelle réduite, ordre respecté (choix du propriétaire) [PI] :
# - Soleil et géantes : rayons réels ÷ 25,4 (la Terre de 6 371 km devient 250 km) ;
# - corps solides : rayon le plus proche parmi ceux des carrés de ville (niveaux 5 à 8), sans
#   jamais inverser l'ordre ; plusieurs petits corps ont donc la même taille ;
# - distances au Soleil : 1 million de km × (distance réelle en UA)^0,6 ;
# - positions, années, jours, axes et tours des lunes : ceux de la date (ephemerides.gd) ; le
#   temps est le temps Unix, 1 s de jeu = 1 s réelle à la vitesse ×1 ;
# - lunes : direction réelle, distance resserrée, dans le bon ordre.
const REDUCTION := 25.4

# [nom, UA, inclinaison °, rayon réel km (géante) ou niveau, décalage de graine (−1 : géante), description]
const PLANETES := [
	["Mercure", 0.387, 7.0, 6, 1, "roche"],
	["Vénus", 0.723, 3.4, 8, 2, "désert de lave"],
	["Terre", 1.0, 0.0, 8, 0, "continents réels"],
	["Mars", 1.524, 1.85, 7, 4, "désert de rouille"],
	["Jupiter", 5.203, 1.3, 71492.0, -1, "géante gazeuse"],
	["Saturne", 9.58, 2.5, 60268.0, -1, "géante à anneaux"],
	["Uranus", 19.2, 0.8, 25559.0, -1, "géante de glace"],
	["Neptune", 30.05, 1.8, 24764.0, -1, "géante de glace"],
	["Pluton", 39.5, 17.2, 5, 11, "planète naine"],
]
# planète → [nom, distance en rayons de la planète, tour en jours (< 0 : rétrograde), niveau, décalage, description]
const LUNES := {
	"Terre": [["Lune", 15.0, 27.32166, 5, 3, "satellite de la Terre"]],
	"Jupiter": [["Io", 5.9, 1.769138, 5, 5, "lune volcanique"], ["Europe", 9.4, 3.551181, 5, 6, "lune de glace"],
		["Ganymède", 15.0, 7.154553, 6, 7, "lune"], ["Callisto", 26.3, 16.689017, 6, 8, "lune"]],
	"Saturne": [["Titan", 20.0, 15.945421, 6, 9, "lune à lacs de méthane"]],
	"Neptune": [["Triton", 14.3, -5.876854, 5, 10, "lune de glace"]],
}
const COULEURS := {
	"Jupiter": [Color(0.86, 0.74, 0.60), Color(0.62, 0.42, 0.28)], "Saturne": [Color(0.90, 0.80, 0.58), Color(0.78, 0.66, 0.44)],
	"Uranus": [Color(0.66, 0.86, 0.88), Color(0.60, 0.82, 0.86)], "Neptune": [Color(0.30, 0.46, 0.86), Color(0.22, 0.36, 0.76)],
}


const ANNEE_VRAIE := 365.25636 * 86400.0   # s


static func distance_ua(ua: float) -> float:
	return 1.0e9 * pow(ua, 0.6)


func _solaire() -> void:
	solaire = true
	nom = "Système solaire"
	var s := _corps("etoile", "Soleil", -1, 0.0, 696000.0e3 / REDUCTION, 1.0)
	s.couleur = Color(1.0, 0.95, 0.82)
	s["desc"] = "étoile"
	corps.append(s)
	for p in PLANETES:
		var i := corps.size()
		var geante: bool = int(p[4]) < 0
		var c := _corps("geante" if geante else "rocheuse", p[0], 0, distance_ua(p[1]), 0.0, 0.0)
		c.periode = ANNEE_VRAIE * pow(float(p[1]), 1.5)
		c.incl = deg_to_rad(float(p[2]))
		c["desc"] = p[5]
		if geante:
			c.rayon = float(p[3]) * 1000.0 / REDUCTION
			c.couleur = COULEURS[p[0]][0]
			c.couleur2 = COULEURS[p[0]][1]
			if p[0] == "Saturne":
				c.anneaux = true
				c.anneau_in = c.rayon * 1.24
				c.anneau_out = c.rayon * 2.27
		else:
			_solide(c, int(p[3]), int(p[4]))
		if p[0] == "Terre":
			maison = i
		corps.append(c)
		for l in LUNES.get(p[0], []):
			var m := _corps("lune", l[0], i, float(c.rayon) * float(l[1]), 0.0, 0.0)
			m.periode = float(l[2]) * Eph.JOUR
			m["desc"] = l[5]
			_solide(m, int(l[3]), int(l[4]))
			corps.append(m)
	ceinture = {"a0": distance_ua(2.1), "a1": distance_ua(3.3), "n": 3000, "graine": 101}
	for nc in Eph.COMETES:
		var q: Array = Eph.COMETES[nc]
		cometes.append({"nom": nc, "a": distance_ua(float(q[0]) / (1.0 - float(q[1]))), "e": q[1], "periode": float(q[6]) * Eph.JOUR,
			"phase": 0.0, "omega": 0.0, "incl": 0.0})


func _solide(c: Dictionary, niv: int, decal: int) -> void:
	c.graine = Gen.SOL + decal
	c.niveau = niv
	c.genre = Gen.SOLAIRES[Gen.SOL + decal][0]
	c.rayon = Gen.CARRE_M * float(1 << niv) * 2.0 / PI


static func _annee(a: float) -> float:
	return ANNEE_REF * pow(a / A_REF, 1.5)


## Graine d'un autre corps que la maison : au-delà de 100 000 (les graines des planètes
## seules vont de 0 à 99 999), donc jamais celle d'une planète déjà jouée.
static func _graine(g: int, i: int) -> int:
	return 100000 + absi(hash([g, i, "corps"])) % 900000


func _lunes(p: int, n: int, rng: RandomNumberGenerator) -> void:
	var rp: float = corps[p].rayon
	var a := rp * (rng.randf_range(5.0, 8.0) if corps[p].type == "rocheuse" else rng.randf_range(3.2, 4.5))
	var lettres := ["a", "b", "c", "d"]
	for k in n:
		var i := corps.size()
		var c := _corps("lune", "%s %s" % [corps[p].nom, lettres[k]], p, a, 0.0, 0.0)
		c.graine = _graine(graine, i)
		c.niveau = Gen.NIVEAU_MIN if corps[p].type == "rocheuse" or rng.randf() < 0.6 else Gen.NIVEAU_MIN + 1
		c.genre = "lune"
		c.rayon = Gen.CARRE_M * float(1 << int(c.niveau)) * 2.0 / PI
		c.periode = LUNE_ANNEE_MIN * pow(a / (rp * 5.0), 1.5) * rng.randf_range(0.9, 1.1)
		corps.append(c)
		a *= rng.randf_range(1.5, 1.9)


## Corps où l'on peut fonder des villes (rocheuses et lunes).
static func habitable(c: Dictionary) -> bool:
	return c.type == "rocheuse" or c.type == "lune"


## Indice du corps de graine et niveau donnés, ou -1.
func indice_de(g: int, niv: int) -> int:
	for i in corps.size():
		if habitable(corps[i]) and int(corps[i].graine) == g and int(corps[i].niveau) == niv:
			return i
	return -1


## Position du corps i au temps t (s), 64 bits, étoile à l'origine : [x, y, z].
func position(i: int, t: float) -> Array:
	if solaire:
		return positions(t)[i]
	var c: Dictionary = corps[i]
	if int(c.parent) < 0:
		return [0.0, 0.0, 0.0]
	var p := position(int(c.parent), t)
	var ang: float = float(c.phase) + TAU * fmod(t / float(c.periode), 1.0)
	var a: float = c.a
	var x := cos(ang) * a
	var z := sin(ang) * a
	var y := z * sin(float(c.incl))
	z *= cos(float(c.incl))
	return [float(p[0]) + x, float(p[1]) + y, float(p[2]) + z]


## Positions de tous les corps au temps t (les parents sont rangés avant leurs lunes).
func positions(t: float) -> Array:
	var o := []
	for i in corps.size():
		if not solaire:
			o.append(position(i, t))
			continue
		var c: Dictionary = corps[i]
		if int(c.parent) < 0:
			o.append([0.0, 0.0, 0.0])
		elif int(c.parent) == 0:
			o.append(_echelle(Eph.planete(c.nom, t)))
		else:
			var d := Eph.satellite(c.nom, t)
			var p: Array = o[int(c.parent)]
			var a: float = c.a
			o.append([p[0] + d[0] * a, p[1] + d[1] * a, p[2] + d[2] * a])
	return o


## UA → mètres du jeu : direction gardée, distance au Soleil resserrée.
static func _echelle(v: Array) -> Array:
	var r := norme(v)
	var k := distance_ua(r) / r
	return [v[0] * k, v[1] * k, v[2] * k]


## Axes du corps i au temps t (9 float, voir Eph.axes) ; fixes dans les systèmes au hasard.
func axes(i: int, t: float) -> Array:
	return Eph.axes(corps[i].nom, t) if solaire else Eph.IDENTITE


## Durée d'un tour du corps i sur lui-même (s) ; 0 : il ne tourne pas.
func tour(i: int) -> float:
	return Eph.tour(corps[i].nom) if solaire else 0.0


## Tracé de l'orbite de la planète i (système solaire).
func trace(i: int, t: float, n: int) -> PackedVector3Array:
	var o := PackedVector3Array()
	for v in Eph.trace(corps[i].nom, t, n):
		var q := _echelle(v)
		o.append(Vector3(q[0], q[1], q[2]))
	return o


## Position d'une comète au temps t (orbite de Kepler, étoile au foyer).
func position_comete(k: int, t: float) -> Array:
	var c: Dictionary = cometes[k]
	if solaire:
		return _echelle(Eph.comete(c.nom, t))
	var e: float = c.e
	var m: float = float(c.phase) + TAU * fmod(t / float(c.periode), 1.0)
	var ea := m
	for _it in 8:
		ea -= (ea - e * sin(ea) - m) / (1.0 - e * cos(ea))
	var a: float = c.a
	var px := a * (cos(ea) - e)
	var pz := a * sqrt(1.0 - e * e) * sin(ea)
	var om: float = c.omega
	var x := px * cos(om) - pz * sin(om)
	var z := px * sin(om) + pz * cos(om)
	var y := z * sin(float(c.incl))
	z *= cos(float(c.incl))
	return [x, y, z]


## Rayon de la plus grande orbite (cadrage de la vue d'ensemble).
func taille() -> float:
	var m := 0.0
	for c in corps:
		if int(c.parent) == 0:
			m = maxf(m, float(c.a))
	return m


static func moins(a: Array, b: Array) -> Array:
	return [float(a[0]) - float(b[0]), float(a[1]) - float(b[1]), float(a[2]) - float(b[2])]


static func norme(a: Array) -> float:
	return sqrt(float(a[0]) * float(a[0]) + float(a[1]) * float(a[1]) + float(a[2]) * float(a[2]))
