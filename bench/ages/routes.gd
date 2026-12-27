extends RefCounted
## Routes du camp, puis du village : de la terre tassée, maille par maille. Un bâtiment sert s'il est touché
## par une route qui mène à la grande tente (village.en_service). Une route se fait aussitôt. Avec l'Ingénierie
## civile (Âge III), les routes sont pavées et franchissent l'eau sur des ponts droits. Sans affichage.

const Monde := preload("res://bench/ages/monde.gd")
const Age3 := preload("res://bench/ages/age3.gd")
const LARGE_PONT := 1.9                # demi-largeur d'un pont, parapet compris (m)
const DETOUR := 2.5                    # un pont, si la route par la terre est … fois plus longue que la ligne droite
const DEPART := 5                      # mailles de route devant la grande tente, au premier jour [PI]
const AUTOUR := 4                      # mailles : un point sur un arbre ou sur l'eau prend la place libre voisine
const EFFACE := 1.3                    # m de part et d'autre du trait qui efface
const PIERRE := [0, 0, 1]              # pierre par maille neuve : rien à l'Âge I, une ensuite
const PAVEE := 2                       # une fois les routes pavées

var monde: Monde
var village                            # village.gd
var mailles := {}                      # Vector2i → true
var reliees := {}                      # celles d'où l'on atteint la grande tente en suivant la route
var ponts: Array[Dictionary] = []      # {a, b : mailles des deux rives, mailles : celles sur l'eau ; de, u, long, ha, hb, bombe : son tablier}


## Mailles du terrain d'un bâtiment (0), ou celles qui en font le tour (1).
func terrain(b: Dictionary, tour := 0) -> Array:
	var demi: Vector2 = village.cotes(b)
	var dehors := demi + Vector2.ONE * Monde.PAS * tour
	var out := []
	var a := monde.maille(b.pos - dehors)
	var z := monde.maille(b.pos + dehors)
	for y in range(a.y, z.y + 1):
		for x in range(a.x, z.x + 1):
			var d := (monde.centre(Vector2i(x, y)) - Vector2(b.pos)).abs()
			if d.x < dehors.x and d.y < dehors.y and (tour == 0 or d.x >= demi.x or d.y >= demi.y):
				out.append(Vector2i(x, y))
	return out


## Les mailles que prennent les bâtiments autour de celui-ci, sans lui, champs compris : on y marche, on ne s'y arrête pas.
func voisinage(b: Dictionary, r := 40.0) -> Dictionary:
	var out := {}
	for x in village.batiments.values():
		if x.n != b.n and x.pos.distance_to(b.pos) < r:
			for c in terrain(x):
				out[c] = true
	return out


## Une route venue de la grande tente passe-t-elle contre ce bâtiment ? En l : d'autres mailles que celles-là.
func touche(b: Dictionary, l := reliees) -> bool:
	return terrain(b, 1).any(func(c): return l.has(c))


## Parmi ces mailles, celles qui mènent à la grande tente, de proche en proche (coins compris).
func reseau(l := mailles) -> Dictionary:
	var vues := {}
	if not village.monte():
		return vues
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


## Ce que coûtent ces mailles ; celles qui sont déjà des routes restent acquises. Sur l'eau, le pont s'ajoute.
func prix(l: Array) -> Dictionary:
	var neuves := l.filter(func(c): return not mailles.has(c))
	var eau := neuves.filter(_sur_l_eau).size()
	var d := {}
	if pierre() * neuves.size() + eau > 0:
		d.pierre = pierre() * neuves.size() + int(Age3.PONT.pierre) * eau
	if eau > 0:
		d.bois = int(Age3.PONT.bois) * eau
	return d


func _sur_l_eau(c: Vector2i) -> bool:
	return not monde.terre_ferme(monde.centre(c))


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
	if village.sait("3D1"):
		var l := _par_un_pont(ca, _bout(b, a, non), non)
		if not l.is_empty():
			return l
	var cb := _bout(b, a, non, monde.morceau(ca))
	if cb.x < 0:   # a est dans un recoin fermé : on part d'ailleurs autour de lui
		cb = _bout(b, a, non)
		ca = _bout(a, b, non, monde.morceau(cb)) if cb.x >= 0 else cb
		if ca.x < 0:
			return []
	return monde.trajet(ca, cb, non.keys())


## La route qui franchit l'eau, quand la terre n'y mène pas ou fait un trop grand détour ; rien sinon.
func _par_un_pont(ca: Vector2i, cb: Vector2i, non: Dictionary) -> Array:
	if cb.x < 0:
		return []
	var droit := Vector2(cb - ca).length()
	if monde.morceau(ca) == monde.morceau(cb):
		var a_pied := monde.trajet(ca, cb, non.keys()).size()
		if a_pied > 0 and a_pied <= droit * DETOUR + 10.0:
			return []
	var l := monde.passer_l_eau(ca, cb, non.keys())
	var out := []
	var k := 0
	while k < l.size():
		if not _sur_l_eau(l[k]):
			out.append(l[k])
			k += 1
			continue
		var fin := k
		while fin < l.size() and _sur_l_eau(l[fin]):
			fin += 1
		var travee := ligne(l[k - 1], l[fin]) if k > 0 and fin < l.size() else []
		if travee.is_empty() or Vector2(l[fin] - l[k - 1]).length() * Monde.PAS > Age3.PONT_MAX \
				or travee.any(func(c): return non.has(c) or not (_sur_l_eau(c) or monde.libre(c))):
			return []
		out.append_array(travee.slice(1))
		k = fin + 1
	return out


## Mailles que traverse la ligne droite de a à b, bouts compris, sans jamais sauter en biais.
static func ligne(a: Vector2i, b: Vector2i) -> Array:
	var out := [a]
	var d := (b - a).abs()
	var pas := (b - a).sign()
	var c := a
	var ix := 0
	var iy := 0
	while c != b:
		if iy >= d.y or (ix < d.x and (1 + 2 * ix) * d.y < (1 + 2 * iy) * d.x):
			c.x += pas.x
			ix += 1
		else:
			c.y += pas.y
			iy += 1
		out.append(c)
	return out


## Les ponts que demandent ces mailles, dans l'ordre de la route.
func ponts_de(l: Array) -> Array:
	var out := []
	for k in l.size():
		if not _sur_l_eau(l[k]):
			continue
		if k > 0 and not _sur_l_eau(l[k - 1]):
			out.append({"a": l[k - 1], "b": l[k], "mailles": []})
		if not out.is_empty():
			out[-1].mailles.append(l[k])
			out[-1].b = l[mini(k + 1, l.size() - 1)]
	return out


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
	for p in ponts_de(l):
		_jeter(p)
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
	if l.is_empty():
		return l
	var garde := terrain(village.batiments[0], 1).filter(func(c): return mailles.has(c))
	return l.filter(func(c): return not c in garde) if garde.all(func(c): return c in l) else l


## Un pont touché s'en va tout entier.
func effacer(l: Array) -> void:
	l = l.duplicate()
	var avant := ponts.size()
	for p in ponts.duplicate():
		if p.mailles.any(func(c): return c in l):
			ponts.erase(p)
			monde.ponter(p.mailles, false)
			for c in p.mailles:
				if not c in l:
					l.append(c)
	for c in l:
		mailles.erase(c)
	if not l.is_empty():
		village.relier(l)
	if ponts.size() < avant:
		village.repecher()


# --- Sauvegarde ----------------------------------------------------------------------------

func ecrire() -> Array:
	var l := []
	for c in mailles:
		l.append_array([c.x, c.y])
	return l


## Pour chacun : ses deux rives, puis ses mailles.
func ecrire_ponts() -> Array:
	var out := []
	for p in ponts:
		var l := []
		for c in [p.a, p.b] + p.mailles:
			l.append_array([c.x, c.y])
		out.append(l)
	return out


## À appeler après monde.poser_grille.
func lire_ponts(d: Array) -> void:
	ponts.clear()
	for e in d:
		var l := []
		for k in range(0, e.size() - 1, 2):
			l.append(Vector2i(int(e[k]), int(e[k + 1])))
		_jeter({"a": l[0], "b": l[1], "mailles": l.slice(2)})


## Un pont : droit, d'une rive à l'autre, un peu bombé ; les bateaux passent dessous.
func _jeter(p: Dictionary) -> void:
	p.de = monde.centre(p.a)
	var d: Vector2 = monde.centre(p.b) - p.de
	p.long = d.length()
	p.u = d / p.long
	p.ha = float(monde.sol.call(p.de.x, p.de.y))
	p.hb = float(monde.sol.call(p.de.x + d.x, p.de.y + d.y))
	p.bombe = clampf(p.long * 0.05, 0.4, 1.4)
	ponts.append(p)
	monde.ponter(p.mailles, true)


## Hauteur du dessus de ce pont, à cette part de sa longueur.
static func tablier(p: Dictionary, k: float) -> float:
	return lerpf(p.ha, p.hb, k) + p.bombe * 4.0 * k * (1.0 - k) + 0.05


## Hauteur du pont qui passe à ce point, ou −INF.
func hauteur_pont(q: Vector2) -> float:
	for p in ponts:
		var d: Vector2 = q - p.de
		var t := d.dot(p.u)
		if t >= 0.0 and t <= p.long and absf(d.cross(p.u)) < LARGE_PONT:
			return tablier(p, t / p.long)
	return -INF


func lire(l: Array) -> void:
	mailles = {}
	for k in range(0, l.size() - 1, 2):
		mailles[Vector2i(int(l[k]), int(l[k + 1]))] = true
