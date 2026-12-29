extends RefCounted
## Ordres du camp sur le Cadran. Les outils suivent le bord du disque ; « Bâtir » ouvre l'orbite des
## constructions pour les personnes choisies, un bâtiment choisi ouvre celle de ses recherches. Quand il y
## en a trop pour une orbite, elles se rangent en pages ; la dernière case montre la suivante.
## La touche B permet de prendre une case au clavier, à sa place dans la rangée.

const Kit := preload("res://bench/ui/kit.gd")
const Age := preload("res://bench/ages/age1.gd")
const Age2 := preload("res://bench/ages/age2.gd")
const Age3 := preload("res://bench/ages/age3.gd")
const Age4 := preload("res://bench/ages/age4.gd")
const Age5 := preload("res://bench/ages/age5.gd")
const Age6 := preload("res://bench/ages/age6.gd")
const Commerce := preload("res://bench/ages/commerce.gd")
const Gens := preload("res://bench/ages/gens.gd")
const Village := preload("res://bench/ages/village.gd")
const Vapeur := preload("res://bench/ages/vapeur.gd")
const Cite := preload("res://bench/ages/cite.gd")
const Commandes := preload("res://bench/ages/commandes.gd")
const Routes := preload("res://bench/ages/routes.gd")
const TOUCHES := [KEY_Q, KEY_W, KEY_E, KEY_R, KEY_T, KEY_Y, KEY_A, KEY_S, KEY_D, KEY_F, KEY_G, KEY_H]   # places sur le clavier
const TOURNER := -1                  # page de la case qui change de page : toutes
const PARTOUT := -2                  # une case de toutes les pages
const DEPART := -3                   # la grande tente : seule case tant qu'elle n'est pas debout
enum {CHOISIR, BATIR, ROUTE, RECHERCHER, RAPPORTER, ARRETER, DEMOLIR, FORMER, ZONER}
## Nom, icône, explication. Les deux derniers viennent avec l'Âge III.
const OUTILS := [["Choisir", "groupe", "Choisir des personnes ou un bâtiment sur la carte"], ["Bâtir", "batir", "Constructions (B)"],
	["Route", "road", "Tracer ou effacer une route (C) : un bâtiment ne sert que relié à %s"],
	["Rechercher", "bulb", "Recherches du bâtiment choisi, ou de %s"], ["Rapporter", "panier", "Rapporter au dépôt le plus proche (R)"],
	["S'arrêter", "stop", "Laisser l'ouvrage en cours (X)"], ["Démolir", "eraser", "Démolir le bâtiment choisi ; un chantier est rendu (Suppr)"],
	["Formation", "formation", "Ranger les combattants choisis"], ["Zones", "zone", "Tracer les zones où l'on s'installe (V)"]]
const SIGNES := {"nourriture": "viande", "bois": "bois", "pierre": "pierre", "or": "or", "poterie": "poterie", "tissu": "tissu", "bien": "bien", "livre": "livre", "charbon": "charbon", "petrole": "petrole"}

var camp
var hud
var cadran
var cases: Array = []                # celles que l'on voit : {bouton, nom, action, etat, aide, prix, code, page, lettre, bas, vu}
var _toutes: Array = []              # avec celles des autres pages
var _batir: Array = []               # les cases des constructions, faites une fois
var _voirie: Array = []              # tracer et effacer une route, de même
var _rangs: Array = []               # les formations, de même
var _zonage: Array = []              # les zones et le coup de main, de même
var _page := 0
var _recherches := false             # l'outil « Rechercher » : ouvrir à la page des recherches
var _feuille := ""                   # ce que l'orbite montre déjà
var _montre := ""
var _bati := false                   # l'orbite des constructions est demandée


## Le signe d'une ressource. Dès l'Âge V, celui du fer à la place de la pierre ; à l'Âge VI, l'acier et le charbon.
static func signe(r: String) -> String:
	if r == "pierre" and Village.fer:
		return "acier" if Village.acier else "fer"
	return "charbon" if r == "bois" and Village.charbon else SIGNES[r]


static func prix_texte(prix: Dictionary) -> String:
	return ", ".join(prix.keys().map(func(r): return "%s %s" % [Village.milliers(prix[r]), Village.nom_res(r, prix[r])]))


## Les nombres et leurs signes restent ensemble en fin de ligne.
static func lier(t: String) -> String:
	for s in [[" %", "\u00a0%"], [" ;", "\u00a0;"], [" :", "\u00a0:"], ["+ ", "+\u00a0"], ["× ", "×\u00a0"]]:
		t = t.replace(s[0], s[1])
	return RegEx.create_from_string("(\\d) (?=[a-z])|(min|que) (?=\\d)").sub(t, "$1$2\u00a0", true)


## « 1 min 30 »
static func duree_texte(s: float) -> String:
	var n := roundi(s)
	@warning_ignore("integer_division")
	return "%d s" % n if n < 60 else ("%d min" % (n / 60) if n % 60 == 0 else "%d min %02d" % [n / 60, n % 60])


func monter() -> void:
	var armee: bool = camp.village.age > 2
	for i in OUTILS.size() - 2 * int(not armee):
		var b := Kit.bouton(OUTILS[i][0], _outil.bind(i))
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		cadran.ajouter_outil(b, OUTILS[i][1])
	for t in [[BATIR, 58.0, 15.0], [ROUTE, 76.0, 14.0], [RECHERCHER, 76.0, 14.0]] + ([[FORMER, 76.0, 14.0], [ZONER, 76.0, 14.0]] if armee else []):
		var o: Control = cadran.ajouter_orbite(t[0])
		o.set_meta("haut", t[1])
		o.set_meta("police", t[2])
	var pages: Array = [[["", Age.MENU]], Age2.MENU, Age3.MENU, Age4.MENU, Age5.MENU, Age6.MENU][mini(camp.village.age, 6) - 1]
	for k in pages.size():
		for type in pages[k][1]:
			_case(BATIR, func(): return camp.village.forme(type).court, func(): camp.commandes.preparer(type), _etat_bat.bind(type), _aide_bat.bind(type), func(): return camp.village.prix_bat(type), "", k)
	if pages.size() > 1:
		_tourner(BATIR, pages.map(func(x): return x[0]))
	if camp.village.age == 1:
		_case(BATIR, func(): return camp.village.forme("tente").court, func(): camp.commandes.preparer("tente"), _etat_bat.bind("tente"), _aide_bat.bind("tente"), func(): return camp.village.prix_bat("tente"), "", DEPART)
	_batir = _toutes
	_toutes = []
	for g in [["route", "Tracer\nune route", "Appuyer, glisser, relâcher : la route contourne les arbres, l'eau et les bâtiments.\n%s Un bâtiment ne sert que si elle le relie %s.", "road"],
			["effacer", "Effacer\nune route", "Appuyer, glisser, relâcher : les routes sous le trait disparaissent.", "eraser"]]:
		_case(ROUTE, func(): return g[1], func(): camp.commandes.tracer_des_routes(true, g[0]), func(): return "choisi" if camp.commandes.pose == g[0] else "", func(): return g[2] % [_prix_route(), camp.village.a_la_maison()] if g[0] == "route" else g[2], func(): return {})
		_toutes[-1].signe = g[3]
	_voirie = _toutes
	_toutes = []
	for f in Age3.FORMATIONS if armee else {}:
		_case(FORMER, func(): return Age3.FORMATIONS[f].nom + "\n", func(): camp.gens.former(camp.commandes.choix, f), func(): return "choisi" if Gens.formation(camp.commandes.choix) == f else "", _aide_rangs.bind(f), func(): return {})
		_toutes[-1].signe = Age3.FORMATIONS[f].icone
	_rangs = _toutes
	_toutes = []
	for geste in Commandes.ZONAGE if armee else {}:
		var type: String = Commandes.ZONAGE[geste]
		if type != "" and not type in camp.village.zones.types():
			continue
		_case(ZONER, func(): return Age3.ZONES[type].court if type != "" else "Effacer\nune zone", func(): camp.commandes.tracer_des_routes(true, geste),
			func(): return "choisi" if camp.commandes.pose == geste else ("verrou" if type != "" and camp.village.zones.attend(type) != "" else ""), _aide_zone.bind(type), func(): return {})
		_toutes[-1].signe = Age3.ZONES[type].icone if type != "" else "eraser"
	if armee:
		_case(ZONER, func(): return "Coup\nde main", appeler, func(): return "pauvre" if camp.village.zones.refuse_aide() != "" else "", _aide_appel, func(): return {})
		_toutes[-1].signe = "groupe"
	_zonage = _toutes
	_toutes = []
	cadran.range_.connect(_ranger)


## Ce que coûte une route, avec ce que l'on sait.
func _prix_route() -> String:
	var pierre: int = camp.village.routes.pierre()
	if pierre == 0:
		return "Elle est gratuite à l'Âge I."
	return "%d %s tous les 2 m." % [pierre, Village.nom_res("pierre")] + (" Sur l'eau, un pont droit de %d m au plus : %s de plus tous les 2 m." % [int(Age3.PONT_MAX), Village.dire_prix(Age3.PONT)] if camp.village.sait("3D1") else "")


func _outil(i: int) -> void:
	if (i != ROUTE and camp.commandes.pose in Commandes.VOIRIE) or (i != ZONER and camp.commandes.pose in Commandes.ZONAGE):
		camp.commandes.tracer_des_routes(false)
	match i:
		CHOISIR:
			fermer()
			camp.commandes.pose = ""
			if not camp.commandes.objet.is_empty():
				camp.commandes.objet = {}
		BATIR:
			_bati = not _bati
			_page = 0
			if not _bati:
				camp.commandes.pose = ""
		ROUTE:
			camp.commandes.tracer_des_routes(not camp.commandes.pose in Commandes.VOIRIE)
		RECHERCHER:
			if not camp.village.monte():
				hud.dire(Commandes.DABORD)
				return
			if not camp.commandes.objet.get("genre", "") in ["batiment", "tente"]:
				camp.commandes.choisir([])
				camp.commandes.objet = {"genre": "tente", "n": 0}
			_recherches = true
		RAPPORTER:
			camp.commandes.agir({"genre": "tente", "n": -1})
		ARRETER:
			camp.commandes.arreter()
		DEMOLIR:
			camp.commandes.retirer()
		ZONER:
			camp.commandes.zoner()
		FORMER:   # les autres restent à leur travail
			camp.commandes.choisir(camp.commandes.choix.filter(func(p): return p.arme != ""))


func suivre() -> void:
	var cmd = camp.commandes
	var cle := ""
	if cmd.pose in Commandes.VOIRIE:
		cle = "voirie"
	elif cmd.pose in Commandes.ZONAGE:
		cle = "zones"
	elif not cmd.choix.is_empty():
		if cmd.equipes().size() < cmd.choix.size():   # une équipe de la ville ne bâtit pas et ne se range pas
			cle = "rangs" if cmd.ouvriers().is_empty() and camp.village.sait("3E1") else "gens"
	elif cmd.objet.get("genre", "") in ["batiment", "tente"]:
		var b: Dictionary = camp.village.batiments.get(cmd.objet.n, {})
		if not b.is_empty():
			cle = "%d %s %s" % [b.n, camp.village.en_service(b), _d_avant().map(func(x): return x[0]) if b.type == "tente" else (_a_vendre() + camp.village.contrats.offertes() + [b.get("halle", false)] if b.type == "marche" else [])]
	if cle != _montre:
		_montre = cle
		if cle != "gens":
			_bati = false
		_refaire(cle)
	if _recherches:
		_recherches = false
		var premiere: Array = _toutes.filter(func(c): return Age2.EVOLUTIONS.has(c.code)).map(func(c): return c.page)
		if not premiere.is_empty() and not _page in premiere:
			_page = premiere.min()
	_feuilleter()
	var outil := CHOISIR
	if cle == "gens":
		outil = BATIR if _bati else CHOISIR
	elif cle == "voirie":
		outil = ROUTE
	elif cle == "rangs":
		outil = FORMER
	elif cle == "zones":
		outil = ZONER
	elif not cases.is_empty():
		outil = RECHERCHER
	if cadran.outil != outil:
		cadran.choisir(outil)
		cadran.ranger()
	var ouvriers: Array = cmd.ouvriers()
	for i in cadran.outils.size():
		var b: Button = cadran.outils[i]
		b.set_pressed_no_signal(i == outil)
		b.disabled = (cmd.choix if i == ARRETER else ouvriers + (cmd.equipes() if i == RAPPORTER else [])).is_empty() if i in [BATIR, RAPPORTER, ARRETER] else i == DEMOLIR and (cmd.objet.get("genre", "") != "batiment" or not camp.village.batiments.has(cmd.objet.n))
		if i == FORMER:
			b.disabled = not cmd.choix.any(func(p): return p.arme != "") or not camp.village.sait("3E1")
			b.tooltip_text = OUTILS[i][2] + ("" if not b.disabled else "\nIl faut d'abord " + ("choisir des combattants" if camp.village.sait("3E1") else "l'Infanterie organisée, au camp militaire"))
			continue
		b.tooltip_text = OUTILS[i][2].replace("à %s", camp.village.a_la_maison()).replace("de %s", camp.village.de_la_maison()) + ("\nIl faut d'abord choisir %s" % ("un bâtiment" if i == DEMOLIR else ("des personnes" if cmd.choix.is_empty() else ("des habitants : les combattants ne travaillent pas" if cmd.equipes().is_empty() else "des habitants : les équipes de la ville ne bâtissent pas"))) if b.disabled else "")
	for c in cases:
		_peindre(c)


## Ne montre que la page en cours.
func _feuilleter() -> void:
	var seule: bool = _montre == "gens" and not camp.village.monte()   # le premier jour, on ne bâtit que la grande tente
	var feuille := "%s %d %s" % [_montre, _page, seule]
	if feuille == _feuille:
		return
	_feuille = feuille
	cases = _toutes.filter(func(c): return c.page == DEPART if seule else c.page in [_page, TOURNER, PARTOUT])
	for c in _toutes:
		c.bouton.visible = c in cases
	if not cases.is_empty():
		cadran.ranger()


## Une rangée d'options est à l'écran.
func ouvert() -> bool:
	return cadran.ouvert >= 0


## Touche B : les cases du moment prennent une lettre. Faux s'il n'y en a pas.
func lettrer() -> bool:
	_bati = not camp.commandes.ouvriers().is_empty()
	return _bati or _montre == "rangs" or (camp.commandes.choix.is_empty() and not _toutes.is_empty())


## Referme les constructions ; faux si elles ne l'étaient pas.
func fermer() -> bool:
	var avant := _bati
	_bati = false
	if avant:
		_page = 0
	return avant


## Dernier âge dont on cherche les évolutions.
func _dernier() -> int:
	return mini(camp.village.age, Village.EVOS.size())


## Ce que le bâtiment principal peut encore chercher des âges d'avant : [âge, évolutions], le plus récent d'abord.
func _d_avant() -> Array:
	var l := []
	for n in range(_dernier() - 1, 0, -1):
		var codes := _cherche_ici("tente", n).filter(func(c): return not camp.village.sait(c))
		if not codes.is_empty():
			l.append([n, codes])
	return l


## Ce que font les ateliers de l'Âge IV se vend au marché, et ne s'y achète pas.
func _a_vendre() -> Array:
	return Age4.BIENS.keys().filter(func(bien): return camp.village.sait(Age4.BIENS[bien].demande))


## Évolutions de cet âge qui se cherchent dans ce type de bâtiment.
static func _cherche_ici(type: String, n: int) -> Array:
	return Village.EVOS[n - 1].keys().filter(func(c): return Village.EVOS[n - 1][c][1] == type)


func _refaire(cle: String) -> void:
	_page = 0
	cases = []
	if cle in ["gens", "voirie", "rangs", "zones"]:
		_toutes = {"gens": _batir, "voirie": _voirie, "rangs": _rangs, "zones": _zonage}[cle]
		return
	_toutes = []
	if cle == "":
		return
	Kit.vider(cadran.orbites[RECHERCHER])
	var b: Dictionary = camp.village.batiments[int(cle.get_slice(" ", 0))]
	if not camp.village.en_service(b):
		return
	if b.type == "tente":
		_recherche(b, "personne", "Faire venir\nune personne")
		if camp.village.age > 1:
			_recherche(b, "famille", Age2.COMMANDES.famille.court)
	if b.type == "marche":
		for res in Cite.RESSOURCES:
			for achat in [false, true]:
				_troquer(b, res, achat)
		for bien in _a_vendre():
			_troquer(b, bien, false)
	# Dès l'Âge II, le bâtiment principal a plusieurs pages : qui faire venir, l'âge en cours, puis ce qu'il reste des
	# âges d'avant. Le marché en a deux : ce qui se vend, puis les caravanes ; la Grande Halle, une de plus,
	# et la Bourse, encore une.
	var pages := []
	if b.type == "tente" and camp.village.age > 1:
		pages = ["Habitants,\ncombattants"]
		for x in [[_dernier(), _cherche_ici("tente", _dernier())]] + _d_avant():
			for code in x[1]:
				_recherche(b, code, _en_deux(Age2.EVOLUTIONS[code][0]), pages.size())
			pages.append("Recherches\nde l'Âge " + Kit.ROMAINS[x[0]])
	else:
		if b.type == "marche":
			pages = ["Vendre,\nacheter", "Routes\net caravanes"]
			if b.get("halle", false):
				pages.append("Commandes\net foire")
				for place in Age4.COMMANDES:
					_livrer(place, 2)
		for n in range(_dernier(), 0, -1):
			for code in _cherche_ici(b.type, n):
				_recherche(b, code, _en_deux(Age2.EVOLUTIONS[code][0]), int(b.type == "marche"))
	for code in Age2.COMMANDES if camp.village.age > 1 else {}:
		# « 5B1 » : rien des âges à venir n'est proposé
		if camp.village.se_lance(code, b.type) and code != "famille" and int(str(Age2.COMMANDES[code].demande).left(1)) <= camp.village.age:
			_recherche(b, code, camp.village.commande(code).court, int(b.type == "marche"))
	if camp.village.age > 2:
		var est_halle: bool = b.get("halle", false)
		for p in Age3.POUVOIRS:
			if Age3.POUVOIRS[p].zone in camp.village.zones.types() and Age3.ZONES[Age3.POUVOIRS[p].zone].monument == ("halle" if est_halle else b.type):
				_pouvoir(p, pages.size() - 1 if est_halle else 0)
	if b.get("halle", false) and camp.village.age > 4:
		pages.append("Contrats\nde livraison")
		for res in camp.village.contrats.offertes():
			_contracter(res, pages.size() - 1)
	if b.type == "banque":
		_preter(b)
	if b.type == "tente" and Village.SUIVANT.has(camp.village.age):
		_recherche(b, Age2.PASSAGE, "Passer à\nl'" + str(Village.SUIVANT[camp.village.age]), PARTOUT)
	if not pages.is_empty():
		_tourner(RECHERCHER, pages)


## Livrer d'un clic ce que cherche un marchand de passage, s'il y en a un à cette place.
func _livrer(place: int, page: int) -> void:
	var c = camp.village.commerce
	var quoi := func(o: Dictionary) -> String: return "%d %s" % [Commerce.combien(o), Village.nom_res(o.res, Commerce.combien(o))]
	_case(RECHERCHER, func(): return "Livrer\n" + quoi.call(c.commande_en(place)) if not c.commande_en(place).is_empty() else "Pas de\ncommande",
		func():
			var o: Dictionary = c.commande_en(place)
			if o.is_empty():
				hud.dire("Pas de commande : un marchand passe tous les %d jours environ." % int(Age4.COMMANDE_REPIT_J))
			elif c.refuse(o) != "":
				hud.dire(c.refuse(o))
			else:
				c.livrer(o),
		func(): return "verrou" if c.commande_en(place).is_empty() else ("pauvre" if c.refuse(c.commande_en(place)) != "" else ""),
		func():
			var o: Dictionary = c.commande_en(place)
			if o.is_empty():
				return "Pas de commande\nUn marchand de passage vient tous les %d jours environ. Il paie %d fois le prix du marché\net attend %d jours." % [int(Age4.COMMANDE_REPIT_J), Age4.COMMANDE_FOIS, int(Age4.COMMANDE_J)]
			return "Livrer %s\nUn marchand de passage en donne %s, %d fois le prix du marché.\nIl attend encore %s.%s" % [quoi.call(o), "%s %s" % [Village.milliers(o.prix), Village.nom_res("or", o.prix)], Age4.COMMANDE_FOIS,
				camp.village.zones.jours(o.t), "\n" + c.refuse(o) if c.refuse(o) != "" else ""],
		func(): return {}, "", page)
	_toutes[-1].gagne = func() -> int: return int(c.commande_en(place).get("prix", 0))


## Signer un contrat, ou le rompre : la case d'un contrat signé reste enfoncée.
func _contracter(res: String, page: int) -> void:
	var c = camp.village.contrats
	_case(RECHERCHER, func(): return "Contrat\n%d %s" % [c.combien(), Village.nom_res(res)],
		func():
			if c.signe(res):
				c.rompre(res)
			elif not c.signer(res):
				hud.dire(c.refuse(res) + "."),
		func(): return "choisi" if c.signe(res) else ("verrou" if c.refuse(res) != "" else ""),
		_aide_contrat.bind(res), func(): return {"or": c.prix(res)}, "contrat>" + res, page)


func _aide_contrat(res: String) -> String:
	var c = camp.village.contrats
	var nom := Village.nom_res(res)
	var t := "Contrat de %s%s\nUn convoi en apporte %d chaque jour, contre %s pièces :\n%s fois le prix normal, toujours le même." % [nom, ", signé" if c.signe(res) else "", c.combien(), Village.milliers(c.prix(res)), _decimal(Age5.CONTRAT_FOIS)]
	if res in ["charbon", "petrole"]:
		var nb: int = camp.village.royaume.gisements(res).size()
		t += "\nIl compte partout comme un gisement%s. %s" % ["" if nb == 0 else " ; votre terre en a déjà %d" % nb,
			"Le charbon livré attend les mines de l'Âge VI." if camp.village.age < 6 else "Tant qu'il court, %s se bâtit n'importe où : c'est alors un simple dépôt." % Age6.LA[res]]
	if not c.signe(res):
		return t + ("\n" + c.refuse(res) if c.refuse(res) != "" else "\nLe premier part dès la signature. Le contrat se rompt quand on veut, sans rien devoir.")
	return t + "\n%s\nUn clic rompt le contrat : les convois en route font demi-tour." % suite(res)


## Où en est ce contrat.
func suite(res: String) -> String:
	var l: Array = camp.village.contrats.convois(res)
	if l.any(func(x): return x.etat == "la"):
		return "Un convoi décharge devant %s." % camp.village.la_halle()
	return "Un convoi est en route." if not l.is_empty() else "Le prochain convoi part dans moins d'un jour."


## Ce que l'on peut lancer depuis ce monument, une fois tous les quinze jours.
func _pouvoir(quoi: String, page := 0) -> void:
	var z = camp.village.zones
	var info: Dictionary = Age3.POUVOIRS[quoi]
	_case(RECHERCHER, func(): return _en_deux(info.nom),
		func():
			if z.refuse(quoi) != "":
				hud.dire(z.refuse(quoi) + ".")
			else:
				z.lancer(quoi),
		func(): return "verrou" if z.attend(info.zone) != "" else ("pauvre" if z.refuse(quoi) != "" else ""),
		func(): return "%s\n%s\nUne fois tous les %d jours%s" % [info.nom, info.sert, int(Age3.POUVOIR_J), "\n" + z.refuse(quoi) if z.refuse(quoi) != "" else ""], func(): return {}, quoi, page)
	_toutes[-1].signe = info.icone


## L'emprunt de la banque : ce qu'elle prête en ce moment, et ce qu'il faudra rendre.
func _preter(b: Dictionary) -> void:
	var r = camp.village.royaume
	_case(RECHERCHER, func(): return "Emprunter\n%s pièces" % Village.milliers(r.offre()),
		func():
			if not r.emprunter(b):
				hud.dire(r.refuse_emprunt(b) + "."),
		func(): return "verrou" if not camp.village.sait("5C3") else ("pauvre" if r.refuse_emprunt(b) != "" else ""),
		func(): return "Emprunter %s pièces\nTrois mois de revenus, tout de suite ; un mois dure un jour de jeu.\nOn rend %s pièces en %d jours, prises dans la caisse. Un seul emprunt à la fois.%s" % [Village.milliers(r.offre()), Village.milliers(r.a_rendre(r.offre())), int(Age5.RENDRE_J),
			"\n" + r.refuse_emprunt(b) if r.refuse_emprunt(b) != "" else ""], func(): return {}, "emprunt")
	_toutes[-1].gagne = r.offre


func _aide_zone(type: String) -> String:
	if type == "":
		return "Appuyer, glisser, relâcher : la zone disparaît sous le rectangle.\nLes maisons et les champs restent."
	var z: Dictionary = Age3.ZONES[type]
	var t := "%s\n%s : %s par bâtiment, à payer en traçant.\nAppuyer, glisser, relâcher : les bâtiments poussent seuls, serrés au bord des routes.\nLes personnes sans ouvrage s'y installent ; clic droit dans la zone pour y envoyer celles que l'on choisit.\nSans personne, un bâtiment ne sert à rien." % [z.nom, z.sert, prix_texte(camp.village.prix_bat(z.bat))]
	return t + ("\n" + camp.village.zones.attend(type) if camp.village.zones.attend(type) != "" else "")


## Dix habitants laissent leur travail : les voilà choisis.
func appeler() -> void:
	var raison: String = camp.village.zones.refuse_aide()
	if raison != "":
		hud.dire(raison + ".")
		return
	camp.commandes.tracer_des_routes(false)
	camp.commandes.choisir(camp.village.zones.aider())


func _aide_appel() -> String:
	var raison: String = camp.village.zones.refuse_aide()
	return "Coup de main\n%d habitants installés, les plus proches du centre, se dirigent de nouveau pendant %d jours :\nun chantier, une attaque. Leur travail s'arrête, puis ils rentrent chez eux." % [Age3.COUP_DE_MAIN, int(Age3.COUP_DE_MAIN_J)] + ("\n" + raison if raison != "" else "")


## Vendre ou acheter un lot de cette ressource.
func _troquer(b: Dictionary, res: String, achat: bool) -> void:
	var cite: Cite = camp.village.cite
	var n := Cite.lot(res)
	_case(RECHERCHER, func(): return "%s\n%d %s" % ["Acheter" if achat else "Vendre", n, Village.nom_res(res, n)],
		func():
			var raison := cite.refuse(b, res, achat)
			if raison != "":
				hud.dire(raison)
			else:
				cite.echanger(b, res, achat),
		func(): return "pauvre" if cite.refuse(b, res, achat) != "" else "", _aide_marche.bind(b, res, achat),
		func(): return {"or": cite.prix_achat(res)} if achat else {}, "lot>" + res)
	if not achat:
		_toutes[-1].gagne = cite.prix_vente.bind(res)


func _aide_marche(b: Dictionary, res: String, achat: bool) -> String:
	var cite: Cite = camp.village.cite
	var n: int = cite.prix_achat(res) if achat else cite.prix_vente(res)
	var raison := cite.refuse(b, res, achat)
	var lot := Cite.lot(res)
	var plus := ""
	if not achat and cite.reseaux() > 1.0:
		var foire: bool = camp.village.commerce.foire > 0.0
		plus = ", + 50 % par les Réseaux marchands" + (", + 25 % par le Télégraphe" if camp.village.sait("6B2") else "") + (", × 2 par la foire" if foire else "") if not cite.achete(res) \
			else ", sans le gain des Réseaux marchands%s : vous en avez acheté" % (" ni celui de la foire" if foire else "")
	if not achat and camp.village.sait("6B2"):
		plus += ".\nLe télégraphe le dit : %s paie le mieux" % Age3.VOISINES[Vapeur.meilleure(res)[0]][0]
	var atelier := ""
	if Age4.BIENS.has(res):
		atelier = "%s, faits %s : %s chacun, vendus %d fois plus cher. En réserve : %d.\n" % [Age4.BIENS[res].nom, {"echoppe": "à l'atelier" if not camp.village.forme("echoppe").has("places") else ("à l'usine sidérurgique" if camp.village.forme("echoppe").nom == Age6.FORMES.echoppe.nom else "à la Manufacture royale"), "imprimerie": "à l'imprimerie", "manufacture_tissus": "à la manufacture de tissus"}[Age4.BIENS[res].lieu], prix_texte(Age4.BIENS[res].matieres), int(Age4.BIENS[res].fois), camp.gens.stock[res]]
	return "%s %d %s\n%s%d %s, %s%s. Chaque lot %s le prix de %d %% ;\nil revient au prix normal en %d jours.%s" % ["Acheter" if achat else "Vendre", lot, Village.nom_res(res, lot), atelier, n, Village.nom_res("or", n),
		"sans taxe : vous êtes alliés à " + str(Age3.VOISINES[cite.allie][0]) if cite.allie != "" else "taxe de %d %% comprise" % int(Age3.TAXE * 100.0),
		plus,
		"vendu ou acheté fait monter" if achat else "vendu fait baisser", int(Age3.BOUGE * 100.0), int(Age3.RETOUR_J), "\n" + raison if raison != "" else ""]


func _recherche(b: Dictionary, quoi: String, nom: String, page := 0) -> void:
	_case(RECHERCHER, func(): return nom, _lancer.bind(b, quoi), _etat.bind(b, quoi), _aide.bind(b, quoi), func(): return camp.village.prix_de(quoi), quoi, page)


## La case qui montre la page suivante, puis revient à la première.
func _tourner(orbite: int, noms: Array) -> void:
	_case(orbite, func(): return noms[(_page + 1) % noms.size()], func(): _page = (_page + 1) % noms.size(), func(): return "", func(): return "Voir l'autre page" if noms.size() == 2 else "Voir la page suivante", func(): return {}, "", TOURNER)


## Coupe un nom en deux lignes à peu près égales.
static func _en_deux(t: String) -> String:
	var mieux := -1
	for i in t.length():
		if t[i] == " " and (mieux < 0 or absi(2 * i - t.length()) < absi(2 * mieux - t.length())):
			mieux = i
	return t if mieux < 0 else t.substr(0, mieux) + "\n" + t.substr(mieux + 1)


func _case(orbite: int, nom: Callable, action: Callable, etat: Callable, aide: Callable, prix: Callable, code := "", page := 0) -> void:
	var b := Kit.bouton(nom.call() + "\n ", action)   # la dernière ligne est celle du prix
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = true
	var bas := Kit.rangee(4)
	bas.alignment = BoxContainer.ALIGNMENT_CENTER
	bas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(bas)
	var l := Kit.texte(18, "", Kit.sur_fond(Kit.LIMBE))
	l.add_theme_font_override("font", Kit.police("fort"))
	l.add_theme_stylebox_override("normal", Kit.cadre(Kit.LIMBE, 8, Kit.RIEN, 0))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 26
	l.position = Vector2(-7, -9)
	l.visible = false
	b.add_child(l)
	cadran.orbites[orbite].add_child(b)
	_toutes.append({"bouton": b, "nom": nom, "page": page, "action": action, "etat": etat, "aide": aide, "prix": prix, "code": code, "lettre": l, "bas": bas, "vu": "?", "signe": "cycle" if page == TOURNER else "", "gagne": Callable()})


## Le prix se pose sur la dernière ligne du bouton.
func _ranger() -> void:
	for c in _batir + _voirie + _rangs + _zonage + (_toutes if not _toutes in [_batir, _voirie, _rangs, _zonage] else []):
		var b: Button = c.bouton
		if not is_instance_valid(b):
			continue
		var h: float = Kit.police("fort").get_height(b.get_theme_font_size("font_size"))
		c.bas.position = Vector2(0, b.size.y * 0.5 + h * (b.text.count("\n") - 1) * 0.5)
		c.bas.size = Vector2(b.size.x, h)
		c.vu = "?"


func _peindre(c: Dictionary) -> void:
	var b: Button = c.bouton
	var nom: String = c.nom.call() + "\n "
	if b.text != nom:   # le bâtiment a changé de forme, ou la page a tourné
		b.text = nom
	var etat: String = c.etat.call()
	var prix: Dictionary = c.prix.call()
	b.tooltip_text = c.aide.call()
	b.set_pressed_no_signal(etat == "choisi")
	c.lettre.visible = camp.commandes.grille
	if camp.commandes.grille:
		c.lettre.text = _lettre(cases.find(c))
	var fait := "%d %%" % int(camp.village.avance(c.code) * 100.0) if etat == "cours" else ""
	var manque: Array = prix.keys().filter(func(r): return camp.gens.stock[r] < prix[r])
	var gagne: int = c.gagne.call() if c.gagne.is_valid() else 0
	var vu := "%s %s %s %s %d" % [etat, prix, fait, manque, gagne]
	if vu == c.vu:
		return
	c.vu = vu
	b.modulate.a = 0.5 if etat == "verrou" else 1.0
	Kit.vider(c.bas)
	var taille: int = b.get_theme_font_size("font_size")
	var encre := Kit.ENCRE if etat == "choisi" else Kit.LIMBE
	if c.signe != "":   # pas de prix : un signe
		c.bas.add_child(hud._icone(c.signe, int(taille * 1.1), encre))
		return
	if etat in ["acquis", "cours"]:
		if etat == "acquis":
			c.bas.add_child(hud._icone("acquis", int(taille * 0.9), Kit.BON))
		c.bas.add_child(_mot("Acquis" if etat == "acquis" else fait, taille, Kit.BON if etat == "acquis" else encre))
		return
	if gagne > 0:   # une vente : ce que l'on reçoit
		c.bas.add_child(_mot("+ " + Village.milliers(gagne), taille, encre if etat != "pauvre" else Kit.DISCRET))
		c.bas.add_child(hud._icone(SIGNES["or"], int(taille * 0.9), encre))
	for r in prix:
		var col := Kit.MAUVAIS if r in manque and etat != "choisi" else encre
		c.bas.add_child(_mot(Village.milliers(prix[r]), taille, col))
		c.bas.add_child(hud._icone(signe(r), int(taille * 0.9), col))


func _mot(t: String, taille: int, col: Color) -> Label:
	var l := Kit.texte(taille, t, col)
	l.add_theme_font_override("font", Kit.police("fort"))
	return l


## Lettre imprimée à cette place : A Z E R T Y sur un clavier français.
static func _lettre(k: int) -> String:
	if k >= TOUCHES.size():
		return ""
	var c: Key = TOUCHES[k]
	if DisplayServer.get_name() != "headless":
		c = DisplayServer.keyboard_get_label_from_physical(c)
	return OS.get_keycode_string(c)


## Case prise au clavier ; faux si cette touche n'en désigne aucune.
func prendre(physique: Key) -> bool:
	var k := TOUCHES.find(physique)
	if k < 0 or k >= cases.size():
		return false
	cases[k].action.call()
	camp.commandes.grille = cases[k].page == TOURNER   # l'autre page se lit aussi au clavier
	return true


# --- Bâtir -----------------------------------------------------------------------------------

func _etat_bat(type: String) -> String:
	if camp.commandes.pose == type:
		return "choisi"
	if camp.village.verrou(type) != "":
		return "verrou"
	return "pauvre" if camp.village.manque_pour(camp.village.prix_bat(type)) != "" else ""


func _aide_bat(type: String) -> String:
	var info: Dictionary = camp.village.neuf(type)
	var t := "%s\n%s\n%s · %s à une personne" % [info.nom, info.sert, prix_texte(camp.village.prix_bat(type)), duree_texte(info.temps)]
	if type == "palissade":
		t = "%s\n%s\nAppuyer, glisser, relâcher : la ligne se trace ; une porte s'ouvre au milieu\nsi elle est assez longue. Un clic : 2 m.\n%s et %s par longueur de 2 m" % [info.nom, info.sert, prix_texte(camp.village.prix_bat(type)), duree_texte(info.temps)]
	for raison in [camp.village.verrou(type), camp.village.manque_pour(camp.village.prix_bat(type))]:
		if raison != "":
			return t + "\n" + raison
	return t


# --- Former ----------------------------------------------------------------------------------

func _aide_rangs(f: String) -> String:
	var r: Dictionary = Age3.FORMATIONS[f]
	return "%s\n%s" % [r.nom, r.sert] + ("\nElle compte dès %d combattants serrés ; ils vont du même pas, les mieux protégés devant." % Age3.SERRES if f != "" else "")


# --- Chercher --------------------------------------------------------------------------------

func _lancer(b: Dictionary, quoi: String) -> void:
	var raison: String = camp.village.empeche(b, quoi)
	if raison != "":
		hud.dire(raison)
	else:
		camp.village.lancer(b, quoi)


func _etat(b: Dictionary, quoi: String) -> String:
	if Age2.COMMANDES.has(quoi):
		if Age2.COMMANDES[quoi].demande != "" and not camp.village.sait(Age2.COMMANDES[quoi].demande):
			return "verrou"
		if quoi.begins_with("alliance>") and camp.village.cite.allie == quoi.get_slice(">", 1):
			return "acquis"
	elif quoi != "personne":
		if camp.village.sait(quoi):
			return "acquis"
		if camp.village.en_recherche(quoi):
			return "cours"
		if (camp.village.attend_passage() if quoi == Age2.PASSAGE else camp.village.verrou(quoi)) != "":
			return "verrou"
	return "pauvre" if camp.village.empeche(b, quoi) != "" else ""


## Ce que frappe un combattant, avec les évolutions acquises : « 5 dégâts toutes les 1,2 s, au contact »
static func coups(a: Dictionary, village) -> String:
	return "%s dégâts toutes les %s s, %s" % [_decimal(a.degats * village.degats()), _decimal(village.coup_s(a)), "au contact" if a.portee == 0.0 else "jusqu'à %d m" % roundi(village.portee_de(a))]


static func _decimal(x: float) -> String:
	return str(snappedf(x, 0.1)).trim_suffix(".0").replace(".", ",")


func _aide(b: Dictionary, quoi: String) -> String:
	var raison: String = camp.village.empeche(b, quoi)
	var t := ""
	if quoi == "personne":
		t = "Accueillir une personne\nUne personne nomade rejoint %s, s'il y a de quoi la nourrir et la loger.\n%s · %s" % [camp.village.le_lieu(), prix_texte(Age.PERSONNE), duree_texte(camp.village.duree(quoi))]
	elif quoi == Age2.PASSAGE:
		if not Village.SUIVANT.has(camp.village.age):   # le passage vient d'avoir lieu, l'écran n'est pas encore refait
			return ""
		t = "Passer à l'Âge %s · %s\nDes générations passent : %s et chacun laisse sa place\nà quelqu'un de sa famille. Rien n'est perdu, et l'on ne revient pas en arrière.\n%s · %s" % [Kit.ROMAINS[camp.village.age + 1], Kit.NOMS[camp.village.age + 1],
			["vos bâtiments changent de forme", "vos bâtiments principaux changent de forme", "la ville se refait rue par rue", "la ville se refait rue par rue", "la ville se refait rue par rue, fabriques comprises", "la ville se refait rue par rue, bureaux compris"][camp.village.age - 1], prix_texte(camp.village.prix_de(quoi)), duree_texte(camp.village.duree_prevue(quoi))]
		if camp.village.age == 3:
			t += "\nUne crise commence aussitôt, tirée au sort. Prévoyez de quoi tenir :"
			for x in camp.village.crise.preparatifs():
				t += "\n%s %s : %s" % ["✓" if x[2] else "·", Age4.CRISES[x[0]].nom, x[1]]
	else:
		var sert: String = camp.village.commande(quoi).sert if Age2.COMMANDES.has(quoi) else Age2.EVOLUTIONS[quoi][4]
		if Village.note(quoi) != "":
			sert += "\n" + Village.note(quoi)
		if quoi.begins_with("caravane>"):
			if camp.village.cite.allie == quoi.get_slice(">", 1):
				sert += "\nVotre alliée : %d pièces, sans taxe" % camp.village.cite.gain(quoi.get_slice(">", 1))
			sert += "\n%d sur %d pour ce marché" % [camp.village.cite.du_marche(b.n).size(), Age3.CARAVANES]
		if quoi.begins_with("navire>"):
			sert += " : %s pièces\n%d sur %d pour ce %s" % [Village.milliers(camp.village.cite.gain(quoi.get_slice(">", 1), true)), camp.village.cite.flotte(b.n).size(), Age4.NAVIRES, str(camp.village.infos(b).nom).to_lower()]
		if quoi.begins_with("galion>"):
			sert += " : %s pièces\n%d sur %d pour ce grand arsenal naval" % [Village.milliers(camp.village.cite.gain(quoi.get_slice(">", 1), true, "galion")), camp.village.cite.flotte(b.n, "galion").size(), Age5.GALIONS]
		for x in [["camion", Age6.CAMIONS, "cette usine"], ["train", Age6.TRAINS, "cette gare"]]:
			if quoi.begins_with(x[0] + ">"):
				sert += "\n%s pièces par voyage\n%d sur %d pour %s" % [Village.milliers(camp.village.cite.gain(quoi.get_slice(">", 1), false, x[0])), camp.village.cite.convois_de(b.n, x[0]).size(), x[1], x[2]]
		if quoi == "explorateur" and camp.village.royaume.prochaine() != "":
			sert += "\nIl reviendra dans %d jours environ" % ceili(float(Age5.LOINTAINES[camp.village.royaume.prochaine()][2]) * Age5.EXPLORER_J + 0.3)
		if Age2.COMBATTANTS.has(quoi):
			sert += "\n%d points de vie · %s" % [camp.village.vie_max({"arme": quoi}), coups(Age2.COMBATTANTS[quoi], camp.village)]
			if float(Age2.COMBATTANTS[quoi].get("mur", 1.0)) > 1.0:
				sert += "\nAux murs : %d fois plus%s" % [int(Age2.COMBATTANTS[quoi].mur), " ; la pierre ne l'arrête pas" if Age2.COMBATTANTS[quoi].get("perce", false) else ""]
		t = "%s\n%s\n%s · %s" % [camp.village.nom(quoi), sert, prix_texte(camp.village.prix_de(quoi)), duree_texte(camp.village.duree_prevue(quoi))]
	return t + ("\n" + raison if raison != "" else "")
