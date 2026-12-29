extends "res://bench/gestion/relief.gd"
## Plan du camp dans Gestion : la rivière, les ressources, les bâtiments, les bêtes et les personnes,
## colorés par l'information choisie. Pas de quartiers ici : des lieux de 60 m, nommés d'après la
## grande tente (« Nord-est, 80 m »). Un jour passé, chaque lieu prend la couleur qu'il avait.

const Monde := preload("res://bench/ages/monde.gd")
const Age3 := preload("res://bench/ages/age3.gd")
const Age5 := preload("res://bench/ages/age5.gd")
const Village := preload("res://bench/ages/village.gd")
const LIEU := 60.0
const CADRE_MIN := Vector2(330, 185)      # en unités du plan
const PERSONNE := 100000                  # objet : n° de bâtiment, ou PERSONNE + n° de personne
const TOITS := ["tente", "abri", "hutte", "maison", "fermette", "logis"]   # dessinés avec un toit pointu
const NON := Color("#f0693f")
const OUI := Color("#4f8fd6")
const VENTS := [["Est", "E"], ["Est-sud-est", "ESE"], ["Sud-est", "SE"], ["Sud-sud-est", "SSE"], ["Sud", "S"], ["Sud-sud-ouest", "SSO"], ["Sud-ouest", "SO"], ["Ouest-sud-ouest", "OSO"],
	["Ouest", "O"], ["Ouest-nord-ouest", "ONO"], ["Nord-ouest", "NO"], ["Nord-nord-ouest", "NNO"], ["Nord", "N"], ["Nord-nord-est", "NNE"], ["Nord-est", "NE"], ["Est-nord-est", "ENE"]]
const _PROCHE := [["Près d'un dépôt", Briques.PORTEE[2]], ["À 30 m", Briques.PORTEE[1]], ["À plus de 60 m", Briques.PORTEE[0]]]

## information : nom, icône, chiffre (chiffres_camp.gd), légende, ce que valent ses lieux (format), titre de leur liste.
static var CALQUES := {
	"ouvrage": {"nom": "Sans ouvrage", "ic": "oisif", "fait": "oisifs", "leg": [["Sans ouvrage", NON], ["À l'ouvrage", OUI]], "f": "n", "ou": "Où elles attendent"},
	"logement": {"nom": "Places pour dormir", "ic": "home", "fait": "places", "leg": [["Habitation", OUI], ["En chantier", NON]], "f": "n", "ou": "Où l'on dort"},
	"nourriture": {"nom": "Nourriture", "ic": "viande", "fait": "nourriture", "leg": _PROCHE, "f": "n", "ou": "Où en trouver"},
	"bois": {"nom": "Bois", "ic": "bois", "fait": "bois", "leg": _PROCHE, "f": "n", "ou": "Où en trouver"},
	"pierre": {"nom": "Pierre", "ic": "pierre", "fait": "pierre", "leg": _PROCHE, "f": "n", "ou": "Où en trouver"},
	"distance": {"nom": "Chemin du dépôt", "ic": "walk", "fait": "distance", "leg": _PROCHE, "f": "d", "ou": "Les trajets les plus longs"},
	"betes": {"nom": "Bêtes", "ic": "chevre", "fait": "betes", "leg": [["Gardées", OUI], ["Sauvages", NON]], "f": "n", "ou": "Où elles vivent"},
	"zones": {"nom": "Zones", "ic": "zone", "fait": "zones", "leg": [], "f": "n", "ou": "Où l'on s'est installé"},
	"champs": {"nom": "Champs", "ic": "epi", "fait": "champs", "leg": [["Champ en terre fertile", OUI], ["Champ en terre pauvre", NON]], "f": "n", "ou": "Où sont les champs"},
}
const RES := {"nourriture": Monde.RES_NOURRITURE, "bois": Monde.RES_BOIS, "pierre": Monde.RES_PIERRE}

var camp
var calque := "ouvrage"
var jour := -1              # jour revu, ou -1
var _d := {}
var _sol: ImageTexture
var _arbres: ArrayMesh
var _cle_arbres := ""
var _dessines: Array = []   # du fond vers l'avant : [profondeur, genre, donnée, couleur]
var _ids := PackedInt32Array()   # objets, dans l'ordre des rangs que rend _trouver


## Dès l'Âge V, la pierre est du fer ; à l'Âge VI, de l'acier, et le bois du charbon.
static func nommer() -> void:
	CALQUES.pierre.nom = Village.nom_res("pierre").capitalize()
	CALQUES.pierre.ic = Village.nom_res("pierre")
	CALQUES.bois.nom = Village.nom_res("bois").capitalize()
	CALQUES.bois.ic = Village.nom_res("bois")


func _init(c) -> void:
	camp = c
	super(Node2D.new())
	_fond.draw.connect(_peindre)
	cote_q = LIEU
	nom_bas = 0.2   # la grande tente est au milieu du sien
	var cote: float = camp.monde.cote
	var s: Vector2 = camp.monde.site
	par_cote = ceili((cote * 0.5 + maxf(absf(s.x), absf(s.y))) / LIEU - 0.5) * 2 + 1
	origine = s - Vector2.ONE * LIEU * par_cote * 0.5   # la grande tente est au milieu de son lieu
	_etendue = Rect2(-cote, -cote * 0.5, cote * 2.0, cote)


## Montre tout ce que le camp occupe.
func cadrer() -> void:
	var r := Rect2(_vu(camp.monde.site), Vector2.ZERO)
	for b in camp.village.batiments.values():
		r = r.expand(_vu(b.pos))
	for p in camp.gens.gens:
		r = r.expand(_vu(p.pos))
	r = r.grow(24.0)
	var manque := (CADRE_MIN - r.size).max(Vector2.ZERO) * 0.5
	_cadre = Rect2(r.position - manque, r.size + manque * 2.0)
	zoom = 1.0
	zoom_min = minf(1.0, minf(_cadre.size.x / _etendue.size.x, _cadre.size.y / _etendue.size.y))
	_dec = Vector2.ZERO
	_borner()


static func _vu(p: Vector2, h := 0.0) -> Vector2:
	return _p(p.x, p.y, h)


## d : {calque, quartier, objet} et, pour un jour passé, {jour, valeurs (par lieu), bati (Callable)}.
func regler(d: Dictionary) -> void:
	_d = d
	calque = d.calque
	quartier = d.quartier
	jour = d.get("jour", -1)
	libre = jour < 0
	if _sol == null:
		_faire_sol()
	_planter_arbres()
	_dessines = []
	_ids = PackedInt32Array()
	for b in camp.village.batiments.values():
		if libre or d.bati.call(b.n):
			_dessines.append([b.pos.x + b.pos.y, "bat", b, _couleur_bat(b)])
	if libre:
		for g in camp.monde.gisements.values():
			if g.genre != "arbre":
				_dessines.append([g.pos.x + g.pos.y, "res", g, _couleur_res(g)])
	_dessines.sort_custom(func(a, b): return a[0] < b[0])
	for x in _dessines:
		if x[1] == "bat" and libre:
			_ids.append(x[2].n)
	if libre:
		for p in camp.gens.gens:
			_ids.append(PERSONNE + p.n)
	objet = _ids.find(d.objet) if d.objet >= 0 else -1
	_fond.queue_redraw()
	_dessus.queue_redraw()


func objet_en(rang: int) -> int:
	return _ids[rang]


func _process(_dt: float) -> void:   # les personnes marchent
	if is_visible_in_tree() and libre and not camp.arrete():
		_dessus.queue_redraw()


# --- Couleurs -----------------------------------------------------------------------------

static func _muet() -> Color:
	return Kit.FOND.lerp(Kit.TEXTE, 0.3)


## D'autant plus clair que c'est près d'un dépôt : 30 m est l'objectif.
static func teinte_loin(m: float) -> Color:
	return Briques.rampe(Briques.PORTEE, 1.0 - clampf(m / 60.0, 0.0, 1.0))


## Du bord du dépôt le plus proche qui prend ce genre de charge (m), à vol d'oiseau.
func loin_de(p: Vector2, genre: String) -> float:
	var v = camp.village
	var d := INF
	for b in v.batiments.values():
		if v.en_service(b) and genre in v.infos(b).depots:
			d = minf(d, p.distance_to(v.centre(b)) - v.rayon_depot(b))
	return maxf(d, 0.0)


func _couleur_loin(p: Vector2, genre: String) -> Color:
	return teinte_loin(loin_de(p, genre))


func _couleur_bat(b: Dictionary) -> Color:
	var info: Dictionary = camp.village.infos(b)
	if libre and b.fini and not camp.village.en_service(b):   # aucune route ne le touche
		return Kit.MAUVAIS
	match calque:
		"zones":
			for z in Age3.ZONES.values():
				if b.type == z.bat:
					return z.couleur
		"logement":
			if info.loge > 0:
				return OUI if b.fini or not libre else NON
		"champs":
			if b.type == "parcelles":
				return OUI if b.fertile else NON
		"betes":
			if b.type in ["enclos", "ferme", "prairie"]:
				return OUI
		"nourriture", "bois", "pierre", "distance":   # les dépôts qui servent
			if (info.depots as Array).any(func(x): return calque == "distance" or Monde.GENRES[x].res == RES[calque]):
				return Kit.IVOIRE
	return Kit.FOND.lerp(Kit.TEXTE, 0.42)


func _couleur_res(g: Dictionary) -> Color:
	return _couleur_loin(g.pos, g.genre) if RES.get(calque, "") == Monde.GENRES[g.genre].res else _muet()


# --- Dessin -------------------------------------------------------------------------------

func _faire_sol() -> void:
	var h: PackedFloat32Array = camp.hud.hauteurs
	var n := int(sqrt(h.size()))
	var im := Image.create_empty(n, n, false, Image.FORMAT_RGB8)
	var eau := Kit.FOND.lerp(Color("#1f6ca6"), 0.42)
	var terre := Kit.FOND.lerp(Kit.TEXTE, 0.1)
	var mont := Kit.FOND.lerp(Kit.TEXTE, 0.22)
	for i in h.size():
		@warning_ignore("integer_division")
		im.set_pixel(i % n, i / n, eau if h[i] < -0.6 else terre.lerp(mont, clampf(h[i] / 22.0, 0.0, 1.0)))
	_sol = ImageTexture.create_from_image(im)


## Les arbres, en un seul maillage, refait quand l'un d'eux disparaît ou que ce qu'il montre change.
func _planter_arbres() -> void:
	var montre := calque == "bois" and libre
	var cle := "%d|%s|%s" % [camp.monde.gisements.size(), montre, camp.village.batiments.values().filter(func(b): return camp.village.en_service(b) and "arbre" in camp.village.infos(b).depots).map(func(b): return b.n) if montre else ""]
	if cle == _cle_arbres:
		return
	_cle_arbres = cle
	var l := []
	for g in camp.monde.gisements.values():
		if g.genre == "arbre":
			l.append([g.pos.x + g.pos.y, g.pos])
	l.sort_custom(func(a, b): return a[0] < b[0])
	var pts := PackedVector3Array()
	var cols := PackedColorArray()
	var vert := Kit.FOND.lerp(Color("#6f8f4a"), 0.42)
	for x in l:
		var o := _vu(x[1])
		var c := _couleur_loin(x[1], "arbre") if montre else vert
		for k in [[-2.3, 0.6, 0.72], [2.3, 0.6, 0.86], [0.0, -7.0, 1.12]]:
			pts.append(Vector3(o.x + k[0], o.y + k[1], 0.0))
			cols.append(Color(c.r * k[2], c.g * k[2], c.b * k[2]))
	_arbres = ArrayMesh.new()
	if pts.is_empty():
		return
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = pts
	t[Mesh.ARRAY_COLOR] = cols
	_arbres.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)


func _peindre() -> void:
	if _d.is_empty():
		return
	var cote: float = camp.monde.cote
	_fond.draw_set_transform_matrix(Transform2D(Vector2(1.0, 0.5), Vector2(-1.0, 0.5), Vector2.ZERO))   # du sol au plan
	_fond.draw_texture_rect(_sol, Rect2(-cote * 0.5, -cote * 0.5, cote, cote), false)
	if libre and calque == "champs" and camp.village.sait("C1"):
		for f in camp.monde.fertiles:
			_fond.draw_circle(f.pos, f.r, Color("#8fbf4d", 0.34))
	for q in camp.village.royaume.charbon if libre else []:   # la place gardée d'une mine
		_fond.draw_circle(q, Age5.CHARBON_R, Color("#15120f", 0.8))
		_fond.draw_arc(q, Age5.CHARBON_R, 0.0, TAU, 32, Color(Kit.TEXTE, 0.7), 1.2)
	for q in camp.village.royaume.petrole if libre else []:   # et celle d'un puits
		_fond.draw_circle(q, Age5.CHARBON_R, Color("#15120f", 0.8))
		_fond.draw_arc(q, Age5.CHARBON_R, 0.0, TAU, 32, Color("#e0a33a"), 1.8)
	if libre and camp.hud.fond_zones:
		_fond.draw_texture_rect(camp.hud.fond_zones, Rect2(-cote * 0.5, -cote * 0.5, cote, cote), false, Color(1, 1, 1, 1.0 if calque == "zones" else 0.4))
	if libre:
		for m in camp.village.routes.mailles:
			_fond.draw_rect(Rect2(camp.monde.centre(m) - Vector2.ONE * Monde.PAS * 0.5, Vector2.ONE * Monde.PAS), Kit.FOND.lerp(Kit.TEXTE, 0.36))
		for v in camp.village.vapeur.voies.values():   # les voies ferrées
			_fond.draw_polyline(PackedVector2Array(v.pts), Kit.FOND.lerp(Kit.TEXTE, 0.75), 1.6)
	if not libre:   # ce que valait chaque lieu ce jour-là
		var v: PackedFloat32Array = _d.valeurs
		for q in v.size():
			if not is_nan(v[q]) and (v[q] > 0.0 or calque == "distance"):
				_fond.draw_rect(Rect2(_coin(q) + Vector2.ONE, Vector2.ONE * (LIEU - 2.0)), Color(couleur_lieu(q, v), 0.55))
	_fond.draw_set_transform_matrix(Transform2D.IDENTITY)
	if _arbres and _arbres.get_surface_count() > 0:
		_fond.draw_mesh(_arbres, null)
	var repaire = camp.combat.repaire
	if libre and repaire.debout():
		_bloc(repaire.pos, Vector2.ONE * Monde.PAS * 5.5, 5.0, camp.commandes.ENNEMI)
	for x in _dessines:
		match x[1]:
			"bat": _batiment(x[2], x[3])
			"res":
				var o := _vu(x[2].pos)
				var r := 3.4 if x[2].genre != "poisson" else 2.6
				_fond.draw_colored_polygon([o + Vector2(-r, 0), o + Vector2(0, -r * 1.25), o + Vector2(r, 0), o + Vector2(0, r * 0.55)], x[3])


## Couleur d'un lieu, un jour passé.
func couleur_lieu(_q: int, v: PackedFloat32Array) -> Color:
	if calque == "distance":
		return teinte_loin(v[_q])
	if calque in ["ouvrage", "champs", "zones"]:
		return NON if calque == "ouvrage" else OUI
	var mx := 0.001
	for x in v:
		if not is_nan(x):
			mx = maxf(mx, x)
	return Briques.rampe(Briques.PORTEE, 0.3 + 0.7 * v[_q] / mx)


## Demi-côtés et hauteur dessinés : tout son terrain, contre ceux des voisins.
func _taille(b: Dictionary) -> Array:
	var info: Dictionary = camp.village.infos(b)
	var plat: bool = info.barre == 0.0
	return [Vector2.ONE * float(info.barre) * 0.95 if b.type in ["tente", "palissade"] else camp.village.cotes(b) * 0.97, 0.6 if plat else maxf(info.haut * 1.5, 2.4)]


func _batiment(b: Dictionary, c: Color) -> void:
	var t := _taille(b)
	var p: Vector2 = camp.village.centre(b)
	var r: Vector2 = t[0]
	var h: float = t[1]
	if not b.fini and libre:
		c = Color(c, 0.55)
		h *= 0.35 + 0.65 * float(b.fait)
	_bloc(p, r, h, c, b.type in TOITS)


## Un cube posé là, ou un toit pointu.
func _bloc(p: Vector2, r: Vector2, h: float, c: Color, toit := false) -> void:
	var o := _vu(p)
	var b := r + Vector2.ONE * 0.6   # son ombre
	_fond.draw_colored_polygon([_p(p.x - b.x, p.y - b.y), _p(p.x + b.x, p.y - b.y), _p(p.x + b.x, p.y + b.y), _p(p.x - b.x, p.y + b.y)], Color(0, 0, 0, 0.3))
	var g := _p(p.x - r.x, p.y + r.y)
	var a := _p(p.x + r.x, p.y + r.y)
	var d := _p(p.x + r.x, p.y - r.y)
	if toit:
		var s := o + Vector2(0.0, -h * 1.5)
		_fond.draw_colored_polygon([g, a, s], c)
		_fond.draw_colored_polygon([a, d, s], c * Color(0.68, 0.68, 0.68, 1.0))
		return
	var f := _p(p.x - r.x, p.y - r.y)
	var m := Vector2(0.0, -h)
	_fond.draw_colored_polygon([f + m, d + m, a + m, g + m], c)
	if h > 1.0:
		_fond.draw_colored_polygon([g, a, a + m, g + m], c * Color(0.78, 0.78, 0.78, 1.0))
		_fond.draw_colored_polygon([a, d, d + m, a + m], c * Color(0.6, 0.6, 0.6, 1.0))


func _couleur_bete(a: Dictionary) -> Color:
	if calque == "betes":
		return NON if Monde.sauvage(a) else OUI
	return _couleur_loin(a.pos, "viande") if calque == "nourriture" and a.espece == "cerf" else _muet()


## Bêtes et personnes, par-dessus tout ; les personnes sont toujours assez grandes pour être cliquées.
func _dessiner_plus() -> void:
	if not libre:
		return
	for a in camp.monde.animaux:
		if not a.mort and a.lieu >= 0:   # une bête attelée suit la personne qui mène le chariot
			_dessus.draw_circle(_ecran(a.pos.x, a.pos.y, 1.0), clampf(1.7 * _fond.scale.x, 2.0, Briques.t(5)), _couleur_bete(a), true, -1.0, true)
	var r := Briques.t(5.5)
	for c in camp.village.convois():   # carrées : ce ne sont pas des personnes
		if c.etat != "loin":
			_dessus.draw_rect(Rect2(_ecran(c.pos.x, c.pos.y, 1.0) - Vector2.ONE * r, Vector2.ONE * r * 2.0), Kit.BON)
	for p in camp.gens.gens:
		var o := _ecran(p.pos.x, p.pos.y, 1.0)
		var c := Kit.TEXTE
		if calque == "ouvrage":
			c = NON if camp.gens.attend(p) else (OUI if p.obeit() else _muet())
		elif calque == "zones":
			c = OUI if p.habitant > 0 else _muet()
		elif calque == "distance":
			var l: Array = camp.gestion.trajet(p)
			if not l.is_empty():
				c = teinte_loin(l[0])
				_dessus.draw_dashed_line(_ecran(l[1].x, l[1].y), _ecran(l[2].x, l[2].y), Color(c, 0.7), 2.0, 6.0)
			else:
				c = _muet()
		_dessus.draw_circle(o, r + Briques.t(1.8), Kit.FOND, true, -1.0, true)
		_dessus.draw_circle(o, r, c, true, -1.0, true)


# --- Ce que la souris touche ----------------------------------------------------------------

func _trouver(q: Vector2) -> int:
	var r := Briques.t(9) / _fond.scale.x
	for i in range(_ids.size() - 1, -1, -1):
		if _ids[i] >= PERSONNE:
			var p = camp.gens.personne(_ids[i] - PERSONNE)
			if p != null and _vu(p.pos, 1.0).distance_to(q) < r:
				return i
		elif Geometry2D.is_point_in_polygon(q, _contour(i)):
			return i
	return -1


func _contour(o: int) -> PackedVector2Array:
	if o >= _ids.size():
		return PackedVector2Array()
	var pts := PackedVector2Array()
	if _ids[o] >= PERSONNE:
		var p = camp.gens.personne(_ids[o] - PERSONNE)
		if p != null:
			var r := Briques.t(10) / maxf(_fond.scale.x, 0.001)
			for k in 25:
				pts.append(_vu(p.pos, 1.0) + Vector2.from_angle(TAU * k / 24.0) * r)
		return pts
	var b: Dictionary = camp.village.batiments.get(_ids[o], {})
	if b.is_empty():
		return pts
	var t := _taille(b)
	var p: Vector2 = camp.village.centre(b)
	var r: Vector2 = t[0]
	var m := Vector2(0.0, -float(t[1]))
	if b.type in TOITS:
		return [_p(p.x - r.x, p.y + r.y), _p(p.x + r.x, p.y + r.y), _p(p.x + r.x, p.y - r.y), _vu(p) + m * 1.5, _p(p.x - r.x, p.y + r.y)]
	return [_p(p.x - r.x, p.y + r.y), _p(p.x + r.x, p.y + r.y), _p(p.x + r.x, p.y - r.y), _p(p.x + r.x, p.y - r.y) + m, _p(p.x - r.x, p.y - r.y) + m, _p(p.x - r.x, p.y + r.y) + m, _p(p.x - r.x, p.y + r.y)]


func _quartier_de(o: int) -> int:
	if _ids[o] >= PERSONNE:
		var p = camp.gens.personne(_ids[o] - PERSONNE)
		return quartier_en(p.pos) if p else -1
	return quartier_en(camp.village.batiments[_ids[o]].pos) if camp.village.batiments.has(_ids[o]) else -1


func _dire(o: int) -> String:
	if _ids[o] >= PERSONNE:
		var p = camp.gens.personne(_ids[o] - PERSONNE)
		return "%s\n%s" % [p.nom, camp.gens.activite(p)] if p else ""
	var b: Dictionary = camp.village.batiments.get(_ids[o], {})
	if b.is_empty():
		return ""
	return "%s\n%s" % [camp.village.infos(b).nom, camp.hud._etat_batiment(b)]


# --- Les lieux --------------------------------------------------------------------------------

func _habite(q: int) -> bool:
	var c := _coin(q) + Vector2.ONE * LIEU * 0.5
	var m: float = camp.monde.cote * 0.5
	return absf(c.x) < m and absf(c.y) < m


## [direction, abréviation, mètres] depuis la grande tente ; mètres 0 : autour d'elle.
func _ou(q: int) -> Array:
	var c: Vector2 = _coin(q) + Vector2.ONE * LIEU * 0.5 - camp.monde.site
	var m := roundi(c.length() / 10.0) * 10
	return VENTS[posmod(roundi(c.angle() / TAU * 16.0), 16)] + [m]


func nom_lieu(q: int) -> String:
	var x := _ou(q)
	return ["", "Autour de la tente", "Autour de la maison commune", "Autour du centre"][mini(camp.village.age, 3)] if x[2] == 0 else "%s, %d m" % [x[0], x[2]]


func _etiquettes() -> Array:
	var o := []
	for q in _d.get("lieux", []):
		var x := _ou(q)
		o.append([q, ["", "La tente", "La maison", "Le centre"][mini(camp.village.age, 3)] if x[2] == 0 else "%s %d m" % [x[1], x[2]]])
	return o
