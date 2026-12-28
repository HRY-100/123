extends RefCounted
## Âge IV : le passage, la crise que la cité doit traverser pour y arriver, la ville refaite rue par rue, puis les
## évolutions et les bâtiments de la ville. Noms, lieux, demandes, tailles et effets sont ceux de
## docs/ARBRE_DES_AGES.md (outils/tests/test_ville4.gd compare). Les nombres du passage et de la crise ont été
## validés le 27 décembre 2026, ceux de la ville, de l'armée et du commerce aussi.

const Age1 := preload("res://bench/ages/age1.gd")
const Age2 := preload("res://bench/ages/age2.gd")
const Age3 := preload("res://bench/ages/age3.gd")

const UNITE := {"bois": 150, "or": 100}
const BRANCHES := [["A", "Tronc commun"], ["B", "Terres et livres"], ["C", "Navigation et poudre"], ["D", "Attelages"], ["E", "Armes"]]

## Comme dans age2.gd : code → nom, lieu de recherche, demandes, taille, effet, icône.
const EVOS := {
	"4A1": ["Artisanat urbain", "tente", [], "moyenne", "Ouvre l'atelier : une ressource transformée se vend 3 fois plus cher", "maillet"],
	"4A2": ["Réseaux marchands", "marche", [], "moyenne", "Ouvre la Grande Halle et la zone commerciale ; profit de chaque vente + 50 %", "halle"],
	"4A3": ["Métallurgie", "metallurgie", [], "moyenne", "Fer produit + 50 % ; ouvre l'arsenal", "enclume"],
	"4A4": ["Techniques de construction", "tente", [], "moyenne", "Maisons à étages : 2 fois plus d'habitants sur la même place", "etages"],
	"4B1": ["Charrue lourde", "domaine", [], "moyenne", "Ouvre les terres lourdes, jusque-là incultes : récolte + 25 %", "charrue"],
	"4B2": ["Moulins", "domaine", [], "moyenne", "Ouvre le moulin : moudre ne prend plus de bras, 4 paysans nourrissent autant que 5", "moulin"],
	"4B3": ["Imprimerie", "universite", ["4A3"], "moyenne", "Ouvre l'atelier d'imprimerie : des livres à vendre ; recherches 25 % plus rapides", "livre"],
	"4C1": ["Navigation maritime et fluviale", "chantier_naval", [], "moyenne", "Ouvre le navire marchand : 5 fois la charge d'une caravane", "navire"],
	"4C2": ["Poudre et artillerie", "arsenal", [], "grande", "Ouvre la bombarde : portée × 2 et murs de pierre percés", "bombarde"],
	"4D1": ["Collier d'épaule", "domaine", ["2D3"], "petite", "Charge des chariots × 2", "collier"],
	"4E1": ["Arbalète", "chateau", [], "moyenne", "Ouvre l'arbalétrier : 2 fois plus de dégâts aux soldats en armure", "arbalete"],
	"4E2": ["Protections défensives", "metallurgie", ["4A3"], "moyenne", "Soldats + 50 % de points de vie ; ouvre le chevalier", "armure"],
}

const NOTES := {
	"4A2": "Le marché où on la cherche devient la Grande Halle. Le gain vaut aussi pour les caravanes et les navires, pas pour revendre un achat. Des marchands de passage y viennent passer commande.",
	"4A3": "Le fer se compte avec la pierre, rapportée moitié plus vite.",
	"4A4": "Un étage de plus à chaque maison déjà refaite ou neuve. Ouvre aussi le chantier naval, l'université et, avec la Métallurgie, le château fort.",
	"4B1": "Les terres pauvres sont des terres lourdes : elles donnent maintenant autant que les fertiles.",
	"4B2": "Le grenier devient moulin, au même endroit, et garde sa réserve. À l'Âge V, la Ferme royale moud aussi.",
	"4C2": "La bombarde tire de plus loin que les gardes du fort. Elle ne vise que les murs, et le reste de l'armée n'entame presque pas la pierre.",
	"4E1": "Un pillard sur trois porte une armure, et tous les gardes du fort.",
	"4E2": "Vaut pour tous ceux qui portent une arme, tout de suite ; pas pour les engins de siège.",
}

## Les bâtiments neufs. Mêmes champs que dans age1.gd. La Grande Halle ne se bâtit pas : c'est un marché, le
## premier, qui la devient avec les Réseaux marchands.
const BATS := {
	"domaine": {"nom": "Domaine seigneurial", "court": "Domaine", "demande": [], "sert": "Recherches agricoles ; dirige la zone agricole qui l'entoure", "bois": 200, "pierre": 250, "temps": 120.0, "demi": 9.0, "barre": 7.2, "haut": 8.6, "depots": ["baies", "poisson", "viande", "grain", "lait"], "loge": 0, "icone": "domaine", "modele": "age_04/AGE04_DOMAINE"},
	"echoppe": {"nom": "Atelier", "court": "Atelier\nd'artisans", "demande": ["4A1"], "sert": "Transforme les matières en biens à vendre", "bois": 180, "pierre": 80, "temps": 75.0, "demi": 5.0, "barre": 3.8, "haut": 6.6, "depots": [], "loge": 0, "icone": "maillet", "modele": "age_04/AGE04_ATELIER"},
	"halle": {"nom": "Grande Halle", "court": "Grande Halle", "demande": ["marche", "4A2"], "sert": "Monument du commerce, un seul par ville : foires, commandes et zone commerciale", "bois": 200, "pierre": 100, "temps": 90.0, "demi": 7.0, "barre": 5.6, "haut": 9.0, "depots": [], "loge": 0, "icone": "halle", "modele": "age_04/AGE04_GRANDE_HALLE"},
	"imprimerie": {"nom": "Atelier d'imprimerie", "court": "Imprimerie", "demande": ["4B3"], "sert": "Produit des livres", "bois": 220, "pierre": 120, "temps": 90.0, "demi": 5.0, "barre": 3.8, "haut": 7.0, "depots": [], "loge": 0, "icone": "livre", "modele": "age_04/AGE04_IMPRIMERIE"},
	"chantier_naval": {"nom": "Chantier naval", "court": "Chantier\nnaval", "demande": ["4A4"], "sert": "Navires de mer et de fleuve", "bois": 300, "pierre": 100, "temps": 120.0, "demi": 7.0, "barre": 5.4, "haut": 6.4, "depots": [], "loge": 0, "icone": "navire", "modele": "age_04/AGE04_CHANTIER_NAVAL"},
	"universite": {"nom": "Université", "court": "Université", "demande": ["4A4"], "sert": "Recherches du savoir", "bois": 150, "pierre": 400, "temps": 150.0, "demi": 9.0, "barre": 7.2, "haut": 10.0, "depots": [], "loge": 0, "icone": "ecole", "modele": "age_04/AGE04_UNIVERSITE"},
	"arsenal": {"nom": "Arsenal", "court": "Arsenal", "demande": ["4A3"], "sert": "Armes, poudre et canons", "bois": 250, "pierre": 250, "temps": 120.0, "demi": 7.0, "barre": 5.6, "haut": 7.6, "depots": [], "loge": 0, "icone": "bombarde", "modele": "age_04/AGE04_ARSENAL"},
	"chateau": {"nom": "Château fort", "court": "Château fort", "demande": ["4A3", "4A4"], "sert": "Tient une région et abrite ses habitants", "bois": 300, "pierre": 800, "temps": 240.0, "demi": 11.0, "barre": 9.8, "haut": 15.0, "depots": [], "loge": 0, "icone": "chateau", "modele": "age_04/AGE04_CHATEAU_FORT"},
}

## Menu « Bâtir » de l'Âge IV : une page de plus, la première.
const MENU := [["Ville", ["domaine", "echoppe", "imprimerie", "chantier_naval", "universite", "arsenal", "chateau"]]] + Age3.MENU

const UNITES := 8
const JOURS := 5.0
const SAVOIRS := 2                     # parmi quatre
const VILLAGES := 3                    # qui se nourrissent seuls
const REMPART := 10                    # longueurs terminées, portes comprises [PI]

## Bâtiment → sa forme de l'Âge IV, par-dessus celle qu'il avait ; demande2 : l'évolution qui l'ouvre.
const FORMES := {
	"tente": {"nom": "Bâtiment administratif", "court": "Centre", "sert": "Bâtiment principal", "icone": "home", "modele": "age_04/AGE04_BATIMENT_ADMINISTRATIF"},
	"grenier": {"nom": "Moulin", "court": "Moulin", "demande2": "4B2", "sert": "Eau ou vent à la place des bras ; monument de la zone agricole", "haut": 9.6, "icone": "moulin", "modele": "age_04/AGE04_MOULIN"},
}

## Ce qui se refait rue par rue, et ce que l'on bâtit ensuite : l'aspect seul change.
const REFAITS := {
	"fermette": {"modele": "age_04/AGE04_FERMETTE", "sert": "Une famille de paysans et son champ, sous un toit de chaume"},
	"logis": {"modele": "age_04/AGE04_LOGIS", "sert": "Une famille, dans une maison à pans de bois"},
	"maison": {"modele": "age_04/AGE04_MAISON"},
	"boutique": {"modele": "age_04/AGE04_BOUTIQUE"},
}
## Les mêmes avec les Techniques de construction : un étage de plus. La ferme n'en a pas [PI].
const ETAGES := {
	"logis": {"famille": 20, "haut": 7.8, "modele": "age_04/AGE04_LOGIS_ETAGE", "sert": "Une famille par étage, dans une maison à pans de bois"},
	"maison": {"loge": 30, "haut": 7.0, "modele": "age_04/AGE04_MAISON_ETAGE", "sert": "Loge 30 personnes, sur deux étages"},
	"boutique": {"famille": 20, "haut": 9.6, "modele": "age_04/AGE04_BOUTIQUE_ETAGE"},
}
const RUES_J := 4.0                    # jours pour refaire toute la ville
const RUE_MAX := 8                     # maisons d'une rue ; plus longue, elle se refait en plusieurs fois [PI]
const RUE_PIERRE := 5                  # par maison [PI]

# --- La ville --------------------------------------------------------------------------
const RESEAUX := 1.5                   # Réseaux marchands : pièces de chaque vente
const FER := 1.5                       # Métallurgie : pierre et fer récoltés
const CHARRUE := 1.25                  # récolte de tous les champs
const MOULIN := 1.25                   # ce que nourrit un grain passé au moulin
const PRESSE := 0.75                   # Imprimerie : durée des recherches
const COLLIER := 2                     # Collier d'épaule : charge d'un chariot
## Ce que les ateliers vendent : où, l'évolution qu'il faut, ce qu'il en coûte pour un, et combien de fois plus
## cher que ses matières il se vend. LOT_BIENS se vendent ensemble.
## age5.gd y ajoute les siens, comme pour les commandes.
static var BIENS := {
	"bien": {"nom": "Biens d'artisans", "lieu": "echoppe", "demande": "4A1", "matieres": {"bois": 5, "pierre": 5}, "fois": 3.0},
	"livre": {"nom": "Livres", "lieu": "imprimerie", "demande": "4B3", "matieres": {"bois": 10}, "fois": 5.0},
}
const LOT_BIENS := 10
# Le navire marchand, qui prend la rivière jusqu'au bord de la carte.
const NAVIRE := 5                      # ce qu'il rapporte, par rapport à une caravane
const NAVIRES := 2                     # par chantier naval
const NAVIRE_PRIX := {"bois": 400, "or": 150}
const NAVIRE_S := 80.0
const NAVIRE_ALLURE := 1.6             # par rapport à un marcheur
## Personnes employées : voir age3.gd.
const POSTES := {
	"arsenal": [3, "Armurier", "Armurière"], "domaine": [2, "Régisseur", "Régisseuse"], "chantier_naval": [4, "Charpentier de marine", "Charpentière de marine"], "universite": [4, "Maître", "Maîtresse"],
}
const METIERS := {"echoppe": ["Artisan", "Artisane"], "imprimerie": ["Imprimeur", "Imprimeuse"], "boutique": ["Marchand", "Marchande"]}

# --- La zone commerciale, les commandes, la foire [PI] ------------------------------------------
## Voir age3.gd.
const ZONES := {
	"commerciale": {"nom": "Zone commerciale", "court": "Zone\ncommerciale", "age": 4, "monument": "halle", "savoirs": [], "bat": "boutique", "icone": "shop", "couleur": Color(0.95, 0.42, 0.74), "sert": "Des boutiques y poussent ; un marchand s'y installe et vit au-dessus avec sa famille"},
}
const LOGIS := {
	"boutique": {"nom": "Boutique", "court": "Boutique", "demande": [], "sert": "Un marchand vend au rez-de-chaussée et vit au-dessus avec sa famille", "bois": 100, "pierre": 60, "temps": 60.0, "demi": 5.0, "barre": 3.6, "haut": 7.6, "depots": [], "loge": 0, "famille": 10, "icone": "shop", "modele": "age_04/AGE04_BOUTIQUE", "varie": true},
}
const POUVOIRS := {
	"foire": {"nom": "Foire", "zone": "commerciale", "icone": "flag", "sert": "Ventes × 2 pendant 5 jours ; les caravanes de toutes les villes connues arrivent"},
}
const FOIRE_J := 5.0
const FOIRE := 2.0
const CLIENT := 1.0                    # pièces que chaque habitant dépense par jour à la boutique la plus proche
const CLIENTS := 40                    # habitants qu'une boutique sert au plus
const BOUTIQUE_POUR := 4               # maisons et fermes habitées : une boutique de plus, et l'on s'y installe seul
const COMMANDE_J := 5.0                # jours que le marchand attend
const COMMANDE_FOIS := 2               # par rapport au prix normal du marché, taxe comprise
const COMMANDE_REPIT_J := 2.0          # jours entre deux marchands
const COMMANDES := 2                   # marchands qui attendent en même temps
static var COMMANDE_LOTS := {"nourriture": [2, 5], "bois": [2, 5], "pierre": [2, 5], "bien": [1, 3], "livre": [1, 3]}   # de … à …

# --- L'armée -----------------------------------------------------------------------------
## Mêmes champs que dans age3.gd, et : lieu, où il se forme ; armure, dégâts à qui en porte une ; siege, ne vise que
## les murs ; perce, la pierre ne l'arrête pas.
const SOLDATS := {
	"arbaletrier": {"nom": "Arbalétrier", "vie": 35, "degats": 6.0, "coup_s": 2.2, "portee": 1.3, "jet": "carreau", "lieu": "chateau", "demande": "4E1", "prix": {"nourriture": 70, "or": 40}, "temps": 30.0, "allure": 1.0, "mur": 1.0, "rang": 3, "armure": 2.0, "icone": "arbalete",
		"sert": "Lent à recharger, il perce les armures : dégâts doublés à qui en porte une"},
	"chevalier": {"nom": "Chevalier", "vie": 110, "degats": 12.0, "coup_s": 1.5, "portee": 0.0, "jet": "", "lieu": "chateau", "demande": "4E2", "prix": {"nourriture": 120, "or": 75}, "temps": 45.0, "allure": 1.9, "mur": 1.0, "rang": 0, "icone": "cheval",
		"sert": "À cheval et en mailles : le plus rapide et le plus solide de vos soldats"},
	"bombarde": {"nom": "Bombarde", "vie": 120, "degats": 40.0, "coup_s": 5.0, "portee": 2.0, "jet": "boulet", "lieu": "arsenal", "demande": "4C2", "prix": {"bois": 200, "pierre": 100, "or": 150}, "temps": 90.0, "allure": 0.5, "mur": 5.0, "rang": 9, "siege": true, "perce": true, "icone": "bombarde",
		"sert": "Un gros canon sur roues : il perce les murs de pierre, de loin. Il ne vise que les murs"},
}
const SIEGE := ["machine", "bombarde", "canon"]   # ne visent que les murs ; le canon vient à l'Âge V
const PROTECTION := 1.5                # Protections défensives : points de vie de qui porte une arme
const ARMURE := 2.0                    # points de vie d'un pillard en armure, par rapport aux autres
const EN_ARMURE := 3                   # un pillard sur …
# Le repaire des pillards, rebâti en pierre.
const PIERRE := 0.25                   # ce qu'elle laisse passer, sauf d'une bombarde
const VEILLE := 47.0                   # ses gardes voient venir à … de l'enceinte (m), et sortent par la brèche
const REPIT_J := 4.0                   # jours avant le prochain raid, le temps de rebâtir
# Le château fort.
const REGION := 45.0                   # m
const ABRI := 50                       # personnes
const CLOCHE := 90.0                   # on l'entend à moins de… (m)
const TIREURS := 2                     # arbalétriers de la garnison
const PAR_TIREUR := 5                  # personnes abritées par tireur de plus
const VOLEE := 4.0                     # dégâts d'un trait, avant ce que l'on a appris
const VOLEE_S := 2.0
const CARREAU := 2.0                   # par rapport à cela, sur une armure
const CRENEAUX := 9.0                  # hauteur d'où partent les traits (m)

# --- La crise, validée le 27 décembre 2026 --------------------------------------------------------------------------
## prevoir : ce qu'il vaut mieux avoir avant de lancer le passage ; faire : ce qu'il faut tenir.
const CRISES := {
	"recolte": {"nom": "Mauvaise récolte", "icone": "epi", "dit": "Les champs donnent moitié moins.", "faire": "Votre réserve nourrit la ville : elle ne doit pas se vider."},
	"commerce": {"nom": "Commerce coupé", "icone": "pieces", "dit": "Le marché est fermé, l'impôt ne rentre plus.", "faire": "Votre caisse fait vivre la cité : elle ne doit pas se vider."},
	"pillards": {"nom": "Grand raid", "icone": "bouclier", "dit": "Les pillards visent le centre administratif.", "faire": "Repoussez-les avant qu'il tombe."},
}
const CRISE_J := 2.0                   # toujours moins que la recherche la plus rapide
const MANQUE_J := 0.5                  # ce que la cité supporte sans pain ou sans argent
const MOISSON := 0.5
const FAMINE := 0.15                   # part des habitants installés sans repas : la réserve ne suffit plus
const SOLDE := 0.25                    # pièces par habitant et par jour, commerce coupé
const ALERTE_J := 0.25                 # entre l'alerte et le grand raid
const PILLARDS := 30
const COMBATTANTS := 15                # ce qu'il vaut mieux avoir contre eux
const CENTRE_VIE := 1500.0             # × 2 avec Architecture en pierre, toujours connue

## Ce que l'on peut connaître et bâtir à l'Âge IV.
static var EVOS_IV := Age3.EVOS_III.merged(EVOS)
static var BATS_IV := Age3.BATS_III.merged(BATS).merged(LOGIS)

## Prénoms du Moyen Âge : une racine, puis la fin d'une femme ou d'un homme.
const RACINES := ["Adal", "Ald", "Ans", "Arn", "Aud", "Baud", "Ber", "Clot", "Ebr", "Er", "Folc", "Ger", "God", "Gond", "Gui",
	"Har", "Hild", "Hum", "Isem", "Lam", "Lieu", "Mein", "Od", "Rad", "Rain", "Rich", "Sieg", "Theo", "Wal", "Wil"]
const FINS := [["burge", "bert"], ["garde", "gar"], ["trude", "ric"], ["linde", "bald"], ["wise", "mond"], ["berge", "frid"]]


## Les évolutions, les bâtiments et les commandes de l'Âge IV rejoignent ceux que l'on sait nommer.
static func _static_init() -> void:
	Age2.EVOLUTIONS.merge(EVOS)
	Age2.BATIMENTS.merge(BATS)
	Age2.BATIMENTS.merge(LOGIS)
	Age3.ZONES.merge(ZONES)
	Age3.LOGIS.merge(LOGIS)
	Age3.POUVOIRS.merge(POUVOIRS)
	Age3.POSTES.merge(POSTES)
	Age3.METIERS.merge(METIERS)
	Age2.COMBATTANTS.merge(SOLDATS)
	for c in SOLDATS:
		Age2.COMMANDES[c] = Age2.recrue(c, SOLDATS[c].lieu)
	for c in Age3.VOISINES:
		var v: Array = Age3.VOISINES[c]
		Age2.COMMANDES["navire>" + c] = {"nom": "Navire vers " + v[0], "court": "Navire :\n" + v[0], "lieu": "chantier_naval", "demande": "4C1", "prix": NAVIRE_PRIX, "temps": NAVIRE_S, "icone": "navire",
			"sert": "Il descend et remonte la rivière tout seul : %d fois ce que rapporte une caravane vers %s" % [NAVIRE, v[0]]}


static func prix_evo(code: String) -> Dictionary:
	var u: int = Age1.TAILLES[EVOS[code][3]][0]
	return {"bois": UNITE.bois * u, "or": UNITE["or"] * u}


## Pièces que vaut un lot de ces biens, au prix normal.
static func valeur(bien: String) -> float:
	var matieres: int = BIENS[bien].matieres.values().reduce(func(a, b): return a + b, 0)
	return matieres * LOT_BIENS * Age3.VALEUR / Age3.LOT * BIENS[bien].fois


static func prix() -> Dictionary:
	return {"nourriture": Age3.UNITE.nourriture * UNITES, "pierre": Age3.UNITE.pierre * UNITES}


## Ce que coûte une rue de tant de maisons.
static func prix_rue(maisons: int) -> Dictionary:
	return {"pierre": RUE_PIERRE * maisons}
