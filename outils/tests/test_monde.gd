extends SceneTree
## Test R1-01 : planète, cartes, raccord des bords, villes, routes entre cartes et
## simulation détaillée / résumée. Sans affichage.
## godot --headless --path . -s res://outils/tests/test_monde.gd
var ok := 0
var ko := 0


func check(nom: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", nom, detail])


func _initialize() -> void:
	var p := Planete.new(1)
	var p_bis := Planete.new(1)
	var p_autre := Planete.new(2)

	# Planète et cartes
	check("R1-01a 32 cartes (8 × 4)", Planete.COLONNES * Planete.LIGNES == 32)
	var c1 := p.carte(Vector2i(3, 1))
	check("R1-01b même graine = même relief", c1.hauteurs == p_bis.carte(Vector2i(3, 1)).hauteurs and c1.terrains == p_bis.carte(Vector2i(3, 1)).terrains)
	check("R1-01c autre graine = autre relief", c1.hauteurs != p_autre.carte(Vector2i(3, 1)).hauteurs)
	var terre := 0.0
	for j in Planete.LIGNES:
		for i in Planete.COLONNES:
			terre += p.carte(Vector2i(i, j)).part_terre()
	terre /= 32.0
	check("R1-01d terres et mers (25 à 65 % de terre)", terre > 0.25 and terre < 0.65, "(%d %%)" % int(terre * 100))

	# Raccord des bords : est/ouest, nord/sud et tour de la planète (colonne 7 → colonne 0)
	var est_ok := true
	var sud_ok := true
	var tour_ok := true
	var N := Planete.CELLULES
	for k in N + 1:
		if p.carte(Vector2i(3, 1)).hauteur_point(N, k) != p.carte(Vector2i(4, 1)).hauteur_point(0, k):
			est_ok = false
		if p.carte(Vector2i(3, 1)).hauteur_point(k, N) != p.carte(Vector2i(3, 2)).hauteur_point(k, 0):
			sud_ok = false
		if absf(p.carte(Vector2i(7, 2)).hauteur_point(N, k) - p.carte(Vector2i(0, 2)).hauteur_point(0, k)) > 1e-5:
			tour_ok = false
	check("R1-01e bord est = bord ouest de la voisine", est_ok)
	check("R1-01f bord sud = bord nord de la voisine", sud_ok)
	check("R1-01g la planète fait le tour (colonne 7 → 0)", tour_ok)
	check("R1-01h voisines (milieu : 8, rangée du haut : 5)", Planete.voisines(Vector2i(3, 1)).size() == 8 and Planete.voisines(Vector2i(0, 0)).size() == 5 and Planete.voisines(Vector2i(0, 0)).has(Vector2i(7, 1)))

	# Conversions
	var aller_retour := true
	for g in [Vector2(0, 0), Vector2(517.5, 200.25), Vector2(1023, 511)]:
		var r := Planete.lonlat_vers_cellule(Planete.cellule_vers_lonlat(g.x, g.y))
		if r.distance_to(g) > 1e-3:
			aller_retour = false
	check("R1-01i cellule ↔ longitude/latitude", aller_retour)
	check("R1-01j carte d'une cellule (repli en longitude)", Planete.carte_de_cellule(-1, 10) == Vector2i(7, 0) and Planete.carte_de_cellule(129, 300) == Vector2i(1, 2))

	# Départ : trois villes sur trois cartes voisines, reliées par des routes
	var t := Time.get_ticks_msec()
	var sim := SimulationMonde.creer_depart(p)
	var ms := Time.get_ticks_msec() - t
	check("R1-01k départ créé (3 villes, 2 routes)", sim != null and sim.villes.size() == 3 and sim.routes.size() == 2, "(%d ms)" % ms)
	if sim == null:
		_fin()
		return
	var cartes_dist := {}
	for v in sim.villes:
		cartes_dist[v.carte] = true
	check("R1-01l villes sur trois cartes différentes", cartes_dist.size() == 3)

	# Routes entre cartes
	var r0: Route = sim.routes[0]
	var contigu := true
	for k in range(1, r0.chemin.size()):
		var d := r0.chemin[k] - r0.chemin[k - 1]
		var dx := absi(d.x)
		if dx == Planete.largeur_globale() - 1:
			dx = 1
		if dx > 1 or absi(d.y) > 1:
			contigu = false
	check("R1-01m tracé continu de ville à ville", contigu and r0.chemin[0] == r0.a.cellule and r0.chemin[-1] == r0.b.cellule)
	check("R1-01n point de passage entre les deux cartes", r0.passages.size() >= 1 and r0.passages[0]["de"] == r0.a.carte and r0.passages[-1]["vers"] == r0.b.carte)
	var pas_eau := true
	for g in r0.chemin:
		var c := p.carte(Planete.carte_de_cellule(g.x, g.y))
		if c.terrain(g.x - c.origine_globale().x, g.y - c.origine_globale().y) == Planete.Terrain.EAU:
			pas_eau = false
	check("R1-01o la route évite l'eau", pas_eau)
	var loin := Ville.new(99, "Loin", Vector2i(sim.villes[0].cellule.x + 3 * Planete.CELLULES, sim.villes[0].cellule.y), p)
	check("R1-01p pas de route entre cartes non voisines", Route.tracer(p, sim.villes[0], loin) == null)

	# Simulation : détaillée (carte affichée) contre résumée
	var sim_d := SimulationMonde.creer_depart(Planete.new(1))
	var sim_r := SimulationMonde.creer_depart(Planete.new(1))
	sim_r.mode_resume_force = true
	sim_r.definir_carte_affichee(Vector2i(-1, -1))
	for v in sim_d.villes:
		v.detaillee = true
	t = Time.get_ticks_msec()
	for m in 120:
		sim_d.avancer_mois()
	var ms_d := Time.get_ticks_msec() - t
	t = Time.get_ticks_msec()
	for m in 120:
		sim_r.avancer_mois()
	var ms_r := Time.get_ticks_msec() - t
	var ecart := absf(sim_d.population_totale() - sim_r.population_totale()) / sim_d.population_totale()
	check("R1-01q résumé ≈ détaillé après 10 ans (écart < 5 %)", ecart < 0.05, "(%.1f %% ; %d contre %d hab.)" % [ecart * 100, sim_d.population_totale(), sim_r.population_totale()])
	check("R1-01r la population croît quand la nourriture suffit", sim_d.population_totale() > 300.0 * 1.3)
	check("R1-01s le résumé ne coûte pas plus cher", ms_r <= ms_d + 5, "(%d ms contre %d ms)" % [ms_r, ms_d])

	# Passage de résumé à détaillé : rattrapage des mois en retard
	var sim_c := SimulationMonde.creer_depart(Planete.new(1))
	var v_loin: Ville = sim_c.villes[0]
	for m in 7:
		sim_c.avancer_mois()
	var en_retard := v_loin.mois_maj
	sim_c.definir_carte_affichee(v_loin.carte)
	check("R1-01t une ville affichée rattrape les mois résumés", en_retard == 0 and v_loin.mois_maj == 7 and v_loin.detaillee)

	# Transport par la route et route coupée
	var sim_t := SimulationMonde.creer_depart(Planete.new(1))
	var va: Ville = sim_t.villes[0]
	var vb: Ville = sim_t.villes[1]
	va.stock = 2000.0
	vb.stock = 0.0
	sim_t.avancer_mois()
	check("R1-01u la route transporte la nourriture vers la ville pauvre", sim_t.routes[0].transporte_dernier_mois > 0.0 and vb.stock > 0.0)
	var sim_k := SimulationMonde.creer_depart(Planete.new(1))
	for r in sim_k.routes:
		r.coupee = true
	sim_k.villes[1].stock = 0.0
	sim_k.villes[1].population = 2000.0
	sim_k.villes[0].stock = 5000.0
	sim_k.avancer_mois()
	check("R1-01v route coupée : pas de transport, pénurie", sim_k.routes[0].transporte_dernier_mois == 0.0 and sim_k.villes[1].penurie)
	_fin()


func _fin() -> void:
	print("RÉSUMÉ test_monde : %d OK, %d ÉCHEC" % [ok, ko])
	quit(0 if ko == 0 else 1)
