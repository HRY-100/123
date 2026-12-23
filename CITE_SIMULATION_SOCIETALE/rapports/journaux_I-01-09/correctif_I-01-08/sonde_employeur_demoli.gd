extends SceneTree
## Sonde (pas un test du projet) : un employeur démoli juste avant la sauvegarde ne doit
## laisser aucune personne « réparée » au rechargement. Emplacement 4, nettoyé à la fin.

const FIXTURES := "res://outils/tests/sauvegardes_v10/"
var g
var t := 0.0
var started := false


func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)


func _effacer(s: int) -> void:
	var dir := DirAccess.open("user://")
	for fname in dir.get_files():
		if fname.begins_with("ville_%d." % s):
			dir.remove(fname)


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	for k in 2:
		await process_frame
	_effacer(4)
	var f := FileAccess.open("user://ville_4.json", FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(FIXTURES + "ville_6.json"))
	f.close()
	var l0: bool = await g._load(4)
	# Employeurs (non résidentiels) comptés par nombre de salariés ; on démolit les plus gros
	# jusqu'à dépasser 10 % des personnes.
	var c = g._citizens
	var par_emp := {}
	for i in c.count:
		var w: int = c._work[i]
		if w >= 0 and g._bld.has(w) and int(g._bld[w].kind) != g.Z_RES:
			par_emp[w] = int(par_emp.get(w, 0)) + 1
	var ids := par_emp.keys()
	ids.sort_custom(func(a, b): return par_emp[a] > par_emp[b])
	var touches := 0
	var demolis := 0
	for w in ids:
		if touches > c.count * 0.10:
			break
		touches += int(par_emp[w])
		g._remove_building(w)
		demolis += 1
	var orphelins := 0
	for i in c.count:
		if c._work[i] >= 0 and not g._bld.has(c._work[i]):
			orphelins += 1
	g._save(4)
	var l1: bool = await g._load(4)
	var rep := 0
	for l in g._load_report:
		if str(l).contains("lieu de travail introuvable"):
			rep += 1
	print("SONDE chargement initial %s ; %d employeurs démolis ; %d personnes avec un employeur disparu en mémoire au moment de sauvegarder" % [str(l0), demolis, orphelins])
	print("SONDE rechargement accepté sans question : %s ; question : « %s » ; lignes « lieu de travail introuvable » : %d" % [str(l1), str(g._load_question), rep])
	print("SONDE RÉSULTAT : %s" % ("BON" if l1 and rep == 0 else "MAUVAIS"))
	_effacer(4)
	quit(0)


func _process(delta: float) -> bool:
	t += delta
	if not started and t > 0.5:
		started = true
		_run()
	return false
