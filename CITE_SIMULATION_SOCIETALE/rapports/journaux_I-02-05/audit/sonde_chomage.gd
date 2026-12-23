extends SceneTree
## I-02-05, audit : départs pour chômage de longue durée (05_01 §C.7) dans une ville où les
## emplois manquent. Copie avec prototype_C7.py (départs activés). Ville des tests (graine 77,
## _auto_city, 3 000 lots, demande d'installation 4 000), 3 jours joués ; puis une partie des
## bâtiments d'emploi (commerces, bureaux, industrie) est marquée abandonnée (--fermes N : N sur 10).
## 12 jours (4 années de vie) à × 8 en images réelles ; une ligne par jour.
##     godot --headless --path <copie> -s res://.../sonde_chomage.gd

var g
var c
var t := 0.0
var started := false
var pauses := 0
var FERME_SUR_10 := 5   # bâtiments d'emploi fermés, sur 10 (--fermes N)


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--fermes":
			FERME_SUR_10 = int(a[i + 1])
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)


func longs(day: int) -> Array:
	var chom := 0
	var tot := 0
	for h in c.hh.n:
		var w := int(c.hh.weight[h])
		tot += w
		var act := 0
		var lg := 0
		for k in c.hh.size[h]:
			var i: int = c.hh.member(h, k)
			var st := int(c._status[i])
			if st == 3 or st == 4:
				act += 1
				if st == 4 and int(c._unemp[i]) >= 0 and day - int(c._unemp[i]) > 3:
					lg += 1
		if act > 0 and lg == act:
			chom += w
	return [chom, tot]


func jour(n: int) -> void:
	var cible: int = int(g._last_day) + n
	while int(g._last_day) < cible:
		if g._sim_speed <= 0.0:
			pauses += 1
			g._set_speed(8.0)
		await process_frame


func _run() -> void:
	g._ui._close_menu()
	seed(77)
	await g._new_game(0, "Sonde chômage", 900000.0)
	c = g._citizens
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	g._set_speed(8.0)
	await jour(3)
	var fermes := 0
	var k := 0
	for b in g._bld.values():
		if int(b.kind) == g.Z_COM or int(b.kind) == g.Z_OFF or int(b.kind) == g.Z_IND:
			k += 1
			if k % 10 < FERME_SUR_10:
				b.occ = g.OCC_ABANDONED
				fermes += 1
	g._compute_stats()
	print("SONDE ville : %d habitants, %d ménages ; %d bâtiments d'emploi fermés ; emplois %d" % [c.total(), c.hh.n, fermes, g._jobs])
	print("SONDE jour;pop;menages_pond;chomage;chom_long_pond;dep_chom_hh;dep_chom_pers;plafond_atteint;arr_hh")
	var d = g._demography
	var pp: Dictionary = (d.proto as Dictionary).duplicate()
	var arr0: int = int(c.sonde.arr_hh)
	for j in 12:
		await jour(1)
		var day: int = g._last_day
		var r := longs(day)
		print("SONDE %d;%d;%d;%.3f;%d;%d;%d;%d;%d" % [day, c.total(), r[1], g._unemployment, r[0],
			int(d.proto.chomage_hh) - int(pp.chomage_hh), int(d.proto.chomage_pers) - int(pp.chomage_pers),
			int(d.proto.chomage_plafond) - int(pp.chomage_plafond), int(c.sonde.arr_hh) - arr0])
		pp = (d.proto as Dictionary).duplicate()
		arr0 = int(c.sonde.arr_hh)
	g._set_speed(0.0)
	print("SONDE arrêts du jeu levés : %d" % pauses)
	print("SONDE FIN")
	quit(0)


func _process(dt: float) -> bool:
	t += dt
	if not started and g != null and g._booted:
		started = true
		_run()
	return t > 1500.0
