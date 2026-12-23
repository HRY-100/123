extends SceneTree
## Intervention I-09-03 : mesures de performances (07_02 §12, T-PERF) à faire sur le PC du
## propriétaire. Ici (machine de travail), les valeurs sont indicatives ; le verdict qui compte est
## celui du PC (09 I-09-03, critère d'acceptation).
##
## Mesuré par ce script, sur la ville d'essai habituelle (ville automatique, 3 000 arrivées) :
## - T-PERF-01 (indicatif, hors rendu) : 99e centile de la durée d'une image à × 8, sans affichage ;
##   la mesure avec rendu se fait avec mesure_pc.gd (menu de tests) ;
## - T-PERF-02 : étapes d'horloge par image à × 8 : 6 ms au plus, sauf une étape seule plus longue ;
## - T-PERF-03 : coût le plus long de chaque étape (relevé, comparé aux cibles de 07_02 §4) ;
## - T-PERF-04 : clôture du mois (étapes mensuelles) : 5 ms au plus, hors sauvegarde automatique ;
## - T-PERF-05 : sauvegarde (écriture et contrôle) 500 ms au plus ; chargement 3 s au plus ;
## - T-PERF-06 : rattrapage de 30 jours : 10 s au plus ;
## - T-PERF-08 : Gestion, `_refresh` de chaque onglet : 16 ms au plus ;
## - T-PERF-09 : mémoire statique relevée (la comparaison à la révision 17 se fait à la main).
## Non mesurés ici : T-PERF-07 (test_i0111_fenetre, avec fenêtre) et T-PERF-10
## (test_v11_endurance parties=10 jours=360).
##
## Résumé ajouté à user://mesures/perf_v11.txt (Windows : %APPDATA%\Godot\app_userdata\Age Of Serenity\mesures).
##     godot --headless --path . -s res://outils/tests/test_perf.gd -- jours=6

var g
var t := 0.0
var started := false
var ok := 0
var ko := 0
var n_days := 6
var lines := []
var frame_ms := PackedFloat32Array()
var measuring := false
var last_us := 0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args() + OS.get_cmdline_args()
	for x in a:
		var kv := str(x).split("=")
		if kv.size() == 2 and kv[0] == "jours":
			n_days = maxi(2, int(kv[1]))
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)


func check(name: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	var l := "TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", name, detail]
	print(l)
	lines.append(l)


func mesure(l: String) -> void:
	print("MESURE " + l)
	lines.append("MESURE " + l)


func frames(n: int) -> void:
	for k in n:
		await process_frame


func _process(delta: float) -> bool:
	t += delta
	var now := Time.get_ticks_usec()
	if measuring and last_us > 0:
		frame_ms.append((now - last_us) / 1000.0)
	last_us = now
	if not started and g != null and g._booted and t > 1.0:
		started = true
		_run()
	return false


func centile(a: PackedFloat32Array, p: float) -> float:
	if a.is_empty():
		return 0.0
	var s := a.duplicate()
	s.sort()
	return s[clampi(int(ceil(p * s.size())) - 1, 0, s.size() - 1)]


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	seed(4)
	await g._new_game(0, "Performances", 900000.0)
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	for d in 20:
		g._clock.run_days(1)
		await frames(1)
	mesure("ville : %d habitants, %d bâtiments, %d entreprises, machine : %s, %d cœurs" % [g._pop, g._bld.size(), g._economy.firms.size(), OS.get_processor_name(), OS.get_processor_count()])

	# --- T-PERF-01, 02, 03, 04 : images réelles à × 8 ---
	var c = g._clock
	c.remise_a_zero_mesures()
	var d0: int = g._last_day
	frame_ms.clear()
	measuring = true
	g._set_speed(8.0)
	var t0 := Time.get_ticks_msec()
	while g._last_day < d0 + n_days and Time.get_ticks_msec() - t0 < 600000:
		await process_frame
	g._set_speed(0.0)
	measuring = false
	var p99 := centile(frame_ms, 0.99)
	mesure("× 8 : %d jours, %d images, image moyenne %.2f ms, 99e centile %.2f ms, maximum %.2f ms" % [g._last_day - d0, frame_ms.size(),
		(Array(frame_ms).reduce(func(s, x): return s + x, 0.0) / maxf(1.0, frame_ms.size())), p99, centile(frame_ms, 1.0)])
	check("T-PERF-01 (indicatif, sans rendu) : 99e centile des images à × 8 ≤ 16,7 ms", p99 <= 16.7, "(%.2f ms)" % p99)
	var plus_long := 0
	var mensuel_us := 0
	var mensuelles := []
	for s in c._steps:
		if bool(s[4]):
			mensuelles.append(str(s[2]))
	var detail := []
	for k in c.cout_max_us.keys():
		plus_long = maxi(plus_long, int(c.cout_max_us[k]))
		detail.append("%s %.2f" % [str(k), int(c.cout_max_us[k]) / 1000.0])
		if str(k) in mensuelles:
			mensuel_us += int(c.cout_max_us[k])
	mesure("T-PERF-03 étapes (coût le plus long, ms) : " + ", ".join(detail))
	check("T-PERF-02 : étapes d'horloge par image ≤ 6 ms, sauf une étape seule plus longue", c.max_frame_us <= maxi(6000, plus_long) + 300,
		"(%.2f ms ; étape la plus longue %.2f ms)" % [c.max_frame_us / 1000.0, plus_long / 1000.0])
	if mensuel_us > 0:
		check("T-PERF-04 : clôture du mois ≤ 5 ms (étapes mensuelles)", mensuel_us <= 5000, "(%.2f ms)" % (mensuel_us / 1000.0))
	else:
		# Pas de fin de mois dans la fenêtre mesurée : une journée de fin de mois mesurée seule.
		var j: int = g._last_day + 1
		while not c.is_month_end(j):
			j += 1
		while g._last_day < j - 1:
			g._clock.run_days(1)
		c.remise_a_zero_mesures()
		g._clock.run_days(1)
		for k in c.cout_max_us.keys():
			if str(k) in mensuelles:
				mensuel_us += int(c.cout_max_us[k])
		check("T-PERF-04 : clôture du mois ≤ 5 ms (étapes mensuelles, journée seule)", mensuel_us <= 5000, "(%.2f ms)" % (mensuel_us / 1000.0))

	# --- T-PERF-05 : sauvegarde et chargement ---
	var ts := Time.get_ticks_usec()
	g._save(6)
	var save_ms := (Time.get_ticks_usec() - ts) / 1000.0
	var path: String = g._slot_path(6) if g.has_method("_slot_path") else ""
	var taille := 0
	if path != "" and FileAccess.file_exists(path):
		var fh := FileAccess.open(path, FileAccess.READ)
		taille = fh.get_length()
		fh.close()
	check("T-PERF-05 : sauvegarde (écriture et contrôle) ≤ 500 ms", save_ms <= 500.0, "(%.0f ms, fichier %.2f Mo)" % [save_ms, taille / 1048576.0])
	ts = Time.get_ticks_usec()
	var charge: bool = await g._load(6)
	var load_ms := (Time.get_ticks_usec() - ts) / 1000.0
	check("T-PERF-05 : chargement ≤ 3 s (terrain compris ici)", charge and load_ms <= 3000.0, "(%.0f ms)" % load_ms)

	# --- T-PERF-06 : rattrapage de 30 jours ---
	ts = Time.get_ticks_usec()
	await g.catch_up(30)
	var cu_s := (Time.get_ticks_usec() - ts) / 1000000.0
	check("T-PERF-06 : rattrapage de 30 jours ≤ 10 s", cu_s <= 10.0, "(%.1f s)" % cu_s)

	# --- T-PERF-08 : Gestion ---
	var ge = g._gestion
	if ge:
		ge.open()
		await frames(2)
		var pire := 0.0
		var par_onglet := []
		for tab in ge.TABS.size():
			ge._tab = tab
			var best := 1e9
			for rep in 3:
				var t1 := Time.get_ticks_usec()
				ge._refresh()
				best = minf(best, (Time.get_ticks_usec() - t1) / 1000.0)
				await frames(1)
			pire = maxf(pire, best)
			par_onglet.append("%s %.1f" % [str(ge.TABS[tab]), best])
		ge.close()
		mesure("T-PERF-08 Gestion _refresh (ms, meilleur de 3) : " + ", ".join(par_onglet))
		check("T-PERF-08 : _refresh de chaque onglet ≤ 16 ms", pire <= 16.0, "(pire onglet %.1f ms)" % pire)

	# --- T-PERF-09 : mémoire ---
	mesure("T-PERF-09 mémoire statique : %.1f Mo (révision 17 : à comparer à la main, + 10 Mo au plus)" % (OS.get_static_memory_usage() / 1048576.0))

	print("TEST v11 performances : %d réussis, %d échecs" % [ok, ko])
	lines.append("TEST v11 performances : %d réussis, %d échecs" % [ok, ko])
	DirAccess.make_dir_recursive_absolute("user://mesures")
	var mode := FileAccess.READ_WRITE if FileAccess.file_exists("user://mesures/perf_v11.txt") else FileAccess.WRITE
	var f := FileAccess.open("user://mesures/perf_v11.txt", mode)
	if f:
		f.seek_end()
		f.store_line("=== %s ===" % Time.get_datetime_string_from_system())
		for l in lines:
			f.store_line(l)
		f.close()
	print("MESURE résumé ajouté à " + ProjectSettings.globalize_path("user://mesures/perf_v11.txt"))
	quit(1 if ko > 0 else 0)
