class_name Route
extends RefCounted
## Route entre deux villes, de la même carte ou de deux cartes voisines.
## Le tracé est calculé sur les cellules globales (A*) en évitant l'eau et la neige,
## et en préférant les plaines aux collines et aux montagnes. Chaque fois que le tracé
## change de carte, un point de passage est noté : c'est là que la route sort d'une carte
## et entre dans la voisine, au même endroit du monde.

const CAPACITE_BASE := 60.0   ## nourriture transportable par mois sur une route courte

var a: Ville
var b: Ville
var chemin: Array[Vector2i] = []      ## cellules globales, de a vers b (longitude repliée)
var passages: Array[Dictionary] = []  ## {de: Vector2i carte, vers: Vector2i carte, avant: Vector2i, apres: Vector2i}
var coupee := false
var transporte_dernier_mois := 0.0


func longueur() -> int:
	return chemin.size()


func capacite() -> float:
	return CAPACITE_BASE / (1.0 + longueur() / 120.0)


func relie(v: Ville) -> bool:
	return v == a or v == b


func autre(v: Ville) -> Ville:
	return b if v == a else a


## Calcule le tracé ; rend null si aucune route n'est possible (mer, cartes non voisines…).
static func tracer(planete: Planete, va: Ville, vb: Ville) -> Route:
	var W := Planete.largeur_globale()
	# Coordonnées « dépliées » : b est placée du côté le plus proche de a en longitude.
	var pa := va.cellule
	var pb := vb.cellule
	if pb.x - pa.x > W / 2:
		pb.x -= W
	elif pa.x - pb.x > W / 2:
		pb.x += W
	var ca := Vector2i(int(floor(float(pa.x) / Planete.CELLULES)), pa.y / Planete.CELLULES)
	var cb := Vector2i(int(floor(float(pb.x) / Planete.CELLULES)), pb.y / Planete.CELLULES)
	if absi(ca.x - cb.x) > 1 or absi(ca.y - cb.y) > 1:
		return null
	var x0 := mini(ca.x, cb.x) * Planete.CELLULES
	var y0 := mini(ca.y, cb.y) * Planete.CELLULES
	var x1 := (maxi(ca.x, cb.x) + 1) * Planete.CELLULES
	var y1 := (maxi(ca.y, cb.y) + 1) * Planete.CELLULES

	var grille := AStarGrid2D.new()
	grille.region = Rect2i(x0, y0, x1 - x0, y1 - y0)
	grille.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grille.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grille.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grille.update()
	for cy in range(mini(ca.y, cb.y), maxi(ca.y, cb.y) + 1):
		for cx in range(mini(ca.x, cb.x), maxi(ca.x, cb.x) + 1):
			var carte := planete.carte(Vector2i(Planete.replier_colonne(cx), cy))
			var ox := cx * Planete.CELLULES
			var oy := cy * Planete.CELLULES
			for y in Planete.CELLULES:
				for x in Planete.CELLULES:
					var cout: float = Planete.COUT_ROUTE[carte.terrain(x, y)]
					var p := Vector2i(ox + x, oy + y)
					if cout <= 0.0:
						grille.set_point_solid(p, true)
					else:
						grille.set_point_weight_scale(p, cout)
	grille.set_point_solid(pa, false)
	grille.set_point_solid(pb, false)
	var pts := grille.get_id_path(pa, pb)
	if pts.is_empty():
		return null

	var r := Route.new()
	r.a = va
	r.b = vb
	var prec := Vector2i(-1, -1)
	for p in pts:
		var g := Vector2i(posmod(p.x, W), p.y)
		if prec.x >= 0:
			var c_prec := Planete.carte_de_cellule(prec.x, prec.y)
			var c_ici := Planete.carte_de_cellule(g.x, g.y)
			if c_prec != c_ici:
				r.passages.append({"de": c_prec, "vers": c_ici, "avant": prec, "apres": g})
		r.chemin.append(g)
		prec = g
	return r
