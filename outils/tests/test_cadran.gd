extends SceneTree
## Écran de jeu « Cadran » : de vrais clics sur la planète, les options, les coins et la fiche.
## godot --headless --path . -s res://outils/tests/test_cadran.gd
## Doit finir par « TEST cadran : N réussis, 0 échecs ».

const VilleRef := preload("res://outils/tests/ville_ref.gd")
const Preferences := preload("res://bench/ui/preferences.gd")
var g
var c                    # le cadran
var ok := 0
var ko := 0


func check(nom: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", nom, detail])


func images(n := 3) -> void:
	for i in n:
		await process_frame


func attendre(s: float) -> void:
	await create_timer(s).timeout


func souris(p: Vector2, bas = null) -> void:
	var q := root.get_final_transform() * p
	var m := InputEventMouseMotion.new()
	m.position = q
	m.global_position = q
	Input.parse_input_event(m)
	await images(2)
	if bas != null:
		var e := InputEventMouseButton.new()
		e.position = q
		e.global_position = q
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = bas
		Input.parse_input_event(e)
		await images(2)


func clic(p: Vector2) -> void:
	await souris(p, true)
	await souris(p, false)


func milieu(n: Control) -> Vector2:
	return n.get_global_rect().get_center()


func _initialize() -> void:
	Preferences.chemin = "user://test_cadran.cfg"
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)
	while not g._booted:
		await process_frame
	await VilleRef.build(g)
	root.size = Vector2i(1920, 1080)
	g._set_speed(0.0)
	g._milestone = 5
	g._refresh_locks()
	g._fx.reduce = true
	c = g._cadran
	await images(5)
	await _outils()
	await _options()
	await _coins()
	await _fiche()
	await _mouvements()
	print("TEST cadran : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)


func _outils() -> void:
	var faux := []
	for t in g.TOOL_NAMES.size():
		await clic(milieu(g._tool_buttons[t]))
		if g._tool != t or not g._tool_buttons[t].button_pressed:
			faux.append(g.TOOL_NAMES[t])
		if absf(c._sat.angle - c.angle_outil(t)) > 0.001:
			faux.append(g.TOOL_NAMES[t] + " (satellite)")
	check("un clic sur chaque outil du bord le choisit, le satellite se place devant", faux.is_empty(), str(faux))
	# La planète arrête les clics, le ciel les laisse passer.
	g._set_tool(g.Tool.ROAD)
	await images()
	var t := root.get_visible_rect().size
	await souris(Vector2(t.x * 0.5 - 500.0 * c.e, t.y - 6.0), true)
	check("un clic sur la planète ne touche pas la ville", not g._pc_left and not g._dragging)
	await souris(Vector2(t.x * 0.5 - 500.0 * c.e, t.y - 6.0), false)
	g._set_tool(g.Tool.CAMERA)
	await images()
	var ciel := Vector2(t.x * 0.5, c.bord(t.x * 0.5, t.x * 0.5) - 8.0)
	await souris(ciel, true)
	check("juste au-dessus du bord, le clic atteint la ville", g._pc_left)
	await souris(ciel, false)
	g._ui.hide_info()


func _options() -> void:
	var T = g.Tool
	await clic(milieu(g._tool_buttons[T.SERVICE]))
	await clic(milieu(g._svc_buttons[g.S_WATER]))
	check("choisir un service sur son orbite", g._svc_type == g.S_WATER and g._svc_buttons[g.S_WATER].button_pressed)
	var o: Control = c.orbites[T.SERVICE]
	var a: Rect2 = o.get_child(3).get_global_rect()
	var b: Rect2 = o.get_child(4).get_global_rect()
	await souris(Vector2((a.end.x + b.position.x) * 0.5, a.position.y - 12.0), true)
	check("entre deux options, le clic atteint la ville", g._pc_left)
	await souris(Vector2(4, 4), false)
	g._cancel_drag()
	g._set_tool(T.ROAD)
	await images()
	await clic(milieu(g._road_buttons[g.R_AVENUE]))
	check("choisir une route sur son orbite", g._road_type == g.R_AVENUE)
	check("une seule orbite ouverte", c.orbites.keys().filter(func(t): return c.orbites[t].visible) == [T.ROAD])
	g._milestone = 0
	g._refresh_locks()
	check("option bloquée : son palier à la place du prix", g._road_buttons[g.R_HIGHWAY].disabled and g._road_buttons[g.R_HIGHWAY].text == "Autoroute\n(Ville)", g._road_buttons[g.R_HIGHWAY].text)
	g._milestone = 5
	g._refresh_locks()
	check("option débloquée : le prix revient", not g._road_buttons[g.R_HIGHWAY].disabled and g._road_buttons[g.R_HIGHWAY].text.contains("€"))
	g._set_tool(T.CAMERA)


func _coins() -> void:
	await clic(milieu(g._view_button))
	check("le bouton des vues ouvre leur panneau", g._view_menu.visible)
	await clic(milieu(g._meteo_button))
	check("un seul panneau ouvert à gauche", g._meteo_menu.visible and not g._view_menu.visible)
	await clic(milieu(g._advice_button))
	check("un panneau à droite s'ouvre à côté", g._ui._advice.visible and g._meteo_menu.visible)
	await clic(milieu(g._missions._mis_button))
	check("un seul panneau ouvert à droite", g._missions._mis_panel.visible and not g._ui._advice.visible)
	var bas: float = g._missions._mis_panel.get_global_rect().end.y
	g._set_tool(g.Tool.SERVICE)
	await images()
	check("les options ouvertes repoussent le panneau", g._missions._mis_panel.get_global_rect().end.y < bas - 20.0,
		"%.0f -> %.0f" % [bas, g._missions._mis_panel.get_global_rect().end.y])
	g._set_tool(g.Tool.CAMERA)
	g._missions._mis_panel.visible = false
	g._meteo_menu.visible = false
	g._choisir_meteo(2)
	check("météo choisie : pluie, et elle le reste", g._weather.state == 2 and not g._weather.auto)
	g._choisir_meteo(-1)
	check("météo du jour : elle suit de nouveau la ville", g._weather.auto)
	await souris(milieu(g._flan_button))
	var et: Array = g._flan_button.get_meta("etiquette")
	check("s'approcher d'un bouton rond montre son nom", et[0].visible and et[2].text.begins_with("Flânerie")
		and root.get_visible_rect().encloses(et[0].get_global_rect()))
	await souris(Vector2(600, 400))
	check("s'en éloigner le cache", not et[0].visible)
	c.pastille(g._advice_button, 3)
	var l: Label = g._advice_button.get_meta("pastille")
	check("nombre de conseils sur son bouton", l.visible and l.text == "3")
	c.pastille(g._advice_button, 0)
	check("pas de zéro affiché", not l.visible)
	# un texte refait réclame un instant beaucoup de place, puis la même qu'avant, dans la même image
	var p: Dictionary = c.panneau("Essai", false)
	c.add_child(p.cadre)
	p.boite.custom_minimum_size.y = 40
	p.cadre.visible = true
	await images()
	p.boite.custom_minimum_size.y = 300
	c.poser_panneau(p.cadre, p.defil, p.boite, false, 420.0)
	var haut: float = p.cadre.size.y
	var pied: float = p.cadre.get_rect().end.y
	p.boite.custom_minimum_size.y = 40
	c.poser_panneau(p.cadre, p.defil, p.boite, false, 420.0)
	await images()
	check("un panneau reprend la taille de son contenu", haut > 300.0 and p.cadre.size.y < 160.0 and absf(p.cadre.get_rect().end.y - pied) < 1.0, "%d puis %d" % [haut, p.cadre.size.y])
	p.cadre.visible = false


func _fiche() -> void:
	var ui = g._ui
	var id := -1
	for i in g._bld:
		if int(g._bld[i].kind) == g.Z_RES:
			id = i
			break
	var b: Dictionary = g._bld[id]
	b.power = false
	g._goal_target = g._cell_pos(b.x, b.z)
	g._target = g._goal_target
	g._goal_dist = 160.0
	g._dist_cam = 160.0
	await images(4)
	ui.show_info(id)
	await images(4)
	var f = ui._info
	var p: Vector2 = g._cam.unproject_position(g._cell_pos(b.x, b.z))
	check("la fiche s'ouvre à côté du bâtiment, pas dessus", f.visible and not f.get_global_rect().has_point(p), "%s %s" % [p, f.get_global_rect()])
	check("le trait va du bâtiment au bord de la fiche", f._fil.visible and f._fil.force > 0.0 and f._fil.a.distance_to(p) < 60.0
		and (absf(f._fil.b.x - f.position.x) < 1.0 or absf(f._fil.b.x - f.position.x - f.size.x) < 1.0), "%s %s" % [f._fil.a, p])
	var place: Vector2 = f.position
	var a0: Vector2 = f._fil.a
	g._goal_target += Vector3(9, 0, 0)
	g._target = g._goal_target
	await images(4)
	check("la caméra bouge : le trait suit, la fiche reste", f._fil.a.distance_to(a0) > 8.0 and f.position == place, "%s -> %s" % [a0, f._fil.a])
	# Le bâtiment passe sous la fiche.
	f._calme = 0.0
	var k := 0
	var cote: bool = f._droite
	while f._droite == cote and k < 60:
		k += 1
		g._goal_target += Vector3(-6, 0, 0) if cote else Vector3(6, 0, 0)
		g._target = g._goal_target
		await images(2)
	await images(3)
	check("le bâtiment passe dessous : elle change de côté", f._droite != cote and not f.get_global_rect().has_point(f._fil.a), "%d pas" % k)
	b.power = false
	ui._refresh_info()
	check("premier problème : l'électricité, avec de quoi le régler", f._pb.get_child(0).get_child(1).text == "Pas d'électricité" and f._pb.get_child(0).get_child_count() == 3)
	await images(2)
	await souris(milieu(f._pb.get_child(0).get_child(2)))
	b.power = true   # le problème disparaît pendant que la souris est dessus
	ui._refresh_info()
	await images(2)
	var regler: Button = f._pb.get_child(0).get_child(2)
	check("sous la souris, la liste ne change pas", f._pb.get_child(0).get_child(1).text == "Pas d'électricité")
	await clic(milieu(regler))
	check("« Régler » prend l'outil et la centrale, et ferme la fiche", g._tool == g.Tool.SERVICE and g._svc_type == g.S_POWER and not f.visible,
		"outil %d, service %d" % [g._tool, g._svc_type])
	b.power = true
	ui.show_info(id)
	await images(2)
	check("« Tout voir » montre le détail", not ui._info_label.visible)
	var ou := milieu(f.tout)
	await clic(ou)
	check("détail déplié", ui._info_label.visible and ui._info_label.text.contains("Ménages") and f.tout.text == "Réduire",
		"clic en %s, bouton en %s, texte %s" % [ou, milieu(f.tout), f.tout.text])
	await clic(milieu(f.tout))
	ui.hide_info()
	check("fermer la fiche efface le trait", not f._fil.visible)


func _mouvements() -> void:
	var T = g.Tool
	g._fx.reduce = false
	for t in [T.SERVICE, T.LEISURE, T.ROAD, T.CAMERA, T.RES, T.SERVICE]:   # plus vite que les animations
		g._set_tool(t)
		await images(2)
	await attendre(1.2)
	var o: Control = c.orbites[T.SERVICE]
	var droit := o.visible and o.modulate.a > 0.99 and is_zero_approx(o.offset_transform_rotation) and o.offset_transform_position.is_zero_approx()
	for b: Control in o.get_children():
		droit = droit and b.modulate.a > 0.99 and (not b.offset_transform_enabled or b.offset_transform_position.is_zero_approx())
	check("changements rapides d'outil : la dernière orbite est à sa place", droit)
	check("les autres sont fermées", c.orbites.keys().filter(func(t): return c.orbites[t].visible) == [T.SERVICE])
	await clic(milieu(g._svc_buttons[g.S_POWER]))
	check("et ses options répondent", g._svc_type == g.S_POWER)
	g._set_tool(T.CAMERA)
	await images(1)
	check("une orbite qui se ferme ne prend plus les clics", o.mouse_behavior_recursive == Control.MOUSE_BEHAVIOR_DISABLED)
	await attendre(0.5)
	check("puis elle disparaît", not o.visible)
	c.lever()
	var bas0: float = c.bas.offset_transform_position.y
	await attendre(1.4)
	check("la planète se lève et s'arrête à sa place", bas0 > 100.0 and is_zero_approx(c.bas.offset_transform_position.y), str(bas0))
	c.eclairer(8.0)
	var matin: float = c._m.get_shader_parameter("soleil")
	c.eclairer(18.0)
	check("la lumière du bord suit l'heure", matin < -0.1 and c._m.get_shader_parameter("soleil") > 0.1)
	g._fx.reduce = true
