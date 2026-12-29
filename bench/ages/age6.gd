extends RefCounted
## Âge VI : le passage, la ville refaite rue par rue dans les matières de la Révolution industrielle, puis les
## évolutions et les bâtiments, l'armée comprise. Noms, conditions, lieux, demandes, tailles et effets sont ceux de
## docs/ARBRE_DES_AGES.md (outils/tests/test_age6.gd, test_ville6.gd et test_armee6.gd comparent). Les nombres du passage ont
## été validés le 28 décembre 2026, ceux de la ville le 29 ; ceux de l'armée sont proposés [PI]. La zone de bureaux et les
## équipes viendront ensuite.

const Age1 := preload("res://bench/ages/age1.gd")
const Age2 := preload("res://bench/ages/age2.gd")
const Age3 := preload("res://bench/ages/age3.gd")
const Age4 := preload("res://bench/ages/age4.gd")
const Age5 := preload("res://bench/ages/age5.gd")

const UNITE := {"or": 500, "pierre": 250}
const BRANCHES := [["A", "Tronc commun"], ["B", "Rails et télégraphe"], ["C", "Santé et réserve"], ["D", "Terres, école et logements"], ["E", "Armes"]]

## Comme dans age2.gd : code → nom, lieu de recherche, demandes, taille, effet, icône.
const EVOS := {
	"6A1": ["Machine à vapeur", "tente", [], "grande", "Production des mines et manufactures × 2 ; ouvre la mine de charbon", "vapeur"],
	"6A2": ["Sidérurgie", "echoppe", [], "moyenne", "Ouvre l'acier : bâtiments et machines + 50 % de points de vie", "acier"],
	"6A3": ["Machines-outils", "usine_mecanique", [], "moyenne", "Production des usines + 50 %", "engrenage"],
	"6A4": ["Standardisation", "usine_mecanique", ["6A3"], "moyenne", "Usines, trains et armes 30 % moins chers", "liste"],
	"6A5": ["Moteur thermique", "usine_mecanique", ["6A3"], "grande", "Ouvre le camion : 4 fois la charge d'un chariot, sans rails ; ouvre le puits", "camion"],
	"6B1": ["Rails et locomotives", "gare", [], "moyenne", "Ouvre le train : 1 train transporte comme 20 chariots", "train"],
	"6B2": ["Télégraphe", "transmissions", [], "moyenne", "Ouvre la zone de bureaux ; prix de toutes les villes visibles, ventes + 25 %", "telegraphe"],
	"6C1": ["Antisepsie", "hopital", [], "moyenne", "Malades et blessés guéris 2 fois plus vite", "sante"],
	"6C2": ["Fortifications et réserve", "chateau", [], "moyenne", "Ouvre la mobilisation : 1 habitant sur 20 prend les armes en cas d'alerte", "reserve"],
	"6D1": ["Engrais", "usine_mecanique", [], "moyenne", "Récolte + 25 %, même sur les terres pauvres", "epi"],
	"6D2": ["Enseignement public", "ecole", [], "moyenne", "Production des travailleurs formés + 25 %", "ecole"],
	"6D3": ["Logement ouvrier", "tente", [], "moyenne", "Ouvre la densité moyenne, avec les quartiers ouvriers : habitants par lot × 2", "immeuble"],
	"6E1": ["Armes à répétition", "manufacture_armes", ["5E1"], "moyenne", "Cadence de tir × 2", "fusil"],
	"6E2": ["Artillerie rayée", "manufacture_armes", ["5E2"], "moyenne", "Portée des canons + 50 %", "canon"],
}

const NOTES := {
	"6A1": "Un charbon par objet. Bois et charbon n'ont plus qu'un compteur ; vide, on travaille à la main.",
	"6A2": "Vaut pour les remparts, le château, la préfecture et les engins de siège. Le compteur de fer devient celui de l'acier.",
	"6A3": "Vaut pour l'usine sidérurgique, la manufacture de tissus et les fabriques.",
	"6A4": "Vaut aussi pour les camions et les fabriques des zones, pas pour la nourriture des soldats.",
	"6A5": "Le pétrole est marqué sur la carte ; une terre sur trois n'en a pas, un contrat le remplace.",
	"6B1": "Un train par gare. Sa voie va jusqu'au bord de la carte. Il ramène aussi des voyageurs, qui s'installent s'il y a de la place.",
	"6B2": "Vous vendez à la ville qui paie le mieux. La zone de bureaux n'est pas encore dans le jeu.",
	"6C1": "Vaut pour tous, tant qu'un hôpital est en service.",
	"6C2": "Quand un raid arrive, les réservistes laissent leur travail, se rangent devant le fort et se dirigent comme des soldats. Le raid fini, ils rentrent.",
	"6D2": "Une école forme dix personnes par jour, une fois pour toutes.",
	"6D3": "Vaut pour les maisons de la zone résidentielle, une fois refaites.",
	"6E1": "Vaut pour les fusiliers, les réservistes et les tireurs du fort moderne.",
	"6E2": "Vaut pour le canon mobile, pas pour la bombarde.",
}

## Les bâtiments neufs. Mêmes champs que dans age1.gd.
const BATS := {
	"mine": {"nom": "Mine de charbon", "court": "Mine\nde charbon", "demande": ["6A1"], "sert": "Alimente les machines ; se bâtit sur un gisement, ou devient un dépôt livré par contrat", "bois": 0, "pierre": 400, "temps": 120.0, "demi": 7.0, "barre": 5.6, "haut": 15.0, "depots": [], "loge": 0, "places": 10, "icone": "charbon", "modele": "age_06/AGE06_MINE"},
	"centrale": {"nom": "Centrale électrique", "court": "Centrale\nélectrique", "demande": ["6A1", "mine"], "sert": "Éclaire la ville et fait tourner les usines", "bois": 0, "pierre": 700, "temps": 150.0, "demi": 7.0, "barre": 5.6, "haut": 17.0, "depots": [], "loge": 0, "icone": "elec", "modele": "age_06/AGE06_CENTRALE"},
	"usine_mecanique": {"nom": "Usine mécanique", "court": "Usine\nmécanique", "demande": ["6A1"], "sert": "Machines et recherches", "bois": 0, "pierre": 600, "temps": 150.0, "demi": 7.0, "barre": 5.6, "haut": 12.0, "depots": [], "loge": 0, "icone": "factory", "modele": "age_06/AGE06_USINE_MECANIQUE"},
	"puits": {"nom": "Puits de pétrole", "court": "Puits\nde pétrole", "demande": ["6A5"], "sert": "Carburant ; se bâtit sur un gisement, ou devient un dépôt livré par contrat", "bois": 0, "pierre": 400, "temps": 120.0, "demi": 5.0, "barre": 3.8, "haut": 14.0, "depots": [], "loge": 0, "places": 4, "icone": "petrole", "modele": "age_06/AGE06_PUITS"},
	"gare": {"nom": "Gare", "court": "Gare", "demande": ["6A1", "6A2"], "sert": "Trains de marchandises et de voyageurs", "bois": 0, "pierre": 800, "temps": 180.0, "demi": 9.0, "barre": 7.2, "haut": 13.0, "depots": [], "loge": 0, "icone": "train", "modele": "age_06/AGE06_GARE"},
	"transmissions": {"nom": "Centre de transmissions", "court": "Centre de\ntransmissions", "demande": [], "sert": "Télégraphe et téléphone", "bois": 0, "pierre": 400, "temps": 120.0, "demi": 5.0, "barre": 3.8, "haut": 14.0, "depots": [], "loge": 0, "icone": "telegraphe", "modele": "age_06/AGE06_TRANSMISSIONS"},
	"hopital": {"nom": "Hôpital", "court": "Hôpital", "demande": [], "sert": "Soigne la population et les blessés", "bois": 0, "pierre": 500, "temps": 150.0, "demi": 7.0, "barre": 5.6, "haut": 14.0, "depots": [], "loge": 0, "icone": "sante", "modele": "age_06/AGE06_HOPITAL"},
	"ecole": {"nom": "École publique", "court": "École\npublique", "demande": [], "sert": "Forme les travailleurs", "bois": 0, "pierre": 400, "temps": 120.0, "demi": 7.0, "barre": 5.6, "haut": 12.0, "depots": [], "loge": 0, "icone": "ecole", "modele": "age_06/AGE06_ECOLE"},
}

## Menu « Bâtir » de l'Âge VI : une page de plus, la première.
const MENU := [["Révolution\nindustrielle", ["mine", "usine_mecanique", "centrale", "puits", "gare", "transmissions", "hopital", "ecole"]]] + Age5.MENU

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
	"echoppe": {"nom": "Usine sidérurgique", "court": "Usine\nsidérurgique", "demande2": ["6A1", "mine"], "sert": "Un haut fourneau qui fait la fonte, puis l'acier avec la Sidérurgie ; monument de la zone industrielle", "bois": 0, "pierre": 700, "temps": 150.0, "haut": 17.0, "icone": "acier", "modele": "age_06/AGE06_USINE_SIDERURGIQUE", "metier": ["Métallurgiste", "Métallurgiste"]},
	"chateau": {"nom": "Fort moderne", "court": "Fort\nmoderne", "demande2": ["5E3", "6A2"], "sert": "Défend la région : ses tireurs atteignent les canons des pillards ; abrite les habitants et arme la réserve", "bois": 0, "pierre": 1200, "temps": 270.0, "haut": 9.0, "icone": "forteresse", "modele": "age_06/AGE06_FORT"},
	"manufacture_armes": {"nom": "Manufacture d'armes", "court": "Manufacture\nd'armes", "demande2": ["6A2"], "sert": "Fusils et canons : forme les fusiliers et les canons mobiles", "bois": 0, "pierre": 500, "temps": 120.0, "haut": 12.0, "icone": "fusil", "modele": "age_06/AGE06_MANUFACTURE_ARMES"},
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
## Avec le Logement ouvrier : deux fois plus d'habitants sur la même parcelle.
const OUVRIERS := {
	"logis": {"haut": 16.0, "modele": "age_06/AGE06_LOGIS_OUVRIER", "sert": "Un quartier ouvrier : deux fois plus de familles sur la même place"},
}
const OUVRIER := 2

# --- La ville [PI] --------------------------------------------------------------------------
const VAPEUR := 2.0                    # production des mines et des manufactures
const BRULE := 1                       # charbon qu'une machine brûle pour un objet
const MACHINES := 1.5                  # Machines-outils : production des usines
const STANDARD := 0.7                  # Standardisation : prix
const USINES := ["usine_mecanique", "echoppe", "manufacture_tissus", "manufacture_armes", "centrale", "fabrique"]   # que la Standardisation rend moins chères
const ACIER := 1.5                     # Sidérurgie : points de vie
const ENGRAIS := 1.25                  # récolte de tous les champs
const ECOLIERS := 10                   # personnes qu'une école forme chaque jour
const FORME := 1.25                    # Enseignement public : ce que fait une personne formée
const SOINS := 2.0                     # un hôpital en service : points de vie rendus
const ANTISEPSIE := 2.0
const TELEGRAPHE := 1.25               # ventes
## Ce que chaque ville paie, par rapport au prix du marché ; une seule paie chaque matière un quart de plus.
const PRIX_VILLES := {
	"korra": {"nourriture": 1.25, "bois": 1.0, "pierre": 1.1, "bien": 1.1, "livre": 1.0, "tissu": 1.25},
	"thalis": {"nourriture": 1.0, "bois": 1.25, "pierre": 1.25, "bien": 1.0, "livre": 1.1, "tissu": 1.1},
	"ombrane": {"nourriture": 1.1, "bois": 1.1, "pierre": 1.0, "bien": 1.25, "livre": 1.25, "tissu": 1.0},
}
## Ce que l'on tire du sol : bâtiment → [matière, unités par personne à chaque ouvrage]. Huit ouvrages par jour.
const EXTRAIT := {"mine": ["charbon", 24], "puits": ["petrole", 5]}
const LA := {"charbon": "la mine", "petrole": "le puits"}
const FONTE := [2, 2]                  # à chaque ouvrage, l'usine sidérurgique brûle … charbon et fait … fer, ou acier
const CENTRALE := 100                  # charbon qu'elle brûle par jour ; une seule suffit à la ville
const COURANT := 1.5                   # ce que font les fabriques avec l'électricité
## Gisements de pétrole : mêmes nombres que ceux du charbon, dans age5.gd.
const PETROLE := 2
const PETROLE_SANS := 3
const PETROLE_LOIN := [80.0, 280.0]
## Personnes employées : voir age3.gd.
const POSTES := {
	"centrale": [6, "Électricien", "Électricienne"], "usine_mecanique": [10, "Mécanicien", "Mécanicienne"], "gare": [8, "Cheminot", "Cheminote"],
	"transmissions": [6, "Télégraphiste", "Télégraphiste"], "hopital": [8, "Infirmier", "Infirmière"], "ecole": [6, "Instituteur", "Institutrice"],
}
const METIERS := {"mine": ["Mineur", "Mineuse"], "puits": ["Foreur", "Foreuse"]}
## À l'Âge VI, avec la Machine à vapeur : le bois ne se livre plus, le charbon va au compteur d'énergie.
const CONTRATS := ["nourriture", "charbon", "pierre", "petrole"]

# --- Les camions et les trains [PI] ------------------------------------------------------------
const CAMION := 4                      # ce qu'il rapporte, par rapport à une caravane
const CAMIONS := 3                     # par usine mécanique
const CAMION_PRIX := {"pierre": 150, "or": 200}
const CAMION_S := 40.0
const CAMION_ALLURE := 2.5             # par rapport à une caravane
const CARBURANT := 10                  # pétrole par voyage
const TRAIN := 20
const TRAINS := 1                      # par gare
const TRAIN_PRIX := {"pierre": 500, "or": 1000}
const TRAIN_S := 90.0
const TRAIN_ALLURE := 4.0              # par rapport à un marcheur
const TRAIN_CHARBON := 50              # par voyage
const TRAIN_LONG := 27.0               # m, de la locomotive au dernier wagon
const GARE_S := 30.0                   # à quai, entre deux voyages
const VOYAGEURS := 10                  # à chaque retour

# --- L'armée [PI] -----------------------------------------------------------------------------
## Mêmes champs que dans age5.gd. Le réserviste ne se forme pas : la mobilisation l'appelle.
const SOLDATS := {
	"reserviste": {"nom": "Réserviste", "vie": 30, "degats": 8.0, "coup_s": 2.2, "portee": 1.3, "jet": "balle", "lieu": "", "demande": "6C2", "prix": {}, "temps": 0.0, "allure": 1.0, "mur": 1.0, "rang": 3, "armure": 2.0, "icone": "reserve",
		"sert": "Un habitant appelé pour la durée d'un raid"},
}
## Un soldat d'avant, sous l'uniforme de l'Âge VI : mêmes nombres, autre nom.
const TENUES := {
	"mousquetaire": {"nom": "Fusilier", "court": "Former :\nfusilier", "icone": "fusil", "sert": "Le mousquetaire de l'Âge VI, avec un fusil : il perce les armures"},
}
const RESERVE := 20                    # un habitant sur … prend les armes : l'arbre
const CADENCE := 2.0                   # Armes à répétition
const RAYURE := 1.5                    # Artillerie rayée : portée
const REGION := 60.0                   # m que défend le fort moderne : plus loin que les canons des pillards, qui tirent de 50 m
## Les pillards de l'Âge VI : des raids plus nombreux, un fusil sur deux, et un fort retranché.
const RAID_MAX := 30                   # au lieu de 15
const FUSIL_POUR := 2                  # un pillard sur … en porte un
const FUSIL_PORTEE := 20.0             # m : un peu moins que les vôtres
const FUSIL := 2.0                     # il frappe … fois plus fort qu'une massue
const FUSIL_S := 3.0                   # secondes entre deux coups

# --- Prénoms du XIXe siècle ----------------------------------------------------------------
const RACINES := ["Adél", "Alex", "Alph", "Ambr", "Arist", "Arm", "Aurél", "Barnab", "Cam", "Casim", "Charl", "Clar", "Désir", "Edm", "Élé", "Émil",
	"Ern", "Eug", "Félic", "Firm", "Franç", "Gast", "Hect", "Irén", "Jul", "Luc", "Maxim", "Oct", "Théod", "Zéph"]
const FINS := [["ienne", "ien"], ["ie", "ius"], ["ane", "an"], ["ine", "in"], ["onie", "on"], ["ette", "et"]]


## Les évolutions, les bâtiments et les commandes de l'Âge VI rejoignent ceux que l'on sait nommer.
static func _static_init() -> void:
	Age2.EVOLUTIONS.merge(EVOS)
	Age2.BATIMENTS.merge(BATS)
	Age3.POSTES.merge(POSTES)
	Age3.METIERS.merge(METIERS)
	Age2.COMBATTANTS.merge(SOLDATS)
	for c in Age3.VOISINES:
		var v: Array = Age3.VOISINES[c]
		Age2.COMMANDES["camion>" + c] = {"nom": "Camion vers " + v[0], "court": "Camion :\n" + v[0], "lieu": "usine_mecanique", "demande": "6A5", "prix": CAMION_PRIX, "temps": CAMION_S, "icone": "camion",
			"sert": "Il va et vient tout seul par la route : %d fois ce que rapporte une caravane vers %s, %d pétrole par voyage" % [CAMION, v[0], CARBURANT]}
		Age2.COMMANDES["train>" + c] = {"nom": "Train vers " + v[0], "court": "Train :\n" + v[0], "lieu": "gare", "demande": "6B1", "prix": TRAIN_PRIX, "temps": TRAIN_S, "icone": "train",
			"sert": "Il va et vient tout seul sur sa voie : %d fois ce que rapporte une caravane vers %s, %d charbon par voyage" % [TRAIN, v[0], TRAIN_CHARBON]}


static func prix_evo(code: String) -> Dictionary:
	var u: int = Age1.TAILLES[EVOS[code][3]][0]
	return {"or": UNITE["or"] * u, "pierre": UNITE.pierre * u}


static func prix() -> Dictionary:
	return {"or": Age5.UNITE["or"] * UNITES, "pierre": Age5.UNITE.pierre * UNITES}


## Pièces à garder en caisse, pour tant de dépenses par jour.
static func tresor(par_jour: float) -> int:
	return maxi(TRESOR_MIN, ceili(par_jour * TRESOR_J))
