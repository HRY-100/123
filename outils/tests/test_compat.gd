extends SceneTree
## Compatibilité des sauvegardes : charge l'emplacement 3 (fait par une version antérieure)
## et vérifie que la ville revient. godot --headless --path . -s res://outils/tests/test_compat.gd
var g
var t := 0.0
var step := 0

func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)

func _run() -> void:
	g._ui._close_menu()
	var meta: Dictionary = g._slot_meta(3)
	var ok: bool = await g._load(3)
	print("TEST chargement emplacement 3 : ", ok, " bâtiments ", g._bld.size(), " routes ", g._road.count(1) + g._road.count(2) + g._road.count(3), " argent ", int(g._money), " ville ", g._city_name, " méta ", meta)
	print("TEST FIN")
	quit(0 if ok and g._bld.size() > 0 else 1)


func _process(d: float) -> bool:
	t += d
	if step == 0 and g != null and g._booted:
		step = 1
		_run()
	return t > 100.0
