extends SceneTree
func _initialize():
	var p := Planete.new(1)
	var t := Time.get_ticks_msec()
	var sim := SimulationMonde.creer_depart(p)
	print("depart ms ", Time.get_ticks_msec()-t)
	for v in sim.villes: print(v.nom, " ", v.cellule, " ", v.carte, " champs ", v.champs_fertilite.size(), " fert ", v.fertilite_totale())
	for r in sim.routes: print("route ", r.longueur(), " passages ", r.passages)
	for m in 240:
		sim.avancer_mois()
		if m % 24 == 23:
			var s := "an %d " % sim.annee()
			for v in sim.villes: s += "%s P=%d S=%d  " % [v.nom, v.population, v.stock]
			print(s)
	quit()
