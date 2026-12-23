extends SceneTree
## Captures du prototype de planète : -- --graine G --niveau L --vues a,b,c (indices)
var p
var vues := []
var i := 0
var t := 0.0
var att := 0
var sortie := OS.get_environment("SORTIE")
var cap_n := 0

func _initialize() -> void:
	p = (load("res://bench/planete/planete.tscn") as PackedScene).instantiate()
	root.add_child(p)

func _process(dt: float) -> bool:
	t += dt
	if vues.is_empty():
		var R: float = p.gen.rayon
		var d := Vector3(0.35, 0.42, 0.84).normalized()
		vues = [[d, R * 3.2, 0.0], [d, R * 0.7, 0.0], [d, 60000.0, 0.3], [d, 9000.0, 0.3], [d, 2500.0, 0.6], [d, 500.0, 0.6], [d, 60.0, 0.6]]
		var args := OS.get_cmdline_user_args()
		for k in args.size() - 1:
			if args[k] == "--vues":
				var sel := []
				for s in args[k + 1].split(","):
					sel.append(vues[int(s)])
				vues = sel
		print("PLANETE graine ", p.gen.graine, " L ", p.gen.niveau, " R ", p.gen.rayon, " carres ", p.gen.nb_carres())
		var v = vues[0]
		p.viser(v[0], v[1], v[2])
		att = 0
		return false
	att += 1
	if att > 20 and p.en_attente() == 0 or att > 900:
		var img := root.get_viewport().get_texture().get_image()
		var f := sortie + "vue_%d.png" % cap_n
		img.save_png(f)
		print("PLANETE fond ", p._env.background_color, " brouillard ", p._env.fog_density); print("PLANETE vue ", cap_n, " recul ", vues[i][1], " images ", att, " tuiles ", p.nb_tuiles, " affichees ", p.nb_visibles, " attente ", p.en_attente())
		cap_n += 1
		i += 1
		if i >= vues.size():
			quit()
			return true
		var v = vues[i]
		p.viser(v[0], v[1], v[2])
		att = 0
	return false
