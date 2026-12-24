extends SceneTree
## Zoom rapide : la planète et la dernière ville quittée restent en mémoire (planete/descente.gd,
## planete/remontee.gd, game_scene.gd « gardées en mémoire »). La ville reprise est la même que
## celle relue sur le disque : absence, versements des autres villes, terraformation.
## Lancer : godot --headless --path . -s res://outils/tests/test_memoire.gd
## Mesure les durées (IPS=60 GRANDE=1 : ville de 900 bâtiments ; SANS=1 : rien n'est gardé).
## PART=1 ou 2 : une moitié du test.

const Gen := preload("res://bench/planete/planete_gen.gd")
const Registre := preload("res://bench/planete/planete_registre.gd")
const Descente := preload("res://bench/planete/descente.gd")
const Remontee := preload("res://bench/planete/remontee.gd")
const Raccord := preload("res://bench/planete/raccord.gd")
const GRAINE := 5151
const NIV := 6

var ok := 0
var ko := 0
var gen
var A := Vector3i(-1, -1, -1)
var B := Vector3i(-1, -1, -1)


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


func _initialize() -> void:
	Registre.racine = "user://planetes_tests_memoire/"   # pas les villes du joueur
	Engine.max_fps = int(OS.get_environment("IPS"))
	Raccord.garder = OS.get_environment("SANS") == ""
	DirAccess.make_dir_recursive_absolute(Registre.dossier(GRAINE, NIV))
	for f in DirAccess.get_files_at(Registre.dossier(GRAINE, NIV)):
		DirAccess.remove_absolute(Registre.dossier(GRAINE, NIV).path_join(f))
	gen = Gen.new(GRAINE, NIV)
	for k in 600:
		var c: Vector3i = gen.carre_de(Vector3(cos(k * 0.29), 0.2 + 0.4 * sin(k * 0.13), sin(k * 0.29)).normalized())
		if gen.resume_carre(c.x, c.y, c.z).terre > 55.0 and c != A:
			if A.x < 0:
				A = c
			elif gen.centre_carre(c.x, c.y, c.z).angle_to(gen.centre_carre(A.x, A.y, A.z)) > 0.3:
				B = c
				break
	Descente.Lien.demande = {"action": "fonder", "endroit": true, "graine": GRAINE, "niveau": NIV,
		"face": A.x, "x": A.y, "y": A.z, "taille": 128, "nom": "Départ", "systeme": [GRAINE, NIV], "sol": gen.version}
	change_scene_to_file("res://bench/game_scene.tscn")
	_suite()


func _ville():
	var c = current_scene
	return c if c != null and c.get("_booted") == true and c._planete.size() > 0 and not c._loading._root.visible and not c._fond \
		and not Registre.ville(Registre.lire(GRAINE, NIV), int(c._planete.face), int(c._planete.x), int(c._planete.y)).is_empty() else null


func _planete():
	var c = current_scene
	return c if c != null and c.get("gen") != null and c.is_inside_tree() and root.get_node_or_null("Remontee") == null else null


## Dézoome jusqu'à la planète ; renvoie [planète, secondes entre l'ouverture et « prête »].
func monter(g) -> Array:
	var t := Time.get_ticks_msec()
	var pret := -1
	while _planete() == null:
		if is_instance_valid(g) and g.is_inside_tree():
			if g._goal_dist < 1700.0 or (g.remontee and g.remontee.etat == Remontee.PRETE and g.remontee._chaude()):
				if pret < 0 and g.remontee and g.remontee.etat == Remontee.PRETE and g.remontee._chaude():
					pret = Time.get_ticks_msec() - t
				g._zoomer(1.14)
		await process_frame
	return [_planete(), pret / 1000.0]


## Zoome sur la ville du carré c ; renvoie [ville, secondes jusqu'à « prête », prête du premier coup d'œil].
func descendre(p, c: Vector3i) -> Array:
	p.viser(gen.centre_carre(c.x, c.y, c.z), 24000.0)
	p.choisir(c)
	await images(5)
	var t := Time.get_ticks_msec()
	p.entrer()
	await attendre(func(): return p.descente != null and p.descente.etat == Descente.PRETE)
	var pret := (Time.get_ticks_msec() - t) / 1000.0
	while is_instance_valid(p) and p.is_inside_tree():
		if p.descente == null or p.descente.etat < Descente.ENTREE:
			p._zoom(0.9)
		await process_frame
	await attendre(func(): return _ville() != null)
	await images(5)
	return [_ville(), pret]


## Une vue quittée part à la fin de son fondu, dont la durée ne dépend pas du nombre d'images : 3 s au plus.
func rendu(n) -> void:
	var fin := Time.get_ticks_msec() + 3000
	while is_instance_valid(n) and Time.get_ticks_msec() < fin:
		await process_frame


func chemin(c: Vector3i) -> String:
	return Registre.chemin_ville(GRAINE, NIV, c.x, c.y, c.z)


## Heure d'écriture reculée de s secondes, dans le fichier et pour la ville gardée.
func vieillir(v, c: Vector3i, s: int) -> void:
	var t := FileAccess.get_file_as_string(chemin(c))
	var rx := RegEx.create_from_string("\"saved_unix\":(\\d+)").search(t)
	var f := FileAccess.open(chemin(c), FileAccess.WRITE)
	f.store_string(t.replace(rx.get_string(0), "\"saved_unix\":%d" % (int(rx.get_string(1)) - s)))
	f.close()
	if v:
		v._saved_unix -= s
		v._noter_fichier()


func etat(g) -> Dictionary:
	return {"pop": g._pop, "argent": roundf(g._money), "bat": g._bld.size(), "jour": g._day_index(), "menages": g._citizens.n_pers,
		"mood": snappedf(g._mood, 0.001), "routes": g._road.count(1)}


func _suite() -> void:
	await attendre(func(): return _ville() != null)
	var g = _ville()
	await images(30)
	g._diag._auto_city()
	var fin := Time.get_ticks_msec() + 12000
	while Time.get_ticks_msec() < fin and g._bld.size() < (900 if OS.get_environment("GRANDE") != "" else 220):
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	for k in 6:
		g._compute_stats()
		g._clock.run_days(1)
	await attendre(func(): return g._dirty.is_empty())
	var part := OS.get_environment("PART")
	if OS.get_environment("SANS") != "":
		await _mesurer(g)
	else:
		if part != "2":
			await _allers_retours(g)
		if part != "1":
			await _deux_villes(g if part == "2" else _ville())
	print("TEST MEMOIRE : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)


## Durées seulement : planète puis ville, deux fois.
func _mesurer(g) -> void:
	for k in 2:
		var m := await monter(g)
		var d := await descendre(m[0], A)
		g = d[0]
		print("  mesure sans garder : planète prête en %.1f s, ville prête en %.1f s" % [m[1], d[1]])
	check("sans mémoire : ville et planète rendues à chaque passage", not is_instance_valid(g.planete_gardee))


func _allers_retours(g) -> void:
	var m := await monter(g)
	var p = m[0]
	check("dézoom : la ville quittée reste en mémoire, hors de la scène", p.ville_gardee == g and not g.is_inside_tree() and not root.disable_3d)
	check("dézoom : la planète a sa ville", p._p_ville.get("nom", "") == "Départ" and p._choix == A and p._panneau.visible)
	print("  mesure : planète ouverte en %.1f s" % m[1])
	var e0 := etat(g)
	# Absence de 3 minutes : 3 jours rattrapés, comme en relisant le fichier.
	vieillir(g, A, 185)
	root.size = Vector2i(1280, 720)   # fenêtre changée pendant que la ville est hors de la scène
	await images(3)
	var d := await descendre(p, A)
	check("zoom : la même ville revient", d[0] == g and current_scene == g and g.is_inside_tree())
	print("  mesure : ville reprise en %.1f s" % d[1])
	check("zoom : 3 jours d'absence rattrapés, une seule fois", g._day_index() == e0.jour + 3 and int(g.catchup_last.jours) == 3, "jour %d → %d" % [e0.jour, g._day_index()])
	check("zoom : la ville vit, à la taille de la fenêtre", g._sim_speed > 0.0 and g._ui_layer.visible and g.can_process() and not g._loading._active and g._hud_root.size.is_equal_approx(root.get_visible_rect().size), str(g._hud_root.size))
	check("zoom : la planète reste en mémoire", g.planete_gardee == p and not p.is_inside_tree() and p.descente == null)
	var bat: int = g._bld.size()
	await images(30)
	check("zoom : la ville continue après son retour", g._bld.size() >= bat and g._sim._task_id >= -1)
	# Le trafic, le sol et l'interface marchent toujours : poser une route, ouvrir une fiche.
	g._gestion.open()
	await images(3)
	check("Gestion s'ouvre et se ferme après le retour", g._gestion._root.visible)
	g._gestion.close()
	await attendre(func(): return not g._gestion._root.visible, 200)
	# Deuxième dézoom : la planète ne se recharge pas.
	m = await monter(g)
	check("deuxième dézoom : la même planète revient", m[0] == p and p.is_inside_tree() and p.get_parent() == root and p.ville_gardee == g and p.raccord > 0.0)
	print("  mesure : planète reprise en %.1f s" % m[1])
	check("deuxième dézoom : la planète est à l'heure réelle", p.vitesse_t == 1.0 and p._avance == 0.0)
	for k in 30:
		p._zoom(1.18)
	check("deuxième dézoom : la planète reprend sa forme", await attendre(func(): return p.raccord == 0.0 and p._recul > 12000.0, 900))
	# La même journée, relue du disque : même ville au même jour.
	vieillir(g, A, 125)
	var texte := FileAccess.get_file_as_string(chemin(A))
	d = await descendre(p, A)
	var garde := etat(g)
	check("reprise : 2 jours de plus", int(g.catchup_last.jours) == 2)
	m = await monter(g)
	p = m[0]
	var f := FileAccess.open(chemin(A), FileAccess.WRITE)
	f.store_string(texte)
	f.close()
	d = await descendre(p, A)
	check("fichier changé : la ville est relue, l'ancienne est rendue", d[0] != g and not is_instance_valid(g))
	g = d[0]
	var relue := etat(g)
	print("  gardée : %s\n  relue  : %s" % [garde, relue])
	check("gardée ou relue : même jour, mêmes routes, même population à 3 % près", relue.jour == garde.jour and relue.routes == garde.routes and absf(relue.pop - garde.pop) <= maxf(garde.pop * 0.03, 5.0))
	# Bouton de la pause.
	g._ui.open_pause()
	g._ui._btn_planete.pressed.emit()
	await attendre(func(): return _planete() != null)
	check("bouton : la planète gardée montre le carré à 25 km", _planete() == p and absf(p._recul - 25000.0) < 60.0 and p.raccord == 0.0 and p.ville_gardee == g)
	await descendre(p, A)
	check("bouton : la pause est fermée au retour", _ville() == g and not g._ui._pause.visible and g._sim_speed > 0.0)


func _deux_villes(g) -> void:
	var m := await monter(g)
	var p = m[0]
	# Versement d'une autre ville pendant l'absence : appliqué une fois.
	var argent: float = g._money
	var fiche: Dictionary = Registre.lire(GRAINE, NIV)
	Registre.Echanges.verser(fiche, {Registre.cle(A.x, A.y, A.z): 1234.0}, {})
	Registre.ecrire(fiche)
	# Préparée puis abandonnée : le versement reste dû, la ville n'est pas gardée avec lui.
	p.viser(gen.centre_carre(A.x, A.y, A.z), 24000.0)
	p.choisir(A)
	p.entrer()
	await attendre(func(): return p.descente.etat == Descente.PRETE)
	p.descente.renoncer()
	await attendre(func(): return p.descente == null)
	await images(3)
	check("renoncer après un versement : la ville en mémoire est rendue", p.ville_gardee == null and not is_instance_valid(g) and _planete() == p)
	var d := await descendre(p, A)
	g = d[0]
	check("versement appliqué une seule fois", absf(g._money - argent - 1234.0) < 1.0, "%.0f → %.0f" % [argent, g._money])
	m = await monter(g)
	p = m[0]
	var sommes: float = g._money
	d = await descendre(p, A)
	check("… et pas de nouveau au retour suivant", d[0] == g and absf(g._money - sommes) < 1.0, "%.0f → %.0f" % [sommes, g._money])
	# Préparée puis abandonnée sans versement : elle attend en mémoire.
	m = await monter(g)
	p = m[0]
	vieillir(g, A, 65)
	var jour: int = g._day_index()
	for k in 2:
		p.viser(gen.centre_carre(A.x, A.y, A.z), 24000.0)
		p.choisir(A)
		p.entrer()
		await attendre(func(): return p.descente.etat == Descente.PRETE)
		p.descente.renoncer()
		await attendre(func(): return p.descente == null)
	check("préparée deux fois, abandonnée deux fois : gardée, absence comptée une fois", p.ville_gardee == g and g._day_index() == jour + 1 and p.get_parent() == root and not root.disable_3d, "jour %d → %d" % [jour, g._day_index()])
	d = await descendre(p, A)
	check("… elle entre ensuite normalement, une seule fois", d[0] == g and g._day_index() == jour + 1 and g._sim_speed == 1.0 and g._depart.is_empty())
	# Terraformation : le sol change, la ville est relue.
	m = await monter(g)
	p = m[0]
	g._terraformee = not g._terraformee
	d = await descendre(p, A)
	check("sol changé depuis la planète : la ville est refaite", d[0] != g and not is_instance_valid(g))
	g = d[0]
	# Fonder une autre ville : une seule ville en mémoire.
	m = await monter(g)
	p = m[0]
	p.viser(gen.centre_carre(B.x, B.y, B.z), 24000.0)
	p.choisir(B)
	await images(3)
	p._choisir_taille(64)
	p.fonder()
	await attendre(func(): return p.descente != null and p.descente.etat == Descente.PRETE)
	await images(2)
	check("autre ville : la première est rendue", not is_instance_valid(g) and is_instance_valid(p.descente.jeu))
	while p.is_inside_tree():
		if p.descente == null or p.descente.etat < Descente.ENTREE:
			p._zoom(0.9)
		await process_frame
	await attendre(func(): return _ville() != null)
	g = _ville()
	check("autre ville : fondée, à elle", g.N == 64 and int(g._planete.x) == B.y and g.planete_gardee == p)
	# Une autre partie s'ouvre : la planète gardée n'est plus la bonne.
	p.set_meta("partie", "une autre")
	m = await monter(g)
	check("autre partie : planète rouverte", m[0] != p and not is_instance_valid(p) and m[0].villes().size() == 2)
	p = m[0]
	# Trop de mémoire prise : rien n'est gardé.
	Raccord.garder = false
	d = await descendre(p, B)
	await rendu(p)
	check("mémoire comptée : la planète est rendue", d[0] != null and d[0].planete_gardee == null and not is_instance_valid(p))
	m = await monter(d[0])
	await rendu(d[0])
	check("mémoire comptée : la ville est rendue", m[0].ville_gardee == null and not is_instance_valid(d[0]))
	Raccord.garder = true
