extends RefCounted
## Mouvements des fenêtres du style Orbite. Chaque action a le sien :
##   ouvrir     « Lever »          un cercle de lumière part du point touché et découvre la fenêtre
##   fermer     « Éclipse »        une ombre ronde passe devant ; il reste un croissant, puis un éclat
##   plonger    « Plongée »        la fenêtre passe derrière nous, on arrive sur la ville
##   avancer    « Orbite avant »   le contenu tourne autour d'un centre lointain, la suite vient du fond
##   reculer    « Orbite arrière » la rotation repart dans l'autre sens, le précédent vient de devant
##   monter     « Horizon »        les lignes d'un onglet montent, ou descendent, en arc
##   partir     « Départ »         les étoiles s'étirent
## Les effets des boutons (survol, focus, clic) sont dans effets_boutons.gd, la sélection dans
## satellite.gd, les réglages dans roulis.gd. Durées en secondes [PI].

const Kit := preload("res://bench/ui/kit.gd")
const LEVER := 0.68
const ECLIPSE := 0.56
const AVANT := 0.76
const ARRIERE := 0.64
const HORIZON := 0.56
const DEPART := 0.95
const PLONGEE := 0.36
const PIVOT := Vector2(0.5, 3.0)   # centre de rotation : trois hauteurs plus bas

## La fenêtre et tout ce qu'elle contient, découpés par un cercle. inverse : le cercle cache.
const MASQUE := "
shader_type canvas_item;
uniform sampler2D ecran : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec2 centre;
uniform float rayon;
uniform float inverse;
varying vec2 p;
void vertex() { p = VERTEX; }
void fragment() {
	vec4 c = textureLod(ecran, SCREEN_UV, 0.0);
	if (c.a > 0.0001) { c.rgb /= c.a; }
	float a = smoothstep(rayon, rayon - 1.5, distance(p, centre));
	c.a *= mix(a, 1.0 - a, inverse);
	COLOR = c * COLOR;
}
"

## Étoiles qui s'étirent depuis le centre, sur fond noir. t : 0 à 1.
const ETOILES := "
shader_type canvas_item;
uniform float t = 0.0;
uniform float ratio = 1.78;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 u = (UV - 0.5) * vec2(ratio, 1.0);
	float r = length(u);
	float a = atan(u.y, u.x) / TAU + 0.5;
	float s = 0.0;
	for (int i = 0; i < 3; i++) {
		float n = 90.0 + 70.0 * float(i);
		float k = floor(a * n);
		float g = h(vec2(k, float(i)));
		float tete = pow(clamp(t * 1.7 - g * 0.7, 0.0, 1.0), 2.6) * 1.35;
		float queue = tete * mix(0.96, 0.45, smoothstep(0.1, 0.9, t));
		float l = abs(fract(a * n) - 0.5) / n * TAU * r;   // distance au rayon, en hauteurs d'écran
		float trait = smoothstep(0.0022, 0.0004, l) * smoothstep(queue - 0.02, mix(queue, tete, 0.8), r) * step(r, tete);
		s += trait * step(0.35, h(vec2(k, 7.0 + float(i)))) * smoothstep(0.02, 0.1, r);
	}
	s *= smoothstep(1.0, 0.86, t);
	COLOR = vec4(mix(vec3(0.016, 0.022, 0.043), vec3(1.0), min(s, 1.0)), max(smoothstep(0.0, 0.55, t), min(s, 1.0)));
}
"

## Bord d'une planète au bas des fenêtres : corps sombre, liseré de lumière.
const LIMBE := "
shader_type canvas_item;
uniform vec2 taille = vec2(1000.0, 600.0);
uniform float bosse = 100.0;
uniform vec4 teinte : source_color = vec4(0.663, 0.847, 1.0, 1.0);
uniform vec4 nuit : source_color = vec4(0.012, 0.018, 0.032, 1.0);
varying vec2 p;
void vertex() { p = VERTEX; }
void fragment() {
	float r = taille.x * 0.9;
	float d = distance(p, vec2(taille.x * 0.5, taille.y - bosse + r)) - r;
	float l = d > 0.0 ? 0.55 * exp(-d / 5.0) + 0.45 * exp(-d / 16.0) : exp(d / 11.0);
	vec3 c = mix(COLOR.rgb, nuit.rgb, smoothstep(0.0, -24.0, d));
	COLOR.rgb = mix(c, teinte.rgb, clamp(l, 0.0, 1.0) * 0.95);
}
"

static var _ombres := {}


static func matiere(code: String) -> ShaderMaterial:
	if not _ombres.has(code):
		var sh := Shader.new()
		sh.code = code
		_ombres[code] = sh
	var m := ShaderMaterial.new()
	m.shader = _ombres[code]
	return m


## Pose le masque sur un contrôle : pendant le mouvement seulement, il coûte une copie d'écran.
static func masquer(c: Control, inverse := false) -> ShaderMaterial:
	var m := matiere(MASQUE)
	m.set_shader_parameter("inverse", 1.0 if inverse else 0.0)
	m.set_shader_parameter("rayon", 0.0)
	m.set_shader_parameter("centre", Vector2.ZERO)
	c.material = m
	RenderingServer.canvas_item_set_canvas_group_mode(c.get_canvas_item(), RenderingServer.CANVAS_GROUP_MODE_TRANSPARENT, 12.0, true, 12.0, false)
	return m


static func demasquer(c: Control) -> void:
	c.material = null
	RenderingServer.canvas_item_set_canvas_group_mode(c.get_canvas_item(), RenderingServer.CANVAS_GROUP_MODE_DISABLED)


static func en_cours(c: Control) -> bool:
	return c.has_meta("orbite") and (c.get_meta("orbite") as Tween).is_valid()


## Arrête le mouvement d'une fenêtre et rend l'affichage normal.
static func arreter(c: Control) -> void:
	if c.has_meta("orbite"):
		(c.get_meta("orbite") as Tween).kill()
		c.remove_meta("orbite")
	demasquer(c)
	var l = c.get_node_or_null("Lumiere")
	if l:
		c.remove_child(l)
		l.queue_free()


## Un trait de lumière au bord du cercle, et l'éclat final. dessin(calque) est rappelé à chaque pas.
static func _lumiere(c: Control) -> Control:
	var l := Control.new()
	l.name = "Lumiere"
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.top_level = true   # hors du masque et de la mise en page
	l.z_index = 1
	c.add_child(l)
	return l


## « Lever ». c : le contrôle à découvrir ; cadre() → son rectangle à l'écran ; depuis : point touché.
static func ouvrir(c: Control, cadre: Callable, depuis: Vector2) -> Tween:
	arreter(c)
	var m := masquer(c)
	var l := _lumiere(c)
	var e := {"r": 0.0, "a": 0.0, "o": Vector2.ZERO}
	l.draw.connect(func():
		if e.a > 0.0 and e.r > 1.0:
			l.draw_arc(e.o, e.r, 0.0, TAU, 128, Color(Kit.LIMBE, e.a), 4.0, true))
	var pas := func(t: float):
		var r: Rect2 = cadre.call()
		var loin := 0.0
		for k in [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y)]:
			loin = maxf(loin, depuis.distance_to(k))
		e.r = loin * t
		e.o = depuis
		e.a = clampf((1.0 - t) * 2.2, 0.0, 1.0)
		m.set_shader_parameter("centre", c.get_global_transform().affine_inverse() * depuis)
		m.set_shader_parameter("rayon", e.r)
		l.queue_redraw()
	pas.call(0.0)
	var tw := c.create_tween()
	c.set_meta("orbite", tw)
	tw.tween_method(pas, 0.0, 1.0, LEVER).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(arreter.bind(c))
	return tw


## « Éclipse ». apres() est appelée une fois la fenêtre cachée.
static func fermer(c: Control, cadre: Callable, apres: Callable) -> Tween:
	arreter(c)
	var m := masquer(c, true)
	var l := _lumiere(c)
	var e := {"t": 0.0, "eclat": 0.0}
	l.draw.connect(func():
		var r: Rect2 = cadre.call()
		var mil := r.get_center()
		var R := r.size.length() * 0.5 + 6.0
		if e.eclat > 0.0:   # l'éclat qui reste au bord
			var p := Vector2(r.end.x - 10.0, mil.y)
			var q: float = 15.0 * sin(PI * e.eclat)
			l.draw_circle(p, q * 1.7, Color(Kit.LIMBE, 0.35), true, -1.0, true)
			l.draw_circle(p, q, Color.WHITE, true, -1.0, true)
			return
		var o := Vector2(lerpf(r.position.x - R - 4.0, mil.x, e.t), mil.y)
		var x := clampf((r.size.y * 0.5) / R, 0.0, 1.0)   # le bord de l'ombre, seulement devant la fenêtre
		var d := o.x + R * cos(asin(x))
		if d > r.position.x and o.x + R < r.end.x + 60.0:
			l.draw_arc(o, R, -asin(x), asin(x), 72, Color.WHITE, 4.0, true))
	var pas := func(t: float):
		var r: Rect2 = cadre.call()
		var R := r.size.length() * 0.5 + 6.0
		var mil := r.get_center()
		e.t = t
		m.set_shader_parameter("centre", c.get_global_transform().affine_inverse() * Vector2(lerpf(r.position.x - R - 4.0, mil.x, t), mil.y))
		m.set_shader_parameter("rayon", R)
		l.queue_redraw()
	pas.call(0.0)
	var tw := c.create_tween()
	c.set_meta("orbite", tw)
	tw.tween_method(pas, 0.0, 1.0, ECLIPSE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(func(t: float): e.eclat = t; l.queue_redraw(), 0.001, 1.0, 0.24)
	tw.tween_callback(func():
		arreter(c)
		apres.call())
	return tw


## « Orbite avant » (sens 1) ou « Orbite arrière » (sens -1) : sort s'en va, entre arrive.
static func tourner(sort: Control, entre: Control, sens: int) -> Tween:
	for c in [sort, entre]:
		c.offset_transform_enabled = true
		c.offset_transform_pivot_ratio = PIVOT
	var tw := entre.create_tween().set_parallel(true)
	var avant := sens > 0
	var ds := 0.56 if avant else 0.48
	tw.tween_property(sort, "offset_transform_rotation", deg_to_rad(-15.0 if avant else 13.0), ds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(sort, "offset_transform_scale", Vector2.ONE * (1.1 if avant else 0.7), ds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(sort, "modulate:a", 0.0, ds * 0.8)
	entre.offset_transform_rotation = deg_to_rad(17.0 if avant else -17.0)
	entre.offset_transform_scale = Vector2.ONE * (0.86 if avant else 1.28)
	entre.modulate.a = 0.0
	var de := AVANT if avant else ARRIERE
	var a := 0.12 if avant else 0.06
	var tr := Tween.TRANS_EXPO if avant else Tween.TRANS_CUBIC
	tw.tween_property(entre, "offset_transform_rotation", 0.0, de).set_delay(a).set_trans(tr).set_ease(Tween.EASE_OUT)
	tw.tween_property(entre, "offset_transform_scale", Vector2.ONE, de).set_delay(a).set_trans(tr).set_ease(Tween.EASE_OUT)
	tw.tween_property(entre, "modulate:a", 1.0, de * 0.6).set_delay(a)
	return tw


## Mouvement d'un élément : arrête le précédent, remet l'élément droit, puis l'anime.
static func elan(c: Control, droit := true) -> Tween:
	if c.has_meta("elan"):
		(c.get_meta("elan") as Tween).kill()
	c.offset_transform_enabled = true
	if droit:
		c.offset_transform_rotation = 0.0
		c.offset_transform_scale = Vector2.ONE
	var tw := c.create_tween().set_parallel(true)
	c.set_meta("elan", tw)
	return tw


## Fondu d'un voile ; il remplace celui qui était en cours.
static func voiler(v: CanvasItem, a: float, duree: float) -> void:
	if v.has_meta("fondu"):
		(v.get_meta("fondu") as Tween).kill()
	var tw := v.create_tween()
	v.set_meta("fondu", tw)
	tw.tween_property(v, "modulate:a", a, duree)


## « Horizon » : chaque ligne arrive en arc. sens 1 : d'en bas ; -1 : d'en haut.
static func monter(boite: Control, sens: int) -> void:
	var i := 0
	for l in boite.get_children():
		if l is Control:
			var tw := elan(l)
			l.offset_transform_position = Vector2(-44.0, 58.0 * sens)
			l.offset_transform_rotation = deg_to_rad(3.5 * sens)
			l.modulate.a = 0.0
			for p in [["offset_transform_position", Vector2.ZERO], ["offset_transform_rotation", 0.0], ["modulate:a", 1.0]]:
				tw.tween_property(l, p[0], p[1], HORIZON).set_delay(0.038 * i).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			i += 1


## Contenu qui se lève, un élément après l'autre (à l'ouverture d'une fenêtre).
static func lever_contenu(elements: Array, attente := 0.19) -> void:
	var i := 0
	for c in elements:
		if c is Control and c.visible:
			var tw := elan(c)
			c.offset_transform_position = Vector2(0.0, 40.0)
			c.modulate.a = 0.0
			var d := attente + 0.048 * mini(i, 12)
			tw.tween_property(c, "offset_transform_position", Vector2.ZERO, 0.62).set_delay(d).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			tw.tween_property(c, "modulate:a", 1.0, 0.4).set_delay(d)
			i += 1


## Texte qui change : la nouvelle phrase se lève.
static func dire(l: Label, t: String, reduit: bool) -> void:
	if l.text == t:
		return
	l.text = t
	if reduit or not l.is_inside_tree():
		return
	var tw := elan(l)
	l.offset_transform_position = Vector2(0.0, 22.0)
	l.modulate.a = 0.0
	tw.tween_property(l, "offset_transform_position", Vector2.ZERO, 0.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 1.0, 0.35)


## Ferme une fenêtre : hote est cachée tout de suite (le jeu la tient pour fermée et reprend la
## main) ; son contenu joue l'éclipse à la même place, dans un calque sans souris ni clavier.
static func eclipser(hote: Control, contenu: Control, cadre: Callable, voile: CanvasItem) -> void:
	_detacher(hote, contenu)
	voiler(voile, 0.0, ECLIPSE)
	fermer(contenu, cadre, revenir.bind(hote))


## « Plongée » : le contenu passe derrière nous, la ville est devant (fermer Gestion pour y agir).
static func plonger(hote: Control, contenu: Control, voile: CanvasItem) -> void:
	_detacher(hote, contenu)
	voiler(voile, 0.0, PLONGEE)
	var tw := elan(contenu)
	contenu.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	tw.tween_property(contenu, "offset_transform_scale", Vector2(1.35, 1.35), PLONGEE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(contenu, "modulate:a", 0.0, PLONGEE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(revenir.bind(hote))


static func _detacher(hote: Control, contenu: Control) -> void:
	revenir(hote)
	var f := Control.new()
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	f.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	f.theme = hote.theme   # sinon le contenu perd ses polices et ses contours le temps de partir
	hote.get_parent().add_child(f)
	hote.get_parent().move_child(f, hote.get_index() + 1)
	hote.set_meta("fantome", f)
	arreter(contenu)
	for c in hote.get_children():
		hote.remove_child(c)
		f.add_child(c)
	hote.visible = false


## Fin de l'éclipse, ou fenêtre rouverte avant : le contenu revient dans sa fenêtre.
static func revenir(hote: Control) -> void:
	if not hote.has_meta("fantome"):
		return
	var f: Control = hote.get_meta("fantome")
	hote.remove_meta("fantome")
	for c in f.get_children():
		if c is Control:
			arreter(c)
			if c.has_meta("fondu"):
				(c.get_meta("fondu") as Tween).kill()
			if c.has_meta("elan"):
				(c.get_meta("elan") as Tween).kill()
				c.offset_transform_scale = Vector2.ONE
			c.modulate.a = 1.0
		f.remove_child(c)
		hote.add_child(c)
	f.queue_free()


## La fenêtre file au loin (lancement d'une partie).
static func s_eloigner(c: Control, apres: Callable) -> void:
	var tw := elan(c)
	c.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	tw.tween_property(c, "offset_transform_scale", Vector2(0.02, 0.02), 0.52).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	tw.tween_property(c, "modulate:a", 0.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func():
		c.offset_transform_scale = Vector2.ONE
		c.modulate.a = 1.0
		apres.call())
