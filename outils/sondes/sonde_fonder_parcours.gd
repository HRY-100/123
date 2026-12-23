extends SceneTree
## Parcours complet de l'étape 4 sans affichage : scène de la planète, carré choisi, bouton
## « Fonder une ville ici », changement de scène, partie « Planète » ouverte.
##     godot --headless --path . -s res://outils/sondes/sonde_fonder_parcours.gd
var t := 0.0
var etape := 0
var carre := Vector3i(4, 4, 30)

func _initialize() -> void:
	var p = (load("res://bench/planete/planete.tscn") as PackedScene).instantiate()
	root.add_child(p)
	current_scene = p

func _process(dt: float) -> bool:
	t += dt
	if etape == 0 and t > 1.0:
		current_scene.nouvelle_planete(4242, 6)
		current_scene.choisir(carre)
		print("PARCOURS panneau visible ", current_scene._panneau.visible, " résumé ", current_scene.resume)
		current_scene._choisir_taille(96)
		for b in current_scene.find_children("*", "Button", true, false):
			if (b as Button).text == "Fonder une ville ici":
				(b as Button).pressed.emit()
		etape = 1
	elif etape == 1 and current_scene and current_scene.name == "GameScene":
		var g = current_scene
		if g._booted and g._map_type == g.MAP_PLANETE and g.N == 96 and g._road.count(0) < g._road.size():
			print("PARCOURS partie ouverte : carte ", g._map_name(), " N ", g.N, " adresse ", g._planete, " nom ", g._city_name)
			quit(0)
	if t > 300.0:
		print("PARCOURS délai dépassé")
		quit(1)
	return false
