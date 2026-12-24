extends SceneTree
## Profil du rafraîchissement de Gestion : calculs et construction des nœuds, par onglet.
## godot --headless --path . -s res://outils/tests/prof_gestion.gd
const Briques := preload("res://bench/gestion/briques.gd")
var g
var t := 0.0
var step := 0

func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)

func ms(f: Callable, n := 5) -> float:
	var t0 := Time.get_ticks_usec()
	for i in n:
		f.call()
	return (Time.get_ticks_usec() - t0) / 1000.0 / n

func _run() -> void:
	g._ui._close_menu()
	await g._new_game(0, "Prof", 9000000.0)
	g._diag._auto_city()
	for i in 6000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 1e9
	g._compute_stats()
	g._compute_effects()
	g._compute_stats()
	for d in 40:
		g._gestion.on_day()
	await create_timer(3.0).timeout
	var ge = g._gestion
	ge.open()
	await process_frame
	print("PROF bâtiments ", g._bld.size(), " nœuds dans la scène ", get_node_count())
	print("PROF _kpi_raw %.2f ms" % ms(ge._kpi_raw))
	print("PROF chiffres du tableau %.2f ms" % ms(ge.ch.calculer))
	print("PROF _moral_factors %.2f ms" % ms(ge._moral_factors))
	print("PROF _why(0..7) %.2f ms" % ms(func(): for k in 8: ge._why(k)))
	for tab in 7:
		ge._tab = tab
		var total := 0.0
		for rep in 3:
			var t0 := Time.get_ticks_usec()
			ge._refresh()
			total += (Time.get_ticks_usec() - t0) / 1000.0
			await process_frame   # libère les anciens nœuds (queue_free)
		var t1 := Time.get_ticks_usec()
		ge._fill_why()
		var why := (Time.get_ticks_usec() - t1) / 1000.0
		print("PROF onglet %d %-22s _refresh %.1f ms (dont _fill_why %.1f ms), nœuds dans Gestion %d" % [tab, ge.TABS[tab], total / 3.0, why, _count(ge._root)])
	ge._set_tab(1)
	await process_frame
	ge._fill_why()
	print("PROF détail _fill_why (même image) : _kpi_view %.2f ms, _why %.2f ms, _fill_why %.2f ms" % [ms(func(): ge._kpi_view(ge._kpi)), ms(func(): ge._why(ge._kpi)), ms(ge._fill_why)])
	await process_frame
	print("PROF détail _fill_why (image suivante, cache vide) : _why %.2f ms" % ms(func(): ge._why(ge._kpi), 1))
	# Rafraîchissement périodique, jeu en pause (cas normal : Gestion met le jeu en pause).
	ge._tab = 0
	ge._refresh()
	await process_frame
	var t2 := Time.get_ticks_usec()
	ge._process(2.1)
	print("PROF rafraîchissement périodique, ville inchangée : %.2f ms" % ((Time.get_ticks_usec() - t2) / 1000.0))
	for tab in [0, 1, 5]:
		ge._set_tab(tab)
		await process_frame
		var tot := 0.0
		for rep in 3:
			g._ledger.post("ajustement", 1.0)
			await process_frame
			t2 = Time.get_ticks_usec()
			ge._process(2.1)
			tot += (Time.get_ticks_usec() - t2) / 1000.0
		print("PROF rafraîchissement périodique, ville modifiée, onglet %d : %.2f ms" % [tab, tot / 3.0])
	# Le panneau suit bien les données : le titre « Pourquoi ? » montre la nouvelle valeur.
	ge._set_tab(0)
	await process_frame
	g._set_speed(8.0)
	await create_timer(3.0).timeout
	g._set_speed(0.0)
	await process_frame
	ge._process(2.1)
	ge._pick_kpi(0)
	await process_frame
	var expect: String = ge._kpi_view(0)[0]
	var lire := func() -> String: return ge.carte._volet.get_children().filter(func(b): return b is Briques.Grand)[0].nombre.text
	var t0 := Time.get_ticks_msec()
	while lire.call().to_int() != expect.to_int() and Time.get_ticks_msec() - t0 < 2000:   # le nombre roule jusqu'à sa valeur
		await process_frame
	print("PROF le volet a rejoint la valeur en %d ms" % (Time.get_ticks_msec() - t0))
	var bloc: String = lire.call()
	print("PROF à jour après 3 s de jeu : Pourquoi « %s », volet « %s », attendu « %s » -> %s" % [ge._wn.title.text, bloc, expect,
		"OK" if ge._wn.title.text.ends_with(expect) and bloc.to_int() == expect.to_int() else "ÉCHEC"])
	quit()

func _count(n: Node) -> int:
	var c := 1
	for ch in n.get_children():
		c += _count(ch)
	return c

func _process(d: float) -> bool:
	t += d
	if step == 0 and g != null and g._booted:
		step = 1
		_run()
	return t > 110.0
