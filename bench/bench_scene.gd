## Scène de test P-02 générée automatiquement :
## quartier dense avec 3 niveaux de détail, soleil et cycle jour/nuit,
## trajet de caméra et benchmark déjà branché.
##
## UTILISATION : nouvelle scène 3D → attacher ce script au nœud racine → lancer la scène.
## Aucun autoload n'est nécessaire : Quality et PerfLog sont créés automatiquement
## s'ils n'existent pas déjà.
##
## Les 3 autres scripts doivent être dans res://bench/.
extends Node3D

const QualityScript := preload("res://bench/quality_settings.gd")
const PerfLogScript := preload("res://bench/perf_logger.gd")
const Kit := preload("res://bench/building_kit.gd")
const RunnerScript := preload("res://bench/benchmark_runner.gd")

const PALETTE := [
	Color(0.88, 0.84, 0.76), # beige
	Color(0.76, 0.76, 0.78), # gris
	Color(0.70, 0.50, 0.42), # brique
	Color(0.93, 0.92, 0.90), # blanc cassé
	Color(0.60, 0.63, 0.68), # gris bleuté
	Color(0.80, 0.70, 0.58), # sable
]
const CAR_COLORS := [
	Color(0.90, 0.90, 0.90), Color(0.08, 0.08, 0.09), Color(0.50, 0.50, 0.52),
	Color(0.72, 0.73, 0.75), Color(0.60, 0.08, 0.06), Color(0.10, 0.18, 0.45),
]

const FACADE_SHADER := """
shader_type spatial;

// Plan des fenêtres (procédural) : R = fenêtre allumée la nuit, G = masque des fenêtres.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lit_tex : filter_linear_mipmap, repeat_enable;
// Matériau réaliste du mur (P-02b), facultatif.
uniform sampler2D wall_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_wall = false;
// COLOR.a code le matériau et l'occupation du bâtiment : 1 = matériau de base, fenêtres
// éclairées normalement (scènes de test) ; sinon code = a × 15 : matériau = code / 5
// (0 base, 1 brique, 2 enduit), part des fenêtres allumées la nuit = (code % 5) / 4.
uniform sampler2D brick_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D brick_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plaster_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plaster_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_brick = false;
uniform bool has_plaster = false;
uniform bool draw_windows = true;  // false de près : les fenêtres sont alors de vrais modules 3D
uniform float tile = 12.0;
uniform float wall_tile = 3.0;
uniform float night = 0.0;
uniform vec3 window_light : source_color = vec3(1.0, 0.82, 0.55);

varying vec3 world_pos;
varying vec3 world_normal;
varying float base_y;
varying float dmg;    // dégâts (1 − PV/100), INSTANCE_CUSTOM.x
varying float soot;   // suie d'incendie, INSTANCE_CUSTOM.y

float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	base_y = MODEL_MATRIX[3].y;   // pied du bâtiment
	dmg = INSTANCE_CUSTOM.x;
	soot = INSTANCE_CUSTOM.y;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(world_normal);
	vec2 proj = n.x > n.z ? world_pos.zy : world_pos.xy;
	vec2 uv = proj / tile;
	vec2 wuv = proj / wall_tile;
	vec3 plan = texture(albedo_tex, uv).rgb;
	vec4 m = texture(lit_tex, uv);
	float win = m.g;
	float lit = m.r;
	int matc = 0;
	float lit_f = 1.0;
	if (COLOR.a < 0.99) {
		int code = int(COLOR.a * 15.0);
		matc = code / 5;
		lit_f = float(code % 5) / 4.0;
	}
	// Seule une partie des fenêtres reste allumée selon l'occupation (choix stable par fenêtre).
	if (lit > 0.0 && fract(sin(dot(floor(proj / 3.0), vec2(12.9898, 78.233))) * 43758.5453) >= lit_f) {
		lit = 0.0;
	}

	vec3 wall = has_wall ? texture(wall_albedo, wuv).rgb : vec3(0.95);
	float wall_r = has_wall ? texture(wall_rough, wuv).r : 0.8;
	vec3 wall_n = has_wall ? texture(wall_normal, wuv).rgb : vec3(0.5, 0.5, 1.0);
	vec3 tint = COLOR.rgb;
	if (matc == 1 && has_brick) {
		wall = texture(brick_albedo, wuv * 0.75).rgb;
		wall_n = texture(brick_normal, wuv * 0.75).rgb;
		wall_r = 0.88;
		tint = mix(vec3(1.0), COLOR.rgb, 0.25);   // la brique garde sa couleur
	} else if (matc == 2 && has_plaster) {
		wall = texture(plaster_albedo, wuv * 0.6).rgb;
		wall_n = texture(plaster_normal, wuv * 0.6).rgb;
		wall_r = 0.92;
	}
	float band = clamp(plan.r / 0.95, 0.0, 1.0);  // bandeaux d'étage plus sombres
	vec3 wall_col = wall * tint * mix(band, 1.0, win);
	vec3 glass = vec3(0.08, 0.10, 0.12);

	if (!draw_windows) {
		win = 0.0;
		lit = 0.0;
	}
	// Patine : salissures au pied du mur, coulures sous les appuis de fenêtre, variations
	// de teinte à grande échelle.
	float hgt = world_pos.y - base_y;
	float grime = 1.0 - 0.28 * (1.0 - smoothstep(0.0, 2.2, hgt));
	vec2 cell = fract(proj / 3.0);
	float streak = step(0.22, cell.x) * step(cell.x, 0.78) * (1.0 - smoothstep(0.0, 0.21, 0.21 - cell.y + 0.0))
		* step(cell.y, 0.21) * vnoise2(vec2(proj.x * 6.0, floor(proj.y / 3.0)));
	float big = 0.9 + 0.18 * vnoise2(proj / 9.0);
	wall_col *= grime * big * (1.0 - 0.18 * streak);
	if (n.y > 0.5) {  // toit : gravillons, pas de fenêtres
		float g = vnoise2(world_pos.xz * 1.7) * 0.5 + vnoise2(world_pos.xz * 0.25) * 0.5;
		wall_col = mix(vec3(0.36, 0.35, 0.33), vec3(0.5, 0.49, 0.46), g);
		win = 0.0;
		lit = 0.0;
	}
	// État du bâtiment : fissures, enduit éclaté, vitres cassées, suie.
	float broken = 0.0;
	if (dmg > 0.12 && n.y <= 0.5) {
		float d = clamp((dmg - 0.12) / 0.88, 0.0, 1.0);
		vec2 cp = proj * 0.9;
		float r1 = 1.0 - abs(vnoise2(cp) * 2.0 - 1.0);
		float r2 = 1.0 - abs(vnoise2(cp * 2.3 + 17.0) * 2.0 - 1.0);
		float zone = step(vnoise2(proj * 0.23 + 3.0), d * 1.1);
		float crack = max(smoothstep(0.955, 0.99, r1), smoothstep(0.965, 0.995, r2) * step(0.35, d)) * zone;
		wall_col *= 1.0 - 0.8 * crack;
		float spall = smoothstep(0.72, 0.76, vnoise2(proj * 0.55 + 9.0)) * step(0.45, d) * zone;
		wall_col = mix(wall_col, vec3(0.42, 0.38, 0.34) * (0.8 + 0.3 * vnoise2(proj * 8.0)), spall);
		wall_col *= 1.0 - 0.18 * d * vnoise2(proj * 0.4 + 5.0);   // encrassement
		broken = step(hash2(floor(proj / 3.0) + 41.0), d * 0.85) * win;
	}
	if (soot > 0.01) {
		float sm = soot * (0.55 + 0.45 * vnoise2(proj * 0.35 + 21.0)) * (0.6 + 0.4 * smoothstep(0.0, 9.0, hgt));
		sm += soot * 0.5 * step(0.2, win) ;   // langues de suie au-dessus des fenêtres
		wall_col = mix(wall_col, vec3(0.035, 0.03, 0.028), clamp(sm, 0.0, 0.92));
		glass = mix(glass, vec3(0.02), soot);
		lit *= 1.0 - soot;
	}
	glass = mix(glass, vec3(0.015, 0.013, 0.012), broken);
	lit *= 1.0 - broken;
	if (n.y > 0.5) {
		wall_col = mix(wall_col, vec3(0.03), clamp(soot * 0.9, 0.0, 0.9));
	}
	ALBEDO = mix(wall_col, glass, win);
	ROUGHNESS = mix(wall_r, mix(0.06, 0.95, broken), win);   // vitres lisses : elles reflètent le ciel
	METALLIC = mix(0.0, 0.3, win);
	if (has_wall || has_brick || has_plaster) {
		NORMAL_MAP = mix(wall_n, vec3(0.5, 0.5, 1.0), win);
	}
	EMISSION = window_light * lit * night * 3.0;
}
"""

@export_group("Ville")
## Îlots par côté (24 → environ 2 000 bâtiments).
@export_range(4, 64) var grid_blocks := 24
## Distance entre les centres de deux îlots (m).
@export var block_size := 40.0
@export var street_width := 12.0
@export var sidewalk_width := 3.0
## Îlots par côté d'un « chunk » (unité de changement de niveau de détail).
@export_range(1, 8) var chunk_blocks := 4
@export var random_seed := 12345
@export_range(0, 20) var trees_per_block := 6
@export_range(0, 10) var cars_per_block := 2

@export_group("Niveaux de détail (m)")
## Distance jusqu'à laquelle les façades sont en vrais modules 3D (fenêtres, balcons…).
@export var lod0_end := 120.0
@export var lod1_end := 450.0
## Distance max d'affichage des arbres et voitures.
@export var props_end := 280.0
## Arbres détaillés jusqu'à cette distance, simplifiés au-delà.
@export var tree_lod0_end := 90.0

@export_group("Textures réalistes (P-02b)")
## Utilise les textures de res://textures/ si elles existent (sinon, rendu procédural).
@export var use_real_textures := true
@export var textures_dir := "res://textures"
## Taille réelle couverte par une répétition de chaque texture (m).
@export var wall_tile_m := 3.0
@export var road_tile_m := 20.0
@export var sidewalk_tile_m := 2.0
## Halo lumineux autour des fenêtres allumées la nuit.
@export var glow := true
## Filtrage anisotrope du sol : plus net en vue rasante, mais plus coûteux.
@export var anisotropic_ground := false

@export_group("Benchmark")
@export_enum("Descente unique", "Endurance") var benchmark_mode: int = 0
@export var pass_duration_s := 75.0
@export var endurance_minutes := 30.0
## Durée d'un cycle jour/nuit complet (s).
@export var day_cycle_s := 240.0
## 0 = lever, 0.25 = midi, 0.5 = coucher, 0.75 = minuit.
@export_range(0.0, 1.0) var start_time_of_day := 0.3
## Décocher pour figer l'heure (utile pour comparer jour et nuit séparément).
@export var animate_day_cycle := true

var _sun: DirectionalLight3D
var _env: Environment
var _facade_mat: ShaderMaterial
var _far_mat: StandardMaterial3D
var _wall_mat: ShaderMaterial            # façade de près : mur seul, fenêtres en modules 3D
var _kit_mats := {}
var _lit_table := PackedFloat32Array()   # fenêtres allumées la nuit (grille 4 × 4, comme le shader)
var _night := 0.0
var _time := 0.0
var _is_night := false
var _last_us := 0
var _prewarming := false
## Multiplicateur du cycle jour/nuit (piloté par la vitesse de la simulation).
var day_speed := 1.0
var _building_count := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = random_seed
	_ensure_singletons()
	_build_environment()
	_build_materials()
	_build_ground()
	_build_city()
	var path := _build_camera_path()
	_add_benchmark(path)
	_update_day_night()
	print("BenchScene : %d bâtiments générés." % _building_count)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if animate_day_cycle and _last_us > 0 and not _prewarming:
		_time += minf((now - _last_us) / 1000000.0, 0.1) * day_speed  # temps réel × vitesse
	_last_us = now
	_update_day_night()


# --- Outils de mesure (remplacent les autoloads) -----------------------------

func _ensure_singletons() -> void:
	var root := get_tree().root
	if root.get_node_or_null("Quality") == null:
		var q = QualityScript.new()
		q.name = "Quality"
		root.add_child.call_deferred(q)
	if root.get_node_or_null("PerfLog") == null:
		var p = PerfLogScript.new()
		p.name = "PerfLog"
		root.add_child.call_deferred(p)


# --- Ambiance ------------------------------------------------------------------

func _build_environment() -> void:
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	# Halo du soleil réduit : évite le ciel « brûlé » en blanc au coucher du soleil.
	sky_mat.sun_angle_max = 6.0
	sky_mat.sun_curve = 0.3
	sky.sky_material = sky_mat
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.fog_enabled = true
	_env.fog_density = 0.0007
	_env.fog_aerial_perspective = 0.5
	_env.glow_enabled = false  # activé seulement la nuit (voir _update_day_night)
	_env.glow_intensity = 0.6
	_env.glow_hdr_threshold = 1.0
	var world_env := WorldEnvironment.new()
	world_env.environment = _env
	add_child(world_env)

	_sun = DirectionalLight3D.new()
	_sun.name = "Soleil"
	_sun.shadow_enabled = true
	_sun.add_to_group("sun")
	add_child(_sun)


func _update_day_night() -> void:
	var phase := fmod(start_time_of_day + _time / day_cycle_s, 1.0)
	var angle := phase * TAU
	var elevation := sin(angle)  # > 0 : le soleil est levé
	var night := 1.0 - smoothstep(-0.05, 0.15, elevation)

	# La lumière ne passe JAMAIS sous l'horizon : la nuit, elle devient un clair de lune
	# fixe et faible. (Avant : soleil caché + ciel procédural → ciel blanc et ville noire.)
	if elevation > 0.0:
		_sun.rotation = Vector3(-angle, deg_to_rad(-35.0), 0.0)
		_sun.light_energy = 1.3 * clampf(elevation * 3.0, 0.0, 1.0)
		_sun.light_color = Color(1.0, 0.72, 0.5).lerp(Color(1.0, 0.97, 0.92), clampf(elevation * 2.5, 0.0, 1.0))
	else:
		_sun.rotation = Vector3(deg_to_rad(-55.0), deg_to_rad(145.0), 0.0)
		_sun.light_energy = 0.15 * clampf(-elevation * 4.0, 0.0, 1.0)
		_sun.light_color = Color(0.6, 0.7, 1.0)

	# Ciel procédural le jour, couleur unie la nuit. On ne bascule qu'au changement d'état.
	var is_night := night > 0.5
	if is_night != _is_night:
		_is_night = is_night
		_env.background_mode = Environment.BG_COLOR if is_night else Environment.BG_SKY
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR if is_night else Environment.AMBIENT_SOURCE_SKY
		_env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED if is_night else Environment.REFLECTION_SOURCE_SKY
		_env.glow_enabled = glow and is_night  # le halo ne sert qu'aux fenêtres allumées

	_env.background_color = Color(0.02, 0.03, 0.06)
	_env.ambient_light_color = Color(0.25, 0.3, 0.45)
	_env.ambient_light_energy = lerpf(0.5, 1.0, 1.0 - night)
	_env.background_energy_multiplier = lerpf(0.3, 1.0, 1.0 - night)
	_env.fog_light_color = Color(0.55, 0.6, 0.68).lerp(Color(0.03, 0.04, 0.07), night)
	_facade_mat.set_shader_parameter("night", night)  # fenêtres allumées
	_night = night
	if _wall_mat:
		_wall_mat.set_shader_parameter("night", night)
	if not _kit_mats.is_empty():
		_kit_mats.glass.set_shader_parameter("night", night)
		_kit_mats.shop_glass.set_shader_parameter("night", night)
		_kit_mats.lamp_head.set_shader_parameter("night", night)
		_kit_mats.pool.set_shader_parameter("night", night)
	_far_mat.emission_energy_multiplier = night * 0.15


# --- Matériaux -------------------------------------------------------------------

func _build_materials() -> void:
	var tex := _make_facade_textures()
	# Shader dédié : seules les FENÊTRES émettent de la lumière la nuit, et les toits
	# n'ont pas de fenêtres. (Le matériau standard illuminait toute la façade en blanc.)
	var shader := Shader.new()
	shader.code = FACADE_SHADER
	_facade_mat = ShaderMaterial.new()
	_facade_mat.shader = shader
	_facade_mat.set_shader_parameter("albedo_tex", tex[0])
	_facade_mat.set_shader_parameter("lit_tex", tex[1])
	_facade_mat.set_shader_parameter("tile", 12.0)  # 4 fenêtres tous les 12 m → 3 m par étage
	_facade_mat.set_shader_parameter("night", 0.0)
	var wall_a := _tex("facade", "albedo")
	var wall_n := _tex("facade", "normal")
	var wall_r := _tex("facade", "rough")
	var has_wall := wall_a != null and wall_n != null and wall_r != null
	_facade_mat.set_shader_parameter("has_wall", has_wall)
	_facade_mat.set_shader_parameter("wall_tile", wall_tile_m)
	if has_wall:
		_facade_mat.set_shader_parameter("wall_albedo", wall_a)
		_facade_mat.set_shader_parameter("wall_normal", wall_n)
		_facade_mat.set_shader_parameter("wall_rough", wall_r)
	print("BenchScene : textures réalistes façade = %s" % ("OUI" if has_wall else "non (procédural)"))
	_wall_mat = _facade_mat.duplicate()
	_wall_mat.set_shader_parameter("draw_windows", false)
	_kit_mats = Kit.make_building_materials()

	# Matériau économique pour les bâtiments lointains (LOD2).
	_far_mat = StandardMaterial3D.new()
	_far_mat.vertex_color_use_as_albedo = true
	_far_mat.roughness = 0.9
	_far_mat.emission_enabled = true
	_far_mat.emission = Color(1.0, 0.8, 0.55)


# Texture de façade procédurale (temporaire) : murs, fenêtres et fenêtres allumées.
func _make_facade_textures() -> Array:
	const S := 128
	const CELLS := 4
	const CELL := 32
	_lit_table.resize(CELLS * CELLS)
	var albedo := Image.create_empty(S, S, false, Image.FORMAT_RGBA8)
	var emission := Image.create_empty(S, S, false, Image.FORMAT_RGBA8)
	albedo.fill(Color(0.95, 0.94, 0.92))
	emission.fill(Color.BLACK)
	for cy in CELLS:
		albedo.fill_rect(Rect2i(0, cy * CELL, S, 3), Color(0.8, 0.79, 0.76))  # bandeau d'étage
		for cx in CELLS:
			var r := Rect2i(cx * CELL + 7, cy * CELL + 7, CELL - 14, CELL - 12)
			albedo.fill_rect(r, Color(0.16, 0.19, 0.23))
			var lit := 1.0 if _rng.randf() < 0.45 else 0.0
			_lit_table[cy * CELLS + cx] = lit
			emission.fill_rect(r, Color(lit, 1.0, 0.0))  # R = allumée, G = fenêtre
	albedo.generate_mipmaps()
	emission.generate_mipmaps()
	return [ImageTexture.create_from_image(albedo), ImageTexture.create_from_image(emission)]


func _vertex_color_mat(roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = roughness
	m.metallic = metallic
	return m


# --- Préchargement des shaders (R-02) ----------------------------------------------

## Montre chaque matériau, de jour puis de nuit, de près puis de loin, AVANT les mesures :
## Godot compile ainsi ses shaders à l'avance au lieu de saccader pendant le jeu.
func _prewarm_and_start(runner) -> void:
	_prewarming = true
	var cam: Camera3D = get_node("CameraBenchmark")
	var layer := CanvasLayer.new()
	layer.layer = 126
	var label := Label.new()
	label.text = "Préparation des shaders…"
	label.position = Vector2(24, 420)
	label.add_theme_font_size_override("font_size", 36)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 8)
	layer.add_child(label)
	add_child(layer)

	var e := grid_blocks * block_size * 0.5
	var spots := [
		[Vector3(0.0, 2.0, 60.0), Vector3(0.0, 2.0, -100.0)],        # rue : bâtiments détaillés, arbres, voitures
		[Vector3(0.0, 40.0, 200.0), Vector3(0.0, 0.0, 0.0)],         # distance moyenne : transitions de détail
		[Vector3(-e, 380.0, e), Vector3(0.0, 0.0, 0.0)],             # vue de haut : bâtiments simplifiés
	]
	for phase in [0.3, 0.75]:  # jour, puis nuit (ciel, halo, fenêtres allumées)
		_set_time_of_day(phase)
		for spot in spots:
			cam.global_position = spot[0]
			cam.look_at(spot[1], Vector3.UP)
			for _f in 6:
				await get_tree().process_frame

	_time = 0.0
	_last_us = 0
	_prewarming = false
	_update_day_night()
	layer.queue_free()
	runner.start()


func _set_time_of_day(phase: float) -> void:
	_time = fposmod(phase - start_time_of_day, 1.0) * day_cycle_s
	_update_day_night()


# --- Textures réalistes (P-02b) ---------------------------------------------------

# Charge res://textures/<dossier>/<nom>.jpg (ou .png). Renvoie null si absent.
func _tex(folder: String, file: String) -> Texture2D:
	if not use_real_textures:
		return null
	for ext in ["jpg", "png", "webp"]:
		var path := "%s/%s/%s.%s" % [textures_dir, folder, file, ext]
		if ResourceLoader.exists(path):
			return load(path)
	return null


# Matériau PBR (couleur + relief + rugosité) projeté en coordonnées monde ;
# couleur unie de secours si les textures manquent.
func _pbr_material(folder: String, tile_m: float, fallback: Color, fallback_rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var a := _tex(folder, "albedo")
	var n := _tex(folder, "normal")
	var r := _tex(folder, "rough")
	if a == null:
		m.albedo_color = fallback
		m.roughness = fallback_rough
		print("BenchScene : textures réalistes %s = non (couleur unie)" % folder)
		return m
	m.albedo_texture = a
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / tile_m
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC if anisotropic_ground else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if n:
		m.normal_enabled = true
		m.normal_texture = n
	if r:
		m.roughness = 1.0
		m.roughness_texture = r
	print("BenchScene : textures réalistes %s = OUI" % folder)
	return m


# --- Sol et ville ------------------------------------------------------------------

func _build_ground() -> void:
	var size := grid_blocks * block_size + 800.0
	var plane := PlaneMesh.new()
	plane.size = Vector2(size, size)
	var mat := _pbr_material("road", road_tile_m, Color(0.17, 0.17, 0.18), 0.95)  # asphalte
	var ground := MeshInstance3D.new()
	ground.name = "Sol"
	ground.mesh = plane
	ground.material_override = mat
	add_child(ground)


func _build_city() -> void:
	var meshes := [_building_mesh(0), _building_mesh(1), _building_mesh(2)]
	# Kit procédural (P-05), inspiré des modèles d'immeuble et de citadine fournis.
	var tree_mats := Kit.make_tree_materials()
	var tree0 := Kit.tree_lod0(tree_mats)
	var tree1 := Kit.tree_lod1(tree_mats)
	var car_mesh := Kit.car_lod1(Kit.make_car_materials())
	var mod_meshes := {
		"window": Kit.window_module(_kit_mats),
		"balcony": Kit.balcony_module(_kit_mats),
		"shop": Kit.shopfront_module(_kit_mats),
		"lobby": Kit.lobby_module(_kit_mats),
		"hvac": Kit.hvac_module(_kit_mats),
		"lamp": Kit.lamp_module(_kit_mats),
		"pool": Kit.lamp_pool(_kit_mats),
	}
	var far_mods := ["lamp", "pool"]  # visibles plus loin que les modules de façade
	var slab := block_size - street_width
	var half := (grid_blocks - 1) * 0.5
	var n_chunks := ceili(float(grid_blocks) / chunk_blocks)
	var sidewalk_xf: Array[Transform3D] = []

	for chz in n_chunks:
		for chx in n_chunks:
			var bx0 := chx * chunk_blocks
			var bx1 := mini(bx0 + chunk_blocks, grid_blocks)
			var bz0 := chz * chunk_blocks
			var bz1 := mini(bz0 + chunk_blocks, grid_blocks)
			var center := Vector3(
				((bx0 + bx1 - 1) * 0.5 - half) * block_size, 0.0,
				((bz0 + bz1 - 1) * 0.5 - half) * block_size)

			var bxf: Array[Transform3D] = []
			var bcol: Array[Color] = []
			var txf: Array[Transform3D] = []
			var tcol: Array[Color] = []
			var cxf: Array[Transform3D] = []
			var ccol: Array[Color] = []
			var mods := {}  # modules de façade de ce chunk : type → {xf, lit}
			for key in mod_meshes.keys():
				var xs: Array[Transform3D] = []
				var ls: Array[float] = []
				mods[key] = {"xf": xs, "lit": ls}

			for bz in range(bz0, bz1):
				for bx in range(bx0, bx1):
					var gc := Vector3((bx - half) * block_size, 0.0, (bz - half) * block_size)
					var lc := gc - center
					sidewalk_xf.append(Transform3D(Basis.from_scale(Vector3(slab, 0.2, slab)), gc + Vector3(0, 0.1, 0)))
					_fill_block(gc, lc, bxf, bcol, mods, center)
					_fill_trees(lc, txf, tcol)
					_fill_lamps(lc, mods)
					_fill_cars(lc, cxf, ccol)

			var chunk := Node3D.new()
			chunk.name = "Chunk_%d_%d" % [chx, chz]
			chunk.position = center
			add_child(chunk)
			chunk.add_child(_make_mmi(meshes[0], _wall_mat, bxf, bcol, 0.0, lod0_end, true, "LOD0"))
			for key in mods.keys():
				if not mods[key].xf.is_empty():
					var vr := props_end if key in far_mods else lod0_end
					chunk.add_child(_make_module_mmi(mod_meshes[key], mods[key].xf, mods[key].lit, "Modules_" + key, vr))
			chunk.add_child(_make_mmi(meshes[1], _facade_mat, bxf, bcol, lod0_end, lod1_end, true, "LOD1"))
			chunk.add_child(_make_mmi(meshes[2], _far_mat, bxf, bcol, lod1_end, 0.0, false, "LOD2"))
			var trees0 := _make_mmi(tree0, null, txf, tcol, 0.0, tree_lod0_end, true, "Arbres")
			var trees1 := _make_mmi(tree1, null, txf, tcol, tree_lod0_end, props_end, true, "ArbresSimples")
			for t in [trees0, trees1]:
				t.add_to_group("density_scaled")
				chunk.add_child(t)
			if not cxf.is_empty():
				chunk.add_child(_make_mmi(car_mesh, null, cxf, ccol, 0.0, props_end, false, "Voitures"))

	var sidewalk_mat := _pbr_material("sidewalk", sidewalk_tile_m, Color(0.55, 0.55, 0.53), 0.9)
	var no_colors: Array[Color] = []
	add_child(_make_mmi(BoxMesh.new(), sidewalk_mat, sidewalk_xf, no_colors, 0.0, 0.0, false, "Trottoirs"))


func _fill_block(gc: Vector3, lc: Vector3, xf: Array[Transform3D], col: Array[Color], mods: Dictionary, cc: Vector3) -> void:
	var inner := block_size - street_width - 2.0 * sidewalk_width  # zone constructible
	# Plus on est près du centre, plus les tours sont hautes.
	var dist := Vector2(gc.x, gc.z).length() / (grid_blocks * block_size * 0.55)
	var downtown := pow(1.0 - clampf(dist, 0.0, 1.0), 2.0)
	if _rng.randf() < 0.2:
		var s := inner - _rng.randf_range(0.5, 2.0)
		_add_building(lc, s, s, xf, col, downtown, 1.4, mods, cc, Vector2.ZERO)  # un grand bâtiment
	else:
		var q := inner * 0.25
		for ox in [-q, q]:
			for oz in [-q, q]:
				var w := inner * 0.5 - _rng.randf_range(0.6, 2.0)
				var d := inner * 0.5 - _rng.randf_range(0.6, 2.0)
				# Faces côté rue = celles qui regardent vers l'extérieur de l'îlot.
				_add_building(lc + Vector3(ox, 0.0, oz), w, d, xf, col, downtown, 1.0, mods, cc, Vector2(signf(ox), signf(oz)))


func _add_building(p: Vector3, w: float, d: float, xf: Array[Transform3D], col: Array[Color], downtown: float, mult: float,
		mods: Dictionary, cc: Vector3, street: Vector2) -> void:
	var h := _rng.randf_range(8.0, 20.0) + downtown * _rng.randf_range(0.0, 90.0) * mult
	xf.append(Transform3D(Basis.from_scale(Vector3(w, h, d)), p + Vector3(0, 0.2, 0)))
	_add_facade_modules(p, w, h, d, mods, cc, street, downtown)
	var base: Color = PALETTE[_rng.randi() % PALETTE.size()]
	var k := _rng.randf_range(0.88, 1.06)
	col.append(Color(base.r * k, base.g * k, base.b * k))
	_building_count += 1


# --- Façades en modules 3D (P-05) ---------------------------------------------------

## Habille un bâtiment : fenêtres sur toutes les faces, et selon le type d'immeuble
## (résidentiel ou bureaux) balcons, vitrines, hall d'entrée et ventilation en toiture.
## Les fenêtres suivent la même grille de 3 m que le shader de façade lointain.
func _add_facade_modules(p: Vector3, w: float, h: float, d: float, mods: Dictionary, cc: Vector3,
		street: Vector2, downtown: float, face: Vector3 = Vector3.ZERO, kind: String = "") -> void:
	var world := p + cc
	# Volume posé sur un autre (étages en retrait, tour sur socle) : fenêtres décalées en
	# hauteur, pas de hall ni de vitrine au niveau du socle.
	var y0 := p.y
	var raised := y0 > 0.5
	var residential := h <= 25.0
	var commercial := downtown > 0.25 or _rng.randf() < 0.3
	# Type imposé (tranche verticale : zonage choisi par le joueur).
	if kind == "res":
		residential = true
		commercial = false
	elif kind == "com":
		residential = false
		commercial = true
	elif kind == "off":
		residential = false
		commercial = false
	var top := 0.2 + h - 0.5
	# [normale, rotation, coordonnée le long de la façade (min, max), position du mur, côté rue]
	var faces := [
		[Vector3.BACK, 0.0, world.x - w * 0.5, world.x + w * 0.5, world.z + d * 0.5, street.y >= 0.0],
		[Vector3.FORWARD, PI, world.x - w * 0.5, world.x + w * 0.5, world.z - d * 0.5, street.y <= 0.0],
		[Vector3.RIGHT, PI * 0.5, world.z - d * 0.5, world.z + d * 0.5, world.x + w * 0.5, street.x >= 0.0],
		[Vector3.LEFT, -PI * 0.5, world.z - d * 0.5, world.z + d * 0.5, world.x - w * 0.5, street.x <= 0.0],
	]
	var lobby_done := false
	for f in faces:
		var n: Vector3 = f[0]
		var b := Basis(Vector3.UP, f[1])
		var k0 := ceili((f[2] + 0.3 - Kit.WIN_X0) / Kit.BAY)
		var k1 := floori((f[3] - 0.3 - Kit.WIN_X1) / Kit.BAY)
		if k1 < k0:
			continue
		var on_street: bool = f[5] if face == Vector3.ZERO else n.is_equal_approx(face)
		var lobby_k := floori((k0 + k1) * 0.5) if (on_street and not lobby_done and (residential or kind == "off")) else -9999
		if lobby_k != -9999:
			lobby_done = true
		var rows := floori((top - Kit.WIN_Y1) / Kit.BAY) + 1
		for k in range(k0, k1 + 1):
			var along := k * Kit.BAY + Kit.BAY * 0.5
			for j in rows:
				var wall: Vector3
				if absf(n.z) > 0.5:
					wall = Vector3(along, 0.0, f[4])
				else:
					wall = Vector3(f[4], 0.0, along)
				if j == 0 and k == lobby_k and not raised:
					_push(mods.lobby, b, wall + Vector3(0, 0.2, 0) - cc, 1.0)
					continue
				if j == 0 and on_street and commercial and not raised:
					_push(mods.shop, b, wall + Vector3(0, 0.2, 0) - cc, 1.0 if _rng.randf() < 0.7 else 0.0)
					continue
				var y := j * Kit.BAY + (Kit.WIN_Y0 + Kit.WIN_Y1) * 0.5
				var lit := _lit_table[posmod(j, 4) * 4 + posmod(k, 4)]
				_push(mods.window, b, wall + Vector3(0, y + y0, 0) - cc, lit)
				# Balcons : immeubles résidentiels, côté rue, une travée sur deux.
				if residential and on_street and j >= 1 and posmod(k, 2) == 0 and j * Kit.BAY + 1.2 < top:
					_push(mods.balcony, b, wall + Vector3(0, j * Kit.BAY + y0, 0) - cc, 0.0)
	# Ventilation en toiture.
	for _i in 1 + _rng.randi() % 2:
		var off := Vector3(_rng.randf_range(-w, w) * 0.25, 0.2 + h, _rng.randf_range(-d, d) * 0.25)
		_push(mods.hvac, Basis(Vector3.UP, _rng.randf() * TAU), p + off, 0.0)


func _push(target: Dictionary, b: Basis, pos: Vector3, lit: float) -> void:
	target.xf.append(Transform3D(b, pos))
	target.lit.append(lit)


func _make_module_mmi(mesh: Mesh, xf: Array[Transform3D], lit: Array[float], node_name: String, vr_end: float, dmg: Array = []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true  # x = pièce éclairée la nuit (à régler AVANT instance_count)
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		# x = pièce éclairée, y = dégâts du bâtiment (0..1), z = suie d'incendie (0..1).
		var dm: Color = dmg[i] if i < dmg.size() else Color(0, 0, 0, 0)
		mm.set_instance_custom_data(i, Color(lit[i], dm.r, dm.g, 0.0))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = vr_end
	mmi.visibility_range_end_margin = 10.0
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	mmi.add_to_group("lod_scaled")
	return mmi


## Lampadaires (DA-01) : un au milieu de chaque côté de l'îlot, crosse vers la rue.
func _fill_lamps(lc: Vector3, mods: Dictionary) -> void:
	var e := (block_size - street_width) * 0.5 - 0.6
	for dir in [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT]:
		var b := Basis(Vector3.UP, atan2(dir.x, dir.z))  # +Z local → vers la rue
		var pos: Vector3 = lc + dir * e + Vector3(0, 0.2, 0)
		_push(mods.lamp, b, pos, 1.0)
		_push(mods.pool, Basis(), pos + dir * 1.25 + Vector3(0, -0.2, 0), 0.0)


func _fill_trees(lc: Vector3, xf: Array[Transform3D], col: Array[Color]) -> void:
	var slab := block_size - street_width
	var e := slab * 0.5 - 1.5  # sur le trottoir
	for i in trees_per_block:
		var t := _rng.randf_range(-1.0, 1.0) * (slab * 0.5 - 2.0)
		var p := Vector3.ZERO
		match _rng.randi() % 4:
			0: p = Vector3(t, 0.0, e)
			1: p = Vector3(t, 0.0, -e)
			2: p = Vector3(e, 0.0, t)
			_: p = Vector3(-e, 0.0, t)
		var s := _rng.randf_range(0.8, 1.3)
		var b := Basis.from_scale(Vector3(s, s, s)).rotated(Vector3.UP, _rng.randf() * TAU)
		xf.append(Transform3D(b, lc + p + Vector3(0, 0.2, 0)))
		var g := _rng.randf_range(0.8, 1.15)
		col.append(Color(0.2 * g, 0.34 * g, 0.15 * g))


func _fill_cars(lc: Vector3, xf: Array[Transform3D], col: Array[Color]) -> void:
	var to_street := block_size * 0.5  # axe de la rue voisine
	var lane := street_width * 0.25
	var slab := block_size - street_width
	for i in cars_per_block:
		var along := _rng.randf_range(-1.0, 1.0) * slab * 0.5
		var side := 1.0 if _rng.randf() < 0.5 else -1.0
		var p := Vector3.ZERO
		var rot := 0.0
		if _rng.randf() < 0.5:  # rue orientée nord-sud
			p = Vector3(to_street + side * lane, 0.0, along)
			rot = 0.0 if side > 0.0 else PI
		else:                   # rue orientée est-ouest
			p = Vector3(along, 0.0, to_street + side * lane)
			rot = PI * 0.5 if side > 0.0 else -PI * 0.5
		xf.append(Transform3D(Basis(Vector3.UP, rot), lc + p))
		col.append(CAR_COLORS[_rng.randi() % CAR_COLORS.size()])


# --- Maillages (temporaires) -----------------------------------------------------

# Bâtiment de 1 × 1 × 1 m posé au sol, mis à l'échelle par instance.
func _building_mesh(lod: int) -> ArrayMesh:
	var parts := [[_box(Vector3(1, 1, 1)), Transform3D(Basis(), Vector3(0, 0.5, 0))]]
	if lod <= 1:
		parts.append([_box(Vector3(1.03, 0.03, 1.03)), Transform3D(Basis(), Vector3(0, 1.0, 0))])  # acrotère
	if lod == 0:
		parts.append([_box(Vector3(1.02, 0.05, 1.02)), Transform3D(Basis(), Vector3(0, 0.025, 0))])  # socle
		parts.append([_box(Vector3(0.28, 0.05, 0.22)), Transform3D(Basis(), Vector3(0.18, 1.04, -0.12))])  # local technique
		parts.append([_box(Vector3(0.12, 0.04, 0.12)), Transform3D(Basis(), Vector3(-0.25, 1.035, 0.2))])
	return _merge(parts)


func _tree_mesh() -> ArrayMesh:
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.15
	trunk.bottom_radius = 0.22
	trunk.height = 2.6
	trunk.radial_segments = 6
	trunk.rings = 1
	var crown := SphereMesh.new()
	crown.radius = 2.2
	crown.height = 4.0
	crown.radial_segments = 8
	crown.rings = 5
	return _merge([
		[trunk, Transform3D(Basis(), Vector3(0, 1.3, 0))],
		[crown, Transform3D(Basis(), Vector3(0, 4.3, 0))],
	])


func _car_mesh() -> ArrayMesh:
	return _merge([
		[_box(Vector3(1.8, 0.7, 4.3)), Transform3D(Basis(), Vector3(0, 0.55, 0))],
		[_box(Vector3(1.6, 0.55, 2.2)), Transform3D(Basis(), Vector3(0, 1.15, -0.2))],
	])


func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


func _merge(parts: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in parts:
		st.append_from(p[0], 0, p[1])
	return st.commit()


func _make_mmi(mesh: Mesh, mat: Material, xf: Array[Transform3D], col: Array[Color],
		vr_begin: float, vr_end: float, shadows: bool, node_name: String, cus: Array[Color] = []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not col.is_empty()  # à régler AVANT instance_count
	mm.use_custom_data = cus.size() >= xf.size() and not cus.is_empty()   # dégâts (x) et suie (y)
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		if mm.use_colors:
			mm.set_instance_color(i, col[i])
		if mm.use_custom_data:
			mm.set_instance_custom_data(i, cus[i])

	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	if mat:
		mmi.material_override = mat  # sinon : matériaux propres à chaque partie du maillage
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if vr_begin > 0.0 or vr_end > 0.0:
		mmi.visibility_range_begin = vr_begin
		mmi.visibility_range_end = vr_end
		mmi.visibility_range_begin_margin = 10.0 if vr_begin > 0.0 else 0.0
		mmi.visibility_range_end_margin = 10.0 if vr_end > 0.0 else 0.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		mmi.add_to_group("lod_scaled")  # distances ajustées par Quality
	return mmi


# --- Caméra et benchmark ---------------------------------------------------------

# Descente en spirale depuis le ciel jusqu'à hauteur d'yeux dans la rue centrale (x = 0).
func _build_camera_path() -> Path3D:
	var e := grid_blocks * block_size * 0.5
	var pts: Array[Vector3] = [
		Vector3(-e * 1.2, 420.0, e * 1.2),
		Vector3(-e * 0.6, 260.0, e * 0.7),
		Vector3(-60.0, 160.0, e * 0.4),
		Vector3(0.0, 95.0, e * 0.3),
		Vector3(0.0, 30.0, e * 0.18),
		Vector3(0.0, 3.0, e * 0.07),
		Vector3(0.0, 1.8, -e * 0.02),
	]
	var curve := Curve3D.new()
	for i in pts.size():
		var prev := pts[maxi(i - 1, 0)]
		var next := pts[mini(i + 1, pts.size() - 1)]
		var tangent := (next - prev) * 0.2
		if i >= pts.size() - 2:
			tangent.y = 0.0  # arrivée à plat : la caméra ne plonge pas sous le sol
		curve.add_point(pts[i], -tangent, tangent)
	var path := Path3D.new()
	path.name = "TrajetCamera"
	path.curve = curve
	add_child(path)
	return path


func _add_benchmark(path: Path3D) -> void:
	var cam := Camera3D.new()
	cam.name = "CameraBenchmark"
	cam.fov = 60.0
	cam.near = 0.1
	cam.far = 3000.0
	add_child(cam)

	var runner = RunnerScript.new()
	runner.name = "BenchmarkRunner"
	runner.path = path
	runner.camera = cam
	runner.mode = benchmark_mode
	runner.pass_duration_s = pass_duration_s
	runner.endurance_minutes = endurance_minutes
	runner.autostart = false  # démarré après le préchargement des shaders
	add_child(runner)
	_prewarm_and_start(runner)
