extends SceneTree
var g
var t := 0.0
var etape := 0
func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)
	current_scene = g
func _process(dt: float) -> bool:
	t += dt
	if etape == 0 and g._booted and t > 2.0:
		etape = 1
		var trouve := false
		for b in g.find_children("*", "Button", true, false):
			if (b as Button).text == "Planète (prototype)":
				trouve = true
				(b as Button).pressed.emit()
		print("AR bouton trouvé ", trouve)
		t = 0.0
	elif etape == 1 and t > 3.0:
		print("AR scène ", current_scene.name if current_scene else "aucune", " tuiles ", current_scene.get("nb_tuiles"))
		var ev := InputEventKey.new()
		ev.keycode = KEY_ESCAPE
		ev.pressed = true
		root.push_input(ev)
		etape = 2
		t = 0.0
	elif etape == 2 and t > 8.0:
		print("AR retour ", current_scene.name if current_scene else "aucune")
		quit()
	return false
