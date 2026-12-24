extends RefCounted
## Entrer dans l'Âge II : la recherche de passage, ce que donne la voie choisie, et les trois bâtiments
## de l'Âge I qui prennent sur place une nouvelle forme. Noms, prix et durée : docs/ARBRE_DES_AGES.md
## (outils/tests/test_age2.gd compare). Les autres évolutions et bâtiments de l'âge ne sont pas encore là.

const Age1 := preload("res://bench/ages/age1.gd")

const PASSAGE := "passage"             # nom de la recherche, dans la file de la grande tente
const UNITES := 8
const JOURS := 3.0
const DATES := ["", "12 000 av. J.-C.", "8 000 av. J.-C."]   # entrée dans chaque âge
const ANNEES := ["", -12000, -8000]

## code → nom, effet, icône. Le chiffre est l'âge : l'Âge I a aussi un A1 et un A2.
const EVOS := {
	"2A1": ["Agriculture", "Ouvre le champ : 2 fois la récolte d'une parcelle", "epi"],
	"2A2": ["Domestication animale", "Ouvre l'enclos et le tissage : viande et laine sans chasser", "troupeau"],
}

## Bâtiment de l'Âge I → sa forme de l'Âge II et l'évolution qui l'ouvre. Le reste ne change pas : la
## nouvelle forme garde tout ce que l'ancienne savait faire. « court » : nom sur le Cadran.
const FORMES := {
	"tente": {"nom": "Maison communautaire", "court": "Maison commune", "demande2": "", "sert": "Bâtiment principal : le village se dirige d'ici", "icone": "home", "modele": "age_02/AGE02_MAISON_COMMUNAUTAIRE"},
	"parcelles": {"nom": "Champ", "court": "Champ", "demande2": "2A1", "sert": "Produit 2 fois plus qu'une parcelle primitive", "modele": "age_02/AGE02_CHAMP"},
	"ferme": {"nom": "Enclos d'élevage", "court": "Élevage", "demande2": "2A2", "sert": "Viande, lait et laine", "modele": "age_02/AGE02_ENCLOS_ELEVAGE"},
}

const CHAMP := 2.0                     # récolte d'un champ, par rapport à des parcelles
const ELEVAGE := 2.0                   # nourriture par bête, viande et lait ensemble [PI]

## Prénoms des descendants [PI] : une racine, puis « ila » pour une femme et « un » pour un homme.
const RACINES := ["Ab", "Ash", "Bar", "Dam", "El", "Er", "Gal", "Had", "Im", "Kar", "Kish", "Lag", "Lam", "Mes", "Nam",
	"Nar", "Ner", "Pal", "Rim", "Sab", "Sham", "Sar", "Sim", "Tab", "Tam", "Ub", "Ur", "Zab", "Zam", "Zir"]


static func prix() -> Dictionary:
	return {"nourriture": Age1.UNITE.nourriture * UNITES, "bois": Age1.UNITE.bois * UNITES}
