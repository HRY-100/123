extends SceneTree
## Captures du système planétaire (graine 90003, niveau 6) : la planète maison, son
## voisinage, le système entier, une géante à anneaux, une lune vue de près et son sol.
##     xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --resolution 1280x720 -s res://outils/sondes/capture_systeme.gd
## Sortie : SORTIE_<nom>.png (variable d'environnement SORTIE).
var p
var t := 0.0
var etape := -1
var etapes: Array = []


func _initialize() -> void:
	p = (load("res://bench/planete/planete.tscn") as PackedScene).instantiate()
	root.add_child(p)


func _premier(type: String, cond := Callable()) -> int:
	for i in p.sys.corps.size():
		var c: Dictionary = p.sys.corps[i]
		if c.type == type and (not cond.is_valid() or cond.call(c)):
			return i
	return -1


func _preparer() -> void:
	p.nouvelle_planete(90003, 6)
	var R: float = p.gen.rayon
	var i_g := _premier("geante", func(c): return c.anneaux)
	if i_g < 0:
		i_g = _premier("geante")
	var i_l := -1
	for i in p.sys.corps.size():
		if p.sys.corps[i].type == "lune" and int(p.sys.corps[i].parent) == p.sys.maison:
			i_l = i
			break
	if i_l < 0:
		i_l = _premier("lune")
	etapes = [
		["planete", func(): p.viser(Vector3(0.45, 0.35, 0.82), R * 3.2, 0.3)],
		["voisinage", func(): p._recul_but = R * 60.0],
		["systeme", func(): p.aller_vers(0)],
		["comete", _comete],
		["geante", func(): p.aller_vers(i_g)],
		["lune", func(): p.aller_vers(i_l)],
		["lune_sol", func(): p.viser(p._dir, 3500.0, 0.6)],
	]


## Avance le temps jusqu'au passage de la première comète près de l'étoile, vue de près.
func _comete() -> void:
	var c: Dictionary = p.sys.cometes[0]
	var m := fposmod(float(c.phase) / TAU + fmod(p._temps / float(c.periode), 1.0), 1.0)
	p._avance += (1.0 - m) * float(c.periode)
	p.aller_vers(0, float(c.a) * 0.9)


func _process(dt: float) -> bool:
	t += dt
	if etape == -1 and t > 0.5:
		_preparer()
		etape = 0
		etapes[0][1].call()
		t = 0.0
	elif etape >= 0 and t > 5.0 and not p.en_transition() and p.en_attente() == 0 and p.nb_cuits() > 0:
		var nom: String = etapes[etape][0]
		root.get_viewport().get_texture().get_image().save_png(OS.get_environment("SORTIE") + "_" + nom + ".png")
		print("CAP ", nom, " foc ", p._foc, " vise ", p._vise, " recul ", int(p._recul / 1000.0), " km")
		etape += 1
		if etape >= etapes.size():
			quit()
			return false
		etapes[etape][1].call()
		t = 0.0
	elif t > 120.0:
		print("CAP délai")
		quit(1)
	return false
