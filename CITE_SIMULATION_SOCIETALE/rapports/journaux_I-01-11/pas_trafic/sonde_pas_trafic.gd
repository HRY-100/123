extends SceneTree
# Sonde I-01-11 : cadence et pas du trafic à 60 images par seconde (premier plan) et à 20 (réduite).
var g
var t := 0.0
var started := false

func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)

func _mesure(nom: String, s: float) -> void:
	var n0: int = g._sim.tick_ms.size()
	var st0: float = g._sim._sim_time
	var late0: int = g._sim.late_ticks
	var f0 := Engine.get_process_frames()
	var r0 := Time.get_ticks_usec()
	await create_timer(s).timeout
	var reel := (Time.get_ticks_usec() - r0) / 1e6
	var n: int = g._sim.tick_ms.size() - n0
	print("SONDE %s : %.1f img/s, %.2f calculs du trafic par seconde, temps du trafic avancé de %.2f s pour %.2f s réelles (pas moyen %.3f s), calculs en retard %d"
		% [nom, (Engine.get_process_frames() - f0) / reel, n / reel, float(g._sim._sim_time) - st0, reel, (float(g._sim._sim_time) - st0) / maxi(n, 1), g._sim.late_ticks - late0])

func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	var f := FileAccess.open("user://ville_4.json", FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes("res://outils/tests/sauvegardes_v10/ville_8.json"))
	f.close()
	await g._load(4)
	g._diag.auto_quality = false
	Engine.max_fps = 60
	g._set_speed(1.0)
	await create_timer(10.0).timeout
	await _mesure("premier plan", 30.0)
	g.min_forced = 1
	await create_timer(1.5).timeout
	await _mesure("réduite", 30.0)
	g.min_forced = 0
	await create_timer(1.5).timeout
	await _mesure("premier plan (témoin)", 30.0)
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
