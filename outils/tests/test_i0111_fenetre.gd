extends SceneTree
## Intervention I-01-11 : fenêtre réduite (décision P7-D6 A, 07_02 T-PERF-07).
##
## Trois périodes sur la ville de test ville_8 (4 217 habitants), vitesse × 1 : A au premier
## plan (60 images par seconde au plus), B fenêtre réduite (état imposé par min_forced : pas de
## gestionnaire de fenêtres ici), C de nouveau au premier plan (témoin de la variation
## naturelle). Dans les deux modes : réglages réduits puis rétablis, qualité automatique non
## touchée, au plus 20 images par seconde mesurées fenêtre réduite.
##
## Sans affichage (--headless) : périodes d'une journée de jeu entière, sans coût de rendu ;
## 9 journées en alternance (environ 20 minutes), la congestion variant beaucoup d'un jour à l'autre.
## Contrôles (décision D-7 A) : même vitesse de jeu (± 3 %), même cadence du trafic (calculs par
## seconde, ± 1 %) et même pas du trafic (± 1 %) qu'à 60 images par seconde. La congestion du jour
## (part des voitures à l'arrêt) varie de 6 à 18 % d'une journée à l'autre : ses moyennes sont
## seulement notées, sans verdict. La charge du processeur est seulement notée.
## Avec affichage (écran virtuel, rendu logiciel) : périodes de 60 s réelles ; contrôle : charge
## du processeur au moins 50 % plus basse réduite. Le rendu logiciel est bien plus lent qu'une
## carte graphique (environ 1 image par seconde ici) : ce chiffre est indicatif ; le critère
## [PI] se juge sur le PC du propriétaire (outils/mesure_fenetre.ps1).
##     godot --headless --path . -s res://outils/tests/test_i0111_fenetre.gd
##     xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . -s res://outils/tests/test_i0111_fenetre.gd
## Option « -- --vitesse 40 » (accord du propriétaire, 15 déc.) : vitesse de jeu des périodes,
## × 1 par défaut. Sans affichage, une journée dure alors 3 s au lieu de 2 min : essai rapide,
## les mesures ne sont plus celles du critère (vitesse × 1).

const FIXTURES := "res://outils/tests/sauvegardes_v10/"
const PAIRES_EN_PLUS := 3   # sans affichage : 3 paires (réduite, premier plan) après A, B, C → 5 journées contre 4

var g
var t := 0.0
var started := false
var ok := 0
var ko := 0


func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)


func check(name: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", name, detail])


func frames(n: int) -> void:
	for k in n:
		await process_frame


func _effacer(s: int) -> void:
	var dir := DirAccess.open("user://")
	for fname in dir.get_files():
		if fname.begins_with("ville_%d." % s):
			dir.remove(fname)


## Temps processeur du processus (s), tous fils : utime + stime de /proc/self/stat.
## Lu avec « cat » : FileAccess voit une taille nulle aux fichiers de /proc et les lit vides.
func _cpu_s() -> float:
	var out := []
	OS.execute("cat", ["/proc/%d/stat" % OS.get_process_id()], out)
	var st := str(out[0]) if not out.is_empty() else ""
	var p := st.substr(st.rfind(")") + 2).split(" ")
	return (int(p[11]) + int(p[12])) / 100.0


## Une période mesurée : une journée de jeu entière (duree <= 0) ou « duree » secondes réelles.
func _periode(nom: String, duree: float) -> Dictionary:
	var c0 := _cpu_s()
	var r0 := Time.get_ticks_usec()
	var f0 := Engine.get_process_frames()
	var g0: float = g._time
	var n_calc0: int = g._sim.tick_ms.size()
	var t_calc0: float = g._sim._sim_time
	var late0: int = g._sim.late_ticks
	var stopped := 0.0
	var speed := 0.0
	var road := 0.0
	var n := 0
	var next := 0.0
	while (Time.get_ticks_usec() - r0) / 1000000.0 < (duree if duree > 0.0 else 400.0) and (duree > 0.0 or float(g._time) - g0 < float(g.day_cycle_s)):
		await process_frame
		var el := (Time.get_ticks_usec() - r0) / 1000000.0
		if el >= next:
			next += 0.5
			var snap: Dictionary = g._sim.snapshot
			stopped += float(snap.get("stopped", 0.0))
			speed += float(snap.get("avg_speed", 0.0))
			road += float(snap.get("on_road", 0))
			n += 1
	var reel := (Time.get_ticks_usec() - r0) / 1000000.0
	var n_calc: int = g._sim.tick_ms.size() - n_calc0
	var t_calc: float = float(g._sim._sim_time) - t_calc0
	var out := {"calc_s": n_calc / reel, "pas": t_calc / maxi(n_calc, 1), "retards": g._sim.late_ticks - late0,
		"cpu": (_cpu_s() - c0) / reel, "ips": (Engine.get_process_frames() - f0) / reel,
		"vitesse_jeu": (float(g._time) - g0) / reel, "stopped": stopped / maxi(n, 1),
		"speed": speed / maxi(n, 1), "road": road / maxi(n, 1), "reel": reel}
	print("MESURE %s : %.1f s réelles, processeur %.1f %% d'un cœur, %.1f img/s, temps de jeu × %.3f, à l'arrêt %.2f %%, vitesse moyenne %.2f, voitures sur la route %.0f (%d relevés)"
		% [nom, reel, out.cpu * 100.0, out.ips, out.vitesse_jeu, out.stopped * 100.0, out.speed, out.road, n])
	print("MESURE %s : trafic %.2f calculs par seconde, pas moyen %.4f s, %d calculs en retard" % [nom, out.calc_s, out.pas, out.retards])
	return out


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	_effacer(4)
	var f := FileAccess.open("user://ville_4.json", FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(FIXTURES + "ville_8.json"))
	f.close()
	var charge: bool = await g._load(4)
	check("chargement de ville_8 (emplacement 4)", charge)
	g._diag.auto_quality = false   # mesure stable : pas de changement de qualité au premier plan
	Engine.max_fps = 60            # réglage par défaut « 60 »
	var vitesse := 1.0
	var args := OS.get_cmdline_user_args()
	for k in args.size():
		if args[k] == "--vitesse" and k + 1 < args.size():
			vitesse = float(args[k + 1])
	g._set_speed(vitesse)
	print("Vitesse de jeu × %s" % str(vitesse))
	print("Mise en route (15 s)")
	await create_timer(15.0).timeout

	var tete := DisplayServer.get_name() == "headless"
	var duree := 0.0 if tete else 60.0
	print("Mode %s : périodes %s" % ["sans affichage" if tete else "avec affichage (rendu logiciel)", "d'une journée de jeu" if tete else "de 60 s réelles"])
	var a := await _periode("A premier plan", duree)

	# Fenêtre réduite : état imposé (pas de gestionnaire de fenêtres sous l'écran virtuel).
	g._diag.auto_quality = true
	var q0: int = g._diag.quality
	g.min_forced = 1
	await create_timer(1.5).timeout
	check("réduite : 20 images par seconde au plus, rendu coupé, 3D désactivée", g.minimized and Engine.max_fps == g.MIN_FPS and not RenderingServer.render_loop_enabled
		and g.get_viewport().disable_3d,
		"(minimized=%s, max_fps=%d, rendu=%s, 3D désactivée=%s)" % [g.minimized, Engine.max_fps, RenderingServer.render_loop_enabled, g.get_viewport().disable_3d])
	check("réduite : voitures et piétons non dessinés, mesures suspendues", not g._sim.render_vehicles and not g._peds.is_processing() and not g._peds.visible
		and not g._diag.is_processing())
	var b := await _periode("B réduite", duree)
	check("réduite : qualité automatique non touchée", g._diag.quality == q0, "(%d → %d)" % [q0, g._diag.quality])
	g.min_forced = 0
	await create_timer(1.5).timeout
	check("rétablie : 60 images par seconde, rendu, 3D, voitures, piétons, mesures", not g.minimized and Engine.max_fps == 60 and RenderingServer.render_loop_enabled
		and not g.get_viewport().disable_3d
		and g._sim.render_vehicles and g._peds.is_processing() and g._peds.visible and g._diag.is_processing(),
		"(max_fps=%d)" % Engine.max_fps)
	g._diag.auto_quality = false
	g._diag.quality = q0

	var c := await _periode("C premier plan (témoin)", duree)

	var fg_cpu := minf(a.cpu, c.cpu)
	var cpu_txt := "(réduite %.1f %%, premier plan %.1f %% / %.1f %% d'un cœur : %+.0f %%)" % [b.cpu * 100.0, a.cpu * 100.0, c.cpu * 100.0, (b.cpu / fg_cpu - 1.0) * 100.0]
	check("réduite : au plus 20 images par seconde mesurées", b.ips <= 21.0, "(%.1f ; premier plan %.1f / %.1f)" % [b.ips, a.ips, c.ips])
	if not tete:
		check("T-PERF-07 charge du processeur au moins 50 % plus basse réduite (rendu logiciel, indicatif)", b.cpu <= 0.5 * fg_cpu, cpu_txt)
	else:
		print("MESURE charge du processeur sans rendu %s" % cpu_txt)
		check("même vitesse de jeu réduite (± 3 %)", absf(b.vitesse_jeu / a.vitesse_jeu - 1.0) <= 0.03,
			"(× %.3f réduite, × %.3f / × %.3f premier plan)" % [b.vitesse_jeu, a.vitesse_jeu, c.vitesse_jeu])
		var ref := (float(a.stopped) + float(c.stopped)) / 2.0
		print("MESURE une seule journée réduite : à l'arrêt %.2f %% contre %.2f %% et %.2f %% au premier plan (écart %+.1f %% ; écart naturel A → C %+.1f %%)"
			% [b.stopped * 100.0, a.stopped * 100.0, c.stopped * 100.0, (float(b.stopped) / ref - 1.0) * 100.0, (float(c.stopped) / float(a.stopped) - 1.0) * 100.0])
		# D'une journée à l'autre, la congestion varie plus que la tolérance (trafic en temps réel,
		# non déterministe) : comparaison des moyennes sur plusieurs journées, en alternance.
		var plein := [a, c]
		var reduit := [b]
		for k in PAIRES_EN_PLUS:
			g.min_forced = 1
			await create_timer(1.5).timeout
			reduit.append(await _periode("B%d réduite" % (k + 2), 0.0))
			g.min_forced = 0
			await create_timer(1.5).timeout
			plein.append(await _periode("A%d premier plan" % (k + 2), 0.0))
		var cp := 0.0
		var cr := 0.0
		var pp := 0.0
		var pr := 0.0
		for m in plein:
			cp += float(m.calc_s) / plein.size()
			pp += float(m.pas) / plein.size()
		for m in reduit:
			cr += float(m.calc_s) / reduit.size()
			pr += float(m.pas) / reduit.size()
		check("T-PERF-07 même cadence du trafic réduite (± 1 %%, moyenne de %d journées réduites contre %d au premier plan)" % [reduit.size(), plein.size()],
			absf(cr / cp - 1.0) <= 0.01,
			"(réduite %.3f, premier plan %.3f calculs par seconde : écart %+.2f %%)" % [cr, cp, (cr / cp - 1.0) * 100.0])
		check("T-PERF-07 même pas du trafic réduite (± 1 %)", absf(pr / pp - 1.0) <= 0.01,
			"(réduite %.4f s, premier plan %.4f s : écart %+.2f %%)" % [pr, pp, (pr / pp - 1.0) * 100.0])
		var mp := 0.0
		var mr := 0.0
		var vp := 0.0
		var vr := 0.0
		var lo := 1.0
		var hi := 0.0
		for m in plein:
			mp += float(m.stopped) / plein.size()
			vp += float(m.speed) / plein.size()
			lo = minf(lo, float(m.stopped))
			hi = maxf(hi, float(m.stopped))
		for m in reduit:
			mr += float(m.stopped) / reduit.size()
			vr += float(m.speed) / reduit.size()
		var lo_r := 1.0
		var hi_r := 0.0
		for m in reduit:
			lo_r = minf(lo_r, float(m.stopped))
			hi_r = maxf(hi_r, float(m.stopped))
		print(("MESURE congestion du jour, sans verdict (décision D-7 A ; part des voitures à l'arrêt, moyenne de %d journées réduites contre %d au premier plan) " % [reduit.size(), plein.size()])
			+ "(réduite %.2f %% [%.2f à %.2f], premier plan %.2f %% [%.2f à %.2f] : écart %+.1f %%)"
			% [mr * 100.0, lo_r * 100.0, hi_r * 100.0, mp * 100.0, lo * 100.0, hi * 100.0, (mr / mp - 1.0) * 100.0])
		print("MESURE vitesse moyenne des voitures (moyennes) : réduite %.2f, premier plan %.2f (écart %+.1f %%)" % [vr, vp, (vr / vp - 1.0) * 100.0])

	g._set_speed(0.0)
	_effacer(4)
	print("TEST I-01-11 fenêtre réduite : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)


func _process(delta: float) -> bool:
	t += delta
	if not started and g._booted and t > 1.0:
		started = true
		_run()
	if t > 2700.0:
		print("TEST ÉCHEC délai dépassé")
		quit(2)
	return false
