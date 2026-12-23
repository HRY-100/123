extends SceneTree
## Sonde (copie seulement) : intervalle entre deux tirages de décès d'une même personne.
## Attendu : 3 jours (une année de vie). Personnes qui ont changé de ménage comptées à part.
var g
var c
var d
var t := 0.0
var started := false

func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)

func frames(n: int) -> void:
	for k in n:
		await process_frame

func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	await g._new_game(0, "Tirages", 900000.0)
	c = g._citizens
	d = g._demography
	c.indiv_max = 10000
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	g._set_speed(4.0)
	await create_timer(10.0).timeout
	g._set_speed(0.0)
	await frames(2)
	d.tirages.clear()
	var hh_de := {}
	var change := {}
	for i in c.n_pers:
		hh_de[int(c._pid[i])] = int(c.hh.hid[c._hh[i]])
	for k in 30:
		g._clock.run_days(1)
		await frames(2)
		for i in c.n_pers:
			var pid := int(c._pid[i])
			var hid := int(c.hh.hid[c._hh[i]])
			if hh_de.has(pid) and hh_de[pid] != hid:
				change[pid] = true
			hh_de[pid] = hid
	var hist := {}
	var hist_ch := {}
	var n_tir := 0
	for pid in d.tirages.keys():
		var jours: Array = d.tirages[pid]
		n_tir += jours.size()
		for m in range(1, jours.size()):
			var iv := int(jours[m]) - int(jours[m - 1])
			if change.has(pid):
				hist_ch[iv] = int(hist_ch.get(iv, 0)) + 1
			else:
				hist[iv] = int(hist.get(iv, 0)) + 1
	print("SONDE %d personnes tirées, %d tirages en 30 jours, %d personnes ont changé de ménage" % [d.tirages.size(), n_tir, change.size()])
	print("SONDE intervalles (jours → nombre), sans changement de ménage : %s" % str(hist))
	print("SONDE intervalles, personnes qui ont changé de ménage : %s" % str(hist_ch))
	quit()

func _process(dt: float) -> bool:
	t += dt
	if not started and g != null and g._booted:
		started = true
		_run()
	return t > 900.0
