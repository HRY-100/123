extends RefCounted
## Routes du camp, puis du village : de la terre tassée, maille par maille. Un bâtiment sert s'il est touché
## par une route qui mène à la grande tente (village.en_service). Une route se fait aussitôt. Sans affichage.

const Monde := preload("res://bench/ages/monde.gd")
const DEPART := 5                      # mailles de route devant la grande tente, au premier jour [PI]
const AUTOUR := 4                      # mailles : un point sur un arbre ou sur l'eau prend la place libre voisine
const EFFACE := 1.3                    # m de part et d'autre du trait qui efface
const PIERRE := [0, 0, 1]              # pierre par maille neuve : rien à l'Âge I, une ensuite
const PAVEE := 2                       # une fois les routes pavées

var monde: Monde
var village                            # village.gd
var mailles := {}                      # Vector2i → true
var reliees := {}                      # celles d'où l'on atteint la grande tente en suivant la route


## Mailles du terrain d'un bâtiment (0), ou celles qui en font le tour (1).
func terrain(b: Dictionary, tour := 0) -> Array:
	var demi: float = village.infos(b).demi
	var dehors := demi + Monde.PAS * tour
	var out := []
	var a := monde.maille(b.pos - Vector2.ONE * dehors)
	var z := monde.maille(b.pos + Vector2.ONE * dehors)
	for y in range(a.y, z.y + 1):
		for x in range(a.x, z.x + 1):
			var d := (monde.centre(Vector2i(x, y)) - Vector2(b.pos)).abs()
			var m := maxf(d.x, d.y)
			if m < dehors and (tour == 0 or m >= demi):
				out.append(Vector2i(x, y))
	return out


## Une route venue de la grande tente passe-t-elle contre ce bâtiment ? En l : d'autres mailles que celles-là.
func touche(b: Dictionary, l := reliees) -> bool:
	return terrain(b, 1).any(func(c): return l.has(c))


## Parmi ces mailles, celles qui mènent à la grande tente, de proche en proche (coins compris).
func reseau(l := mailles) -> Dictionary:
	var vues := {}
	var bord := terrain(village.batiments[0], 1).filter(func(c): return l.has(c))
	for c in bord:
		vues[c] = true
	while not bord.is_empty():
		var c: Vector2i = bord.pop_back()
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var q := c + Vector2i(dx, dy)
				if l.has(q) and not vues.has(q):
					vues[q] = true
					bord.append(q)
	return vues


## Pierre pour une maille neuve, en ce moment.
func pierre() -> int:
	return PAVEE if village.sait("3D1") else PIERRE[mini(village.age, PIERRE.size() - 1)]


## Ce que coûtent ces mailles ; celles qui sont déjà des routes restent acquises.
func prix(l: Array) -> Dictionary:
	var n: int = pierre() * l.filter(func(c): return not mailles.has(c)).size()
	return {"pierre": n} if n > 0 else {}


## La même question pour un bâtiment que l'on s'apprête à poser.
func toucherait(type: String, p: Vector2) -> bool:
	return touche({"type": type, "pos": p})


# --- Tracer --------------------------------------------------------------------------------

## La route de a à b : elle contourne l'eau, les arbres et les bâtiments. Un bout posé sur un bâtiment
## s'arrête contre lui. Rien si l'on ne peut pas y aller.
func trace(a: Vector2, b: Vector2) -> Array:
	var non := {}
	for x in village.batiments.values():
		if x.type != "palissade":
			for c in terrain(x):
				non[c] = true
	var ca := _bout(a, b, non)
	if ca.x < 0:
		return []
	var cb := _bout(b, a, non, monde.morceau(ca))
	if cb.x < 0:   # a est dans un recoin fermé : on part d'ailleurs autour de lui
		cb = _bout(b, a, non)
		ca = _bout(a, b, non, monde.morceau(cb)) if cb.x >= 0 else cb
		if ca.x < 0:
			return []
	return monde.trajet(ca, cb, non.keys())


## Maille où commence ou finit la route au point p ; z : seulement dans ce morceau de terre.
func _bout(p: Vector2, vers: Vector2, non: Dictionary, z := 0) -> Vector2i:
	var ici := monde.maille(p)
	var l := [ici]
	var bon := func(c: Vector2i) -> bool: return monde.libre(c) and not non.has(c) and (z == 0 or monde.morceau(c) == z)
	if not bon.call(ici):
		l = []
		for x in village.batiments.values():
			if x.type != "palissade" and ici in terrain(x):
				l = terrain(x, 1)
		if l.is_empty():
			for dy in range(-AUTOUR, AUTOUR + 1):
				for dx in range(-AUTOUR, AUTOUR + 1):
					l.append(ici + Vector2i(dx, dy))
	var mieux := Vector2i(-1, -1)
	var dmin := INF
	for c in l:
		if bon.call(c):
			var d := monde.centre(c).distance_to(p) * 2.0 + monde.centre(c).distance_to(vers)
			if d < dmin:
				dmin = d
				mieux = c
	return mieux


## Ajoute ces mailles, sans rien payer (voir village.tracer) ; rend celles qui n'étaient pas déjà des routes.
func poser(l: Array) -> Array:
	var neuves := l.filter(func(c): return not mailles.has(c))
	for c in neuves:
		mailles[c] = true
	if not neuves.is_empty():
		village.relier(neuves)
	return neuves


## Mène une route jusqu'à ce bâtiment, depuis la plus proche de celles qui viennent de la grande tente.
func desservir(b: Dictionary) -> void:
	if touche(b) or reliees.is_empty():
		return
	var but := Vector2.INF
	for c in reliees:
		var q := monde.centre(c)
		if but == Vector2.INF or q.distance_squared_to(b.pos) < but.distance_squared_to(b.pos):
			but = q
	poser(trace(b.pos, but))


# --- Effacer -------------------------------------------------------------------------------

## Mailles de route sous le trait de a à b. La grande tente garde toujours la sienne : le camp a un dépôt.
func sous(a: Vector2, b: Vector2) -> Array:
	var l := mailles.keys().filter(func(c): return Geometry2D.get_closest_point_to_segment(monde.centre(c), a, b).distance_to(monde.centre(c)) < EFFACE)
	var garde := terrain(village.batiments[0], 1).filter(func(c): return mailles.has(c))
	return l.filter(func(c): return not c in garde) if garde.all(func(c): return c in l) else l


func effacer(l: Array) -> void:
	for c in l:
		mailles.erase(c)
	if not l.is_empty():
		village.relier(l)


# --- Sauvegarde ----------------------------------------------------------------------------

func ecrire() -> Array:
	var l := []
	for c in mailles:
		l.append_array([c.x, c.y])
	return l


func lire(l: Array) -> void:
	mailles = {}
	for k in range(0, l.size() - 1, 2):
		mailles[Vector2i(int(l[k]), int(l[k + 1]))] = true
