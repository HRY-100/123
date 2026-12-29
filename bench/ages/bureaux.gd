extends RefCounted
## Les bureaux de l'Âge VI, autour du Centre de transmissions : ce que les services rendus rapportent, la part qui vous en
## revient, et le Grand projet. Sans affichage. Les textes et les nombres sont dans age6.gd ; qui dirige les bureaux et qui
## y travaille, dans zones.gd ; les gestes, dans gens.gd.

const Age := preload("res://bench/ages/age1.gd")
const Age2 := preload("res://bench/ages/age2.gd")
const Age6 := preload("res://bench/ages/age6.gd")
const TYPE := "bureau"

var village                            # village.gd
var projet := false                    # Grand projet lancé : la prochaine recherche ira plus vite
var rendus := [0]                      # services rendus, un nombre par jour ; aujourd'hui en dernier
var _pieces := 0.0                     # part de pièce déjà due à la caisse
var _midi := 0.0                       # s passées de ce jour


func avancer(dt: float) -> void:
	_midi += dt
	while _midi >= Age.JOUR:
		_midi -= Age.JOUR
		rendus.append(0)
		if rendus.size() > 2:
			rendus.pop_front()


## Le Centre de transmissions, si une route y mène.
func monument() -> Dictionary:
	var l: Array = village.actifs(Age6.ZONES.bureaux.monument)
	return l[0] if not l.is_empty() else {}


# --- Les bureaux -----------------------------------------------------------------------------------------------

## Ce qui les arrête ; vide s'ils peuvent travailler. Sans télégraphe, aucune commande n'arrive.
func manque() -> String:
	return "le Centre de transmissions" if monument().is_empty() else ""


## Ce que rend un employé, par rapport à un bureau sans électricité.
func rendement() -> float:
	return Age6.COURANT if village.vapeur.courant else 1.0


## Un service rendu, payé tout de suite : votre part va dans la caisse, le directeur garde le reste.
func servir(b: Dictionary) -> bool:
	if manque() != "":
		return false
	var part: float = village.zones.part / 100.0
	_pieces += Age6.SERVICE * part
	village.commerce.encaisser(int(_pieces))
	_pieces -= int(_pieces)
	var p = village.gens.personne(b.habitant)
	if p != null:
		p.gagne += Age6.SERVICE * (1.0 - part)
	rendus[-1] += 1
	return true


## Pièces que tant de personnes au travail rapporteraient en une journée entière.
func par_jour(nb: int) -> float:
	return nb * rendement() * Age.JOUR / Age2.FABRIQUER_S * Age6.SERVICE


# --- Le Grand projet --------------------------------------------------------------------------------------------

func ouvrir() -> void:
	projet = true


## Une recherche, passage d'âge compris : ni une arrivée, ni une commande.
static func recherche(quoi: String) -> bool:
	return quoi == Age2.PASSAGE or Age2.EVOLUTIONS.has(quoi)


# --- Sauvegarde --------------------------------------------------------------------------------------------------

func ecrire() -> Dictionary:
	return {"projet": projet, "rendus": rendus.duplicate(), "pieces": _pieces, "midi": _midi}


## Absents d'une partie d'avant la version 24.
func lire(d: Dictionary) -> void:
	projet = bool(d.get("projet", false))
	rendus = d.get("rendus", [0]).map(func(x): return int(x))
	_pieces = float(d.get("pieces", 0.0))
	_midi = float(d.get("midi", 0.0))
