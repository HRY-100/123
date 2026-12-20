class_name Ville
extends RefCounted
## Une ville (lot R1 : un camp, avec population, réserve de nourriture et champs).
## Les champs sont les cellules fertiles dans un rayon RAYON autour du centre,
## triées de la plus fertile à la moins fertile : les habitants travaillent d'abord les meilleures.

const RAYON := 6
const TRAVAILLEURS_PAR_CHAMP := 2.0
const PART_ACTIFS := 0.4
const CONSO_PAR_HABITANT := 0.1        ## nourriture par mois
const CROISSANCE_MOIS := 0.004         ## +0,4 % par mois quand la réserve suffit
const DECLIN_MOIS := 0.015             ## -1,5 % par mois en pénurie
const PERTE_MOIS := 0.02               ## part de la réserve qui se gâte chaque mois

var id := 0
var nom := ""
var cellule := Vector2i.ZERO           ## cellule globale du centre
var carte := Vector2i.ZERO
var population := 100.0
var stock := 200.0
var detaillee := false                 ## simulée en détail (carte affichée) ou en résumé
var mois_maj := 0                      ## dernier mois pris en compte (mode résumé)
var penurie := false
var champs_fertilite := PackedFloat32Array()   ## triés décroissants
var _cumul := PackedFloat32Array()             ## _cumul[k] = somme des k meilleurs champs


func _init(p_id: int, p_nom: String, p_cellule: Vector2i, planete: Planete) -> void:
	id = p_id
	nom = p_nom
	cellule = p_cellule
	carte = Planete.carte_de_cellule(cellule.x, cellule.y)
	_relever_champs(planete)


func _relever_champs(planete: Planete) -> void:
	var l := []
	for dy in range(-RAYON, RAYON + 1):
		for dx in range(-RAYON, RAYON + 1):
			if dx * dx + dy * dy > RAYON * RAYON:
				continue
			var gx := posmod(cellule.x + dx, Planete.largeur_globale())
			var gy := clampi(cellule.y + dy, 0, Planete.hauteur_globale_max() - 1)
			var c := planete.carte(Planete.carte_de_cellule(gx, gy))
			var f := c.fertilite(gx - c.origine_globale().x, gy - c.origine_globale().y)
			if f > 0.0:
				l.append(f)
	l.sort()
	l.reverse()
	champs_fertilite = PackedFloat32Array(l)
	_cumul.resize(l.size() + 1)
	_cumul[0] = 0.0
	for k in l.size():
		_cumul[k + 1] = _cumul[k] + l[k]


func fertilite_totale() -> float:
	return _cumul[_cumul.size() - 1]


## Champs travaillés avec la population actuelle.
func champs_travailles() -> float:
	return minf(population * PART_ACTIFS / TRAVAILLEURS_PAR_CHAMP, champs_fertilite.size())


## Production mensuelle moyenne (saison moyenne = 1), calcul résumé par la somme cumulée.
func production_mois_moyenne() -> float:
	var k := champs_travailles()
	var e := int(floor(k))
	var p := _cumul[e]
	if e < champs_fertilite.size():
		p += champs_fertilite[e] * (k - e)
	return p


## Facteur de saison (moyenne 1 sur l'année) : récoltes d'été, rien en hiver.
static func saison(mois: int) -> float:
	return 1.0 + 0.8 * sin((posmod(mois, 12) - 3) / 12.0 * TAU)


## Mode détaillé : un mois, champ par champ, avec la saison.
func mois_detaille(mois: int) -> void:
	var travailleurs := population * PART_ACTIFS
	var prod := 0.0
	var s := saison(mois)
	for f in champs_fertilite:
		if travailleurs <= 0.0:
			break
		var part := minf(1.0, travailleurs / TRAVAILLEURS_PAR_CHAMP)
		prod += f * part * s
		travailleurs -= TRAVAILLEURS_PAR_CHAMP
	_bilan(prod, population * CONSO_PAR_HABITANT, 1)
	mois_maj = mois + 1


## Mode résumé : rattrape tous les mois écoulés depuis mois_maj, en un seul calcul
## à saison moyenne (comme le rattrapage d'absence de CITÉ).
func rattraper(jusqu_au_mois: int) -> void:
	var k := jusqu_au_mois - mois_maj
	if k <= 0:
		return
	_bilan(production_mois_moyenne() * k, population * CONSO_PAR_HABITANT * k, k)
	mois_maj = jusqu_au_mois


func _bilan(prod: float, conso: float, mois: int) -> void:
	stock = stock * pow(1.0 - PERTE_MOIS, mois) + prod - conso
	if stock >= 0.0:
		penurie = false
		population *= pow(1.0 + CROISSANCE_MOIS, mois)
	else:
		penurie = true
		stock = 0.0
		population *= pow(1.0 - DECLIN_MOIS, mois)
	population = maxf(population, 1.0)


func reserve_par_habitant() -> float:
	return stock / maxf(population, 1.0)
