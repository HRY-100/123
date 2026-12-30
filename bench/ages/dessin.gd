extends Node3D
## Image du camp, puis du village de l'Âge II : tente, feu, arbres, buissons, pierre, poissons, personnes, bêtes,
## bâtiments et chantiers, cultures, pillards, anneaux de sélection. Lit monde.gd, gens.gd, village.gd et combat.gd ;
## n'y change rien.

const Corps := preload("res://bench/ages/corps.gd")
const Monde := preload("res://bench/ages/monde.gd")
const Gens := preload("res://bench/ages/gens.gd")
const Combat := preload("res://bench/ages/combat.gd")
const Age := preload("res://bench/ages/age1.gd")
const Age2 := preload("res://bench/ages/age2.gd")
const Age3 := preload("res://bench/ages/age3.gd")
const Age4 := preload("res://bench/ages/age4.gd")
const Age5 := preload("res://bench/ages/age5.gd")
const Age6 := preload("res://bench/ages/age6.gd")
const Age7 := preload("res://bench/ages/age7.gd")
const Village := preload("res://bench/ages/village.gd")
const Chemins := preload("res://bench/ages/dessin_routes.gd")
const Armee := preload("res://bench/ages/dessin_armee.gd")
const Zones := preload("res://bench/ages/dessin_zones.gd")
const Foire := preload("res://bench/ages/dessin_foire.gd")
const Industrie := preload("res://bench/ages/dessin_industrie.gd")
const Vapeur := preload("res://bench/ages/dessin_vapeur.gd")
const DesEquipes := preload("res://bench/ages/dessin_equipes.gd")
const Repaire := preload("res://bench/ages/repaire.gd")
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
const REFUS := Color(1.0, 0.3, 0.24)
const FERTILE := Color(0.62, 0.86, 0.3)
## Plants : rangs, plants par rang, premier rang, écart entre les rangs, demi-longueur, hauteur du sillon.
const PARCELLE := [10, 15, -4.05, 0.9, 4.1, 0.12]
const CHAMP := [14, 17, -4.225, 0.65, 4.2, 0.2]
const CHARIOT := "age_02/AGE02_CHARIOT"
const ESSIEU := 0.44              # la charrette du premier jour : hauteur de l'essieu, rayon des roues
const REPOS := 0.34               # et sa pente quand ses brancards sont posés par terre (radians)
const ROUE := "age_02/AGE02_ROUE"
const CHARGEMENT := "age_02/AGE02_CHARGEMENT"
const BATEAU := "age_02/AGE02_BATEAU"
const NAVIRE := "age_04/AGE04_NAVIRE"
const VOILURE := "age_04/AGE04_VOILURE"
const PIED_DU_MAT := Vector3(0.0, 0.73, -0.35)   # sur le pont du navire
const LONG_NAVIRE := 9.2
const GALION := "age_05/AGE05_GALION"
const GALION_VOILURE := "age_05/AGE05_GALION_VOILURE"
const MATS_GALION := [[Vector3(0.0, 1.05, 0.0), 1.0], [Vector3(0.0, 1.97, 3.55), 0.8], [Vector3(0.0, 2.3, -3.55), 0.66]]   # pied, taille
const LONG_GALION := 12.6
const MINERAI := "age_05/AGE05_MINERAI"          # les rochers, dès l'Âge V
const CHARBON := "age_05/AGE05_CHARBON"
## Ce que portent les convois des contrats ; la nourriture va dans des sacs.
const CONTRATS := {"bois": "age_05/AGE05_CHARGE_BOIS", "pierre": "age_05/AGE05_CHARGE_FER", "charbon": "age_05/AGE05_CHARGE_CHARBON", "petrole": Vapeur.CHARGE}
const AILES := "age_04/AGE04_AILES"
const MOYEU := Vector3(0.0, 6.55, 2.95)          # du moulin, où tournent ses ailes
const VEINE := 2.6                    # terre nue autour d'un gisement de charbon (m)
const PORTE_FERMEE := 14.0            # une porte de la palissade se ferme quand un pillard est à moins de… (m)
const RAYON_ROUE := 0.55             # rayon du modèle ; sur le chariot, les roues font 1 m

var camp
var routes: Chemins                  # les routes, sur le sol
var armee: Armee                     # machines de siège et repaire des pillards
var zones: Zones                     # les zones, sur le sol
var foire: Foire                     # les étals autour de la Grande Halle
var industrie: Industrie             # la fumée des fabriques et des machines
var vapeur: Vapeur                   # voies ferrées, train, camions, pièces qui bougent à la mine et au puits
var equipes: DesEquipes               # pompes, ambulances, tombereaux, incendies, ordures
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
var _batis := {}                     # bâtiment → {noeud, etape, pousse, epi}
var _mailles := {}                   # modèles déjà lus
var _carres := {}                    # herbe : coin du carré → [touffes, fleurs, leurs places d'origine]
var _cordes := {}                    # personne → corde de la bête qu'elle mène
var _zones: Array[MeshInstance3D] = []     # terres fertiles, montrées avec C1
var _marques: Array[MeshInstance3D] = []   # chèvres à capturer, montrées avec B1
var _projet: MeshInstance3D          # bâtiment que l'on s'apprête à poser
var _projet_type := ""
var _projet_voile: StandardMaterial3D
var _lignes: Array = []              # palissade que l'on trace : longueurs qui conviennent, puis les autres ; portes de même
var _a_tondre := {}                  # carrés d'herbe à refaire à la prochaine image
var _attelages := {}                 # personne → {noeud, roues, charge, chevre, pos, cap}
var _mouillages := {}                # chantier naval → où se tiennent ses navires et ses galions : [lieu, cap, longueur]
var _convois := {}                   # caravane → {marchand, chars} ; navire → {noeud, voiles, couche} ; explorateur : seul
var _veines: Array[Node3D] = []      # gisements de charbon et de pétrole
var _bateaux := {}                   # personne → son bateau
var _pillards := {}                  # pillard → Figure
var _tombes: Array = []              # corps à terre, qui disparaissent peu à peu
var _ranges := {}                    # bâtiment → chariots et bateaux qui attendent là
var _feu: OmniLight3D            # allumé quand la grande tente est debout
var _charrette := {}             # celle du premier jour : noeud, corps, roues, charge, pos, tour
var _repere: MeshInstance3D          # là où l'ordre a été donné
var _repere_t := 1.0
var _repere_r := Vector2.ONE
var _cible: MeshInstance3D           # ce que la souris vise, ou la chose choisie
var _cible_formes: Array = []        # l'anneau, puis le cadre carré des bâtiments
var _repere_formes: Array = []


## Derrière la planète, chaque étape laisse passer des images (camp._souffler).
func preparer(c) -> void:
	camp = c
	name = "Dessin"
	routes = Chemins.new()
	add_child(routes)
	routes.preparer(c)
	armee = Armee.new()
	add_child(armee)
	armee.preparer(self)
	zones = Zones.new()
	add_child(zones)
	zones.preparer(c)
	foire = Foire.new()
	add_child(foire)
	foire.preparer(self)
	industrie = Industrie.new()
	add_child(industrie)
	industrie.preparer(self)
	vapeur = Vapeur.new()
	add_child(vapeur)
	vapeur.preparer(self)
	equipes = DesEquipes.new()
	add_child(equipes)
	equipes.preparer(self)
	await camp._souffler()
	if camp.village.monte():
		_camp()
	await camp._souffler()
	await _ressources()
	_veiner()
	await _lire_modeles()
	for b in camp.village.batiments.values():
		_edifier(b)
		await camp._souffler()
	await _nouveaux()
	for f in camp.monde.fertiles:
		var z := _anneau(f.r - 0.35, 0.35, Color(FERTILE, 0.55))
		z.position = Vector3(f.pos.x, camp.hauteur(f.pos) + 0.09, f.pos.y)
		_zones.append(z)
	_repere = _anneau(1.0, 0.13, ALLER)
	_repere_formes = [_repere.mesh, _cadre(0.13, ALLER)]
	_cible = _anneau(1.0, 0.05, CHOIX)
	_cible_formes = [_cible.mesh, _cadre(0.05, CHOIX)]


## Modèles des bâtiments, lus d'avance : pas d'à-coup la première fois que l'on bâtit. Ceux des Âges III à VII
## attendent d'y être.
func _lire_modeles() -> void:
	var l: Array = Age2.BATS_II.values() + Age2.FORMES.values() + [Age2.PORTE]
	if camp.village.age >= 3:
		l += Age3.BATS.values() + Age3.FORMES.values() + [Age3.PORTE] + camp.village.zones.types().map(func(z): return Age3.LOGIS[Age3.ZONES[z].bat])
		armee.lire_modeles()
	if camp.village.age >= 4:
		l += Age4.BATS.values() + Age4.FORMES.values() + (Age5.FORMES.values() if camp.village.age >= 5 else []) + (Age6.FORMES.values() if camp.village.age >= 6 else []) + (Age7.FORMES.values() if camp.village.age >= 7 else [])
		for x in [[4, Age4], [5, Age5], [6, Age6], [7, Age7]].filter(func(a): return a[0] <= camp.village.age):
			for t in x[1].REFAITS:
				l.append(camp.village.refait(t, x[0]))
				if x[1].ETAGES.has(t):
					l.append(camp.village.refait(t, x[0]).merged(x[1].ETAGES[t], true))
		for nom in [NAVIRE, VOILURE, AILES] + Foire.modeles():
			_maille(nom)
	if camp.village.age >= 5:
		l += Age5.BATS.values()
		for x in [[5, Age5], [6, Age6], [7, Age7]].filter(func(a): return a[0] <= camp.village.age):
			for t in x[1].IMMEUBLES:
				l.append(camp.village.refait(t, x[0]).merged(x[1].IMMEUBLES[t], true))
		for nom in [GALION, GALION_VOILURE, MINERAI, CHARBON] + CONTRATS.values().filter(func(m): return m != Vapeur.CHARGE):
			_maille(nom)
	if camp.village.age >= 6:
		l += Age6.BATS.values() + [camp.village.refait("logis", 6).merged(Age6.OUVRIERS.logis, true)] + ([camp.village.refait("logis", 7).merged(Age7.OUVRIERS.logis, true)] if camp.village.age >= 7 else [])
		for nom in Vapeur.modeles() + DesEquipes.modeles():
			_maille(nom)
			await camp._souffler()
	for info in l:
		if not info.has("modele"):
			continue
		await camp._souffler()
		if info.has("clos"):
			_maille(info.clos)
		for nom in [info.modele] + ([info.modele + "_B"] if info.get("varie", false) else []):
			_maille(nom)
			if ResourceLoader.exists(_chemin(nom + "_OS")):
				_maille(nom + "_OS")


## Personnes et bêtes qui n'ont pas encore de corps.
func _nouveaux() -> void:
	for p in camp.gens.gens:
		if not _figures.has(p.n):
			var f := Corps.Figure.new(p.femme, p.n, camp.village.age, false, habit(p))
			add_child(f)
			_figures[p.n] = f
			await camp._souffler()
			if not _anneaux.has(p.n):
				_anneaux[p.n] = _anneau(0.47, 0.055, CHOIX)
	for x in camp.combat.pillards:
		if not _pillards.has(x.n):
			var f := Corps.Figure.new(false, x.n % 6, 1 if camp.village.age < 5 else 5, true)   # à la Renaissance, ils ont laissé les peaux de bêtes
			add_child(f)
			_pillards[x.n] = f
	while _cerfs.size() < camp.monde.animaux.size():
		var a: Dictionary = camp.monde.animaux[_cerfs.size()]
		var k := Corps.Cerf.new(a.espece, a.male, a.n)
		add_child(k)
		if a.mort:
			k.poser(0.0, 0.0, false, true, 10.0)
			k.visible = camp.monde.gisements.has(a.gisement)
		_cerfs.append(k)


## Les vêtements de cette personne : ceux de tout le monde, l'uniforme de son équipe, ou ceux d'un paysan ou d'un citadin installés.
func habit(p) -> String:
	if p.equipe != "":
		return p.equipe
	if p.habitant == 0:
		return ""
	var z = camp.village.zones   # le chapeau de paille va à qui travaille aux champs
	return "paysan" if z.maison(p).get("champ", 0) > 0 or z.places_aux_champs(p.poste) else "citadin"


## Âge II : chaque personne laisse la place à son descendant, les bâtiments prennent leur nouvelle forme.
func changer_d_age() -> void:
	for l in [_figures, _anneaux]:
		for n in l:
			l[n].queue_free()
		l.clear()
	armee.changer_d_age()
	_lire_modeles()
	_nouveaux()
	if Village.fer:   # les mêmes rochers donnent maintenant du minerai
		for g in camp.monde.gisements.values():
			if g.genre == "pierre" and _objets.has(g.n):
				_objets[g.n].mesh = _maille(MINERAI)
	for b in camp.village.batiments.values():
		if [Age2, Age3, Age4, Age5, Age6, Age7].any(func(a): return a.FORMES.has(b.type)) or b.get("halle", false):
			_batis[b.n].etape = -1
			_edifier(b)
	_projet_type = ""


## Un nom avec son dossier est celui d'un modèle d'un autre âge.
static func _chemin(nom: String) -> String:
	return "res://modeles/%s.gltf" % nom if "/" in nom else MODELES % nom


func _maille(nom: String) -> Mesh:
	if not _mailles.has(nom):
		_mailles[nom] = _lire_maille(nom)
	return _mailles[nom]


func _lire_maille(nom: String) -> Mesh:
	var n: Node = load(_chemin(nom)).instantiate()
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


## Modèle de ce bâtiment : une sur deux de celles qui varient prend l'autre façade.
func _modele(info: Dictionary, b: Dictionary) -> String:
	return info.modele + ("_B" if info.get("varie", false) and hash(Vector2i(b.pos)) % 2 == 1 else "")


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


# --- Bâtiments ------------------------------------------------------------------------------

## Un chantier se voit en trois temps : le terrain et les matériaux, la charpente, puis l'ouvrage.
static func etape(b: Dictionary) -> int:
	return 2 if b.fini else (1 if b.fait >= 0.35 else 0)


## Les buissons d'un grand terrain : un seul appel de dessin par bâtiment, sans ombre.
func _jardiner(b: Dictionary, noeud: Node3D) -> void:
	var l: Array = camp.village.zones.jardin(b).filter(func(c): return posmod(c.x + c.y, 2) == 0)
	if l.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _maille("BUISSON_VIDE")
	mm.instance_count = l.size()
	var vers := noeud.transform.affine_inverse()
	for k in l.size():
		var p: Vector2 = camp.monde.centre(l[k])
		mm.set_instance_transform(k, Transform3D(vers.basis, vers * Vector3(p.x, camp.hauteur(p), p.y)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	noeud.add_child(mi)


func _edifier(b: Dictionary) -> void:
	var info: Dictionary = camp.village.infos(b)
	if b.n == 0 and b.fini and _feu == null:
		_camp()
	var rue: int = camp.village.rues.etape(b)   # sa rue est en travaux
	if not _batis.has(b.n):
		var n := Node3D.new()
		n.position = Vector3(b.pos.x, camp.hauteur(b.pos), b.pos.y)
		n.rotation.y = b.tour
		add_child(n)
		_batis[b.n] = {"noeud": n, "etape": -1, "rue": 0}
	var v: Dictionary = _batis[b.n]
	if v.etape == etape(b) and v.rue == rue:
		return
	v.etape = etape(b)
	v.rue = rue
	if rue > 0:
		info = camp.village.refait(b.type)
	if b.type == "palissade":   # des dizaines de longueurs : une seule maille chacune, qui sort de terre
		_dresser(b, v)
		return
	for c in v.noeud.get_children():
		c.queue_free()
	v.erase("pousse")
	v.erase("ailes")
	v.erase("pieces")
	var nom := _modele(info, b)
	var mi := MeshInstance3D.new()
	if v.etape == 0 and b.type != "piege":
		mi.mesh = _maille("CHANTIER")
		mi.scale = Vector3(info.get("front", info.demi) / 5.0, 1.0, info.demi / 5.0)
	elif (v.etape == 1 or rue == 1) and ResourceLoader.exists(_chemin(nom + "_OS")):
		mi.mesh = _maille(nom + "_OS")
	else:
		mi.mesh = _maille(nom)
	v.noeud.add_child(mi)
	_jardiner(b, v.noeud)
	if b.type == "parcelles" and v.etape == 2:
		var rangs: Array = CHAMP if camp.village.sait("2A1") else PARCELLE
		v.pousse = _semis("POUSSE", rangs)
		v.epi = _semis("EPI", rangs)
		v.noeud.add_child(v.pousse)
		v.noeud.add_child(v.epi)
	elif b.type == "prairie" and v.etape == 2:
		v.noeud.add_child(_herbe_haute())
	elif b.type == "grenier" and v.etape == 2 and info.modele == Age4.FORMES.grenier.modele:
		v.ailes = MeshInstance3D.new()
		v.ailes.mesh = _maille(AILES)
		v.ailes.position = MOYEU
		v.noeud.add_child(v.ailes)
	elif b.type in ["mine", "puits"] and v.etape == 2:
		vapeur.garnir(b, v)


## Une longueur de palissade : plus longue en biais, enfoncée tant qu'elle n'est pas finie.
func _dresser(b: Dictionary, v: Dictionary) -> void:
	if v.noeud.get_child_count() == 0:
		var mi := MeshInstance3D.new()
		mi.mesh = _maille(camp.village.infos(b).modele)
		v.noeud.add_child(mi)
	var m: MeshInstance3D = v.noeud.get_child(0)
	m.scale.x = float(b.get("etire", 1.0))
	m.position.y = [-0.8, -0.43, 0.0][v.etape] * float(camp.village.infos(b).haut)
	m.mesh = _maille(camp.village.infos(b).modele)


## Plants d'une parcelle ou d'un champ, un par un le long des sillons.
func _semis(modele: String, s: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _maille(modele)
	mm.instance_count = s[0] * s[1]
	for k in mm.instance_count:
		@warning_ignore("integer_division")
		var r: int = k / int(s[1])
		var h := fposmod(sin(k * 12.9898) * 43758.5453, 1.0)
		var q := Vector3(s[2] + s[3] * r + (h - 0.5) * 0.14, s[5], lerpf(-s[4], s[4], (k % int(s[1])) / (s[1] - 1.0)) + (fposmod(h * 7.0, 1.0) - 0.5) * 0.2)
		mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, h * TAU).scaled(Vector3.ONE * (0.85 + 0.35 * fposmod(h * 13.0, 1.0))), q))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.visible = false
	return mi


func _herbe_haute() -> MultiMeshInstance3D:
	_preparer_herbe()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _herbe[0]
	mm.instance_count = 1100
	var al := RandomNumberGenerator.new()
	al.seed = 7
	for k in mm.instance_count:
		mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, al.randf() * TAU).scaled(Vector3.ONE * al.randf_range(1.3, 2.3)), Vector3(al.randf_range(-6.5, 6.5), 0.0, al.randf_range(-6.5, 6.5))))
		mm.set_instance_color(k, Color(0.95, 1.12, 0.85) * al.randf_range(0.9, 1.15))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Le blé sauvage sort de terre, blondit, puis disparaît rang par rang à la récolte.
func _pousser(b: Dictionary) -> void:
	var v: Dictionary = _batis[b.n]
	if not v.has("pousse"):
		return
	var t: float = b.travail if b.phase == "pousse" else 0.0
	v.pousse.visible = b.phase == "pousse" and t < 0.75
	v.pousse.scale.y = 0.15 + t * 1.2
	v.epi.visible = b.phase == "mure" or (b.phase == "pousse" and t >= 0.75)
	v.epi.scale.y = 0.75 + (t - 0.75) if b.phase == "pousse" else 1.0
	v.epi.multimesh.visible_instance_count = ceili(v.epi.multimesh.instance_count * (b.grain / b.plein if b.phase == "mure" and b.plein > 0.0 else 1.0))


## Le bâtiment suit la souris ; rouge si l'endroit ne convient pas, orange si aucune route n'y touche.
func projeter(type: String, p: Vector2, bon: bool, sans_route := false) -> void:
	if _projet == null:
		_projet = MeshInstance3D.new()
		_projet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_projet_voile = StandardMaterial3D.new()
		_projet_voile.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_projet_voile.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_projet.material_overlay = _projet_voile
		_projet.transparency = 0.25
		add_child(_projet)
	_projet.visible = type != ""
	if type == "":
		return
	if type != _projet_type:
		_projet_type = type
		_projet.mesh = _maille(camp.village.neuf(type).modele)
	_projet.position = Vector3(p.x, maxf(camp.hauteur(p), camp.WATER_Y) + 0.05, p.y)
	_projet.rotation.y = camp.village.orienter(type, p)
	_projet_voile.albedo_color = Color(REFUS if not bon else (AGIR if sans_route else ALLER), 0.45)


## La palissade que l'on trace : [place, tour, étirement, porte, convient] ; en rouge, ce qui ne se posera pas.
func projeter_ligne(l: Array) -> void:
	if l.is_empty() and _lignes.is_empty():
		return
	if _lignes.is_empty():
		for k in 4:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.instance_count = 128
			var voile := StandardMaterial3D.new()
			voile.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			voile.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			voile.albedo_color = Color(ALLER if k % 2 == 0 else REFUS, 0.45)
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.material_overlay = voile
			mi.transparency = 0.25
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			_lignes.append(mi)
	for k in 4:   # la palissade, ou le rempart
		_lignes[k].multimesh.mesh = _maille((camp.village.porte() if k > 1 else camp.village.forme("palissade")).modele)
	var n := [0, 0, 0, 0]
	for e in l:
		var k := int(not e[4]) + 2 * int(e[3])
		if n[k] < 128:
			_lignes[k].multimesh.set_instance_transform(n[k], Transform3D(Basis(Vector3.UP, e[1]) * Basis.from_scale(Vector3(e[2], 1.0, 1.0)), Vector3(e[0].x, maxf(camp.hauteur(e[0]), camp.WATER_Y) + 0.05, e[0].y)))
			n[k] += 1
	for k in 4:
		_lignes[k].multimesh.visible_instance_count = n[k]
		_lignes[k].visible = n[k] > 0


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
				_feuilles.set_shader_parameter("feuilles", load("res://modeles/commun/tex_feuillage.jpg"))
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


func _preparer_herbe() -> void:
	if _herbe.is_empty():
		var sh := Shader.new()
		sh.code = HERBE
		var m := ShaderMaterial.new()
		m.shader = sh
		for f in [false, true]:
			var me := _touffe(f)
			me.surface_set_material(0, m)
			_herbe.append(me)


## Pose les carrés d'herbe calculés par camp._calcul_prairie.
func semer(bande: Array) -> void:
	_preparer_herbe()
	for c in bande:
		_carres[Vector2i(floori(c[0].x / PRE), floori(c[0].y / PRE))] = [null, null, c[1], c[2]]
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
			_carres[Vector2i(floori(c[0].x / PRE), floori(c[0].y / PRE))][k] = mm
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.position = Vector3(c[0].x, 0.0, c[0].y)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 105.0
			mi.visibility_range_end_margin = 12.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			mi.add_to_group("herbe_pente")   # suit le réglage « Herbe » et la qualité automatique
			add_child(mi)


## L'herbe s'efface sous les bâtiments ; elle revient s'ils disparaissent. c, demi : terrain changé. Les
## carrés touchés se refont une seule fois par image, même si toute une palissade vient d'être posée.
func tondre(c: Vector2, demi: Vector2) -> void:
	var a := (c - demi) / PRE
	var b := (c + demi) / PRE
	for z in range(floori(a.y), floori(b.y) + 1):
		for x in range(floori(a.x), floori(b.x) + 1):
			_a_tondre[Vector2i(x, z)] = true


## À l'ouverture : sous tout ce qui est déjà bâti et sur toutes les routes.
func tout_tondre() -> void:
	for b in camp.village.batiments.values():
		tondre(b.pos, camp.village.cotes(b))
	for c in camp.village.routes.mailles:
		tondre(camp.monde.centre(c), Vector2.ONE * Monde.PAS * 1.5)
	for q in camp.village.royaume.charbon + camp.village.royaume.petrole:
		tondre(q, Vector2.ONE * VEINE)
	if _repaire_la():
		tondre(camp.combat.repaire.pos, Vector2.ONE * Repaire.EMPRISE)


## La terre du repaire reste nue, même quand il est détruit.
func _repaire_la() -> bool:
	return camp.combat.repaire.debout() or camp.combat.repaire.detruit


func _tondre_carre(ici: Vector2i) -> void:
	var carre: Array = _carres.get(ici, [])
	if carre.is_empty():
		return
	var coin := Vector2(ici) * PRE
	var sous := []
	for e in camp.village.batiments.values():
		var d: Vector2 = (e.pos - coin - Vector2.ONE * PRE * 0.5).abs()
		if maxf(d.x, d.y) < PRE * 0.5 + 9.0:
			sous.append([e.pos, camp.village.etendue(Age2.BATIMENTS[e.type], e.tour)])   # tout le terrain, jusqu'au bord
	for q in camp.village.royaume.charbon + camp.village.royaume.petrole:
		sous.append([q, Vector2.ONE * VEINE])
	if _repaire_la():
		sous.append([camp.combat.repaire.pos, Vector2.ONE * Armee.DEMI])
	var terre: Dictionary = routes.sans_herbe(coin, PRE)
	terre.merge(vapeur.sans_herbe(coin, PRE))
	for k in 2:
		if carre[k] == null:
			continue
		var places: PackedFloat32Array = carre[2 + k].duplicate()
		for i in range(0, places.size(), 16):
			var q := coin + Vector2(places[i + 3], places[i + 11])
			if terre.has(Vector2i((q * Chemins.FIN).floor())):
				for j in [0, 1, 2, 4, 5, 6, 8, 9, 10]:
					places[i + j] = 0.0
				continue
			for e in sous:
				var d: Vector2 = (q - e[0]).abs()
				if d.x < e[1].x and d.y < e[1].y:
					for j in [0, 1, 2, 4, 5, 6, 8, 9, 10]:
						places[i + j] = 0.0
					break
		carre[k].buffer = places


# --- Ressources --------------------------------------------------------------------------

func _ressources() -> void:
	var bacs := {}
	var baies := _maille("BUISSON_BAIES")
	var pierre := _maille(MINERAI if Village.fer else "PIERRE")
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
		await camp._souffler()
		var b: Array = bacs[cle]
		var pres: MultiMeshInstance3D = camp._make_mmi(_arbre0, null, b[1], b[2], 0.0, 130.0, true, "Arbres")
		var loin: MultiMeshInstance3D = camp._make_mmi(_arbre1, null, b[1], b[2], 130.0, 3400.0, false, "ArbresLoin")   # jusqu'à la planète
		add_child(pres)
		add_child(loin)
		for i in b[0].size():
			var g: Dictionary = b[0][i]
			_arbres[g.n] = [pres.multimesh, loin.multimesh, i, b[1][i], b[2][i]]
			if g.reste <= g.max - TOMBE_A:
				_abattre(g, true)


## Les gisements de charbon et de pétrole que l'on a marqués ; la mine ou le puits qui y est bâti les couvre.
func _veiner() -> void:
	for res in Village.LIVRES:
		for q in camp.village.royaume.gisements(res):
			if not _veines.any(func(v): return Vector2(v.position.x, v.position.z).distance_to(q) < 1.0):
				_veines.append(_poser(_maille(CHARBON if res == "charbon" else Vapeur.PETROLE), q, q.x, 1.5))
				tondre(q, Vector2.ONE * VEINE)
	for v in _veines:
		v.visible = not camp.village.batiments.values().any(func(b): return b.type in ["mine", "puits"] and b.pos.distance_to(Vector2(v.position.x, v.position.z)) < 1.0)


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

## Cadre carré de demi-côté 1, bord extérieur compris : le terrain d'un bâtiment.
func _cadre(large: float, col: Color) -> ArrayMesh:
	var v := PackedVector3Array()
	var i := PackedInt32Array()
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var s := v.size()
		var t := (s + 2) % 8
		v.append(Vector3(c.x, 0, c.y) * (1.0 - large))
		v.append(Vector3(c.x, 0, c.y))
		i.append_array([s, s + 1, t, t, s + 1, t + 1])
	return _plat(v, i, col)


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
	var mi := MeshInstance3D.new()
	mi.mesh = _plat(v, i, col)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi


## Maille à plat, d'une seule couleur, sans ombre ni lumière.
func _plat(v: PackedVector3Array, i: PackedInt32Array, col: Color) -> ArrayMesh:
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
	return me


## Repère d'ordre : l'anneau se referme sur le point ou sur la chose visée ; un cadre carré pour un bâtiment.
func reperer(p: Vector2, rayon := 0.75, agir := false, cotes := Vector2.ZERO) -> void:
	_repere.mesh = _repere_formes[int(cotes != Vector2.ZERO)]
	_repere.position = Vector3(p.x, maxf(camp.hauteur(p), camp.WATER_Y) + 0.12, p.y)
	_repere_t = 0.0
	_repere_r = cotes if cotes != Vector2.ZERO else Vector2.ONE * rayon
	(_repere.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = AGIR if agir else ALLER


## Rayon au sol de ce que l'on vise.
static func rayon(genre: String) -> float:
	return {"arbre": 1.0, "baies": 1.8, "pierre": 1.9, "poisson": 2.0, "viande": 1.3, "cerf": 1.1, "tente": 5.3, "charrette": 1.7, "batiment": 5.0, "pillard": 0.6, "repaire": 1.5}.get(genre, 1.0)


func evenement(quoi: String, d: Dictionary) -> void:
	match quoi:
		"route":
			routes.changer(d.mailles)
			for c in d.mailles:
				tondre(camp.monde.centre(c), Vector2.ONE * Monde.PAS * 1.5)
			for b in d.tournes:   # la façade se tourne vers la route qui arrive
				if _batis.has(b.n):
					_batis[b.n].noeud.rotation.y = b.tour
		"zone":
			zones.changer(d.mailles)
		"chantier":
			_edifier(d.b)
			routes.autour_de(d.b)
			tondre(d.b.pos, camp.village.cotes(d.b))
			_veiner()
		"bati":
			_edifier(d.b)
		"halle":
			_batis[d.b.n].etape = -1
			_edifier(d.b)
		"rue_refaite":
			for b in d.bats:
				_batis[b.n].etape = -1
				_edifier(b)
		"retire":
			if _batis.has(d.b.n):
				_batis[d.b.n].noeud.queue_free()
				_batis.erase(d.b.n)
			routes.autour_de(d.b)
			tondre(d.b.pos, camp.village.cotes(d.b))
			_veiner()
		"voie":   # posée avec la gare, ou partie avec elle
			if d.has("b"):
				vapeur.poser(d.b.n)
			else:
				vapeur.oter(d.n)
		"mine_ouverte":
			_reformer(func(b): return Age6.FORMES.has(b.type) and "mine" in Village.clefs(Age6.FORMES[b.type]))
		"acquis":   # des bâtiments prennent leur forme de l'Âge II ; des bancs de poissons apparaissent au large
			_reformer(func(b): return (b.fini or b.type == "palissade") and [Age2.FORMES, Age3.FORMES, Age4.FORMES, Age5.FORMES, Age6.FORMES].any(func(f): return d.code in Village.clefs(f.get(b.type, {}))) \
				or d.code == "4A4" and b.get("refait", 0) > 0 and Age4.ETAGES.has(b.type) or d.code == "5D2" and b.get("refait", 0) >= 5 and Age5.IMMEUBLES.has(b.type) \
				or d.code == "6D3" and b.get("refait", 0) >= 6 and Age6.OUVRIERS.has(b.type))
			if d.code == "3D1":
				routes.paver()
			for g in camp.monde.gisements.values():
				if g.genre == "poisson" and not _objets.has(g.n):
					_objets[g.n] = _banc(g)
		"charbon":
			_veiner()
		"mort", "quitte":
			if quoi == "mort":
				_tomber(_figures, d.p.n)
			elif _figures.has(d.p.n):
				_figures[d.p.n].queue_free()
				_figures.erase(d.p.n)
			for l in [_anneaux, _bateaux, _cordes]:
				if l.has(d.p.n):
					l[d.p.n].queue_free()
					l.erase(d.p.n)
			if _attelages.has(d.p.n):
				_attelages[d.p.n].noeud.queue_free()
				_attelages.erase(d.p.n)
			armee.perdre(d.p.n, quoi == "mort")
		"repaire":
			for g in d.otes:
				_oter(g)
			armee.refaire()   # s'il y en a eu un autre
			tondre(camp.combat.repaire.pos, Vector2.ONE * Repaire.EMPRISE)
		"repaire_breche":
			armee.ouvrir(d.m.n)
		"repaire_refait":
			armee.refaire()
		"canon":
			armee.tirer(d.x if d.has("x") else d.p)
		"coup_de_feu":
			armee.fumer(d)
		"chateau_tombe":
			armee.effondrer(d.b.pos)
		"boulet":
			armee.eclater(d.pos)
		"repaire_detruit":
			armee.ecrouler()
		"pillard_tombe":
			_tomber(_pillards, d.x.n)
			armee.perdre(-d.x.n, true)
		"pillard_parti":
			if _pillards.has(d.x.n):
				_pillards[d.x.n].queue_free()
				_pillards.erase(d.x.n)
			armee.perdre(-d.x.n, false)
		"pris":
			if d.g.genre == "arbre" and d.g.reste <= d.g.max - TOMBE_A:
				_abattre(d.g)
			elif d.g.genre == "pierre":
				_tailler(d.g)
		"defriche":   # abattu pour bâtir, dans une zone
			_oter(d.g)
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


## Ces bâtiments prennent leur nouvelle forme.
func _reformer(lesquels: Callable) -> void:
	for b in camp.village.batiments.values().filter(lesquels):
		_batis[b.n].etape = -1
		_edifier(b)
	_projet_type = ""


## Les pillards ont coupé cet arbre, ou pris cette pierre, pour leur repaire : il n'en reste rien.
func _oter(g: Dictionary) -> void:
	match g.genre:
		"arbre":
			if _arbres.has(g.n):
				for k in 2:
					(_arbres[g.n][k] as MultiMesh).set_instance_transform(_arbres[g.n][2], Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), _arbres[g.n][3].origin))
				_arbres.erase(g.n)
			if _troncs.has(g.n):
				_troncs[g.n].queue_free()
				_troncs.erase(g.n)
		"viande":
			_cerfs[int(g.animal) - 1].visible = false
		_:
			if _objets.has(g.n):
				_objets[g.n].queue_free()
				_objets.erase(g.n)


# --- À chaque image ------------------------------------------------------------------------

func montrer(dt: float) -> void:
	_t += dt
	_nouveaux()
	routes.montrer()
	armee.montrer()
	for ici in _a_tondre:
		_tondre_carre(ici)
	_a_tondre.clear()
	for p in camp.gens.gens:
		_personne(p, dt)
		_naviguer(p)
		_atteler(p, dt)
	_rouler()
	for x in camp.combat.pillards:
		_pillard(x, dt)
	_caravanes(dt)
	for f in _tombes.duplicate():
		if dt > 0.0 and f.tomber(dt):
			_tombes.erase(f)
			f.queue_free()
	for b in camp.village.batiments.values():
		if b.fini and b.type in ["menuiserie", "camp_peche"]:
			_ranger(b)
		elif b.fini and b.get("porte", false) and _batis.has(b.n):
			var close: bool = camp.combat.proche(b.pos, PORTE_FERMEE) != null
			_batis[b.n].noeud.get_child(0).mesh = _maille(camp.village.porte()["clos" if close else "modele"])
	for n in _ranges.keys():
		if not camp.village.batiments.has(n):
			for x in _ranges[n]:
				x.queue_free()
			_ranges.erase(n)
	for n in camp.village.rues.chantiers():
		_edifier(camp.village.batiments[n])
	for b in camp.village.batiments.values():
		if not b.fini:                 # en chantier, ou brûlé : il n'en reste que la charpente
			_edifier(b)
		elif b.type == "parcelles":
			_pousser(b)
		elif b.type == "grenier" and _batis[b.n].has("ailes") and camp.village.en_service(b):
			_batis[b.n].ailes.rotation.z += dt * 0.7
	var pres: float = camp.dist * 2.2 + 60.0
	for k in _cerfs.size():
		var a: Dictionary = camp.monde.animaux[k]
		var c: Node3D = _cerfs[k]
		if a.lieu < 0:   # attelée : elle se voit devant son chariot
			c.visible = false
			continue
		if a.pos.distance_to(camp.vise) > pres:
			continue
		c.position = Vector3(a.pos.x, camp.hauteur(a.pos), a.pos.y)
		c.rotation.y = a.cap
		c.poser(_t, a.vitesse, fposmod(_t * 0.07 + k * 0.31, 1.0) < 0.7, a.mort, dt)
		if a.age >= 0.0:
			c.grandir(clampf(a.age / Age.GRANDIR_S, 0.0, 1.0))
	for n in _objets:
		var g: Dictionary = camp.monde.gisements.get(n, {})
		if g.get("genre", "") == "poisson" and g.pos.distance_to(camp.vise) < pres:
			_nager(g, _objets[n])
	_voler()
	_corder()
	if _feu:
		_feu.light_energy = lerpf(0.9, 3.4, camp._night) * (1.0 + 0.12 * sin(_t * 11.0) + 0.1 * sin(_t * 17.3))
	_montrer_choix()


## Ce corps tombe et reste là un moment.
func _tomber(l: Dictionary, n: int) -> void:
	if l.has(n):
		_tombes.append(l[n])
		l.erase(n)


func _pillard(x, dt: float) -> void:
	var f = _pillards[x.n]
	f.position = Vector3(x.pos.x, maxf(camp.hauteur(x.pos), camp.WATER_Y - 0.25), x.pos.y)
	f.rotation.y = x.cap
	var charge := ""
	for r in x.butin:
		charge = {"nourriture": "grain", "bois": "bois", "pierre": "pierre"}[r]
	f.porter(charge)
	f.equiper("" if not x.armure and not x.fusil else ("pillard" if camp.village.age < 5 else ("pillard_morion" if camp.village.age < 6 else "pillard_caban")))
	var tire := ("fusil" if camp.combat.repaire.retranche else "mousquet") if camp.combat.repaire.bastion else "arc"
	if x.fusil:
		tire = "fusil"
	var outil: String = tire if (x.fusil or x.garde and x.etat == "garde") and charge == "" and not x.fait in ["frappe", "prend"] else ("massue" if charge == "" and x.fait != "prend" else "")
	if x.canon and x.fait != "frappe":
		if charge != "" or x.fait == "prend":   # les bras chargés, il laisse son canon
			armee.perdre(-x.n, true)
		else:
			f.position = armee.pousser(x, x.fait == "canonne")
			outil = "boutefeu" if x.fait == "canonne" else "barre"
	f.tenir(outil)
	if dt > 0.0:
		var geste: String = {"frappe": "frappe", "prend": "cueillir", "tire": tire, "canonne": "canon"}.get(x.fait, "marche" if x.vitesse > 0.4 else "")
		var t := _t
		if geste == "frappe":
			t = x.temps / Combat.COUP_S - f._phase
		elif geste == "arc":   # la flèche part quand la corde se détend, aux six dixièmes du geste
			t = (x.temps / Age3.GARDE_COUP_S + 0.6) / 0.8 - f._phase
		elif geste in ["mousquet", "fusil"]:
			t = x.temps / (camp.combat.repaire.coup_s() if x.garde else Age6.FUSIL_S)
		elif geste == "canon":
			t = x.temps / float(Age5.SOLDATS.canon.coup_s)
		f.poser(geste, t, x.vitesse, dt)


func _personne(p, dt: float) -> void:
	var f = _figures[p.n]
	if f.habit != habit(p):   # elle vient de s'installer, ou de perdre sa maison
		f.queue_free()
		_figures.erase(p.n)
		_nouveaux()
		f = _figures[p.n]
	f.visible = not p.dedans()
	f.position = Vector3(p.pos.x, maxf(camp.hauteur(p.pos), camp.WATER_Y - 0.25) if p.bateau == 0 else camp.WATER_Y - 0.12 + sin(_t * 1.1 + p.n) * 0.03, p.pos.y)
	f.rotation.y = p.cap
	var geste := "marche" if p.vitesse > 0.4 else ""
	var outil := ""
	var sac := ""
	var t := _t
	var info: Dictionary = Monde.GENRES.get(p.genre(), {})
	if p.arme != "" and p.bateau == 0:
		outil = {"defenseur": "lance", "frondeur": "fronde", "archer": "arc", "leger": "epee", "lourd": "pique", "machine": "barre", "arbaletrier": "arbalete", "chevalier": "joute", "mousquetaire": "mousquet", "reserviste": "fusil"}.get(p.arme, "boutefeu" if p.etat == "combat" and p.vitesse <= 0.4 else "barre")
		if camp.village.age > 5:   # le fusil et le canon d'acier
			outil = {"mousquet": "fusil", "boutefeu": "tire_feu"}.get(outil, outil) if p.arme != "bombarde" else outil
	f.equiper(p.arme, camp.village.sait("4E2"))
	if Combat.siege(p):
		f.position = armee.pousser(p, p.etat == "combat" and p.vitesse <= 0.4)
	match p.etat:
		"combat":
			outil = outil if outil != "" else "hache"
			if p.vitesse <= 0.4:
				geste = {"lance": "estoc", "pique": "estoc", "hache": "frappe", "epee": "frappe", "barre": "pousser", "joute": "charge", "boutefeu": "canon", "tire_feu": "canon"}.get(outil, outil)
				t = p.temps / camp.combat.coup_s(p) - f._phase
				if geste == "arc":   # la flèche part quand la corde se détend, aux six dixièmes du geste
					t = (p.temps / camp.combat.coup_s(p) + 0.6) / 0.8 - f._phase
		"travail", "vers":
			var la: bool = p.etat == "travail"
			match p.ordre.type:
				"courses", "tenir":   # penchée sur les paniers, puis elle parle
					geste = ("cueillir" if fposmod(p.temps, 7.0) < 3.0 else "parler") if la else geste
				"chez":   # il revient du marché
					sac = "grain" if p.ordre.get("sac", false) else ""
				"batir", "installer":
					outil = "hache"
					geste = "pic" if la else geste
				"cultiver":
					var b: Dictionary = camp.village.batiments.get(p.bat(), {"phase": ""})
					if b.phase == "preparer":
						outil = "houe"
						geste = "pic" if la else geste
					elif la and b.phase == "mure":
						geste = "cueillir"
				"fabriquer":   # au tour ou au métier : les mains vont et viennent ; sans matière, elle attend
					geste = "cueillir" if la and p.temps < 1.0 else geste
				"elever", "recolter":
					outil = "" if p.genre() == "viande" else info.outil
					geste = info.geste if la else geste
		"capture":
			if p.vitesse <= 0.4 and p.temps > 0.0:
				geste = "lance"
				t = (p.temps / Age.CAPTURE_S + 0.6) / 0.8 - f._phase
		"chasse":
			var arc: bool = camp.village.sait("F2")
			outil = "arc" if arc else "lance"
			if p.vitesse <= 0.4 and p.temps > 0.0:   # le jet part à la fin du temps d'attente
				geste = outil
				t = (p.temps / camp.village.tir_s() + 0.6) / 0.8 - f._phase
				if p.temps < 0.35 and not arc:
					outil = ""
	if p.bateau > 0 and geste == "marche":   # elle pagaie, assise sur ses talons
		geste = "cueillir"
	if camp.gens.tire(p):
		outil = "brancards"
	var assise := false
	if p.equipe != "":
		assise = equipes.mener(p, f, dt)
		var fait: Array = equipes.geste(p)
		outil = fait[0] if not assise else ""
		geste = "conduire" if assise and equipes.en_voiture(p) else ("marche" if assise else (fait[1] if fait[1] != "" else geste))
		equipes.arroser(p, f, geste == "arroser")
	f.tenir(outil)
	f.porter(Monde.GENRES[p.porte].charge if p.charge > 0 and not p.chariot and p.bateau == 0 and p.etat in ["retour", "marche", "repos"] else sac)
	if dt > 0.0:
		f.poser(geste, t, p.vitesse if not assise else maxf(p.vitesse, 1.4), dt)


# --- Bateaux et chariots ---------------------------------------------------------------------

## Le bateau suit la personne à bord et se balance avec elle.
func _naviguer(p) -> void:
	if p.bateau == 0:
		if _bateaux.has(p.n):
			_bateaux[p.n].visible = false
		return
	if not _bateaux.has(p.n):
		var mi := MeshInstance3D.new()
		mi.mesh = _maille(BATEAU)
		add_child(mi)
		_bateaux[p.n] = mi
	var b: MeshInstance3D = _bateaux[p.n]
	b.visible = true
	b.position = Vector3(p.pos.x, camp.WATER_Y + sin(_t * 1.1 + p.n) * 0.03, p.pos.y)
	b.rotation = Vector3(sin(_t * 0.9 + p.n) * 0.02, p.cap, sin(_t * 1.3 + p.n * 2.0) * 0.035)


## Un chariot : la caisse, deux roues, la charge et, s'il roule, la chèvre devant.
func _chariot(attele: bool) -> Dictionary:
	var n := Node3D.new()
	add_child(n)
	var caisse := MeshInstance3D.new()
	caisse.mesh = _maille(CHARIOT)         # le timon vers +Z, comme l'avant des personnes
	n.add_child(caisse)
	var o := {"noeud": n, "roues": [], "tour": 0.0}
	for s in [-0.72, 0.72]:
		var r := MeshInstance3D.new()
		r.mesh = _maille(ROUE)
		r.scale = Vector3(1.0, 0.5 / RAYON_ROUE, 0.5 / RAYON_ROUE)
		r.position = Vector3(s, 0.5, 0.0)
		n.add_child(r)
		o.roues.append(r)
	if attele:
		var c := MeshInstance3D.new()
		n.add_child(c)
		o["charge"] = c
		o["porte"] = ""
		var a := Corps.Cerf.new("chevre", true, 3)
		a.position.z = 2.55
		n.add_child(a)
		o["chevre"] = a
	return o


## La charrette du premier jour : ses roues tournent, ses brancards se posent quand personne ne la tire.
func _rouler() -> void:
	var c: Dictionary = camp.village.charrette
	if c.is_empty():
		if not _charrette.is_empty():
			_charrette.noeud.queue_free()
			_charrette = {}
		return
	if _charrette.is_empty():
		var n := Node3D.new()
		add_child(n)
		_charrette = {"noeud": n, "pos": c.pos, "tour": 0.0, "roues": [], "leve": 0.0}
		for e in [["CHARRETTE", 0.0], ["CHARRETTE_CHARGE", 0.0], ["CHARRETTE_ROUE", -0.68], ["CHARRETTE_ROUE", 0.68]]:
			var mi := MeshInstance3D.new()
			mi.mesh = _maille(e[0])
			mi.position = Vector3(e[1], 0.0 if e[1] == 0.0 else ESSIEU, 0.0)
			n.add_child(mi)
			if e[1] != 0.0:
				_charrette.roues.append(mi)
	var o: Dictionary = _charrette
	var u := Vector2(sin(c.cap), cos(c.cap))
	o.tour += (c.pos - o.pos).dot(u) / ESSIEU
	o.pos = c.pos
	o.leve = lerpf(o.leve, 1.0 if c.par > 0 else 0.0, 0.2)
	var pente: float = atan(camp.hauteur(c.pos + u) - camp.hauteur(c.pos))
	o.noeud.position = Vector3(c.pos.x, camp.hauteur(c.pos), c.pos.y)
	o.noeud.rotation = Vector3(-pente, c.cap, 0.0)
	for k in 2:   # le châssis bascule autour de l'essieu
		var x: Node3D = o.noeud.get_child(k)
		var t := Basis(Vector3.RIGHT, REPOS * (1.0 - o.leve))
		x.transform = Transform3D(t, Vector3(0.0, ESSIEU, 0.0) - t * Vector3(0.0, ESSIEU, 0.0))
	o.noeud.get_child(1).visible = c.pleine
	for r in o.roues:
		r.rotation.x = o.tour


func _atteler(p, dt: float) -> void:
	if not _attelages.has(p.n):
		if not p.chariot:
			return
		_attelages[p.n] = _chariot(true)
		_attelages[p.n]["pos"] = p.pos - Vector2(sin(p.cap), cos(p.cap)) * 4.0
	var o: Dictionary = _attelages[p.n]
	o.noeud.visible = p.chariot and p.bateau == 0
	if p.chariot:
		_tirer(o, p.pos, p.cap, 4.0, p.porte if p.charge > 0 else "", p.vitesse, dt)


## Les caravanes : un marchand, puis deux chariots de sacs, l'un derrière l'autre.
func _caravanes(dt: float) -> void:
	for n in _convois.keys():
		if not camp.village.convois().any(func(c): return c.n == n):
			if _convois[n].has("voiles"):
				_convois[n].noeud.queue_free()
				_convois.erase(n)
				continue
			for x in [_convois[n].marchand] + _convois[n].chars.map(func(o): return o.noeud):
				x.queue_free()
			_convois.erase(n)
	foire.montrer()
	industrie.montrer(dt)
	vapeur.montrer(dt)
	equipes.montrer(dt)
	for c in camp.village.convois():
		if c.get("genre", "") in ["camion", "train"]:
			continue
		if c.navire:
			_voguer(c, dt)
			continue
		if not _convois.has(c.n):
			var f := Corps.Figure.new(c.n % 2 == 0, c.n + 40, camp.village.age)
			add_child(f)
			var seul: bool = c.get("genre", "") == "explorateur"   # à cheval, sans marchandises
			if seul:
				f.equiper("explorateur")
			_convois[c.n] = {"marchand": f, "chars": [] if seul else [_chariot(true), _chariot(true)]}
			for x in _convois[c.n].chars:
				x["pos"] = Vector2.INF
		var v: Dictionary = _convois[c.n]
		var la: bool = c.etat != "loin"
		v.marchand.visible = la
		v.marchand.position = Vector3(c.pos.x, camp.hauteur(c.pos), c.pos.y)
		v.marchand.rotation.y = c.cap
		v.marchand.poser("marche" if c.vitesse > 0.4 else "parler", _t, c.vitesse, dt)
		var devant: Vector2 = c.pos
		var cap: float = c.cap
		for x in v.chars:
			x.noeud.visible = la
			_tirer(x, devant, cap, 4.0 if x == v.chars[0] else 5.2, CONTRATS.get(c.get("livre", ""), "sacs") if c.get("plein", c.etat != "charge") else "", c.vitesse, dt)
			cap = x.noeud.rotation.y
			devant = x.pos


## Un navire marchand ou un galion : à quai ; en route, les mâts couchés sous les ponts.
func _voguer(c: Dictionary, dt: float) -> void:
	var galion: bool = c.get("genre", "") == "galion"
	if not _convois.has(c.n):
		var n := Node3D.new()
		add_child(n)
		var o := {"noeud": n, "voiles": [], "couche": 0.0, "cap": c.cap}
		var coque := MeshInstance3D.new()
		coque.mesh = _maille(GALION if galion else NAVIRE)
		n.add_child(coque)
		for m in MATS_GALION if galion else [[PIED_DU_MAT, 1.0]]:
			var voile := MeshInstance3D.new()
			voile.mesh = _maille(GALION_VOILURE if galion else VOILURE)
			voile.position = m[0]
			voile.scale = Vector3.ONE * m[1]
			n.add_child(voile)
			o.voiles.append(voile)
		_convois[c.n] = o
	var v: Dictionary = _convois[c.n]
	v.noeud.visible = c.etat != "loin"
	var pos: Vector2 = c.pos
	var cap: float = c.cap
	if c.etat == "charge" and camp.village.batiments.has(c.m):   # près du quai, chacun à sa place
		var place := _au_mouillage(c, galion)
		if not place.is_empty():
			pos = place[0]
			cap = place[1]
	v.cap = lerp_angle(v.cap, cap, 1.0 - exp(-2.5 * dt))
	var ou := Vector3(pos.x, camp.WATER_Y + sin(_t * 0.9 + c.n) * 0.05, pos.y)
	v.noeud.position = ou if v.noeud.position.distance_to(ou) > 30.0 else v.noeud.position.lerp(ou, 1.0 - exp(-3.0 * dt))
	v.noeud.rotation = Vector3(sin(_t * 0.7 + c.n) * 0.012, v.cap, sin(_t * 0.8 + c.n * 2.0) * 0.025)
	var pont := false
	for k in range(-2, 5) if c.etat != "charge" else []:
		pont = pont or camp.monde.ponts.has(camp.monde.maille(c.pos + Vector2(sin(v.cap), cos(v.cap)) * 2.6 * k))
	v.couche = move_toward(v.couche, 1.0 if pont else 0.0, dt * 0.9)
	for voile in v.voiles:
		voile.rotation.x = -v.couche * 1.35


## Où ce navire attend, près de son chantier naval : les marchands d'abord, puis les galions, plus au large.
func _au_mouillage(c: Dictionary, galion: bool) -> Array:
	if not _mouillages.has(c.m):
		var quai: Vector2 = camp.village.quai(camp.village.batiments[c.m])
		var l := []
		for k in Age4.NAVIRES + Age5.GALIONS:
			l.append(camp.monde.mouillage(quai, LONG_NAVIRE if k < Age4.NAVIRES else LONG_GALION, l.filter(func(m): return not m.is_empty())))
		_mouillages[c.m] = l
	var rang: int = camp.village.cite.flotte(c.m, "galion" if galion else "").find(c)
	return _mouillages[c.m][rang + (Age4.NAVIRES if galion else 0)] if rang >= 0 else []


## Le chariot vient à cette distance derrière ce point et tourne avec retard, comme une remorque.
func _tirer(o: Dictionary, ou: Vector2, cap: float, loin: float, charge: String, vitesse: float, dt: float) -> void:
	var d: Vector2 = ou - o.pos
	var avance := 0.0
	if not d.is_finite() or d.length() > 25.0 or d.length() < 0.01:   # très loin : elle vient d'être posée ailleurs
		o.pos = ou - Vector2(sin(cap), cos(cap)) * loin
	elif d.length() > loin:
		avance = d.length() - loin
		o.pos += d.normalized() * avance
	d = ou - o.pos
	o.noeud.position = Vector3(o.pos.x, camp.hauteur(o.pos), o.pos.y)
	var devant: Vector2 = o.pos + d.normalized()
	o.noeud.rotation = Vector3(-atan(camp.hauteur(devant) - camp.hauteur(o.pos)), atan2(d.x, d.y), 0.0)
	o.tour += avance / 0.5
	for r in o.roues:
		r.rotation.x = o.tour
	o.charge.visible = charge != ""
	if charge != "" and charge != o.porte:   # le bois et la pierre se reconnaissent ; le reste va dans des sacs
		o.porte = charge
		var vrac: String = Monde.GENRES[charge].charge if charge in ["arbre", "pierre"] else ""
		o.charge.mesh = Corps._objet(vrac) if vrac != "" else _maille(charge if charge in CONTRATS.values() else CHARGEMENT)
		o.charge.scale = Vector3.ONE * (2.0 if vrac != "" else 1.0)
		o.charge.position.y = 0.8 if vrac != "" else 0.0
		o.charge.rotation.y = PI * 0.5 if vrac != "" else 0.0
	if dt > 0.0:
		o.chevre.poser(_t, avance / dt, vitesse < 0.1, false, dt)


## Chariots libres à côté de la menuiserie, bateaux libres au quai.
func _ranger(b: Dictionary) -> void:
	var peche: bool = b.type == "camp_peche"
	var n: int = camp.village.a_quai(b) if peche else b.chariots
	var l: Array = _ranges.get_or_add(b.n, [])
	while l.size() > n:
		l.pop_back().queue_free()
	var q: Vector2 = camp.village.quai(b) if peche else Vector2.ZERO
	while l.size() < n:
		var k := l.size()
		if peche:
			var u: Vector2 = (q - b.pos).normalized()
			var ici: Vector2 = q + Vector2(-u.y, u.x) * (0.9 * (2 * k - 1))
			var mi := MeshInstance3D.new()
			mi.mesh = _maille(BATEAU)
			mi.position = Vector3(ici.x, camp.WATER_Y, ici.y)
			mi.rotation.y = atan2(u.x, u.y)
			add_child(mi)
			l.append(mi)
		else:
			var o := _chariot(false)
			@warning_ignore("integer_division")
			var ici: Vector2 = b.pos + Vector2(-3.4 + 1.9 * (k % 4), 5.6 + 2.6 * (k / 4))
			o.noeud.position = Vector3(ici.x, camp.hauteur(ici), ici.y)
			l.append(o.noeud)
	if peche:
		for k in l.size():
			l[k].position.y = camp.WATER_Y + sin(_t * 1.1 + k * 2.0) * 0.03


func _voler() -> void:
	var en_l_air := []                   # [d'où, vers où, part du vol, objet, hauteur de la courbe, hauteur du départ]
	for l in camp.gens.lances:
		en_l_air.append([l.de, camp.monde.animal(l.animal).pos, l.t / Gens.VOL_S, "fleche" if camp.village.sait("F2") else "lance", 0.7, 1.6])
	for l in camp.combat.tirs:
		var but: Vector2 = camp.combat.but_du_tir(l)
		if but != Vector2.INF:
			var x = camp.combat.pillard(l.n) if l.has("n") else null
			en_l_air.append([l.de, but, l.t / l.duree, l.objet, 0.12 if l.objet == "balle" and not l.has("p") and not l.has("m") and not (x and x.garde) else 1.0 if l.has("haut") or l.objet == "boulet" else (3.2 if l.has("p") or l.has("m") or (x and x.garde) else 0.7), l.get("haut", 1.6)])   # par-dessus l'enceinte
	while _lances.size() < en_l_air.size():
		var m := MeshInstance3D.new()
		add_child(m)
		_lances.append(m)
	for k in _lances.size():
		_lances[k].visible = k < en_l_air.size()
		if k >= en_l_air.size():
			continue
		var l: Array = en_l_air[k]
		_lances[k].mesh = Corps._objet(l[3])
		var x := clampf(l[2], 0.0, 1.0)
		var q := func(u: float) -> Vector3:
			var s: Vector2 = (l[0] as Vector2).lerp(l[1], u)
			return Vector3(s.x, camp.hauteur(s) + lerpf(float(l[5]), 0.9 if l[3] != "boulet" else 1.9, u) + sin(u * PI) * float(l[4]), s.y)
		var ici: Vector3 = q.call(x)
		_lances[k].position = ici
		var apres: Vector3 = q.call(x + 0.05)
		if ici.distance_to(apres) > 0.01:
			_lances[k].look_at_from_position(ici, ici * 2.0 - apres)   # pointe vers +Z


## Corde entre la main de la personne et le cou de la bête qu'elle mène.
func _corder() -> void:
	for p in camp.gens.gens:
		var mene: bool = p.etat == "mene"
		if not _cordes.has(p.n):
			if not mene:
				continue
			var cy := CylinderMesh.new()
			cy.top_radius = 0.012
			cy.bottom_radius = 0.012
			cy.height = 1.0
			cy.radial_segments = 5
			cy.rings = 1
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.62, 0.5, 0.33)
			Corps.sans_silhouette(m)
			cy.material = m
			var mi := MeshInstance3D.new()
			mi.mesh = cy
			add_child(mi)
			_cordes[p.n] = mi
		var c: MeshInstance3D = _cordes[p.n]
		c.visible = mene
		if not mene:
			continue
		var a: Dictionary = camp.monde.animal(p.ordre.a)
		var de: Vector3 = _figures[p.n].position + Vector3(0, 0.95, 0)
		var q: Vector2 = a.pos + Vector2(sin(a.cap), cos(a.cap)) * 0.4
		var vers := Vector3(q.x, camp.hauteur(q) + 0.85, q.y)
		var axe := vers - de
		c.position = (de + vers) * 0.5
		if axe.length() > 0.05:
			c.basis = Basis(Quaternion(Vector3.UP, axe.normalized())).scaled_local(Vector3(1.0, axe.length(), 1.0))


## Terres fertiles (C1), bêtes à capturer (B1).
func _signaler() -> void:
	var vues: bool = camp.village.sait("C1")
	for z in _zones:
		z.visible = vues
	var k := 0
	if camp.village.sait("B1"):
		for a in camp.monde.animaux:
			if a.espece != "chevre" or not Monde.sauvage(a):
				continue
			if k >= _marques.size():
				_marques.append(_anneau(0.62, 0.05, Color(AGIR, 0.75)))
			_marques[k].visible = true
			_marques[k].position = Vector3(a.pos.x, camp.hauteur(a.pos) + 0.08, a.pos.y)
			k += 1
	for j in range(k, _marques.size()):
		_marques[j].visible = false


func _montrer_choix() -> void:
	var cmd = camp.commandes
	if cmd == null:
		return
	_signaler()
	for p in camp.gens.gens:
		var a: MeshInstance3D = _anneaux[p.n]
		var choisi: bool = p in cmd.choix
		a.visible = choisi or cmd.survol.get("personne") == p
		a.transparency = 0.0 if choisi else 0.55
		var machine: bool = Combat.siege(p)
		a.position = Vector3(p.pos.x, camp.hauteur(p.pos) + 0.07, p.pos.y) if machine else _figures[p.n].position + Vector3(0, 0.07, 0)
		a.scale = Vector3.ONE * (4.2 if machine else (2.4 if p.arme == "chevalier" else 1.0))
	var o: Dictionary = cmd.objet if not cmd.objet.is_empty() else (cmd.survol if cmd.survol.has("genre") else {})
	var q: Vector2 = cmd.place_objet(o) if not o.is_empty() else Vector2.INF
	if o.get("genre", "") == "zone":   # c'est la zone qui s'éclaire
		q = Vector2.INF
	_cible.visible = q != Vector2.INF   # rien : cueilli, abattu ou démoli à l'instant
	if q != Vector2.INF:
		var r := Vector2.ONE * rayon(o.genre)
		var b: Dictionary = camp.village.batiments.get(0 if o.genre == "tente" else (o.n if o.genre == "batiment" else -1), {})
		if not b.is_empty():   # le terrain d'un bâtiment est carré
			r = Vector2(camp.village.infos(b).get("front", camp.village.infos(b).demi), camp.village.infos(b).demi)
			q = b.pos
		elif o.genre == "repaire":
			b = camp.combat.repaire.pieces[o.n]
		_cible.mesh = _cible_formes[int(not b.is_empty())]
		_cible.rotation.y = b.get("tour", 0.0)
		_cible.position = Vector3(q.x, maxf(camp.hauteur(q), camp.WATER_Y) + 0.1, q.y)
		_cible.scale = Vector3(r.x, 1.0, r.y)
		_cible.transparency = 0.0 if o == cmd.objet else 0.5
	_repere_t += get_process_delta_time()
	_repere.visible = _repere_t < 0.55
	var x := clampf(_repere_t / 0.55, 0.0, 1.0)
	_repere.scale = Vector3(_repere_r.x, 1.0, _repere_r.y) * lerpf(1.5, 0.75, ease(x, 0.4))
	_repere.transparency = smoothstep(0.55, 1.0, x)


# --- Portraits ----------------------------------------------------------------------------

## Visage de ces personnes, photographié une fois. Rend n° → texture (rien sans écran).
func portraits(qui: Array) -> Dictionary:
	var out := {}
	if DisplayServer.get_name() == "headless":
		return out
	var vues := []
	for p in qui:
		var v := SubViewport.new()
		v.size = Vector2i(192, 192)
		v.own_world_3d = true
		v.transparent_bg = true
		v.msaa_3d = Viewport.MSAA_4X
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var f := Corps.Figure.new(p.femme, p.n, camp.village.age, false, habit(p))
		v.add_child(f)
		f.equiper(p.arme if p.arme != "chevalier" else "", camp.village.sait("4E2"))   # le chevalier, à visage découvert et à pied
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
