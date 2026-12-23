extends Node3D
## Météo affichée : clair, nuageux, pluie. Depuis I-07-04 (A7), l'état est DÉCIDÉ par
## climate.gd (météo simulée du jour) ; ce module ne fait que l'afficher. Le bouton « Météo »
## change l'affichage seulement ; avec « météo automatique », l'affichage revient à l'état
## simulé au jour suivant, sans elle il garde le choix du joueur. Agit sur les nuages, la
## lumière du soleil, la brume, la chaussée mouillée et la pluie (particules autour de la caméra).

const STATES := ["Clair", "Nuageux", "Pluie"]
const COVER := [0.3, 0.78, 0.95]
const DARK := [0.0, 0.35, 0.62]
const BASE_FOG := 0.00045

var game
var state := 0
var auto := true          # affichage qui suit la météo simulée (réglage d'affichage, I-07-04)
var cover := 0.3
var dark := 0.0
var wet := 0.0
var rain := 0.0
var _shown_day := -1      # dernier jour simulé repris par l'affichage
var _rain: GPUParticles3D


func setup(g) -> void:
	game = g
	_rain = GPUParticles3D.new()
	_rain.name = "Pluie"
	_rain.amount = 3500
	_rain.lifetime = 1.1
	_rain.local_coords = true
	_rain.emitting = false
	_rain.visibility_aabb = AABB(Vector3(-70, -40, -70), Vector3(140, 80, 140))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(60, 1, 60)
	pm.direction = Vector3(0.08, -1, 0.04)
	pm.spread = 2.0
	pm.initial_velocity_min = 24.0
	pm.initial_velocity_max = 30.0
	pm.gravity = Vector3(0, -9.8, 0)
	_rain.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.025, 0.7)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.75, 0.8, 0.9, 0.35)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.billboard_keep_scale = true
	quad.material = mat
	_rain.draw_pass_1 = quad
	add_child(_rain)


func set_state(s: int) -> void:
	state = s
	game._show_toast("Météo : " + STATES[s])


func cycle() -> void:
	set_state((state + 1) % STATES.size())


## Reprend l'état simulé du jour (une fois par jour simulé) quand l'affichage est automatique.
func sync() -> void:
	var cl = game._climate if game else null
	if not auto or cl == null or int(cl.day) < 0 or int(cl.day) == _shown_day:
		return
	_shown_day = int(cl.day)
	var s: int = cl.display_state()
	if s != state:
		set_state(s)


func _process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_process_inner(delta)
	if game:
		game._prof_add("météo", Time.get_ticks_usec() - t0)


func _process_inner(_delta: float) -> void:
	if game == null or game._sky_mat == null:
		return
	var dt: float = float(game._frame_dt)
	sync()
	var k := 1.0 - exp(-0.6 * dt)
	var st: int = state if game._ciel.is_empty() else 0   # corps non terraformé : ni pluie ni nuages à l'écran
	cover = lerpf(cover, COVER[st], k)
	dark = lerpf(dark, DARK[st], k)
	rain = lerpf(rain, 1.0 if st == 2 else 0.0, k)
	wet = lerpf(wet, 1.0 if st == 2 else 0.0, 1.0 - exp((-0.25 if st == 2 else -0.05) * dt))  # sèche lentement
	game._sky_mat.set_shader_parameter("cloud_cover", cover)
	game._sky_mat.set_shader_parameter("overcast", dark)
	game._sun.light_energy *= 1.0 - 0.65 * dark   # recalculé à chaque image par le cycle jour / nuit
	game._env.fog_density = BASE_FOG * game.brume_k() * (1.0 + 2.2 * dark) * (1.0 - float(game._ciel.get("vide", 0.0)))
	game._env.ambient_light_energy *= 1.0 - 0.25 * dark
	if game._road_mat:
		game._road_mat.set_shader_parameter("wet", wet * 0.85)
	_rain.emitting = rain > 0.25
	_rain.amount_ratio = clampf(rain, 0.0, 1.0)
	if game._cam:
		_rain.global_position = game._cam.global_position + Vector3(0, 22, 0)
