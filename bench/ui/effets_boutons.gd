extends Control
## Effets d'un bouton du style Orbite, posés sur lui par ui_fx.gd à la première approche :
##   survol « Lumière rasante » : une tache de lumière suit la souris
##   focus  « Révolution »      : une comète tourne autour du bouton (anneau toujours visible)
##   clic   « Onde »            : deux cercles partent du point touché
## Un seul shader pour les trois ; il ne tourne que pendant un effet.

const Kit := preload("res://bench/ui/kit.gd")
const ONDE := 0.73     # s [PI]
const TOUR := 1.7      # s pour un tour de comète [PI]
const BORD := 10.0     # l'anneau de focus passe autour du bouton

const SHADER := "
shader_type canvas_item;
uniform vec2 taille = vec2(100.0, 50.0);
uniform float rayon = 20.0;
uniform vec4 lumiere : source_color = vec4(0.663, 0.847, 1.0, 1.0);
uniform vec2 souris;
uniform float survol = 0.0;
uniform float force = 0.34;
uniform float portee = 180.0;
uniform float anneau = 0.0;
uniform float dedans = 0.0;
uniform float tour = 0.0;
uniform vec2 centre;
uniform float onde = -1.0;
varying vec2 p;
void vertex() { p = VERTEX; }
float cercle(float d, float t) {
	if (t <= 0.0 || t >= 1.0) { return 0.0; }
	float r = (1.0 - pow(1.0 - t, 2.4)) * max(length(taille) * 0.62, 90.0);
	return (smoothstep(3.0, 0.8, abs(d - r)) * 0.8 + smoothstep(r, 0.0, d) * 0.14) * (1.0 - t);
}
void fragment() {
	vec2 q = p - taille * 0.5;
	float r = min(rayon, min(taille.x, taille.y) * 0.5);
	vec2 b = abs(q) - taille * 0.5 + r;
	float d = length(max(b, 0.0)) + min(max(b.x, b.y), 0.0) - r;
	float plein = smoothstep(0.5, -0.5, d);
	float a = survol * force * pow(clamp(1.0 - distance(p, souris) / portee, 0.0, 1.0), 1.5) * plein;
	float o = 0.0;
	if (onde >= 0.0) {
		float dc = distance(p, centre);
		o = (cercle(dc, onde * 1.25) + 0.7 * cercle(dc, onde * 1.25 - 0.25)) * plein;
	}
	float milieu = mix(5.0, -4.0, dedans);
	float trait = smoothstep(2.6, 1.6, abs(d - milieu)) * anneau;
	float f = fract(atan(q.y / taille.y, q.x / taille.x) / TAU - tour);
	float comete = smoothstep(0.5, 1.0, f);
	vec3 c = mix(lumiere.rgb, vec3(1.0), trait * smoothstep(0.82, 1.0, f));
	COLOR = vec4(c, clamp(a + o + trait * (0.5 + 0.5 * comete), 0.0, 1.0));
}
"

## Sur un bouton clair, la tache teinte le fond sans pâlir le texte sombre.
const TEINTE := "
shader_type canvas_item;
render_mode blend_mul;
uniform vec2 taille = vec2(100.0, 50.0);
uniform float rayon = 20.0;
uniform vec4 lumiere : source_color = vec4(0.663, 0.847, 1.0, 1.0);
uniform vec2 souris;
uniform float survol = 0.0;
varying vec2 p;
void vertex() { p = VERTEX; }
void fragment() {
	float r = min(rayon, min(taille.x, taille.y) * 0.5);
	vec2 b = abs(p - taille * 0.5) - taille * 0.5 + r;
	float d = length(max(b, 0.0)) + min(max(b.x, b.y), 0.0) - r;
	float a = survol * pow(clamp(1.0 - distance(p, souris) / 170.0, 0.0, 1.0), 1.2) * smoothstep(0.5, -0.5, d);
	COLOR = vec4(mix(vec3(1.0), lumiere.rgb * 0.96, a), 1.0);
}
"

static var _ombre: Shader
static var _ombre_teinte: Shader

var fx
var bouton: BaseButton
var _m: ShaderMaterial
var _teinte: ColorRect        # bouton clair seulement
var _survol := 0.0
var _onde := -1.0


func _init(b: BaseButton, f) -> void:
	bouton = b
	fx = f
	if _ombre == null:
		_ombre = Shader.new()
		_ombre.code = SHADER
	_m = ShaderMaterial.new()
	_m.shader = _ombre
	material = _m
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	name = "Effets"


func _notification(q: int) -> void:
	if q == NOTIFICATION_RESIZED or q == NOTIFICATION_ENTER_TREE:
		_preparer()


## Forme et teintes, d'après l'aspect du bouton.
func _preparer() -> void:
	var st: StyleBox = bouton.get_theme_stylebox("normal") if bouton is Button else null
	if st == null or not (st is StyleBoxFlat):
		st = bouton.get_theme_stylebox("hover") if bouton is Button else null
	var plat := st as StyleBoxFlat
	var carte: bool = bouton.has_meta("carte")
	offset_left = float(bouton.get_meta("gauche", 0.0))   # bouton dont le début est vide (menu)
	var clair := plat != null and plat.bg_color.a > 0.5 and plat.bg_color.get_luminance() > 0.5
	_m.set_shader_parameter("taille", size)
	_m.set_shader_parameter("rayon", float(plat.corner_radius_top_left) if plat else 10.0)
	_m.set_shader_parameter("force", 0.18 if carte else (0.0 if clair else 0.36))
	if clair and _teinte == null:
		if _ombre_teinte == null:
			_ombre_teinte = Shader.new()
			_ombre_teinte.code = TEINTE
		_teinte = ColorRect.new()
		_teinte.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_teinte.set_anchors_preset(Control.PRESET_FULL_RECT)
		_teinte.show_behind_parent = true
		_teinte.material = ShaderMaterial.new()
		_teinte.material.shader = _ombre_teinte
		add_child(_teinte)
	if _teinte:   # un bouton peut changer d'aspect (ligne choisie, onglet)
		_teinte.visible = clair
		_teinte.material.set_shader_parameter("taille", size)
		_teinte.material.set_shader_parameter("rayon", float(plat.corner_radius_top_left) if plat else 10.0)
	_m.set_shader_parameter("portee", 260.0 if carte else 150.0)
	_m.set_shader_parameter("dedans", 1.0 if carte else 0.0)


func reveiller() -> void:
	_preparer()
	visible = true
	set_process(true)


## Deux cercles depuis le point touché (repère du bouton).
func onde(p: Vector2) -> void:
	_onde = 0.0
	_m.set_shader_parameter("centre", p - position)
	reveiller()


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		_survol = 0.0
		_onde = -1.0
		_m.set_shader_parameter("survol", 0.0)
		_m.set_shader_parameter("onde", -1.0)
		return
	var reduit: bool = fx.reduce
	var dessus := bouton.is_hovered() and not bouton.disabled and not reduit
	_survol = move_toward(_survol, 1.0 if dessus else 0.0, dt / 0.28)
	if dessus:
		_m.set_shader_parameter("souris", get_local_mouse_position())
	if _onde >= 0.0:
		_onde += dt / ONDE
		if _onde >= 1.0:
			_onde = -1.0
	var vu := bouton.has_focus(true)
	_m.set_shader_parameter("survol", _survol)
	if _teinte and _teinte.visible:
		_teinte.material.set_shader_parameter("survol", _survol)
		_teinte.material.set_shader_parameter("souris", get_local_mouse_position())
	_m.set_shader_parameter("onde", _onde)
	_m.set_shader_parameter("anneau", 1.0 if vu else 0.0)
	_m.set_shader_parameter("tour", 0.0 if reduit else fmod(Time.get_ticks_msec() / 1000.0 / TOUR, 1.0))
	if _survol <= 0.0 and _onde < 0.0 and not dessus and not bouton.has_focus():
		visible = false
		set_process(false)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size).grow(BORD), Color.WHITE)
