extends Node3D
## Piétons sur les trottoirs : leur nombre suit les habitants sortis à pied (citizens.gd).
## Phase 3a (5 décembre 2026) : un passant peut venir d'un vrai trajet (push_trip) : il suit
## l'itinéraire jusqu'à sa destination (routes.gd), attend le vert pour traverser aux
## carrefours à feux, puis entre dans le bâtiment (il disparaît et un autre prend sa place).
## Sans trajet disponible, il se promène : il marche le long d'un trottoir, passe à la case
## suivante si le trottoir continue, sinon fait demi-tour.

const Kit := preload("res://bench/building_kit.gd")
const MAX_PEDS := 2000          # piétons affichés (les autres marchent hors champ)
const SIDE := 5.0            # distance du trottoir à l'axe de la chaussée
const SHIRTS := [Color(0.75, 0.2, 0.18), Color(0.2, 0.35, 0.7), Color(0.9, 0.85, 0.75), Color(0.15, 0.15, 0.17),
	Color(0.3, 0.55, 0.35), Color(0.85, 0.6, 0.2), Color(0.55, 0.3, 0.55), Color(0.6, 0.62, 0.65)]

var game
var limit := MAX_PEDS           # abaissé par la qualité automatique
var _mm: MultiMesh
var _cell := PackedInt32Array()
var _axis := PackedByteArray()      # 0 : marche selon X, 1 : selon Z
var _side := PackedFloat32Array()   # +1 / -1 : trottoir de quel côté
var _t := PackedFloat32Array()      # position le long de la case (-6..6 m)
var _dir := PackedFloat32Array()    # sens de marche
var _spd := PackedFloat32Array()
var _count := 0
var _rng := RandomNumberGenerator.new()
var _acc := 0.0
# Trajets (phase 3a)
const TRIP_SPAWNS := 6             # passants avec trajet créés par image, au plus (calcul d'itinéraire)
const QUEUE_MAX := 300
var _trip := PackedByteArray()     # 1 = suit un trajet, 0 = se promène
var _path: Array = []              # itinéraire (cases) des passants avec trajet
var _pi := PackedInt32Array()      # case de départ du tronçon en cours
var _prog := PackedFloat32Array()  # avancement sur le tronçon (0 → 1)
var _q: Array = []                 # trajets à pied en attente [origine, destination]
var _spawned_trips := 0
var _spawn_frame := -1
var arrivals := 0                  # passants arrivés à destination (mesure)
var crossings_waited := 0          # attentes au feu rouge (mesure)


func setup(g) -> void:
	game = g
	_rng.seed = 777
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.use_custom_data = true
	_mm.mesh = Kit.pedestrian_mesh()
	_mm.instance_count = MAX_PEDS
	_mm.visible_instance_count = 0
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Pietons"
	mmi.multimesh = _mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var size: float = game.N * game.CELL
	mmi.custom_aabb = AABB(Vector3(-size, -1, -size), Vector3(size * 2, 400, size * 2))
	add_child(mmi)
	_cell.resize(MAX_PEDS)
	_t.resize(MAX_PEDS)
	_dir.resize(MAX_PEDS)
	_spd.resize(MAX_PEDS)
	_side.resize(MAX_PEDS)
	_axis.resize(MAX_PEDS)
	_trip.resize(MAX_PEDS)
	_path.resize(MAX_PEDS)
	_pi.resize(MAX_PEDS)
	_prog.resize(MAX_PEDS)


## Changement de taille de carte : trajets en attente et passants oubliés (leurs cases
## appartenaient à l'ancienne carte) ; ils réapparaissent sur la nouvelle.
func clear_map() -> void:
	_q.clear()
	_trip.fill(0)
	_cell.fill(-1)
	_count = 0
	if _mm:
		_mm.visible_instance_count = 0


## Un habitant part à pied (citizens.gd) : cases de route d'origine et de destination.
func push_trip(origin: int, dest: int, _purpose: int) -> void:
	if origin == dest:
		return
	_q.append([origin, dest])
	if _q.size() > QUEUE_MAX:
		_q.pop_front()


## Prend un trajet en attente (de préférence près de la caméra) et calcule son itinéraire.
func _spawn_trip(i: int) -> bool:
	if _q.is_empty() or game._routes == null:
		return false
	var f := Engine.get_process_frames()
	if f != _spawn_frame:
		_spawn_frame = f
		_spawned_trips = 0
	if _spawned_trips >= TRIP_SPAWNS:
		return false
	_spawned_trips += 1
	var N: int = game.N
	var tc: Vector3 = _center()
	var cxc := roundi(tc.x / game.CELL + (N - 1) * 0.5)
	var czc := roundi(tc.z / game.CELL + (N - 1) * 0.5)
	var pick := _q.size() - 1
	for k in mini(8, _q.size()):
		var j := _q.size() - 1 - k
		var o: int = _q[j][0]
		if absi(o % N - cxc) <= 25 and absi(o / N - czc) <= 25:
			pick = j
			break
	var t: Array = _q[pick]
	_q.remove_at(pick)
	var path: PackedInt32Array = game._routes.walk_path(int(t[0]), int(t[1]))
	if path.size() < 2:
		return false
	for c in path:
		if not _street(c):
			return false   # pas de trottoir (autoroute, pont) : promenade à la place
	_trip[i] = 1
	_path[i] = path
	_pi[i] = 0
	_prog[i] = _rng.randf() * 0.3
	_side[i] = 1.0 if _rng.randf() < 0.5 else -1.0
	_spd[i] = _rng.randf_range(1.1, 1.6)
	_mm.set_instance_color(i, SHIRTS[_rng.randi() % SHIRTS.size()])
	_mm.set_instance_custom_data(i, Color(_rng.randf(), _spd[i] / 1.35, 0, 0))
	return true


## Distance du trottoir à l'axe : plus loin sur l'avenue, élargie à 2 voies par sens (phase 3b).
func _side_m(idx: int) -> float:
	return 5.55 if idx >= 0 and idx < game._road.size() and int(game._road[idx]) == game.R_AVENUE else SIDE


func _street(idx: int) -> bool:
	var t: int = game._road[idx]
	return (t == game.R_STREET or t == game.R_AVENUE) and game._terrain[idx] != game.T_WATER


## Le trottoir existe de ce côté si la case voisine n'est pas une route.
func _walkable(idx: int, axis: int, side: float) -> bool:
	if idx < 0 or idx >= game.N * game.N or not _street(idx):
		return false
	var x: int = idx % game.N
	@warning_ignore("integer_division")
	var z: int = idx / game.N
	var nx := x + (int(side) if axis == 1 else 0)
	var nz := z + (int(side) if axis == 0 else 0)
	return not game._has_road(nx, nz)


## Centre d'intérêt : le promeneur en Flânerie, sinon la cible de la caméra.
func _center() -> Vector3:
	if game._flan and game._flan.active:
		return game._cam.global_position
	return game._target


func ped_mesh() -> Mesh:
	return _mm.mesh


func _spawn(i: int) -> bool:
	if _spawn_trip(i):
		return true
	_trip[i] = 0
	var N: int = game.N
	# De préférence autour de la caméra, pour que les passants se voient.
	var tc: Vector3 = _center()
	var cxc := clampi(roundi(tc.x / game.CELL + (N - 1) * 0.5), 0, N - 1)
	var czc := clampi(roundi(tc.z / game.CELL + (N - 1) * 0.5), 0, N - 1)
	for _try in 20:
		var idx: int = _rng.randi() % (N * N)
		if _try < 14:
			var x := clampi(cxc + _rng.randi_range(-20, 20), 0, N - 1)
			var z := clampi(czc + _rng.randi_range(-20, 20), 0, N - 1)
			idx = z * N + x
		var axis := _rng.randi() % 2
		var side := 1.0 if _rng.randf() < 0.5 else -1.0
		if _walkable(idx, axis, side):
			_cell[i] = idx
			_axis[i] = axis
			_side[i] = side
			_t[i] = _rng.randf_range(-5.5, 5.5)
			_dir[i] = 1.0 if _rng.randf() < 0.5 else -1.0
			_spd[i] = _rng.randf_range(1.1, 1.6)
			var col: Color = SHIRTS[_rng.randi() % SHIRTS.size()]
			_mm.set_instance_color(i, col)
			_mm.set_instance_custom_data(i, Color(_rng.randf(), _spd[i] / 1.35, 0, 0))
			return true
	return false


func _process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_process_inner(delta)
	if game:
		game._prof_add("piétons", Time.get_ticks_usec() - t0)


func _process_inner(delta: float) -> void:
	if game == null:
		return
	# Population → nombre de piétons (ajusté deux fois par seconde).
	_acc += delta
	if _acc > 0.5:
		_acc = 0.0
		# Autant de passants que d'habitants sortis à pied (citizens.gd), dans la limite affichable.
		# Habitants dehors à pied + une partie de ceux en sortie (courses, promenade).
		var out := 0
		if game._citizens:
			@warning_ignore("integer_division")
			out = int(game._citizens.walkers) + int(game._citizens.at_fun) / 2 + int(game._citizens.riders) / 4
		var target := clampi(out, 0, limit)
		while _count < target and _spawn(_count):
			_count += 1
		_count = mini(_count, target)
		_mm.visible_instance_count = _count
	# Moitié des passants mise à jour à chaque image (pas doublé) : deux fois moins de calcul.
	# Même horloge que la simulation : x1, x2, x4, x8 sans plafond (avant : bloqué à x2).
	var dt: float = float(game._frame_dt) * maxf(game._sim_speed, 0.0) * 2.0
	var parity := Engine.get_process_frames() % 2
	var N: int = game.N
	var cell_m: float = game.CELL
	var half := (N - 1) * 0.5
	# En Flânerie, les passants trop loin du promeneur réapparaissent près de lui.
	var flan: bool = game._flan != null and game._flan.active
	var cc := _center()
	var far2 := 260.0 * 260.0
	for i in _count:
		if i % 2 != parity:
			continue
		if _trip[i] == 1:
			_step_trip(i, dt, N, cell_m, half)
			continue
		var idx := _cell[i]
		var axis := int(_axis[i])
		if flan and i % 30 == Engine.get_process_frames() % 30:
			var px := (float(idx % N) - half) * cell_m
			@warning_ignore("integer_division")
			var pz := (float(idx / N) - half) * cell_m
			if Vector2(px - cc.x, pz - cc.z).length_squared() > far2:
				_spawn(i)
				idx = _cell[i]
				axis = int(_axis[i])
		if not _walkable(idx, axis, _side[i]):
			if not _spawn(i):
				continue
			idx = _cell[i]
			axis = int(_axis[i])
		var t := _t[i] + _dir[i] * _spd[i] * dt
		if absf(t) > 6.0:
			var step := int(signf(_dir[i]))
			var nidx := idx + (step if axis == 0 else step * N)
			@warning_ignore("integer_division")
			var same_row := axis == 1 or (nidx >= 0 and nidx / N == idx / N)
			if same_row and _walkable(nidx, axis, _side[i]):
				_cell[i] = nidx
				idx = nidx
				t -= 12.0 * _dir[i]
			else:
				_dir[i] = -_dir[i]
				t = clampf(t, -6.0, 6.0)
		_t[i] = t
		var x := float(idx % N)
		@warning_ignore("integer_division")
		var z := float(idx / N)
		var c := Vector3((x - half) * cell_m, 0.15, (z - half) * cell_m)
		var along := Vector3(1, 0, 0) if axis == 0 else Vector3(0, 0, 1)
		var perp := Vector3(0, 0, 1) if axis == 0 else Vector3(1, 0, 0)
		var pos := c + along * t + perp * (_side[i] * _side_m(idx) + (0.3 if _dir[i] > 0.0 else -0.3))
		var fwd := along * _dir[i]
		pos.y += game._relief.voie(pos.x, pos.z)
		_mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, atan2(fwd.x, fwd.z)), pos))


## Passant qui suit un itinéraire : tronçon par tronçon, attente du vert avant de traverser un
## carrefour à feux, arrivée = il entre dans le bâtiment (un autre passant prend sa place).
func _step_trip(i: int, dt: float, N: int, cell_m: float, half: float) -> void:
	var path: PackedInt32Array = _path[i]
	var k := _pi[i]
	if k >= path.size() - 1:
		arrivals += 1
		_spawn(i)
		return
	var a := path[k]
	var b := path[k + 1]
	if not _street(b):
		_spawn(i)   # route détruite entre-temps
		return
	var step := b - a
	var axis := 0 if absi(step) == 1 else 1
	var prog := _prog[i] + _spd[i] * dt / cell_m
	# Carrefour à feux devant : on attend le vert sur le bord du trottoir.
	if _prog[i] <= 0.45 and prog > 0.45 and k + 1 < path.size() - 1 and _red_for(b, axis):
		prog = 0.45
		if _rng.randf() < 0.05:
			crossings_waited += 1
	if prog >= 1.0:
		prog -= 1.0
		k += 1
		_pi[i] = k
		if k >= path.size() - 1:
			arrivals += 1
			_spawn(i)
			return
		a = path[k]
		b = path[k + 1]
		step = b - a
		axis = 0 if absi(step) == 1 else 1
	_prog[i] = prog
	var ca := Vector3((float(a % N) - half) * cell_m, 0.15, (float(a / N) - half) * cell_m)
	var cb := Vector3((float(b % N) - half) * cell_m, 0.15, (float(b / N) - half) * cell_m)
	var fwd := (cb - ca).normalized()
	var right := Vector3(-fwd.z, 0.0, fwd.x)
	var off := right * _side[i] * _side_m(a)
	if k > 0 and prog < 0.3:
		# Virage : on rejoint en diagonale le trottoir de la nouvelle rue (traversée).
		var pa := path[k - 1]
		var cp := Vector3((float(pa % N) - half) * cell_m, 0.15, (float(pa / N) - half) * cell_m)
		var pf := (ca - cp).normalized()
		var prev_off := Vector3(-pf.z, 0.0, pf.x) * _side[i] * _side_m(pa)
		off = prev_off.lerp(off, prog / 0.3)
	var pos := ca.lerp(cb, prog) + off
	pos.y += game._relief.voie(pos.x, pos.z)
	_mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, atan2(fwd.x, fwd.z)), pos))


## Le feu du carrefour « cell » est-il rouge pour un piéton qui le traverse selon « axis » ?
## (le piéton traverse quand les voitures de son axe ont le vert.)
func _red_for(cell: int, axis: int) -> bool:
	var sim = game._sim
	if sim == null or not sim.trip_mode or cell >= sim._node_kind.size() or int(sim._node_kind[cell]) != 1:
		return false
	return int((float(sim._sim_time) + float(sim._light_offset[cell])) / float(sim.light_period)) % 2 != axis
