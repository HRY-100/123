class_name Carte
extends RefCounted
## Une carte de la planète : CELLULES × CELLULES cellules.
## Les hauteurs sont stockées aux points de grille ((CELLULES+1)² points) : le dernier point
## d'une carte est le premier de sa voisine, à la même position globale, d'où un raccord exact.

const N := Planete.CELLULES

var planete: Planete
var coord := Vector2i.ZERO
var hauteurs := PackedFloat32Array()   ## (N+1)², normalisées
var terrains := PackedByteArray()      ## N², valeurs Planete.Terrain


func _init(p: Planete, c: Vector2i) -> void:
	planete = p
	coord = c
	_generer()


func origine_globale() -> Vector2i:
	return Vector2i(coord.x * N, coord.y * N)


func _generer() -> void:
	hauteurs.resize((N + 1) * (N + 1))
	var o := origine_globale()
	for y in N + 1:
		for x in N + 1:
			hauteurs[y * (N + 1) + x] = planete.hauteur(o.x + x, o.y + y)
	terrains.resize(N * N)
	for y in N:
		for x in N:
			var h := (hauteur_point(x, y) + hauteur_point(x + 1, y) + hauteur_point(x, y + 1) + hauteur_point(x + 1, y + 1)) * 0.25
			var ll := Planete.cellule_vers_lonlat(o.x + x + 0.5, o.y + y + 0.5)
			terrains[y * N + x] = planete.terrain_lonlat(ll, h)


func hauteur_point(x: int, y: int) -> float:
	return hauteurs[clampi(y, 0, N) * (N + 1) + clampi(x, 0, N)]


func terrain(x: int, y: int) -> int:
	return terrains[clampi(y, 0, N - 1) * N + clampi(x, 0, N - 1)]


func fertilite(x: int, y: int) -> float:
	return Planete.FERTILITE[terrain(x, y)]


## Hauteur en mètres dans la vue de près (l'eau est ramenée au niveau 0).
static func metres(h: float) -> float:
	return maxf(h, 0.0) * Planete.HAUTEUR_MAX


## Hauteur en mètres à une position locale en cellules (interpolation bilinéaire).
func metres_local(lx: float, ly: float) -> float:
	var x0 := clampi(int(floor(lx)), 0, N - 1)
	var y0 := clampi(int(floor(ly)), 0, N - 1)
	var fx := clampf(lx - x0, 0.0, 1.0)
	var fy := clampf(ly - y0, 0.0, 1.0)
	var a := lerpf(metres(hauteur_point(x0, y0)), metres(hauteur_point(x0 + 1, y0)), fx)
	var b := lerpf(metres(hauteur_point(x0, y0 + 1)), metres(hauteur_point(x0 + 1, y0 + 1)), fx)
	return lerpf(a, b, fy)


## Nombre de cellules de chaque terrain.
func comptage_terrains() -> PackedInt32Array:
	var c := PackedInt32Array()
	c.resize(Planete.NOMS_TERRAIN.size())
	for t in terrains:
		c[t] += 1
	return c


func part_terre() -> float:
	return 1.0 - float(comptage_terrains()[Planete.Terrain.EAU]) / (N * N)
