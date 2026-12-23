extends Node
## Mode Flânerie : balade libre à hauteur d'homme (glisser = regarder, boutons = marcher ;
## sur PC : bouton de souris tenu = regarder, ZQSD = marcher, Maj = courir, A / E = pivoter),
## ou plans cinématiques automatiques (survol, orbite, vue de rue, suivi d'un bus).

const EYE := 1.7
const WALK := 1.6
const SHOT_S := 14.0

var game
var active := false
var cinema := false
var walk := 0.0
var _pos := Vector3.ZERO
var _yaw := 0.0
var _pitch := 0.0
var _shot := -1
var _shot_t := 0.0
var _a := Vector3.ZERO      # paramètres du plan en cours
var _b := Vector3.ZERO
var _rng := RandomNumberGenerator.new()


func setup(g) -> void:
	game = g
	_rng.randomize()


func enter(cinematic: bool) -> void:
	active = true
	cinema = cinematic
	walk = 0.0
	_pos = Vector3(game._target.x, EYE, game._target.z)
	_yaw = game._yaw + PI
	_pitch = 0.0
	_shot = -1
	_shot_t = SHOT_S
	game._cam.fov = 70.0


func exit() -> void:
	active = false
	walk = 0.0
	game._cam.fov = 60.0


func look(rel: Vector2) -> void:
	if cinema:
		return
	_yaw -= rel.x * 0.004
	_pitch = clampf(_pitch - rel.y * 0.004, -1.2, 1.0)


func _process(delta: float) -> void:
	if not active or game == null:
		return
	var dt := minf(delta, 0.1)
	var cam: Camera3D = game._cam
	if not cinema:
		var fwd := Vector3(-sin(_yaw), 0, -cos(_yaw))
		_pos += fwd * walk * WALK * (2.5 if absf(walk) > 1.5 else 1.0) * dt
		_keyboard(fwd, dt)
		var lim: float = game.N * game.CELL * 0.5 + 200.0
		_pos.x = clampf(_pos.x, -lim, lim)
		_pos.z = clampf(_pos.z, -lim, lim)
		_pos.y = maxf(game._ground_h(_pos.x, _pos.z), 0.15) + EYE
		cam.global_position = _pos
		cam.rotation = Vector3(_pitch, _yaw, 0)
		return
	_shot_t += dt
	if _shot_t >= SHOT_S:
		_shot_t = 0.0
		_shot = (_shot + 1 + _rng.randi() % 3) % 4
		_pick_shot()
	var u := _shot_t / SHOT_S
	match _shot:
		0:  # survol d'une avenue
			var p := _a.lerp(_b, u)
			cam.global_position = p + Vector3(0, 28, 0)
			cam.look_at(p + (_b - _a).normalized() * 60.0, Vector3.UP)
		1:  # orbite autour d'un bâtiment
			var ang := _b.x + u * 1.2
			cam.global_position = _a + Vector3(sin(ang) * 45.0, 14.0 + 8.0 * u, cos(ang) * 45.0)
			cam.look_at(_a + Vector3(0, 8, 0), Vector3.UP)
		2:  # vue de rue, travelling lent
			var p := _a.lerp(_b, u * 0.35)
			cam.global_position = p + Vector3(0, 1.4, 0)
			cam.look_at(_b + Vector3(0, 2.0, 0), Vector3.UP)
		3:  # suivi d'un bus ou d'un camion
			var xf = game._fleet.any_vehicle_xf()
			if xf == null:
				_shot_t = SHOT_S
				return
			var t: Transform3D = xf
			var back := t.basis.z.normalized()
			var target := t.origin + back * -14.0 + Vector3(0, 5.0, 0)
			cam.global_position = cam.global_position.lerp(target, 1.0 - exp(-3.0 * dt))
			cam.look_at(t.origin + Vector3(0, 1.5, 0), Vector3.UP)


func _pick_shot() -> void:
	var N: int = game.N
	var roads := []
	for i in N * N:
		if game._road[i] != 0:
			roads.append(i)
	if roads.is_empty():
		_shot = 1
	match _shot:
		0, 2:
			if roads.is_empty():
				return
			var i: int = roads[_rng.randi() % roads.size()]
			var x := i % N
			@warning_ignore("integer_division")
			var z := i / N
			var horizontal: bool = game._has_road(x + 1, z) or game._has_road(x - 1, z)
			var d := Vector3(1, 0, 0) if horizontal else Vector3(0, 0, 1)
			var c: Vector3 = game._cell_pos(x, z)
			var side := 5.0 if _shot == 2 else 0.0
			var perp := Vector3(d.z, 0, d.x)
			_a = c - d * 120.0 + perp * side
			_b = c + d * 120.0 + perp * side
		1:
			var ids: Array = game._bld.keys()
			if ids.is_empty():
				_a = game._target
			else:
				var b: Dictionary = game._bld[ids[_rng.randi() % ids.size()]]
				_a = game._cell_pos(b.x + (b.w - 1) * 0.5, b.z + (b.d - 1) * 0.5)
			_b = Vector3(_rng.randf() * TAU, 0, 0)


## Clavier (PC) : actions déclarées par game_scene.gd (_setup_input_map).
func _keyboard(fwd: Vector3, dt: float) -> void:
	if not InputMap.has_action("cite_cam_avant"):
		return
	var f: Control = game.get_viewport().gui_get_focus_owner()
	if f is LineEdit or f is TextEdit or Input.is_key_pressed(KEY_CTRL):
		return
	var mv := Input.get_vector("cite_cam_gauche", "cite_cam_droite", "cite_cam_avant", "cite_cam_arriere")
	var right := Vector3(cos(_yaw), 0, -sin(_yaw))
	var run := 2.5 if Input.is_action_pressed("cite_courir") else 1.0
	_pos += (right * mv.x - fwd * mv.y) * WALK * run * dt
	_yaw -= Input.get_axis("cite_pivot_gauche", "cite_pivot_droite") * 1.5 * dt
