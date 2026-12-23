extends RefCounted
## Les chiffres de la ville que Gestion montre : ce que chacun mesure, sa valeur, son objectif, son
## explication, les mots qui le font trouver ; et ce qu'on en tire : les causes du moral, les
## problèmes classés, l'effet des constructions. Aucune règle du jeu ici : seulement des lectures.

const Kit := preload("res://bench/ui/kit.gd")
const Suivi := preload("res://bench/gestion/suivi.gd")

const STATUTS := ["Bon", "À surveiller", "Critique"]
const STATUT_IC := ["check", "demi", "alert"]

## Thèmes : nom, icône, dossier détaillé (gestion.gd TABS), question à laquelle répondre.
const THEMES := {
	"habitants": ["Habitants", "moral", 2, "Les habitants vivent-ils bien ici ?"],
	"reseaux": ["Réseaux", "elec", 4, "Tout le monde a-t-il l'eau et l'électricité ?"],
	"securite": ["Santé et sécurité", "sante", 4, "Est-on soigné, instruit et protégé ?"],
	"travail": ["Travail", "travail", 1, "Y a-t-il du travail pour tous ?"],
	"argent": ["Argent", "argent", 5, "La ville gagne-t-elle de l'argent ?"],
	"logement": ["Logement", "home", 2, "Tout le monde a-t-il un toit ?"],
	"deplacements": ["Déplacements", "bus", 3, "Va-t-on facilement au travail ?"],
}

## chiffre : [thème, nom, format, seuils [bon, moyen] ou [], plus haut = mieux, objectif, explication, mots].
## Formats : n nombre, p %, e €, em €/mois, m minutes, s secondes, pts points.
const F := {
	"moral": ["habitants", "Moral des habitants", "p", [55.0, 35.0], true, "objectif 55 %", "Moyenne de la satisfaction de tous les logements habités. Sous 35 %, des habitants quittent la ville.", "bonheur content satisfaction heureux"],
	"pop": ["habitants", "Habitants", "n", [], true, "", "Toutes les personnes qui vivent en ville.", "population personnes nombre"],
	"dim0": ["habitants", "Satisfaction : sécurité", "p", [], true, "", "Une des sept raisons d'être content ou non de sa vie en ville.", "dimension bien-être police vol"],
	"dim1": ["habitants", "Satisfaction : logement", "p", [], true, "", "Une des sept raisons d'être content ou non de sa vie en ville.", "dimension bien-être"],
	"dim2": ["habitants", "Satisfaction : emploi", "p", [], true, "", "Une des sept raisons d'être content ou non de sa vie en ville.", "dimension bien-être travail"],
	"dim3": ["habitants", "Satisfaction : environnement", "p", [], true, "", "Une des sept raisons d'être content ou non de sa vie en ville.", "dimension bien-être air bruit nature"],
	"dim4": ["habitants", "Satisfaction : services", "p", [], true, "", "Une des sept raisons d'être content ou non de sa vie en ville.", "dimension bien-être école clinique"],
	"dim5": ["habitants", "Satisfaction : relations", "p", [], true, "", "Une des sept raisons d'être content ou non de sa vie en ville.", "dimension bien-être voisins amis"],
	"dim6": ["habitants", "Satisfaction : finances", "p", [], true, "", "Une des sept raisons d'être content ou non de sa vie en ville.", "dimension bien-être argent revenu"],
	"pollution": ["habitants", "Moral perdu à cause de la pollution", "pts", [], false, "", "Points de satisfaction perdus par logement, en moyenne. Les usines, les centrales et les décharges polluent autour d'elles.", "air usine nuisance fumée"],
	"bruit": ["habitants", "Moral perdu à cause du bruit", "pts", [], false, "", "Points de satisfaction perdus par logement, en moyenne. Le bruit vient des grands axes et des usines.", "nuisance trafic nuit"],
	"cov4": ["habitants", "Logements proches d'un parc", "p", [], true, "", "Moyenne sur tous les logements. Plus le parc est loin, moins il compte.", "couverture espace vert arbre nature loisirs"],
	"opinion": ["habitants", "Opinion sur la mairie", "p", [], true, "", "Part des habitants et des entreprises qui approuvent vos décisions.", "vote élection politique sondage maire approbation"],
	"op_jeunes": ["habitants", "Opinion : jeunes", "p", [], true, "", "Approbation de vos décisions par ce groupe.", "politique sondage groupe étudiants"],
	"op_familles": ["habitants", "Opinion : familles", "p", [], true, "", "Approbation de vos décisions par ce groupe.", "politique sondage groupe parents enfants"],
	"op_actifs": ["habitants", "Opinion : actifs", "p", [], true, "", "Approbation de vos décisions par ce groupe.", "politique sondage groupe"],
	"op_retraites": ["habitants", "Opinion : retraités", "p", [], true, "", "Approbation de vos décisions par ce groupe.", "politique sondage groupe âgés"],
	"op_precaires": ["habitants", "Opinion : précaires", "p", [], true, "", "Approbation de vos décisions par ce groupe.", "politique sondage groupe pauvreté"],
	"op_entreprises": ["habitants", "Opinion : entreprises", "p", [], true, "", "Approbation de vos décisions par ce groupe.", "politique sondage groupe patrons"],

	"coupes": ["reseaux", "Bâtiments sans électricité", "n", [0.0, 0.0], false, "objectif 0", "Un logement sans courant perd 35 points de satisfaction ; une entreprise s'arrête.", "courant panne coupure centrale énergie"],
	"seau": ["reseaux", "Bâtiments sans eau", "n", [0.0, 0.0], false, "objectif 0", "Un logement sans eau perd 30 points de satisfaction.", "château robinet réseau"],
	"sdechets": ["reseaux", "Bâtiments sans ramassage des déchets", "n", [0.0, 0.0], false, "objectif 0", "Après un délai de grâce, 15 points de satisfaction en moins et plus de malades.", "ordures poubelles décharge benne"],
	"segouts": ["reseaux", "Bâtiments sans traitement des eaux usées", "n", [0.0, 0.0], false, "objectif 0", "Après un délai de grâce, 15 points de satisfaction en moins et plus de malades.", "égouts épuration assainissement"],
	"cap0": ["reseaux", "Électricité : capacité utilisée", "p", [85.0, 99.5], false, "85 % au plus", "À 100 %, les bâtiments suivants ne sont plus servis.", "production consommation réseau saturé courant centrale"],
	"cap1": ["reseaux", "Eau : capacité utilisée", "p", [85.0, 99.5], false, "85 % au plus", "À 100 %, les bâtiments suivants ne sont plus servis.", "production consommation réseau saturé château"],
	"cap2": ["reseaux", "Déchets : capacité utilisée", "p", [85.0, 99.5], false, "85 % au plus", "À 100 %, les bâtiments suivants ne sont plus servis.", "réseau saturé décharge incinérateur ordures"],
	"cap3": ["reseaux", "Eaux usées : capacité utilisée", "p", [85.0, 99.5], false, "85 % au plus", "À 100 %, les bâtiments suivants ne sont plus servis.", "réseau saturé épuration égouts"],
	"eclairage": ["reseaux", "Rues éclairées la nuit", "p", [], true, "", "Une rue sombre attire la délinquance.", "lampadaire lumière nuit"],

	"crime": ["securite", "Délinquance", "p", [25.0, 40.0], false, "25 % au plus", "Risque moyen sur les cases bâties. La police proche, l'emploi et l'éclairage la font reculer.", "criminalité vol cambriolage insécurité police"],
	"sante": ["securite", "Habitants en bonne santé", "p", [80.0, 65.0], true, "objectif 80 %", "Dépend des cliniques proches, de la pollution et de la propreté.", "malades maladie soins hôpital clinique"],
	"cov0": ["securite", "Logements proches d'une clinique", "p", [], true, "", "Moyenne sur tous les logements. Plus la clinique est loin, moins elle soigne.", "couverture service portée santé médecin"],
	"cov1": ["securite", "Logements proches d'une école", "p", [], true, "", "Moyenne sur tous les logements. Plus l'école est loin, moins elle compte.", "couverture service portée éducation"],
	"cov2": ["securite", "Logements protégés par la police", "p", [], true, "", "Moyenne sur tous les logements. Plus le commissariat est loin, moins il protège.", "couverture service portée commissariat"],
	"cov3": ["securite", "Logements protégés par les pompiers", "p", [], true, "", "Moyenne sur tous les logements. Plus la caserne est loin, moins elle protège.", "couverture service portée caserne feu"],
	"vols": ["securite", "Cambriolages hier", "n", [], false, "", "Cambriolages réussis. Chacun coûte de l'argent à la ville.", "vol délinquance police butin"],
	"interv": ["securite", "Interventions des secours hier", "n", [], false, "", "Police, ambulances et pompiers.", "urgence ambulance incendie accident"],
	"delai": ["securite", "Attente d'une ambulance", "s", [], false, "", "Temps moyen entre l'appel et l'arrivée, hier.", "délai secours urgence"],

	"chomage": ["travail", "Chômage", "p", [7.0, 12.0], false, "7 % au plus", "Part des actifs sans emploi.", "travail emploi chômeurs"],
	"actifs": ["travail", "Personnes en âge de travailler", "n", [], true, "", "Habitants qui travaillent ou cherchent un emploi.", "population active"],
	"emplois": ["travail", "Postes proposés", "n", [], true, "", "Tous les postes ouverts par les entreprises et la ville.", "emploi travail jobs"],
	"occupes": ["travail", "Personnes qui travaillent", "n", [], true, "", "Habitants qui ont un emploi.", "employés salariés occupés"],
	"vacants": ["travail", "Postes sans candidat", "p", [], false, "", "Des emplois existent mais sont trop loin, mal desservis ou demandent un diplôme.", "vacants recrutement main-d'œuvre"],
	"diplomes": ["travail", "Diplômés", "n", [], true, "", "Habitants formés par vos écoles, recherchés par les bureaux.", "éducation école université"],
	"entreprises": ["travail", "Entreprises", "n", [], true, "", "Commerces, bureaux, usines et fermes en activité.", "sociétés commerces bureaux industrie"],
	"difficulte": ["travail", "Entreprises en difficulté", "p", [10.0, 25.0], false, "10 % au plus", "Entreprises dont la caisse est vide. Elles ferment après deux jours sous un demi-mois de charges.", "faillite fermeture"],
	"ca": ["travail", "Ventes des entreprises", "em", [], true, "", "Chiffre d'affaires mensuel de toutes les entreprises.", "chiffre d'affaires économie"],
	"salaires": ["travail", "Salaires versés", "em", [], true, "", "Salaires mensuels versés par les entreprises.", "paie revenu"],
	"clientele": ["travail", "Clientèle des commerces", "p", [], true, "", "100 % : les clients proches suffisent à faire vivre les commerces.", "magasins clients boutique"],

	"argent": ["argent", "Argent en caisse", "e", [], true, "", "Ce que la ville peut dépenser aujourd'hui.", "trésorerie fonds caisse budget"],
	"reel": ["argent", "Variation réelle de la caisse", "em", [0.0, -20000.0], true, "objectif : au-dessus de 0", "Mesurée au grand livre sur les 7 derniers jours, sans les constructions ni les primes, puis ramenée à un mois.", "solde bilan bénéfice perte déficit"],
	"net": ["argent", "Solde prévu au budget", "em", [0.0, -20000.0], true, "objectif : au-dessus de 0", "Recettes moins dépenses prévues. Il ne compte ni les vols, ni les agents de la mairie, ni les politiques.", "bilan mensuel déficit budget"],
	"pertes": ["argent", "Vols et sinistres", "em", [], true, "", "Argent parti de la caisse sans être prévu au budget : cambriolages réussis et dégâts. Plus de police le réduit.", "perte cambriolage accident"],
	"impots_m": ["argent", "Impôts des habitants", "em", [], true, "", "Dépend du nombre d'habitants logés, de la valeur des terrains et du taux.", "taxe recette fiscalité ménages"],
	"impots_e": ["argent", "Impôts des entreprises", "em", [], true, "", "Dépend des ventes des entreprises et du taux de chaque zone.", "taxe recette fiscalité commerces"],
	"foncier": ["argent", "Impôt sur les terrains", "em", [], true, "", "Dépend de la valeur des terrains.", "taxe foncière recette"],
	"echanges": ["argent", "Achats et ventes à l'extérieur", "em", [], true, "", "Biens vendus moins biens achetés hors de la ville.", "commerce extérieur import export échanges marchandises"],
	"etat": ["argent", "Aide de l'État", "em", [], true, "", "Versée aux petites villes ; elle disparaît à 1 500 habitants.", "subvention dotation recette"],
	"tickets": ["argent", "Tickets de bus", "em", [], true, "", "Tickets et abonnements des lignes de bus.", "transport recette tarif"],
	"services": ["argent", "Services, routes et éclairage", "em", [], true, "", "Entretien mensuel de tout ce que vous avez construit.", "dépense charges entretien"],
	"agents": ["argent", "Salaires des agents publics", "em", [], true, "", "Médecins, professeurs, policiers, pompiers et agents de la mairie.", "dépense personnel fonctionnaires"],
	"aides_v": ["argent", "Aides aux habitants", "em", [], true, "", "Logement social, aides au logement et aide d'urgence.", "dépense social pauvreté"],
	"politiques": ["argent", "Politiques et contrats", "em", [], true, "", "Coût des politiques en cours, des consultations et des contrats.", "dépense décision mairie"],
	"emprunts": ["argent", "Remboursement des emprunts", "em", [], true, "", "Mensualités des emprunts en cours.", "dette crédit banque"],
	"taxe": ["argent", "Taux d'impôt des logements", "p", [], false, "", "Au-dessus de 9 %, des habitants partent ou ne viennent pas.", "taxe impôts réglage"],

	"rue": ["logement", "Personnes sans abri", "n", [5.0, 30.0], false, "5 au plus", "Trois mois de loyer impayé, puis un mois de procédure : l'expulsion peut mener à la rue. Compte aussi celles qui dorment en foyer.", "sdf foyer hébergement pauvreté"],
	"dehors": ["logement", "Personnes qui dorment dehors", "n", [], false, "", "Personnes sans abri pour qui il n'y a pas de place en foyer.", "sdf rue campement"],
	"capacite": ["logement", "Places de logement", "n", [], true, "", "Nombre de personnes que les immeubles peuvent loger.", "logements libres capacité"],
	"libres": ["logement", "Places libres", "n", [], true, "", "Beaucoup de places vides : la ville n'attire pas, inutile de zoner plus de logements.", "vacants vides"],
	"loyer": ["logement", "Loyer médian", "em", [], false, "", "La moitié des ménages paie moins, l'autre moitié paie plus.", "prix location"],
	"revenu": ["logement", "Revenu médian d'un ménage", "em", [], true, "", "Salaires et aides, par mois.", "salaire argent"],
	"effort": ["logement", "Part du revenu qui part dans le loyer", "p", [25.0, 33.0], false, "25 % au plus", "Au-delà de 40 %, un ménage cherche moins cher ; au-delà de 60 %, il peut quitter la ville.", "taux d'effort loyer cher"],
	"surcharge": ["logement", "Ménages qui paient trop cher", "p", [], false, "", "Ménages dont le loyer dépasse 33 % du revenu.", "taux d'effort loyer"],
	"difficiles": ["logement", "Ménages en difficulté", "n", [], false, "", "De la première difficulté jusqu'à la rue.", "pauvreté précarité impayé expulsion"],
	"sociaux": ["logement", "Ménages en logement social", "n", [], true, "", "Leur loyer est divisé par deux, la ville paie la différence.", "hlm aide immeuble"],

	"trajet": ["deplacements", "Trajet vers le travail", "m", [25.0, 40.0], false, "25 min au plus", "Durée moyenne entre le logement et l'emploi. Au-delà de 30 min, un habitant renonce à l'emploi.", "transport temps bouchon embouteillage route"],
	"cov5": ["deplacements", "Logements desservis par le bus", "p", [], true, "", "Moyenne sur tous les logements. Il faut un dépôt et des lignes.", "couverture transport arrêt ligne"],
	"bouchons": ["deplacements", "Véhicules à l'arrêt", "p", [], false, "", "Part des véhicules immobiles sur le réseau en ce moment.", "embouteillage circulation trafic route"],
	"mode0": ["deplacements", "Trajets à pied, hier", "n", [], true, "", "Trajets des habitants hier, pour le travail, l'école, les courses et les loisirs.", "circulation piéton marche"],
	"mode1": ["deplacements", "Trajets en voiture, hier", "n", [], false, "", "Trajets des habitants hier, pour le travail, l'école, les courses et les loisirs.", "circulation trafic automobile"],
	"mode2": ["deplacements", "Trajets en bus, hier", "n", [], true, "", "Trajets des habitants hier, pour le travail, l'école, les courses et les loisirs.", "circulation transport commun"],
	"mode3": ["deplacements", "Trajets à vélo, hier", "n", [], true, "", "Trajets des habitants hier, pour le travail, l'école, les courses et les loisirs.", "circulation deux-roues"],
	"mode4": ["deplacements", "Trajets en taxi, hier", "n", [], true, "", "Trajets des habitants hier, pour le travail, l'école, les courses et les loisirs.", "circulation"],
}

## Chiffres suivis par gestion.gd depuis toujours (_hist) : leur rang dans KPI_NAMES.
const KPI := {"moral": 0, "chomage": 1, "rue": 2, "crime": 3, "trajet": 4, "sante": 5, "net": 7, "effort": 8, "difficulte": 9}
const FLUX := ["pertes", "impots_m", "impots_e", "foncier", "echanges", "etat", "tickets", "services", "agents", "aides_v", "politiques", "emprunts"]
const MODES := ["À pied", "En voiture", "En bus", "À vélo", "En taxi"]
const DIMS := ["Sécurité", "Logement", "Emploi", "Environnement", "Services", "Relations", "Finances"]
const GROUPES := {"jeunes": "Jeunes", "familles": "Familles", "actifs": "Actifs sans enfant", "retraites": "Retraités", "precaires": "Précaires", "entreprises": "Entreprises"}
const MENAGES := ["Sans difficulté", "En difficulté", "Loyer impayé", "Procédure d'expulsion", "Expulsés", "Hébergés chez un proche", "À la rue"]
const SANS := ["coupes", "seau", "sdechets", "segouts"]
const COUVERTURE := [["Santé", "sante", "sante"], ["École", "ecole", "ecole"], ["Police", "service", "police"], ["Pompiers", "feu", "pompiers"], ["Parcs", "park", "parcs"], ["Bus", "bus", "bus"]]
const POIDS_COUV := [12.0, 12.0, 8.0, 8.0, 15.0, 10.0]   # city_life.gd _cov_bonus, en points
const ICONES := {1: "home", 2: "shop", 3: "office", 4: "factory", 5: "farm", 10: "elec", 11: "eau", 12: "sante", 13: "ecole", 14: "service", 15: "feu", 16: "park", 17: "park",
	18: "park", 19: "target", 20: "target", 21: "bus", 22: "home", 23: "home", 24: "road", 25: "trash", 26: "trash", 27: "vagues", 28: "ecole", 29: "groupe", 32: "groupe",
	33: "defense", 34: "defense", 35: "defense", 36: "defense", 37: "defense", 38: "defense", 39: "defense"}

## Ce qui se construit pour régler un problème : service (city_data.gd SVC), nom avec article, pluriel.
const SOLUTIONS := {
	"elec": [10, "une centrale électrique", "centrales électriques"], "eau": [11, "un château d'eau", "châteaux d'eau"],
	"dechets": [25, "une décharge", "décharges"], "egouts": [27, "une station d'épuration", "stations d'épuration"],
	"sante": [12, "une clinique", "cliniques"], "ecole": [13, "une école", "écoles"], "police": [14, "un commissariat", "commissariats"],
	"pompiers": [15, "une caserne de pompiers", "casernes de pompiers"], "parcs": [16, "un parc", "parcs"],
	"bus": [21, "un dépôt de bus", "dépôts de bus"], "foyer": [22, "un foyer de 150 places", "foyers"], "parking": [24, "un parking de 150 places", "parkings"],
}
const PB_NOMS := {"elec": "électricité partout", "eau": "eau partout", "dechets": "déchets ramassés partout", "egouts": "eaux usées traitées partout", "police": "délinquance",
	"emploi": "chômage", "sante": "santé", "ecole": "écoles assez proches", "pompiers": "pompiers assez proches", "bus": "bus assez proches", "parcs": "parcs assez proches",
	"foyer": "plus personne dehors", "argent": "la caisse ne baisse plus"}
## Cause du moral → problème qui la règle.
const CAUSE_PB := {"elec": "elec", "eau": "eau", "dechets": "dechets", "egouts": "egouts", "crime": "police", "cpolice": "police", "emploi": "emploi",
	"malades": "sante", "csante": "sante", "cecole": "ecole", "cpompiers": "pompiers", "cbus": "bus", "trajet": "bus", "cparcs": "parcs", "pollution": "parcs", "misere": "foyer"}

var game
var gestion
var suivi := Suivi.new()
var moral := {}            # gestion._moral_factors_calc
var couv: Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var passe := {}            # un tour des bâtiments (_passe)
var _pb: Array = []        # problèmes classés, tant que rien n'a changé
var _pb_fait := false


func _init(g, ge) -> void:
	game = g
	gestion = ge
	_vide()


## Comptés une fois par jour par le jeu et absents des sauvegardes : après un chargement, la valeur de la
## veille est montrée jusqu'au prochain relevé.
const QUOTIDIENS := ["opinion", "entreprises", "difficulte", "ca", "salaires", "clientele", "mode0", "mode1", "mode2", "mode3", "mode4"]
const INSTANTS := ["bouchons"]   # vrais à la seconde seulement : relevés à minuit, ils ne diraient rien
var attente := false


func _vide() -> void:
	moral = {"f": {}, "cnt": {}, "n": 0, "worst": null}
	couv = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	passe = {"sans": [0, 0, 0, 0], "sans_log": [0, 0, 0, 0], "sans_ent": [0, 0, 0, 0], "premier": [-1, -1, -1, -1], "n": 0, "n_log": 0, "n_ent": 0,
		"serv": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0], "en_service": {}, "satures": [], "chantiers": 0, "abandon": 0, "quartier": PackedInt32Array()}
	_pb_fait = false


# --- Relevés ------------------------------------------------------------------------------

## Une des trois parties du relevé (l'horloge les répartit) ; -1 : tout.
func calculer(partie := -1) -> void:
	if partie == 0 or partie < 0:
		moral = gestion._moral_factors_calc()
	if partie == 1 or partie < 0:
		couv = gestion._res_cov_all()
	if partie == 2 or partie < 0:
		_passe()
	_pb_fait = false


func _passe() -> void:
	var g = game
	var N: int = g.N
	var nn := N * N
	_garder_moral_et_couverture()
	var p := passe
	var qn := int(N / float(g.Q_SIZE))
	p.quartier.resize(qn * qn)
	var serv := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	for id in g._bld:
		var b: Dictionary = g._bld[id]
		var k := int(b.kind)
		var chantier := float(b.get("build", 0.0)) > 0.0
		if chantier:
			p.chantiers += 1
			continue
		if k >= g.S_POWER:
			p.en_service[k] = int(p.en_service.get(k, 0)) + 1
			if float(b.get("load", 0.0)) > 1.0:
				p.satures.append(id)
			continue
		p.n += 1
		p.quartier[(int(b.z) >> 3) * qn + (int(b.x) >> 3)] += 1
		if g.is_abandoned(b):
			p.abandon += 1
		var manque := [not b.power and k != g.Z_AGRI, not b.water, not bool(b.get("waste", true)), not bool(b.get("sewer", true))]
		var log := k == int(g.Z_RES)
		if log:
			p.n_log += 1
			var i := int(b.z) * N + int(b.x)
			for s in 6:
				serv[s] += 1.0 - minf(1.0, 2.0 * g._cov[s * nn + i])
		else:
			p.n_ent += 1
		for r in 4:
			if manque[r]:
				p.sans[r] += 1
				p["sans_log" if log else "sans_ent"][r] += 1
				if p.premier[r] < 0:
					p.premier[r] = id
	for s in 6:
		p.serv[s] = POIDS_COUV[s] * serv[s] / maxf(1.0, p.n_log)


func _garder_moral_et_couverture() -> void:
	var m := moral
	var c := couv
	_vide()
	moral = m
	couv = c


## Fin du relevé du jour : la mémoire garde toutes les valeurs.
func relever() -> void:
	attente = false
	suivi.relever(self, game)


# --- Valeurs ------------------------------------------------------------------------------

## Valeur du moment, dans l'unité affichée (les parts sont en %).
func valeur(id: String) -> float:
	var g = game
	if attente and (id in QUOTIDIENS or id.begins_with("op_")) and suivi.series.has(id):
		return suivi.series[id][-1]
	if FLUX.has(id):
		return prevu(id) if suivi.flux.is_empty() else suivi.par_mois(id)
	match id:
		"moral": return g._avg_sat * 100.0
		"pop": return g._pop
		"pollution": return float(moral.f.get("pollution", 0.0))
		"bruit": return float(moral.f.get("noise", 0.0))
		"opinion": return (float(g._gov.general) if g._gov else 0.5) * 100.0
		"eclairage": return g._lit_share * 100.0
		"crime": return g._crime_avg * 100.0
		"sante": return (1.0 - g._sick_avg) * 100.0
		"vols": return _hier("theft_loss")
		"interv": return _somme(g._dispatch.last.n) if g._dispatch else 0.0
		"delai": return maxf(0.0, g._dispatch.avg_delay(1, g._dispatch.last)) if g._dispatch else 0.0
		"chomage": return g._unemployment * 100.0
		"actifs": return float(g._citizens.adults) if g._citizens and g._citizens.adults > 20 else g._adults * 0.9 * (1.0 - 0.5 * g._sick_avg)   # city_life.gd _compute_stats
		"emplois": return g._jobs
		"occupes": return valeur("actifs") * (1.0 - g._unemployment)
		"vacants": return g._vacancy * 100.0
		"diplomes": return g._educated
		"entreprises": return g._economy.count if g._economy else 0
		"difficulte": return 100.0 * g._economy.in_difficulty / maxf(1.0, g._economy.count) if g._economy else 0.0
		"ca": return g._economy.revenue if g._economy else 0.0
		"salaires": return g._economy.wages if g._economy else 0.0
		"clientele": return g._economy.cust_avg * 100.0 if g._economy else 0.0
		"argent": return g._money
		"reel": return suivi.total_par_mois() if not suivi.flux.is_empty() else float(g._last_net)
		"net": return g._last_net
		"taxe": return float(int(g._tax_vote[1]))
		"rue": return g._homeless
		"dehors": return g._street
		"capacite": return g._housing
		"libres": return maxf(0.0, g._housing - g._pop)
		"loyer": return _menages("median_rent")
		"revenu": return _menages("median_income")
		"effort": return _menages("median_effort") * 100.0
		"surcharge": return _menages("high_effort_share") * 100.0
		"difficiles": return _somme(g._citizens.hh.by_state.slice(1)) if g._citizens else 0.0
		"sociaux": return _menages("social_households")
		"trajet": return g._commute_avg
		"bouchons": return g._sim.stat_stopped * 100.0 if g._sim else 0.0
	var n := int(id.right(1))
	if id.begins_with("dim"):
		return float(g._satisf.city[n]) * 100.0 if g._satisf else 0.0
	if id.begins_with("cov"):
		return float(couv[n]) * 100.0
	if id.begins_with("cap"):
		var r := reseau(n)
		return 100.0 * r[0] / r[1] if r[1] > 0.0 else (100.0 if r[0] > 0.0 else 0.0)
	if id.begins_with("mode"):
		return g._citizens.trips_last.reduce(func(s, motif): return s + float(motif[n]), 0.0) if g._citizens else 0.0   # citizens.gd : même ordre que MODES
	if id.begins_with("op_"):
		return (float(g._gov.by_group.get(id.substr(3), 0.5)) if g._gov else 0.5) * 100.0
	var s := SANS.find(id)
	return float(passe.sans[s]) if s >= 0 else 0.0


## Ce que le budget prévoit pour un groupe : montré tant qu'aucun jour n'est mesuré.
func prevu(groupe: String) -> float:
	var g = game
	match groupe:
		"impots_m": return g._flow_income_res
		"impots_e": return g._flow_income - g._flow_income_res - g._flow_fonc
		"foncier": return g._flow_fonc
		"echanges": return g._trade_net + g._trade_villes
		"etat": return g._subsidy
		"politiques": return g._flow_deals
		"services": return -(g._flow_upkeep - g._flow_pubwage - g._flow_social)
		"agents": return -g._flow_pubwage
		"aides_v": return -g._flow_social
		"emprunts": return -g._flow_loans
	return 0.0


func _hier(cle: String) -> float:
	return float(game._dispatch.last.get(cle, 0)) if game._dispatch else 0.0


func _menages(cle: String) -> float:
	return float(game._citizens.hh.get(cle)) if game._citizens else 0.0


static func _somme(a: Array) -> float:
	var s := 0.0
	for x in a:
		s += float(x)
	return s


## [utilisé, capacité] : 0 électricité, 1 eau, 2 déchets, 3 eaux usées.
func reseau(i: int) -> Array:
	var g = game
	return [[float(g._power_use), float(g._power_cap)], [float(g._water_use), float(g._water_cap)],
		[float(g._waste_use), float(g._waste_cap)], [float(g._sewage_use), float(g._sewage_cap)]][i]


## Une valeur par jour jusqu'à aujourd'hui, qui est toujours la dernière.
func serie(id: String) -> PackedFloat32Array:
	var v := PackedFloat32Array()
	if KPI.has(id):
		var m := 100.0 if F[id][2] == "p" else 1.0
		for x in gestion._hist[KPI[id]]:
			v.append(float(x) * m)
	elif suivi.series.has(id):
		v = suivi.series[id].duplicate()
	if v.size() > 0 and suivi.jour >= int(game._last_day):
		v[-1] = valeur(id)
	else:
		v.append(valeur(id))
	return v


## Valeur d'il y a « n » jours (la plus ancienne connue s'il y en a moins).
func avant(id: String, n: int) -> float:
	var v := serie(id)
	return v[maxi(0, v.size() - 1 - n)]


## 0 bon, 1 à surveiller, 2 critique ; -1 : ce chiffre n'a pas d'objectif.
func statut(id: String) -> int:
	var s: Array = F[id][3]
	if s.is_empty():
		return -1
	var v := valeur(id)
	if F[id][4]:
		return 0 if v >= s[0] else (1 if v >= s[1] else 2)
	return 0 if v <= s[0] else (1 if v <= s[1] else 2)


## Changement en 7 jours : [écart, sens (1 mieux, -1 moins bien, 0 sans avis), phrase].
func ecart(id: String) -> Array:
	var v := serie(id)
	var n := mini(7, v.size() - 1)
	if n < 1:
		return [0.0, 0, "suivi depuis aujourd'hui"]
	var a := v[v.size() - 1 - n]
	var d := v[-1] - a
	var f: String = F[id][2]
	var duree := "%d jour%s" % [n, "s" if n > 1 else ""]
	if absf(d) < (0.5 if f == "p" or f == "pts" else clampf(absf(a) * 0.004, 0.5, 1000.0)):   # plafond : une grosse caisse ne cache pas une perte
		return [0.0, 0, "stable en " + duree]
	var sens := 0
	if not (F[id][3] as Array).is_empty():
		sens = 1 if (d > 0.0) == bool(F[id][4]) else -1
	return [d, sens, "%s%s en %s" % [signe("pts" if f == "p" else f, d), ["", ", mieux", ", moins bien"][sens], duree]]


# --- Écriture des nombres et des jours ----------------------------------------------------

static func nb(v: float) -> String:
	var n := roundi(v)
	return ("−" if n < 0 else "") + Kit.nombre(absi(n)).replace(" ", "\u00a0")


static func court(v: float) -> String:
	var a := absf(v)
	if a >= 1e6:
		return ("−" if v < 0.0 else "") + ("%.2f" % (a / 1e6)).replace(".", ",") + "\u00a0M"
	if a >= 1e4:
		return ("−" if v < 0.0 else "") + nb(a / 1000.0) + "\u00a0k"
	return nb(v)


## f : format de F ; « ec » : euros en abrégé.
static func ecrire(f: String, v: float) -> String:
	match f:
		"p": return nb(v) + "\u00a0%"
		"e": return nb(v) + "\u00a0€"
		"ec": return court(v) + "\u00a0€"
		"em": return court(v) + "\u00a0€/mois"
		"m": return nb(v) + "\u00a0min"
		"s": return nb(v) + "\u00a0s"
		"pts": return nb(v) + ("\u00a0pt" if absf(v) < 1.5 else "\u00a0pts")
	return nb(v)


static func signe(f: String, v: float) -> String:
	return ("+" if roundi(v) > 0 else "") + ecrire(f, v)


func texte(id: String) -> String:
	return ecrire(F[id][2], valeur(id))


const MOIS := ["janv.", "févr.", "mars", "avr.", "mai", "juin", "juil.", "août", "sept.", "oct.", "nov.", "déc."]


func jour_court(j: int) -> String:
	return "%d %s" % [game._clock.day_of_month(j), MOIS[game._clock.month_of_year(j)]]


func jour_long(j: int) -> String:
	return "%s %d %s" % [game.DAYS[posmod(j, 7)], game._clock.day_of_month(j), game.MONTHS[game._clock.month_of_year(j)]]


# --- Causes du moral ----------------------------------------------------------------------

## Points de moral perdus en moyenne par logement, cause par cause : [cause, nom, points], du plus lourd
## au plus léger. Mêmes termes que la satisfaction (city_life.gd, _fx_sat).
func causes() -> Array:
	var f: Dictionary = moral.f
	var n := maxf(1.0, passe.n_log)
	var pen: bool = game._net_penalties()
	var o := [["elec", "Pas d'électricité", f.get("power", 0.0)], ["eau", "Pas d'eau", f.get("water", 0.0)], ["crime", "Délinquance", f.get("crime", 0.0)],
		["emploi", "Chômage", f.get("unemp", 0.0)], ["pollution", "Pollution", f.get("pollution", 0.0)], ["malades", "Maladie", f.get("sick", 0.0)],
		["bruit", "Bruit", f.get("noise", 0.0)], ["trajet", "Trajets trop longs", f.get("commute", 0.0)], ["misere", "Grande pauvreté", f.get("misery", 0.0)],
		["dechets", "Déchets non ramassés", passe.sans_log[2] / n * 15.0 if pen else 0.0], ["egouts", "Eaux usées non traitées", passe.sans_log[3] / n * 15.0 if pen else 0.0],
		["csante", "Clinique trop loin", passe.serv[0]], ["cecole", "École trop loin", passe.serv[1]], ["cpolice", "Police trop loin", passe.serv[2]],
		["cpompiers", "Pompiers trop loin", passe.serv[3]], ["cparcs", "Pas de parc proche", passe.serv[4]], ["cbus", "Pas de bus", passe.serv[5]]]
	o.sort_custom(func(a, b): return float(a[2]) > float(b[2]))
	return o


func _pts(cs: Array, ids: Array) -> float:
	var s := 0.0
	for c in cs:
		if ids.has(c[0]):
			s += float(c[2])
	return s


# --- Problèmes, le plus urgent d'abord ----------------------------------------------------

## Chaque problème : id, titre, court (ligne de liste), ic, sev (1, 2), gain (points de moral), pourquoi,
## effet, sol (clé de SOLUTIONS ou ""), outil [outil, type], n (à construire), fait (chiffre), calque, pos.
func problemes() -> Array:
	if not _pb_fait:
		_pb = _classer()
		_pb_fait = true
	return _pb


func probleme(id: String) -> Dictionary:
	for p in problemes():
		if p.id == id:
			return p
	return {}


func _classer() -> Array:
	var g = game
	var T = g.Tool
	var L: Array = []
	if passe.n == 0:
		return L
	var cs := causes()
	var grace: int = g.net_grace_left()
	var R := [["elec", "sans électricité", "Votre seule centrale tourne", "Vos %d centrales tournent", ["elec"], "elec"],
		["eau", "sans eau", "Votre seul château d'eau tourne", "Vos %d châteaux d'eau tournent", ["eau"], "eau"],
		["dechets", "sans ramassage des déchets", "Votre seule décharge tourne", "Vos %d décharges tournent", ["dechets"], "trash"],
		["egouts", "sans traitement des eaux usées", "Votre seule station d'épuration tourne", "Vos %d stations d'épuration tournent", ["egouts"], "vagues"]]
	for i in 4:
		var s: int = passe.sans[i]
		if s < 1:
			continue
		var r: Array = R[i]
		var S: Array = SOLUTIONS[r[0]]
		var n := int(passe.en_service.get(S[0], 0)) + (int(passe.en_service.get(26, 0)) if i == 2 else 0)
		var u := reseau(i)
		var par := maxi(20, int(float(passe.n - s) / maxf(1.0, n)))
		var manque := maxi(1, ceili(float(s) / par))
		var futur := i > 1 and grace > 0
		var gain: float = passe.sans_log[i] / maxf(1.0, passe.n_log) * 15.0 if futur else _pts(cs, r[4])
		var pourquoi := "La ville n'en a pas encore en service."
		if n > 0:
			pourquoi = "%s à plein : %s unités sur %s." % [r[2] if n == 1 else r[3] % n, nb(u[0]), nb(u[1])] if u[0] >= u[1] * 0.98 \
				else "La production suffit (%s sur %s) : ces bâtiments ne sont pas reliés par la route." % [nb(u[0]), nb(u[1])]
		if futur:
			pourquoi += " Le moral en souffrira dans %d jour%s." % [grace, "s" if grace > 1 else ""]
		var pos = null
		if passe.premier[i] >= 0 and g._bld.has(passe.premier[i]):
			var b: Dictionary = g._bld[passe.premier[i]]
			pos = g._cell_pos(b.x, b.z)
		L.append(_pb_de(r[0], "%s bâtiment%s %s" % [nb(s), "s" if s > 1 else "", r[1]], "%s %s" % [nb(s), r[1]], r[5], 1 if futur else 2, gain, pourquoi,
			"%s de plus sert environ %s bâtiments : il en faudrait %d." % [_maj(S[1]), nb(par), manque] if n > 0 else "%s sert tous les bâtiments reliés par la route, dans la limite de ce qu'elle produit." % _maj(S[1]),
			SANS[i], r[0], {"n": manque, "pos": pos, "urgent": gain >= 10.0 and (not futur or grace <= 5)}))
	var v := {}
	for id in ["crime", "chomage", "sante", "dehors"]:
		v[id] = valeur(id)
	if v.crime > 25.0:
		var vols := int(valeur("vols"))
		L.append(_pb_de("police", "La délinquance atteint %s %%" % nb(v.crime), "Délinquance à %s %%" % nb(v.crime), "service", 2 if v.crime > 40.0 else 1, _pts(cs, ["crime", "cpolice"]),
			"%s %% des logements sont protégés par la police.%s" % [nb(couv[2] * 100.0), " %d cambriolage%s hier." % [vols, "s" if vols > 1 else ""] if vols > 0 else ""],
			"Un commissariat protège 12 cases autour de lui.", "crime", "crime"))
	if v.chomage > 7.0 and g._pop > 100:
		var assez: bool = g._jobs >= valeur("actifs")
		L.append(_pb_de("emploi", "%s %% des actifs n'ont pas de travail" % nb(v.chomage), "Chômage à %s %%" % nb(v.chomage), "travail", 2 if v.chomage > 12.0 else 1, _pts(cs, ["emploi"]),
			"%s postes pour %s actifs. %s" % [nb(g._jobs), nb(valeur("actifs")), "Les postes ne manquent pas : ils sont trop loin ou mal desservis." if assez else "Il n'y a pas assez de postes."],
			"Des commerces ou des bureaux près des logements, ou une ligne de bus vers les emplois.", "chomage", "chomage", {"outil": [T.COM, -1], "bouton": "Zoner des commerces"}))
	if v.sante < 80.0:
		L.append(_pb_de("sante", "%s %% des habitants sont malades" % nb(100.0 - v.sante), "%s %% de malades" % nb(100.0 - v.sante), "sante", 2 if v.sante < 65.0 else 1, _pts(cs, ["malades", "csante"]),
			"%s %% des logements sont proches d'une clinique%s." % [nb(couv[0] * 100.0), ", et les eaux usées rendent malade" if passe.sans_log[3] > 0 and grace == 0 else ""],
			"Une clinique soigne 10 cases autour d'elle.", "sante", "sante"))
	for x in [["ecole", 1, "cecole", "d'une école", "Une école sert 10 cases autour d'elle et forme les futurs diplômés."], ["pompiers", 3, "cpompiers", "d'une caserne", "Une caserne protège 12 cases autour d'elle."],
			["bus", 5, "cbus", "d'un arrêt de bus", "Un dépôt permet de tracer des lignes vers les emplois."], ["parcs", 4, "cparcs", "d'un parc", "Un parc améliore 4 cases autour de lui."]]:
		var gain := _pts(cs, [x[2]])
		if gain < 2.0:
			continue
		var c: float = couv[x[1]] * 100.0
		L.append(_pb_de(x[0], "%s %% des logements sont loin %s" % [nb(100.0 - c), x[3]], "%s %% loin %s" % [nb(100.0 - c), x[3]], COUVERTURE[x[1]][1], 1, gain,
			"La ville n'en a pas en service pour l'instant." if c < 1.0 else "Ceux qui existent ne couvrent que %s %% des logements." % nb(c), x[4], "cov%d" % x[1], x[0] if x[0] != "parcs" else "moral"))
	if v.dehors > 5.0:
		L.append(_pb_de("foyer", "%s personnes dorment dehors" % nb(v.dehors), "%s personnes dehors" % nb(v.dehors), "home", 2 if v.dehors > 30.0 else 1, _pts(cs, ["misere"]),
			"Sans emploi, le loyer n'est plus payé, et il n'y a pas de place en foyer.", "Un foyer offre 150 places.", "dehors", "moral", {"rang": 8.0}))
	var r := valeur("reel")
	if r < -5000.0:
		var pertes := -valeur("pertes")
		L.append(_pb_de("argent", "La caisse perd %s € par mois" % nb(-r), "Caisse : %s €/mois" % court(r), "argent", 2 if g._money < -r * 2.0 else 1, 0.0,
			"Les vols et les sinistres en prennent %s € ; le budget prévoit %s €." % [nb(pertes), nb(g._last_net)] if pertes > 1000.0 else "Les dépenses dépassent les recettes.",
			"À ce rythme, la caisse tient encore %s." % _duree(g._money / -r) if g._money > 0.0 else "La caisse est vide : réglez les impôts et les budgets.",
			"reel", "crime", {"bouton": "Voir le budget", "bloc": "budget", "rang": 30.0 if g._money < -r * 2.0 else 0.5}))
	L.append_array(gestion._alertes_diverses())
	L.sort_custom(func(a, b): return _rang(a) > _rang(b))
	return L


func _pb_de(id: String, titre: String, court_: String, ic: String, sev: int, gain: float, pourquoi: String, effet: String, fait: String, calque: String, plus := {}) -> Dictionary:
	var p := {"id": id, "titre": titre, "court": court_, "ic": ic, "sev": sev, "gain": gain, "pourquoi": pourquoi, "effet": effet, "fait": fait, "calque": calque,
		"sol": id if SOLUTIONS.has(id) else "", "n": 1, "pos": null, "urgent": false, "rang": 0.0, "outil": [], "bouton": "", "bloc": "", "act": Callable()}
	p.merge(plus, true)
	return p


## D'abord les pannes de réseau qui pèsent, puis ce qui coûte le plus de moral.
static func _rang(p: Dictionary) -> float:
	return (100.0 if p.urgent else 0.0) + maxf(float(p.rang), float(p.gain))


static func _maj(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)


static func _duree(mois: float) -> String:
	if mois < 1.0:
		return "%d jours" % maxi(1, int(mois * 30.0))
	if mois < 24.0:
		return "%d mois" % int(mois)
	return "%s ans" % nb(floorf(mois / 12.0))


# --- Effet mesuré de ce qui a été construit -----------------------------------------------

const EFFETS := [[10, "coupes", "bâtiments rallumés"], [11, "seau", "bâtiments de nouveau en eau"], [25, "sdechets", "bâtiments ramassés en plus"], [27, "segouts", "bâtiments raccordés en plus"],
	[14, "cov2", "de logements protégés par la police"], [12, "cov0", "de logements proches d'une clinique"], [13, "cov1", "de logements proches d'une école"],
	[15, "cov3", "de logements protégés par les pompiers"], [21, "cov5", "de logements desservis par le bus"]]


## [service, chiffre, gain, phrase, nombre construit, premier jour], le plus récent d'abord (60 jours au plus).
func decisions() -> Array:
	var o := []
	var j := int(game._last_day)
	for x in EFFETS:
		var n := 0
		var j0 := -1
		for a in suivi.actes:
			if a[1] == x[0] and j - int(a[0]) <= 60:
				n += int(a[2])
				j0 = int(a[0]) if j0 < 0 else j0
		if n == 0:
			continue
		var moins: bool = SANS.has(x[1])
		var gain := (avant(x[1], j - j0 + 1) - valeur(x[1])) * (1.0 if moins else -1.0)
		if gain > 0.4:
			o.append([x[0], x[1], gain, x[2], n, j0])
	o.sort_custom(func(a, b): return int(a[5]) > int(b[5]))
	return o


# --- Réponse en une phrase à la question du thème -----------------------------------------

func reponse(th: String) -> String:
	var g = game
	match th:
		"habitants":
			var c := causes()
			if passe.n_log == 0:
				return "Personne n'habite encore ici : zonez des logements le long d'une route."
			return "%s Le moral est à %s. Ce qui pèse le plus : %s, puis %s." % [["Oui.", "Pas assez.", "Non."][statut("moral")], texte("moral"), _min(c[0][1]), _min(c[1][1])]
		"reseaux":
			var s: Array = passe.sans
			if s[0] + s[1] + s[2] + s[3] == 0:
				return "Oui, tous les bâtiments reliés sont servis."
			return "%s Sur %s bâtiments, %s sont sans électricité, %s sans eau, %s sans ramassage des déchets." % ["Non." if s[0] + s[1] > 0 else "Presque.", nb(passe.n), nb(s[0]), nb(s[1]), nb(s[2])]
		"securite":
			return "%s La délinquance est à %s et %s des habitants sont en bonne santé." % [["Oui.", "Pas assez.", "Non."][maxi(statut("crime"), statut("sante"))], texte("crime"), texte("sante")]
		"travail":
			return "%s %s des actifs sont au chômage, et %s des postes restent sans candidat." % [["Oui.", "Presque.", "Non."][statut("chomage")], texte("chomage"), texte("vacants")]
		"argent":
			var r := valeur("reel")
			var p := valeur("pertes")
			return "%s La caisse %s de %s € par mois.%s" % ["Oui." if r >= 0.0 else "Non.", "monte" if r >= 0.0 else "baisse", nb(absf(r)), " Les vols et les sinistres en prennent %s €." % nb(-p) if p < -500.0 else ""]
		"logement":
			return "%s %s places de logement sont libres. Le loyer prend %s du revenu." % ["Oui." if g._homeless < 1 else "%s personne%s sans abri." % [nb(g._homeless), "s sont" if g._homeless > 1 else " est"], nb(valeur("libres")), texte("effort")]
	return "%s Le trajet moyen dure %s ; %s des logements sont desservis par le bus." % [["Oui.", "Pas assez.", "Non."][statut("trajet")], texte("trajet"), texte("cov5")]


static func _min(t: String) -> String:
	return t.left(1).to_lower() + t.substr(1)


# --- Recherche ----------------------------------------------------------------------------

const ACCENTS := {"à": "a", "â": "a", "ä": "a", "ç": "c", "é": "e", "è": "e", "ê": "e", "ë": "e", "î": "i", "ï": "i", "ô": "o", "ö": "o", "ù": "u", "û": "u", "ü": "u", "œ": "oe", "'": " ", "’": " ", "-": " "}


static func plat(t: String) -> String:
	t = t.to_lower()
	for a in ACCENTS:
		t = t.replace(a, ACCENTS[a])
	return t


## Note d'un texte pour les mots cherchés : tous doivent s'y trouver ; le nom compte plus que les mots voisins.
static func _note(m: PackedStringArray, nom: String, mots: String, aide := "") -> int:
	var a := " " + plat(nom)
	var b := " " + plat(mots)
	var c := " " + plat(aide)
	var n := 0
	for x in m:
		if a.begins_with(" " + x):
			n += 9
		elif a.contains(" " + x):
			n += 7
		elif b.contains(" " + x):
			n += 5
		elif x.length() > 2 and a.contains(x):
			n += 3
		elif x.length() > 3 and c.contains(" " + x):
			n += 1
		else:
			return 0
	return n


## Résultats : {n, g (chiffre, sol, commande, quartier, liste), id, ic, nom, val, st, ou}.
## commandes : [[nom, mots, icône, identifiant], …] fournies par le tableau.
func chercher(txt: String, commandes := []) -> Array:
	var m := plat(txt).split(" ", false)
	var o := []
	if m.is_empty():
		return o
	for id in F:
		var f: Array = F[id]
		var n := _note(m, f[1], f[7] + " " + THEMES[f[0]][0], f[6])
		if n > 0:
			o.append({"n": n + 0.4, "g": "chiffre", "id": id, "ic": THEMES[f[0]][1], "nom": f[1], "val": texte(id), "st": statut(id), "ou": THEMES[f[0]][0]})
	for id in SOLUTIONS:
		var s: Array = SOLUTIONS[id]
		var n := _note(m, s[1].get_slice(" ", 1) + " " + s[1], s[2] + " construire")
		if n > 0:
			o.append({"n": n, "g": "sol", "id": id, "ic": ICONES[s[0]], "nom": "Construire " + s[1], "val": ecrire("e", game.SVC[s[0]].cost), "st": -1, "ou": "Construire"})
	for c in commandes:
		var n := _note(m, c[0], c[1])
		if n > 0:
			o.append({"n": n + 0.2, "g": "commande", "id": c[3], "ic": c[2], "nom": c[0], "val": "", "st": -1, "ou": "Régler et décider"})
	var q := quartier(txt)
	if q >= 0:
		o.append({"n": 30, "g": "quartier", "id": str(q), "ic": "layers", "nom": "Quartier " + game._quarter_name(q), "val": "", "st": -1, "ou": "Aller voir"})
	o.sort_custom(func(a, b): return a.n > b.n)
	return o.slice(0, 9)


## Rang du quartier nommé (« F1 », « quartier f1 »), ou -1.
func quartier(txt: String) -> int:
	var t := txt.strip_edges().to_upper().trim_prefix("QUARTIER ").strip_edges()
	var qn := int(game.N / float(game.Q_SIZE))
	if t.length() < 2 or t.length() > 3 or not t.substr(1).is_valid_int():
		return -1
	var x := t.unicode_at(0) - 65
	var z := int(t.substr(1)) - 1
	return z * qn + x if x >= 0 and x < qn and z >= 0 and z < qn else -1
