extends SceneTree
var g
var t := 0.0
var step := 0
var n := 0

func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)

func shot(name: String) -> void:
	await process_frame
	await process_frame
	await process_frame
	# Captures dans user://gtest (Windows : %APPDATA%\Godot\app_userdata\<projet>\gtest).
	DirAccess.make_dir_recursive_absolute("user://gtest")
	root.get_viewport().get_texture().get_image().save_png("user://gtest/ui_%s.png" % name)
	print("TEST capture ", name)

func _run() -> void:
	await create_timer(2.0).timeout
	await shot("1_menu")
	g._diag.set_overlay(false)
	g._ui._show_new_game()
	await shot("2_nouvelle")
	g._ui._show_main_menu()
	g._ui.open_settings()
	await shot("3_parametres")
	g._ui._close_settings()
	g._ui.open_slots("load")
	await shot("4_charger")
	g._ui._close_slots()
	g._ui._close_menu()
	await g._new_game(0, "Ma ville", 900000.0)
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
		g._mark_dirty_cell(b.x, b.z)
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	for d in 40:
		g._gestion.on_day()
	g._missions.headline("Le chômage atteint 18 %", "Faute d'emplois à proximité, des familles quittent la ville.")
	g._missions.headline("Coupures de courant", "La demande d'électricité dépasse la production.")
	g._set_speed(1.0)
	await create_timer(6.0).timeout
	g._set_tool(2)
	var id: int = g._bld.keys()[10]
	g._ui.show_info(id)
	await create_timer(0.5).timeout
	await shot("5_jeu")
	g._toggle_view_menu()
	await create_timer(0.5).timeout
	await shot("5b_vues")
	g._pick_view(10)
	await create_timer(0.3).timeout
	await shot("5c_vue_chomage")
	g._pick_view(0)
	g._ui._ask_demolish()
	await create_timer(0.5).timeout
	await shot("5d_confirm_demolir")
	g._ui._confirm_cancel()
	g._show_toast("Fonds insuffisants pour démolition : 50 € requis. Empruntez (Gestion › Budget) ou attendez les recettes.")
	await create_timer(0.4).timeout
	await shot("5e_toast_erreur")
	# Fiches d'un immeuble (loyer, taux d'effort, bouton logement social) et d'un commerce
	# (entreprise, comptes), après un jour de comptes.
	g._economy.on_day()
	g._citizens.on_day()
	var rid := -1
	var cid := -1
	for bid in g._bld.keys():
		var k := int(g._bld[bid].kind)
		if k == g.Z_RES and rid < 0 and g._citizens.home_count(bid) > 4:
			rid = bid
		elif k == g.Z_COM and cid < 0:
			cid = bid
	g._ui.show_info(rid)
	await create_timer(0.5).timeout
	await shot("5f_fiche_logement")
	g._ui.show_info(cid)
	await create_timer(0.5).timeout
	await shot("5g_fiche_commerce")
	g._ui.hide_info()
	g._set_tool(g.Tool.SERVICE)
	g._set_service(g.S_PARKING)
	await create_timer(0.4).timeout
	await shot("5h_services_parking")
	g._set_tool(2)
	g._ui.open_pause()
	await shot("6_pause")
	g._ui.close_pause()
	g._gestion.open()
	await shot("7_gestion")
	g._gestion._set_tab(5)
	await shot("8_gestion_budget")
	g._gestion._set_tab(1)
	g._gestion._pick_kpi(1)
	await shot("9_gestion_emploi")
	g._citizens.on_day()   # revenus des ménages calculés sans attendre la fin de journée
	g._gestion._set_tab(2)
	await shot("9b_gestion_logement")
	g._gestion._set_tab(3)
	await create_timer(0.4).timeout
	await shot("9c_gestion_mobilite")
	g._gestion._set_tab(4)
	await create_timer(0.4).timeout
	await shot("9d_gestion_cadre_de_vie")
	g._gestion._set_tab(6)
	await create_timer(0.6).timeout
	await shot("13_batiments")
	g._gestion._on_bq("logements")
	g._gestion._set_bflt(1)
	await create_timer(0.6).timeout
	await shot("14_batiments_filtre")
	g._gestion._loan()
	await create_timer(0.5).timeout
	await shot("15_confirm_emprunt")
	g._ui._confirm_cancel()
	await create_timer(0.3).timeout
	g._gestion.close()
	g._missions.toggle_journal()
	await shot("10_journal")
	g._missions.toggle_missions()
	await shot("11_missions")
	g._missions._mis_panel.visible = false
	g._missions._open_dilemma()
	await shot("12_dilemme")
	g._missions._dl_shade.visible = false if "_dl_shade" in g._missions else false
	_audit()
	quit()

func _audit() -> void:
	var bad := 0
	var total := 0
	for b in _all(root):
		if not (b is BaseButton) or not b.is_visible_in_tree() and false:
			continue
		total += 1
		var c: int = b.get_signal_connection_list("pressed").size() + b.get_signal_connection_list("toggled").size()
		# les liaisons ajoutées par ui_fx (button_down/up) ne comptent pas, sauf les boutons à
		# tenir (Flânerie : Avancer, Courir, Reculer) qui en ont une de plus
		if b.get_signal_connection_list("button_down").size() >= 2:
			c += 1
		if c == 0:
			bad += 1
			var path := str(b.get_path())
			print("TEST bouton sans action : ", (b as BaseButton).get("text"), "  ", path.substr(max(0, path.length() - 90)))
	print("TEST audit boutons : %d boutons, %d sans action" % [total, bad])

func _all(n: Node) -> Array:
	var out: Array = [n]
	for ch in n.get_children():
		out.append_array(_all(ch))
	return out

func _process(d: float) -> bool:
	t += d
	if step == 0 and g != null and g._booted:
		step = 1
		_run()
	return t > 280.0
