extends RefCounted
## Les zones, dès l'Âge III. Le joueur les trace ; des travailleurs s'y installent, sur son ordre ou seuls, et
## deviennent habitants : chacun bâtit sur une parcelle au bord d'une route, garde son nom, prend un métier, voit
## sa famille grandir, va au marché, et ne se dirige plus. Le marché reçoit les récoltes des paysans : une part
## pour la réserve, le reste pour nourrir la ville. À l'Âge IV, on achète aussi dans les boutiques : ce qu'elles
## gagnent est dans commerce.gd. Sans affichage. Les textes et les nombres sont dans age3.gd et age4.gd ; les pas
## et les gestes, dans gens.gd.

const Monde := preload("res://bench/ages/monde.gd")
const Age := preload("res://bench/ages/age1.gd")
const Age3 := preload("res://bench/ages/age3.gd")
const Age4 := preload("res://bench/ages/age4.gd")
const GESTES := ["installer", "courses", "chez", "tenir", "flaner"]   # ce qu'ils font seuls, en plus des travaux de gens.gd
const SENS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]   # d'une route vers la parcelle
const FACE := 2                        # mailles de part et d'autre du milieu de la parcelle
const FOND := {"agricole": 8, "residentielle": 5, "commerciale": 5}   # mailles, de la route au fond
const MAISON := {"agricole": 1, "residentielle": 2, "commerciale": 2}   # rang du milieu de la maison
const CHAMP := 5                       # et de celui du champ
const PENTE := 0.4                     # comme pour un bâtiment (m)
const PAUSE := 0.5                     # s : ce qui n'a pas besoin d'être regardé à chaque pas
const CHEZ_S := 8.0
const ACHATS_S := 4.0
const FLANER_S := 8.0
const PLACE_S := 25.0                  # à son poste, on change de place
const JEUNE_J := 2.5                   # jours sans manger, et la famille a faim

var village                            # village.gd
var mailles := {}                      # Vector2i → le type de la zone, une clé de Age3.ZONES
var ouvertes := {}                     # zones déjà ouvertes → true ; elles le restent
var part := Age3.PART                  # % des récoltes qui va dans la réserve
var vivres := 0.0                      # nourriture au marché, pour les habitants
var attente := {}                      # pouvoir → s avant de pouvoir le relancer
var appel := 0.0                       # s d'Appel aux familles qui restent
var _lots := {}                        # type → parcelles libres, tant que rien n'a changé
var _hauteurs := {}                    # maille → hauteur du sol
var _t := 0.0
var _du := 0.0                         # part d'unité déjà due à la réserve
var _familles := 0                     # habitants que l'on ne voit pas : la famille de chacun
var _marches := []                     # marchés en service
var _boutiques := []                   # boutiques en service que leur marchand tient
var _relais := []                      # avec les villages et les domaines, où les paysans portent aussi leurs récoltes


func _init() -> void:
	for quoi in Age3.POUVOIRS:
		attente[quoi] = 0.0


# --- Ouvrir, tracer ----------------------------------------------------------------------------------

## Les zones que cet âge connaît.
func types() -> Array:
	return Age3.ZONES.keys().filter(func(t): return village.age >= int(Age3.ZONES[t].get("age", 3)))


## Ce qui manque pour ouvrir cette zone ; vide si elle est ouverte.
func attend(type: String) -> String:
	if ouvertes.has(type):
		return ""
	var z: Dictionary = Age3.ZONES[type]
	var l := []
	if not type in types():
		return "Demande : l'Âge %s" % ("IV" if z.has("age") else "III")
	if village.actifs(z.monument).is_empty():
		l.append("%s en service" % village.forme(z.monument).nom)
	if z.savoir != "" and not village.sait(z.savoir):
		l.append(village.nom(z.savoir))
	if village.habitants() < z.habitants:
		l.append("%d habitants (%d)" % [z.habitants, village.habitants()])
	return "Demande : " + ", ".join(l) if not l.is_empty() else ""


## Mailles de ce rectangle où une zone peut aller : la terre ferme, dans le territoire.
func rectangle(a: Vector2, b: Vector2) -> Array:
	var monde: Monde = village.monde
	var ca := monde.maille(a.min(b))
	var cb := monde.maille(a.max(b))
	var loin: float = village.territoire()
	var out := []
	for y in range(ca.y, cb.y + 1):
		for x in range(ca.x, cb.x + 1):
			var q := monde.centre(Vector2i(x, y))
			if monde.terre_ferme(q) and q.distance_to(monde.site) <= loin:
				out.append(Vector2i(x, y))
	return out


## Trace une zone dans ce rectangle, à la place d'une autre ; type vide : l'efface. Ce qui est bâti reste.
func tracer(type: String, a: Vector2, b: Vector2) -> int:
	var l := rectangle(a, b).filter(func(c): return mailles.get(c, "") != type)
	for c in l:
		if type == "":
			mailles.erase(c)
		else:
			mailles[c] = type
	if l.is_empty():
		return 0
	perimer()
	for p in village.gens.gens.duplicate():   # sa parcelle n'est plus dans la zone : il n'y va plus
		var o: Dictionary = p.ordre
		if o.get("type", "") == "installer" and not o.has("b") and not _sol(o.z, o.pos, o.tour).all(func(c): return mailles.get(c, "") == o.z):
			renoncer(p)
			village.gens._suivant(p)
	village._dire("zone", {"type": type, "mailles": l})
	return l.size()


## La zone qui passe ici, ou rien.
func en(q: Vector2) -> String:
	return mailles.get(village.monde.maille(q), "")


# --- Les parcelles ------------------------------------------------------------------------------------

## Une route, un bâtiment ou une zone a changé : les parcelles libres sont à recompter.
func perimer() -> void:
	_lots.clear()


## Parcelles où l'on peut s'installer : {pos, tour}, et b si la maison y est déjà, vide.
func libres(type: String) -> Array:
	if not _lots.has(type):
		_lots[type] = _chercher(type, mailles)
	return _lots[type]


## Les parcelles libres que l'on aurait si l'on traçait cette zone sur ces mailles.
func tiendraient(type: String, l: Array) -> Array:
	var ou := mailles.duplicate()
	for c in l:
		ou[c] = type
	return _chercher(type, ou)


## Mailles d'une parcelle dont le devant est centré en q, au bord d'une route ; u : de la route vers le fond.
static func _dessin(type: String, q: Vector2i, u: Vector2i) -> Array:
	var out := []
	for k in int(FOND[type]):
		for j in range(-FACE, FACE + 1):
			out.append(q + u * k + Vector2i(u.y, u.x) * j)
	return out


## Le milieu d'une parcelle.
static func milieu(type: String, lot: Dictionary) -> Vector2:
	return Vector2(lot.pos) + Vector2(_vers_le_fond(lot.tour)) * ((int(FOND[type]) - 1) * 0.5 - int(MAISON[type])) * Monde.PAS


## Les mêmes, d'après la place de la maison et le sens où elle regarde.
func _sol(type: String, pos: Vector2, tour: float) -> Array:
	var u := _vers_le_fond(tour)
	return _dessin(type, village.monde.maille(pos) - u * int(MAISON[type]), u)


static func _vers_le_fond(tour: float) -> Vector2i:
	return Vector2i(roundi(-sin(tour)), roundi(-cos(tour)))


## Le long des routes en service, d'un bout à l'autre et de chaque côté, sans rien chevaucher.
func _chercher(type: String, ou: Dictionary) -> Array:
	var monde: Monde = village.monde
	var pris := {}
	var out := []
	for b in village.batiments.values():
		for c in village.routes.terrain(b):
			pris[c] = true
		if b.type == Age3.ZONES[type].bat and b.fini and b.habitant == 0 and b.membres < 1.0 and ou.get(monde.maille(b.pos), "") == type:
			out.append({"pos": b.pos, "tour": b.tour, "b": b.n})
	for p in village.gens.gens:
		for o in [p.ordre] + p.file:
			if o.get("type", "") == "installer":
				if o.has("b"):
					out = out.filter(func(l): return l.b != o.b)
				else:
					for c in _sol(o.z, o.pos, o.tour):
						pris[c] = true
	var rangs := {}                    # le long de chaque bord de route : on avance sans laisser de trou
	for r: Vector2i in village.routes.reliees:
		for k in SENS.size():
			var u := SENS[k]
			if ou.get(r + u, "") == type:
				var travers := (r.y if u.x == 0 else r.x)
				var long := (r.x if u.x == 0 else r.y)
				rangs[(k * 1000 + travers) * 1000 + long] = [r + u, u]
	var cles := rangs.keys()
	cles.sort()
	for cle in cles:
		var q: Vector2i = rangs[cle][0]
		var u: Vector2i = rangs[cle][1]
		var l := _dessin(type, q, u)
		if not l.all(func(c): return ou.get(c, "") == type and not pris.has(c) and not village.routes.mailles.has(c) and monde.libre(c)):
			continue
		if not _plat(l):
			continue
		var pos := monde.centre(q + u * int(MAISON[type]))
		if village.gens.combat.repaire.debout() and pos.distance_to(village.gens.combat.repaire.pos) < Age3.REPAIRE_LIBRE:
			continue
		for c in l:
			pris[c] = true
		out.append({"pos": pos, "tour": atan2(-u.x, -u.y)})
	return out


func _plat(l: Array) -> bool:
	var bas := INF
	var haut := -INF
	for c in l:
		if not _hauteurs.has(c):
			var q: Vector2 = village.monde.centre(c)
			_hauteurs[c] = float(village.monde.sol.call(q.x, q.y))
		bas = minf(bas, _hauteurs[c])
		haut = maxf(haut, _hauteurs[c])
	return haut - bas <= PENTE


## Quelqu'un va s'installer sur ce terrain.
func promise(type: String, p: Vector2, sauf = null) -> bool:
	var ici := {}
	for q in village.gens.gens:
		for o in [q.ordre] + q.file:
			if q != sauf and o.get("type", "") == "installer" and not o.has("b"):
				for c in _sol(o.z, o.pos, o.tour):
					ici[c] = true
	return not ici.is_empty() and village.routes.terrain({"type": type, "pos": p}).any(func(c): return ici.has(c))


# --- « S'installer » ------------------------------------------------------------------------------------

## Ces travailleurs s'installent dans cette zone, au plus près de q, chacun sur sa parcelle. Rend combien y vont.
func installer(qui: Array, type: String, q: Vector2, ajouter := false) -> int:
	var reste := qui.filter(func(p): return p.arme == "" and not p.renfort and p.habitant == 0)
	var nb := reste.size()
	var l := libres(type).duplicate()
	l.sort_custom(func(a, b): return a.pos.distance_squared_to(q) < b.pos.distance_squared_to(q))
	for lot in l.slice(0, nb):
		var mieux = reste[0]
		for p in reste:
			if p.pos.distance_squared_to(lot.pos) < mieux.pos.distance_squared_to(lot.pos):
				mieux = p
		reste.erase(mieux)
		village.gens.ordonner(mieux, _ordre(type, lot), ajouter)
	perimer()
	if not reste.is_empty():
		village._dire("zone_pleine", {"type": type, "nb": reste.size(), "lots": l.size()})
	return nb - reste.size()


static func _ordre(type: String, lot: Dictionary) -> Dictionary:
	var o := {"type": "installer", "z": type, "pos": lot.pos, "tour": lot.tour}
	if lot.has("b"):
		o["b"] = lot.b
	return o


## Va là où ce qu'il fait l'appelle : prendre ses matériaux, puis sa parcelle ; ou le marché, son poste, sa porte.
func partir(p) -> void:
	var o: Dictionary = p.ordre
	var monde: Monde = village.monde
	var z := monde.zone(p.pos)
	var b: Dictionary = _bat(int(o.get("b", 0)))
	var but := Vector2.INF
	match o.type:
		"installer":
			if not o.has("b"):
				but = monde.point_libre(o.pos, z) if o.has("prix") else village.depot(p.pos, "arbre")[1]
			elif not b.is_empty() and b.habitant == 0:
				but = porte(b) if b.fini else village.place(b, p.pos, _places(b, p), z)
		"courses":
			if not b.is_empty():
				but = devanture(b, monde.alea.randf_range(-1.6, 1.6)) if b.type == "boutique" else monde.autour(village.centre(b), village.rayon_depot(b), p.pos)
		"tenir" when b.get("habitant", 0) == p.n:   # le marchand, à côté de son étal
			but = devanture(b, 2.4)
		"tenir":
			but = village.place(b, Vector2(b.pos) + Vector2.from_angle(monde.alea.randf() * TAU) * 20.0, _places(b, p), z) if not b.is_empty() else but
		"chez":
			but = porte(b) if not b.is_empty() else but
		"flaner":
			but = monde.point_libre(o.pos, z)
	p.place = but
	p.etat = "vers"
	p.temps = 0.0
	if but == Vector2.INF or (p.pos.distance_to(but) > 0.15 and not village.gens._marcher_vers(p, but)):
		if o.type == "installer":
			village._dire("impossible", {"p": p})
			renoncer(p)
		p.poste = 0
		village.gens._suivant(p)


func _places(b: Dictionary, sauf) -> Array:
	return village.gens.gens.filter(func(q): return q != sauf and q.bat() == b.n and q.place != Vector2.INF).map(func(q): return q.place)


## Devant la porte.
func porte(b: Dictionary) -> Vector2:
	return Vector2(b.pos) + Vector2(sin(b.tour), cos(b.tour)) * (float(village.infos(b).barre) + 0.5)


## Le long de la façade, à x m de la porte.
func devanture(b: Dictionary, x: float) -> Vector2:
	return porte(b) + Vector2(cos(b.tour), -sin(b.tour)) * x


## Il est arrivé, ou il y est encore.
func vivre(p, dt: float) -> void:
	var o: Dictionary = p.ordre
	var b: Dictionary = _bat(int(o.get("b", 0)))
	p.temps += dt
	match o.type:
		"installer":
			if o.has("b"):
				if b.is_empty() or b.habitant > 0:   # chantier retiré, ou maison prise
					o.erase("b")
					perimer()
					village.gens._suivant(p)
					return
				village.gens._regarder(p, b.pos, dt)
				if b.fini:
					_emmenager(p, b)
			elif o.has("prix"):
				_fonder(p)
			else:   # il attend que la réserve ait de quoi
				var prix: Dictionary = village.prix_bat(Age3.ZONES[o.z].bat)
				if village.manque_pour(prix) == "":
					village._payer(prix)
					o["prix"] = prix
					partir(p)
		"courses":
			village.gens._regarder(p, b.pos if not b.is_empty() else o.pos, dt)
			if p.temps >= ACHATS_S:
				var chez := maison(p)
				if not b.is_empty() and village.en_service(b):
					_manger(chez)
				village.gens._commencer(p, _ordre_chez(chez, true))
		"chez", "flaner":
			if p.temps >= (CHEZ_S if o.type == "chez" else FLANER_S):
				village.gens._repos(p)
		"tenir":
			if b.is_empty() or not village.en_service(b):
				p.poste = 0
				village.gens._repos(p)
				return
			village.gens._regarder(p, porte(b) * 2.0 - Vector2(b.pos) if b.get("habitant", 0) == p.n else village.centre(b), dt)   # le marchand regarde la rue
			if p.temps >= PLACE_S:
				partir(p)


static func _ordre_chez(b: Dictionary, sac := false) -> Dictionary:
	return {"type": "chez", "b": b.n, "pos": b.pos, "sac": sac}


## Pose sa maison, et son champ derrière, sur la parcelle ; si on a bâti là entre-temps, il en prend une autre.
func _fonder(p) -> void:
	var o: Dictionary = p.ordre
	var type: String = Age3.ZONES[o.z].bat
	var place: Vector2 = village.monde.centre(village.monde.maille(o.pos) + _vers_le_fond(o.tour) * (CHAMP - int(MAISON[o.z])))
	if village.refus(type, o.pos, p) != "" or (o.z == "agricole" and village.refus("parcelles", place, p) != ""):
		perimer()
		var l := libres(o.z).filter(func(e): return not e.has("b"))
		if l.is_empty():
			renoncer(p)
			village._dire("zone_pleine", {"type": o.z, "nb": 1, "lots": 0})
			village.gens._suivant(p)
			return
		l.sort_custom(func(a, b): return a.pos.distance_squared_to(p.pos) < b.pos.distance_squared_to(p.pos))
		o.pos = l[0].pos
		o.tour = l[0].tour
		perimer()
		partir(p)
		return
	village._payer(o.prix, 1)          # fonder reprend le prix, et le rendra si le chantier est retiré
	var b: Dictionary = village.fonder(type, o.pos, {"tour": o.tour}, p)
	if b.is_empty():
		o.erase("prix")
		partir(p)
		return
	if o.z == "agricole":
		b.champ = village.semer(b, place).n
	o["b"] = b.n
	o.erase("prix")
	partir(p)


## Un nouvel ordre, un chantier impossible : ce qu'il avait pris revient à la réserve.
func renoncer(p) -> void:
	var o: Dictionary = p.ordre
	var b: Dictionary = _bat(int(o.get("b", 0)))
	if not b.is_empty() and not b.fini:
		village.retirer(b)
	elif o.has("prix") and not o.has("b"):
		village._payer(o.prix, 1)
	o.erase("prix")
	perimer()


## Sa maison est bâtie : il est habitant.
func _emmenager(p, b: Dictionary) -> void:
	village.gens.rendre_chariot(p)
	p.charge = 0
	p.file.clear()
	p.habitant = b.n
	p.poste = 0
	p.prete = 0.0
	b.habitant = p.n
	b.membres = 1.0
	b.nourri = 1.0
	b.jeune = Age.JOUR * 0.5
	village.gens._repos(p)
	perimer()
	_compter()
	village._dire("installe", {"p": p, "b": b})


# --- La vie d'un habitant --------------------------------------------------------------------------------

## Le bâtiment de ce numéro ; 0, celui du centre, veut dire aucun : personne n'y habite ni n'y travaille.
func _bat(n: int) -> Dictionary:
	return village.batiments.get(n, {}) if n > 0 else {}


func maison(p) -> Dictionary:
	return _bat(p.habitant)


## Il vient de finir ce qu'il faisait.
func suite(p) -> void:
	var gens = village.gens
	var b := maison(p)
	if not village.en_service(b):
		gens._commencer(p, _ordre_chez(b))
	elif b.champ > 0:
		var champ: Dictionary = village.batiments[b.champ]
		gens._commencer(p, gens.ordre_au("cultiver" if champ.fini else "batir", champ))
	elif b.jeune >= Age.JOUR and not _marches.is_empty():
		# À la boutique près de chez lui ; sinon, et pour les marchands, au marché le plus proche.
		var pres: bool = village.commerce.servies.has(b.n) and b.type != "boutique" and not _boutiques.is_empty()
		var m := _proche(_boutiques, b.pos) if pres else _proche(_marches, p.pos)
		gens._commencer(p, {"type": "courses", "b": m.n, "pos": m.pos})
	else:
		var e := _emploi(p, b)
		if e.is_empty():
			gens._commencer(p, {"type": "flaner", "pos": Vector2(b.pos) + Vector2.from_angle(village.monde.alea.randf() * TAU) * village.monde.alea.randf_range(6.0, 14.0)})
		else:
			gens._commencer(p, gens.ordre_au(gens.METIERS.get(e.type, "tenir"), e))


## Au travail : le temps se paie, et on s'arrête pour aller au marché. Vrai s'il a posé l'ouvrage.
func pause(p, dt: float) -> bool:
	var b := maison(p)
	if b.champ > 0 or p.ordre.type in ["courses", "chez", "flaner"]:
		return false
	if village.sait("3A4") and b.type != "boutique":   # un marchand vit de ses ventes
		p.gagne += Age3.SALAIRE * dt / Age.JOUR
	if b.jeune < Age.JOUR or p.charge > 0 or _marches.is_empty():
		return false
	suite(p)
	return true


static func _proche(l: Array, q: Vector2) -> Dictionary:
	return l.reduce(func(m, b): return b if b.pos.distance_squared_to(q) < m.pos.distance_squared_to(q) else m)


## Personnes qu'un bâtiment posé à la main emploie.
func places(b: Dictionary) -> int:
	if b.get("chez", 0) > 0:
		return 0
	if village.gens.METIERS.has(b.type):
		return village.gens._places_max(village.gens.METIERS[b.type])
	return Age3.POSTES[b.type][0] if Age3.POSTES.has(b.type) else 0


## Où il travaille : son poste, sinon le plus proche qui soit libre ; d'abord ce qui se cultive ou se fabrique.
func _emploi(p, chez: Dictionary) -> Dictionary:
	if chez.type == "boutique":   # il la tient
		p.poste = chez.n
		return chez
	var e := _poste(p)
	if not e.is_empty() and village.en_service(e):
		return e
	p.poste = 0
	var pris := {}
	for q in village.gens.gens:
		if q != p:
			var n: int = q.poste if q.poste > 0 else (q.bat() if q.ordre.get("type", "") in village.gens.METIERS.values() else 0)
			pris[n] = int(pris.get(n, 0)) + 1
	var dmin := INF
	for b in village.batiments.values():
		if int(pris.get(b.n, 0)) >= places(b) or not village.en_service(b):
			continue
		var d: float = b.pos.distance_to(chez.pos) + (0.0 if village.gens.METIERS.has(b.type) else 1000.0)
		if d < dmin:
			dmin = d
			e = b
	if dmin == INF:
		return {}
	p.poste = e.n
	return e


## Le bâtiment de son métier.
func _poste(p) -> Dictionary:
	return _bat(p.poste)


## « Potière », « Marchand », « Sans métier »
func metier(p) -> String:
	var b := maison(p)
	var e := _poste(p)
	var type: String = b.type if not b.is_empty() and b.champ > 0 else str(e.get("type", ""))
	if Age3.METIERS.has(type):
		return Age3.METIERS[type][int(p.femme)]
	return Age3.POSTES[type][1 + int(p.femme)] if Age3.POSTES.has(type) else "Sans métier"


## Où ce paysan porte son grain : le marché, le village ou le domaine le plus proche. Rien avant le marché : il le dépose comme les autres.
func debouche(p) -> Array:
	if p.porte != "grain" or _marches.is_empty() or maison(p).champ == 0:
		return []
	var b := _proche(_relais, p.pos)
	return [b, village.monde.autour(village.centre(b), village.rayon_depot(b), p.pos)]


## Il y est : rend ce qui est allé dans la réserve.
func livrer(p) -> int:
	return _partager(p.charge, maison(p), p)


## Une récolte : votre part, la table du paysan, et le reste au marché, qu'il lui paie.
func _partager(n: float, b: Dictionary, p) -> int:
	n = village.moudre(n)
	_du += n * part / 100.0
	var a := int(_du)
	_du -= a
	var reste := n * (100 - part) / 100.0
	reste -= _manger(b, reste)
	vivres = minf(maxf(vivres, Age3.VIVRES * _marches.size()), vivres + reste)   # le surplus part avec les marchands de passage
	if p != null:   # le marché ne va pas sans la monnaie
		p.gagne += reste * Age3.VALEUR / Age3.LOT
	return village.garder("nourriture", a)


## La famille mange pour le temps passé : sa récolte d'abord, puis ce qu'elle trouve au marché. Rend ce qui est pris à la récolte.
func _manger(b: Dictionary, recolte := 0.0) -> float:
	var faut: float = Age3.REPAS * b.membres * b.jeune / Age.JOUR
	var pris := minf(faut, recolte)
	var achat := minf(faut - pris, vivres)
	vivres -= achat
	achat += village.crise.secourir(faut - pris - achat)
	b.nourri = (pris + achat) / faut if faut > 0.0 else 1.0
	b.jeune = 0.0
	return pris


## Ce qu'il fait en ce moment, en clair.
func activite(p) -> String:
	var la: bool = p.etat == "travail"
	match p.ordre.type:
		"installer":
			if p.bat() > 0:
				return "Bâtit sa maison" if la else "Va bâtir sa maison"
			if p.ordre.has("prix"):
				return "Porte ses matériaux à sa parcelle"
			return "Attend ses matériaux : " + village.manque_pour(village.prix_bat(Age3.ZONES[p.ordre.z].bat)).to_lower().trim_suffix(".") if la else "Va prendre ses matériaux"
		"courses": return "Au marché" if la else "Va au marché"
		"chez": return "Chez " + ("elle" if p.femme else "lui") if la else "Rentre à la maison"
		"flaner": return "Cherche un métier"
		"tenir" when p.bat() == p.habitant: return "Tient sa boutique" if la else "Va à sa boutique"
		"tenir":
			var ou: String = village.forme(village.batiments[p.bat()].type).nom if village.batiments.has(p.bat()) else ""
			return ("À son poste : " if la else "Va à son poste : ") + ou.to_lower()
	return ""


# --- Les familles -----------------------------------------------------------------------------------------

## Personnes que cette maison peut loger.
func famille_max(b: Dictionary) -> int:
	return int(village.infos(b).famille * (Age3.EAU if village.eau() else 1.0))


## 0 mécontente, 1 ni l'un ni l'autre, 2 contente ; et pourquoi : [niveau, raisons].
func humeur(b: Dictionary) -> Array:
	var note := 0
	var l := []
	if not _marches.is_empty():
		note += [1, 0, -1][Age3.PARTS.find(part)]
		if part != Age3.PART:
			l.append("votre part est " + ("légère" if part < Age3.PART else "lourde"))
		var pres: bool = _proche(_marches, b.pos).pos.distance_to(b.pos) <= Age3.MARCHE_PRES
		if pres or village.commerce.servies.has(b.n):
			note += 1
			l.append("le marché est tout près" if pres else "une boutique est tout près")
		if b.nourri < 0.5:
			note -= 2
			l.append("la famille a faim")
	var p = village.gens.personne(b.habitant)
	if b.champ == 0 and p != null and p.poste == 0:
		note -= 1
		l.append("pas de métier")
	return [1 + signi(note), l]


## Ce poste est aux champs ou à l'élevage.
func places_aux_champs(poste: int) -> bool:
	return str(_bat(poste).get("type", "")) in ["parcelles", "ferme", "prairie"]


## « Contente : le marché est tout près »
func dire_humeur(b: Dictionary) -> String:
	var h := humeur(b)
	return ["Mécontente", "Ni contente ni mécontente", "Contente"][h[0]] + (" : " + ", ".join(h[1]) if not h[1].is_empty() else "")


## Habitants installés avec leur famille, sans compter ceux que l'on voit.
func familles() -> int:
	return _familles


func _compter() -> void:
	_familles = 0
	for b in village.batiments.values():
		if Age3.LOGIS.has(b.type):
			_familles += maxi(0, int(b.membres) - int(b.habitant > 0))


## Ce que l'on sait de cette zone : maisons habitées, chantiers, parcelles libres, habitants, et combien de chaque humeur.
func bilan(type: String) -> Dictionary:
	var d := {"maisons": 0, "chantiers": 0, "vides": 0, "libres": libres(type).size() if attend(type) == "" else 0, "habitants": 0, "humeurs": [0, 0, 0], "affames": 0}
	for b in village.batiments.values():
		if b.type != Age3.ZONES[type].bat:
			continue
		if not b.fini:
			d.chantiers += 1
		elif b.habitant == 0 and b.membres < 1.0:
			d.vides += 1
		else:
			d.maisons += 1
			d.habitants += int(b.membres)
			d.humeurs[humeur(b)[0]] += int(b.membres)
			d.affames += int(b.nourri < 0.5)
	return d


## Il est mort : sa famille garde la maison ; au bout d'un jour, l'un des siens prend sa suite.
func perdre(p) -> void:
	var b := maison(p)
	if not b.is_empty():
		b.habitant = 0
		b.deuil = 0.0
		b.membres = maxf(0.0, b.membres - 1.0)
		perimer()
		_compter()


## Sa maison est démolie : il redevient travailleur, sa famille s'en va.
func deloger(b: Dictionary) -> void:
	var p = village.gens.personne(int(b.get("habitant", 0)))
	if p != null:
		p.habitant = 0
		p.poste = 0
		p.prete = 0.0
		p.oisif = 0.0
		village.gens._repos(p)


# --- Le temps passe -----------------------------------------------------------------------------------------

## Les marchés et les boutiques où l'on achète, et là où les paysans portent aussi leur grain : les villages, les domaines.
func relever() -> void:
	_marches = village.actifs("marche")
	_boutiques = village.actifs("boutique").filter(_tenue)
	_relais = _marches + village.actifs("bourg") + village.actifs("domaine")


## Quelqu'un tient cette boutique : ni mort, ni parti donner un coup de main.
func _tenue(b: Dictionary) -> bool:
	var p = village.gens.personne(b.habitant) if b.habitant > 0 else null
	return p != null and p.prete == 0.0


func boutiques() -> Array:
	return _boutiques


func avancer(dt: float) -> void:
	_t += dt
	if _t < PAUSE:
		return
	var t := _t
	_t = 0.0
	relever()
	for type in types():
		if not ouvertes.has(type) and attend(type) == "":
			ouvertes[type] = true
			village._dire("zone_ouverte", {"type": type})
	for k in attente:
		attente[k] = maxf(0.0, attente[k] - t)
	var arrivees := Age3.ARRIVEES * t / Age.JOUR * (Age3.APPEL if appel > 0.0 else 1.0)
	appel = maxf(0.0, appel - t)
	for b in village.batiments.values():
		if Age3.LOGIS.has(b.type) and b.fini:
			_tenir(b, t, arrivees)
	_compter()
	_suivre_chacun(t)


## Une maison : la faim, les arrivées, la suite de qui est mort.
func _tenir(b: Dictionary, t: float, arrivees: float) -> void:
	if b.habitant == 0:
		b.deuil += t
		if b.membres >= 1.0 and b.deuil >= Age.JOUR:
			var p = village.gens.naitre(porte(b))
			p.habitant = b.n
			b.habitant = p.n
			village._dire("heritier", {"p": p, "b": b})
		return
	b.jeune += t
	if b.champ > 0 and b.jeune >= Age.JOUR and not _marches.is_empty():   # la récolte tarde : l'un des siens va au marché
		_manger(b)
	if b.jeune > JEUNE_J * Age.JOUR and not _marches.is_empty():
		b.nourri = 0.0
	if not _marches.is_empty() and b.nourri >= 0.5 and village.en_service(b):
		b.membres = maxf(b.membres, minf(famille_max(b), b.membres + arrivees * Age3.ACCUEIL[humeur(b)[0]]))


## Qui aide finit par rentrer ; qui n'a rien à faire depuis une demi-journée s'installe.
func _suivre_chacun(t: float) -> void:
	var gens = village.gens
	var diriges := 0
	var oisifs := []
	var rentres := 0
	for p in gens.gens.duplicate():
		if p.habitant > 0:
			p.compte += t
			if p.compte >= Age.JOUR:
				p.compte = 0.0
				p.salaire = p.gagne
				p.gagne = 0.0
			if p.prete > 0.0:
				p.prete = maxf(0.0, p.prete - t)
				if p.prete == 0.0:
					gens.arreter([p])
					rentres += 1
		elif p.arme == "" and not p.renfort:
			p.oisif = p.oisif + t if p.etat == "repos" and p.file.is_empty() else 0.0
			if p.ordre.get("type", "") != "installer":
				diriges += 1
				if p.oisif >= Age3.OISIF_S:
					oisifs.append(p)
	if rentres > 0:
		village._dire("aide_finie", {"nb": rentres})
	if diriges > Age3.DIRIGES and not oisifs.is_empty():
		_partir_seul(oisifs[0])


## Vers la zone qui en a besoin, s'il y a une parcelle et de quoi bâtir pour lui après ceux qui sont déjà en route.
func _partir_seul(p) -> void:
	var n := {"fermette": 0, "logis": 0, "boutique": 0}
	for b in village.batiments.values():
		if n.has(b.type):
			n[b.type] += 1
	var ordre := ["agricole", "residentielle"] if n.fermette * 2 <= n.logis else ["residentielle", "agricole"]
	ordre.insert(0 if (n.boutique + 1) * Age4.BOUTIQUE_POUR <= n.fermette + n.logis else 2, "commerciale")
	for type in ordre:
		if not ouvertes.has(type) or libres(type).is_empty():
			continue
		var prix := {"bois": 0, "pierre": 0}
		for z in [type] + village.gens.gens.filter(func(q): return q.ordre.get("type", "") == "installer" and not q.ordre.has("prix") and not q.ordre.has("b")).map(func(q): return q.ordre.z):
			for r in village.prix_bat(Age3.ZONES[z].bat):
				prix[r] += village.prix_bat(Age3.ZONES[z].bat)[r]
		if village.manque_pour(prix) == "" or _proche(libres(type), p.pos).has("b"):
			if installer([p], type, p.pos) > 0:
				village._dire("part_seul", {"p": p, "type": type})
			return


# --- Pouvoirs, coup de main ----------------------------------------------------------------------------------

## Pourquoi on ne peut pas lancer ce pouvoir ; vide si c'est possible.
func refuse(quoi: String) -> String:
	var type: String = Age3.POUVOIRS[quoi].zone
	if attend(type) != "":
		return "La %s n'est pas ouverte" % str(Age3.ZONES[type].nom).to_lower()
	var reste: float = {"appel": appel, "foire": village.commerce.foire}.get(quoi, 0.0)
	if reste > 0.0:
		return "En cours : encore %s" % jours(reste)
	if attente[quoi] > 0.0:
		return "Encore %s d'attente" % jours(attente[quoi])
	if quoi == "moisson" and _prets().is_empty():
		return "Aucun champ n'a de grain en ce moment"
	if quoi == "foire" and village.actifs("halle").is_empty():
		return "La Grande Halle n'est pas en service"
	return ""


static func jours(s: float) -> String:
	var j := s / Age.JOUR
	return "%d jours" % ceili(j) if j > 1.0 else "moins d'un jour"


## Champs semés, mûrs ou non.
func _prets() -> Array:
	return village.actifs("parcelles").filter(func(b): return b.phase != "preparer")


func lancer(quoi: String) -> bool:
	if refuse(quoi) != "":
		return false
	attente[quoi] = Age3.POUVOIR_J * Age.JOUR
	var d := {"quoi": quoi, "champs": 0, "garde": 0}
	if quoi == "appel":
		appel = Age3.APPEL_J * Age.JOUR
	elif quoi == "foire":
		village.commerce.ouvrir_foire()
	else:
		for b in _prets():
			var n: float = b.grain if b.phase == "mure" else roundf(village.recolte(b))
			b.merge({"phase": "preparer", "travail": 0.0, "grain": 0.0}, true)
			d.champs += 1
			var chez: Dictionary = _bat(int(b.get("chez", 0)))
			d.garde += village.garder("nourriture", int(village.moudre(n))) if chez.is_empty() or _marches.is_empty() else _partager(n, chez, village.gens.personne(chez.habitant))
	village._dire("pouvoir", d)
	return true


func refuse_aide() -> String:
	var aident: Array = village.gens.gens.filter(func(p): return p.prete > 0.0)
	if not aident.is_empty():
		return "%d habitants aident déjà : encore %s" % [aident.size(), jours(aident[0].prete)]
	return "Personne n'est encore installé" if village.gens.installes().is_empty() else ""


## Les dix habitants les plus proches du centre laissent leur travail et se dirigent pendant deux jours.
func aider() -> Array:
	if refuse_aide() != "":
		return []
	var monde: Monde = village.monde
	var l: Array = village.gens.installes()
	l.sort_custom(func(a, b): return a.pos.distance_squared_to(monde.site) < b.pos.distance_squared_to(monde.site))
	l = l.slice(0, Age3.COUP_DE_MAIN)
	for p in l:
		p.prete = Age3.COUP_DE_MAIN_J * Age.JOUR
	village.gens.arreter(l)
	village.gens.aller(l, monde.site + Vector2(0.0, 12.0))
	village._dire("aide", {"qui": l})
	return l


# --- Sauvegarde ------------------------------------------------------------------------------------------------

## Les mailles, par bandes : x, y, longueur.
func ecrire() -> Dictionary:
	var z := {}
	for type in Age3.ZONES:
		z[type] = []
	for c: Vector2i in mailles:
		var type: String = mailles[c]
		if mailles.get(c - Vector2i(1, 0), "") == type:
			continue
		var n := 1
		while mailles.get(c + Vector2i(n, 0), "") == type:
			n += 1
		z[type].append_array([c.x, c.y, n])
	return {"zones": z, "ouvertes": ouvertes.keys(), "part": part, "vivres": vivres, "attente": attente.duplicate(), "appel": appel, "du": _du}


## Absent d'une partie d'avant la version 10. À appeler une fois les bâtiments relus.
func lire(d: Dictionary) -> void:
	for type in d.get("zones", {}):
		var l: Array = d.zones[type]
		for k in range(0, l.size() - 2, 3):
			for x in int(l[k + 2]):
				mailles[Vector2i(int(l[k]) + x, int(l[k + 1]))] = str(type)
	for type in d.get("ouvertes", []):
		ouvertes[str(type)] = true
	part = int(d.get("part", Age3.PART))
	vivres = float(d.get("vivres", 0.0))
	appel = float(d.get("appel", 0.0))
	_du = float(d.get("du", 0.0))
	for k in attente:
		attente[k] = float((d.get("attente", {}) as Dictionary).get(k, 0.0))
	_compter()
