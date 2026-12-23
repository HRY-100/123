extends SceneTree
## Intervention I-01-07, T-INT-09 : une « partie » dans son propre processus. Charge
## l'emplacement 6 (écrit par test_i0107.gd ; le 7 sert à test_etat) arbre en pause, puis 30 jours d'étapes
## quotidiennes (run_days), avec N images entre deux jours (0 par défaut : arbre en pause).
## Écrit l'état final (la sauvegarde, sans date ni caméra) dans
## user://determinisme/<etiquette>.json. Deux processus de même graine et mêmes actions
## doivent écrire le même fichier : compare_determinisme.py.
## godot --headless --path . -s res://outils/tests/determinisme_30j.gd -- --etiquette a --images 0
const JOURS := 30

var g
var t := 0.0
var step := 0
var etiquette := "a"
var images := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args() + OS.get_cmdline_args()
	for i in args.size() - 1:
		if args[i] == "--etiquette":
			etiquette = args[i + 1]
		elif args[i] == "--images":
			images = int(args[i + 1])
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)


func etat() -> Dictionary:
	g._save(9)
	var f := FileAccess.open(g._slot_path(9), FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	f.close()
	d.erase("date")
	d.erase("camera")
	return d


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	paused = images == 0
	var okl: bool = await g._load(6)
	g._set_speed(0.0)
	g._clock.flush()
	var d0 := etat()
	for k in JOURS:
		g._clock.run_days(1)
		for n in images:
			await process_frame
	var d1 := etat()
	paused = false
	DirAccess.make_dir_recursive_absolute("user://determinisme")
	var f := FileAccess.open("user://determinisme/%s.json" % etiquette, FileAccess.WRITE)
	f.store_string(JSON.stringify({"charge": okl, "images": images, "depart": d0, "fin": d1}))
	f.close()
	print("DETERMINISME %s : chargement %s, argent %.2f, jour %d" % [etiquette, str(okl), float(d1.money), int(g._last_day)])
	quit(0 if okl else 1)


func _process(d: float) -> bool:
	t += d
	if step == 0 and g != null and g._booted:
		step = 1
		_run()
	return t > 900.0
