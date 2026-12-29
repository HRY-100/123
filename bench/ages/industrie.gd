extends RefCounted
## L'industrie de l'Âge V, autour de la Manufacture royale : ce que les fabriques de la zone industrielle achètent à
## votre réserve, ce qu'elles font et la part qui vous en revient, et la Grande commande. Sans affichage. Les textes et
## les nombres sont dans age5.gd ; qui tient les fabriques et qui y travaille, dans zones.gd ; les gestes, dans gens.gd.

const Age := preload("res://bench/ages/age1.gd")
const Age3 := preload("res://bench/ages/age3.gd")
const Age4 := preload("res://bench/ages/age4.gd")
const Age5 := preload("res://bench/ages/age5.gd")
const Age6 := preload("res://bench/ages/age6.gd")
const BIEN := "bien"

var village                            # village.gd
var grande := 0.0                      # s de Grande commande qui restent
var garde: int = Age5.RESERVE          # de chaque matière, ce que les fabriques vous laissent
var faits := [0]                       # biens sortis des fabriques, un nombre par jour ; aujourd'hui en dernier
var tissus := [0]                      # tissus faits, de la même façon
var _biens := 0.0                      # part de bien déjà due à la réserve
var _pieces := 0.0                     # part de pièce déjà due à la caisse
var _midi := 0.0                       # s passées de ce jour


func avancer(dt: float) -> void:
	_midi += dt
	while _midi >= Age.JOUR:
		_midi -= Age.JOUR
		for x in [[faits, 2], [tissus, Age6.TISSUS_J + 1]]:
			x[0].append(0)
			if x[0].size() > x[1]:
				x[0].pop_front()
	if grande > 0.0:
		grande = maxf(0.0, grande - dt)
		if grande == 0.0:
			village._dire("grande_finie")


## La Manufacture royale, si une route y mène.
func monument() -> Dictionary:
	for b in village.actifs(Age5.ZONES.industrielle.monument):
		if village.grand(b):
			return b
	return {}


## Tissus faits chaque jour, au moins, ces derniers jours ; celui-ci ne compte pas encore.
func tissus_par_jour() -> int:
	return tissus.slice(0, Age6.TISSUS_J).min() if tissus.size() > Age6.TISSUS_J else 0


## Ce que la Grande commande change à tout ce qui se fabrique.
func elan() -> float:
	return Age5.GRANDE if grande > 0.0 else 1.0


# --- Les fabriques ---------------------------------------------------------------------------------------------

## Ce qui manque à cette fabrique ; vide si elle peut travailler. Elle ne touche pas à ce que vous gardez pour vous.
func manque() -> String:
	var m: Dictionary = village.matieres("fabrique")
	for r in m:
		if village.gens.stock[r] - m[r] < garde:
			return village.du(r)
	return ""


## Un bien de plus. La fabrique vous paie ses matières au prix normal, met votre part dans la réserve et vend le reste ;
## quand la réserve est pleine, et dès l'Âge VI, votre part est vendue avec, et payée.
func fabriquer(b: Dictionary) -> bool:
	if manque() != "":
		return false
	var stock: Dictionary = village.gens.stock
	var cout := 0.0
	var m: Dictionary = village.matieres("fabrique")
	for r in m:
		stock[r] -= m[r]
		cout += m[r] * Age3.VALEUR / Age3.LOT
	var prix := Age4.valeur(BIEN) / Age4.LOT_BIENS
	var part: float = village.zones.part / 100.0
	_biens += part
	var pour_vous := int(_biens)
	_biens -= pour_vous
	var range_ := clampi(village.garde(BIEN) - int(stock[BIEN]), 0, pour_vous) if village.zones.en_nature() else 0   # dès l'Âge VI, tout est vendu
	stock[BIEN] += range_
	_pieces += cout + (pour_vous - range_) * prix
	village.commerce.encaisser(int(_pieces))
	_pieces -= int(_pieces)
	var p = village.gens.personne(b.habitant)
	if p != null:
		p.gagne += prix * (1.0 - part) - cout
	faits[-1] += 1
	return true


## Biens que tant de personnes au travail feraient en une journée entière.
func par_jour(b: Dictionary, nb: int) -> float:
	return nb * village.rendement(b) * Age.JOUR / village.Age2.FABRIQUER_S


# --- La Grande commande ------------------------------------------------------------------------------------------

func ouvrir() -> void:
	grande = Age5.GRANDE_J * Age.JOUR


# --- Sauvegarde --------------------------------------------------------------------------------------------------

func ecrire() -> Dictionary:
	return {"grande": grande, "garde": garde, "faits": faits.duplicate(), "tissus": tissus.duplicate(), "biens": _biens, "pieces": _pieces, "midi": _midi}


## Absent d'une partie d'avant la version 19.
func lire(d: Dictionary) -> void:
	grande = float(d.get("grande", 0.0))
	garde = int(d.get("garde", Age5.RESERVE))
	faits = d.get("faits", [0]).map(func(x): return int(x))
	tissus = d.get("tissus", [0]).map(func(x): return int(x))   # absents avant la version 21
	_biens = float(d.get("biens", 0.0))
	_pieces = float(d.get("pieces", 0.0))
	_midi = float(d.get("midi", 0.0))
