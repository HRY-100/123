extends RefCounted
## Âge VI : le passage, et la ville refaite rue par rue dans les matières de la Révolution industrielle. Noms,
## conditions et lieux sont ceux de docs/ARBRE_DES_AGES.md (outils/tests/test_age6.gd compare). Les nombres qui n'y étaient pas
## ont été validés le 28 décembre 2026. Les évolutions et les bâtiments de l'âge viendront ensuite.

const Age1 := preload("res://bench/ages/age1.gd")
const Age4 := preload("res://bench/ages/age4.gd")
const Age5 := preload("res://bench/ages/age5.gd")

const UNITES := 8
const JOURS := 4.0
const SAVOIRS := 2                     # parmi quatre

# --- Ce que demande le passage -------------------------------------------------------------
const CHAMPS := 0.5                    # part des travailleurs aux champs qu'il ne faut pas atteindre
const TRESOR_J := 12                   # mois de dépenses en caisse ; un mois dure un jour de jeu, comme pour l'emprunt
const TRESOR_MIN := 3000               # pièces, quand la ville ne dépense presque rien
const TISSUS := 60                     # par jour : trois tisserands, ou deux avec les métiers améliorés
const TISSUS_J := 3                    # jours de suite, sans compter celui-ci

## Bâtiment → sa forme de l'Âge VI, par-dessus celle qu'il avait : voir age5.gd.
const FORMES := {
	"tente": {"nom": "Préfecture", "court": "Préfecture", "sert": "Bâtiment principal", "icone": "home", "haut": 15.0, "modele": "age_06/AGE06_PREFECTURE"},
	"grenier": {"nom": "Halle aux grains", "court": "Halle aux\ngrains", "sert": "Garde la nourriture ; monument de la zone agricole", "haut": 10.0, "icone": "domaine", "modele": "age_06/AGE06_HALLE_AUX_GRAINS"},
	"halle": {"nom": "Grand magasin", "court": "Grand\nmagasin", "haut": 13.0, "modele": "age_06/AGE06_GRAND_MAGASIN"},
}

## Ce qui se refait rue par rue : voir age5.gd. Les fabriques aussi, maintenant.
const REFAITS := {
	"fermette": {"modele": "age_06/AGE06_FERMETTE", "sert": "Une famille de paysans et son champ, dans une ferme de brique"},
	"logis": {"modele": "age_06/AGE06_LOGIS", "sert": "Une famille, dans une maison de brique"},
	"maison": {"modele": "age_06/AGE06_MAISON"},
	"boutique": {"modele": "age_06/AGE06_BOUTIQUE"},
	"fabrique": {"modele": "age_06/AGE06_FABRIQUE"},
}
const ETAGES := {
	"logis": {"famille": 20, "haut": 9.4, "modele": "age_06/AGE06_LOGIS_ETAGE", "sert": "Une famille par étage, dans une maison de brique"},
	"maison": {"loge": 30, "haut": 9.0, "modele": "age_06/AGE06_MAISON_ETAGE", "sert": "Loge 30 personnes, sur deux étages"},
	"boutique": {"famille": 20, "haut": 10.4, "modele": "age_06/AGE06_BOUTIQUE_ETAGE"},
}
const IMMEUBLES := {
	"logis": {"haut": 12.4, "modele": "age_06/AGE06_LOGIS_IMMEUBLE", "sert": "Une famille par étage, dans un immeuble de brique"},
	"maison": {"haut": 12.0, "modele": "age_06/AGE06_MAISON_IMMEUBLE"},
	"boutique": {"haut": 13.4, "modele": "age_06/AGE06_BOUTIQUE_IMMEUBLE"},
}

# --- Prénoms du XIXe siècle ----------------------------------------------------------------
const RACINES := ["Adél", "Alex", "Alph", "Ambr", "Arist", "Arm", "Aurél", "Barnab", "Cam", "Casim", "Charl", "Clar", "Désir", "Edm", "Élé", "Émil",
	"Ern", "Eug", "Félic", "Firm", "Franç", "Gast", "Hect", "Irén", "Jul", "Luc", "Maxim", "Oct", "Théod", "Zéph"]
const FINS := [["ienne", "ien"], ["ie", "ius"], ["ane", "an"], ["ine", "in"], ["onie", "on"], ["ette", "et"]]


static func prix() -> Dictionary:
	return {"or": Age5.UNITE["or"] * UNITES, "pierre": Age5.UNITE.pierre * UNITES}


## Pièces à garder en caisse, pour tant de dépenses par jour.
static func tresor(par_jour: float) -> int:
	return maxi(TRESOR_MIN, ceili(par_jour * TRESOR_J))
