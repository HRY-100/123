extends SceneTree
## Sonde I-01-08 : charge l'emplacement 6 (format 10) et le sauvegarde aussitôt au format 11.
var g
var t := 0.0
var step := 0
func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)
func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	var okl: bool = await g._load(6)
	var oks: bool = g._save(6)
	print("CONVERSION chargé ", okl, " sauvegardé ", oks, " v11 ", g._is_v11_file("user://ville_6.json"))
	quit(0 if okl and oks else 1)
func _process(d: float) -> bool:
	t += d
	if step == 0 and g != null and g._booted:
		step = 1
		_run()
	return t > 300.0
