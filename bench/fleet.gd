extends Node3D
## Vrais trajets : lignes de bus (arrêts posés par le joueur, itinéraire calculé sur les
## routes, arrêt de quelques secondes à chaque station) et camions qui livrent les
## commerces depuis les usines. Les autres véhicules restent gérés par la simulation.
##
## Phase 3b (5 décembre 2026) :
## - les bus transportent de vrais voyageurs : un habitant qui prend le bus (citizens.gd) attend
##   à l'arrêt le plus proche de chez lui ; le bus de sa ligne le prend (dans la limite des
##   places) et le dépose à l'arrêt le plus proche de sa destination, d'où il finit à pied ;
##   on voit les voyageurs qui attendent sous l'abribus ; au-delà d'une heure d'attente, il
##   renonce (compté) ;
## - véhicules d'urgence : camions de pompiers vers les incendies, ambulances vers les
##   immeubles touchés par la maladie, patrouilles de police dans les quartiers à
##   criminalité ; gyrophares ; les voitures leur cèdent le passage (city_sim.gd). Le résultat
##   (incendie maîtrisé…) reste calculé comme avant : le délai comptera en phase 4–5 ;
## - itinéraires par routes.gd : bus et camions respectent les sens uniques.

const Kit := preload("res://bench/building_kit.gd")
const MAX_BUSES := 40
const MAX_TRUCKS := 30
const LANE := 3.0
const BUS_SPEED := 9.0
const TRUCK_SPEED := 11.0
const STOP_WAIT := 4.0
const BUS_CAP := 80.0               # places par bus (habitants, groupes compris)
const GIVE_UP_H := 1.0              # heures d'attente avant de renoncer
const BUS_WALK := 6                 # cases de marche au plus jusqu'à un arrêt (rayon de la vue « Transports »)
# I-06-02 (05_05 §C.5, P5.5-D3) : bus et tarif par ligne, correspondance, ponctualité.
const BUSES_MIN := 1
const BUSES_MAX := 8
const FARE_DEFAULT := 1.5           # € par trajet ; 0 = gratuité
const FARE_MAX := 5.0
const SUB_CAP := 40.0               # abonnement mensuel = 30 × tarif, plafonné à 40 €
const SUB_TRIPS := 30.0
const XFER_DIST := 2                # correspondance : arrêts à 2 cases au plus
const XFER_MIN := 5.0               # pénalité d'une correspondance (minutes)
const DWELL_MIN := 2.0              # arrêt le plus court (s) : base de l'horaire théorique
const LATE_MIN := 2.0               # en retard au-delà de 2 minutes (échelle des trajets)
const REAL_SCALE := 8.0             # distances × 8 : même échelle que les durées de trajet (citizens._minutes)
const STOP_REAL_MIN := 0.5          # arrêt en minutes, à l'échelle des trajets [PI]
const EMERG_SPEED := 15.0
const MAX_EMERG := 40
const K_BUS := 2
const K_TRUCK := 1
const K_FIRE := 5
const K_AMB := 6
const K_POLICE := 7
const K_GARBAGE := 8                # camion-benne (phase 5)
const MAX_GARBAGE := 12
const K_WRECK := 20                 # voiture accidentée (phase 4), immobile, modèle « voiture »
const LINE_COLORS := [Color(0.95, 0.72, 0.1), Color(0.15, 0.55, 0.9), Color(0.85, 0.2, 0.25), Color(0.2, 0.7, 0.35),
	Color(0.6, 0.3, 0.75), Color(0.95, 0.5, 0.15)]

var game
var lines: Array = []          # [{stops: Array[int], color: Color}]
var cur_line := -1
var deliveries := 0
var collections := 0           # tournées de collecte terminées (phase 5)
var _gb_acc := 0.0
var _vehicles: Array = []      # {kind, pts, cells, stops, seg, t, wait, col, loop, line, load, home, phase}
var _bus_mm: MultiMesh
var _truck_mm: MultiMesh
var _emerg_mm: MultiMesh
var _wait_mm: MultiMesh         # voyageurs qui attendent aux arrêts
## Voyageurs : _queue[ligne][arrêt] = [[arrêt de descente, nombre, heure d'arrivée, case finale], …]
var _queue: Array = []
var _routes_ok: Array = []      # ligne en service (itinéraire trouvé)
var _link_cache := {}
var _link_ver := -1
var boarded_today: Array = []   # montées du jour par ligne
var boarded_last: Array = []    # montées de la veille par ligne
var gave_up_today := 0.0
var gave_up_last := 0.0
var emerg_runs := {K_FIRE: 0, K_AMB: 0, K_POLICE: 0}   # départs depuis le début
var _xfer := {}                 # I-06-02 : (l1 × 64 + l2) → [[k1, k2], …] arrêts de correspondance
var _theo: Array = []           # par ligne : heure théorique de passage à chaque arrêt depuis le départ (s)
var tour_s: Array = []          # par ligne : durée théorique d'un tour (s de jeu)
var tour_min: Array = []        # par ligne : la même, en minutes à l'échelle des trajets (D-176)
var passes_today: Array = []    # passages aux arrêts du jour, par ligne
var ontime_today: Array = []
var ontime_last: Array = []     # part à l'heure de la veille, par ligne (−1 : aucun passage)
var fares_today := 0.0          # recettes du jour (€ réels), encaissées à la fin de la journée
var fares_last := 0.0
var transfers_today := 0.0
var fare_notice := false        # première migration : tarif de 1,50 € posé sur les lignes
var buses_capped := false       # la dernière reconstruction a manqué de conducteurs ou de bus
var _ver := 0                   # augmente quand les lignes changent
var _car_mats: Array = []
var _stop_root: Node3D
var _spawn_acc := 0.0
var _rng := RandomNumberGenerator.new()


func setup(g) -> void:
	game = g
	_rng = g._registry.rng("flotte")   # I-01-07
	var mats := Kit.make_car_materials()
	_car_mats = mats.values()
	# Maillage combiné du kit (avec ombre au sol) : type 2 = bus, 1 = camion (INSTANCE_CUSTOM.y).
	var mesh := Kit.vehicles_mesh(mats, true)
	_bus_mm = _make_mm(mesh, MAX_BUSES, "Bus")
	_truck_mm = _make_mm(mesh, MAX_TRUCKS + 24, "Camions")
	_emerg_mm = _make_mm(mesh, MAX_EMERG, "Urgences")
	_wait_mm = MultiMesh.new()
	_wait_mm.transform_format = MultiMesh.TRANSFORM_3D
	_wait_mm.use_colors = true
	_wait_mm.use_custom_data = true
	_wait_mm.mesh = Kit.pedestrian_mesh()
	_wait_mm.instance_count = 240
	_wait_mm.visible_instance_count = 0
	var wmi := MultiMeshInstance3D.new()
	wmi.name = "VoyageursEnAttente"
	wmi.multimesh = _wait_mm
	wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var size: float = game.N * game.CELL
	wmi.custom_aabb = AABB(Vector3(-size, -1, -size), Vector3(size * 2, 400, size * 2))
	add_child(wmi)


func _make_mm(mesh: Mesh, cap: int, node_name: String) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = cap
	mm.visible_instance_count = 0
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var size: float = game.N * game.CELL
	mmi.custom_aabb = AABB(Vector3(-size, -1, -size), Vector3(size * 2, 400, size * 2))
	add_child(mmi)
	return mm


# --- Lignes de bus -------------------------------------------------------------------

func new_line() -> void:
	lines.append({"stops": [], "color": LINE_COLORS[lines.size() % LINE_COLORS.size()]})
	cur_line = lines.size() - 1
	game._show_toast("Ligne %d créée : cliquez sur des routes pour poser les arrêts (2 au minimum)" % (cur_line + 1))


func delete_line() -> void:
	if cur_line < 0 or cur_line >= lines.size():
		return
	lines.remove_at(cur_line)
	cur_line = lines.size() - 1
	rebuild()
	game._show_toast("Ligne supprimée")


## Ajoute un arrêt sur la case de route touchée, ou le retire s'il existe déjà.
func toggle_stop(idx: int) -> void:
	if game._road[idx] == 0:
		game._show_toast("Un arrêt se pose sur une route")
		return
	if cur_line < 0:
		new_line()
	var stops: Array = lines[cur_line].stops
	if idx in stops:
		stops.erase(idx)
	else:
		stops.append(idx)
	rebuild()
	if stops.size() >= 2 and not _has_depot():
		game._show_toast("Il faut un dépôt de bus (Service) pour faire rouler les lignes")


func _has_depot() -> bool:
	for b in game._bld.values():
		if int(b.kind) == game.S_BUS:
			return true
	return false


## Cases desservies (arrêts des lignes en service), pour la couverture « transports ».
func served_stops() -> Array:
	var out := []
	if not _has_depot():
		return out
	for l in lines:
		if l.stops.size() >= 2:
			out.append_array(l.stops)
	return out


## Recalcule itinéraires, bus et abribus (après un changement de lignes ou de routes).
func rebuild() -> void:
	_ver += 1
	_link_cache.clear()
	_vehicles = _vehicles.filter(func(v): return v.kind != K_BUS)
	# Voyageurs en attente : gardés si la ligne existe encore avec le même nombre d'arrêts.
	var old_q := _queue
	_queue = []
	_routes_ok = []
	for li in lines.size():
		var q := []
		for k in lines[li].stops.size():
			q.append([])
		if li < old_q.size() and old_q[li].size() == q.size():
			q = old_q[li]
		_queue.append(q)
		_routes_ok.append(false)
	while boarded_today.size() < lines.size():
		boarded_today.append(0.0)
	while boarded_last.size() < lines.size():
		boarded_last.append(0.0)
	boarded_today.resize(lines.size())
	boarded_last.resize(lines.size())
	for arr in [passes_today, ontime_today]:
		while arr.size() < lines.size():
			arr.append(0)
		arr.resize(lines.size())
	while ontime_last.size() < lines.size():
		ontime_last.append(-1.0)
	ontime_last.resize(lines.size())
	_theo = []
	tour_s = []
	tour_min = []
	for li in lines.size():
		_theo.append(PackedFloat32Array())
		tour_s.append(0.0)
		tour_min.append(0.0)
	if _stop_root:
		_stop_root.queue_free()
	_stop_root = Node3D.new()
	_stop_root.name = "Arrets"
	add_child(_stop_root)
	var shelters: Array[Transform3D] = []
	var lit: Array[float] = []
	var depot := _has_depot()
	# Bus de toutes les lignes bornés par MAX_BUSES et par les conducteurs des dépôts (taux
	# d'effectif des institutions, P5.4-D2).
	var cap_total := _bus_cap()
	var asked := 0
	buses_capped = false
	for li in lines.size():
		var l: Dictionary = lines[li]
		l.stops = l.stops.filter(func(s): return game._road[s] != 0)
		for s in l.stops:
			shelters.append(_shelter_xf(s))
			lit.append(0.0)
		if l.stops.size() < 2 or not depot:
			continue
		# Itinéraire en boucle : arrêt 1 → 2 → … → dernier → 1.
		var cells := PackedInt32Array()
		var stop_at := PackedInt32Array()
		var ok := true
		for k in l.stops.size():
			var a: int = l.stops[k]
			var b: int = l.stops[(k + 1) % l.stops.size()]
			var part := _bfs(a, b)
			if part.is_empty():
				ok = false
				break
			if cells.size() > 0:
				part.remove_at(0)
			stop_at.append(cells.size())
			cells.append_array(part)
		if not ok:
			game._show_toast("Ligne %d : arrêts non reliés par la route" % (li + 1))
			continue
		_routes_ok[li] = true
		var pts := _lane_points(cells)
		if not l.has("buses"):   # ligne d'avant I-06-02 : nombre de l'ancienne formule
			l.buses = clampi(int(pts.size() / 25.0 * float(game._budget_f(game.S_BUS))) + 1, 1, 4)
		if not l.has("fare"):
			l.fare = FARE_DEFAULT
		var n := clampi(int(l.buses), BUSES_MIN, BUSES_MAX)
		if asked + n > cap_total:
			n = maxi(0, cap_total - asked)
			buses_capped = true
		asked += n
		# Horaire théorique : distance jusqu'à chaque arrêt ÷ vitesse + arrêts les plus courts.
		var theo := PackedFloat32Array()
		var dist := 0.0
		var kk := 0
		for j in pts.size():
			if j > 0:
				dist += pts[j - 1].distance_to(pts[j])
			if kk < stop_at.size() and j == stop_at[kk]:
				theo.append(dist / BUS_SPEED + kk * DWELL_MIN)
				kk += 1
		_theo[li] = theo
		var tour_m: float = dist + pts[pts.size() - 1].distance_to(pts[0])
		tour_s[li] = tour_m / BUS_SPEED + stop_at.size() * DWELL_MIN
		tour_min[li] = tour_m * REAL_SCALE / BUS_SPEED / 60.0 + stop_at.size() * STOP_REAL_MIN
		for k in n:
			_vehicles.append({"kind": K_BUS, "pts": pts, "cells": cells, "stops": stop_at, "seg": int(pts.size() * k / float(n)) % maxi(1, pts.size() - 1),
				"t": 0.0, "wait": 0.0, "col": l.color, "loop": true, "line": li, "load": {}, "n": 0.0})
	if not shelters.is_empty():
		_stop_root.add_child(game._make_module_mmi(game._mod_meshes.bus, shelters, lit, "Abribus", 300.0))
	_build_xfer()


## Bus au plus pour toutes les lignes : MAX_BUSES × taux d'effectif moyen des dépôts.
func _bus_cap() -> int:
	var gi = game._institutions
	var r := 0.0
	var nd := 0
	for b in game._bld.values():
		if int(b.kind) == game.S_BUS and float(b.get("build", 0.0)) <= 0.0:
			r += gi.rate_of(b) if gi else 1.0
			nd += 1
	if nd == 0:
		return 0
	return int(round(MAX_BUSES * clampf(r / nd, 0.0, 1.0)))


## Arrêts de correspondance entre deux lignes en service : à XFER_DIST cases au plus.
func _build_xfer() -> void:
	_xfer.clear()
	var N: int = game.N
	for l1 in lines.size():
		if l1 >= _routes_ok.size() or not _routes_ok[l1]:
			continue
		for l2 in lines.size():
			if l2 == l1 or l2 >= _routes_ok.size() or not _routes_ok[l2]:
				continue
			var pairs := []
			var s1: Array = lines[l1].stops
			var s2: Array = lines[l2].stops
			for k1 in s1.size():
				for k2 in s2.size():
					var a: int = s1[k1]
					var b: int = s2[k2]
					if absi(a % N - b % N) + absi(a / N - b / N) <= XFER_DIST:
						pairs.append([k1, k2])
			if not pairs.is_empty():
				_xfer[l1 * 64 + l2] = pairs


## Prix d'un trajet sur la ligne : tarif, ou abonnement (30 × tarif plafonné à 40 €) ÷ 30.
func trip_price(li: int) -> float:
	if game and game.get("_policies") and game._policies.active_in("bus_gratuit"):
		return 0.0   # I-08-02 : politique « gratuité des bus »
	if li < 0 or li >= lines.size():
		return FARE_DEFAULT
	var f := clampf(float(lines[li].get("fare", FARE_DEFAULT)), 0.0, FARE_MAX)
	return minf(SUB_TRIPS * f, SUB_CAP) / SUB_TRIPS


## Abonnement mensuel moyen des lignes (budget des ménages).
func sub_month() -> float:
	if game and game.get("_policies") and game._policies.active_in("bus_gratuit"):
		return 0.0   # I-08-02 : politique « gratuité des bus »
	if lines.is_empty():
		return SUB_CAP
	var s := 0.0
	for li in lines.size():
		s += minf(SUB_TRIPS * clampf(float(lines[li].get("fare", FARE_DEFAULT)), 0.0, FARE_MAX), SUB_CAP)
	return s / lines.size()


## Attente moyenne à un arrêt (minutes, échelle des trajets) : demi-intervalle entre bus.
func wait_min(li: int) -> float:
	var nb := buses_of(li)
	if li < 0 or li >= tour_min.size() or nb <= 0:
		return 30.0
	return float(tour_min[li]) / nb / 2.0


## Réglages d'une ligne (joueur) : nombre de bus et tarif. Les bus sont refaits.
func set_buses(li: int, n: int) -> void:
	if li < 0 or li >= lines.size():
		return
	lines[li].buses = clampi(n, BUSES_MIN, BUSES_MAX)
	rebuild()


func set_fare(li: int, f: float) -> void:
	if li < 0 or li >= lines.size():
		return
	lines[li].fare = clampf(snappedf(f, 0.1), 0.0, FARE_MAX)
	_link_cache.clear()
	_ver += 1


func _shelter_xf(idx: int) -> Transform3D:
	var N: int = game.N
	var x := idx % N
	@warning_ignore("integer_division")
	var z := idx / N
	var c: Vector3 = game._cell_pos(x, z)
	for d in [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT]:
		if not game._has_road(x + int(d.x), z + int(d.z)):
			var p: Vector3 = c + d * 5.4
			p.y = 0.15 + game._relief.voie(p.x, p.z)
			return Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)), p)
	return Transform3D(Basis(), c + Vector3(0, 0.15, 0))


## Plus court chemin sur les routes : routes.gd (sens uniques respectés), sinon parcours en
## largeur simple.
func _bfs(a: int, b: int) -> PackedInt32Array:
	var N: int = game.N
	if a == b:
		return PackedInt32Array([a])
	if game._routes and game._routes.is_road(a) and game._routes.is_road(b):
		return game._routes.path(a, b)
	var prev := PackedInt32Array()
	prev.resize(N * N)
	prev.fill(-1)
	prev[a] = a
	var q := PackedInt32Array([a])
	var head := 0
	while head < q.size():
		var i := q[head]
		head += 1
		if i == b:
			break
		var x := i % N
		for nb in [i + 1 if x + 1 < N else -1, i - 1 if x > 0 else -1, i + N, i - N]:
			if nb >= 0 and nb < N * N and prev[nb] < 0 and game._road[nb] != 0:
				prev[nb] = i
				q.append(nb)
	if prev[b] < 0:
		return PackedInt32Array()
	var path := PackedInt32Array()
	var cur := b
	while cur != a:
		path.append(cur)
		cur = prev[cur]
	path.append(a)
	path.reverse()
	return path


func _pos(idx: int, N: int) -> Vector3:
	@warning_ignore("integer_division")
	var z := idx / N
	var c: Vector3 = game._cell_pos(idx % N, z)
	c.y = 0.0   # trajets à plat ; la hauteur est ajoutée au dessin
	return c


## Points de passage sur la voie de droite (conduite à droite ; plus loin du centre sur les
## avenues et autoroutes, à 2 voies par sens).
func _lane_points(cells: PackedInt32Array) -> PackedVector3Array:
	var N: int = game.N
	var pts := PackedVector3Array()
	for k in cells.size():
		var c := _pos(cells[k], N)
		var nxt := _pos(cells[mini(k + 1, cells.size() - 1)], N)
		var prv := _pos(cells[maxi(k - 1, 0)], N)
		var d := (nxt - prv)
		d.y = 0.0
		d = d.normalized() if d.length() > 0.01 else Vector3.FORWARD
		var t := int(game._road[cells[k]])
		var lane := 3.8 if t == game.R_AVENUE else (3.45 if t == game.R_HIGHWAY else LANE)
		pts.append(c + Vector3(-d.z, 0.0, d.x) * lane)
	return pts


# --- Collecte des déchets (phase 5) --------------------------------------------------

## Un camion-benne par tranche de 60 bâtiments collectés (12 au plus) : il part de la
## décharge ou de l'incinérateur, va jusqu'à une rue desservie et revient.
func _spawn_garbage() -> void:
	var n := 0
	for v in _vehicles:
		n += int(v.kind == K_GARBAGE)
	var bases := []
	var served := []
	for b in game._bld.values():
		var k := int(b.kind)
		if int(b.road) < 0:
			continue
		if (k == game.S_DUMP or k == game.S_INCIN) and float(b.get("build", 0.0)) <= 0.0:
			bases.append(int(b.road))
		elif k < game.S_POWER and bool(b.get("waste", false)):
			served.append(int(b.road))
	var wanted := mini(MAX_GARBAGE, int(served.size() / 60.0) + (1 if served.size() > 0 else 0))
	if bases.is_empty() or served.is_empty() or n >= wanted:
		return
	var home: int = bases[_rng.randi() % bases.size()]
	var go := _bfs(home, served[_rng.randi() % served.size()])
	if go.size() < 3:
		return
	var back := _bfs(go[go.size() - 1], home)
	var path := go.duplicate()
	if back.size() >= 2:
		back.remove_at(0)
		path.append_array(back)
	_vehicles.append({"kind": K_GARBAGE, "pts": _lane_points(path), "cells": path, "stops": PackedInt32Array(), "seg": 0, "t": 0.0,
		"wait": 0.0, "col": Color(0.25, 0.55, 0.3), "loop": false})


# --- Livraisons ----------------------------------------------------------------------

## I-06-04 : camion visible d'une livraison de la case « a » à la case « b ».
func _spawn_truck_on(a: int, b: int) -> void:
	if a < 0 or b < 0:
		return
	var path := _bfs(a, b)
	if path.size() < 3:
		return
	var col: Color = game._sim.CAR_COLORS[_rng.randi() % game._sim.CAR_COLORS.size()]
	_vehicles.append({"kind": K_TRUCK, "pts": _lane_points(path), "cells": path, "stops": PackedInt32Array(), "seg": 0, "t": 0.0,
		"wait": 0.0, "col": col, "loop": false})


func _spawn_truck() -> void:
	var inds := []
	var coms := []
	for b in game._bld.values():
		if b.road < 0 or game._road[b.road] == 0 or game.is_abandoned(b):
			continue
		if int(b.kind) == game.Z_IND:
			inds.append(b.road)
		elif int(b.kind) == game.Z_COM:
			coms.append(b.road)
	if coms.is_empty():
		return
	# Marchandises importées (production locale insuffisante) : le camion arrive du bord
	# de la carte ; sinon il part d'une usine de la ville.
	var start := -1
	var import_share := 0.0
	if game._goods_need > 0:
		import_share = clampf(1.0 - float(game._goods) / game._goods_need, 0.0, 1.0)
	if inds.is_empty() or _rng.randf() < import_share:
		var N: int = game.N
		var edges := []
		for k in N:
			for idx in [k, (N - 1) * N + k, k * N, k * N + N - 1]:
				if game._road[idx] != 0:
					edges.append(idx)
		if edges.is_empty():
			return
		start = edges[_rng.randi() % edges.size()]
	else:
		start = inds[_rng.randi() % inds.size()]
	var path := _bfs(start, coms[_rng.randi() % coms.size()])
	if path.size() < 3:
		return
	var col: Color = game._sim.CAR_COLORS[_rng.randi() % game._sim.CAR_COLORS.size()]
	_vehicles.append({"kind": K_TRUCK, "pts": _lane_points(path), "cells": path, "stops": PackedInt32Array(), "seg": 0, "t": 0.0,
		"wait": 0.0, "col": col, "loop": false})


func _process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_process_inner(delta)
	if game:
		game._prof_add("bus et camions", Time.get_ticks_usec() - t0)


func _process_inner(_delta: float) -> void:
	if game == null:
		return
	# Même horloge que la simulation : x1 à x8 sans plafond (avant : bloqué à x4).
	var dt: float = float(game._frame_dt) * maxf(game._sim_speed, 0.0)
	for m in _car_mats:
		m.set_shader_parameter("night", game._night)
	# Camions : autant que l'industrie en justifie.
	var trucks := 0
	for v in _vehicles:
		trucks += int(v.kind == K_TRUCK)
	# I-06-04 : un camion par livraison réelle des commerces (logistics), MAX_TRUCKS au plus ;
	# sans module logistique, règle d'avant.
	_spawn_acc += dt
	if game._logistics:
		if _spawn_acc > 0.5 and trucks < MAX_TRUCKS and not game._logistics.visual.is_empty():
			_spawn_acc = 0.0
			var lv: Array = game._logistics.take_visual()
			_spawn_truck_on(int(lv[0]), int(lv[1]))
	else:
		var wanted := mini(MAX_TRUCKS, int(game._goods_need / 60.0))
		if _spawn_acc > 1.5 and trucks < wanted:
			_spawn_acc = 0.0
			_spawn_truck()
	_gb_acc += dt
	if _gb_acc > 2.0:
		_gb_acc = 0.0
		_spawn_garbage()
	var hold_nodes := PackedInt32Array()
	var slow_segs := PackedInt32Array()
	var nb := 0
	var nt := 0
	var ne := 0
	var done := []
	for v in _vehicles:
		var pts: PackedVector3Array = v.pts
		if pts.size() < 2:
			done.append(v)
			continue
		if v.kind == K_WRECK:
			if nt < _truck_mm.instance_count:
				_truck_mm.set_instance_transform(nt, v.xf)
				_truck_mm.set_instance_color(nt, v.col)
				_truck_mm.set_instance_custom_data(nt, Color(0, 0, 0, 0))
				nt += 1
			continue
		var emerg: bool = v.kind >= K_FIRE and v.kind <= K_POLICE
		var speed := BUS_SPEED if v.kind == K_BUS else (EMERG_SPEED if emerg else TRUCK_SPEED)
		var moving := 0.0
		if v.wait > 0.0:
			v.wait -= dt
		else:
			var a: Vector3 = pts[v.seg]
			var b: Vector3 = pts[(v.seg + 1) % pts.size()]
			var seg_len := maxf(a.distance_to(b), 0.01)
			v.t += speed * dt / seg_len
			moving = speed if dt > 0.0 else 0.0
			while v.t >= 1.0:
				v.t -= 1.0
				v.seg += 1
				if v.seg >= pts.size() - 1 and not v.loop:
					break
				v.seg %= pts.size()
				if v.kind == K_BUS and v.seg in v.stops:
					v.wait = _serve_stop(v, v.stops.find(v.seg))
					v.t = 0.0
					break
			if not v.loop and v.seg >= pts.size() - 1:
				if emerg and v.phase == 0:
					# Sur place : dispatch.gd décide du résultat et du temps d'intervention, puis
					# le véhicule repart vers sa base.
					v.phase = 1
					v.wait = game._dispatch.on_arrival(int(v.inc), int(v.kind)) if game._dispatch else 4.0
					var back := _bfs(v.cells[v.cells.size() - 1], v.home)
					if back.size() >= 2:
						v.cells = back
						v.pts = _lane_points(back)
						v.seg = 0
						v.t = 0.0
						continue
				done.append(v)
				if v.kind == K_TRUCK:
					deliveries += 1
				elif v.kind == K_GARBAGE:
					collections += 1
				continue
		if emerg and v.wait <= 0.0 and v.phase == 0:
			# Les voitures cèdent le passage : carrefour suivant tenu, tronçon dégagé.
			var cells: PackedInt32Array = v.cells
			var k: int = mini(v.seg, cells.size() - 1)
			for j in range(k, mini(k + 3, cells.size())):
				hold_nodes.append(cells[j])
			if k + 1 < cells.size():
				slow_segs.append(cells[k] * 4 + _dir_of(cells[k], cells[k + 1]))
		var p0: Vector3 = pts[v.seg]
		var p1: Vector3 = pts[(v.seg + 1) % pts.size()]
		var pos := p0.lerp(p1, clampf(v.t, 0.0, 1.0))
		var fwd := p1 - p0
		var rot := Basis(Vector3.UP, atan2(fwd.x, fwd.z)) if fwd.length() > 0.01 else Basis()
		if game._relief.actif:
			var av := rot.z
			rot.z.y = game._relief.pente(pos.x, pos.z, av)
			pos.y += game._relief.voie(pos.x, pos.z)
		var xf := Transform3D(rot, pos)
		var mm := _bus_mm if v.kind == K_BUS else (_emerg_mm if emerg else _truck_mm)
		var i := nb if v.kind == K_BUS else (ne if emerg else nt)
		if i >= mm.instance_count:
			continue
		mm.set_instance_transform(i, xf)
		mm.set_instance_color(i, v.col)
		mm.set_instance_custom_data(i, Color(moving, float(v.kind), 0, 0))
		if v.kind == K_BUS:
			nb += 1
		elif emerg:
			ne += 1
		else:
			nt += 1
	for v in done:
		_vehicles.erase(v)
	_bus_mm.visible_instance_count = nb
	_truck_mm.visible_instance_count = nt
	_emerg_mm.visible_instance_count = ne
	if game._sim:
		game._sim.set_emergency(hold_nodes, slow_segs)
	_expire_waiting()
	_draw_waiting()


# --- Voyageurs (phase 3b) -----------------------------------------------------------

## Ligne qui relie deux cases de route : [ligne, arrêt de montée, arrêt de descente, case de
## l'arrêt de montée], ou [] si aucune ligne en service n'a d'arrêt à moins de BUS_WALK cases
## des deux. Mis en cache jusqu'au prochain changement des lignes.
@warning_ignore("integer_division")
func link(from_cell: int, to_cell: int) -> Array:
	if from_cell < 0 or to_cell < 0 or lines.is_empty() or not _has_depot_cached():
		return []
	var key := from_cell * 65536 + to_cell
	if _link_cache.has(key):
		return _link_cache[key]
	var N: int = game.N
	var best := []
	var best_w := 1 << 30
	for li in lines.size():
		if li >= _routes_ok.size() or not _routes_ok[li]:
			continue
		var st: Array = lines[li].stops
		var ko := -1
		var kd := -1
		var wo := 1 << 30
		var wd := 1 << 30
		for k in st.size():
			var c: int = st[k]
			var w1 := absi(c % N - from_cell % N) + absi(c / N - from_cell / N)
			var w2 := absi(c % N - to_cell % N) + absi(c / N - to_cell / N)
			if w1 < wo:
				wo = w1
				ko = k
			if w2 < wd:
				wd = w2
				kd = k
		if ko >= 0 and kd >= 0 and ko != kd and wo <= BUS_WALK and wd <= BUS_WALK and wo + wd < best_w:
			best_w = wo + wd
			best = [li, ko, kd, st[ko]]
	if best.is_empty() and not _xfer.is_empty():
		best = _link_xfer(from_cell, to_cell)
	if _link_cache.size() > 20000:
		_link_cache.clear()
	_link_cache[key] = best
	return best


var _depot_frame := -1
var _depot_ok := false


## I-06-02 : liaison avec une correspondance. Ligne 1 depuis l'arrêt le plus proche du départ,
## ligne 2 jusqu'à l'arrêt le plus proche de l'arrivée, changement à deux arrêts voisins.
## Renvoie [l1, ko, k1, arrêt de départ, l2, k2, kd] ou [].
func _link_xfer(from_cell: int, to_cell: int) -> Array:
	var N: int = game.N
	var near_o := {}
	var near_d := {}
	for li in lines.size():
		if li >= _routes_ok.size() or not _routes_ok[li]:
			continue
		var st: Array = lines[li].stops
		var bo := [-1, 1 << 30]
		var bd := [-1, 1 << 30]
		for k in st.size():
			var c: int = st[k]
			var w1 := absi(c % N - from_cell % N) + absi(c / N - from_cell / N)
			var w2 := absi(c % N - to_cell % N) + absi(c / N - to_cell / N)
			if w1 < int(bo[1]):
				bo = [k, w1]
			if w2 < int(bd[1]):
				bd = [k, w2]
		if int(bo[1]) <= BUS_WALK:
			near_o[li] = bo
		if int(bd[1]) <= BUS_WALK:
			near_d[li] = bd
	var best := []
	var best_w := 1 << 30
	for l1 in near_o:
		for l2 in near_d:
			if l1 == l2 or not _xfer.has(l1 * 64 + l2):
				continue
			var ko: int = near_o[l1][0]
			var kd: int = near_d[l2][0]
			for p in _xfer[l1 * 64 + l2]:
				if int(p[0]) == ko or int(p[1]) == kd:
					continue
				var w: int = int(near_o[l1][1]) + int(near_d[l2][1])
				if w < best_w:
					best_w = w
					best = [l1, ko, int(p[0]), lines[l1].stops[ko], l2, int(p[1]), kd]
	return best


func _has_depot_cached() -> bool:
	var f := Engine.get_process_frames()
	if f != _depot_frame:
		_depot_frame = f
		_depot_ok = _has_depot()
	return _depot_ok


## Un habitant attend à l'arrêt « ko » de la ligne « li » pour descendre à « kd ».
func add_passenger(li: int, ko: int, kd: int, n: float, final_cell: int, xfer: Array = []) -> void:
	if li < 0 or li >= _queue.size() or ko >= _queue[li].size():
		return
	var e := [kd, n, float(game._time), final_cell]
	if xfer.size() == 3:
		e.append_array(xfer)   # I-06-02 : [l2, k2, kd2] après la descente
	_queue[li][ko].append(e)


## Le bus est à l'arrêt « k » : descente puis montée. Renvoie la durée de l'arrêt (s).
func _serve_stop(v: Dictionary, k: int) -> float:
	var li: int = v.line
	if k < 0 or li >= _queue.size() or k >= _queue[li].size():
		return STOP_WAIT
	var moved := 0.0
	var load: Dictionary = v.load
	if load.has(k):
		var off: Array = load[k]
		var stop_cell: int = lines[li].stops[k]
		for e in off:
			moved += float(e[0])
			v.n -= float(e[0])
			if (e as Array).size() == 5:
				transfers_today += float(e[0])
				add_passenger(int(e[2]), int(e[3]), int(e[4]), float(e[0]), int(e[1]))
				continue
			if game._peds and int(e[1]) != stop_cell and _rng.randf() < 0.5:
				game._peds.push_trip(stop_cell, int(e[1]), 0)
		load.erase(k)
	# Ponctualité : retard au passage = temps depuis le départ du tour − horaire théorique.
	var now := float(game._time)
	if k == 0:
		v.t0 = now
	elif v.has("t0") and li < _theo.size() and k < (_theo[li] as PackedFloat32Array).size():
		var late := now - float(v.t0) - float(_theo[li][k])
		passes_today[li] += 1
		# Les bus roulent à vitesse fixe : le retard vient des arrêts. Il est compté à l'échelle
		# d'un arrêt (DWELL_MIN s de jeu = STOP_REAL_MIN minutes de trajet).
		ontime_today[li] += int(late * STOP_REAL_MIN / DWELL_MIN < LATE_MIN)
	var q: Array = _queue[li][k]
	var kept := []
	for e in q:
		var n := float(e[1])
		if v.n + n <= BUS_CAP:
			v.n += n
			moved += n
			boarded_today[li] += n
			if (e as Array).size() == 4:
				fares_today += n * trip_price(li)   # la correspondance ne repaie pas
			var kd := int(e[0])
			if not load.has(kd):
				load[kd] = []
			if (e as Array).size() == 7:
				load[kd].append([n, int(e[3]), int(e[4]), int(e[5]), int(e[6])])
			else:
				load[kd].append([n, int(e[3])])
		else:
			kept.append(e)
	_queue[li][k] = kept
	return clampf(2.0 + moved * 0.04, 2.0, 8.0)


## Au-delà d'une heure d'attente (bus plein ou trop rare), le voyageur renonce.
func _expire_waiting() -> void:
	var limit: float = float(game._time) - GIVE_UP_H * float(game.day_cycle_s) / 24.0
	for li in _queue.size():
		for k in _queue[li].size():
			var q: Array = _queue[li][k]
			if q.is_empty() or float(q[0][2]) >= limit:
				continue
			var kept := []
			for e in q:
				if float(e[2]) < limit:
					gave_up_today += float(e[1])
				else:
					kept.append(e)
			_queue[li][k] = kept


## Voyageurs en attente (habitants) : par ligne, ou en tout.
func waiting(li := -1) -> float:
	var n := 0.0
	for l in _queue.size():
		if li >= 0 and l != li:
			continue
		for q in _queue[l]:
			for e in q:
				n += float(e[1])
	return n


## Voyageurs à bord des bus d'une ligne (ou de toutes).
func on_board(li := -1) -> float:
	var n := 0.0
	for v in _vehicles:
		if v.kind == K_BUS and (li < 0 or int(v.line) == li):
			n += float(v.n)
	return n


func buses_of(li: int) -> int:
	var n := 0
	for v in _vehicles:
		n += int(v.kind == K_BUS and int(v.line) == li)
	return n


## Fin de journée : bilan des montées et des abandons.
func on_day() -> void:
	# I-06-02 : recettes du jour au grand livre (catégorie « transport », € réels × échelle).
	fares_last = fares_today
	if fares_today > 0.0 and game._ledger:
		game._ledger.post_euros("transport", fares_today)
	fares_today = 0.0
	for li in ontime_last.size():
		var p := int(passes_today[li]) if li < passes_today.size() else 0
		ontime_last[li] = float(ontime_today[li]) / p if p > 0 else -1.0
	passes_today.fill(0)
	ontime_today.fill(0)
	transfers_today = 0.0
	boarded_last = boarded_today.duplicate()
	boarded_today.fill(0.0)
	gave_up_last = gave_up_today
	gave_up_today = 0.0


## Silhouettes sous les abribus : une pour 3 voyageurs, 8 au plus par arrêt.
func _draw_waiting() -> void:
	var n := 0
	for li in _queue.size():
		for k in _queue[li].size():
			var w := 0.0
			for e in _queue[li][k]:
				w += float(e[1])
			if w <= 0.0:
				continue
			var xf := _shelter_xf(int(lines[li].stops[k]))
			var figs := clampi(ceili(w / 3.0), 1, 8)
			for f in figs:
				if n >= _wait_mm.instance_count:
					break
				var off := xf.basis * Vector3(-1.6 + f * 0.45, 0.0, 0.9 + (f % 2) * 0.35)
				_wait_mm.set_instance_transform(n, Transform3D(xf.basis, xf.origin + off))
				_wait_mm.set_instance_color(n, game._peds.SHIRTS[(li * 7 + k * 3 + f) % game._peds.SHIRTS.size()] if game._peds else Color.GRAY)
				_wait_mm.set_instance_custom_data(n, Color(float(f) * 0.13, 0.0, 0.0, 0.0))
				n += 1
	_wait_mm.visible_instance_count = n


# --- Véhicules d'urgence (phase 3b) -------------------------------------------------------

func _dir_of(a: int, b: int) -> int:
	var d := b - a
	if d == 1:
		return 0
	if d == -1:
		return 2
	return 1 if d > 0 else 3


## Phase 4 : un véhicule de secours part de la station « station » (id de bâtiment) vers
## l'incident « inc » (dispatch.gd). Faux si aucun itinéraire ou trop de véhicules à l'écran.
func send_unit(kind: int, home: int, dest: int, inc: int, station: int) -> bool:
	if home < 0 or dest < 0:
		return false
	var total := 0
	for v in _vehicles:
		total += int(v.kind >= K_FIRE and v.kind <= K_POLICE)
	if total >= MAX_EMERG:
		return false
	var path := _bfs(home, dest) if home != dest else PackedInt32Array([home, home])
	if path.size() < 2:
		return false
	var col := Color(0.92, 0.92, 0.95) if kind == K_POLICE else Color.WHITE
	_vehicles.append({"kind": kind, "pts": _lane_points(path), "cells": path, "stops": PackedInt32Array(), "seg": 0, "t": 0.0,
		"wait": 0.0, "col": col, "loop": false, "home": home, "phase": 0, "inc": inc, "station": station})
	emerg_runs[kind] = int(emerg_runs[kind]) + 1
	return true


## Véhicules sortis d'une station (en route, sur place ou au retour).
func units_out(station: int) -> int:
	var n := 0
	for v in _vehicles:
		n += int(int(v.get("station", -1)) == station)
	return n


## Deux voitures accidentées au milieu du carrefour, jusqu'au dégagement.
func add_wreck(cell: int, inc: int) -> void:
	if game._routes:
		game._routes.block(cell)   # I-06-03 : la case est contournée jusqu'au dégagement
	var p := _pos(cell, game.N) + Vector3(0, 0.02, 0)
	p.y += game._relief.voie(p.x, p.z)
	var cols: Array = game._sim.CAR_COLORS
	for k in 2:
		var ang := _rng.randf() * TAU
		var off := Vector3(cos(ang), 0, sin(ang)) * 1.4 * (1.0 if k == 0 else -1.0)
		_vehicles.append({"kind": K_WRECK, "xf": Transform3D(Basis(Vector3.UP, ang + PI * 0.4 * k), p + off), "pts": PackedVector3Array([p, p]),
			"cells": PackedInt32Array([cell]), "stops": PackedInt32Array(), "seg": 0, "t": 0.0, "wait": 0.0,
			"col": cols[_rng.randi() % cols.size()], "loop": false, "inc": inc})


## Nouvelle ville ou chargement : tout ce qui appartient à l'ancienne ville disparaît
## (bus, camions de livraison, bennes, secours, épaves, voyageurs, lignes, compteurs).
func reset_city() -> void:
	_unblock_wrecks()
	_vehicles.clear()
	lines.clear()
	cur_line = -1
	_queue = []
	_routes_ok = []
	_link_cache.clear()
	deliveries = 0
	collections = 0
	_gb_acc = 0.0
	_ver += 1
	for mm in [_bus_mm, _truck_mm, _emerg_mm, _wait_mm]:
		if mm:
			(mm as MultiMesh).visible_instance_count = 0


## Nouvelle ville ou chargement : secours et épaves de l'ancienne ville retirés.
func clear_emergencies() -> void:
	_unblock_wrecks()
	_vehicles = _vehicles.filter(func(v): return v.kind < K_FIRE)


## I-06-03 : les cases des épaves retirées redeviennent praticables.
func _unblock_wrecks() -> void:
	if game == null or game._routes == null:
		return
	for v in _vehicles:
		if v.kind == K_WRECK:
			game._routes.unblock(int(v.cells[0]))


func remove_wreck(inc: int) -> void:
	var cells := {}
	for v in _vehicles:
		if v.kind == K_WRECK and int(v.inc) == inc:
			cells[int(v.cells[0])] = true
	if game._routes:
		for c in cells:
			game._routes.unblock(int(c))
	_vehicles = _vehicles.filter(func(v): return not (v.kind == K_WRECK and int(v.inc) == inc))


## Un véhicule à suivre pour le mode Flânerie (bus ou camion), ou null.
func any_vehicle_xf() -> Variant:
	if _bus_mm.visible_instance_count > 0:
		return _bus_mm.get_instance_transform(0)
	if _truck_mm.visible_instance_count > 0:
		return _truck_mm.get_instance_transform(0)
	return null


func emergencies_now() -> int:
	return _emerg_mm.visible_instance_count


func save_data() -> Array:
	var out := []
	for l in lines:
		out.append({"stops": l.stops, "c": [l.color.r, l.color.g, l.color.b], "buses": int(l.get("buses", 0)), "fare": float(l.get("fare", FARE_DEFAULT))})
	return out


func load_data(arr: Array) -> void:
	lines.clear()
	fare_notice = false
	for e in arr:
		var stops := []
		for s in e.stops:
			stops.append(int(s))
		var l := {"stops": stops, "color": Color(e.c[0], e.c[1], e.c[2])}
		if int(e.get("buses", 0)) > 0:
			l.buses = clampi(int(e.buses), BUSES_MIN, BUSES_MAX)
		if e.has("fare"):
			l.fare = clampf(float(e.fare), 0.0, FARE_MAX)
		elif stops.size() >= 2:
			fare_notice = true   # I-06-02 : première migration, tarif de 1,50 € posé (message)
		lines.append(l)
	cur_line = lines.size() - 1
	rebuild()
