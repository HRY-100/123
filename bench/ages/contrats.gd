extends RefCounted
## Les contrats de la Bourse : une matière livrée chaque jour, toujours au même prix. Un contrat remplace un gisement
## absent. Avec la Machine à vapeur, le charbon livré va au compteur d'énergie. Sans affichage. Les convois roulent avec
## les autres marchands, dans commerce.gd ; les nombres sont dans age5.gd et age6.gd.

const Age := preload("res://bench/ages/age1.gd")
const Age3 := preload("res://bench/ages/age3.gd")
const Age5 := preload("res://bench/ages/age5.gd")
const Age6 := preload("res://bench/ages/age6.gd")
const PAUSE := 0.5                     # s, comme dans commerce.gd

var village                            # village.gd
var signes: Array[String] = []         # matières sous contrat, dans l'ordre des signatures
var _attente := {}                     # matière → s avant le départ d'un autre convoi ; court même une fois le contrat rompu
var _livres := {}                      # matière → s pendant lesquelles ce qui a été livré se revend sans gain
var _t := 0.0


## Les matières que l'on peut faire venir, dans l'ordre du cadran.
func offertes() -> Array:
	return Age6.CONTRATS if village.sait("6A1") else Age5.CONTRATS


## Le compteur où va cette matière : le charbon est l'énergie de la ville, une fois la Machine à vapeur connue.
func compteur(res: String) -> String:
	return "bois" if res == "charbon" and village.sait("6A1") else res


## La Machine à vapeur est connue : le charbon livré rejoint l'énergie, et un contrat de bois devient un contrat de charbon.
func passer_au_charbon() -> void:
	village.gens.stock.bois += village.gens.stock.charbon
	village.gens.stock.charbon = 0
	if signe("bois"):
		rompre("bois")
		if not signe("charbon"):
			signes.append("charbon")


## Ce qu'un convoi apporte.
static func combien() -> int:
	return Age5.CONTRAT_LOTS * Age3.LOT


## Pièces que l'on paie à chaque livraison.
func prix(res: String) -> int:
	return ceili(Age5.CONTRAT_LOTS * village.cite.valeur(res) * Age5.CONTRAT_FOIS)


## Pièces que coûtent tous les contrats, par jour.
func par_jour() -> int:
	return signes.reduce(func(n, res): return n + prix(res), 0)


func signe(res: String) -> bool:
	return res in signes


## On ne manquera pas de cette matière : un gisement trouvé, ou un contrat signé.
func assure(res: String) -> bool:
	return signe(res) or res in ["charbon", "petrole"] and not village.royaume.gisements(res).is_empty()


## Pourquoi on ne peut pas signer ; vide si c'est possible.
func refuse(res: String) -> String:
	if village.actifs("halle").is_empty():
		var t := _inactive()
		return t.left(1).to_upper() + t.substr(1)
	if res == "charbon" and not village.sait("5A1"):
		return "Demande : " + village.nom("5A1")
	if res == "petrole" and not village.sait("6A5"):
		return "Demande : " + village.nom("6A5")
	return "Le contrat est déjà signé" if signe(res) else ""


## Le premier convoi part tout de suite, sauf s'il en est déjà parti un aujourd'hui.
func signer(res: String) -> bool:
	if not res in offertes() or refuse(res) != "":
		return false
	signes.append(res)
	village._dire("contrat", {"res": res, "signe": true})
	return true


## Les convois en route font demi-tour ; rien n'est dû.
func rompre(res: String) -> void:
	if not signe(res):
		return
	signes.erase(res)
	for c in convois(res):
		village.commerce._repartir(c)
	village._dire("contrat", {"res": res, "signe": false})


## Ceux qui viennent, ou qui déchargent devant la Bourse.
func convois(res: String) -> Array:
	return village.commerce.visiteurs.filter(func(c): return c.livre == res and c.etat != "repart")


## Un convoi en a livré il y a peu. Rompre le contrat n'y change rien : sinon, on revendrait avec gain ce que l'on vient de payer moins cher.
func a_livre(res: String) -> bool:
	return float(_livres.get(res, 0.0)) > 0.0


## Secondes avant le départ du prochain convoi.
func attente(res: String) -> float:
	return float(_attente.get(res, 0.0))


func avancer(dt: float) -> void:
	_t += dt
	if _t < PAUSE:
		return
	var t := _t
	_t = 0.0
	for res in _attente:
		_attente[res] = maxf(0.0, _attente[res] - t)
	for res in _livres:
		_livres[res] = maxf(0.0, _livres[res] - t)
	for c in village.commerce.visiteurs.filter(func(x): return x.livre != "" and x.etat == "la" and x.t >= Age5.DECHARGE_S):
		_livrer(c)
	if signes.is_empty():
		return
	if village.finis("halle").is_empty():
		signes.clear()
		village._dire("contrats_finis")
	elif not village.actifs("halle").is_empty():
		for res in signes:
			if attente(res) == 0.0:
				envoyer(res)


## Tous les convois partent sans attendre leur heure ; sans contrat, on en signe un de fer. Pour l'environnement de test.
func presser() -> void:
	if signes.is_empty():
		signer("pierre")
	_attente.clear()


## Un convoi prend la route. Chaque matière vient toujours du même côté.
func envoyer(res: String) -> void:
	_attente[res] = Age.JOUR
	village.commerce._venir(TAU * (offertes().find(res) + 0.4) / offertes().size(), "", {}, res)


## Pourquoi un convoi repartirait avec son chargement ; vide s'il peut le laisser.
func empeche(res: String) -> String:
	if village.actifs("halle").is_empty():
		return _inactive()
	if res == "nourriture" and village.gens.stock.nourriture + combien() > village.plafond():
		return "la réserve de nourriture est pleine"
	return village.manque_pour({"or": prix(res)}).trim_suffix(".").replace("Il ", "il ")


func _livrer(c: Dictionary) -> void:
	var raison := empeche(c.livre)
	if raison == "":
		village.commerce.encaisser(-prix(c.livre))
		village.gens.stock[compteur(c.livre)] += combien()
		_livres[compteur(c.livre)] = Age3.RETOUR_J * Age.JOUR
		c.plein = false
		village._dire("livraison", {"res": c.livre, "nb": combien(), "or": prix(c.livre), "c": c})
	else:
		village._dire("livraison_refusee", {"res": c.livre, "raison": raison})
	village.commerce._repartir(c)


func _inactive() -> String:
	return village.halle_inactive()


# --- Sauvegarde --------------------------------------------------------------------------------------------------

func ecrire() -> Dictionary:
	return {"signes": signes.duplicate(), "attente": _attente.duplicate(), "livres": _livres.duplicate()}


## Absents d'une partie d'avant la version 20.
func lire(d: Dictionary) -> void:
	signes.assign(d.get("signes", []).map(func(r): return str(r)).filter(func(r): return r in Age5.CONTRATS + Age6.CONTRATS))
	for res in d.get("attente", {}):
		_attente[str(res)] = float(d.attente[res])
	for res in d.get("livres", {}):
		_livres[str(res)] = float(d.livres[res])
