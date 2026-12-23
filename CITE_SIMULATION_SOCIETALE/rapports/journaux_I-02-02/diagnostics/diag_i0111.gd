extends SceneTree
## Diagnostic (travail, I-02-02) : section 10 de test_i0111, états écrits dans des fichiers.
const FIXTURES := "res://outils/tests/sauvegardes_v10/"
const BASE := "user://ville_diagauto"
var g
var t := 0.0
var started := false

func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)

func frames(n: int) -> void:
	for k in n:
		await process_frame

func _process(delta: float) -> bool:
	t += delta
	if not started and t > 1.0:
		started = true
		_run()
	return false

func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	var f := FileAccess.open("user://ville_4.json", FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(FIXTURES + "ville_6.json"))
	f.close()
	g.auto_base = BASE
	g.autosave_in_tests = true
	var jours := int(OS.get_environment("JOURS")) if OS.get_environment("JOURS") != "" else 70
	var ordre := [true, false]
	if OS.get_environment("ORDRE") == "sans2":
		ordre = [false, false]
	var idx := 0
	for avec in ordre:
		g._ui._cfg.set_value("jeu", "sauvegarde_auto", avec)
		await g._load(4)
		var n0: int = g.autosave_count
		for k in jours:
			g._clock.run_days(1)
			var cs := 0.0
			for b in g._bld.values():
				cs += float(b.get("customers", 0.0))
			print("TRACE %d j%d vac=%.9f med=%.6f edu=%d gn=%d gd=%d cust=%.6f pop=%d emp=%d ad=%d jobs=%d sat=%.9f hh=%d" % [idx, k, g._vacancy, g._citizens.hh.median_income, g._educated, g._goods_need, g._goods, cs, g._pop, g._citizens.employed, g._citizens.adults, g._jobs, g._avg_sat, g._citizens.hh.n])
			g._autosave_tick()
		var d: Dictionary = g._save_dict()
		var out := FileAccess.open("user://diag_%d.json" % idx, FileAccess.WRITE)
		out.store_string(JSON.stringify(d, "\t", true))
		out.close()
		idx += 1
		print("DIAG %s : %d écritures, jour %d" % [avec, g.autosave_count - n0, g._day_index()])
	g._ui._cfg.set_value("jeu", "sauvegarde_auto", false)
	print("DIAG FIN")
	quit()
