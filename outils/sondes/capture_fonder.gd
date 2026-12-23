extends SceneTree
var g
var t := 0.0
var etape := 0
var a := []
func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)
func _process(dt: float) -> bool:
	t += dt
	if etape == 0 and g._booted:
		etape = 1
		_go()
	elif etape == 3 and t > 4.0:
		root.get_viewport().get_texture().get_image().save_png(OS.get_environment("SORTIE") + "_haut.png")
		g._goal_dist = 300.0; g._dist_cam = 300.0; g._goal_yaw = 0.6; g._yaw = 0.6
		etape = 4
		t = 0.0
	elif etape == 4 and t > 4.0:
		root.get_viewport().get_texture().get_image().save_png(OS.get_environment("SORTIE") + "_bas.png")
		print("CAP fini N=", g.N, " map ", g._map_type)
		quit()
	return false
func _go() -> void:
	g._ui._close_menu()
	g._planete = g._planete_valide({"graine": int(a[0]), "niveau": int(a[1]), "face": int(a[2]), "x": int(a[3]), "y": int(a[4])})
	await g._new_game(g.MAP_PLANETE, "Capture", 50000.0, int(a[5]))
	g._ui._close_menu()
	g._goal_target = Vector3.ZERO; g._target = Vector3.ZERO
	g._goal_dist = g._dist_max(); g._dist_cam = g._goal_dist
	t = 0.0
	etape = 3
