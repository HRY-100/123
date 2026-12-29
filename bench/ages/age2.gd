extends RefCounted
## Âge II : la recherche de passage, les 14 évolutions et les 12 bâtiments, dont trois prennent sur place
## la suite d'un bâtiment de l'Âge I. Noms, lieux, demandes, tailles et effets sont ceux de
## docs/ARBRE_DES_AGES.md (outils/tests/test_age2.gd compare) ; les autres nombres sont proposés [PI].

const Age1 := preload("res://bench/ages/age1.gd")

const PASSAGE := "passage"             # nom de la recherche, dans la file de la grande tente
const UNITES := 8
const JOURS := 3.0
const DATES := ["", "12 000 av. J.-C.", "8 000 av. J.-C.", "800 av. J.-C.", "l'an 500", "l'an 1450", "l'an 1800", "l'an 1914"]   # entrée dans chaque âge
const ANNEES := ["", -12000, -8000, -800, 500, 1450, 1800, 1914]
const UNITE := {"nourriture": 100, "bois": 75}
const BRANCHES := [["A", "Tronc commun"], ["B", "Eau et marques"], ["C", "Ateliers"], ["D", "Transports et comptes"], ["E", "Défense"]]

## code → nom, lieu de recherche, demandes, taille, effet, icône. Le premier chiffre est l'âge : l'Âge I a
## aussi un A1 et un A2.
const EVOS := {
	"2A1": ["Agriculture", "tente", [], "moyenne", "Ouvre le champ : 2 fois la récolte d'une parcelle", "epi"],
	"2A2": ["Domestication animale", "tente", [], "moyenne", "Ouvre l'enclos et le tissage : viande et laine sans chasser", "troupeau"],
	"2A3": ["Techniques de stockage", "tente", [], "petite", "Réserve de nourriture × 3 ; ouvre le grenier si le village n'en a pas", "graine"],
	"2A4": ["Brique crue", "tente", [], "moyenne", "15 habitants par maison au lieu de 10 ; ouvre la poterie", "brique"],
	"2B1": ["Irrigation", "parcelles", [], "moyenne", "Ouvre le point d'eau : récolte + 50 % pour les champs autour", "eau"],
	"2B2": ["Marques administratives", "tente", ["2A3"], "moyenne", "Ouvre le stockage protégé : on dépose tout au même endroit, près du travail", "sceau"],
	"2C1": ["Poterie", "poterie", [], "petite", "Grain et eau portés × 2", "poterie"],
	"2C2": ["Tissage", "tissage", [], "petite", "Habitants + 40 % de points de vie ; ouvre l'échange de tissus", "tissu"],
	"2C3": ["Cuivre", "metallurgie", [], "grande", "Bois et pierre récoltés + 50 %", "cuivre"],
	"2D1": ["Comptabilité", "stockage", [], "grande", "2 recherches en même temps au bâtiment principal, et dans toutes ses formes suivantes", "compte"],
	"2D2": ["Menuiserie", "menuiserie", [], "moyenne", "Ouvre le bateau de pêche : 3 fois la pêche à pied", "bateau"],
	"2D3": ["Animaux de trait", "ferme", [], "moyenne", "Ouvre le chariot : 1 personne transporte pour 5", "chariot"],
	"2E1": ["Défense villageoise", "tente", [], "petite", "Ouvre le défenseur, le frondeur et la palissade", "defense"],
	"2E2": ["Pointes de cuivre", "metallurgie", ["2C3"], "moyenne", "Dégâts des combattants + 50 %", "lance"],
}

## Ce qui, dans l'effet d'une évolution, attend une autre partie du jeu.
const NOTES := {
	"2C1": "Ouvre aussi l'échange des poteries. Pour l'instant, seul le grain se porte : l'eau va toute seule aux champs.",
	"2C2": "Les combattants aussi.",
	"2E2": "À la chasse, une bête tombe en 2 coups au lieu de 3.",
}

## Bâtiment de l'Âge I → sa forme de l'Âge II et l'évolution qui l'ouvre. Le reste ne change pas : la
## nouvelle forme garde tout ce que l'ancienne savait faire. « court » : nom sur le Cadran ; « demande » : la
## forme se bâtit aussi directement, sans les évolutions de l'Âge I.
const FORMES := {
	"tente": {"nom": "Maison communautaire", "court": "Maison commune", "demande2": "", "sert": "Bâtiment principal : le village se dirige d'ici", "icone": "home", "modele": "age_02/AGE02_MAISON_COMMUNAUTAIRE"},
	"parcelles": {"nom": "Champ", "court": "Champ", "demande2": "2A1", "demande": ["2A1"], "sert": "Produit 2 fois plus qu'une parcelle primitive", "modele": "age_02/AGE02_CHAMP"},
	"ferme": {"nom": "Enclos d'élevage", "court": "Élevage", "demande2": "2A2", "demande": ["2A2"], "sert": "Viande, lait et laine", "modele": "age_02/AGE02_ENCLOS_ELEVAGE"},
	"grenier": {"demande2": "2A3", "demande": ["2A3"], "sert": "30 jours de nourriture en réserve"},
	"maison": {"demande2": "2A4", "sert": "Loge 15 personnes", "loge": 15, "modele": "age_02/AGE02_MAISON_BRIQUE"},
}

## Les neuf nouveaux, moins le grenier qui vient de l'Âge I. Mêmes champs que dans age1.gd.
const BATS := {
	"maison": {"nom": "Maison en matériaux locaux", "court": "Maison", "demande": [], "sert": "Loge 10 personnes", "bois": 120, "pierre": 40, "temps": 60.0, "demi": 5.0, "barre": 3.4, "haut": 4.0, "depots": [], "loge": 10, "icone": "home", "modele": "age_02/AGE02_MAISON"},
	"point_eau": {"nom": "Point d'eau aménagé", "court": "Point d'eau", "demande": ["2B1"], "sert": "Arrose les champs proches", "bois": 60, "pierre": 80, "temps": 45.0, "demi": 3.0, "barre": 2.0, "haut": 2.6, "depots": [], "loge": 0, "icone": "eau", "modele": "age_02/AGE02_POINT_EAU"},
	"stockage": {"nom": "Espace de stockage protégé", "court": "Stockage", "demande": ["2B2"], "sert": "Point de dépôt pour toutes les ressources", "bois": 160, "pierre": 80, "temps": 75.0, "demi": 5.0, "barre": 3.8, "haut": 4.0, "depots": Age1.TOUT, "loge": 0, "icone": "sceau", "modele": "age_02/AGE02_STOCKAGE"},
	"poterie": {"nom": "Atelier de poterie", "court": "Poterie", "demande": ["2A4"], "sert": "Poteries et recherches", "bois": 120, "pierre": 60, "temps": 60.0, "demi": 5.0, "barre": 3.6, "haut": 3.4, "depots": [], "loge": 0, "icone": "poterie", "modele": "age_02/AGE02_POTERIE"},
	"tissage": {"nom": "Atelier de tissage", "court": "Tissage", "demande": ["2A2"], "sert": "Tissus et recherches", "bois": 140, "pierre": 20, "temps": 60.0, "demi": 5.0, "barre": 3.6, "haut": 3.4, "depots": [], "loge": 0, "icone": "tissu", "modele": "age_02/AGE02_TISSAGE"},
	"metallurgie": {"nom": "Atelier de métallurgie primitive", "court": "Métallurgie", "demande": ["2C1"], "sert": "Le four de potier devient four à cuivre", "bois": 120, "pierre": 120, "temps": 75.0, "demi": 5.0, "barre": 3.6, "haut": 3.2, "depots": [], "loge": 0, "icone": "cuivre", "modele": "age_02/AGE02_METALLURGIE"},
	"menuiserie": {"nom": "Atelier de menuiserie", "court": "Menuiserie", "demande": [], "sert": "Bateaux, chariots, charpentes", "bois": 160, "pierre": 20, "temps": 60.0, "demi": 5.0, "barre": 3.6, "haut": 3.4, "depots": [], "loge": 0, "icone": "maillet", "modele": "age_02/AGE02_MENUISERIE"},
	"palissade": {"nom": "Palissade", "court": "Palissade", "demande": ["2E1"], "sert": "Ferme le village aux raids", "bois": 5, "pierre": 0, "temps": 4.0, "demi": 1.0, "barre": 1.0, "haut": 2.2, "depots": [], "loge": 0, "icone": "palissade", "modele": "age_02/AGE02_PALISSADE"},
}
## Une longueur de palissade où l'on passe.
const PORTE := {"nom": "Porte de la palissade", "sert": "On y passe ; elle se ferme devant les pillards", "barre": 0.0, "modele": "age_02/AGE02_PORTE", "clos": "age_02/AGE02_PALISSADE"}

## Menu « Bâtir » de l'Âge II, en deux pages, au nom d'une seule ligne. La maison y prend la place de l'abri et de la hutte [PI].
const MENU := [["Village", ["maison", "stockage", "reserve", "atelier", "poterie", "tissage", "metallurgie", "menuiserie", "palissade"]],
	["Nourriture", ["parcelles", "point_eau", "grenier", "garde_manger", "camp_peche", "ferme", "prairie", "enclos", "piege"]]]

const CHAMP := 2.0                     # récolte d'un champ, par rapport à des parcelles
const ELEVAGE := 2.0                   # nourriture par bête, viande et lait ensemble [PI]
const RESERVE := 3                     # Techniques de stockage
const ARROSAGE := 1.5                  # récolte d'un champ près d'un point d'eau
const VIE := 1.4                       # Tissage : points de vie
const RECOLTE := 1.5                   # Cuivre : bois et pierre
const DEGATS := 1.5                    # Pointes de cuivre
const PECHE := 3.0                     # en bateau, par rapport à la pêche à pied
const CHARGES := 5                     # ce que porte un chariot, en charges d'une personne

# --- Réglages proposés [PI] -----------------------------------------------------------------
const POPULATION_MAX := 320            # une limite, pas un but
const FAMILLE := 5                     # personnes qui viennent ensemble, dès l'Âge II
const ARROSE_R := 25.0                 # d'un point d'eau au milieu du champ (m)
const AU_LARGE := 6                    # bancs de poissons que seul un bateau atteint, apparus avec la Menuiserie
const LARGE_RESTE := 300
const BATEAUX := 2                     # par camp de pêche
const BATEAU_LOIN := 120.0             # du camp de pêche au banc (m)
const PAR_ATELIER := 2                 # personnes qui y fabriquent
const FABRIQUER_S := 15.0              # pour une poterie ou un tissu
const CUISSON := 2                     # bois pour une poterie
const LAINE_MIN := 1.0                 # tissus que permet une bête d'enclos d'élevage, par minute
const LAINE_MAX := 20.0
const OBJETS_MAX := 100
const PORTE_DES := 5                   # longueurs de palissade à partir desquelles une porte s'ouvre au milieu
const LOT := 10                        # poteries ou tissus par échange
const TROC := {"poterie": 100, "tissu": 120}   # nourriture, bois ou pierre reçus pour un lot
const OR := 5                          # une unité d'or en vaut autant

## Qui vient pour combattre. Nombres validés le 26 décembre 2026. portee : en parts
## de la portée de chasse (10 m, 20 avec les Armes de jet) ; 0 : au contact. jet : ce qu'il lance. age3.gd y ajoute les soldats.
static var COMBATTANTS := {
	"defenseur": {"nom": "Défenseur", "vie": 45, "degats": 5.0, "coup_s": 1.2, "portee": 0.0, "jet": "", "demande": "2E1", "prix": {"nourriture": 60, "bois": 20}, "icone": "bouclier", "sert": "Lance et bouclier : il tient tête aux pillards, au contact"},
	"frondeur": {"nom": "Frondeur", "vie": 30, "degats": 4.0, "coup_s": 1.8, "portee": 1.0, "jet": "caillou", "demande": "2E1", "prix": {"nourriture": 40, "pierre": 20}, "icone": "fronde", "sert": "Il lance ses pierres de loin, même par-dessus la palissade"},
	"archer": {"nom": "Archer", "vie": 28, "degats": 4.0, "coup_s": 1.5, "portee": 1.3, "jet": "fleche", "demande": "F2", "prix": {"nourriture": 40, "bois": 30}, "icone": "arc", "sert": "Il tire plus vite et de plus loin que le frondeur"},
}
const FORMER_S := 20.0
const SANS_ARME := {"nom": "", "vie": 25, "degats": 2.0, "coup_s": 1.5, "portee": 0.0, "jet": ""}

## Ce qu'un bâtiment prépare sans le rechercher. prix : « bête » se prend dans un enclos, à la fin.
static var COMMANDES := _commandes()
## Ce que l'on peut connaître et bâtir à l'Âge II.
static var EVOS_II := Age1.EVOS.merged(EVOS)
static var BATS_II := Age1.BATS.merged(BATS)
## Tout ce que l'on sait nommer, d'un âge à l'autre ; age3.gd y ajoute les siens.
static var EVOLUTIONS := EVOS_II.duplicate()
static var BATIMENTS := BATS_II.duplicate()

## Prénoms des descendants [PI] : une racine, puis « ila » pour une femme et « un » pour un homme.
const RACINES := ["Ab", "Ash", "Bar", "Dam", "El", "Er", "Gal", "Had", "Im", "Kar", "Kish", "Lag", "Lam", "Mes", "Nam",
	"Nar", "Ner", "Pal", "Rim", "Sab", "Sham", "Sar", "Sim", "Tab", "Tam", "Ub", "Ur", "Zab", "Zam", "Zir"]
const FINS := [["ila", "un"], ["ana", "ek"], ["ina", "ur"], ["ama", "ib"], ["eya", "ash"], ["uma", "il"]]   # les suivantes toutes les 60 personnes


static func prix() -> Dictionary:
	return {"nourriture": Age1.UNITE.nourriture * UNITES, "bois": Age1.UNITE.bois * UNITES}


static func prix_evo(code: String) -> Dictionary:
	if not EVOS.has(code):
		return Age1.prix_evo(code)
	var u: int = Age1.TAILLES[EVOS[code][3]][0]
	return {"nourriture": UNITE.nourriture * u, "bois": UNITE.bois * u}


## La formation d'un combattant, dans ce type de bâtiment.
static func recrue(c: String, lieu: String) -> Dictionary:
	var e: Dictionary = COMBATTANTS[c]
	return {"nom": e.nom, "court": e.get("court", "Former :\n" + str(e.nom).to_lower()), "lieu": lieu, "demande": e.demande, "prix": e.prix, "temps": e.get("temps", FORMER_S), "icone": e.icone, "sert": e.sert}


static func _commandes() -> Dictionary:
	var d := {
		"bateau": {"nom": "Bateau de pêche", "court": "Bateau\nde pêche", "lieu": "menuiserie", "demande": "2D2", "prix": {"bois": 100}, "temps": 40.0, "icone": "bateau",
			"sert": "Il attend au camp de pêche ; qui va pêcher par là le prend et rapporte 3 fois plus"},
		"chariot": {"nom": "Chariot", "court": "Chariot", "lieu": "menuiserie", "demande": "2D3", "prix": {"bois": 80, "pierre": 20}, "temps": 40.0, "icone": "chariot",
			"sert": "Tiré par une bête de vos enclos ; clic droit sur la menuiserie pour le prendre, et l'on porte 5 charges"},
	}
	d["famille"] = {"nom": "Une famille", "court": "Faire venir\nune famille", "lieu": "tente", "demande": "", "prix": {"nourriture": Age1.PERSONNE.nourriture * FAMILLE}, "temps": Age1.PERSONNE_S, "icone": "groupe",
		"sert": "%d personnes rejoignent le village, s'il y a de quoi les nourrir et les loger" % FAMILLE}
	for c in COMBATTANTS:
		d[c] = recrue(c, "tente")
	for objet in TROC:
		for res in ["nourriture", "bois", "pierre", "or"]:
			var n: int = TROC[objet] if res != "or" else TROC[objet] / OR
			d["%s>%s" % [objet, res]] = {"nom": "Échanger contre %d %s" % [n, res], "court": "Échange :\n%d %s" % [n, res], "lieu": {"poterie": "poterie", "tissu": "tissage"}[objet], "demande": {"poterie": "2C1", "tissu": "2C2"}[objet], "prix": {objet: LOT}, "temps": 20.0,
				"icone": "echange", "sert": "Des nomades de passage les emportent" + (" ; l'or servira aux âges suivants" if res == "or" else ""), "donne": [res, n]}
	return d
