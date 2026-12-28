extends RefCounted
## Monde du camp (Âge I) : ce que les personnes récoltent, ce qui leur barre la route, les chemins
## et les animaux. Rien ici ne touche à l'affichage : le test s'en sert sans image.
## Positions en mètres, à plat (x, z). Les nombres marqués [PI] sont proposés, à ajuster.

const PAS := 2.0                 # maille des chemins (m)
const RES_NOURRITURE := "nourriture"
const RES_BOIS := "bois"
const RES_PIERRE := "pierre"

## Ce qui se récolte. reste : quantité au départ ; bord : distance où l'on se tient ; monde : places.
const GENRES := {
	"arbre": {"res": RES_BOIS, "nom": "Arbre", "faire": "Couper du bois", "reste": 60, "bord": 1.15, "monde": 4, "outil": "hache", "geste": "hache", "charge": "bois"},
	"baies": {"res": RES_NOURRITURE, "nom": "Buisson à baies", "faire": "Cueillir des baies", "reste": 125, "bord": 1.75, "monde": 5, "outil": "", "geste": "cueillir", "charge": "baies"},
	"pierre": {"res": RES_PIERRE, "nom": "Affleurement de pierre", "faire": "Ramasser de la pierre", "reste": 250, "bord": 2.05, "monde": 6, "outil": "pic", "geste": "pic", "charge": "pierre"},
	"poisson": {"res": RES_NOURRITURE, "nom": "Poissons", "faire": "Pêcher à la lance", "reste": 200, "bord": 3.2, "monde": 4, "outil": "lance", "geste": "pecher", "charge": "poisson"},
	"viande": {"res": RES_NOURRITURE, "nom": "Gibier abattu", "faire": "Prendre la viande", "reste": 100, "bord": 1.25, "monde": 4, "outil": "pic", "geste": "cueillir", "charge": "viande"},
	# Produits dans un bâtiment (village.gd), jamais posés sur la carte.
	"grain": {"res": RES_NOURRITURE, "nom": "Grain", "faire": "Cultiver", "reste": 0, "bord": 0.0, "monde": 2, "outil": "", "geste": "cueillir", "charge": "grain"},
	"lait": {"res": RES_NOURRITURE, "nom": "Lait et viande", "faire": "Élever", "reste": 0, "bord": 0.0, "monde": 4, "outil": "", "geste": "cueillir", "charge": "lait"},
}
const TENTE := Vector2(0.0, -2.6)      # centre de la tente, depuis le milieu du camp
const TENTE_R := 4.5
const DEPOT_R := 5.5                   # cercle où l'on dépose
const FEU := Vector2(0.0, 4.3)
const FEU_R := 1.7
const VIE_CERF := 3                    # coups de lance [PI]
const VIANDE_CHEVRE := 60              # [PI] ; un cerf : GENRES.viande.reste
const POCHE := 60                      # mailles : moins que cela, un morceau fermé est une poche
const SORTIR := 6                      # mailles : jusqu'où l'on se faufile hors d'une poche
const FERTILE_R := 17.0                # rayon d'une terre fertile (m) [PI]
const FOND := -1.2                     # hauteur du fond où un bateau passe (m) ; l'eau est à −1
const MOUILLER := 12                   # mailles : jusqu'où un navire attend de son quai
const ECART_NAVIRES := 5.0             # entre deux navires au mouillage, d'axe en axe (m)

var N := 64
var cote := 768.0                      # côté de la carte (m)
var sol := Callable()                  # (x, z) → hauteur
var site := Vector2.ZERO               # milieu du camp
var gisements := {}                    # n° → {genre, pos, reste, …}
var animaux: Array[Dictionary] = []
var fertiles: Array[Dictionary] = []   # terres fertiles : {pos, r}
var _suivant := 1
var _seaux := {}                       # case de 8 m → numéros
var _cotes := 0                        # mailles par côté
var _terre := PackedByteArray()        # 1 : on peut y marcher (eau et pentes exclues)
var _poches := 0                       # petits morceaux fermés, numérotés après les autres
var _bloque := PackedByteArray()       # nombre d'obstacles posés sur la maille
var _zone := PackedInt32Array()        # morceaux de terre reliés entre eux
var _alias := {}
var _grille := AStarGrid2D.new()
var _eau: AStarGrid2D = null           # chemins des bateaux ; sondés au premier besoin
var ponts := {}                        # mailles sur l'eau où un pont fait passer
var paves := {}                        # mailles de route pavée : on y va plus vite, on les préfère
var alea := RandomNumberGenerator.new()


# --- Création --------------------------------------------------------------------------

## Mailles où l'on peut marcher, rangées a à b. Calcul pur, fait sur les autres cœurs.
func calcul_terre(a: int, b: int) -> PackedByteArray:
	var n := int(cote / PAS)
	var out := PackedByteArray()
	out.resize((b - a) * n)
	for z in range(a, b):
		var wz := (z + 0.5) * PAS - cote * 0.5
		for x in n:
			var wx := (x + 0.5) * PAS - cote * 0.5
			var h: float = sol.call(wx, wz)
			var bon := h > -0.55 and x > 0 and z > 0 and x < n - 1 and z < n - 1
			if bon and h != 0.0:
				bon = absf(float(sol.call(wx + PAS, wz)) - h) < 1.5 and absf(float(sol.call(wx, wz + PAS)) - h) < 1.5 \
					and absf(float(sol.call(wx - PAS, wz)) - h) < 1.5 and absf(float(sol.call(wx, wz - PAS)) - h) < 1.5
			out[(z - a) * n + x] = int(bon)
	return out


## Pose la grille des chemins ; terre : bandes de calcul_terre, dans l'ordre.
func poser_grille(terre: Array) -> void:
	_cotes = int(cote / PAS)
	_terre = PackedByteArray()
	for b in terre:
		_terre.append_array(b)
	_bloque.resize(_cotes * _cotes)
	_bloque.fill(0)
	_grille.region = Rect2i(0, 0, _cotes, _cotes)
	_grille.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grille.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grille.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grille.update()
	for i in _terre.size():
		if _terre[i] == 0:
			@warning_ignore("integer_division")
			_grille.set_point_solid(Vector2i(i % _cotes, i / _cotes), true)


func maille(p: Vector2) -> Vector2i:
	return Vector2i(clampi(floori((p.x + cote * 0.5) / PAS), 0, _cotes - 1), clampi(floori((p.y + cote * 0.5) / PAS), 0, _cotes - 1))


func centre(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * PAS - Vector2.ONE * cote * 0.5


func terre_ferme(p: Vector2) -> bool:
	if absf(p.x) >= cote * 0.5 or absf(p.y) >= cote * 0.5:
		return false
	var c := maille(p)
	return _terre[c.y * _cotes + c.x] == 1


func libre(c: Vector2i) -> bool:
	if c.x < 0 or c.y < 0 or c.x >= _cotes or c.y >= _cotes:
		return false
	var i := c.y * _cotes + c.x
	return _terre[i] == 1 and _bloque[i] == 0


## Obstacle rond, ou carré (rayon : son demi-côté), posé (1) ou retiré (−1).
func bloquer(p: Vector2, rayon: float, plus: int, carre := false) -> void:
	var a := maille(p - Vector2.ONE * rayon)
	var b := maille(p + Vector2.ONE * rayon)
	for z in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			var c := Vector2i(x, z)
			var d := (centre(c) - p).abs()
			if c == maille(p) or (maxf(d.x, d.y) if carre else d.length()) < rayon:
				var i := z * _cotes + x
				_bloque[i] = maxi(0, _bloque[i] + plus)
				if _terre[i] == 1:
					_grille.set_point_solid(c, _bloque[i] > 0)
					if plus < 0 and _bloque[i] == 0 and not _zone.is_empty():
						_recoudre(c)
	if plus > 0 and not _zone.is_empty():
		_chercher_poches(a - Vector2i.ONE, b + Vector2i.ONE)


## Entre des bâtiments voisins peuvent rester quelques mailles fermées de tous côtés : elles prennent
## un numéro à part, pour que personne n'y soit envoyé.
func _chercher_poches(a: Vector2i, b: Vector2i) -> void:
	var ouvertes := {}
	for z in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			var depart := z * _cotes + x
			if not libre(Vector2i(x, z)) or ouvertes.has(depart) or _racine(_zone[depart]) >= _cotes * _cotes:
				continue
			var vues := {depart: true}
			var pile := [depart]
			var ferme := true
			while ferme and not pile.is_empty():
				var i: int = pile.pop_back()
				for v in [i - 1, i + 1, i - _cotes, i + _cotes]:
					if _terre[v] == 1 and _bloque[v] == 0 and not vues.has(v):
						vues[v] = true
						pile.append(v)
						ferme = ferme and not ouvertes.has(v) and vues.size() <= POCHE
			if ferme:
				_en_poche(vues.keys())
			else:
				ouvertes.merge(vues)


func _en_poche(mailles: Array) -> void:
	_poches += 1
	for i in mailles:
		_zone[i] = _cotes * _cotes + _poches


## Morceaux de terre reliés : une personne n'essaie jamais d'aller où aucun chemin ne mène.
func calculer_zones() -> void:
	_zone.resize(_cotes * _cotes)
	_zone.fill(0)
	_alias = {}
	_poches = 0
	var z := 0
	var pile := PackedInt32Array()
	for depart in _zone.size():
		if _zone[depart] != 0 or _terre[depart] == 0 or _bloque[depart] != 0:
			continue
		z += 1
		_zone[depart] = z
		pile.append(depart)
		var petite := [depart]
		while not pile.is_empty():
			var i := pile[pile.size() - 1]
			pile.remove_at(pile.size() - 1)
			for v in [i - 1, i + 1, i - _cotes, i + _cotes]:   # le bord de la carte n'est jamais libre
				if _zone[v] == 0 and _terre[v] == 1 and _bloque[v] == 0:
					_zone[v] = z
					pile.append(v)
					if petite.size() <= POCHE:
						petite.append(v)
		if petite.size() <= POCHE:
			_en_poche(petite)


func _racine(z: int) -> int:
	while _alias.has(z):
		z = _alias[z]
	return z


## Une maille se libère (arbre coupé) : elle relie ses voisines. Une poche prend le numéro du reste.
func _recoudre(c: Vector2i) -> void:
	var i := c.y * _cotes + c.x
	var racines := []
	for v in [i - 1, i + 1, i - _cotes, i + _cotes]:
		if _zone[v] != 0 and _bloque[v] == 0:
			racines.append(_racine(_zone[v]))
	if racines.is_empty():
		_en_poche([i])
		return
	var z: int = racines.min()
	for r in racines:
		if r != z:
			_alias[r] = z
	_zone[i] = z


## Maille d'où l'on part. Pris dans une poche entre des bâtiments, on se faufile dehors.
func _depart(p: Vector2, r: int) -> Vector2i:
	var c := maille_libre(p, r)
	var ici := maille(p)
	if c.x < 0 and mini(ici.x, ici.y) >= 0 and maxi(ici.x, ici.y) < _cotes and _terre[ici.y * _cotes + ici.x] == 1:   # au milieu d'un bâtiment ou d'un enclos
		c = maille_libre(p, SORTIR)
	if c.x < 0 or _racine(_zone[c.y * _cotes + c.x]) < _cotes * _cotes:
		return c
	var mieux := c
	var dmin := INF
	for dz in range(-SORTIR, SORTIR + 1):
		for dx in range(-SORTIR, SORTIR + 1):
			var q := c + Vector2i(dx, dz)
			var d := centre(q).distance_squared_to(p)
			if d < dmin and libre(q) and _racine(_zone[q.y * _cotes + q.x]) < _cotes * _cotes:
				dmin = d
				mieux = q
	return mieux


func zone(p: Vector2) -> int:
	var c := _depart(p, 2)
	return 0 if c.x < 0 else _racine(_zone[c.y * _cotes + c.x])


## Maille libre la plus proche (jusqu'à r mailles), de préférence du même morceau ; (−1, −1) sinon.
func maille_libre(p: Vector2, r := 2, meme := 0) -> Vector2i:
	var c := maille(p)
	var mieux := Vector2i(-1, -1)
	var dmin := INF
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var q := c + Vector2i(dx, dz)
			if not libre(q) or (meme > 0 and _racine(_zone[q.y * _cotes + q.x]) != meme):
				continue
			var d := centre(q).distance_squared_to(p)
			if d < dmin:
				dmin = d
				mieux = q
	return mieux


# --- Chemins ---------------------------------------------------------------------------

## Points de passage de a à b, ou rien si aucun chemin n'existe. enclos : b est derrière une clôture, où les bêtes entrent.
func chemin(a: Vector2, b: Vector2, enclos := false) -> PackedVector2Array:
	var vide := PackedVector2Array()
	var ca := _depart(a if libre(maille(a)) else a + (b - a).limit_length(PAS * 0.6), 3)   # d'un terrain bâti, on sort du côté où l'on va
	if ca.x < 0:
		return vide
	var z := _racine(_zone[ca.y * _cotes + ca.x])
	var cb := maille_libre(b, SORTIR if enclos else 2, z)
	if cb.x < 0:
		return vide
	if ca == cb or (vue_libre(a, b) and (paves.is_empty() or a.distance_to(b) < 12.0)):
		return PackedVector2Array([b])
	return _tendre(a, b, _grille.get_id_path(ca, cb), vue_libre)


## Mailles de ca à cb en évitant aussi celles-ci : le tracé d'une route.
func trajet(ca: Vector2i, cb: Vector2i, non: Array) -> Array:
	for c in non:
		_grille.set_point_solid(c, true)
	var l := _grille.get_id_path(ca, cb)
	for c in non:
		_grille.set_point_solid(c, not libre(c))
	return l


## Mailles de ca à cb comme si celles-ci étaient libres : par où forcer une palissade.
func percer(ca: Vector2i, cb: Vector2i, oui: Array) -> Array:
	for c in oui:
		_grille.set_point_solid(c, false)
	var l := _grille.get_id_path(ca, cb)
	for c in oui:
		_grille.set_point_solid(c, not libre(c))
	return l


## Un tel trajet, tendu depuis a, sans couper par les mailles interdites.
func lisser(a: Vector2, l: Array, non: Array) -> PackedVector2Array:
	if l.is_empty():
		return PackedVector2Array()
	var ids: Array[Vector2i] = []
	ids.assign(l)
	for c in non:
		_bloque[c.y * _cotes + c.x] += 1
	var out := _tendre(a, centre(ids[-1]), ids, vue_libre)
	for c in non:
		_bloque[c.y * _cotes + c.x] -= 1
	return out


## Le morceau de terre dont cette maille fait partie.
func morceau(c: Vector2i) -> int:
	return _racine(_zone[c.y * _cotes + c.x])


## Chemin tendu : de chaque point, on va au plus loin que l'on voit en ligne droite.
func _tendre(a: Vector2, b: Vector2, ids: Array[Vector2i], vue: Callable) -> PackedVector2Array:
	if ids.is_empty():
		return PackedVector2Array()
	var pts := PackedVector2Array([a])
	for c in ids:
		pts.append(centre(c))
	pts.append(b)
	var sur := PackedInt32Array([0])   # points sur une route pavée, jusqu'à celui-ci
	for p in pts:
		sur.append(sur[-1] + int(paves.has(maille(p))))
	var out := PackedVector2Array()
	var i := 0
	while i < pts.size() - 1:
		var j := mini(i + 24, pts.size() - 1)
		while j > i + 1 and not ((sur[j] == sur[i + 1] or _vue_pavee(pts[i], pts[j])) and vue.call(pts[i], pts[j])):
			j -= 1
		out.append(pts[j])
		i = j
	return out


## La ligne droite reste sur les pavés : couper par l'herbe ferait perdre leur avance.
func _vue_pavee(a: Vector2, b: Vector2) -> bool:
	var pas := ceili(a.distance_to(b) / 0.7)
	for k in range(1, pas):
		if not paves.has(maille(a.lerp(b, float(k) / pas))):
			return false
	return true


## Les routes pavées deviennent ces mailles : ailleurs, marcher compte plus cher.
func paver(mailles: Dictionary, avance: float) -> void:
	if paves.is_empty() and not mailles.is_empty():
		_grille.fill_weight_scale_region(_grille.region, avance)
	for c in paves:
		if not mailles.has(c):
			_grille.set_point_weight_scale(c, avance)
	for c in mailles:
		if not paves.has(c):
			_grille.set_point_weight_scale(c, 1.0)
	paves = mailles.duplicate()


## Un pont passe sur ces mailles, ou n'y passe plus.
func ponter(mailles: Array, oui: bool) -> void:
	for c: Vector2i in mailles:
		var i := c.y * _cotes + c.x
		if oui and _terre[i] == 0:
			ponts[c] = true
			_terre[i] = 1
			_grille.set_point_solid(c, _bloque[i] > 0)
			if not _zone.is_empty():
				_recoudre(c)
		elif not oui and ponts.has(c):
			ponts.erase(c)
			_terre[i] = 0
			_grille.set_point_solid(c, true)
	if not oui and not mailles.is_empty() and not _zone.is_empty():
		calculer_zones()


## Mailles de ca à cb en passant aussi par l'eau, qui compte quatre fois plus : par où jeter un pont. non : à
## éviter, en plus des obstacles.
func passer_l_eau(ca: Vector2i, cb: Vector2i, non: Array) -> Array:
	var marge := Vector2i.ONE * 30
	var a := (Vector2i(mini(ca.x, cb.x), mini(ca.y, cb.y)) - marge).clamp(Vector2i.ONE, Vector2i.ONE * (_cotes - 2))
	var b := (Vector2i(maxi(ca.x, cb.x), maxi(ca.y, cb.y)) + marge).clamp(Vector2i.ONE, Vector2i.ONE * (_cotes - 2))
	var eaux := []
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			if _terre[y * _cotes + x] == 0 and float(sol.call(centre(Vector2i(x, y)).x, centre(Vector2i(x, y)).y)) < 0.0:
				eaux.append(Vector2i(x, y))
	for c in eaux:
		_grille.set_point_solid(c, false)
		_grille.set_point_weight_scale(c, 4.0)
	var l := trajet(ca, cb, non)
	for c in eaux:
		_grille.set_point_solid(c, not libre(c))
		_grille.set_point_weight_scale(c, _grille.get_point_weight_scale(Vector2i.ZERO))
	return l


## Rien ne barre la ligne droite (les deux bouts peuvent toucher un obstacle : on y travaille).
func vue_libre(a: Vector2, b: Vector2) -> bool:
	var d := a.distance_to(b)
	var pas := ceili(d / 0.7)
	var ca := maille(a)
	var cb := maille(b)
	var avant := ca
	for k in range(1, pas):
		var c := maille(a.lerp(b, float(k) / pas))
		if c != ca and c != cb and not libre(c):
			return false
		if c.x != avant.x and c.y != avant.y and not libre(Vector2i(c.x, avant.y)) and not libre(Vector2i(avant.x, c.y)):
			return false   # entre deux mailles d'une palissade en biais
		avant = c
	return true


## Longueur de ce chemin, en partant de p ; INF s'il n'y en a pas.
static func longueur(p: Vector2, chemin: PackedVector2Array) -> float:
	var l := 0.0
	for q in chemin:
		l += p.distance_to(q)
		p = q
	return l if not chemin.is_empty() else INF


## Point où l'on peut se tenir près de p.
func point_libre(p: Vector2, meme := 0) -> Vector2:
	var m := cote * 0.5 - PAS * 2.0
	p = p.clamp(-Vector2.ONE * m, Vector2.ONE * m)
	var c := maille(p)
	if libre(c) and (meme == 0 or _racine(_zone[c.y * _cotes + c.x]) == meme):
		return p
	for r in [2, 5, 12, 30]:
		c = maille_libre(p, r, meme)
		if c.x >= 0:
			return centre(c)
	return Vector2.INF


# --- Sur l'eau -------------------------------------------------------------------------

func _sonder() -> void:
	_eau = AStarGrid2D.new()
	_eau.region = _grille.region
	_eau.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_eau.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_eau.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_eau.update()
	_eau.fill_solid_region(_eau.region, true)
	for i in _terre.size():
		@warning_ignore("integer_division")
		var c := Vector2i(i % _cotes, i / _cotes)
		if _terre[i] == 1 and not ponts.has(c):   # les bateaux passent sous les ponts
			continue
		var q := centre(c)
		if c.x > 0 and c.y > 0 and c.x < _cotes - 1 and c.y < _cotes - 1 and float(sol.call(q.x, q.y)) < FOND:
			_eau.set_point_solid(c, false)


## Un bateau passe sur cette maille.
func navigable(c: Vector2i) -> bool:
	if _eau == null:
		_sonder()
	return _eau.is_in_boundsv(c) and not _eau.is_point_solid(c)


## Milieu de la maille navigable la plus proche, à moins de r mètres.
func eau_pres(p: Vector2, r: float) -> Vector2:
	var c := maille(p)
	var k := ceili(r / PAS)
	var mieux := Vector2.INF
	var dmin := r
	for z in range(-k, k + 1):
		for x in range(-k, k + 1):
			var q := centre(c + Vector2i(x, z))
			if q.distance_to(p) < dmin and navigable(c + Vector2i(x, z)):
				dmin = q.distance_to(p)
				mieux = q
	return mieux


## Trajet d'un bateau de a à b ; rien si l'eau n'y mène pas.
func chemin_eau(a: Vector2, b: Vector2) -> PackedVector2Array:
	var da := eau_pres(a, 5.0)
	var db := eau_pres(b, 5.0)
	if da == Vector2.INF or db == Vector2.INF:
		return PackedVector2Array()
	if vue_sur_l_eau(a, b):
		return PackedVector2Array([b])
	return _tendre(a, b, _eau.get_id_path(maille(da), maille(db)), vue_sur_l_eau)


func vue_sur_l_eau(a: Vector2, b: Vector2) -> bool:
	var pas := ceili(a.distance_to(b) / 0.7)
	for k in range(1, pas):
		var c := maille(a.lerp(b, float(k) / pas))
		if c != maille(a) and c != maille(b) and not navigable(c):
			return false
	return true


## Le même trajet, un peu plus loin des rives : un navire est large.
func au_large(a: Vector2, chemin: PackedVector2Array) -> PackedVector2Array:
	var l := chemin.duplicate()
	for i in l.size() - 1:
		var somme := Vector2.ZERO
		var n := 0
		for z in range(-3, 4):
			for x in range(-3, 4):
				if navigable(maille(l[i]) + Vector2i(x, z)):
					somme += centre(maille(l[i]) + Vector2i(x, z))
					n += 1
		if n == 0:
			continue
		var q := somme / n
		if navigable(maille(q)) and vue_sur_l_eau(l[i - 1] if i > 0 else a, q) and vue_sur_l_eau(q, l[i + 1]):
			l[i] = q
	return l


## Où un navire de cette longueur tient tout entier sur l'eau, au plus près du quai et sans toucher les autres : [lieu,
## cap, longueur], ou rien.
func mouillage(quai: Vector2, long: float, autres: Array) -> Array:
	var lieux := []
	for z in range(-MOUILLER, MOUILLER + 1):
		for x in range(-MOUILLER, MOUILLER + 1):
			var q := centre(maille(quai) + Vector2i(x, z))
			if navigable(maille(q)) and q.distance_to(quai) < MOUILLER * 2.0:
				lieux.append(q)
	lieux.sort_custom(func(a, b): return a.distance_squared_to(quai) < b.distance_squared_to(quai))
	var prises := autres.map(func(o): return _quille(o[0], Vector2(sin(o[1]), cos(o[1])), o[2]))
	for q in lieux:
		for k in 8:
			var u := Vector2.from_angle(PI * k / 8.0)
			var ici := _quille(q, u, long)
			if range(-2, 3).all(func(i): return [-1.8, 1.8].all(func(e): return navigable(maille(q + u * (long * 0.25 * i) + u.orthogonal() * e)))) \
					and prises.all(func(p): return _ecart(ici, p) >= ECART_NAVIRES):
				return [q, atan2(u.x, u.y), long]
	return []


## Un navire, de la poupe à la proue.
static func _quille(q: Vector2, u: Vector2, long: float) -> PackedVector2Array:
	return [q - u * long * 0.5, q + u * long * 0.5]


## Ce qui sépare deux navires, d'axe en axe.
static func _ecart(a: PackedVector2Array, b: PackedVector2Array) -> float:
	var p := Geometry2D.get_closest_points_between_segments(a[0], a[1], b[0], b[1])
	return p[0].distance_to(p[1])


## Ce trajet, depuis a, passe sous un pont.
func sous_un_pont(a: Vector2, chemin: PackedVector2Array) -> bool:
	for b in chemin:
		var pas := ceili(a.distance_to(b) / 0.7)
		for k in range(1, pas + 1):
			if ponts.has(maille(a.lerp(b, float(k) / pas))):
				return true
		a = b
	return false


## Où arrêter un bateau pour pêcher à ce banc ; pris : ceux qui y sont déjà.
func place_en_mer(g: Dictionary, de: Vector2, pris: Array) -> Vector2:
	if pris.size() >= int(GENRES.poisson.monde):
		return Vector2.INF
	var a0 := (de - g.pos as Vector2).angle()
	for k in 11:
		@warning_ignore("integer_division")
		var q: Vector2 = g.pos + Vector2.from_angle(a0 + (k + 1) / 2 * 0.57 * (1.0 if k % 2 == 0 else -1.0)) * 2.6
		if navigable(maille(q)) and not pris.any(func(o): return o.distance_to(q) < 2.4):
			return q
	return Vector2.INF


## Bancs trop loin de la rive pour une lance, les plus proches du camp d'abord. Rend ceux qu'il ajoute.
func peupler_large(nb: int, reste: int) -> Array:
	var eaux := []
	for i in _terre.size():
		@warning_ignore("integer_division")
		var c := Vector2i(i % _cotes, i / _cotes)
		if _terre[i] == 0 and navigable(c):
			eaux.append([centre(c).distance_to(site), c])
	eaux.sort_custom(func(a, b): return a[0] < b[0])
	var bancs := gisements.values().filter(func(g): return g.genre == "poisson").map(func(g): return g.pos)
	var poses := []
	for loin: float in [7.0, 4.8]:   # une rivière étroite n'a pas de grand large
		for e in eaux:
			if poses.size() >= nb:
				return poses
			var q := centre(e[1])
			if bancs.any(func(o): return o.distance_to(q) < 26.0) or _terre_a(e[1], loin):
				continue
			bancs.append(q)
			poses.append(gisements[ajouter("poisson", q, {"reste": reste, "max": reste, "large": true})])
	return poses


func _terre_a(c: Vector2i, loin: float) -> bool:
	var k := ceili(loin / PAS)
	for z in range(-k, k + 1):
		for x in range(-k, k + 1):
			if Vector2(x, z).length() * PAS < loin and _terre[clampi(c.y + z, 0, _cotes - 1) * _cotes + clampi(c.x + x, 0, _cotes - 1)] == 1:
				return true
	return false


# --- Ressources ------------------------------------------------------------------------

func ajouter(genre: String, pos: Vector2, plus := {}) -> int:
	var n := _suivant
	_suivant += 1
	var g := {"n": n, "genre": genre, "pos": pos, "reste": int(GENRES[genre].reste), "max": int(GENRES[genre].reste)}
	g.merge(plus, true)
	gisements[n] = g
	var s := _seau(pos)
	if not _seaux.has(s):
		_seaux[s] = PackedInt32Array()
	_seaux[s].append(n)
	return n


func _seau(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / 8.0), floori(p.y / 8.0))


## Obstacle de la ressource : posé à la création, retiré quand elle est épuisée.
func barrer(g: Dictionary, plus := 1) -> void:
	if g.genre in ["arbre", "baies", "pierre"]:
		bloquer(g.pos, {"arbre": 0.4, "baies": 1.1, "pierre": 1.5}[g.genre], plus)


func pres(p: Vector2, rayon: float) -> Array:
	var out := []
	var a := _seau(p - Vector2.ONE * rayon)
	var b := _seau(p + Vector2.ONE * rayon)
	for z in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			for n in _seaux.get(Vector2i(x, z), []):
				if gisements.has(n) and gisements[n].pos.distance_to(p) <= rayon:
					out.append(gisements[n])
	return out


## Prend une unité ; vrai si la ressource est maintenant épuisée.
func prendre(g: Dictionary) -> bool:
	g.reste = maxi(0, int(g.reste) - 1)
	return g.reste == 0


func epuiser(g: Dictionary) -> void:
	if gisements.erase(g.n):
		_retirer_du_seau(g)
		barrer(g, -1)


func _retirer_du_seau(g: Dictionary) -> void:
	var s: PackedInt32Array = _seaux[_seau(g.pos)]
	var i := s.find(g.n)
	if i >= 0:
		s.remove_at(i)
	_seaux[_seau(g.pos)] = s


## Endroit où se tenir pour récolter, le plus près de « de » ; pris : places déjà occupées.
func place(g: Dictionary, de: Vector2, pris: Array, z: int) -> Vector2:
	var info: Dictionary = GENRES[g.genre]
	if pris.size() >= int(info.monde):
		return Vector2.INF
	var mieux := Vector2.INF
	var dmin := INF
	var a0 := (de - g.pos as Vector2).angle()
	for k in 14:
		var q: Vector2 = g.pos + Vector2.from_angle(a0 + TAU * k / 14.0) * float(info.bord)
		if not terre_ferme(q):
			continue
		var d := q.distance_to(de)
		if d >= dmin:
			continue
		var serre := false
		for o: Vector2 in pris:
			serre = serre or o.distance_to(q) < 0.85
		for v in pres(q, 0.75):
			serre = serre or (v.n != g.n and v.genre == "arbre")
		if serre or maille_libre(q, 1, z).x < 0:
			continue
		dmin = d
		mieux = q
	return mieux


# --- Animaux ---------------------------------------------------------------------------

## espece : « cerf » (se chasse) ou « chevre » (se chasse, ou se capture vivante).
## lieu : bâtiment où elle vit (−1 : attelée à un chariot) ; mene : personne qui la conduit ; piege : piège qui la retient ;
## dom : secondes déjà passées dans l'enclos ; age : secondes depuis la naissance (−1 : adulte).
func ajouter_bete(espece: String, pos: Vector2, male: bool, troupeau: int) -> Dictionary:
	var a := {"n": animaux.size() + 1, "espece": espece, "pos": pos, "cap": alea.randf() * TAU, "male": male, "troupeau": troupeau, "foyer": pos, "rayon": 9.0,
		"vie": VIE_CERF, "but": pos, "vitesse": 0.0, "attente": alea.randf_range(1.0, 9.0), "fuite": 0.0, "mort": false, "gisement": 0,
		"lieu": 0, "mene": 0, "piege": 0, "dom": 0.0, "age": -1.0, "trajet": PackedVector2Array()}
	animaux.append(a)
	return a


## En liberté : ni morte, ni menée, ni dans un enclos.
static func sauvage(a: Dictionary) -> bool:
	return not a.mort and a.lieu == 0 and a.mene == 0


func animal(n: int) -> Dictionary:
	return animaux[n - 1] if n >= 1 and n <= animaux.size() else {}


## Coup de lance. L'animal touché et son troupeau s'enfuient ; vrai s'il tombe.
func toucher(a: Dictionary, de: Vector2, degats := 1.0) -> bool:
	if a.mort:
		return false
	a.vie = float(a.vie) - degats
	if a.vie <= 0.0:
		a.mort = true
		a.vitesse = 0.0
		a.piege = 0
		var viande := VIANDE_CHEVRE if a.espece == "chevre" else int(GENRES.viande.reste)
		a.gisement = ajouter("viande", a.pos, {"animal": a.n, "reste": viande, "max": viande})
		return true
	effrayer(a, de)
	return false


## La bête et son troupeau s'enfuient.
func effrayer(a: Dictionary, de: Vector2) -> void:
	for b in animaux:
		if b.troupeau == a.troupeau and sauvage(b) and b.piege == 0 and (b.n == a.n or b.pos.distance_to(a.pos) < 25.0):
			_fuir(b, de)


## Elle tirera un chariot : on ne la voit plus qu'avec lui.
func atteler(a: Dictionary) -> void:
	a.lieu = -1
	a.vitesse = 0.0
	a.trajet = PackedVector2Array()


## On bâtit ici : les bêtes sauvages s'en vont, et aucune ne traverse le chantier.
func ecarter_betes(c: Vector2, r: float) -> void:
	for a in animaux:
		if a.mort or not sauvage(a) or a.piege > 0:
			continue
		if a.pos.distance_to(c) < r + 1.0:
			var u: Vector2 = (a.pos - c).normalized() if a.pos.distance_to(c) > 0.1 else Vector2.DOWN
			a.but = point_libre(c + u * (r + 7.0))
			a.vitesse = 4.0
			a.fuite = 4.0   # le troupeau s'installe là
		elif a.vitesse > 0.0 and not vue_libre(a.pos, a.but):
			a.but = a.pos
		if a.foyer.distance_to(c) < r + 2.0:
			a.foyer = point_libre(c + (a.foyer - c).normalized() * (r + 9.0))


func _fuir(a: Dictionary, de: Vector2) -> void:
	var loin := (a.pos - de as Vector2).normalized()
	for essai in 10:
		var q: Vector2 = a.pos + loin.rotated(alea.randf_range(-0.5, 0.5) * (1.0 + essai * 0.35)) * alea.randf_range(14.0, 24.0)
		if libre(maille(q)) and vue_libre(a.pos, q):
			a.but = q
			a.fuite = 4.0
			a.vitesse = 6.5
			return


func avancer_animaux(dt: float) -> void:
	for a in animaux:
		if a.mort or a.mene > 0 or a.piege > 0 or a.lieu < 0:   # menée : gens.gd la fait suivre
			continue
		if a.vitesse == 0.0 and not a.trajet.is_empty():   # en route vers un autre enclos
			a.but = a.trajet[0]
			a.trajet.remove_at(0)
			a.vitesse = 1.8
		var d: Vector2 = a.but - a.pos
		if a.vitesse > 0.0:
			var pas: float = a.vitesse * dt
			if d.length() <= pas or d.length() < 0.05:
				a.pos = a.but
				a.vitesse = 0.0
				a.attente = alea.randf_range(5.0, 16.0)
				if a.fuite > 0.0:   # le troupeau s'installe là où il a fui
					a.fuite = 0.0
					a.foyer = a.pos
			else:
				a.pos += d.normalized() * pas
				a.cap = lerp_angle(a.cap, atan2(d.x, d.y), 1.0 - exp(-6.0 * dt))
			continue
		a.attente -= dt
		if a.attente <= 0.0:
			a.attente = alea.randf_range(5.0, 16.0)
			var q: Vector2 = a.foyer + Vector2.from_angle(alea.randf() * TAU) * alea.randf_range(minf(2.0, a.rayon * 0.3), a.rayon)
			if a.lieu > 0 or (libre(maille(q)) and vue_libre(a.pos, q)):
				a.but = q
				a.vitesse = 0.9 if a.lieu == 0 else 0.6


# --- Répartition au départ --------------------------------------------------------------

## Meilleur emplacement du camp : terrain plat, l'eau à une cinquantaine de mètres, près du centre.
## types : terrain des cases (côté R, marge M) ; eau et plat : valeurs de ce terrain.
static func choisir_site(types: PackedByteArray, R: int, M: int, n: int, eau: int, plat: int, au_large := false) -> Vector2i:
	var rives := PackedVector2Array()
	for z in n:
		for x in n:
			var i := (z + M) * R + x + M
			if types[i] == eau and (types[i + 1] != eau or types[i - 1] != eau or types[i + R] != eau or types[i - R] != eau):
				rives.append(Vector2(x, z))
	var mieux := Vector2i(n >> 1, n >> 1)
	var note := -INF
	var c := Vector2.ONE * (n * 0.5 - 0.5)
	var serre := _plats_isoles(types, R, M, n, plat) if au_large else {}
	for bord in [3, 2, 1, 0]:   # cases plates tout autour ; moins s'il n'y a pas mieux
		for z in range(12, n - 12):
			for x in range(12, n - 12):
				var bon := not serre.has(z * n + x)
				for dz in range(-bord, bord + 1):
					for dx in range(-bord, bord + 1):
						bon = bon and types[(z + dz + M) * R + x + dx + M] == plat
					if not bon:
						break
				if not bon:
					continue
				var p := Vector2(x, z)
				var d := INF
				for r in rives:
					d = minf(d, r.distance_squared_to(p))
				var s := -absf(sqrt(d) - 5.5) * 3.0 - p.distance_to(c) * 0.35 if d < INF else -p.distance_to(c)
				if s > note:
					note = s
					mieux = Vector2i(x, z)
		if note > -INF:
			break
	return mieux


## Cases plates des petites îles et des terrasses : moins de la moitié du plus grand terrain d'un seul tenant.
static func _plats_isoles(types: PackedByteArray, R: int, M: int, n: int, plat: int) -> Dictionary:
	var vus := PackedByteArray()
	vus.resize(n * n)
	var terrains := []
	var grand := 0
	for k in n * n:
		var file := PackedInt32Array([k])
		var t := PackedInt32Array()
		while not file.is_empty():
			var i := file[-1]
			file.remove_at(file.size() - 1)
			var x := i % n
			@warning_ignore("integer_division")
			var z := i / n
			if vus[i] or types[(z + M) * R + x + M] != plat:
				continue
			vus[i] = 1
			t.append(i)
			if x > 0:
				file.append(i - 1)
			if x < n - 1:
				file.append(i + 1)
			if z > 0:
				file.append(i - n)
			if z < n - 1:
				file.append(i + n)
		if not t.is_empty():
			terrains.append(t)
			grand = maxi(grand, t.size())
	var out := {}
	for t in terrains:
		if t.size() * 2 < grand:
			for i in t:
				out[i] = true
	return out


## Arbres, buissons, pierre : rend [genre, position] sans rien poser. foret(x, z) : de 0 à 1.
## Le tour du camp est réglé (tout le monde trouve à récolter à 20 ou 30 m) ; plus loin, au hasard.
func repartir(foret: Callable, bon: Callable) -> Array:
	var out := []
	var m := cote * 0.5 - 6.0
	var bosquet := func(c: Vector2, r: float, nb: int, jeu_: float) -> void:
		var poses := PackedVector2Array()
		for _e in nb * 6:
			if poses.size() >= nb:
				break
			var q := c + Vector2.from_angle(alea.randf() * TAU) * r * sqrt(alea.randf())
			var ok: bool = bon.call(q) and q.distance_to(site) > 15.0
			for o in poses:
				ok = ok and o.distance_to(q) > jeu_
			if ok:
				poses.append(q)
				out.append(["arbre", q])
	# Autour du camp, par secteurs : bois, baies, pierre, bois. L'angle change à chaque partie.
	var pris := []
	for e in [["arbre", 33.0], ["baies", 21.0], ["pierre", 25.0], ["arbre", 40.0], ["baies", 58.0], ["pierre", 74.0]]:
		for _essai in 60:
			var a := alea.randf() * TAU
			var c: Vector2 = site + Vector2.from_angle(a) * float(e[1])
			var ok := true
			for k in 9:
				ok = ok and bon.call(c + (Vector2.from_angle(TAU * k / 8.0) * 6.0 if k > 0 else Vector2.ZERO))
			for o: Vector2 in pris:
				ok = ok and o.distance_to(c) > 17.0
			if not ok:
				continue
			pris.append(c)
			if e[0] == "arbre":
				bosquet.call(c, 13.0, 26, 3.2)
			else:
				for k in 6 if e[0] == "baies" else 4:
					var q := c + Vector2.from_angle(k * 2.4 + a) * (1.6 + 1.5 * sqrt(k)) * (1.0 if e[0] == "baies" else 1.25)
					out.append([e[0], q])
			break
	# La forêt : même bruit que celle des collines voisines.
	var rayons := pris.duplicate()
	var x := -m
	while x < m:
		var z := -m
		while z < m:
			var q := Vector2(x, z) + Vector2(alea.randf_range(-2.4, 2.4), alea.randf_range(-2.4, 2.4))
			var f: float = foret.call(q.x, q.y)
			if alea.randf() < smoothstep(0.42, 0.95, f) * 0.62 + 0.006 and q.distance_to(site) > 46.0 and bon.call(q):
				var loin := true
				for o: Vector2 in rayons:
					loin = loin and o.distance_to(q) > 15.0
				if loin:
					out.append(["arbre", q])
			z += 5.2
		x += 5.2
	# Plus loin : d'autres baies et d'autres pierres, autant par hectare sur une grande carte.
	for k in roundi(16.0 * _surface()):
		var c := Vector2(alea.randf_range(-m, m), alea.randf_range(-m, m)) * 0.94
		if c.distance_to(site) < 95.0 or not bon.call(c):
			continue
		for j in 5 if k % 2 == 0 else 4:
			var q := c + Vector2.from_angle(j * 2.4) * (1.6 + 1.6 * sqrt(j))
			if bon.call(q):
				out.append(["baies" if k % 2 == 0 else "pierre", q])
	return out


## Bancs de poissons au bord de l'eau et troupeaux de cerfs : une fois la grille posée.
func peupler() -> void:
	var z := zone(site + Vector2(0.0, 9.0))
	var rives := []
	for i in _terre.size():
		@warning_ignore("integer_division")
		var c := Vector2i(i % _cotes, i / _cotes)
		if _terre[i] == 0 or c.x < 3 or c.y < 3 or c.x > _cotes - 4 or c.y > _cotes - 4:
			continue
		for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var e: Vector2i = c + d
			if _terre[e.y * _cotes + e.x] == 0:
				var p := centre(c)
				var q := p + Vector2(d) * 3.4
				if float(sol.call(q.x, q.y)) < -1.3:
					rives.append([p.distance_to(site), p, q])
				break
	rives.sort_custom(func(a, b): return a[0] < b[0])
	var bancs := PackedVector2Array()
	for r in rives:
		if bancs.size() >= 9:
			break
		var ok := true
		for o in bancs:
			ok = ok and o.distance_to(r[2]) > (22.0 if bancs.size() < 3 else 70.0)
		if ok and zone(r[1]) == z:
			bancs.append(r[2])
			ajouter("poisson", r[2])
	# Cerfs : un troupeau à portée du camp, les autres à explorer.
	_troupeaux("cerf", [52.0, 95.0, 150.0, 150.0, 220.0, 220.0, 260.0], z)
	peupler_chevres()


## Chèvres sauvages, les bêtes que l'on peut apprivoiser.
func peupler_chevres() -> void:
	_troupeaux("chevre", [66.0, 105.0, 140.0, 185.0, 230.0], zone(site + Vector2(0.0, 9.0)))


func _troupeaux(espece: String, distances: Array, z: int) -> void:
	var troupeau := 0
	for a in animaux:
		troupeau = maxi(troupeau, a.troupeau)
	for dist in distances:
		for _essai in 50:
			var c: Vector2 = site + Vector2.from_angle(alea.randf() * TAU) * float(dist)
			if absf(c.x) > cote * 0.5 - 20.0 or absf(c.y) > cote * 0.5 - 20.0 or not libre(maille(c)) or zone(c) != z:
				continue
			var ok := true
			for a in animaux:
				ok = ok and a.pos.distance_to(c) > (45.0 if a.espece == espece else 30.0)
			if not ok:
				continue
			troupeau += 1
			for k in 5:
				var q := point_libre(c + Vector2.from_angle(k * 1.3) * (2.0 + 1.6 * k), z)
				if q != Vector2.INF:
					ajouter_bete(espece, q, k == 0 or (espece == "chevre" and k == 3), troupeau)
			break


## Surface de la carte, celle de 768 m valant 1.
func _surface() -> float:
	return pow(cote / 768.0, 2.0)


## Terres fertiles : une près du camp, où l'on peut poser le plus de parcelles, les autres au loin.
func semer_fertiles() -> void:
	var z := zone(site + Vector2(0.0, 9.0))
	var mieux := Vector2.INF
	var note := -1.0
	for _e in 90:
		var c: Vector2 = site + Vector2.from_angle(alea.randf() * TAU) * alea.randf_range(28.0, 52.0)
		if absf(c.x) > cote * 0.5 - 25.0 or absf(c.y) > cote * 0.5 - 25.0 or zone(c) != z:
			continue
		var n := 0.0
		for dz in range(-3, 4):
			for dx in range(-3, 4):
				var q := c + Vector2(dx, dz) * 4.0
				n += float(q.distance_to(c) < FERTILE_R and libre(maille(q)) and q.distance_to(site) > 14.0)
		n -= c.distance_to(site) * 0.1
		if n > note:
			note = n
			mieux = c
	if mieux != Vector2.INF:
		fertiles.append({"pos": mieux, "r": FERTILE_R})
	for _e in roundi(200.0 * _surface()):
		if fertiles.size() >= roundi(12.0 * _surface()):
			break
		var c := Vector2(alea.randf_range(-1.0, 1.0), alea.randf_range(-1.0, 1.0)) * (cote * 0.5 - 30.0)
		var ok := libre(maille(c)) and c.distance_to(site) > 70.0
		for f in fertiles:
			ok = ok and f.pos.distance_to(c) > 55.0
		if ok:
			fertiles.append({"pos": c, "r": alea.randf_range(14.0, 22.0)})


func fertile(p: Vector2) -> bool:
	return fertiles.any(func(f): return f.pos.distance_to(p) < f.r)


## Direction de l'eau la plus proche, à moins de r mètres ; Vector2.ZERO sinon.
func vers_l_eau(p: Vector2, r: float) -> Vector2:
	var d := 1.0
	while d <= r:
		for k in 16:
			var u := Vector2.from_angle(TAU * k / 16.0)
			if float(sol.call(p.x + u.x * d, p.y + u.y * d)) < -0.9:
				return u
		d += 1.0
	return Vector2.ZERO


## Obstacles du camp lui-même.
func barrer_camp(sens := 1) -> void:
	bloquer(site + TENTE, TENTE_R, sens)
	bloquer(site + FEU, FEU_R, sens)


## Où déposer à la grande tente, en venant de p.
func depot(p: Vector2) -> Vector2:
	return autour(site + TENTE, DEPOT_R, p)


## Point libre du cercle (c, r), le plus près de p.
func autour(c: Vector2, r: float, p: Vector2) -> Vector2:
	var d := (p - c).normalized()
	if d == Vector2.ZERO:
		d = Vector2.DOWN
	for k in 12:   # la tente a son entrée devant ; on dépose de tous les côtés
		@warning_ignore("integer_division")
		var q := c + d.rotated((k + 1) / 2 * 0.4 * (1.0 if k % 2 == 0 else -1.0)) * r
		if terre_ferme(q) and libre(maille(q)):
			return q
	return c + d * r
