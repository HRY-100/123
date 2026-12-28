extends RefCounted
## Âge V : le passage, la ville refaite rue par rue dans les matières de la Renaissance, puis les évolutions et les
## bâtiments civils. Noms, conditions, lieux, demandes, tailles et effets sont ceux de docs/ARBRE_DES_AGES.md
## (outils/tests/test_age5.gd et test_ville5.gd comparent) ; ce qui n'y est pas chiffré est proposé [PI]. L'armée de
## l'Âge V, la zone industrielle et les contrats de la Bourse viendront ensuite.

const Age1 := preload("res://bench/ages/age1.gd")
const Age2 := preload("res://bench/ages/age2.gd")
const Age3 := preload("res://bench/ages/age3.gd")
const Age4 := preload("res://bench/ages/age4.gd")

const UNITE := {"or": 300, "pierre": 150}   # le compteur de pierre devient celui du fer
const BRANCHES := [["A", "Tronc commun"], ["B", "Mers et tissus"], ["C", "Trésor et administration"], ["D", "Navires et maisons"]]

## Comme dans age2.gd : code → nom, lieu de recherche, demandes, taille, effet, icône.
const EVOS := {
	"5A1": ["Sciences", "tente", [], "moyenne", "Gisements de charbon marqués sur la carte ; ouvre la fonderie : production de fer × 2", "bulb"],
	"5A2": ["Mécanismes", "tente", [], "moyenne", "Production des ateliers + 50 %", "engrenage"],
	"5A3": ["Production manufacturière", "tente", [], "grande", "Ouvre la manufacture : 10 ouvriers produisent comme 20 artisans", "manufacture"],
	"5A4": ["Rotation des cultures", "tente", [], "moyenne", "Plus de jachère : récolte + 25 % sur la même terre, des paysans peuvent changer de métier", "epi"],
	"5B1": ["Cartographie", "tente", [], "moyenne", "Ouvre l'explorateur : il révèle des régions entières et leurs ports", "boussole"],
	"5B2": ["Construction navale", "chantier_naval", ["5B1", "4C1"], "grande", "Ouvre le galion : charge × 3 et commerce lointain", "galion"],
	"5B3": ["Métiers à tisser améliorés", "manufacture_tissus", [], "moyenne", "Production de tissus × 2", "tissu"],
	"5C1": ["Administration", "tente", [], "moyenne", "2 chantiers de plus en même temps ; ouvre l'intendance", "sceau"],
	"5C2": ["Fiscalité", "intendance", ["3B2"], "moyenne", "Impôts + 50 %", "balance"],
	"5C3": ["Banque et crédit", "banque", [], "moyenne", "Ouvre l'emprunt : 3 mois de revenus disponibles tout de suite", "coffre"],
	"5D1": ["Navigation", "chantier_naval", ["4C1"], "petite", "Navires 50 % plus rapides", "navire"],
	"5D2": ["Immeubles de brique", "tente", [], "moyenne", "Habitants par maison + 50 %, l'incendie ne passe plus d'une maison à l'autre", "immeuble"],
}

const NOTES := {
	"5A1": "La forge devient Fonderie royale, au même endroit : le minerai rapporté donne deux fois plus de fer. Le charbon attend les mines de l'Âge VI ; on ne bâtit pas dessus. Certaines terres n'en ont pas.",
	"5A2": "Vaut pour tout ce qui se fabrique. Avec la Production manufacturière, l'atelier devient Manufacture royale.",
	"5A3": "Ouvre la manufacture de tissus. Avec les Mécanismes, l'atelier devient Manufacture royale, au même endroit.",
	"5A4": "Une ferme suffit pour trois maisons au lieu de deux : les nouveaux venus prennent un autre métier.",
	"5B1": "Trois régions à trouver, l'une après l'autre. Seuls les galions vont dans leurs ports.",
	"5B2": "Un galion rapporte 3 fois ce qu'un navire marchand gagnerait au même endroit.",
	"5C1": "Dans chaque zone, 3 bâtiments sortent de terre à la fois et 3 rues se refont en même temps.",
	"5C3": "Un mois dure un jour de jeu. On rend l'emprunt en six jours, un dixième en plus.",
	"5D2": "Un étage de brique de plus à chaque maison refaite à l'Âge V, tout de suite. Pour l'instant, aucune maison ne brûle.",
}

## Les bâtiments neufs. Mêmes champs que dans age1.gd.
const BATS := {
	"manufacture_tissus": {"nom": "Manufacture de tissus", "court": "Manufacture\nde tissus", "demande": ["5A3"], "sert": "Fait des tissus à vendre, en grand", "bois": 300, "pierre": 250, "temps": 120.0, "demi": 7.0, "barre": 5.6, "haut": 9.0, "depots": [], "loge": 0, "places": 10, "icone": "tissu", "modele": "age_05/AGE05_MANUFACTURE_TISSUS"},
	"intendance": {"nom": "Intendance", "court": "Intendance", "demande": ["5C1"], "sert": "Impôts et chantiers", "bois": 200, "pierre": 350, "temps": 120.0, "demi": 7.0, "barre": 5.6, "haut": 10.0, "depots": [], "loge": 0, "icone": "sceau", "modele": "age_05/AGE05_INTENDANCE"},
	"banque": {"nom": "Banque", "court": "Banque", "demande": [], "sert": "Prêts et trésor", "bois": 150, "pierre": 400, "temps": 120.0, "demi": 5.0, "barre": 3.8, "haut": 10.0, "depots": [], "loge": 0, "icone": "coffre", "modele": "age_05/AGE05_BANQUE"},
}

## Menu « Bâtir » de l'Âge V : une page de plus, la première.
const MENU := [["Manufactures\net finances", ["echoppe", "manufacture_tissus", "banque", "intendance", "chantier_naval"]], ["Ville", ["domaine", "imprimerie", "universite", "arsenal", "chateau"]]] + Age3.MENU

const UNITES := 8
const JOURS := 4.0
const SAVOIRS := 2                     # parmi quatre
const COMPTES_J := 5                   # jours de commerce que l'on compte, celui-ci compris [PI]

## Bâtiment → sa forme de l'Âge V, par-dessus celle qu'il avait ; demande2 : les évolutions qui l'ouvrent, toutes ;
## metier : de qui y travaille ; places : combien ils sont, à l'intérieur.
const FORMES := {
	"tente": {"nom": "Hôtel de ville", "court": "Hôtel de\nville", "sert": "Bâtiment principal", "icone": "home", "haut": 13.0, "modele": "age_05/AGE05_HOTEL_DE_VILLE"},
	"grenier": {"nom": "Ferme royale", "court": "Ferme\nroyale", "sert": "Garde la nourriture ; monument de la zone agricole", "haut": 9.0, "icone": "domaine", "modele": "age_05/AGE05_FERME_ROYALE"},
	"halle": {"nom": "Bourse", "court": "Bourse", "haut": 10.0, "modele": "age_05/AGE05_BOURSE"},
	"chantier_naval": {"nom": "Grand arsenal naval", "court": "Grand arsenal\nnaval", "sert": "Grands navires", "bois": 400, "pierre": 250, "temps": 150.0, "haut": 9.0, "icone": "galion", "modele": "age_05/AGE05_ARSENAL_NAVAL"},
	"metallurgie": {"nom": "Fonderie royale", "court": "Fonderie\nroyale", "demande2": ["5A1"], "sert": "Produit le fer en grand, et garde les recherches de la forge", "haut": 9.0, "icone": "fer", "modele": "age_05/AGE05_FONDERIE", "metier": ["Fondeur", "Fondeuse"]},
	"echoppe": {"nom": "Manufacture royale", "court": "Manufacture\nroyale", "demande2": ["5A2", "5A3"], "sert": "Production en grand : des biens à vendre", "bois": 300, "pierre": 300, "temps": 120.0, "haut": 10.0, "icone": "manufacture", "modele": "age_05/AGE05_MANUFACTURE", "metier": ["Ouvrier", "Ouvrière"], "places": 10},
}

## Ce qui se refait rue par rue, et ce que l'on bâtit ensuite : l'aspect seul change. ETAGES : avec les Techniques
## de construction, comme à l'Âge IV.
const REFAITS := {
	"fermette": {"modele": "age_05/AGE05_FERMETTE", "sert": "Une famille de paysans et son champ, sous un toit de tuiles"},
	"logis": {"modele": "age_05/AGE05_LOGIS", "sert": "Une famille, dans une maison de pierre claire"},
	"maison": {"modele": "age_05/AGE05_MAISON"},
	"boutique": {"modele": "age_05/AGE05_BOUTIQUE"},
}
const ETAGES := {
	"logis": {"famille": 20, "haut": 8.6, "modele": "age_05/AGE05_LOGIS_ETAGE", "sert": "Une famille par étage, dans une maison de pierre claire"},
	"maison": {"loge": 30, "haut": 8.0, "modele": "age_05/AGE05_MAISON_ETAGE", "sert": "Loge 30 personnes, sur deux étages"},
	"boutique": {"famille": 20, "haut": 9.8, "modele": "age_05/AGE05_BOUTIQUE_ETAGE"},
}
## Avec les Immeubles de brique : l'aspect, et une moitié d'habitants en plus. La ferme n'en a pas [PI].
const IMMEUBLES := {
	"logis": {"haut": 11.4, "modele": "age_05/AGE05_LOGIS_IMMEUBLE", "sert": "Une famille par étage, dans un immeuble de brique"},
	"maison": {"haut": 10.8, "modele": "age_05/AGE05_MAISON_IMMEUBLE"},
	"boutique": {"haut": 12.6, "modele": "age_05/AGE05_BOUTIQUE_IMMEUBLE"},
}
const IMMEUBLE := 1.5

# --- La ville --------------------------------------------------------------------------
const FONDERIE := 2                    # ce que donne le minerai rapporté
const MECANISMES := 1.5                # production de tous les ateliers
const MANUFACTURE := 2.0               # ce que fait un ouvrier, par rapport à un artisan
const TISSER := 2.0                    # Métiers à tisser améliorés
const MAGASIN := 400                   # objets de plus que garde chaque manufacture [PI]
const ROTATION := 1.25                 # récolte de tous les champs
const FERME_POUR := 3                  # maisons qu'une ferme suffit à nourrir, au lieu de 2 [PI]
const CHANTIERS := 3                   # par zone, avec l'Administration : 2 de plus
const IMPOTS := 1.5
const VOILES := 1.5                    # allure des navires, et temps passé au loin
## Ce que les manufactures ajoutent à ce qui se vend : voir age4.gd. Le lin et la laine viennent des champs [PI].
const BIENS := {
	"tissu": {"nom": "Tissus", "lieu": "manufacture_tissus", "demande": "5A3", "matieres": {"nourriture": 10}, "fois": 4.0},
}
const COMMANDE_LOTS := {"tissu": [1, 3]}
## Personnes employées : voir age3.gd.
const POSTES := {"banque": [4, "Banquier", "Banquière"], "intendance": [4, "Intendant", "Intendante"]}
const METIERS := {"manufacture_tissus": ["Tisserand", "Tisserande"]}

# --- L'emprunt [PI] ---------------------------------------------------------------------
const EMPRUNT_J := 3                   # jours de revenus : un mois dure un jour de jeu
const EMPRUNT_MIN := 300               # même sans revenus
const RENDRE_J := 6.0                  # jours pour le rendre
const INTERET := 0.1

# --- Le charbon [PI] --------------------------------------------------------------------
const CHARBON := 3                     # gisements au plus
const CHARBON_SANS := 5                # une terre sur … n'en a pas
const CHARBON_LOIN := [60.0, 260.0]    # de l'hôtel de ville (m)
const CHARBON_R := 7.0                 # place gardée autour (m)

# --- L'explorateur et les galions [PI] -----------------------------------------------------
## Régions lointaines : nom de leur port, vers où (angle), jours de voyage au-delà du bord, pièces par voyage d'une
## caravane, taxe comprise. Dans l'ordre où l'explorateur les trouve. Noms inventés.
const LOINTAINES := {
	"valdora": ["Valdora", 1.1, 4.0, 200],
	"merakis": ["Merakis", 3.1, 6.0, 260],
	"iskande": ["Iskande", 5.1, 8.0, 320],
}
const EXPLORATEUR := {"nourriture": 200, "or": 150}
const EXPLORATEUR_S := 40.0
const EXPLORER_J := 0.5                # jours au loin, par jour de voyage d'un galion
const EXPLORATEUR_ALLURE := 1.9        # à cheval, par rapport à un marcheur
const GALION := 3                      # ce qu'il rapporte, par rapport à un navire marchand
const GALIONS := 2                     # par grand arsenal naval
const GALION_PRIX := {"bois": 800, "or": 600}
const GALION_S := 120.0

## Prénoms de la Renaissance : une racine, puis la fin d'une femme ou d'un homme.
const RACINES := ["Alb", "Anton", "August", "Berth", "Cather", "Célest", "Clément", "Col", "Constant", "Crisp", "Fant", "Faust", "Flor", "Guillem", "Honor",
	"Jacqu", "Just", "Laur", "Léont", "Mart", "Mathur", "Nicol", "Paul", "Perr", "Quent", "Rob", "Séver", "Simon", "Valent", "Victor"]
const FINS := [["ine", "in"], ["ette", "et"], ["iane", "ian"], ["ence", "ent"], ["elle", "el"], ["ise", "is"]]


## Les évolutions, les bâtiments et les commandes de l'Âge V rejoignent ceux que l'on sait nommer.
static func _static_init() -> void:
	Age2.EVOLUTIONS.merge(EVOS)
	Age2.BATIMENTS.merge(BATS)
	Age3.POSTES.merge(POSTES)
	Age3.METIERS.merge(METIERS)
	Age4.BIENS.merge(BIENS)
	Age4.COMMANDE_LOTS.merge(COMMANDE_LOTS)
	Age2.COMMANDES["explorateur"] = {"nom": "Explorateur", "court": "Explorateur", "lieu": "tente", "demande": "5B1", "prix": EXPLORATEUR, "temps": EXPLORATEUR_S, "icone": "boussole",
		"sert": "Il part à cheval et revient avec la carte d'une région et de son port, un seul à la fois"}
	for c in LOINTAINES:
		var v: Array = LOINTAINES[c]
		Age2.COMMANDES["galion>" + c] = {"nom": "Galion vers " + v[0], "court": "Galion :\n" + v[0], "lieu": "chantier_naval", "demande": "5B2", "prix": GALION_PRIX, "temps": GALION_S, "icone": "galion",
			"sert": "Il va et vient tout seul jusqu'au port de %s, à %d jours de mer" % [v[0], int(v[2])]}


static func prix_evo(code: String) -> Dictionary:
	var u: int = Age1.TAILLES[EVOS[code][3]][0]
	return {"or": UNITE["or"] * u, "pierre": UNITE.pierre * u}


static func prix() -> Dictionary:
	return {"bois": Age4.UNITE.bois * UNITES, "or": Age4.UNITE["or"] * UNITES}
