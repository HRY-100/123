extends RefCounted
## Le repaire fortifié des pillards, dès l'Âge III, loin sur la carte : une enceinte carrée, une porte vers la
## cité, la maison du chef et ses gardes. Les raids en partent. On ouvre une brèche, puis on abat la maison du
## chef : l'enceinte tombe, les pillards s'enfuient, et plus aucun raid ne vient. À l'Âge IV, ils le rebâtissent en
## pierre, que seule une bombarde entame bien ; à l'Âge V, ils lui donnent des bastions, qui arrêtent les deux tiers d'un
## boulet, et des arquebuses à ses gardes ; à l'Âge VI, ils le retranchent, et ses gardes ont des fusils, qui tirent deux fois
## plus vite. Sans affichage ; les nombres sont dans age3.gd à age6.gd.

const Monde := preload("res://bench/ages/monde.gd")
const Age := preload("res://bench/ages/age1.gd")
const Age3 := preload("res://bench/ages/age3.gd")
const Age4 := preload("res://bench/ages/age4.gd")
const Age5 := preload("res://bench/ages/age5.gd")
const Age6 := preload("res://bench/ages/age6.gd")

const RANG := 5                         # l'enceinte passe à tant de mailles du milieu : 11 longueurs de côté
const MAISON_R := 4.0                   # rayon de la maison du chef (m)
const EMPRISE := 13.0                   # demi-côté du terrain, avec ses abords (m)
const ATTEINDRE := 2.4                  # du mur, on frappe à moins de … de son bord (m)
const PAR_MUR := 5                      # combattants par longueur de mur
const BELIER := 3.7                     # le milieu d'une machine, devant le milieu du mur qu'elle frappe (m)
const COTES := [Vector2(-1.8, 1.5), Vector2(1.8, 1.5), Vector2(-1.8, 2.4), Vector2(1.8, 2.4), Vector2(-2.6, 1.6)]   # à côté d'elle
const FACE := [Vector2(0.0, 1.5), Vector2(-0.75, 1.5), Vector2(0.75, 1.5), Vector2(-0.4, 2.3), Vector2(0.4, 2.3)]       # sans elle
const MONTER := 3.0                     # m entre le point le plus bas et le plus haut du terrain
const POURSUIVRE := 40.0                # une fois entrés, ils vont aux gardes à moins de… (m)

var combat                              # combat.gd
var pos := Vector2.ZERO
var sens := Vector2i.DOWN               # côté de la porte
var pieces := {}                        # n° → {n, type : mur, porte ou maison, pos, tour, vie}
var detruit := false
var pierre := false                     # rebâti en pierre, à l'Âge IV
var bastion := false                    # avec des bastions, à l'Âge V
var retranche := false                  # derrière ses talus, à l'Âge VI
var _releve := 0.0
var _veille := 0.0
var _alerte := false                    # des combattants sont assez près pour les gardes
var _menace := Vector2.INF              # le plus proche d'entre eux


func debout() -> bool:
	return not pieces.is_empty()


static func plein(m: Dictionary) -> float:
	return Age3.REPAIRE_MAISON if m.type == "maison" else Age3.REPAIRE_MUR


static func rayon(m: Dictionary) -> float:
	return MAISON_R if m.type == "maison" else 1.0


func gardes() -> Array:
	return combat.pillards.filter(func(x): return x.garde)


## Devant la porte, à l'extérieur : les raids partent d'ici et y rentrent.
func devant() -> Vector2:
	return pos + Vector2(sens) * (RANG + 2) * Monde.PAS


# --- Le bâtir -----------------------------------------------------------------------------------------

## Choisit un endroit loin de la cité, d'où l'on peut y venir à pied, et y dresse le repaire. Faux si la carte
## n'en a pas : les raids viennent alors de n'importe où, comme à l'Âge II. ici : l'endroit voulu, s'il convient.
func installer(ici := Vector2.INF) -> bool:
	if detruit or debout():
		return false
	var monde: Monde = combat.monde
	var z := monde.zone(monde.site + Vector2(0.0, 9.0))
	var m := monde.cote * 0.5 - EMPRISE - 8.0
	var mieux := INF
	var bons := 0
	if ici != Vector2.INF:
		mieux = _note(ici, z)
		pos = ici
	for _essai in 600 if mieux == INF else 0:
		var q := monde.site + Vector2.from_angle(monde.alea.randf() * TAU) * monde.alea.randf_range(Age3.REPAIRE_LOIN[0], Age3.REPAIRE_LOIN[1])
		if absf(q.x) > m or absf(q.y) > m:
			continue
		q = monde.centre(monde.maille(q))
		var note := _note(q, z)
		if note < mieux:
			mieux = note
			pos = q
		bons += int(note < INF)
		if bons >= 12:
			break
	if mieux == INF:
		return false
	sens = _vers_la_cite(pos)
	_degager()
	pieces[1] = {"n": 1, "type": "maison", "pos": pos, "tour": atan2(sens.x, sens.y), "vie": Age3.REPAIRE_MAISON}
	monde.bloquer(pos, _barre(pieces[1]), 1)
	_dresser()
	return true


## Les longueurs de l'enceinte qui manquent, puis les gardes.
func _dresser() -> void:
	var n := 1
	for c in _enceinte():
		n += 1
		if not pieces.has(n):
			pieces[n] = {"n": n, "type": "porte" if c == sens * RANG else "mur", "pos": pos + Vector2(c) * Monde.PAS, "tour": _tour(c)}
			combat.monde.bloquer(pieces[n].pos, _barre(pieces[n]), 1)
		pieces[n]["vie"] = Age3.REPAIRE_MUR
	combat.monde.calculer_zones()
	for k in Age3.GARDES:
		_poster(k)


## L'Âge IV : ils ont tout rebâti en pierre, au même endroit s'il est resté libre, même si la cité avait détruit leur
## repaire ; à l'Âge V, de même, avec des bastions ; à l'Âge VI, retranché. Faux si la carte n'a plus de place.
func fortifier() -> bool:
	var avant := [detruit, pierre, bastion]
	pierre = true
	bastion = combat.village.age >= 5
	retranche = combat.village.age >= 6
	if debout():
		for x in gardes():
			combat.pillards.erase(x)
		var q: Vector2 = combat.monde.point_libre(devant() + Vector2(sens) * 6.0, combat.monde.zone(devant()))
		for p in combat.gens.gens:   # personne ne reste enfermé dedans
			if p.bateau == 0 and maxf(absf(p.pos.x - pos.x), absf(p.pos.y - pos.y)) < EMPRISE:
				p.pos = q
				combat.gens.arreter([p])
		pieces[1].vie = Age3.REPAIRE_MAISON
		_dresser()
		combat._dire("repaire_refait")
	else:
		detruit = false
		if not installer(pos if avant[0] else Vector2.INF):
			detruit = avant[0]
			pierre = avant[1]
			bastion = avant[2]
			retranche = false
			return false
	combat.dans = maxf(combat.dans, Age4.REPIT_J * Age.JOUR)
	return true


func _vers_la_cite(q: Vector2) -> Vector2i:
	var d: Vector2 = combat.monde.site - q
	return Vector2i(signi(int(d.x)), 0) if absf(d.x) > absf(d.y) else Vector2i(0, signi(int(d.y)))


## Mailles de l'enceinte, depuis le milieu.
static func _enceinte() -> Array:
	var l := []
	for y in range(-RANG, RANG + 1):
		for x in range(-RANG, RANG + 1):
			if maxi(absi(x), absi(y)) == RANG:
				l.append(Vector2i(x, y))
	return l


## Une longueur de mur se pose le long de X ; sur les côtés est et ouest, elle tourne d'un quart de tour.
static func _tour(c: Vector2i) -> float:
	return PI * 0.5 if absi(c.x) == RANG and absi(c.y) < RANG else 0.0


## Plus c'est petit, mieux c'est : plat, sans trop d'arbres ; INF si l'on ne peut pas y bâtir.
func _note(q: Vector2, z: int) -> float:
	var monde: Monde = combat.monde
	if combat.village.batiments.values().any(func(b): return b.pos.distance_to(q) < Age3.REPAIRE_LIBRE + float(combat.village.infos(b).demi)):
		return INF
	var k := ceili(EMPRISE / Monde.PAS)
	var c := monde.maille(q)
	var bas := INF
	var haut := -INF
	var encombre := 0
	for y in range(-k, k + 1):
		for x in range(-k, k + 1):
			var p := monde.centre(c + Vector2i(x, y))
			if not monde.terre_ferme(p) or combat.village.routes.mailles.has(c + Vector2i(x, y)):
				return INF
			encombre += int(not monde.libre(c + Vector2i(x, y)))
			if x % 2 == 0 and y % 2 == 0:
				var h: float = monde.sol.call(p.x, p.y)
				bas = minf(bas, h)
				haut = maxf(haut, h)
				if haut - bas > MONTER:
					return INF
	var s := Vector2(_vers_la_cite(q)) * (RANG + 2) * Monde.PAS
	if monde.maille_libre(q + s, 1, z).x < 0:
		return INF
	return (haut - bas) * 4.0 + encombre * 0.15


## Les pillards ont coupé les arbres et pris les pierres.
func _degager() -> void:
	var monde: Monde = combat.monde
	var otes := []
	for g in monde.pres(pos, EMPRISE * 1.5):
		var d: Vector2 = (g.pos - pos).abs()
		if maxf(d.x, d.y) < EMPRISE:
			monde.epuiser(g)
			otes.append(g)
	monde.ecarter_betes(pos, EMPRISE)
	combat.gens.degager(pos, EMPRISE)
	combat._dire("repaire", {"otes": otes})


func _barrer(plus := 1) -> void:
	for m in pieces.values():
		combat.monde.bloquer(m.pos, _barre(m), plus)


## Un mur ferme sa maille ; la maison du chef, tout le milieu.
static func _barre(m: Dictionary) -> float:
	return MAISON_R + 0.2 if m.type == "maison" else 0.9


func _poster(k: int) -> void:
	var x = combat.Pillard.new()
	x.n = combat._suivant
	combat._suivant += 1
	x.garde = true
	x.etat = "garde"
	x.poste = pos + Vector2.from_angle(TAU * (k + 0.5) / Age3.GARDES) * 6.9
	x.pos = x.poste
	x.cap = atan2(x.pos.x - pos.x, x.pos.y - pos.y)
	if pierre:
		x.armer()
	combat.pillards.append(x)


# --- Les gardes --------------------------------------------------------------------------------------

func avancer(dt: float) -> void:
	if not debout():
		return
	_veille -= dt
	if _veille <= 0.0:
		_veille = 0.5
		var r: float = (Age4.VEILLE * (Age6.RAYURE if retranche else 1.0) if pierre else Age3.GARDE_PORTEE) + EMPRISE
		_menace = Vector2.INF
		for p in combat.gens.gens:
			if p.arme != "" and p.pos.distance_to(pos) < r:
				r = p.pos.distance_to(pos)
				_menace = p.pos
		_alerte = _menace != Vector2.INF
	var n := gardes().size()
	if _alerte or n >= Age3.GARDES:
		_releve = 0.0
		return
	_releve += dt
	if _releve >= Age3.RELEVE_J * Age.JOUR:   # un autre prend la place d'un mort
		_releve = 0.0
		var pris := gardes().map(func(x): return x.poste)
		for k in Age3.GARDES:
			_poster(k)
			if not combat.pillards[-1].poste in pris:
				break
			combat.pillards.pop_back()


## Un garde : au contact s'il le faut, sinon à l'arc par-dessus l'enceinte. Hors de portée, il vient du côté de
## l'ennemi, ou droit sur lui s'il est entré ; sans ennemi, il est à son poste.
func garder(x, dt: float) -> void:
	x.fait = ""
	if _alerte:
		if combat._se_battre(x, dt):
			return
		var p = _cible(x)
		if p != null:
			x.cible = p.n
			x.fait = "tire"
			combat._regarder(x, p.pos, dt)
			x.temps += dt
			if x.temps >= coup_s():
				x.temps -= coup_s()
				combat.tirer({"de": x.pos, "p": p.n, "t": 0.0, "duree": maxf(0.2, x.pos.distance_to(p.pos) / combat.TIR_VITE), "objet": "balle" if bastion else "fleche", "degats": combat.DEGATS * (Age5.ARQUEBUSE if bastion else 1.0), "par": x.n})
			return
	x.cible = 0
	x.temps = 0.0
	var ou: Vector2 = x.poste
	if _menace != Vector2.INF:
		if combat.monde.zone(x.pos) == combat.monde.zone(_menace):   # il est entré : tous sur lui
			ou = _menace
		else:
			ou = pos + (_menace - pos).normalized().rotated((x.n % 7 - 3) * 0.17) * (RANG * Monde.PAS - 2.0)
	if x.pos.distance_to(ou) > 0.6:
		if x.pas >= x.chemin.size() or x.chemin[-1].distance_to(ou) > 3.0:
			x.chemin = combat.monde.chemin(x.pos, ou)
			x.pas = 0
		if x.chemin.is_empty():
			return
		x.fait = "marche"
		combat._suivre(x, combat.VITESSE * dt, dt)


## Secondes entre deux tirs d'un garde.
func coup_s() -> float:
	return Age3.GARDE_COUP_S * (Age5.ARQUEBUSE if bastion and not retranche else 1.0)


func _cible(x):
	var mieux = null
	var dmin: float = Age3.GARDE_PORTEE
	for p in combat.gens.gens:
		if p.arme != "" and p.bateau == 0 and p.pos.distance_to(x.pos) < dmin:
			dmin = p.pos.distance_to(x.pos)
			mieux = p
	return mieux


# --- L'assaut ------------------------------------------------------------------------------------------

## Ce que ce combattant peut frapper sans passer par une brèche : lui aussi est dehors, ou dedans.
func atteint(p, q: Vector2) -> bool:
	return (combat.portee(p) > 0.0 and not combat.siege(p)) or combat.monde.zone(p.pos) == combat.monde.zone(q)


## Où se mettre pour frapper cela, de son côté du mur : une machine bien en face, les autres devant le
## mur ou à côté d'elle.
static func _belier(p) -> bool:
	return p.arme == "machine"


func _approche(p, m: Dictionary) -> Vector2:
	if m.type == "maison":
		var u: Vector2 = (p.pos - m.pos).normalized().rotated((p.n % 5 - 2) * 0.3)
		return combat.monde.autour(m.pos, MAISON_R + (BELIER - 1.0 if _belier(p) else 1.6), m.pos + u * 20.0)
	var machines := []
	var autres := []
	for q in combat.gens.gens:
		if q == p or (q.ordre.get("type") == "assaillir" and int(q.ordre.m) == m.n):
			(machines if _belier(q) else autres).append(q)
	var d: Vector2 = m.pos - pos
	var n := Vector2(signf(d.x), 0.0) if absf(d.x) > absf(d.y) else Vector2(0.0, signf(d.y))
	if n.dot(p.pos - m.pos) < 0.0:   # il est à l'intérieur
		n = -n
	var k: int = machines.find(p)
	var o := Vector2(0.0, BELIER)
	if k > 0:   # deux machines au même mur : côte à côte
		o.x = 2.7 * (1.0 if k % 2 == 1 else -1.0)
	elif k < 0:
		o = (FACE if machines.is_empty() else COTES)[autres.find(p) % PAR_MUR]
	return combat.monde.point_libre(m.pos + n * o.y + n.orthogonal() * o.x, combat.monde.zone(p.pos))


## L'enceinte la plus proche de ce point.
func mur_pres(q: Vector2) -> Dictionary:
	var mieux := {}
	for m in pieces.values():
		if m.type != "maison" and (mieux.is_empty() or m.pos.distance_to(q) < mieux.pos.distance_to(q)):
			mieux = m
	return mieux


## Partage un groupe entre la longueur visée et ses voisines : chaque bélier a la sienne, toutes les bombardes la même. Rend [personne, n°].
func partager(qui: Array, n: int) -> Array:
	var vise: Dictionary = pieces.get(n, {})
	if vise.is_empty():
		return []
	var l := []
	if vise.type == "maison":   # celle-ci si l'on y va, sinon le mur le plus proche
		for p in qui:
			l.append([p, n if atteint(p, _approche(p, vise)) else mur_pres(p.pos).get("n", n)])
		return l
	var pres: Array = pieces.values().filter(func(m): return m.type != "maison")
	pres.sort_custom(func(a, b): return a.pos.distance_squared_to(vise.pos) < b.pos.distance_squared_to(vise.pos))
	var k := 0
	var libres := pres.duplicate()
	for p in qui:
		if combat.siege(p) and not _belier(p):
			l.append([p, vise.n])
		elif _belier(p):
			var m: Dictionary = libres[0] if not libres.is_empty() else vise
			l.append([p, m.n])
			libres = libres.filter(func(x): return x.pos.distance_to(m.pos) > 3.0)   # une machine prend deux longueurs
	for p in qui:
		if not combat.siege(p):
			@warning_ignore("integer_division")
			l.append([p, pres[mini(k / PAR_MUR, pres.size() - 1)].n])
			k += 1
	return l


## Fait avancer l'assaut de cette personne : elle marche, frappe, puis passe à la suite.
func assaut(p, dt: float) -> void:
	var m: Dictionary = pieces.get(int(p.ordre.m), {})
	if m.is_empty():
		suite(p)
		return
	var loin: float = combat.portee(p)
	if loin > 0.0 and not combat.siege(p):
		var x = _garde_pres(p, maxf(POURSUIVRE, loin))
		if x != null:   # un tireur vise d'abord ceux qui tirent
			gens_attaque(p, x)
			return
	p.ordre.pos = m.pos
	var a: Dictionary = combat.arme(p)
	var pres := maxf(loin, BELIER - 0.6 if _belier(p) else ATTEINDRE)
	if p.pos.distance_to(m.pos) - rayon(m) <= pres and (loin > 0.0 or m.type == "maison" or p.pas >= p.chemin.size()):   # à sa place
		p.chemin.clear()
		combat.gens._regarder(p, m.pos, dt)
		p.temps += dt
		if p.temps >= combat.coup_s(p):
			p.temps -= combat.coup_s(p)
			var n: float = float(a.degats) * combat.village.degats() * float(a.get("mur", 1.0)) * combat.elan(p)
			if loin > 0.0:
				combat.tirer({"de": p.pos, "m": m.n, "t": 0.0, "duree": maxf(0.2, p.pos.distance_to(m.pos) / combat.TIR_VITE), "objet": a.jet, "degats": n * (1.0 if combat.siege(p) else Age3.MUR_JET), "par": p.n, "perce": a.get("perce", false)})
				if combat.siege(p):
					combat._dire("canon", {"p": p})
			else:
				frapper(m, n)
		return
	p.temps = combat.coup_s(p) * 0.6
	p.refaire -= dt
	if p.refaire <= 0.0 or p.pas >= p.chemin.size():
		p.refaire = 1.0
		if not combat.gens._marcher_vers(p, _approche(p, m)):
			combat._dire("impossible", {"p": p})
			combat.gens._repos(p)
			return
	combat.gens._marcher(p, dt)


func gens_attaque(p, x) -> void:
	combat.gens._commencer(p, {"type": "attaquer", "r": x.n, "pos": x.pos, "assaut": true})


func _garde_pres(p, r: float):
	var mieux = null
	for x in combat.pillards:
		if x.garde and x.etat != "part" and x.pos.distance_to(p.pos) < r and atteint(p, x.pos):
			r = x.pos.distance_to(p.pos)
			mieux = x
	return mieux


## Ce mur est tombé, ou ce garde : les autres gardes que l'on peut atteindre, puis la maison du chef, sinon un
## autre mur. Un engin de siège ne va qu'aux murs.
func suite(p) -> void:
	if not p.file.is_empty() or not debout():
		combat.gens._suivant(p)
		return
	var x = _garde_pres(p, maxf(POURSUIVRE, combat.portee(p))) if not combat.siege(p) else null
	if x != null:
		gens_attaque(p, x)
		return
	var maison: Dictionary = pieces.values()[0]
	var m := maison if atteint(p, _approche(p, maison)) else mur_pres(p.pos)
	if m.is_empty():
		combat.gens._suivant(p)
	else:
		combat.gens._commencer(p, {"type": "assaillir", "m": m.n, "pos": m.pos})


## perce : la pierre n'arrête pas ce coup ; des bastions en arrêtent une partie.
func frapper(m: Dictionary, n: float, perce := false) -> void:
	m.vie -= n * (Age4.PIERRE if pierre and not perce else (1.0 / Age5.BASTION if bastion else 1.0))
	combat._dire("coup", {"pos": m.pos})
	if m.vie > 0.0 or not pieces.has(m.n):
		return
	if m.type == "maison":
		_tomber()
		return
	pieces.erase(m.n)
	combat.monde.bloquer(m.pos, _barre(m), -1)
	combat._dire("repaire_breche", {"m": m})


## La maison du chef est abattue : tout s'écroule, et les pillards s'en vont pour de bon.
func _tomber() -> void:
	_barrer(-1)
	pieces = {}
	detruit = true
	var u: Vector2 = pos - combat.monde.site
	for x in combat.pillards:
		var q: Vector2 = combat.village.cite.bord(u.angle(), x.pos)
		x.sortie = q if q != Vector2.INF else pos + u.normalized() * 60.0
		combat._partir(x)
	combat._dire("repaire_detruit", {"pos": pos})


# --- Sauvegarde ------------------------------------------------------------------------------------------

func ecrire() -> Dictionary:
	return {"detruit": detruit, "pierre": pierre, "bastion": bastion, "retranche": retranche, "pos": [pos.x, pos.y], "sens": [sens.x, sens.y], "releve": _releve,
		"pieces": pieces.values().map(func(m): return [m.n, m.type, m.pos.x, m.pos.y, m.tour, m.vie])}


## Absent d'une partie d'avant la version 9. Pose les obstacles : avant monde.calculer_zones.
func lire(d: Dictionary) -> void:
	detruit = bool(d.get("detruit", false))
	pierre = bool(d.get("pierre", false))   # absent avant la version 14
	bastion = bool(d.get("bastion", false))   # absent avant la version 18
	retranche = bool(d.get("retranche", false))   # absent avant la version 23
	var p: Array = d.get("pos", [0.0, 0.0])
	pos = Vector2(p[0], p[1])
	var s: Array = d.get("sens", [0, 1])
	sens = Vector2i(int(s[0]), int(s[1]))
	_releve = float(d.get("releve", 0.0))
	pieces = {}
	for e in d.get("pieces", []):
		pieces[int(e[0])] = {"n": int(e[0]), "type": str(e[1]), "pos": Vector2(e[2], e[3]), "tour": float(e[4]), "vie": float(e[5])}
	_barrer()
