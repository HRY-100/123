## Prototype P-08 : benchmark de simulation.
##
## Simule du trafic (véhicules sur la grille de rues, avec freinage si la voie est
## encombrée) et des habitants (domicile → travail → commerces, argent, satisfaction),
## sur un thread séparé, à cadence fixe. Monte en charge par paliers
## (1 000 → 10 000 → 50 000 agents) et mesure le temps de calcul de chaque tick.
##
## UTILISATION : ouvrir sim_benchmark.tscn et lancer la scène (vitesse 1.0x).
## Résultats : panneau à l'écran, onglet Sortie, et CSV dans user://bench/.
extends Node3D

const PerfLogScript := preload("res://bench/perf_logger.gd")

const DX := [1.0, 0.0, -1.0, 0.0]  # directions : +x, +z, -x, -z
const DZ := [0.0, 1.0, 0.0, -1.0]
const LANE_OFFSET := 3.0   # voie de droite (m)
const LANE_CAP := 2        # véhicules max par cellule avant freinage
const ACCEL := 3.0         # m/s²
const BRAKE := 8.0         # m/s²

@export_group("Paliers")
@export var stages: Array[int] = [1000, 10000, 50000]
@export var stage_duration_s := 20.0
@export var warmup_s := 3.0

@export_group("Simulation")
## Calculs de simulation par seconde (budget d'un tick = 1000 / tick_rate ms).
@export var tick_rate := 10.0
## Part des agents qui sont des véhicules (le reste = habitants).
@export_range(0.0, 1.0) var vehicle_share := 0.4
@export var grid_lines := 25
@export var block_size := 40.0
@export var cell_size := 8.0
@export var random_seed := 4242

@export_group("Affichage")
@export var render_vehicles := true

# Réseau routier
var _nodes := 0
var _cells := 1
var _nb := PackedInt32Array()      # voisin de (nœud, direction), -1 si aucun
var _occ := PackedInt32Array()     # occupation des cellules de voie

# Véhicules
var _v_count := 0
var _v_seg := PackedInt32Array()   # segment = nœud * 4 + direction
var _v_pos := PackedFloat32Array() # distance parcourue sur le segment (m)
var _v_speed := PackedFloat32Array()
var _v_vmax := PackedFloat32Array()

# Habitants
var _c_count := 0
var _c_state := PackedInt32Array() # 0 domicile, 1 travail, 2 commerces
var _c_timer := PackedFloat32Array()
var _c_money := PackedFloat32Array()
var _c_happy := PackedFloat32Array()
var _c_home := PackedInt32Array()
var _c_work := PackedInt32Array()
var _block_demand := PackedFloat32Array()

# Exécution
var _rng := RandomNumberGenerator.new()  # utilisé uniquement dans le thread de calcul
var _task_id := -1
var _last_tick_us := 0
var _accum := 0.0
var _buffer := PackedFloat32Array()
var _mm: MultiMesh

# Mesures
var _stage := -1
var _stage_time := 0.0
var _tick_ms := PackedFloat32Array()
var _late_ticks := 0
var _frames := 0
var _frame_time := 0.0
var _last_frame_us := 0
var _results: Array[String] = []
var _done := false
var _label: Label
var _started := false


func _ready() -> void:
	_rng.seed = random_seed
	_ensure_perflog()
	_build_scene()
	_build_network()
	_build_overlay()
	_label.text = "SIMULATION : préchauffage…"
	await get_tree().create_timer(warmup_s).timeout
	var perf = get_tree().root.get_node_or_null("PerfLog")
	if perf:
		perf.start("SIM_P08")
	_started = true
	_next_stage()


func _process(delta: float) -> void:
	if not _started or _done:
		return

	# Fluidité de l'affichage pendant que la simulation tourne (temps réel).
	var now := Time.get_ticks_usec()
	if _last_frame_us > 0:
		_frame_time += (now - _last_frame_us) / 1000000.0
		_frames += 1
	_last_frame_us = now

	_stage_time += delta
	_accum += delta
	var budget := 1.0 / tick_rate

	# Tick précédent terminé ?
	if _task_id >= 0:
		if WorkerThreadPool.is_task_completed(_task_id):
			WorkerThreadPool.wait_for_task_completion(_task_id)
			_task_id = -1
			_tick_ms.append(_last_tick_us / 1000.0)
			if render_vehicles and _v_count > 0:
				_mm.buffer = _buffer
		elif _accum >= 2.0 * budget:
			_late_ticks += 1  # la simulation n'arrive plus à suivre la cadence
			_accum = budget

	# Changement de palier (uniquement quand aucun calcul n'est en cours).
	if _task_id < 0 and _stage_time >= stage_duration_s:
		_finish_stage()
		_next_stage()
		return

	# Lancer le tick suivant.
	if _task_id < 0 and _accum >= budget:
		_accum = minf(_accum - budget, budget)
		_task_id = WorkerThreadPool.add_task(_tick_task, true, "Simulation P-08")

	_update_overlay()


# --- Calcul (thread séparé) ------------------------------------------------------

func _tick_task() -> void:
	var t0 := Time.get_ticks_usec()
	_step_vehicles(1.0 / tick_rate)
	_step_citizens()
	if render_vehicles:
		_fill_buffer()
	_last_tick_us = Time.get_ticks_usec() - t0


func _step_vehicles(dt: float) -> void:
	var c_max := _cells
	_occ.fill(0)
	for i in _v_count:
		var c := mini(int(_v_pos[i] / cell_size), c_max - 1)
		_occ[_v_seg[i] * c_max + c] += 1

	for i in _v_count:
		var seg := _v_seg[i]
		var pos := _v_pos[i]
		var c := mini(int(pos / cell_size), c_max - 1)
		var blocked := false
		if c < c_max - 1:
			blocked = _occ[seg * c_max + c + 1] >= LANE_CAP
		var sp := _v_speed[i]
		if blocked:
			sp = maxf(sp - BRAKE * dt, 0.0)
		else:
			sp = minf(sp + ACCEL * dt, _v_vmax[i])
		pos += sp * dt
		if pos >= block_size:
			pos -= block_size
			var node := _nb[seg]
			seg = node * 4 + _pick_dir(node, seg & 3)
		_v_seg[i] = seg
		_v_pos[i] = pos
		_v_speed[i] = sp


func _pick_dir(node: int, d_in: int) -> int:
	var back := (d_in + 2) % 4
	for _attempt in 4:
		var d := _rng.randi() % 4
		if d != back and _nb[node * 4 + d] >= 0:
			return d
	for d in 4:
		if d != back and _nb[node * 4 + d] >= 0:
			return d
	return back


# 1 tick = 1 minute de jeu pour les habitants.
func _step_citizens() -> void:
	for b in _block_demand.size():
		_block_demand[b] *= 0.995
	for i in _c_count:
		var t := _c_timer[i] - 1.0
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
		var mood := 0.001 if money > 100.0 else -0.002
		_c_happy[i] = clampf(_c_happy[i] + mood - _block_demand[_c_home[i]] * 0.00001, 0.0, 1.0)
		_c_timer[i] = t
		_c_state[i] = st
		_c_money[i] = money


func _fill_buffer() -> void:
	var half := (grid_lines - 1) * 0.5
	for i in _v_count:
		var seg := _v_seg[i]
		var node := seg >> 2
		var d := seg & 3
		var dx: float = DX[d]
		var dz: float = DZ[d]
		var p := _v_pos[i]
		var x := (float(node % grid_lines) - half) * block_size + dx * p - dz * LANE_OFFSET
		@warning_ignore("integer_division")
		var z := (float(node / grid_lines) - half) * block_size + dz * p + dx * LANE_OFFSET
		var b := i * 12
		_buffer[b] = dz
		_buffer[b + 1] = 0.0
		_buffer[b + 2] = dx
		_buffer[b + 3] = x
		_buffer[b + 4] = 0.0
		_buffer[b + 5] = 1.0
		_buffer[b + 6] = 0.0
		_buffer[b + 7] = 0.0
		_buffer[b + 8] = -dx
		_buffer[b + 9] = 0.0
		_buffer[b + 10] = dz
		_buffer[b + 11] = z


# --- Paliers ---------------------------------------------------------------------

func _next_stage() -> void:
	_stage += 1
	if _stage >= stages.size():
		_finish_all()
		return
	_setup_agents(stages[_stage])
	_stage_time = 0.0
	_accum = 0.0
	_tick_ms.clear()
	_late_ticks = 0
	_frames = 0
	_frame_time = 0.0


func _setup_agents(n: int) -> void:
	_v_count = int(n * vehicle_share)
	_c_count = n - _v_count

	_v_seg.resize(_v_count)
	_v_pos.resize(_v_count)
	_v_speed.resize(_v_count)
	_v_vmax.resize(_v_count)
	for i in _v_count:
		var seg := -1
		while seg < 0:
			var s := _rng.randi() % (_nodes * 4)
			if _nb[s] >= 0:
				seg = s
		_v_seg[i] = seg
		_v_pos[i] = _rng.randf() * block_size
		_v_vmax[i] = _rng.randf_range(10.0, 15.0)
		_v_speed[i] = _v_vmax[i] * 0.5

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

	_buffer.resize(_v_count * 12)
	if render_vehicles:
		_mm.instance_count = _v_count
		_fill_buffer()
		if _v_count > 0:
			_mm.buffer = _buffer


func _finish_stage() -> void:
	var n := _tick_ms.size()
	var budget_ms := 1000.0 / tick_rate
	var avg := 0.0
	var p99 := 0.0
	var mx := 0.0
	if n > 0:
		var sorted := _tick_ms.duplicate()
		sorted.sort()
		for v in _tick_ms:
			avg += v
		avg /= n
		p99 = sorted[mini(n - 1, int(n * 0.99))]
		mx = sorted[n - 1]
	var fps := _frames / _frame_time if _frame_time > 0.0 else 0.0
	var verdict := "OK"
	if p99 > budget_ms or _late_ticks > 0:
		verdict = "HORS BUDGET"
	elif p99 > budget_ms * 0.5:
		verdict = "LIMITE"
	if fps < 57.0:
		verdict += " | affichage < 57 img/s"
	var line := "%d agents (%d véhicules, %d habitants) : tick moy %.1f ms, p99 %.1f ms, max %.1f ms / budget %.0f ms, retards %d, affichage %.1f img/s → %s" % [
		stages[_stage], _v_count, _c_count, avg, p99, mx, budget_ms, _late_ticks, fps, verdict]
	_results.append(line)
	print("SIM P-08 | ", line)


func _finish_all() -> void:
	_done = true
	var perf = get_tree().root.get_node_or_null("PerfLog")
	if perf:
		perf.stop()
	_save_csv()
	var text := "SIMULATION TERMINÉE\n"
	for r in _results:
		text += "• " + r + "\n"
	_label.text = text
	print("SIM P-08 | terminé")


func _save_csv() -> void:
	DirAccess.make_dir_recursive_absolute("user://bench")
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	var f := FileAccess.open("user://bench/sim_%s.csv" % stamp, FileAccess.WRITE)
	if f == null:
		return
	f.store_line("# P-08 simulation | godot=%s | appareil=%s | tick_rate=%.0f" % [
		Engine.get_version_info()["string"], OS.get_model_name(), tick_rate])
	for r in _results:
		f.store_line("# " + r)
	f.close()


# --- Scène -----------------------------------------------------------------------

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
			_nb[node * 4 + d] = nz * grid_lines + nx if ok else -1
	_occ.resize(_nodes * 4 * _cells)
	_block_demand.resize((grid_lines - 1) * (grid_lines - 1))
	_block_demand.fill(0.0)


func _build_scene() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.08, 0.09, 0.12)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.65, 0.75)
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -30.0, 0.0)
	add_child(sun)

	var size := grid_lines * block_size + 200.0
	var plane := PlaneMesh.new()
	plane.size = Vector2(size, size)
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.16, 0.17, 0.19)
	var ground := MeshInstance3D.new()
	ground.mesh = plane
	ground.material_override = ground_mat
	add_child(ground)

	var cam := Camera3D.new()
	cam.far = 3000.0
	add_child(cam)
	cam.position = Vector3(0.0, 420.0, 520.0)
	cam.look_at(Vector3.ZERO, Vector3.UP)
	cam.current = true

	if render_vehicles:
		var car := BoxMesh.new()
		car.size = Vector3(2.0, 1.5, 4.5)
		var car_mat := StandardMaterial3D.new()
		car_mat.albedo_color = Color(1.0, 0.75, 0.2)
		car_mat.emission_enabled = true
		car_mat.emission = Color(1.0, 0.7, 0.2)
		car_mat.emission_energy_multiplier = 0.6
		car.material = car_mat
		_mm = MultiMesh.new()
		_mm.transform_format = MultiMesh.TRANSFORM_3D
		_mm.mesh = car
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = _mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)


func _ensure_perflog() -> void:
	var root := get_tree().root
	if root.get_node_or_null("PerfLog") == null:
		var p = PerfLogScript.new()
		p.name = "PerfLog"
		root.add_child.call_deferred(p)


func _build_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 127
	_label = Label.new()
	_label.position = Vector2(24, 260)  # sous le panneau de PerfLog
	_label.add_theme_font_size_override("font_size", 28)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 8)
	layer.add_child(_label)
	add_child(layer)


func _update_overlay() -> void:
	var n := _tick_ms.size()
	var last := _tick_ms[n - 1] if n > 0 else 0.0
	_label.text = "SIMULATION palier %d/%d : %d agents (%d véhicules)\nTick : %.1f ms / budget %.0f ms | retards : %d\nTemps restant du palier : %d s" % [
		_stage + 1, stages.size(), stages[_stage], _v_count,
		last, 1000.0 / tick_rate, _late_ticks, int(maxf(stage_duration_s - _stage_time, 0.0))]
