extends RefCounted
## Âge V : le passage, la ville refaite rue par rue dans les matières de la Renaissance, puis les évolutions et les
## bâtiments, l'armée comprise. Noms, conditions, lieux, demandes, tailles et effets sont ceux de docs/ARBRE_DES_AGES.md
## (outils/tests/test_age5.gd, test_ville5.gd et test_armee5.gd comparent). Les nombres du passage, de la ville, de
## l'armée et de la zone industrielle ont été validés le 28 décembre 2026 ; ceux des contrats sont proposés [PI].

const Age1 := preload("res://bench/ages/age1.gd")
const Age2 := preload("res://bench/ages/age2.gd")
const Age3 := preload("res://bench/ages/age3.gd")
const Age4 := preload("res://bench/ages/age4.gd")

const UNITE := {"or": 300, "pierre": 150}   # le compteur de pierre devient celui du fer
const BRANCHES := [["A", "Tronc commun"], ["B", "Mers et tissus"], ["C", "Trésor et administration"], ["D", "Navires et maisons"], ["E", "Armes"]]

## Comme dans age2.gd : code → nom, lieu de recherche, demandes, taille, effet, icône.
const EVOS := {
	"5A1": ["Sciences", "tente", [], "moyenne", "Gisements de charbon marqués sur la carte ; ouvre la fonderie : production de fer × 2", "bulb"],
	"5A2": ["Mécanismes", "tente", [], "moyenne", "Production des ateliers + 50 %", "engrenage"],
	"5A3": ["Production manufacturière", "tente", [], "grande", "Ouvre la manufacture et la zone industrielle : 10 ouvriers produisent comme 20 artisans", "manufacture"],
	"5A4": ["Rotation des cultures", "tente", [], "moyenne", "Plus de jachère : récolte + 25 % sur la même terre, des paysans peuvent changer de métier", "epi"],
	"5B1": ["Cartographie", "tente", [], "moyenne", "Ouvre l'explorateur : il révèle des régions entières et leurs ports", "boussole"],
	"5B2": ["Construction navale", "chantier_naval", ["5B1", "4C1"], "grande", "Ouvre le galion : charge × 3 et commerce lointain", "galion"],
	"5B3": ["Métiers à tisser améliorés", "manufacture_tissus", [], "moyenne", "Production de tissus × 2", "tissu"],
	"5C1": ["Administration", "tente", [], "moyenne", "2 chantiers de plus en même temps ; ouvre l'intendance", "sceau"],
	"5C2": ["Fiscalité", "intendance", ["3B2"], "moyenne", "Impôts + 50 %", "balance"],
	"5C3": ["Banque et crédit", "banque", [], "moyenne", "Ouvre l'emprunt : 3 mois de revenus disponibles tout de suite", "coffre"],
	"5D1": ["Navigation", "chantier_naval", ["4C1"], "petite", "Navires 50 % plus rapides", "navire"],
	"5D2": ["Immeubles de brique", "tente", [], "moyenne", "Habitants par maison + 50 %, l'incendie ne passe plus d'une maison à l'autre", "immeuble"],
	"5E1": ["Armes à feu", "manufacture_armes", ["4C2"], "moyenne", "Ouvre le mousquetaire : 2 fois les dégâts d'un arbalétrier", "mousquet"],
	"5E2": ["Artillerie", "arsenal", ["4C2"], "moyenne", "Ouvre le canon mobile, 2 fois plus rapide à déplacer que la bombarde", "canon"],
	"5E3": ["Fortification bastionnée", "tente", ["5E2"], "grande", "Ouvre la forteresse : 3 fois plus résistante au canon qu'un château", "forteresse"],
}

const NOTES := {
	"5A1": "La forge devient Fonderie royale et l'arsenal Fonderie d'artillerie, au même endroit. Le minerai rapporté donne deux fois plus de fer. Le charbon attend les mines de l'Âge VI ; on ne bâtit pas dessus. Certaines terres n'en ont pas : un contrat à la Bourse le remplace.",
	"5A2": "Vaut pour tout ce qui se fabrique. Avec la Production manufacturière, l'atelier devient Manufacture royale.",
	"5A3": "Ouvre la manufacture de tissus. Avec les Mécanismes, l'atelier devient Manufacture royale, au même endroit.",
	"5A4": "Une ferme suffit pour trois maisons au lieu de deux : les nouveaux venus prennent un autre métier.",
	"5B1": "Trois régions à trouver, l'une après l'autre. Seuls les galions vont dans leurs ports.",
	"5B2": "Un galion rapporte 3 fois ce qu'un navire marchand gagnerait au même endroit.",
	"5C1": "Dans chaque zone, 3 bâtiments sortent de terre à la fois et 3 rues se refont en même temps.",
	"5C3": "Un mois dure un jour de jeu. On rend l'emprunt en six jours, un dixième en plus.",
	"5D2": "Un étage de brique de plus à chaque maison refaite à l'Âge V, tout de suite. Pour l'instant, aucune maison ne brûle.",
	"5E1": "Comme l'arbalétrier, il frappe encore deux fois plus fort qui porte une armure. Il se forme à la manufacture d'armes.",
	"5E2": "Même portée et mêmes dégâts que la bombarde. Les bastions du fort des pillards arrêtent les deux tiers d'un boulet.",
	"5E3": "Le château fort devient Forteresse, au même endroit. Les pillards amènent des canons, qui tirent de plus loin que ses défenseurs.",
}

## Les bâtiments neufs. Mêmes champs que dans age1.gd.
const BATS := {
	"manufacture_tissus": {"nom": "Manufacture de tissus", "court": "Manufacture\nde tissus", "demande": ["5A3"], "sert": "Fait des tissus à vendre, en grand", "bois": 300, "pierre": 250, "temps": 120.0, "demi": 7.0, "barre": 5.6, "haut": 9.0, "depots": [], "loge": 0, "places": 10, "icone": "tissu", "modele": "age_05/AGE05_MANUFACTURE_TISSUS"},
	"intendance": {"nom": "Intendance", "court": "Intendance", "demande": ["5C1"], "sert": "Impôts et chantiers", "bois": 200, "pierre": 350, "temps": 120.0, "demi": 7.0, "barre": 5.6, "haut": 10.0, "depots": [], "loge": 0, "icone": "sceau", "modele": "age_05/AGE05_INTENDANCE"},
	"manufacture_armes": {"nom": "Manufacture d'armes", "court": "Manufacture\nd'armes", "demande": ["5A3"], "sert": "Armes à feu : forme les mousquetaires", "bois": 300, "pierre": 300, "temps": 120.0, "demi": 7.0, "barre": 5.6, "haut": 9.0, "depots": [], "loge": 0, "icone": "mousquet", "modele": "age_05/AGE05_MANUFACTURE_ARMES"},
	"banque": {"nom": "Banque", "court": "Banque", "demande": [], "sert": "Prêts et trésor", "bois": 150, "pierre": 400, "temps": 120.0, "demi": 5.0, "barre": 3.8, "haut": 10.0, "depots": [], "loge": 0, "icone": "coffre", "modele": "age_05/AGE05_BANQUE"},
}

## Menu « Bâtir » de l'Âge V : une page de plus, la première.
const MENU := [["Manufactures\net finances", ["echoppe", "manufacture_tissus", "banque", "intendance", "chantier_naval"]], ["Ville", ["domaine", "imprimerie", "universite", "manufacture_armes", "arsenal", "chateau"]]] + Age3.MENU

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
	"arsenal": {"nom": "Fonderie d'artillerie", "court": "Fonderie\nd'artillerie", "demande2": ["5A1"], "demande": ["metallurgie"], "sert": "Canons et mortiers", "bois": 300, "pierre": 350, "temps": 140.0, "haut": 9.0, "icone": "canon", "modele": "age_05/AGE05_FONDERIE_ARTILLERIE", "metier": ["Fondeur", "Fondeuse"]},
	"chateau": {"nom": "Forteresse bastionnée", "court": "Forteresse\nbastionnée", "demande2": ["5E3"], "sert": "Résiste au canon, tient une région et abrite ses habitants", "bois": 300, "pierre": 1000, "temps": 270.0, "haut": 11.0, "icone": "forteresse", "modele": "age_05/AGE05_FORTERESSE"},
	"echoppe": {"nom": "Manufacture royale", "court": "Manufacture\nroyale", "demande2": ["5A2", "5A3"], "sert": "Production en grand ; monument de la zone industrielle", "bois": 300, "pierre": 300, "temps": 120.0, "haut": 10.0, "icone": "manufacture", "modele": "age_05/AGE05_MANUFACTURE", "metier": ["Ouvrier", "Ouvrière"], "places": 10},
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
const POSTES := {"banque": [4, "Banquier", "Banquière"], "intendance": [4, "Intendant", "Intendante"], "manufacture_armes": [6, "Armurier", "Armurière"]}
const METIERS := {"manufacture_tissus": ["Tisserand", "Tisserande"], "fabrique": ["Ouvrier", "Ouvrière"]}

# --- La zone industrielle [PI] --------------------------------------------------------------
## Voir age3.gd. Une fabrique occupe un maître, qui habite au-dessus, et des ouvriers venus des autres quartiers.
const ZONES := {
	"industrielle": {"nom": "Zone industrielle", "court": "Zone\nindustrielle", "age": 5, "monument": "echoppe", "forme": "Manufacture royale", "savoirs": ["5A2", "5A3"], "bat": "fabrique", "icone": "fabrique", "couleur": Color(0.48, 0.27, 0.88), "sert": "Des fabriques y poussent ; un maître s'y installe avec sa famille, et deux ouvriers des quartiers y travaillent"},
}
const LOGIS := {
	"fabrique": {"nom": "Fabrique", "court": "Fabrique", "demande": [], "sert": "Un maître et ses ouvriers y font des biens à vendre ; il vit au-dessus avec sa famille", "bois": 150, "pierre": 150, "temps": 80.0, "demi": 5.0, "barre": 3.6, "haut": 10.4, "depots": [], "loge": 0, "famille": 10, "equipe": 3, "icone": "fabrique", "modele": "age_05/AGE05_FABRIQUE", "varie": true},
}
const POUVOIRS := {
	"commande": {"nom": "Grande commande", "zone": "industrielle", "icone": "commande", "sert": "Production × 2 pendant 5 jours, mais 2 fois plus de matières utilisées"},
}
const GRANDE_J := 5.0
const GRANDE := 2.0
const MAITRE := ["Fabricant", "Fabricante"]
# Les paysans en trop : une famille quitte les champs pour la zone la plus récente [PI].
const PARTENT_J := 1.0                 # jours entre deux départs
const PARTENT_ZONE := 4                # âge à partir duquel une zone les attire
const RECOLTES_J := 2                  # jours entiers de récoltes que l'on regarde avant de laisser partir quelqu'un
const RESERVE_J := 10                  # jours que votre réserve doit pouvoir compléter les récoltes avant qu'un départ les diminue
# Le marché achète à votre réserve la nourriture qui manque aux habitants, au prix d'un jour ordinaire, sans faire bouger
# le cours ; il vous en laisse autant que vous voulez, au choix dans RESERVES [PI].
const FABRIQUE_POUR := 4               # maisons et fermes habitées : une fabrique de plus, et l'on s'y installe seul
const RESERVES := [300, 1000, 3000]    # bois et fer que les fabriques vous laissent, nourriture que le marché vous laisse, au choix
const RESERVE := 1000

# --- L'armée -----------------------------------------------------------------------
## Mêmes champs que dans age4.gd.
const SOLDATS := {
	"mousquetaire": {"nom": "Mousquetaire", "vie": 40, "degats": 12.0, "coup_s": 2.2, "portee": 1.3, "jet": "balle", "lieu": "manufacture_armes", "demande": "5E1", "prix": {"nourriture": 80, "pierre": 20, "or": 60}, "temps": 30.0, "allure": 1.0, "mur": 1.0, "rang": 3, "armure": 2.0, "icone": "mousquet",
		"sert": "Deux fois les dégâts d'un arbalétrier ; comme lui, il perce les armures"},
	"canon": {"nom": "Canon mobile", "vie": 120, "degats": 40.0, "coup_s": 5.0, "portee": 2.0, "jet": "boulet", "lieu": "arsenal", "demande": "5E2", "prix": {"bois": 150, "pierre": 150, "or": 200}, "temps": 75.0, "allure": 1.0, "mur": 5.0, "rang": 9, "siege": true, "perce": true, "raye": "6E2", "icone": "canon",
		"sert": "La force d'une bombarde, à l'allure d'un marcheur. Il ne vise que les murs"},
}
const BASTION := 3.0                   # Fortification bastionnée : un boulet y fait … fois moins de dégâts
const CHATEAU_VIE := 3000.0            # 15 coups de canon ; relevé à la fin du raid, s'il tient
const RUINE := 0.5                     # part de l'ouvrage qui reste debout quand il tombe : on finit de le rebâtir
## Les pillards de l'Âge V : un canon pour … pillards, au moins un, avec la force du vôtre et une portée plus grande
## que celle des défenseurs du château ; leur fort a des bastions, et ses gardes des arquebuses.
const CANON_POUR := 8
const CANON_PORTEE := 50.0             # m
const ARQUEBUSE := 2.0                 # ses gardes tirent … fois moins souvent qu'à l'arc, et frappent autant de fois plus fort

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

# --- Les contrats de la Bourse -----------------------------------------------------------
## Le charbon, une livraison par jour et 1,5 fois le prix normal : l'arbre. Les autres matières, et ce que porte un
## convoi, sont proposés [PI].
const CONTRATS := ["nourriture", "bois", "pierre", "charbon"]
const CONTRAT_FOIS := 1.5
const CONTRAT_LOTS := 2                # lots du marché par convoi
const DECHARGE_S := 8.0                # devant la Bourse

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

## Ce que l'on peut connaître et bâtir à l'Âge V.
static var EVOS_V := Age4.EVOS_IV.merged(EVOS)
static var BATS_V := Age4.BATS_IV.merged(BATS).merged(LOGIS)

## Prénoms de la Renaissance : une racine, puis la fin d'une femme ou d'un homme.
const RACINES := ["Alb", "Anton", "August", "Berth", "Cather", "Célest", "Clément", "Col", "Constant", "Crisp", "Fant", "Faust", "Flor", "Guillem", "Honor",
	"Jacqu", "Just", "Laur", "Léont", "Mart", "Mathur", "Nicol", "Paul", "Perr", "Quent", "Rob", "Séver", "Simon", "Valent", "Victor"]
const FINS := [["ine", "in"], ["ette", "et"], ["iane", "ian"], ["ence", "ent"], ["elle", "el"], ["ise", "is"]]


## Les évolutions, les bâtiments et les commandes de l'Âge V rejoignent ceux que l'on sait nommer.
static func _static_init() -> void:
	Age2.EVOLUTIONS.merge(EVOS)
	Age2.BATIMENTS.merge(BATS)
	Age2.BATIMENTS.merge(LOGIS)
	Age3.ZONES.merge(ZONES)
	Age3.LOGIS.merge(LOGIS)
	Age3.POUVOIRS.merge(POUVOIRS)
	Age3.POSTES.merge(POSTES)
	Age3.METIERS.merge(METIERS)
	Age4.BIENS.merge(BIENS)
	Age4.COMMANDE_LOTS.merge(COMMANDE_LOTS)
	Age2.COMBATTANTS.merge(SOLDATS)
	for c in SOLDATS:
		Age2.COMMANDES[c] = Age2.recrue(c, SOLDATS[c].lieu)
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
