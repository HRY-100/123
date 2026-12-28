extends RefCounted
## Âge V : le passage, ses bâtiments principaux et la ville refaite rue par rue dans les matières de la Renaissance.
## Noms, conditions et prix sont ceux de docs/ARBRE_DES_AGES.md (outils/tests/test_age5.gd compare). Les façons de
## mesurer une condition et les prénoms sont proposés [PI].

const Age2 := preload("res://bench/ages/age2.gd")
const Age4 := preload("res://bench/ages/age4.gd")

const UNITES := 8
const JOURS := 4.0
const SAVOIRS := 2                     # parmi quatre
const COMPTES_J := 5                   # jours de commerce que l'on compte, celui-ci compris [PI]

## Bâtiment → sa forme de l'Âge V, par-dessus celle qu'il avait. Aucune ne demande d'évolution.
const FORMES := {
	"tente": {"nom": "Hôtel de ville", "court": "Hôtel de\nville", "sert": "Bâtiment principal", "icone": "home", "haut": 13.0, "modele": "age_05/AGE05_HOTEL_DE_VILLE"},
	"grenier": {"nom": "Ferme royale", "court": "Ferme\nroyale", "sert": "Garde la nourriture ; monument de la zone agricole", "haut": 9.0, "icone": "domaine", "modele": "age_05/AGE05_FERME_ROYALE"},
	"halle": {"nom": "Bourse", "court": "Bourse", "haut": 10.0, "modele": "age_05/AGE05_BOURSE"},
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

## Prénoms de la Renaissance : une racine, puis la fin d'une femme ou d'un homme.
const RACINES := ["Alb", "Anton", "August", "Berth", "Cather", "Célest", "Clément", "Col", "Constant", "Crisp", "Fant", "Faust", "Flor", "Guillem", "Honor",
	"Jacqu", "Just", "Laur", "Léont", "Mart", "Mathur", "Nicol", "Paul", "Perr", "Quent", "Rob", "Séver", "Simon", "Valent", "Victor"]
const FINS := [["ine", "in"], ["ette", "et"], ["iane", "ian"], ["ence", "ent"], ["elle", "el"], ["ise", "is"]]


static func prix() -> Dictionary:
	return {"bois": Age4.UNITE.bois * UNITES, "or": Age4.UNITE["or"] * UNITES}
