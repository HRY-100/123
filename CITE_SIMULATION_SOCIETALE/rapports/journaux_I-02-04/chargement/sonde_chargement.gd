extends SceneTree
## Sonde : deux chargements du même fichier, état sauvegardé comparé jour après jour.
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

func _jour() -> void:
	g._clock.run_days(1)
	await frames(2)

func _empreinte() -> Dictionary:
	var sd: Dictionary = g._save_dict()
	var out := {}
	out["_vitesse"] = hash(str(g._sim_speed))
	out["_temps"] = hash(var_to_str(g._time))
	for nom in ["_crime", "_land", "_pollution", "_noise", "_health", "_sick", "_eff", "_attr", "_jobs_open", "_happy"]:
		if nom in g:
			out["g." + nom] = hash(var_to_str(g.get(nom)))
	var sick := ""
	var pw := ""
	var sat := ""
	for b in g._bld.values():
		sick += str(snappedf(float(b.get("sick", 0.0)), 0.0001)) + ","
		pw += str(b.get("power", false)) + str(b.get("water", false))
		sat += str(snappedf(float(b.get("sat", 0.5)), 0.0001)) + ","
	out["b_sick"] = hash(sick)
	out["b_power_water"] = hash(pw)
	out["b_sat"] = hash(sat)
	var bl = sd.get("buildings")
	if bl is Array:
		for bi in mini(bl.size(), 400):
			var b = bl[bi]
			if b is Dictionary:
				for f in b.keys():
					out["b." + str(f)] = hash(str(out.get("b." + str(f), "")) + var_to_str(b[f]))
	for k in sd.keys():
		var v = sd[k]
		if v is Dictionary:
			for k2 in v.keys():
				out[str(k) + "." + str(k2)] = hash(var_to_str(v[k2]))
		else:
			out[str(k)] = hash(var_to_str(v))
	return out

func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	await g._new_game(0, "Démographie", 900000.0)
	c = g._citizens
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
	for k in 8:
		await _jour()
	var dir := DirAccess.open("user://")
	for f in dir.get_files():
		if f.begins_with("ville_4."):
			dir.remove(f)
	g._save(4)
	var runs := []
	for r in 2:
		await g._load(4)
		await frames(2)
		var e := [_empreinte()]
		for k in 3:
			await _jour()
			e.append(_empreinte())
		runs.append(e)
	for k in 4:
		var diff := []
		for key in runs[0][k].keys():
			if runs[0][k][key] != runs[1][k].get(key, -1):
				diff.append(key)
		print("SONDE jour +%d : %d clés différentes %s" % [k, diff.size(), str(diff.slice(0, 30))])
	quit()

func _process(dt: float) -> bool:
	t += dt
	if not started and g != null and g._booted:
		started = true
		_run()
	return t > 900.0
