extends RefCounted
## Ce que le camp, puis le village, bâtit et apprend : chantiers, recherches, logements, dépôts, enclos,
## élevage, champs, pièges, ateliers, bateaux, chariots, palissade, et le passage à l'âge suivant.
## Dès l'Âge I, un bâtiment qu'aucune route ne relie à la grande tente est inactif : il ne loge, ne reçoit et ne produit rien.
## Sans affichage ; les gestes des personnes sont dans gens.gd, le commerce, l'impôt et les voisins de l'Âge III
## dans cite.gd, les boutiques, les commandes et les foires dans commerce.gd, les contrats dans contrats.gd, les fabriques dans industrie.gd, les zones et leurs habitants dans
## zones.gd, la crise du passage à l'Âge IV dans crise.gd, la ville refaite rue par rue dans rues.gd, le château
## fort dans chateau.gd, le charbon, les régions lointaines et l'emprunt de l'Âge V dans royaume.gd, les machines à vapeur,
## l'école et les voies ferrées de l'Âge VI dans vapeur.gd, ses bureaux dans bureaux.gd, les équipes de la ville et ce
## qui y arrive dans equipes.gd, les textes et les nombres dans age1.gd à age7.gd.

const Age := preload("res://bench/ages/age1.gd")
const Age2 := preload("res://bench/ages/age2.gd")
const Age3 := preload("res://bench/ages/age3.gd")
const Age4 := preload("res://bench/ages/age4.gd")
const Age5 := preload("res://bench/ages/age5.gd")
const Age6 := preload("res://bench/ages/age6.gd")
const Age7 := preload("res://bench/ages/age7.gd")
const Monde := preload("res://bench/ages/monde.gd")
const Routes := preload("res://bench/ages/routes.gd")
const Cite := preload("res://bench/ages/cite.gd")
const Zones := preload("res://bench/ages/zones.gd")
const Crise := preload("res://bench/ages/crise.gd")
const Rues := preload("res://bench/ages/rues.gd")
const Commerce := preload("res://bench/ages/commerce.gd")
const Contrats := preload("res://bench/ages/contrats.gd")
const Reserve := preload("res://bench/ages/reserve.gd")
const Chateau := preload("res://bench/ages/chateau.gd")
const Royaume := preload("res://bench/ages/royaume.gd")
const Industrie := preload("res://bench/ages/industrie.gd")
const Vapeur := preload("res://bench/ages/vapeur.gd")
const Bureaux := preload("res://bench/ages/bureaux.gd")
const Equipes := preload("res://bench/ages/equipes.gd")
const SANS_ROUTE := ["palissade"]      # un mur : il n'a rien à faire
const AU_BORD := ["camp_peche", "aqueduc", "chantier_naval"]     # à bâtir au bord de l'eau
const AU_MUR := 0.6                    # du mur d'un bâtiment à qui se tient contre lui (m)
const AIMANT := 12.0                   # m : un gisement attire la mine que l'on pose à côté
const QUAI_R := 18.0                   # du bâtiment à l'eau assez profonde (m)
const SUIVANT := {1: "Âge II", 2: "Âge III", 3: "Âge IV", 4: "Âge V", 5: "Âge VI", 6: "Âge VII"}   # où mène le passage ; rien au-delà
const EVOS := [Age.EVOS, Age2.EVOS, Age3.EVOS, Age4.EVOS, Age5.EVOS, Age6.EVOS]   # celles de chaque âge
const VOIES := {1: 1, 2: Age3.SAVOIRS, 3: Age4.SAVOIRS, 4: Age5.SAVOIRS, 5: Age6.SAVOIRS, 6: Age7.SAVOIRS}         # conditions au choix qu'il demande
const LIVRES := {"charbon": "charbon", "petrole": "pétrole"}   # comme on l'écrit
const ENTIERS := ["ferme", "bateaux", "chariots", "chez", "champ", "habitant"]   # d'un bâtiment, relus d'un fichier

var monde: Monde:
	set(m):
		monde = m
		routes.monde = m
		routes.village = self
		cite.village = self
		zones.village = self
		crise.village = self
		rues.village = self
		chateaux.village = self
		reserve.village = self
		commerce.village = self
		contrats.village = self
		royaume.village = self
		industrie.village = self
		vapeur.village = self
		bureaux.village = self
		equipes.village = self
		equipes.alea.seed = m.alea.seed ^ 6
var gens                               # gens.gd
var routes := Routes.new()
var cite := Cite.new()
var commerce := Commerce.new()
var contrats := Contrats.new()
var zones := Zones.new()
var crise := Crise.new()
var rues := Rues.new()
var chateaux := Chateau.new()
var reserve := Reserve.new()
var royaume := Royaume.new()
var industrie := Industrie.new()
var vapeur := Vapeur.new()
var bureaux := Bureaux.new()
var equipes := Equipes.new()
static var monnaie := false            # l'or se compte en pièces : la Monnaie est connue
static var fer := false                # la pierre se compte en fer : l'Âge V est là
static var charbon := false            # le bois se compte en charbon : la Machine à vapeur est connue
static var acier := false              # le fer se compte en acier : la Sidérurgie est connue
var age := 1
var acquis := {}                       # évolutions connues : code → true
var batiments := {}                    # n° → {n, type, pos, tour, fait, fini, file, …} ; 0 : la grande tente
var sur := Callable()                  # (événement, données) : affichage et interface
var charrette := {}                    # Âge I : {pos, cap, par : n° de qui la tire ou 0, pleine} ; vide si le camp n'en a pas
var laine := 0.0                       # tissus que l'on peut encore tisser
var moulin := false                    # un moulin en service : relevé à chaque pas
var fonderie := false                  # une fonderie en service, de même
var echanges := {"poterie": 0, "tissu": 0}   # lots donnés aux nomades de passage
var _suivant := 1
var _formes := {}                      # type → bâtiment dans sa forme du moment, si elle a changé
var _refaits := {}                     # âge → les mêmes, une fois leur rue refaite dans les matières de cet âge
var _quais := {}                       # camp de pêche, chantier naval → où l'on accoste
var _porte: Dictionary = Age2.BATS.palissade.merged(Age2.PORTE, true)


## Au premier jour, rien n'est bâti : les matériaux de la grande tente sont sur une charrette. dressee : le camp
## est déjà monté (essais). vivres : ce qu'elle porte en plus, rangé une fois la tente debout.
func creer(dressee := false, vivres := {}) -> void:
	if dressee:
		batiments[0] = _neuf(0, "tente", monde.site, 0.0)
		batiments[0].fait = 1.0
		batiments[0].fini = true
		monde.barrer_camp()
		return
	_payer(Age.CHARRETTE, 1)
	charrette = {"pos": monde.site, "cap": 0.0, "par": 0, "pleine": true, "vivres": vivres}


## La grande tente est debout. Avant elle, on ne cherche ni ne bâtit rien d'autre, et la charrette sert de dépôt.
func monte() -> bool:
	return batiments.has(0) and batiments[0].fini


## La charrette est assez près de ce chantier pour qu'on y prenne les matériaux.
func charrette_a(b: Dictionary) -> bool:
	return charrette.is_empty() or charrette.pos.distance_to(centre(b)) < Age.DECHARGER


func _neuf(n: int, type: String, pos: Vector2, tour: float) -> Dictionary:
	var b := {"n": n, "type": type, "pos": pos, "tour": tour, "fait": 0.0, "fini": false, "route": false, "file": [], "ralliement": {}, "paye": {}}
	match type:
		"parcelles": b.merge({"phase": "preparer", "travail": 0.0, "grain": 0.0, "plein": 0.0, "fertile": monde.fertile(pos)})
		"ferme": b.merge({"reserve": 0.0, "naissance": 0.0})
		"prairie": b.merge({"ferme": 0})
		"camp_peche": b.merge({"bateaux": 0})
		"menuiserie": b.merge({"chariots": 0})     # rangés ici
		"bourg": b.merge({"habitants": 0.0})       # qui vivent de leur domaine
		"fermette", "logis", "boutique", "fabrique", "bureau":   # la personne qui l'a bâtie, son champ, sa famille avec elle, le temps et la part de leur dernier repas
			b.merge({"habitant": 0, "champ": 0, "membres": 0.0, "jeune": 0.0, "nourri": 1.0, "deuil": 0.0})
	return b


func _dire(quoi: String, d := {}) -> void:
	if sur.is_valid():
		sur.call(quoi, d)


## Ce que devient ce bâtiment une fois sa rue refaite, à l'âge en cours ou à un âge déjà passé.
func refait(type: String, a := age) -> Dictionary:
	return _refaits[a][type]


## Dès l'Âge IV, ce qui se refait rue par rue à l'âge en cours, et se bâtit donc déjà dans ses matières.
func se_refait(type: String) -> bool:
	return _refaits.get(age, {}).has(type)


## Tous ceux qui vont et viennent pour le commerce : les caravanes et les navires de la ville, et ceux d'ailleurs.
func convois() -> Array:
	return cite.caravanes + commerce.visiteurs


func infos(b: Dictionary) -> Dictionary:
	if b.get("halle", false):
		return forme("halle")
	return _porte if b.get("porte", false) else (refait(b.type, b.refait) if b.get("refait", 0) > 0 else forme(b.type))


## Ce type de bâtiment, tel qu'on le bâtit aujourd'hui.
func neuf(type: String) -> Dictionary:
	return refait(type) if se_refait(type) else forme(type)


## Ce type de bâtiment, tel qu'il est avec ce que l'on sait.
func forme(type: String) -> Dictionary:
	return _formes.get(type, Age2.BATIMENTS[type])


func _former() -> void:
	_formes = {}
	for type in Age2.FORMES:
		var f: Dictionary = Age2.FORMES[type]
		if age >= 2 and (f.demande2 == "" or sait(f.demande2)):
			_formes[type] = (Age2.BATIMENTS[type] as Dictionary).merged(f, true)
	for type in Age3.FORMES if age >= 3 else {}:
		if sait(Age3.FORMES[type].get("demande2", "")) or not Age3.FORMES[type].has("demande2"):
			_formes[type] = forme(type).merged(Age3.FORMES[type], true)
	for type in Age4.FORMES if age >= 4 else {}:
		if not Age4.FORMES[type].has("demande2") or sait(Age4.FORMES[type].demande2):
			_formes[type] = forme(type).merged(Age4.FORMES[type], true)
	for type in Age5.FORMES if age >= 5 else {}:
		if clefs(Age5.FORMES[type]).all(sait):
			_formes[type] = forme(type).merged(Age5.FORMES[type], true)
	for type in Age6.FORMES if age >= 6 else {}:
		if clefs(Age6.FORMES[type]).all(func(c): return vapeur.ouverte if c == "mine" else sait(c)):
			_formes[type] = forme(type).merged(Age6.FORMES[type], true)
	for type in Age7.FORMES if age >= 7 else {}:
		_formes[type] = forme(type).merged(Age7.FORMES[type], true)
	for x in [[4, Age4], [5, Age5], [6, Age6], [7, Age7]]:
		_refaits[x[0]] = {}
		for type in x[1].REFAITS:
			_refaits[x[0]][type] = forme(type).merged(x[1].REFAITS[type], true).merged(x[1].ETAGES.get(type, {}) if sait("4A4") else {}, true)
	for x in [[5, Age5], [6, Age6], [7, Age7]] if sait("5D2") else []:
		for type in x[1].IMMEUBLES:
			var f: Dictionary = _refaits[x[0]][type].merged(x[1].IMMEUBLES[type], true)
			for qui in ["famille", "loge"]:
				if f.get(qui, 0) > 0:
					f[qui] = int(f[qui] * Age5.IMMEUBLE)
			if type == "maison":
				f.sert = "Loge %d personnes, dans un immeuble de %s" % [f.loge, "brique" if x[0] < 7 else "béton"]
			_refaits[x[0]][type] = f
	for x in [[6, Age6], [7, Age7]] if sait("6D3") else []:
		for type in x[1].OUVRIERS:
			var f: Dictionary = _refaits[x[0]][type].merged(x[1].OUVRIERS[type], true)
			f.famille = int(f.famille * Age6.OUVRIER)
			_refaits[x[0]][type] = f
	var rempart: bool = _formes.has("palissade")
	_porte = forme("palissade").merged(Age3.PORTE if rempart else Age2.PORTE, true)
	monnaie = sait("3A4")
	fer = age >= 5
	charbon = sait("6A1")
	acier = sait("6A2")


## Les évolutions qui ouvrent cette forme d'un bâtiment ; vide si l'âge suffit.
static func clefs(f: Dictionary) -> Array:
	var d: Variant = f.get("demande2", [])
	return d if d is Array else ([d] if d != "" else [])


## Évolutions que l'on peut connaître à l'âge en cours.
func evos() -> Dictionary:
	return [Age.EVOS, Age2.EVOS_II, Age3.EVOS_III, Age4.EVOS_IV, Age5.EVOS_V, Age2.EVOLUTIONS][mini(age, 6) - 1]


## Ce qu'il faut encore dire d'une évolution ; vide s'il n'y a rien à ajouter.
static func note(code: String) -> String:
	for a in [Age2, Age3, Age4, Age5, Age6]:
		if a.NOTES.has(code):
			return a.NOTES[code]
	return ""


## Types de bâtiments de l'âge en cours, que l'on pose à la main ; le piège et la palissade en sont.
func types() -> Array:
	return ([Age.BATS, Age2.BATS_II, Age3.BATS_III, Age4.BATS_IV, Age5.BATS_V, Age2.BATIMENTS][mini(age, 6) - 1] as Dictionary).keys().filter(func(t): return not Age3.LOGIS.has(t) and t != "halle")


## Longueur de mur où l'on passe, dans sa forme du moment.
func porte() -> Dictionary:
	return _porte


## Habitants : tous ceux que l'on voit, sans les renforts d'un voisin, les familles installées dans les zones, et
## ceux qui vivent seuls dans les villages.
func habitants() -> int:
	return gens.nombre() + zones.familles() + cite.domaines()


## Jusqu'où l'on bâtit, depuis le bâtiment principal (m) ; sans limite avant l'Âge III.
func territoire() -> float:
	return INF if age < 3 else Age3.TERRITOIRE * (Age3.TERRITOIRE_FOIS if sait("3A1") else 1.0)


## Ce que l'on marche ici par seconde, par rapport à l'herbe.
func allure(p: Vector2) -> float:
	return Age3.PAVE if not monde.paves.is_empty() and monde.paves.has(monde.maille(p)) else 1.0


## Le camp devient un village à l'Âge II, puis une cité, puis une ville.
func lieu() -> String:
	return ["", "camp", "village", "cité", "ville"][mini(age, 4)]


## « du village », « de la cité »
func du_lieu() -> String:
	return ("de la " if age >= 3 else "du ") + lieu()


## « le village », « la cité »
func le_lieu() -> String:
	return ("la " if age >= 3 else "le ") + lieu()


## Le bâtiment principal, comme on le dit dans une phrase.
func maison() -> String:
	return ["", "la grande tente", "la maison communautaire", "le centre administratif", "le bâtiment administratif", "l'hôtel de ville", "la préfecture", "le centre de contrôle"][age]


## « de la grande tente », « du centre administratif »
func de_la_maison() -> String:
	return _de(maison())


## « à la grande tente », « au centre administratif »
func a_la_maison() -> String:
	return _a(maison())


static func _de(qui: String) -> String:
	return "du" + qui.trim_prefix("le") if qui.begins_with("le ") else "de " + qui


static func _a(qui: String) -> String:
	return "au" + qui.trim_prefix("le") if qui.begins_with("le ") else "à " + qui


## « la Grande Halle », « la Bourse », puis « le Grand magasin » : le monument du commerce, dans une phrase.
func la_halle() -> String:
	return ("le " if age >= 6 else "la ") + str(forme("halle").nom)


func de_la_halle() -> String:
	return _de(la_halle())


func a_la_halle() -> String:
	return _a(la_halle())


## « le Grand magasin est inactif : il lui faut une route » ; s'il n'y en a pas, « il faut … ».
func halle_inactive() -> String:
	var l := finis("halle")
	return "il faut " + la_halle() if l.is_empty() else "%s est %s : %s" % [la_halle(), "inactif" if age >= 6 else "inactive", defaut(l[0])]


## « un grenier », « un moulin », « une ferme royale » : ce qui garde la nourriture, à l'âge en cours.
func un_grenier() -> String:
	return ("une " if age >= 5 else "un ") + str(forme("grenier").nom).to_lower()


func au_grenier() -> String:
	return ("à la " if age >= 5 else "au ") + str(forme("grenier").nom).to_lower()


## Bâtiments terminés de ce type ; la Grande Halle est un marché, qui l'est devenu.
func finis(type: String) -> Array:
	if type == "halle":
		return finis("marche").filter(func(b): return b.get("halle", false))
	return batiments.values().filter(func(b): return b.type == type and b.fini)


# --- Routes et bâtiments en service -----------------------------------------------------------

## Terminé, et relié à la grande tente par une route : sinon le bâtiment ne sert à rien. Une mine ou un puits sans
## gisement vit de son contrat.
func en_service(b: Dictionary) -> bool:
	return b.fini and (b.route or b.type in SANS_ROUTE) and (not Age6.EXTRAIT.has(b.type) or vapeur.alimente(b))


## Bâtiments en service de ce type.
func actifs(type: String) -> Array:
	return finis(type).filter(en_service)


## Pourquoi ce bâtiment terminé ne sert pas : la fin d'une phrase.
func defaut(b: Dictionary) -> String:
	b = batiments.get(int(b.get("chez", 0)), b) if b.get("chez", 0) > 0 else b
	if b.route and Age6.EXTRAIT.has(b.type):
		return "ce dépôt attend un contrat de " + str(LIVRES[Age6.EXTRAIT[b.type][0]])
	return "sa route ne mène pas " + a_la_maison() if routes.touche(b, routes.mailles) else "aucune route ne le touche"


## « Hutte, Abri et 2 autres »
func liste(l: Array) -> String:
	var noms := l.map(func(b): return infos(b).nom)
	return ", ".join(noms) if noms.size() <= 3 else "%s et %d autres" % [", ".join(noms.slice(0, 2)), noms.size() - 2]


## Ce bâtiment existe et il est en service.
func ouvert(n: int) -> bool:
	return batiments.has(n) and en_service(batiments[n])


## Des mailles de route ont changé : des bâtiments se mettent en service, d'autres s'arrêtent.
func relier(changees := []) -> void:
	routes.reliees = routes.reseau()
	if sait("3D1"):
		monde.paver(routes.mailles, Age3.PAVE)
	var gagnes := []
	var perdus := []
	var tournes := []
	for b in batiments.values():
		if b.type in SANS_ROUTE:
			continue
		var r := _touchee(b)
		if r == b.route:
			continue
		b.route = r
		if r and _faire_face(b):
			tournes.append(b)
		if b.fini and b.get("chez", 0) == 0:
			(gagnes if r else perdus).append(b)
	for b in perdus:
		if b.type == "camp_peche":
			gens.sans_bateau(b.n)
	zones.perimer()
	zones.relever()
	_dire("route", {"mailles": changees, "gagnes": gagnes, "perdus": perdus, "tournes": tournes})


## Une route le touche ; le champ d'une ferme a celle de la ferme.
func _touchee(b: Dictionary) -> bool:
	return routes.touche(batiments[b.chez] if batiments.has(b.get("chez", 0)) and b.get("chez", 0) > 0 else b)


## Un pont a disparu : qui était dessus regagne la rive, qui allait y passer cherche un autre chemin.
func repecher() -> void:
	for x in gens.gens.filter(func(p): return p.bateau == 0) + gens.combat.pillards + cite.caravanes.filter(func(c): return not c.navire and c.genre != "train") + commerce.visiteurs:
		if not monde.terre_ferme(x.pos):
			var q := monde.point_libre(x.pos)
			x.pos = q if q != Vector2.INF else x.pos
	gens.rechercher_chemins()
	cite.rechercher_chemins()
	commerce.rechercher_chemins()


## Paie et trace ces mailles. Rend ce qui manque pour les payer ; vide si la route est faite.
func tracer(l: Array) -> String:
	if not monte():
		return "Demande : " + nom("tente")
	var prix: Dictionary = routes.prix(l)
	var m := manque_pour(prix)
	if m == "":
		_payer(prix)
		routes.poser(l)
	return m


## À l'ouverture, une fois les chemins calculés. Au premier jour, un bout de route part de la grande tente.
## format : celui de la partie rouverte. Rien ne doit s'y arrêter : avant les routes (4), chaque bâtiment en
## reçoit une ; quand un bout de route isolé suffisait encore (5), il est prolongé jusqu'à la grande tente.
func ouvrir_routes(format := 0) -> void:
	var l := []
	if not monte():
		return
	if routes.mailles.is_empty():
		var devant := monde.site + Vector2(0.5, float(infos(batiments[0]).demi) + 0.5)
		routes.poser(routes.trace(devant, devant + Vector2(0.0, (Routes.DEPART - 1) * Monde.PAS)))
		l = batiments.values()
	elif format == 5:
		l = batiments.values().filter(func(b): return routes.touche(b, routes.mailles))
	relier()
	l = l.filter(func(b): return not b.type in SANS_ROUTE and b.get("chez", 0) == 0)
	l.sort_custom(func(a, b): return a.pos.distance_squared_to(monde.site) < b.pos.distance_squared_to(monde.site))
	for b in l:
		routes.desservir(b)


# --- Savoir et payer -----------------------------------------------------------------------

func sait(code: String) -> bool:
	return acquis.has(code)


func _rempli(x: String) -> bool:
	return sait(x) if Age2.EVOLUTIONS.has(x) else x == "mine" and vapeur.ouverte or not actifs(x).is_empty()


## Demandes qui manquent pour ce bâtiment ou cette évolution ; le lieu d'une évolution en fait partie.
func manque(x: String) -> Array:
	if not monte():
		return ["tente"] if x != "tente" else []
	var f: Dictionary = Age2.FORMES.get(x, {})
	if Age2.EVOLUTIONS.has(x):
		var e: Array = Age2.EVOLUTIONS[x]
		var liste: Array = e[2] + [e[1]]
		var ouvre: String = Age2.FORMES.get(e[1], {}).get("demande2", "")
		if Age2.EVOS.has(x) and ouvre != "" and not sait(ouvre):   # à un champ, pas à des parcelles
			liste = e[2] + [ouvre]
		elif Age5.EVOS.has(x):   # à la Fonderie d'artillerie, pas à l'arsenal
			liste = e[2] + clefs(Age5.FORMES.get(e[1], {})) + [e[1]]
		elif Age6.EVOS.has(x):   # à l'Usine sidérurgique, pas à la manufacture
			liste = e[2] + clefs(Age6.FORMES.get(e[1], {})) + [e[1]]
		return liste.filter(func(d): return not _rempli(d))
	var l: Array = forme(x).demande.filter(func(d): return not _rempli(d))
	# À l'Âge II, la nouvelle forme s'ouvre d'un coup : c'est elle que l'on propose de chercher.
	return [f.demande2] if age > 1 and not l.is_empty() and f.get("demande2", "") != "" else l


## « Demande : Outils de construction, Contenants » ; vide si rien ne manque.
func verrou(x: String) -> String:
	if x == "tente" and batiments.has(0) and not batiments[0].fini:
		return "Elle est déjà en chantier"
	var l := manque(x)
	return "Demande : " + ", ".join(l.map(func(d): return nom(d) + ("" if Age2.EVOLUTIONS.has(d) or finis(d).is_empty() else " (à relier par une route)"))) if not l.is_empty() else ""


## Nom d'une évolution, d'un bâtiment dans sa forme du moment, ou du passage.
func nom(x: String) -> String:
	if x == Age2.PASSAGE:
		return "Passage à l'" + str(SUIVANT.get(age, "âge suivant"))
	if Age2.COMMANDES.has(x):
		return commande(x).nom
	return Age2.EVOLUTIONS[x][0] if Age2.EVOLUTIONS.has(x) else forme(x).nom


func icone(x: String) -> String:
	if x == Age2.PASSAGE:
		return "evolutions"
	if Age2.COMMANDES.has(x):
		return commande(x).icone
	return Age2.EVOLUTIONS[x][5] if Age2.EVOLUTIONS.has(x) else forme(x).icone


## Ce que l'on peut lancer dans un bâtiment, tel que l'âge en cours le nomme : un soldat change d'uniforme.
func commande(quoi: String) -> Dictionary:
	var d: Dictionary = Age2.COMMANDES.get(quoi, Age2.COMBATTANTS.get(quoi, {}))
	return d.merged(Age6.TENUES[quoi], true) if age >= 6 and Age6.TENUES.has(quoi) else d


## Cela se lance dans ce type de bâtiment. À l'Âge VI, la manufacture d'armes fait aussi les canons.
func se_lance(quoi: String, type: String) -> bool:
	return Age2.COMMANDES[quoi].lieu == type or (quoi == "canon" and type == "manufacture_armes" and clefs(Age6.FORMES[type]).all(sait) and age >= 6)


## Prix d'une recherche, d'une arrivée, d'un bateau, d'un chariot ou d'un échange.
func prix_de(quoi: String) -> Dictionary:
	if Age2.COMMANDES.has(quoi):
		return _standard(quoi, Age2.COMMANDES[quoi].prix)
	if quoi == Age2.PASSAGE:
		return [Age2.prix(), Age3.prix(), Age4.prix(), Age5.prix(), Age6.prix(), Age7.prix()][mini(age, 6) - 1]
	if Age3.EVOS.has(quoi):
		return Age3.prix_evo(quoi)
	if Age4.EVOS.has(quoi):
		return Age4.prix_evo(quoi)
	if Age5.EVOS.has(quoi):
		return Age5.prix_evo(quoi)
	if Age6.EVOS.has(quoi):
		return Age6.prix_evo(quoi)
	return Age.PERSONNE if quoi == "personne" else Age2.prix_evo(quoi)


## Avec la Standardisation, les trains, les camions et les armes coûtent moins cher ; pas la nourriture d'un soldat.
func _standard(quoi: String, prix: Dictionary) -> Dictionary:
	if not sait("6A4") or not (Age2.COMBATTANTS.has(quoi) or quoi.begins_with("train>") or quoi.begins_with("camion>")):
		return prix
	var d := prix.duplicate()
	for r in d:
		if r != "nourriture":
			d[r] = roundi(d[r] * Age6.STANDARD)
	return d


## Évolutions connues, parmi celles de l'âge en cours et d'avant.
func combien_acquises() -> int:
	return acquis.keys().filter(func(c): return evos().has(c)).size()


func prix_bat(type: String) -> Dictionary:
	var f := (0.75 if sait("A3") else 1.0) * (Age6.STANDARD if sait("6A4") and type in Age6.USINES else 1.0)
	var d := {}
	for r in ["bois", "pierre"]:
		if forme(type)[r] > 0:
			d[r] = roundi(forme(type)[r] * f)
	return d


func duree(quoi: String) -> float:
	if quoi == "personne":
		return Age.PERSONNE_S
	if Age2.COMMANDES.has(quoi):
		return Age2.COMMANDES[quoi].temps
	return ([Age2.JOURS, Age3.JOURS, Age4.JOURS, Age5.JOURS, Age6.JOURS, Age7.JOURS][mini(age, 6) - 1] if quoi == Age2.PASSAGE else Age.TAILLES[Age2.EVOLUTIONS[quoi][3]][1]) * Age.JOUR * (0.75 if sait("A5") else 1.0) * (Age3.ECRITURE if sait("3B1") else 1.0) * (Age4.PRESSE if sait("4B3") else 1.0)


## La même, si on la lance maintenant : le Grand projet en attend une.
func duree_prevue(quoi: String) -> float:
	return duree(quoi) * (Age6.PROJET if bureaux.projet and Bureaux.recherche(quoi) else 1.0)


## La même, pour ce qui est déjà dans une file.
func duree_de(e: Dictionary) -> float:
	return duree(e.quoi) * (Age6.PROJET if e.get("vite", false) else 1.0)


## Ce qui manque en réserve pour payer : « Il manque 30 bois et 10 pierre. » ; vide si tout y est.
func manque_pour(prix: Dictionary) -> String:
	var l := []
	for r in prix:
		if gens.stock[r] < prix[r]:
			l.append("%s %s" % [milliers(prix[r] - gens.stock[r]), nom_res(r, prix[r] - gens.stock[r])])
	return "Il manque %s." % " et ".join(l) if not l.is_empty() else ""


## Ce qui se récolte, et ce que l'on y fait ; dès l'Âge V, les rochers donnent du minerai.
static func gisement(genre: String) -> Array:
	return ["Affleurement de minerai", "Extraire du minerai de fer"] if genre == "pierre" and fer else [Monde.GENRES[genre].nom, Monde.GENRES[genre].faire]


## « 12 pierre et 3 bois »
static func dire_prix(prix: Dictionary) -> String:
	return " et ".join(prix.keys().map(func(r): return "%s %s" % [milliers(prix[r]), nom_res(r, prix[r])]))


## Comme on l'écrit après un nombre : « 40 bois », « 3 tissus », « 20 pièces », « 50 fer ».
static func nom_res(r: String, n := 1) -> String:
	if r == "pierre" and fer:
		return "acier" if acier else "fer"
	if r == "bois" and charbon:
		return "charbon"
	if r == "petrole":
		return "pétrole"
	if r == "or" and monnaie:
		return "pièce" + ("s" if n > 1 else "")
	return r + ("s" if n > 1 and r in ["poterie", "tissu", "bien", "livre"] else "")


## « du bois », « de l'acier » : ce qui manque à un atelier.
static func du(r: String) -> String:
	return {"bois": "du charbon" if charbon else "du bois", "pierre": ("de l'acier" if acier else "du fer") if fer else "de la pierre", "nourriture": "du lin et de la laine"}[r]


func _payer(prix: Dictionary, sens := -1) -> void:
	for r in prix:
		gens.stock[r] += int(prix[r]) * sens


# --- Bâtir ---------------------------------------------------------------------------------

## Raison de ne pas pouvoir bâtir ici ; vide si l'endroit convient.
func refus(type: String, p: Vector2, tour := 0.0) -> String:
	var demi: float = Age2.BATIMENTS[type].demi
	var large := etendue(Age2.BATIMENTS[type], tour)
	if absf(p.x) > monde.cote * 0.5 - demi - 4.0 or absf(p.y) > monde.cote * 0.5 - demi - 4.0:
		return "Trop près du bord de la carte"
	if p.distance_to(monde.site) > territoire():
		return "Hors du territoire : à moins de %d m %s" % [int(territoire()), de_la_maison()] + ("" if sait("3A1") else ". L'administration territoriale le double")
	var tire: String = Age6.EXTRAIT[type][0] if Age6.EXTRAIT.has(type) else ""
	var dessus := tire != "" and royaume.sous(tire, p)
	if tire != "" and not dessus and not contrats.signe(tire):
		return "À bâtir sur un gisement de %s, ou n'importe où avec un contrat de %s" % [LIVRES[tire], LIVRES[tire]]
	for res in LIVRES:
		if not (dessus and res == tire) and royaume.gisements(res).any(func(q): return absf(q.x - p.x) < large.x + Age5.CHARBON_R and absf(q.y - p.y) < large.y + Age5.CHARBON_R):
			return "Un gisement de %s : la place est gardée pour %s" % [LIVRES[res], Age6.LA[res]]
	if gens.combat.repaire.debout() and p.distance_to(gens.combat.repaire.pos) < Age3.REPAIRE_LIBRE:
		return "À %d m au moins du repaire des pillards" % int(Age3.REPAIRE_LIBRE)
	for b in batiments.values():
		var d: Vector2 = (b.pos - p).abs()
		var e := large + cotes(b)
		if d.x < e.x - 0.1 and d.y < e.y - 0.1:
			return "Trop près d'un autre bâtiment"
	var bas := INF
	var haut := -INF
	var c := monde.maille(p)
	var k := Vector2i((large / Monde.PAS).floor())
	for z in range(-k.y, k.y + 1):
		for x in range(-k.x, k.x + 1):
			var m := c + Vector2i(x, z)
			var q := monde.centre(m)
			if routes.mailles.has(m) and type != "palissade":
				return "Une route passe ici"
			if vapeur.rails.has(m):
				return "La voie ferrée passe ici"
			if not monde.libre(m):
				return "Il y a un obstacle" if monde.terre_ferme(q) else "Le terrain ne convient pas"
			var h: float = monde.sol.call(q.x, q.y)
			bas = minf(bas, h)
			haut = maxf(haut, h)
	if haut - bas > 0.4 and not dessus:   # la mine, elle, a ses fondations
		return "Le terrain est trop en pente"
	if type == "gare" and not vapeur.degage(p, orienter(type, p)):
		return "Il faut de la place pour la voie, derrière la gare, à gauche ou à droite"
	if type == "bourg":
		if p.distance_to(monde.site) < Age3.BOURG_LOIN:
			return "Trop près : un village se bâtit à %d m au moins %s" % [int(Age3.BOURG_LOIN), de_la_maison()]
		if batiments.values().any(func(b): return b.type == "bourg" and b.pos.distance_to(p) < Age3.BOURG_LOIN):
			return "À %d m au moins d'un autre village" % int(Age3.BOURG_LOIN)
	if type in AU_BORD and monde.vers_l_eau(p, 13.0) == Vector2.ZERO:
		return "À bâtir au bord de l'eau"
	if type == "chantier_naval" and monde.eau_pres(p, QUAI_R) == Vector2.INF:
		return "L'eau est trop basse ici pour un navire"
	if type == "prairie" and _ferme_pour(p).is_empty():
		return "À moins de %d m d'une ferme d'élevage sans prairie" % int(Age.PRAIRIE_LOIN)
	return ""


## Le centre du terrain tombe au milieu d'une maille des chemins. Une mine et un puits vont droit sur le gisement tout proche.
func caler(p: Vector2, type := "") -> Vector2:
	var q := royaume.pres(Age6.EXTRAIT[type][0], p, AIMANT) if Age6.EXTRAIT.has(type) else Vector2.INF
	return q if q != Vector2.INF else monde.centre(monde.maille(p))


## Demi-côtés du terrain d'un bâtiment, le long de x et de y : un carré, sauf la ferme, plus large que profonde.
func cotes(b: Dictionary) -> Vector2:
	return etendue(infos(b), float(b.get("tour", 0.0)))


static func etendue(info: Dictionary, tour: float) -> Vector2:
	var c := Vector2(info.get("front", info.demi), info.demi)
	return c if absf(cos(tour)) > 0.7 else Vector2(c.y, c.x)


## Il remplit son terrain, collé à la route et à ses voisins : on en fait le tour, on ne le traverse pas.
func rempli(b: Dictionary) -> bool:
	return infos(b).barre > 0.0 and not b.type in ["tente", "palissade"]


## À d m devant sa façade.
func devant(b: Dictionary, d := 1.0) -> Vector2:
	return Vector2(b.pos) + Vector2(sin(b.tour), cos(b.tour)) * (float(infos(b).demi) + d)


## Un camp de pêche, un aqueduc regardent l'eau ; les autres, la route qui les longe. D'un quart de tour à l'autre : les terrains restent alignés.
func orienter(type: String, p: Vector2) -> float:
	if type in AU_BORD:
		var u := monde.vers_l_eau(p, 13.0)
		return snappedf(atan2(u.x, u.y), PI * 0.5) if u != Vector2.ZERO else 0.0
	var info: Dictionary = Age2.BATIMENTS[type]
	var mieux := 0.0
	if info.barre == 0.0 or info.has("front") or type in ["tente", "palissade"]:
		return mieux
	var nb := 0
	for tour: float in [0.0, PI, PI * 0.5, -PI * 0.5]:
		var n := _longe(info, p, tour)
		if n > nb:
			nb = n
			mieux = tour
	return mieux


## Mailles de route le long de sa façade, s'il est tourné ainsi.
func _longe(info: Dictionary, p: Vector2, tour: float) -> int:
	var u := Vector2i(roundi(sin(tour)), roundi(cos(tour)))
	var k := floori(float(info.demi) / Monde.PAS)
	return range(-k, k + 1).filter(func(t): return routes.mailles.has(monde.maille(p) + u * (k + 1) + Vector2i(u.y, u.x) * t)).size()


## La route passe derrière ou sur le côté : il se tourne vers elle. Rend vrai s'il a tourné.
func _faire_face(b: Dictionary) -> bool:
	if not rempli(b) or b.type in AU_BORD or b.type == "gare" or infos(b).has("front") or _longe(infos(b), b.pos, b.tour) > 0:
		return false
	var tour := orienter(b.type, b.pos)
	if is_equal_approx(tour, b.tour):
		return false
	b.tour = tour
	return true


## Ce que ses murs barrent, posé (1) ou retiré (−1).
func _barrer(b: Dictionary, sens := 1) -> void:
	var info := infos(b)
	if b.n == 0:
		monde.barrer_camp(sens)
	elif info.barre > 0.0:
		monde.bloquer(b.pos, info.demi if rempli(b) else info.barre, sens, rempli(b))


func _ferme_pour(p: Vector2) -> Dictionary:
	var prises := batiments.values().filter(func(b): return b.type == "prairie").map(func(b): return b.ferme)
	var mieux := {}
	for f in finis("ferme"):
		var d: float = f.pos.distance_to(p)
		if d < Age.PRAIRIE_LOIN and not f.n in prises and (mieux.is_empty() or d < mieux.pos.distance_to(p)):
			mieux = f
	return mieux


## Pose le chantier et le paie. Rend le bâtiment, ou rien (dire pourquoi : verrou, manque_pour, refus).
## plus : ce qui le distingue des autres du même type (une longueur de palissade a son sens et sa porte) ; pour : voir refus.
func fonder(type: String, p: Vector2, plus := {}) -> Dictionary:
	p = caler(p, type)
	var prix := prix_bat(type)
	if verrou(type) != "" or manque_pour(prix) != "" or refus(type, p, plus.get("tour", 0.0)) != "" or (type == "tente" and batiments.has(0)):
		return {}
	var b := _neuf(_suivant if type != "tente" else 0, type, p, orienter(type, p))
	if type == "gare" and not vapeur.poser_la_voie(b):
		_dire("sans_voie")
		return {}
	_payer(prix)
	b.paye = prix
	b.merge(plus, true)
	if se_refait(type):   # neuf : déjà dans les matières de l'âge
		b.refait = age
	if type == "prairie":
		b.ferme = _ferme_pour(p).n
	return _planter(b)


## Un bâtiment sort de terre dans une zone, qui a payé pour lui.
func pousser(type: String, p: Vector2, tour: float) -> Dictionary:
	var b := _neuf(_suivant, type, caler(p), tour)
	if se_refait(type):
		b.refait = age
	return _planter(b)


## Le champ de cette ferme : compris dans son prix, il lui appartient.
func semer(b: Dictionary, p: Vector2) -> Dictionary:
	var c := _neuf(_suivant, "parcelles", caler(p), b.tour)
	c.chez = b.n
	return _planter(c)


func _planter(b: Dictionary) -> Dictionary:
	b.route = _touchee(b)
	batiments[b.n] = b
	_suivant += int(b.n > 0)
	var p: Vector2 = b.pos
	if b.n == 0:   # le milieu du camp est là où on le pose
		monde.site = p
		_barrer(b)
		for o in [[p + Monde.TENTE, Monde.TENTE_R], [p + Monde.FEU, Monde.FEU_R]]:
			gens.degager(o[0], o[1])
			monde.ecarter_betes(o[0], o[1])
			if charrette.get("par", 0) == 0 and not charrette.is_empty() and charrette.pos.distance_to(o[0]) < o[1] + 1.0:
				charrette.pos = monde.autour(o[0], o[1] + 2.0, charrette.pos)
	elif infos(b).barre > 0.0:
		_barrer(b)
		if rempli(b):
			gens.degager(p, infos(b).demi, b)
			monde.ecarter_betes(p, infos(b).demi * 1.3)   # jusqu'aux coins, ou presque
		else:
			gens.degager(p, infos(b).barre)
			monde.ecarter_betes(p, infos(b).barre)
	zones.perimer()
	if b.type != "palissade" and batiments.values().any(func(q): return q.type == "palissade"):
		monde.calculer_zones()   # ce bâtiment ferme peut-être un passage
	_dire("chantier", {"b": b})
	return b


## Longueurs de palissade pour aller de a vers b, dans l'une des huit directions : [place, tour, étirement,
## porte]. Une porte s'ouvre au milieu d'une ligne assez longue, et là où passe une route : le village n'est
## jamais fermé aux siens.
func ligne(a: Vector2, b: Vector2) -> Array:
	var ca := monde.maille(a)
	var d := Vector2(monde.maille(b) - ca)
	var sens := snappedf(d.angle(), PI * 0.25)
	var pas := Vector2i(roundi(cos(sens)), roundi(sin(sens)))
	var n := 1 + (roundi((absf(d.x) + absf(d.y)) * 0.5) if pas.x != 0 and pas.y != 0 else int(maxf(absf(d.x), absf(d.y))))
	var l := []
	for k in n:
		@warning_ignore("integer_division")
		l.append([monde.centre(ca + pas * k), -sens, Vector2(pas).length(), (n >= Age2.PORTE_DES and k == n / 2) or routes.mailles.has(ca + pas * k)])
	return l


## Pose cette ligne, là où l'endroit convient et tant qu'il y a de quoi payer. Rend les chantiers.
func palisser(a: Vector2, b: Vector2) -> Array:
	var out := []
	for e in ligne(a, b):
		var q := fonder("palissade", e[0], {"tour": e[1], "etire": e[2], "porte": e[3]})
		if not q.is_empty():
			out.append(q)
	if not out.is_empty():
		monde.calculer_zones()
	return out


## nb personnes y travaillent pendant dt : comme dans Age of Empires, à deux on va 4/3 fois plus
## vite, à quatre 2 fois plus vite.
func batir(b: Dictionary, nb: int, dt: float) -> void:
	if b.fini or nb <= 0:
		return
	if b.n == 0 and not charrette_a(b):
		if not gens.vient(b):
			_dire("sans_materiaux", {"b": b})
		return
	b.fait = minf(1.0, b.fait + dt * (nb + 2) / 3.0 / float(infos(b).temps))
	if b.fait >= 1.0:
		b.fini = true
		b.erase("abime")
		if b.type == "ferme":   # une prairie laissée sans ferme la retrouve
			for q in batiments.values():
				if q.type == "prairie" and q.ferme == 0 and prairie_de(b).is_empty() and q.pos.distance_to(b.pos) < Age.PRAIRIE_LOIN:
					q.ferme = b.n
		if b.type == "marche":
			_elever_la_halle()
		if b.n == 0:
			charrette.pleine = false
			for r in charrette.get("vivres", {}):
				garder(r, int(charrette.vivres[r]))
			ouvrir_routes()
		_dire("bati", {"b": b})


## Avec les Réseaux marchands, un marché devient la Grande Halle : celui où on les a cherchés, sinon le plus
## ancien. Il n'y en a qu'une ; quand elle est démolie, un autre marché prend sa suite.
func _elever_la_halle(b := {}) -> void:
	if not sait("4A2") or not finis("halle").is_empty():
		return
	var l := [b] if not b.is_empty() and b.type == "marche" else finis("marche")
	if not l.is_empty():
		l[0].halle = true
		_dire("halle", {"b": l[0]})


## Personnes qui bâtissent en ce moment.
func occupes_au(b: Dictionary) -> int:
	return gens.occupes(b.n, "batir")


## Chantier : annulé et remboursé. Bâtiment terminé : démoli, sans remboursement.
func retirer(b: Dictionary) -> void:
	if b.get("chez", 0) > 0 and batiments.has(b.chez):   # une ferme et son champ ne vont pas l'un sans l'autre
		b = batiments[b.chez]
	if not batiments.has(b.n) or (b.n == 0 and b.fini):
		return
	for i in range(b.file.size() - 1, -1, -1):
		annuler(b, i)
	if not b.fini:
		_payer(b.paye, 1)
	batiments.erase(b.n)
	zones.perimer()
	_barrer(b, -1)
	for a in monde.animaux:   # ses bêtes : un autre enclos, sinon elles repartent
		if a.lieu == b.n:
			_loger_bete(a, _place_libre(a))
		if a.piege == b.n:
			a.piege = 0
	for q in batiments.values():
		if q.type == "prairie" and q.ferme == b.n:
			q.ferme = 0
	match b.type:
		"camp_peche": gens.sans_bateau(b.n)
		"marche": _elever_la_halle()
		"gare": vapeur.deposer(b.n)
		"fermette", "logis", "boutique", "fabrique", "bureau":
			zones.deloger(b)
			if batiments.has(b.champ) and b.champ > 0:
				var champ: Dictionary = batiments[b.champ]
				champ.erase("chez")
				retirer(champ)
		"menuiserie":   # ses chariots vont à une autre, sinon on en récupère la moitié
			var autres := finis("menuiserie")
			if not autres.is_empty():
				autres[0].chariots += b.chariots
			else:
				for r in Age2.COMMANDES.chariot.prix:
					@warning_ignore("integer_division")
					gens.stock[r] += Age2.COMMANDES.chariot.prix[r] * b.chariots / 2
	_dire("retire", {"b": b})


# --- Rechercher, accueillir, préparer ----------------------------------------------------------

## Une évolution se cherche une seule fois, dans un seul bâtiment.
func en_recherche(code: String) -> bool:
	return batiments.values().any(func(b): return b.file.any(func(e): return e.quoi == code))


## Avancement d'une recherche, 0 à 1.
func avance(code: String) -> float:
	for b in batiments.values():
		for e in b.file:
			if e.quoi == code:
				return clampf(e.t / duree_de(e), 0.0, 1.0)
	return 0.0


func population_max() -> int:
	return Age.POPULATION_MAX if age == 1 else Age2.POPULATION_MAX


## Pourquoi on ne peut pas lancer cela ici ; vide si c'est possible.
func empeche(b: Dictionary, quoi: String) -> String:
	if not b.fini:
		return "Le bâtiment n'est pas terminé"
	if not en_service(b):
		return "Inactif : " + defaut(b)
	if quoi == "personne":
		if _complet() != "":
			return _complet()
	elif Age2.COMMANDES.has(quoi):
		if Age2.COMMANDES[quoi].demande != "" and not sait(Age2.COMMANDES[quoi].demande):
			return "Demande : " + nom(Age2.COMMANDES[quoi].demande)
		if arrive(quoi) and _complet(combien(quoi)) != "":
			return _complet(combien(quoi))
		if quoi == "bateau" and _places_a_quai() <= _attendus("bateau"):
			return "Il faut un camp de pêche : %d bateaux par camp" % Age2.BATEAUX
		if quoi == "chariot" and _a_atteler().size() <= _attendus("chariot"):
			return "Il faut une bête apprivoisée et adulte, dans un enclos"
		if quoi.begins_with("caravane>") and cite.du_marche(b.n).size() + b.file.filter(func(e): return e.quoi.begins_with("caravane>")).size() >= Age3.CARAVANES:
			return "%d caravanes au plus par marché" % Age3.CARAVANES
		if quoi.begins_with("navire>") and cite.flotte(b.n).size() + b.file.filter(func(e): return e.quoi.begins_with("navire>")).size() >= Age4.NAVIRES:
			return "%d navires au plus par %s" % [Age4.NAVIRES, str(infos(b).nom).to_lower()]
		if quoi.begins_with("galion>"):
			if not quoi.get_slice(">", 1) in royaume.regions:
				return "Port inconnu : un explorateur doit d'abord le trouver"
			if cite.flotte(b.n, "galion").size() + b.file.filter(func(e): return e.quoi.begins_with("galion>")).size() >= Age5.GALIONS:
				return "%d galions au plus par grand arsenal naval" % Age5.GALIONS
		for x in [["camion", Age6.CAMIONS, "camions au plus par usine mécanique"], ["train", Age6.TRAINS, "train au plus par gare"]]:
			if quoi.begins_with(x[0] + ">") and cite.convois_de(b.n, x[0]).size() + b.file.filter(func(e): return e.quoi.begins_with(x[0] + ">")).size() >= x[1]:
				return "%d %s" % [x[1], x[2]]
		if quoi == "explorateur" and royaume.refuse_explorateur() != "":
			return royaume.refuse_explorateur()
		if quoi.begins_with("alliance>"):
			if cite.allie == quoi.get_slice(">", 1):
				return "Vous êtes déjà alliés"
			if batiments.values().any(func(q): return q.file.any(func(e): return e.quoi.begins_with("alliance>"))):
				return "Des envoyés sont déjà en route"
	elif quoi == Age2.PASSAGE:
		if not SUIVANT.has(age):
			return "L'âge suivant n'est pas encore dans le jeu"
		if en_recherche(quoi):
			return "Recherche en cours"
		if crise.en_cours():   # la recherche a été annulée en pleine crise
			return "Attendez la fin de la crise"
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
	var manque_ := manque_pour(prix_de(quoi))
	if manque_ == "" and quoi == Age2.PASSAGE and age == 2:   # payer ne doit pas entamer la réserve : la recherche attendrait
		var garde: int = Age3.reserve(gens.nombre()) + int(prix_de(quoi).nourriture) - int(gens.stock.nourriture)
		if garde > 0:
			return "Il manque %d nourriture : %d jours doivent rester une fois le passage payé." % [garde, Age3.RESERVE_JOURS]
	return manque_


## Quelqu'un viendra au village : une personne, une famille ou un combattant.
static func arrive(quoi: String) -> bool:
	return quoi in ["personne", "famille"] or Age2.COMBATTANTS.has(quoi)


## Combien de personnes viennent ainsi.
static func combien(quoi: String) -> int:
	return Age2.FAMILLE if quoi == "famille" else int(arrive(quoi))


## Pourquoi nb personnes de plus ne peuvent pas venir ; vide s'il y a la place.
func _complet(nb := 1) -> String:
	var n := nb
	for b in batiments.values():
		for e in b.file:
			n += combien(e.quoi)
	if n + gens.nombre() > population_max():
		return "%d personnes au plus %s" % [population_max(), "à l'Âge I" if age == 1 else "pour l'instant"]
	if n + a_loger() > logements():
		return "Il n'y a plus de place : bâtissez %s" % ("un abri ou une hutte" if age == 1 else "une maison")
	return ""


func _attendus(quoi: String) -> int:
	var n := 0
	for b in batiments.values():
		n += b.file.filter(func(e): return e.quoi == quoi).size()
	return n


## Lance une recherche ou l'arrivée d'une personne ; payé tout de suite, rendu si l'on annule.
func lancer(b: Dictionary, quoi: String) -> bool:
	if empeche(b, quoi) != "":
		return false
	var prix := prix_de(quoi)
	_payer(prix)
	b.file.append({"quoi": quoi, "t": 0.0, "paye": prix.duplicate()})
	if bureaux.projet and Bureaux.recherche(quoi):   # le Grand projet attendait celle-ci
		bureaux.projet = false
		b.file[-1].vite = true
	if quoi == Age2.PASSAGE and age == 3:
		crise.commencer()
	return true


func annuler(b: Dictionary, i: int) -> void:
	if i < 0 or i >= b.file.size():
		return
	_payer(b.file[i].paye, 1)
	if b.file[i].get("vite", false):   # le Grand projet servira à une autre
		bureaux.projet = true
	if b.file[i].quoi == Age2.PASSAGE:   # une crise traversée ne sert qu'une fois
		crise.tenue = false
	b.file.remove_at(i)


## La crise est perdue : la recherche du passage s'arrête, et son prix est rendu.
func renoncer_au_passage() -> void:
	for b in batiments.values():
		for i in range(b.file.size() - 1, -1, -1):
			if b.file[i].quoi == Age2.PASSAGE:
				annuler(b, i)


## Un aqueduc en service, et chaque logement en accueille la moitié en plus.
func logements() -> int:
	var n := 0
	var fois := Age3.EAU if eau() else 1.0
	for b in batiments.values():
		if en_service(b):
			n += int(infos(b).loge * fois)
	return n


func eau() -> bool:
	return sait("3D2") and not actifs("aqueduc").is_empty()


## Personnes à loger dans ces logements : celles qui ne sont pas installées chez elles.
func a_loger() -> int:
	return gens.nombre() - gens.chez_eux() - gens.gens.filter(func(p): return p.equipe != "").size()   # une équipe loge dans son bâtiment


## Nourriture que le camp sait garder.
func plafond() -> int:
	var grenier := 1 if actifs("grenier").is_empty() else 2 * (Age3.GRENIER if age >= 3 else 1)
	return Age.RESERVE_NOURRITURE * grenier * (Age2.RESERVE if sait("2A3") else 1) + Age3.BOURG_GARDE * actifs("bourg").size()


## Range ce que l'on rapporte ou reçoit ; rend ce qui a pu être gardé.
func garder(res: String, n: int) -> int:
	var avant: int = gens.stock[res]
	gens.stock[res] = maxi(avant, mini(avant + n, plafond())) if res == "nourriture" else avant + n
	return gens.stock[res] - avant


# --- Ce que changent les évolutions ------------------------------------------------------------

func capacite(genre: String) -> int:
	var c := 10.0
	match genre:
		"arbre", "pierre": c *= (1.5 if sait("A1") else 1.0) * (2.0 if sait("A4") else 1.0)
		"viande", "poisson", "baies", "lait": c *= 2.0 if sait("A2") else 1.0
		"grain": c *= (2.0 if sait("A4") else 1.0) * (2.0 if sait("2C1") else 1.0)
	return int(c)


## Ce qu'un chariot porte, en charges d'une personne.
func charges() -> int:
	return Age2.CHARGES * (Age4.COLLIER if sait("4D1") else 1)


## Ce que nourrit ce grain : le moulin le moud sans prendre de bras.
func moudre(grain: float) -> float:
	return grain * (Age4.MOULIN if moulin else 1.0)


## Ce que devient une charge à l'arrivée au dépôt : le grain passe au moulin, le minerai à la fonderie.
func transformer(genre: String, n: int) -> int:
	return roundi(moudre(n)) if genre == "grain" else (n * Age5.FONDERIE if genre == "pierre" and fonderie else n)


## Unités récoltées par seconde et par personne.
func cadence(genre: String) -> float:
	var c := 1.5 if sait("A1") else 1.0
	if genre == "baies" and sait("C1"):
		c *= 1.25
	if genre == "grain" and sait("E3"):   # une personne fait le travail de deux
		c *= 2.0
	if genre in ["arbre", "pierre"]:
		c *= (Age2.RECOLTE if sait("2C3") else 1.0) * (Age3.FER if sait("3A3") else 1.0)
	if genre == "pierre" and sait("4A3"):
		c *= Age4.FER
	if genre == "pierre" and sait("6A1"):
		c *= Age6.VAPEUR
	if genre == "grain" and sait("3D4"):
		c *= Age3.ARAIRE
	return c


## Points de vie d'une personne en bonne santé ; p : celle-ci, qui peut être un combattant.
func vie_max(p = null) -> int:
	var vie: float = Age2.COMBATTANTS[p.arme].vie if p != null and p.arme != "" else gens.VIE
	if p != null and p.arme in Age4.SIEGE:
		vie *= vapeur.acier()
	elif sait("4E2") and p != null and p.arme != "":
		vie *= Age4.PROTECTION
	return roundi(vie * (Age2.VIE if sait("2C2") else 1.0))


## Ce que retire une lance ou une flèche.
func degats() -> float:
	return Age2.DEGATS if sait("2E2") else 1.0


## Secondes entre deux coups de cette arme : les fusils et les mousquets tirent deux fois plus vite avec les Armes à répétition.
func coup_s(a: Dictionary) -> float:
	return float(a.coup_s) / (Age6.CADENCE if a.get("jet", "") == "balle" and sait("6E1") else 1.0)


## Portée de cette arme (m) ; un canon rayé tire plus loin.
func portee_de(a: Dictionary) -> float:
	return float(a.portee) * portee() * (Age6.RAYURE if sait(a.get("raye", "")) else 1.0)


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

## Où rapporter ce genre de charge depuis p : [bâtiment, point]. La grande tente reçoit tout ; avant elle, c'est la charrette.
func depot(p: Vector2, genre: String, voulu := -1) -> Array:
	if not monte():
		return [{}, monde.autour(charrette.pos, 1.8, p)]
	var mieux: Dictionary = batiments[0]
	var dmin := INF
	for b in batiments.values():
		if not en_service(b) or not genre in infos(b).depots:
			continue
		var d := p.distance_to(centre(b)) - rayon_depot(b)
		if b.n == voulu:
			d = -INF
		if d < dmin and monde.zone(p) == monde.zone(aupres(b, p)):
			dmin = d
			mieux = b
	return [mieux, aupres(mieux, p)]


func centre(b: Dictionary) -> Vector2:
	return b.pos + Monde.TENTE if b.type == "tente" else b.pos


func rayon_depot(b: Dictionary) -> float:
	if b.type == "tente":
		return Monde.DEPOT_R
	return float(infos(b).demi) + AU_MUR if rempli(b) else float(infos(b).barre) + 1.0


## Où se tenir pour y déposer, y entrer ou l'attaquer, en venant de p.
func aupres(b: Dictionary, p: Vector2) -> Vector2:
	if not rempli(b):
		return monde.autour(centre(b), rayon_depot(b), p)
	var q := au_mur(b, p, monde.zone(p))
	return q if q != Vector2.INF else au_mur(b, p)


## La place libre la plus près de p, au pied de ses murs ; z : dans ce morceau de terre ; pris : pas à côté de celles-là.
func au_mur(b: Dictionary, p: Vector2, z := 0, pris := []) -> Vector2:
	var demi: float = infos(b).demi
	var mieux := Vector2.INF
	var dmin := INF
	for cote in 4:
		var u := Vector2.from_angle(cote * PI * 0.5)
		var v := u.orthogonal()
		var la := clampf((p - b.pos).dot(v), 0.4 - demi, demi - 0.4)   # juste en face, puis tout le long
		for t: float in [la] + range(floori(demi)).map(func(k): return k * 2.0 + 1.0 - demi):
			var q := Vector2(b.pos) + u * (demi + AU_MUR) + v * t
			var d := q.distance_to(p)
			if d < dmin and monde.libre(monde.maille(q)) and (z == 0 or monde.zone(q) == z) and not pris.any(func(o): return o.distance_to(q) < 0.85):
				dmin = d
				mieux = q
	return mieux


## Où se tenir pour bâtir ou soigner les bêtes : autour ; pour fabriquer : devant ; pour cultiver : dans le champ.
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
	if rempli(b):   # à l'atelier : devant la façade
		return au_mur(b, devant(b) if b.fini and objet_de(b.type) != "" else de, z, pris)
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
	moulin = sait("4B2") and not actifs("grenier").is_empty()
	fonderie = sait("5A1") and not actifs("metallurgie").is_empty()
	for b in batiments.values():
		if not en_service(b):
			continue
		if not b.file.is_empty():
			_avancer_file(b, dt)
		match b.type:
			"parcelles": _pousser(b, dt)
			"ferme": _elever(b, dt)
			"enclos": _apprivoiser(b, dt)
			"piege": _guetter(b)
			"chateau": chateaux.avancer(b, dt)
	if age >= 3:
		cite.avancer(dt)
		zones.avancer(dt)
		crise.avancer(dt)
		rues.avancer(dt)
	if age >= 4:
		commerce.avancer(dt)
	if age >= 5:
		contrats.avancer(dt)
		royaume.avancer(dt)
		industrie.avancer(dt)
	if age >= 6:
		vapeur.avancer(dt)
		bureaux.avancer(dt)
		equipes.avancer(dt)
	if sait("2A2"):
		laine = minf(Age2.LAINE_MAX, laine + tondues() * Age2.LAINE_MIN * dt / 60.0)


## Bêtes d'élevage qui donnent de la laine.
func tondues() -> int:
	return actifs("ferme").reduce(func(n, f): return n + betes(f).filter(func(a): return adulte(a) and privee(a)).size(), 0)


# --- Ateliers ------------------------------------------------------------------------------------

## Ce que l'on fabrique ici : « poterie », « tissu », « bien », « livre », ou rien.
static func objet_de(type: String) -> String:
	return {"poterie": "poterie", "tissage": "tissu", "echoppe": "bien", "imprimerie": "livre", "manufacture_tissus": "tissu", "fabrique": "bien"}.get(type, "")


## Ce que coûte un des objets que l'on fait ici ; au tissage, c'est la laine de vos bêtes.
static func matieres(type: String) -> Dictionary:
	return {} if type == "tissage" else (Age4.BIENS[objet_de(type)].matieres if Age4.BIENS.has(objet_de(type)) else {"bois": Age2.CUISSON})


## Une manufacture : on y travaille à l'intérieur, à plusieurs.
func grand(b: Dictionary) -> bool:
	return infos(b).has("places")


## Personnes qui y fabriquent, au plus. Personne dans un simple dépôt.
func par_atelier(b: Dictionary) -> int:
	return 0 if Age6.EXTRAIT.has(b.type) and not vapeur.creuse(b) else infos(b).get("places", infos(b).get("equipe", Age2.PAR_ATELIER))


## Ce que chacun y fait, par rapport à un artisan de l'Âge IV.
func rendement(b: Dictionary) -> float:
	if Age6.EXTRAIT.has(b.type):       # la mine est née avec la vapeur : son nombre en tient compte
		return 1.0
	if b.type == "bureau":
		return bureaux.rendement()
	return vapeur.force(b) * (Age5.MECANISMES if sait("5A2") else 1.0) * (Age5.MANUFACTURE if grand(b) else 1.0) * (Age5.TISSER if sait("5B3") and objet_de(b.type) == "tissu" else 1.0) * industrie.elan()


## Combien l'on garde de cet objet, au plus.
func garde(objet: String) -> int:
	var n := Age2.OBJETS_MAX
	for type in ["echoppe", "manufacture_tissus"]:
		if objet_de(type) == objet:
			n += Age5.MAGASIN * actifs(type).filter(grand).size()
	return n


## Ce qui manque pour en fabriquer un de plus ; vide si l'on peut.
func manque_atelier(b: Dictionary) -> String:
	if b.type == "fabrique":
		return industrie.manque()
	if b.type == "bureau":
		return bureaux.manque()
	if Age6.EXTRAIT.has(b.type):
		return "" if vapeur.creuse(b) else "un gisement"
	var objet := objet_de(b.type)
	if gens.stock[objet] >= garde(objet):
		return "de la place"
	if b.type == "tissage":
		return "de la laine" if laine < 1.0 else ""
	var d := matieres(b.type)
	for r in d:
		if gens.stock[r] < d[r]:
			return du(r)
	return ""


func fabriquer(b: Dictionary) -> bool:
	if b.type == "fabrique":
		return industrie.fabriquer(b)
	if b.type == "bureau":
		return bureaux.servir(b)
	if Age6.EXTRAIT.has(b.type):
		return vapeur.extraire(b)
	var coule := vapeur.fondre(b)
	if manque_atelier(b) != "":        # la réserve de biens est pleine : le haut fourneau, lui, continue
		return coule
	vapeur.chauffer(b)
	var objet := objet_de(b.type)
	if b.type == "tissage":
		laine -= 1.0
	_payer(matieres(b.type))
	gens.stock[objet] += 1
	if objet == "tissu":
		industrie.tissus[-1] += 1
	return true


## Rangs de la file qui avancent en ce moment : le premier et, au bâtiment principal avec la Comptabilité,
## un second. Jamais deux arrivées à la fois : c'est une recherche de plus, pas un second accueil.
func en_cours(b: Dictionary) -> Array:
	if b.file.is_empty():
		return []
	if b.type == "tente" and sait("2D1"):
		for i in range(1, b.file.size()):
			if not arrive(b.file[0].quoi) or not arrive(b.file[i].quoi):
				return [0, i]
	return [0]


## Ce que ce rang de la file attend pour avancer ; vide si rien ne l'arrête.
func attend(b: Dictionary, rang := 0) -> String:
	if rang >= b.file.size():
		return ""
	if not en_service(b):
		return "une route"
	if arrive(b.file[rang].quoi):
		return "une place libre" if a_loger() + combien(b.file[rang].quoi) > logements() else ""   # l'abri a été démoli
	match b.file[rang].quoi:
		"bateau": return "une place dans un camp de pêche" if _places_a_quai() == 0 else ""
		"chariot": return "une bête apprivoisée" if _a_atteler().is_empty() else ""
		Age2.PASSAGE:
			if crise.en_cours() and b.file[rang].t >= duree_de(b.file[rang]) - 1.0:
				return "la fin de la crise"
			return attend_passage()
	return ""


func _avancer_file(b: Dictionary, dt: float) -> void:
	var rangs := en_cours(b)
	rangs.reverse()   # du dernier au premier : ce qui sort ne décale pas l'autre
	for i in rangs:
		var e: Dictionary = b.file[i]
		if attend(b, i) != "":
			continue
		e.t += dt
		if e.t >= duree_de(e):
			b.file.remove_at(i)
			_aboutir(b, e.quoi)


func _aboutir(b: Dictionary, quoi: String) -> void:
	match quoi:
		"personne": _dire("arrivee", {"p": gens.accueillir(b), "b": b, "nb": 1})
		"famille":
			var premier = gens.accueillir(b)
			for _k in Age2.FAMILLE - 1:
				gens.accueillir(b)
			_dire("arrivee", {"p": premier, "b": b, "nb": Age2.FAMILLE})
		Age2.PASSAGE: _passer()
		"explorateur": cite.atteler(b, royaume.prochaine(), false, "explorateur")
		"bateau":
			var camps := _ports().filter(func(c): return c.bateaux < Age2.BATEAUX)
			camps.sort_custom(func(x, y): return x.pos.distance_to(b.pos) < y.pos.distance_to(b.pos))
			camps[0].bateaux += 1
			_dire("bateau", {"b": camps[0]})
		"chariot":
			var a: Dictionary = _a_atteler()[0]
			monde.atteler(a)
			b.chariots += 1
			_dire("chariot", {"b": b, "a": a})
		_:
			if arrive(quoi):
				_dire("arrivee", {"p": gens.accueillir(b, quoi), "b": b, "nb": 1})
			elif quoi.begins_with("caravane>"):
				cite.atteler(b, quoi.get_slice(">", 1))
			elif quoi.begins_with("navire>"):
				cite.atteler(b, quoi.get_slice(">", 1), true)
			elif quoi.begins_with("galion>"):
				cite.atteler(b, quoi.get_slice(">", 1), true, "galion")
			elif quoi.begins_with("camion>") or quoi.begins_with("train>"):
				cite.atteler(b, quoi.get_slice(">", 1), false, quoi.get_slice(">", 0))
			elif quoi.begins_with("alliance>"):
				cite.allier(quoi.get_slice(">", 1))
			elif Age2.COMMANDES.has(quoi):
				var donne: Array = Age2.COMMANDES[quoi].donne
				echanges[quoi.get_slice(">", 0)] += 1
				_dire("echange", {"quoi": quoi, "res": donne[0], "garde": garder(donne[0], donne[1])})
			else:
				_apprendre(quoi)
				_dire("acquis", {"code": quoi, "b": b})
				if quoi == "4A2":
					_elever_la_halle(b)


## Une évolution est connue : les bâtiments qu'elle transforme changent de forme tout de suite.
func _apprendre(code: String) -> void:
	acquis[code] = true
	_former()
	match code:
		"5A1": royaume.reveler()
		"6A1": contrats.passer_au_charbon()
		"6A5": royaume.reveler("petrole")
		"2C2":
			for p in gens.gens:
				p.vie = vie_max(p)
		"4E2", "6A2":
			for p in gens.combattants():
				p.vie = vie_max(p)
		"2D2": monde.peupler_large(Age2.AU_LARGE, Age2.LARGE_RESTE)
		"3D1": monde.paver(routes.mailles, Age3.PAVE)


func _places_a_quai() -> int:
	return _ports().reduce(func(n, c): return n + Age2.BATEAUX - c.bateaux, 0)


## Camps de pêche où un bateau peut accoster.
func _ports() -> Array:
	return actifs("camp_peche").filter(func(c): return quai(c) != Vector2.INF)


## Où ses bateaux ou ses navires accostent ; Vector2.INF si l'eau est trop basse devant ce camp de pêche.
func quai(b: Dictionary) -> Vector2:
	if not _quais.has(b.n):
		_quais[b.n] = monde.eau_pres(b.pos, QUAI_R)
	return _quais[b.n]


## Camp de pêche où prendre un bateau pour ce banc : le plus proche de p, s'il en reste un.
func bateau_pour(p: Vector2, g: Dictionary) -> Dictionary:
	var l := _ports().filter(func(c): return a_quai(c) > 0 and quai(c).distance_to(g.pos) < Age2.BATEAU_LOIN)
	l.sort_custom(func(x, y): return x.pos.distance_to(p) < y.pos.distance_to(p))
	for c in l:
		if not monde.chemin_eau(quai(c), g.pos).is_empty():
			return c
	return {}


## Bateaux qui attendent au camp de pêche.
func a_quai(b: Dictionary) -> int:
	return b.bateaux - gens.en_bateau(b.n)


## Bêtes que l'on peut atteler, celles de l'enclos le plus rempli d'abord.
func _a_atteler() -> Array:
	var l: Array = monde.animaux.filter(func(a): return a.lieu > 0 and not a.mort and adulte(a) and privee(a) and ouvert(a.lieu))
	var combien := {}
	for a in l:
		combien[a.lieu] = int(combien.get(a.lieu, 0)) + 1
	l.sort_custom(func(x, y): return combien[x.lieu] > combien[y.lieu])
	return l


## Bêtes d'un enclos ou d'une ferme.
func betes(b: Dictionary) -> Array:
	return monde.animaux.filter(func(a): return a.lieu == b.n and not a.mort)


static func adulte(a: Dictionary) -> bool:
	return a.age < 0.0 or a.age >= Age.GRANDIR_S


static func privee(a: Dictionary) -> bool:
	return a.dom >= Age.APPRIVOISER_S


## Sait-on ramener une chèvre vivante ? Avec la Domestication, l'enclos d'élevage suffit.
func sait_capturer() -> bool:
	return sait("B2") or sait("2A2")


func _apprivoiser(b: Dictionary, dt: float) -> void:
	for a in betes(b):
		if not privee(a):
			a.dom += dt * (2.0 if sait("B3") else 1.0)
			if privee(a):
				_dire("apprivoisee", {"a": a, "b": b})
		elif b.type == "enclos":   # une ferme a de la place : elle y va
			for f in actifs("ferme"):
				if betes(f).size() < Age.FERME_PLACES:
					_loger_bete(a, f)
					break


func _place_libre(a: Dictionary) -> Dictionary:
	for t in (["ferme", "enclos"] if privee(a) or sait("2A2") else ["enclos"]):
		for f in finis(t):
			if batiments.has(f.n) and betes(f).size() < (Age.FERME_PLACES if t == "ferme" else Age.ENCLOS_PLACES):
				return f
	return {}


## Enclos ouvert le plus proche de p ; vide s'il n'y a pas de place. Compte aussi les bêtes en route.
func enclos_libre(p: Vector2) -> Dictionary:
	var mieux := {}
	for t in ["enclos", "ferme"] if sait("2A2") else ["enclos"]:
		for e in actifs(t):
			var n: int = betes(e).size() + monde.animaux.filter(func(a): return a.mene > 0 and gens.but_de(a.mene) == e.n).size()
			if n < (Age.ENCLOS_PLACES if t == "enclos" else Age.FERME_PLACES) and (mieux.is_empty() or e.pos.distance_to(p) < mieux.pos.distance_to(p)):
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
	a.trajet = monde.chemin(a.pos, q, true) if a.pos.distance_to(b.pos) > a.rayon + 1.0 else PackedVector2Array([q])
	if a.trajet.is_empty():
		a.trajet = PackedVector2Array([q])


func entrer(a: Dictionary, b: Dictionary) -> void:
	_loger_bete(a, b)
	_dire("enclos", {"a": a, "b": b})


func prairie_de(f: Dictionary) -> Dictionary:
	for p in actifs("prairie"):
		if p.ferme == f.n:
			return p
	return {}


## Ce que donne la ferme par minute avec ces éleveurs : [produit, dont fourrage].
func rendement_ferme(f: Dictionary, eleveurs: int) -> Array:
	var n: int = mini(betes(f).filter(func(a): return adulte(a) and privee(a)).size(), eleveurs * par_eleveur())
	var fourrage := 0.0 if not prairie_de(f).is_empty() else Age.FOURRAGE_MIN * (0.5 if sait("D2") else 1.0)
	return [n * Age.LAIT_MIN * (Age2.ELEVAGE if sait("2A2") else 1.0), n * fourrage]


func _elever(b: Dictionary, dt: float) -> void:
	_apprivoiser(b, dt)
	var l := betes(b)
	var r := rendement_ferme(b, gens.occupes(b.n, "elever"))
	b.reserve = minf(Age.RESERVE_FERME, b.reserve + (r[0] - r[1]) * dt / 60.0)
	for a in l:
		if a.age >= 0.0 and a.age < Age.GRANDIR_S:
			a.age += dt
	@warning_ignore("integer_division")
	var couples := l.filter(func(a): return adulte(a) and privee(a)).size() / 2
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
	return Age.RECOLTE * (Age4.CHARRUE if sait("4B1") else (1.0 if b.fertile else Age.TERRE_PAUVRE)) * (1.25 if sait("C2") else 1.0) * (1.25 if sait("E1") else 1.0) * (Age2.CHAMP if sait("2A1") else 1.0) * (Age5.ROTATION if sait("5A4") else 1.0) * (Age6.ENGRAIS if sait("6D1") else 1.0) \
		* (Age2.ARROSAGE if arrose(b) else 1.0) * crise.moisson()


## Un point d'eau en service est assez près de ce champ. Deux ne donnent pas plus qu'un.
func arrose(b: Dictionary) -> bool:
	return actifs("point_eau").any(func(e): return e.pos.distance_to(b.pos) <= Age2.ARROSE_R)


## Travail d'une personne dans le champ à préparer.
func preparer(b: Dictionary, dt: float) -> void:
	if b.phase != "preparer":
		return
	b.travail += dt * (2.0 if sait("C3") else 1.0) * (Age3.ARAIRE if sait("3D4") else 1.0) / (Age.PREPARER_S * par_parcelle())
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


# --- Passage à l'âge suivant -------------------------------------------------------------------------

## Conditions du passage, sans aucun nombre d'habitants à atteindre : {nom, texte, rempli, choix, icone}. Celles qui ne sont pas au choix sont obligatoires ;
## parmi les autres, il en faut VOIES. encours : cela se joue une fois la recherche lancée.
func conditions() -> Array:
	var o := []
	var dire := func(nom_: String, texte: String, rempli: bool, icone_: String, choix := false) -> void:
		o.append({"nom": nom_, "texte": texte, "rempli": rempli, "choix": choix, "icone": icone_})
	if age == 1:
		dire.call("Garde-manger", "Un garde-manger en service", not actifs("garde_manger").is_empty(), "viande")
		dire.call("Habitation", "Une habitation en service, abri ou hutte", not (actifs("abri") + actifs("hutte")).is_empty(), "home")
		dire.call("Logements", "Assez de logements pour tous", gens.nombre() <= logements(), "groupe")
		dire.call("Voie agricole", "Parcelles et outils agricoles primitifs", not actifs("parcelles").is_empty() and sait("C3"), "epi", true)
		dire.call("Voie pastorale", "Ferme d'élevage en service", not actifs("ferme").is_empty(), "chevre", true)
	elif age == 2:
		var champs := actifs("parcelles").size() if sait("2A1") else 0
		var qui: int = gens.nombre()
		var garde := Age3.reserve(qui)
		dire.call("Savoirs du village", "Agriculture, domestication et stockage connus", ["2A1", "2A2", "2A3"].all(sait), "epi")
		dire.call("Grenier et champs", "Un grenier et %d champs en service (%d)" % [Age3.CHAMPS, champs], not actifs("grenier").is_empty() and champs >= Age3.CHAMPS, "graine")
		dire.call("Réserve", "%d jours de nourriture : %d pour %d personnes" % [Age3.RESERVE_JOURS, garde, qui], gens.stock.nourriture >= garde, "viande")
		dire.call("Irrigation", "Irrigation et point d'eau en service", sait("2B1") and not actifs("point_eau").is_empty(), "eau", true)
		dire.call("Cuivre", "Cuivre connu", sait("2C3"), "cuivre", true)
		dire.call("Marques", "Marques administratives et stockage protégé", sait("2B2") and not actifs("stockage").is_empty(), "sceau", true)
		dire.call("Échanges", "Poteries et tissus échangés avec des nomades", sait("2C1") and sait("2C2") and echanges.poterie > 0 and echanges.tissu > 0, "echange", true)
	elif age == 3:
		var mur := finis("palissade").size() if sait("3A2") else 0
		var seuls := actifs("bourg").filter(func(b): return sait("3C2") and b.habitants >= Age3.DOMAINE).size()
		var bats := ["metallurgie", "grenier", "marche"].filter(func(t): return actifs(t).is_empty()).map(func(t): return str(forme(t).nom).to_lower())
		dire.call("Savoirs de la cité", "Administration, architecture en pierre et monnaie", ["3A1", "3A2", "3A4"].all(sait), "territoire")
		dire.call("Ouvrages", "Une forge, un grenier et un marché en service" + ("" if bats.is_empty() else " (il manque : %s)" % ", ".join(bats)), bats.is_empty(), "enclume")
		dire.call("Rempart", "%d longueurs de rempart (%d)" % [Age4.REMPART, mur], mur >= Age4.REMPART, "rempart")
		dire.call("Crise", "Une crise traversée, lancée avec la recherche", crise.tenue, "bouclier")
		o[-1].encours = true
		dire.call("Villages", "Trois villages qui se nourrissent seuls (%d)" % seuls, seuls >= Age4.VILLAGES, "hameau", true)
		dire.call("Lois", "Lois et fiscalité connues", sait("3B2"), "balance", true)
		dire.call("Cultes", "Un temple en service et des cultes communs", sait("3C3") and not actifs("temple").is_empty(), "flamme", true)
		dire.call("Caravane", "Une caravane qui circule pendant la crise", crise.caravane if crise.tenue else not cite.caravanes.is_empty(), "chariot", true)
	elif age == 4:
		var benefice: int = commerce.benefice()
		var manque_ := ["halle", "tente"].filter(func(t): return actifs(t).is_empty()).map(func(t): return str(forme(t).nom).to_lower())
		dire.call("Savoirs de la ville", "Artisanat urbain, réseaux marchands et métallurgie connus", ["4A1", "4A2", "4A3"].all(sait), "maillet")
		dire.call("Monuments", "Une Grande Halle et un bâtiment administratif en service" + ("" if manque_.is_empty() else " (il manque : %s)" % ", ".join(manque_)), manque_.is_empty(), "halle")
		dire.call("Commerce", "Un commerce qui rapporte : ventes moins achats sur %d jours (%s pièces)" % [Age5.COMPTES_J, ("+ " if benefice > 0 else ("− " if benefice < 0 else "")) + milliers(absi(benefice))], benefice > 0, "or")
		dire.call("Imprimerie", "Imprimerie connue", sait("4B3"), "livre", true)
		dire.call("Navigation", "Navigation connue et chantier naval en service", sait("4C1") and not actifs("chantier_naval").is_empty(), "navire", true)
		dire.call("Poudre", "Poudre et artillerie connues", sait("4C2"), "bombarde", true)
		dire.call("Moulin", "Un moulin en service", sait("4B2") and not actifs("grenier").is_empty(), "moulin", true)
	elif age == 5:
		_vers_l_industrie(dire)
	elif age == 6:
		_vers_l_ere_moderne(dire)
	return o


## Ce que demande l'Âge VI.
func _vers_l_industrie(dire: Callable) -> void:
	var manque_ := []
	if industrie.monument().is_empty():
		manque_.append("manufacture royale")
	if not sait("5A1") or actifs("metallurgie").is_empty():
		manque_.append("fonderie royale")
	if not contrats.assure("charbon"):
		manque_.append("charbon")
	var qui := travailleurs()
	var aux: int = qui.filter(zones.aux_champs).size()
	var tresor := Age6.tresor(commerce.depenses())
	# La recherche elle-même est payée par le trésor : son prix compte encore pendant qu'elle avance.
	var caisse: int = gens.stock["or"] + (Age6.prix()["or"] if en_recherche(Age2.PASSAGE) else 0)
	var galions: bool = cite.caravanes.any(func(c): return c.genre == "galion")
	var tissus: int = industrie.tissus_par_jour()
	dire.call("Savoirs des manufactures", "Sciences, mécanismes et production manufacturière connus", ["5A1", "5A2", "5A3"].all(sait), "engrenage")
	dire.call("Industrie", "Une manufacture royale et une fonderie royale en service, du charbon assuré par un gisement ou par un contrat" + ("" if manque_.is_empty() else " (il manque : %s)" % ", ".join(manque_)), manque_.is_empty(), "manufacture")
	dire.call("Métiers", "Moins de la moitié des travailleurs aux champs (%d sur %d)" % [aux, qui.size()], not qui.is_empty() and aux < qui.size() * Age6.CHAMPS, "epi")
	dire.call("Trésor", "%d mois de dépenses en caisse : %s pièces (%s)" % [Age6.TRESOR_J, milliers(tresor), milliers(caisse)], caisse >= tresor, "coffre", true)
	dire.call("Terres lointaines", "Cartographie connue et un galion en service", sait("5B1") and sait("5B2") and galions, "galion", true)
	dire.call("Administration", "Administration et fiscalité connues", sait("5C1") and sait("5C2"), "sceau", true)
	dire.call("Tissus", "%d tissus par jour, %d jours de suite (%d)" % [Age6.TISSUS, Age6.TISSUS_J, tissus], tissus >= Age6.TISSUS, "tissu", true)


## Ce que demande l'Âge VII.
func _vers_l_ere_moderne(dire: Callable) -> void:
	var bats := {"echoppe": "usine sidérurgique", "usine_mecanique": "usine mécanique", "gare": "gare", "centrale": "centrale électrique"}
	var manque_ := bats.keys().filter(func(t): return actifs(t).is_empty() or t == "echoppe" and industrie.monument().is_empty()).map(func(t): return bats[t])
	var jours: int = vapeur.sans_rupture()
	dire.call("Savoirs des moteurs", "Moteur thermique, machines-outils et standardisation connus", ["6A5", "6A3", "6A4"].all(sait), "camion")
	dire.call("Grands ouvrages", "Une usine sidérurgique, une usine mécanique, une gare et une centrale électrique en service" + ("" if manque_.is_empty() else " (il manque : %s)" % ", ".join(manque_)), manque_.is_empty(), "elec")
	dire.call("Acier et pétrole", "%d %s et %d pétrole au moins en réserve, %d jours de suite (%d)" % [Age7.STOCK.pierre, nom_res("pierre"), Age7.STOCK.petrole, Age7.STOCK_J, jours], jours >= Age7.STOCK_J, "petrole")
	dire.call("Télégraphe", "Télégraphe connu", sait("6B2"), "telegraphe", true)
	dire.call("Santé", "Antisepsie connue et un hôpital en service", sait("6C1") and not actifs("hopital").is_empty(), "sante", true)
	dire.call("Train", "Votre ville reliée à une autre par un train", sait("6B1") and cite.caravanes.any(func(c): return c.genre == "train"), "train", true)
	dire.call("Armée de réserve", "Un fort moderne en service, fortifications et réserve connues", sait("6C2") and chateaux.moderne() and not actifs("chateau").is_empty(), "forteresse", true)


## Ceux qui peuvent travailler : tout le monde, sauf les soldats, les équipes de la ville et les renforts d'un voisin.
func travailleurs() -> Array:
	return gens.gens.filter(func(p): return p.arme == "" and p.equipe == "" and not p.renfort)


## « 1 000 »
static func milliers(n: int) -> String:
	@warning_ignore("integer_division")
	return str(n) if n < 1000 else "%d\u00a0%03d" % [n / 1000, n % 1000]


## Ce qu'il faut remplir, en une phrase.
func demande() -> String:
	return ["Les trois premières, et l'une des deux voies", "Les trois premières, et deux des quatre suivantes", "Les trois premières et deux des quatre dernières ; la crise vient ensuite", "Les trois premières, et deux des quatre suivantes", "Les trois premières, et deux des quatre suivantes", "Les trois premières, et deux des quatre suivantes"][mini(age, 6) - 1]


func pret_a_passer() -> bool:
	return attend_passage() == ""


## La première condition qui manque au passage, en clair ; vide si tout est rempli.
func attend_passage() -> String:
	var au_choix := 0
	for c in conditions():
		if c.choix:
			au_choix += int(c.rempli)
		elif not c.rempli and not c.get("encours", false):
			return str(c.texte).left(1).to_lower() + str(c.texte).substr(1)
	if au_choix >= int(VOIES.get(age, 0)):
		return ""
	return ["une voie, les champs ou l'élevage", "%d des quatre savoirs au choix : irrigation, cuivre, marques, échanges" % VOIES[2],
		"%d des quatre conditions au choix : villages, lois, cultes, caravane" % VOIES[3],
		"%d des quatre conditions au choix : imprimerie, navigation, poudre, moulin" % VOIES[4],
		"%d des quatre conditions au choix : trésor, terres lointaines, administration, tissus" % VOIES[5],
		"%d des quatre conditions au choix : télégraphe, santé, train, armée de réserve" % VOIES[6]][mini(age, 6) - 1]


## Des générations ont passé : les bâtiments changent de forme sur place, chaque personne laisse la suite à
## quelqu'un de sa famille. À l'Âge II, la voie suivie donne son évolution.
func _passer() -> void:
	if age == 1:
		if not actifs("parcelles").is_empty() and sait("C3"):
			acquis["2A1"] = true
		if not actifs("ferme").is_empty():
			acquis["2A2"] = true
	age += 1
	charrette = {}
	_former()
	gens.generations()
	if age == 3:
		gens.combat.repaire.installer()
	if age in [4, 5, 6]:
		gens.combat.repaire.fortifier()
	if age >= 4:
		rues.commencer()
	_dire("passage", {})


# --- Sauvegarde ------------------------------------------------------------------------------------

func ecrire() -> Dictionary:
	var l := []
	for b in batiments.values():
		var d: Dictionary = b.duplicate(true)
		d.pos = [b.pos.x, b.pos.y]
		d.erase("route")
		if d.ralliement.has("pos"):
			d.ralliement.pos = [b.ralliement.pos.x, b.ralliement.pos.y]
		l.append(d)
	return {"age": age, "acquis": acquis.keys(), "batiments": l, "laine": laine, "echanges": echanges.duplicate(), "routes": routes.ecrire(), "ponts": routes.ecrire_ponts(), "cite": cite.ecrire(), "commerce": commerce.ecrire(), "zones": zones.ecrire(), "crise": crise.ecrire(), "rues": rues.ecrire(), "royaume": royaume.ecrire(), "industrie": industrie.ecrire(), "contrats": contrats.ecrire(), "vapeur": vapeur.ecrire(), "bureaux": bureaux.ecrire(), "equipes": equipes.ecrire(), "reserve": reserve.ecrire(),
		"charrette": charrette.merged({"pos": [charrette.pos.x, charrette.pos.y]}, true) if not charrette.is_empty() else {}}


## Relit les bâtiments ; pose leurs obstacles. À appeler après monde.poser_grille et avant les chemins.
func lire(d: Dictionary) -> void:
	age = int(d.get("age", 1))
	laine = float(d.get("laine", 0.0))
	for o in echanges:   # absents avant la version 7
		echanges[o] = int((d.get("echanges", {}) as Dictionary).get(o, 0))
	charrette = (d.get("charrette", {}) as Dictionary).duplicate()   # absente avant la version 13
	if not charrette.is_empty():
		charrette.pos = Vector2(charrette.pos[0], charrette.pos[1])
		charrette.par = int(charrette.par)
	royaume.lire(d.get("royaume", {}))   # absent avant la version 17
	industrie.lire(d.get("industrie", {}))   # absente avant la version 19
	contrats.lire(d.get("contrats", {}))   # absents avant la version 20
	vapeur.lire(d.get("vapeur", {}))   # absente avant la version 22
	reserve.lire(d.get("reserve", {}))   # absente avant la version 23
	bureaux.lire(d.get("bureaux", {}))   # absents avant la version 24
	equipes.lire(d.get("equipes", {}))   # de même
	routes.lire(d.get("routes", []))   # absentes avant la version 5 : voir ouvrir_routes
	routes.lire_ponts(d.get("ponts", []))
	for c in d.acquis:
		acquis[str(c)] = true
	_former()
	batiments = {}
	for e in d.batiments:
		var b := _neuf(int(e.n), str(e.type), Vector2(e.pos[0], e.pos[1]), snappedf(e.tour, PI * 0.5) if e.type in AU_BORD else float(e.tour))   # avant, en biais
		for k in e:
			if k in ["n", "type", "pos", "tour"]:
				continue
			b[k] = int(e[k]) if k in ENTIERS else e[k]
		if b.get("refait") is bool:   # avant la version 16 : seul l'Âge IV refaisait les maisons
			b.refait = 4 if b.refait else 0
		if b.ralliement.has("pos"):
			b.ralliement.pos = Vector2(b.ralliement.pos[0], b.ralliement.pos[1])
			for k in ["g", "a", "b"]:
				if b.ralliement.has(k):
					b.ralliement[k] = int(b.ralliement[k])
		batiments[b.n] = b
		_suivant = maxi(_suivant, b.n + 1)
		if b.n > 0:
			_barrer(b)
	zones.lire(d.get("zones", {}))   # absentes avant la version 10
	crise.lire(d.get("crise", {}))
	rues.lire(d.get("rues", {}))
