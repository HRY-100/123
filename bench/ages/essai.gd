extends RefCounted
## L'environnement de test : une ville prête à chaque âge, à part des vraies parties, et de quoi aller vite.
## Rien n'est imité : les bâtiments, les zones, les habitants et les passages d'âge suivent les règles du jeu ;
## seuls le prix et l'attente disparaissent. Les essais automatiques bâtissent leurs villes avec les mêmes
## fonctions. Sans affichage : le panneau est essai_panneau.gd, le choix à l'accueil ui/essais.gd.

const Fichier := preload("res://bench/ages/sauvegarde.gd")
const Monde := preload("res://bench/ages/monde.gd")
const Age := preload("res://bench/ages/age1.gd")
const Age2 := preload("res://bench/ages/age2.gd")
const Age3 := preload("res://bench/ages/age3.gd")
const Age4 := preload("res://bench/ages/age4.gd")
const Age5 := preload("res://bench/ages/age5.gd")
const Age6 := preload("res://bench/ages/age6.gd")
const Age7 := preload("res://bench/ages/age7.gd")

const DOSSIER := "user://essais/"
const GRAINE := 4242                    # la même carte à chaque fois : deux essais se comparent
const SITUATIONS := [["debut", "Début de l'âge", "L'âge vient de s'ouvrir."],
	["ville", "Ville complète", "Toutes les évolutions, tous les bâtiments, des habitants."],
	["veille", "Prêt à passer", "La ville complète, et tout ce que demande l'âge suivant."]]
const VITESSES := [1.0, 2.0, 4.0, 10.0, 20.0, 40.0]
# Réglages proposés [PI]
const PEUPLE := [12, 20, 28, 40, 40, 40, 40]      # personnes que l'on dirige dans une ville complète, par âge
const SOLDATS := 6
const LOTS := {"agricole": 8, "residentielle": 8, "commerciale": 5, "industrielle": 4, "bureaux": 4}   # parcelles de chaque rue
const COTE := 34.0                      # m, du milieu de la rue au bord de la zone
const REMPART := 12                     # longueurs
const MINEURS := 8                      # la mine est loin des maisons : on y envoie une équipe
const RESERVE := 9000                   # de chaque ressource
const PART_IMAGE := 0.025               # s de calcul par image, au plus, en temps accéléré : l'écran répond toujours
const RAID_J := 3.0                     # jours avant le premier raid : le temps de regarder

static var fichier := DOSSIER + "ville.json"
static var rapport := DOSSIER + "rapport.txt"
static var oreille: Oreille             # les erreurs du jeu, depuis l'ouverture
static var avant := {}                  # ce que la ville contenait avant « Rouvrir »

var camp
var v                                   # village.gd
var gens
var monde
var age := 1
var situation := "debut"
var batir_vite := false                 # tout chantier se finit tout de suite
var chercher_vite := false              # toute recherche aussi
var sans_fin := false                   # la réserve reste pleine
var a_courir := 0.0                     # secondes de jeu à passer le plus vite possible
var axe := Vector2.ZERO                 # de la dernière rue
var manques: Array[String] = []         # ce que la préparation n'a pas pu poser
var resultats := []                     # derniers contrôles : [nom, réussi, détail]
var reouverture := []                   # après « Rouvrir » : ce contrôle-là, fait avant que le temps ne reprenne


## Une erreur de script n'arrête pas le jeu : sans cela, elle passerait inaperçue.
class Oreille extends Logger:
	const MAX := 60
	var erreurs: Array[String] = []
	var _verrou := Mutex.new()

	func _log_error(_fonction: String, ou: String, ligne: int, code: String, texte: String, _editeur: bool, genre: int, _piles: Array[ScriptBacktrace]) -> void:
		if genre != ERROR_TYPE_SCRIPT:
			return
		_verrou.lock()
		var t := "%s:%d %s %s" % [ou.get_file(), ligne, code, texte]
		if not t in erreurs and erreurs.size() < MAX:
			erreurs.append(t)
		_verrou.unlock()


func _init(c) -> void:
	camp = c
	v = c.village
	gens = c.gens
	monde = c.monde


static func ecouter() -> void:
	if oreille == null:
		oreille = Oreille.new()
		OS.add_logger(oreille)


static func ne_plus_ecouter() -> void:
	if oreille != null:
		OS.remove_logger(oreille)
		oreille = null


static func nom_de(s: String) -> String:
	for x in SITUATIONS:
		if x[0] == s:
			return x[1]
	return s


# --- Bâtir une ville ------------------------------------------------------------------------------------------

## Mène le camp jusqu'à cet âge, dans cette situation. À appeler une fois le monde posé, avant de dessiner.
func monter() -> void:
	avant = {}
	camp.combat.dans = 1e9              # pas de raid pendant que l'on bâtit
	while v.age < age:
		completer()
		remplir()
		v._passer()
	if situation != "debut":
		completer()
	if situation == "veille":
		remplir()
	if age > 1 or situation != "debut":
		remplir_la_reserve()
	camp.combat.dans = RAID_J * Age.JOUR


## Tout ce que cet âge permet : ses évolutions, ses zones et leurs habitants, chacun de ses bâtiments.
func completer() -> void:
	manques = []
	if not v.monte():
		_dresser()
	apprendre(v.evos().keys())
	for type in v.zones.types() if v.age >= 3 else []:   # les zones d'abord : il leur faut de la place
		if v.zones.libres(type).is_empty() and v.zones.vides(type).is_empty():
			peupler_zone(type)
	var l: Array = v.types().filter(func(t): return not t in ["tente", "palissade", "piege"])
	for _tour in 2:                     # une prairie attend sa ferme, un enclos ses savoirs
		for type in l.filter(func(t): return v.actifs(t).is_empty()):
			if Age6.EXTRAIT.has(type):
				_creuser(type)
			else:
				poser(type, _ou(type))
			v.vapeur.ouverte = v.vapeur.ouverte or not v.actifs("mine").is_empty()   # la centrale l'attend
	for type in l.filter(func(t): return v.actifs(t).is_empty()):
		manques.append(str(v.forme(type).nom))
	while v.age == 2 and v.actifs("parcelles").size() < Age3.CHAMPS and not poser("parcelles", _ou("parcelles")).is_empty():
		pass
	if v.age >= 3 and v.finis("palissade").size() < REMPART and remparer(REMPART).is_empty():
		manques.append(str(v.forme("palissade").nom))
	var faut: int = PEUPLE[mini(v.age, PEUPLE.size()) - 1]
	loger_tous(faut)
	peuple(faut)
	if v.age >= 3:
		for b in v.actifs("bourg"):
			b.habitants = float(Age3.DOMAINE)
		armer()
	if v.age >= 6:
		_rouler()
	occuper()


## Sur le premier gisement où une route peut mener ; s'il n'y en a pas, un contrat et un dépôt en ville.
func _creuser(type: String) -> void:
	var res: String = Age6.EXTRAIT[type][0]
	var l: Array = v.royaume.gisements(res).duplicate()
	l.sort_custom(func(a, b): return a.distance_squared_to(monde.site) < b.distance_squared_to(monde.site))
	for q in l:
		if not poser(type, q, 0.0).is_empty():
			return
	if v.contrats.signe(res) or v.contrats.signer(res):
		poser(type, monde.site)


## Un camion et un train, vers la ville la plus proche.
func _rouler() -> void:
	v._former()
	for x in [["usine_mecanique", "camion"], ["gare", "train"]]:
		for b in v.actifs(x[0]).slice(0, 1):
			if v.cite.convois_de(b.n, x[1]).is_empty():
				v.cite.atteler(b, Age3.VOISINES.keys()[0], false, x[1])


## Ce que demande l'âge suivant, et que la ville complète n'a pas encore. Rend ce qui manque ; vide si tout y est.
func remplir() -> String:
	remplir_la_reserve()
	if v.age == 3:
		while v.actifs("bourg").size() < Age4.VILLAGES:
			var b := poser("bourg", monde.site, Age3.BOURG_LOIN)
			if b.is_empty():
				break
			b.habitants = float(Age3.DOMAINE)
	if v.age == 4:                      # un commerce qui rapporte : on vend au marché, comme le ferait le joueur
		for _lot in 10:
			if v.commerce.benefice() > 0 or v.actifs("halle").is_empty() or not v.cite.echanger(v.actifs("halle")[0], "bois", false):
				break
	if v.age == 5:                      # du charbon, un galion au loin, trois jours de tissus
		if not v.contrats.assure("charbon"):
			v.contrats.signer("charbon")
		var ports: Array = v.actifs("chantier_naval")
		if not ports.is_empty() and v.cite.flotte(ports[0].n, "galion").is_empty() and v.sait("5B2"):
			if v.royaume.regions.is_empty():
				v.royaume.decouvrir(Age5.LOINTAINES.keys()[0])
			v.cite.atteler(ports[0], v.royaume.regions[0], true, "galion")
		v.industrie.tissus = [Age6.TISSUS, Age6.TISSUS, Age6.TISSUS, 0]
	if v.age == 6:                      # de l'acier et du pétrole, trois jours de suite
		v.vapeur.tenu = Age7.STOCK_J * Age.JOUR
	return v.attend_passage()


## La grande tente, bâtie d'un coup là où l'on arrive.
func _dresser() -> void:
	remplir_la_reserve()
	var b: Dictionary = v.batiments[0] if v.batiments.has(0) else v.fonder("tente", endroit("tente", monde.site))
	if not b.is_empty():
		v.charrette.pos = b.pos
		v.batir(b, 1, 10000.0)


## Comme une recherche qui se termine.
func apprendre(codes: Array) -> void:
	for code in codes:
		if not v.sait(code):
			v._aboutir(v.batiments[0], code)


func remplir_la_reserve(n := RESERVE) -> void:
	for r in gens.stock:
		if r != "charbon" or not v.sait("6A1"):   # il est alors avec le bois : un seul compteur
			gens.stock[r] = maxi(gens.stock[r], n)


func _ou(type: String) -> Vector2:
	if type == "parcelles" and not monde.fertiles.is_empty():
		return monde.fertiles[v.actifs("parcelles").size() % monde.fertiles.size()].pos
	if type == "prairie" and not v.actifs("ferme").is_empty():
		return v.actifs("ferme")[0].pos
	return monde.site


## Endroit libre pour ce bâtiment, au plus près de là ; jamais dans une zone, dont il prendrait les parcelles.
func endroit(type: String, pres: Vector2, mini_ := 0.0, loin := 80.0) -> Vector2:
	for r in range(0, int(loin), 2):
		for k in 24:
			var q: Vector2 = v.caler(pres + Vector2.from_angle(TAU * k / 24.0) * (mini_ + r), type)
			if v.zones.en(q) == "" and v.refus(type, q) == "":
				return q
	return Vector2.INF


## Ce bâtiment, relié et terminé, sans rien prendre à la réserve ; vide s'il n'a pas pu l'être.
func poser(type: String, pres: Vector2, mini_ := 14.0) -> Dictionary:
	if v.verrou(type) != "":
		return {}
	var garde: Dictionary = gens.stock.duplicate()
	remplir_la_reserve(100000)
	var q := endroit(type, pres, mini_, 230.0 if type in v.AU_BORD or type == "chantier_naval" else 110.0)
	var b: Dictionary = v.fonder(type, q) if q != Vector2.INF else {}
	gens.stock.merge(garde, true)
	if b.is_empty():
		return b
	v.routes.desservir(b)
	v.batir(b, 1, 10000.0)
	if not v.en_service(b):             # aucune route ne peut y mener : ailleurs, au tour suivant
		v.retirer(b)
		return {}
	return b


## Des longueurs de rempart d'un seul tenant, terminées ; aucune si aucun terrain ne convient.
func remparer(n: int) -> Array:
	var garde: Dictionary = gens.stock.duplicate()
	remplir_la_reserve(100000)
	var l := []
	for i in 40:
		var q: Vector2 = monde.site + Vector2.from_angle(i * 0.8) * (40.0 + i)
		l = v.palisser(q, q + Vector2(2.0 * (n - 1), 0.0))
		if l.size() == n:
			break
		for b in l:
			v.retirer(b)
		l = []
	for b in l:
		v.batir(b, 1, 10000.0)
	gens.stock.merge(garde, true)
	return l


## Une longue rue depuis le centre, là où la zone aurait au moins ce nombre de parcelles à moins de r m. Rend son milieu.
func rue(type := "agricole", lots := 6, n := 40, r := 60.0) -> Vector2:
	var s: Vector2 = monde.site
	for k in 16:
		var u := Vector2.from_angle(TAU * k / 16.0)
		var l: Array = v.routes.trace(s + u * 14.0, s + u * (14.0 + n * 2.0))
		if l.size() < n - 6:
			continue
		var avant_: Dictionary = v.routes.mailles.duplicate()
		v.routes.poser(l)
		v.routes.poser(v.routes.trace(s + Vector2(0.0, 12.0), s + u * 14.0))
		var milieu := s + u * (14.0 + n)
		if v.zones.tiendraient(type, v.zones.rectangle(milieu - Vector2.ONE * r, milieu + Vector2.ONE * r)).size() >= lots:
			axe = u
			return milieu
		v.routes.effacer(v.routes.mailles.keys().filter(func(m): return not avant_.has(m)))
	return Vector2.INF


## Trace cette zone dans un carré, sans toucher à la réserve.
func peindre(type: String, q: Vector2, r: float) -> int:
	var garde: Dictionary = gens.stock.duplicate()
	remplir_la_reserve(100000)
	var n: int = v.zones.tracer(type, q - Vector2.ONE * r, q + Vector2.ONE * r)
	gens.stock.merge(garde, true)
	return n


## Une rue neuve, la zone des deux côtés, ses bâtiments sortis de terre et finis.
func peupler_zone(type: String) -> void:
	v.zones.ouvertes[type] = true
	for part in [1.0, 0.75, 0.5]:       # la place manque : une rue plus courte
		var lots := ceili(LOTS.get(type, 6) * part)
		var q := rue(type, lots, int(lerpf(20.0, 40.0, part)), COTE)
		if q != Vector2.INF:
			peindre(type, q, COTE)
			for _k in lots:
				v.zones._pousser(type)
			finir_les_chantiers()
			return
	manques.append(str(Age3.ZONES[type].nom))


func finir_les_chantiers() -> void:
	for b in v.batiments.values():
		if not b.fini and (b.n != 0 or v.charrette_a(b)):
			v.batir(b, 1, 10000.0)


## Assez de maisons pour tant de personnes, et pour ceux qui viendront.
func loger_tous(n: int) -> void:
	for _k in 20:
		if v.logements() >= n + 10:
			return
		var type: String = "maison" if v.age > 1 else "hutte"
		if poser(type, monde.site).is_empty():
			return


## Il y a au moins ce nombre de personnes à diriger, et quelqu'un dans chaque bâtiment de zone.
func peuple(n: int) -> void:
	for type in v.zones.types() if v.age >= 3 else []:
		for b in v.zones.vides(type).filter(func(x): return x.fini):
			var p = venir()
			p.pos = monde.point_libre(v.zones.porte(b))
			v.zones._emmenager(p, b)
	while v.a_loger() < n:
		venir()


## Une personne de plus, près du centre.
func venir(arme := ""):
	var p = gens._nouvelle()
	p.arme = arme
	p.vie = v.vie_max(p)
	var q: Vector2 = monde.point_libre(monde.site + Vector2.from_angle(p.n * 2.4) * (8.0 + 0.3 * (p.n % 40)))
	p.pos = q if q != Vector2.INF else monde.site + Vector2(0.0, 9.0)
	return p


## Quelques soldats de chaque sorte que l'âge sait former à la main.
func armer(n := SOLDATS) -> void:
	var sortes := Age2.COMBATTANTS.keys().filter(func(a): return a != "reserviste" and not a in Age4.SIEGE and (Age2.COMBATTANTS[a].demande == "" or v.sait(Age2.COMBATTANTS[a].demande)))
	sortes = sortes.slice(-3)           # les derniers venus
	for i in n - gens.combattants().size() if not sortes.is_empty() else 0:
		venir(sortes[i % sortes.size()])


## Un ouvrage à une personne sur deux : la ville vit, et il en reste à diriger.
func occuper() -> void:
	var libres: Array = gens.gens.filter(func(p): return p.arme == "" and p.equipe == "" and p.habitant == 0 and p.etat == "repos" and p.ordre.is_empty())
	for b in v.actifs("mine").filter(func(m): return v.vapeur.creuse(m)).slice(0, 1):
		gens.employer(libres.slice(0, MINEURS), b)
		libres = libres.slice(MINEURS)
	for i in range(0, libres.size(), 2):
		var genre: String = ["arbre", "pierre", "baies"][(i >> 1) % 3]
		var mieux := {}
		for g in monde.gisements.values():
			if g.genre == genre and (mieux.is_empty() or g.pos.distance_squared_to(monde.site) < mieux.pos.distance_squared_to(monde.site)):
				mieux = g
		if not mieux.is_empty():
			gens.recolter([libres[i]], mieux)


# --- Aller vite ------------------------------------------------------------------------------------------------

## Fait passer t secondes de jeu sans retenir l'image : ce qui n'a pas pu l'être est perdu. Rend ce qui est passé.
func courir(t: float) -> float:
	var debut := Time.get_ticks_usec()
	var fait := 0.0
	if a_courir > 0.0:
		t = minf(a_courir, Age.JOUR * 0.5)   # jamais un jour entier par image : chacun se compte
	while fait < t - 0.0001 and (fait == 0.0 or (Time.get_ticks_usec() - debut) * 1e-6 < PART_IMAGE):
		var p := minf(camp.PAS_MAX, t - fait)
		camp._time += p
		camp.avancer(p)
		suivre()
		fait += p
	a_courir = a_courir - fait if a_courir - fait > 0.01 else 0.0   # un reste infime ne passerait jamais
	return fait


## Après chaque pas : ce qui se finit tout de suite.
func suivre() -> void:
	if batir_vite:
		finir_les_chantiers()
	if chercher_vite:
		for b in v.batiments.values():
			for e in b.file:
				e.t = maxf(e.t, v.duree_de(e))
	if sans_fin:
		remplir_la_reserve()


func passer_des_jours(n: float) -> void:
	a_courir += n * Age.JOUR


# --- Provoquer -------------------------------------------------------------------------------------------------

## Ce que l'on peut provoquer à cet âge : [code, nom, icône, ce qui l'empêche en ce moment].
func evenements() -> Array:
	var l := []
	var raid: String = "Un raid est déjà là" if camp.combat.en_cours() else ("" if v.age >= 2 else "Dès l'Âge II")
	l.append(["raid", "Raid", "lance", raid])
	if v.age >= 3:
		l.append(["grand_raid", "Grand raid", "bouclier", raid])
	if v.age == 3:
		for q in Age4.CRISES:
			l.append(["crise>" + q, "Crise : " + str(Age4.CRISES[q].nom).to_lower(), Age4.CRISES[q].icone,
				"Une crise est déjà là" if v.crise.en_cours() else ("" if q in v.crise.possibles() else "Le repaire des pillards est détruit")])
	if v.age >= 4:
		var halle: String = "Il faut %s en service" % v.la_halle() if v.actifs("halle").is_empty() else ""
		l.append(["foire", "Foire", "bien", "Une foire est déjà ouverte" if v.commerce.foire > 0.0 else halle])
		l.append(["marchand", "Commande d'un marchand", "echange", halle])
	if v.age >= 5:
		l.append(["convoi", "Convoi d'un contrat", "charbon", "Il faut %s en service" % v.la_halle() if v.actifs("halle").is_empty() else ""])
		l.append(["region", "Région découverte", "boussole", "Toutes les régions sont connues" if v.royaume.regions.size() >= Age5.LOINTAINES.size() else ""])
		l.append(["grande", "Grande commande", "commande", "En cours" if v.industrie.grande > 0.0 else ("" if not v.industrie.monument().is_empty() else "Il faut l'usine sidérurgique en service" if v.forme("echoppe").has("demande2") else "Il faut la Manufacture royale en service")])
		l.append(["paysan", "Un paysan change de zone", "fabrique", "" if _place_en_zone() else v.zones.retient(false)])
	for genre in Age6.INCIDENTS if v.age >= 6 else {}:
		l.append(["incident>" + genre, str(Age6.INCIDENTS[genre].nom), Age6.INCIDENTS[genre].icone, "" if not v.equipes.ou(genre).is_empty() else "Aucun bâtiment où cela puisse arriver"])
	l.append(["famille", "5 personnes de plus", "groupe", ""])
	l.append(["soldats", "6 soldats de plus", "epee", "" if v.age >= 2 else "Dès l'Âge II"])
	return l


## Il ne manque au paysan qu'un bâtiment vide : on peut en trouver un.
func _place_en_zone() -> bool:
	var z = camp.village.zones
	return z.retient(false).begins_with("Aucun bâtiment vide") and not (z.libres(z.recente()).is_empty() and z._habites(z.recente()).is_empty())


## Il sort de terre tout de suite, s'il reste une parcelle ; sinon, une famille laisse le sien.
func _faire_de_la_place() -> void:
	var z = camp.village.zones
	var type: String = z.recente()
	if z.libres(type).is_empty():
		var b: Dictionary = z._habites(type)[0]
		z.deloger(b)
		b.merge({"habitant": 0, "membres": 0.0}, true)
		z.perimer()
		return
	z._pousser(type)
	for b in z.vides(type):
		camp.village.batir(b, 1, 1.0e6)


## Provoque cet événement tout de suite ; rend faux si le jeu ne le permet pas en ce moment.
func provoquer(quoi: String) -> bool:
	if not evenements().any(func(e): return e[0] == quoi and e[3] == ""):
		return false
	match quoi:
		"raid": return camp.combat.attaquer()
		"grand_raid": return camp.combat.attaquer(Age4.PILLARDS)
		"foire": v.commerce.ouvrir_foire()
		"grande": v.industrie.ouvrir()
		"convoi": v.contrats.presser()
		"marchand":
			var n: int = v.commerce.visiteurs.size()
			v.commerce._inviter()
			return v.commerce.visiteurs.size() > n
		"paysan":
			if _place_en_zone():
				_faire_de_la_place()
			return v.zones.liberer(false)
		"region": v.royaume.decouvrir(Age5.LOINTAINES.keys().filter(func(r): return not r in v.royaume.regions)[0])
		"famille":
			for _k in 5:
				venir()
		"soldats": armer(gens.combattants().size() + SOLDATS)
		_:
			var genre := quoi.get_slice(">", 1)
			if quoi.begins_with("incident>"):
				v.equipes.arriver(genre, v.equipes.ou(genre)[v.equipes.alea.randi() % v.equipes.ou(genre).size()])
			else:
				v.crise.commencer(genre)
	return true


func dernier_age() -> bool:
	return v.age >= Fichier.AGES


## Passe à l'âge suivant sans attendre la recherche ; l'écran du passage se joue comme d'habitude.
func passer() -> bool:
	if dernier_age() or camp.passage != null or camp._a_passer:
		return false
	for b in v.batiments.values():      # la recherche en cours n'a plus lieu d'être
		b.file = b.file.filter(func(e): return e.quoi != Age2.PASSAGE)
	v.crise.genre = ""
	v._passer()
	return true


# --- Contrôler -------------------------------------------------------------------------------------------------

## Regarde si la ville tient debout. Rend [nom, réussi, détail] pour chaque contrôle.
func controler() -> Array:
	var o := []
	var dire := func(nom: String, faux: Array, bien := "") -> void:
		o.append([nom, faux.is_empty(), bien if faux.is_empty() else "%d : %s" % [faux.size(), ", ".join(faux.slice(0, 4))]])
	var bats: Array = v.batiments.values()
	var qui := func(p) -> String: return "%s (%d, %d)" % [p.nom, roundi(p.pos.x), roundi(p.pos.y)]
	var ou := func(b) -> String: return "%s (%d, %d)" % [str(v.infos(b).nom).to_lower(), roundi(b.pos.x), roundi(b.pos.y)]
	dire.call("Aucune erreur du jeu", oreille.erreurs if oreille != null else [])
	dire.call("Réserves jamais négatives", gens.stock.keys().filter(func(r): return gens.stock[r] < 0))
	dire.call("Chacun est sur la carte", gens.gens.filter(func(p): return not p.pos.is_finite() or absf(p.pos.x) > monde.cote * 0.5 or absf(p.pos.y) > monde.cote * 0.5).map(qui), "%d personnes" % gens.nombre())
	dire.call("Chacun a les pieds sur terre", gens.gens.filter(func(p): return p.bateau == 0 and p.pos.is_finite() and not monde.terre_ferme(p.pos) and not v.routes.mailles.has(monde.maille(p.pos))).map(qui))
	dire.call("Chaque habitant a sa maison", gens.gens.filter(func(p): return p.habitant > 0 and not Age3.LOGIS.has(v.batiments.get(p.habitant, {}).get("type", ""))).map(qui), "%d habitants installés" % gens.chez_eux())
	dire.call("Aucun bâtiment sur un autre", _chevauchements(bats).map(ou), "%d bâtiments" % bats.size())
	dire.call("Aucun bâtiment dans l'eau", bats.filter(func(b): return not b.type in v.AU_BORD and b.type != "chantier_naval" and not monde.terre_ferme(b.pos)).map(ou))
	dire.call("Chaque bâtiment est relié", bats.filter(func(b): return b.fini and b.type != "palissade" and b.type != "piege" and b.get("chez", 0) == 0 and not v.en_service(b)).map(ou))
	dire.call("La partie s'enregistre et se relit", _relire())
	if not reouverture.is_empty():
		o.append(reouverture)
	resultats = o
	return o


## La ville vient de se rouvrir : est-ce bien celle que l'on a quittée ? Une seule fois.
func comparer() -> void:
	if avant.is_empty():
		return
	var a := empreinte()
	var faux := a.keys().filter(func(k): return str(a[k]) != str(avant.get(k))).map(func(k): return "%s %s au lieu de %s" % [k, a[k], avant.get(k)])
	reouverture = ["Rien n'a changé en rouvrant", faux.is_empty(), ", ".join(faux)]
	resultats = [reouverture]
	avant = {}


## Bâtiments dont le terrain en touche un autre. Un rempart suit ses voisins ; un champ est à sa ferme.
func _chevauchements(bats: Array) -> Array:
	var a_qui := {}
	var faux := []
	for b in bats:
		if b.type in ["palissade", "piege"]:
			continue
		for m in v.routes.terrain(b):
			if a_qui.has(m) and not b in faux:
				faux.append(b)
			a_qui[m] = b.n
	return faux


func _relire() -> Array:
	var ou := DOSSIER + "controle.json"
	DirAccess.make_dir_recursive_absolute(DOSSIER)
	if not Fichier.ecrire(camp.etat(), ou):
		return ["le fichier ne s'écrit pas"]
	var d := Fichier.lire(ou)
	if d.is_empty():
		return ["le fichier ne se relit pas"]
	var o := []
	if (d.gens as Array).size() != gens.ecrire().gens.size():
		o.append("personnes")
	if (d.village.batiments as Array).size() != v.batiments.size():
		o.append("bâtiments")
	return o


## Ce qui doit se retrouver tel quel quand on rouvre la ville.
func empreinte() -> Dictionary:
	var types := {}
	for b in v.batiments.values():
		types[b.type] = types.get(b.type, 0) + 1
	return {"âge": v.age, "personnes": gens.nombre(), "habitants installés": gens.chez_eux(), "bâtiments": types, "évolutions": v.acquis.size(),
		"routes": v.routes.mailles.size(), "zones": v.zones.mailles.size(), "réserve": gens.stock.duplicate(), "contrats": v.contrats.signes.duplicate()}


## Ce qu'il faut pour comprendre un problème, à coller dans un message ; aucun nom, aucun chemin de l'ordinateur.
func ecrire_rapport(version := "") -> String:
	var l := ["Age Of Serenity, environnement de test" + ("" if version == "" else " (%s)" % version),
		"Âge %d, %s ; carte %d ; jour %d" % [v.age, nom_de(situation).to_lower(), camp._map_seed, camp.jour()],
		"%d personnes dont %d installées, %d bâtiments, %d mailles de zone" % [gens.nombre(), gens.chez_eux(), v.batiments.size(), v.zones.mailles.size()],
		"Image : %d par seconde, calcul %.1f ms, %d objets dessinés, %s, %s" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), str(DisplayServer.window_get_size()).replace(", ", " × ").trim_prefix("(").trim_suffix(")"), RenderingServer.get_video_adapter_name()],
		"Réserve : " + ", ".join(gens.stock.keys().map(func(r): return "%s %d" % [r, gens.stock[r]]))]
	if not manques.is_empty():
		l.append("Pas pu être bâti : " + ", ".join(manques))
	for r in resultats:
		l.append("%s  %s%s" % ["Oui" if r[1] else "NON", r[0], "" if r[2] == "" else " : " + str(r[2])])
	if oreille != null and not oreille.erreurs.is_empty():
		l.append("Erreurs :")
		l.append_array(oreille.erreurs)
	var t := "\n".join(l)
	DirAccess.make_dir_recursive_absolute(DOSSIER)
	var f := FileAccess.open(rapport, FileAccess.WRITE)
	if f != null:
		f.store_string(t)
	return t
