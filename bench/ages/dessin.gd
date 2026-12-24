extends Node3D
## Image du camp (Âge I) : tente, feu, arbres, buissons, pierre, poissons, personnes, cerfs,
## anneaux de sélection. Lit monde.gd et gens.gd ; n'y change rien.

const Corps := preload("res://bench/ages/corps.gd")
const Monde := preload("res://bench/ages/monde.gd")
const Gens := preload("res://bench/ages/gens.gd")
const MODELES := "res://modeles/age_01/AGE01_%s.gltf"
const TUILE := 48.0                  # arbres regroupés par carrés de… (m)
const TOMBE_A := 10                  # unités coupées avant que l'arbre tombe [PI]
const PRE := 32.0                    # herbe groupée par carrés de… (m)
const TOUFFES := 0.42                # touffes par m² au plus dru [PI]
const FLEURS := [Color(0.95, 0.9, 0.8), Color(0.93, 0.72, 0.2), Color(0.62, 0.42, 0.8), Color(0.85, 0.3, 0.28)]
const HERBE := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
varying vec3 teinte;
void vertex() {
	teinte = COLOR.rgb;
	vec3 ici = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float vent = sin(TIME * 1.7 + ici.x * 0.35 + ici.z * 0.22) + 0.5 * sin(TIME * 3.9 + ici.x * 1.3);
	VERTEX.x += vent * 0.09 * VERTEX.y;
	NORMAL = normalize(vec3(NORMAL.x * 0.35, 1.0, NORMAL.z * 0.35));
}
void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = teinte;
	ROUGHNESS = 1.0;
}
"""
## Feuillage : feuilles peintes sur trois faces, houppier plus sombre en bas ; un arbre collé à la
## caméra s'efface pour ne pas boucher la vue (son ombre reste).
const FEUILLES := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D feuilles : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying float haut;
varying vec3 ici;
varying vec3 sens;
void vertex() {
	ici = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	sens = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	haut = clamp((VERTEX.y - 3.0) / 3.5, 0.0, 1.0);
	float vent = sin(TIME * 1.3 + ici.x * 0.15 + ici.z * 0.11) * 0.03 * max(VERTEX.y - 2.5, 0.0);
	VERTEX.x += vent;
	VERTEX.z += vent * 0.6;
}
void fragment() {
	if (!IN_SHADOW_PASS) {
		float pres = smoothstep(7.0, 13.0, -VERTEX.z);
		if (pres < fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))))) {
			discard;
		}
	}
	vec3 p = pow(abs(sens), vec3(4.0));
	p /= p.x + p.y + p.z;
	vec3 f = texture(feuilles, ici.zy * 0.42).rgb * p.x + texture(feuilles, ici.xz * 0.42).rgb * p.y + texture(feuilles, ici.xy * 0.42).rgb * p.z;
	float clair = dot(f, vec3(0.3, 0.6, 0.1));
	vec3 c = COLOR.rgb * mix(0.5, 1.15, haut) * mix(0.55, 1.4, smoothstep(0.2383, 0.2789, clair));
	c = mix(c, c * vec3(1.15, 1.1, 0.7), haut * 0.35);
	ALBEDO = c;
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
	BACKLIGHT = c * 0.35;
}
"""
const CHOIX := Color(0.93, 0.98, 1.0)
const ALLER := Color(0.55, 0.95, 0.62)
const AGIR := Color(1.0, 0.76, 0.36)

var camp
var _t := 0.0
var _figures := {}                   # personne → Figure
var _anneaux := {}
var _cerfs: Array = []
var _arbres := {}                    # ressource → [multimesh près, multimesh loin, rang, position, couleur]
var _objets := {}                    # buissons, pierres, poissons
var _troncs := {}                    # arbres à terre
var _herbe: Array[ArrayMesh] = []
var _feuilles: ShaderMaterial
var _arbre0: Mesh                    # arbre de près, puis de loin
var _arbre1: Mesh
var _lances: Array[MeshInstance3D] = []
var _feu: OmniLight3D
var _repere: MeshInstance3D          # là où l'ordre a été donné
var _repere_t := 1.0
var _repere_r := 1.0
var _cible: MeshInstance3D           # ce que la souris vise, ou la chose choisie


func preparer(c) -> void:
	camp = c
	name = "Dessin"
	_camp()
	_ressources()
	for p in camp.gens.gens:
		var f := Corps.Figure.new(p.femme, p.n)
		add_child(f)
		_figures[p.n] = f
		_anneaux[p.n] = _anneau(0.47, 0.055, CHOIX)
	for a in camp.monde.animaux:
		var k := Corps.Cerf.new(a.male, a.n)
		add_child(k)
		if a.mort:
			k.poser(0.0, 0.0, false, true, 10.0)
			k.visible = camp.monde.gisements.has(a.gisement)
		_cerfs.append(k)
	_repere = _anneau(1.0, 0.13, ALLER)
	_cible = _anneau(1.0, 0.05, CHOIX)


func _maille(nom: String) -> Mesh:
	var n: Node = load(MODELES % nom).instantiate()
	var m: Mesh = null
	for e in n.find_children("*", "MeshInstance3D", true, false):
		m = e.mesh
	n.free()
	for s in m.get_surface_count():
		var f := m.surface_get_material(s) as StandardMaterial3D
		if f and f.resource_name == "feuillage":   # même vert que les arbres
			f.albedo_color = Color(0.5, 0.56, 0.34)
	return m


func _poser(maille: Mesh, p: Vector2, tour := 0.0, ech := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = maille
	mi.position = Vector3(p.x, camp.hauteur(p), p.y)
	mi.rotation.y = tour
	mi.scale = Vector3.ONE * ech
	add_child(mi)
	return mi


# --- Le camp -----------------------------------------------------------------------------

func _camp() -> void:
	_poser(_maille("GRANDE_TENTE"), camp.monde.site)
	var f := Node3D.new()
	var p: Vector2 = camp.monde.site + Monde.FEU
	f.position = Vector3(p.x, 0.22, p.y)
	add_child(f)
	f.add_child(_particules(34, 0.9, 1.3, 0.72, [Color(1.0, 0.62, 0.2, 0.0), Color(1.0, 0.45, 0.1, 0.8), Color(0.9, 0.18, 0.03, 0.55), Color(0.4, 0.04, 0.01, 0.0)], true))
	f.add_child(_particules(16, 5.0, 1.0, 1.5, [Color(0.4, 0.38, 0.37, 0.0), Color(0.45, 0.44, 0.44, 0.17), Color(0.6, 0.6, 0.62, 0.08), Color(0.7, 0.7, 0.72, 0.0)], false))
	_feu = OmniLight3D.new()
	_feu.light_color = Color(1.0, 0.56, 0.24)
	_feu.omni_range = 19.0
	_feu.omni_attenuation = 1.3
	_feu.position.y = 1.3
	_feu.shadow_enabled = true
	f.add_child(_feu)


func _particules(nb: int, duree: float, vitesse: float, taille: float, couleurs: Array, flamme: bool) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.amount = nb
	g.lifetime = duree
	g.preprocess = duree
	g.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 12, 8))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.3 if flamme else 0.2
	pm.direction = Vector3(0, 1, 0) if flamme else Vector3(0.25, 1, 0.1)
	pm.spread = 9.0
	pm.initial_velocity_min = vitesse * 0.7
	pm.initial_velocity_max = vitesse * 1.3
	pm.gravity = Vector3(0, 0.6, 0) if flamme else Vector3(0.12, 0.05, 0.05)
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.2, 0.6, 1.0])
	gr.colors = PackedColorArray(couleurs)
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	pm.color_ramp = gt
	var cu := Curve.new()
	cu.max_value = 3.0
	cu.add_point(Vector2(0.0, 0.7 if flamme else 0.4))
	cu.add_point(Vector2(1.0, 0.15 if flamme else 2.6))
	var ct := CurveTexture.new()
	ct.curve = cu
	pm.scale_curve = ct
	g.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(taille, taille * (1.35 if flamme else 1.0))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if flamme else BaseMaterial3D.BLEND_MODE_MIX
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	var rond := Gradient.new()
	rond.set_color(0, Color.WHITE)
	rond.set_color(1, Color(1, 1, 1, 0))
	var tx := GradientTexture2D.new()
	tx.gradient = rond
	tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = Vector2(0.5, 0.5)
	tx.fill_to = Vector2(0.5, 0.0)
	tx.width = 64
	tx.height = 64
	m.albedo_texture = tx
	q.material = m
	g.draw_pass_1 = q
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return g


# --- Herbe et feuillages -------------------------------------------------------------------

## Vert d'un arbre, plus profond que dans la ville : une forêt que personne n'a taillée [PI].
static func vert(ton: float) -> Color:
	return Color(0.105 * ton * ton, 0.17 * ton, 0.055 * ton)


## Arbre de la ville, avec le feuillage du camp.
func _arbre(m: Mesh) -> Mesh:
	var a: ArrayMesh = m.duplicate()
	for s in a.get_surface_count():
		var f := a.surface_get_material(s) as ShaderMaterial
		if f and "leaf_wp" in f.shader.code:
			if _feuilles == null:
				var sh := Shader.new()
				sh.code = FEUILLES
				_feuilles = ShaderMaterial.new()
				_feuilles.shader = sh
				_feuilles.set_shader_parameter("feuilles", load("res://modeles/age_01/tex_feuillage.jpg"))
			a.surface_set_material(s, _feuilles)
	return a


## Une touffe : sept brins recourbés, plus clairs à la pointe ; ou une fleur sur sa tige.
func _touffe(fleur: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := func(pts: Array, cols: Array) -> void:
		for k in 3:
			st.set_color(cols[k])
			st.set_normal(Vector3.UP)
			st.add_vertex(pts[k])
	var bas := Color(0.045, 0.062, 0.014)
	var haut := Color(0.15, 0.19, 0.05)
	for k in 3 if fleur else 7:
		var a := k * 2.4
		var d := Vector3(cos(a), 0, sin(a))
		var pied := d * (0.05 + 0.045 * k)
		var l := Vector3(-d.z, 0, d.x) * 0.021
		var h := 0.17 + 0.05 * fposmod(k * 1.7, 2.0)
		var milieu := pied + d * 0.035 + Vector3.UP * h * 0.6
		var pointe := pied + d * 0.12 + Vector3.UP * h
		var c := bas.lerp(haut, 0.6)
		if fleur:   # la teinte de l'instance colore les pétales : ici, presque blanc
			var o := pied + Vector3.UP * (h + 0.1)
			for j in 5:
				var b := TAU * j / 5.0
				tri.call([o, o + Vector3(cos(b), 0.35, sin(b)) * 0.055, o + Vector3(cos(b + 1.1), 0.35, sin(b + 1.1)) * 0.055], [Color(0.75, 0.75, 0.75), Color.WHITE, Color.WHITE])
			continue
		tri.call([pied - l, pied + l, milieu + l * 0.7], [bas, bas, c])
		tri.call([pied - l, milieu + l * 0.7, milieu - l * 0.7], [bas, c, c])
		tri.call([milieu - l * 0.7, milieu + l * 0.7, pointe], [c, c, haut])
	return st.commit()


## Pose les carrés d'herbe calculés par camp._calcul_prairie.
func semer(bande: Array) -> void:
	if _herbe.is_empty():
		var sh := Shader.new()
		sh.code = HERBE
		var m := ShaderMaterial.new()
		m.shader = sh
		for f in [false, true]:
			var me := _touffe(f)
			me.surface_set_material(0, m)
			_herbe.append(me)
	for c in bande:
		for k in 2:
			var b: PackedFloat32Array = c[1 + k]
			if b.is_empty():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = _herbe[k]
			@warning_ignore("integer_division")
			mm.instance_count = b.size() / 16
			mm.buffer = b
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.position = Vector3(c[0].x, 0.0, c[0].y)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 105.0
			mi.visibility_range_end_margin = 12.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			mi.add_to_group("herbe_pente")   # suit le réglage « Herbe » et la qualité automatique
			add_child(mi)


# --- Ressources --------------------------------------------------------------------------

func _ressources() -> void:
	var bacs := {}
	var baies := _maille("BUISSON_BAIES")
	var pierre := _maille("PIERRE")
	_arbre0 = _arbre(camp._tree0)
	_arbre1 = _arbre(camp._tree1)
	for g in camp.monde.gisements.values():
		match g.genre:
			"arbre":
				var cle := Vector2i(floori(g.pos.x / TUILE), floori(g.pos.y / TUILE))
				if not bacs.has(cle):
					bacs[cle] = [[], [] as Array[Transform3D], [] as Array[Color]]
				var y: float = camp.hauteur(g.pos) - 0.1
				bacs[cle][0].append(g)
				bacs[cle][1].append(Transform3D(Basis(Vector3.UP, g.rot).scaled(Vector3.ONE * float(g.ech)), Vector3(g.pos.x, y, g.pos.y)))
				bacs[cle][2].append(vert(g.ton))
			"baies":
				_objets[g.n] = _poser(baies, g.pos, g.rot, g.ech)
			"pierre":
				_objets[g.n] = _poser(pierre, g.pos, g.rot, g.ech)
				_tailler(g)
			"poisson":
				_objets[g.n] = _banc(g)
	for cle in bacs:
		var b: Array = bacs[cle]
		var pres: MultiMeshInstance3D = camp._make_mmi(_arbre0, null, b[1], b[2], 0.0, 130.0, true, "Arbres")
		var loin: MultiMeshInstance3D = camp._make_mmi(_arbre1, null, b[1], b[2], 130.0, 1100.0, false, "ArbresLoin")
		add_child(pres)
		add_child(loin)
		for i in b[0].size():
			var g: Dictionary = b[0][i]
			_arbres[g.n] = [pres.multimesh, loin.multimesh, i, b[1][i], b[2][i]]
			if g.reste <= g.max - TOMBE_A:
				_abattre(g, true)


## L'arbre bascule, à l'opposé du camp ; il reste une souche.
func _abattre(g: Dictionary, deja := false) -> void:
	if _troncs.has(g.n) or not _arbres.has(g.n):
		return
	var a: Array = _arbres[g.n]
	var xf: Transform3D = a[3]
	for k in 2:
		(a[k] as MultiMesh).set_instance_transform(a[2], Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), xf.origin))
	_poser(_maille_souche(), g.pos, g.rot, clampf(float(g.ech), 0.8, 1.3))
	var couleurs: Array[Color] = [a[4]]
	var un: Array[Transform3D] = [Transform3D(xf.basis, Vector3.ZERO)]
	var pivot := Node3D.new()
	pivot.position = xf.origin + Vector3(0, 0.3, 0)
	pivot.add_child(camp._make_mmi(_arbre0, null, un, couleurs, 0.0, 0.0, true, "Tronc"))
	add_child(pivot)
	_troncs[g.n] = pivot
	var d: Vector2 = (g.pos - camp.monde.site as Vector2).normalized().rotated(sin(g.n * 1.7) * 0.6)
	var axe := Vector3(d.y, 0.0, -d.x)      # horizontal, à angle droit de la chute
	var fin := deg_to_rad(83.0)
	if deja:
		pivot.basis = Basis(axe, fin)
		return
	var tw := pivot.create_tween()
	tw.tween_method(func(x: float): pivot.basis = Basis(axe, x), 0.0, fin, 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_method(func(x: float): pivot.basis = Basis(axe, x), fin, fin - 0.05, 0.12)
	tw.tween_method(func(x: float): pivot.basis = Basis(axe, x), fin - 0.05, fin, 0.16)


var _souche: Mesh


func _maille_souche() -> Mesh:
	if _souche == null:
		_souche = _maille("SOUCHE")
	return _souche


func _tailler(g: Dictionary) -> void:
	_objets[g.n].scale = Vector3.ONE * float(g.ech) * (0.5 + 0.5 * float(g.reste) / float(g.max))


## Ombres de poissons sous la surface ; de temps en temps, l'un d'eux saute.
func _banc(g: Dictionary) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(g.pos.x, camp.WATER_Y, g.pos.y)
	add_child(n)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.03, 0.06, 0.08, 0.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.3
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = 10
	s.rings = 5
	for k in 7:
		var o := MeshInstance3D.new()
		o.mesh = s
		o.material_override = m
		o.scale = Vector3(0.17, 0.05, 0.62)
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(o)
	var saut := MeshInstance3D.new()
	saut.mesh = Corps._objet("poisson")
	saut.name = "Saut"
	n.add_child(saut)
	var rond := _anneau(0.8, 0.05, Color(0.85, 0.93, 0.97, 0.6))
	rond.name = "Rond"
	rond.reparent(n, false)
	rond.visible = true
	return n


func _nager(g: Dictionary, n: Node3D) -> void:
	for k in 7:
		var a: float = _t * (0.55 + 0.07 * k) * (1.0 if k % 2 == 0 else -1.0) + k * 0.9 + g.n
		var r := 0.45 + 0.2 * k
		var o: Node3D = n.get_child(k)
		o.position = Vector3(cos(a) * r, 0.03, sin(a) * r)
		o.rotation.y = -a if k % 2 == 0 else PI - a
	var c := fposmod(_t * 0.23 + g.n * 0.37, 1.0)
	var saut: Node3D = n.get_node("Saut")
	var x := c / 0.17
	saut.visible = x < 1.0
	if saut.visible:
		saut.position = Vector3(lerpf(-0.6, 0.6, x), sin(x * PI) * 0.75, 0.2)
		saut.rotation = Vector3(0, 0, cos(x * PI) * 1.0)
	var rond: MeshInstance3D = n.get_node("Rond")
	var y := clampf((c - 0.15) / 0.5, 0.0, 1.0)
	rond.position = Vector3(0.6, 0.05, 0.2)
	rond.scale = Vector3.ONE * (0.3 + y * 1.6)
	rond.transparency = clampf(0.25 + y, 0.0, 1.0)


# --- Anneaux au sol ------------------------------------------------------------------------

func _anneau(r: float, large: float, col: Color) -> MeshInstance3D:
	var v := PackedVector3Array()
	var i := PackedInt32Array()
	for k in 40:
		var a := TAU * k / 40.0
		v.append(Vector3(cos(a) * r, 0, sin(a) * r))
		v.append(Vector3(cos(a) * (r + large), 0, sin(a) * (r + large)))
		var s := k * 2
		var t := (k + 1) % 40 * 2
		i.append_array([s, s + 1, t, t, s + 1, t + 1])
	var tab := []
	tab.resize(Mesh.ARRAY_MAX)
	tab[Mesh.ARRAY_VERTEX] = v
	tab[Mesh.ARRAY_INDEX] = i
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tab)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	me.surface_set_material(0, m)
	var mi := MeshInstance3D.new()
	mi.mesh = me
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi


## Repère d'ordre : l'anneau se referme sur le point ou sur la chose visée.
func reperer(p: Vector2, rayon := 0.75, agir := false) -> void:
	_repere.position = Vector3(p.x, maxf(camp.hauteur(p), camp.WATER_Y) + 0.12, p.y)
	_repere_t = 0.0
	_repere_r = rayon
	(_repere.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = AGIR if agir else ALLER


## Rayon au sol de ce que l'on vise.
static func rayon(genre: String) -> float:
	return {"arbre": 1.0, "baies": 1.8, "pierre": 1.9, "poisson": 2.0, "viande": 1.3, "cerf": 1.1, "tente": 5.3}.get(genre, 1.0)


func evenement(quoi: String, d: Dictionary) -> void:
	match quoi:
		"pris":
			if d.g.genre == "arbre" and d.g.reste <= d.g.max - TOMBE_A:
				_abattre(d.g)
			elif d.g.genre == "pierre":
				_tailler(d.g)
		"fini":
			var g: Dictionary = d.g
			match g.genre:
				"arbre":
					if _troncs.has(g.n):
						_troncs[g.n].queue_free()
						_troncs.erase(g.n)
					_arbres.erase(g.n)
				"baies":
					_objets[g.n].mesh = _maille("BUISSON_VIDE")
				"viande":
					_cerfs[int(g.animal) - 1].visible = false
				_:
					_objets[g.n].queue_free()
					_objets.erase(g.n)


# --- À chaque image ------------------------------------------------------------------------

func montrer(dt: float) -> void:
	_t += dt
	for p in camp.gens.gens:
		_personne(p, dt)
	var pres: float = camp.dist * 2.2 + 60.0
	for k in _cerfs.size():
		var a: Dictionary = camp.monde.animaux[k]
		var c: Node3D = _cerfs[k]
		if a.pos.distance_to(camp.vise) > pres:
			continue
		c.position = Vector3(a.pos.x, camp.hauteur(a.pos), a.pos.y)
		c.rotation.y = a.cap
		c.poser(_t, a.vitesse, fposmod(_t * 0.07 + k * 0.31, 1.0) < 0.7, a.mort, dt)
	for n in _objets:
		var g: Dictionary = camp.monde.gisements.get(n, {})
		if g.get("genre", "") == "poisson" and g.pos.distance_to(camp.vise) < pres:
			_nager(g, _objets[n])
	_voler()
	_feu.light_energy = lerpf(0.9, 3.4, camp._night) * (1.0 + 0.12 * sin(_t * 11.0) + 0.1 * sin(_t * 17.3))
	_montrer_choix()


func _personne(p, dt: float) -> void:
	var f = _figures[p.n]
	f.position = Vector3(p.pos.x, maxf(camp.hauteur(p.pos), camp.WATER_Y - 0.25), p.pos.y)
	f.rotation.y = p.cap
	var geste := "marche" if p.vitesse > 0.4 else ""
	var outil := ""
	var t := _t
	var info: Dictionary = Monde.GENRES.get(p.genre(), {})
	match p.etat:
		"travail":
			geste = info.geste
			outil = "" if p.genre() == "viande" else info.outil
		"vers":
			outil = "" if p.genre() == "viande" else info.outil
		"chasse":
			outil = "lance"
			if p.vitesse <= 0.4 and p.temps > 0.0:   # le jet part à la fin du temps d'attente
				geste = "lance"
				t = (p.temps / Gens.JET_S + 0.6) / 0.8 - f._phase
				if p.temps < 0.35:
					outil = ""
	f.tenir(outil)
	f.porter(Monde.GENRES[p.porte].charge if p.charge > 0 and p.etat in ["retour", "marche", "repos"] else "")
	if dt > 0.0:
		f.poser(geste, t, p.vitesse, dt)


func _voler() -> void:
	var en_l_air: Array = camp.gens.lances
	while _lances.size() < en_l_air.size():
		var m := MeshInstance3D.new()
		m.mesh = Corps._objet("lance")
		add_child(m)
		_lances.append(m)
	for k in _lances.size():
		_lances[k].visible = k < en_l_air.size()
		if k >= en_l_air.size():
			continue
		var l: Dictionary = en_l_air[k]
		var but: Vector2 = camp.monde.animal(l.animal).pos
		var x := clampf(l.t / Gens.VOL_S, 0.0, 1.0)
		var q := func(u: float) -> Vector3:
			var s: Vector2 = (l.de as Vector2).lerp(but, u)
			return Vector3(s.x, camp.hauteur(s) + lerpf(1.6, 0.9, u) + sin(u * PI) * 0.7, s.y)
		var ici: Vector3 = q.call(x)
		_lances[k].position = ici
		var apres: Vector3 = q.call(x + 0.05)
		if ici.distance_to(apres) > 0.01:
			_lances[k].look_at_from_position(ici, ici * 2.0 - apres)   # pointe vers +Z


func _montrer_choix() -> void:
	var cmd = camp.commandes
	if cmd == null:
		return
	for p in camp.gens.gens:
		var a: MeshInstance3D = _anneaux[p.n]
		var choisi: bool = p in cmd.choix
		a.visible = choisi or cmd.survol.get("personne") == p
		a.transparency = 0.0 if choisi else 0.55
		a.position = _figures[p.n].position + Vector3(0, 0.07, 0)
	var o: Dictionary = cmd.objet if not cmd.objet.is_empty() else (cmd.survol if cmd.survol.has("genre") else {})
	_cible.visible = not o.is_empty()
	if not o.is_empty():
		var q: Vector2 = cmd.place_objet(o)
		var r := rayon(o.genre)
		_cible.position = Vector3(q.x, maxf(camp.hauteur(q), camp.WATER_Y) + 0.1, q.y)
		_cible.scale = Vector3(r, 1.0, r)
		_cible.transparency = 0.0 if o == cmd.objet else 0.5
	_repere_t += get_process_delta_time()
	_repere.visible = _repere_t < 0.55
	var x := clampf(_repere_t / 0.55, 0.0, 1.0)
	_repere.scale = Vector3.ONE * lerpf(_repere_r * 1.5, _repere_r * 0.75, ease(x, 0.4))
	_repere.transparency = smoothstep(0.55, 1.0, x)


# --- Portraits ----------------------------------------------------------------------------

## Visage de chaque personne, photographié une fois. Rend n° → texture (rien sans écran).
func portraits() -> Dictionary:
	var out := {}
	if DisplayServer.get_name() == "headless":
		return out
	var vues := []
	for p in camp.gens.gens:
		var v := SubViewport.new()
		v.size = Vector2i(192, 192)
		v.own_world_3d = true
		v.transparent_bg = true
		v.msaa_3d = Viewport.MSAA_4X
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var f := Corps.Figure.new(p.femme, p.n)
		v.add_child(f)
		f.poser("", 0.0, 0.0, 1.0)
		f.sk.set_bone_pose_rotation(Corps.TETE, Quaternion.IDENTITY)
		var cam := Camera3D.new()
		cam.fov = 24.0
		v.add_child(cam)
		var h: float = 1.6 * f.sk.scale.y
		cam.look_at_from_position(Vector3(0.42, h + 0.1, 1.45), Vector3(0, h, 0))
		var l := DirectionalLight3D.new()
		l.rotation_degrees = Vector3(-32, 48, 0)
		l.light_color = Color(1.0, 0.9, 0.78)
		l.light_energy = 1.5
		v.add_child(l)
		var e := Environment.new()
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color(0, 0, 0, 0)
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color(0.6, 0.68, 0.85)
		e.ambient_light_energy = 0.75
		cam.environment = e
		add_child(v)
		vues.append([p.n, v])
	for _k in 3:
		await RenderingServer.frame_post_draw
	for e in vues:
		out[e[0]] = ImageTexture.create_from_image(e[1].get_texture().get_image())
		e[1].queue_free()
	return out
