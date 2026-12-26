extends RefCounted
## Âge III : ce que demande le passage et ce qu'il change. Trois bâtiments prennent une nouvelle forme, sur
## place. Noms, demandes et usages sont ceux de docs/ARBRE_DES_AGES.md (outils/tests/test_age3.gd compare) ;
## les autres nombres sont proposés [PI]. Les 16 évolutions et les bâtiments neufs viendront ensuite.

const Age2 := preload("res://bench/ages/age2.gd")

const UNITES := 8
const JOURS := 3.0
const CHAMPS := 3                      # en service
const HABITANTS := 300
const RESERVE_JOURS := 30              # de nourriture
const SAVOIRS := 2                     # parmi quatre

## Bâtiment → sa forme de l'Âge III, par-dessus celle qu'il avait.
const FORMES := {
	"tente": {"nom": "Centre administratif", "court": "Centre", "sert": "Bâtiment principal", "icone": "home", "modele": "age_03/AGE03_CENTRE_ADMINISTRATIF"},
	"grenier": {"nom": "Grenier", "court": "Grenier", "sert": "Le grenier communautaire, agrandi", "modele": "age_03/AGE03_GRENIER"},
	"metallurgie": {"nom": "Forge", "court": "Forge", "sert": "Fait le fer, les outils et les armes", "modele": "age_03/AGE03_FORGE"},
}

# --- Réglages proposés [PI] -----------------------------------------------------------------
const RATION := 0.25                   # nourriture par personne et par jour, pour compter les 30 jours de réserve
const GRENIER := 2                     # ce qu'un grenier garde de nourriture, par rapport à celui de l'Âge II

## Prénoms des descendants : une racine, puis la fin d'une femme ou d'un homme.
const RACINES := ["Ael", "Ant", "Aur", "Caec", "Cass", "Claud", "Corn", "Dec", "Dom", "Fab", "Flav", "Hort", "Jul", "Liv",
	"Luc", "Marc", "Max", "Oct", "Oppid", "Pomp", "Port", "Quint", "Serv", "Sext", "Sulp", "Tib", "Tull", "Ulp", "Val", "Vib"]
const FINS := [["ia", "ius"], ["illa", "illus"], ["ina", "inus"], ["iana", "ianus"], ["ula", "ulus"], ["ona", "o"]]


static func prix() -> Dictionary:
	return {"nourriture": Age2.UNITE.nourriture * UNITES, "bois": Age2.UNITE.bois * UNITES}


## Nourriture à garder pour ce nombre de personnes.
static func reserve(personnes: int) -> int:
	return ceili(personnes * RATION * RESERVE_JOURS)
