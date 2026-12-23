extends SceneTree
## I-02-02 : ville_8 (sans habitants fantômes) chargée puis 30 jours (run_days), 20 images entre
## deux jours ; indicateurs de chaque jour dans user://comparaison/<etiquette>.csv. Marche avec
## l'ancien code (_residents) et le nouveau (_settle_demand).
##   godot --headless --path <projet> -s <ce fichier> -- --etiquette ancien_a
var g
var t := 0.0
var started := false
var etiquette := "essai"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args() + OS.get_cmdline_args()
	for i in a.size() - 1:
		if a[i] == "--etiquette":
			etiquette = a[i + 1]
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)


func frames(n: int) -> void:
	for k in n:
		await process_frame


func ind() -> Dictionary:
	var c = g._citizens
	var dem = g.get("_settle_demand")
	if dem == null:
		dem = g.get("_residents")
	return {"jour": g._last_day, "demande": snappedf(float(dem), 0.01), "pop": g._pop, "personnes": c.get("n_pers") if c.get("n_pers") != null else c.count,
		"menages": c.hh.n, "actifs": c.adults, "employes": c.employed, "chomage": snappedf(float(g._unemployment), 0.0001),
		"satisfaction": snappedf(float(g._avg_sat), 0.0001), "argent": snappedf(float(g._money), 0.01),
		"revenu_median": snappedf(float(c.hh.median_income), 0.01), "loyer_median": snappedf(float(c.hh.median_rent), 0.01),
		"batiments": g._bld.size()}


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	var dir := DirAccess.open("user://")
	for f in dir.get_files():
		if f.begins_with("ville_5."):
			dir.remove(f)
	var w := FileAccess.open("user://ville_5.json", FileAccess.WRITE)
	w.store_buffer(FileAccess.get_file_as_bytes("res://outils/tests/sauvegardes_v10/ville_8.json"))
	w.close()
	await g._load(5)
	g._set_speed(0.0)
	await frames(20)
	DirAccess.make_dir_recursive_absolute("user://comparaison")
	var f := FileAccess.open("user://comparaison/%s.csv" % etiquette, FileAccess.WRITE)
	f.store_line(";".join(ind().keys()))
	for j in 30:
		g._clock.run_days(1)
		await frames(20)
		f.store_line(";".join(ind().values().map(func(v): return str(v))))
	f.close()
	for fn in DirAccess.open("user://").get_files():
		if fn.begins_with("ville_5."):
			DirAccess.open("user://").remove(fn)
	print("VILLE8 FIN %s" % etiquette)
	quit()


func _process(d: float) -> bool:
	t += d
	if not started and g != null and g._booted:
		started = true
		_run()
	return t > 900.0
