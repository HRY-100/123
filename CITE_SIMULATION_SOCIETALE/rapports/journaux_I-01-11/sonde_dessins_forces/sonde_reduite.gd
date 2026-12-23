extends SceneTree
# Sonde I-01-11 : où passe le temps d'une image, fenêtre réduite, avec un vrai rendu (écran virtuel).
var g
var t := 0.0
var started := false
var dessins := 0

func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)

func _mesure(nom: String, s: float) -> void:
	var f0 := Engine.get_process_frames()
	dessins = 0
	var r0 := Time.get_ticks_usec()
	var proc := 0.0
	var phys := 0.0
	var n := 0
	g._prof.clear()
	while (Time.get_ticks_usec() - r0) / 1e6 < s:
		await process_frame
		proc += Performance.get_monitor(Performance.TIME_PROCESS)
		phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
		n += 1
	var reel := (Time.get_ticks_usec() - r0) / 1e6
	print("SONDE %s : rendu actif=%s, images dessinées (frame_post_draw) %d, images traitées %d" % [nom, RenderingServer.render_loop_enabled, dessins, Engine.get_process_frames() - f0])
	var top := []
	for k in g._prof.keys():
		top.append("%s %.1f" % [k, float(g._prof[k]) / 1000.0])
	print("SONDE %s : %.1f img/s, process %.1f ms, physique %.1f ms par image ; parties (ms) : %s" % [nom, (Engine.get_process_frames() - f0) / reel, proc / n * 1000.0, phys / n * 1000.0, ", ".join(top)])

func _compte(nom: String) -> void:
	dessins = 0
	var f0 := Engine.get_process_frames()
	await create_timer(5.0).timeout
	print("COMPTE %s : %d dessins en %d images" % [nom, dessins, Engine.get_process_frames() - f0])


func _run() -> void:
	RenderingServer.frame_post_draw.connect(func(): dessins += 1)
	RenderingServer.frame_pre_draw.connect(func():
		if false:
			print("PILE dessin réduite, image %d, temps %.2f s :" % [Engine.get_process_frames(), Time.get_ticks_msec() / 1000.0])
			for e in get_stack():
				print("PILE   ", e)
			print("PILE   (fin)"))
	g._ui._close_menu()
	g._set_speed(0.0)
	var f := FileAccess.open("user://ville_4.json", FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes("res://outils/tests/sauvegardes_v10/ville_8.json"))
	f.close()
	await g._load(4)
	g._diag.auto_quality = false
	g._set_speed(1.0)
	await create_timer(8.0).timeout
	await _mesure("premier plan", 8.0)
	g.min_forced = 1
	await create_timer(3.0).timeout
	print("DEBUT_REDUITE")
	await _compte("réduite, tout actif")
	var noeuds := []
	for c in g.get_children():
		if c.is_processing() or c.is_physics_processing() or c.get_child_count() > 0:
			noeuds.append(c)
	for c in root.get_children():
		if c != g:
			noeuds.append(c)
	for c in noeuds:
		var pm = c.process_mode
		c.process_mode = Node.PROCESS_MODE_DISABLED
		await _compte("sans %s (%s)" % [c.name, c.get_class()])
		c.process_mode = pm
	DirAccess.remove_absolute("user://ville_4.json")
	quit()

func _process(delta: float) -> bool:
	t += delta
	if not started and g._booted and t > 1.0:
		started = true
		_run()
	if t > 600.0:
		quit(2)
	return false
