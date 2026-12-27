extends Node3D
## Ce que la foire dresse autour de la Grande Halle, tant qu'elle dure : des étals le long de ses côtés et, s'il y a
## la place, un mât à fanions. Rien de tout cela n'arrête personne : c'est un dessin, les règles sont dans commerce.gd.

const ETALS := ["age_04/AGE04_ETAL", "age_04/AGE04_ETAL_B", "age_04/AGE04_ETAL_C"]
const MAT := "age_04/AGE04_MAT_FOIRE"
const ECART := 2.2                     # m du mur au milieu d'un étal
const PAS := 4.2                       # entre deux étals
const MAT_R := 4.4                     # terrain que prend le mât

var dessin                             # dessin.gd
var camp
var _halle := 0                        # celle qui est décorée ; 0 : pas de foire
var _pris := {}                        # terrain des bâtiments voisins, champs compris


func preparer(d) -> void:
	dessin = d
	camp = d.camp
	name = "Foire"


## Les modèles, lus d'avance avec ceux de l'Âge IV.
static func modeles() -> Array:
	return ETALS + [MAT]


## À chaque image.
func montrer() -> void:
	var l: Array = camp.village.finis("halle") if camp.village.commerce.foire > 0.0 else []
	var n: int = l[0].n if not l.is_empty() else 0
	if n == _halle:
		return
	_halle = n
	for x in get_children():
		x.queue_free()
	if n > 0:
		_dresser(l[0])


func _dresser(b: Dictionary) -> void:
	var demi: float = camp.village.infos(b).demi
	_pris = camp.village.routes.voisinage(b)
	var k := 0
	for cote in 4:
		var dehors := Vector2.from_angle(PI * 0.5 - b.tour + cote * PI * 0.5)   # d'abord la rue
		var long := dehors.orthogonal()
		for i in [-1, 0, 1]:
			var p: Vector2 = Vector2(b.pos) + dehors * (demi + ECART) + long * PAS * i
			if (cote > 0 or i != 0) and _vide(p, 1.5):   # le passage reste ouvert devant la porte
				_poser(ETALS[k % ETALS.size()], p, atan2(dehors.x, dehors.y))
				k += 1
	for r: float in [demi + 6.5, demi + 10.5]:
		for i in 12:
			@warning_ignore("integer_division")
			var a: float = PI * 0.5 - b.tour + (i + 1) / 2 * (1 if i % 2 == 0 else -1) * TAU / 12.0   # de la rue vers l'arrière
			var p := Vector2(b.pos) + Vector2.from_angle(a) * r
			if _vide(p, MAT_R):
				_poser(MAT, p, b.tour)
				return


## Ni bâtiment, ni champ, ni arbre, ni eau, ni route, à moins de r m.
func _vide(p: Vector2, r: float) -> bool:
	var c: Vector2i = camp.monde.maille(p)
	var n := ceili(r / 2.0)
	for x in range(-n, n + 1):
		for y in range(-n, n + 1):
			var d := c + Vector2i(x, y)
			if camp.monde.centre(d).distance_to(p) <= r + 0.8 and (not camp.monde.libre(d) or _pris.has(d) or camp.village.routes.mailles.has(d)):
				return false
	return true


func _poser(modele: String, p: Vector2, tour: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = dessin._maille(modele)
	m.position = Vector3(p.x, camp.hauteur(p), p.y)
	m.rotation.y = tour
	add_child(m)
