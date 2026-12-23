## Simulation trafic + habitants réutilisable (cœur de P-08), utilisée par le test combiné A-05.
## Tourne sur un thread séparé à cadence fixe, affiche les véhicules dans les rues
## (un seul MultiMesh) et collecte les temps de calcul de chaque tick.
extends Node3D

const Kit := preload("res://bench/building_kit.gd")

const DX := [1.0, 0.0, -1.0, 0.0]  # directions : +x, +z, -x, -z
const DZ := [0.0, 1.0, 0.0, -1.0]
const LANE_CAP := 2        # véhicules max par cellule avant freinage
const ACCEL := 3.0         # m/s²
const BRAKE := 8.0         # m/s²
const STRIDE := 20         # floats par véhicule : 12 (transform) + 4 (couleur) + 4 (données : vitesse)
const BIKE_COLORS := [Color(0.85, 0.15, 0.1), Color(0.1, 0.45, 0.85), Color(0.95, 0.95, 0.95), Color(0.15, 0.6, 0.3), Color(0.1, 0.1, 0.1)]
const CAR_COLORS := [
	Color(0.90, 0.90, 0.90), Color(0.08, 0.08, 0.09), Color(0.50, 0.50, 0.52),
	Color(0.72, 0.73, 0.75), Color(0.60, 0.08, 0.06), Color(0.10, 0.18, 0.45),
]

@export var agents := 50000
@export var tick_rate := 10.0
@export_range(0.0, 1.0) var vehicle_share := 0.4
@export var grid_lines := 25
@export var block_size := 40.0
@export var cell_size := 8.0
@export var lane_offset := 3.0
@export var random_seed := 4242
@export var render_vehicles := true
## Découpage de l'affichage des véhicules en carrés de cette taille (m).
@export var chunk_m := 80.0
## Véhicules détaillés jusqu'à cette distance, puis simplifiés, puis masqués.
@export var lod0_end := 80.0
@export var lod1_end := 450.0


## Vitesse de la simulation : 0 = pause, 1 = normal, 2, 4, 8… La cadence des calculs
## (tick_rate) ne change pas : chaque calcul fait simplement avancer la ville plus loin,
## donc le coût processeur reste le même quelle que soit la vitesse.
var sim_speed := 1.0

## Réseau routier libre (tranche verticale) : seules les cases marquées dans road_mask
## sont des routes. Sinon, grille complète (benchmark).
var use_road_mask := false
var road_mask := PackedByteArray()
var _pending_mask := PackedByteArray()
var _pending_grid := -1   # nouvelle taille de grille (changement de taille de carte), prise avec le réseau
## Limite de vitesse par nœud selon le type de route du masque (1 rue, 2 avenue, 3 autoroute).
const ROAD_SPEED := [1.0, 1.0, 1.35, 2.2]
var _speed_mul := PackedFloat32Array()
## Maillage combiné voiture / camion / bus (jeu). Les bus et camions du jeu suivent de
## vrais trajets (fleet.gd) : la simulation de fond ne fait rouler que des voitures.
var vehicle_kinds := false
var _v_kind := PackedByteArray()
var _v_scale := PackedVector3Array()
## Part des véhicules en circulation (heures de pointe / nuit) sans réinitialiser la
## simulation : seuls les premiers active_ratio × N véhicules roulent et sont affichés.
var active_ratio := 1.0   # variété : citadines, berlines, SUV (largeur, hauteur, longueur)
var _pending_count := -1
var _pending_homes := PackedInt32Array()
var _pending_works := PackedInt32Array()

## Trajets domicile ↔ travail : chaque véhicule vise un « pôle » (rue desservant un grand
## ensemble de logements ou d'emplois) et suit à chaque carrefour la direction qui l'en
## rapproche, en évitant les rues encombrées. Arrivé, il repart vers un pôle de l'autre type.
var _hubs := PackedInt32Array()         # nœud de chaque pôle
var _hub_home := PackedByteArray()      # 1 = pôle résidentiel, 0 = pôle d'emplois
var _home_hubs := PackedInt32Array()
var _work_hubs := PackedInt32Array()
var _field := PackedInt32Array()        # distance (en tronçons) de chaque nœud à chaque pôle
var _v_hub := PackedInt32Array()

## Feux tricolores aux carrefours (3 branches ou plus) : chaque axe passe au vert à tour de rôle.
var light_period := 8.0                 # secondes de jeu par phase
var _light := PackedByteArray()
var _light_offset := PackedFloat32Array()
var _sim_time := 0.0
const STOP_LINE := 4.5                  # distance de la ligne d'arrêt avant le carrefour (m)

## Phase 3a (5 décembre 2026) : mode « trajets » du jeu. Chaque voiture vient d'un vrai
## trajet d'habitant (origine, destination, motif ; citizens.gd → push_trip), roule vers sa
## destination par le plus court chemin (en évitant les rues encombrées) et disparaît à
## l'arrivée : elle se gare. Sans place, elle tourne encore quelques rues avant de se garer.
## Le nombre de voitures en circulation suit les habitants partis en voiture (active_target).
## Carrefours : feux là où deux avenues se croisent, stop pour la rue qui débouche sur une
## avenue, priorité à droite entre rues ; une seule direction à la fois dans le carrefour (pas
## de voitures qui se traversent).
## Phase 3b : sens uniques (les tronçons à contresens n'existent pas pour les voitures),
## ronds-points (on cède le passage à qui arrive de gauche, déjà engagé), 2 voies par sens sur
## avenues et autoroutes avec dépassements : une voiture gênée passe sur l'autre voie si elle
## est libre, puis se rabat à droite.
## Les bancs d'essai gardent l'ancien mode (trip_mode = false).
var trip_mode := false
var active_target := 0                  # voitures à faire rouler (mode trajets)
var on_road := 0                        # voitures en circulation (mode trajets)
var arrived := 0                        # voitures arrivées et garées depuis le début
var arrived_by_purpose := PackedInt32Array([0, 0, 0, 0, 0, 0, 0])   # I-06-03 : 7 motifs
var on_road_kind := PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0])   # lancés depuis le début, par modèle (mesure)
var searching := 0                      # voitures qui cherchent une place
var stat_junction_wait := 0.0           # part des voitures arrêtées à un carrefour (stop, priorité, feu)
var avg_trip_s := 0.0                   # durée moyenne des trajets en voiture (secondes de simulation)
const FIELD_BUDGET := 6                 # itinéraires calculés par calcul de la simulation, au plus
const FIELD_CACHE := 700
const SPAWN_MAX := 60                   # voitures lancées par calcul, au plus
const QUEUE_MAX := 3000                 # trajets en attente gardés (les plus anciens sont oubliés)
const STOP_WAIT := 0.6                  # arrêt marqué au stop (s)
const YIELD_MAX := 3.0                  # au-delà, une voiture qui cède le passage s'engage
const STOP_FORCE := 8.0                 # au stop, après 8 s d'attente la voiture s'insère quand même
## Phase 3b : règles de circulation transmises par le jeu (grilles N × N).
var oneway_mask := PackedByteArray()    # 0 double sens, sinon 1 + direction permise
var rbt_mask := PackedByteArray()       # 1 = rond-point
var _pending_oneway := PackedByteArray()
var _pending_rbt := PackedByteArray()
var _adjn := PackedInt32Array()         # voisins routiers sans tenir compte des sens uniques
## Voies : 0 = voie de droite, 1 = voie de gauche (dépassement) sur avenues et autoroutes.
const LANE_OUTER := [3.0, 3.0, 3.8, 3.45]   # décalage de la voie de droite par type de route (m)
const LANE_INNER := [3.0, 3.0, 1.6, 1.15]   # voie de gauche
const LANE_SHIFT := 2.5                 # vitesse de déport latéral (m/s)
var _v_lane := PackedByteArray()
var _v_loff := PackedFloat32Array()      # décalage affiché (glisse d'une voie à l'autre)
var _occl := PackedInt32Array()          # occupation par voie sur les tronçons à 2 voies
var lane_changes := 0                   # dépassements depuis le début (mesure)
## Véhicules d'urgence (fleet.gd) : carrefours tenus et tronçons dégagés jusqu'à l'heure dite.
var _ehold := PackedFloat32Array()
var _eslow := PackedFloat32Array()
var _pending_ehold := PackedInt32Array()
var _pending_eslow := PackedInt32Array()
var yields := 0                         # fois où une voiture a cédé le passage (mesure)
var _pending_trips := PackedInt32Array()  # [origine, destination, motif + 8 × recherche] (thread principal)
var _trips_q := PackedInt32Array()        # file des trajets (thread de calcul)
var _q_head := 0
var _dfield := {}                         # nœud de destination → distances (thread de calcul)
var _dfield_order: Array = []
var _fields_this_tick := 0
var _v_on := PackedByteArray()
var _v_dest := PackedInt32Array()         # nœud de destination, -1 = cherche une place
var _v_purpose := PackedByteArray()
var _v_search := PackedByteArray()        # rues à parcourir encore avant de se garer
var _v_wait := PackedFloat32Array()       # temps d'attente à la ligne d'arrêt
var _v_t0 := PackedFloat32Array()         # début du trajet
var _node_kind := PackedByteArray()       # 0 rien, 1 feux, 2 stop (rue → avenue), 3 priorité à droite
var _jbusy := PackedFloat32Array()        # carrefour occupé jusqu'à (par axe : nœud × 2 + axe)
var _trip_s_sum := 0.0
var _trip_n := 0

## Statistiques de trafic (lues par le jeu).
var stat_avg_speed := 0.0
var stat_stopped := 0.0
var trips := 0

## Temps de calcul de chaque tick (ms) et nombre de ticks en retard.
var tick_ms := PackedFloat32Array()
var late_ticks := 0
var last_tick_ms := 0.0

var _nodes := 0
var _cells := 1
var _nb := PackedInt32Array()
var _occ := PackedInt32Array()

var _v_count := 0
var _v_seg := PackedInt32Array()
var _v_pos := PackedFloat32Array()
var _v_speed := PackedFloat32Array()
var _v_vmax := PackedFloat32Array()
var _v_color := PackedColorArray()

var _c_count := 0
var _c_state := PackedInt32Array()
var _c_timer := PackedFloat32Array()
var _c_money := PackedFloat32Array()
var _c_happy := PackedFloat32Array()
var _c_home := PackedInt32Array()
var _c_work := PackedInt32Array()
var _block_demand := PackedFloat32Array()

var _rng := RandomNumberGenerator.new()  # utilisé uniquement dans le thread de calcul
var _task_id := -1
## Instantané du trafic (I-01-10, constat A9) : construit par le fil de calcul à la fin de
## _tick_task dans _snap_next, publié dans « snapshot » par le fil principal une fois la
## tâche terminée. Les autres systèmes ne lisent que « snapshot », jamais les tableaux _v_*.
##   cells : pour chaque emplacement de véhicule, la case (nœud) où il roule, ou −1 ;
##   on_road, stopped, avg_speed : copies de on_road, stat_stopped, stat_avg_speed.
var snapshot := {"cells": PackedInt32Array(), "on_road": 0, "stopped": 0.0, "avg_speed": 0.0}
var _snap_next := {}
var _last_tick_us := 0
var _accum := 0.0
var _last_frame_us := 0
var _buffer := PackedFloat32Array()
var _mmis: Array[MultiMeshInstance3D] = []
var _n_side := 1
var _n_chunks := 1
var _cap := 0                               # capacité de véhicules par chunk
var _chunk_count := PackedInt32Array()      # véhicules par chunk au dernier calcul
var _mm0: Array[MultiMesh] = []             # véhicules détaillés, par chunk
var _mm1: Array[MultiMesh] = []             # véhicules simplifiés, par chunk
var _car_mats: Array = []  # matériaux de la citadine (lissage + phares)
var _since_upload := 0.0


func _ready() -> void:
	_rng.seed = random_seed
	_build_network()
	_build_vehicle_render()
	_setup_agents(agents)


func _exit_tree() -> void:
	# Ne jamais quitter la scène avec un calcul encore en cours sur un autre thread.
	if _task_id >= 0:
		WorkerThreadPool.wait_for_task_completion(_task_id)
		_task_id = -1


func reset_stats() -> void:
	tick_ms.clear()
	late_ticks = 0


func summary() -> Dictionary:
	var n := tick_ms.size()
	if n == 0:
		return {"verdict": "aucun tick enregistré"}
	var sorted := tick_ms.duplicate()
	sorted.sort()
	var total := 0.0
	for v in tick_ms:
		total += v
	var avg := total / n
	var p99: float = sorted[mini(n - 1, int(n * 0.99))]
	var budget := 1000.0 / tick_rate
	var verdict := "OK"
	if p99 > budget or late_ticks > 0:
		verdict = "HORS BUDGET"
	elif p99 > budget * 0.5:
		verdict = "LIMITE"
	return {
		"agents": agents,
		"vehicules": _v_count,
		"habitants": _c_count,
		"ticks": n,
		"tick_moy_ms": snappedf(avg, 0.1),
		"tick_p99_ms": snappedf(p99, 0.1),
		"tick_max_ms": snappedf(sorted[n - 1], 0.1),
		"budget_ms": budget,
		"retards": late_ticks,
		"verdict": verdict,
	}


func _process(_delta: float) -> void:
	# Cadence en TEMPS RÉEL : insensible au réglage de vitesse du jeu (x2, x16…).
	var now := Time.get_ticks_usec()
	if _last_frame_us > 0:
		_accum += (now - _last_frame_us) / 1000000.0
	if _last_frame_us > 0 and render_vehicles:
		_since_upload += (now - _last_frame_us) / 1000000.0
	_last_frame_us = now
	if render_vehicles:
		for m in _car_mats:
			m.set_shader_parameter("sim_dt", _since_upload)
	var budget := 1.0 / tick_rate
	if _task_id >= 0:
		if WorkerThreadPool.is_task_completed(_task_id):
			WorkerThreadPool.wait_for_task_completion(_task_id)
			_task_id = -1
			if not _snap_next.is_empty():
				snapshot = _snap_next   # publication : le fil de calcul est à l'arrêt
				_snap_next = {}
			last_tick_ms = _last_tick_us / 1000.0
			tick_ms.append(last_tick_ms)
			# Retard = le calcul lui-même a dépassé son budget (et non un à-coup de l'affichage).
			if last_tick_ms > budget * 1000.0:
				late_ticks += 1
			if render_vehicles and _v_count > 0:
				_upload()
		else:
			_accum = minf(_accum, budget)  # on attend la fin du calcul en cours
	if _task_id < 0 and _pending_count >= 0:
		if _pending_grid > 0:
			grid_lines = _pending_grid
			_pending_grid = -1
			_pending_trips.clear()   # cases de l'ancienne carte
			_pending_ehold.clear()
			_pending_eslow.clear()
		road_mask = _pending_mask
		_relief = _pending_relief
		oneway_mask = _pending_oneway
		rbt_mask = _pending_rbt
		_build_network()
		_build_lights()
		_build_controls()
		_dfield.clear()
		_dfield_order.clear()
		_trips_q.clear()
		_q_head = 0
		_build_fields(_pending_homes, _pending_works)
		agents = _pending_count
		_setup_agents(_pending_count)
		_pending_count = -1
	if _task_id < 0 and _accum >= budget:
		_accum = minf(_accum - budget, budget)
		if trip_mode and (not _pending_ehold.is_empty() or not _pending_eslow.is_empty()):
			if _ehold.size() != _nodes:
				_ehold.resize(_nodes)
				_ehold.fill(0.0)
				_eslow.resize(_nodes * 4)
				_eslow.fill(0.0)
			for n in _pending_ehold:
				if n >= 0 and n < _nodes:
					_ehold[n] = _sim_time + 1.5
			for sg in _pending_eslow:
				if sg >= 0 and sg < _nodes * 4:
					_eslow[sg] = _sim_time + 1.5
			_pending_ehold.clear()
			_pending_eslow.clear()
		if trip_mode and not _pending_trips.is_empty():
			# Les trajets passent au thread de calcul seulement entre deux calculs.
			if _q_head > 0:
				_trips_q = _trips_q.slice(_q_head)
				_q_head = 0
			_trips_q.append_array(_pending_trips)
			_pending_trips.clear()
			# Les voitures affichées sont un échantillon des trajets : on garde les plus récents
			# (quelques fois le nombre de voitures à faire rouler), les autres sont oubliés.
			var keep: int = clampi(active_target * 8, 200, QUEUE_MAX) * 3
			if _trips_q.size() > keep:
				_trips_q = _trips_q.slice(_trips_q.size() - keep)
		_task_id = WorkerThreadPool.add_task(_tick_task, true, "Simulation A-05")


# --- Calcul (thread séparé) ------------------------------------------------------

func _tick_task() -> void:
	var t0 := Time.get_ticks_usec()
	var spd := sim_speed
	if spd > 0.0:
		# Sous-pas de 0,2 s de jeu au plus : en x8, un pas unique de 0,8 s ferait sauter
		# aux voitures une cellule entière (8 m) — et donc les files et les feux rouges.
		var steps := maxi(1, ceili(spd / tick_rate / 0.2))
		if trip_mode:
			_fields_this_tick = 0
			_spawn_trips()
		for _s in steps:
			_step_vehicles(spd / tick_rate / steps)
		_step_citizens(spd)
	if render_vehicles:
		_fill_buffer()
	_snap_next = _make_snapshot()
	_last_tick_us = Time.get_ticks_usec() - t0


## Copie des seules données lues hors du fil (fil de calcul, fin de _tick_task).
func _make_snapshot() -> Dictionary:
	var n := _v_on.size()
	var cells := PackedInt32Array()
	cells.resize(n)
	for i in n:
		cells[i] = (_v_seg[i] >> 2) if _v_on[i] != 0 and i < _v_seg.size() else -1
	# I-06-03 (05_05 §C.6) : vitesse et vitesse libre de chaque véhicule, pour la congestion
	# par quartier (mobility.gd).
	var sp := _v_speed.slice(0, mini(n, _v_speed.size()))
	var vm := _v_vmax.slice(0, mini(n, _v_vmax.size()))
	return {"cells": cells, "speeds": sp, "vmax": vm, "on_road": on_road, "stopped": stat_stopped, "avg_speed": stat_avg_speed}


func _step_vehicles(dt: float) -> void:
	var c_max := _cells
	var speed_sum := 0.0
	var stopped := 0
	_sim_time += dt
	_occ.fill(0)
	_occl.fill(0)
	var n_active := clampi(int(_v_count * active_ratio), 0, _v_count) if not trip_mode else _v_count
	var waiting := 0
	var n_on := 0
	for i in n_active:
		if trip_mode and _v_on[i] == 0:
			continue
		var c := mini(int(_v_pos[i] / cell_size), c_max - 1)
		_occ[_v_seg[i] * c_max + c] += 1
		if trip_mode and _v_seg[i] < _nodes * 4:
			_occl[(_v_seg[i] * c_max + c) * 2 + _v_lane[i]] += 1
	for i in n_active:
		if trip_mode and _v_on[i] == 0:
			continue
		n_on += 1
		var seg := _v_seg[i]
		var pos := _v_pos[i]
		var c := mini(int(pos / cell_size), c_max - 1)
		var blocked := false
		var multi := trip_mode and _two_lanes(seg)
		if multi:
			var ln := int(_v_lane[i])
			if c < c_max - 1:
				blocked = _occl[(seg * c_max + c + 1) * 2 + ln] >= LANE_CAP
			# Dépassement : voie de gauche libre ici et devant. Rabattement : voie de droite libre.
			var other := 1 - ln
			var free_o := _occl[(seg * c_max + c) * 2 + other] == 0 and (c >= c_max - 1 or _occl[(seg * c_max + c + 1) * 2 + other] < LANE_CAP)
			if (blocked and free_o) or (ln == 1 and free_o and _rng.randf() < 0.05):
				_occl[(seg * c_max + c) * 2 + ln] -= 1
				_occl[(seg * c_max + c) * 2 + other] += 1
				_v_lane[i] = other
				if blocked:
					lane_changes += 1
				blocked = false
		elif c < c_max - 1:
			blocked = _occ[seg * c_max + c + 1] >= LANE_CAP
		var sp := _v_speed[i]
		var vcap := _v_vmax[i] * _speed_mul[seg >> 2]
		var pull := trip_mode and _eslow.size() == _nodes * 4 and _eslow[seg] > _sim_time
		if pull:
			vcap = 3.0   # véhicule d'urgence sur ce tronçon : on se range et on ralentit
		if blocked:
			sp = maxf(sp - BRAKE * dt, 0.0)
		elif sp > vcap:
			sp = maxf(sp - BRAKE * dt, vcap)
		else:
			sp = minf(sp + ACCEL * dt, vcap)
		var new_pos := pos + sp * dt
		# Feu rouge au prochain carrefour : arrêt à la ligne.
		var ahead := _nb[seg]
		if trip_mode:
			var stop_m := block_size - STOP_LINE
			if ahead >= 0 and ahead < _node_kind.size() and _node_kind[ahead] != 0 and pos <= stop_m and new_pos > stop_m:
				if _may_enter(i, seg, ahead, dt, sp):
					_v_wait[i] = 0.0
				else:
					new_pos = stop_m
					sp = 0.0
					waiting += 1
		elif not _light.is_empty() and _light[ahead] != 0:
			var green := int((_sim_time + _light_offset[ahead]) / light_period) % 2
			var stop := block_size - STOP_LINE
			if (seg & 1) != green and pos <= stop and new_pos > stop:
				new_pos = stop
				sp = 0.0
		pos = new_pos
		speed_sum += sp
		if sp < 0.5:
			stopped += 1
		if trip_mode:
			# Arrivée : la voiture se gare à mi-rue, devant sa destination.
			var dst := _v_dest[i]
			if dst >= 0 and _nb[seg] == dst and pos >= block_size * 0.5:
				_park(i)
				continue
		var parked := false
		while pos >= block_size:  # en accéléré, un véhicule peut franchir plusieurs carrefours
			pos -= block_size
			var node := _nb[seg]
			if trip_mode:
				var nd := _next_dir(node, seg & 3, i)
				if nd < 0 or _nb[node * 4 + nd] < 0:
					parked = true
					break
				seg = node * 4 + nd
				if not _two_lanes(seg):
					_v_lane[i] = 0
			else:
				seg = node * 4 + _pick_dir(node, seg & 3, i)
		if parked:
			_park(i)
			continue
		_v_seg[i] = seg
		_v_pos[i] = pos
		_v_speed[i] = sp
		if trip_mode:
			var tgt := _lane_target(seg, pos, int(_v_lane[i]))
			if _eslow.size() == _nodes * 4 and _eslow[seg] > _sim_time:
				tgt += 1.0
			var cur := _v_loff[i]
			var stepm := LANE_SHIFT * dt
			_v_loff[i] = tgt if absf(tgt - cur) > 1.5 * 2.0 or absf(tgt - cur) <= stepm else cur + signf(tgt - cur) * stepm
	var n_stat := n_on if trip_mode else n_active
	if n_stat > 0:
		stat_avg_speed = speed_sum / n_stat
		stat_stopped = float(stopped) / n_stat
		stat_junction_wait = float(waiting) / n_stat


## Direction au carrefour : vers le pôle visé si le véhicule en a un, sinon au hasard.
func _pick_dir(node: int, d_in: int, i: int) -> int:
	var h := _v_hub[i] if i < _v_hub.size() else -1
	if h < 0 or _field.is_empty():
		return _pick_dir_random(node, d_in)
	var back := (d_in + 2) % 4
	var base := h * _nodes
	if _field[base + node] == 0:
		trips += 1  # arrivé : il repart vers un pôle de l'autre type
		h = _random_hub(1 - _hub_home[h])
		_v_hub[i] = h
		if h < 0:
			return _pick_dir_random(node, d_in)
		base = h * _nodes
	var best := -1
	var best_cost := 1e12
	for d in 4:
		var nbr := _nb[node * 4 + d]
		if nbr < 0:
			continue
		var f := _field[base + nbr]
		var cost := float(f) if f >= 0 else 1e6
		if d == back:
			cost += 3.0  # demi-tour seulement en dernier recours
		cost += _occ[(node * 4 + d) * _cells] * 0.6  # éviter les rues encombrées
		cost += _rng.randf() * 0.5
		if cost < best_cost:
			best_cost = cost
			best = d
	return best if best >= 0 else back


# --- Mode trajets (phase 3a) -------------------------------------------------------------

## Un habitant part en voiture (thread principal) : cases de route d'origine et de destination
## (index de la grille), motif (citizens.gd), et « search » s'il n'a pas de place réservée.
## Phase 3b : « mode » de citizens.gd (1 voiture, 3 deux-roues, 4 taxi) → modèle affiché.
func push_trip(origin: int, dest: int, purpose: int, search: bool, mode := 1) -> void:
	if not trip_mode or origin < 0 or dest < 0 or origin == dest:
		return
	var kind := 3 if mode == 3 else (4 if mode == 4 else 0)
	_pending_trips.append(origin)
	_pending_trips.append(dest)
	_pending_trips.append(purpose + (8 if search else 0) + kind * 16)
	if _pending_trips.size() > QUEUE_MAX * 3:
		_pending_trips = _pending_trips.slice(_pending_trips.size() - QUEUE_MAX * 3)


## Distances de chaque nœud à la destination (parcours en largeur, en cache).
func _dest_field(dest: int) -> PackedInt32Array:
	if _dfield.has(dest):
		return _dfield[dest]
	if _fields_this_tick >= FIELD_BUDGET:
		return PackedInt32Array()
	_fields_this_tick += 1
	var f := PackedInt32Array()
	f.resize(_nodes)
	f.fill(-1)
	var q := PackedInt32Array()
	q.resize(_nodes)
	f[dest] = 0
	q[0] = dest
	var head := 0
	var tail := 1
	while head < tail:
		var cur := q[head]
		head += 1
		var nd := f[cur] + 1
		for d in 4:
			# À rebours : on remonte vers les nœuds d'où l'on peut venir (sens uniques).
			var nbr := _adjn[cur * 4 + d]
			if nbr >= 0 and f[nbr] < 0 and _nb[nbr * 4 + (d + 2) % 4] == cur:
				f[nbr] = nd
				q[tail] = nbr
				tail += 1
	_dfield[dest] = f
	_dfield_order.append(dest)
	if _dfield_order.size() > FIELD_CACHE:
		_dfield.erase(_dfield_order.pop_front())
	return f


## Lance des voitures depuis la file des trajets, tant qu'il en manque dans les rues.
func _spawn_trips() -> void:
	var free := 0
	var spawned := 0
	while _q_head + 2 < _trips_q.size() and on_road < active_target and spawned < SPAWN_MAX:
		var o := _trips_q[_q_head]
		var dst := _trips_q[_q_head + 1]
		var pf := _trips_q[_q_head + 2]
		if o < 0 or o >= _nodes or dst < 0 or dst >= _nodes:
			_q_head += 3
			continue
		var f := _dest_field(dst)
		if f.is_empty():
			break   # itinéraire pas encore calculé : au prochain calcul
		_q_head += 3
		if f[o] <= 0:
			continue   # destination inaccessible (ou déjà sur place)
		var best := -1
		var best_f := 1 << 30
		for d in 4:
			var nbr := _nb[o * 4 + d]
			if nbr >= 0 and f[nbr] >= 0 and f[nbr] < best_f:
				best_f = f[nbr]
				best = d
		if best < 0 or _occ[(o * 4 + best) * _cells] >= LANE_CAP * (2 if _two_lanes(o * 4 + best) else 1):
			continue
		while free < _v_count and _v_on[free] != 0:
			free += 1
		if free >= _v_count:
			break
		var i := free
		_v_on[i] = 1
		_v_seg[i] = o * 4 + best
		_v_pos[i] = _rng.randf() * cell_size * 0.5
		_v_speed[i] = 2.0
		_v_dest[i] = dst
		_v_purpose[i] = pf & 7
		on_road_kind[clampi(pf >> 4, 0, 7)] += 1
		_v_search[i] = 2 if (pf & 8) != 0 else 0
		_v_wait[i] = 0.0
		_v_t0[i] = _sim_time
		_v_lane[i] = 0
		_v_loff[i] = _lane_target(o * 4 + best, _v_pos[i], 0)
		var vk := pf >> 4
		_v_kind[i] = vk
		match vk:
			3:   # deux-roues : plus lent, couleurs vives
				_v_color[i] = BIKE_COLORS[_rng.randi() % BIKE_COLORS.size()]
				_v_vmax[i] = _rng.randf_range(8.0, 11.0)
				_v_scale[i] = Vector3.ONE
			4:   # taxi : jaune
				_v_color[i] = Color(0.95, 0.75, 0.08)
				_v_vmax[i] = _rng.randf_range(11.0, 15.0)
				_v_scale[i] = Vector3.ONE
			_:
				_v_color[i] = CAR_COLORS[_rng.randi() % CAR_COLORS.size()]
				_v_vmax[i] = _rng.randf_range(10.0, 15.0)
				var r := _rng.randf()
				_v_scale[i] = Vector3(0.95, 0.97, 0.92) if r < 0.4 else (Vector3(1.03, 1.0, 1.12) if r < 0.75 else Vector3(1.08, 1.22, 1.08))
		on_road += 1
		spawned += 1
	if _q_head > 3000:
		_trips_q = _trips_q.slice(_q_head)
		_q_head = 0


## Direction à prendre au carrefour « node » vers la destination ; -1 : se garer ici.
func _next_dir(node: int, d_in: int, i: int) -> int:
	var dst := _v_dest[i]
	if dst < 0:
		# Recherche d'une place : quelques rues au hasard, puis la voiture se gare.
		if _v_search[i] == 0:
			return -1
		_v_search[i] -= 1
		return _pick_dir_random(node, d_in)
	if node == dst:
		if _v_search[i] > 0:
			_v_dest[i] = -1
			searching += 1
			return _pick_dir_random(node, d_in)
		return -1
	var f := _dest_field(dst)
	if f.is_empty() or f[node] < 0:
		return _pick_dir_random(node, d_in)
	var back := (d_in + 2) % 4
	var best := -1
	var best_cost := 1e12
	for d in 4:
		var nbr := _nb[node * 4 + d]
		if nbr < 0 or f[nbr] < 0:
			continue
		var cost := float(f[nbr])
		if d == back:
			cost += 3.0
		cost += _occ[(node * 4 + d) * _cells] * 0.6   # éviter les rues encombrées
		cost += _rng.randf() * 0.3
		if cost < best_cost:
			best_cost = cost
			best = d
	if best >= 0:
		return best
	return back if _nb[node * 4 + back] >= 0 else -1


## Fin du trajet : la voiture se gare (elle quitte la rue).
func _park(i: int) -> void:
	if _v_dest[i] < 0 and searching > 0:
		searching -= 1
	_v_on[i] = 0
	on_road = maxi(0, on_road - 1)
	arrived += 1
	arrived_by_purpose[_v_purpose[i]] += 1
	_trip_s_sum += _sim_time - _v_t0[i]
	_trip_n += 1
	if _trip_n >= (200 if avg_trip_s > 0.0 else 30):
		avg_trip_s = _trip_s_sum / _trip_n
		_trip_s_sum = 0.0
		_trip_n = 0


## Une voiture arrivée à la ligne d'arrêt peut-elle s'engager dans le carrefour ?
func _may_enter(i: int, seg: int, node: int, dt: float, sp: float) -> bool:
	var d := seg & 3
	var axis := d & 1
	var go := true
	if _ehold.size() == _nodes and _ehold[node] > _sim_time:
		if _v_wait[i] <= 0.0:
			yields += 1   # compté une fois par voiture arrêtée, pas à chaque image
		_v_wait[i] += dt
		return false   # un véhicule d'urgence arrive : on le laisse passer
	match int(_node_kind[node]):
		1:   # feux : chaque axe passe au vert à tour de rôle
			go = int((_sim_time + _light_offset[node]) / light_period) % 2 == axis
		2:   # stop pour la rue qui débouche sur une avenue ; l'avenue est prioritaire
			if road_mask[seg >> 2] < 2:
				go = _v_wait[i] >= STOP_WAIT and ((_approach_free(node, (d + 1) % 4) and _approach_free(node, (d + 3) % 4)) or _v_wait[i] >= STOP_FORCE)
		3:   # priorité à droite
			go = _approach_free(node, (d + 1) % 4) or _v_wait[i] >= YIELD_MAX
		4:   # rond-point : on cède à qui arrive de gauche (déjà engagé dans l'anneau)
			go = _approach_free(node, (d + 3) % 4) or _v_wait[i] >= YIELD_MAX
			if not go:
				_v_wait[i] += dt
			return go
	# Une seule direction à la fois dans le carrefour.
	if go and _jbusy[node * 2 + (1 - axis)] > _sim_time:
		go = false
	if go:
		_jbusy[node * 2 + axis] = maxf(_jbusy[node * 2 + axis], _sim_time + (STOP_LINE + 5.0) / maxf(sp, 4.0))
	else:
		_v_wait[i] += dt
	return go


## Aucune voiture n'arrive au carrefour « node » depuis la direction « side » (dernières
## cellules de la rue qui y mène).
func _approach_free(node: int, side: int) -> bool:
	var nbr := _adjn[node * 4 + side]
	if nbr < 0:
		return true
	var seg := nbr * 4 + (side + 2) % 4
	if _nb[seg] != node:
		return true   # sens unique qui s'éloigne du carrefour : personne n'arrive de là
	var base := seg * _cells
	for c in range(maxi(0, _cells - 2), _cells):
		if _occ[base + c] > 0:
			return false
	return true


## Type de chaque carrefour d'après les routes qui s'y rejoignent (masque : 1 rue, 2 avenue,
## 3 autoroute).
func _build_controls() -> void:
	_node_kind.resize(_nodes)
	_node_kind.fill(0)
	_jbusy.resize(_nodes * 2)
	_jbusy.fill(0.0)
	_light_offset.resize(_nodes)
	for node in _nodes:
		var deg := 0
		var big_x := false
		var big_z := false
		for d in 4:
			var nbr := _adjn[node * 4 + d]
			if nbr >= 0:
				deg += 1
				if use_road_mask and road_mask.size() == _nodes and road_mask[nbr] >= 2:
					if d & 1 == 0:
						big_x = true
					else:
						big_z = true
		if deg < 3:
			continue
		if rbt_mask.size() == _nodes and rbt_mask[node] != 0:
			_node_kind[node] = 4
			continue
		# Deux avenues qui se croisent : feux. Une rue qui débouche sur une avenue : stop.
		# Entre rues : priorité à droite.
		if big_x and big_z:
			_node_kind[node] = 1
			_light_offset[node] = _rng.randf() * light_period * 2.0
		elif big_x or big_z:
			_node_kind[node] = 2
		else:
			_node_kind[node] = 3



func _random_hub(want_home: int) -> int:
	var pool := _home_hubs if want_home == 1 else _work_hubs
	if pool.is_empty():
		pool = _work_hubs if want_home == 1 else _home_hubs
	if pool.is_empty():
		return -1
	return pool[_rng.randi() % pool.size()]


func _build_lights() -> void:
	_light.resize(_nodes)
	_light.fill(0)
	_light_offset.resize(_nodes)
	for node in _nodes:
		var deg := 0
		for d in 4:
			if _nb[node * 4 + d] >= 0:
				deg += 1
		if deg >= 3:
			_light[node] = 1
			_light_offset[node] = _rng.randf() * light_period * 2.0


## Champs de distance : un parcours en largeur depuis chaque pôle sur le réseau routier.
func _build_fields(homes: PackedInt32Array, works: PackedInt32Array) -> void:
	_hubs.clear()
	_hub_home.clear()
	_home_hubs.clear()
	_work_hubs.clear()
	for n in homes:
		if n >= 0 and n < _nodes:
			_home_hubs.append(_hubs.size())
			_hubs.append(n)
			_hub_home.append(1)
	for n in works:
		if n >= 0 and n < _nodes:
			_work_hubs.append(_hubs.size())
			_hubs.append(n)
			_hub_home.append(0)
	_field.resize(_hubs.size() * _nodes)
	_field.fill(-1)
	var q := PackedInt32Array()
	for h in _hubs.size():
		var base := h * _nodes
		q.clear()
		q.append(_hubs[h])
		_field[base + _hubs[h]] = 0
		var head := 0
		while head < q.size():
			var cur := q[head]
			head += 1
			var dcur := _field[base + cur]
			for d in 4:
				var nbr := _nb[cur * 4 + d]
				if nbr >= 0 and _field[base + nbr] < 0:
					_field[base + nbr] = dcur + 1
					q.append(nbr)


func _pick_dir_random(node: int, d_in: int) -> int:
	var back := (d_in + 2) % 4
	for _attempt in 4:
		var d := _rng.randi() % 4
		if d != back and _nb[node * 4 + d] >= 0:
			return d
	for d in 4:
		if d != back and _nb[node * 4 + d] >= 0:
			return d
	return back if _nb[node * 4 + back] >= 0 or not trip_mode else -1


func _step_citizens(minutes: float) -> void:
	var decay := pow(0.995, minutes)
	for b in _block_demand.size():
		_block_demand[b] *= decay
	for i in _c_count:
		var t := _c_timer[i] - minutes
		var st := _c_state[i]
		var money := _c_money[i]
		if t <= 0.0:
			if st == 0:
				st = 1
				t = 480.0 + _rng.randf() * 60.0
			elif st == 1:
				money += 80.0
				if _rng.randf() < 0.4:
					st = 2
					t = 45.0
				else:
					st = 0
					t = 600.0
			else:
				money -= 30.0
				_block_demand[_c_work[i]] += 1.0
				st = 0
				t = 600.0
		var mood := (0.001 if money > 100.0 else -0.002) * minutes
		_c_happy[i] = clampf(_c_happy[i] + mood - _block_demand[_c_home[i]] * 0.00001, 0.0, 1.0)
		_c_timer[i] = t
		_c_state[i] = st
		_c_money[i] = money


# Range chaque véhicule dans le chunk où il se trouve (thread de calcul).
func _fill_buffer() -> void:
	var half := (grid_lines - 1) * 0.5
	var half_size := (grid_lines - 1) * block_size * 0.5
	var ns := _n_side
	var cap := _cap
	_chunk_count.fill(0)
	var pente: bool = _relief.size() == 3 and (_relief[0] as PackedFloat32Array).size() == grid_lines * grid_lines
	for i in (clampi(int(_v_count * active_ratio), 0, _v_count) if not trip_mode else _v_count):
		if trip_mode and _v_on[i] == 0:
			continue
		var seg := _v_seg[i]
		var node := seg >> 2
		var d := seg & 3
		var dx: float = DX[d]
		var dz: float = DZ[d]
		var p := _v_pos[i]
		var lo := _v_loff[i] if trip_mode else lane_offset
		var x := (float(node % grid_lines) - half) * block_size + dx * p - dz * lo
		@warning_ignore("integer_division")
		var z := (float(node / grid_lines) - half) * block_size + dz * p + dx * lo
		var cx := clampi(int((x + half_size) / chunk_m), 0, ns - 1)
		var cz := clampi(int((z + half_size) / chunk_m), 0, ns - 1)
		var c := cz * ns + cx
		var k := _chunk_count[c]
		_chunk_count[c] = k + 1
		if k >= cap:
			continue  # chunk plein : la capacité sera agrandie après ce calcul
		var b := (c * cap + k) * STRIDE
		var sc := _v_scale[i] if i < _v_scale.size() else Vector3.ONE
		_buffer[b] = dz * sc.x
		_buffer[b + 1] = 0.0
		_buffer[b + 2] = dx * sc.z
		_buffer[b + 3] = x
		_buffer[b + 4] = 0.0
		_buffer[b + 5] = sc.y
		_buffer[b + 6] = 0.0
		_buffer[b + 7] = 0.0
		_buffer[b + 8] = -dx * sc.x
		_buffer[b + 9] = 0.0
		_buffer[b + 10] = dz * sc.z
		_buffer[b + 11] = z
		if pente:
			var ux := x / block_size + half
			var uz := z / block_size + half
			var gi := clampi(roundi(ux), 0, grid_lines - 1)
			var gj := clampi(roundi(uz), 0, grid_lines - 1)
			var g := gj * grid_lines + gi
			_buffer[b + 6] = (_relief[1][g] * dx + _relief[2][g] * dz) / block_size * sc.z
			_buffer[b + 7] = _relief[0][g] + _relief[1][g] * (ux - gi) + _relief[2][g] * (uz - gj)
		var col := _v_color[i]
		_buffer[b + 12] = col.r
		_buffer[b + 13] = col.g
		_buffer[b + 14] = col.b
		_buffer[b + 15] = 1.0
		_buffer[b + 16] = _v_speed[i] * sim_speed  # vitesse affichée (lissage par le shader)
		_buffer[b + 17] = float(_v_kind[i]) if i < _v_kind.size() else 0.0
		_buffer[b + 18] = 0.0
		_buffer[b + 19] = 0.0


func _max_chunk_count() -> int:
	var m := 0
	for n in _chunk_count:
		m = maxi(m, n)
	return m


# Envoie le résultat du calcul à l'affichage (thread principal).
func _upload() -> void:
	var need := _max_chunk_count()
	if need > _cap:
		_alloc(int(need * 1.3) + 8)  # un chunk a débordé : on agrandit, affichage au prochain calcul
		return
	var span := _cap * STRIDE
	for c in _n_chunks:
		var start := c * span
		var slice := _buffer.slice(start, start + span)
		var shown := mini(_chunk_count[c], _cap)
		_mm0[c].buffer = slice
		_mm1[c].buffer = slice
		_mm0[c].visible_instance_count = shown
		_mm1[c].visible_instance_count = shown
	_since_upload = 0.0


func _alloc(cap: int) -> void:
	_cap = cap
	_buffer.resize(_n_chunks * cap * STRIDE)
	_buffer.fill(0.0)
	for c in _n_chunks:
		_mm0[c].instance_count = cap
		_mm1[c].instance_count = cap
		_mm0[c].visible_instance_count = 0
		_mm1[c].visible_instance_count = 0


# --- Mise en place ---------------------------------------------------------------

func _build_network() -> void:
	_nodes = grid_lines * grid_lines
	_cells = maxi(1, int(block_size / cell_size))
	_nb.resize(_nodes * 4)
	for node in _nodes:
		var gx := node % grid_lines
		@warning_ignore("integer_division")
		var gz := node / grid_lines
		for d in 4:
			var nx := gx + int(DX[d])
			var nz := gz + int(DZ[d])
			var ok := nx >= 0 and nz >= 0 and nx < grid_lines and nz < grid_lines
			if ok and use_road_mask:
				ok = road_mask.size() == _nodes and road_mask[node] != 0 and road_mask[nz * grid_lines + nx] != 0
			_nb[node * 4 + d] = nz * grid_lines + nx if ok else -1
	_adjn = _nb.duplicate()
	# Sens uniques : le tronçon à contresens n'existe pas pour les voitures.
	if oneway_mask.size() == _nodes:
		for node in _nodes:
			for d in 4:
				var nbr := _nb[node * 4 + d]
				var opp := (d + 2) % 4 + 1
				if nbr >= 0 and (oneway_mask[node] == opp or oneway_mask[nbr] == opp):
					_nb[node * 4 + d] = -1
	_speed_mul.resize(_nodes)
	for node in _nodes:
		var t := int(road_mask[node]) if use_road_mask and road_mask.size() == _nodes else 1
		_speed_mul[node] = ROAD_SPEED[clampi(t, 0, 3)]
	_occ.resize(_nodes * 4 * _cells)
	_occl.resize(_nodes * 4 * _cells * 2)
	_block_demand.resize((grid_lines - 1) * (grid_lines - 1))
	_block_demand.fill(0.0)


## Phares et feux allumés la nuit (0 = jour, 1 = nuit).
func set_night(v: float) -> void:
	for m in _car_mats:
		m.set_shader_parameter("night", v)


func _build_vehicle_render() -> void:
	if not render_vehicles:
		return
	# Citadine du kit (inspirée du modèle fourni) : détaillée de près, simplifiée plus loin.
	var mats := Kit.make_car_materials()
	_car_mats = mats.values()
	var lod0: Mesh = Kit.vehicles_mesh(mats, true) if vehicle_kinds else Kit.car_lod0(mats)
	var lod1: Mesh = Kit.vehicles_mesh(mats, false) if vehicle_kinds else Kit.car_lod1(mats)

	var size := (grid_lines - 1) * block_size
	_n_side = maxi(1, ceili(size / chunk_m))
	_n_chunks = _n_side * _n_side
	_chunk_count.resize(_n_chunks)
	_chunk_count.fill(0)
	var half_size := size * 0.5
	for c in _n_chunks:
		var cx := c % _n_side
		@warning_ignore("integer_division")
		var cz := c / _n_side
		var aabb := AABB(Vector3(-half_size + cx * chunk_m, -1.0, -half_size + cz * chunk_m), Vector3(chunk_m, 4.0, chunk_m))
		_mm0.append(_make_vehicle_mmi(lod0, aabb, 0.0, lod0_end, "VehiculesDetail_%d" % c))
		_mm1.append(_make_vehicle_mmi(lod1, aabb, lod0_end, lod1_end, "VehiculesSimples_%d" % c))


func _make_vehicle_mmi(mesh: Mesh, aabb: AABB, vr_begin: float, vr_end: float, node_name: String) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true  # à régler AVANT instance_count
	mm.mesh = mesh
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = aabb  # la distance de niveau de détail se mesure au centre du chunk
	mmi.visibility_range_begin = vr_begin
	mmi.visibility_range_end = vr_end
	mmi.visibility_range_begin_margin = 10.0 if vr_begin > 0.0 else 0.0
	mmi.visibility_range_end_margin = 10.0
	mmi.add_to_group("lod_scaled")
	add_child(mmi)
	_mmis.append(mmi)
	return mm


## Nouveau réseau routier et nouveau nombre de véhicules (appliqué entre deux calculs).
func apply_roads(mask: PackedByteArray, vehicles: int) -> void:
	apply_network(mask, vehicles, PackedInt32Array(), PackedInt32Array())


## Réseau + pôles de trajets (nœuds = index des cases de route).
## Altitude et pentes des cases de route (relief.gd) ; vide : terrain plat. Prises en compte
## avec le prochain réseau, fil de calcul à l'arrêt.
var _relief := []
var _pending_relief := []


func set_relief(plans: Array, hmax: float) -> void:
	_pending_relief = plans
	for m in _mmis:   # la zone d'affichage monte avec les routes
		var b: AABB = m.custom_aabb
		b.size.y = 4.0 + hmax
		m.custom_aabb = b


func apply_network(mask: PackedByteArray, vehicles: int, homes: PackedInt32Array, works: PackedInt32Array) -> void:
	_pending_mask = mask.duplicate()
	_pending_count = vehicles
	_pending_homes = homes.duplicate()
	_pending_works = works.duplicate()


## Sens uniques et ronds-points (pris en compte au prochain apply_network).
## Véhicules d'urgence en route (thread principal) : carrefours à leur laisser, tronçons où ils
## roulent (les voitures s'y rangent à droite et ralentissent).
func set_emergency(nodes: PackedInt32Array, segs: PackedInt32Array) -> void:
	_pending_ehold.append_array(nodes)
	_pending_eslow.append_array(segs)
	if _pending_ehold.size() > 4000:
		_pending_ehold = _pending_ehold.slice(_pending_ehold.size() - 400)
	if _pending_eslow.size() > 4000:
		_pending_eslow = _pending_eslow.slice(_pending_eslow.size() - 400)


func set_rules(oneway: PackedByteArray, rbt: PackedByteArray) -> void:
	_pending_oneway = oneway.duplicate()
	_pending_rbt = rbt.duplicate()


## Tronçon à 2 voies par sens : avenue ou autoroute aux deux bouts.
func _two_lanes(seg: int) -> bool:
	if not use_road_mask or road_mask.size() != _nodes:
		return false
	var a := seg >> 2
	var b := _nb[seg]
	return b >= 0 and road_mask[a] >= 2 and road_mask[b] >= 2


## Décalage latéral voulu sur le tronçon : voie de droite ou de gauche, selon le type de route
## (celui du départ sur la première moitié, celui de l'arrivée sur la seconde).
func _lane_target(seg: int, pos: float, lane: int) -> float:
	if not use_road_mask or road_mask.size() != _nodes:
		return lane_offset
	var node := seg >> 2
	var nxt := _nb[seg]
	var t := int(road_mask[node])
	if pos >= block_size * 0.5 and nxt >= 0:
		t = int(road_mask[nxt])
	if lane == 1 and nxt >= 0:
		t = mini(int(road_mask[node]), int(road_mask[nxt]))
		return LANE_INNER[clampi(t, 0, 3)]
	return LANE_OUTER[clampi(t, 0, 3)]


func vehicle_count() -> int:
	return on_road if trip_mode else int(_v_count * active_ratio)


## Trajets en attente d'une voiture (mesure).
@warning_ignore("integer_division")
func queued_trips() -> int:
	return (_trips_q.size() - _q_head + _pending_trips.size()) / 3


func _setup_agents(n: int) -> void:
	# Fil principal, aucune tâche en cours : l'instantané de l'ancien réseau est oublié.
	snapshot = {"cells": PackedInt32Array(), "on_road": 0, "stopped": 0.0, "avg_speed": 0.0}
	_snap_next = {}
	_v_count = int(n * vehicle_share)
	_c_count = n - _v_count
	var valid := 0
	for s in _nodes * 4:
		if _nb[s] >= 0:
			valid += 1
	if valid == 0:
		_v_count = 0  # aucune route : aucun véhicule

	_v_seg.resize(_v_count)
	_v_pos.resize(_v_count)
	_v_speed.resize(_v_count)
	_v_vmax.resize(_v_count)
	_v_color.resize(_v_count)
	_v_hub.resize(_v_count)
	_v_kind.resize(_v_count)
	_v_scale.resize(_v_count)
	_v_on.resize(_v_count)
	_v_on.fill(0)
	_v_dest.resize(_v_count)
	_v_purpose.resize(_v_count)
	_v_search.resize(_v_count)
	_v_wait.resize(_v_count)
	_v_t0.resize(_v_count)
	_v_lane.resize(_v_count)
	_v_lane.fill(0)
	_v_loff.resize(_v_count)
	_v_loff.fill(lane_offset)
	on_road = 0
	searching = 0
	for i in _v_count:
		_v_hub[i] = _random_hub(_rng.randi() % 2)
		var seg := -1
		while seg < 0:
			var s := _rng.randi() % (_nodes * 4)
			if _nb[s] >= 0:
				seg = s
		_v_seg[i] = seg
		_v_pos[i] = _rng.randf() * block_size
		_v_vmax[i] = _rng.randf_range(10.0, 15.0)
		_v_speed[i] = _v_vmax[i] * 0.5
		_v_color[i] = CAR_COLORS[_rng.randi() % CAR_COLORS.size()]
		var kind := 0
		_v_kind[i] = kind
		var r := _rng.randf()
		_v_scale[i] = Vector3.ONE if kind != 0 else (Vector3(0.95, 0.97, 0.92) if r < 0.4 else
			(Vector3(1.03, 1.0, 1.12) if r < 0.75 else Vector3(1.08, 1.22, 1.08)))

	var blocks := (grid_lines - 1) * (grid_lines - 1)
	_c_state.resize(_c_count)
	_c_timer.resize(_c_count)
	_c_money.resize(_c_count)
	_c_happy.resize(_c_count)
	_c_home.resize(_c_count)
	_c_work.resize(_c_count)
	for i in _c_count:
		_c_state[i] = 0
		_c_timer[i] = _rng.randf() * 600.0
		_c_money[i] = _rng.randf_range(50.0, 300.0)
		_c_happy[i] = 0.7
		_c_home[i] = _rng.randi() % blocks
		_c_work[i] = _rng.randi() % blocks

	if render_vehicles:
		# Capacité de départ : 2× la moyenne par chunk, agrandie si un chunk déborde.
		_alloc(ceili(_v_count / float(_n_chunks) * 2.0) + 16)
		_fill_buffer()
		while _max_chunk_count() > _cap:
			_alloc(int(_max_chunk_count() * 1.3) + 8)
			_fill_buffer()
		_upload()
