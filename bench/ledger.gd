extends RefCounted
## Grand livre de la caisse municipale (intervention I-01-06, architecture §7.2).
##
## Seul écrivain de game._money : tout mouvement d'argent de la ville passe par post() (ou
## post_groupe() pour le flux quotidien, ou open() pour une nouvelle partie et un chargement).
## game._money reste lisible partout, comme avant. Le grand livre ne calcule ni impôt ni aide :
## il enregistre ce que les règles lui transmettent, par catégorie.
##
## Catégories (06 §7.2, adaptées aux flux de la révision 17) :
##   impots_menages, impots_entreprises    impôts du mois, au jour le jour (1/longueur du mois)
##   commerce                              exportations − importations de marchandises
##   subventions                           aide de l'État aux petites villes
##   decisions                             contrats et coûts issus des dilemmes du maire
##   services                              entretien des routes, des services et de l'éclairage
##   aides_sociales                        logement social (différence de loyer payée par la ville)
##   aides_logement                        I-04-02 : aides au logement des ménages (05_03 §C.7), euros réels
##   aides_urgence                         I-05-04 : aide d'urgence municipale (05_04 §C.6), euros réels
##   transport                             I-06-02 : recettes des bus (tarifs et abonnements), euros réels
##   emprunts                              emprunts reçus (+) et mensualités (−)
##   travaux                               constructions (−) et annulations remboursées (+)
##   recompenses                           paliers, missions, primes
##   sinistres                             cambriolages et vols
##   secours                               (réservé : interventions payantes)
##   ajustement                            outils de test et de diagnostic seulement
##   impot_foncier                         I-08-01 : impôt foncier (bailleurs et entreprises)
##   commerce_villes                       planète, étape 6 : échanges avec les villes reliées par une route
##
## I-08-01 (05_08 §C.1, P5.8-D1) : chaque catégorie appartient à une section (SECTIONS) ;
## épargne brute = recettes − dépenses de fonctionnement. Les équipements de plus de
## TRANCHE_MIN sont payés par tranches pendant leur chantier (engagements, ci-dessous).
##
## Échelle (manque M4, 07_01 §6.4) : un flux calculé en euros réels à l'échelle des ménages
## (recettes des bus, aides municipales…) entre dans la caisse par post_euros(), qui applique
## ECHELLE_EUROS une fois, ici et nulle part ailleurs. Premier appelant : les aides au logement
## (I-04-02).
##
## Historique : les 24 derniers mois clos [PI]. Sauvegarde : save_data() / load_data() existent,
## mais ne seront écrits qu'à partir du format 11 (I-01-08). D'ici là, un chargement rouvre le
## grand livre avec le solde de la sauvegarde, sans historique.

const CATEGORIES := ["impots_menages", "impots_entreprises", "commerce", "subventions", "decisions",
	"services", "salaires_publics", "aides_sociales", "aides_logement", "aides_urgence", "transport", "emprunts", "travaux", "recompenses", "sinistres", "secours", "ajustement", "impot_foncier", "politiques", "politiques_travaux", "commerce_villes"]
## I-08-01 : section de chaque catégorie (05_08 §C.1). « reserves » : réserve d'urgence (I-08-03).
const SECTIONS := {
	"impots_menages": "recettes", "impot_foncier": "recettes", "impots_entreprises": "recettes", "transport": "recettes",
	"subventions": "recettes", "commerce": "recettes", "commerce_villes": "recettes", "recompenses": "recettes",
	"services": "fonctionnement", "salaires_publics": "fonctionnement", "aides_sociales": "fonctionnement",
	"aides_logement": "fonctionnement", "aides_urgence": "fonctionnement", "decisions": "fonctionnement",
	"sinistres": "fonctionnement", "secours": "fonctionnement", "ajustement": "fonctionnement",
	"travaux": "investissement", "emprunts": "dette",
	"politiques": "fonctionnement", "politiques_travaux": "investissement"}   # I-08-02
const SECTION_NAMES := {"recettes": "Recettes de fonctionnement", "fonctionnement": "Dépenses de fonctionnement",
	"investissement": "Investissement", "dette": "Dette", "reserves": "Réserves"}
const TRANCHE_MIN := 5000          # au-delà, paiement par tranches pendant le chantier [PI]
const HISTORIQUE_MOIS := 24        # mois clos gardés [PI]
const ECHELLE_EUROS := 0.002       # = ECHELLE_SOCIALE (P5.4-D1), 07_01 §6.4

var game
var month := {}                    # catégorie → montant du mois en cours
var history: Array = []            # mois clos, du plus ancien au plus récent : {"mois": rang, "ecritures": {…}}
var solde_ref := 0.0               # solde à l'ouverture (nouvelle partie, chargement)
var cumul := 0.0                   # somme des mouvements de caisse depuis l'ouverture
var ecritures := 0                 # nombre d'écritures depuis l'ouverture
var refus := 0                     # dépenses refusées faute de fonds
var categories_inconnues := 0      # écritures sous une catégorie hors liste (classées en ajustement)
## I-08-01 : engagements d'investissement, bid → {"total", "paye", "jours", "quoi", "neuf"}.
var engagements := {}
var suspensions := 0               # tranches impossibles (chantier suspendu) depuis l'ouverture


func setup(g) -> void:
	game = g


## Nouvelle partie ou chargement : solde de départ, mois et historique vides.
func open(balance: float) -> void:
	game._money = balance
	solde_ref = balance
	cumul = 0.0
	ecritures = 0
	refus = 0
	categories_inconnues = 0
	month.clear()
	history.clear()
	engagements.clear()
	suspensions = 0


## Écrit « amount » (positif : recette, négatif : dépense) dans la catégorie. Avec
## exiger_fonds, une dépense que le solde ne couvre pas est refusée (rien n'est écrit).
## « cause » : identifiant de l'événement à l'origine du mouvement, ou −1.
func post(categorie: String, amount: float, cause: int = -1, exiger_fonds: bool = false) -> bool:
	if exiger_fonds and amount < 0.0 and float(game._money) < -amount:
		refus += 1
		return false
	var c := _categorie(categorie)
	game._money += amount
	month[c] = float(month.get(c, 0.0)) + amount
	cumul += amount
	ecritures += 1
	return true


## Flux quotidien : un seul mouvement de caisse « total », détaillé par catégorie dans
## « parts » (le total est calculé par l'appelant, exactement comme avant I-01-06, pour que
## le solde ne change pas d'un centime). Les parts doivent faire le total, à l'arrondi près.
func post_groupe(parts: Dictionary, total: float, cause: int = -1) -> void:
	game._money += total
	cumul += total
	for k in parts.keys():
		var c := _categorie(str(k))
		month[c] = float(month.get(c, 0.0)) + float(parts[k])
	ecritures += 1


## Flux exprimé en euros réels (échelle des ménages) : converti à l'échelle de jeu ici.
func post_euros(categorie: String, montant_reel: float, cause: int = -1) -> bool:
	return post(categorie, montant_reel * ECHELLE_EUROS, cause)


## Clôture du mois : le mois en cours rejoint l'historique (24 mois au plus) et un événement
## « budget » est publié (sans ligne de journal).
func close_month(rang: int) -> void:
	var m := month.duplicate()
	history.append({"mois": rang, "ecritures": m})
	while history.size() > HISTORIQUE_MOIS:
		history.pop_front()
	month.clear()
	var ev = game.get("_ev")
	if ev:
		ev.emit_record({"kind": "budget", "src": "ledger", "ids": {"mois": rang}, "vals": {"net": total_of(m)}, "text": ""})


## Les « n » derniers mois clos, du plus ancien au plus récent.
func report(n: int) -> Array:
	return history.slice(maxi(0, history.size() - n))


## I-08-01 : montants par section d'un mois (écritures {catégorie: montant}).
static func by_section(ecr: Dictionary) -> Dictionary:
	var out := {"recettes": 0.0, "fonctionnement": 0.0, "investissement": 0.0, "dette": 0.0, "reserves": 0.0}
	for k in ecr.keys():
		var sec: String = SECTIONS.get(str(k), "fonctionnement")
		var v := float(ecr[k])
		if sec == "recettes" and v < 0.0:
			sec = "fonctionnement"   # commerce extérieur déficitaire : une dépense
		out[sec] = float(out[sec]) + v
	return out


## Épargne brute (indicateur principal, 05_08 §C.1) : recettes − dépenses de fonctionnement.
static func epargne_brute(ecr: Dictionary) -> float:
	var s := by_section(ecr)
	return float(s.recettes) + float(s.fonctionnement)


# --- I-08-01 : investissements par tranches (05_08 §C.1) --------------------------------------

## Ouvre un engagement : « total » payé en tranches égales sur « jours » de chantier ; la
## première tranche est payée tout de suite. Faux (rien n'est engagé) si elle n'est pas payable.
func engage(bid: int, total: float, jours: int, quoi: String, neuf: bool) -> bool:
	jours = maxi(1, jours)
	var t := total / float(jours)
	if not post("travaux", -t, -1, true):
		return false
	engagements[bid] = {"total": total, "paye": t, "jours": jours, "quoi": quoi, "neuf": neuf}
	return true


## Une journée de chantier (horloge, priorité 78) : chaque engagement paie ce que l'avancement
## demande, plus une tranche d'avance. Faute de fonds le chantier est suspendu (b.susp) jusqu'au
## paiement ; fin du chantier : le reste est payé. Renvoie les bid suspendus ce jour.
func tranche_day() -> Array:
	var susp := []
	for bid in engagements.keys():
		var e: Dictionary = engagements[bid]
		var b = game._bld.get(bid)
		if b == null:
			engagements.erase(bid)   # bâtiment retiré : rien de plus n'est dû
			continue
		var total := float(e.total)
		var bt := float(b.get("build", 0.0))
		var b0 := maxf(1.0, float(b.get("build0", 0.0)))
		var du := total
		if bt > 0.0:
			du = minf(total, total * ((1.0 - bt / b0) + 1.0 / float(e.jours)))
		var reste := du - float(e.paye)
		if reste > 0.01:
			if bt > 0.0 and float(game._money) < reste:
				if not bool(b.get("susp", false)):
					b.susp = true
					suspensions += 1
					susp.append(bid)
				continue
			post("travaux", -reste)
			e.paye = float(e.paye) + reste
		b.erase("susp")
		if bt <= 0.0:
			b.erase("works")
			engagements.erase(bid)
	return susp


## Reste à payer de tous les engagements.
func engaged_left() -> float:
	var s := 0.0
	for e in engagements.values():
		s += float(e.total) - float(e.paye)
	return s


## Annulation d'un équipement engagé : renvoie ce qui a déjà été payé (à rembourser).
func cancel_engagement(bid: int) -> float:
	var e = engagements.get(bid)
	if e == null:
		return 0.0
	engagements.erase(bid)
	return float(e.paye)


static func total_of(ecr: Dictionary) -> float:
	var s := 0.0
	for k in ecr.keys():
		s += float(ecr[k])
	return s


## Écart entre le solde et (solde d'ouverture + somme des écritures) : 0 à l'arrondi près si
## personne n'a écrit la caisse en dehors du grand livre (INV-05).
func ecart() -> float:
	return float(game._money) - (solde_ref + cumul)


func save_data() -> Dictionary:
	var eng := {}
	for bid in engagements.keys():
		eng[str(bid)] = (engagements[bid] as Dictionary).duplicate()
	return {"month": month.duplicate(), "history": history.duplicate(true), "engagements": eng}


func load_data(d: Dictionary) -> void:
	month = (d.get("month", {}) as Dictionary).duplicate() if typeof(d.get("month")) == TYPE_DICTIONARY else {}
	history = (d.get("history", []) as Array).duplicate(true) if typeof(d.get("history")) == TYPE_ARRAY else []
	engagements.clear()   # I-08-01 : absent (sauvegarde antérieure) → aucun engagement
	var eng = d.get("engagements")
	if eng is Dictionary:
		for k in eng.keys():
			var e: Dictionary = eng[k]
			engagements[int(k)] = {"total": float(e.get("total", 0.0)), "paye": float(e.get("paye", 0.0)),
				"jours": int(e.get("jours", 1)), "quoi": str(e.get("quoi", "")), "neuf": bool(e.get("neuf", false))}


func _categorie(c: String) -> String:
	if c in CATEGORIES:
		return c
	categories_inconnues += 1
	push_warning("grand livre : catégorie inconnue « %s », classée en ajustement" % c)
	return "ajustement"
