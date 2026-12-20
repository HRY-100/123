extends SceneTree
## Test R1-02 : la vue du monde (sans écran) : cartes voisines, villes, routes, zoom
## carte → planète → carte, changement de carte affichée et tour de la planète.
## godot --headless --path . -s res://outils/tests/test_vue_monde.gd
var ok := 0
var ko := 0


func check(nom: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", nom, detail])


func _initialize() -> void:
	var t := Time.get_ticks_msec()
	var s = (load("res://scenes/monde.tscn") as PackedScene).instantiate()
	root.add_child(s)
	for i in 5:
		await process_frame
	var ms := Time.get_ticks_msec() - t
	check("R1-02a la scène se charge", s.sim != null and s.niveau == "carte", "(%d ms)" % ms)
	check("R1-02b carte visée + 8 voisines affichées", s.morceaux_affiches() == 9, "(%d)" % s.morceaux_affiches())
	check("R1-02c la carte affichée est simulée en détail", s.sim.villes[1].detaillee and not s.sim.villes[0].detaillee)
	check("R1-02d villes et routes présentes", s._objets_villes.size() == 3 and s._objets_routes.size() == 2)

	# Le temps passe : 1 mois = 5 s à vitesse 1
	var m0: int = s.sim.mois
	s._process(5.01)
	check("R1-02e un mois passe en 5 s", s.sim.mois == m0 + 1)
	s.pause = true
	s._process(30.0)
	check("R1-02f pause", s.sim.mois == m0 + 1)
	s.pause = false

	# Changer de carte en se déplaçant
	var va: Ville = s.sim.villes[0]
	s.focus = Vector3((va.cellule.x + 0.5) * Planete.TAILLE_CASE, 0, (va.cellule.y + 0.5) * Planete.TAILLE_CASE)
	s._mettre_a_jour_morceaux()
	check("R1-02g en allant chez Aube, sa carte passe en détail", s.carte_focus == va.carte and va.detaillee and not s.sim.villes[1].detaillee)

	# Zoom jusqu'à la planète, puis retour
	for k in 40:
		s.zoomer(1.0 / 0.88)
		if s.niveau == "planete":
			break
	check("R1-02h en dézoomant on passe à la planète", s.niveau == "planete" and s._monde_loin.visible and not s._monde_pres.visible)
	var ll_attendu := Planete.cellule_vers_lonlat(va.cellule.x + 0.5, va.cellule.y + 0.5)
	check("R1-02i la planète s'oriente sur la carte qu'on quittait", s.lonlat_planete.distance_to(ll_attendu) < 3.0)
	s.deplacer(Vector2(-0.5, 0))
	for k in 40:
		s.zoomer(0.88)
		if s.niveau == "carte":
			break
	check("R1-02j en zoomant on revient de près", s.niveau == "carte" and s._monde_pres.visible and not s._monde_loin.visible)
	var c_retour := Planete.carte_de_cellule(s.focus.x / Planete.TAILLE_CASE, s.focus.z / Planete.TAILLE_CASE)
	check("R1-02k on redescend sur la carte visée depuis la planète", s.carte_focus == c_retour and s.morceaux_affiches() >= 6)

	# Clic sur la planète : on descend sur la carte cliquée
	s.passer_a_planete()
	var centre: Vector2 = root.get_visible_rect().size * 0.5
	var ll = s.lonlat_sous_ecran(centre)
	check("R1-02l le centre de l'écran vise la planète", ll != null and (ll as Vector2).distance_to(s.lonlat_planete) < 1.0)

	# Tour de la planète : traverser la longitude 180°
	s.passer_a_carte(Vector2(179.9, 0.0))
	var avant: Vector2i = s.carte_focus
	s.deplacer(Vector2(0.05, 0))   # ≈ 17 cellules vers l'est
	check("R1-02m on fait le tour de la planète (colonne 7 → 0)", avant.x == 7 and s.carte_focus.x == 0 and s.morceaux_affiches() <= 9)

	print("RÉSUMÉ test_vue_monde : %d OK, %d ÉCHEC" % [ok, ko])
	quit(0 if ko == 0 else 1)
