class_name SimulationMonde
extends RefCounted
## Simulation des villes de la planète, à deux vitesses :
## - les villes de la carte affichée sont simulées en détail, chaque mois, champ par champ ;
## - les autres sont simulées en résumé : elles rattrapent tous les 12 mois (ou dès qu'on
##   les affiche) en un seul calcul à saison moyenne.
## Les routes transportent la nourriture chaque mois, de la ville la mieux pourvue
## (réserve par habitant) vers l'autre, dans la limite de leur capacité.
## Un mois de jeu dure 5 secondes à vitesse 1 (1 an = 1 minute).

const SECONDES_PAR_MOIS := 5.0
const NOMS := ["Aube", "Brumes", "Cendre", "Dolmen", "Écume", "Faîte", "Givre", "Houle"]

var planete: Planete
var villes: Array[Ville] = []
var routes: Array[Route] = []
var mois := 0
var carte_affichee := Vector2i(-1, -1)
var mode_resume_force := false   ## tests : tout simuler en résumé


func _init(p: Planete) -> void:
	planete = p


func annee() -> int:
	return mois / 12


func mois_de_l_annee() -> int:
	return mois % 12


func ajouter_ville(nom: String, cellule: Vector2i, population := 100.0, stock := 200.0) -> Ville:
	var v := Ville.new(villes.size() + 1, nom, cellule, planete)
	v.population = population
	v.stock = stock
	v.mois_maj = mois
	v.detaillee = (not mode_resume_force) and v.carte == carte_affichee
	villes.append(v)
	return v


func relier(a: Ville, b: Ville) -> Route:
	var r := Route.tracer(planete, a, b)
	if r != null:
		routes.append(r)
	return r


func villes_de_carte(c: Vector2i) -> Array[Ville]:
	var l: Array[Ville] = []
	for v in villes:
		if v.carte == c:
			l.append(v)
	return l


## Change la carte simulée en détail. Les villes qui passent en détail rattrapent d'abord
## les mois résumés en retard.
func definir_carte_affichee(c: Vector2i) -> void:
	carte_affichee = c
	for v in villes:
		var det := (not mode_resume_force) and v.carte == c
		if det and not v.detaillee:
			v.rattraper(mois)
		v.detaillee = det


func avancer_mois() -> void:
	for v in villes:
		if v.detaillee:
			v.mois_detaille(mois)
	mois += 1
	if mois % 12 == 0:
		for v in villes:
			if not v.detaillee:
				v.rattraper(mois)
	_transporter()


func _transporter() -> void:
	for r in routes:
		r.transporte_dernier_mois = 0.0
		if r.coupee:
			continue
		var riche := r.a if r.a.reserve_par_habitant() >= r.b.reserve_par_habitant() else r.b
		var pauvre := r.autre(riche)
		# quantité qui égalise les réserves par habitant, bornée par la capacité
		var total := riche.stock + pauvre.stock
		var cible := total * pauvre.population / (riche.population + pauvre.population)
		var q := clampf(cible - pauvre.stock, 0.0, minf(r.capacite(), riche.stock))
		riche.stock -= q
		pauvre.stock += q
		r.transporte_dernier_mois = q


func population_totale() -> float:
	var t := 0.0
	for v in villes:
		t += v.population
	return t


## Emplacement le plus fertile d'une carte (cellule globale), loin des bords et des villes.
func meilleur_emplacement(c: Vector2i, marge := 12, ecart := 30) -> Vector2i:
	var carte := planete.carte(c)
	var o := carte.origine_globale()
	var meilleur := Vector2i(-1, -1)
	var score_max := 0.0
	for y in range(marge, Planete.CELLULES - marge, 4):
		for x in range(marge, Planete.CELLULES - marge, 4):
			if carte.terrain(x, y) != Planete.Terrain.PLAINE:
				continue
			var g := Vector2i(o.x + x, o.y + y)
			var trop_pres := false
			for v in villes:
				if absi(v.cellule.x - g.x) + absi(v.cellule.y - g.y) < ecart:
					trop_pres = true
			if trop_pres:
				continue
			var s := 0.0
			for dy in range(-6, 7, 2):
				for dx in range(-6, 7, 2):
					s += carte.fertilite(x + dx, y + dy)
			if s > score_max:
				score_max = s
				meilleur = g
	return meilleur


## Départ du lot R1 : trois villes sur trois cartes voisines d'une même rangée, reliées par
## des routes. Cherche la première rangée de trois cartes où c'est possible.
static func creer_depart(p: Planete) -> SimulationMonde:
	for j in [1, 2, 0, 3]:
		for i in Planete.COLONNES:
			var sim := SimulationMonde.new(p)
			var cartes := [Vector2i(i, j), Vector2i(Planete.replier_colonne(i + 1), j), Vector2i(Planete.replier_colonne(i + 2), j)]
			var ok := true
			for c in cartes:
				var e := sim.meilleur_emplacement(c)
				if e.x < 0:
					ok = false
					break
				sim.ajouter_ville(NOMS[sim.villes.size()], e)
			if not ok:
				continue
			if sim.relier(sim.villes[0], sim.villes[1]) == null or sim.relier(sim.villes[1], sim.villes[2]) == null:
				continue
			sim.definir_carte_affichee(cartes[1])
			return sim
	return null
