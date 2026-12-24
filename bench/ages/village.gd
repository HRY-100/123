extends RefCounted
## Ce que le camp bâtit et apprend : chantiers, recherches, logements, dépôts, enclos, ferme
## d'élevage, parcelles, pièges, puis le passage à l'Âge II. Sans affichage ; les gestes des personnes
## sont dans gens.gd, les textes et les nombres dans age1.gd et age2.gd.

const Age := preload("res://bench/ages/age1.gd")
const Age2 := preload("res://bench/ages/age2.gd")
const Monde := preload("res://bench/ages/monde.gd")
const NOMS_RES := {"nourriture": "nourriture", "bois": "bois", "pierre": "pierre"}

var monde: Monde
var gens                               # gens.gd
var age := 1
var acquis := {}                       # évolutions connues : code → true
var batiments := {}                    # n° → {n, type, pos, tour, fait, fini, file, …} ; 0 : la grande tente
var sur := Callable()                  # (événement, données) : affichage et interface
var _suivant := 1
var _formes := {}                      # type → bâtiment dans sa forme de l'Âge II


func creer() -> void:
	batiments[0] = _neuf(0, "tente", monde.site, 0.0)
	batiments[0].fait = 1.0
	batiments[0].fini = true


func _neuf(n: int, type: String, pos: Vector2, tour: float) -> Dictionary:
	var b := {"n": n, "type": type, "pos": pos, "tour": tour, "fait": 0.0, "fini": false, "file": [], "ralliement": {}, "paye": {}}
	match type:
		"parcelles": b.merge({"phase": "preparer", "travail": 0.0, "grain": 0.0, "plein": 0.0, "fertile": monde.fertile(pos)})
		"ferme": b.merge({"reserve": 0.0, "naissance": 0.0})
		"prairie": b.merge({"ferme": 0})
	return b


func _dire(quoi: String, d := {}) -> void:
	if sur.is_valid():
		sur.call(quoi, d)


func infos(b: Dictionary) -> Dictionary:
	return forme(b.type)


## Ce type de bâtiment, tel qu'il est à l'âge en cours.
func forme(type: String) -> Dictionary:
	return _formes.get(type, Age.BATS[type])


func _former() -> void:
	_formes = {}
	for type in Age2.FORMES:
		var f: Dictionary = Age2.FORMES[type]
		if age >= 2 and (f.demande2 == "" or sait(f.demande2)):
			_formes[type] = (Age.BATS[type] as Dictionary).merged(f, true)


## Le camp devient un village à l'Âge II.
func lieu() -> String:
	return "camp" if age == 1 else "village"


## Le bâtiment principal, comme on le dit dans une phrase.
func maison() -> String:
	return "la grande tente" if age == 1 else "la maison communautaire"


## Bâtiments terminés de ce type.
func finis(type: String) -> Array:
	return batiments.values().filter(func(b): return b.type == type and b.fini)


# --- Savoir et payer -----------------------------------------------------------------------

func sait(code: String) -> bool:
	return acquis.has(code)


func _rempli(x: String) -> bool:
	return sait(x) if Age.EVOS.has(x) else not finis(x).is_empty()


## Demandes qui manquent pour ce bâtiment ou cette évolution ; le lieu d'une évolution en fait partie.
func manque(x: String) -> Array:
	var liste: Array = (Age.EVOS[x][2] + [Age.EVOS[x][1]]) if Age.EVOS.has(x) else Age.BATS[x].demande
	return liste.filter(func(d): return not _rempli(d))


## « Demande : Outils de construction, Contenants » ; vide si rien ne manque.
func verrou(x: String) -> String:
	var l := manque(x)
	return "Demande : " + ", ".join(l.map(nom)) if not l.is_empty() else ""


## Nom d'une évolution, d'un bâtiment dans sa forme du moment, ou du passage.
func nom(x: String) -> String:
	if x == Age2.PASSAGE:
		return "Passage à l'Âge II"
	if Age2.EVOS.has(x):
		return Age2.EVOS[x][0]
	return Age.EVOS[x][0] if Age.EVOS.has(x) else forme(x).nom


func icone(x: String) -> String:
	if x == Age2.PASSAGE:
		return "evolutions"
	if Age2.EVOS.has(x):
		return Age2.EVOS[x][2]
	return Age.EVOS[x][5] if Age.EVOS.has(x) else forme(x).icone


## Prix d'une recherche ou d'une arrivée.
func prix_de(quoi: String) -> Dictionary:
	return Age.PERSONNE if quoi == "personne" else (Age2.prix() if quoi == Age2.PASSAGE else Age.prix_evo(quoi))


## Évolutions connues de l'Âge I.
func combien_acquises() -> int:
	return acquis.keys().filter(func(c): return Age.EVOS.has(c)).size()


func prix_bat(type: String) -> Dictionary:
	var f := 0.75 if sait("A3") else 1.0
	var d := {}
	for r in ["bois", "pierre"]:
		if Age.BATS[type][r] > 0:
			d[r] = roundi(Age.BATS[type][r] * f)
	return d


func duree(quoi: String) -> float:
	if quoi == "personne":
		return Age.PERSONNE_S
	return (Age2.JOURS if quoi == Age2.PASSAGE else Age.TAILLES[Age.EVOS[quoi][3]][1]) * Age.JOUR * (0.75 if sait("A5") else 1.0)


## Ce qui manque en réserve pour payer : « Il manque 30 bois et 10 pierre. » ; vide si tout y est.
func manque_pour(prix: Dictionary) -> String:
	var l := []
	for r in prix:
		if gens.stock[r] < prix[r]:
			l.append("%d %s" % [prix[r] - gens.stock[r], NOMS_RES[r]])
	return "Il manque %s." % " et ".join(l) if not l.is_empty() else ""


func _payer(prix: Dictionary, sens := -1) -> void:
	for r in prix:
		gens.stock[r] += int(prix[r]) * sens


# --- Bâtir ---------------------------------------------------------------------------------

## Raison de ne pas pouvoir bâtir ici ; vide si l'endroit convient.
func refus(type: String, p: Vector2) -> String:
	var demi: float = Age.BATS[type].demi
	if absf(p.x) > monde.cote * 0.5 - demi - 4.0 or absf(p.y) > monde.cote * 0.5 - demi - 4.0:
		return "Trop près du bord de la carte"
	for b in batiments.values():
		var d: Vector2 = (b.pos - p).abs()
		var e: float = demi + float(infos(b).demi)
		if d.x < e - 0.1 and d.y < e - 0.1:
			return "Trop près d'un autre bâtiment"
	var bas := INF
	var haut := -INF
	var c := monde.maille(p)
	var k := floori(demi / Monde.PAS)
	for z in range(-k, k + 1):
		for x in range(-k, k + 1):
			var m := c + Vector2i(x, z)
			var q := monde.centre(m)
			if not monde.libre(m):
				return "Il y a un obstacle" if monde.terre_ferme(q) else "Le terrain ne convient pas"
			var h: float = monde.sol.call(q.x, q.y)
			bas = minf(bas, h)
			haut = maxf(haut, h)
	if haut - bas > 0.4:
		return "Le terrain est trop en pente"
	if type == "camp_peche" and monde.vers_l_eau(p, 13.0) == Vector2.ZERO:
		return "À bâtir au bord de l'eau"
	if type == "prairie" and _ferme_pour(p).is_empty():
		return "À moins de %d m d'une ferme d'élevage sans prairie" % int(Age.PRAIRIE_LOIN)
	return ""


## Le centre du terrain tombe au milieu d'une maille des chemins.
func caler(p: Vector2) -> Vector2:
	return monde.centre(monde.maille(p))


## Un camp de pêche regarde l'eau.
func orienter(type: String, p: Vector2) -> float:
	var u := monde.vers_l_eau(p, 13.0) if type == "camp_peche" else Vector2.ZERO
	return atan2(u.x, u.y) if u != Vector2.ZERO else 0.0


func _ferme_pour(p: Vector2) -> Dictionary:
	var prises := batiments.values().filter(func(b): return b.type == "prairie").map(func(b): return b.ferme)
	var mieux := {}
	for f in finis("ferme"):
		var d: float = f.pos.distance_to(p)
		if d < Age.PRAIRIE_LOIN and not f.n in prises and (mieux.is_empty() or d < mieux.pos.distance_to(p)):
			mieux = f
	return mieux


## Pose le chantier et le paie. Rend le bâtiment, ou rien (dire pourquoi : verrou, manque_pour, refus).
func fonder(type: String, p: Vector2) -> Dictionary:
	p = caler(p)
	var prix := prix_bat(type)
	if verrou(type) != "" or manque_pour(prix) != "" or refus(type, p) != "":
		return {}
	_payer(prix)
	var b := _neuf(_suivant, type, p, orienter(type, p))
	b.paye = prix
	if type == "prairie":
		b.ferme = _ferme_pour(p).n
	batiments[_suivant] = b
	_suivant += 1
	if infos(b).barre > 0.0:
		monde.bloquer(p, infos(b).barre, 1)
		gens.degager(p, infos(b).barre)
		monde.ecarter_betes(p, infos(b).barre)
	_dire("chantier", {"b": b})
	return b


## nb personnes y travaillent pendant dt : comme dans Age of Empires, à deux on va 4/3 fois plus
## vite, à quatre 2 fois plus vite.
func batir(b: Dictionary, nb: int, dt: float) -> void:
	if b.fini or nb <= 0:
		return
	b.fait = minf(1.0, b.fait + dt * (nb + 2) / 3.0 / float(infos(b).temps))
	if b.fait >= 1.0:
		b.fini = true
		if b.type == "ferme":   # une prairie laissée sans ferme la retrouve
			for q in batiments.values():
				if q.type == "prairie" and q.ferme == 0 and prairie_de(b).is_empty() and q.pos.distance_to(b.pos) < Age.PRAIRIE_LOIN:
					q.ferme = b.n
		_dire("bati", {"b": b})


## Personnes qui bâtissent en ce moment.
func occupes_au(b: Dictionary) -> int:
	return gens.occupes(b.n, "batir")


## Chantier : annulé et remboursé. Bâtiment terminé : démoli, sans remboursement.
func retirer(b: Dictionary) -> void:
	if b.n == 0 or not batiments.has(b.n):
		return
	for i in range(b.file.size() - 1, -1, -1):
		annuler(b, i)
	if not b.fini:
		_payer(b.paye, 1)
	batiments.erase(b.n)
	if infos(b).barre > 0.0:
		monde.bloquer(b.pos, infos(b).barre, -1)
	for a in monde.animaux:   # ses bêtes : un autre enclos, sinon elles repartent
		if a.lieu == b.n:
			_loger_bete(a, _place_libre(a))
		if a.piege == b.n:
			a.piege = 0
	for q in batiments.values():
		if q.type == "prairie" and q.ferme == b.n:
			q.ferme = 0
	_dire("retire", {"b": b})


# --- Rechercher, accueillir ------------------------------------------------------------------

## Une évolution se cherche une seule fois, dans un seul bâtiment.
func en_recherche(code: String) -> bool:
	return batiments.values().any(func(b): return b.file.any(func(e): return e.quoi == code))


## Avancement d'une recherche, 0 à 1.
func avance(code: String) -> float:
	for b in batiments.values():
		for e in b.file:
			if e.quoi == code:
				return clampf(e.t / duree(code), 0.0, 1.0)
	return 0.0


## Pourquoi on ne peut pas lancer cela ici ; vide si c'est possible.
func empeche(b: Dictionary, quoi: String) -> String:
	if not b.fini:
		return "Le bâtiment n'est pas terminé"
	if quoi == "personne":
		if gens.gens.size() + _attendus() >= Age.POPULATION_MAX:
			return "%d personnes au plus %s" % [Age.POPULATION_MAX, "à l'Âge I" if age == 1 else "pour l'instant"]
		if gens.gens.size() + _attendus() >= logements():
			return "Il n'y a plus de place : bâtissez un abri ou une hutte"
	elif quoi == Age2.PASSAGE:
		if age > 1:
			return "Déjà à l'Âge II"
		if en_recherche(quoi):
			return "Recherche en cours"
		if attend_passage() != "":
			return "Il manque : " + attend_passage()
	else:
		if sait(quoi):
			return "Déjà acquis"
		if en_recherche(quoi):
			return "Recherche en cours"
		if verrou(quoi) != "":
			return verrou(quoi)
	if b.file.size() >= Age.FILE_MAX:
		return "La file d'attente est pleine"
	return manque_pour(prix_de(quoi))


func _attendus() -> int:
	var n := 0
	for b in batiments.values():
		n += b.file.filter(func(e): return e.quoi == "personne").size()
	return n


## Lance une recherche ou l'arrivée d'une personne ; payé tout de suite, rendu si l'on annule.
func lancer(b: Dictionary, quoi: String) -> bool:
	if empeche(b, quoi) != "":
		return false
	var prix := prix_de(quoi)
	_payer(prix)
	b.file.append({"quoi": quoi, "t": 0.0, "paye": prix.duplicate()})
	return true


func annuler(b: Dictionary, i: int) -> void:
	if i < 0 or i >= b.file.size():
		return
	_payer(b.file[i].paye, 1)
	b.file.remove_at(i)


func logements() -> int:
	var n := 0
	for b in batiments.values():
		if b.fini:
			n += int(infos(b).loge)
	return n


## Nourriture que le camp sait garder.
func plafond() -> int:
	return Age.RESERVE_NOURRITURE * (2 if not finis("grenier").is_empty() else 1)


# --- Ce que changent les évolutions ------------------------------------------------------------

func capacite(genre: String) -> int:
	var c := 10.0
	match genre:
		"arbre", "pierre": c *= (1.5 if sait("A1") else 1.0) * (2.0 if sait("A4") else 1.0)
		"viande", "poisson", "baies", "lait": c *= 2.0 if sait("A2") else 1.0
		"grain": c *= 2.0 if sait("A4") else 1.0
	return int(c)


## Unités récoltées par seconde et par personne.
func cadence(genre: String) -> float:
	var c := 1.5 if sait("A1") else 1.0
	if genre == "baies" and sait("C1"):
		c *= 1.25
	if genre == "grain" and sait("E3"):   # une personne fait le travail de deux
		c *= 2.0
	return c


func portee() -> float:
	return 10.0 * (2.0 if sait("F1") else 1.0)


## Secondes entre deux tirs.
func tir_s() -> float:
	return 1.7 / (1.5 if sait("F2") else 1.0)


func chance_capture() -> float:
	return Age.CAPTURE * (1.5 if sait("B1") else 1.0)


## Personnes utiles dans une parcelle.
func par_parcelle() -> int:
	return 1 if sait("E3") else 2


func par_eleveur() -> int:
	return Age.PAR_ELEVEUR * (2 if sait("D1") else 1)


# --- Se placer, rapporter --------------------------------------------------------------------

## Où rapporter ce genre de charge depuis p : [bâtiment, point]. La grande tente reçoit tout.
func depot(p: Vector2, genre: String, voulu := -1) -> Array:
	var mieux: Dictionary = batiments[0]
	var dmin := INF
	for b in batiments.values():
		if not b.fini or not genre in infos(b).depots:
			continue
		var d := p.distance_to(centre(b)) - rayon_depot(b)
		if b.n == voulu:
			d = -INF
		if d < dmin and monde.zone(p) == monde.zone(monde.autour(centre(b), rayon_depot(b), p)):
			dmin = d
			mieux = b
	return [mieux, monde.autour(centre(mieux), rayon_depot(mieux), p)]


func centre(b: Dictionary) -> Vector2:
	return b.pos + Monde.TENTE if b.type == "tente" else b.pos


func rayon_depot(b: Dictionary) -> float:
	return Monde.DEPOT_R if b.type == "tente" else float(infos(b).barre) + 1.0


## Où se tenir pour bâtir ou soigner les bêtes : autour ; pour cultiver : dans le champ.
func place(b: Dictionary, de: Vector2, pris: Array, z: int, dedans := false) -> Vector2:
	var mieux := Vector2.INF
	var dmin := INF
	var info := infos(b)
	if dedans:
		for k in 16:
			@warning_ignore("integer_division")
			var q: Vector2 = b.pos + Vector2(k % 4 - 1.5, k / 4 - 1.5) * 2.3
			var d := q.distance_to(de)
			# Un coin de champ différent à chaque fois : pas trop près de là où l'on était.
			d += 6.0 if d < 2.0 else 0.0
			if d < dmin and not pris.any(func(o): return o.distance_to(q) < 2.0):
				dmin = d
				mieux = q
		return mieux
	var r: float = info.barre + 0.9 if info.barre > 0.0 else maxf(info.demi * 0.75, 0.9)
	var a0 := (de - centre(b)).angle()
	for k in 20:
		var q := centre(b) + Vector2.from_angle(a0 + TAU * k / 20.0) * r
		var d := q.distance_to(de)
		if d >= dmin or not monde.terre_ferme(q) or pris.any(func(o): return o.distance_to(q) < 0.85) or monde.maille_libre(q, 1, z).x < 0:
			continue
		dmin = d
		mieux = q
	return mieux


# --- Le temps passe ----------------------------------------------------------------------------

func avancer(dt: float) -> void:
	for b in batiments.values():
		if not b.fini:
			continue
		if not b.file.is_empty():
			_avancer_file(b, dt)
		match b.type:
			"parcelles": _pousser(b, dt)
			"ferme": _elever(b, dt)
			"enclos": _apprivoiser(b, dt)
			"piege": _guetter(b)


## Ce que la première de la file attend pour avancer ; vide si rien ne l'arrête.
func attend(b: Dictionary) -> String:
	if b.file.is_empty():
		return ""
	if b.file[0].quoi == "personne" and gens.gens.size() >= logements():
		return "une place libre"   # l'abri a été démoli
	return attend_passage() if b.file[0].quoi == Age2.PASSAGE else ""


func _avancer_file(b: Dictionary, dt: float) -> void:
	var e: Dictionary = b.file[0]
	if attend(b) != "":
		return
	e.t += dt
	if e.t < duree(e.quoi):
		return
	b.file.pop_front()
	if e.quoi == "personne":
		var p = gens.accueillir(b)
		_dire("arrivee", {"p": p, "b": b})
		return
	if e.quoi == Age2.PASSAGE:
		_passer()
		return
	acquis[e.quoi] = true
	_dire("acquis", {"code": e.quoi, "b": b})


## Bêtes d'un enclos ou d'une ferme.
func betes(b: Dictionary) -> Array:
	return monde.animaux.filter(func(a): return a.lieu == b.n and not a.mort)


static func adulte(a: Dictionary) -> bool:
	return a.age < 0.0 or a.age >= Age.GRANDIR_S


static func privee(a: Dictionary) -> bool:
	return a.dom >= Age.APPRIVOISER_S


func _apprivoiser(b: Dictionary, dt: float) -> void:
	for a in betes(b):
		if not privee(a):
			a.dom += dt * (2.0 if sait("B3") else 1.0)
			if privee(a):
				_dire("apprivoisee", {"a": a, "b": b})
		else:   # une ferme a de la place : elle y va
			for f in finis("ferme"):
				if betes(f).size() < Age.FERME_PLACES:
					_loger_bete(a, f)
					break


func _place_libre(a: Dictionary) -> Dictionary:
	for t in (["ferme", "enclos"] if privee(a) else ["enclos"]):
		for f in finis(t):
			if batiments.has(f.n) and betes(f).size() < (Age.FERME_PLACES if t == "ferme" else Age.ENCLOS_PLACES):
				return f
	return {}


## Enclos ouvert le plus proche de p ; vide s'il n'y a pas de place. Compte aussi les bêtes en route.
func enclos_libre(p: Vector2) -> Dictionary:
	var mieux := {}
	for e in finis("enclos"):
		var n: int = betes(e).size() + monde.animaux.filter(func(a): return a.mene > 0 and gens.but_de(a.mene) == e.n).size()
		if n < Age.ENCLOS_PLACES and (mieux.is_empty() or e.pos.distance_to(p) < mieux.pos.distance_to(p)):
			mieux = e
	return mieux


## La bête va vivre dans ce bâtiment (vide : elle redevient sauvage).
func _loger_bete(a: Dictionary, b: Dictionary) -> void:
	a.mene = 0
	a.piege = 0
	a.vitesse = 0.0
	a.but = a.pos
	if b.is_empty():
		a.lieu = 0
		a.rayon = 9.0
		a.foyer = monde.point_libre(a.pos)
		a.trajet = PackedVector2Array([a.foyer])
		return
	parquer(a, b)


## Dans ce bâtiment, ou en route vers lui.
func parquer(a: Dictionary, b: Dictionary, chez := b) -> void:
	a.lieu = chez.n
	a.foyer = b.pos
	a.rayon = maxf(float(infos(b).barre) - 1.5, 5.0 if b.type == "prairie" else 1.0)
	var q: Vector2 = a.foyer + Vector2.from_angle(monde.alea.randf() * TAU) * a.rayon * sqrt(monde.alea.randf())
	a.trajet = monde.chemin(a.pos, q) if a.pos.distance_to(b.pos) > a.rayon + 1.0 else PackedVector2Array([q])
	if a.trajet.is_empty():
		a.trajet = PackedVector2Array([q])


func entrer(a: Dictionary, b: Dictionary) -> void:
	_loger_bete(a, b)
	_dire("enclos", {"a": a, "b": b})


func prairie_de(f: Dictionary) -> Dictionary:
	for p in finis("prairie"):
		if p.ferme == f.n:
			return p
	return {}


## Ce que donne la ferme par minute avec ces éleveurs : [produit, dont fourrage].
func rendement_ferme(f: Dictionary, eleveurs: int) -> Array:
	var n: int = mini(betes(f).filter(adulte).size(), eleveurs * par_eleveur())
	var fourrage := 0.0 if not prairie_de(f).is_empty() else Age.FOURRAGE_MIN * (0.5 if sait("D2") else 1.0)
	return [n * Age.LAIT_MIN * (Age2.ELEVAGE if sait("2A2") else 1.0), n * fourrage]


func _elever(b: Dictionary, dt: float) -> void:
	var l := betes(b)
	var r := rendement_ferme(b, gens.occupes(b.n, "elever"))
	b.reserve = minf(Age.RESERVE_FERME, b.reserve + (r[0] - r[1]) * dt / 60.0)
	for a in l:
		if a.age >= 0.0 and a.age < Age.GRANDIR_S:
			a.age += dt
	@warning_ignore("integer_division")
	var couples := l.filter(adulte).size() / 2
	if couples > 0 and l.size() < Age.FERME_PLACES:
		b.naissance += dt * couples * (2.0 if sait("D3") else 1.0) / Age.NAISSANCE_S
		if b.naissance >= 1.0:
			b.naissance -= 1.0
			var mere: Dictionary = l.filter(adulte)[0]
			var a := monde.ajouter_bete("chevre", mere.pos, monde.alea.randf() < 0.3, mere.troupeau)
			a.age = 0.0
			a.dom = Age.APPRIVOISER_S
			a.lieu = b.n
			a.foyer = b.pos
			a.rayon = mere.rayon
			_dire("naissance", {"a": a, "b": b})
	# Avec une prairie, les bêtes vont et viennent entre l'herbe et la ferme.
	var pre := prairie_de(b)
	if not pre.is_empty():
		for a in l:
			if a.vitesse == 0.0 and a.trajet.is_empty() and monde.alea.randf() < dt / 45.0:
				parquer(a, pre if a.foyer == b.pos else b, b)


# --- Parcelles ---------------------------------------------------------------------------------

func recolte(b: Dictionary) -> float:
	return Age.RECOLTE * (1.0 if b.fertile else Age.TERRE_PAUVRE) * (1.25 if sait("C2") else 1.0) * (1.25 if sait("E1") else 1.0) * (Age2.CHAMP if sait("2A1") else 1.0)


## Travail d'une personne dans le champ à préparer.
func preparer(b: Dictionary, dt: float) -> void:
	if b.phase != "preparer":
		return
	b.travail += dt * (2.0 if sait("C3") else 1.0) / (Age.PREPARER_S * par_parcelle())
	if b.travail >= 1.0:
		b.travail = 0.0
		b.phase = "pousse"


func _pousser(b: Dictionary, dt: float) -> void:
	if b.phase != "pousse":
		return
	b.travail += dt * (2.0 if sait("E2") else 1.0) / Age.POUSSE_S
	if b.travail >= 1.0:
		b.travail = 0.0
		b.phase = "mure"
		b.plein = roundf(recolte(b))
		b.grain = b.plein


## Prend une unité de grain ou de lait ; faux s'il n'y en a pas.
func prendre(b: Dictionary) -> bool:
	if b.type == "ferme":
		if b.reserve < 1.0:
			return false
		b.reserve -= 1.0
		return true
	if b.type != "parcelles" or b.phase != "mure" or b.grain < 1.0:
		return false
	b.grain -= 1.0
	if b.grain < 1.0:
		b.grain = 0.0
		b.phase = "preparer"
		_dire("moisson", {"b": b})
	return true


# --- Pièges --------------------------------------------------------------------------------------

func _guetter(b: Dictionary) -> void:
	for a in monde.animaux:
		if a.piege == b.n:
			return
	for a in monde.animaux:
		if a.espece == "chevre" and Monde.sauvage(a) and a.piege == 0 and a.pos.distance_to(b.pos) < Age.PIEGE_R:
			a.piege = b.n
			a.vitesse = 0.0
			a.fuite = 0.0
			a.pos = b.pos
			a.but = b.pos
			_dire("piege", {"a": a, "b": b})
			return


# --- Passage à l'Âge II ----------------------------------------------------------------------------

## Conditions du passage : [texte, remplie]. Les trois premières sont obligatoires ; une voie suffit.
func conditions() -> Array:
	var agricole := not finis("parcelles").is_empty() and sait("C3")
	var pastorale := not finis("ferme").is_empty()
	return [["Un garde-manger en service", not finis("garde_manger").is_empty()],
		["Une habitation construite, abri ou hutte", not (finis("abri") + finis("hutte")).is_empty()],
		["Assez de logements pour tous", gens.gens.size() <= logements()],
		["Voie agricole : parcelles et outils agricoles primitifs", agricole],
		["Voie pastorale : ferme d'élevage en service", pastorale]]


func pret_pour_l_age_ii() -> bool:
	return attend_passage() == ""


## La première condition qui manque au passage, en clair ; vide si tout est rempli.
func attend_passage() -> String:
	var c := conditions()
	for i in 3:
		if not c[i][1]:
			return str(c[i][0]).left(1).to_lower() + str(c[i][0]).substr(1)
	return "" if c[3][1] or c[4][1] else "une voie, les champs ou l'élevage"


## Des générations ont passé : la voie suivie donne son évolution de l'Âge II, les bâtiments changent
## de forme sur place, chaque personne laisse la suite à quelqu'un de sa famille.
func _passer() -> void:
	var c := conditions()
	age = 2
	for i in 2:
		if c[3 + i][1]:
			acquis[["2A1", "2A2"][i]] = true
	_former()
	gens.generations()
	_dire("passage", {})


# --- Sauvegarde ------------------------------------------------------------------------------------

func ecrire() -> Dictionary:
	var l := []
	for b in batiments.values():
		var d: Dictionary = b.duplicate(true)
		d.pos = [b.pos.x, b.pos.y]
		if d.ralliement.has("pos"):
			d.ralliement.pos = [b.ralliement.pos.x, b.ralliement.pos.y]
		l.append(d)
	return {"age": age, "acquis": acquis.keys(), "batiments": l}


## Relit les bâtiments ; pose leurs obstacles. À appeler après monde.poser_grille et avant les chemins.
func lire(d: Dictionary) -> void:
	age = int(d.get("age", 1))
	for c in d.acquis:
		acquis[str(c)] = true
	_former()
	batiments = {}
	for e in d.batiments:
		var b := _neuf(int(e.n), str(e.type), Vector2(e.pos[0], e.pos[1]), float(e.tour))
		for k in e:
			if k in ["n", "type", "pos", "tour"]:
				continue
			b[k] = int(e[k]) if k == "ferme" else e[k]
		if b.ralliement.has("pos"):
			b.ralliement.pos = Vector2(b.ralliement.pos[0], b.ralliement.pos[1])
			for k in ["g", "a", "b"]:
				if b.ralliement.has(k):
					b.ralliement[k] = int(b.ralliement[k])
		batiments[b.n] = b
		_suivant = maxi(_suivant, b.n + 1)
		if b.n > 0 and infos(b).barre > 0.0:
			monde.bloquer(b.pos, infos(b).barre, 1)
