extends SceneTree
## Prototype de planète (étape 3 de 10_PLANETE_ZOOM_CONTINU.md).
##
## Géométrie : nombre de carrés 6 × 4^L, rayon, aller-retour adresse → direction → adresse,
## inverse de la projection, écart de surface entre carrés (projection à angle égal).
## Génération : même graine → même relief ; graines différentes → reliefs différents ;
## part des terres plausible. Scène : zoom de l'orbite au sol puis retour (tuiles libérées),
## carré visé au centre de l'écran, durée de génération d'une tuile (indicative ici).
##     godot --headless --path . -s res://outils/tests/test_planete.gd

const Gen := preload("res://bench/planete/planete_gen.gd")

var ok := 0
var ko := 0
var p
var t := 0.0
var lance := false


func check(name: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", name, detail])


func frames(n: int) -> void:
	for k in n:
		await process_frame


func _initialize() -> void:
	_geometrie()
	_generation()
	p = (load("res://bench/planete/planete.tscn") as PackedScene).instantiate()
	root.add_child(p)


func _geometrie() -> void:
	for L in range(5, 9):
		var g = Gen.new(1, L)
		check("L=%d : %d carrés" % [L, g.nb_carres()], g.nb_carres() == 6 * (1 << L) * (1 << L))
		# Quart de méridien = 2^L carrés de 1 536 m.
		check("L=%d : rayon %.0f m" % [L, g.rayon], absf(g.rayon * PI * 0.5 - 1536.0 * (1 << L)) < 0.01)
	var g = Gen.new(7, 7)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var faux := 0
	for k in 3000:
		var f := rng.randi_range(0, 5)
		var x := rng.randi_range(0, g.carres_par_face() - 1)
		var y := rng.randi_range(0, g.carres_par_face() - 1)
		if g.carre_de(g.centre_carre(f, x, y)) != Vector3i(f, x, y):
			faux += 1
	check("aller-retour carré → direction → carré (3 000 tirages)", faux == 0, "%d faux" % faux)
	var err := 0.0
	for k in 3000:
		var d := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		var fst: Vector3 = Gen.face_de(d)
		err = maxf(err, (Gen.dir_de(int(fst.x), fst.y, fst.z) - d).length())
	check("projection inverse (3 000 directions)", err < 1e-5, "écart max " + str(err))
	# Surface relative des carrés : coin de face contre centre de face.
	var n := g.carres_par_face()
	var a_coin := _aire(0, 0, 0, n)
	var a_mil := _aire(0, n / 2, n / 2, n)
	var rap := maxf(a_coin, a_mil) / minf(a_coin, a_mil)
	check("carrés presque égaux (rapport des surfaces < 1,5)", rap < 1.5, "%.3f" % rap)


func _aire(f: int, x: int, y: int, n: int) -> float:
	var a: Vector3 = Gen.dir_de(f, float(x) / n, float(y) / n)
	var b: Vector3 = Gen.dir_de(f, float(x + 1) / n, float(y) / n)
	var c: Vector3 = Gen.dir_de(f, float(x) / n, float(y + 1) / n)
	return (b - a).cross(c - a).length()


func _generation() -> void:
	var a = Gen.new(1234)
	var b = Gen.new(1234)
	var c = Gen.new(1235)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var pareil := true
	var diff := 0
	for k in 200:
		var d := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		if a.altitude(d) != b.altitude(d) or a.couleur(d, a.altitude(d)) != b.couleur(d, b.altitude(d)):
			pareil = false
		if absf(a.altitude(d) - c.altitude(d)) > 1.0:
			diff += 1
	check("même graine, même planète", pareil and a.niveau == b.niveau)
	check("autre graine, autre relief", diff > 150, "%d points sur 200 diffèrent" % diff)
	var parts := []
	var bonnes := 0
	for s in range(1, 11):
		var g = Gen.new(s)
		var terre := 0
		for k in 400:
			var d := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
			if g.altitude(d) >= 0.0:
				terre += 1
		var part := terre / 400.0
		parts.append("%d:%d%%" % [s, int(part * 100)])
		if part > 0.15 and part < 0.85:
			bonnes += 1
	check("terres entre 15 et 85 % (10 graines)", bonnes >= 9, " ".join(parts))


func _process(dt: float) -> bool:
	t += dt
	if not lance and p != null and p.gen != null and t > 0.5:
		lance = true
		_scene()
	if t > 400.0:
		print("TEST délai dépassé")
		quit(1)
	return false


func _attendre() -> void:
	for k in 600:
		await process_frame
		if p.en_attente() == 0:
			break
	await frames(3)


func _scene() -> void:
	p.nouvelle_planete(4242, 6)
	var R: float = p.gen.rayon
	var d := Vector3(0.35, 0.42, 0.84).normalized()
	p.viser(d, R * 3.2)
	await _attendre()
	var orbite: int = p.nb_tuiles
	check("orbite : planète affichée", p.nb_visibles >= 6, "%d tuiles" % p.nb_visibles)
	var t0 := Time.get_ticks_msec()
	var pas := [R * 0.7, 60000.0, 9000.0, 2500.0, 500.0, 60.0]
	var max_vis := 0
	for r in pas:
		p.viser(d, r, 0.5)
		await _attendre()
		max_vis = maxi(max_vis, p.nb_visibles)
	var duree := Time.get_ticks_msec() - t0
	var sol: int = p.nb_tuiles
	check("descente jusqu'au sol, plus aucune tuile en attente", p.en_attente() == 0)
	check("au sol : niveau le plus fin atteint (L + 3)", _niveau_max_affiche() == p.gen.niveau + 3, "niveau %d" % _niveau_max_affiche())
	check("tuiles affichées raisonnables (< 900)", max_vis < 900, "%d au plus" % max_vis)
	var vp: Vector2 = root.get_viewport().get_visible_rect().size
	var ad: Vector3i = p._carre_sous(vp * 0.5)
	check("carré visé au centre = carré du point visé", ad == p.gen.carre_de(d), "%s / %s" % [ad, p.gen.carre_de(d)])
	p.choisir(ad)
	check("carré choisi gardé", p._choix == ad)
	p.viser(d, R * 3.2)
	await _attendre()
	await frames(5)
	check("retour en orbite : tuiles du sol libérées", p.nb_tuiles <= orbite + 20, "%d au sol, %d après retour (orbite %d)" % [sol, p.nb_tuiles, orbite])
	# Durée de génération d'une tuile (indicatif : machine de travail sans carte graphique).
	var tt := Time.get_ticks_usec()
	for k in 20:
		var tu = p._tuile(0, 9, k, 3)
		p._generer(tu)
		p._liberer(tu)
	var par := (Time.get_ticks_usec() - tt) / 20000.0
	print("TEST info : descente orbite → sol %d ms ; une tuile %.2f ms" % [duree, par])
	check("une tuile générée en moins de 20 ms (ici)", par < 20.0, "%.2f ms" % par)
	print("TEST PLANETE : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)


func _niveau_max_affiche() -> int:
	var m := 0
	var pile: Array = p._racines.duplicate()
	while not pile.is_empty():
		var tu = pile.pop_back()
		if tu.mi and tu.mi.visible:
			m = maxi(m, tu.niv)
		pile.append_array(tu.enfants)
	return m
