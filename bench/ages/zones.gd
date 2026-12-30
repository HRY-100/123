extends RefCounted
## Les zones, dès l'Âge III, comme dans CITÉ : le joueur les trace et les paie, puis des bâtiments de leur type y
## sortent de terre l'un après l'autre, serrés le long des routes. Vides, ils ne servent à rien : qui n'a pas d'ouvrage
## s'y installe de lui-même, ou sur l'ordre du joueur. Il devient habitant : il garde son nom, prend un métier, voit
## sa famille grandir, va au marché, et ne se dirige plus. Le marché reçoit les récoltes des paysans : une part
## pour la réserve, le reste pour nourrir la ville. À l'Âge IV, on achète aussi dans les boutiques ; à l'Âge V, on fait
## des biens dans les fabriques ; à l'Âge VI, on rend des services dans les bureaux, et votre part arrive en pièces : ce que
## tout cela rapporte est dans commerce.gd, industrie.gd et bureaux.gd. Sans affichage. Les textes et les nombres sont dans
## age3.gd à age6.gd ; les pas et les gestes, dans gens.gd.

const Monde := preload("res://bench/ages/monde.gd")
const Age := preload("res://bench/ages/age1.gd")
const Age3 := preload("res://bench/ages/age3.gd")
const Age4 := preload("res://bench/ages/age4.gd")
const Age5 := preload("res://bench/ages/age5.gd")
const Age6 := preload("res://bench/ages/age6.gd")
const GESTES := ["installer", "courses", "chez", "tenir", "flaner"]   # ce qu'ils font seuls, en plus des travaux de gens.gd
const SENS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]   # d'une route vers la parcelle
const FACE := 2                        # mailles de part et d'autre du milieu de la parcelle
const FOND := {"agricole": 8, "residentielle": 5, "commerciale": 5, "industrielle": 5, "bureaux": 5}   # mailles, de la route au fond
const MAISON := {"agricole": 1, "residentielle": 2, "commerciale": 2, "industrielle": 2, "bureaux": 2}   # rang du milieu de la maison
const CHAMP := 5                       # et de celui du champ
const JARDIN := 3                      # mailles de plus, en large et en profondeur, d'une grande parcelle : 16 m sur 16
const EQUIPE := ["fabrique", "bureau"]   # quelqu'un le tient et y habite ; les autres viennent y travailler
const CHEZ_SOI := ["boutique", "fabrique", "bureau"]   # on y travaille et on y habite
const PENTE := 0.4                     # comme pour un bâtiment (m)
const PAUSE := 0.5                     # s : ce qui n'a pas besoin d'être regardé à chaque pas
const CHEZ_S := 8.0
const ACHATS_S := 4.0
const FLANER_S := 8.0
const VOIR_S := 5.0                    # quand personne ne peut quitter les champs, on regarde de nouveau après ce temps
const PLACE_S := 25.0                  # à son poste, on change de place
const JEUNE_J := 2.5                   # jours sans manger, et la famille a faim

var village                            # village.gd
var mailles := {}                      # Vector2i → le type de la zone, une clé de Age3.ZONES
var ouvertes := {}                     # zones déjà ouvertes → true ; elles le restent
var part := Age3.PART                  # % des récoltes qui va dans la réserve
var vivres := 0.0                      # nourriture au marché, pour les habitants
var garde: int = Age5.RESERVE          # nourriture que le marché vous laisse
var achats := [0, 0]                   # nourriture que le marché a achetée à votre réserve : hier, aujourd'hui
var attente := {}                      # pouvoir → s avant de pouvoir le relancer
var appel := 0.0                       # s d'Appel aux familles qui restent
var _lots := {}                        # type → parcelles libres, tant que rien n'a changé
var _vides := {}                       # type → bâtiments où personne n'habite ni ne va
var _pousse := 0.0                     # s depuis le dernier chantier sorti de terre
var _hauteurs := {}                    # maille → hauteur du sol
var _hasard := RandomNumberGenerator.new()   # à part de monde.alea : le reste du jeu garde ses tirages
var grandes := 0.33                    # part des chantiers qui prennent un jardin, quand il y a la place ; 0 : jamais
var recoltes := [0.0]                  # nourriture que les paysans ont tirée des champs pour les habitants, un nombre par jour ; aujourd'hui en dernier
var _midi := 0.0                       # s passées de ce jour
var _partent := 0.0                    # s depuis le dernier paysan parti vers une autre zone
var _t := 0.0
var _du := 0.0                         # part d'unité déjà due à la réserve
var _faute := 0.0                      # part d'unité que le marché doit encore y prendre
var _prix := 0.0                       # et part de pièce qu'il vous doit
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
		return "Demande : l'Âge %s" % {3: "III", 4: "IV", 5: "V", 6: "VI"}[int(z.get("age", 3))]
	if village.actifs(z.monument).is_empty():
		var f: Dictionary = village.forme(z.monument)
		l.append("%s en service" % (f.nom if f.has("places") else z.get("forme", f.nom)))
	l.append_array(z.savoirs.filter(func(c): return not village.sait(c)).map(village.nom))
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


## Ce que coûte cette zone sur ces mailles : le prix du bâtiment par parcelle de terrain nu. Il n'y a plus rien à payer ensuite.
func prix(type: String, l: Array) -> Dictionary:
	var pris := _pris()
	var n := l.filter(func(c): return not pris.has(c) and not village.routes.mailles.has(c) and not village.vapeur.rails.has(c)).size()
	var d := {}
	var p: Dictionary = village.prix_bat(Age3.ZONES[type].bat)
	for r in p:
		d[r] = ceili(float(p[r]) * n / ((FACE * 2 + 1) * int(FOND[type])))
	return d


## Trace une zone dans ce rectangle, à la place d'une autre, si la réserve peut la payer ; type vide : l'efface.
## Ce qui est bâti reste. Rend le nombre de mailles.
func tracer(type: String, a: Vector2, b: Vector2) -> int:
	var l := rectangle(a, b).filter(func(c): return mailles.get(c, "") != type)
	var cout := prix(type, l) if type != "" else {}
	if l.is_empty() or village.manque_pour(cout) != "":
		return 0
	village._payer(cout)
	_peindre(type, l)
	return l.size()


func _peindre(type: String, l: Array) -> void:
	for c in l:
		if type == "":
			mailles.erase(c)
		else:
			mailles[c] = type
	perimer()
	village._dire("zone", {"type": type, "mailles": l})


## Le joueur démolit ce bâtiment : sa parcelle quitte la zone, rien n'y repousse.
func oublier(b: Dictionary) -> void:
	b = _bat(int(b.get("chez", 0))) if b.get("chez", 0) > 0 else b
	for type in Age3.ZONES if Age3.LOGIS.has(b.get("type", "")) else {}:
		if Age3.ZONES[type].bat == b.type:
			var l := (_sol(type, b.pos, b.tour) + jardin(b)).filter(func(c): return mailles.get(c, "") == type)
			if not l.is_empty():
				_peindre("", l)


## La zone qui passe ici, ou rien.
func en(q: Vector2) -> String:
	return mailles.get(village.monde.maille(q), "")


# --- Les parcelles ------------------------------------------------------------------------------------

## Une route, un bâtiment, une zone ou un ordre a changé : tout est à recompter.
func perimer() -> void:
	_lots.clear()
	_vides.clear()


## Parcelles où un bâtiment va sortir de terre : {pos, tour}.
func libres(type: String) -> Array:
	if not _lots.has(type):
		_lots[type] = _chercher(type, mailles)
	return _lots[type]


## Bâtiments de cette zone, terminés ou non, qui attendent quelqu'un.
func vides(type: String) -> Array:
	if not _vides.has(type):
		var promis := {}
		for p in village.gens.gens:
			for o in [p.ordre] + p.file:
				if o.get("type", "") == "installer":
					promis[int(o.b)] = true
		_vides[type] = village.batiments.values().filter(func(b): return b.type == Age3.ZONES[type].bat and vide(b) and not promis.has(b.n))
	return _vides[type]


## Personne n'y habite : il ne sert à rien.
static func vide(b: Dictionary) -> bool:
	return Age3.LOGIS.has(b.get("type", "")) and b.habitant == 0 and b.membres < 1.0


func _pris() -> Dictionary:
	var pris := {}
	for b in village.batiments.values():
		for c in village.routes.terrain(b):
			pris[c] = true
		for c in jardin(b):
			pris[c] = true
	return pris


## Mailles du jardin d'un grand bâtiment de zone, en plus de son terrain ; vide pour les autres.
func jardin(b: Dictionary) -> Array:
	var cote := int(b.get("jardin", 0))
	if cote == 0:
		return []
	for type in Age3.ZONES:
		if Age3.ZONES[type].bat == b.type:
			return _autour(type, b.pos, b.tour, cote)
	return []


## Le jardin : sur le côté (cote : 1 ou −1) et derrière la parcelle, la façade restant au bord de la route.
func _autour(type: String, pos: Vector2, tour: float, cote: int) -> Array:
	var u := _vers_le_fond(tour)
	var x := Vector2i(roundi(cos(tour)), roundi(-sin(tour))) * cote
	var q: Vector2i = village.monde.maille(pos) - u * int(MAISON[type])
	var out := []
	for k in int(FOND[type]) + JARDIN:
		for j in range(-FACE, FACE + JARDIN + 1):
			if k >= int(FOND[type]) or j > FACE:
				out.append(q + u * k + x * j)
	return out


## Le côté où ce chantier peut prendre un jardin, tiré au sort ; 0 : parcelle ordinaire. Une ferme a déjà son champ.
func _tirer_jardin(type: String, lot: Dictionary) -> int:
	if type == "agricole" or _hasard.randf() >= grandes:
		return 0
	var monde: Monde = village.monde
	var pris := _pris()
	pris.merge(village.vapeur.rails)
	var premier := 1 if _hasard.randf() < 0.5 else -1
	for cote: int in [premier, -premier]:
		var l := _autour(type, lot.pos, lot.tour, cote)
		if l.all(func(c): return mailles.get(c, "") == type and not pris.has(c) and not village.routes.mailles.has(c) and monde.libre(c) and monde.terre_ferme(monde.centre(c))) and _plat(_sol(type, lot.pos, lot.tour) + l):
			return cote
	return 0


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


## Le long des routes en service, d'un bout à l'autre et de chaque côté, sans rien chevaucher ni laisser entre deux.
func _chercher(type: String, ou: Dictionary) -> Array:
	var monde: Monde = village.monde
	var pris := _pris()
	pris.merge(village.vapeur.rails)
	var mines: Array = village.royaume.charbon + village.royaume.petrole
	var out := []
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
		if not l.all(func(c): return ou.get(c, "") == type and not pris.has(c) and not village.routes.mailles.has(c) and monde.terre_ferme(monde.centre(c))):
			continue
		if not _plat(l):
			continue
		var pos := monde.centre(q + u * int(MAISON[type]))
		if village.gens.combat.repaire.debout() and pos.distance_to(village.gens.combat.repaire.pos) < Age3.REPAIRE_LIBRE:
			continue
		if mines.any(func(q): return q.distance_to(milieu(type, {"pos": pos, "tour": atan2(-u.x, -u.y)})) < Age5.CHARBON_R + 8.0):
			continue
		for c in l:
			pris[c] = true
		var lot := {"pos": pos, "tour": atan2(-u.x, -u.y)}
		if _defrichable(type, lot, l):   # sinon la place est gardée : les voisins restent collés quand la pierre ou les baies sont prises
			out.append(lot)
	return out


## Rien n'y pousse que des arbres : on les abat pour bâtir. La pierre et les baies, elles, se récoltent d'abord.
func _defrichable(type: String, lot: Dictionary, l: Array) -> bool:
	var monde: Monde = village.monde
	if l.all(monde.libre):
		return true
	var ici := _gisements(type, lot)
	if ici.is_empty() or not ici.all(func(g): return g.genre == "arbre"):
		return false
	var arbres := {}
	for g in ici:
		arbres[monde.maille(g.pos)] = true
	return l.all(func(c): return monde.libre(c) or arbres.has(c))


## Ce qui se récolte sur cette parcelle.
func _gisements(type: String, lot: Dictionary) -> Array:
	var c := milieu(type, lot)
	var u := Vector2(_vers_le_fond(lot.tour))
	var cotes := Vector2(FACE + 0.5, int(FOND[type]) * 0.5) * Monde.PAS + Vector2.ONE * 1.5   # une pierre déborde de sa maille
	return village.monde.pres(c, cotes.length()).filter(func(g):
		var d: Vector2 = g.pos - c
		return absf(d.dot(u.orthogonal())) < cotes.x and absf(d.dot(u)) < cotes.y)


## Sur une parcelle libre tirée au sort, un bâtiment de cette zone sort de terre, avec son champ si c'est une ferme.
func _pousser(type: String) -> void:
	if libres(type).is_empty():
		return
	var monde: Monde = village.monde
	var lot: Dictionary = libres(type)[_hasard.randi() % libres(type).size()]
	var cote := _tirer_jardin(type, lot)
	var sol := _sol(type, lot.pos, lot.tour)
	for g in _gisements(type, lot).filter(func(x): return sol.has(monde.maille(x.pos))):
		monde.epuiser(g)
		village._dire("defriche", {"g": g})
	var b: Dictionary = village.pousser(Age3.ZONES[type].bat, lot.pos, lot.tour)
	if cote != 0:
		b.jardin = cote
		perimer()
	if type == "agricole":
		b.champ = village.semer(b, monde.centre(monde.maille(lot.pos) + _vers_le_fond(lot.tour) * (CHAMP - int(MAISON[type])))).n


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


# --- « S'installer » ------------------------------------------------------------------------------------

## Ces travailleurs s'installent dans les bâtiments vides de cette zone, au plus près de q, un par bâtiment. Rend
## combien y vont.
func installer(qui: Array, type: String, q: Vector2, ajouter := false) -> int:
	var reste := qui.filter(func(p): return p.arme == "" and p.equipe == "" and not p.renfort and p.habitant == 0)
	var nb := reste.size()
	if not ajouter:                    # ce qu'ils avaient à faire, ils ne le feront plus
		for p in reste:
			p.file.clear()
			if p.ordre.get("type", "") == "installer":
				village.gens.arreter([p])
	perimer()
	var l := vides(type).duplicate()
	l.sort_custom(func(a, b): return a.pos.distance_squared_to(q) < b.pos.distance_squared_to(q))
	for b in l.slice(0, nb):
		var mieux = reste[0]
		for p in reste:
			if p.pos.distance_squared_to(b.pos) < mieux.pos.distance_squared_to(b.pos):
				mieux = p
		reste.erase(mieux)
		village.gens.ordonner(mieux, {"type": "installer", "b": b.n, "pos": b.pos}, ajouter)
	perimer()
	if not reste.is_empty():
		village._dire("zone_pleine", {"type": type, "nb": reste.size()})
	return nb - reste.size()


## Va là où ce qu'il fait l'appelle : le bâtiment qui l'attend, le marché, son poste, sa porte.
func partir(p) -> void:
	var o: Dictionary = p.ordre
	var monde: Monde = village.monde
	var z := monde.zone(p.pos)
	var b: Dictionary = _bat(int(o.get("b", 0)))
	var but := Vector2.INF
	match o.type:
		"installer":
			if vide(b):
				but = porte(b) if b.fini else village.place(b, p.pos, _places(b, p), z)
		"courses":
			if not b.is_empty():
				but = devanture(b, monde.alea.randf_range(-1.6, 1.6)) if b.type == "boutique" else village.aupres(b, p.pos)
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
		p.poste = 0
		village.gens._suivant(p)


func _places(b: Dictionary, sauf) -> Array:
	return village.gens.gens.filter(func(q): return q != sauf and q.bat() == b.n and q.place != Vector2.INF).map(func(q): return q.place)


## Devant la porte.
func porte(b: Dictionary) -> Vector2:
	return village.devant(b, village.AU_MUR)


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
			if not vide(b):   # démoli, ou pris
				perimer()
				village.gens._suivant(p)
				return
			village.gens._regarder(p, b.pos, dt)
			if b.fini:
				_emmenager(p, b)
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
	p.oisif = 0.0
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
			gens._commencer(p, gens.ordre_au("fabriquer" if e.type in EQUIPE else gens.METIERS.get(e.type, "tenir"), e))


## Au travail : le temps se paie, et on s'arrête pour aller au marché. Vrai s'il a posé l'ouvrage.
func pause(p, dt: float) -> bool:
	var b := maison(p)
	if b.champ > 0 or p.ordre.type in ["courses", "chez", "flaner"]:
		return false
	if p.ordre.type == "fabriquer" and _ferme(_poste(p)):   # le maître n'est plus là
		p.poste = 0
		suite(p)
		return true
	if village.sait("3A4") and not b.type in CHEZ_SOI:   # un marchand, un fabricant, un directeur vivent de leurs ventes
		p.gagne += Age3.SALAIRE * dt / Age.JOUR
	if b.jeune < Age.JOUR or p.charge > 0 or _marches.is_empty():
		return false
	suite(p)
	return true


static func _proche(l: Array, q: Vector2) -> Dictionary:
	return l.reduce(func(m, b): return b if b.pos.distance_squared_to(q) < m.pos.distance_squared_to(q) else m)


## Une fabrique ou un bureau que personne ne tient : ceux qui y travaillent n'ont rien à y faire.
func _ferme(b: Dictionary) -> bool:
	return b.get("type", "") in EQUIPE and not _tenue(b)


## Personnes qu'un bâtiment emploie, en plus de ceux qui y habitent.
func places(b: Dictionary) -> int:
	if b.get("chez", 0) > 0:
		return 0
	if b.type in EQUIPE:   # la place du maître est gardée, même quand il est en ville
		return village.par_atelier(b) - int(village.gens.personne(b.habitant).poste != b.n) if _tenue(b) else 0
	if village.gens.METIERS.has(b.type):
		return village.gens._places_max(village.gens.METIERS[b.type], b)
	return Age3.POSTES[b.type][0] if Age3.POSTES.has(b.type) else 0


## Où il travaille : son poste, sinon le plus proche qui soit libre ; d'abord ce qui se cultive ou se fabrique.
func _emploi(p, chez: Dictionary) -> Dictionary:
	if chez.type in CHEZ_SOI:   # il la tient
		p.poste = chez.n
		return chez
	var e := _poste(p)
	if not e.is_empty() and village.en_service(e) and not _ferme(e):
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
		var d: float = b.pos.distance_to(chez.pos) + (0.0 if village.gens.METIERS.has(b.type) or b.type in EQUIPE else 1000.0)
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
	if type in EQUIPE and e.n == p.habitant:
		return (Age5.MAITRE if type == "fabrique" else Age6.DIRECTEUR)[int(p.femme)]
	if not e.is_empty() and village.infos(e).has("metier"):
		return village.infos(e).metier[int(p.femme)]
	if Age3.METIERS.has(type):
		return Age3.METIERS[type][int(p.femme)]
	return Age3.POSTES[type][1 + int(p.femme)] if Age3.POSTES.has(type) else "Sans métier"


## Où ce paysan porte son grain : le marché, le village ou le domaine le plus proche. Rien avant le marché : il le dépose comme les autres.
func debouche(p) -> Array:
	if p.porte != "grain" or _marches.is_empty() or maison(p).champ == 0:
		return []
	var b := _proche(_relais, p.pos)
	return [b, village.aupres(b, p.pos)]


## Il y est : rend ce qui est allé dans la réserve.
func livrer(p) -> int:
	recoltes[-1] += village.moudre(p.charge) * (100 - (part if en_nature() else 0)) / 100.0
	return _partager(p.charge, maison(p), p)


## Votre part arrive en nature, dans la réserve ; dès l'Âge VI, le marché l'achète et elle arrive en pièces.
func en_nature() -> bool:
	return village.age < 6


## Une récolte : votre part, la table du paysan, et le reste au marché, qu'il lui paie.
func _partager(n: float, b: Dictionary, p) -> int:
	n = village.moudre(n)
	var a := 0
	if en_nature():
		_du += n * part / 100.0
		a = int(_du)
		_du -= a
	else:
		_payer_la_part(n * part / 100.0)
	var reste := n * (100 - part) / 100.0
	reste -= _manger(b, reste)
	vivres = minf(maxf(vivres, Age3.VIVRES * _marches.size()), vivres + reste + (0.0 if en_nature() else n * part / 100.0))   # le surplus part avec les marchands de passage
	if p != null:   # le marché ne va pas sans la monnaie
		p.gagne += reste * Age3.VALEUR / Age3.LOT
	return village.garder("nourriture", a)


## Le marché vous paie cette nourriture au prix d'un jour ordinaire.
func _payer_la_part(n: float) -> void:
	_prix += n * Age3.VALEUR / Age3.LOT
	var pieces := int(_prix)
	_prix -= pieces
	village.commerce.encaisser(pieces)


## La famille mange pour le temps passé : sa récolte d'abord, puis ce qu'elle trouve au marché. Rend ce qui est pris à la récolte.
func _manger(b: Dictionary, recolte := 0.0) -> float:
	var faut: float = Age3.REPAS * b.membres * b.jeune / Age.JOUR
	var pris := minf(faut, recolte)
	var achat := minf(faut - pris, vivres)
	vivres -= achat
	achat += village.crise.secourir(faut - pris - achat)
	achat += _acheter(faut - pris - achat)
	b.nourri = (pris + achat) / faut if faut > 0.0 else 1.0
	b.jeune = 0.0
	return pris


## Dès l'Âge V, le marché achète à votre réserve ce qui manque encore, et vous le paie. Rend ce qu'il a trouvé.
func _acheter(faut: float) -> float:
	if village.age < 5 or _marches.is_empty() or faut <= 0.0:
		return 0.0
	_faute += faut
	var veut := int(_faute)
	_faute -= veut
	var n := clampi(village.gens.stock.nourriture - garde, 0, veut)
	village.gens.stock.nourriture -= n
	if n > 0 and achats == [0, 0]:
		village._dire("reserve_vend", {})
	achats[1] += n
	_payer_la_part(n)
	return maxf(0.0, faut - (veut - n))


## Ce qu'il fait en ce moment, en clair.
func activite(p) -> String:
	var la: bool = p.etat == "travail"
	match p.ordre.type:
		"installer": return "Finit de bâtir sa maison" if la else "Va s'installer"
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


## Des voyageurs descendent du train : ils s'installent dans les maisons habitées où il reste de la place. Rend combien.
func accueillir(nb: int) -> int:
	var reste := nb
	for b in village.batiments.values():
		if reste > 0 and Age3.LOGIS.has(b.type) and b.fini and b.habitant > 0 and b.nourri >= 0.5 and village.en_service(b):
			var n := clampi(int(famille_max(b) - b.membres), 0, reste)
			b.membres += n
			reste -= n
	_compter()
	return nb - reste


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
	if village.vapeur.courant:
		note += 1
		l.append("la rue est éclairée")
	if village.commerce.garnis:
		note += 1
		l.append("les rayons sont garnis")
	if village.equipes.sale(b):
		note -= 1
		l.append("les ordures s'entassent")
	return [1 + signi(note), l]


## Ce poste est aux champs ou à l'élevage.
func places_aux_champs(poste: int) -> bool:
	return str(_bat(poste).get("type", "")) in ["parcelles", "ferme", "prairie"]


## Il cultive ou il élève : chez lui, à son poste, ou parce qu'on le lui a demandé.
func aux_champs(p) -> bool:
	return maison(p).get("champ", 0) > 0 or places_aux_champs(p.poste) or p.poste == 0 and p.etat != "repos" and places_aux_champs(p.bat())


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


## Ce que l'on sait de cette zone : maisons habitées, chantiers, maisons vides, celles où personne ne va encore, parcelles libres, habitants, et combien de chaque humeur.
func bilan(type: String) -> Dictionary:
	var d := {"maisons": 0, "chantiers": 0, "vides": 0, "attendent": vides(type).size(), "libres": libres(type).size() if attend(type) == "" else 0, "habitants": 0, "humeurs": [0, 0, 0], "affames": 0}
	for b in village.batiments.values():
		if b.type != Age3.ZONES[type].bat:
			continue
		if not b.fini:
			d.chantiers += 1
		elif vide(b):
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
		village.gens._repos(p)


# --- Le temps passe -----------------------------------------------------------------------------------------

## Les marchés et les boutiques où l'on achète, et là où les paysans portent aussi leur grain : les villages, les domaines.
func relever() -> void:
	_marches = village.actifs("marche")
	_boutiques = village.actifs("boutique").filter(_tenue)
	_relais = _marches + village.actifs("bourg") + village.actifs("domaine")


## Quelqu'un tient cette boutique, cette fabrique ou ce bureau : ni mort, ni parti donner un coup de main ou dans la réserve.
func _tenue(b: Dictionary) -> bool:
	var p = village.gens.personne(b.habitant) if b.habitant > 0 else null
	return p != null and not p.absente()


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
	var arrivees := Age3.ARRIVEES * t / Age.JOUR * (Age3.APPEL if appel > 0.0 else 1.0) * (Age6.RAYONS if village.commerce.garnis else 1.0)
	appel = maxf(0.0, appel - t)
	_pousse += t
	if _pousse >= Age3.POUSSE_S:
		_pousse = 0.0
		for type in ouvertes:
			for _k in Age5.CHANTIERS if village.sait("5C1") else 1:
				_pousser(type)
	for b in village.batiments.values():
		if not b.fini and (Age3.LOGIS.has(b.type) or b.get("chez", 0) > 0):   # il se bâtit seul ; qui y est envoyé aide
			village.batir(b, 1, t)
		elif Age3.LOGIS.has(b.type):
			_tenir(b, t, arrivees)
	_compter()
	_suivre_chacun(t)
	_compter_les_jours(t)
	if village.age >= 5:
		_partent += t
		if _partent >= Age5.PARTENT_J * Age.JOUR:
			_partent = 0.0 if liberer() else _partent - VOIR_S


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


## Le salaire de la journée ; qui aide finit par rentrer ; qui est sans ouvrage depuis une demi-journée s'installe.
func _suivre_chacun(t: float) -> void:
	var gens = village.gens
	var rentres := 0
	var diriges := 0
	var oisifs := []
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
		elif p.arme == "" and p.equipe == "" and not p.renfort:
			p.oisif = p.oisif + t if p.etat == "repos" and p.file.is_empty() else 0.0
			if p.ordre.get("type", "") != "installer":
				diriges += 1
				if p.oisif >= Age3.OISIF_S:
					oisifs.append(p)
	if rentres > 0:
		village._dire("aide_finie", {"nb": rentres})
	if diriges > Age3.DIRIGES:
		_peupler(oisifs)


## L'une de ces personnes sans ouvrage va d'elle-même habiter le bâtiment vide le plus proche, là où l'on a le plus besoin de monde.
func _peupler(oisifs: Array) -> void:
	var monde: Monde = village.monde
	var l := _besoins() if not oisifs.is_empty() else []
	for p in oisifs if not l.is_empty() else []:
		var ici := monde.zone(p.pos)
		for type in l:
			var la := vides(type).filter(func(b): return monde.zone(porte(b)) == ici)   # pas de l'autre côté de l'eau
			if not la.is_empty():
				installer([p], type, _proche(la, p.pos).pos)
				p.oisif = 0.0
				village._dire("part_seul", {"p": p, "type": type})
				return


## Les zones qui ont un bâtiment vide, celle qui a le plus besoin de monde d'abord.
func _besoins() -> Array:
	var tenus := {}                    # par zone, les bâtiments habités, ou près de l'être
	for type in Age3.ZONES:
		tenus[type] = village.batiments.values().filter(func(b): return b.type == Age3.ZONES[type].bat).size() - vides(type).size()
	var logis: int = tenus.residentielle
	var fermes: int = tenus.agricole
	var ordre := ["agricole", "residentielle"] if fermes * (Age5.FERME_POUR if village.sait("5A4") else 2) <= logis else ["residentielle", "agricole"]
	for x in [["bureaux", Age6.BUREAU_POUR], ["industrielle", Age5.FABRIQUE_POUR], ["commerciale", Age4.BOUTIQUE_POUR]]:
		ordre.insert(0 if (int(tenus[x[0]]) + 1) * int(x[1]) <= fermes + logis else ordre.size(), x[0])
	return ordre.filter(func(type): return ouvertes.has(type) and not vides(type).is_empty())


# --- Les paysans en trop, dès l'Âge V -------------------------------------------------------------------------

func _compter_les_jours(t: float) -> void:
	_midi += t
	while _midi >= Age.JOUR:
		_midi -= Age.JOUR
		recoltes.append(0.0)
		achats = [achats[1], 0]
		if recoltes.size() > Age5.RECOLTES_J + 1:
			recoltes.pop_front()


## Habitants que les récoltes des derniers jours entiers nourrissent ; -1 tant qu'on ne le sait pas.
func nourris() -> int:
	if recoltes.size() <= Age5.RECOLTES_J:
		return -1
	return int(recoltes.slice(0, -1).reduce(func(n, x): return n + x, 0.0) / Age5.RECOLTES_J / Age3.REPAS)


## Bâtiments habités de cette zone.
func _habites(type: String) -> Array:
	return village.batiments.values().filter(func(b): return b.type == Age3.ZONES[type].bat and b.fini and not vide(b))


## Habitants de toutes les zones, quand chaque famille sera au complet.
func bouches() -> int:
	return Age3.ZONES.keys().reduce(func(n, type): return n + _habites(type).reduce(func(m, b): return m + famille_max(b), 0), 0)


## Les fermes suffisent-elles, une de moins ? Il en reste une pour trois maisons, boutiques ou fabriques (deux sans la
## Rotation des cultures), et toutes les familles, même au complet, ont de quoi manger : leurs récoltes, et ce que votre
## réserve peut y ajouter chaque jour pendant dix jours.
func en_trop(vers: Dictionary) -> bool:
	var fermes := _habites("agricole")
	var reste := fermes.size() - 1     # la dernière ne part jamais
	var ville := 1 + Age3.ZONES.keys().reduce(func(n, type): return n + (_habites(type).size() if type != "agricole" else 0), 0) as int
	return reste * (Age5.FERME_POUR if village.sait("5A4") else 2) >= ville \
		and nourris() * float(reste) / fermes.size() + _complement() >= bouches() - famille_max(fermes[0]) + famille_max(vers)


## Habitants que votre réserve peut nourrir en plus, sans toucher à ce que vous gardez.
func _complement() -> float:
	return maxf(0.0, village.gens.stock.nourriture - garde) / Age5.RESERVE_J / Age3.REPAS


## La zone la plus récente qui soit ouverte ; vide si elle date d'avant les boutiques.
func recente() -> String:
	var l := types().filter(func(type): return ouvertes.has(type) and int(Age3.ZONES[type].get("age", 3)) >= Age5.PARTENT_ZONE)
	return l.back() if not l.is_empty() else ""


## Ce qui retient les paysans aux champs ; vide si l'un d'eux peut partir. Sans compter : même si aucune ferme n'est de
## trop, pour l'environnement de test.
func retient(compter := true) -> String:
	var type := recente()
	if type == "":
		return "Aucune zone plus récente n'est ouverte"
	if _marches.is_empty():
		return "Il faut un marché en service"
	if village.crise.en_cours():
		return "Pas pendant une crise"
	if type == "industrielle" and village.industrie.manque() != "":
		return "Les fabriques manquent de matières"
	if type == "bureaux" and village.bureaux.manque() != "":
		return "Les bureaux attendent le Centre de transmissions"
	if _attendent(type).is_empty():
		return "Aucun bâtiment vide : %s" % str(Age3.ZONES[type].nom).to_lower()
	if not compter:
		return "" if not _habites("agricole").is_empty() else "Aucune ferme n'est habitée"
	if nourris() < 0:
		return "Les récoltes se comptent encore"
	return "" if en_trop(_attendent(type)[0]) else "Aucune ferme n'est de trop"


## Bâtiments de cette zone où une famille peut emménager tout de suite.
func _attendent(type: String) -> Array:
	return vides(type).filter(func(b): return b.fini and village.en_service(b))


## Un paysan en trop déménage avec sa famille dans la zone la plus récente, au plus court. Vrai s'il est parti.
func liberer(compter := true) -> bool:
	if retient(compter) != "":
		return false
	var monde: Monde = village.monde
	var mieux := []                    # [distance, qui, où]
	for p in village.gens.gens:
		if p.habitant == 0 or p.absente() or p.charge > 0 or maison(p).champ == 0:   # il rentre d'abord sa récolte
			continue
		for b in _attendent(recente()):
			var d: float = maison(p).pos.distance_to(b.pos)
			if (mieux.is_empty() or d < mieux[0]) and monde.zone(p.pos) == monde.zone(porte(b)):
				mieux = [d, p, b]
	if mieux.is_empty():
		return false
	_demenager(mieux[1], mieux[2])
	return true


## Toute la famille change de maison ; la ferme reste, vide, avec son champ.
func _demenager(p, b: Dictionary) -> void:
	var de := maison(p)
	b.merge({"habitant": p.n, "membres": minf(de.membres, famille_max(b)), "nourri": de.nourri, "jeune": de.jeune}, true)
	de.merge({"habitant": 0, "membres": 0.0, "nourri": 1.0, "jeune": 0.0, "deuil": 0.0}, true)
	p.habitant = b.n
	p.poste = 0
	p.file.clear()
	village.gens._lacher(p)
	village.gens._commencer(p, _ordre_chez(b))
	perimer()
	_compter()
	village._dire("demenage", {"p": p, "de": de, "b": b})


# --- Pouvoirs, coup de main ----------------------------------------------------------------------------------

## Pourquoi on ne peut pas lancer ce pouvoir ; vide si c'est possible.
func refuse(quoi: String) -> String:
	var type: String = Age3.POUVOIRS[quoi].zone
	if attend(type) != "":
		return "La %s n'est pas ouverte" % str(Age3.ZONES[type].nom).to_lower()
	var reste: float = {"appel": appel, "foire": village.commerce.foire, "commande": village.industrie.grande}.get(quoi, 0.0)
	if reste > 0.0:
		return "En cours : encore %s" % jours(reste)
	if quoi == "projet" and village.bureaux.projet:
		return "Prêt : lancez une recherche"
	if attente[quoi] > 0.0:
		return "Encore %s d'attente" % jours(attente[quoi])
	if quoi == "moisson" and _prets().is_empty():
		return "Aucun champ n'a de grain en ce moment"
	if quoi == "foire" and village.actifs("halle").is_empty():
		return "L%s n'est pas en service" % village.la_halle().substr(1)
	if quoi == "commande" and village.industrie.monument().is_empty():
		return "L'Usine sidérurgique n'est pas en service" if village.age >= 6 else "La Manufacture royale n'est pas en service"
	if quoi == "projet" and village.bureaux.monument().is_empty():
		return "Le Centre de transmissions n'est pas en service"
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
	var d := {"quoi": quoi, "champs": 0, "garde": 0, "or": 0}
	if quoi == "appel":
		appel = Age3.APPEL_J * Age.JOUR
	elif quoi == "foire":
		village.commerce.ouvrir_foire()
	elif quoi == "commande":
		village.industrie.ouvrir()
	elif quoi == "projet":
		village.bureaux.ouvrir()
	else:
		var avant: int = village.gens.stock["or"]
		for b in _prets():
			var n: float = b.grain if b.phase == "mure" else roundf(village.recolte(b))
			b.merge({"phase": "preparer", "travail": 0.0, "grain": 0.0}, true)
			d.champs += 1
			var chez: Dictionary = _bat(int(b.get("chez", 0)))
			d.garde += village.garder("nourriture", int(village.moudre(n))) if chez.is_empty() or _marches.is_empty() else _partager(n, chez, village.gens.personne(chez.habitant))
		d["or"] = village.gens.stock["or"] - avant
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
	return {"zones": z, "ouvertes": ouvertes.keys(), "part": part, "vivres": vivres, "attente": attente.duplicate(), "appel": appel, "du": _du, "recoltes": recoltes.duplicate(), "midi": _midi, "partent": _partent, "garde": garde, "achats": achats.duplicate(), "faute": _faute, "prix": _prix}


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
	recoltes = d.get("recoltes", [0.0]).map(func(x): return float(x))
	_midi = float(d.get("midi", 0.0))
	_partent = float(d.get("partent", 0.0))
	garde = int(d.get("garde", Age5.RESERVE))
	achats = d.get("achats", [0, 0]).map(func(x): return int(x))
	_faute = float(d.get("faute", 0.0))
	_prix = float(d.get("prix", 0.0))
	for k in attente:
		attente[k] = float((d.get("attente", {}) as Dictionary).get(k, 0.0))
	_compter()
