extends RefCounted
## Âge VII : le passage, et la ville refaite rue par rue dans les matières de l'Ère moderne. Noms, conditions et lieux sont
## ceux de docs/ARBRE_DES_AGES.md (outils/tests/test_age7.gd compare). Les nombres marqués [PI] sont proposés. Les
## évolutions et les bâtiments de l'âge viendront ensuite.

const Age6 := preload("res://bench/ages/age6.gd")

const UNITES := 8
const JOURS := 5.0
const SAVOIRS := 2                     # parmi quatre

# --- Ce que demande le passage -------------------------------------------------------------
const STOCK := {"pierre": 200, "petrole": 20}   # acier et pétrole au-dessous desquels ils sont en rupture [PI]
const STOCK_J := 3                     # jours de suite sans rupture [PI]

## Bâtiment → sa forme de l'Âge VII, par-dessus celle qu'il avait : voir age5.gd.
const FORMES := {
	"tente": {"nom": "Centre de contrôle", "court": "Centre de\ncontrôle", "sert": "Bâtiment principal", "icone": "home", "haut": 17.0, "modele": "age_07/AGE07_CENTRE_DE_CONTROLE"},
	"grenier": {"nom": "Ferme mécanisée", "court": "Ferme\nmécanisée", "sert": "Garde la nourriture ; monument de la zone agricole", "haut": 14.0, "icone": "domaine", "modele": "age_07/AGE07_FERME_MECANISEE"},
	"halle": {"nom": "Palais des expositions", "court": "Palais des\nexpositions", "haut": 15.0, "modele": "age_07/AGE07_PALAIS_DES_EXPOSITIONS"},
}

## Ce qui se refait rue par rue : voir age5.gd. Les bureaux aussi, maintenant.
const REFAITS := {
	"fermette": {"modele": "age_07/AGE07_FERMETTE", "sert": "Une famille de paysans et son champ, dans une ferme de béton et d'enduit"},
	"logis": {"modele": "age_07/AGE07_LOGIS", "sert": "Une famille, dans une maison à toit plat"},
	"maison": {"modele": "age_07/AGE07_MAISON"},
	"boutique": {"modele": "age_07/AGE07_BOUTIQUE"},
	"fabrique": {"modele": "age_07/AGE07_FABRIQUE"},
	"bureau": {"modele": "age_07/AGE07_BUREAU", "haut": 20.4},
}
const ETAGES := {
	"logis": {"famille": 20, "haut": 9.4, "modele": "age_07/AGE07_LOGIS_ETAGE", "sert": "Une famille par étage, dans une maison à toit plat"},
	"maison": {"loge": 30, "haut": 9.0, "modele": "age_07/AGE07_MAISON_ETAGE", "sert": "Loge 30 personnes, sur deux étages"},
	"boutique": {"famille": 20, "haut": 10.4, "modele": "age_07/AGE07_BOUTIQUE_ETAGE"},
}
const IMMEUBLES := {
	"logis": {"haut": 12.4, "modele": "age_07/AGE07_LOGIS_IMMEUBLE", "sert": "Une famille par étage, dans un immeuble à terrasses"},
	"maison": {"haut": 12.0, "modele": "age_07/AGE07_MAISON_IMMEUBLE"},
	"boutique": {"haut": 13.4, "modele": "age_07/AGE07_BOUTIQUE_IMMEUBLE"},
}
const OUVRIERS := {
	"logis": {"haut": 16.0, "modele": "age_07/AGE07_LOGIS_OUVRIER", "sert": "Des logements modernes : deux fois plus de familles sur la même place"},
}

# --- Prénoms du début du XXe siècle [PI] ------------------------------------------------------
const RACINES := ["André", "Arl", "Bern", "Colin", "Dan", "Éli", "Fern", "Gaby", "Georg", "Germ", "Gilb", "Gin", "Henri", "Jos", "Lil", "Luci", "Mad",
	"Marc", "Mauric", "Nel", "Odil", "Paul", "Raym", "Ren", "Rol", "Simon", "Suz", "Thér", "Viv", "Yv"]
const FINS := [["ette", "et"], ["ine", "in"], ["onne", "on"], ["elle", "el"], ["iane", "ian"], ["ande", "and"]]


static func prix() -> Dictionary:
	return {"or": Age6.UNITE["or"] * UNITES, "pierre": Age6.UNITE.pierre * UNITES}
