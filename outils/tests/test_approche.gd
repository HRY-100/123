extends "res://outils/tests/test_memoire.gd"
## Zoom rapide : la ville vers laquelle le joueur zoome se prépare dès 60 km (moins sur un petit
## astre), sans rien changer à l'écran avant 20 km ; tout ce que le joueur demande passe avant.
## Lancer : godot --headless --path . -s res://outils/tests/test_approche.gd
## PART=1 ou 2 : une moitié du test.

const ACCUEIL := "res://bench/accueil/accueil.tscn"


func _suite() -> void:
	await attendre(func(): return _ville() != null)
	var g = _ville()
	await images(20)
	Raccord.garder = false   # la ville se relit vraiment à chaque fois
	var p = (await monter(g))[0]
	var haut := Descente.seuil(p.gen.rayon)
	check("hauteur de préparation : 60 km au plus, 20 km au moins", Descente.seuil(300000.0) == 60000.0 and Descente.seuil(10000.0) == 20000.0 and haut > 40000.0 and haut < 60000.0, "%.0f m ici" % haut)
	var part := OS.get_environment("PART")
	if part != "2":
		p = await _silence(p, haut)
	if part != "1":
		await _demandes(p, haut)
	print("TEST APPROCHE : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)


func au_dessus(p, c: Vector3i, h: float) -> void:
	p.viser(p.gen.centre_carre(c.x, c.y, c.z), h)
	p.choisir(Vector3i(-1, -1, -1))
	await images(5)


func _silence(p, haut: float) -> Node:
	await au_dessus(p, A, haut * 0.9)
	await images(60)
	check("arrivé là sans zoomer : rien ne se prépare", p.descente == null)
	p._zoom(1.05)
	await images(5)
	check("le joueur s'éloigne : rien ne se prépare", p.descente == null)
	await au_dessus(p, A, haut * 1.3)
	p._zoom(0.85)
	await images(5)
	check("trop haut : rien ne se prépare", p.descente == null, "%.0f m" % p._recul_but)
	p._zoom(0.8)
	await images(3)
	check("il zoome vers la ville : elle se prépare en silence", p.descente != null and not p.descente.engagee and not p.descente.choisie, "%.0f m" % p._recul_but)
	check("… textes, liste et choix inchangés", p._info.visible and p._aide.visible and not p._panneau.visible and p._choix.x < 0 and not p._b_renoncer.visible)
	var d0: Vector3 = p._dir
	p._deplacer(0.02, 0.01)
	var d1: Vector3 = p._dir
	for k in 3:
		p._zoom(0.95)
	await images(40)
	check("… la vue ne glisse pas vers elle", p._dir.angle_to(d1) < 1e-6 and d1.angle_to(d0) > 1e-5)
	await attendre(func(): return p.descente.etat == Descente.PRETE)
	var h0: float = p._recul_but
	await images(120)
	check("prête : la planète reste, la ville est à l'arrêt", p.descente.etat == Descente.PRETE and absf(p._recul - h0) < h0 * 0.01 and not p.descente.jeu.can_process() and p._aide.visible)
	while p._recul_but > Descente.SEUIL:
		p._zoom(0.9)
	await images(4)
	check("sous 20 km : textes effacés, c'est la ville choisie", p.descente != null and p.descente.engagee and not p._aide.visible and not p._panneau.visible and p._choix == A)
	while p._recul_but < Descente.SEUIL * 1.3:
		p._zoom(1.1)
	await images(4)
	check("il remonte : textes revenus, la ville reste prête", p.descente != null and p.descente.etat == Descente.PRETE and not p.descente.engagee and p._aide.visible and p._panneau.visible)
	while p._recul_but < haut * 1.3:
		p._zoom(1.1)
	await attendre(func(): return p.descente == null)
	check("bien plus haut : la préparation est rendue", p.descente == null and p._recul_but > haut)
	while p._recul_but > haut * 0.8:
		p._zoom(0.9)
	await attendre(func(): return p.descente != null and p.descente.etat == Descente.PRETE)
	var t := Time.get_ticks_msec()
	while is_instance_valid(p) and p.is_inside_tree():
		p._zoom(0.9)
		await process_frame
	await attendre(func(): return _ville() != null)
	check("le joueur arrive sans attendre", _ville() != null and Time.get_ticks_msec() - t < 4000, "%d ms" % (Time.get_ticks_msec() - t))
	return (await monter(_ville()))[0]


func _demandes(p, haut: float) -> void:
	# Un terrain vide est choisi : la ville voisine ne prend pas sa place.
	var vide := Vector3i(A.x, A.y + 2 if A.y < 60 else A.y - 2, A.z)
	await au_dessus(p, vide, haut * 0.8)
	p.choisir(vide)
	p._zoom(0.95)
	await images(10)
	check("terrain à fonder choisi : la ville voisine ne se prépare pas", p.descente == null and p._choix == vide)
	# La ville se prépare ; le joueur choisit un autre terrain et y fonde : sa demande suit.
	await au_dessus(p, A, haut * 0.8)
	p._zoom(0.95)
	await attendre(func(): return p.descente != null and p.descente.etat == Descente.PREPARATION and p.descente.jeu._ui != null)
	p.choisir(vide)
	check("autre terrain choisi pendant la préparation : elle s'arrête", p.descente.etat == Descente.RENONCE and p._choix == vide and p._panneau.visible)
	p.fonder()
	check("fonder aussitôt : la demande est gardée et annoncée", p._ensuite.size() == 2 and p._b_renoncer.visible and p._b_renoncer.text.contains("prépare"))
	check("… et suit dès que possible", await attendre(func(): return p.descente != null and p.descente.choisie and p.descente.carre == vide) and p._ensuite.is_empty() and not p._aide.visible)
	p.descente.renoncer()
	await attendre(func(): return p.descente == null)
	check("renoncer : rien n'est fondé", p.villes().size() == 1 and p._aide.visible)
	# Demande gardée puis annulée.
	await au_dessus(p, A, haut * 0.8)
	p._zoom(0.95)
	await attendre(func(): return p.descente != null and p.descente.etat == Descente.PREPARATION and p.descente.jeu._ui != null)
	p.choisir(vide)
	p.fonder()
	p._b_renoncer.pressed.emit()
	await attendre(func(): return p.descente == null)
	await images(20)
	check("demande annulée : rien ne suit", p.descente == null and p._ensuite.is_empty() and not p._b_renoncer.visible)
	# Le bouton « Entrer » pendant la préparation silencieuse de la même ville.
	await au_dessus(p, A, haut * 0.8)
	p._zoom(0.95)
	await attendre(func(): return p.descente != null)
	var d: Node = p.descente
	p.choisir(A)
	check("la ville qui se prépare peut être choisie", p._panneau.visible and p._b_entrer.visible and p.descente == d and d.etat != Descente.RENONCE)
	p.entrer()
	check("Entrer : la même préparation continue, pour le joueur", p.descente == d and d.choisie and d.engagee and not p._panneau.visible)
	p._renoncer()
	await attendre(func(): return p.descente == null)
	# Relier pendant la préparation : elle s'arrête, la route sera comptée à l'ouverture.
	await au_dessus(p, A, haut * 0.8)
	p._zoom(0.95)
	await attendre(func(): return p.descente != null)
	p.choisir(A)
	p.commencer_relier()
	check("relier : la préparation s'arrête", p.descente.etat == Descente.RENONCE and p._relier_de == A)
	p.annuler()
	await attendre(func(): return p.descente == null)
	# Tab montre une ville de haut : rien ne se prépare avant que le joueur zoome.
	p.ville_suivante()
	await images(10)
	check("ville suivante : rien ne se prépare sans zoom", p.descente == null and p._choix == A)
	# Retour à l'accueil pendant la préparation.
	p._zoom(0.95)
	await attendre(func(): return p.descente != null and p.descente.etat == Descente.PREPARATION and p.descente.jeu._ui != null)
	var j = p.descente.jeu
	p.quitter_vers_accueil()
	await attendre(func(): return current_scene != null and current_scene.scene_file_path == ACCUEIL)
	await images(30)
	check("accueil pendant la préparation : tout est rendu", not is_instance_valid(j) and not is_instance_valid(p) and root.get_node_or_null("Descente") == null and not root.disable_3d)
	# Retour à l'accueil depuis une ville, planète ouverte derrière elle.
	Descente.Lien.demande = {"action": "entrer", "graine": GRAINE, "niveau": NIV, "face": A.x, "x": A.y, "y": A.z, "systeme": [GRAINE, NIV]}
	change_scene_to_file("res://bench/game_scene.tscn")
	await attendre(func(): return _ville() != null)
	var g = _ville()
	g._goal_dist = 900.0   # enregistrée de haut
	while g._goal_dist < 1500.0:
		g._zoomer(1.14)
	await attendre(func(): return g.remontee.etat == Remontee.PRETE)
	g._ui._to_main_menu()
	await attendre(func(): return current_scene != null and current_scene.scene_file_path == ACCUEIL)
	await images(30)
	check("accueil depuis la ville : la planète ouverte derrière est rendue", not is_instance_valid(g) and root.get_node_or_null("Remontee") == null and not root.disable_3d)
