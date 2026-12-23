extends SceneTree
## Diagnostic du moral : décompose la satisfaction des logements terme par terme.
## godot --headless --path . -s res://outils/tests/diag_moral.gd
var g
var t := 0.0
var step := 0

func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)

func report(label: String) -> void:
	var nn: int = g.N * g.N
	var keys := ["base", "mood", "expect", "cov_sante", "cov_ecole", "cov_police", "cov_pompiers", "cov_loisirs", "cov_bus",
		"pollution", "bruit", "crime", "maladie", "trajet", "chomage", "misere", "sans_elec", "sans_eau", "feu"]
	var sum := {}
	for k in keys:
		sum[k] = 0.0
	var n := 0
	var no_pow := 0
	var no_wat := 0
	var zero := 0
	var hist := [0, 0, 0, 0, 0]
	for b in g._bld.values():
		if int(b.kind) != g.Z_RES or float(b.get("build", 0.0)) > 0.0:
			continue
		var i: int = b.z * g.N + b.x
		var pol := minf(g._pollution[i], 1.0)
		var noi := minf(g._noise[i], 1.0)
		var sick := clampf(0.3 - 0.35 * g._cov[i] + 0.6 * pol, 0.0, 1.0)
		var lu: float = g._citizens.home_unemployment(g._lot[i])
		var v := {"base": 0.64, "mood": g._mood, "expect": -0.2 * clampf(g._pop / g.EXPECT_POP, 0.0, 1.0),
			"cov_sante": 0.12 * g._cov_sat(g._cov[i]), "cov_ecole": 0.12 * g._cov_sat(g._cov[nn + i]), "cov_police": 0.08 * g._cov_sat(g._cov[2 * nn + i]),
			"cov_pompiers": 0.08 * g._cov_sat(g._cov[3 * nn + i]), "cov_loisirs": 0.15 * g._cov_sat(g._cov[4 * nn + i]), "cov_bus": 0.1 * g._cov_sat(g._cov[5 * nn + i]),
			"pollution": -0.4 * pol, "bruit": -0.15 * noi, "crime": -0.3 * g._crime[i], "maladie": -0.2 * sick,
			"trajet": -0.25 * smoothstep(15.0, 45.0, float(b.get("commute", 0.0))), "chomage": -0.45 * lu,
			"misere": -0.2 * minf(g._misery[i], 1.0), "sans_elec": -0.35 if not b.power else 0.0,
			"sans_eau": -0.3 if not b.water else 0.0, "feu": -0.3 if int(b.get("fire", 0)) > 0 else 0.0}
		for k in keys:
			sum[k] += v[k]
		n += 1
		no_pow += int(not b.power)
		no_wat += int(not b.water)
		zero += int(float(b.sat) <= 0.001)
		hist[mini(int(float(b.sat) * 5.0), 4)] += 1
	print("DIAG ---- ", label, " : ", n, " logements, moral affiché ", int(g._avg_sat * 100.0), " %, pop ", g._pop, ", chômage ", int(g._unemployment * 100.0), " %")
	print("DIAG sans électricité ", no_pow, ", sans eau ", no_wat, ", moral à 0 : ", zero, ", répartition par 20 % : ", hist)
	print("DIAG électricité ", g._power_use, " / ", g._power_cap, ", eau ", g._water_use, " / ", g._water_cap)
	var tot := 0.0
	for k in keys:
		tot += sum[k] / maxf(n, 1)
		print("DIAG   %-13s %+.3f" % [k, sum[k] / maxf(n, 1)])
	print("DIAG   somme (avant bornes 0..1) %+.3f" % tot)
	# Services : rayon effectif, charge, et part des logements couverts par carte.
	var per := {}
	for sb in g._bld.values():
		var k := int(sb.kind)
		if g._cov_slot(k) < 0:
			continue
		var f: float = g._budget_f(k)
		var r := maxi(1, roundi(g.SVC[k].radius * g.SVC_LV_RADIUS[g._svc_lv(sb)] * sqrt(f)))
		var key := str(g.SVC[k].name)
		if not per.has(key):
			per[key] = [0, r, 0.0]
		per[key][0] += 1
		per[key][2] += float(sb.get("load", 0.0))
	for key in per:
		print("DIAG service %-18s nombre %d rayon %d cases charge moyenne %.2f" % [key, per[key][0], per[key][1], per[key][2] / per[key][0]])
	for slot in 6:
		var covered := 0
		var m := 0.0
		for b in g._bld.values():
			if int(b.kind) != g.Z_RES:
				continue
			var v: float = g._cov[slot * nn + b.z * g.N + b.x]
			covered += int(v > 0.05)
			m += v
		print("DIAG carte %d : %d / %d logements couverts, moyenne %.2f" % [slot, covered, n, m / maxf(n, 1)])


## Moral recalculé avec d'autres réglages, pour chiffrer une correction avant de la faire.
## plateau : couverture pleine jusqu'à la moitié du rayon (v -> min(1, 2v)).
## exp_pop : population à laquelle l'exigence atteint son maximum (3 000 aujourd'hui).
func alt_moral(plateau: bool, exp_pop: float) -> float:
	var nn: int = g.N * g.N
	var tot := 0.0
	var n := 0
	for b in g._bld.values():
		if int(b.kind) != g.Z_RES or float(b.get("build", 0.0)) > 0.0:
			continue
		var i: int = b.z * g.N + b.x
		var c := []
		for slot in 6:
			var v: float = g._cov[slot * nn + i]
			c.append(minf(1.0, 2.0 * v) if plateau else v)
		var pol := minf(g._pollution[i], 1.0)
		var noi := minf(g._noise[i], 1.0)
		var lu: float = g._citizens.home_unemployment(g._lot[i])
		var mis := minf(g._misery[i], 1.0)
		var land := clampf(0.3 + 0.2 * c[0] + 0.2 * c[1] + 0.1 * c[2] + 0.1 * c[3] + 0.3 * c[4] - 0.6 * pol - 0.2 * noi, 0.0, 1.0)
		land = clampf(land + 0.1 * c[5], 0.0, 1.0)
		var cr := clampf(0.42 - 0.6 * c[2] + 0.35 * (1.0 - land) + 0.35 * lu + 0.25 * g._misery[i], 0.0, 1.0)
		var sick := clampf(0.3 - 0.35 * c[0] + 0.6 * pol, 0.0, 1.0)
		var sat: float = 0.64 + g._mood - 0.2 * clampf(g._pop / exp_pop, 0.0, 1.0) + 0.12 * c[0] + 0.12 * c[1] + 0.08 * c[2] \
			+ 0.08 * c[3] + 0.15 * c[4] + 0.1 * c[5] - 0.4 * pol - 0.15 * noi - 0.3 * cr - 0.2 * sick \
			- 0.25 * smoothstep(15.0, 45.0, float(b.get("commute", 0.0))) - 0.45 * lu - 0.2 * mis
		if not b.power:
			sat -= 0.35
		if not b.water:
			sat -= 0.3
		if int(b.get("fire", 0)) > 0:
			sat -= 0.3
		tot += clampf(sat, 0.0, 1.0)
		n += 1
	return tot / maxf(n, 1)


func scenarios(label: String) -> void:
	print("DIAG SCÉNARIOS %s : ancien réglage %d %% | couverture en plateau %d %% | exigence jusqu'à 25 000 hab. %d %% | les deux (réglage actuel) %d %%" % [label,
		int(alt_moral(false, 3000.0) * 100), int(alt_moral(true, 3000.0) * 100), int(alt_moral(false, 25000.0) * 100), int(alt_moral(true, 25000.0) * 100)])

func _run() -> void:
	g._ui._close_menu()
	# Cas 1 : ville automatique des tests (comme test_ui.gd).
	await g._new_game(0, "Diag", 900000.0)
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	report("ville automatique, juste construite")
	g._set_speed(8.0)
	await create_timer(25.0).timeout
	report("ville automatique, après ~25 s à x8")
	scenarios("ville automatique")
	# Cas 2 : même ville sans l'excès de centrales (la ville de test en pose 18, très polluantes ;
	# 4 suffisent à sa consommation).
	var plants := []
	for id in g._bld.keys():
		if int(g._bld[id].kind) == g.S_POWER:
			plants.append(id)
	for k in range(4, plants.size()):
		g._remove_building(plants[k])
	g._compute_effects()
	g._compute_stats()
	await create_timer(5.0).timeout
	report("ville automatique avec 4 centrales au lieu de 18")
	scenarios("4 centrales")
	quit()

func _process(d: float) -> bool:
	t += d
	if step == 0 and g != null and g._booted:
		step = 1
		_run()
	return t > 110.0
