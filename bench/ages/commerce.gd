extends RefCounted
## Le commerce de l'Âge IV, autour de la Grande Halle : les marchands de passage et leurs commandes, la foire et les
## caravanes qu'elle attire, les boutiques et leurs clients ; à l'Âge V, les convois des contrats (contrats.gd) ; à l'Âge VI,
## les rayons du Grand magasin. Sans affichage. Les textes et les nombres sont dans age4.gd ; les prix et les voyages, dans cite.gd ; ceux qui tiennent les boutiques, dans zones.gd.

const Age := preload("res://bench/ages/age1.gd")
const Age3 := preload("res://bench/ages/age3.gd")
const Age4 := preload("res://bench/ages/age4.gd")
const Age5 := preload("res://bench/ages/age5.gd")
const Age6 := preload("res://bench/ages/age6.gd")
const PAUSE := 0.5                     # s, comme dans zones.gd
const COMPTE_S := 5.0                  # entre deux comptes des clients
const CERCLE := 6                      # places autour de la halle
const ETALS := 5.5                     # m entre ses murs et ces places : les étals de la foire tiennent entre les deux

var village                            # village.gd
var visiteurs: Array[Dictionary] = []  # venus d'ailleurs : une caravane de cite.gd, et {foire, veut : sa commande, livre : la matière d'un contrat, but}
var commandes: Array[Dictionary] = []  # {n : le marchand, place : 0 ou 1, res, lots, prix, t : s qui restent}
var foire := 0.0                       # s de foire qui restent
var clients := {}                      # boutique → habitants qui y achètent
var servies := {}                      # maisons qui ont une boutique tout près
var _prochain := Age4.COMMANDE_REPIT_J * Age.JOUR   # s avant le prochain marchand
var garnis := false                    # les habitants trouvent dans les rayons ce qu'ils cherchent
var rayons := [0]                      # objets qui y sont vendus, un nombre par jour ; aujourd'hui en dernier
var _envie := 0.0                      # objets que les habitants y cherchent encore
var _t := 0.0
var _compte := 0.0
var _du := 0.0                         # part de pièce déjà due à la caisse
var _comptes := [0]                    # pièces gagnées moins dépensées au commerce, un nombre par jour ; aujourd'hui en dernier
var _sorties := [0]                    # pièces dépensées, un nombre par jour, de la même façon : achats, contrats, emprunt à rendre
var _midi := 0.0                       # s passées de ce jour de comptes


func avancer(dt: float) -> void:
	for c in visiteurs.duplicate():
		_mener(c, dt)
	_t += dt
	if _t < PAUSE:
		return
	var t := _t
	_t = 0.0
	_compter_le_jour(t)
	_vendre(t)
	_garnir(t)
	if village.finis("halle").is_empty():
		_fermer()
		return
	if foire > 0.0:
		foire = maxf(0.0, foire - t)
		if foire == 0.0:
			for c in visiteurs.filter(func(x): return x.foire and x.etat == "la"):
				_repartir(c)
			village._dire("foire_finie")
	for o in commandes.duplicate():
		o.t -= t
		if o.t <= 0.0:
			_oublier(o)
			village._dire("commande_perdue", {"o": o})
	_prochain = maxf(0.0, _prochain - t)
	if _prochain == 0.0 and not village.actifs("halle").is_empty():
		_inviter()


# --- Les boutiques ---------------------------------------------------------------------------------------

## Chaque habitant achète à la boutique la plus proche, si elle est tout près et que quelqu'un la tient.
func compter() -> void:
	clients = {}
	servies = {}
	var l: Array = village.zones.boutiques()
	for b in l:
		clients[b.n] = 0
	if l.is_empty():
		return
	for b in village.batiments.values():
		if Age3.LOGIS.has(b.type) and b.membres >= 1.0:
			var q: Dictionary = village.zones._proche(l, b.pos)
			if q.pos.distance_to(b.pos) <= Age3.MARCHE_PRES:
				clients[q.n] += int(b.membres)
				servies[b.n] = true


## Pièces que cette boutique prend par jour en ce moment.
func recette(b: Dictionary) -> float:
	return mini(int(clients.get(b.n, 0)), Age4.CLIENTS) * Age4.CLIENT * ventes()


## Et toutes ensemble.
func par_jour() -> float:
	return clients.keys().filter(func(n): return village.batiments.has(n)).reduce(func(x, n): return x + recette(village.batiments[n]), 0.0)


## Votre part va dans la caisse ; le marchand garde le reste.
func _vendre(t: float) -> void:
	_compte -= t
	if _compte <= 0.0:
		_compte = COMPTE_S
		compter()
	for n in clients:
		if village.batiments.has(n):
			var b: Dictionary = village.batiments[n]
			var p = village.gens.personne(b.habitant)
			var x := recette(b) * t / Age.JOUR
			_du += x * village.zones.part / 100.0
			if p != null:
				p.gagne += x * (100 - village.zones.part) / 100.0
	encaisser(int(_du))
	_du -= int(_du)


# --- Les rayons, dès l'Âge VI -------------------------------------------------------------------------------------

## Ce que vos usines ont fait et que les rayons peuvent vendre : [objet, combien], le plus nombreux d'abord.
func en_rayon() -> Array:
	var l := Age4.BIENS.keys().map(func(o): return [o, maxi(0, int(village.gens.stock[o]) - Age6.RAYON_GARDE)]).filter(func(x): return x[1] > 0)
	l.sort_custom(func(a, b): return a[1] > b[1])
	return l


## Objets que les habitants cherchent chaque jour.
func envies() -> float:
	return village.gens.installes().size() / float(Age6.RAYON_POUR)


func _garnir(t: float) -> void:
	if village.age < 6 or village.actifs("halle").is_empty():
		garnis = false
		return
	_envie += envies() * t / Age.JOUR
	while _envie >= 1.0:
		_envie -= 1.0
		var l := en_rayon()
		garnis = not l.is_empty()
		if garnis:
			village.gens.stock[l[0][0]] -= 1
			_du += Age4.valeur(l[0][0]) / Age4.LOT_BIENS * ventes()
			rayons[-1] += 1


# --- Les comptes --------------------------------------------------------------------------------------------

## Des pièces entrent par le commerce, ou en sortent : la caisse, et les comptes des derniers jours.
func encaisser(n: int) -> void:
	village.gens.stock["or"] += n
	_comptes[-1] += n
	compter_sortie(-n)


func compter_sortie(n: int) -> void:
	_sorties[-1] += maxi(0, n)


## Ce que le commerce a rapporté ces derniers jours, achats retirés.
func benefice() -> int:
	return _comptes.reduce(func(a, b): return a + b, 0)


## La même chose, pour un jour ordinaire.
func moyenne() -> float:
	return benefice() / _jours()


## Dépenses courantes d'un jour ordinaire. Bâtir, chercher et former n'en sont pas : cela ne revient pas chaque jour.
func depenses() -> float:
	return _sorties.reduce(func(a, b): return a + b, 0) / _jours()


## Jours que les comptes couvrent, celui-ci compris.
func _jours() -> float:
	return maxf(1.0, _comptes.size() - 1 + _midi / Age.JOUR)


func _compter_le_jour(t: float) -> void:
	_midi += t
	while _midi >= Age.JOUR:
		_midi -= Age.JOUR
		for l in [_comptes, _sorties]:
			l.append(0)
			if l.size() > Age5.COMPTES_J:
				l.pop_front()
		rayons = [rayons[-1], 0]


# --- La foire ----------------------------------------------------------------------------------------------

## Ce que la foire fait gagner de plus à chaque vente.
func ventes() -> float:
	return Age4.FOIRE if foire > 0.0 else 1.0


## Une caravane de chaque cité connue prend la route.
func ouvrir_foire() -> void:
	foire = Age4.FOIRE_J * Age.JOUR
	for vers in Age3.VOISINES:
		_venir(Age3.VOISINES[vers][1], vers)


# --- Les marchands de passage ---------------------------------------------------------------------------------

## Un marchand prend la route ; il dira ce qu'il cherche une fois devant la halle.
func _inviter() -> void:
	var veulent := visiteurs.filter(func(c): return c.etat == "vient" and not c.veut.is_empty()).map(func(c): return c.veut) + commandes
	if veulent.size() >= Age4.COMMANDES:
		return
	var alea: RandomNumberGenerator = village.monde.alea
	var l := Age4.COMMANDE_LOTS.keys().filter(func(r): return (not Age4.BIENS.has(r) or village.sait(Age4.BIENS[r].demande)) and not veulent.any(func(o): return o.res == r))
	var res: String = l[alea.randi() % l.size()]
	var lots := alea.randi_range(Age4.COMMANDE_LOTS[res][0], Age4.COMMANDE_LOTS[res][1])
	_prochain = Age4.COMMANDE_REPIT_J * Age.JOUR
	_venir(alea.randf() * TAU, "", {"res": res, "lots": lots, "prix": village.cite.prix_commande(res, lots)})


## La commande de cette place ; vide s'il n'y en a pas.
func commande_en(place: int) -> Dictionary:
	for o in commandes:
		if o.place == place:
			return o
	return {}


## Ce que cette commande demande, en unités.
static func combien(o: Dictionary) -> int:
	return int(o.lots) * (Age4.LOT_BIENS if Age4.BIENS.has(o.res) else Age3.LOT)


## Pourquoi on ne peut pas livrer cette commande ; vide si c'est possible.
func refuse(o: Dictionary) -> String:
	if village.actifs("halle").is_empty():
		return "L" + village.halle_inactive().substr(1)
	return village.manque_pour({o.res: combien(o)})


func livrer(o: Dictionary) -> bool:
	if not o in commandes or refuse(o) != "":
		return false
	village._payer({o.res: combien(o)})
	encaisser(int(o.prix))
	for c in visiteurs.filter(func(x): return x.n == o.n):
		c.plein = true
	_oublier(o)
	village._dire("commande_livree", {"o": o})
	return true


func _oublier(o: Dictionary) -> void:
	commandes.erase(o)
	for c in visiteurs.filter(func(x): return x.n == o.n):
		_repartir(c)


# --- Sur la route -----------------------------------------------------------------------------------------------

func _venir(voulu: float, vers := "", veut := {}, livre := "") -> void:
	var cite = village.cite
	var b: Dictionary = village.actifs("halle")[0]
	var de: Vector2 = cite.bord(voulu, cite._devant(b))
	if de == Vector2.INF:
		de = cite._devant(b)
	var c := {"n": cite.numero(), "m": b.n, "vers": vers, "navire": false, "foire": vers != "", "plein": vers != "" or livre != "", "veut": veut, "livre": livre, "etat": "vient", "pos": de, "but": _place(b), "cap": 0.0, "chemin": PackedVector2Array(), "pas": 0, "t": 0.0, "vitesse": 0.0}
	visiteurs.append(c)
	cite._partir(c, c.but, "vient")


## Chacun s'arrête à sa place, autour de la halle.
func _place(b: Dictionary) -> Vector2:
	var monde = village.monde
	var z: int = monde.zone(village.cite._devant(b))
	var pris: Dictionary = village.routes.voisinage(b)
	for k in CERCLE * 2:
		@warning_ignore("integer_division")
		var q: Vector2 = monde.point_libre(Vector2(b.pos) + Vector2.from_angle(b.tour + PI * 0.5 + TAU * k / CERCLE) * (float(village.infos(b).demi) + ETALS + 6.0 * (k / CERCLE)), z)
		if q != Vector2.INF and not pris.has(monde.maille(q)) and not visiteurs.any(func(c): return c.etat != "repart" and c.but.distance_to(q) < 4.0):
			return q
	return village.cite._devant(b)


func _repartir(c: Dictionary) -> void:
	c.but = village.cite.bord(Age3.VOISINES[c.vers][1] if c.foire else (c.pos - Vector2(village.monde.site)).angle(), c.pos)
	c.etat = "repart"
	village.cite._partir(c, c.but, "repart")


func _mener(c: Dictionary, dt: float) -> void:
	var avant: Vector2 = c.pos
	c.t += dt
	if c.etat != "la" and (c.chemin.is_empty() or village.cite._suivre(c, dt)):
		if c.etat == "repart":
			visiteurs.erase(c)
		else:   # arrivé ; un chemin coupé derrière lui ne l'arrête pas
			c.pos = c.but
			c.etat = "la"
			_arriver(c)
	c.vitesse = avant.distance_to(c.pos) / dt if dt > 0.0 and c.etat != "la" else 0.0


## Une caravane achète pour ce que rapporte un voyage chez elle ; un marchand dit ce qu'il cherche ; un convoi décharge.
func _arriver(c: Dictionary) -> void:
	if c.livre != "":
		c.t = 0.0
		return
	if c.foire:
		var n: int = village.cite.gain(c.vers)
		encaisser(n)
		village._dire("caravane_foire", {"c": c, "or": n})
		if foire == 0.0:
			_repartir(c)
		return
	var o: Dictionary = c.veut.merged({"n": c.n, "t": Age4.COMMANDE_J * Age.JOUR, "place": range(Age4.COMMANDES).filter(func(k): return commande_en(k).is_empty())[0]})
	c.veut = {}
	commandes.append(o)
	village._dire("commande", {"o": o})


## Un passage vient de disparaître : ceux qui sont en route cherchent un autre chemin.
func rechercher_chemins() -> void:
	for c in visiteurs:
		if c.etat != "la":
			village.cite._partir(c, c.but, c.etat)


## Plus de halle : la foire s'arrête et les marchands s'en vont.
func _fermer() -> void:
	foire = 0.0
	commandes.clear()
	for c in visiteurs.filter(func(x): return x.etat != "repart"):
		_repartir(c)


# --- Sauvegarde ----------------------------------------------------------------------------------------------------

func ecrire() -> Dictionary:
	return {"foire": foire, "prochain": _prochain, "du": _du, "comptes": _comptes.duplicate(), "sorties": _sorties.duplicate(), "midi": _midi, "garnis": garnis, "rayons": rayons.duplicate(), "envie": _envie, "commandes": commandes.duplicate(true),
		"visiteurs": visiteurs.map(func(c): return {"n": c.n, "m": c.m, "vers": c.vers, "plein": c.plein, "veut": c.veut, "livre": c.livre, "etat": c.etat, "pos": [c.pos.x, c.pos.y], "but": [c.but.x, c.but.y], "cap": c.cap})}


## Absent d'une partie d'avant la version 15. À appeler une fois les chemins calculés, après cite.lire.
func lire(d: Dictionary) -> void:
	foire = float(d.get("foire", 0.0))
	_prochain = float(d.get("prochain", _prochain))
	_du = float(d.get("du", 0.0))
	_comptes = d.get("comptes", [0]).map(func(x): return int(x))   # absents avant la version 16
	_sorties = d.get("sorties", _comptes.map(func(_x): return 0)).map(func(x): return int(x))   # absentes avant la version 21
	_midi = float(d.get("midi", 0.0))
	garnis = bool(d.get("garnis", false))   # absents avant la version 24
	rayons = d.get("rayons", [0]).map(func(x): return int(x))
	_envie = float(d.get("envie", 0.0))
	var numeros := {}
	for e in d.get("visiteurs", []):
		var c := {"n": village.cite.numero(), "m": int(e.m), "vers": str(e.vers), "navire": false, "foire": str(e.vers) != "", "plein": bool(e.plein), "veut": _commande(e.veut), "livre": str(e.get("livre", "")), "etat": str(e.etat), "pos": Vector2(e.pos[0], e.pos[1]),
			"but": Vector2(e.but[0], e.but[1]), "cap": float(e.cap), "chemin": PackedVector2Array(), "pas": 0, "t": 0.0, "vitesse": 0.0}
		if c.foire and not Age3.VOISINES.has(c.vers):
			continue
		numeros[int(e.n)] = c.n
		visiteurs.append(c)
	rechercher_chemins()
	for e in d.get("commandes", []):
		if Age4.COMMANDE_LOTS.has(e.res):
			commandes.append(_commande(e).merged({"n": numeros.get(int(e.n), 0), "place": int(e.place), "t": float(e.t)}))


static func _commande(e: Dictionary) -> Dictionary:
	return {"res": str(e.res), "lots": int(e.lots), "prix": int(e.prix)} if e.has("res") else {}
