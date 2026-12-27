extends RefCounted
## Âge I : les 19 évolutions et les 12 bâtiments. Noms, lieux, demandes, tailles et effets sont ceux
## de docs/ARBRE_DES_AGES.md (outils/tests/test_age1.gd compare). Les prix en bois et en pierre, les
## durées de chantier et les réglages de l'élevage et des champs sont proposés [PI].

const JOUR := 120.0                    # secondes d'un jour du jeu
const UNITE := {"nourriture": 50, "bois": 50}
const TAILLES := {"petite": [1, 0.5], "moyenne": [2, 1.0], "grande": [4, 2.0]}   # unités, jours
const BRANCHES := [["A", "Tronc commun"], ["B", "Animaux"], ["C", "Plantes"], ["D", "Élevage"], ["E", "Agriculture"], ["F", "Armes"]]

## code → nom, lieu de recherche, demandes, taille, effet, icône.
const EVOS := {
	"A1": ["Outils rudimentaires", "tente", [], "petite", "Récolte + 50 % ; bois et pierre portés + 50 %", "hache"],
	"A2": ["Conservation alimentaire", "tente", [], "petite", "Viande, poisson et fruits portés × 2", "viande"],
	"A3": ["Outils de construction", "tente", ["A1"], "moyenne", "Bâtiments 25 % moins chers ; ouvre les constructions permanentes", "batir"],
	"A4": ["Contenants", "tente", [], "petite", "Graines, bois et pierre portés × 2", "panier"],
	"A5": ["Transmission des savoirs", "tente", ["A4"], "moyenne", "Recherches 25 % plus rapides", "parole"],
	"B1": ["Observation animale", "tente", ["A3"], "petite", "Animaux capturables marqués sur la carte, chances de capture + 50 %", "oeil"],
	"B2": ["Techniques de capture", "tente", ["B1"], "moyenne", "Ouvre les pièges, la capture vivante et l'enclos", "piege"],
	"B3": ["Apprivoisement", "enclos", [], "moyenne", "Domestication 2 fois plus rapide ; ouvre la ferme d'élevage", "chevre"],
	"C1": ["Observation végétale", "tente", ["A3"], "petite", "Zones fertiles visibles sur la carte, cueillette + 25 %", "feuille"],
	"C2": ["Sélection des semences", "tente", ["C1"], "moyenne", "Récolte des parcelles + 25 % ; ouvre les parcelles et le grenier", "graine"],
	"C3": ["Outils agricoles primitifs", "parcelles", [], "petite", "Champs préparés 2 fois plus vite", "houe"],
	"D1": ["Organisation des troupeaux", "ferme", [], "moyenne", "10 animaux par éleveur au lieu de 5", "troupeau"],
	"D2": ["Installations et prairies", "ferme", [], "moyenne", "Moitié moins de nourriture à apporter aux animaux ; ouvre la prairie", "prairie"],
	"D3": ["Gestion de la reproduction", "ferme", [], "moyenne", "Naissances du troupeau 2 fois plus fréquentes", "naissance"],
	"E1": ["Entretien des cultures", "parcelles", ["C3"], "moyenne", "Récolte des parcelles + 25 % de plus", "epi"],
	"E2": ["Cycles agricoles", "parcelles", ["E1"], "moyenne", "Attente entre deux récoltes divisée par 2", "cycle"],
	"E3": ["Outils agricoles perfectionnés", "atelier", ["E2"], "grande", "1 personne par parcelle au lieu de 2", "houe"],
	"F1": ["Armes de jet", "atelier", [], "petite", "Portée de chasse et de combat × 2", "lance"],
	"F2": ["Arc", "atelier", ["F1"], "moyenne", "Ouvre l'archer ; chasse + 50 %", "arc"],
}

const TOUT := ["arbre", "baies", "pierre", "poisson", "viande", "grain", "lait"]

## court : nom sur le Cadran. demande : évolutions et bâtiments. bois, pierre, temps (s pour une personne) [PI]. demi : demi-côté
## du terrain (m) ; barre : rayon où l'on ne passe pas (0 : on marche dessus) ; haut : pour la souris.
## depots : ce que l'on y rapporte ; loge : personnes logées.
const BATS := {
	"tente": {"nom": "Grande tente communautaire", "court": "Grande tente", "demande": [], "sert": "Loge 8 personnes, reçoit les récoltes", "bois": 120, "pierre": 20, "temps": 60.0, "demi": 9.0, "barre": 4.5, "haut": 6.0, "depots": TOUT, "loge": 8, "icone": "tente", "modele": "GRANDE_TENTE"},
	"garde_manger": {"nom": "Garde-manger communautaire", "court": "Garde-manger", "demande": ["A2", "A3"], "sert": "Point de dépôt de nourriture à placer près des proies et des buissons", "bois": 100, "pierre": 20, "temps": 45.0, "demi": 5.0, "barre": 3.6, "haut": 3.2, "depots": ["baies", "poisson", "viande", "grain", "lait"], "loge": 0, "icone": "viande", "modele": "GARDE_MANGER"},
	"reserve": {"nom": "Réserve de matériaux", "court": "Réserve", "demande": ["A3", "A4"], "sert": "Point de dépôt de bois et de pierre", "bois": 100, "pierre": 0, "temps": 45.0, "demi": 5.0, "barre": 3.4, "haut": 2.4, "depots": ["arbre", "pierre"], "loge": 0, "icone": "bois", "modele": "RESERVE"},
	"atelier": {"nom": "Atelier de fabrication", "court": "Atelier", "demande": ["A1", "A3"], "sert": "Recherches d'outils et d'armes", "bois": 120, "pierre": 60, "temps": 60.0, "demi": 5.0, "barre": 3.6, "haut": 2.4, "depots": [], "loge": 0, "icone": "hache", "modele": "ATELIER"},
	"abri": {"nom": "Abri familial rudimentaire", "court": "Abri", "demande": ["A3"], "sert": "Loge 4 personnes", "bois": 50, "pierre": 0, "temps": 35.0, "demi": 3.0, "barre": 2.2, "haut": 2.6, "depots": [], "loge": 4, "icone": "tente", "modele": "ABRI"},
	"hutte": {"nom": "Hutte en bois et végétaux", "court": "Hutte", "demande": ["A3", "A4"], "sert": "Loge 8 personnes", "bois": 90, "pierre": 20, "temps": 60.0, "demi": 5.0, "barre": 3.3, "haut": 3.8, "depots": [], "loge": 8, "icone": "home", "modele": "HUTTE"},
	"enclos": {"nom": "Enclos rudimentaire", "court": "Enclos", "demande": ["A3", "B1", "B2"], "sert": "Garde les animaux capturés vivants", "bois": 100, "pierre": 0, "temps": 50.0, "demi": 7.0, "barre": 5.2, "haut": 1.2, "depots": [], "loge": 0, "icone": "enclos", "modele": "ENCLOS"},
	"parcelles": {"nom": "Parcelles agricoles primitives", "court": "Parcelles", "demande": ["A3", "C1", "C2"], "sert": "Première nourriture cultivée", "bois": 60, "pierre": 0, "temps": 25.0, "demi": 5.0, "barre": 0.0, "haut": 0.0, "depots": [], "loge": 0, "icone": "epi", "modele": "PARCELLES"},
	"ferme": {"nom": "Ferme d'élevage primitive", "court": "Ferme", "demande": ["A3", "B3", "enclos"], "sert": "Nourriture régulière sans chasse", "bois": 160, "pierre": 40, "temps": 75.0, "demi": 7.0, "barre": 5.6, "haut": 2.2, "depots": [], "loge": 0, "icone": "troupeau", "modele": "FERME"},
	"prairie": {"nom": "Prairie d'élevage", "court": "Prairie", "demande": ["ferme", "D2"], "sert": "Les animaux s'y nourrissent seuls", "bois": 60, "pierre": 0, "temps": 35.0, "demi": 7.0, "barre": 0.0, "haut": 0.0, "depots": [], "loge": 0, "icone": "prairie", "modele": "PRAIRIE"},
	"grenier": {"nom": "Grenier communautaire", "court": "Grenier", "demande": ["A3", "C2"], "sert": "Point de dépôt des récoltes, double la réserve de grain", "bois": 120, "pierre": 40, "temps": 60.0, "demi": 5.0, "barre": 3.0, "haut": 3.8, "depots": ["grain"], "loge": 0, "icone": "graine", "modele": "GRENIER"},
	"camp_peche": {"nom": "Camp de pêche", "court": "Pêche", "demande": [], "sert": "Nourriture au bord de l'eau", "bois": 60, "pierre": 0, "temps": 35.0, "demi": 5.0, "barre": 3.6, "haut": 2.0, "depots": ["poisson"], "loge": 0, "icone": "poisson", "modele": "CAMP_PECHE"},
	"piege": {"nom": "Piège", "court": "Piège", "demande": ["B2"], "sert": "Retient la chèvre sauvage qui passe dessus", "bois": 15, "pierre": 0, "temps": 8.0, "demi": 1.0, "barre": 0.0, "haut": 0.6, "depots": [], "loge": 0, "icone": "piege", "modele": "PIEGE"},
}
## Ordre du menu « Bâtir » : douze bâtiments moins la tente, puis le piège, qui n'est pas un bâtiment.
const MENU := ["abri", "hutte", "garde_manger", "reserve", "atelier", "camp_peche", "enclos", "ferme", "prairie", "parcelles", "grenier", "piege"]

# --- Réglages proposés [PI] -----------------------------------------------------------------
const CHARRETTE := {"bois": 120, "pierre": 20}   # ce qu'elle apporte au premier jour : juste de quoi dresser la grande tente
## Selon la difficulté de la partie (facile, normale, difficile).
const VIVRES := [{"nourriture": 100, "bois": 100}, {}, {}]   # ce que la charrette porte en plus de la grande tente
const PILLARDS := [0.7, 1.0, 1.4]      # nombre de pillards d'un raid : × …
const TIRER := 0.7                     # allure de qui tire la charrette, et de ceux qui l'accompagnent en arrivant
const BRANCARDS := 2.3                 # de qui la tire au milieu de la caisse (m)
const DECHARGER := 12.0                # la grande tente ne se dresse que si la charrette est à moins de… (m)
const ARRIVEE := 21.0                  # d'où ils viennent, le premier matin (m)
const PERSONNE := {"nourriture": 50}   # une personne nomade rejoint le camp
const PERSONNE_S := 25.0
const POPULATION_MAX := 60             # à l'Âge I
const FILE_MAX := 5                    # recherches et arrivées en attente dans un bâtiment
const RESERVE_NOURRITURE := 600        # ce que le camp sait garder ; un grenier double

const ENCLOS_PLACES := 8
const FERME_PLACES := 20
const APPRIVOISER_S := 240.0           # 2 jours dans l'enclos ; 1 avec B3
const PAR_ELEVEUR := 5
const LAIT_MIN := 4.0                  # nourriture par animal et par minute
const FOURRAGE_MIN := 1.0              # dont il faut lui rendre… ; moitié avec D2, rien avec une prairie
const NAISSANCE_S := 480.0             # par couple ; moitié avec D3
const GRANDIR_S := 360.0               # un chevreau devient adulte
const PRAIRIE_LOIN := 40.0             # d'une ferme (m)
const RESERVE_FERME := 40.0

const CAPTURE := 0.4                   # chances par essai, + 50 % avec B1
const CAPTURE_S := 1.6
const LASSO := 4.0                     # m
const PIEGE_R := 2.6                   # une chèvre qui passe à moins de… est prise

const PREPARER_S := 20.0               # champ préparé à l'équipe complète ; moitié avec C3
const POUSSE_S := 40.0                 # attente ; moitié avec E2
const RECOLTE := 40.0                  # grain d'une parcelle en terre fertile
const TERRE_PAUVRE := 0.5


static func prix_evo(code: String) -> Dictionary:
	var u: int = TAILLES[EVOS[code][3]][0]
	return {"nourriture": UNITE.nourriture * u, "bois": UNITE.bois * u}


static func nom(x: String) -> String:
	return EVOS[x][0] if EVOS.has(x) else BATS[x].nom
