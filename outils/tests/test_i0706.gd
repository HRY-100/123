extends SceneTree
## Intervention I-07-06 : épisodes extrêmes et exposition (09 §8 ; 05_07 §C.6 à C.8 ; P5.7-D3).
##
## T-OBL-11 / T-INT-03 (canicule et inondation forcées : effets, fin de l'épisode ; aucun
## épisode pendant le rattrapage), T-ENV-08 (canicule : électricité + 15 %, besoins des 75 ans
## et plus en hausse), T-ENV-09 (inondation : cases basses, imperméables, proches de l'eau ;
## bassin de rétention), T-ENV-12 (« Désactivés » : aucun épisode en 360 jours), grâce,
## fréquences, sécheresse, exposition et risque sanitaire simulé, sauvegarde.
##     godot --headless --path . -s res://outils/tests/test_i0706.gd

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


func frames(n: int) -> void:
	for k in n:
		await process_frame


func _process(delta: float) -> bool:
	t += delta
	if not started and g != null and g._booted and t > 1.0:
		started = true
		_run()
	return false


func day() -> void:
	g._clock.run_days(1)
	await frames(2)


## n jours simulés par le climat seul, à partir du jour d0 : [canicules, sécheresses, inondations, épisodes].
func climat_seul(d0: int, n: int) -> Array:
	var cl = g._climate
	cl.reset()
	var hw := 0
	var dr := 0
	var fl := 0
	for d in range(d0, d0 + n):
		var h0: bool = cl.heatwave
		var s0: bool = cl.drought
		cl.simulate(d)
		hw += int(cl.heatwave and not h0)
		dr += int(cl.drought and not s0)
		fl += int(cl.flood_day == d)
	return [hw, dr, fl, int(cl.episodes_total)]


func poser(k: int, cx: int, cz: int, rmax: float) -> int:
	g._money = maxf(float(g._money), 1000000.0)
	g._svc_type = k
	var size: Vector2i = g.SVC[k].size
	for z in range(maxi(1, cz - int(rmax)), mini(g.N - 4, cz + int(rmax))):
		for x in range(maxi(1, cx - int(rmax)), mini(g.N - 4, cx + int(rmax))):
			var o := Vector2i(x, z)
			if not g._service_spot_ok(o, size) or not g._service_victims(o, size).is_empty():
				continue
			g._place_service(o)
			for id in g._bld.keys():
				var b: Dictionary = g._bld[id]
				if int(b.kind) == k and int(b.x) == x and int(b.z) == z:
					b.build = 0.0
					return int(id)
	return -1


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	await g._new_game(0, "Episodes", 900000.0)
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	await day()
	var cl = g._climate
	var E = g._environ
	var N: int = g.N
	check("réglage « Épisodes climatiques » : « Réduits » par défaut", cl.level() == 1 and cl.EP_LEVELS[1] == "Réduits")
	check("vues « Chaleur » et « Risque d'inondation »", "Chaleur" in g.VIEWS and "Risque d'inondation" in g.VIEWS)
	var pop0: float = float(g._pop)
	g._pop = maxf(pop0, 1000.0)

	# --- T-ENV-12 : « Désactivés » → aucun épisode en 360 jours ---
	cl.level_force = 0
	var r0: Array = climat_seul(100, 360)
	check("T-ENV-12 : « Désactivés » : aucun épisode en 360 jours", int(r0[3]) == 0 and int(r0[0]) + int(r0[1]) + int(r0[2]) == 0, str(r0))
	# Fréquences sur 20 ans : « Normaux » puis « Réduits ».
	cl.level_force = 2
	var rn: Array = climat_seul(100, 7200)
	cl.level_force = 1
	var rr: Array = climat_seul(100, 7200)
	check("« Normaux » : canicules (≈ 15 % des étés), sécheresses et inondations sur 20 ans", int(rn[0]) >= 1 and int(rn[0]) <= 8 and int(rn[1]) >= 1 and int(rn[2]) >= 5, "canicules, sécheresses, inondations : %s" % str(rn))
	check("« Réduits » : environ deux fois moins d'épisodes", int(rr[3]) < int(rn[3]) and int(rr[3]) > 0, "%d contre %d" % [int(rr[3]), int(rn[3])])
	# Grâce : aucun épisode les 30 premiers jours, ni sous 500 habitants.
	cl.level_force = 2
	var r_debut: Array = climat_seul(0, 30)
	g._pop = 100.0
	var r_petit: Array = climat_seul(100, 3600)
	g._pop = maxf(pop0, 1000.0)
	check("grâce : aucun épisode les 30 premiers jours ni sous 500 habitants", int(r_debut[3]) == 0 and int(r_petit[3]) == 0, "%s / %s" % [str(r_debut), str(r_petit)])
	# Rattrapage d'absence (catching_up) : aucun épisode démarré.
	g._catching_up = true
	var r_rat: Array = climat_seul(100, 3600)
	g._catching_up = false
	check("T-OBL-11 : rattrapage d'absence : aucun épisode démarré", int(r_rat[3]) == 0, str(r_rat))
	cl.reset()

	# --- T-ENV-08 / T-OBL-11 : canicule forcée 5 jours (réglage « Normaux ») ---
	cl.level_force = 2
	for k in 3:
		poser(g.S_POWER, N / 2, N / 2, 30.0)
	for k in 3:
		await day()
	g._compute_effects()
	var pw0 := int(g._power_use)
	var e75_0 := 0.0
	for k in 3:
		await day()
		e75_0 += float(g._institutions.need75_exp)
	var d0 := int(g._last_day) + 1
	cl.force_heatwave(d0, 5)
	await day()
	check("canicule forcée : épisode en cours, T max > 33 °C", cl.heatwave and float(cl.t_mean) + 4.0 > 33.0, "T moy %.1f" % float(cl.t_mean))
	check("bandeau : « CANICULE »", cl.banner(15.0).contains("CANICULE"), cl.banner(15.0))
	g._compute_effects()
	var pw1 := int(g._power_use)
	check("T-ENV-08 : demande d'électricité + 15 %", absf(float(cl.power_factor()) - 1.15) < 1e-6 and float(pw1) >= 1.12 * float(pw0),
		"%d → %d (× %.3f)" % [pw0, pw1, float(pw1) / maxf(1.0, pw0)])
	var e75_1 := 0.0
	for k in 3:
		await day()
		e75_1 += float(g._institutions.need75_exp)
	check("T-ENV-08 : besoins de soins attendus des 75 ans et plus en hausse", e75_1 > 1.1 * e75_0, "%.2f → %.2f sur 3 jours" % [e75_0, e75_1])
	var hot_expo := 0.0
	for k in E.expo:
		hot_expo += float(E.expo[k])
	await day()
	await day()
	check("T-OBL-11 : fin de la canicule, électricité revenue à la normale", not cl.heatwave and float(cl.power_factor()) == 1.0)
	await day()
	var cool_expo := 0.0
	for k in E.expo:
		cool_expo += float(E.expo[k])
	check("exposition : la chaleur excessive pèse pendant la canicule", hot_expo > cool_expo, "%.1f → %.1f" % [hot_expo, cool_expo])
	var bornes := true
	for k in E.expo:
		bornes = bornes and float(E.expo[k]) >= 0.0 and float(E.expo[k]) <= 1.0
	check("exposition par logement dans [0, 1] ; risque sanitaire simulé par quartier", E.expo.size() > 0 and bornes and float(E.risk_max()[1]) > 0.0,
		"risque max %.3f (quartier %d)" % [float(E.risk_max()[1]), int(E.risk_max()[0])])

	# --- Sécheresse : châteaux d'eau − 30 %, incendies × 1,5 ---
	g._compute_effects()
	var wc0 := int(g._water_cap)
	cl.drought = true
	g._compute_effects()
	var wc1 := int(g._water_cap)
	check("sécheresse : capacité d'eau − 30 % et risque d'incendie × 1,5", wc0 > 0 and absf(float(wc1) / float(wc0) - 0.7) < 0.02 and float(cl.fire_factor()) == 1.5,
		"%d → %d" % [wc0, wc1])
	cl.drought = false
	g._compute_effects()

	# --- T-ENV-09 : inondation forcée près d'un lac posé à côté d'immeubles denses ---
	var cible := {}
	var lac := []
	for b in g._bld.values():
		if int(b.kind) > g.Z_IND or (int(b.kind) == g.Z_RES and int(b.get("dens", 1)) == 0 and int(b.floors) <= 2):
			continue   # bâti imperméable seulement (pas les jardins des logements anciens)
		var essai := []
		for r in range(1, 6):
			for z in range(int(b.z) - r, int(b.z) + int(b.d) + r):
				for x in range(int(b.x) - r, int(b.x) + int(b.w) + r):
					if essai.size() >= 10 or x < 1 or z < 1 or x >= N - 1 or z >= N - 1:
						continue
					var i := z * N + x
					if g._lot[i] < 0 and g._road[i] == 0 and int(g._terrain[i]) == g.T_LAND and not (i in essai):
						essai.append(i)
		if essai.size() >= 3:
			cible = b
			lac = essai
			break
	var ter0: PackedByteArray = g._terrain.duplicate()
	for i in lac:
		g._terrain[i] = g.T_WATER
	var hp0: float = float(cible.get("hp", 100.0))
	cl.force_heavy_rain(int(g._last_day) + 1)
	await day()
	var fl_ok := true
	for i in N * N:
		if E.flooded[i] == 1:
			var hr := 0.0
			if E._wnear[i] >= 0:
				hr = clampf((E._cell_h[i] - E._water_h[E._wnear[i]]) / 10.0, 0.0, 1.0)
			fl_ok = fl_ok and E._wdist[i] >= 1 and E._wdist[i] <= 3 and E.perm[i] < 0.5 and hr < 0.5
	check("inondation forcée : forte pluie et inondation du jour", cl.heavy and int(cl.flood_day) == int(g._last_day), cl.banner(12.0))
	check("T-ENV-09 : seules des cases basses, imperméables et proches de l'eau sont inondées", E.flooded_cells > 0 and fl_ok,
		"%d cases, %d bâtiments abîmés (lac de %d cases)" % [E.flooded_cells, E.flood_damaged, lac.size()])
	var hit := 0
	for b in g._bld.values():
		hit += int(int(b.get("flood", -99)) == int(g._last_day))
	check("T-ENV-09 : dégâts en PV des bâtiments touchés", hit > 0 and hit == E.flood_damaged, "%d bâtiments ; PV de l'immeuble voisin %.1f → %.1f" % [hit, hp0, float(cible.get("hp", 100.0))])
	# Bassin de rétention dans les quartiers du lac : risque ÷ 2, plus aucune case au-delà du seuil.
	var risque_avant := 0.0
	for i in N * N:
		risque_avant = maxf(risque_avant, E.flood_risk[i])
	var qs: int = g.Q_SIZE
	for i in lac:
		E.retention[(int(i / N) / qs) * (N / qs) + (i % N) / qs] = true
	for i in N * N:
		if E._wdist[i] >= 1 and E._wdist[i] <= 3:
			E.retention[(int(i / N) / qs) * (N / qs) + (i % N) / qs] = true
	E._flood_risk_map()
	var risque_apres := 0.0
	for i in N * N:
		risque_apres = maxf(risque_apres, E.flood_risk[i])
	E.flood(1.0)
	check("T-ENV-09 : bassin de rétention → risque réduit de moitié, aucune case inondée", absf(risque_apres - 0.5 * risque_avant) < 1e-4 and E.flooded_cells == 0,
		"risque max %.3f → %.3f" % [risque_avant, risque_apres])
	E.retention.clear()
	g._terrain = ter0
	await day()
	check("le lendemain : plus d'inondation", E.flooded_cells == 0 and int(cl.flood_day) != int(g._last_day))

	# --- Sauvegarde : état des épisodes ---
	cl.force_heatwave(int(g._last_day) + 1, 4)
	await day()
	var hw_s: Array = [cl.hw_start, cl.hw_end, cl.heatwave, cl.episodes_total]
	g._save(6)
	await g._load(6)
	await frames(5)
	g._set_speed(0.0)
	var cl2 = g._climate
	check("sauvegarde : canicule en cours relue (début, fin, compteur)", [cl2.hw_start, cl2.hw_end, cl2.heatwave, cl2.episodes_total] == hw_s, str(hw_s))
	cl2.level_force = -1
	g._pop = pop0

	print("RÉSULTAT : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)
