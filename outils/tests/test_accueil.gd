extends SceneTree
## Écran d'accueil et parcours d'une partie : boutons, nouvelle partie (système, difficulté),
## retour à l'accueil, continuer, charger, supprimer ; âge de l'accueil. « decor » : le survol de la
## Lune au quartier, qui servait de fond avant les décors des âges et reste dans le projet.
## godot --headless --path . -s res://outils/tests/test_accueil.gd [-- parties|decor]
## Doit finir par « TEST accueil : N réussis, 0 échecs ». N'écrit pas dans les parties du joueur.

const Accueil := preload("res://bench/accueil/accueil.gd")
const Menu := preload("res://bench/ui/menu_accueil.gd")
const Kit := preload("res://bench/ui/kit.gd")
const Camp := preload("res://bench/ages/sauvegarde.gd")
const Decor := preload("res://bench/accueil/decor.gd")
const Parties := preload("res://bench/parties.gd")
const Registre := preload("res://bench/planete/planete_registre.gd")
const Preferences := preload("res://bench/ui/preferences.gd")
const Lien := preload("res://bench/planete/planete_lien.gd")
const Gen := preload("res://bench/planete/planete_gen.gd")
const DOSSIER := "user://test_accueil_parties/"

var ok := 0
var ko := 0
var t := 0.0


func check(nom: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", nom, detail])


func _process(dt: float) -> bool:
	t += dt
	if t > 100.0:
		print("TEST délai dépassé")
		quit(1)
	return false


func frames(n: int) -> void:
	for k in n:
		await process_frame


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	Parties.dossier = DOSSIER
	Preferences.chemin = "user://test_accueil.cfg"
	Camp.chemin = "user://test_accueil_camp.json"
	_oublier_camp()
	Parties._effacer(DOSSIER)
	if a.is_empty() or "parties" in a:
		await _parties()
	if a.is_empty() or "decor" in a:
		await _decor()
	_oublier_camp()
	Parties._effacer(DOSSIER)
	DirAccess.remove_absolute(Preferences.chemin)
	print("TEST accueil : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)


func _menu() -> Node:
	while current_scene == null or current_scene.name != "Accueil" or current_scene.menu == null:
		await process_frame
	await frames(3)
	current_scene.menu.fx.reduce = true
	return current_scene.menu


## Attend la scène voulue, chargée et jouable.
func _scene(nom: String) -> Node:
	while current_scene == null or current_scene.name != nom:
		await process_frame
	var s := current_scene
	if nom == "GameScene":
		while not s._booted or s._loading._active or not s._partie_active:
			await process_frame
	else:
		while not s.is_processing():
			await process_frame
	await frames(5)
	return s


func _oublier_camp() -> void:
	if FileAccess.file_exists(Camp.chemin):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Camp.chemin))


## L'accueil prend l'âge de la partie la plus récente, et « Continuer » la rouvre.
func _ages(m) -> void:
	check("sans partie, l'accueil est à l'Âge I", Kit.age == 1 or not Parties.derniere().is_empty(), "âge %d" % Kit.age)
	Camp.ecrire({"graine": 1, "temps": 0.0, "gens": [1, 2, 3], "stock": {}, "ressources": [], "animaux": [], "jour": 4})
	m.rafraichir()
	check("camp récent : Âge I, « Continuer » le nomme", Menu.age_en_cours() == 1 and not m.boutons["Continuer"].disabled and "le camp, jour 4, 3 personnes" in m._info.text, m._info.text)
	await create_timer(1.2).timeout   # les dates sont à la seconde
	Parties.creer("solaire", 1, 0)
	Parties.fermer()
	m.rafraichir()
	check("ville plus récente que le camp : Âge IX", Menu.age_en_cours() == Kit.AGE_VILLE and "Système solaire" in m._info.text, m._info.text)
	Parties._effacer(DOSSIER)
	_oublier_camp()
	m.rafraichir()


func _parties() -> void:
	Accueil.decor_actif = false
	check("le jeu démarre sur l'écran d'accueil", ProjectSettings.get_setting("application/run/main_scene") == "res://bench/accueil/accueil.tscn")
	change_scene_to_file("res://bench/accueil/accueil.tscn")
	var m = await _menu()
	check("les sept boutons, dans l'ordre", m.boutons.keys() == ["Continuer", "Âge I : le camp", "Nouvelle partie", "Charger une partie", "Paramètres", "Crédits", "Quitter"], str(m.boutons.keys()))
	check("« Continuer » est grisé sans partie, la ligne du bas est vide", m.boutons["Continuer"].disabled == Menu.reprise().is_empty() and (m._info.text == "") == Menu.reprise().is_empty())
	await _ages(m)

	# Fenêtres : chacune s'ouvre seule et se ferme avec Échap.
	for e in [["Charger une partie", m.charger], ["Paramètres", m.reglages], ["Crédits", m.credits], ["Nouvelle partie", m.nouvelle]]:
		m.boutons[e[0]].pressed.emit()
		await process_frame
		var ouverte: bool = e[1].visible and m.fenetre_ouverte() and m._colonne.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED
		var ev := InputEventKey.new()
		ev.keycode = KEY_ESCAPE
		ev.pressed = true
		root.push_input(ev)
		await process_frame
		check("« %s » : fenêtre ouverte, fermée par Échap" % e[0], ouverte and not e[1].visible and not m.fenetre_ouverte())

	# Paramètres : un changement est enregistré et relu.
	m.boutons["Paramètres"].pressed.emit()
	check("paramètres : plusieurs onglets", m.reglages.ONGLETS.size() >= 5, str(m.reglages.ONGLETS.keys()))
	m._regler("echelle", 1.2)
	await frames(2)
	check("un réglage est enregistré tout de suite", is_equal_approx(float(Preferences.lire(Preferences.charger(), "echelle", 1.0)), 1.2)
		and is_equal_approx(Preferences.Echelle.choisie, 1.2))
	m._regler("echelle", 1.0)
	m.fx.reduce = true   # « _regler » relit le réglage des animations
	m.reglages.fermer()

	# Nouvelle partie.
	var n = m.nouvelle
	m.boutons["Nouvelle partie"].pressed.emit()
	await process_frame
	check("étape 1 : deux systèmes au choix", n.etape == 0 and n._choix.size() == 2 and n.systeme == "solaire")
	n._choix[1].pressed.emit()
	n._suivant.pressed.emit()
	await process_frame
	check("étape 2 : trois difficultés, « Normale » d'avance", n.etape == 1 and n._choix.size() == 3 and n.difficulte == 1 and n.systeme == "aleatoire")
	var ambiances := []
	for i in 3:
		n._choix[i].pressed.emit()
		await frames(2)
		ambiances.append(n._mat.get_shader_parameter("difficulte"))
	check("l'ambiance change avec la difficulté", ambiances == [0.0, 1.0, 2.0], str(ambiances))
	n.reculer()
	await process_frame
	check("« Précédent » revient au système choisi", n.etape == 0 and n.visible and n._choix[1].button_pressed)
	n.avancer()
	n._choix[2].pressed.emit()
	await process_frame
	n._suivant.pressed.emit()
	var p = await _scene("Planete")
	check("la partie s'ouvre sur la vue d'ensemble", p._vise >= 0 and not Parties.courante.is_empty(), "corps visé %d" % p._vise)
	check("la partie garde ses choix", Parties.courante.systeme == "aleatoire" and int(Parties.courante.difficulte) == 2
		and p.sys.graine == int(Parties.courante.graine) and Registre.racine.begins_with(DOSSIER), str(Parties.courante))
	check("une partie enregistrée, sans ville", Parties.liste().filter(func(e): return not e.get("avant", false)).size() == 1)

	# Une ville : argent selon la difficulté, retour à l'accueil, puis « Continuer ».
	var sys := [int(Parties.courante.graine), int(Parties.courante.niveau)]
	var c := _carre(sys)
	Lien.demande = {"action": "fonder", "endroit": true, "graine": sys[0], "niveau": sys[1], "face": c.x, "x": c.y, "y": c.z, "taille": 64, "nom": "Ville d'essai", "systeme": sys}
	change_scene_to_file("res://bench/game_scene.tscn")
	var g = await _scene("GameScene")
	check("argent de départ de la difficulté choisie", is_equal_approx(g._money, 25000.0), str(g._money))
	g._set_speed(0.0)
	g._ui.open_pause()
	g._ui._to_main_menu()
	m = await _menu()
	var l: Array = Parties.liste().filter(func(e): return not e.get("avant", false))
	check("quitter enregistre la ville dans sa partie", l.size() == 1 and l[0].villes.size() == 1 and str(l[0].villes[0].nom) == "Ville d'essai", str(l))
	check("aucune partie ouverte à l'accueil", Parties.courante.is_empty() and Registre.racine == Parties.AVANT)
	check("« Continuer » nomme la ville", not m.boutons["Continuer"].disabled and "Ville d'essai" in m._info.text, m._info.text)
	m.boutons["Continuer"].pressed.emit()
	g = await _scene("GameScene")
	check("« Continuer » rouvre la ville", g._city_name == "Ville d'essai" and g.N == 64 and is_equal_approx(g._money, 25000.0) and Parties.id_courant() == str(l[0].id),
		"%s, %s €" % [g._city_name, g._money])
	g._set_speed(0.0)
	g._ui._to_main_menu()
	m = await _menu()

	# Charger, puis supprimer.
	m.boutons["Charger une partie"].pressed.emit()
	await process_frame
	check("la partie est dans la liste", _texte(m.charger.corps).contains("Ville d'essai") or _texte(m.charger.corps).contains("Système %d" % sys[0]), _texte(m.charger.corps).left(160))
	m.charger._supprimer_partie(l[0])
	await process_frame
	check("supprimer demande confirmation", m.confirmation.visible and DirAccess.dir_exists_absolute(DOSSIER + str(l[0].id)))
	m.confirmation._accepter()
	await frames(2)
	check("la partie est supprimée", not DirAccess.dir_exists_absolute(DOSSIER + str(l[0].id)))
	m.charger.fermer()


func _texte(n: Node) -> String:
	var s := ""
	if n is Label or n is Button:
		s += str(n.text) + " | "
	for c in n.get_children():
		s += _texte(c)
	return s


## Un carré constructible de la planète de départ.
func _carre(sys: Array) -> Vector3i:
	var gen := Gen.new(sys[0], sys[1])
	for k in 800:
		var c: Vector3i = gen.carre_de(Vector3(cos(k * 0.37), 0.25 + 0.3 * sin(k * 0.11), sin(k * 0.37)).normalized())
		if gen.resume_carre(c.x, c.y, c.z).terre > 55.0:
			return c
	return Vector3i(-1, 0, 0)


func _decor() -> void:
	Accueil.decor_actif = false
	var json := Decor.RACINE + "p%d_n%d/" % [Decor.GRAINE, Decor.NIVEAU]
	var avant := [FileAccess.get_md5(json + "planete.json"), FileAccess.get_md5(json + "ville_4_152_249.json")]
	change_scene_to_file("res://bench/accueil/accueil.tscn")
	var m = await _menu()
	var a := current_scene
	var d := Decor.new()
	a.add_child(d)
	while d.etat < d.LUNE:
		await process_frame
	check("départ de la Lune, sans texte ni touches de la planète", d.planete.vitrine
		and d.planete._hud.get_children().all(func(e): return not (e is Control) or not e.visible), str(d.planete._hud.get_children().filter(func(e): return e is Control and e.visible)))
	# Hauteur de la Terre au-dessus de l'horizon de la Lune (degrés), au début et à la fin.
	var lever := []
	for u in [0.0, 1.0]:
		var pos: Vector3 = d._pos_lune(d.T_LUNE * u)
		var v: Vector3 = pos - d._v3(d.planete._rel[d._lune])
		var horizon := -acos(d.planete.sys.corps[d._lune].rayon / v.length())
		lever.append(snappedf(rad_to_deg(asin((-pos.normalized()).dot(v.normalized())) - horizon), 0.1))
	check("la Terre se lève au-dessus de la Lune", absf(lever[0]) < 4.0 and lever[1] > lever[0] + 8.0, str(lever))
	d._t = d.T_LUNE - 0.1
	var h := INF
	var sauts := 0
	var monte := 0
	while d.etat < d.DESCENTE:
		await process_frame
		if d.etat == d.TRAJET:
			if d._log_h > h + 0.0001:
				monte += 1
			if h < INF and h - d._log_h > 0.12:
				sauts += 1
			h = d._log_h
			d._t += 0.03   # quatre fois plus vite environ
	check("trajet régulier vers la Terre", monte == 0 and sauts == 0, "%d remontées, %d sauts" % [monte, sauts])
	while d.etat < d.VILLE:
		await process_frame
		if d.descente and d.descente.jeu and d.etat < d.VILLE:
			d.descente.jeu.presse = true
	var g = d.jeu
	check("le quartier est là : %d bâtiments, %d habitants" % [g._bld.size(), g._pop], g._bld.size() > 500 and g._pop > 1000 and g._vitrine)
	await frames(5)
	check("ni interface, ni menu de la ville", not g._ui_layer.visible and not g._ui.visible and (g._ui._menu == null or not g._ui._menu.visible))
	check("rien ne s'enregistre", not g.autosave_enabled() and not g.planete_sauver() and g.absence_days() == 0)
	check("une journée du décor dure longtemps", is_equal_approx(g.day_cycle_s, d.JOURNEE) and g._hour > 6.0 and g._hour < 12.0, "%.1f h" % g._hour)
	# Chaque plan : la caméra bouge doucement, au-dessus du sol, hors des immeubles.
	var fautes := []
	for n in d.PLANS.size():
		for u in [0.0, 0.25, 0.5, 0.75, 1.0]:
			var q: Vector3 = (d.PLANS[n][1] as Vector3).lerp(d.PLANS[n][2], u)
			var dans := _dans_immeuble(g, q)
			if q.y < g._ground_h(q.x, q.z) + 3.0 or dans != "":
				fautes.append("plan %d à %d %% : %s" % [n, int(u * 100), dans])
	check("aucun plan ne traverse un immeuble", fautes.is_empty(), str(fautes))
	var fin := true
	for n in 3:   # les plans s'enchaînent
		d._plan_n = n
		d._t = float(d.PLANS[n][0]) - 0.02
		await frames(4)
		fin = fin and d._plan_n == n + 1
	check("les plans s'enchaînent", fin and d.etat == d.VILLE)
	# Quitter le décor pour une partie.
	m.depart.connect(d.fermer)
	m.nouvelle.lancee.emit("solaire", 0, Gen.SOL)
	var p = await _scene("Planete")
	await frames(3)
	check("le décor disparaît quand une partie s'ouvre", not is_instance_valid(a) and not is_instance_valid(d) and not is_instance_valid(g))
	check("la partie est dans son dossier", Registre.racine.begins_with(DOSSIER) and Parties.courante.systeme == "solaire" and not p.vitrine)
	check("le quartier du décor n'est pas modifié", avant == [FileAccess.get_md5(json + "planete.json"), FileAccess.get_md5(json + "ville_4_152_249.json")])


func _dans_immeuble(g, q: Vector3) -> String:
	for b in g._bld.values():
		var c: Vector3 = g._cell_pos(b.x + (b.w - 1) * 0.5, b.z + (b.d - 1) * 0.5)
		if absf(q.x - c.x) < b.w * 6.0 + 1.0 and absf(q.z - c.z) < b.d * 6.0 + 1.0 and q.y < float(b.get("h", 0.0)) + 3.0:
			return "immeuble de %d m en %s" % [int(b.get("h", 0.0)), Vector2i(b.x, b.z)]
	return ""
