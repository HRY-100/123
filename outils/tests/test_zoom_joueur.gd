extends SceneTree
## Le joueur conduit tout le zoom : de l'orbite à la rue et de la rue à l'orbite, seulement avec
## de vrais crans de molette envoyés à la fenêtre. Quand il s'arrête, la caméra s'arrête.
## Lancer : godot --headless --path . -s res://outils/tests/test_zoom_joueur.gd

const Gen := preload("res://bench/planete/planete_gen.gd")
const Registre := preload("res://bench/planete/planete_registre.gd")
const GRAINE := 7171
const NIV := 6

var ok := 0
var ko := 0
var A := Vector3i(-1, -1, -1)
var sens := 0            # +1 : molette vers l'avant, −1 : vers l'arrière, 0 : rien
var part := 1.0          # part de cran par évènement (pavé tactile)
var _der := 0
var suite: Array = []    # [ms, hauteur, scène, sens] à chaque image


func check(nom: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", nom, detail])


func attendre(f: Callable, ms := 30000) -> bool:
	var fin := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < fin:
		if f.call():
			return true
		await process_frame
	return false


func pause(ms: int) -> void:
	await attendre(func(): return false, ms)


func _planete():
	var d = root.get_node_or_null("Descente")
	if d and is_instance_valid(d.planete):
		return d.planete
	return current_scene if current_scene and current_scene.get("gen") != null else null


func _ville():
	var c = current_scene
	return c if c and c.get("_booted") == true and not c._fond else null


## Hauteur de la caméra que le joueur voit.
func hauteur() -> float:
	var g = _ville()
	if g:
		return g._dist_cam
	var p = _planete()
	return p._recul if p else 0.0


func _process(_dt: float) -> bool:
	var t := Time.get_ticks_msec()
	if root.size != Vector2i(1280, 720):   # la partie change la fenêtre : le milieu doit rester hors de sa barre d'outils
		root.size = Vector2i(1280, 720)
	if sens != 0 and t - _der >= 70:
		_der = t
		for appui in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_WHEEL_UP if sens > 0 else MOUSE_BUTTON_WHEEL_DOWN
			e.pressed = appui
			e.factor = part
			e.position = Vector2(root.size) * 0.5
			e.global_position = e.position
			Input.parse_input_event(e)
	if suite.size() < 200000:
		suite.append([t, hauteur(), 1 if _ville() else 0, sens])
	return false


## Plus grand recul en arrière de la hauteur dans le sens demandé (0 : jamais).
func _contresens(s: int) -> float:
	var pire := 0.0
	for i in range(1, suite.size()):
		if suite[i][1] > 0.0 and suite[i - 1][1] > 0.0:
			var q: float = log(suite[i][1] / suite[i - 1][1]) * s
			pire = maxf(pire, q)
	return pire


func _initialize() -> void:
	load("res://bench/planete/planete_registre.gd").racine = "user://planetes_tests/"
	DirAccess.make_dir_recursive_absolute(Registre.dossier(GRAINE, NIV))
	for f in DirAccess.get_files_at(Registre.dossier(GRAINE, NIV)):
		DirAccess.remove_absolute(Registre.dossier(GRAINE, NIV).path_join(f))
	root.size = Vector2i(1280, 720)
	var gen = Gen.new(GRAINE, NIV)
	for k in 600:
		var c: Vector3i = gen.carre_de(Vector3(cos(k * 0.29), 0.2 + 0.4 * sin(k * 0.13), sin(k * 0.29)).normalized())
		if gen.resume_carre(c.x, c.y, c.z).terre > 55.0:
			A = c
			break
	load("res://bench/planete/planete_lien.gd").demande = {"action": "planete", "graine": GRAINE, "niveau": NIV, "face": A.x, "x": A.y, "y": A.z}
	change_scene_to_file("res://bench/planete/planete.tscn")
	_suite()


func _suite() -> void:
	await attendre(func(): return _planete() != null and _planete()._choix == A)
	var p = _planete()
	p._choisir_taille(64)
	p.fonder()
	# --- Orbite → rue. Le joueur descend tout de suite, sans attendre que la ville soit prête.
	suite = []
	sens = 1
	check("orbite → ville : à la molette seule", await attendre(func(): return _ville() != null and hauteur() < 600.0))
	sens = 0
	var g = _ville()
	var t_v := 0
	for x in suite:
		if x[2] == 1:
			t_v = x[0]
			break
	print("  de %.0f m à la ville en %.1f s, à %.0f m" % [suite[0][1], (t_v - suite[0][0]) / 1000.0, hauteur()])
	check("orbite → ville : la caméra ne remonte jamais", _contresens(1) < 0.001, "%.4f" % _contresens(1))
	await pause(800)
	var h := hauteur()
	await pause(1500)
	check("molette arrêtée en ville : la caméra est arrêtée", absf(hauteur() / h - 1.0) < 0.001, "%.1f m" % hauteur())
	sens = 1
	check("jusqu'à la rue", await attendre(func(): return hauteur() < 30.0))
	sens = 0
	check("la ville vit", g._sim_speed > 0.0 and g._ui_layer.visible and root.get_node_or_null("Descente") == null)
	await attendre(func(): return not Registre.ville(Registre.lire(GRAINE, NIV), A.x, A.y, A.z).is_empty())
	# --- Rue → orbite, sans jamais lâcher la molette.
	await pause(1000)   # le dernier zoom avant est fini
	suite = []
	sens = -1
	check("ville → orbite : à la molette seule", await attendre(func(): return _ville() == null and _planete() != null and hauteur() > 60000.0))
	sens = 0
	p = _planete()
	var attente := 0
	for i in range(1, suite.size()):   # temps passé sans monter, molette en marche
		if absf(suite[i][1] / maxf(suite[i - 1][1], 0.1) - 1.0) < 0.00002:
			attente += suite[i][0] - suite[i - 1][0]
	print("  de %.0f m à %.0f m en %.1f s, dont %.1f s d'attente" % [suite[0][1], hauteur(), (suite[-1][0] - suite[0][0]) / 1000.0, attente / 1000.0])
	check("ville → orbite : la caméra ne redescend jamais", _contresens(-1) < 0.001, "%.4f" % _contresens(-1))
	await pause(800)
	h = hauteur()
	await pause(1500)
	check("molette arrêtée en orbite : la caméra est arrêtée", absf(hauteur() / h - 1.0) < 0.001 and p._panneau.visible, "%.0f m" % hauteur())
	# --- Retour en ville sans bouton, au pavé tactile (quarts de cran) ; pause juste au-dessus.
	part = 0.25
	suite = []
	sens = 1
	await attendre(func(): return hauteur() < 5000.0)
	sens = 0
	await pause(5000)
	check("pause en chemin : la ville se prépare, la planète reste", _ville() == null and p.descente != null and hauteur() > 3000.0, "%.0f m" % hauteur())
	sens = 1
	check("pavé tactile : on entre dans la ville", await attendre(func(): return _ville() != null and hauteur() < 900.0))
	sens = 0
	check("pavé tactile : la caméra ne remonte jamais", _contresens(1) < 0.001, "%.4f" % _contresens(1))
	print("TEST ZOOM JOUEUR : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)
