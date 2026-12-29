extends RefCounted
## Les machines de l'Âge VI : le charbon qu'elles brûlent, ce que donnent la mine et le puits, la fonte du haut
## fourneau, l'électricité de la centrale, l'école, l'hôpital, et la voie de chaque gare avec son train. Sans affichage.
## Les textes et les nombres sont dans age6.gd ; les voyages des camions, avec ceux des caravanes, dans cite.gd ; les
## gisements, dans royaume.gd.

const Age := preload("res://bench/ages/age1.gd")
const Age2 := preload("res://bench/ages/age2.gd")
const Age6 := preload("res://bench/ages/age6.gd")
const Age7 := preload("res://bench/ages/age7.gd")
const Monde := preload("res://bench/ages/monde.gd")
const PAUSE := 0.5                     # s, comme dans zones.gd
const REPRISE := 50                    # charbon au-dessus de ce que l'on garde, pour rallumer des machines éteintes
const PAS := 2.0                       # m entre deux points d'une voie
const LARGE := 1.5                     # demi-largeur d'une voie (m)
const QUAI := 6.0                      # m du milieu de la gare à sa voie, derrière elle
const DEHORS := 4                      # mailles que la voie doit trouver libres en sortant de la gare
const CAPS := 16                       # directions qu'une voie peut prendre
const VIRAGES := {0: 0.0, 1: 2.0, -1: 2.0, 2: 8.0, -2: 8.0}   # tous les trois points, en directions → mètres de détour que cela vaut : 15 ou 8 m de rayon
const RECHERCHE := 9000                # places à essayer, au plus, pour chaque côté
const ELAN := 3.0                      # m/s², au départ comme à l'arrivée

var village                            # village.gd
var ouverte := false                   # une mine a déjà servi : elle ouvre l'usine sidérurgique et la centrale, pour toujours
var chauffe := false                   # il reste du charbon pour les machines
var courant := false                   # la centrale tourne
var hopital := false                   # un hôpital en service : relevé avec le reste
var brules := [0]                      # charbon brûlé, un nombre par jour ; aujourd'hui en dernier
var extraits := {"charbon": [0], "petrole": [0]}   # de la même façon
var voies := {}                        # gare → {pts : un point tous les PAS m, gare : m où s'arrête la locomotive, boucle : le train entre d'un côté et sort de l'autre}
var rails := {}                        # maille → gare
var _feu := 0.0                        # part de charbon que la centrale doit encore brûler
var _classe := 0.0                     # part de personne déjà formée
var _midi := 0.0
var tenu := 0.0                        # s depuis la dernière rupture d'acier ou de pétrole
var _t := 0.0


func avancer(dt: float) -> void:
	_t += dt
	if _t < PAUSE:
		return
	var t := _t
	_t = 0.0
	tenu = tenu + t if approvisionnee() else 0.0
	_midi += t
	while _midi >= Age.JOUR:
		_midi -= Age.JOUR
		for l in [brules] + extraits.values():
			l.append(0)
			if l.size() > 2:
				l.pop_front()
	if not ouverte and not village.actifs("mine").is_empty():
		ouverte = true
		village._former()
		village._dire("mine_ouverte")
	var avant := chauffe
	chauffe = village.sait("6A1") and reste() > (0 if chauffe else REPRISE)
	if avant and not chauffe:
		village._dire("machines_froides")
	hopital = not village.actifs("hopital").is_empty()
	courant = chauffe and not village.actifs("centrale").is_empty()
	if courant:
		_feu += Age6.CENTRALE * t / Age.JOUR
		var n := mini(int(_feu), reste())
		_feu -= int(_feu)
		bruler(n)
	_instruire(t)


# --- Le charbon et les machines -------------------------------------------------------------------------------

## Charbon que les machines peuvent brûler, sans toucher à ce que vous gardez.
func reste() -> int:
	return maxi(0, village.gens.stock.bois - village.industrie.garde)


func bruler(n: int) -> void:
	village.gens.stock.bois -= n
	brules[-1] += n


## Ce que la vapeur, les machines-outils et l'électricité changent à ce qui se fait ici.
func force(b: Dictionary) -> float:
	if village.age < 6:
		return 1.0
	var usine: bool = village.grand(b) or b.type == "fabrique"
	return (Age6.VAPEUR if chauffe and village.grand(b) else 1.0) * (Age6.MACHINES if usine and village.sait("6A3") else 1.0) * (Age6.COURANT if courant and b.type == "fabrique" else 1.0)


## Un objet est fait ici : sa machine a brûlé son charbon.
func chauffer(b: Dictionary) -> void:
	if chauffe and village.grand(b) and reste() >= Age6.BRULE:
		bruler(Age6.BRULE)


## L'atelier est devenu usine sidérurgique : il a son haut fourneau.
func haut_fourneau(b: Dictionary) -> bool:
	return b.type == "echoppe" and village.age >= 6 and village.infos(b).nom == Age6.FORMES.echoppe.nom


## Une coulée, si le charbon le permet. Même quand la réserve de biens est pleine.
func fondre(b: Dictionary) -> bool:
	if not chauffe or not haut_fourneau(b) or reste() < Age6.FONTE[0]:
		return false
	bruler(Age6.FONTE[0])
	village.gens.stock.pierre += Age6.FONTE[1]
	return true


# --- La mine et le puits --------------------------------------------------------------------------------------------

## Il est sur un gisement, et non un simple dépôt.
func creuse(b: Dictionary) -> bool:
	return village.royaume.sous(Age6.EXTRAIT[b.type][0], b.pos)


## Sans gisement, il lui faut un contrat signé : c'est lui qui l'alimente.
func alimente(b: Dictionary) -> bool:
	return creuse(b) or village.contrats.signe(Age6.EXTRAIT[b.type][0])


func extraire(b: Dictionary) -> bool:
	if not creuse(b):
		return false
	var x: Array = Age6.EXTRAIT[b.type]
	village.gens.stock[village.contrats.compteur(x[0])] += x[1]
	extraits[x[0]][-1] += x[1]
	return true


# --- L'école, l'hôpital, l'acier ----------------------------------------------------------------------------------------

## Chaque école en service forme quelques personnes par jour, celles qui ont un métier d'abord.
func _instruire(t: float) -> void:
	var n: int = village.actifs("ecole").size()
	if n == 0:
		return
	_classe += n * Age6.ECOLIERS * t / Age.JOUR
	while _classe >= 1.0:
		_classe -= 1.0
		var l: Array = village.travailleurs().filter(func(p): return not p.forme)
		if l.is_empty():
			return
		var metier := l.filter(func(p): return p.poste > 0)
		(l if metier.is_empty() else metier)[0].forme = true


func formes() -> int:
	return village.travailleurs().filter(func(p): return p.forme).size()


## Ce que fait cette personne, par rapport à une autre.
func savoir_faire(p) -> float:
	return Age6.FORME if p.forme and village.sait("6D2") else 1.0


## Ce que l'hôpital change au temps qu'il faut pour guérir.
func soins() -> float:
	return (Age6.SOINS * (Age6.ANTISEPSIE if village.sait("6C1") else 1.0)) if hopital else 1.0


## Points de vie des murs et des machines, par rapport au fer.
func acier() -> float:
	return Age6.ACIER if village.sait("6A2") else 1.0


# --- Les villes, par le télégraphe ----------------------------------------------------------------------------------------

## La ville qui paie cette matière le plus cher, et combien de fois le prix du marché.
static func meilleure(res: String) -> Array:
	var mieux := ["", 0.0]
	for c in Age6.PRIX_VILLES:
		if Age6.PRIX_VILLES[c].get(res, 0.0) > mieux[1]:
			mieux = [c, Age6.PRIX_VILLES[c][res]]
	return mieux


# --- Les voies ferrées ------------------------------------------------------------------------------------------------------

## De quel côté la voie sort de la gare, et par où : derrière elle, le long de son mur.
static func _le_long(tour: float) -> Vector2:
	return Vector2(cos(tour), -sin(tour))


static func _quai(p: Vector2, tour: float) -> Vector2:
	return p - Vector2(sin(tour), cos(tour)) * QUAI


## Un bâtiment, une voie ou un gisement prend cette place.
func _pris(q: Vector2) -> bool:
	if rails.has(village.monde.maille(q)) or (village.royaume.charbon + village.royaume.petrole).any(func(g): return g.distance_to(q) < 9.0):
		return true
	for b in village.batiments.values():
		var d: Vector2 = (b.pos - q).abs()
		var c: Vector2 = village.cotes(b) + Vector2.ONE * LARGE
		if d.x < c.x and d.y < c.y:
			return true
	return false


## Les mailles où la voie sortirait de ce côté (1 ou −1) sont-elles libres ?
func _sort(p: Vector2, tour: float, cote: int) -> bool:
	var monde: Monde = village.monde
	var u := _le_long(tour) * cote
	var demi: float = Age6.BATS.gare.demi
	for k in DEHORS:
		var q := _quai(p, tour) + u * (demi + PAS * (k + 0.5))
		if not monde.terre_ferme(q) or _pris(q):
			return false
	return true


## Une gare tournée ainsi a la place d'une voie, d'un côté au moins.
func degage(p: Vector2, tour: float) -> bool:
	return _sort(p, tour, 1) or _sort(p, tour, -1)


## La place de la voie, dès que l'on fonde la gare : jusqu'au bord de la carte, des deux côtés si elle le peut. Les arbres
## qu'elle traverse ou qu'elle frôle sont abattus. Faux si rien ne peut sortir d'ici.
func poser_la_voie(b: Dictionary) -> bool:
	var u := _le_long(b.tour)
	var quai := _quai(b.pos, b.tour)
	var demi: float = village.infos(b).demi
	var non := _evite(b)
	var bouts := []                    # de la gare vers le bord : [de côté 1, de côté −1]
	for cote in [1, -1]:
		var l := _vers_le_bord(quai + u * cote * demi, u * cote, non)
		bouts.append(l)
		for q in l:                    # l'autre côté passera ailleurs
			for y in range(-1, 2):
				for x in range(-1, 2):
					non[village.monde.maille(q) + Vector2i(x, y)] = true
	if bouts[0].is_empty() and bouts[1].is_empty():
		return false
	var boucle: bool = not bouts[0].is_empty() and not bouts[1].is_empty()
	var sens := 1 if not bouts[0].is_empty() else -1
	var pts: PackedVector2Array = bouts[1].duplicate() if boucle else PackedVector2Array()
	pts.reverse()
	var ici := pts.size() + roundi(demi / PAS)   # au milieu du quai
	for k in roundi(demi * 2.0 / PAS) + 1:
		pts.append(quai + u * sens * (k * PAS - demi))
	pts.append_array(bouts[0] if sens > 0 else bouts[1])
	for k in pts.size():
		pts[k] = pts[k].snappedf(0.01)   # comme on l'enregistre
	voies[b.n] = {"pts": pts, "gare": maxf(ici * PAS + Age6.TRAIN_LONG * 0.5, Age6.TRAIN_LONG), "boucle": boucle}
	_garder(b.n)
	var monde: Monde = village.monde
	for g in monde.gisements.values().filter(func(x): return x.genre == "arbre" and _frole(monde.maille(x.pos))):
		monde.epuiser(g)
		village._dire("defriche", {"g": g})
	village.zones.perimer()
	village._dire("voie", {"b": b})
	return true


## Une voie passe ici ou juste à côté : la ramure toucherait le train.
func _frole(m: Vector2i) -> bool:
	for y in range(-1, 2):
		for x in range(-1, 2):
			if rails.has(m + Vector2i(x, y)):
				return true
	return false


## La gare n'est plus là : sa voie non plus.
func deposer(n: int) -> void:
	if voies.erase(n):
		for c in rails.keys():
			if rails[c] == n:
				rails.erase(c)
		village.zones.perimer()
		village._dire("voie", {"n": n})


## Ce que la voie contourne : les bâtiments et leur bord, la place des mines, les autres voies, les murs sans porte.
func _evite(gare: Dictionary) -> Dictionary:
	var monde: Monde = village.monde
	var non := {}
	for b in village.batiments.values():
		if b.type == "palissade":
			if not b.get("porte", false):
				non[monde.maille(b.pos)] = true
		elif b.n != gare.n:
			for c in village.routes.terrain(b) + village.routes.terrain(b, 1):
				non[c] = true
	for c in village.routes.terrain(gare):
		non[c] = true
	for q in village.royaume.charbon + village.royaume.petrole:
		for y in range(-4, 5):
			for x in range(-4, 5):
				non[monde.maille(q) + Vector2i(x, y)] = true
	for g in monde.gisements.values():
		if g.genre in ["pierre", "baies"]:
			for y in range(-1, 2):
				for x in range(-1, 2):
					non[monde.maille(g.pos) + Vector2i(x, y)] = true
	for c in rails:
		non[c] = true
	return non


## De la sortie de la gare au bord de la carte, un point tous les PAS m, sans virage serré ; rien s'il n'y a pas de passage.
## On avance de trois points à la fois, tout droit ou en tournant, vers le bord que regarde ce côté de la gare. Une route se
## coupe, elle ne se suit pas ; une zone et un bois se contournent si l'on peut.
func _vers_le_bord(q: Vector2, u: Vector2, non: Dictionary) -> PackedVector2Array:
	var monde: Monde = village.monde
	var but: Vector2 = village.cite.bord(u.angle(), monde.point_libre(q + u * PAS * DEHORS))
	if but == Vector2.INF:
		return PackedVector2Array()
	var loin := monde.cote * 0.5
	var cher := {}
	for g in monde.gisements.values():
		if g.genre == "arbre":
			cher[monde.maille(g.pos)] = 1.0
	for c in village.zones.mailles:
		cher[c] = 4.0
	for c in village.routes.mailles:
		cher[c] = 8.0
	var places := [[q, u.angle(), 0.0, -1, 0]]   # où, cap, mètres parcourus, d'où l'on vient, en tournant de combien
	var vues := {}
	var files := [[0]]                 # à essayer, par paquets de deux mètres : les plus prometteuses d'abord
	var bas := 0
	for _essai in RECHERCHE:
		while bas < files.size() and files[bas].is_empty():
			bas += 1
		if bas == files.size():
			break
		var i: int = files[bas].pop_back()
		var ou: Vector2 = places[i][0]
		var cap: float = places[i][1]
		var cle := Vector3i(floori(ou.x / 4.0), floori(ou.y / 4.0), posmod(roundi(cap * CAPS / TAU), CAPS))
		if vues.has(cle):
			continue
		vues[cle] = true
		var dehors := Vector2.from_angle(cap)
		if absf(ou.x) > loin - 5.0 and dehors.x * signf(ou.x) > 0.3 or absf(ou.y) > loin - 5.0 and dehors.y * signf(ou.y) > 0.3:
			var fin := _tout_droit(ou, dehors, loin)
			if Array(fin).all(func(x): return not non.has(monde.maille(x)) and (monde.terre_ferme(x) or maxf(absf(x.x), absf(x.y)) > loin - PAS)):   # la dernière rangée de la carte n'est jamais ferme
				return _remonter(places, i) + fin
		for v: int in VIRAGES:
			var p := ou
			var a := cap
			var fait: float = places[i][2] + VIRAGES[v]
			for _k in 3:
				a += v * TAU / CAPS / 3.0
				p += Vector2.from_angle(a) * PAS
				var cote := Vector2.from_angle(a).orthogonal() * LARGE
				for x: Vector2 in [p, p + cote, p - cote]:
					var m := monde.maille(x)
					fait += INF if non.has(m) or not monde.terre_ferme(x) else cher.get(m, 0.0)
				fait += PAS
			if fait < INF:
				var rang := int((fait + 1.5 * p.distance_to(but)) * 0.5)
				while files.size() <= rang:
					files.append([])
				files[rang].append(places.size())
				bas = mini(bas, rang)
				places.append([p, a, fait, i, v])
	return PackedVector2Array()


## Tout droit jusqu'où finit la carte ; le dernier point est dehors.
static func _tout_droit(p: Vector2, u: Vector2, loin: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	while maxf(absf(p.x), absf(p.y)) < loin:
		p += u * PAS
		out.append(p)
	return out


## Les points de la voie qui mène à cette place.
static func _remonter(places: Array, i: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	while places[i][3] >= 0:
		var de: Array = places[places[i][3]]
		var a: float = de[1]
		var p: Vector2 = de[0]
		var l := PackedVector2Array()
		for _k in 3:
			a += places[i][4] * TAU / CAPS / 3.0
			p += Vector2.from_angle(a) * PAS
			l.append(p)
		out = l + out
		i = places[i][3]
	return out


## Les mailles que prend cette voie.
func _garder(n: int) -> void:
	var monde: Monde = village.monde
	var pts: PackedVector2Array = voies[n].pts
	for k in pts.size() - 1:
		var d := (pts[k + 1] - pts[k]) * 0.5
		var cote := d.orthogonal().normalized() * LARGE
		for q: Vector2 in [pts[k], pts[k] + d]:
			for x in [-1, 0, 1]:
				if absf(q.x) < monde.cote * 0.5 and absf(q.y) < monde.cote * 0.5:
					rails[monde.maille(q + cote * x)] = n


func long(n: int) -> float:
	return (voies[n].pts.size() - 1) * PAS


## La voie à s m de son début : [place, cap] ; rien au-delà de ses bouts.
func en(n: int, s: float) -> Array:
	if not voies.has(n) or s < 0.0 or s >= long(n):
		return []
	var pts: PackedVector2Array = voies[n].pts
	var k := int(s / PAS)
	var d := pts[k + 1] - pts[k]
	return [pts[k] + d * (s / PAS - k), atan2(d.x, d.y)]


# --- Les trains ---------------------------------------------------------------------------------------------------------------

func trains(n: int) -> Array:
	return village.cite.convois_de(n, "train")


## Pourquoi un train ne peut pas partir de cette gare ; vide si tout va bien.
func arrete(c: Dictionary) -> String:
	if not village.ouvert(c.m):
		return "la gare n'est plus en service"
	if not voies.has(c.m):
		return "aucune voie ne sort de la gare"
	if not village.crise.joignable(c.vers):
		return "la route est coupée"
	return "il manque du charbon" if village.gens.stock.bois < Age6.TRAIN_CHARBON else ""


## Il attend à quai, part vers le bord de la carte, voyage au loin, puis revient par l'autre bout, ou par le même.
func rouler(c: Dictionary, dt: float) -> void:
	if not village.batiments.has(c.m) or not voies.has(c.m):
		var autres: Array = village.actifs("gare").filter(func(b): return voies.has(b.n) and trains(b.n).size() < Age6.TRAINS)
		if autres.is_empty():
			village.cite.retirer(c)
			return
		c.m = autres[0].n
		c.etat = "charge"
		c.t = 0.0
	var v: Dictionary = voies[c.m]
	var bout := long(c.m) + Age6.TRAIN_LONG
	c.t += dt
	var avant: float = c.s
	match c.etat:
		"charge":
			c.s = v.gare
			c.vitesse = 0.0
			if c.t >= Age6.GARE_S and arrete(c) == "":
				bruler(Age6.TRAIN_CHARBON)
				c.etat = "part"
				c.t = 0.0
				village._dire("train_part", {"c": c})
		"part":
			_filer(c, bout, false, dt)
			if c.s >= bout:
				c.etat = "loin"
				c.t = 0.0
		"loin":
			if c.t >= village.cite.absence(c.vers, false, "train"):
				c.etat = "revient"
				c.t = 0.0
				c.s = 0.0 if v.boucle else bout
				avant = c.s
				c.vitesse = allure()
		"revient":
			_filer(c, v.gare, true, dt)
			if c.s == v.gare:
				c.etat = "charge"
				c.t = 0.0
				var n: int = village.cite.gain(c.vers, false, "train")
				village.commerce.encaisser(n)
				village._dire("caravane_rentree", {"c": c, "or": n, "voyageurs": village.zones.accueillir(Age6.VOYAGEURS)})
	c.vitesse = absf(c.s - avant) / dt if dt > 0.0 else 0.0
	var la := en(c.m, clampf(c.s, 0.0, long(c.m) - 0.01))
	c.pos = la[0]
	c.cap = la[1]


## m/s, en pleine voie.
func allure() -> float:
	return village.gens.VITESSE * Age6.TRAIN_ALLURE


## Avance ou recule jusque-là ; il prend de la vitesse, et freine avant de s'arrêter à quai.
func _filer(c: Dictionary, but: float, freine: bool, dt: float) -> void:
	var v: float = minf(allure(), float(c.vitesse) + ELAN * dt)
	if freine:
		v = minf(v, sqrt(2.0 * ELAN * absf(but - c.s)) + 0.3)
	c.s = move_toward(c.s, but, v * dt)


# --- Sauvegarde ------------------------------------------------------------------------------------------------------------------

## Ni l'acier ni le pétrole ne manquent. Le prix du passage à l'âge suivant n'est pas une rupture : il compte encore.
func approvisionnee() -> bool:
	var stock: Dictionary = village.gens.stock
	var paye: int = Age7.prix().pierre if village.en_recherche(Age2.PASSAGE) else 0
	return village.sait("6A2") and stock.pierre + paye >= Age7.STOCK.pierre and stock.petrole >= Age7.STOCK.petrole


## Jours entiers passés sans rupture.
func sans_rupture() -> int:
	return int(tenu / Age.JOUR)


func ecrire() -> Dictionary:
	var l := []
	for n in voies:
		var pts := []
		for q in voies[n].pts:
			pts.append_array([snappedf(q.x, 0.01), snappedf(q.y, 0.01)])
		l.append({"n": n, "pts": pts, "gare": voies[n].gare, "boucle": voies[n].boucle})
	return {"ouverte": ouverte, "chauffe": chauffe, "brules": brules.duplicate(), "extraits": extraits.duplicate(true), "feu": _feu, "classe": _classe, "midi": _midi, "voies": l, "tenu": tenu}


## Absent d'une partie d'avant la version 22. À appeler après monde.poser_grille.
func lire(d: Dictionary) -> void:
	ouverte = bool(d.get("ouverte", false))
	chauffe = bool(d.get("chauffe", false))
	brules = d.get("brules", [0]).map(func(x): return int(x))
	for r in extraits:
		extraits[r] = (d.get("extraits", {}) as Dictionary).get(r, [0]).map(func(x): return int(x))
	_feu = float(d.get("feu", 0.0))
	_classe = float(d.get("classe", 0.0))
	_midi = float(d.get("midi", 0.0))
	tenu = float(d.get("tenu", 0.0))   # absent avant la version 24
	for e in d.get("voies", []):
		var pts := PackedVector2Array()
		for k in range(0, e.pts.size() - 1, 2):
			pts.append(Vector2(e.pts[k], e.pts[k + 1]))
		voies[int(e.n)] = {"pts": pts, "gare": float(e.gare), "boucle": bool(e.boucle)}
		_garder(int(e.n))
