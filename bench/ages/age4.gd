extends RefCounted
## Âge IV : le passage, la crise que la cité doit traverser pour y arriver, et la ville refaite rue par rue.
## Les conditions sont celles de docs/ARBRE_DES_AGES.md ; les nombres qu'il ne donne pas sont proposés [PI].

const Age1 := preload("res://bench/ages/age1.gd")
const Age3 := preload("res://bench/ages/age3.gd")

const UNITES := 8
const JOURS := 5.0
const HABITANTS := 1000
const SAVOIRS := 2                     # parmi quatre
const VILLAGES := 3                    # qui se nourrissent seuls
const REMPART := 10                    # longueurs terminées, portes comprises [PI]

## Bâtiment → sa forme de l'Âge IV, par-dessus celle qu'il avait.
const FORMES := {
	"tente": {"nom": "Bâtiment administratif", "court": "Centre", "sert": "Bâtiment principal", "icone": "home", "modele": "age_04/AGE04_BATIMENT_ADMINISTRATIF"},
}

## Ce qui se refait rue par rue, et ce que l'on bâtit ensuite : l'aspect seul change.
const REFAITS := {
	"fermette": {"modele": "age_04/AGE04_FERMETTE", "sert": "Une famille de paysans et son champ, sous un toit de chaume"},
	"logis": {"modele": "age_04/AGE04_LOGIS", "sert": "Une famille, dans une maison à pans de bois"},
	"maison": {"modele": "age_04/AGE04_MAISON"},
}
const RUES_J := 4.0                    # jours pour refaire toute la ville
const RUE_MAX := 8                     # maisons d'une rue ; plus longue, elle se refait en plusieurs fois [PI]
const RUE_PIERRE := 5                  # par maison [PI]

# --- La crise [PI] --------------------------------------------------------------------------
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

## Prénoms du Moyen Âge : une racine, puis la fin d'une femme ou d'un homme.
const RACINES := ["Adal", "Ald", "Ans", "Arn", "Aud", "Baud", "Ber", "Clot", "Ebr", "Er", "Folc", "Ger", "God", "Gond", "Gui",
	"Har", "Hild", "Hum", "Isem", "Lam", "Lieu", "Mein", "Od", "Rad", "Rain", "Rich", "Sieg", "Theo", "Wal", "Wil"]
const FINS := [["burge", "bert"], ["garde", "gar"], ["trude", "ric"], ["linde", "bald"], ["wise", "mond"], ["berge", "frid"]]


static func prix() -> Dictionary:
	return {"nourriture": Age3.UNITE.nourriture * UNITES, "pierre": Age3.UNITE.pierre * UNITES}


## Ce que coûte une rue de tant de maisons.
static func prix_rue(maisons: int) -> Dictionary:
	return {"pierre": RUE_PIERRE * maisons}
