extends RefCounted
## Combats du village, dès l'Âge II : les raids, les pillards, les coups et ce que l'on jette ; à l'Âge III, les
## formations. Le repaire d'où viennent alors les raids est dans repaire.gd. Les pillards viennent pour les
## réserves : à l'Âge IV, un sur trois porte une armure ; à l'Âge V, ils amènent des canons, qui visent le château ; à l'Âge
## VI, ils viennent plus nombreux et un sur deux a un fusil. Chacun
## emporte ce qu'il peut, puis repart ; ils ne frappent que ceux qui les combattent, et la palissade si elle leur barre la
## route. Sans affichage. Nombres validés le 26 décembre 2026.

const Monde := preload("res://bench/ages/monde.gd")
const Age := preload("res://bench/ages/age1.gd")
const Age2 := preload("res://bench/ages/age2.gd")
const Age3 := preload("res://bench/ages/age3.gd")
const Age4 := preload("res://bench/ages/age4.gd")
const Age5 := preload("res://bench/ages/age5.gd")
const Age6 := preload("res://bench/ages/age6.gd")
const Repaire := preload("res://bench/ages/repaire.gd")

const PREMIER := 4.0          # jours entre l'entrée dans l'Âge II et le premier raid
const ENTRE := 3.0            # jours entre deux raids
const NOMBRE := 3             # pillards du premier raid ; un de plus à chaque fois
const NOMBRE_MAX := 15
const PAR_PILLARD := 5        # jamais plus d'un pillard pour … personnes, passé le premier raid
const LOIN := 160.0           # d'où ils viennent (m) : une minute de marche
const ECART := 55.0           # ils n'apparaissent pas à moins de … d'un bâtiment
const VITESSE := 2.6
const CHARGE := 0.85          # leur vitesse quand ils emportent quelque chose
const DEGATS := 3.0
const COUP_S := 1.4
const BUTIN := 20             # ce que chacun emporte
const PILLER_S := 8.0
const FUITE := 0.66           # quand cette part d'entre eux est tombée, les autres s'enfuient
const VUE := 35.0             # un combattant sans ordre va vers un pillard à moins de… (m)
const SUIVRE := 55.0          # et revient à son poste s'il doit s'en éloigner de plus de…
const CONTACT := 1.6
const PRES := 7.0             # un pillard s'en prend au combattant qui l'approche à moins de…
const RENDRE := 16.0          # ou à celui qui l'a touché, à moins de…
const MUR_VIE := 150.0        # une longueur de palissade
const MUR_PRES := 3.4
const CALME_S := 8.0          # après le dernier coup, on se remet
const SOIN := 0.5             # points de vie par seconde
const TIR_VITE := 24.0        # m/s
const CANON_LONG := 4.6       # place d'un canon en batterie (m)
const CANON_LARGE := 2.6
const CLOS_S := 20.0
const COTES := ["de l'est", "du sud-est", "du sud", "du sud-ouest", "de l'ouest", "du nord-ouest", "du nord", "du nord-est"]


class Pillard extends RefCounted:
	const VIE := 25.0
	var n := 0
	var pos := Vector2.ZERO
	var cap := 0.0
	var vie := VIE
	var vitesse := 0.0
	var etat := "vient"                 # vient, pille, part ; garde au repaire
	var garde := false
	var poste := Vector2.ZERO           # où il monte la garde
	var fait := ""                      # geste du moment : "", marche, frappe, prend, tire, canonne
	var chemin := PackedVector2Array()
	var pas := 0
	var refaire := 0.0
	var temps := 0.0
	var cible := 0                      # personne qu'il combat
	var mur := 0                        # longueur de palissade qu'il abat
	var but := -1                       # dépôt qu'il vise
	var butin := {}
	var sortie := Vector2.ZERO
	var armure := false                 # Âge IV : deux fois plus dur à abattre
	var canon := false                  # Âge V : il en sert un
	var fusil := false                  # Âge VI : il tire sur qui le combat

	func plein() -> float:
		return VIE * (Age4.ARMURE if armure else 1.0)

	func armer() -> void:
		armure = true
		vie = plein()


var monde: Monde
var village                              # village.gd
var gens                                 # gens.gd
var sur := Callable()                    # (événement, données) : affichage et interface
var pillards: Array[Pillard] = []
var tirs: Array[Dictionary] = []         # en l'air : {de, t, duree, objet, degats, par} et ce qu'il vise : n, un pillard ; p, une personne ; m, un mur du repaire ; b, un bâtiment
var repaire := Repaire.new()
var raids := 0                           # raids passés
var force := 1.0                         # nombre de pillards : × …, selon la difficulté de la partie
var dans := PREMIER * Age.JOUR           # secondes avant le prochain
var bilan := {}                          # raid en cours : {nb, tues, partis, morts, perdu}
var _suivant := 1
var _former := 0.0                       # prochain regard sur les formations
var _clos := [0, 0.0]                    # village trouvé fermé avec tant de longueurs de palissade, vrai encore … s


func _init() -> void:
	repaire.combat = self


func _dire(quoi: String, d := {}) -> void:
	if sur.is_valid():
		sur.call(quoi, d)


func en_cours() -> bool:
	return not bilan.is_empty()


func pillard(n: int) -> Pillard:
	for x in pillards:
		if x.n == n:
			return x
	return null


# --- Le temps passe ----------------------------------------------------------------------------

func avancer(dt: float) -> void:
	for p in gens.gens:
		p.calme += dt
		if p.calme > CALME_S and p.vie < village.vie_max(p):
			p.vie = minf(p.vie + SOIN * village.vapeur.soins() * dt, village.vie_max(p))
	if village.age < 2 or dt <= 0.0:
		return
	_voler(dt)
	_former -= dt
	if _former <= 0.0:
		_former = 0.5
		_serrer()
	repaire.avancer(dt)
	if not en_cours() and not repaire.detruit and not village.crise.en_cours():
		dans -= dt
		if dans <= 0.0:
			attaquer()
			return
	if pillards.is_empty() and not en_cours():
		return
	_clos[1] -= dt
	var portes := _portes() if en_cours() else []
	for x: Pillard in pillards.duplicate():
		var avant := x.pos
		if x.etat == "garde":
			repaire.garder(x, dt)
		else:
			_agir(x, portes, dt)
		x.vitesse = avant.distance_to(x.pos) / dt
	_ecarter(dt)
	if en_cours() and pillards.all(func(x): return x.garde):
		_finir()


## Des pillards sortent de leur repaire ; sans lui, ils apparaissent au loin, tous du même côté. Rend faux si
## aucun endroit ne convient. grand : la crise du passage à l'Âge IV, tant de pillards, contre le centre.
func attaquer(grand := 0) -> bool:
	var devant := monde.maille_libre(monde.site + Vector2(0.0, 9.0), 3)
	var z := monde.morceau(devant)
	var murs := _murs().keys()
	@warning_ignore("integer_division")
	var nb := grand if grand > 0 else roundi(clampi(NOMBRE + raids, NOMBRE, mini(nombre_max(), maxi(NOMBRE, village.a_loger() / PAR_PILLARD))) * force)
	if repaire.debout():
		var q := repaire.devant()
		if monde.zone(q) == z or (not murs.is_empty() and not monde.percer(monde.maille(q), devant, murs).is_empty()):
			_arriver(q, nb, grand > 0)
			return true
	for essai in 90:
		var a := monde.alea.randf() * TAU
		var q := monde.site + Vector2.from_angle(a) * (LOIN + essai)   # un grand village : de plus loin
		var m := monde.cote * 0.5 - 12.0
		if absf(q.x) > m or absf(q.y) > m or not monde.libre(monde.maille(q)):
			continue
		if monde.zone(q) != z and (murs.is_empty() or monde.percer(monde.maille(q), devant, murs).is_empty()):   # un village tout fermé n'est pas à l'abri
			continue
		if village.batiments.values().any(func(b): return b.pos.distance_to(q) < ECART):
			continue
		_arriver(q, nb, grand > 0)
		return true
	dans = Age.JOUR
	return false


## Pillards d'un raid, au plus, avant que la difficulté ne les compte.
func nombre_max() -> int:
	return NOMBRE_MAX if village.age < 6 else Age6.RAID_MAX


func _arriver(q: Vector2, nb: int, grand := false) -> void:
	var z := monde.zone(q)
	for k in nb:
		var x := Pillard.new()
		x.n = _suivant
		_suivant += 1
		x.pos = monde.point_libre(q + Vector2.from_angle(k * 2.4) * 1.1 * sqrt(k), z)
		if x.pos == Vector2.INF:
			x.pos = q
		x.sortie = q
		x.cap = atan2(monde.site.x - q.x, monde.site.y - q.y)
		if village.age >= 4 and k % Age4.EN_ARMURE == Age4.EN_ARMURE - 1:
			x.armer()
		x.canon = k < canons(nb)
		x.fusil = village.age >= 6 and not x.canon and k % Age6.FUSIL_POUR == Age6.FUSIL_POUR - 1
		pillards.append(x)
	bilan = {"nb": nb, "tues": 0, "partis": 0, "morts": 0, "perdu": {}, "grand": grand}
	_dire("raid", {"nb": nb, "canons": canons(nb), "fusils": pillards.filter(func(x): return x.fusil and not x.garde).size(), "cote": cote(q), "pos": q, "repaire": repaire.debout() and q == repaire.devant(), "grand": grand})
	village.cite.secourir()
	village.reserve.alerter(q)


## Combien de canons un raid de tant de pillards amène.
func canons(nb: int) -> int:
	@warning_ignore("integer_division")
	return maxi(1, nb / Age5.CANON_POUR) if village.age >= 5 else 0


## D'où ils viennent, vu du village : le nord est en haut de la petite carte.
func cote(q: Vector2) -> String:
	return COTES[posmod(roundi((q - monde.site).angle() / (TAU / 8.0)), 8)]


## « au nord-est »
func du_cote(q: Vector2) -> String:
	return cote(q).replace("de l'", "à l'").replace("du ", "au ")


func _finir() -> void:
	var b := bilan
	bilan = {}
	raids += 1
	dans = ENTRE * Age.JOUR
	for m in village.batiments.values():   # on relève ce qui tient encore
		m.erase("pv")
	village.cite.raccompagner()
	village.chateaux.fin_d_alerte()
	village.reserve.renvoyer()
	_dire("raid_fini", b)
	if b.get("grand", false):
		village.crise.raid_fini()


# --- Un pillard ----------------------------------------------------------------------------------

func _agir(x: Pillard, portes: Array, dt: float) -> void:
	x.fait = ""
	if x.etat != "part" and bilan.tues >= bilan.nb * FUITE:
		_partir(x)
	if x.etat != "part" and _se_battre(x, dt):
		return
	if x.canon and x.etat == "vient" and _bombarder(x, portes, dt):
		return
	match x.etat:
		"vient":
			var b := _depot(x)
			if _avancer_vers(x, village.aupres(b, x.pos), 2.0, portes, dt):
				x.etat = "siege" if bilan.get("grand", false) else "pille"
				x.temps = 0.0
		"siege":
			x.fait = "frappe"
			_regarder(x, monde.site, dt)
			x.temps += dt
			if x.temps >= COUP_S:
				x.temps -= COUP_S
				_assieger()
		"pille":
			if x.but < 0 or not village.batiments.has(x.but):
				x.etat = "vient"
				return
			x.fait = "prend"
			_regarder(x, village.centre(village.batiments[x.but]), dt)
			x.temps += dt
			if x.temps >= PILLER_S:
				_prendre(x)
				_partir(x)
		"part":
			if _avancer_vers(x, x.sortie, 3.0, portes, dt):
				if not x.garde:
					bilan.partis += 1
					for r in x.butin:
						bilan.perdu[r] = int(bilan.perdu.get(r, 0)) + x.butin[r]
				pillards.erase(x)
				_dire("pillard_parti", {"x": x})


## Un canonnier s'en prend d'abord au château le plus proche, de plus loin que ses traits ne portent. Faux s'il n'y en a pas.
func _bombarder(x: Pillard, portes: Array, dt: float) -> bool:
	var b: Dictionary = village.chateaux.vise(x.pos)
	if b.is_empty():
		return false
	if x.pos.distance_to(b.pos) <= Age5.CANON_PORTEE:
		x.mur = 0
		_canonner(x, b, dt)
	else:
		_avancer_vers(x, village.aupres(b, x.pos), 1.0, portes, dt)
	return true


## Un boulet à chaque fois que le canon est chargé, la force du vôtre.
func _canonner(x: Pillard, b: Dictionary, dt: float) -> void:
	var a: Dictionary = Age5.SOLDATS.canon
	x.fait = "canonne"
	_regarder(x, b.pos, dt)
	x.temps += dt
	if x.temps >= float(a.coup_s):
		x.temps -= float(a.coup_s)
		tirer({"de": x.pos, "b": b.n, "t": 0.0, "duree": maxf(0.2, x.pos.distance_to(b.pos) / TIR_VITE), "objet": "boulet", "degats": a.degats * a.mur, "par": x.n})
		_dire("canon", {"x": x})


## Un coup contre le centre administratif ; quand il tombe, tous se servent et repartent.
func _assieger() -> void:
	var c: Dictionary = village.batiments[0]
	c.pv = maxf(0.0, float(c.get("pv", mur_plein(c))) - DEGATS)
	_dire("coup", {"pos": c.pos})
	if c.pv <= 0.0:
		village.crise.tombe = true
		for x in pillards:
			if not x.garde and x.etat != "part":
				_prendre(x)
				_partir(x)


## Le dépôt le plus proche où il y a à prendre ; la maison communautaire sinon. Un grand raid va droit au centre.
func _depot(x: Pillard) -> Dictionary:
	if bilan.get("grand", false):
		x.but = 0
	if village.batiments.has(x.but):
		return village.batiments[x.but]
	var mieux: Dictionary = village.batiments[0]
	for b in village.batiments.values():
		if village.en_service(b) and not village.infos(b).depots.is_empty() and b.pos.distance_to(x.pos) < mieux.pos.distance_to(x.pos):
			mieux = b
	x.but = mieux.n
	return mieux


## La nourriture d'abord ; s'il n'y en a plus, du bois, puis de la pierre.
func _prendre(x: Pillard) -> void:
	for r in [Monde.RES_NOURRITURE, Monde.RES_BOIS, Monde.RES_PIERRE]:
		var n := mini(BUTIN, gens.stock[r])
		if n > 0:
			gens.stock[r] -= n
			x.butin = {r: n}
			_dire("vol", {"x": x, "res": r, "combien": n})
			return


func _partir(x: Pillard) -> void:
	x.etat = "part"
	x.cible = 0
	x.refaire = 0.0
	x.pas = x.chemin.size()


## Il combat celui qui l'a touché, ou le combattant qui l'approche : d'un peu plus loin s'il a un fusil. Faux s'il n'a
## personne devant lui.
func _se_battre(x: Pillard, dt: float) -> bool:
	var p = gens.personne(x.cible)
	var loin := Age6.FUSIL_PORTEE if x.fusil else PRES
	if p == null or p.bateau > 0 or p.dedans() or p.pos.distance_to(x.pos) > maxf(RENDRE, loin) + 2.0 or not monde.vue_libre(x.pos, p.pos):
		x.cible = 0
		p = null
		var dmin := loin
		for q in gens.gens:
			if q.arme != "" and q.bateau == 0 and q.pos.distance_to(x.pos) < dmin and monde.vue_libre(x.pos, q.pos):
				dmin = q.pos.distance_to(x.pos)
				p = q
		if p == null:
			return false
		x.cible = p.n
		x.temps = 0.0
	x.refaire = 0.0   # ensuite, il refera son chemin
	_regarder(x, p.pos, dt)
	if x.fusil and p.pos.distance_to(x.pos) > CONTACT and p.pos.distance_to(x.pos) <= loin:
		x.fait = "tire"
		x.temps += dt
		if x.temps >= Age6.FUSIL_S:
			x.temps -= Age6.FUSIL_S
			tirer({"de": x.pos, "p": p.n, "t": 0.0, "duree": maxf(0.2, x.pos.distance_to(p.pos) / TIR_VITE), "objet": "balle", "degats": DEGATS * Age6.FUSIL, "par": x.n})
		return true
	if p.pos.distance_to(x.pos) > CONTACT:
		x.fait = "marche"
		x.pos = x.pos.move_toward(p.pos, minf(VITESSE * dt, p.pos.distance_to(x.pos) - CONTACT * 0.8))
		return true
	x.fait = "frappe"
	x.temps += dt
	if x.temps >= COUP_S:
		x.temps -= COUP_S
		_dire("coup", {"pos": p.pos})
		blesser(p, DEGATS, x)
	return true


## Marche vers q ; vrai une fois à moins de loin. Un mur en travers : il l'abat d'abord.
func _avancer_vers(x: Pillard, q: Vector2, loin: float, portes: Array, dt: float) -> bool:
	if x.pos.distance_to(q) <= loin:
		return true
	x.refaire -= dt
	if x.refaire <= 0.0:
		x.refaire = 2.5
		_tracer(x, q, portes)
	var m: Dictionary = village.batiments.get(x.mur, {}) if x.mur > 0 else {}   # le n° 0 est le centre
	if not m.is_empty() and x.canon and x.pos.distance_to(m.pos) <= Age5.CANON_PORTEE:
		_canonner(x, m, dt)
		return false
	if not m.is_empty() and x.pos.distance_to(m.pos) <= MUR_PRES:
		x.fait = "frappe"
		_regarder(x, m.pos, dt)
		x.temps += dt
		if x.temps >= COUP_S:
			x.temps -= COUP_S
			_abattre(m)
		return false
	if x.mur > 0 and m.is_empty():   # la brèche est faite
		x.mur = 0
		x.refaire = 0.0
	x.fait = "marche"
	_suivre(x, VITESSE * (CHARGE if not x.butin.is_empty() else 1.0) * dt, dt)
	return false


## Suit son chemin sur cette longueur.
func _suivre(x: Pillard, reste: float, dt: float) -> void:
	while reste > 0.0 and x.pas < x.chemin.size():
		var d := x.chemin[x.pas] - x.pos
		if d.length() > 0.02:
			x.cap = lerp_angle(x.cap, atan2(d.x, d.y), 1.0 - exp(-11.0 * dt))
		if d.length() > reste:
			x.pos += d.normalized() * reste
			break
		reste -= d.length()
		x.pos = x.chemin[x.pas]
		x.pas += 1


## Le chemin jusqu'à q, portes fermées ; s'il n'y en a pas, jusqu'à la palissade à abattre.
func _tracer(x: Pillard, q: Vector2, portes: Array) -> void:
	x.mur = 0
	x.pas = 0
	var ca := monde.maille_libre(x.pos, 3)
	var cb := monde.maille_libre(q, 5)
	var murs := _murs()
	# Chercher en vain une entrée fait parcourir toute la carte : une fois pour tous les pillards suffit.
	var clos: bool = _clos[0] == murs.size() and _clos[1] > 0.0
	var l := monde.trajet(ca, cb, portes) if ca.x >= 0 and cb.x >= 0 and not clos else []
	if l.is_empty() and ca.x >= 0 and cb.x >= 0:
		l = monde.percer(ca, cb, murs.keys())
		for i in l.size():
			if murs.has(l[i]):
				x.mur = murs[l[i]]
				l = l.slice(0, i)
				if not clos:
					_clos = [murs.size(), CLOS_S]
				break
	x.chemin = monde.lisser(x.pos, l, portes)
	if l.is_empty() and x.mur == 0:   # aucun chemin : tout droit, pour qu'un raid finisse toujours
		x.chemin = PackedVector2Array([q])


## Palissades, portes comprises : maille → numéro.
func _murs() -> Dictionary:
	var d := {}
	for b in village.batiments.values():
		if b.type == "palissade":
			d[monde.maille(b.pos)] = b.n
	return d


func _portes() -> Array:
	return village.batiments.values().filter(func(b): return b.get("porte", false)).map(func(b): return monde.maille(b.pos))


func _abattre(m: Dictionary, n := DEGATS) -> void:
	m.pv = minf(float(m.get("pv", INF)), mur_plein(m)) - n
	_dire("coup", {"pos": m.pos})
	if m.pv <= 0.0:
		village.retirer(m)
		_dire("breche", {"b": m})


## Points de vie d'une longueur de palissade ou de rempart ; moins si elle n'est pas finie. Ou du centre, lors d'un grand raid ;
## ou du château, sous le canon.
func mur_plein(m: Dictionary) -> float:
	var acier: float = village.vapeur.acier()
	if m.type == "chateau":
		return Age5.CHATEAU_VIE * acier
	if m.type == "tente":
		return Age4.CENTRE_VIE * (Age3.MUR if village.sait("3A2") else 1.0) * acier
	return MUR_VIE * (Age3.MUR if village.sait("3A2") else 1.0) * acier * maxf(0.1, m.fait)


func _regarder(x: Pillard, q: Vector2, dt: float) -> void:
	var d := q - x.pos
	x.cap = lerp_angle(x.cap, atan2(d.x, d.y), 1.0 - exp(-9.0 * dt))


func _ecarter(dt: float) -> void:
	for i in pillards.size():
		for j in range(i + 1, pillards.size()):
			var a := pillards[i]
			var b := pillards[j]
			if a.etat == "garde" and b.etat == "garde" and a.vitesse == 0.0 and b.vitesse == 0.0:
				continue
			if a.fait == "canonne" and b.fait == "canonne":
				a.pos = ranger(b, a, dt)
				b.pos = ranger(a, b, dt)
				continue
			var d := b.pos - a.pos
			if d.length() >= (CANON_LONG if a.canon and b.canon else 0.8):
				continue
			var u := d.normalized() if d.length() > 0.01 else Vector2.from_angle(a.n * 2.1)
			for e in [[a, -1.0], [b, 1.0]]:
				var q: Vector2 = e[0].pos + u * float(e[1]) * 0.9 * dt
				if monde.libre(monde.maille(q)):
					e[0].pos = q


## Cette personne tire au canon ou à la bombarde, à sa place.
func en_batterie(p) -> bool:
	return p.etat == "combat" and p.chemin.is_empty() and siege(p) and portee(p) > 0.0


## Deux canons en batterie se rangent côte à côte : où b se met pour ne plus toucher a, un rien en avant pour
## rester à portée.
func ranger(a, b, dt: float) -> Vector2:
	var u := Vector2(sin(b.cap), cos(b.cap))
	var cote := Vector2(-u.y, u.x)
	var d: Vector2 = b.pos - a.pos
	var x := d.dot(cote)
	if absf(d.dot(u)) >= CANON_LONG or absf(x) >= CANON_LARGE:
		return b.pos
	var sens := signf(x) if absf(x) > 0.05 else (1.0 if b.n > a.n else -1.0)
	var q: Vector2 = b.pos + (cote * sens + u * 0.1) * minf(1.2 * dt, CANON_LARGE - absf(x))
	return q if monde.libre(monde.maille(q)) else b.pos


# --- Les personnes ---------------------------------------------------------------------------------

func arme(p) -> Dictionary:
	return Age2.COMBATTANTS.get(p.arme, Age2.SANS_ARME)


## Un engin de siège ne frappe que les murs.
static func siege(p) -> bool:
	return p.arme in Age4.SIEGE


## Ce que cette arme fait de plus à ce pillard.
static func contre(a: Dictionary, x: Pillard) -> float:
	return float(a.get("armure", 1.0)) if x.armure else 1.0


## Sa vitesse, par rapport à quelqu'un qui marche.
func allure(p) -> float:
	return float(arme(p).get("allure", 1.0))


# --- Formations ----------------------------------------------------------------------------------------

## Une formation compte pour qui a assez des siens autour de lui.
func _serrer() -> void:
	var l: Array = gens.gens.filter(func(p): return p.formation != "")
	for p in l:
		var n := 0
		for q in l:
			n += int(q.formation == p.formation and q.pos.distance_squared_to(p.pos) < Age3.SERRES_R * Age3.SERRES_R)
			if n >= Age3.SERRES:
				break
		p.serre = n >= Age3.SERRES


## Ce que sa formation change à cela : « coups », « recus » ou « allure ».
func rang(p, quoi: String) -> float:
	return float(Age3.FORMATIONS[p.formation].get(quoi, 1.0)) if p.serre and p.formation != "" else 1.0


func elan(p) -> float:
	return rang(p, "coups")


## Portée de cette personne ; 0 : elle frappe au contact.
func portee(p) -> float:
	return village.portee_de(arme(p))


## Secondes entre deux coups de cette personne.
func coup_s(p) -> float:
	return village.coup_s(arme(p))


## Le pillard le plus proche de ce point, à moins de r ; rien sinon.
func proche(c: Vector2, r: float) -> Pillard:
	var mieux: Pillard = null
	for x in pillards:
		if x.pos.distance_to(c) < r:
			r = x.pos.distance_to(c)
			mieux = x
	return mieux


## Un combattant sans ordre défend l'endroit où il est. Il n'attaque pas de lui-même un garde derrière son mur.
func guetter(p) -> void:
	if p.arme == "" or siege(p) or pillards.is_empty():
		return
	var poste: Vector2 = p.ordre.get("pos", p.pos) if p.etat == "marche" else p.pos
	var x := proche(p.pos, maxf(VUE, portee(p)))
	if x and (not x.garde or (repaire.atteint(p, x.pos) and x.pos.distance_to(p.pos) <= maxf(PRES, portee(p)))):
		gens._commencer(p, {"type": "attaquer", "r": x.n, "pos": x.pos, "poste": poste})


## Va vers le pillard et le combat, au contact ou de loin. Un assaut vise les murs du repaire.
func combattre(p, dt: float) -> void:
	if p.ordre.type == "assaillir":
		repaire.assaut(p, dt)
		return
	var x := pillard(int(p.ordre.r))
	if x == null or (p.ordre.has("poste") and x.pos.distance_to(p.ordre.poste) > SUIVRE):
		_apres(p)
		return
	p.ordre.pos = x.pos
	var a := arme(p)
	var loin := portee(p)
	var entre := coup_s(p)
	var d: float = p.pos.distance_to(x.pos)
	if d <= maxf(loin, CONTACT):
		p.chemin.clear()
		gens._regarder(p, x.pos, dt)
		p.temps += dt
		if p.temps >= entre:
			p.temps -= entre
			var n: float = float(a.degats) * village.degats() * elan(p) * contre(a, x)
			if loin > 0.0:
				tirer({"de": p.pos, "n": x.n, "t": 0.0, "duree": maxf(0.2, d / TIR_VITE), "objet": a.jet, "degats": n, "par": p.n})
			else:
				_dire("coup", {"pos": x.pos})
				toucher(x, n, p)
		return
	p.temps = entre * 0.6   # arrivé à portée, le premier coup part presque aussitôt
	p.refaire -= dt
	if p.refaire <= 0.0 or p.pas >= p.chemin.size():
		p.refaire = 0.5
		if not gens._marcher_vers(p, monde.point_libre(x.pos, monde.zone(p.pos)) if x.garde else x.pos):   # derrière son mur : au plus près
			_dire("impossible", {"p": p})
			_apres(p, false)
			return
	gens._marcher(p, dt)


## Son pillard est tombé ou parti : un autre tout près, sinon son poste, ou le travail d'avant.
func _apres(p, encore := true) -> void:
	var o: Dictionary = p.ordre
	if not p.file.is_empty():
		gens._suivant(p)
		return
	if o.get("assaut", false):
		repaire.suite(p)
		return
	var x := proche(o.get("poste", p.pos), VUE) if encore and p.arme != "" else null
	if x and x.garde and not repaire.atteint(p, x.pos):
		x = null
	if x:
		p.ordre.r = x.n
		p.refaire = 0.0
	elif o.has("poste") and p.pos.distance_to(o.poste) > 1.0:
		gens._commencer(p, {"type": "aller", "pos": o.poste, "garde": true})
	elif o.has("reprendre"):
		gens.reprendre(p, o.reprendre)
	else:
		gens._suivant(p)


## Un pillard est touché ; il se retourne contre qui l'a fait, s'il est à portée.
func toucher(x: Pillard, n: float, p) -> void:
	x.vie -= n
	if x.vie <= 0.0:
		pillards.erase(x)
		if not x.garde:
			bilan.tues += 1
		for r in x.butin:
			village.garder(r, x.butin[r])
		_dire("pillard_tombe", {"x": x, "p": p})
	elif p != null and x.etat != "part" and gens.personne(x.cible) == null and p.pos.distance_to(x.pos) < (Age6.FUSIL_PORTEE if x.fusil else RENDRE):
		x.cible = p.n


## Une personne est touchée ; si elle n'a pas d'autre ordre, elle rend les coups. Le tireur a pu tomber entre-temps.
func blesser(p, n: float, x: Pillard) -> void:
	p.vie -= n * rang(p, "recus")
	p.calme = 0.0
	if p.vie <= 0.0:
		if en_cours():
			bilan.morts += int(not p.renfort)
		gens.mourir(p)
	elif p.etat == "repos" and x != null and not siege(p):
		if x.garde and not repaire.atteint(p, x.pos):   # il est derrière son mur
			repaire.suite(p)
		else:
			gens._commencer(p, {"type": "attaquer", "r": x.n, "pos": x.pos, "poste": p.pos})


## Un trait, une pierre ou un boulet part ; une balle, dans sa fumée.
func tirer(l: Dictionary) -> void:
	tirs.append(l)
	if l.objet == "balle":
		_dire("coup_de_feu", l)


func _voler(dt: float) -> void:
	for l in tirs.duplicate():
		l.t += dt
		if l.t >= l.duree:
			tirs.erase(l)
			if l.has("p"):
				if gens.personne(l.p) != null:
					blesser(gens.personne(l.p), l.degats, pillard(l.par))
			elif l.has("m"):
				if repaire.pieces.has(l.m):
					if l.objet == "boulet":
						_dire("boulet", {"pos": repaire.pieces[l.m].pos})
					repaire.frapper(repaire.pieces[l.m], l.degats, l.get("perce", false))
			elif l.has("b"):
				if village.batiments.has(l.b):
					_boulet(village.batiments[l.b], l.degats, l.de)
			elif pillard(l.n):
				var x := pillard(l.n)
				var abri: bool = x.garde and monde.zone(l.de) != monde.zone(x.pos)   # son mur arrête une partie des traits
				toucher(x, l.degats * (Age3.GARDE_ABRI if abri else 1.0), gens.personne(l.par))


## Un boulet des pillards, parti de là, tombe sur ce bâtiment.
func _boulet(b: Dictionary, n: float, de: Vector2) -> void:
	_dire("boulet", {"pos": _mur_vu(b, de), "b": b})
	if b.type == "chateau":
		if b.fini:
			village.chateaux.subir(b, n)
	else:
		_abattre(b, n)


## Ce que vise ce tir ; Vector2.INF s'il n'est plus là.
func but_du_tir(l: Dictionary) -> Vector2:
	if l.has("b"):
		return _mur_vu(village.batiments[l.b], l.de) if village.batiments.has(l.b) else Vector2.INF
	var x = gens.personne(l.p) if l.has("p") else (repaire.pieces.get(l.m) if l.has("m") else pillard(l.n))
	return x.pos if x != null else Vector2.INF


## Le point du mur que l'on voit de là.
func _mur_vu(b: Dictionary, de: Vector2) -> Vector2:
	var d := Vector2.ONE * float(village.infos(b).demi)
	return b.pos + (de - b.pos).clamp(-d, d)


# --- Pour l'interface --------------------------------------------------------------------------------

func activite(x: Pillard) -> String:
	if x.cible > 0:
		return "Combat"
	if x.fait == "canonne":
		return "Bombarde " + ("le rempart" if x.mur > 0 else village.chateaux.le_nom())
	match x.etat:
		"garde": return "Monte la garde au repaire"
		"siege": return "Abat " + village.maison()
		"pille": return "Pille : %s" % village.infos(village.batiments[x.but]).nom if village.batiments.has(x.but) else "Pille"
		"part":
			for r in x.butin:
				return "Repart avec %d %s" % [x.butin[r], r]
			return "S'enfuit"
	return "Abat la palissade" if x.mur > 0 and x.fait == "frappe" else ("Vient abattre " + village.maison() if bilan.get("grand", false) else "Vient piller les réserves")


# --- Sauvegarde ------------------------------------------------------------------------------------------

func ecrire() -> Dictionary:
	var l := []
	for x in pillards:
		l.append({"garde": x.garde, "poste": [x.poste.x, x.poste.y], "pos": [x.pos.x, x.pos.y], "sortie": [x.sortie.x, x.sortie.y], "cap": x.cap, "vie": x.vie, "etat": x.etat, "temps": x.temps, "but": x.but, "butin": x.butin, "n": x.n, "armure": x.armure, "canon": x.canon, "fusil": x.fusil})
	return {"raids": raids, "dans": dans, "bilan": bilan, "pillards": l, "repaire": repaire.ecrire()}


## Absent d'une partie d'avant les combats : le premier raid se compte depuis sa réouverture. Le repaire se lit
## à part, avant les chemins.
func lire(d: Dictionary) -> void:
	raids = int(d.get("raids", 0))
	dans = float(d.get("dans", PREMIER * Age.JOUR))
	for e in d.get("pillards", []):
		var x := Pillard.new()
		x.n = int(e.n)
		x.pos = Vector2(e.pos[0], e.pos[1])
		x.sortie = Vector2(e.sortie[0], e.sortie[1])
		x.cap = float(e.cap)
		x.vie = float(e.vie)
		x.etat = str(e.etat)
		x.temps = float(e.temps)
		x.but = int(e.but)
		x.butin = _entiers(e.butin)
		x.garde = bool(e.get("garde", false))
		x.armure = bool(e.get("armure", false))   # absent avant la version 14
		x.canon = bool(e.get("canon", false))   # absent avant la version 18
		x.fusil = bool(e.get("fusil", false))   # absent avant la version 23
		var q: Array = e.get("poste", [0.0, 0.0])
		x.poste = Vector2(q[0], q[1])
		pillards.append(x)
		_suivant = maxi(_suivant, x.n + 1)
	var b: Dictionary = d.get("bilan", {})
	if not b.is_empty():
		bilan = _entiers(b.duplicate())
		bilan.perdu = _entiers(b.perdu)


static func _entiers(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[k] = int(d[k]) if d[k] is float else d[k]
	return out
