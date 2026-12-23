extends SceneTree
## Captures du mode « Système solaire ». SORTIE_<nom>.png (variable d'environnement SORTIE).
##     xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --resolution 1280x720 -s res://outils/sondes/capture_solaire.gd
var p
var t := 0.0
var etape := -1
var etapes: Array = []


func _initialize() -> void:
	p = (load("res://bench/planete/planete.tscn") as PackedScene).instantiate()
	root.add_child(p)


func _i(nom: String) -> int:
	for i in p.sys.corps.size():
		if p.sys.corps[i].nom == nom:
			return i
	return -1


## Vue de la Terre centrée sur l'Afrique et l'Europe, Soleil derrière la caméra : on attend
## (en avançant le temps) que le Soleil éclaire ce côté.
func _terre() -> void:
	p.ouvrir_solaire()
	var d := Vector3(cos(0.45) * sin(0.25), sin(0.45), cos(0.45) * cos(0.25))
	var best := -2.0
	var av := 0.0
	for k in 96:
		var tk: float = p._temps + k * 900.0
		var s: Array = p.Eph.vers_corps(p.sys.axes(p.sys.maison, tk), p.sys.position(p.sys.maison, tk))
		var v := -Vector3(s[0], s[1], s[2]).normalized().dot(d)
		if v > best:
			best = v
			av = k * 900.0
	p._avance += av
	p._temps += av
	p._positions()
	p.viser(d, p.gen.rayon * 2.6, 0.0)


func _process(dt: float) -> bool:
	t += dt
	if etape == -1 and t > 0.5:
		p.ouvrir_solaire()
		etapes = [["maintenant", func(): p.maintenant()], ["terre", _terre], ["terre_3h", func(): p._avance += 10800.0], ["systeme", func(): p.aller_vers(0)],
			["interieur", func(): p.aller_vers(0, 3.6e9)]]
		for n in ["Jupiter", "Saturne", "Mars", "Io", "Lune", "Europe", "Pluton"]:
			etapes.append([n.to_lower(), func(): p.aller_vers(_i(n))])
		etape = 0
		etapes[0][1].call()
		t = 0.0
	elif etape >= 0 and t > 3.0 and not p.en_transition() and p.en_attente() == 0 and p.nb_cuits() == 12:
		root.get_viewport().get_texture().get_image().save_png(OS.get_environment("SORTIE") + "_" + etapes[etape][0] + ".png")
		print("CAP ", etapes[etape][0])
		etape += 1
		if etape >= etapes.size():
			quit()
			return false
		etapes[etape][1].call()
		t = 0.0
	elif t > 100.0:
		print("CAP délai")
		quit(1)
	return false
