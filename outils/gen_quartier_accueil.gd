extends SceneTree
## Construit le quartier montré derrière l'écran d'accueil (bench/accueil/quartier/) : une baie
## de la côte ouest de la Corse, un quai planté, une place centrale avec sa tour de l'horloge,
## des tours de bureaux, des immeubles, puis des maisons. À relancer si le format des
## sauvegardes ou les bâtiments changent :
##   godot --headless --path . -s outils/gen_quartier_accueil.gd

const Lien := preload("res://bench/planete/planete_lien.gd")
const Registre := preload("res://bench/planete/planete_registre.gd")
const Decor := preload("res://bench/accueil/decor.gd")
const TMP := "user://quartier_accueil/"
const JOURS := 14

var g
var N := 64


func _initialize() -> void:
	seed(7)
	Registre.racine = TMP
	var c := Decor.CARRE
	Lien.demande = {"action": "fonder", "graine": Decor.GRAINE, "niveau": Decor.NIVEAU, "face": c.x, "x": c.y, "y": c.z, "taille": Decor.TAILLE,
		"nom": "Baie-Claire", "systeme": [Decor.GRAINE, Decor.NIVEAU], "genre": "", "sol": preload("res://bench/planete/planete_gen.gd").VERSION, "endroit": true}
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)
	while not g._partie_active or not g._booted:
		await process_frame
	for k in 5:
		await process_frame
	N = g.N
	g._set_speed(0.0)
	_batir()
	await _peupler()
	_soigner()
	g._time = floorf(g._time / g.day_cycle_s) * g.day_cycle_s + fposmod(Decor.PHASE_HAUT - g.start_time_of_day, 1.0) * g.day_cycle_s
	print("Quartier : %d bâtiments, %d habitants" % [g._bld.size(), g._pop])
	if not g.planete_sauver():
		print("ÉCHEC : sauvegarde")
		quit(1)
		return
	var de := Registre.dossier(Decor.GRAINE, Decor.NIVEAU)
	var vers: String = Decor.RACINE + de.trim_prefix(TMP)
	DirAccess.make_dir_recursive_absolute(vers)
	for f in ["planete.json", "ville_%s.json" % Registre.cle(c.x, c.y, c.z)]:
		var e := DirAccess.copy_absolute(de + f, vers + f)
		print(vers + f, " ", "écrit" if e == OK else "ÉCHEC", " ", FileAccess.get_file_as_bytes(vers + f).size() / 1024, " Ko")
	quit()


func _eau(x: int, z: int) -> bool:
	return x < 0 or g._terrain[z * N + x] == g.T_WATER


## Première case de terre, du côté de la mer (ouest).
func _rive(z: int) -> int:
	var x := 0
	for k in N:
		if _eau(k, clampi(z, 0, N - 1)):
			x = k + 1
	return x


func _route(x0: int, z0: int, x1: int, z1: int, t: int) -> void:
	for z in range(mini(z0, z1), maxi(z0, z1) + 1):
		for x in range(mini(x0, x1), maxi(x0, x1) + 1):
			if x >= 0 and x < N and z >= 0 and z < N and not _eau(x, z) and maxi(t, 0) >= int(g._road[z * N + x]):
				g._diag._set_road(z * N + x, t)


var _quai: Array = []


func _batir() -> void:
	g._road.fill(0)
	g._ledger.open(9000000.0)
	g._milestone = 4
	# Le quai suit la baie, par marches de six cases.
	for z in N:
		_quai.append(0)
	var avant := -1
	for b in range(1, N - 2, 6):
		var x := 0
		for z in range(b, mini(b + 7, N)):
			x = maxi(x, _rive(z))
		x += 3
		for z in range(b, mini(b + 6, N)):
			_quai[z] = x
		_route(x, b, x, mini(b + 6, N - 2), g.R_STREET)
		if avant >= 0:
			_route(avant, b, x, b, g.R_STREET)
		avant = x
	# Trame : une avenue le long de la baie, une avenue vers la mer, des rues entre elles.
	for x in [27, 33, 39, 45, 51, 57]:
		_route(x, 1, x, N - 3, g.R_AVENUE if x == 33 else g.R_STREET)
	for z in [7, 13, 19, 25, 31, 37, 43, 49, 55]:
		_route(int(_quai[z]), z, N - 3, z, g.R_AVENUE if z == 31 else g.R_STREET)
	_route(21, 37, 21, N - 3, g.R_STREET)
	# Aucune route à l'ouest du quai.
	for z in N:
		for x in int(_quai[z]):
			if g._road[z * N + x] != 0 and (z == 0 or x < int(_quai[maxi(z - 1, 0)])):
				g._road[z * N + x] = 0
	g._on_roads_changed()
	for r in [Vector2i(33, 31), Vector2i(45, 31), Vector2i(33, 43)]:
		if g._roundabout_ok(r.y * N + r.x):
			g._rbt[r.y * N + r.x] = 1
	g._on_roads_changed()
	# Place centrale (28-32 × 32-36) : horloge, fontaines, grand parc ; quai planté.
	for e in [[g.L_CLOCK, 32, 34], [17, 30, 34], [17, 29, 33], [17, 31, 33], [17, 29, 35], [17, 31, 35], [17, 30, 32], [17, 30, 36],
			[18, 34, 32], [18, 36, 32], [18, 34, 34], [18, 36, 34], [28, 28, 37 - 7], [29, 34, 29], [13, 40, 44], [12, 46, 32], [14, 38, 30], [15, 46, 30],
			[21, 52, 44], [20, 40, 50], [13, 28, 20], [10, 58, 3], [10, 58, 5], [11, 58, 8], [11, 58, 9], [11, 58, 10], [27, 59, 11], [25, 59, 14], [25, 59, 17], [12, 22, 44], [24, 40, 26], [32, 28, 44]]:
		_service(e[0], e[1], e[2])
	for z in range(1, N - 2):
		for x in range(int(_quai[z]) - 2, int(_quai[z])):
			if not _eau(x, z) and g._road[z * N + x] == 0 and g._lot[z * N + x] < 0:
				_service(17 if (z % 9 == 4 and x == int(_quai[z]) - 1) else 16, x, z)
	# Zones, de la mer vers les terres : vieille ville, centre, immeubles, maisons.
	for z in N:
		for x in N:
			var i := z * N + x
			if g._road[i] != 0 or g._lot[i] >= 0 or x <= int(_quai[z]) or x > 61 or z < 1 or z > 60 or not g._buildable(i) or g._dist[i] > 3:
				continue
			var r := Vector2(x - 40, (z - 27) * 1.1).length()
			var h := fposmod(sin(x / 6 * 12.9 + z / 6 * 78.2) * 43758.5, 1.0)
			var zone: int = g.Z_RES
			var dens := 0
			if r < 9.0:
				zone = g.Z_OFF if h < 0.6 else g.Z_RES
				dens = 2
			elif r < 16.0:
				zone = g.Z_COM if h < 0.25 else (g.Z_OFF if h < 0.4 else g.Z_RES)
				dens = 2 if h > 0.72 else 1
			elif r < 26.0:
				zone = g.Z_COM if h < 0.15 else g.Z_RES
				dens = 1 if h < 0.7 else 0
			elif x > 53 and z > 50:
				zone = g.Z_IND
			g._zone[i] = zone
			g._zdens[i] = dens
	g._on_zones_changed()
	for z in N:
		for x in N:
			var i := z * N + x
			if g._zone[i] != 0 and g._lot[i] < 0:
				g._place_lot(i, int(g._zone[i]))
	for k in [g.S_POWER, g.S_WATER, g.S_DUMP, g.S_SEWAGE]:
		g._budget[k] = 150
	_finir()


func _service(k: int, x: int, z: int) -> void:
	g._svc_type = k
	var s: Vector2i = g.SVC[k].size
	if g._service_spot_ok(Vector2i(x, z), s):
		g._place_service(Vector2i(x, z))
	elif k != 16:
		print("  pas de place : ", g.SVC[k].full, " ", x, ",", z)


func _finir() -> void:
	for b in g._bld.values():
		b.build = 0.0
		b.erase("works")
		b["hp"] = 100.0
		b.reno = false
	g._compute_effects()
	g._compute_stats()


func _peupler() -> void:
	g._settle_demand = 9000.0
	for j in JOURS:
		g._settle_demand = maxf(g._settle_demand, 4000.0)
		g._clock.run_days(1)
		if g._ui._cfg != null and g._missions:
			g._set_speed(0.0)
		_finir()
		for k in 2:
			await process_frame
	print("  habitants : ", g._pop, " logements : ", g._housing)


## Prêt pour la photo : ni chantier, ni panne, ni abandon ; quelques étages de plus au centre.
func _soigner() -> void:
	for b in g._bld.values():
		if int(b.kind) in [g.Z_OFF, g.Z_RES] and int(b.get("dens", 0)) == 2:
			b.floors = int(b.floors * 1.25) + 2
			b.h = b.floors * 3.0 + 0.6
			b.level = 3
		b.occ = g.OCC_OCCUPIED
	_finir()
