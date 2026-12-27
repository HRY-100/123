extends RefCounted
## Âge III : le passage, les 16 évolutions, les bâtiments, dont quatre prennent sur place la suite d'un plus
## ancien, et l'armée. Noms, lieux, demandes, tailles et effets sont ceux de docs/ARBRE_DES_AGES.md
## (outils/tests/test_age3.gd et test_cite.gd comparent) ; les autres nombres ont été validés le 26 décembre
## 2026, ceux de l'armée et du repaire le 27 ; ceux des zones sont proposés [PI].

const Age1 := preload("res://bench/ages/age1.gd")
const Age2 := preload("res://bench/ages/age2.gd")

const UNITE := {"nourriture": 150, "pierre": 100}
const BRANCHES := [["A", "Tronc commun"], ["B", "Écrits et commerce"], ["C", "Domaines et cultes"], ["D", "Ouvrages et voisins"], ["E", "Armée"]]

## Comme dans age2.gd : code → nom, lieu de recherche, demandes, taille, effet, icône.
const EVOS := {
	"3A1": ["Administration territoriale", "tente", [], "moyenne", "Territoire où bâtir × 2", "territoire"],
	"3A2": ["Architecture en pierre", "tente", [], "moyenne", "Bâtiments × 2 en points de vie ; ouvre le rempart et le temple", "colonnes"],
	"3A3": ["Travail du fer", "metallurgie", [], "moyenne", "Bois et pierre récoltés + 50 %", "enclume"],
	"3A4": ["Monnaie", "tente", [], "petite", "Ouvre le marché : toute ressource peut s'acheter ou se vendre", "pieces"],
	"3B1": ["Écriture", "tente", [], "moyenne", "Ouvre le bâtiment civique ; recherches 25 % plus rapides", "rouleau"],
	"3B2": ["Lois et fiscalité", "civique", ["3A4"], "moyenne", "Ouvre l'impôt : 1 pièce par habitant et par jour, sans travailleur", "balance"],
	"3B3": ["Routes commerciales", "marche", [], "moyenne", "Ouvre la caravane : plus la cité visitée est loin, plus elle rapporte", "chariot"],
	"3C1": ["Réseaux de production", "tente", ["3A1"], "moyenne", "Ouvre le village : trajets 2 fois plus courts pour les champs et les forêts éloignés", "hameau"],
	"3C2": ["Domaines autonomes", "bourg", [], "moyenne", "Chaque village nourrit seul 100 habitants", "epi"],
	"3C3": ["Cultes communs", "temple", [], "moyenne", "Production + 25 % autour du temple", "flamme"],
	"3D1": ["Ingénierie civile", "tente", ["3A2"], "moyenne", "Pave les routes et ouvre les ponts : déplacements + 50 % sur la route", "pont"],
	"3D2": ["Conduites d'eau", "tente", ["3A2"], "grande", "Ouvre l'aqueduc : habitants par logement + 50 %", "eau"],
	"3D3": ["Diplomatie", "civique", [], "moyenne", "Ouvre l'alliance : un voisin envoie des renforts et commerce sans taxe", "alliance"],
	"3D4": ["Araire", "metallurgie", ["3A3", "2D3"], "moyenne", "Le bœuf tire l'outil : 4 paysans font le travail de 5", "araire"],
	"3E1": ["Infanterie organisée", "camp_militaire", [], "moyenne", "Ouvre l'infanterie légère, l'infanterie lourde et les formations", "formation"],
	"3E2": ["Machines de siège", "camp_militaire", ["3E1"], "grande", "Ouvre la machine de siège : 5 fois plus de dégâts aux murs", "belier"],
}

const NOTES := {
	"3A2": "Pour l'instant, seuls les murs reçoivent des coups. La zone résidentielle s'ouvre à 600 habitants, avec un centre administratif.",
	"3E1": "Les formations se choisissent sur l'écran, pour les combattants que l'on a pris ensemble.",
	"3E2": "Pour l'instant, les seuls murs à abattre sont ceux du repaire des pillards.",
	"3C2": "Ces habitants s'installent en 4 jours. Ils ne se dirigent pas, mais ils paient l'impôt.",
	"3D1": "L'outil Route franchit l'eau : le pont se fait tout seul.",
}

## Les six bâtiments neufs. Mêmes champs que dans age1.gd.
const BATS := {
	"marche": {"nom": "Marché", "court": "Marché", "demande": ["3A4"], "sert": "Achète et vend, contre des pièces", "bois": 200, "pierre": 100, "temps": 90.0, "demi": 7.0, "barre": 5.6, "haut": 4.4, "depots": [], "loge": 0, "icone": "pieces", "modele": "age_03/AGE03_MARCHE"},
	"civique": {"nom": "Bâtiment civique", "court": "Civique", "demande": ["3B1"], "sert": "Lois, impôts, diplomatie", "bois": 100, "pierre": 250, "temps": 120.0, "demi": 7.0, "barre": 5.6, "haut": 6.0, "depots": [], "loge": 0, "icone": "balance", "modele": "age_03/AGE03_CIVIQUE"},
	"bourg": {"nom": "Village", "court": "Village", "demande": ["3C1"], "sert": "Centre d'une zone agricole éloignée : dépôt et réserves", "bois": 250, "pierre": 100, "temps": 120.0, "demi": 9.0, "barre": 7.2, "haut": 4.6, "depots": Age1.TOUT, "loge": 0, "icone": "hameau", "modele": "age_03/AGE03_VILLAGE"},
	"temple": {"nom": "Temple", "court": "Temple", "demande": ["3A2"], "sert": "Rassemble la population", "bois": 80, "pierre": 300, "temps": 120.0, "demi": 7.0, "barre": 5.6, "haut": 7.0, "depots": [], "loge": 0, "icone": "colonnes", "modele": "age_03/AGE03_TEMPLE"},
	"aqueduc": {"nom": "Aqueduc", "court": "Aqueduc", "demande": ["3D2"], "sert": "Amène l'eau de loin", "bois": 60, "pierre": 300, "temps": 120.0, "demi": 5.0, "barre": 3.8, "haut": 6.0, "depots": [], "loge": 0, "icone": "eau", "modele": "age_03/AGE03_AQUEDUC"},
	"camp_militaire": {"nom": "Camp militaire", "court": "Camp militaire", "demande": [], "sert": "Forme les soldats", "bois": 200, "pierre": 100, "temps": 90.0, "demi": 9.0, "barre": 7.0, "haut": 4.6, "depots": [], "loge": 0, "icone": "formation", "modele": "age_03/AGE03_CAMP_MILITAIRE"},
}
const PORTE := {"nom": "Porte du rempart", "sert": "On y passe ; elle se ferme devant les pillards", "barre": 0.0, "modele": "age_03/AGE03_PORTE", "clos": "age_03/AGE03_PORTE_CLOSE"}

## Menu « Bâtir » de l'Âge III : une page de plus, la première.
const MENU := [["Cité", ["marche", "civique", "temple", "aqueduc", "bourg", "camp_militaire", "palissade"]],
	["Maisons et ateliers", ["maison", "stockage", "reserve", "atelier", "poterie", "tissage", "metallurgie", "menuiserie"]],
	["Nourriture", ["parcelles", "point_eau", "grenier", "garde_manger", "camp_peche", "ferme", "prairie", "enclos", "piege"]]]

const UNITES := 8
const JOURS := 3.0
const CHAMPS := 3                      # en service
const HABITANTS := 300
const RESERVE_JOURS := 30              # de nourriture
const SAVOIRS := 2                     # parmi quatre

## Bâtiment → sa forme de l'Âge III, par-dessus celle qu'il avait ; demande2 : l'évolution qui l'ouvre.
const FORMES := {
	"tente": {"nom": "Centre administratif", "court": "Centre", "sert": "Bâtiment principal", "icone": "home", "modele": "age_03/AGE03_CENTRE_ADMINISTRATIF"},
	"grenier": {"nom": "Grenier", "court": "Grenier", "sert": "Le grenier communautaire, agrandi", "modele": "age_03/AGE03_GRENIER"},
	"metallurgie": {"nom": "Forge", "court": "Forge", "sert": "Fait le fer, les outils et les armes", "modele": "age_03/AGE03_FORGE"},
	"palissade": {"nom": "Rempart", "court": "Rempart", "demande2": "3A2", "demande": ["3A2"], "sert": "Mur de pierre autour de la cité", "bois": 0, "pierre": 6, "temps": 6.0, "haut": 3.4, "icone": "rempart", "modele": "age_03/AGE03_REMPART"},
}

# --- Réglages validés le 26 décembre 2026 -----------------------------------------------------
const RATION := 0.25                   # nourriture par personne et par jour, pour compter les 30 jours de réserve
const GRENIER := 2                     # ce qu'un grenier garde de nourriture, par rapport à celui de l'Âge II

const TERRITOIRE := 150.0              # on bâtit à moins de … du centre administratif (m)
const TERRITOIRE_FOIS := 2.0           # Administration territoriale
const MUR := 2.0                       # Architecture en pierre : points de vie
const FER := 1.5                       # bois et pierre récoltés
const ECRITURE := 0.75                 # durée des recherches
const IMPOT := 1.0                     # pièces par habitant et par jour
const FERVEUR := 1.25                  # autour d'un temple, à moins de TEMPLE_R
const TEMPLE_R := 50.0
const ARAIRE := 1.25                   # 4 paysans pour 5
const EAU := 1.5                       # habitants par logement, avec un aqueduc
const PAVE := 1.5                      # vitesse sur une route pavée
const PONT := {"pierre": 5, "bois": 3} # tous les 2 m, en plus de la route
const PONT_MAX := 44.0                 # m d'une rive à l'autre

# Le marché : un lot de 100 vaut 20 pièces, comme l'or des nomades à l'Âge II.
const LOT := 100
const VALEUR := 20.0
const TAXE := 0.2                      # à l'achat comme à la vente
const BOUGE := 0.1                     # ce que chaque lot fait perdre ou prendre au prix
const COURS_MIN := 0.3
const COURS_MAX := 3.0
const RETOUR_J := 5.0                  # jours pour revenir au prix normal

# Les villages.
const BOURG_LOIN := 70.0               # du centre administratif, et d'un autre village (m)
const BOURG_GARDE := 1800              # nourriture qu'il garde, en plus
const DOMAINE := 100                   # habitants que chacun nourrit seul
const DOMAINE_J := 4.0                 # jours pour qu'ils s'installent

## Les cités voisines, hors de la carte : nom, vers où (angle), jours de voyage au-delà du bord, pièces par
## voyage, taxe comprise. Noms inventés.
const VOISINES := {
	"korra": ["Korra", 0.0, 0.25, 40],
	"thalis": ["Thalis", 2.2, 1.0, 90],
	"ombrane": ["Ombrane", 4.0, 2.5, 190],
}
const CARAVANES := 3                   # par marché
const CARAVANE_PRIX := {"bois": 100, "nourriture": 50}
const ALLIANCE_PRIX := {"or": 150}
const RENFORTS := 6                    # combattants que l'allié envoie à chaque raid

# --- L'armée -------------------------------------------------------------------------------
## Mêmes champs que dans age2.gd, et : allure, par rapport à un marcheur ; mur, dégâts aux murs par rapport à
## ceux que reçoit une personne ; temps de formation ; rang dans une formation, 0 devant.
const SOLDATS := {
	"leger": {"nom": "Infanterie légère", "court": "Infanterie\nlégère", "vie": 50, "degats": 6.0, "coup_s": 1.2, "portee": 0.0, "jet": "", "demande": "3E1", "prix": {"nourriture": 60, "bois": 30}, "temps": 20.0, "allure": 1.2, "mur": 1.0, "rang": 1, "icone": "epee",
		"sert": "Épée et petit bouclier : la plus rapide à pied, pour poursuivre et contourner"},
	"lourd": {"nom": "Infanterie lourde", "court": "Infanterie\nlourde", "vie": 90, "degats": 9.0, "coup_s": 1.5, "portee": 0.0, "jet": "", "demande": "3E1", "prix": {"nourriture": 80, "pierre": 60}, "temps": 30.0, "allure": 0.85, "mur": 1.0, "rang": 0, "icone": "hoplite",
		"sert": "Casque, cuirasse, grand bouclier : lente, elle tient le premier rang"},
	"machine": {"nom": "Machine de siège", "court": "Machine\nde siège", "vie": 150, "degats": 12.0, "coup_s": 2.4, "portee": 0.0, "jet": "", "demande": "3E2", "prix": {"nourriture": 50, "bois": 200, "pierre": 50}, "temps": 60.0, "allure": 0.6, "mur": 5.0, "rang": 9, "siege": true, "icone": "belier",
		"sert": "Un bélier sur roues, poussé par une personne. Il ne frappe que les murs"},
}
const MUR_JET := 0.25                  # une flèche ou une pierre contre un mur

## Formations : écart entre deux combattants (m), et ce qu'elles changent une fois formées ; leurs rangs : gens.gd.
const FORMATIONS := {
	"": {"nom": "Libre", "icone": "groupe", "ecart": 1.6, "sert": "Chacun pour soi"},
	"ligne": {"nom": "Ligne", "icone": "ligne", "ecart": 1.3, "coups": 1.2, "sert": "Deux rangs de front : dégâts + 20 %"},
	"colonne": {"nom": "Colonne", "icone": "colonne", "ecart": 1.3, "allure": 1.25, "sert": "Trois de front, pour la route : marche + 25 %"},
	"carre": {"nom": "Carré", "icone": "carre", "ecart": 1.0, "allure": 0.8, "recus": 0.7, "sert": "Boucliers serrés : dégâts reçus − 30 %, marche − 20 %"},
}
const SERRES := 5                      # combattants de la même formation, à moins de SERRES_R, pour qu'elle compte
const SERRES_R := 8.0

# Le repaire fortifié des pillards.
const REPAIRE_LOIN := [230.0, 340.0]   # du centre administratif (m)
const REPAIRE_LIBRE := 60.0            # on ne bâtit pas à moins de … de lui (m)
const REPAIRE_MUR := 1200.0            # points de vie d'une longueur de son enceinte
const REPAIRE_MAISON := 2000.0         # et de la maison du chef
const GARDES := 12                     # ils ont l'arc des vôtres
const GARDE_PORTEE := 30.0             # m : de l'enceinte, un peu plus loin que vos archers
const GARDE_COUP_S := 1.5
const GARDE_ABRI := 0.5                # ce qui le touche d'un trait passé par-dessus l'enceinte
const RELEVE_J := 1.0                  # jours pour qu'un garde tombé soit remplacé

# --- Les zones [PI] -------------------------------------------------------------------------
## Type → nom, monument (type de bâtiment), habitants et évolution qu'elle demande, ce qui y pousse ; age :
## celui qui l'ouvre, s'il vient après. age4.gd ajoute la sienne, comme pour les maisons et les pouvoirs.
static var ZONES := {
	"agricole": {"nom": "Zone agricole", "court": "Zone\nagricole", "monument": "grenier", "habitants": 0, "savoir": "", "bat": "fermette", "icone": "epi", "couleur": Color(0.95, 0.74, 0.2), "sert": "Des fermes y poussent, chacune avec son champ ; quelqu'un s'y installe et le cultive"},
	"residentielle": {"nom": "Zone résidentielle", "court": "Zone\nrésidentielle", "monument": "tente", "habitants": 600, "savoir": "3A2", "bat": "logis", "icone": "home", "couleur": Color(0.35, 0.66, 0.96), "sert": "Des maisons y poussent ; qui s'y installe travaille ailleurs dans la cité"},
}
## Ce qui se bâtit dans les zones, jamais à la main. Mêmes champs que BATS ; famille : personnes par logis ;
## varie : un second modèle, « _B », en alterne ; front : demi-longueur du terrain sur la rue, quand il n'est pas carré.
static var LOGIS := {
	"fermette": {"nom": "Ferme", "court": "Ferme", "demande": [], "sert": "Une famille de paysans et son champ", "bois": 80, "pierre": 20, "temps": 40.0, "demi": 3.0, "front": 5.0, "barre": 2.3, "haut": 3.6, "depots": [], "loge": 0, "famille": 5, "icone": "epi", "modele": "age_03/AGE03_FERMETTE", "varie": true},
	"logis": {"nom": "Maison du quartier", "court": "Maison", "demande": [], "sert": "Une famille, qui travaille ailleurs dans la cité", "bois": 60, "pierre": 60, "temps": 50.0, "demi": 5.0, "barre": 3.6, "haut": 5.0, "depots": [], "loge": 0, "famille": 10, "icone": "home", "modele": "age_03/AGE03_LOGIS", "varie": true},
}
const OISIF_S := 60.0                  # une demi-journée sans rien à faire, et l'on s'installe seul
const DIRIGES := 8                     # travailleurs qui ne partent jamais d'eux-mêmes
const POUSSE_S := 10.0                 # s entre deux chantiers qui sortent de terre dans une même zone
const PARTS := [10, 20, 30]            # votre part des récoltes (%) : contents, ni l'un ni l'autre, mécontents
const PART := 20
const REPAS := 5.0                     # nourriture que mange un habitant installé, par jour
const VIVRES := 1500                   # nourriture qu'un marché garde pour les habitants
const MARCHE_PRES := 60.0              # maison mieux nourrie et plus contente à moins de … du marché (m)
const ARRIVEES := 1.0                  # personnes qui rejoignent une famille par jour, si elle mange
const ACCUEIL := [0.5, 1.0, 1.5]       # famille mécontente, ni l'un ni l'autre, contente
const SALAIRE := 15.0                  # pièces par jour de travail
const COUP_DE_MAIN := 10               # habitants
const COUP_DE_MAIN_J := 2.0
static var POUVOIRS := {
	"moisson": {"nom": "Grande moisson", "zone": "agricole", "icone": "epi", "sert": "Tous les champs sont récoltés tout de suite"},
	"appel": {"nom": "Appel aux familles", "zone": "residentielle", "icone": "groupe", "sert": "Arrivées × 2 pendant 5 jours"},
}
const POUVOIR_J := 15.0                # jours avant de recommencer
const APPEL_J := 5.0
const APPEL := 2.0
## Personnes employées, en plus de celles qui cultivent, élèvent et fabriquent : bâtiment → [combien, homme, femme].
## age4.gd y ajoute les siens.
static var POSTES := {
	"marche": [4, "Marchand", "Marchande"], "civique": [4, "Scribe", "Scribe"], "temple": [2, "Prêtre", "Prêtresse"], "metallurgie": [2, "Forgeron", "Forgeronne"],
	"menuiserie": [2, "Charpentier", "Charpentière"], "stockage": [2, "Magasinier", "Magasinière"], "grenier": [2, "Grenetier", "Grenetière"],
}
static var METIERS := {"parcelles": ["Paysan", "Paysanne"], "fermette": ["Paysan", "Paysanne"], "ferme": ["Éleveur", "Éleveuse"], "poterie": ["Potier", "Potière"], "tissage": ["Tisserand", "Tisserande"]}

## Ce que l'on peut connaître et bâtir à l'Âge III.
static var EVOS_III := Age2.EVOS_II.merged(EVOS)
static var BATS_III := Age2.BATS_II.merged(BATS).merged(LOGIS)

## Prénoms des descendants : une racine, puis la fin d'une femme ou d'un homme.
const RACINES := ["Ael", "Ant", "Aur", "Caec", "Cass", "Claud", "Corn", "Dec", "Dom", "Fab", "Flav", "Hort", "Jul", "Liv",
	"Luc", "Marc", "Max", "Oct", "Oppid", "Pomp", "Port", "Quint", "Serv", "Sext", "Sulp", "Tib", "Tull", "Ulp", "Val", "Vib"]
const FINS := [["ia", "ius"], ["illa", "illus"], ["ina", "inus"], ["iana", "ianus"], ["ula", "ulus"], ["ona", "o"]]


## Les évolutions, les bâtiments et les commandes de l'Âge III rejoignent ceux que l'on sait nommer.
static func _static_init() -> void:
	Age2.EVOLUTIONS.merge(EVOS)
	Age2.BATIMENTS.merge(BATS)
	Age2.BATIMENTS.merge(LOGIS)
	Age2.COMBATTANTS.merge(SOLDATS)
	for c in SOLDATS:
		Age2.COMMANDES[c] = Age2.recrue(c, "camp_militaire")
	for c in VOISINES:
		var v: Array = VOISINES[c]
		Age2.COMMANDES["caravane>" + c] = {"nom": "Caravane vers " + v[0], "court": "Caravane :\n" + v[0], "lieu": "marche", "demande": "3B3", "prix": CARAVANE_PRIX, "temps": 40.0, "icone": "chariot",
			"sert": "Elle va et vient toute seule entre le marché et %s : %d pièces par voyage, taxe comprise" % [v[0], v[3]]}
		Age2.COMMANDES["alliance>" + c] = {"nom": "Alliance avec " + v[0], "court": "Alliance :\n" + v[0], "lieu": "civique", "demande": "3D3", "prix": ALLIANCE_PRIX, "temps": 60.0, "icone": "alliance",
			"sert": "%s envoie %d défenseurs à chaque raid et ne prend plus de taxe. Une seule alliance à la fois" % [v[0], RENFORTS]}


static func prix() -> Dictionary:
	return {"nourriture": Age2.UNITE.nourriture * UNITES, "bois": Age2.UNITE.bois * UNITES}


## Nourriture à garder pour ce nombre de personnes.
static func reserve(personnes: int) -> int:
	return ceili(personnes * RATION * RESERVE_JOURS)


static func prix_evo(code: String) -> Dictionary:
	var u: int = Age1.TAILLES[EVOS[code][3]][0]
	return {"nourriture": UNITE.nourriture * u, "pierre": UNITE.pierre * u}
