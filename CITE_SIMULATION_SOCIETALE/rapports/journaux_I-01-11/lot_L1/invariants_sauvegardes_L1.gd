extends SceneTree
## Lot L1 (rapport de lot) : invariants actifs sur les sauvegardes. Pour chaque sauvegarde de
## référence au format 10 : chargement (migration 10 → 11), 35 jours avec contrôle chaque jour,
## sauvegarde au format 11 et rechargement, sauvegarde automatique et rechargement.
## Emplacement 4 et fichiers « ville_testauto_* », nettoyés à la fin.
##     godot --headless --path . -s <chemin>/invariants_sauvegardes_L1.gd

const Inv = preload("res://outils/tests/invariants.gd")
const FIXTURES := "res://outils/tests/sauvegardes_v10/"

var g
var t := 0.0
var started := false
var ok := 0
var ko := 0


func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)


func check(name: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", name, detail])


func _effacer(prefixe: String) -> void:
	var dir := DirAccess.open("user://")
	for fname in dir.get_files():
		if fname.begins_with(prefixe):
			dir.remove(fname)


func _inv(nom: String) -> bool:
	var e: Array = Inv.check_all(g)
	check("%s : invariants actifs (%s)" % [nom, ", ".join(Inv.actifs())], e.is_empty(), "" if e.is_empty() else str(e.slice(0, 5)))
	return e.is_empty()


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await process_frame
	g.auto_base = "user://ville_testauto"
	g.autosave_in_tests = true
	for fx in ["ville_3.json", "ville_6.json", "ville_8.json"]:   # ville_7 est abîmée exprès (refusée, test_i0108)
		_effacer("ville_4.")
		_effacer("ville_testauto")
		var f := FileAccess.open("user://ville_4.json", FileAccess.WRITE)
		f.store_buffer(FileAccess.get_file_as_bytes(FIXTURES + fx))
		f.close()
		var charge: bool = await g._load(4)
		check("%s : chargé (format 10 → 11)" % fx, charge, "(%d bâtiments)" % g._bld.size())
		if not charge:
			continue
		_inv(fx + " après chargement")
		var mauvais := 0
		var premier := ""
		for k in 35:
			g._clock.run_days(1)
			g._autosave_tick()
			var e: Array = Inv.check_all(g)
			if not e.is_empty():
				mauvais += 1
				if premier == "":
					premier = "jour %d : %s" % [g._day_index(), str(e.slice(0, 3))]
		check("%s : 35 jours, invariants tenus chaque jour" % fx, mauvais == 0, "(%d jour(s) en échec ; %s)" % [mauvais, premier])
		check("%s : sauvegarde au format 11" % fx, g._save(4))
		charge = await g._load(4)
		check("%s : rechargé depuis le format 11" % fx, charge)
		_inv(fx + " après rechargement du format 11")
		var w: int = g._autosave("lot L1")
		check("%s : sauvegarde automatique écrite" % fx, w > 0)
		charge = await g._load(g.latest_auto())
		check("%s : rechargé depuis la sauvegarde automatique" % fx, charge)
		_inv(fx + " après rechargement de la sauvegarde automatique")
	_effacer("ville_4.")
	_effacer("ville_testauto")
	print("TEST lot L1 invariants et sauvegardes : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)


func _process(delta: float) -> bool:
	t += delta
	if not started and g._booted and t > 1.0:
		started = true
		_run()
	if t > 1500.0:
		print("TEST ÉCHEC délai dépassé")
		quit(2)
	return false
