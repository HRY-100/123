extends SceneTree
## Essai des contrôles PC (portage Windows, livraison F0) : de vrais événements de souris et
## de clavier sont injectés par Input.parse_input_event, comme s'ils venaient du matériel.
## Le clavier simulé est un AZERTY (touche physique W = lettre Z, etc.).
## godot --path . -s res://outils/tests/test_input.gd
var g
var t := 0.0
var step := 0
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
	for i in n:
		await process_frame


func wait(s: float) -> void:
	await create_timer(s).timeout


func key(phys: Key, down: bool, logical: Key = KEY_NONE, ctrl := false) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = phys
	e.keycode = logical if logical != KEY_NONE else phys
	e.pressed = down
	e.ctrl_pressed = ctrl
	Input.parse_input_event(e)


func tap(phys: Key, logical: Key = KEY_NONE, ctrl := false) -> void:
	key(phys, true, logical, ctrl)
	await frames(3)
	key(phys, false, logical, ctrl)
	await frames(3)


func hold(phys: Key, s: float, logical: Key = KEY_NONE) -> void:
	key(phys, true, logical)
	await wait(s)
	key(phys, false, logical)
	await frames(2)


## Position à l'écran (coordonnées de la fenêtre) du centre d'une case.
func scr(c: Vector2i) -> Vector2:
	var vp: Vector2 = g._cam.unproject_position(g._cell_pos(c.x, c.y))
	return root.get_final_transform() * vp


func btn(pos: Vector2, b: MouseButton, down: bool, dbl := false) -> void:
	var e := InputEventMouseButton.new()
	e.position = pos
	e.global_position = pos
	e.button_index = b
	e.pressed = down
	e.double_click = dbl
	Input.parse_input_event(e)


func move(from: Vector2, to: Vector2, steps := 8) -> void:
	var prev := from
	for i in range(1, steps + 1):
		var p := from.lerp(to, float(i) / steps)
		var e := InputEventMouseMotion.new()
		e.position = p
		e.global_position = p
		e.relative = p - prev
		Input.parse_input_event(e)
		prev = p
		await frames(1)


func drag(b: MouseButton, from: Vector2, to: Vector2) -> void:
	btn(from, b, true)
	await frames(2)
	await move(from, to)
	btn(to, b, false)
	await frames(3)


func click(pos: Vector2, b := MOUSE_BUTTON_LEFT) -> void:
	btn(pos, b, true)
	await frames(2)
	btn(pos, b, false)
	await frames(3)


func roads() -> int:
	var n := 0
	for v in g._road:
		n += int(v != 0)
	return n


func zones() -> int:
	var n := 0
	for v in g._zone:
		n += int(v != 0)
	return n


## Ligne de 11 cases constructibles (terrain plat, ni route, ni bâtiment), sur 3 rangs.
func free_row() -> Vector2i:
	var N: int = g.N
	for z in range((N >> 1) + 3, N - 4):
		for x0 in range(10, N - 22):
			var good := true
			for x in range(x0, x0 + 11):
				for dz in [0, 1, 2]:
					var i: int = (z + dz) * N + x
					if g._terrain[i] != g.T_LAND or g._road[i] != 0 or g._lot[i] >= 0:
						good = false
			if good:
				return Vector2i(x0, z)
	return Vector2i(-1, -1)


func look_at_cell(c: Vector2i, dist := 150.0) -> void:
	g._goal_target = g._cell_pos(c.x, c.y)
	g._goal_yaw = 0.0
	g._goal_dist = dist
	await wait(1.2)


func _run() -> void:
	g._ui._close_menu()
	if root.size.x < 640:   # sans affichage, la fenêtre fait 64 × 64
		root.size = Vector2i(1600, 900)
	await g._new_game(0, "Essai", 900000.0)
	await frames(10)
	print("TEST fenêtre ", root.size, " échelle interface ", root.content_scale_factor)

	# --- Clavier : caméra.
	var t0: Vector3 = g._goal_target
	await hold(KEY_W, 0.6, KEY_Z)
	check("Z (AZERTY) avance la caméra", g._goal_target.distance_to(t0) > 1.0, str(g._goal_target))
	t0 = g._goal_target
	await hold(KEY_LEFT, 0.4)
	check("flèche gauche déplace la caméra", g._goal_target.distance_to(t0) > 1.0)
	var y0: float = g._goal_yaw
	await hold(KEY_E, 0.4)
	check("E pivote la caméra", absf(g._goal_yaw - y0) > 0.3, "%.2f -> %.2f" % [y0, g._goal_yaw])
	var d0: float = g._goal_dist
	await hold(KEY_KP_ADD, 0.4)
	check("+ zoome", g._goal_dist < d0 * 0.9, "%.0f -> %.0f" % [d0, g._goal_dist])

	# --- Molette.
	var center: Vector2 = Vector2(root.size) * 0.5
	d0 = g._goal_dist
	btn(center, MOUSE_BUTTON_WHEEL_DOWN, true)
	btn(center, MOUSE_BUTTON_WHEEL_DOWN, false)
	await frames(3)
	check("molette dézoome", g._goal_dist > d0, "%.0f -> %.0f" % [d0, g._goal_dist])

	# --- Raccourci d'outil (touche « 2 » = « é » en AZERTY : physique KEY_2).
	await tap(KEY_2, KEY_NONE)
	check("touche 2 choisit Route", g._tool == g.Tool.ROAD, "outil %d" % g._tool)

	# --- Tracé de route à la souris.
	var row := free_row()
	check("ligne libre trouvée", row.x >= 0, str(row))
	await look_at_cell(row + Vector2i(5, 0))
	var a := row
	var b := row + Vector2i(10, 0)
	var vp_a: Vector2 = g._cam.unproject_position(g._cell_pos(a.x, a.y))
	check("case visée = case sous le curseur", g._cell_at(vp_a) == a, "%s / %s" % [g._cell_at(vp_a), a])
	var r0 := roads()
	await drag(MOUSE_BUTTON_LEFT, scr(a), scr(b))
	var r1 := roads()
	check("cliquer-glisser trace une route", r1 >= r0 + 9, "%d -> %d" % [r0, r1])

	# --- Clic droit court pendant un tracé : abandon.
	btn(scr(a + Vector2i(0, 2)), MOUSE_BUTTON_LEFT, true)
	await frames(2)
	await move(scr(a + Vector2i(0, 2)), scr(b + Vector2i(0, 2)))
	await click(scr(b + Vector2i(0, 2)), MOUSE_BUTTON_RIGHT)
	btn(scr(b + Vector2i(0, 2)), MOUSE_BUTTON_LEFT, false)
	await frames(3)
	check("clic droit abandonne le tracé", roads() == r1 and not g._dragging, "%d" % roads())

	# --- Ctrl+Z (AZERTY : physique W, lettre Z).
	await tap(KEY_W, KEY_Z, true)
	check("Ctrl+Z annule la route", roads() == r0, "%d" % roads())
	await look_at_cell(row + Vector2i(5, 0))   # en AZERTY, Ctrl+Z avance aussi la caméra : la case passait sous les options
	await drag(MOUSE_BUTTON_LEFT, scr(a), scr(b))
	check("route retracée", roads() == r1, "%d" % roads())

	# --- Zonage (touche 3) le long de la route.
	await tap(KEY_3)
	check("touche 3 choisit Résid.", g._tool == g.Tool.RES)
	await look_at_cell(row + Vector2i(5, 1))   # loin du panneau des densités, en bas de l'écran
	var z0 := zones()
	await drag(MOUSE_BUTTON_LEFT, scr(a + Vector2i(0, 1)), scr(b + Vector2i(0, 1)))
	check("cliquer-glisser zone", zones() > z0, "%d -> %d" % [z0, zones()])

	# --- Service : aperçu au survol, puis clic.
	await tap(KEY_9)
	check("touche 9 choisit Service", g._tool == g.Tool.SERVICE)
	var spot := Vector2i(-1, -1)
	var size: Vector2i = g.SVC[g._svc_type].size
	for z in range(a.y - 4, a.y):
		for x in range(a.x, b.x):
			if spot.x < 0 and g._service_spot_ok(Vector2i(x, z), size):
				spot = Vector2i(x, z)
	check("emplacement de service trouvé", spot.x >= 0, str(spot))
	await move(scr(spot) + Vector2(30, 30), scr(spot), 4)
	await frames(2)
	check("survol montre l'aperçu", g._preview_mmi.multimesh.instance_count > 0, "%d cases" % g._preview_mmi.multimesh.instance_count)
	var cell: int = spot.y * g.N + spot.x
	var before: int = g._lot[cell]
	await click(scr(spot))
	var placed: int = g._lot[cell]
	check("clic pose le service", before < 0 and placed >= 0 and int(g._bld[placed].kind) == g._svc_type, "case %s : %d -> %d" % [spot, before, placed])

	# --- Échap : retour à la caméra ; clic : fiche ; Échap : ferme la fiche.
	await tap(KEY_ESCAPE)
	check("Échap revient à l'outil Caméra", g._tool == g.Tool.CAMERA)
	await frames(5)
	await click(scr(spot))
	check("clic sur un bâtiment ouvre sa fiche", g._ui._info.visible)
	await tap(KEY_ESCAPE)
	check("Échap ferme la fiche", not g._ui._info.visible)

	# --- Clic droit glissé : déplacement ; clic milieu glissé : rotation ; double clic : zoom.
	t0 = g._goal_target
	await drag(MOUSE_BUTTON_RIGHT, center, center + Vector2(-260, 120))
	check("clic droit glissé déplace la caméra", g._goal_target.distance_to(t0) > 5.0)
	t0 = g._goal_target
	await drag(MOUSE_BUTTON_LEFT, center, center + Vector2(200, 0))
	check("clic gauche glissé (Caméra) déplace la caméra", g._goal_target.distance_to(t0) > 5.0)
	y0 = g._goal_yaw
	await drag(MOUSE_BUTTON_MIDDLE, center, center + Vector2(200, 0))
	check("clic milieu glissé pivote la caméra", absf(g._goal_yaw - y0) > 0.5)
	d0 = g._goal_dist
	await click(center)
	btn(center, MOUSE_BUTTON_LEFT, true, true)
	await frames(2)
	btn(center, MOUSE_BUTTON_LEFT, false)
	await frames(3)
	check("double clic zoome vers le point", g._goal_dist < d0 * 0.6, "%.0f -> %.0f" % [d0, g._goal_dist])

	# --- Vitesse, pause, panneaux.
	await tap(KEY_F3)
	check("F3 = vitesse x4", is_equal_approx(g._sim_speed, 4.0))
	await tap(KEY_SPACE)
	check("Espace met en pause", g._sim_speed == 0.0)
	await tap(KEY_SPACE)
	check("Espace reprend à la même vitesse", is_equal_approx(g._sim_speed, 4.0))
	await tap(KEY_G)
	check("G ouvre Gestion", g._gestion.visible_now())
	await tap(KEY_ESCAPE)
	check("Échap ferme Gestion", not g._gestion.visible_now())
	await tap(KEY_J)
	check("J ouvre le journal", g._missions._jr_panel.visible)
	await tap(KEY_ESCAPE)
	var v0: int = g._view
	await tap(KEY_V)
	check("V change de vue", g._view == (v0 + 1) % g.VIEWS.size())
	await tap(KEY_ESCAPE)
	check("Échap (rien d'ouvert) ouvre la pause", g._ui._pause.visible)
	await tap(KEY_2)
	check("les raccourcis sont bloqués pendant la pause", g._tool == g.Tool.CAMERA)
	await tap(KEY_ESCAPE)
	check("Échap ferme la pause", not g._ui._pause.visible)

	# --- Flânerie.
	g._ui.enter_flanerie()
	await frames(3)
	var p0: Vector3 = g._flan._pos
	await hold(KEY_W, 0.8, KEY_Z)
	check("Flânerie : Z fait marcher", g._flan._pos.distance_to(p0) > 0.5, "%.2f m" % g._flan._pos.distance_to(p0))
	var fy: float = g._flan._yaw
	btn(center, MOUSE_BUTTON_RIGHT, true)
	await frames(2)
	await move(center, center + Vector2(150, 0))
	btn(center, MOUSE_BUTTON_RIGHT, false)
	await frames(2)
	check("Flânerie : bouton tenu + souris = regarder", absf(g._flan._yaw - fy) > 0.2)
	await tap(KEY_ESCAPE)
	check("Échap quitte la Flânerie", not g._flan.active and g._ui_layer.visible)

	print("TEST contrôles PC : %d réussis, %d échecs" % [ok, ko])
	print("TEST FIN")
	quit(1 if ko > 0 else 0)


func _process(d: float) -> bool:
	t += d
	if step == 0 and g != null and g._booted:
		step = 1
		_run()
	return t > 400.0
