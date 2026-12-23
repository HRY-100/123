extends SceneTree
## De la planète à la ville, au zoom du joueur : la ville se prépare derrière la planète
## (planete/descente.gd), la planète en prend l'aspect (planete/raccord.gd), et la caméra ne
## bouge jamais d'elle-même.
## Lancer : godot --headless --path . -s res://outils/tests/test_descente.gd
## Mesure aussi les images longues (GRANDE=1 : avec une ville de plusieurs milliers d'habitants).

const Gen := preload("res://bench/planete/planete_gen.gd")
const Registre := preload("res://bench/planete/planete_registre.gd")
const Descente := preload("res://bench/planete/descente.gd")
const GRAINE := 5151
const NIV := 6

var ok := 0
var ko := 0
var p
var A := Vector3i(-1, -1, -1)
var der := 0
var suivi := false
var ecran_vu := false     # écran de chargement aperçu
var longues: Array = []
var pire := 0
var debut_ms := 0


func check(nom: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", nom, detail])


func attendre(f: Callable, images := 6000) -> bool:
	for k in images:
		if f.call():
			return true
		await process_frame
	return false


func images(n: int) -> void:
	for k in n:
		await process_frame


func _process(_dt: float) -> bool:
	var n := Time.get_ticks_usec()
	var j = _jeu()
	if suivi:
		pire = maxi(pire, n - der)
		if n - der > 30000:
			longues.append("%d ms (%s)" % [(n - der) / 1000, j._loading._step.text if j and j._loading else "lecture"])
		if j and j._loading and j._loading._root.visible:
			ecran_vu = true
	der = n
	return false


func _jeu():
	var d = root.get_node_or_null("Descente")
	return d.jeu if d and is_instance_valid(d.jeu) else null


func _initialize() -> void:
	load("res://bench/planete/planete_registre.gd").racine = "user://planetes_tests/"   # pas les villes du joueur
	Engine.max_fps = int(OS.get_environment("IPS"))   # 0 : sans limite
	DirAccess.make_dir_recursive_absolute(Registre.dossier(GRAINE, NIV))
	for f in DirAccess.get_files_at(Registre.dossier(GRAINE, NIV)):
		DirAccess.remove_absolute(Registre.dossier(GRAINE, NIV).path_join(f))
	var lien = load("res://bench/planete/planete_lien.gd")
	var gen = Gen.new(GRAINE, NIV)
	for k in 600:
		var c: Vector3i = gen.carre_de(Vector3(cos(k * 0.29), 0.2 + 0.4 * sin(k * 0.13), sin(k * 0.29)).normalized())
		if gen.resume_carre(c.x, c.y, c.z).terre > 55.0:
			A = c
			break
	lien.demande = {"action": "planete", "graine": GRAINE, "niveau": NIV, "face": A.x, "x": A.y, "y": A.z}
	change_scene_to_file("res://bench/planete/planete.tscn")
	_suite()


func _mesure(nom: String, debut := true) -> void:
	if debut:
		longues = []
		pire = 0
		ecran_vu = false
		debut_ms = Time.get_ticks_msec()
		suivi = true
		return
	suivi = false
	print("  mesure %s : %.1f s ; plus longue image %d ms ; au-dessus de 30 ms : %s" % [nom, (Time.get_ticks_msec() - debut_ms) / 1000.0, pire / 1000, ", ".join(longues)])


var vu := {}


## À l'instant du fondu : les deux vues comparées, dans le repère de la ville.
func _raccord_vu() -> void:
	var d = root.get_node_or_null("Descente")
	if d == null or d.etat != Descente.FONDU or not vu.is_empty():
		return
	var j = d.jeu
	var inv: Basis = p._rac_base.inverse()
	var o: Array = p._rac_abs()
	vu.droit = p._rac_base.determinant()
	vu.raccord = p.raccord
	vu.pos = (inv * Vector3(float(p._cam_abs[0]) - float(o[0]), float(p._cam_abs[1]) - float(o[1]), float(p._cam_abs[2]) - float(o[2]))).distance_to(j._cam.position)
	vu.angle = rad_to_deg((inv * p._cam.basis).get_rotation_quaternion().angle_to(j._cam.basis.get_rotation_quaternion()))
	vu.champ = absf(p._cam.fov - j._cam.fov)
	vu.soleil = rad_to_deg((inv * p._soleil.basis.z).angle_to(j._sun.basis.z))


func _raccord_bilan(g) -> void:
	check("raccord : les deux caméras au même endroit", vu.get("raccord", 0.0) == 1.0 and vu.pos < 2.0 and vu.angle < 0.2 and vu.champ < 0.01, str(vu))
	check("raccord : même Soleil, même sens (pas de miroir)", vu.soleil < 0.5 and absf(vu.droit - 1.0) < 0.001)
	var im: Image = g.vue_de_haut.hauteur.get_image()
	var ic: Image = g.vue_de_haut.couleur.get_image()
	var pire_h := 0.0
	var faux := 0
	var nb := 0
	for k in 3000:
		var i := (k * 37) % 320
		var l := (k * 101) % 320
		var x := (i + 0.5) * 12.0 - 1920.0
		var z := (l + 0.5) * 12.0 - 1920.0
		if maxf(absf(x), absf(z)) > 1000.0:
			continue
		nb += 1
		pire_h = maxf(pire_h, absf(im.get_pixel(i, l).r - maxf(g._ground_h(x, z), -1.0)))
		# Eau de l'image contre l'eau de la planète, au même point du carré.
		var alt: float = p_gen.altitude(p_gen.dir_metres(A.x, A.y, A.z, x, z, true))
		if absf(alt) > 2.0 and (alt < 0.0) != (ic.get_pixel(i, l).a > 0.5):
			faux += 1
	check("raccord : relief de l'image = sol de la ville", pire_h < 0.01, "%.3f m" % pire_h)
	check("raccord : eau de la ville = eau de la planète", faux < nb / 50, "%d écarts sur %d points" % [faux, nb])
	# Une ville d'avant garde sa carte, image miroir du carré.
	var v: Dictionary = g._planete.duplicate()
	check("raccord : ville neuve à l'endroit", v.get("endroit", false) == true and g._planete_valide(v).get("endroit", false) == true)
	v.erase("endroit")
	check("raccord : ville d'avant inchangée", not g._planete_valide(v).has("endroit")
		and p_gen.dir_case(A.x, A.y, A.z, 3, 9, 128).is_equal_approx(p_gen.dir_case(A.x, A.y, A.z, 3, 118, 128, true)))


var p_gen


func _suite() -> void:
	await attendre(func(): return current_scene != null and current_scene.get("gen") != null and current_scene._choix == A)
	p = current_scene
	for k in 60:
		await process_frame
	p._choisir_taille(128)
	p_gen = p.gen
	# --- Renoncer pendant la préparation : rien n'est créé, la planète revient.
	p.fonder()
	check("préparation commencée, planète en place", p.descente != null and current_scene == p)
	p.fonder()
	check("une seule préparation à la fois", root.find_children("Descente*", "", false, false).size() == 1)
	await attendre(func(): return _jeu() != null and _jeu()._loading != null and _jeu()._loading._target > 0.2)
	check("la partie se prépare derrière la planète", p.is_inside_tree() and p.get_parent() is SubViewport and root.disable_3d)
	var j = _jeu()
	var h0: float = p._recul
	p.descente.renoncer()
	check("renoncer : planète rendue", await attendre(func(): return p.descente == null))
	check("renoncer : la planète est la scène en cours", current_scene == p and p.get_parent() == root and not root.disable_3d)
	check("renoncer : partie effacée, aucune ville créée", not is_instance_valid(j) and Registre.lire(GRAINE, NIV).villes.is_empty())
	check("renoncer : panneau du carré revenu", p._aide.visible and p._panneau.visible and p._b_fonder.visible)
	check("renoncer : la caméra n'a pas bougé", absf(p._recul - h0) < 1.0, "%.0f m" % p._recul)
	# --- Fonder : la ville se prépare, la caméra attend le joueur.
	p._dir = p._dir.slerp(p.gen.centre_carre(A.x + 3, A.y, A.z) if A.x < 3 else p.gen.centre_carre(A.x, A.y, maxi(A.z - 3, 0)), 0.5)   # carré choisi de côté
	for k in 30:
		await process_frame
	p.fonder()
	_mesure("préparer")
	var v0 := [p._recul, p._dir, p._cap]
	check("fonder : la ville est prête sans qu'on zoome", await attendre(func(): return p.descente.etat == Descente.PRETE))
	_mesure("préparer", false)
	for k in 200:
		await process_frame
	check("fonder : la caméra n'a pas bougé d'elle-même", p.descente != null and absf(p._recul - v0[0]) < 1.0 and p._dir.angle_to(v0[1]) < 1e-6 and p._cap == v0[2], "%.0f m" % p._recul)
	check("fonder : le bouton dit de zoomer", p._b_renoncer.visible and p._b_renoncer.text.contains("zoomez"), p._b_renoncer.text)
	# Trois crans puis rien : la caméra s'arrête là où le joueur l'a laissée.
	for k in 3:
		p._zoom(0.85)
	for k in 200:
		await process_frame
	check("trois crans : elle descend de trois crans et s'arrête", absf(p._recul / (v0[0] * pow(0.85, 3)) - 1.0) < 0.01, "%.0f m" % p._recul)
	_mesure("zoomer jusqu'à la ville")
	var monte := [0]
	var dern := [p._recul]
	var sauts: Array = [0.0, null, 0]   # caméra de la ville pendant et après le fondu
	var crans := [0]
	await attendre(func():
		_raccord_vu()
		if is_instance_valid(p) and p.is_inside_tree():
			if p._suivie == null:
				if p._recul > dern[0] * 1.001:
					monte[0] += 1
				dern[0] = p._recul
				if Time.get_ticks_msec() / 80 != crans[0] and p.descente.etat <= Descente.ENTREE:   # un cran toutes les 80 ms
					crans[0] = Time.get_ticks_msec() / 80
					p._zoom(0.85)
		return not is_instance_valid(p) or not p.is_inside_tree())
	_mesure("zoomer jusqu'à la ville", false)
	var g = current_scene
	check("fonder : la ville est là", g != null and g.get("_booted") == true and g.N == 128 and g._sim_speed > 0.0)
	check("fonder : la caméra est descendue sans remonter", monte[0] == 0 and dern[0] < 1850.0, "%.0f → %.0f m" % [v0[0], dern[0]])
	check("fonder : aucun écran de chargement", not ecran_vu)
	_raccord_bilan(g)
	for k in 240:
		if sauts[1] != null:
			sauts[0] = maxf(sauts[0], (sauts[1] as Vector3).distance_to(g._cam.position) / maxf(g._frame_dt, 0.001))
		sauts[1] = g._cam.position
		await process_frame
	check("ville : le zoom demandé continue, puis la caméra reste où elle est", sauts[0] < 12000.0 and absf(g._dist_cam / g._goal_dist - 1.0) < 0.01 and g._goal_dist <= 1800.0 and g._goal_dist > 200.0, "%.0f m/s au plus, recul %.0f m" % [sauts[0], g._dist_cam])
	var c0: Transform3D = g._cam.global_transform
	for k in 120:
		await process_frame
	check("ville : plus aucun mouvement sans le joueur", c0.origin.distance_to(g._cam.global_position) < 0.5 and g._goal_target.length() < 768.0 * 1.5)
	check("fonder : ville enregistrée", not Registre.ville(Registre.lire(GRAINE, NIV), A.x, A.y, A.z).is_empty())
	check("fonder : tout est rendu à la partie", not g._fond and not g._loading._active and root.get_node_or_null("Descente") == null and not root.disable_3d and g.can_process())
	if OS.get_environment("GRANDE") != "":
		g._diag._auto_city()
		var fin := Time.get_ticks_msec() + 15000
		while Time.get_ticks_msec() < fin and g._bld.size() < 900:
			g._spawn_one()
		for b in g._bld.values():
			b.build = 0.0
		for k in 12:
			g._compute_stats()
			g._clock.run_days(1)
		g._clock.run_days(4)
		print("  grande ville : %d bâtiments, %d habitants" % [g._bld.size(), g._pop])
	var bat: int = g._bld.size()
	g.retour_planete()
	await attendre(func(): return current_scene != null and current_scene != g and current_scene.get("gen") != null and current_scene._choix == A)
	p = current_scene
	for k in 30:
		await process_frame
	check("retour par le bouton : vue habituelle du carré, planète telle quelle", absf(p._recul - 25000.0) < 50.0 and p.raccord == 0.0 and p._panneau.visible)
	# --- Zoom à la main sur la ville, puis demi-tour une fois la ville prête.
	p.lacher_ville()   # gardée en mémoire (test_memoire.gd), elle serait prête tout de suite
	var avant := FileAccess.get_file_as_string(Registre.chemin_ville(GRAINE, NIV, A.x, A.y, A.z))
	var fiche0 := FileAccess.get_file_as_string(Registre.chemin_planete(GRAINE, NIV))
	p.viser(p.gen.centre_carre(A.x, A.y, A.z), 22000.0)
	for k in 20:
		await process_frame
	check("zoom : de haut, rien ne se prépare", p.descente == null)
	p._zoom(0.85)
	check("zoom : la ville se prépare d'elle-même", await attendre(func(): return p.descente != null, 10) and not p.descente.choisie)
	for k in 30:
		p._zoom(0.85)
	check("zoom : la ville n'est pas prête, la caméra attend juste au-dessus", absf(p._recul_but - 1800.0 * 1.15) < 5.0, "%.0f m" % p._recul_but)
	await attendre(func(): return p._recul < 2100.0)
	check("zoom : le joueur sait où en est la ville", p._b_renoncer.visible and p._b_renoncer.text.contains("%"), p._b_renoncer.text)
	await attendre(func(): return p.descente.etat == Descente.PRETE)
	for k in 200:
		await process_frame
	check("zoom : ville prête, la planète reste tant que le joueur ne zoome pas", p.descente.etat == Descente.PRETE and absf(p._recul - 2070.0) < 10.0 and not p._b_renoncer.visible, "%.0f m" % p._recul)
	for k in 16:
		p._zoom(1.18)
	await images(5)
	check("demi-tour : textes revenus, la ville reste prête", p.descente != null and p.descente.etat == Descente.PRETE and not p.descente.engagee and p._aide.visible and p._panneau.visible)
	p._renoncer()
	await attendre(func(): return p.descente == null)
	check("demi-tour : planète rendue", p.descente == null and current_scene == p)
	check("demi-tour : le zoom arrière du joueur est suivi", await attendre(func(): return p._recul > 24000.0 and p.raccord == 0.0, 900), "%.0f m" % p._recul)
	check("demi-tour : fichiers intacts", avant == FileAccess.get_file_as_string(Registre.chemin_ville(GRAINE, NIV, A.x, A.y, A.z)) and fiche0 == FileAccess.get_file_as_string(Registre.chemin_planete(GRAINE, NIV)))
	# --- Zoom jusqu'en bas : on arrive dans la ville. Absence de 3 minutes à rattraper.
	var rx := RegEx.create_from_string("\"saved_unix\":(\\d+)").search(avant)
	var f := FileAccess.open(Registre.chemin_ville(GRAINE, NIV, A.x, A.y, A.z), FileAccess.WRITE)
	f.store_string(avant.replace(rx.get_string(0), "\"saved_unix\":%d" % (int(rx.get_string(1)) - 180)))
	f.close()
	_mesure("entrer au zoom")
	await attendre(func():
		if is_instance_valid(p) and p.is_inside_tree() and (p.descente == null or p.descente.etat < Descente.FONDU):
			p._zoom(0.97)
		return not is_instance_valid(p) or not p.is_inside_tree())
	_mesure("entrer au zoom", false)
	g = current_scene
	check("zoom : arrivé dans la ville", g != null and g.get("_bld") != null and g._bld.size() >= bat and g._sim_speed > 0.0)
	check("zoom : aucun écran de chargement", not ecran_vu)
	check("zoom : absence rattrapée", int(g.catchup_last.get("jours", 0)) >= 3, str(g.catchup_last.get("jours", 0)))
	print("TEST DESCENTE : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)
