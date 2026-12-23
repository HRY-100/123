extends SceneTree
## Gestion d'état (audit du 9 déc. 2026) : flotte remise à zéro entre deux villes,
## incidents en cours sauvegardés, sauvegarde endommagée refusée sans effacer la ville.
## godot --headless --path . -s res://outils/tests/test_etat.gd
var g
var t := 0.0
var started := false
var fails := 0

func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)

func check(ok: bool, what: String) -> void:
	print("TEST ", "OK   " if ok else "ÉCHEC ", what)
	if not ok:
		fails += 1

func _run() -> void:
	g._ui._close_menu()
	seed(77)
	await g._new_game(0, "Etat", 900000.0)
	g._diag._auto_city()
	for i in 1500:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	var fl = g._fleet
	var d = g._dispatch
	# Un camion de livraison factice et un accident en cours avec épave.
	var cell := -1
	for i in g.N * g.N:
		if g._road[i] != 0 and g._road[i] != g.R_HIGHWAY:
			cell = i
			break
	fl._vehicles.append({"kind": fl.K_TRUCK, "pts": PackedVector3Array([Vector3.ZERO, Vector3.ONE]), "cells": PackedInt32Array([cell, cell]),
		"stops": PackedInt32Array(), "seg": 0, "t": 0.0, "wait": 0.0, "col": Color.WHITE, "loop": false, "home": cell, "phase": 0})
	var inc = d._new(d.T_ACC, -1, cell, [d.K_POLICE])
	inc.injured = true
	fl.add_wreck(cell, int(inc.id))
	var bid: int = g._bld.keys()[0]
	g._bld[bid].hp = 42.0
	g._bld[bid].soot = 0.5
	var nb: int = g._bld.size()
	g._save(9)
	# 1. Nouvelle ville : plus aucun véhicule de l'ancienne.
	await g._new_game(0, "Autre", 50000.0)
	check(fl._vehicles.is_empty(), "nouvelle ville : flotte vide (%d véhicules restants)" % fl._vehicles.size())
	check(fl.deliveries == 0 and fl.lines.is_empty(), "nouvelle ville : compteurs et lignes remis à zéro")
	check(d.incidents.is_empty(), "nouvelle ville : aucun incident")
	# 2. Chargement : accident et épave rétablis, PV et suie conservés.
	var ok: bool = await g._load(9)
	check(ok and g._bld.size() == nb, "chargement : %d bâtiments" % g._bld.size())
	var acc: Array = d.incidents.filter(func(i): return int(i.type) == d.T_ACC)
	check(acc.size() == 1 and bool(acc[0].get("injured", false)), "chargement : accident en cours rétabli")
	var wrecks: Array = fl._vehicles.filter(func(v): return int(v.kind) == fl.K_WRECK)
	check(wrecks.size() == 2, "chargement : épaves remises (%d)" % wrecks.size())
	var trucks: Array = fl._vehicles.filter(func(v): return int(v.kind) == fl.K_TRUCK)
	check(trucks.is_empty(), "chargement : pas de camion d'une autre ville")
	var hp_ok := false
	for b in g._bld.values():
		if absf(float(b.get("hp", 100.0)) - 42.0) < 0.01 and absf(float(b.get("soot", 0.0)) - 0.5) < 0.01:
			hp_ok = true
	check(hp_ok, "chargement : points de vie et suie conservés")
	# 3. Sauvegarde endommagée : refusée, ville conservée.
	var f := FileAccess.open("user://ville_7.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 10, "road": "", "zone": "", "money": 1.0}))
	f.close()
	var n0: int = g._bld.size()
	var bad: bool = await g._load(7)
	check(not bad and g._bld.size() == n0, "sauvegarde endommagée refusée, ville intacte")
	f = FileAccess.open("user://ville_7.json", FileAccess.WRITE)
	var txt := FileAccess.get_file_as_string("user://ville_9.json")
	var dd: Dictionary = JSON.parse_string(txt)
	dd.buildings[0].erase("h")
	f.store_string(JSON.stringify(dd))
	f.close()
	bad = await g._load(7)
	check(not bad and g._bld.size() == n0, "bâtiment incomplet refusé, ville intacte")
	print("TEST ETAT ", "RÉUSSI" if fails == 0 else "%d ÉCHEC(S)" % fails)
	quit()

func _process(dlt: float) -> bool:
	t += dlt
	if not started and g != null and g._booted:
		started = true
		_run()
	return t > 280.0
