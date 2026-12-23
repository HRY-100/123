extends SceneTree
## Sonde du lot 5+ (I-05-01) : couverture des services par le réseau ; coût du calcul ;
## couverture moyenne pondérée par les habitants (clinique, école, police, pompiers).

var g
var c
var t := 0.0
var started := false


func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)


func _process(delta: float) -> bool:
	t += delta
	if not started and t > 1.0:
		started = true
		_run()
	return false


func _moyennes() -> Array:
	var nn: int = g.N * g.N
	var s := [0.0, 0.0, 0.0, 0.0]
	var p := 0.0
	for id in g._bld:
		var b: Dictionary = g._bld[id]
		if int(b.kind) != g.Z_RES:
			continue
		var n := maxf(1.0, float(c.home_count(int(id))))
		var i: int = int(b.z) * g.N + int(b.x)
		p += n
		for k in 4:
			s[k] += n * float(g._cov[k * nn + i])
	for k in 4:
		s[k] = snappedf(s[k] / maxf(1.0, p), 0.001)
	return s


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await g._new_game(0, "Acces", 900000.0)
	c = g._citizens
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	var nn: int = g.N * g.N
	var tot := [0.0, 0.0, 0.0, 0.0]
	for k in 4:
		for i in nn:
			tot[k] += float(g._cov[k * nn + i])
	var lv := 0.0
	var nres := 0
	for id in g._bld:
		if int(g._bld[id].kind) == g.Z_RES:
			lv += float(g._land[int(g._bld[id].z) * g.N + int(g._bld[id].x)])
			nres += 1
	print("SONDE valeur foncière moyenne des immeubles %.4f (%d immeubles)" % [lv / maxf(1.0, nres), nres])
	print("SONDE couverture moyenne (clinique, école, police, pompiers) : %s ; calcul %d µs" % [str(_moyennes()), int(g.get("net_cov_us") if g.get("net_cov_us") != null else -1)])
	var m := 0
	for k in 5:
		g._compute_effects()
		m = maxi(m, int(g.get("net_cov_us") if g.get("net_cov_us") != null else -1))
	print("SONDE calcul de l'accès par le réseau : %d µs au plus sur 5 passages" % m)
	quit()
