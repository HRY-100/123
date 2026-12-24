extends RefCounted
## Un ensemble de chiffres suivis jour après jour, et leur lecture : la série, l'état face à
## l'objectif, le changement en une semaine, l'écriture des nombres. Commun aux chiffres de la ville
## (chiffres.gd) et du camp (ages/chiffres_camp.gd), qui disent ce que chacun vaut.

const Kit := preload("res://bench/ui/kit.gd")

const STATUTS := ["Bon", "À surveiller", "Critique"]
const STATUT_IC := ["check", "demi", "alert"]

## chiffre : [thème, nom, format, seuils [bon, moyen] ou [], plus haut = mieux, objectif, explication, mots].
## Formats : n nombre, p %, e €, em €/mois, m minutes, s secondes, d mètres, pts points.
var fiches := {}


## Le jour en cours : le dernier de chaque série.
func aujourd_hui() -> int:
	return 0


func valeur(_id: String) -> float:
	return 0.0


## Une valeur par jour jusqu'à aujourd'hui, qui est toujours la dernière.
func serie(id: String) -> PackedFloat32Array:
	return PackedFloat32Array([valeur(id)])


## Ce qui a été construit : [[jour, quoi, nombre], …], et son nom.
func actes() -> Array:
	return []


func nom_acte(_quoi: Variant) -> String:
	return ""


## Valeur d'il y a « n » jours (la plus ancienne connue s'il y en a moins).
func avant(id: String, n: int) -> float:
	var v := serie(id)
	return v[maxi(0, v.size() - 1 - n)]


## 0 bon, 1 à surveiller, 2 critique ; -1 : ce chiffre n'a pas d'objectif. n : jours en arrière.
func statut(id: String, n := 0) -> int:
	var s: Array = fiches[id][3]
	if s.is_empty():
		return -1
	var v := valeur(id) if n == 0 else avant(id, n)
	if fiches[id][4]:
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
	var f: String = fiches[id][2]
	var duree := "%d jour%s" % [n, "s" if n > 1 else ""]
	if absf(d) < (0.5 if f == "p" or f == "pts" else clampf(absf(a) * 0.004, 0.5, 1000.0)):   # plafond : une grosse caisse ne cache pas une perte
		return [0.0, 0, "stable en " + duree]
	var sens := 0
	if not (fiches[id][3] as Array).is_empty():
		sens = 1 if (d > 0.0) == bool(fiches[id][4]) else -1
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


## Repère d'un axe en euros : assez de chiffres après la virgule pour que deux repères voisins diffèrent.
static func repere(v: float, pas: float) -> String:
	for x in [[1e6, "M"], [1e4, "k"]]:
		if absf(v) >= x[0]:
			var u: float = 1e6 if x[1] == "M" else 1e3
			return ("%.*f" % [clampi(ceili(-log(pas / u) / log(10.0) - 0.001), 0, 4), v / u]).replace(".", ",").replace("-", "−") + "\u00a0" + x[1]
	return nb(v)


## f : format d'une fiche ; « ec » : euros en abrégé ; « b » : bâtiments.
static func ecrire(f: String, v: float) -> String:
	match f:
		"p": return nb(v) + "\u00a0%"
		"e": return nb(v) + "\u00a0€"
		"ec": return court(v) + "\u00a0€"
		"em": return court(v) + "\u00a0€/mois"
		"m": return nb(v) + "\u00a0min"
		"s": return nb(v) + "\u00a0s"
		"d": return nb(v) + "\u00a0m"
		"b": return nb(v) + ("\u00a0bâtiment" if absf(v) < 1.5 else "\u00a0bâtiments")
		"pts": return nb(v) + ("\u00a0pt" if absf(v) < 1.5 else "\u00a0pts")
	return nb(v)


static func signe(f: String, v: float) -> String:
	return ("+" if roundi(v) > 0 else "") + ecrire(f, v)


func texte(id: String) -> String:
	return ecrire(fiches[id][2], valeur(id))


func jour_court(j: int) -> String:
	return "jour %d" % j


func jour_long(j: int) -> String:
	return "Jour %d" % j


static func _maj(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)
