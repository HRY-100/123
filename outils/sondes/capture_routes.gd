extends SceneTree
## Capture de la planète de test_echanges (graine 90002, niveau 6) : deux villes reliées par
## une route, vues de 40 km puis de 6 km, panneau de la ville A ouvert.
##     xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --resolution 1280x720 -s res://outils/sondes/capture_routes.gd
## Sortie : SORTIE_loin.png, SORTIE_pres.png (variable d'environnement SORTIE).
const Echanges := preload("res://bench/planete/planete_echanges.gd")
var p
var t := 0.0
var etape := 0
var a := Vector3i(-1, -1, -1)
var b := Vector3i(-1, -1, -1)


func _initialize() -> void:
	p = (load("res://bench/planete/planete.tscn") as PackedScene).instantiate()
	root.add_child(p)


func _process(dt: float) -> bool:
	t += dt
	if etape == 0 and t > 0.5:
		p.nouvelle_planete(90002, 6)
		var rs: Array = Echanges.routes(p.fiche)
		if rs.is_empty():
			print("CAP aucune route : lancer test_echanges d'abord")
			quit(1)
			return false
		a = Echanges.adr(str(rs[0].a))
		b = Echanges.adr(str(rs[0].b))
		var m: Vector3 = (p.gen.centre_carre(a.x, a.y, a.z) + p.gen.centre_carre(b.x, b.y, b.z)).normalized()
		p.viser(m, 40000.0, 0.4)
		p.choisir(a)
		etape = 1
		t = 0.0
	elif etape == 1 and t > 6.0 and p.en_attente() == 0:
		root.get_viewport().get_texture().get_image().save_png(OS.get_environment("SORTIE") + "_loin.png")
		p.viser(p.gen.centre_carre(a.x, a.y, a.z).slerp(p.gen.centre_carre(b.x, b.y, b.z), 0.15), 6000.0, 0.4)
		etape = 2
		t = 0.0
	elif etape == 2 and t > 6.0 and p.en_attente() == 0:
		root.get_viewport().get_texture().get_image().save_png(OS.get_environment("SORTIE") + "_pres.png")
		print("CAP fini routes ", p._nb_routes, " villes ", p._nb_villes)
		quit()
	elif t > 120.0:
		print("CAP délai")
		quit(1)
	return false
