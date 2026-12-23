## Kit de construction procédural (P-05) : modules de façade, voitures et arbres.
##
## Inspiré des deux modèles fournis (immeuble résidentiel européen et citadine) :
## mêmes proportions, mêmes pièces (encadrements anthracite, vitrage bleu-gris,
## balcons béton + garde-corps métal + jardinières, hall d'entrée bois et verre,
## rez-de-chaussée commerciaux, groupes de ventilation en toiture) et mêmes familles
## de matériaux PBR, mais en versions LÉGÈRES, instanciables par dizaines de milliers.
##
## Toutes les pièces sont orientées « façade vers +Z », en mètres, Y vers le haut,
## comme les modèles d'origine.
extends RefCounted

# Grille des fenêtres : identique au shader de façade (travée de 3 m, étage de 3 m),
# pour que le passage entre modules 3D (de près) et façade peinte (de loin) soit invisible.
const BAY := 3.0
const WIN_X0 := 0.656
const WIN_X1 := 2.344
const WIN_Y0 := 0.656
const WIN_Y1 := 2.531

const GLASS_SHADER := """
shader_type spatial;
render_mode cull_disabled;

uniform vec3 tint : source_color = vec3(0.08, 0.16, 0.21);
uniform float night = 0.0;
uniform vec3 light_col : source_color = vec3(1.0, 0.8, 0.55);
uniform float power = 3.0;
// Faux intérieur (« interior mapping ») : une pièce en perspective derrière la vitre.
uniform bool interior = false;
uniform vec2 room_center = vec2(0.0, 0.0);
uniform vec2 room_half = vec2(0.77, 0.87);
uniform float room_depth = 3.0;
// Serres : une vitre cassée est un carreau entier (pane_size, en mètres), pas un bruit de petits éclats.
uniform bool panes = false;
uniform vec2 pane_size = vec2(2.0, 1.6);
varying float dmg;
varying float lit;
varying vec3 obj_pos;
varying vec3 cam_obj;
varying float rnd;
varying float broken;   // vitre cassée (dégâts du bâtiment, INSTANCE_CUSTOM.y)
varying float soot;     // suie d'incendie (INSTANCE_CUSTOM.z)

void vertex() {
	lit = INSTANCE_CUSTOM.x;  // 1 = pièce éclairée la nuit
	soot = INSTANCE_CUSTOM.z;
	obj_pos = VERTEX;
	cam_obj = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec3 o = MODEL_MATRIX[3].xyz;
	rnd = fract(sin(dot(o.xz + o.y, vec2(12.9898, 78.233))) * 43758.5453);
	float d = clamp((INSTANCE_CUSTOM.y - 0.12) / 0.88, 0.0, 1.0);
	dmg = d;
	broken = panes ? 0.0 : step(fract(rnd * 31.7), d * 0.85);
	lit *= (1.0 - broken) * (1.0 - soot);
}

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	if (interior) {
		vec3 dir = normalize(obj_pos - cam_obj);
		vec3 inside = vec3(0.05);
		if (dir.z < -0.001) {
			vec2 p = obj_pos.xy - room_center;
			float tz = room_depth / -dir.z;
			float tx = ((dir.x > 0.0 ? room_half.x : -room_half.x) - p.x) / (abs(dir.x) > 1e-4 ? dir.x : 1e-4);
			float ty = ((dir.y > 0.0 ? room_half.y : -room_half.y) - p.y) / (abs(dir.y) > 1e-4 ? dir.y : 1e-4);
			float tt = min(tz, min(tx, ty));
			vec3 hit = vec3(p, 0.0) + dir * tt;
			float depth = clamp(-hit.z / room_depth, 0.0, 1.0);
			vec3 wallc = mix(vec3(0.62, 0.56, 0.48), vec3(0.5, 0.55, 0.6), rnd);
			vec3 c = wallc;
			if (tt == tz) {
				c = wallc * 0.85;
				// Meuble ou cadre sur le mur du fond.
				if (abs(hit.x - (rnd - 0.5) * room_half.x) < room_half.x * 0.35 && hit.y < -room_half.y * 0.2) {
					c = mix(vec3(0.25, 0.18, 0.12), vec3(0.2, 0.22, 0.26), fract(rnd * 7.0));
				}
			} else if (tt == ty) {
				c = dir.y < 0.0 ? vec3(0.36, 0.27, 0.18) : vec3(0.82, 0.8, 0.76);
			}
			c *= mix(1.0, 0.5, depth);
			// Rideaux sur une partie des fenêtres.
			if (fract(rnd * 13.0) > 0.6 && p.y > room_half.y * (0.1 - fract(rnd * 3.0) * 0.6)) {
				c = mix(vec3(0.85, 0.82, 0.74), vec3(0.6, 0.5, 0.42), fract(rnd * 5.0));
			}
			inside = c;
		}
		float on = lit * night;
		vec3 room = mix(inside * 0.35, inside * light_col * 1.4, on);
		ALBEDO = mix(room, tint, 0.2 + 0.65 * fres);
		ROUGHNESS = 0.08;
		METALLIC = mix(0.05, 0.4, fres);
		EMISSION = inside * light_col * on * power * 0.5;
	} else {
		ALBEDO = tint;
		ROUGHNESS = 0.12;
		METALLIC = 0.35;
		EMISSION = light_col * lit * night * power;
	}
	// Serre : carreaux cassés tirés au hasard, d'autant plus nombreux que le bâtiment est abîmé.
	if (panes && dmg > 0.0) {
		vec2 cell = floor(vec2(obj_pos.x + obj_pos.z, obj_pos.y) / pane_size);
		float h = fract(sin(dot(cell, vec2(12.9898, 78.233)) + rnd * 17.0) * 43758.5453);
		if (h < dmg * 0.6) {
			ALBEDO = vec3(0.045, 0.05, 0.045);
			ROUGHNESS = 0.9;
			METALLIC = 0.0;
			EMISSION = vec3(0.0);
		}
	}
	// Vitre cassée : trou sombre et quelques éclats sur les bords ; suie : verre noirci.
	if (broken > 0.5) {
		vec2 q = obj_pos.xy * 6.0;
		float keep = step(0.72, fract(sin(dot(floor(q + vec2(q.y * 0.6, 0.0)), vec2(27.1, 61.7)) + rnd * 9.0) * 43758.5453));
		ALBEDO = mix(vec3(0.012, 0.011, 0.01), tint * 1.4, keep);
		ROUGHNESS = mix(0.95, 0.1, keep);
		METALLIC = 0.0;
		EMISSION = vec3(0.0);
	}
	ALBEDO = mix(ALBEDO, vec3(0.02), soot * 0.85);
}
"""

## Halo de lampadaire au sol : disque additif, sans éclairage réel (quasi gratuit).
const POOL_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform float night = 0.0;
uniform vec3 col : source_color = vec3(1.0, 0.72, 0.42);

void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	float a = pow(clamp(1.0 - d, 0.0, 1.0), 2.2);
	ALBEDO = col * a * night * 0.45;
}
"""

## Bardage métallique ondulé (bâtiments industriels) : nervures verticales procédurales.
const IND_SHADER := """
shader_type spatial;
render_mode cull_disabled;

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(wn);
	float along = n.x > n.z ? wp.z : wp.x;
	float rib = 0.86 + 0.14 * smoothstep(0.3, 0.7, abs(fract(along / 0.6) - 0.5) * 2.0);
	vec3 col = COLOR.rgb * rib;
	float metal = 0.45;
	if (n.y > 0.5) {  // toiture
		col = vec3(0.33, 0.34, 0.35);
		metal = 0.15;
	}
	ALBEDO = col;
	ROUGHNESS = 0.55;
	METALLIC = metal;
}
"""

## Champs cultivés : sillons procéduraux, couleur de culture par parcelle.
const CROP_SHADER := """
shader_type spatial;

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float row = abs(fract(wp.x / 1.2) - 0.5) * 2.0;
	float m = smoothstep(0.35, 0.65, row);
	ALBEDO = mix(COLOR.rgb, vec3(0.30, 0.22, 0.14), m * 0.55);
	ROUGHNESS = 0.95;
}
"""

const LEAVES_SHADER := """
shader_type spatial;
render_mode cull_disabled;

varying float crown;
varying vec3 leaf_wp;

void vertex() {
	// Légère oscillation au vent, plus forte en haut du feuillage.
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	leaf_wp = wp;
	crown = clamp((VERTEX.y - 3.0) / 3.5, 0.0, 1.0);   // 0 = bas du houppier, 1 = sommet
	float s = sin(TIME * 1.3 + wp.x * 0.15 + wp.z * 0.11) * 0.03 * max(VERTEX.y - 2.5, 0.0);
	VERTEX.x += s;
	VERTEX.z += s * 0.6;
}

float lhash(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 45.164))) * 43758.5453); }

void fragment() {
	// Teinte propre à chaque arbre, ombrée en bas du houppier (occlusion), plus claire et
	// plus jaune au sommet, mouchetée feuille à feuille.
	float speck = lhash(floor(leaf_wp * 6.0));
	vec3 c = COLOR.rgb * mix(0.55, 1.15, crown) * (0.85 + 0.3 * speck);
	c = mix(c, c * vec3(1.15, 1.1, 0.7), crown * 0.35);
	ALBEDO = c;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
	BACKLIGHT = c * 0.4;   // lumière qui traverse les feuilles à contre-jour
}
"""

const CAR_SHADER := """
shader_type spatial;
render_mode cull_disabled;

// Lissage : entre deux calculs de simulation, le véhicule avance selon sa vitesse.
uniform float sim_dt = 0.0;
uniform float max_dt = 0.12;
uniform vec3 albedo : source_color = vec3(0.5);
uniform bool use_instance_color = false;
uniform float roughness = 0.5;
uniform float metallic = 0.0;
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_day = 0.0;
uniform float night = 0.0;
uniform float brake_boost = 0.0;   // feux stop : s'allument quand le véhicule ralentit
uniform float flash = 0.0;         // gyrophare : clignote (phase 3b)
uniform float flash_phase = 0.0;
varying float spd;

void vertex() {
	spd = INSTANCE_CUSTOM.x;
	// Maillage combiné voiture / camion / bus : chaque modèle est rangé 100 m plus haut que
	// le précédent ; INSTANCE_CUSTOM.y choisit le modèle, les autres sont écrasés en un point.
	float tag = floor((VERTEX.y + 50.0) / 100.0);
	if (abs(tag - INSTANCE_CUSTOM.y) > 0.5) {
		VERTEX = vec3(0.0);
	} else {
		VERTEX.y -= tag * 100.0;
	}
	VERTEX.z += INSTANCE_CUSTOM.x * clamp(sim_dt, 0.0, max_dt);
}

void fragment() {
	ALBEDO = use_instance_color ? COLOR.rgb : albedo;
	ROUGHNESS = roughness;
	METALLIC = metallic;
	if (use_instance_color) {
		CLEARCOAT = 1.0;          // vernis de carrosserie
		CLEARCOAT_ROUGHNESS = 0.08;
	}
	float brake = brake_boost * (1.0 - smoothstep(0.4, 2.0, spd));
	EMISSION = emission_color * (mix(emission_day, 1.0, night) + brake) * 2.0;
	EMISSION *= mix(1.0, step(0.0, sin(TIME * 13.0 + flash_phase)), flash);
}
"""


## Ombre de contact sous les véhicules (ils ne projettent pas d'ombre, trop coûteux) :
## tache sombre aux bords doux, même tri voiture / camion / bus que CAR_SHADER.
const CAR_SHADOW_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float sim_dt = 0.0;
uniform float max_dt = 0.12;
uniform float night = 0.0;

void vertex() {
	float tag = floor((VERTEX.y + 50.0) / 100.0);
	if (abs(tag - INSTANCE_CUSTOM.y) > 0.5) {
		VERTEX = vec3(0.0);
	} else {
		VERTEX.y -= tag * 100.0;
	}
	VERTEX.z += INSTANCE_CUSTOM.x * clamp(sim_dt, 0.0, max_dt);
}

void fragment() {
	vec2 q = abs(UV * 2.0 - 1.0);
	float d = max(q.x, q.y * 0.9);
	ALBEDO = vec3(0.0);
	ALPHA = 0.55 * (1.0 - smoothstep(0.55, 1.0, d)) * mix(1.0, 0.5, night);
}
"""


# --- Matériaux --------------------------------------------------------------------

static func _std(col: Color, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Matériaux des bâtiments (couleurs reprises du modèle d'immeuble).
static func make_building_materials() -> Dictionary:
	var glass_shader := Shader.new()
	glass_shader.code = GLASS_SHADER
	var glass := ShaderMaterial.new()
	glass.shader = glass_shader
	glass.set_shader_parameter("interior", true)
	var shop_glass := ShaderMaterial.new()
	shop_glass.shader = glass_shader
	shop_glass.set_shader_parameter("interior", true)
	shop_glass.set_shader_parameter("room_center", Vector2(0.0, 1.45))
	shop_glass.set_shader_parameter("room_half", Vector2(1.35, 1.1))
	shop_glass.set_shader_parameter("room_depth", 4.5)
	shop_glass.set_shader_parameter("tint", Color(0.043, 0.078, 0.094))
	shop_glass.set_shader_parameter("light_col", Color(1.0, 0.9, 0.75))
	shop_glass.set_shader_parameter("power", 0.8)  # vitrines moins éblouissantes (DA-02)
	var lamp_head := ShaderMaterial.new()
	lamp_head.shader = glass_shader
	lamp_head.set_shader_parameter("tint", Color(0.75, 0.75, 0.72))
	lamp_head.set_shader_parameter("light_col", Color(1.0, 0.78, 0.5))
	lamp_head.set_shader_parameter("power", 5.0)
	var greenhouse := ShaderMaterial.new()
	greenhouse.shader = glass_shader
	greenhouse.set_shader_parameter("tint", Color(0.55, 0.7, 0.66))
	greenhouse.set_shader_parameter("power", 0.0)
	greenhouse.set_shader_parameter("panes", true)
	var pool_shader := Shader.new()
	pool_shader.code = POOL_SHADER
	var pool := ShaderMaterial.new()
	pool.shader = pool_shader
	return {
		"frame": _std(Color(0.075, 0.082, 0.086), 0.42, 0.55),      # Window_Frames_Anthracite
		"glass": glass,                                               # Window_Glass_BlueGrey
		"shop_glass": shop_glass,                                     # Entrance_Glass
		"concrete": _std(Color(0.627, 0.62, 0.576), 0.88),           # Balcony_Concrete
		"rail": _std(Color(0.157, 0.176, 0.188), 0.38, 0.78),        # Balcony_Railing_Metal
		"green": _std(Color(0.118, 0.247, 0.118), 0.95),             # Planter_Greenery
		"wood": _std(Color(0.239, 0.118, 0.055), 0.58),              # Entrance_Wood
		"awning": _std(Color(0.2, 0.21, 0.22), 0.9),
		"hvac": _std(Color(0.318, 0.349, 0.357), 0.45, 0.75),        # Mailbox_Metal
		"foundation": _std(Color(0.278, 0.298, 0.31), 0.9),          # Foundation_Concrete
		"lamp_head": lamp_head,
		"pool": pool,
		"ind_wall": _shader_mat(IND_SHADER),
		"crop": _shader_mat(CROP_SHADER),
		"barn_wood": _std(Color(0.55, 0.13, 0.09), 0.8),
		"roof_dark": _std(Color(0.25, 0.25, 0.27), 0.7),
		"silo_metal": _std(Color(0.72, 0.74, 0.76), 0.35, 0.7),
		"door_metal": _std(Color(0.55, 0.57, 0.58), 0.5, 0.5),
		"brick": _std(Color(0.5, 0.22, 0.15), 0.9),
		"greenhouse": greenhouse,
		"sign_red": _std(Color(0.85, 0.08, 0.08), 0.5),
		"sign_blue": _std(Color(0.12, 0.3, 0.85), 0.5),
		"sign_white": _std(Color(0.95, 0.95, 0.93), 0.6),
		"grass": _std(Color(0.3, 0.5, 0.22), 0.95),
		"path": _std(Color(0.72, 0.66, 0.55), 0.9),
		"roof_tile": _std(Color(0.55, 0.24, 0.16), 0.85),
		"roof_slate": _std(Color(0.2, 0.22, 0.25), 0.6, 0.1),
		"stone": _std(Color(0.74, 0.7, 0.62), 0.9),
		"paving": _std(Color(0.62, 0.6, 0.57), 0.85),
		"water": _std(Color(0.08, 0.22, 0.3), 0.05, 0.4),
		"barrier": _std(Color(0.7, 0.7, 0.68), 0.85),
		"seat": _std(Color(0.58, 0.6, 0.62), 0.6),
		"pitch": _std(Color(0.2, 0.45, 0.17), 0.9),
		"crane": _std(Color(0.95, 0.75, 0.1), 0.5, 0.3),
		"tent": _std(Color(0.25, 0.4, 0.3), 0.8),
		"tarp": _std(Color(0.2, 0.3, 0.55), 0.7),
		"cardboard": _std(Color(0.55, 0.42, 0.28), 0.95),
		"scaffold": _std(Color(0.55, 0.57, 0.6), 0.5, 0.6),
		"scaffold_net": _net_mat(),
		"flame": _flame_mat(),
		"smoke": _smoke_mat(),
	}


## Matériaux des voitures (couleurs reprises de la citadine). La carrosserie prend
## la couleur propre à chaque véhicule.
static func _shader_mat(code: String) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


static func make_car_materials() -> Dictionary:
	var shader := Shader.new()
	shader.code = CAR_SHADER
	return {
		"paint": _car_mat(shader, Color(0.024, 0.118, 0.337), 0.27, 0.72, true, Color.BLACK, 0.0),   # Paint_Metallic
		"glass": _car_mat(shader, Color(0.055, 0.118, 0.157), 0.18, 0.25, false, Color.BLACK, 0.0),  # Glass_Tinted
		"trim": _car_mat(shader, Color(0.024, 0.027, 0.031), 0.65, 0.1, false, Color.BLACK, 0.0),    # Trim_Black
		"rubber": _car_mat(shader, Color(0.016, 0.02, 0.02), 0.92, 0.0, false, Color.BLACK, 0.0),    # Rubber
		"alloy": _car_mat(shader, Color(0.549, 0.588, 0.627), 0.28, 0.82, false, Color.BLACK, 0.0),  # Alloy_Satin
		"lamp": _car_mat(shader, Color(0.776, 0.878, 1.0), 0.14, 0.35, false, Color(1.0, 0.95, 0.85), 0.0),
		"tail": _brake(_car_mat(shader, Color(0.62, 0.016, 0.024), 0.22, 0.25, false, Color(1.0, 0.05, 0.05), 0.15)),
		"box": _car_mat(shader, Color(0.86, 0.86, 0.84), 0.6, 0.0, false, Color.BLACK, 0.0),
		"siren_b": _flash(_car_mat(shader, Color(0.1, 0.25, 1.0), 0.2, 0.0, false, Color(0.15, 0.35, 1.0), 1.0), 0.0),
		"siren_r": _flash(_car_mat(shader, Color(1.0, 0.1, 0.1), 0.2, 0.0, false, Color(1.0, 0.12, 0.1), 1.0), PI),
		"sign": _car_mat(shader, Color(1.0, 0.85, 0.3), 0.4, 0.0, false, Color(1.0, 0.8, 0.3), 0.3),
		"red": _car_mat(shader, Color(0.85, 0.1, 0.08), 0.4, 0.1, false, Color.BLACK, 0.0),
		"skin": _car_mat(shader, Color(0.18, 0.2, 0.25), 0.8, 0.0, false, Color.BLACK, 0.0),
		"shadow": _shader_mat(CAR_SHADOW_SHADER),
	}


static func _flash(m: ShaderMaterial, phase: float) -> ShaderMaterial:
	m.set_shader_parameter("flash", 1.0)
	m.set_shader_parameter("flash_phase", phase)
	return m


static func _brake(m: ShaderMaterial) -> ShaderMaterial:
	m.set_shader_parameter("brake_boost", 1.5)
	return m


static func _car_mat(shader: Shader, albedo: Color, rough: float, metal: float, inst: bool,
		emis: Color, emis_day: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("albedo", albedo)
	m.set_shader_parameter("roughness", rough)
	m.set_shader_parameter("metallic", metal)
	m.set_shader_parameter("use_instance_color", inst)
	m.set_shader_parameter("emission_color", emis)
	m.set_shader_parameter("emission_day", emis_day)
	return m


static func make_tree_materials() -> Dictionary:
	var shader := Shader.new()
	shader.code = LEAVES_SHADER
	var leaves := ShaderMaterial.new()
	leaves.shader = shader
	return {
		"bark": _std(Color(0.22, 0.16, 0.11), 0.95),
		"leaves": leaves,
	}


# --- Outils de géométrie ------------------------------------------------------------

static func _st(surfs: Dictionary, mat: Material) -> SurfaceTool:
	if not surfs.has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		surfs[mat] = st
	return surfs[mat]


static func _commit(surfs: Dictionary) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for mat in surfs.keys():
		var st: SurfaceTool = surfs[mat]
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
	return mesh


## Quadrilatère avec sa normale extérieure n. Godot considère comme « face avant »
## les triangles dont les sommets tournent dans le sens horaire vu de l'extérieur :
## l'ordre est corrigé automatiquement, sinon la face serait éclairée par l'intérieur.
static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	var verts := [a, b, c, a, c, d]
	if (b - a).cross(c - a).dot(n) > 0.0:
		verts = [a, c, b, a, d, c]
	for v in verts:
		st.set_normal(n)
		st.add_vertex(v)


## Pavé aligné sur les axes. skip_back = pas de face arrière (pièce plaquée contre un mur).
static func _box(st: SurfaceTool, c: Vector3, s: Vector3, skip_back: bool = false) -> void:
	var h := s * 0.5
	var x0 := c.x - h.x
	var x1 := c.x + h.x
	var y0 := c.y - h.y
	var y1 := c.y + h.y
	var z0 := c.z - h.z
	var z1 := c.z + h.z
	_quad(st, Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Vector3.BACK)     # +Z
	if not skip_back:
		_quad(st, Vector3(x1, y0, z0), Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3.FORWARD)  # -Z
	_quad(st, Vector3(x1, y0, z1), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3.RIGHT)    # +X
	_quad(st, Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), Vector3.LEFT)     # -X
	_quad(st, Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(x0, y1, z0), Vector3.UP)       # +Y
	_quad(st, Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), Vector3.DOWN)     # -Y


## Barre fine de section carrée entre deux points (diagonales).
static func _bar(st: SurfaceTool, a: Vector3, b: Vector3, r: float) -> void:
	_hexa(st, [a + Vector3(-r, -r, 0), a + Vector3(r, -r, 0), a + Vector3(r, r, 0), a + Vector3(-r, r, 0),
		b + Vector3(-r, -r, 0), b + Vector3(r, -r, 0), b + Vector3(r, r, 0), b + Vector3(-r, r, 0)])


## Hexaèdre à 8 sommets libres : 0-3 en bas (−x−z, +x−z, +x+z, −x+z), 4-7 en haut.
## Sert aux formes inclinées (pare-brise, capot, hayon).
static func _hexa(st: SurfaceTool, p: Array) -> void:
	var ctr := Vector3.ZERO
	for v in p:
		ctr += v
	ctr /= 8.0
	for f in [[0, 1, 2, 3], [4, 5, 6, 7], [3, 2, 6, 7], [0, 1, 5, 4], [0, 3, 7, 4], [1, 2, 6, 5]]:
		var a: Vector3 = p[f[0]]
		var b: Vector3 = p[f[1]]
		var c: Vector3 = p[f[2]]
		var d: Vector3 = p[f[3]]
		var n := (b - a).cross(c - a)
		if n.length_squared() < 1e-10:
			n = (c - a).cross(d - a)
		n = n.normalized()
		if n.dot((a + b + c + d) * 0.25 - ctr) < 0.0:
			n = -n
		_quad(st, a, b, c, d, n)


## Hexaèdre symétrique gauche/droite, décrit par 2 sections : bas (y0, z arrière/avant,
## demi-largeur) et haut.
static func _sym_hexa(st: SurfaceTool, y0: float, zb0: float, zf0: float, w0: float,
		y1: float, zb1: float, zf1: float, w1: float) -> void:
	_hexa(st, [
		Vector3(-w0, y0, zb0), Vector3(w0, y0, zb0), Vector3(w0, y0, zf0), Vector3(-w0, y0, zf0),
		Vector3(-w1, y1, zb1), Vector3(w1, y1, zb1), Vector3(w1, y1, zf1), Vector3(-w1, y1, zf1)])


static func _append(st: SurfaceTool, mesh: Mesh, xf: Transform3D) -> void:
	_add_mesh(st, mesh, xf)


# --- Modules de façade --------------------------------------------------------------

## Fenêtre : encadrement anthracite, meneau, vitrage, appui béton.
## Origine = centre de la fenêtre, sur le plan du mur.
static func window_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	var fw := WIN_X1 - WIN_X0
	var fh := WIN_Y1 - WIN_Y0
	var t := 0.07
	var fr := _st(surfs, m.frame)
	_box(fr, Vector3(0, fh * 0.5 - t * 0.5, 0.04), Vector3(fw, t, 0.08), true)
	_box(fr, Vector3(0, -fh * 0.5 + t * 0.5, 0.04), Vector3(fw, t, 0.08), true)
	_box(fr, Vector3(-fw * 0.5 + t * 0.5, 0, 0.04), Vector3(t, fh - 2.0 * t, 0.08), true)
	_box(fr, Vector3(fw * 0.5 - t * 0.5, 0, 0.04), Vector3(t, fh - 2.0 * t, 0.08), true)
	_box(fr, Vector3(0, 0, 0.03), Vector3(0.05, fh - 2.0 * t, 0.06), true)
	_box(_st(surfs, m.glass), Vector3(0, 0, 0.015), Vector3(fw - 2.0 * t, fh - 2.0 * t, 0.01), true)
	_box(_st(surfs, m.concrete), Vector3(0, -fh * 0.5 - 0.03, 0.08), Vector3(fw + 0.14, 0.06, 0.16), true)
	return _commit(surfs)


## Balcon : dalle béton, garde-corps métal à barreaux, jardinière végétalisée.
## Origine = niveau du plancher, centre de la travée, sur le plan du mur.
static func balcony_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	var w := 2.6
	var depth := 1.25
	_box(_st(surfs, m.concrete), Vector3(0, 0.08, depth * 0.5), Vector3(w, 0.16, depth), true)
	var r := _st(surfs, m.rail)
	_box(r, Vector3(0, 1.05, depth - 0.03), Vector3(w, 0.05, 0.05))
	_box(r, Vector3(0, 0.32, depth - 0.03), Vector3(w, 0.04, 0.04))
	for i in 7:
		var x := -w * 0.5 + 0.1 + i * (w - 0.2) / 6.0
		_box(r, Vector3(x, 0.68, depth - 0.03), Vector3(0.03, 0.72, 0.03))
	for sx in [-1.0, 1.0]:
		_box(r, Vector3(sx * (w * 0.5 - 0.025), 1.05, depth * 0.5), Vector3(0.05, 0.05, depth))
		_box(r, Vector3(sx * (w * 0.5 - 0.025), 0.6, depth - 0.03), Vector3(0.05, 0.9, 0.05))
	_box(_st(surfs, m.concrete), Vector3(0.8, 0.31, depth - 0.3), Vector3(0.7, 0.3, 0.38))
	_box(_st(surfs, m.green), Vector3(0.8, 0.55, depth - 0.3), Vector3(0.62, 0.22, 0.32))
	return _commit(surfs)


## Vitrine de rez-de-chaussée : grand vitrage, cadre, soubassement, auvent.
## Origine = niveau du trottoir, centre de la travée, sur le plan du mur.
static func shopfront_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	_box(_st(surfs, m.shop_glass), Vector3(0, 1.45, 0.02), Vector3(2.7, 2.2, 0.02), true)
	var fr := _st(surfs, m.frame)
	_box(fr, Vector3(0, 2.62, 0.06), Vector3(2.9, 0.14, 0.12), true)
	_box(fr, Vector3(-1.4, 1.3, 0.06), Vector3(0.1, 2.6, 0.12), true)
	_box(fr, Vector3(1.4, 1.3, 0.06), Vector3(0.1, 2.6, 0.12), true)
	_box(fr, Vector3(0, 0.18, 0.05), Vector3(2.8, 0.36, 0.1), true)
	_hexa(_st(surfs, m.awning), [  # auvent incliné
		Vector3(-1.45, 2.92, 0.0), Vector3(1.45, 2.92, 0.0), Vector3(1.45, 2.68, 1.0), Vector3(-1.45, 2.68, 1.0),
		Vector3(-1.45, 2.97, 0.0), Vector3(1.45, 2.97, 0.0), Vector3(1.45, 2.73, 1.0), Vector3(-1.45, 2.73, 1.0)])
	return _commit(surfs)


## Hall d'entrée : porte bois, vitrages latéraux, marquise béton éclairée, marche.
static func lobby_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	_box(_st(surfs, m.wood), Vector3(0, 1.2, 0.03), Vector3(1.1, 2.2, 0.06), true)
	var g := _st(surfs, m.shop_glass)
	_box(g, Vector3(-0.95, 1.2, 0.02), Vector3(0.7, 2.2, 0.02), true)
	_box(g, Vector3(0.95, 1.2, 0.02), Vector3(0.7, 2.2, 0.02), true)
	_box(g, Vector3(0, 2.69, 0.7), Vector3(0.5, 0.03, 0.5))  # plafonnier (s'allume la nuit)
	var fr := _st(surfs, m.frame)
	_box(fr, Vector3(0, 2.38, 0.07), Vector3(2.8, 0.12, 0.14), true)
	_box(fr, Vector3(-1.36, 1.2, 0.07), Vector3(0.08, 2.4, 0.14), true)
	_box(fr, Vector3(1.36, 1.2, 0.07), Vector3(0.08, 2.4, 0.14), true)
	var c := _st(surfs, m.concrete)
	_box(c, Vector3(0, 2.78, 0.65), Vector3(3.0, 0.14, 1.3), true)
	_box(c, Vector3(0, 0.08, 0.45), Vector3(2.4, 0.16, 0.6), true)
	return _commit(surfs)


## Groupe de ventilation en toiture. Origine = surface du toit.
static func hvac_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	_box(_st(surfs, m.hvac), Vector3(0, 0.45, 0), Vector3(1.4, 0.9, 1.0))
	_box(_st(surfs, m.frame), Vector3(0, 0.5, 0.51), Vector3(1.0, 0.6, 0.02), true)
	_box(_st(surfs, m.foundation), Vector3(0, 0.03, 0), Vector3(1.6, 0.06, 1.2))
	return _commit(surfs)


## Lampadaire : mât, crosse, tête lumineuse (allumée la nuit). Crosse vers +Z (la rue).
static func lamp_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	var fr := _st(surfs, m.frame)
	var pole := CylinderMesh.new()
	pole.top_radius = 0.06
	pole.bottom_radius = 0.09
	pole.height = 6.0
	pole.radial_segments = 6
	pole.rings = 1
	_add_mesh(fr, pole, Transform3D(Basis(), Vector3(0, 3.0, 0)))
	_box(fr, Vector3(0, 5.95, 0.6), Vector3(0.08, 0.08, 1.2))
	_box(fr, Vector3(0, 5.95, 1.25), Vector3(0.34, 0.1, 0.5))
	_box(_st(surfs, m.lamp_head), Vector3(0, 5.88, 1.25), Vector3(0.28, 0.04, 0.42))
	return _commit(surfs)


## Halo lumineux au sol sous un lampadaire (10 × 10 m).
static func lamp_pool(m: Dictionary) -> ArrayMesh:
	var plane := PlaneMesh.new()
	plane.size = Vector2(10.0, 10.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_mesh(st, plane, Transform3D(Basis(), Vector3(0, 0.03, 0)))
	var mesh := st.commit()
	mesh.surface_set_material(0, m.pool)
	return mesh


# --- Industrie -----------------------------------------------------------------------

## Porte sectionnelle de quai (4 × 4,5 m). Origine = sol, plan du mur, vers +Z.
static func roller_door_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	_box(_st(surfs, m.door_metal), Vector3(0, 2.2, 0.03), Vector3(4.0, 4.4, 0.06), true)
	var fr := _st(surfs, m.frame)
	_box(fr, Vector3(0, 4.5, 0.08), Vector3(4.4, 0.2, 0.16), true)
	_box(fr, Vector3(-2.1, 2.25, 0.08), Vector3(0.2, 4.5, 0.16), true)
	_box(fr, Vector3(2.1, 2.25, 0.08), Vector3(0.2, 4.5, 0.16), true)
	for i in 6:
		_box(fr, Vector3(0, 0.6 + i * 0.65, 0.065), Vector3(3.9, 0.04, 0.02), true)
	_box(_st(surfs, m.concrete), Vector3(0, 0.1, 0.8), Vector3(4.4, 0.2, 1.6), true)  # quai
	return _commit(surfs)


## Bandeau vitré haut (1 m de long, étiré par la transformation de l'instance).
static func ribbon_window_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	_box(_st(surfs, m.glass), Vector3(0, 0, 0.02), Vector3(1.0, 0.9, 0.04), true)
	var fr := _st(surfs, m.frame)
	_box(fr, Vector3(0, 0.48, 0.05), Vector3(1.0, 0.06, 0.1), true)
	_box(fr, Vector3(0, -0.48, 0.05), Vector3(1.0, 0.06, 0.1), true)
	return _commit(surfs)


## Cheminée d'usine en brique. Origine = toit.
static func chimney_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	var c := CylinderMesh.new()
	c.top_radius = 0.55
	c.bottom_radius = 0.75
	c.height = 12.0
	c.radial_segments = 10
	c.rings = 1
	_add_mesh(_st(surfs, m.brick), c, Transform3D(Basis(), Vector3(0, 6.0, 0)))
	var ring := CylinderMesh.new()
	ring.top_radius = 0.68
	ring.bottom_radius = 0.68
	ring.height = 0.4
	ring.radial_segments = 10
	ring.rings = 1
	_add_mesh(_st(surfs, m.frame), ring, Transform3D(Basis(), Vector3(0, 11.8, 0)))
	return _commit(surfs)


## Cuve de process en toiture. Origine = toit.
static func tank_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	var c := CylinderMesh.new()
	c.top_radius = 1.6
	c.bottom_radius = 1.6
	c.height = 3.6
	c.radial_segments = 12
	c.rings = 1
	_add_mesh(_st(surfs, m.silo_metal), c, Transform3D(Basis(), Vector3(0, 1.8, 0)))
	_box(_st(surfs, m.frame), Vector3(0, 0.1, 0), Vector3(3.6, 0.2, 3.6))
	return _commit(surfs)


## Lanterneau (puits de lumière) en toiture.
static func skylight_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	_box(_st(surfs, m.glass), Vector3(0, 0.25, 0), Vector3(6.0, 0.5, 2.4))
	_box(_st(surfs, m.frame), Vector3(0, 0.05, 0), Vector3(6.3, 0.1, 2.7))
	return _commit(surfs)


# --- Agriculture ---------------------------------------------------------------------

## Grange rouge à toit à deux pans, grande porte côté +Z. Origine = sol, centre.
static func barn_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	_box(_st(surfs, m.barn_wood), Vector3(0, 2.25, 0), Vector3(8.0, 4.5, 10.0))
	_hexa(_st(surfs, m.roof_dark), [
		Vector3(-4.5, 4.5, -5.4), Vector3(4.5, 4.5, -5.4), Vector3(4.5, 4.5, 5.4), Vector3(-4.5, 4.5, 5.4),
		Vector3(-0.05, 7.4, -5.4), Vector3(0.05, 7.4, -5.4), Vector3(0.05, 7.4, 5.4), Vector3(-0.05, 7.4, 5.4)])
	_box(_st(surfs, m.wood), Vector3(0, 1.9, 5.04), Vector3(3.6, 3.8, 0.1), true)
	var fr := _st(surfs, m.concrete)
	_box(fr, Vector3(0, 1.9, 5.1), Vector3(0.12, 3.8, 0.04), true)  # montant blanc
	return _commit(surfs)


## Silo à grain. Origine = sol.
static func silo_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	var c := CylinderMesh.new()
	c.top_radius = 1.8
	c.bottom_radius = 1.8
	c.height = 10.0
	c.radial_segments = 12
	c.rings = 1
	var cone := CylinderMesh.new()
	cone.top_radius = 0.25
	cone.bottom_radius = 1.9
	cone.height = 1.6
	cone.radial_segments = 12
	cone.rings = 1
	var st := _st(surfs, m.silo_metal)
	_add_mesh(st, c, Transform3D(Basis(), Vector3(0, 5.0, 0)))
	_add_mesh(st, cone, Transform3D(Basis(), Vector3(0, 10.8, 0)))
	return _commit(surfs)


## Serre vitrée (petite exploitation sur une case). Origine = sol, centre.
static func greenhouse_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	var g := _st(surfs, m.greenhouse)
	_box(g, Vector3(0, 1.6, 0), Vector3(8.0, 3.2, 9.0))
	_hexa(g, [
		Vector3(-4.0, 3.2, -4.5), Vector3(4.0, 3.2, -4.5), Vector3(4.0, 3.2, 4.5), Vector3(-4.0, 3.2, 4.5),
		Vector3(-0.05, 4.6, -4.5), Vector3(0.05, 4.6, -4.5), Vector3(0.05, 4.6, 4.5), Vector3(-0.05, 4.6, 4.5)])
	var fr := _st(surfs, m.frame)
	for i in 5:
		_box(fr, Vector3(-4.0 + i * 2.0, 1.6, 4.52), Vector3(0.08, 3.2, 0.06), true)
		_box(fr, Vector3(-4.0 + i * 2.0, 1.6, -4.52), Vector3(0.08, 3.2, 0.06), true)
	return _commit(surfs)


## Parcelle cultivée (une case de 12 × 12 m).
static func field_mesh(m: Dictionary) -> ArrayMesh:
	var plane := PlaneMesh.new()
	plane.size = Vector2(11.6, 11.6)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_mesh(st, plane, Transform3D(Basis(), Vector3(0, 0.06, 0)))
	var mesh := st.commit()
	mesh.surface_set_material(0, m.crop)
	return mesh


# --- Services publics ---------------------------------------------------------------

## Château d'eau : cuve sur pieds. Origine = sol, centre.
static func water_tower_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	var legs := _st(surfs, m.frame)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(legs, Vector3(sx * 1.8, 6.0, sz * 1.8), Vector3(0.3, 12.0, 0.3))
	var tank := CylinderMesh.new()
	tank.top_radius = 3.2
	tank.bottom_radius = 3.2
	tank.height = 4.5
	tank.radial_segments = 14
	tank.rings = 1
	var roof := CylinderMesh.new()
	roof.top_radius = 0.3
	roof.bottom_radius = 3.4
	roof.height = 1.4
	roof.radial_segments = 14
	roof.rings = 1
	var st := _st(surfs, m.silo_metal)
	_add_mesh(st, tank, Transform3D(Basis(), Vector3(0, 14.2, 0)))
	_add_mesh(st, roof, Transform3D(Basis(), Vector3(0, 17.1, 0)))
	return _commit(surfs)


## Panneau de façade : croix rouge (santé). Origine = plan du mur.
static func cross_sign_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	_box(_st(surfs, m.sign_white), Vector3(0, 0, 0.04), Vector3(2.2, 2.2, 0.08), true)
	var r := _st(surfs, m.sign_red)
	_box(r, Vector3(0, 0, 0.1), Vector3(1.6, 0.5, 0.06), true)
	_box(r, Vector3(0, 0, 0.1), Vector3(0.5, 1.6, 0.06), true)
	return _commit(surfs)


## Bandeau de façade coloré (police en bleu, école en blanc…). Origine = plan du mur.
static func band_sign_module(m: Dictionary, mat_key: String) -> ArrayMesh:
	var surfs := {}
	_box(_st(surfs, m[mat_key]), Vector3(0, 0, 0.06), Vector3(1.0, 0.7, 0.12), true)
	return _commit(surfs)


## Parc : pelouse, allées en croix, bancs. Les arbres sont ajoutés à part. Origine = sol.
static func park_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	_box(_st(surfs, m.grass), Vector3(0, 0.1, 0), Vector3(11.6, 0.2, 11.6))
	var p := _st(surfs, m.path)
	_box(p, Vector3(0, 0.21, 0), Vector3(11.6, 0.02, 1.6))
	_box(p, Vector3(0, 0.21, 0), Vector3(1.6, 0.02, 11.6))
	var w := _st(surfs, m.wood)
	for o in [Vector3(2.5, 0, 1.4), Vector3(-2.5, 0, -1.4)]:
		_box(w, o + Vector3(0, 0.45, 0), Vector3(1.6, 0.08, 0.45))
		_box(w, o + Vector3(0, 0.7, 0.2), Vector3(1.6, 0.4, 0.06))
	return _commit(surfs)


# --- Voitures (proportions de la citadine : 3,9 × 1,74 × 1,5 m) ---------------------

static func car_lod0(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	var paint := _st(surfs, m.paint)
	# Caisse basse : capot légèrement plongeant, flancs rentrants vers le haut.
	_sym_hexa(paint, 0.42, -1.92, 1.92, 0.82, 0.9, -1.86, 1.72, 0.85)
	# Toit (bandeau de carrosserie au-dessus du vitrage).
	_sym_hexa(paint, 1.42, -1.47, -0.27, 0.66, 1.48, -1.42, -0.32, 0.62)
	# Vitrage : pare-brise incliné, hayon presque vertical.
	_sym_hexa(_st(surfs, m.glass), 0.9, -1.66, 0.55, 0.78, 1.42, -1.5, -0.27, 0.66)
	var trim := _st(surfs, m.trim)
	# Soubassement sombre entre les roues (la caisse ne descend plus jusqu'au sol).
	_box(trim, Vector3(0, 0.33, 0), Vector3(1.5, 0.18, 3.7))
	_box(trim, Vector3(0, 0.36, 1.93), Vector3(1.66, 0.26, 0.1))     # bouclier avant
	_box(trim, Vector3(0, 0.38, -1.93), Vector3(1.66, 0.28, 0.1))    # bouclier arrière
	for sx in [-1.0, 1.0]:
		_box(trim, Vector3(sx * 0.93, 1.0, 0.45), Vector3(0.12, 0.1, 0.18))   # rétroviseurs
		_box(trim, Vector3(sx * 0.81, 0.47, 0.0), Vector3(0.05, 0.1, 1.7))    # bas de caisse
	var lamp := _st(surfs, m.lamp)
	var tail := _st(surfs, m.tail)
	for sx in [-1.0, 1.0]:
		_box(lamp, Vector3(sx * 0.56, 0.74, 1.88), Vector3(0.36, 0.13, 0.08))
		_box(tail, Vector3(sx * 0.62, 0.82, -1.89), Vector3(0.26, 0.16, 0.06))
	# Roues : pneus + jantes alu.
	var tire := CylinderMesh.new()
	tire.top_radius = 0.31
	tire.bottom_radius = 0.31
	tire.height = 0.2
	tire.radial_segments = 12
	tire.rings = 1
	var hub := CylinderMesh.new()
	hub.top_radius = 0.2
	hub.bottom_radius = 0.2
	hub.height = 0.02
	hub.radial_segments = 10
	hub.rings = 1
	var side := Basis(Vector3(0, 0, 1), PI * 0.5)  # axe du cylindre → axe X
	for sx in [-1.0, 1.0]:
		for z in [1.24, -1.24]:
			_append(_st(surfs, m.rubber), tire, Transform3D(side, Vector3(sx * 0.74, 0.31, z)))
			_append(_st(surfs, m.alloy), hub, Transform3D(side, Vector3(sx * 0.85, 0.31, z)))
	return _commit(surfs)


static func car_lod1(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	_sym_hexa(_st(surfs, m.paint), 0.42, -1.92, 1.92, 0.82, 0.9, -1.86, 1.72, 0.85)
	_sym_hexa(_st(surfs, m.glass), 0.9, -1.66, 0.55, 0.78, 1.46, -1.48, -0.3, 0.64)
	var dark := _st(surfs, m.rubber)  # roues simplifiées
	for sx in [-1.0, 1.0]:
		for z in [1.24, -1.24]:
			_box(dark, Vector3(sx * 0.74, 0.31, z), Vector3(0.2, 0.62, 0.62))
	return _commit(surfs)


# --- Arbres -------------------------------------------------------------------------

## Boule de feuillage organique : icosphère déformée par un bruit.
static func _blob(st: SurfaceTool, center: Vector3, radius: float, subdiv: int, noise_seed: int) -> void:
	var t := (1.0 + sqrt(5.0)) * 0.5
	var verts: Array[Vector3] = [
		Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
		Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
		Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
	for i in verts.size():
		verts[i] = verts[i].normalized()
	var faces := [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4],
		[11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9],
		[4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
	for _s in subdiv:
		var cache := {}
		var nf := []
		for f in faces:
			var mid := []
			for e in [[f[0], f[1]], [f[1], f[2]], [f[2], f[0]]]:
				var key := "%d_%d" % [mini(e[0], e[1]), maxi(e[0], e[1])]
				if not cache.has(key):
					verts.append(((verts[e[0]] + verts[e[1]]) * 0.5).normalized())
					cache[key] = verts.size() - 1
				mid.append(cache[key])
			nf.append([f[0], mid[0], mid[2]])
			nf.append([f[1], mid[1], mid[0]])
			nf.append([f[2], mid[2], mid[1]])
			nf.append([mid[0], mid[1], mid[2]])
		faces = nf
	var noise := FastNoiseLite.new()
	noise.seed = noise_seed
	noise.frequency = 1.2
	for f in faces:
		var pts := []
		var nrm := []
		for idx in f:
			var dir: Vector3 = verts[idx]
			var r := radius * (1.0 + 0.28 * noise.get_noise_3dv(dir * 2.0))
			if dir.y < -0.2:
				r *= 0.8  # dessous du feuillage plus plat
			pts.append(center + Vector3(dir.x * r, dir.y * r * 0.85, dir.z * r))
			nrm.append(dir)
		# Sens horaire vu de l'extérieur (voir _quad).
		var order := [0, 1, 2]
		var outward: Vector3 = nrm[0] + nrm[1] + nrm[2]
		if (pts[1] - pts[0]).cross(pts[2] - pts[0]).dot(outward) > 0.0:
			order = [0, 2, 1]
		for i in order:
			st.set_normal(nrm[i])
			st.add_vertex(pts[i])


static func _trunk(st: SurfaceTool, height: float, r_bottom: float, r_top: float, segs: int) -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = r_top
	cyl.bottom_radius = r_bottom
	cyl.height = height
	cyl.radial_segments = segs
	cyl.rings = 1
	_add_mesh(st, cyl, Transform3D(Basis(), Vector3(0, height * 0.5, 0)))


## Arbre d'alignement détaillé (~500 triangles) : tronc + houppier en plusieurs masses.
static func tree_lod0(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	var bark := _st(surfs, m.bark)
	_trunk(bark, 3.4, 0.2, 0.12, 7)
	# Charpentières (grosses branches) vers chaque masse de feuillage.
	for b in [[Vector3(0.7, 3.9, 0.3), 0.07], [Vector3(-0.6, 4.0, -0.4), 0.07]]:
		var dir: Vector3 = (b[0] - Vector3(0, 3.0, 0))
		var br := CylinderMesh.new()
		br.top_radius = b[1] * 0.6
		br.bottom_radius = b[1]
		br.height = dir.length()
		br.radial_segments = 5
		br.rings = 1
		var up := dir.normalized()
		var axis := Vector3.UP.cross(up)
		var rot := Basis(axis.normalized(), Vector3.UP.angle_to(up)) if axis.length() > 0.001 else Basis()
		_add_mesh(bark, br, Transform3D(rot, Vector3(0, 3.0, 0) + dir * 0.5))
	var leaves := _st(surfs, m.leaves)
	_blob(leaves, Vector3(0.0, 4.9, 0.0), 1.8, 1, 11)
	_blob(leaves, Vector3(0.95, 4.2, 0.4), 1.35, 1, 23)
	_blob(leaves, Vector3(-0.85, 4.35, -0.5), 1.45, 1, 37)
	_blob(leaves, Vector3(0.15, 5.8, -0.3), 1.2, 1, 51)
	return _commit(surfs)


## Arbre simplifié (~60 triangles) pour la distance moyenne.
static func tree_lod1(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	_trunk(_st(surfs, m.bark), 3.4, 0.2, 0.12, 5)
	_blob(_st(surfs, m.leaves), Vector3(0.0, 4.8, 0.0), 2.1, 0, 11)
	return _commit(surfs)


## Buisson bas (~60 triangles) : haies entre les champs, lisières des forêts.
static func bush_mesh(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	var leaves := _st(surfs, m.leaves)
	_blob(leaves, Vector3(0.0, 0.75, 0.0), 1.0, 0, 61)
	_blob(leaves, Vector3(0.75, 0.55, 0.2), 0.75, 0, 67)
	_blob(leaves, Vector3(-0.7, 0.6, -0.15), 0.8, 0, 71)
	return _commit(surfs)


# --- Toitures, monuments, places, mobilier urbain (bloc « Enrichir la construction ») --

## Toit à deux pentes de 1 × 1 × 1 m (faîtage le long de X), mis à l'échelle par instance.
## Origine = centre de la base du toit.
static func gable_roof_module(m: Dictionary, mat_key: String) -> ArrayMesh:
	var surfs := {}
	var st := _st(surfs, m[mat_key])
	var a := Vector3(-0.5, 0, -0.5)
	var b := Vector3(0.5, 0, -0.5)
	var c := Vector3(0.5, 0, 0.5)
	var d := Vector3(-0.5, 0, 0.5)
	var r0 := Vector3(-0.5, 1, 0)
	var r1 := Vector3(0.5, 1, 0)
	_quad(st, a, b, r1, r0, Vector3(0, 0.45, -0.9).normalized())
	_quad(st, d, c, r1, r0, Vector3(0, 0.45, 0.9).normalized())
	for t in [[a, d, r0, -1.0], [b, c, r1, 1.0]]:  # pignons
		var verts := [t[0], t[1], t[2]]
		var n := Vector3(t[3], 0, 0)
		if (verts[1] - verts[0]).cross(verts[2] - verts[0]).dot(n) > 0.0:
			verts = [t[0], t[2], t[1]]
		for v in verts:
			st.set_normal(n)
			st.add_vertex(v)
	return _commit(surfs)


## Tour de l'horloge (monument, 1 case). Origine = sol.
static func clock_tower_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	var stone := _st(surfs, m.stone)
	_box(stone, Vector3(0, 0.6, 0), Vector3(8.0, 1.2, 8.0))          # emmarchement
	_box(stone, Vector3(0, 3.2, 0), Vector3(6.0, 4.0, 6.0))          # socle
	_box(_st(surfs, m.brick), Vector3(0, 13.0, 0), Vector3(4.6, 16.0, 4.6))  # fût
	_box(stone, Vector3(0, 21.4, 0), Vector3(5.2, 0.8, 5.2))         # corniche
	var white := _st(surfs, m.sign_white)
	var hands := _st(surfs, m.frame)
	for r in 4:
		var b := Basis(Vector3.UP, r * PI * 0.5)
		_append(white, _disc(1.6), Transform3D(b, b * Vector3(0, 18.5, 2.32)))
		_box_xf(hands, Transform3D(b, b * Vector3(0, 18.9, 2.42)), Vector3(0.18, 1.0, 0.05))
		_box_xf(hands, Transform3D(b * Basis(Vector3.BACK, 1.1), b * Vector3(0.3, 18.6, 2.43)), Vector3(0.14, 0.8, 0.05))
	for sx in [-1.0, 1.0]:  # beffroi ouvert
		for sz in [-1.0, 1.0]:
			_box(stone, Vector3(sx * 2.1, 23.6, sz * 2.1), Vector3(0.6, 3.6, 0.6))
	_box(stone, Vector3(0, 25.6, 0), Vector3(5.0, 0.6, 5.0))
	var roof := _st(surfs, m.roof_slate)
	_hexa(roof, [Vector3(-2.6, 25.9, -2.6), Vector3(2.6, 25.9, -2.6), Vector3(2.6, 25.9, 2.6), Vector3(-2.6, 25.9, 2.6),
		Vector3(-0.15, 31.5, -0.15), Vector3(0.15, 31.5, -0.15), Vector3(0.15, 31.5, 0.15), Vector3(-0.15, 31.5, 0.15)])
	return _commit(surfs)


## Disque plat (cadran, bassin) de rayon r, face vers +Z.
static func _disc(r: float) -> ArrayMesh:
	var cyl := CylinderMesh.new()
	cyl.top_radius = r
	cyl.bottom_radius = r
	cyl.height = 0.1
	cyl.radial_segments = 20
	cyl.rings = 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_mesh(st, cyl, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
	return st.commit()


static func _box_xf(st: SurfaceTool, xf: Transform3D, s: Vector3) -> void:
	var bm := BoxMesh.new()
	bm.size = s
	_add_mesh(st, bm, xf)


## Ajoute un maillage primitif (indexé) sans index : mélangé tel quel à des quads non
## indexés, append_from ferait disparaître ces quads au commit.
static func _add_mesh(st: SurfaceTool, mesh: Mesh, xf: Transform3D) -> void:
	var tmp := SurfaceTool.new()
	tmp.create_from(mesh, 0)
	tmp.deindex()
	st.append_from(tmp.commit(), 0, xf)


## Stade (monument, 3 × 3 cases) : pelouse, tribunes en gradins, auvent, mâts d'éclairage.
static func stadium_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	_box(_st(surfs, m.paving), Vector3(0, 0.1, 0), Vector3(35.0, 0.2, 35.0))
	_box(_st(surfs, m.pitch), Vector3(0, 0.25, 0), Vector3(14.0, 0.1, 22.0))
	var lines := _st(surfs, m.sign_white)
	_box(lines, Vector3(0, 0.31, 0), Vector3(14.0, 0.02, 0.2))
	for sz in [-1.0, 1.0]:
		_box(lines, Vector3(0, 0.31, sz * 10.9), Vector3(14.0, 0.02, 0.2))
	for sx in [-1.0, 1.0]:
		_box(lines, Vector3(sx * 6.9, 0.31, 0), Vector3(0.2, 0.02, 22.0))
	var seats := _st(surfs, m.seat)
	var conc := _st(surfs, m.concrete)
	var segs := 20
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var ri := 12.5
		var ro := 16.8
		var e := Vector2(0.82, 1.0)  # ellipse un peu allongée selon Z
		var p := func(a: float, r: float, y: float) -> Vector3: return Vector3(sin(a) * r * e.x, y, cos(a) * r * e.y)
		_hexa(seats, [p.call(a0, ri, 0.3), p.call(a1, ri, 0.3), p.call(a1, ro, 0.3), p.call(a0, ro, 0.3),
			p.call(a0, ri, 1.5), p.call(a1, ri, 1.5), p.call(a1, ro, 10.0), p.call(a0, ro, 10.0)])
		_hexa(conc, [p.call(a0, ro, 0.0), p.call(a1, ro, 0.0), p.call(a1, ro + 0.6, 0.0), p.call(a0, ro + 0.6, 0.0),
			p.call(a0, ro, 11.0), p.call(a1, ro, 11.0), p.call(a1, ro + 0.6, 11.0), p.call(a0, ro + 0.6, 11.0)])
		# Auvent au-dessus des tribunes.
		_hexa(conc, [p.call(a0, ro - 4.5, 12.6), p.call(a1, ro - 4.5, 12.6), p.call(a1, ro + 0.6, 11.0), p.call(a0, ro + 0.6, 11.0),
			p.call(a0, ro - 4.5, 12.9), p.call(a1, ro - 4.5, 12.9), p.call(a1, ro + 0.6, 11.3), p.call(a0, ro + 0.6, 11.3)])
	var mast := _st(surfs, m.frame)
	var head := _st(surfs, m.lamp_head)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var base := Vector3(sx * 15.5, 0, sz * 15.5)
			_box(mast, base + Vector3(0, 9.0, 0), Vector3(0.5, 18.0, 0.5))
			_box(head, base + Vector3(-sx * 0.4, 18.4, -sz * 0.4), Vector3(2.4, 1.2, 0.3))
	return _commit(surfs)


## Place pavée (1 case) : fontaine, bancs, jardinières. Origine = sol.
static func plaza_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	_box(_st(surfs, m.paving), Vector3(0, 0.08, 0), Vector3(11.8, 0.16, 11.8))
	var stone := _st(surfs, m.stone)
	var basin := CylinderMesh.new()
	basin.top_radius = 2.6
	basin.bottom_radius = 2.7
	basin.height = 0.6
	basin.radial_segments = 20
	basin.rings = 1
	_add_mesh(stone, basin, Transform3D(Basis(), Vector3(0, 0.46, 0)))
	var pillar := CylinderMesh.new()
	pillar.top_radius = 0.3
	pillar.bottom_radius = 0.45
	pillar.height = 2.2
	pillar.radial_segments = 10
	pillar.rings = 1
	_add_mesh(stone, pillar, Transform3D(Basis(), Vector3(0, 1.6, 0)))
	var bowl := CylinderMesh.new()
	bowl.top_radius = 1.0
	bowl.bottom_radius = 0.4
	bowl.height = 0.35
	bowl.radial_segments = 12
	bowl.rings = 1
	_add_mesh(stone, bowl, Transform3D(Basis(), Vector3(0, 2.6, 0)))
	var water := _st(surfs, m.water)
	var surf := CylinderMesh.new()
	surf.top_radius = 2.35
	surf.bottom_radius = 2.35
	surf.height = 0.05
	surf.radial_segments = 20
	surf.rings = 1
	_add_mesh(water, surf, Transform3D(Basis(), Vector3(0, 0.7, 0)))
	var green := _st(surfs, m.green)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(stone, Vector3(sx * 4.6, 0.45, sz * 4.6), Vector3(1.6, 0.6, 1.6))
			_box(green, Vector3(sx * 4.6, 0.85, sz * 4.6), Vector3(1.4, 0.3, 1.4))
	var bench := street_bench_mesh(m)
	for r in 4:
		var b := Basis(Vector3.UP, r * PI * 0.5)
		for st_key in bench.keys():
			_add_mesh(_st(surfs, st_key), bench[st_key], Transform3D(b * Basis(Vector3.UP, PI), b * Vector3(0, 0.16, 3.9)))
	return _commit(surfs)


## Banc public seul, par matériau (pour l'assembler dans d'autres modules).
static func street_bench_mesh(m: Dictionary) -> Dictionary:
	var surfs := {}
	var w := _st(surfs, m.wood)
	_box(w, Vector3(0, 0.45, 0), Vector3(1.8, 0.07, 0.45))
	_box(w, Vector3(0, 0.75, -0.22), Vector3(1.8, 0.35, 0.05))
	var r := _st(surfs, m.rail)
	for sx in [-0.8, 0.8]:
		_box(r, Vector3(sx, 0.22, 0), Vector3(0.06, 0.44, 0.45))
	var out := {}
	for mat in surfs.keys():
		out[mat] = surfs[mat].commit()
	return out


## Banc public (assise vers +Z). Origine = sol.
static func street_bench_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	var parts := street_bench_mesh(m)
	for mat in parts.keys():
		_add_mesh(_st(surfs, mat), parts[mat], Transform3D())
	return _commit(surfs)


## Corbeille. Origine = sol.
static func bin_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.28
	cyl.bottom_radius = 0.24
	cyl.height = 0.9
	cyl.radial_segments = 10
	cyl.rings = 1
	_add_mesh(_st(surfs, m.frame), cyl, Transform3D(Basis(), Vector3(0, 0.45, 0)))
	return _commit(surfs)


## Abribus (vitré, toit, panneau bleu). L'abri s'ouvre vers +Z. Origine = sol.
static func bus_stop_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	var f := _st(surfs, m.frame)
	for sx in [-1.6, 1.6]:
		_box(f, Vector3(sx, 1.25, -0.6), Vector3(0.08, 2.5, 0.08))
		_box(f, Vector3(sx, 1.25, 0.6), Vector3(0.08, 2.5, 0.08))
	_box(f, Vector3(0, 2.55, 0), Vector3(3.6, 0.1, 1.5))
	_box(_st(surfs, m.greenhouse), Vector3(0, 1.3, -0.6), Vector3(3.2, 2.2, 0.04))
	_box(_st(surfs, m.wood), Vector3(0, 0.45, -0.35), Vector3(2.4, 0.06, 0.35))
	_box(_st(surfs, m.sign_blue), Vector3(1.6, 2.2, 0.9), Vector3(0.06, 0.6, 0.6))
	return _commit(surfs)


## Séparateur béton (type GBA) de 1 m de long selon X, mis à l'échelle. Origine = sol.
static func barrier_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	_hexa(_st(surfs, m.barrier), [Vector3(-0.5, 0, -0.3), Vector3(0.5, 0, -0.3), Vector3(0.5, 0, 0.3), Vector3(-0.5, 0, 0.3),
		Vector3(-0.5, 0.8, -0.1), Vector3(0.5, 0.8, -0.1), Vector3(0.5, 0.8, 0.1), Vector3(-0.5, 0.8, 0.1)])
	return _commit(surfs)


## Terre-plein central planté d'avenue : bordure et pelouse, 1 m selon X. Origine = sol.
static func median_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	_box(_st(surfs, m.concrete), Vector3(0, 0.1, 0), Vector3(1.0, 0.2, 2.4))
	_box(_st(surfs, m.grass), Vector3(0, 0.22, 0), Vector3(1.0, 0.06, 2.0))
	return _commit(surfs)


## Îlot central de rond-point (phase 3b) : bordure béton et pelouse, polygone de 16 côtés
## (4 carrés tournés), 4,4 m de diamètre. Origine = chaussée, au centre du carrefour.
static func roundabout_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	var c := _st(surfs, m.concrete)
	var g := _st(surfs, m.grass)
	for k in 4:
		var r := Basis(Vector3.UP, k * PI / 8.0)
		_box_xf(c, Transform3D(r, Vector3(0, 0.11, 0)), Vector3(4.4 / 1.08, 0.22, 4.4 / 1.08))
		_box_xf(g, Transform3D(r, Vector3(0, 0.25, 0)), Vector3(3.7 / 1.08, 0.06, 3.7 / 1.08))
	return _commit(surfs)


## Pile de pont et tablier (sous une case de route au-dessus de l'eau). Origine = chaussée.
static func bridge_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	var c := _st(surfs, m.concrete)
	_box(c, Vector3(0, -0.45, 0), Vector3(12.0, 0.9, 12.0))
	_box(c, Vector3(0, -3.5, 0), Vector3(1.6, 6.0, 7.0))
	return _commit(surfs)


## Garde-corps de pont, 1 m selon X. Origine = bord du tablier.
static func railing_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	var r := _st(surfs, m.rail)
	_box(r, Vector3(0, 1.05, 0), Vector3(1.0, 0.08, 0.08))
	_box(r, Vector3(0, 0.55, 0), Vector3(0.06, 1.0, 0.06))
	_box(r, Vector3(0, 0.6, 0), Vector3(1.0, 0.04, 0.04))
	return _commit(surfs)


## Grand parc (2 × 2 cases) : pelouse, allée en anneau, étang, bancs. Arbres ajoutés à part.
static func big_park_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	_box(_st(surfs, m.grass), Vector3(0, 0.1, 0), Vector3(23.6, 0.2, 23.6))
	var p := _st(surfs, m.path)
	var segs := 24
	for i in segs:
		var a := TAU * (i + 0.5) / segs
		var pos := Vector3(sin(a) * 8.0, 0.21, cos(a) * 8.0)
		_box_xf(p, Transform3D(Basis(Vector3.UP, a), pos), Vector3(1.8, 0.02, 2.2))
	_box(p, Vector3(0, 0.21, 9.9), Vector3(1.8, 0.02, 4.0))
	_box(p, Vector3(0, 0.21, -9.9), Vector3(1.8, 0.02, 4.0))
	var pond := CylinderMesh.new()
	pond.top_radius = 4.0
	pond.bottom_radius = 4.0
	pond.height = 0.06
	pond.radial_segments = 24
	pond.rings = 1
	_add_mesh(_st(surfs, m.water), pond, Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.7)), Vector3(0, 0.22, 0)))
	var edge := CylinderMesh.new()
	edge.top_radius = 4.3
	edge.bottom_radius = 4.3
	edge.height = 0.1
	edge.radial_segments = 24
	edge.rings = 1
	_add_mesh(_st(surfs, m.stone), edge, Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.7)), Vector3(0, 0.2, 0)))
	var bench := street_bench_mesh(m)
	for i in 6:
		var a := TAU * i / 6.0
		var b := Basis(Vector3.UP, a + PI)
		for mat in bench.keys():
			_add_mesh(_st(surfs, mat), bench[mat], Transform3D(b, Vector3(sin(a) * 9.6, 0.2, cos(a) * 9.6)))
	return _commit(surfs)


# --- Événements et véhicules utilitaires (bloc « Dynamiques ») ------------------------

static func _net_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.16, 0.42, 0.24, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _flame_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.45, 0.08)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _smoke_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.12, 0.12, 0.12, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Incendie en toiture : flammes (plans croisés) et colonne de fumée. Origine = toit.
static func fire_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	var f := _st(surfs, m.flame)
	for k in 3:
		var a := PI * k / 3.0
		var d := Vector3(cos(a), 0, sin(a)) * 1.8
		var n := Vector3(-sin(a), 0, cos(a))
		_quad(f, -d, d, d * 0.3 + Vector3(0, 4.0, 0), -d * 0.3 + Vector3(0, 3.2, 0), n)
	var s := _st(surfs, m.smoke)
	_hexa(s, [Vector3(-1.2, 3.0, -1.2), Vector3(1.2, 3.0, -1.2), Vector3(1.2, 3.0, 1.2), Vector3(-1.2, 3.0, 1.2),
		Vector3(-3.0, 16.0, -2.0), Vector3(3.5, 16.0, -2.0), Vector3(3.5, 16.0, 3.0), Vector3(-3.0, 16.0, 3.0)])
	return _commit(surfs)


static func _wheels(st: SurfaceTool, zs: Array, x: float, r: float, detailed: bool) -> void:
	for sx in [-1.0, 1.0]:
		for z in zs:
			if detailed:
				var tire := CylinderMesh.new()
				tire.top_radius = r
				tire.bottom_radius = r
				tire.height = 0.34
				tire.radial_segments = 10
				tire.rings = 1
				_add_mesh(st, tire, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(sx * x, r, z)))
			else:
				_box(st, Vector3(sx * x, r, z), Vector3(0.3, r * 2.0, r * 2.0))


## Camion porteur (7,4 m) : cabine à la couleur du véhicule, caisse blanche. Avant = +Z.
static func truck_mesh(m: Dictionary, detailed: bool) -> ArrayMesh:
	var surfs := {}
	_box(_st(surfs, m.paint), Vector3(0, 1.75, 2.85), Vector3(2.3, 2.1, 1.7))
	_box(_st(surfs, m.box), Vector3(0, 2.3, -0.9), Vector3(2.45, 2.8, 5.6))
	var glass := _st(surfs, m.glass)
	_box(glass, Vector3(0, 2.2, 3.71), Vector3(2.0, 0.9, 0.04))
	var trim := _st(surfs, m.trim)
	_box(trim, Vector3(0, 0.75, -0.2), Vector3(1.9, 0.35, 7.3))
	if detailed:
		for sx in [-1.0, 1.0]:
			_box(glass, Vector3(sx * 1.16, 2.2, 3.0), Vector3(0.04, 0.8, 1.0))
		_box(trim, Vector3(0, 0.8, 3.76), Vector3(2.3, 0.4, 0.12))
		for sx in [-1.0, 1.0]:
			_box(_st(surfs, m.lamp), Vector3(sx * 0.85, 1.05, 3.8), Vector3(0.32, 0.18, 0.06))
			_box(_st(surfs, m.tail), Vector3(sx * 1.0, 1.0, -3.72), Vector3(0.25, 0.2, 0.06))
	_wheels(_st(surfs, m.rubber), [2.6, -1.6, -2.8], 1.05, 0.5, detailed)
	return _commit(surfs)


## Autobus (11 m) : caisse à la couleur du réseau, bandeau vitré. Avant = +Z.
static func bus_mesh(m: Dictionary, detailed: bool) -> ArrayMesh:
	var surfs := {}
	_box(_st(surfs, m.paint), Vector3(0, 1.75, 0), Vector3(2.5, 2.7, 11.0))
	var glass := _st(surfs, m.glass)
	for sx in [-1.0, 1.0]:
		_box(glass, Vector3(sx * 1.26, 2.1, -0.2), Vector3(0.04, 0.95, 9.6))
	_box(glass, Vector3(0, 2.0, 5.51), Vector3(2.2, 1.5, 0.04))
	if detailed:
		var trim := _st(surfs, m.trim)
		_box(trim, Vector3(0, 0.55, 0), Vector3(2.52, 0.3, 11.02))
		_box(trim, Vector3(0, 3.22, -1.0), Vector3(1.6, 0.25, 3.0))
		_box(glass, Vector3(0, 2.1, -5.51), Vector3(2.0, 0.9, 0.04))
		for sx in [-1.0, 1.0]:
			_box(_st(surfs, m.lamp), Vector3(sx * 0.9, 0.85, 5.53), Vector3(0.35, 0.18, 0.06))
			_box(_st(surfs, m.tail), Vector3(sx * 1.0, 0.9, -5.52), Vector3(0.25, 0.3, 0.06))
	_wheels(_st(surfs, m.rubber), [3.6, -3.4], 1.1, 0.5, detailed)
	return _commit(surfs)


## Ajoute toutes les surfaces d'un maillage dans un jeu de surfaces (par matériau).
static func _merge_into(surfs: Dictionary, mesh: ArrayMesh, xf: Transform3D) -> void:
	for si in mesh.get_surface_count():
		var tmp := SurfaceTool.new()
		tmp.create_from(mesh, si)
		tmp.deindex()
		_st(surfs, mesh.surface_get_material(si)).append_from(tmp.commit(), 0, xf)


## Quadrilatère d'ombre au sol (UV 0..1) de taille w × l, centré.
static func _shadow_quad(st: SurfaceTool, w: float, l: float, y: float) -> void:
	var hw := w * 0.5
	var hl := l * 0.5
	var v := [Vector3(-hw, y, -hl), Vector3(hw, y, -hl), Vector3(hw, y, hl), Vector3(-hw, y, hl)]
	var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for k in [0, 2, 1, 0, 3, 2]:   # sens horaire vu du dessus
		st.set_normal(Vector3.UP)
		st.set_uv(uv[k])
		st.add_vertex(v[k])


## Maillages combinés : voiture (y + 0), camion (100), bus (200) ; phase 3b : deux-roues
## (300), taxi (400), pompiers (500), ambulance (600), police (700). Voir CAR_SHADER.
const V_CAR := 0
const V_TRUCK := 1
const V_BUS := 2
const V_BIKE := 3
const V_TAXI := 4
const V_FIRE := 5
const V_AMBULANCE := 6
const V_POLICE := 7
const V_GARBAGE := 8


static func vehicles_mesh(m: Dictionary, detailed: bool) -> ArrayMesh:
	var surfs := {}
	var sh := _st(surfs, m.shadow)
	_shadow_quad(sh, 2.3, 4.6, 0.04)
	_shadow_quad(sh, 2.9, 8.2, 100.04)
	_shadow_quad(sh, 3.0, 11.8, 200.04)
	_shadow_quad(sh, 0.9, 2.1, 300.04)
	_shadow_quad(sh, 2.3, 4.6, 400.04)
	_shadow_quad(sh, 2.9, 8.2, 500.04)
	_shadow_quad(sh, 2.5, 6.0, 600.04)
	_shadow_quad(sh, 2.3, 4.6, 700.04)
	_shadow_quad(sh, 2.7, 7.6, 800.04)
	var car := car_lod0(m) if detailed else car_lod1(m)
	_merge_into(surfs, car, Transform3D())
	_merge_into(surfs, truck_mesh(m, detailed), Transform3D(Basis(), Vector3(0, 100, 0)))
	_merge_into(surfs, bus_mesh(m, detailed), Transform3D(Basis(), Vector3(0, 200, 0)))
	_merge_into(surfs, bike_mesh(m), Transform3D(Basis(), Vector3(0, 300, 0)))
	_merge_into(surfs, car, Transform3D(Basis(), Vector3(0, 400, 0)))
	_merge_into(surfs, roof_sign_mesh(m, false), Transform3D(Basis(), Vector3(0, 400, 0)))
	_merge_into(surfs, fire_truck_mesh(m, detailed), Transform3D(Basis(), Vector3(0, 500, 0)))
	_merge_into(surfs, ambulance_mesh(m, detailed), Transform3D(Basis(), Vector3(0, 600, 0)))
	_merge_into(surfs, car, Transform3D(Basis(), Vector3(0, 700, 0)))
	_merge_into(surfs, roof_sign_mesh(m, true), Transform3D(Basis(), Vector3(0, 700, 0)))
	_merge_into(surfs, garbage_truck_mesh(m, detailed), Transform3D(Basis(), Vector3(0, 800, 0)))
	return _commit(surfs)


## Deux-roues (scooter et conducteur, 1,9 m). Avant = +Z.
static func bike_mesh(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	var paint := _st(surfs, m.paint)
	_box(paint, Vector3(0, 0.55, 0.05), Vector3(0.36, 0.3, 1.2))       # caisse
	_box(paint, Vector3(0, 0.85, 0.65), Vector3(0.32, 0.6, 0.14))      # tablier avant
	var trim := _st(surfs, m.trim)
	_box(trim, Vector3(0, 0.78, -0.25), Vector3(0.3, 0.12, 0.6))       # selle
	_box(trim, Vector3(0, 1.18, 0.62), Vector3(0.62, 0.05, 0.05))      # guidon
	var rider := _st(surfs, m.skin)
	_box(rider, Vector3(0, 1.25, -0.2), Vector3(0.42, 0.65, 0.28))     # buste
	_box(rider, Vector3(0, 0.9, 0.1), Vector3(0.36, 0.18, 0.55))       # jambes
	_box(_st(surfs, m.box), Vector3(0, 1.72, -0.18), Vector3(0.3, 0.3, 0.32))   # casque
	var rub := _st(surfs, m.rubber)
	for z in [0.68, -0.62]:
		_box(rub, Vector3(0, 0.24, z), Vector3(0.12, 0.48, 0.48))
	_box(_st(surfs, m.lamp), Vector3(0, 1.0, 0.73), Vector3(0.14, 0.1, 0.04))
	_box(_st(surfs, m.tail), Vector3(0, 0.75, -0.6), Vector3(0.14, 0.08, 0.04))
	return _commit(surfs)


## Enseigne de toit : taxi (lumineuse), ou rampe de gyrophares (police).
static func roof_sign_mesh(m: Dictionary, siren: bool) -> ArrayMesh:
	var surfs := {}
	if siren:
		_box(_st(surfs, m.siren_b), Vector3(-0.28, 1.56, -0.85), Vector3(0.5, 0.14, 0.24))
		_box(_st(surfs, m.siren_r), Vector3(0.28, 1.56, -0.85), Vector3(0.5, 0.14, 0.24))
	else:
		_box(_st(surfs, m.sign), Vector3(0, 1.58, -0.85), Vector3(0.6, 0.2, 0.22))
	return _commit(surfs)


## Camion de pompiers (8 m) : caisse rouge, échelle sur le toit, gyrophares. Avant = +Z.
static func fire_truck_mesh(m: Dictionary, detailed: bool) -> ArrayMesh:
	var surfs := {}
	var red := _st(surfs, m.red)
	_box(red, Vector3(0, 1.7, 2.9), Vector3(2.35, 2.0, 1.8))
	_box(red, Vector3(0, 1.75, -0.9), Vector3(2.45, 2.3, 5.6))
	_box(_st(surfs, m.glass), Vector3(0, 2.15, 3.81), Vector3(2.0, 0.85, 0.04))
	var alloy := _st(surfs, m.alloy)
	_box(alloy, Vector3(0, 3.0, -0.6), Vector3(0.9, 0.12, 6.4))      # échelle
	if detailed:
		for k in 8:
			_box(alloy, Vector3(0, 3.06, -3.5 + k * 0.85), Vector3(0.9, 0.06, 0.08))
		_box(_st(surfs, m.box), Vector3(0, 1.25, -0.9), Vector3(2.47, 0.18, 5.62))   # bande blanche
	_box(_st(surfs, m.siren_b), Vector3(-0.5, 2.78, 3.4), Vector3(0.6, 0.16, 0.3))
	_box(_st(surfs, m.siren_r), Vector3(0.5, 2.78, 3.4), Vector3(0.6, 0.16, 0.3))
	_box(_st(surfs, m.trim), Vector3(0, 0.7, -0.2), Vector3(1.9, 0.35, 7.6))
	for sx in [-1.0, 1.0]:
		_box(_st(surfs, m.lamp), Vector3(sx * 0.85, 1.0, 3.82), Vector3(0.32, 0.18, 0.06))
	_wheels(_st(surfs, m.rubber), [2.7, -1.6, -2.9], 1.05, 0.5, detailed)
	return _commit(surfs)


## Camion-benne (7,4 m, phase 5) : cabine et benne à la couleur d'instance (vert), trémie
## arrière, gyrophare orange. Avant = +Z.
static func garbage_truck_mesh(m: Dictionary, detailed: bool) -> ArrayMesh:
	var surfs := {}
	var paint := _st(surfs, m.paint)
	_box(paint, Vector3(0, 1.55, 2.75), Vector3(2.3, 1.9, 1.6))          # cabine
	_box(paint, Vector3(0, 1.85, -0.75), Vector3(2.4, 2.5, 4.9))         # benne
	var trim := _st(surfs, m.trim)
	_box(trim, Vector3(0, 1.55, -3.45), Vector3(2.3, 2.0, 0.5))          # trémie
	_box(trim, Vector3(0, 0.65, -0.2), Vector3(1.9, 0.35, 7.0))
	_box(_st(surfs, m.glass), Vector3(0, 1.95, 3.56), Vector3(1.95, 0.8, 0.04))
	if detailed:
		var alloy := _st(surfs, m.alloy)
		for k in 3:
			_box(alloy, Vector3(0, 1.0 + k * 0.7, -2.95), Vector3(2.42, 0.08, 0.06))
		_box(_st(surfs, m.box), Vector3(0, 1.3, -0.75), Vector3(2.42, 0.25, 4.92))   # bande
	_box(_st(surfs, m.sign), Vector3(0, 2.58, 3.0), Vector3(0.5, 0.16, 0.3))
	for sx in [-1.0, 1.0]:
		_box(_st(surfs, m.lamp), Vector3(sx * 0.8, 0.95, 3.57), Vector3(0.3, 0.16, 0.05))
	_wheels(_st(surfs, m.rubber), [2.55, -1.4, -2.5], 1.0, 0.48, detailed)
	return _commit(surfs)


## Ambulance (fourgon de 5,8 m) : blanche, bande rouge, gyrophares. Avant = +Z.
static func ambulance_mesh(m: Dictionary, detailed: bool) -> ArrayMesh:
	var surfs := {}
	var white := _st(surfs, m.box)
	_box(white, Vector3(0, 1.35, 1.95), Vector3(2.05, 1.5, 1.6))
	_box(white, Vector3(0, 1.6, -0.75), Vector3(2.2, 2.2, 3.9))
	_box(_st(surfs, m.red), Vector3(0, 1.3, -0.75), Vector3(2.22, 0.3, 3.92))
	_box(_st(surfs, m.glass), Vector3(0, 1.8, 2.76), Vector3(1.8, 0.7, 0.04))
	_box(_st(surfs, m.siren_b), Vector3(-0.45, 2.78, 1.1), Vector3(0.6, 0.16, 0.3))
	_box(_st(surfs, m.siren_b), Vector3(0.45, 2.78, 1.1), Vector3(0.6, 0.16, 0.3))
	_box(_st(surfs, m.trim), Vector3(0, 0.55, 0), Vector3(1.8, 0.3, 5.6))
	if detailed:
		for sx in [-1.0, 1.0]:
			_box(_st(surfs, m.lamp), Vector3(sx * 0.7, 0.9, 2.77), Vector3(0.3, 0.16, 0.05))
			_box(_st(surfs, m.tail), Vector3(sx * 0.95, 1.0, -2.71), Vector3(0.2, 0.3, 0.05))
	_wheels(_st(surfs, m.rubber), [1.8, -1.9], 0.98, 0.4, detailed)
	return _commit(surfs)


# --- Piétons (mode Flânerie) ---------------------------------------------------------

## Démarche : jambes et bras se balancent autour de la hanche / de l'épaule (shader),
## phase et cadence propres à chaque piéton (INSTANCE_CUSTOM.x = phase, .y = cadence).
const PED_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 albedo : source_color = vec3(0.5);
uniform bool use_instance_color = false;
uniform float swing = 0.0;      // 1 = jambes, -0.7 = bras, 0 = immobile
uniform float pivot = 0.9;
uniform float roughness = 0.8;

void vertex() {
	if (swing != 0.0) {
		float a = swing * 0.5 * sin(TIME * 6.5 * INSTANCE_CUSTOM.y + INSTANCE_CUSTOM.x * 6.2832) * sign(VERTEX.x);
		float y = VERTEX.y - pivot;
		float z = VERTEX.z;
		VERTEX.y = pivot + y * cos(a) - z * sin(a);
		VERTEX.z = y * sin(a) + z * cos(a);
	}
}

void fragment() {
	ALBEDO = use_instance_color ? COLOR.rgb : albedo;
	ROUGHNESS = roughness;
}
"""


static func _ped_mat(col: Color, inst: bool, swing: float, pivot: float) -> ShaderMaterial:
	var m := _shader_mat(PED_SHADER)
	m.set_shader_parameter("albedo", col)
	m.set_shader_parameter("use_instance_color", inst)
	m.set_shader_parameter("swing", swing)
	m.set_shader_parameter("pivot", pivot)
	return m


## Silhouette de piéton (1,75 m, ~80 triangles) ; avant = +Z, origine = sol.
static func pedestrian_mesh() -> ArrayMesh:
	var surfs := {}
	var legs := _st(surfs, _ped_mat(Color(0.12, 0.13, 0.17), false, 1.0, 0.9))
	for sx in [-1.0, 1.0]:
		_box(legs, Vector3(sx * 0.1, 0.45, 0), Vector3(0.14, 0.9, 0.17))
	var torso := _st(surfs, _ped_mat(Color.WHITE, true, 0.0, 0.0))
	_box(torso, Vector3(0, 1.18, 0), Vector3(0.42, 0.6, 0.24))
	var arms := _st(surfs, _ped_mat(Color.WHITE, true, -0.7, 1.42))
	for sx in [-1.0, 1.0]:
		_box(arms, Vector3(sx * 0.26, 1.15, 0), Vector3(0.1, 0.58, 0.12))
	var skin := _st(surfs, _ped_mat(Color(0.78, 0.6, 0.48), false, 0.0, 0.0))
	_box(skin, Vector3(0, 1.6, 0.01), Vector3(0.2, 0.24, 0.22))
	_box(_st(surfs, _ped_mat(Color(0.15, 0.1, 0.07), false, 0.0, 0.0)), Vector3(0, 1.73, -0.01), Vector3(0.21, 0.06, 0.23))
	return _commit(surfs)


# --- Rochers et petits éléments (bloc « Réalisme ») -----------------------------------

## Rocher irrégulier (≈ 1 m, à mettre à l'échelle) ; matériau « rock » du terrain.
static func rock_mesh(mat: Material) -> ArrayMesh:
	var surfs := {}
	var st := _st(surfs, mat)
	_blob(st, Vector3(0, 0.25, 0), 0.6, 1, 91)
	return _commit(surfs)


## Pavé unité (1 m) en béton, mis à l'échelle par instance (acrotères, édicules).
static func unit_box_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	_box(_st(surfs, m.concrete), Vector3(0, 0.5, 0), Vector3(1, 1, 1))
	return _commit(surfs)


# --- Chantiers (bloc « Simulation réaliste ») ------------------------------------------

## Échafaudage de 1 × 1 × 1 m (montants + lisses tous les 2 m une fois mis à l'échelle),
## à étirer à la taille du bâtiment. Origine = pied du bâtiment.
static func scaffold_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	var f := _st(surfs, m.scaffold)
	for sx in [-0.5, 0.5]:
		for sz in [-0.5, 0.5]:
			_box(f, Vector3(sx, 0.5, sz), Vector3(0.012, 1.0, 0.012))
	# Montants intermédiaires (travées) sur les grands côtés.
	for sx in [-0.25, 0.0, 0.25]:
		for sz in [-0.5, 0.5]:
			_box(f, Vector3(sx, 0.5, sz), Vector3(0.008, 1.0, 0.008))
	for k in 6:
		var y := (k + 0.5) / 6.0
		_box(f, Vector3(0, y, 0.5), Vector3(1.0, 0.006, 0.01))
		_box(f, Vector3(0, y, -0.5), Vector3(1.0, 0.006, 0.01))
		_box(f, Vector3(0.5, y, 0), Vector3(0.01, 0.006, 1.0))
		_box(f, Vector3(-0.5, y, 0), Vector3(0.01, 0.006, 1.0))
	# Diagonales de contreventement sur les petits côtés.
	for sx in [-0.5, 0.5]:
		for k in 3:
			var y0 := k / 3.0
			var z0 := -0.5 if k % 2 == 0 else 0.5
			_bar(f, Vector3(sx, y0, z0), Vector3(sx, y0 + 1.0 / 3.0, -z0), 0.005)
	# Planchers de circulation (bois) à chaque niveau, côté extérieur.
	var w := _st(surfs, m.wood)
	for k in 6:
		var y := (k + 0.5) / 6.0 - 0.004
		for sz in [-0.5, 0.5]:
			_box(w, Vector3(0, y, sz * 1.04), Vector3(1.0, 0.004, 0.05))
		for sx in [-0.5, 0.5]:
			_box(w, Vector3(sx * 1.04, y, 0), Vector3(0.05, 0.004, 1.0))
	# Filets de protection verts sur deux faces (laissent voir l'ossature).
	var n := _st(surfs, m.scaffold_net)
	for sz in [-0.53, 0.53]:
		_quad(n, Vector3(-0.5, 0.02, sz), Vector3(0.5, 0.02, sz), Vector3(0.5, 0.98, sz), Vector3(-0.5, 0.98, sz), Vector3(0, 0, signf(sz)))
	return _commit(surfs)


## Grue à tour (≈ 40 m) : mât en treillis simplifié, flèche, contre-flèche, lest.
static func crane_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	var y := _st(surfs, m.crane)
	_box(y, Vector3(0, 19.0, 0), Vector3(1.4, 38.0, 1.4))
	_box(y, Vector3(0, 38.6, 9.0), Vector3(1.0, 1.0, 30.0))
	_box(y, Vector3(0, 40.5, 0), Vector3(0.6, 3.0, 0.6))
	_box(y, Vector3(0, 38.6, -9.0), Vector3(1.2, 1.2, 0.4))
	_box(_st(surfs, m.concrete), Vector3(0, 38.2, -7.5), Vector3(2.2, 1.8, 2.5))
	_box(_st(surfs, m.frame), Vector3(0, 37.0, 1.2), Vector3(1.6, 1.8, 1.6))
	_box(_st(surfs, m.rail), Vector3(0, 30.0, 18.0), Vector3(0.05, 17.0, 0.05))
	return _commit(surfs)


# --- Précarité (bloc « Habitants ») ---------------------------------------------------

## Abri de fortune : tente igloo, bâche, cartons. Origine = sol.
static func tent_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	_hexa(_st(surfs, m.tent), [Vector3(-1.0, 0, -0.8), Vector3(1.0, 0, -0.8), Vector3(1.0, 0, 0.8), Vector3(-1.0, 0, 0.8),
		Vector3(-0.35, 1.05, -0.12), Vector3(0.35, 1.05, -0.12), Vector3(0.35, 1.05, 0.12), Vector3(-0.35, 1.05, 0.12)])
	_hexa(_st(surfs, m.tarp), [Vector3(1.0, 0, -0.9), Vector3(2.2, 0, -0.9), Vector3(2.2, 0, 0.9), Vector3(1.0, 0, 0.9),
		Vector3(1.0, 1.0, -0.9), Vector3(1.3, 0.9, -0.9), Vector3(1.3, 0.9, 0.9), Vector3(1.0, 1.0, 0.9)])
	var c := _st(surfs, m.cardboard)
	_box(c, Vector3(-1.5, 0.2, 0.6), Vector3(0.6, 0.4, 0.5))
	_box(c, Vector3(-1.3, 0.05, -0.5), Vector3(0.9, 0.08, 0.7))
	return _commit(surfs)


## Soupe populaire : barnum blanc, tables, marmites, panneau rouge. Origine = sol.
static func soup_kitchen_module(m: Dictionary) -> ArrayMesh:
	var surfs := {}
	_box(_st(surfs, m.paving), Vector3(0, 0.08, 0), Vector3(11.6, 0.16, 11.6))
	var f := _st(surfs, m.rail)
	for sx in [-3.0, 3.0]:
		for sz in [-2.0, 2.0]:
			_box(f, Vector3(sx, 1.25, sz), Vector3(0.08, 2.5, 0.08))
	_hexa(_st(surfs, m.sign_white), [Vector3(-3.3, 2.5, -2.3), Vector3(3.3, 2.5, -2.3), Vector3(3.3, 2.5, 2.3), Vector3(-3.3, 2.5, 2.3),
		Vector3(-3.3, 3.3, -0.1), Vector3(3.3, 3.3, -0.1), Vector3(3.3, 3.3, 0.1), Vector3(-3.3, 3.3, 0.1)])
	var w := _st(surfs, m.wood)
	_box(w, Vector3(0, 0.9, 1.2), Vector3(5.0, 0.08, 0.9))
	_box(w, Vector3(0, 0.45, 1.2), Vector3(4.8, 0.9, 0.06))
	var pot := _st(surfs, m.silo_metal)
	for x in [-1.6, 0.0, 1.6]:
		_box(pot, Vector3(x, 1.15, 1.2), Vector3(0.5, 0.42, 0.5))
	_box(_st(surfs, m.sign_red), Vector3(0, 2.2, 2.32), Vector3(3.0, 0.5, 0.05))
	return _commit(surfs)
