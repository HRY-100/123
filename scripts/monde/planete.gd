class_name Planete
extends RefCounted
## Planète fictive générée à partir d'une graine, découpée en COLONNES × LIGNES cartes.
##
## Repères :
## - cellule globale (gx, gy) : gx de 0 à COLONNES*CELLULES (fait le tour de la planète,
##   repli en longitude), gy de 0 à LIGNES*CELLULES (du nord au sud) ;
## - carte (i, j) : couvre les cellules globales [i*CELLULES, (i+1)*CELLULES[ × [j*CELLULES, …[ ;
## - longitude / latitude en degrés : les cartes couvrent les latitudes LAT_MAX à -LAT_MAX
##   (les calottes polaires ne sont pas jouables).
##
## Le relief vient d'un bruit 3D échantillonné sur la sphère : deux cartes voisines lisent la
## même fonction sur leur bord commun, leurs bords se raccordent donc exactement.
## Lot R1 : projection longitude/latitude simple ; le découpage en cube-sphère viendra au lot R6.

const COLONNES := 8
const LIGNES := 4
const CELLULES := 128          ## cellules par côté de carte
const TAILLE_CASE := 10.0      ## mètres par cellule dans la vue de près
const LAT_MAX := 72.0
const HAUTEUR_MAX := 160.0     ## mètres pour une hauteur normalisée de 1

enum Terrain { EAU, PLAGE, PLAINE, FORET, COLLINE, MONTAGNE, NEIGE }
const NOMS_TERRAIN := ["eau", "plage", "plaine", "forêt", "colline", "montagne", "neige"]
const COULEURS_TERRAIN := [
	Color(0.16, 0.36, 0.62), Color(0.84, 0.79, 0.58), Color(0.45, 0.62, 0.28),
	Color(0.20, 0.42, 0.18), Color(0.55, 0.52, 0.33), Color(0.47, 0.43, 0.40), Color(0.93, 0.94, 0.96),
]
## Coût de passage d'une route (0 = infranchissable).
const COUT_ROUTE := [0.0, 1.5, 1.0, 1.8, 2.5, 6.0, 0.0]
## Rendement agricole de la cellule (nourriture par mois de jeu).
const FERTILITE := [0.0, 0.1, 1.0, 0.35, 0.45, 0.0, 0.0]

var graine := 0
var _relief := FastNoiseLite.new()
var _continents := FastNoiseLite.new()
var _humidite := FastNoiseLite.new()
var _cartes := {}   # Vector2i → Carte


func _init(p_graine := 1) -> void:
	graine = p_graine
	_continents.seed = graine
	_continents.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_continents.frequency = 1.1
	_continents.fractal_octaves = 3
	_relief.seed = graine + 101
	_relief.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_relief.frequency = 5.0
	_relief.fractal_octaves = 5
	_humidite.seed = graine + 202
	_humidite.frequency = 3.0
	_humidite.fractal_octaves = 3


static func largeur_globale() -> int:
	return COLONNES * CELLULES


static func hauteur_globale_max() -> int:
	return LIGNES * CELLULES


## Cellule globale (coordonnées réelles, points de grille compris) → (longitude, latitude).
static func cellule_vers_lonlat(gx: float, gy: float) -> Vector2:
	var lon := fposmod(gx / largeur_globale(), 1.0) * 360.0 - 180.0
	var lat := LAT_MAX - (gy / hauteur_globale_max()) * 2.0 * LAT_MAX
	return Vector2(lon, lat)


static func lonlat_vers_cellule(lonlat: Vector2) -> Vector2:
	var gx := fposmod((lonlat.x + 180.0) / 360.0, 1.0) * largeur_globale()
	var gy := (LAT_MAX - lonlat.y) / (2.0 * LAT_MAX) * hauteur_globale_max()
	return Vector2(gx, gy)


## Carte qui contient la cellule globale (repli en longitude, bornée en latitude).
static func carte_de_cellule(gx: float, gy: float) -> Vector2i:
	var i := posmod(int(floor(gx / CELLULES)), COLONNES)
	var j := clampi(int(floor(gy / CELLULES)), 0, LIGNES - 1)
	return Vector2i(i, j)


static func replier_colonne(i: int) -> int:
	return posmod(i, COLONNES)


## Les cartes voisines (8 au plus) ; en longitude la planète fait le tour.
static func voisines(c: Vector2i) -> Array:
	var res := []
	for dj in [-1, 0, 1]:
		for di in [-1, 0, 1]:
			if di == 0 and dj == 0:
				continue
			var j: int = c.y + dj
			if j < 0 or j >= LIGNES:
				continue
			res.append(Vector2i(replier_colonne(c.x + di), j))
	return res


static func point_sphere(lonlat: Vector2) -> Vector3:
	var lo := deg_to_rad(lonlat.x)
	var la := deg_to_rad(lonlat.y)
	return Vector3(cos(la) * sin(lo), sin(la), cos(la) * cos(lo))


## Hauteur normalisée (-1 = fond marin, 0 = rivage, 1 = plus haut sommet) à une longitude/latitude.
func hauteur_lonlat(lonlat: Vector2) -> float:
	var p := point_sphere(lonlat)
	var c := _continents.get_noise_3dv(p)          # forme des continents
	var r := _relief.get_noise_3dv(p)              # relief de détail
	var h := c * 1.25 + r * 0.45 - 0.02
	if h > 0.0:
		h = pow(h, 1.5) * 1.5                    # côtes douces, montagnes marquées
	return clampf(h, -1.0, 1.0)


func hauteur(gx: float, gy: float) -> float:
	return hauteur_lonlat(cellule_vers_lonlat(gx, gy))


func humidite_lonlat(lonlat: Vector2) -> float:
	return _humidite.get_noise_3dv(point_sphere(lonlat) * 1.7)


func terrain_lonlat(lonlat: Vector2, h: float) -> int:
	if h < 0.0:
		return Terrain.EAU
	if h > 0.85 or (absf(lonlat.y) > 64.0 and h > 0.3):
		return Terrain.NEIGE
	if h > 0.6:
		return Terrain.MONTAGNE
	if h < 0.012:
		return Terrain.PLAGE
	if h > 0.36:
		return Terrain.COLLINE
	return Terrain.FORET if humidite_lonlat(lonlat) > 0.12 else Terrain.PLAINE


func carte(c: Vector2i) -> Carte:
	var cle := Vector2i(replier_colonne(c.x), clampi(c.y, 0, LIGNES - 1))
	if not _cartes.has(cle):
		_cartes[cle] = Carte.new(self, cle)
	return _cartes[cle]


func carte_generee(c: Vector2i) -> bool:
	return _cartes.has(c)


## Image longitude/latitude de toute la planète pour la vue de loin (pôles compris).
func image_planete(largeur := 1024) -> Image:
	var hauteur_img := largeur / 2
	var img := Image.create(largeur, hauteur_img, false, Image.FORMAT_RGB8)
	for y in hauteur_img:
		var lat := 90.0 - (y + 0.5) / hauteur_img * 180.0
		for x in largeur:
			var ll := Vector2((x + 0.5) / largeur * 360.0 - 180.0, lat)
			var h := hauteur_lonlat(ll)
			var t := terrain_lonlat(ll, h)
			if absf(lat) > LAT_MAX + 6.0 and h > -0.3:
				t = Terrain.NEIGE
			var col: Color = COULEURS_TERRAIN[t]
			if t == Terrain.EAU:
				col = col.darkened(clampf(-h * 0.6, 0.0, 0.5))
			img.set_pixel(x, y, col)
	return img
