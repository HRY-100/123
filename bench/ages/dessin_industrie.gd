extends Node3D
## La fumée des fabriques, puis des machines de l'Âge VI : au-dessus de leurs cheminées, tant qu'elles tournent. Rien que
## du dessin : les règles sont dans industrie.gd et vapeur.gd.

## Bouts de cheminée de chaque modèle, dans son repère.
const CHEMINEES := {"age_05/AGE05_FABRIQUE": [Vector3(3.9, 12.1, 0.4)], "age_05/AGE05_FABRIQUE_B": [Vector3(3.75, 12.25, 0.4), Vector3(2.15, 11.75, 0.2)],
	"age_06/AGE06_FABRIQUE": [Vector3(4.05, 13.5, -2.39)], "age_06/AGE06_FABRIQUE_B": [Vector3(3.95, 14.3, -2.44), Vector3(2.0, 11.7, -2.44)],
	"age_06/AGE06_MINE": [Vector3(-6.05, 13.4, 1.23)], "age_06/AGE06_CENTRALE": [Vector3(-5.3, 17.4, -5.55), Vector3(-1.2, 17.4, -5.55)], "age_06/AGE06_USINE_MECANIQUE": [Vector3(-6.15, 12.6, -2.87)],
	"age_06/AGE06_MANUFACTURE_ARMES": [Vector3(-5.9, 12.5, -3.75), Vector3(-2.9, 10.9, -3.65)],
	"age_06/AGE06_USINE_SIDERURGIQUE": [Vector3(4.25, 16.8, -0.05)], "age_06/AGE06_PUITS": [Vector3(4.25, 8.0, 2.55)],
	"age_06/AGE06_DECHARGE": [Vector3(5.6, 12.6, -5.2)], "age_07/AGE07_FABRIQUE": [Vector3(-3.7, 13.8, -3.4)], "age_07/AGE07_FABRIQUE_B": [Vector3(3.6, 13.0, -3.5)]}
const TYPES := ["fabrique", "mine", "centrale", "usine_mecanique", "echoppe", "puits", "manufacture_armes", "decharge"]
const TEINTES := [Color(0.1, 0.09, 0.09, 0.6), Color(0.12, 0.11, 0.11, 0.85), Color(0.22, 0.21, 0.21, 0.5), Color(0.34, 0.33, 0.33, 0.0)]
const PAS := 0.5                       # s entre deux coups d'œil
const LOIN := 260.0                    # m de la vue : au-delà, on ne la verrait pas

var dessin                             # dessin.gd
var camp
var _fumees := {}                      # n° de fabrique → ses fumées
var _t := 0.0


func preparer(d) -> void:
	dessin = d
	camp = d.camp
	name = "Industrie"


## À chaque image.
func montrer(dt: float) -> void:
	_t -= dt
	if _t > 0.0:
		return
	_t = PAS
	var l := {}
	var cam: Camera3D = get_viewport().get_camera_3d()
	for b in TYPES.reduce(func(t, x): return t + camp.village.actifs(x), []):
		if _tourne(b) and (cam == null or cam.global_position.distance_to(Vector3(b.pos.x, camp.hauteur(b.pos), b.pos.y)) < LOIN):
			l[b.n] = b
	for n in _fumees.keys():
		for g in _fumees[n]:
			g.emitting = l.has(n)        # la dernière bouffée finit de monter
		if not camp.village.batiments.has(n):
			for g in _fumees[n]:
				g.queue_free()
			_fumees.erase(n)
	for n in l:
		if not _fumees.has(n):
			_fumees[n] = _allumer(l[n])


## Quelqu'un y travaille, et il y a de quoi ; ou les machines ont leur charbon.
func _tourne(b: Dictionary) -> bool:
	match b.type:
		"centrale": return camp.village.vapeur.courant
		"decharge": return b.get("recu", 0.0) > 0.0   # son four, dès la première tournée
		"usine_mecanique": return camp.village.vapeur.chauffe
		"manufacture_armes": return camp.village.vapeur.chauffe and camp.village.age > 5   # le marteau-pilon
		"echoppe": return camp.village.vapeur.chauffe and camp.village.vapeur.haut_fourneau(b) and camp.gens.occupes(b.n, "fabriquer") > 0
		"mine", "puits": return camp.gens.occupes(b.n, "fabriquer") > 0
	return camp.village.industrie.manque() == "" and camp.gens.occupes(b.n, "fabriquer") > 0


func _allumer(b: Dictionary) -> Array:
	var ou := Transform3D(Basis(Vector3.UP, b.tour), Vector3(b.pos.x, camp.hauteur(b.pos), b.pos.y))
	return CHEMINEES[dessin._modele(camp.village.infos(b), b)].map(func(c: Vector3) -> GPUParticles3D:
		var g: GPUParticles3D = dessin._particules(24, 5.0, 1.3, 1.5, TEINTES, false)
		var m: StandardMaterial3D = (g.draw_pass_1 as QuadMesh).material
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA   # au ras de la vue, elle voilerait tout
		m.distance_fade_min_distance = 6.0
		m.distance_fade_max_distance = 22.0
		(g.process_material as ParticleProcessMaterial).emission_sphere_radius = 0.2
		g.position = ou * c
		g.visibility_aabb = AABB(Vector3(-6, -1, -6), Vector3(12, 14, 12))
		add_child(g)
		return g)
