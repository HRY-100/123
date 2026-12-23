extends SceneTree
## De la ville à la planète, au zoom du joueur (planete/remontee.gd) : même geste, aucun
## mouvement de caméra sans lui.
## Lancer : godot --headless --path . -s res://outils/tests/test_remontee.gd
## GRANDE=1 : ville de 900 bâtiments ; SOLAIRE=1 : sur la Terre ; ANCIENNE=1 : ville d'avant, carte en miroir ; IPS=60 : bride des images.

const Gen := preload("res://bench/planete/planete_gen.gd")
const Registre := preload("res://bench/planete/planete_registre.gd")
const Remontee := preload("res://bench/planete/remontee.gd")

var GRAINE := 2000000 if OS.get_environment("SOLAIRE") != "" else 6161
var NIV := 8 if OS.get_environment("SOLAIRE") != "" else 6

var ok := 0
var ko := 0
var g
var A := Vector3i(-1, -1, -1)
var der := 0
var suivi := false
var longues: Array = []
var pire := 0
var debut_ms := 0
var reculs: Array = []
var tours: Array = []   # degrés entre deux images
var q_der = null
var p            # planète
var r            # remontée
var vu := {}     # les deux caméras pendant le fondu


func check(nom: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", nom, detail])


func attendre(f: Callable, images := 2400) -> bool:
	for k in images:
		if f.call():
			return true
		await process_frame
	return false


func _process(_dt: float) -> bool:
	var n := Time.get_ticks_usec()
	if suivi:
		pire = maxi(pire, n - der)
		if n - der > 30000:
			var q = root.get_node_or_null("Remontee")
			longues.append("%d ms (%s)" % [(n - der) / 1000, "état %d" % q.etat if q else "planète"])
	der = n
	return false


func _mesure(nom: String, debut := true) -> void:
	if debut:
		longues = []
		pire = 0
		debut_ms = Time.get_ticks_msec()
		suivi = true
		return
	suivi = false
	print("  mesure %s : %.1f s ; plus longue image %d ms ; au-dessus de 30 ms : %s" % [nom, (Time.get_ticks_msec() - debut_ms) / 1000.0, pire / 1000, ", ".join(longues)])


func _initialize() -> void:
	load("res://bench/planete/planete_registre.gd").racine = "user://planetes_tests/"   # pas les villes du joueur
	Engine.max_fps = int(OS.get_environment("IPS"))
	DirAccess.make_dir_recursive_absolute(Registre.dossier(GRAINE, NIV))
	for f in DirAccess.get_files_at(Registre.dossier(GRAINE, NIV)):
		DirAccess.remove_absolute(Registre.dossier(GRAINE, NIV).path_join(f))
	var gen = Gen.new(GRAINE, NIV)
	for k in 600:
		var c: Vector3i = gen.carre_de(Vector3(cos(k * 0.29), 0.2 + 0.4 * sin(k * 0.13), sin(k * 0.29)).normalized())
		if gen.resume_carre(c.x, c.y, c.z).terre > 55.0:
			A = c
			break
	load("res://bench/planete/planete_lien.gd").demande = {"action": "fonder", "endroit": OS.get_environment("ANCIENNE") == "", "graine": GRAINE, "niveau": NIV,
		"face": A.x, "x": A.y, "y": A.z, "taille": 128, "nom": "Départ", "systeme": [GRAINE, NIV], "sol": gen.version}
	change_scene_to_file("res://bench/game_scene.tscn")
	_suite()


func _ville_prete() -> bool:
	var c = current_scene
	return c != null and c.get("_booted") == true and c._planete.size() > 0 and not c._loading._root.visible and not c._fond \
		and not Registre.ville(Registre.lire(GRAINE, NIV), A.x, A.y, A.z).is_empty()


## Caméra de la planète dans le repère de la ville.
func _cam_planete() -> Transform3D:
	var o: Array = p._rac_abs()
	var inv: Basis = p._rac_base.inverse()
	return Transform3D(inv * p._cam.basis, inv * Vector3(float(p._cam_abs[0]) - float(o[0]), float(p._cam_abs[1]) - float(o[1]), float(p._cam_abs[2]) - float(o[2])))


func _relever() -> void:
	var t := _cam_planete()
	var q := t.basis.get_rotation_quaternion()
	reculs.append(t.origin.length())
	if q_der != null:
		tours.append(rad_to_deg(q.angle_to(q_der)))
	q_der = q


func _suite() -> void:
	await attendre(_ville_prete)
	g = current_scene
	for k in 30:
		await process_frame
	if OS.get_environment("GRANDE") != "":
		g._diag._auto_city()
		var fin := Time.get_ticks_msec() + 12000
		while Time.get_ticks_msec() < fin and g._bld.size() < 900:
			g._spawn_one()
		for b in g._bld.values():
			b.build = 0.0
		await attendre(func(): return g._dirty.is_empty())
		print("  grande ville : %d bâtiments" % g._bld.size())
	# --- Bouton « Retour à la planète », puis rester en ville.
	g._set_speed(2.0)
	g._goal_target = Vector3(80.0, 0.0, -60.0)
	g._goal_dist = 300.0
	g._goal_yaw = 1.1
	for k in 90:
		await process_frame
	var c0: Transform3D = g._cam.global_transform
	g.retour_planete()
	r = root.get_node_or_null("Remontee")
	check("bouton : la ville reste à l'écran", r != null and current_scene == g and not root.disable_3d and r._ecran.modulate.a == 0.0)
	check("bouton : temps arrêté, interface effacée, pas de sauvegarde en double", g._sim_speed == 0.0 and not g._ui_layer.visible and not g.autosave_enabled())
	g.retour_planete()
	check("une seule planète à la fois", root.find_children("Remontee*", "", false, false).size() == 1)
	for k in 20:
		await process_frame
	check("bouton : la caméra ne bouge pas", c0.origin.distance_to(g._cam.global_position) < 0.5)
	r.rester()
	check("rester : la ville reprend", g._sim_speed == 2.0 and g._ui_layer.visible and g._goal_dist == 300.0 and g._goal_yaw == 1.1)
	check("rester : la planète est rendue", await attendre(func(): return root.get_node_or_null("Remontee") == null) and g.remontee == null and current_scene == g)
	# --- Zoom arrière : la planète s'ouvre en silence, le joueur redescend.
	g._zoomer(1.14)
	check("zoom arrière ordinaire : rien ne s'ouvre", g.remontee == null and g._goal_dist > 300.0)
	while g._goal_dist < 1300.0:
		g._zoomer(1.14)
	check("zoom arrière assez haut : la planète s'ouvre derrière la ville", g.remontee != null and g._ui_layer.visible and g._sim_speed == 2.0 and g._depart.is_empty())
	r = g.remontee
	for k in 20:
		g._zoomer(1.14)
	check("planète pas encore prête : la caméra attend un peu plus haut", g._goal_dist <= 1800.0 * 1.6 + 1.0 and g._goal_dist > 1800.0 and not r.en_fondu(), "%.0f m" % g._goal_dist)
	check("planète prête derrière la ville", await attendre(func(): return r.etat == Remontee.PRETE and r._chaude() and not r.planete.is_processing()))
	var h0: float = g._goal_dist
	for k in 200:
		await process_frame
	check("sans le joueur, rien ne bouge et la ville continue", g._goal_dist == h0 and absf(g._dist_cam - h0) < 2.0 and current_scene == g and g._sim_speed == 2.0 and not r.en_fondu())
	while g._goal_dist > 700.0:
		g._zoomer(0.88)
	check("le joueur redescend : la planète est rendue", await attendre(func(): return root.get_node_or_null("Remontee") == null) and g.remontee == null and g._sim_speed == 2.0)
	# --- Zoom arrière jusqu'à la planète, à côté du centre et de biais ; demi-tour pendant le fondu.
	g._goal_target = Vector3(300.0, 0.0, -200.0)
	while g._goal_dist < 1700.0:
		g._zoomer(1.14)
	r = g.remontee
	await attendre(func(): return r.etat == Remontee.PRETE and r._chaude() and not r.planete.is_processing())
	g._zoomer(1.14)
	check("un cran au-dessus du passage : la planète apparaît, la ville est enregistrée", r.en_fondu() and g._sim_speed == 0.0 and not g._ui_layer.visible)
	await attendre(func(): return r._a > 0.3)
	for k in 3:
		g._zoomer(0.88)
	check("demi-tour pendant le fondu : la ville reprend", await attendre(func(): return not r.en_fondu()) and g._sim_speed == 2.0 and g._ui_layer.visible and not r._ecran.visible and current_scene == g)
	var avant := FileAccess.get_file_as_string(Registre.chemin_ville(GRAINE, NIV, A.x, A.y, A.z))
	g._set_speed(0.0)
	while not r.en_fondu():
		g._zoomer(1.14)
		await process_frame
	avant = FileAccess.get_file_as_string(Registre.chemin_ville(GRAINE, NIV, A.x, A.y, A.z))
	_mesure("remontée")
	p = r.planete
	q_der = null
	await attendre(func():
		if is_instance_valid(p) and is_instance_valid(r):
			_relever()
		if is_instance_valid(r) and r.etat == Remontee.FONDU and r._a > 0.4 and vu.is_empty() and is_instance_valid(g):
			var c: Transform3D = _cam_planete()
			vu = {"pos": c.origin.distance_to(g._cam.position), "raccord": p.raccord, "suivie": p._suivie == g._cam,
				"angle": rad_to_deg(c.basis.get_rotation_quaternion().angle_to(g._cam.basis.get_rotation_quaternion()))}
		return current_scene != null and is_instance_valid(p) and current_scene == p)
	print("  relais à %.1f s" % ((Time.get_ticks_msec() - debut_ms) / 1000.0))
	check("fondu : les deux caméras ensemble", vu.size() > 0 and vu.raccord == 1.0 and vu.suivie and vu.angle < 0.3 and vu.pos < 1.0, str(vu))
	check("relais : la ville quitte la scène, la planète a la fenêtre", (not is_instance_valid(g) or not g.is_inside_tree()) and p.get_parent() == root and not root.disable_3d)
	check("relais : textes et panneau du carré", p._panneau.visible and p._info.visible and p._choix == A and p._b_entrer.visible)
	for k in 150:
		_relever()
		await process_frame
	_mesure("remontée", false)
	h0 = p._recul
	for k in 200:
		_relever()
		await process_frame
	check("sans le joueur, la caméra de la planète reste où elle est", absf(p._recul - h0) < 2.0 and h0 < 3000.0 and h0 > 1800.0, "%.0f m" % p._recul)
	check("arrivée : on ne rentre pas aussitôt dans la ville", p.descente == null)
	check("la planète garde l'aspect de la ville à cette hauteur", p.raccord > 0.5, "%.2f" % p.raccord)
	var n0 := reculs.size()
	for k in 14:   # le joueur continue
		p._zoom(1.18)
		for i in 12:
			_relever()
			await process_frame
	var baisse := 0.0
	var saut := 0.0
	for i in range(1, reculs.size()):
		baisse = maxf(baisse, 1.0 - reculs[i] / reculs[i - 1])
		if i < n0:
			saut = maxf(saut, absf(reculs[i] / reculs[i - 1] - 1.0))
	check("la caméra monte sans revenir en arrière ni sauter", baisse < 0.003 and saut < 0.1, "baisse %.2f %%, plus grand pas au passage %.1f %%, %d images" % [baisse * 100.0, saut * 100.0, reculs.size()])
	check("la caméra ne tourne pas d'un coup", tours.max() < 2.0, "%.2f° au plus entre deux images" % tours.max())
	check("de haut : la planète a repris sa forme", await attendre(func(): return p.raccord == 0.0 and not p._rac_actif, 600) and p._recul > 12000.0, "%.0f m" % p._recul)
	check("fichier de la ville : écrit au passage seulement", avant == FileAccess.get_file_as_string(Registre.chemin_ville(GRAINE, NIV, A.x, A.y, A.z)))
	# --- Aller-retour ; fenêtre réduite pendant le bouton.
	await attendre(func():
		if is_instance_valid(p) and p.is_inside_tree() and (p.descente == null or p.descente.etat < Remontee.FONDU):
			p._zoom(0.97)
		return not is_instance_valid(p) or not p.is_inside_tree())
	check("zoomer vers la ville quittée : on y rentre", await attendre(_ville_prete))
	g = current_scene
	for k in 30:
		await process_frame
	var ips := Engine.max_fps
	g.min_forced = 1
	await attendre(func(): return g.minimized)
	g.retour_planete()
	await attendre(func(): return current_scene != null and current_scene != g and current_scene.get("gen") != null)
	p = current_scene
	check("fenêtre réduite pendant le passage : l'affichage est rétabli", RenderingServer.render_loop_enabled and not root.disable_3d and Engine.max_fps == ips)
	for k in 200:
		await process_frame
	check("bouton : vue habituelle du carré, sans voyage", absf(p._recul - 25000.0) < 50.0 and p._panneau.visible and p._choix == A and p.raccord == 0.0 and p.descente == null, "%.0f m" % p._recul)
	print("TEST REMONTEE : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)
