extends SceneTree
## Optimisations reprises de CITÉ (version cite-baseline_v1.0-optimisation) : qualité graphique, cadence au repos, secours,
## sondage, journée découpée (économie et ménages).
## godot --headless --path . -s res://outils/tests/test_optimisation.gd
## Doit finir par « TEST optimisation : N réussis, 0 échecs ».
const VilleRef = preload("res://outils/tests/ville_ref.gd")
const Cadence = preload("res://bench/cadence.gd")
const CFG := "user://parametres_test_optimisation.cfg"

var g
var ok := 0
var ko := 0


func check(name: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", name, detail])


func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)
	while not g._booted:
		await process_frame
	await VilleRef.build(g)
	g._set_speed(0.0)
	_qualite()
	await _parametres()
	await _cadence()
	_secours()
	_sondage()
	await _journee()
	print("TEST optimisation : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)


## Réglages lus en mémoire seulement : le fichier du joueur n'est pas écrit par ce test.
func _regler(cles: Dictionary) -> void:
	g._ui._cfg = ConfigFile.new()
	for k in cles:
		g._ui._cfg.set_value("jeu", k, cles[k])
	g._ui._apply_settings()


## La fenêtre tient dans l'écran, « Terminé » compris (toutes les tailles : test_interface).
func _parametres() -> void:
	var dehors := []
	var taille := root.size
	for e in [[Vector2i(1920, 1080), 1.0], [Vector2i(1920, 1080), 1.2], [Vector2i(1280, 720), 1.0]]:
		root.size = e[0]
		await process_frame
		g._ui._cfg.set_value("jeu", "echelle", e[1])
		g._ui._apply_scale()
		await process_frame
		g._ui.open_settings()
		for k in 10:
			await process_frame
		if not root.get_visible_rect().encloses(g._ui._settings.cadre.get_global_rect()):
			dehors.append(e)
	check("paramètres : la fenêtre tient dans l'écran", dehors.is_empty(), "(hors de l'écran : %s)" % str(dehors))
	g._ui._close_settings()
	root.size = taille
	_regler({})


func _effets() -> Array:
	return [g._env.ssr_enabled, g._env.ssil_enabled, g._env.ssao_enabled]


func _qualite() -> void:
	var d = g._diag
	var vp: Viewport = g.get_viewport()
	d._regle = false
	_regler({})
	check("réglages d'origine : niveau 0, 2×, tous les effets, 100 %", d.quality == 0 and vp.msaa_3d == Viewport.MSAA_2X
		and _effets() == [true, true, true] and is_equal_approx(vp.scaling_3d_scale, 1.0))
	d.apply_quality(6)
	g._ui._cfg.set_value("jeu", "son_general", 2)
	g._ui._apply_settings()
	check("changer le volume ne remet pas les effets coupés", d.quality == 6 and vp.msaa_3d == Viewport.MSAA_DISABLED
		and _effets() == [false, false, false] and is_equal_approx(vp.scaling_3d_scale, 0.8))
	d.apply_quality(7)
	check("niveau 7 : 67 %, agrandi par FSR", d.quality == 7 and is_equal_approx(vp.scaling_3d_scale, 0.67) and vp.scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR)
	_regler({"qualite_auto": false})
	check("qualité automatique coupée : tout est rendu", d.quality == 0 and not d.auto_quality and _effets() == [true, true, true]
		and vp.msaa_3d == Viewport.MSAA_2X and is_equal_approx(vp.scaling_3d_scale, 1.0) and vp.scaling_3d_mode == Viewport.SCALING_3D_MODE_BILINEAR)
	_regler({"qualite_auto": true, "qualite_niveau": 4})
	check("qualité automatique remise : le dernier niveau est repris", d.quality == 4 and d.auto_quality)
	d._regle = false
	d.quality = 0
	_regler({"qualite_niveau": 5})
	check("nouvelle ville : départ au dernier niveau gardé", d.quality == 5 and vp.msaa_3d == Viewport.MSAA_DISABLED)
	d._regle = false
	_regler({"ssr": false, "ssil": false, "ssao": false, "resolution": 1, "msaa": 0})
	check("options du joueur au niveau 0", d.quality == 0 and _effets() == [false, false, false] and is_equal_approx(vp.scaling_3d_scale, 0.8) and vp.msaa_3d == Viewport.MSAA_DISABLED)
	_regler({"resolution": 0})
	d.apply_quality(6)
	check("la qualité automatique ne remonte pas une résolution choisie plus basse", is_equal_approx(vp.scaling_3d_scale, 0.67))
	# Remontée : à 60 images par seconde limitées, l'image dure 16,7 ms même si la carte est libre.
	d.apply_quality(0)
	Engine.max_fps = 60
	d._gpu.assign([5.0])
	d._cpu.assign([4.0])
	check("de la réserve à 60 images par seconde : la qualité peut remonter", d._marge(16.7, d._cible_ms()))
	d._gpu.assign([15.0])
	check("carte occupée : elle ne remonte pas", not d._marge(16.7, d._cible_ms()))
	Engine.max_fps = 30
	check("limite de 30 images par seconde : 33 ms n'est pas une lenteur", d._cible_ms() * 1.11 > 33.4, "(%.1f ms)" % d._cible_ms())
	Engine.max_fps = 60
	_regler({})


func _cadence() -> void:
	var c = g._cadence
	g._ui._close_menu()
	g._set_speed(0.0)
	g._flan.exit()
	g._goal_dist = g._dist_cam
	g._goal_target = g._target
	while not g._dirty.is_empty():
		await process_frame
	Engine.max_fps = 60
	Cadence.actif = true
	c._geste_ms = Time.get_ticks_msec() - 5000
	await process_frame
	await process_frame
	check("pause sans geste : 30 images par seconde, qualité automatique suspendue", c.repos and Engine.max_fps == 30 and g._diag._au_repos)
	g._effects_acc = 1.0
	for k in 60:
		await process_frame
	g._effects_acc = 1.0
	await process_frame
	check("effets de la ville : un tour, puis plus rien au repos", g._fx_faits and g._fx_step == -1)
	c._input(InputEventMouseMotion.new())
	check("un geste rend la cadence du joueur", not c.repos and Engine.max_fps == 60 and not g._diag._au_repos)
	c._geste_ms = Time.get_ticks_msec() - 5000
	await process_frame
	await process_frame
	var r0: bool = c.repos
	g._set_minimized(true)
	var m := Engine.max_fps
	g._set_minimized(false)
	check("fenêtre réduite pendant le repos : 20, puis la limite du joueur", r0 and m == g.MIN_FPS and Engine.max_fps == 60)
	g._set_speed(1.0)
	c._geste_ms = Time.get_ticks_msec() - 5000
	await process_frame
	await process_frame
	check("partie en marche : cadence normale", not c.repos and Engine.max_fps == 60)
	g._set_speed(0.0)
	Cadence.actif = false
	Engine.max_fps = 0


func _secours() -> void:
	var d = g._dispatch
	d.reset()
	for k in 30:
		d._new([d.T_MED, d.T_FIRE][k % 2], g._bld.keys()[k * 7], int(g._bld[g._bld.keys()[k * 7]].road), [d.K_AMB if k % 2 == 0 else d.K_FIRE, d.K_POLICE])
	var pareil := 0
	var casernes := 0
	for inc in d.incidents:
		for kd in [d.K_FIRE, d.K_AMB, d.K_POLICE]:
			d._releve = false
			var a: int = d._station(kd, int(inc.cell))
			var ha: bool = d._has_station(kd)
			d._relever()
			pareil += int(d._station(kd, int(inc.cell)) == a and d._has_station(kd) == ha)
			casernes += int(a >= 0)
			d._releve = false
	check("secours : même caserne avec et sans relevé", pareil == 90 and casernes > 0, "(%d sur 90, %d trouvées)" % [pareil, casernes])
	d.reset()


func _sondage() -> void:
	var p = g._politics
	g._clock.run_days(2)
	var c: Array = p.candidates()
	var q_assoc := {}
	for b in g._bld.values():
		if int(b.kind) == 32:
			q_assoc[g._quarter(int(b.z) * g.N + int(b.x))] = true
	p._noter_assoc()
	var egal := true
	for q in 64:
		var rapide: bool = p._has_assoc(q)
		egal = egal and rapide == q_assoc.has(q)
	p._assoc_q = null
	for q in 64:
		egal = egal and p._has_assoc(q) == q_assoc.has(q)
	var r: Dictionary = p.tally(c)
	check("sondage : associations relevées une fois, mêmes quartiers, relevé rendu", egal and p._assoc_q == null and r.parts.size() == c.size(), "(%d quartiers)" % q_assoc.size())


func _journee() -> void:
	var e = g._economy
	var clock = g._clock
	clock.run_days(2)
	clock.trace_on = true
	clock.trace = PackedStringArray()
	clock.remise_a_zero_mesures()
	# Une journée par petits pas : au plus une longue étape par image, un bâtiment démoli entre deux.
	g._time += g.day_cycle_s
	var tours := 0
	var avant: int = e.count
	var partiel := false
	var demolis := 0
	g.set_process(false)   # seule cette boucle fait avancer l'horloge
	while tours == 0 or clock.pending() > 0:
		clock.advance(1)
		tours += 1
		if clock.pending() > 0 and not e._jour.is_empty():
			partiel = partiel or (e.count != avant and int(e._jour.count) != e.count)
			var f: Array = e.firms.values()
			if demolis < 4:
				g._remove_building(int(f[(tours * 13) % f.size()].bld))
				demolis += 1
		await process_frame
	g.set_process(true)
	var n_eco := 0
	var n_men := 0
	for t in clock.trace:
		n_eco += int(t.contains(":économie "))
		n_men += int(t.contains(":ménages "))
	check("journée découpée : 8 étapes d'économie et 4 de ménages, une par image", n_eco == e.PARTS and n_men == g._citizens.PARTS and tours >= n_eco + n_men, "(%d, %d, %d images)" % [n_eco, n_men, tours])
	check("démolitions pendant la journée : le calcul va au bout", demolis == 4 and e._jour.is_empty() and e._rec.is_empty())
	check("totaux des entreprises jamais partiels", not partiel and e.count > 0, "(%d entreprises)" % e.count)
	var postes := true
	for f in e.firms.values():
		var h := 0
		for pid in f.staff:
			h += int(g._citizens._pid_idx.has(pid))
		postes = postes and h == (f.staff as Array).size()
	check("chaque titulaire existe après une journée coupée", postes)
	g._time += g.day_cycle_s
	clock.advance(1)
	clock.advance(1)
	var reste: int = clock.pending()
	clock.flush()
	check("sauvegarde en cours de journée : la journée est terminée d'abord", reste > 0 and clock.pending() == 0 and e._jour.is_empty())
	clock.trace_on = false
