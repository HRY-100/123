extends SceneTree
## Intervention I-07-05 : air persistant, bruit de jour et de nuit, sols, eau (09 §8 ;
## 05_07 §C.1 à C.4 ; P5.7-D1 et D4) ; stress (05_06 §C.7, reporté par D-203).
##
## T-ENV-01 (une source ajoutée augmente les émissions et l'air local), T-ENV-02 (vent et
## distance), T-ENV-04 (verdure), T-ENV-05 (persistance), T-ENV-06 (calage sur le tampon de
## la révision 17), T-ENV-10 (écrans bâtis), T-ENV-11 (plans d'eau), T-ENV-13 (coût),
## chauffage, trafic, bruit de nuit, sols, stress, sauvegarde et sauvegarde sans section.
## T-ENV-14 (emplacement 3) se mesure sur le PC du propriétaire.
##     godot --headless --path . -s res://outils/tests/test_i0705.gd

const EnvScript := preload("res://bench/environment.gd")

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


## Fait passer h heures simulées, en passes d'effets de « pas » heures.
func heures(h: float, pas := 6.0) -> void:
	var fait := 0.0
	while fait < h - 0.001:
		var dt := minf(pas, h - fait)
		g._time += dt * float(g.DAY_LENGTH) / 24.0
		g._compute_effects()
		fait += dt


## Météo forcée : vent (direction d'où il vient, vitesse), pluie.
func meteo(dir: float, spd: float, pluie := false, temp := 15.0) -> void:
	var cl = g._climate
	cl.day = maxi(0, int(g._last_day))
	cl.wind_dir = dir
	cl.wind_spd = spd
	cl.rain = pluie
	cl.heavy = false
	cl.t_mean = temp


func moyenne(a: PackedFloat32Array) -> float:
	var s := 0.0
	for v in a:
		s += v
	return s / maxf(1.0, float(a.size()))


## Air moyen dans un disque.
func air_disque(cx: int, cz: int, r: int) -> float:
	var N: int = g.N
	var s := 0.0
	var n := 0
	for z in range(maxi(0, cz - r), mini(N, cz + r + 1)):
		for x in range(maxi(0, cx - r), mini(N, cx + r + 1)):
			if Vector2(x - cx, z - cz).length() <= r:
				s += g._pollution[z * N + x]
				n += 1
	return s / maxf(1.0, n)


## Pose un service du type k à moins de « rmax » cases de la case cible, sans démolir de logement.
func poser(k: int, cx: int, cz: int, rmax: float) -> int:
	g._money = maxf(float(g._money), 1000000.0)
	g._svc_type = k
	var size: Vector2i = g.SVC[k].size
	for passe in 2:
		for z in range(maxi(1, cz - int(rmax)), mini(g.N - 4, cz + int(rmax))):
			for x in range(maxi(1, cx - int(rmax)), mini(g.N - 4, cx + int(rmax))):
				var o := Vector2i(x, z)
				if Vector2(x - cx, z - cz).length() > rmax or not g._service_spot_ok(o, size):
					continue
				var vict: Array = g._service_victims(o, size)
				if passe == 0 and not vict.is_empty():
					continue
				var habite := false
				for vid in vict:
					habite = habite or int(g._bld[vid].kind) == g.Z_RES
				if habite:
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
	await g._new_game(0, "Environnement", 900000.0)
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	await day()
	var E = g._environ
	var N: int = g.N
	check("module environment.gd créé ; vues « Bruit de nuit » et « Sols »", E != null and "Bruit de nuit" in g.VIEWS and "Sols" in g.VIEWS)
	check("sans temps simulé, l'air est l'équilibre des sources (tampon d'avant)", absf(moyenne(g._pollution) - moyenne(g._air_src)) < 1e-4 and not E.aged,
		"%.4f / %.4f" % [moyenne(g._pollution), moyenne(g._air_src)])

	# --- T-ENV-06 : calage sur le tampon de la révision 17 (sans vent, trafic ni chauffage) ---
	E.rev17 = true
	meteo(0.0, 0.0)
	await heures(240.0, 8.0)
	var m_air := moyenne(g._pollution)
	var m_src := moyenne(g._air_src)
	check("le champ vieillit avec le temps simulé", E.aged and E.last_dt > 0.0)
	check("T-ENV-06 : air moyen à ± 10 % du tampon de la révision 17", m_src > 0.0 and absf(m_air / m_src - 1.0) <= 0.10,
		"air %.4f, tampon %.4f, rapport %.3f" % [m_air, m_src, m_air / maxf(m_src, 1e-6)])
	E.rev17 = false

	# --- T-ENV-02 et T-ENV-05 : bac à sable (une source ponctuelle au centre) ---
	var bac = EnvScript.new()
	bac.setup(g)
	var src := PackedFloat32Array()
	src.resize(N * N)
	var c0 := 32 * N + 32
	src[c0] = 1.0
	meteo(270.0, 1.0)   # vent d'ouest, fort
	g._climate.wind_spd = 0.6
	for k in 150:
		bac._step(src, 1.0)
	var S: int = bac.S
	var at := func(x: int, z: int) -> float: return bac.air[(z + 1) * S + x + 1]
	var e4: float = at.call(36, 32)
	var w4: float = at.call(28, 32)
	var e8: float = at.call(40, 32)
	check("T-ENV-02 : vent d'ouest → air plus dégradé à l'est qu'à l'ouest", e4 > 2.0 * w4, "est %.4f, ouest %.4f" % [e4, w4])
	check("T-ENV-02 : l'air décroît avec la distance sous le vent", e4 > e8 and e8 > 0.0, "4 cases %.4f, 8 cases %.4f" % [e4, e8])
	meteo(0.0, 0.0)
	var bac2 = EnvScript.new()
	bac2.setup(g)
	for k in 200:
		bac2._step(src, 1.0)
	var zone := func(e) -> float:   # air moyen à 3 cases au plus de la source
		var sm := 0.0
		for z in range(29, 36):
			for x in range(29, 36):
				sm += float(e.air[(z + 1) * S + x + 1])
		return sm / 49.0
	var eq: float = zone.call(bac2)
	src[c0] = 0.0
	bac2._step(src, 1.0)
	var h1: float = zone.call(bac2)
	for k in 47:
		bac2._step(src, 1.0)
	var h48: float = zone.call(bac2)
	check("T-ENV-05 : source supprimée → l'air baisse peu à peu (pas en une passe)", h1 > 0.7 * eq and h1 < eq and h48 < 0.2 * eq,
		"équilibre %.4f, 1 h %.4f, 48 h %.4f" % [eq, h1, h48])
	var bac3 = EnvScript.new()
	bac3.setup(g)
	src[c0] = 1.0
	g._climate.rain = true
	for k in 200:
		bac3._step(src, 1.0)
	check("pluie : lessivage, air plus propre", zone.call(bac3) < 0.5 * eq, "%.4f / %.4f" % [zone.call(bac3), eq])
	meteo(0.0, 0.0)

	# --- T-ENV-01 : une centrale ajoutée augmente les émissions et l'air local ---
	var cx := 0
	var cz := 0
	var nres := 0
	for b in g._bld.values():
		if int(b.kind) == g.Z_RES:
			cx += int(b.x)
			cz += int(b.z)
			nres += 1
	cx = int(cx / maxi(1, nres))
	cz = int(cz / maxi(1, nres))
	g._compute_effects()
	var em0: float = float(E.emis.get("energie", 0.0))
	var pid := poser(g.S_POWER, cx, cz, 20.0)
	check("centrale posée pour T-ENV-01", pid >= 0)
	var pb: Dictionary = g._bld.get(pid, {})
	var px := int(pb.get("x", cx)) + 1
	var pz := int(pb.get("z", cz)) + 1
	var a0 := air_disque(px, pz, 3)
	g._compute_effects()
	var a_1 := air_disque(px, pz, 3)
	await heures(48.0)
	var a48 := air_disque(px, pz, 3)
	check("T-ENV-01 : émissions de la ville en hausse", float(E.emis.get("energie", 0.0)) > em0, "%.2f → %.2f" % [em0, float(E.emis.get("energie", 0.0))])
	check("T-ENV-01 : air local en hausse, progressivement", a_1 <= a0 + 1e-4 and a48 > a0 + 0.02, "avant %.3f, aussitôt %.3f, 48 h %.3f" % [a0, a_1, a48])

	# --- T-ENV-04 : un parc proche réduit l'air dans son rayon ---
	var park := poser(g.L_BIGPARK, px + 4, pz, 8.0)
	check("parc posé près de la centrale", park >= 0)
	var kb: Dictionary = g._bld.get(park, {})
	var kx := int(kb.get("x", px)) + 1
	var kz := int(kb.get("z", pz)) + 1
	var green := 0
	for z in range(maxi(0, kz - 3), mini(N, kz + 4)):
		for x in range(maxi(0, kx - 3), mini(N, kx + 4)):
			green += int(g._cov[4 * N * N + z * N + x] > 0.5)
	await heures(96.0)
	var avec_vert := air_disque(kx, kz, 2)
	var src_k := 0.0
	var nk := 0
	for z in range(kz - 2, kz + 3):
		for x in range(kx - 2, kx + 3):
			src_k += g._air_src[z * N + x]
			nk += 1
	src_k /= maxf(1.0, nk)
	check("T-ENV-04 : verdure → air sous l'équilibre sans verdure dans le rayon du parc", green > 0 and avec_vert < 0.97 * src_k,
		"%d cases vertes, air %.3f, sans verdure %.3f" % [green, avec_vert, src_k])

	# --- Chauffage et trafic ---
	meteo(0.0, 0.0, false, 0.0)
	g._compute_effects()
	var ch_froid: float = float(E.emis.get("chauffage", 0.0))
	meteo(0.0, 0.0, false, 20.0)
	g._compute_effects()
	var ch_doux: float = float(E.emis.get("chauffage", 0.0))
	check("chauffage : émissions par grand froid, aucune au-dessus de 16 °C", ch_froid > 0.0 and ch_doux == 0.0, "%.2f / %.2f" % [ch_froid, ch_doux])
	var qv: PackedInt32Array = g._mobility.q_veh
	var qv0 := qv.duplicate()
	if qv.size() == 64:
		for q in 64:
			qv[q] = 10 + (q % 7) * 10
		g._mobility.q_veh = qv
	g._compute_effects()
	check("trafic : émissions par quartier depuis l'instantané", float(E.emis.get("trafic", 0.0)) > 0.0, str(snappedf(float(E.emis.get("trafic", 0.0)), 0.01)))
	g._mobility.q_veh = qv0
	g._compute_effects()

	# --- Bruit de nuit, T-ENV-10 écrans bâtis ---
	check("bruit de nuit : plus faible que le bruit de jour en moyenne", moyenne(E.noise_night) < 0.6 * moyenne(g._noise) and moyenne(E.noise_night) > 0.0,
		"nuit %.3f, jour %.3f" % [moyenne(E.noise_night), moyenne(g._noise)])
	E.screens = false
	g._compute_effects()
	var sans_ecran: PackedFloat32Array = g._noise.duplicate()
	E.screens = true
	g._compute_effects()
	var derriere := -1
	var best := 0.0
	for i in N * N:
		if float(E._att[i]) < 0.99 and sans_ecran[i] > best:
			best = sans_ecran[i]
			derriere = i
	var sans := float(sans_ecran[derriere]) if derriere >= 0 else -1.0
	var avec := float(g._noise[derriere]) if derriere >= 0 else -1.0
	check("T-ENV-10 : bruit derrière un immeuble de 3 étages < bruit sans écran", derriere >= 0 and avec < sans and sans > 0.0, "%.3f < %.3f" % [avec, sans])

	# --- T-ENV-13 : coût de la passe air et bruit ---
	var maxu := 0
	for k in 10:
		g._time += float(g.DAY_LENGTH) / 24.0
		g._compute_effects()
		maxu = maxi(maxu, int(E.air_us))
	check("T-ENV-13 : passe air et bruit ≤ 2 ms (ici)", maxu <= 2000, "%d µs au plus sur 10 passes" % maxu)

	# --- Sols ---
	var ind := {}
	for id in g._bld:
		var b: Dictionary = g._bld[id]
		if int(b.kind) == g.Z_IND and not g.is_abandoned(b):
			ind = b
			break
	var ic := int(ind.get("z", 0)) * N + int(ind.get("x", 0))
	var s0: float = E.soil[ic]
	for k in 5:
		E.on_day()
	check("sols : pollution persistante sous une industrie active", not ind.is_empty() and float(E.soil[ic]) > s0 + 0.005, "%.4f → %.4f" % [s0, float(E.soil[ic])])
	var libre := -1
	for i in N * N:
		if int(g._zone[i]) == g.Z_RES and g._lot[i] < 0 and g._road[i] == 0:
			libre = i
			break
	var ok_avant: bool = libre >= 0 and g._lot_frontage(libre % N, int(libre / N), 1, 1, g.Z_RES) != Vector3.ZERO
	if libre >= 0:
		E.soil[libre] = 0.6
	var bloque: bool = libre >= 0 and g._lot_frontage(libre % N, int(libre / N), 1, 1, g.Z_RES) == Vector3.ZERO
	if libre >= 0:
		E.soil[libre] = 0.0
	check("sol > 0,5 : pas de logement neuf", bloque, "case libre %d, constructible avant : %s" % [libre, str(ok_avant)])

	# --- T-ENV-11 : plan d'eau (lac posé près d'immeubles) ---
	var res: Array = []
	for b in g._bld.values():
		if int(b.kind) == g.Z_RES:
			res.append(b)
	var lac := []
	var b0: Dictionary = res[0]
	for r in range(1, 7):
		for z in range(int(b0.z) - r, int(b0.z) + r + 1):
			for x in range(int(b0.x) - r, int(b0.x) + r + 1):
				if lac.size() >= 12 or x < 0 or z < 0 or x >= N or z >= N:
					continue
				var i := z * N + x
				if g._lot[i] < 0 and g._road[i] == 0 and int(g._terrain[i]) == g.T_LAND and not (i in lac):
					lac.append(i)
	var ter0: PackedByteArray = g._terrain.duplicate()
	for i in lac:
		g._terrain[i] = g.T_WATER
	g._net_grace = -9999
	for b in g._bld.values():
		b.sewer = true
	E.on_day()
	var wc: int = E._wcomp[lac[0]] if lac.size() > 0 else -1
	var q0: float = E.water_q[wc] if wc >= 0 else -1.0
	var proches := []
	for b in res:
		if E._wnear[int(b.z) * N + int(b.x)] == wc:
			proches.append(b)
	for b in proches:
		b.sewer = false
	for k in 10:
		E.on_day()
		for b in proches:
			b.sewer = false
	var q10: float = E.water_q[wc] if wc >= 0 else -1.0
	for b in g._bld.values():
		b.sewer = true
	for k in 10:
		E.on_day()
	var q20: float = E.water_q[wc] if wc >= 0 else -1.0
	check("T-ENV-11 : eaux usées non traitées → qualité du plan d'eau en baisse", wc >= 0 and proches.size() > 0 and q10 < q0 - 0.02,
		"%d cases d'eau, %d immeubles voisins, %.3f → %.3f" % [lac.size(), proches.size(), q0, q10])
	check("T-ENV-11 : épuration → la qualité remonte", q20 > q10, "%.3f → %.3f" % [q10, q20])
	g._terrain = ter0
	E.on_day()

	# --- Stress (05_06 §C.7) ---
	g._satisf.on_day()
	var st: Dictionary = g._satisf.stress
	var borne := true
	for k in st:
		borne = borne and float(st[k]) >= 0.0 and float(st[k]) <= 1.0
	check("stress par logement, borné à [0, 1]", st.size() > 0 and borne, "moyenne %.3f, part > 0,6 : %.3f" % [g._satisf.stress_avg, g._satisf.stress_hi])
	var sb := int(st.keys()[0])
	g._institutions._bcache.clear()
	var f0: float = float(g._institutions._bfactors(sb)[4])   # I-07-06 : facteur de stress à part
	st[sb] = 0.9
	g._institutions._bcache.clear()
	var f1: float = float(g._institutions._bfactors(sb)[4])
	check("stress > 0,6 → besoin de soins × 1,2", absf(f1 / f0 - 1.2) < 0.001, "%.3f → %.3f" % [f0, f1])
	g._institutions._bcache.clear()

	# --- Sauvegarde : air et sols relus tels quels ---
	E.soil[ic] = 0.33
	var pol0: PackedFloat32Array = g._pollution.duplicate()
	var wq0: PackedFloat32Array = E.water_q.duplicate()
	g._save(6)
	await g._load(6)
	await frames(5)
	g._set_speed(0.0)
	var E2 = g._environ
	var dmax := 0.0
	for i in N * N:
		dmax = maxf(dmax, absf(float(g._pollution[i]) - float(pol0[i])))
	check("sauvegarde : champ d'air relu (écart max)", dmax < 1e-4 and E2.aged, "%.6f" % dmax)
	check("sauvegarde : sols et qualité de l'eau relus", absf(float(E2.soil[ic]) - 0.33) < 1e-5 and E2.water_q.size() == wq0.size())
	# Sans section « env » : équilibre et estimation des sols au premier jour.
	E2.load_data({})
	g._compute_effects()
	check("sans section : air à l'équilibre des sources", absf(moyenne(g._pollution) - moyenne(g._air_src)) < 1e-4)
	E2.on_day()
	check("sans section : sols estimés sous les industries (≤ 0,4)", float(E2.soil[ic]) > 0.0 and float(E2.soil[ic]) <= 0.4, "%.3f" % float(E2.soil[ic]))

	print("RÉSULTAT : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)
