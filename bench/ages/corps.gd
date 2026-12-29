extends RefCounted
## Corps animés du camp : personnes vêtues de peaux à l'Âge I, de tissu à l'Âge II, de tuniques teintes à l'Âge III, de cottes, de chausses et de coiffes à l'Âge IV, cerfs et chèvres. Chaque corps est un seul
## maillage souple posé sur un squelette. Marche, course, attente, coups d'épée et chutes viennent de la Universal
## Animation Library (Quaternius, CC0), transposée par outils/animations/transposer.gd ; les gestes des métiers sont calculés.
## Mètres, debout sur l'origine, tourné vers +Z.

const PEAU := [Color(0.62, 0.43, 0.31), Color(0.53, 0.35, 0.24), Color(0.68, 0.49, 0.36), Color(0.45, 0.29, 0.2)]
const CHEVEUX := [Color(0.13, 0.08, 0.05), Color(0.2, 0.12, 0.07), Color(0.08, 0.06, 0.05), Color(0.33, 0.19, 0.1)]
const CUIR := [Color(0.42, 0.28, 0.17), Color(0.5, 0.36, 0.23), Color(0.35, 0.22, 0.14), Color(0.56, 0.43, 0.29)]
const LIN := [Color(0.6, 0.52, 0.38), Color(0.68, 0.61, 0.48), Color(0.5, 0.4, 0.28), Color(0.56, 0.5, 0.42)]
const TOILE := [Color(0.80, 0.76, 0.67), Color(0.74, 0.58, 0.36), Color(0.52, 0.56, 0.5), Color(0.66, 0.42, 0.28)]   # Antiquité : lin blanchi, laine teinte
const MANTEAU := [Color(0.5, 0.17, 0.12), Color(0.82, 0.78, 0.7), Color(0.33, 0.4, 0.42)]
const CLAIR := [Color(0.85, 0.82, 0.75), Color(0.78, 0.74, 0.66), Color(0.86, 0.8, 0.68), Color(0.74, 0.74, 0.7)]   # lin fin des citadins
const TEINTES := [Color(0.3, 0.16, 0.36), Color(0.14, 0.32, 0.4), Color(0.62, 0.38, 0.1)]   # pourpre, pastel, safran
const DRAP := [Color(0.34, 0.22, 0.13), Color(0.2, 0.29, 0.38), Color(0.42, 0.4, 0.2), Color(0.46, 0.2, 0.15)]   # Moyen Âge : brun, guède, gaude, garance
const FIN := [Color(0.16, 0.25, 0.42), Color(0.5, 0.13, 0.12), Color(0.17, 0.33, 0.22), Color(0.55, 0.4, 0.14)]   # drap fin des citadins
const ROBE := [Color(0.36, 0.13, 0.19), Color(0.16, 0.25, 0.37), Color(0.27, 0.33, 0.22), Color(0.4, 0.32, 0.4)]   # XIXe siècle : lie-de-vin, bleu, vert, mauve
const REDINGOTE := [Color(0.13, 0.14, 0.18), Color(0.22, 0.16, 0.13), Color(0.15, 0.2, 0.17), Color(0.25, 0.24, 0.25)]
const BLOUSE := [Color(0.26, 0.36, 0.5), Color(0.72, 0.69, 0.62), Color(0.33, 0.4, 0.47), Color(0.5, 0.44, 0.36)]   # toile bleue, écrue, grise, bise
const ROBE_14 := [Color(0.72, 0.66, 0.55), Color(0.27, 0.38, 0.5), Color(0.43, 0.16, 0.2), Color(0.35, 0.44, 0.36)]   # 1914 : crème, bleu, grenat, vert d'eau
const COSTUME := [Color(0.27, 0.28, 0.3), Color(0.34, 0.26, 0.19), Color(0.14, 0.18, 0.27), Color(0.5, 0.45, 0.37)]
## Ceux que l'on dirige à partir de l'Âge VI : [la tunique, le pantalon, jusqu'où elle descend (m)].
const SERVICES := {"police": [Color(0.1, 0.13, 0.22), Color(0.12, 0.15, 0.25), 0.72], "pompiers": [Color(0.12, 0.12, 0.15), Color(0.17, 0.18, 0.22), 0.74],
	"hopital": [Color(0.86, 0.86, 0.82), Color(0.2, 0.22, 0.26), 0.5], "eboueurs": [Color(0.45, 0.4, 0.31), Color(0.3, 0.27, 0.22), 0.7]}
const ECRU := Color(0.86, 0.82, 0.73)       # coiffes et guimpes
const PAILLE := Color(0.76, 0.6, 0.3)
const OCRE := Color(0.62, 0.16, 0.09)       # la marque du joueur
const GUEDE := Color(0.1, 0.2, 0.42)        # celle des pillards
const FOURRURE := Color(0.3, 0.21, 0.14)
const LAINE := Color(0.7, 0.65, 0.55)
const BRONZE := Color(0.62, 0.43, 0.2)
const FER := Color(0.5, 0.52, 0.55)
const MAILLES := Color(0.36, 0.38, 0.41)
## Ce que porte chaque arme : [bouclier, armure].
const TENUES := {"defenseur": ["bouclier", ""], "leger": ["rondache", "leger"], "lourd": ["aspis", "lourd"], "machine": ["", "leger"], "arbaletrier": ["", "gambison"], "chevalier": ["ecu", "chevalier"], "bombarde": ["", "gambison"], "mousquetaire": ["", "mousquetaire"], "canon": ["", "canonnier"], "pillard": ["", "pillard"], "pillard_morion": ["", "pillard_morion"],
	"reserviste": ["", "reserviste"], "pillard_caban": ["", "pillard_caban"]}
## Protections défensives : ce que chacun porte alors ; les autres ne changent pas.
const RENFORTS := {"defenseur": "mailles", "frondeur": "mailles", "archer": "mailles", "leger": "mailles", "lourd": "mailles", "arbaletrier": "mailles_chapel", "mousquetaire": "mousquetaire_fer"}
## À la Renaissance, la cuirasse et le morion remplacent les mailles ; le buffle, le gambison.
const REFAITS := {"gambison": "canonnier", "mailles": "cuirasse", "mailles_chapel": "cuirasse"}
const DE_BUFFLE := ["mousquetaire", "mousquetaire_fer", "canonnier", "cuirasse", "pillard_morion"]
## À la Révolution industrielle, l'uniforme de drap : ce qui prend la place de quoi, et ce que l'on porte dessous.
const MODERNES := {"mousquetaire": "fusilier", "mousquetaire_fer": "fusilier_fer", "canonnier": "artilleur", "cuirasse": "cuirassier"}
const DE_DRAP := ["fusilier", "fusilier_fer", "artilleur", "cuirassier", "reserviste", "pillard_caban"]
const TUNIQUE := Color(0.13, 0.14, 0.18)    # drap sombre des soldats
## Au Moyen Âge : [le corps, le casque].
const HABITS_DE_FER := {"gambison": ["toile", "chapel"], "mailles": ["mailles", "nasal"], "mailles_chapel": ["mailles", "chapel"], "chevalier": ["mailles", "heaume"], "pillard": ["mailles", "nasal"]}

# Squelette humain : [nom, parent, position au repos].
const SQUELETTE := [["bassin", -1, Vector3(0, 0.93, 0)], ["torse", 0, Vector3(0, 1.08, 0)], ["tete", 1, Vector3(0, 1.5, 0)],
	["bras_g", 1, Vector3(0.185, 1.4, 0)], ["avant_g", 3, Vector3(0.21, 1.13, 0)],
	["bras_d", 1, Vector3(-0.185, 1.4, 0)], ["avant_d", 5, Vector3(-0.21, 1.13, 0)],
	["cuisse_g", 0, Vector3(0.095, 0.9, 0)], ["jambe_g", 7, Vector3(0.1, 0.49, 0)],
	["cuisse_d", 0, Vector3(-0.095, 0.9, 0)], ["jambe_d", 9, Vector3(-0.1, 0.49, 0)],
	["main_g", 4, Vector3(0.216, 0.9, 0.006)], ["main_d", 6, Vector3(-0.216, 0.9, 0.006)],
	["pied_g", 8, Vector3(0.1, 0.07, -0.01)], ["pied_d", 10, Vector3(-0.1, 0.07, -0.01)]]
const BASSIN := 0
const TORSE := 1
const TETE := 2
const BRAS_G := 3
const AVANT_G := 4
const BRAS_D := 5
const AVANT_D := 6
const CUISSE_G := 7
const JAMBE_G := 8
const CUISSE_D := 9
const JAMBE_D := 10
const MAIN_G := 11
const MAIN_D := 12
const PIED_G := 13
const PIED_D := 14
const GESTES := "res://modeles/gens/gestes.res"

const SQUELETTE_CERF := [["corps", -1, Vector3(0, 0.95, 0)], ["cou", 0, Vector3(0, 1.12, 0.48)], ["tete", 1, Vector3(0, 1.5, 0.72)],
	["av_g", 0, Vector3(0.13, 0.88, 0.42)], ["av_g2", 3, Vector3(0.13, 0.46, 0.43)],
	["av_d", 0, Vector3(-0.13, 0.88, 0.42)], ["av_d2", 5, Vector3(-0.13, 0.46, 0.43)],
	["ar_g", 0, Vector3(0.13, 0.9, -0.45)], ["ar_g2", 7, Vector3(0.13, 0.48, -0.5)],
	["ar_d", 0, Vector3(-0.13, 0.9, -0.45)], ["ar_d2", 9, Vector3(-0.13, 0.48, -0.5)]]

static var _matiere: StandardMaterial3D
static var _matiere_gens: StandardMaterial3D
static var _matiere_pillards: StandardMaterial3D
static var _mailles := {}
static var _gestes: AnimationLibrary


## Un mouvement de la bibliothèque : piste k, l'os k ; la dernière, la place du bassin.
static func geste(nom: String) -> Animation:
	if _gestes == null:
		_gestes = load(GESTES)
	return _gestes.get_animation(nom)


static func matiere() -> StandardMaterial3D:
	if _matiere == null:
		_matiere = StandardMaterial3D.new()
		_matiere.vertex_color_use_as_albedo = true
		_matiere.vertex_color_is_srgb = true
		_matiere.roughness = 0.82
		_matiere.rim_enabled = true
		_matiere.rim = 0.12
		sans_silhouette(_matiere)
	return _matiere


## Bêtes, outils et corde : devant une personne, ils ne font pas paraître sa silhouette.
static func sans_silhouette(m: StandardMaterial3D) -> void:
	m.stencil_mode = BaseMaterial3D.STENCIL_MODE_CUSTOM
	m.stencil_flags = BaseMaterial3D.STENCIL_FLAG_WRITE
	m.stencil_compare = BaseMaterial3D.STENCIL_COMPARE_ALWAYS
	m.stencil_reference = 1   # le même numéro que la silhouette des personnes


## Comme les autres corps, avec une silhouette ocre à travers les arbres : on ne perd personne de vue.
static func matiere_gens() -> StandardMaterial3D:
	if _matiere_gens == null:
		_matiere_gens = _a_silhouette(Color(0.98, 0.55, 0.3, 0.55))
	return _matiere_gens


## Les pillards se devinent en bleu, la couleur de leurs ceintures, derrière les arbres et les murs.
static func matiere_pillards() -> StandardMaterial3D:
	if _matiere_pillards == null:
		_matiere_pillards = _a_silhouette(Color(0.2, 0.5, 1.0, 0.6))
	return _matiere_pillards


## Partir chaque fois de la matière simple : la copie d'une matière à silhouette garde la même silhouette, couleur comprise.
static func _a_silhouette(col: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = matiere().duplicate()
	m.stencil_mode = BaseMaterial3D.STENCIL_MODE_XRAY
	m.stencil_color = col
	return m


## Accumule des tubes dont chaque anneau suit un ou plusieurs os.
class Mailleur:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var o := PackedInt32Array()
	var p := PackedFloat32Array()
	var i := PackedInt32Array()

	## anneaux : [centre, demi-largeur, demi-profondeur, couleur, [[os, poids]…], bruit]. ref : axe de la largeur.
	## Les os peuvent aussi dépendre de l'endroit : une fonction du point.
	func tube(anneaux: Array, n := 10, ref := Vector3.RIGHT, ferme := true) -> void:
		var debut := v.size()
		var m := anneaux.size()
		for k in m:
			var a: Array = anneaux[k]
			var d: Vector3 = ((anneaux[mini(k + 1, m - 1)][0] as Vector3) - (anneaux[maxi(k - 1, 0)][0] as Vector3)).normalized()
			var u := (ref - d * ref.dot(d)).normalized()
			var w := d.cross(u)
			for j in n:
				var t := TAU * j / n
				var b: float = 1.0 + (float(a[5]) * (_alea(k * 31 + j * 7 + debut) - 0.5) if a.size() > 5 else 0.0)
				_sommet((a[0] as Vector3) + (u * cos(t) * float(a[1]) + w * sin(t) * float(a[2])) * b, _nuance(a[3], k * 13 + j * 5 + debut), a[4])
		for k in m - 1:
			for j in n:
				var q := debut + k * n + j
				var r := debut + k * n + (j + 1) % n
				i.append_array([q, r, q + n, r, r + n, q + n])
		if ferme:
			for bout in [0, m - 1]:
				var a: Array = anneaux[bout]
				var s := v.size()
				_sommet(a[0], a[3], a[4])
				for j in n:
					var q: int = debut + bout * n + j
					var r: int = debut + bout * n + (j + 1) % n
					i.append_array([s, r, q] if bout == 0 else [s, q, r])

	## Ellipsoïde : k rangs entre deux pôles, le long de l'axe donné.
	func boule(centre: Vector3, r: Vector3, col: Color, os: Array, n := 10, rangs := 6, bruit := 0.0) -> void:
		var a := []
		for k in rangs:
			var t := PI * (k + 0.35) / (rangs - 0.3)
			a.append([centre + Vector3(0, -cos(t) * r.y, 0), sin(t) * r.x, sin(t) * r.z, col, os, bruit])
		tube(a, n)

	## Une étoffe par-dessus un vêtement : entre deux bords inclinés, elle en suit la forme et les mouvements,
	## un peu au large. dessous : les anneaux du vêtement ; haut et bas : [hauteur au milieu, montée vers la gauche].
	func draper(dessous: Array, haut: Array, bas: Array, col: Color, n := 22, rangs := 8) -> void:
		var debut := v.size()
		for k in rangs:
			for j in n:
				var t := TAU * j / n
				var y := lerpf(float(bas[0]) + float(bas[1]) * cos(t), float(haut[0]) + float(haut[1]) * cos(t), k / (rangs - 1.0))
				var b := 0
				while b < dessous.size() - 2 and (dessous[b + 1][0] as Vector3).y < y:
					b += 1
				var a: Array = dessous[b]
				var d: Array = dessous[b + 1]
				var part := clampf(inverse_lerp((a[0] as Vector3).y, (d[0] as Vector3).y, y), 0.0, 1.0)
				var large := 0.016 + 0.006 * sin(t * 7.0 + y * 9.0)
				var q := Vector3(cos(t) * (lerpf(a[1], d[1], part) + large), y, lerpf((a[0] as Vector3).z, (d[0] as Vector3).z, part) - sin(t) * (lerpf(a[2], d[2], part) + large))
				_sommet(q, _nuance(col.darkened(0.1 * float(sin(t * 7.0 + y * 9.0) < -0.3)), k * 13 + j * 5 + debut), a[4] if part < 0.5 else d[4])
		for k in rangs - 1:
			for j in n:
				var q := debut + k * n + j
				var r := debut + k * n + (j + 1) % n
				i.append_array([q, r, q + n, r, r + n, q + n])

	func _sommet(q: Vector3, col: Color, os_: Variant) -> void:
		var os: Array = os_.call(q) if os_ is Callable else os_
		v.append(q)
		c.append(col)
		for k in 4:
			o.append(int(os[k][0]) if k < os.size() else 0)
			p.append(float(os[k][1]) if k < os.size() else 0.0)

	func _alea(k: int) -> float:
		return fposmod(sin(k * 12.9898) * 43758.5453, 1.0)

	func _nuance(col: Color, k: int) -> Color:
		var f := 0.92 + 0.16 * _alea(k)
		return Color(col.r * f, col.g * f, col.b * f)

	func finir(matiere_: Material) -> ArrayMesh:
		var n := PackedVector3Array()
		n.resize(v.size())
		for k in range(0, i.size(), 3):
			var f := (v[i[k + 1]] - v[i[k]]).cross(v[i[k + 2]] - v[i[k]])
			for j in 3:
				n[i[k + j]] += f
		for k in n.size():
			n[k] = n[k].normalized() if n[k].length_squared() > 0.0 else Vector3.UP
		# Godot : face avant dans le sens horaire vu de l'extérieur.
		for k in range(0, i.size(), 3):
			var t := i[k + 1]
			i[k + 1] = i[k + 2]
			i[k + 2] = t
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_BONES] = o
		a[Mesh.ARRAY_WEIGHTS] = p
		a[Mesh.ARRAY_INDEX] = i
		var me := ArrayMesh.new()
		me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		me.surface_set_material(0, matiere_)
		return me


## Les os que suit un point d'une jupe : le bassin, et la cuisse de son côté.
static func _pan(q: Vector3, cuisses: float) -> Array:
	var gauche := clampf(0.5 + q.x / 0.16, 0.0, 1.0)
	if q.y < 0.5:   # sous le genou, une robe longue suit les jambes : elle ne passe pas sous terre quand on s'agenouille
		var bas := smoothstep(0.5, 0.36, q.y) * 0.9
		return [[CUISSE_G if gauche > 0.5 else CUISSE_D, 1.0 - bas], [JAMBE_G, bas * gauche], [JAMBE_D, bas * (1.0 - gauche)]]
	return [[BASSIN, 1.0 - cuisses], [CUISSE_G, cuisses * gauche], [CUISSE_D, cuisses * (1.0 - gauche)]]


## Maillage d'une personne ; k choisit la peau, les cheveux et le vêtement. Un pillard : peaux de bêtes,
## ceinture et front teints de guède.
## habit : « paysan » (chapeau de paille, tunique de laine) ou « citadin » (tunique claire à liseré, manteau) pour qui s'est installé.
static func maille_personne(femme: bool, k: int, age := 1, pillard := false, habit := "") -> ArrayMesh:
	k %= 12                              # au-delà, les teintes et les coupes reviennent : le même corps sert
	var cle := "p%d%s%d%s%s" % [k, femme, age, pillard, habit]
	var marque := GUEDE if pillard else OCRE
	if _mailles.has(cle):
		return _mailles[cle]
	var m := Mailleur.new()
	var peau: Color = PEAU[k % PEAU.size()]
	var poil: Color = CHEVEUX[(k * 3 + 1) % CHEVEUX.size()]
	var tisse := age > 1                 # Néolithique : longue tunique, sandales, châle de laine pour certains
	var antique := age > 2               # Antiquité : tunique courte pour les hommes, longue pour les femmes, manteau drapé
	var medieval := age > 3              # Moyen Âge : cotte à manches longues, chausses, robe jusqu'aux pieds, tête couverte
	var industriel := age > 5 and not habit in ["arme", "soldat"] and not pillard   # XIXe siècle : pantalon, redingote ou blouse, robe à tournure, chapeau ou casquette
	var moderne := industriel and age > 6    # 1914 : robe droite et chapeau à bord, complet et canotier
	var robe := femme and habit != "troupe" and not SERVICES.has(habit)   # sous l'uniforme, toutes et tous portent le pantalon
	var renaissance := age > 4 and habit != "arme" and not pillard and not industriel   # Renaissance : pourpoint et haut-de-chausses, robe ample, fraise, béret à plume
	var cuir: Color = (TOILE if antique else (LIN if tisse else CUIR))[(k * 5 + int(femme)) % CUIR.size()]
	if habit != "":
		cuir = (LIN if habit == "paysan" else CLAIR)[(k * 5 + int(femme)) % 4]
	if medieval and habit != "paysan":
		cuir = (DRAP if habit == "" else FIN)[(k * 5 + int(femme)) % 4]
	if habit in ["arme", "soldat"]:      # sous le haubert ou le buffle : aux couleurs du camp
		cuir = OCRE
	if industriel:
		cuir = TUNIQUE if habit == "troupe" else ((ROBE_14 if moderne else ROBE) if femme else ((COSTUME if moderne else REDINGOTE) if habit == "citadin" else BLOUSE))[(k * 5 + int(femme)) % 4]
		if SERVICES.has(habit):
			cuir = SERVICES[habit][0]
	var sombre := Color(0.34, 0.23, 0.15) if tisse else cuir.darkened(0.25)
	var mollet := peau if tisse else sombre
	var chausse := (DRAP[(k * 3 + 2) % 4] as Color).darkened(0.25) if medieval else peau
	if industriel and not robe:
		chausse = cuir.darkened(0.12) if moderne and habit == "citadin" else _pantalon(k, habit)
	if medieval:
		mollet = chausse
	var manche := cuir.darkened(0.08) if medieval else peau
	var poignet := manche.darkened(0.15) if industriel else sombre
	var pli := 0.0 if tisse else 1.0
	var l := 0.92 if femme else 1.0      # carrure
	# Jambes, guêtres de cuir, pieds.
	for s in [1.0, -1.0]:
		var c := CUISSE_G if s > 0.0 else CUISSE_D
		var j := c + 1
		var pi_ := PIED_G if s > 0.0 else PIED_D
		m.tube([[Vector3(s * 0.082, 0.94, 0), 0.072, 0.085, chausse, [[c, 0.6], [BASSIN, 0.4]]],
			[Vector3(s * 0.095, 0.8, 0.005), 0.082, 0.088, chausse, [[c, 1.0]]],
			[Vector3(s * 0.098, 0.62, 0.005), 0.066, 0.07, chausse, [[c, 1.0]]],
			[Vector3(s * 0.1, 0.5, 0.008), 0.053, 0.058, chausse, [[c, 0.5], [j, 0.5]]],
			[Vector3(s * 0.1, 0.42, 0.0), 0.06, 0.064, mollet, [[j, 1.0]], 0.12 * pli],
			[Vector3(s * 0.1, 0.33, -0.012), 0.062, 0.07, mollet, [[j, 1.0]], 0.1 * pli],
			[Vector3(s * 0.1, 0.18, -0.005), 0.047, 0.05, mollet, [[j, 1.0]], 0.1 * pli],
			[Vector3(s * 0.1, 0.07, 0.0), 0.043, 0.048, sombre, [[j, 0.4], [pi_, 0.6]]]], 9)
		m.tube([[Vector3(s * 0.1, 0.05, -0.07), 0.035, 0.035, sombre, [[pi_, 1.0]]], [Vector3(s * 0.1, 0.055, -0.02), 0.045, 0.05, sombre, [[pi_, 1.0]]],
			[Vector3(s * 0.105, 0.045, 0.07), 0.048, 0.04, sombre, [[pi_, 1.0]]], [Vector3(s * 0.11, 0.03, 0.15), 0.04, 0.026, sombre, [[pi_, 1.0]]]], 8)
	# Tronc (peau), puis vêtement par-dessus.
	m.tube([[Vector3(0, 0.88, 0), 0.14 * l, 0.1, peau, [[BASSIN, 1.0]]], [Vector3(0, 1.0, 0), 0.145 * l, 0.1, peau, [[BASSIN, 0.7], [TORSE, 0.3]]],
		[Vector3(0, 1.12, 0.004), 0.125 * l, 0.092, peau, [[TORSE, 1.0]]], [Vector3(0, 1.28, 0.012), 0.16 * l, 0.115, peau, [[TORSE, 1.0]]],
		[Vector3(0, 1.39, 0.004), 0.172 * l, 0.1, peau, [[TORSE, 1.0]]], [Vector3(0, 1.45, -0.004), 0.105, 0.075, peau, [[TORSE, 1.0]]],
		[Vector3(0, 1.49, 0), 0.052, 0.055, peau, [[TORSE, 0.5], [TETE, 0.5]]], [Vector3(0, 1.56, 0.008), 0.05, 0.054, peau, [[TETE, 1.0]]]], 12)
	var bas := (0.58 if femme else 0.66) - (0.12 if tisse else 0.0)
	if antique:
		bas = 0.34 if femme else 0.6
	if medieval:
		bas = 0.14 if femme and habit != "arme" else (0.52 if habit == "paysan" else (0.74 if habit == "caban" else 0.44))
	if renaissance:
		bas = 0.1 if femme else (0.62 if habit == "paysan" else 0.76)
	if industriel:
		bas = (0.2 if moderne else 0.07) if robe else ((0.74 if moderne else 0.6) if habit == "citadin" else float(SERVICES.get(habit, [0, 0, 0.78])[2]))
	var jupe := []
	var ourlet := 0.25 if antique and femme else 0.215
	if renaissance:
		ourlet = 0.31 if femme else 0.205
	if industriel:
		ourlet = (0.225 if moderne else 0.3) if robe else 0.2
	for a in ([[bas, ourlet, 0.8], [0.36, lerpf(ourlet, 0.19, 0.3), 0.85], [0.52, lerpf(ourlet, 0.19, 0.55), 0.9]] if bas < 0.3 else
			[[bas, ourlet, 0.8], [lerpf(bas, 0.82, 0.5), lerpf(ourlet, 0.19, 0.55), 0.85]]) + [[0.82, 0.19, 0.75], [0.92, 0.175, 0.3], [1.0, 0.158 * l, 0.0]]:   # hauteur, largeur, part des cuisses
		jupe.append([Vector3(0, a[0], 0.004), a[1], a[1] * 0.86, cuir if a[0] > bas else cuir.darkened(0.15), _pan.bind(float(a[2])), 0.16 if a[0] == bas and not antique else 0.04])
	jupe.append([Vector3(0, 1.05, 0.004), 0.15 * l, 0.108, cuir, [[TORSE, 0.6], [BASSIN, 0.4]], 0.03])
	if femme or tisse or k % 2 == 0:   # tunique jusqu'aux épaules ; sinon torse nu et peau de bête sur l'épaule
		jupe.append_array([[Vector3(0, 1.14, 0.006), 0.142 * l, 0.106, cuir, [[TORSE, 1.0]], 0.03], [Vector3(0, 1.28, 0.016), 0.176 * l, 0.13 if femme else 0.126, cuir, [[TORSE, 1.0]], 0.03],
			[Vector3(0, 1.38, 0.006), 0.184 * l, 0.115, cuir, [[TORSE, 1.0]], 0.04], [Vector3(0, 1.435, 0.0), 0.14, 0.096, cuir, [[TORSE, 1.0]], 0.08]])
	m.tube(jupe, 14, Vector3.RIGHT, false)
	var ceinture := cuir if moderne and habit == "citadin" or SERVICES.has(habit) else marque
	m.tube([[Vector3(0, 1.0, 0.004), 0.164 * l, 0.118, ceinture, [[BASSIN, 0.7], [TORSE, 0.3]]], [Vector3(0, 1.035, 0.004), 0.166 * l, 0.12, ceinture, [[BASSIN, 0.6], [TORSE, 0.4]]]], 14, Vector3.RIGHT, false)
	if renaissance:
		_a_la_renaissance(m, femme, k, habit, l)
	elif industriel:
		if SERVICES.has(habit):
			_en_service(m, k, habit, l, cuir)
		elif moderne:
			_a_l_ere_moderne(m, robe, k, habit, l, cuir)
		else:
			_a_l_industrie(m, robe, k, habit, l, cuir)
	elif medieval:
		if habit != "paysan" and k % 3 != 1:   # chaperon : la pèlerine sur les épaules, teinte à part
			var cape: Color = (DRAP[(k * 7 + 1) % 4] as Color).lightened(0.08)
			m.tube([[Vector3(0, 1.5, -0.012), 0.078, 0.082, cape, [[TORSE, 0.6], [TETE, 0.4]], 0.05], [Vector3(0, 1.43, -0.004), 0.17 * l, 0.12, cape, [[TORSE, 1.0]], 0.04],
				[Vector3(0, 1.33, 0.004), 0.222 * l, 0.142, cape.darkened(0.12), [[TORSE, 1.0]], 0.05]], 16, Vector3.RIGHT, false)
	elif antique:
		if habit == "citadin" or (habit == "" and k % 3 != 1):   # manteau drapé sur l'épaule gauche
			var drap: Color = (TEINTES if habit != "" else MANTEAU)[(k * 7 + int(femme)) % 3]
			m.draper(jupe, [1.28, 0.165], [0.86, -0.12], drap)
			if habit != "":   # le liseré de la tunique, de la même teinture
				m.tube([[Vector3(0, bas + 0.005, 0.004), ourlet + 0.006, (ourlet + 0.006) * 0.86, drap, _pan.bind(0.65)], [Vector3(0, bas + 0.06, 0.004), ourlet + 0.003, (ourlet + 0.003) * 0.86, drap, _pan.bind(0.64)]], 14, Vector3.RIGHT, false)
	elif not tisse or k % 3 == 0:
		var col := LAINE if tisse else FOURRURE
		var poils := 0.05 if tisse else 0.3
		m.tube([[Vector3(0, 1.46, -0.03), 0.11, 0.09, col, [[TORSE, 1.0]], poils], [Vector3(0, 1.415, -0.03), 0.205 * l, 0.135, col, [[TORSE, 1.0]], poils],
			[Vector3(0, 1.34 if femme else 1.29, -0.035), 0.225 * l, 0.15, col, [[TORSE, 1.0]], poils + 0.04]], 16, Vector3.RIGHT, false)
	# Bras nus ou manches, bracelets de cuir, mains.
	for s in [1.0, -1.0]:
		var b := BRAS_G if s > 0.0 else BRAS_D
		var a := b + 1
		var h := MAIN_G if s > 0.0 else MAIN_D
		m.tube([[Vector3(s * 0.165, 1.42, 0), 0.05, 0.055, manche, [[TORSE, 0.6], [b, 0.4]]], [Vector3(s * 0.19, 1.37, 0), 0.056 * l, 0.06, manche, [[b, 1.0]]],
			[Vector3(s * 0.2, 1.26, 0), 0.048 * l, 0.053, manche, [[b, 1.0]]], [Vector3(s * 0.21, 1.13, 0), 0.038, 0.04, manche, [[b, 0.5], [a, 0.5]]],
			[Vector3(s * 0.213, 1.05, 0.004), 0.041 * l, 0.043, manche, [[a, 1.0]]], [Vector3(s * 0.216, 0.95, 0.006), 0.036, 0.037, poignet, [[a, 1.0]], 0.06],
			[Vector3(s * 0.216, 0.9, 0.006), 0.03, 0.032, poignet, [[a, 0.5], [h, 0.5]], 0.06]], 8)
		m.boule(Vector3(s * 0.216, 0.845, 0.01), Vector3(0.026, 0.062, 0.042), peau, [[h, 1.0]], 7, 5)
		m.boule(Vector3(s * 0.2, 0.858, 0.046), Vector3(0.013, 0.034, 0.015), peau, [[h, 1.0]], 6, 4)   # le pouce
	# Tête.
	var t := [[TETE, 1.0]]
	m.tube([[Vector3(0, 1.535, 0.05), 0.03, 0.035, peau, t], [Vector3(0, 1.56, 0.04), 0.058, 0.062, peau, t], [Vector3(0, 1.6, 0.02), 0.072, 0.086, peau, t],
		[Vector3(0, 1.655, 0.008), 0.079, 0.098, peau, t], [Vector3(0, 1.7, 0.004), 0.08, 0.1, peau, t], [Vector3(0, 1.745, 0.0), 0.07, 0.088, peau, t], [Vector3(0, 1.775, -0.004), 0.04, 0.05, peau, t]], 12)
	m.tube([[Vector3(0, 1.69, 0.098), 0.012, 0.01, peau, t], [Vector3(0, 1.655, 0.112), 0.015, 0.014, peau, t], [Vector3(0, 1.632, 0.106), 0.019, 0.014, peau, t]], 6)
	for s in [1.0, -1.0]:
		m.boule(Vector3(s * 0.031, 1.681, 0.086), Vector3(0.0155, 0.01, 0.012), Color(0.93, 0.91, 0.87), t, 6, 4)
		m.boule(Vector3(s * 0.031, 1.681, 0.094), Vector3(0.0075, 0.0085, 0.007), Color(0.09, 0.05, 0.03), t, 6, 4)
		m.boule(Vector3(s * 0.031, 1.703, 0.092), Vector3(0.022, 0.0055, 0.008), poil, t, 6, 4)
		m.boule(Vector3(s * 0.081, 1.665, 0.0), Vector3(0.011, 0.027, 0.018), peau, t, 6, 4)
	m.boule(Vector3(0, 1.605, 0.098), Vector3(0.024, 0.006, 0.008), Color(0.45, 0.22, 0.18), t, 7, 4)
	# Cheveux, barbe.
	m.tube([[Vector3(0, 1.8, -0.01), 0.045, 0.055, poil, t, 0.1], [Vector3(0, 1.775, -0.014), 0.075, 0.092, poil, t, 0.1], [Vector3(0, 1.735, -0.02), 0.09, 0.1, poil, t, 0.1],
		[Vector3(0, 1.68, -0.034), 0.092, 0.088, poil, t, 0.12], [Vector3(0, 1.62, -0.044), 0.086, 0.07, poil, t, 0.14], [Vector3(0, 1.55, -0.05), 0.07, 0.05, poil, t, 0.2]], 12)
	if medieval and femme and not renaissance and not industriel:   # guimpe de lin : elle couvre les cheveux et tombe sur la nuque
		m.tube([[Vector3(0, 1.822, -0.012), 0.002, 0.002, ECRU, t], [Vector3(0, 1.812, -0.012), 0.046, 0.056, ECRU, t], [Vector3(0, 1.786, -0.018), 0.082, 0.098, ECRU, t], [Vector3(0, 1.74, -0.026), 0.097, 0.104, ECRU, t],
			[Vector3(0, 1.68, -0.044), 0.101, 0.088, ECRU, t], [Vector3(0, 1.61, -0.058), 0.099, 0.072, ECRU, t], [Vector3(0, 1.53, -0.066), 0.1, 0.066, ECRU.darkened(0.06), [[TETE, 0.6], [TORSE, 0.4]], 0.06],
			[Vector3(0, 1.42, -0.09), 0.125, 0.062, ECRU.darkened(0.1), [[TORSE, 1.0]], 0.08]], 14, Vector3.RIGHT, false)
	elif femme and industriel:   # chignon
		m.boule(Vector3(0, 1.73, -0.115), Vector3(0.056, 0.052, 0.05), poil, t, 9, 6)
	elif femme:
		m.tube([[Vector3(0, 1.62, -0.08), 0.062, 0.035, poil, t, 0.15], [Vector3(0, 1.5, -0.105), 0.06, 0.034, poil, [[TETE, 0.6], [TORSE, 0.4]], 0.15],
			[Vector3(0, 1.38, -0.15), 0.05, 0.03, poil, [[TORSE, 1.0]], 0.15], [Vector3(0, 1.24, -0.155), 0.03, 0.022, poil, [[TORSE, 1.0]], 0.2]], 8)
	elif not antique or k % 4 == 0 or ((renaissance or industriel) and k % 2 == 1):   # la plupart se rasent à l'Antiquité
		# La barbe commence sous la bouche ; une moustache au-dessus.
		m.tube([[Vector3(0, 1.594, 0.046), 0.069, 0.064, poil, t, 0.1], [Vector3(0, 1.57, 0.054), 0.06, 0.06, poil, t, 0.12], [Vector3(0, 1.54, 0.06), 0.042, 0.046, poil, t, 0.16],
			[Vector3(0, 1.51 - 0.018 * (k % 3), 0.068), 0.016, 0.02, poil, t, 0.2]], 10)
		m.boule(Vector3(0, 1.621, 0.1), Vector3(0.033, 0.007, 0.011), poil, t, 8, 4)
		for s in [1.0, -1.0]:
			m.boule(Vector3(s * 0.069, 1.62, 0.034), Vector3(0.012, 0.034, 0.034), poil, t, 6, 4)
	if medieval and not renaissance and not industriel and not femme and not pillard and habit != "paysan" and k % 2 == 0:   # calotte de drap ; les autres vont tête nue
		var toque: Color = (DRAP[(k * 7 + 1) % 4] as Color).lightened(0.08)
		m.tube([[Vector3(0, 1.732, -0.016), 0.099, 0.11, toque.darkened(0.2), t], [Vector3(0, 1.76, -0.016), 0.099, 0.11, toque, t], [Vector3(0, 1.8, -0.02), 0.084, 0.095, toque, t, 0.04],
			[Vector3(0, 1.83, -0.026), 0.045, 0.054, toque, t, 0.05]], 14)
	if habit == "paysan":   # chapeau de paille à large bord
		m.tube([[Vector3(0, 1.742, -0.012), 0.205, 0.215, PAILLE.darkened(0.18), t], [Vector3(0, 1.765, -0.012), 0.2, 0.21, PAILLE, t], [Vector3(0, 1.785, -0.012), 0.108, 0.12, PAILLE.darkened(0.08), t],
			[Vector3(0, 1.845, -0.014), 0.088, 0.098, PAILLE, t], [Vector3(0, 1.87, -0.014), 0.03, 0.034, PAILLE, t]], 16)
		m.tube([[Vector3(0, 1.787, -0.012), 0.111, 0.123, marque, t], [Vector3(0, 1.806, -0.012), 0.105, 0.117, marque, t]], 14, Vector3.RIGHT, false)
	if pillard:   # bandeau
		m.tube([[Vector3(0, 1.728, -0.008), 0.093, 0.107, marque, t], [Vector3(0, 1.756, -0.01), 0.088, 0.102, marque, t]], 12, Vector3.RIGHT, false)
	_mailles[cle] = m.finir(matiere_pillards() if pillard else matiere_gens())
	return _mailles[cle]


## Renaissance : la fraise de lin ; les hommes en haut-de-chausses bouffant et béret à plume, les femmes en corsage
## lacé et coiffe. Aux champs, un simple col rabattu.
static func _a_la_renaissance(m: Mailleur, femme: bool, k: int, habit: String, l: float) -> void:
	var t := [[TETE, 1.0]]
	var blanc := ECRU.lightened(0.35)
	var autre: Color = (DRAP[(k * 7 + 1) % 4] as Color).lightened(0.1)
	if habit == "paysan":
		m.tube([[Vector3(0, 1.505, -0.006), 0.07, 0.074, blanc, [[TORSE, 0.6], [TETE, 0.4]]], [Vector3(0, 1.462, 0.0), 0.135 * l, 0.108, blanc, [[TORSE, 1.0]], 0.02],
			[Vector3(0, 1.43, 0.004), 0.16 * l, 0.118, blanc.darkened(0.08), [[TORSE, 1.0]], 0.04]], 14, Vector3.RIGHT, false)
	else:
		var cou := [[TORSE, 0.5], [TETE, 0.5]]
		m.tube([[Vector3(0, 1.462, 0.0), 0.075, 0.08, blanc.darkened(0.12), cou], [Vector3(0, 1.472, 0.004), 0.142, 0.142, blanc.darkened(0.08), cou, 0.1],
			[Vector3(0, 1.5, 0.006), 0.148, 0.148, blanc, cou, 0.1], [Vector3(0, 1.515, 0.0), 0.07, 0.076, blanc, cou]], 22, Vector3.RIGHT, false)
	for s in [1.0, -1.0]:   # crevés : le haut de la manche, d'une autre teinte
		var b := BRAS_G if s > 0.0 else BRAS_D
		m.boule(Vector3(s * 0.196, 1.352, 0.0), Vector3(0.066, 0.078, 0.07), autre if habit != "paysan" else blanc, [[b, 1.0]], 9, 6)
	if femme:
		var devant := blanc if k % 2 == 0 else autre   # la pièce d'estomac, en pointe à la taille
		m.tube([[Vector3(0, 1.05, 0.08), 0.014, 0.039, devant, [[TORSE, 1.0]]], [Vector3(0, 1.14, 0.08), 0.034, 0.04, devant, [[TORSE, 1.0]]],
			[Vector3(0, 1.28, 0.11), 0.056, 0.045, devant, [[TORSE, 1.0]]], [Vector3(0, 1.385, 0.09), 0.068, 0.043, devant, [[TORSE, 1.0]]]], 10)
		if habit != "paysan":   # attifet : la coiffe en cœur, sur l'arrière de la tête
			m.tube([[Vector3(0, 1.832, -0.02), 0.002, 0.002, autre, t], [Vector3(0, 1.82, -0.024), 0.05, 0.05, autre, t], [Vector3(0, 1.79, -0.034), 0.09, 0.086, autre, t], [Vector3(0, 1.74, -0.05), 0.102, 0.086, autre, t],
				[Vector3(0, 1.68, -0.062), 0.099, 0.074, autre, t], [Vector3(0, 1.62, -0.07), 0.082, 0.056, autre.darkened(0.1), t]], 14, Vector3.RIGHT, false)
			m.tube([[Vector3(0, 1.822, 0.022), 0.05, 0.05, blanc, t], [Vector3(0, 1.79, 0.03), 0.088, 0.062, blanc, t]], 12, Vector3.RIGHT, false)
		return
	for s in [1.0, -1.0]:   # haut-de-chausses
		var c := CUISSE_G if s > 0.0 else CUISSE_D
		var teinte := autre if habit != "paysan" else Color(0.42, 0.33, 0.23)
		var ampleur := 1.0 if habit != "paysan" else 0.82
		m.tube([[Vector3(s * 0.084, 0.9, 0.0), 0.09, 0.1, teinte, [[c, 0.5], [BASSIN, 0.5]]], [Vector3(s * 0.098, 0.8, 0.004), 0.116 * ampleur, 0.128 * ampleur, teinte, [[c, 0.85], [BASSIN, 0.15]], 0.05],
			[Vector3(s * 0.102, 0.7, 0.006), 0.118 * ampleur, 0.126 * ampleur, teinte, [[c, 1.0]], 0.05], [Vector3(s * 0.1, 0.61, 0.006), 0.09 * ampleur, 0.094 * ampleur, teinte.darkened(0.12), [[c, 1.0]]],
			[Vector3(s * 0.1, 0.565, 0.006), 0.068, 0.072, teinte.darkened(0.3), [[c, 1.0]]]], 11)
	if not habit in ["paysan", "soldat"] and k % 3 != 2:   # béret et sa plume
		var beret: Color = (DRAP[(k * 5 + 2) % 4] as Color).darkened(0.15)
		m.tube([[Vector3(0, 1.735, -0.012), 0.097, 0.108, beret.darkened(0.25), t], [Vector3(0, 1.754, -0.016), 0.138, 0.146, beret.darkened(0.1), t, 0.03], [Vector3(0.012, 1.782, -0.02), 0.142, 0.15, beret, t, 0.03],
			[Vector3(0.012, 1.806, -0.02), 0.075, 0.085, beret, t]], 14)
		m.tube([[Vector3(0.118, 1.765, 0.02), 0.01, 0.012, blanc, t], [Vector3(0.14, 1.815, -0.05), 0.013, 0.034, blanc, t], [Vector3(0.138, 1.84, -0.13), 0.011, 0.034, blanc, t],
			[Vector3(0.12, 1.822, -0.2), 0.005, 0.014, blanc.darkened(0.1), t]], 6)


static func _pantalon(k: int, habit: String) -> Color:
	if SERVICES.has(habit):
		return SERVICES[habit][1]
	return OCRE if habit == "troupe" else (REDINGOTE[(k * 3 + 1) % 4] as Color).lightened(0.05 if habit == "citadin" else 0.14)


## XIXe siècle. Les hommes : pantalon, gilet et cravate sous la redingote, haut-de-forme ; ceux que l'on dirige, en
## blouse et en casquette. Les femmes : robe à tournure, châle et capote ; ou tablier. Aux champs : le chapeau de paille.
static func _a_l_industrie(m: Mailleur, femme: bool, k: int, habit: String, l: float, tissu: Color) -> void:
	var t := [[TETE, 1.0]]
	var blanc := ECRU.lightened(0.35)
	var autre: Color = (ROBE[(k * 7 + 1) % 4] as Color).lightened(0.12)
	var cou := [[TORSE, 0.5], [TETE, 0.5]]
	m.tube([[Vector3(0, 1.45, 0.0), 0.088, 0.086, blanc.darkened(0.06), [[TORSE, 1.0]]], [Vector3(0, 1.49, 0.004), 0.066, 0.07, blanc, cou], [Vector3(0, 1.522, 0.004), 0.062, 0.067, blanc, cou]], 14, Vector3.RIGHT, false)
	if femme:
		# La tournure : la robe se relève derrière la taille, puis retombe.
		m.tube([[Vector3(0, 1.02, -0.09), 0.1, 0.03, tissu, [[BASSIN, 1.0]]], [Vector3(0, 0.95, -0.13), 0.15, 0.085, tissu.lightened(0.05), [[BASSIN, 1.0]]], [Vector3(0, 0.84, -0.145), 0.17, 0.09, tissu.lightened(0.03), _pan.bind(0.55)],
			[Vector3(0, 0.55, -0.15), 0.2, 0.1, tissu, _pan.bind(0.88)], [Vector3(0, 0.3, -0.17), 0.23, 0.1, tissu, _pan.bind(0.84)], [Vector3(0, 0.06, -0.18), 0.26, 0.11, tissu.darkened(0.12), _pan.bind(0.8)]], 12)
		if habit == "citadin":
			if k % 3 != 1:   # le châle
				m.tube([[Vector3(0, 1.47, -0.02), 0.1, 0.088, autre, [[TORSE, 1.0]], 0.03], [Vector3(0, 1.41, -0.008), 0.2 * l, 0.13, autre, [[TORSE, 1.0]], 0.03], [Vector3(0, 1.28, -0.012), 0.232 * l, 0.152, autre.darkened(0.08), [[TORSE, 1.0]], 0.04],
					[Vector3(0, 1.19, -0.03), 0.236 * l, 0.15, autre.darkened(0.2), [[TORSE, 1.0]], 0.05]], 16, Vector3.RIGHT, false)
			m.tube([[Vector3(0, 1.72, -0.135), 0.03, 0.05, autre, t], [Vector3(0, 1.72, -0.12), 0.08, 0.085, autre, t], [Vector3(0, 1.725, -0.05), 0.104, 0.112, autre, t], [Vector3(0, 1.73, 0.03), 0.112, 0.118, autre.lightened(0.1), t],
				[Vector3(0, 1.75, 0.075), 0.12, 0.112, blanc, t]], 14, Vector3.RIGHT, false)   # la capote, ouverte sur le visage
			m.boule(Vector3(0, 1.54, 0.075), Vector3(0.036, 0.02, 0.014), autre, t, 7, 4)
		else:   # le tablier et, pour qui ne porte pas de chapeau, un fichu
			m.tube([[Vector3(0, 1.03, 0.112), 0.1, 0.022, blanc, [[BASSIN, 0.6], [TORSE, 0.4]]], [Vector3(0, 0.92, 0.136), 0.112, 0.03, blanc, _pan.bind(0.3)], [Vector3(0, 0.82, 0.158), 0.12, 0.034, blanc, _pan.bind(0.75)],
				[Vector3(0, 0.52, 0.212), 0.13, 0.046, blanc, _pan.bind(0.9)], [Vector3(0, 0.36, 0.238), 0.134, 0.048, blanc, _pan.bind(0.85)], [Vector3(0, 0.3, 0.246), 0.135, 0.048, blanc.darkened(0.08), _pan.bind(0.84)]], 12)
			if habit == "" and k % 2 == 0:
				m.tube([[Vector3(0, 1.822, -0.012), 0.002, 0.002, autre, t], [Vector3(0, 1.81, -0.014), 0.05, 0.06, autre, t], [Vector3(0, 1.782, -0.02), 0.086, 0.1, autre, t], [Vector3(0, 1.735, -0.032), 0.1, 0.104, autre, t],
					[Vector3(0, 1.66, -0.06), 0.1, 0.078, autre.darkened(0.08), t], [Vector3(0, 1.58, -0.085), 0.07, 0.045, autre.darkened(0.15), t]], 14, Vector3.RIGHT, false)
		return
	_jambes(m, _pantalon(k, habit))
	var drap := _pantalon(k, habit)
	if habit in ["paysan", "troupe"]:
		return
	var gilet: Color = autre if habit == "citadin" else tissu.darkened(0.35)
	m.tube([[Vector3(0, 1.02, 0.1), 0.05, 0.022, gilet, [[TORSE, 0.7], [BASSIN, 0.3]]], [Vector3(0, 1.14, 0.09), 0.058, 0.026, gilet, [[TORSE, 1.0]]], [Vector3(0, 1.28, 0.115), 0.056, 0.036, gilet, [[TORSE, 1.0]]],
		[Vector3(0, 1.4, 0.088), 0.046, 0.034, blanc, [[TORSE, 1.0]]], [Vector3(0, 1.45, 0.07), 0.03, 0.022, blanc, [[TORSE, 1.0]]]], 10)
	if habit == "citadin":
		for s in [1.0, -1.0]:   # les revers de la redingote, et le nœud de la cravate
			m.tube([[Vector3(s * 0.045, 1.13, 0.114), 0.012, 0.01, tissu.lightened(0.08), [[TORSE, 1.0]]], [Vector3(s * 0.068, 1.3, 0.142), 0.03, 0.01, tissu.lightened(0.08), [[TORSE, 1.0]]], [Vector3(s * 0.076, 1.42, 0.098), 0.022, 0.014, tissu.lightened(0.08), [[TORSE, 1.0]]]], 6)
		m.boule(Vector3(0, 1.468, 0.078), Vector3(0.034, 0.016, 0.014), Color(0.12, 0.1, 0.11), cou, 7, 4)
		if k % 3 != 2:   # haut-de-forme
			var soie := Color(0.1, 0.1, 0.12) if k % 2 == 0 else Color(0.2, 0.16, 0.14)
			m.tube([[Vector3(0, 1.744, -0.012), 0.094, 0.108, soie, t], [Vector3(0, 1.75, -0.012), 0.142, 0.158, soie, t], [Vector3(0, 1.764, -0.012), 0.14, 0.156, soie.lightened(0.06), t], [Vector3(0, 1.768, -0.012), 0.095, 0.108, soie, t],
				[Vector3(0, 1.86, -0.014), 0.09, 0.103, soie, t], [Vector3(0, 1.945, -0.016), 0.099, 0.113, soie, t], [Vector3(0, 1.952, -0.016), 0.09, 0.103, soie.lightened(0.05), t]], 18)
			m.tube([[Vector3(0, 1.772, -0.012), 0.0975, 0.1105, soie.lightened(0.18), t], [Vector3(0, 1.796, -0.012), 0.0965, 0.1095, soie.lightened(0.18), t]], 16, Vector3.RIGHT, false)
	elif k % 4 != 3 and habit != "appele":   # casquette ; le réserviste met un képi
		var drap_ := drap.lightened(0.1)
		m.tube([[Vector3(0, 1.738, -0.012), 0.096, 0.109, drap_.darkened(0.25), t], [Vector3(0, 1.762, -0.014), 0.1, 0.113, drap_.darkened(0.1), t], [Vector3(0, 1.79, -0.018), 0.116, 0.126, drap_, t, 0.02], [Vector3(0, 1.815, -0.024), 0.085, 0.095, drap_, t, 0.02]], 14)
		m.tube([[Vector3(0, 1.75, 0.075), 0.078, 0.02, Color(0.1, 0.09, 0.09), t], [Vector3(0, 1.744, 0.115), 0.066, 0.03, Color(0.1, 0.09, 0.09), t], [Vector3(0, 1.734, 0.15), 0.03, 0.01, Color(0.1, 0.09, 0.09), t]], 8, Vector3.RIGHT)


## Le pantalon, droit jusqu'au soulier.
static func _jambes(m: Mailleur, drap: Color) -> void:
	for s in [1.0, -1.0]:
		var c := CUISSE_G if s > 0.0 else CUISSE_D
		var j := c + 1
		m.tube([[Vector3(s * 0.084, 0.93, 0.0), 0.084, 0.094, drap, [[c, 0.5], [BASSIN, 0.5]]], [Vector3(s * 0.096, 0.78, 0.005), 0.092, 0.099, drap, [[c, 1.0]]], [Vector3(s * 0.1, 0.52, 0.006), 0.072, 0.077, drap, [[c, 0.6], [j, 0.4]]],
			[Vector3(s * 0.1, 0.44, 0.0), 0.072, 0.077, drap, [[c, 0.3], [j, 0.7]]], [Vector3(s * 0.1, 0.25, -0.006), 0.07, 0.076, drap, [[j, 1.0]]], [Vector3(s * 0.1, 0.085, 0.004), 0.066, 0.076, drap.darkened(0.15), [[j, 1.0]]]], 10, Vector3.RIGHT, false)


## Les équipes que l'on dirige. Police : la pèlerine et le képi. Pompiers : le casque de laiton et le large ceinturon.
## Hôpital : la blouse blanche, le brassard vert et la sacoche. Éboueurs : le tablier de cuir, le foulard et les bottes.
static func _en_service(m: Mailleur, k: int, habit: String, l: float, tissu: Color) -> void:
	var t := [[TETE, 1.0]]
	var dos := [[TORSE, 1.0]]
	var taille := [[BASSIN, 0.6], [TORSE, 0.4]]
	var cou := [[TORSE, 0.5], [TETE, 0.5]]
	var noir := Color(0.09, 0.08, 0.08)
	var laiton := BRONZE.lightened(0.18)
	var argent := FER.lightened(0.3)
	_jambes(m, _pantalon(k, habit))
	var col: Color = {"pompiers": OCRE, "eboueurs": OCRE.lightened(0.05), "hopital": tissu}.get(habit, tissu.lightened(0.06))
	m.tube([[Vector3(0, 1.445, -0.002), 0.092, 0.09, col.darkened(0.1), dos], [Vector3(0, 1.485, 0.002), 0.07, 0.074, col, cou], [Vector3(0, 1.518, 0.004), 0.064, 0.068, col, cou]], 14, Vector3.RIGHT, false)
	m.tube([[Vector3(0, 1.485, -0.004), 0.076, 0.074, tissu, dos], [Vector3(0, 1.448, -0.004), 0.152 * l, 0.1, tissu, dos], [Vector3(0, 1.4, -0.002), 0.206 * l, 0.118, tissu, dos]], 14, Vector3.RIGHT, false)   # les épaules
	var ceinture := noir if habit != "eboueurs" else CUIR[2]
	var haut := 1.05 if habit == "pompiers" else 1.035
	m.tube([[Vector3(0, 0.985, 0.005), 0.176 * l, 0.142, ceinture, taille], [Vector3(0, haut, 0.005), 0.172 * l, 0.138, ceinture, taille]], 16, Vector3.RIGHT, false)
	m.boule(Vector3(0, 1.012, 0.146), Vector3(0.028, 0.024, 0.008), laiton, taille, 8, 4)
	if habit in ["police", "pompiers"]:   # deux rangs de boutons
		for s in [1.0, -1.0]:
			for b in 5:
				m.boule(Vector3(s * (0.036 + 0.007 * b), 1.09 + 0.066 * b, 0.118 + 0.026 * sin(b * 0.6)), Vector3.ONE * 0.0095, argent if habit == "police" else laiton, dos, 5, 3)
	match habit:
		"police":
			if k % 2 == 0:   # la pèlerine
				var cape := tissu.darkened(0.12)
				m.tube([[Vector3(0, 1.475, -0.004), 0.1, 0.092, cape, dos], [Vector3(0, 1.425, -0.004), 0.2 * l, 0.13, cape, dos, 0.02], [Vector3(0, 1.32, -0.004), 0.25 * l, 0.166, cape, dos, 0.03],
					[Vector3(0, 1.17, -0.004), 0.272 * l, 0.19, cape, dos, 0.05], [Vector3(0, 1.155, -0.004), 0.268 * l, 0.186, cape.darkened(0.25), dos, 0.05]], 18, Vector3.RIGHT, false)
				m.boule(Vector3(0, 1.452, 0.098), Vector3(0.024, 0.01, 0.008), argent, dos, 7, 4)
			m.tube([[Vector3(0, 1.732, -0.012), 0.099, 0.112, noir, t], [Vector3(0, 1.768, -0.012), 0.099, 0.112, noir, t], [Vector3(0, 1.77, -0.012), 0.1005, 0.1135, argent, t], [Vector3(0, 1.78, -0.012), 0.1, 0.113, argent, t],
				[Vector3(0, 1.782, -0.012), 0.098, 0.111, tissu.lightened(0.05), t], [Vector3(0, 1.842, -0.006), 0.09, 0.1, tissu.lightened(0.05), t], [Vector3(0, 1.85, -0.004), 0.08, 0.09, tissu, t], [Vector3(0, 1.846, -0.004), 0.03, 0.034, tissu, t]], 16)
			m.tube([[Vector3(0, 1.742, 0.076), 0.08, 0.02, noir, t], [Vector3(0, 1.732, 0.12), 0.066, 0.028, noir, t], [Vector3(0, 1.72, 0.152), 0.032, 0.01, noir, t]], 8, Vector3.RIGHT)
			m.boule(Vector3(0, 1.815, 0.099), Vector3(0.016, 0.018, 0.006), argent, t, 7, 4)
		"pompiers":
			m.tube([[Vector3(0, 1.712, -0.012), 0.128, 0.15, laiton.darkened(0.22), t], [Vector3(0, 1.722, -0.012), 0.13, 0.152, laiton, t], [Vector3(0, 1.738, -0.012), 0.106, 0.12, laiton, t], [Vector3(0, 1.79, -0.013), 0.102, 0.116, laiton, t],
				[Vector3(0, 1.838, -0.014), 0.078, 0.092, laiton.lightened(0.05), t], [Vector3(0, 1.862, -0.014), 0.03, 0.04, laiton, t]], 18)
			var cimier := []
			for c in 9:
				var a := lerpf(-1.25, 1.45, c / 8.0)
				cimier.append([Vector3(0, 1.755 + cos(a) * 0.118, -0.014 - sin(a) * 0.13), 0.011, 0.01 + 0.02 * cos(a * 0.7), laiton.lightened(0.08), t])
			m.tube(cimier, 7)
			m.boule(Vector3(0, 1.775, 0.108), Vector3(0.034, 0.036, 0.008), laiton.lightened(0.15), t, 9, 6)   # la plaque de la ville
			m.tube([[Vector3(0, 1.0, -0.15), 0.05, 0.02, OCRE, taille], [Vector3(0, 1.045, -0.15), 0.05, 0.02, OCRE, taille]], 8, Vector3.RIGHT, false)
			var corde := []   # la corde, roulée en bandoulière
			for c in 21:
				var a := TAU * c / 20.0
				corde.append([Vector3(cos(a) * lerpf(0.19, 0.225, sin(PI * c / 20.0)) * l, 1.21 - cos(a) * 0.2, 0.008 + sin(a) * 0.158), 0.02, 0.022, PAILLE.darkened(0.12), dos, 0.12])
			m.tube(corde, 6, Vector3(0.35, 1.0, 0.0).normalized(), false)
		"hopital":
			var vert := Color(0.13, 0.42, 0.28)
			m.tube([[Vector3(0, 1.734, -0.012), 0.099, 0.112, tissu.darkened(0.1), t], [Vector3(0, 1.775, -0.012), 0.101, 0.114, tissu, t], [Vector3(0, 1.832, -0.012), 0.094, 0.106, tissu, t, 0.03], [Vector3(0, 1.845, -0.012), 0.05, 0.06, tissu.darkened(0.05), t]], 16)
			m.tube([[Vector3(0, 1.742, -0.012), 0.1015, 0.1145, vert, t], [Vector3(0, 1.758, -0.012), 0.1015, 0.1145, vert, t]], 16, Vector3.RIGHT, false)
			m.tube([[Vector3(0.196, 1.33, 0.0), 0.064, 0.068, vert, [[BRAS_G, 1.0]]], [Vector3(0.203, 1.25, 0.0), 0.06, 0.064, vert, [[BRAS_G, 1.0]]]], 10, Vector3.RIGHT, false)
			for b in 5:
				m.boule(Vector3(0.03, 1.08 + 0.07 * b, 0.116 + 0.028 * sin(b * 0.6)), Vector3.ONE * 0.008, argent, dos, 5, 3)
			var cuir: Color = CUIR[1]   # la sacoche et sa courroie
			m.tube([[Vector3(-0.215, 0.76, -0.03), 0.04, 0.1, cuir.darkened(0.15), [[BASSIN, 1.0]]], [Vector3(-0.222, 0.79, -0.03), 0.046, 0.11, cuir, [[BASSIN, 1.0]]], [Vector3(-0.215, 0.92, -0.03), 0.042, 0.108, cuir, [[BASSIN, 1.0]]], [Vector3(-0.21, 0.935, -0.03), 0.03, 0.09, cuir.lightened(0.1), [[BASSIN, 1.0]]]], 10)
			var courroie := []
			for c in 13:
				var a := lerpf(-0.6, PI * 1.12, c / 12.0)
				courroie.append([Vector3(-cos(a) * 0.2 * l, 1.18 + cos(a) * -0.24, 0.006 + sin(a) * 0.152), 0.006, 0.014, cuir, dos])
			m.tube(courroie, 5, Vector3(-0.4, 1.0, 0.0).normalized(), false)
		"eboueurs":
			var cuir: Color = CUIR[2]
			m.tube([[Vector3(0, 1.31, 0.128), 0.09, 0.024, cuir, dos], [Vector3(0, 1.14, 0.108), 0.108, 0.026, cuir, dos], [Vector3(0, 1.0, 0.122), 0.118, 0.026, cuir, taille], [Vector3(0, 0.86, 0.15), 0.128, 0.034, cuir, _pan.bind(0.6)],
				[Vector3(0, 0.62, 0.178), 0.134, 0.04, cuir, _pan.bind(0.85)], [Vector3(0, 0.55, 0.182), 0.134, 0.04, cuir.darkened(0.2), _pan.bind(0.85)]], 12)
			m.boule(Vector3(0, 1.455, 0.09), Vector3(0.03, 0.026, 0.02), OCRE, cou, 7, 4)   # le nœud du foulard
			for s in [1.0, -1.0]:   # les bottes
				var j := JAMBE_G if s > 0.0 else JAMBE_D
				m.tube([[Vector3(s * 0.1, 0.42, -0.002), 0.079, 0.085, noir.lightened(0.05), [[j, 1.0]]], [Vector3(s * 0.1, 0.26, -0.006), 0.074, 0.081, noir.lightened(0.05), [[j, 1.0]]], [Vector3(s * 0.1, 0.08, 0.004), 0.069, 0.08, noir, [[j, 1.0]]]], 10, Vector3.RIGHT, false)
			var drap := tissu.darkened(0.35)
			m.tube([[Vector3(0, 1.738, -0.012), 0.096, 0.109, drap.darkened(0.25), t], [Vector3(0, 1.768, -0.014), 0.1, 0.113, drap, t], [Vector3(0, 1.795, -0.018), 0.118, 0.128, drap, t, 0.02], [Vector3(0, 1.818, -0.022), 0.085, 0.095, drap, t, 0.02]], 14)
			m.tube([[Vector3(0, 1.75, 0.075), 0.078, 0.02, noir, t], [Vector3(0, 1.744, 0.115), 0.066, 0.03, noir, t], [Vector3(0, 1.734, 0.15), 0.03, 0.01, noir, t]], 8, Vector3.RIGHT)
			m.boule(Vector3(0, 1.772, 0.104), Vector3(0.024, 0.014, 0.006), laiton, t, 8, 4)


## 1914. Les femmes : corsage clair, jupe droite et ceinturée, chapeau à ruban ; les hommes : complet, cravate, melon ou
## canotier. Aux champs : le chapeau de paille ; ceux que l'on dirige : la casquette.
static func _a_l_ere_moderne(m: Mailleur, femme: bool, k: int, habit: String, l: float, tissu: Color) -> void:
	var t := [[TETE, 1.0]]
	var dos := [[TORSE, 1.0]]
	var blanc := ECRU.lightened(0.45)
	var autre: Color = ROBE_14[(k * 7 + 2) % 4]
	var cou := [[TORSE, 0.5], [TETE, 0.5]]
	m.tube([[Vector3(0, 1.45, 0.0), 0.088, 0.086, blanc.darkened(0.06), dos], [Vector3(0, 1.49, 0.004), 0.066, 0.07, blanc, cou], [Vector3(0, 1.518, 0.004), 0.062, 0.067, blanc, cou]], 14, Vector3.RIGHT, false)
	if femme:
		var clair := blanc if k % 2 == 0 else tissu.lightened(0.3)   # le corsage, croisé, et le large col
		m.tube([[Vector3(0, 1.06, 0.006), 0.156 * l, 0.115, clair.darkened(0.06), dos], [Vector3(0, 1.15, 0.01), 0.154 * l, 0.118, clair, dos, 0.02], [Vector3(0, 1.28, 0.018), 0.186 * l, 0.142, clair, dos, 0.02],
			[Vector3(0, 1.385, 0.008), 0.192 * l, 0.125, clair, dos, 0.02], [Vector3(0, 1.44, 0.0), 0.142, 0.1, clair, dos]], 16, Vector3.RIGHT, false)
		m.tube([[Vector3(0, 1.462, -0.01), 0.108, 0.094, tissu.darkened(0.1), dos], [Vector3(0, 1.405, -0.012), 0.2 * l, 0.134, tissu.darkened(0.1), dos], [Vector3(0, 1.39, -0.012), 0.2 * l, 0.134, tissu.darkened(0.2), dos]], 14, Vector3.RIGHT, false)
		m.tube([[Vector3(0, 1.012, 0.005), 0.168 * l, 0.128, autre.darkened(0.2), [[BASSIN, 0.6], [TORSE, 0.4]]], [Vector3(0, 1.066, 0.005), 0.162 * l, 0.122, autre.darkened(0.2), [[TORSE, 0.7], [BASSIN, 0.3]]]], 14, Vector3.RIGHT, false)
		if habit == "paysan":
			m.tube([[Vector3(0, 1.0, 0.116), 0.1, 0.022, blanc, [[BASSIN, 0.8], [TORSE, 0.2]]], [Vector3(0, 0.84, 0.152), 0.112, 0.034, blanc, _pan.bind(0.74)], [Vector3(0, 0.66, 0.166), 0.115, 0.044, blanc, _pan.bind(0.84)], [Vector3(0, 0.5, 0.176), 0.118, 0.05, blanc, _pan.bind(0.9)],
				[Vector3(0, 0.36, 0.184), 0.118, 0.052, blanc.darkened(0.08), _pan.bind(0.85)]], 12)
		elif k % 4 != 3:   # le chapeau, un peu penché, son ruban et ses fleurs
			var paille := PAILLE.lightened(0.12) if k % 3 == 0 else autre.darkened(0.15)
			m.tube([[Vector3(0, 1.75, -0.02), 0.095, 0.108, paille.darkened(0.2), t], [Vector3(0.004, 1.756, -0.02), 0.176, 0.186, paille.darkened(0.1), t], [Vector3(0.004, 1.768, -0.02), 0.174, 0.184, paille, t], [Vector3(0.004, 1.778, -0.02), 0.108, 0.12, paille, t],
				[Vector3(0.006, 1.842, -0.024), 0.1, 0.11, paille, t], [Vector3(0.006, 1.862, -0.024), 0.06, 0.068, paille.lightened(0.05), t]], 18)
			var ruban := tissu.lightened(0.05) if k % 3 != 0 else autre
			m.tube([[Vector3(0.004, 1.78, -0.02), 0.111, 0.123, ruban, t], [Vector3(0.005, 1.808, -0.022), 0.107, 0.118, ruban, t]], 16, Vector3.RIGHT, false)
			for b in 3:
				m.boule(Vector3(0.1 - 0.012 * b, 1.8 + 0.012 * (b % 2), 0.03 - 0.045 * b), Vector3.ONE * 0.026, [blanc, OCRE.lightened(0.2), blanc.darkened(0.1)][b], t, 7, 5)
		return
	var costume := habit == "citadin"
	m.tube([[Vector3(0, 1.485, -0.004), 0.076, 0.074, tissu, dos], [Vector3(0, 1.448, -0.004), 0.152 * l, 0.1, tissu, dos], [Vector3(0, 1.4, -0.002), 0.206 * l, 0.118, tissu, dos]], 14, Vector3.RIGHT, false)   # les épaules
	_jambes(m, tissu.darkened(0.12) if costume else _pantalon(k, habit))
	if habit in ["paysan", "troupe"]:
		return
	var cravate: Color = [OCRE.darkened(0.1), Color(0.12, 0.2, 0.34), Color(0.1, 0.1, 0.11), Color(0.2, 0.32, 0.22)][k % 4]
	m.tube([[Vector3(0, 1.18, 0.104), 0.022, 0.03, blanc, dos], [Vector3(0, 1.3, 0.12), 0.044, 0.032, blanc, dos], [Vector3(0, 1.4, 0.09), 0.044, 0.034, blanc, dos], [Vector3(0, 1.45, 0.07), 0.03, 0.022, blanc, dos]], 10)
	m.tube([[Vector3(0, 1.2, 0.135), 0.014, 0.006, cravate, dos], [Vector3(0, 1.32, 0.153), 0.019, 0.006, cravate, dos], [Vector3(0, 1.43, 0.108), 0.013, 0.008, cravate, dos], [Vector3(0, 1.47, 0.078), 0.018, 0.012, cravate, cou]], 6)
	if costume:
		for s in [1.0, -1.0]:   # les revers, et les deux boutons du veston
			m.tube([[Vector3(s * 0.02, 1.15, 0.128), 0.012, 0.008, tissu.lightened(0.07), dos], [Vector3(s * 0.058, 1.3, 0.146), 0.032, 0.009, tissu.lightened(0.07), dos], [Vector3(s * 0.07, 1.42, 0.1), 0.022, 0.014, tissu.lightened(0.07), dos]], 6)
		for b in 2:
			m.boule(Vector3(0, 1.07 + 0.055 * b, 0.118 + 0.006 * b), Vector3.ONE * 0.009, tissu.darkened(0.5), dos, 5, 3)
	if costume and k % 3 == 0:   # le canotier
		m.tube([[Vector3(0, 1.75, -0.012), 0.096, 0.109, PAILLE.darkened(0.15), t], [Vector3(0, 1.753, -0.012), 0.158, 0.17, PAILLE.darkened(0.1), t], [Vector3(0, 1.765, -0.012), 0.158, 0.17, PAILLE.lightened(0.1), t], [Vector3(0, 1.767, -0.012), 0.1, 0.113, PAILLE, t],
			[Vector3(0, 1.838, -0.013), 0.098, 0.111, PAILLE.lightened(0.05), t], [Vector3(0, 1.842, -0.013), 0.04, 0.05, PAILLE.lightened(0.1), t]], 18)
		m.tube([[Vector3(0, 1.77, -0.012), 0.103, 0.116, cravate, t], [Vector3(0, 1.805, -0.012), 0.102, 0.115, cravate, t]], 16, Vector3.RIGHT, false)
	elif costume and k % 3 == 1:   # le melon
		var feutre := Color(0.1, 0.09, 0.09)
		m.tube([[Vector3(0, 1.748, -0.012), 0.096, 0.109, feutre, t], [Vector3(0, 1.758, -0.012), 0.14, 0.152, feutre, t], [Vector3(0, 1.768, -0.012), 0.138, 0.15, feutre.lightened(0.07), t], [Vector3(0, 1.77, -0.012), 0.1, 0.113, feutre, t],
			[Vector3(0, 1.822, -0.013), 0.099, 0.112, feutre.lightened(0.03), t], [Vector3(0, 1.858, -0.014), 0.076, 0.088, feutre.lightened(0.05), t], [Vector3(0, 1.878, -0.014), 0.03, 0.036, feutre.lightened(0.06), t]], 18)
	elif habit != "appele":
		var drap := (tissu if costume else _pantalon(k, habit)).lightened(0.08)
		m.tube([[Vector3(0, 1.738, -0.012), 0.096, 0.109, drap.darkened(0.25), t], [Vector3(0, 1.76, -0.014), 0.1, 0.113, drap.darkened(0.1), t], [Vector3(0, 1.785, -0.014), 0.128, 0.14, drap, t, 0.02], [Vector3(0, 1.806, -0.02), 0.09, 0.1, drap, t, 0.02]], 14)
		m.tube([[Vector3(0, 1.75, 0.075), 0.078, 0.02, drap.darkened(0.15), t], [Vector3(0, 1.744, 0.118), 0.066, 0.03, drap.darkened(0.15), t], [Vector3(0, 1.736, 0.152), 0.03, 0.01, drap.darkened(0.15), t]], 8, Vector3.RIGHT)


## Ce qui se porte par-dessus la tunique. Léger : calotte de bronze et plastron de lin. Lourd : casque à joues et à
## cimier, cuirasse, lambrequins de cuir et jambières. Au Moyen Âge : voir _vetir_de_fer.
static func maille_armure(quoi: String, femme: bool) -> ArrayMesh:
	var cle := "armure_%s%s" % [quoi, femme]
	if _mailles.has(cle):
		return _mailles[cle]
	var m := Mailleur.new()
	var l := 0.92 if femme else 1.0
	if quoi in DE_BUFFLE:
		_vetir_de_buffle(m, quoi, GUEDE if quoi == "pillard_morion" else OCRE, l)
		_mailles[cle] = m.finir(matiere_pillards() if quoi == "pillard_morion" else matiere_gens())
		return _mailles[cle]
	if quoi in DE_DRAP:
		_vetir_de_drap(m, quoi, GUEDE if quoi == "pillard_caban" else OCRE, l)
		_mailles[cle] = m.finir(matiere_pillards() if quoi == "pillard_caban" else matiere_gens())
		return _mailles[cle]
	if HABITS_DE_FER.has(quoi):
		_vetir_de_fer(m, HABITS_DE_FER[quoi][0], HABITS_DE_FER[quoi][1], GUEDE if quoi == "pillard" else OCRE, l)
		_mailles[cle] = m.finir(matiere_pillards() if quoi == "pillard" else matiere_gens())
		return _mailles[cle]
	var t := [[TETE, 1.0]]
	var lourd := quoi == "lourd"
	var plaque := BRONZE if lourd else Color(0.8, 0.76, 0.66)
	# Plastron : du ventre aux épaules, par-dessus la tunique et le manteau.
	m.tube([[Vector3(0, 0.99, 0.005), 0.19 * l, 0.142, plaque.darkened(0.12), [[TORSE, 0.6], [BASSIN, 0.4]]], [Vector3(0, 1.08, 0.006), 0.172 * l, 0.13, plaque, [[TORSE, 1.0]]],
		[Vector3(0, 1.18, 0.012), 0.184 * l, 0.142, plaque, [[TORSE, 1.0]]], [Vector3(0, 1.3, 0.02), 0.206 * l, 0.156, plaque.lightened(0.05), [[TORSE, 1.0]]],
		[Vector3(0, 1.4, 0.006), 0.21 * l, 0.138, plaque, [[TORSE, 1.0]]], [Vector3(0, 1.455, -0.004), 0.15, 0.105, plaque.darkened(0.1), [[TORSE, 1.0]]]], 16, Vector3.RIGHT, false)
	m.tube([[Vector3(0, 1.075, 0.006), 0.182 * l, 0.139, OCRE, [[TORSE, 1.0]]], [Vector3(0, 1.115, 0.008), 0.182 * l, 0.139, OCRE, [[TORSE, 1.0]]]], 16, Vector3.RIGHT, false)
	for s in [1.0, -1.0]:   # épaulières
		var b := BRAS_G if s > 0.0 else BRAS_D
		m.boule(Vector3(s * 0.182, 1.41, 0.0), Vector3(0.072, 0.056, 0.078), plaque.darkened(0.05), [[TORSE, 0.5], [b, 0.5]], 9, 5)
	# Lambrequins : bandes de cuir qui battent sur les cuisses.
	for k in 14:
		var a := TAU * (k + 0.5) / 14.0
		var u := Vector3(cos(a), 0.0, sin(a) * 0.82)
		var bande: Color = CUIR[2].darkened(0.1) if lourd else Color(0.72, 0.66, 0.54)
		m.tube([[Vector3(0, 1.0, 0.004) + u * 0.188, 0.03, 0.007, bande, [[BASSIN, 1.0]]], [Vector3(0, 0.76, 0.004) + u * 0.226, 0.034, 0.007, bande, _pan.bind(0.55)], [Vector3(0, 0.71, 0.004) + u * 0.23, 0.032, 0.01, BRONZE if lourd else OCRE, _pan.bind(0.55)]],
			5, Vector3(-sin(a), 0.0, cos(a)))
	# Le casque.
	var casque := BRONZE.lightened(0.06)
	m.tube([[Vector3(0, 1.715, -0.012), 0.112, 0.128, casque.darkened(0.15), t], [Vector3(0, 1.73, -0.012), 0.104, 0.119, casque, t], [Vector3(0, 1.775, -0.014), 0.097, 0.111, casque, t],
		[Vector3(0, 1.82, -0.014), 0.076, 0.087, casque, t], [Vector3(0, 1.848 if lourd else 1.86, -0.014), 0.04, 0.046, casque, t], [Vector3(0, 1.86 if lourd else 1.9, -0.014), 0.008, 0.009, casque, t]], 16)
	if lourd:
		m.tube([[Vector3(0, 1.72, -0.07), 0.098, 0.068, casque, t], [Vector3(0, 1.62, -0.078), 0.096, 0.066, casque, t], [Vector3(0, 1.545, -0.094), 0.108, 0.076, casque.darkened(0.15), t]], 12, Vector3.RIGHT, false)   # couvre-nuque
		for s in [1.0, -1.0]:   # joues
			m.tube([[Vector3(s * 0.093, 1.73, 0.02), 0.016, 0.062, casque, t], [Vector3(s * 0.088, 1.65, 0.038), 0.013, 0.05, casque, t], [Vector3(s * 0.072, 1.575, 0.062), 0.011, 0.034, casque.darkened(0.1), t], [Vector3(s * 0.062, 1.545, 0.07), 0.004, 0.012, casque.darkened(0.1), t]], 8)
			var g := JAMBE_G if s > 0.0 else JAMBE_D
			m.tube([[Vector3(s * 0.1, 0.53, 0.016), 0.058, 0.062, BRONZE, [[g, 1.0]]], [Vector3(s * 0.1, 0.46, 0.012), 0.067, 0.073, BRONZE, [[g, 1.0]]], [Vector3(s * 0.1, 0.33, -0.004), 0.069, 0.078, BRONZE, [[g, 1.0]]],
				[Vector3(s * 0.1, 0.16, 0.0), 0.054, 0.058, BRONZE.darkened(0.1), [[g, 1.0]]]], 10, Vector3.RIGHT, false)
		m.boule(Vector3(0, 1.69, 0.112), Vector3(0.009, 0.04, 0.012), casque, t, 6, 4)   # nasal
		var crin := []           # cimier de crin, du front à la nuque
		for k in 9:
			var a := lerpf(-0.95, 2.1, k / 8.0)
			crin.append([Vector3(0, 1.745 + cos(a) * 0.165, -0.014 - sin(a) * 0.175), 0.02, 0.05 * (0.55 + 0.45 * sin(PI * (k + 0.8) / 9.6)), OCRE, t, 0.12])
		m.tube(crin, 7)
	_mailles[cle] = m.finir(matiere_gens())
	return _mailles[cle]


## Moyen Âge. Le corps : « toile », un gambison matelassé, ou « mailles », un haubert jusqu'au genou et sa cotte d'armes aux
## couleurs du camp. Le casque : « chapel » de fer à large bord, « nasal », ou « heaume » fermé.
static func _vetir_de_fer(m: Mailleur, corps: String, casque: String, marque: Color, l: float) -> void:
	var fer := corps == "mailles"
	var col: Color = MAILLES if fer else Color(0.62, 0.54, 0.4)
	var bas := 0.47 if fer else 0.6
	var large := 0.228
	var trouble := 0.0 if fer else 0.05
	var anneaux := [[Vector3(0, bas, 0.004), large, large * 0.88, col.darkened(0.25), _pan.bind(0.8), trouble], [Vector3(0, bas + 0.03, 0.004), large, large * 0.88, col, _pan.bind(0.8), trouble],
		[Vector3(0, lerpf(bas, 0.86, 0.5), 0.004), 0.214, 0.19, col, _pan.bind(0.75), trouble], [Vector3(0, 0.86, 0.004), 0.2, 0.175, col, _pan.bind(0.55), trouble], [Vector3(0, 0.98, 0.004), 0.19 * l, 0.158, col, [[BASSIN, 0.8], [TORSE, 0.2]], trouble],
		[Vector3(0, 1.08, 0.006), 0.176 * l, 0.134, col, [[TORSE, 0.8], [BASSIN, 0.2]], trouble], [Vector3(0, 1.2, 0.012), 0.19 * l, 0.148, col, [[TORSE, 1.0]], trouble], [Vector3(0, 1.32, 0.012), 0.226 * l, 0.158, col, [[TORSE, 1.0]], trouble],
		[Vector3(0, 1.41, 0.0), 0.212 * l, 0.142, col, [[TORSE, 1.0]], trouble], [Vector3(0, 1.47, -0.006), 0.13, 0.108, col.darkened(0.1), [[TORSE, 1.0]], trouble], [Vector3(0, 1.52, -0.01), 0.09, 0.098, col.darkened(0.1), [[TORSE, 0.5], [TETE, 0.5]], trouble]]
	m.tube(anneaux, 16, Vector3.RIGHT, false)
	if fer:   # la cotte d'armes : sans manches, fendue, ceinturée de cuir
		var cotte := []
		for k in range(2, 9):
			var a: Array = anneaux[k].duplicate()
			a[1] += 0.009
			a[2] += 0.009
			a[3] = marque.darkened(0.2 if k == 2 else 0.0)
			cotte.append(a)
		m.tube(cotte, 16, Vector3.RIGHT, false)
	else:     # les piqûres du matelas
		for k in 5:
			var y := 0.72 + 0.13 * k
			m.tube([[Vector3(0, y - 0.004, 0.008), 0.215 - 0.034 * smoothstep(0.7, 1.0, y) + 0.03 * smoothstep(1.1, 1.3, y), 0.168, col.darkened(0.28), _pan.bind(0.5) if y < 1.0 else [[TORSE, 1.0]]],
				[Vector3(0, y + 0.004, 0.008), 0.215 - 0.034 * smoothstep(0.7, 1.0, y) + 0.03 * smoothstep(1.1, 1.3, y), 0.168, col.darkened(0.28), _pan.bind(0.5) if y < 1.0 else [[TORSE, 1.0]]]], 16, Vector3.RIGHT, false)
	m.tube([[Vector3(0, 1.0, 0.005), 0.196 * l, 0.156, CUIR[2].darkened(0.2), [[BASSIN, 0.6], [TORSE, 0.4]]], [Vector3(0, 1.045, 0.005), 0.194 * l, 0.154, CUIR[2].darkened(0.2), [[BASSIN, 0.5], [TORSE, 0.5]]]], 16, Vector3.RIGHT, false)
	for s in [1.0, -1.0]:   # manches, gants ; chausses de mailles
		var b := BRAS_G if s > 0.0 else BRAS_D
		var h := MAIN_G if s > 0.0 else MAIN_D
		m.tube([[Vector3(s * 0.16, 1.425, 0), 0.068, 0.074, col, [[TORSE, 0.6], [b, 0.4]], trouble], [Vector3(s * 0.194, 1.37, 0), 0.072, 0.077, col, [[b, 1.0]], trouble], [Vector3(s * 0.203, 1.26, 0), 0.062, 0.067, col, [[b, 1.0]], trouble],
			[Vector3(s * 0.21, 1.13, 0), 0.053, 0.056, col, [[b, 0.5], [b + 1, 0.5]], trouble], [Vector3(s * 0.214, 1.03, 0.004), 0.052, 0.055, col, [[b + 1, 1.0]], trouble], [Vector3(s * 0.216, 0.92, 0.006), 0.046, 0.048, col.darkened(0.15), [[b + 1, 0.6], [h, 0.4]], trouble]], 9, Vector3.RIGHT, false)
		if fer:
			var j := JAMBE_G if s > 0.0 else JAMBE_D
			m.tube([[Vector3(s * 0.1, 0.55, 0.006), 0.068, 0.074, col, [[j, 0.4], [j - 1, 0.6]]], [Vector3(s * 0.1, 0.44, 0.0), 0.07, 0.075, col, [[j, 1.0]]], [Vector3(s * 0.1, 0.32, -0.012), 0.071, 0.079, col, [[j, 1.0]]],
				[Vector3(s * 0.1, 0.12, -0.002), 0.052, 0.056, col, [[j, 1.0]]]], 9, Vector3.RIGHT, false)
	var t := [[TETE, 1.0]]
	var clair := FER.lightened(0.12)
	if casque != "heaume":   # le camail : de mailles, ou une cale de toile
		var tour: Color = MAILLES if fer else Color(0.76, 0.7, 0.58)
		m.tube([[Vector3(0, 1.47, -0.012), 0.142, 0.118, tour.darkened(0.1), [[TORSE, 0.8], [TETE, 0.2]]], [Vector3(0, 1.53, -0.03), 0.104, 0.09, tour, t], [Vector3(0, 1.62, -0.052), 0.103, 0.078, tour, t],
			[Vector3(0, 1.7, -0.046), 0.106, 0.092, tour, t], [Vector3(0, 1.76, -0.02), 0.1, 0.112, tour, t]], 12, Vector3.RIGHT, false)
	match casque:
		"chapel":
			m.tube([[Vector3(0, 1.735, -0.01), 0.186, 0.2, FER.darkened(0.25), t], [Vector3(0, 1.75, -0.01), 0.186, 0.2, FER, t], [Vector3(0, 1.778, -0.012), 0.122, 0.136, FER, t], [Vector3(0, 1.79, -0.012), 0.11, 0.124, clair, t],
				[Vector3(0, 1.85, -0.014), 0.086, 0.097, clair, t], [Vector3(0, 1.885, -0.014), 0.03, 0.034, clair, t]], 16)
		"nasal":
			m.tube([[Vector3(0, 1.725, -0.012), 0.118, 0.132, FER.darkened(0.25), t], [Vector3(0, 1.75, -0.012), 0.114, 0.128, FER, t], [Vector3(0, 1.8, -0.014), 0.098, 0.11, clair, t], [Vector3(0, 1.86, -0.016), 0.062, 0.069, clair, t], [Vector3(0, 1.92, -0.018), 0.006, 0.007, clair, t]], 14)
			m.tube([[Vector3(0, 1.745, 0.112), 0.017, 0.01, FER, t], [Vector3(0, 1.65, 0.128), 0.013, 0.007, FER, t]], 5)
		"heaume":
			m.tube([[Vector3(0, 1.5, 0.01), 0.108, 0.13, FER.darkened(0.25), t], [Vector3(0, 1.53, 0.01), 0.116, 0.138, FER, t], [Vector3(0, 1.655, 0.006), 0.119, 0.14, FER, t], [Vector3(0, 1.78, -0.002), 0.114, 0.13, clair, t], [Vector3(0, 1.85, -0.006), 0.098, 0.112, clair, t],
				[Vector3(0, 1.872, -0.006), 0.06, 0.068, clair, t]], 16)
			for s in [1.0, -1.0]:   # la vue : deux fentes noires, et la croix de laiton entre elles
				m.boule(Vector3(s * 0.046, 1.69, 0.128), Vector3(0.036, 0.0075, 0.02), Color(0.02, 0.02, 0.02), t, 7, 4)
			m.tube([[Vector3(0, 1.56, 0.144), 0.011, 0.008, BRONZE, t], [Vector3(0, 1.79, 0.132), 0.011, 0.008, BRONZE, t]], 5)
			m.tube([[Vector3(-0.09, 1.665, 0.098), 0.009, 0.008, BRONZE, t], [Vector3(0, 1.665, 0.147), 0.009, 0.008, BRONZE, t], [Vector3(0.09, 1.665, 0.098), 0.009, 0.008, BRONZE, t]], 5, Vector3.UP)
			m.tube([[Vector3(0, 1.868, -0.006), 0.03, 0.03, marque, t], [Vector3(0, 1.93, -0.02), 0.035, 0.045, marque, t, 0.2], [Vector3(0, 1.99, -0.07), 0.022, 0.04, marque, t, 0.2], [Vector3(0, 1.985, -0.13), 0.006, 0.012, marque, t]], 8)   # plumet


## Renaissance. Le corps : un buffle sans manches, à longues basques, et l'écharpe aux couleurs du camp ; ou, pour qui est
## protégé, une cuirasse d'acier et ses tassettes. La tête : grand feutre à plume du mousquetaire et sa bandoulière de
## charges, bonnet du canonnier, morion à crête.
static func _vetir_de_buffle(m: Mailleur, quoi: String, marque: Color, l: float) -> void:
	var fer := quoi in ["mousquetaire_fer", "cuirasse", "pillard_morion"]
	var buffle := Color(0.72, 0.55, 0.32) if quoi != "canonnier" else Color(0.45, 0.31, 0.19)
	var acier := FER.lightened(0.1)
	var t := [[TETE, 1.0]]
	var pourpoint := [[TORSE, 1.0]]
	# Les basques, puis le corps du vêtement.
	m.tube([[Vector3(0, 0.7, 0.004), 0.226, 0.2, buffle.darkened(0.25), _pan.bind(0.75), 0.03], [Vector3(0, 0.725, 0.004), 0.224, 0.198, buffle, _pan.bind(0.75), 0.03], [Vector3(0, 0.86, 0.004), 0.206, 0.18, buffle, _pan.bind(0.5), 0.02],
		[Vector3(0, 0.98, 0.004), 0.185 * l, 0.148, buffle, [[BASSIN, 0.8], [TORSE, 0.2]]], [Vector3(0, 1.08, 0.006), 0.172 * l, 0.13, buffle, [[TORSE, 0.8], [BASSIN, 0.2]]], [Vector3(0, 1.2, 0.012), 0.186 * l, 0.144, buffle, pourpoint],
		[Vector3(0, 1.32, 0.014), 0.208 * l, 0.152, buffle, pourpoint], [Vector3(0, 1.41, 0.004), 0.205 * l, 0.136, buffle, pourpoint], [Vector3(0, 1.455, -0.004), 0.15, 0.112, buffle.darkened(0.15), pourpoint]], 16, Vector3.RIGHT, false)
	for s in [1.0, -1.0]:   # ailerons aux épaules
		m.boule(Vector3(s * 0.185, 1.405, 0.0), Vector3(0.074, 0.05, 0.08), acier.darkened(0.1) if fer else buffle.darkened(0.08), [[TORSE, 0.5], [BRAS_G if s > 0.0 else BRAS_D, 0.5]], 9, 5)
	if fer:   # plastron en pointe et dossière, arête au milieu ; tassettes en lames sur les cuisses
		m.tube([[Vector3(0, 1.0, 0.012), 0.19 * l, 0.158, acier.darkened(0.25), [[TORSE, 0.7], [BASSIN, 0.3]]], [Vector3(0, 1.04, 0.016), 0.184 * l, 0.16, acier, pourpoint], [Vector3(0, 1.13, 0.024), 0.194 * l, 0.166, acier, pourpoint],
			[Vector3(0, 1.26, 0.022), 0.212 * l, 0.168, acier.lightened(0.06), pourpoint], [Vector3(0, 1.36, 0.012), 0.2 * l, 0.152, acier, pourpoint], [Vector3(0, 1.43, 0.0), 0.15, 0.12, acier.darkened(0.2), pourpoint]], 18, Vector3.RIGHT, false)
		m.tube([[Vector3(0, 1.02, 0.176), 0.007, 0.008, acier.lightened(0.1), pourpoint], [Vector3(0, 1.13, 0.194), 0.009, 0.01, acier.lightened(0.15), pourpoint], [Vector3(0, 1.27, 0.193), 0.007, 0.008, acier.lightened(0.1), pourpoint], [Vector3(0, 1.38, 0.16), 0.003, 0.004, acier, pourpoint]], 6)
		for s in [1.0, -1.0]:
			for k in 4:
				var y := 0.965 - 0.062 * k
				m.tube([[Vector3(s * 0.098, y - 0.036, 0.13 + 0.012 * k), 0.082, 0.058, acier.darkened(0.12 + 0.03 * k), _pan.bind(0.35 + 0.12 * k)], [Vector3(s * 0.096, y + 0.034, 0.122 + 0.012 * k), 0.08, 0.054, acier, _pan.bind(0.3 + 0.12 * k)]], 9)
	else:     # les boutons, et le ceinturon de l'épée
		for k in 7:
			m.boule(Vector3(0.0, 1.04 + 0.055 * k, 0.142 + 0.028 * sin(k * 0.45)), Vector3.ONE * 0.009, BRONZE, pourpoint, 5, 3)
	m.tube([[Vector3(0, 0.985, 0.006), 0.196 * l, 0.168, CUIR[2].darkened(0.3), [[BASSIN, 0.7], [TORSE, 0.3]]], [Vector3(0, 1.02, 0.006), 0.194 * l, 0.166, CUIR[2].darkened(0.3), [[BASSIN, 0.6], [TORSE, 0.4]]]], 16, Vector3.RIGHT, false)
	# L'écharpe, de l'épaule droite à la hanche gauche.
	var bande := []
	for k in 21:
		var a := TAU * k / 20.0
		var y := 1.2 + cos(a) * -0.21
		var large := (0.232 if fer else 0.222) * l
		bande.append([Vector3(cos(a) * lerpf(large * 0.86, large, sin(PI * k / 20.0)), y, 0.012 + sin(a) * (0.196 if fer else 0.178)), 0.012, 0.034, marque, [[TORSE, 1.0]], 0.05])
	m.tube(bande, 5, Vector3(0.35, 1.0, 0.0).normalized(), false)
	m.tube([[Vector3(0.2 * l, 1.0, 0.03), 0.03, 0.035, marque, [[BASSIN, 0.8], [TORSE, 0.2]], 0.1], [Vector3(0.225 * l, 0.9, 0.03), 0.028, 0.05, marque, _pan.bind(0.3), 0.15], [Vector3(0.235 * l, 0.8, 0.03), 0.012, 0.06, marque.darkened(0.15), _pan.bind(0.5), 0.15]], 7)
	match quoi:
		"mousquetaire", "mousquetaire_fer":   # le grand feutre à plume, même sur la cuirasse : on le reconnaît de loin
			for k in 9:   # les charges de poudre, pendues à la bandoulière
				var a := lerpf(0.35, 2.75, k / 8.0)
				var q := Vector3(cos(a) * -0.2 * l, 1.21 + cos(a) * -0.17, 0.016 + sin(a) * (0.192 if fer else 0.176))
				m.tube([[q + Vector3(0, 0.012, 0), 0.006, 0.006, CUIR[2], pourpoint], [q + Vector3(0, -0.012, 0.006), 0.013, 0.013, Color(0.3, 0.2, 0.12), pourpoint], [q + Vector3(0, -0.06, 0.008), 0.013, 0.013, Color(0.3, 0.2, 0.12), pourpoint]], 6)
			var feutre := Color(0.2, 0.155, 0.12)
			var bord := []       # le bord, large, relevé d'un côté
			for r in [[0.0, 0.118], [0.012, 0.19], [0.03, 0.262], [0.036, 0.262], [0.026, 0.19], [0.022, 0.112]]:
				bord.append([Vector3(-0.008, 1.752 + r[0], -0.012), r[1], float(r[1]) * 1.02, feutre.darkened(0.2) if r[0] < 0.02 else feutre, t, 0.03])
			m.tube(bord, 18)
			m.tube([[Vector3(0, 1.76, -0.014), 0.119, 0.133, feutre, t], [Vector3(0, 1.84, -0.018), 0.112, 0.126, feutre, t, 0.02], [Vector3(0, 1.885, -0.02), 0.098, 0.108, feutre.lightened(0.05), t, 0.03], [Vector3(0, 1.895, -0.02), 0.04, 0.045, feutre, t]], 14)
			m.tube([[Vector3(0, 1.772, -0.014), 0.123, 0.137, marque, t], [Vector3(0, 1.806, -0.016), 0.121, 0.135, marque, t]], 14, Vector3.RIGHT, false)
			var blanc := ECRU.lightened(0.35)   # la plume, couchée vers l'arrière
			m.tube([[Vector3(0.125, 1.79, 0.04), 0.008, 0.01, blanc, t], [Vector3(0.155, 1.86, -0.03), 0.018, 0.042, blanc, t, 0.1], [Vector3(0.155, 1.9, -0.14), 0.018, 0.05, blanc, t, 0.12], [Vector3(0.14, 1.88, -0.25), 0.015, 0.046, blanc, t, 0.12],
				[Vector3(0.12, 1.81, -0.33), 0.006, 0.016, blanc.darkened(0.1), t]], 7)
		"canonnier":
			var laine := marque.darkened(0.35)
			m.tube([[Vector3(0, 1.73, -0.014), 0.104, 0.117, laine.darkened(0.25), t], [Vector3(0, 1.768, -0.014), 0.112, 0.125, laine.darkened(0.12), t, 0.03], [Vector3(0, 1.774, -0.016), 0.101, 0.113, laine, t], [Vector3(0.0, 1.84, -0.026), 0.084, 0.094, laine, t, 0.06],
				[Vector3(0.03, 1.876, -0.05), 0.05, 0.055, laine, t, 0.08]], 14)
			m.tube([[Vector3(0, 0.62, 0.17), 0.13, 0.012, buffle.darkened(0.2), _pan.bind(0.8)], [Vector3(0, 0.8, 0.186), 0.15, 0.012, buffle.darkened(0.12), _pan.bind(0.6)], [Vector3(0, 1.0, 0.166), 0.12, 0.012, buffle.darkened(0.12), [[BASSIN, 0.8], [TORSE, 0.2]]]], 8)   # le tablier
		_:   # le morion : bord en barque, relevé devant et derrière, et sa crête
			var bord := []
			for k in 25:
				var a := TAU * k / 24.0
				bord.append([Vector3(cos(a) * 0.142, 1.748 + pow(absf(sin(a)), 3.0) * 0.062, -0.012 + sin(a) * 0.205), 0.026, 0.005, FER.darkened(0.1), t])
			m.tube(bord, 6, Vector3.UP, false)
			m.tube([[Vector3(0, 1.742, -0.012), 0.121, 0.137, FER, t], [Vector3(0, 1.8, -0.014), 0.112, 0.128, acier, t], [Vector3(0, 1.86, -0.016), 0.082, 0.1, acier, t], [Vector3(0, 1.9, -0.016), 0.03, 0.05, acier, t]], 16)
			var crete := []
			for k in 9:
				var a := lerpf(-1.35, 1.35, k / 8.0)
				crete.append([Vector3(0, 1.79 + cos(a) * 0.125, -0.016 - sin(a) * 0.13), 0.006, 0.008 + 0.034 * cos(a), acier.lightened(0.08), t])
			m.tube(crete, 7)
			for s in [1.0, -1.0]:   # les jugulaires
				m.tube([[Vector3(s * 0.098, 1.735, 0.01), 0.008, 0.026, CUIR[2], t], [Vector3(s * 0.088, 1.62, 0.03), 0.007, 0.02, CUIR[2], t], [Vector3(s * 0.045, 1.55, 0.07), 0.006, 0.012, CUIR[2], t]], 6)


## Révolution industrielle. Le soldat : tunique sombre à boutons de laiton, col, épaulettes et képi aux couleurs du camp,
## buffleteries blanches, sac et couverture roulée ; protégé, un plastron d'acier. Le réserviste garde sa blouse : un brassard, une
## cartouchière et un képi. Le pillard : un long caban, deux cartouchières croisées, un chapeau de feutre.
static func _vetir_de_drap(m: Mailleur, quoi: String, marque: Color, l: float) -> void:
	var t := [[TETE, 1.0]]
	var dos := [[TORSE, 1.0]]
	var taille := [[BASSIN, 0.6], [TORSE, 0.4]]
	var cuir := Color(0.09, 0.075, 0.065)
	var blanc := ECRU.lightened(0.3)
	var laiton := BRONZE.lightened(0.15)
	var soldat := quoi in ["fusilier", "fusilier_fer", "artilleur", "cuirassier"]
	var caban := quoi == "pillard_caban"
	var tissu := Color(0.24, 0.2, 0.16) if caban else (TUNIQUE.lightened(0.16) if quoi == "artilleur" else TUNIQUE)
	if soldat or caban:   # la tunique et ses basques ; le caban descend jusqu'aux genoux
		var bas := 0.37 if caban else 0.74
		var large := 0.25 if caban else 0.226
		var pans := [[0.44, 0.246, 0.8], [0.63, 0.232, 0.85], [0.82, 0.215, 0.75], [0.92, 0.2, 0.3]] if caban else [[0.81, 0.213, 0.72], [0.88, 0.2, 0.45]]   # hauteur, largeur, part des cuisses
		m.tube([[Vector3(0, bas, 0.004), large, large * 0.89, tissu.darkened(0.25), _pan.bind(0.8), 0.03], [Vector3(0, bas + 0.03, 0.004), large, large * 0.89, tissu, _pan.bind(0.8), 0.03]]
			+ pans.map(func(p: Array) -> Array: return [Vector3(0, p[0], 0.004), p[1], p[1] * 0.88, tissu, _pan.bind(float(p[2])), 0.02]) + [
			[Vector3(0, 0.99, 0.004), 0.18 * l, 0.144, tissu, [[BASSIN, 0.8], [TORSE, 0.2]]], [Vector3(0, 1.09, 0.006), 0.168 * l, 0.128, tissu, [[TORSE, 0.8], [BASSIN, 0.2]]], [Vector3(0, 1.21, 0.012), 0.184 * l, 0.142, tissu, dos],
			[Vector3(0, 1.32, 0.01), (0.236 if caban else 0.205) * l, 0.158 if caban else 0.15, tissu, dos], [Vector3(0, 1.415, 0.0), 0.206 * l, 0.144, tissu, dos], [Vector3(0, 1.46, -0.006), 0.13, 0.108, tissu.darkened(0.1), dos]], 16, Vector3.RIGHT, false)
	if caban:   # ses manches, retroussées sur celles de la chemise
		for s in [1.0, -1.0]:
			var b := BRAS_G if s > 0.0 else BRAS_D
			m.tube([[Vector3(s * 0.17, 1.42, 0), 0.06, 0.066, tissu, [[TORSE, 0.6], [b, 0.4]]], [Vector3(s * 0.193, 1.37, 0), 0.066 * l, 0.071, tissu, [[b, 1.0]]], [Vector3(s * 0.202, 1.26, 0), 0.057 * l, 0.063, tissu, [[b, 1.0]]],
				[Vector3(s * 0.211, 1.13, 0), 0.047, 0.05, tissu, [[b, 0.5], [b + 1, 0.5]]], [Vector3(s * 0.214, 1.04, 0.004), 0.05, 0.052, tissu.darkened(0.2), [[b + 1, 1.0]], 0.04]], 9, Vector3.RIGHT, false)
		m.tube([[Vector3(0, 1.448, -0.002), 0.094, 0.094, marque, dos], [Vector3(0, 1.505, 0.0), 0.07, 0.076, marque, [[TORSE, 0.6], [TETE, 0.4]]]], 14, Vector3.RIGHT, false)   # le col
	if soldat:
		for s in [1.0, -1.0]:
			var b := BRAS_G if s > 0.0 else BRAS_D
			m.boule(Vector3(s * 0.186, 1.43, 0.0), Vector3(0.062, 0.026, 0.066), marque, [[TORSE, 0.5], [b, 0.5]], 10, 4)   # l'épaulette et ses franges
			m.tube([[Vector3(s * 0.216, 1.4, 0.0), 0.05, 0.062, marque.darkened(0.12), [[TORSE, 0.35], [b, 0.65]]], [Vector3(s * 0.22, 1.365, 0.0), 0.05, 0.064, marque.darkened(0.25), [[b, 1.0]], 0.12]], 10, Vector3.RIGHT, false)
			m.tube([[Vector3(s * 0.216, 0.95, 0.006), 0.041, 0.042, marque, [[b + 1, 1.0]]], [Vector3(s * 0.216, 0.905, 0.006), 0.037, 0.039, marque, [[b + 1, 0.6], [MAIN_G if s > 0.0 else MAIN_D, 0.4]]]], 8, Vector3.RIGHT, false)   # le parement
			for k in 6:   # les boutons, sur deux rangs
				m.boule(Vector3(s * (0.04 + 0.006 * k), 1.06 + 0.062 * k, 0.138 + 0.024 * sin(k * 0.55)), Vector3.ONE * 0.009, laiton, dos, 5, 3)
	if quoi in ["fusilier_fer", "cuirassier"]:   # le plastron
		var acier := FER.lightened(0.16)
		m.tube([[Vector3(0, 1.02, 0.012), 0.186 * l, 0.158, acier.darkened(0.25), [[TORSE, 0.75], [BASSIN, 0.25]]], [Vector3(0, 1.06, 0.016), 0.184 * l, 0.16, acier, dos], [Vector3(0, 1.15, 0.022), 0.194 * l, 0.164, acier, dos],
			[Vector3(0, 1.27, 0.02), 0.211 * l, 0.166, acier.lightened(0.06), dos], [Vector3(0, 1.36, 0.01), 0.198 * l, 0.15, acier, dos], [Vector3(0, 1.415, 0.0), 0.15, 0.12, acier.darkened(0.2), dos]], 18, Vector3.RIGHT, false)
	# Le ceinturon, sa plaque et ses cartouchières.
	m.tube([[Vector3(0, 0.99, 0.006), 0.198 * l, 0.17, cuir, [[BASSIN, 0.7], [TORSE, 0.3]]], [Vector3(0, 1.03, 0.006), 0.194 * l, 0.166, cuir, taille]], 16, Vector3.RIGHT, false)
	m.boule(Vector3(0, 1.01, 0.176), Vector3(0.026, 0.022, 0.008), laiton, taille, 8, 4)
	for s in [1.0, -1.0]:
		m.tube([[Vector3(s * 0.092, 0.955, 0.158), 0.044, 0.024, cuir, taille], [Vector3(s * 0.092, 1.03, 0.16), 0.046, 0.028, cuir.lightened(0.05), taille]], 6)
	# Les bandoulières : deux, croisées, blanches pour les soldats ; pleines de cartouches pour les autres.
	for s in ([1.0, -1.0] if soldat or caban else [1.0]):
		var bande := []
		var profond := 0.186 if quoi in ["fusilier_fer", "cuirassier"] else 0.168
		for k in 21:
			var a := TAU * k / 20.0
			var ou := Vector3(cos(a) * s * lerpf(0.19, 0.222, sin(PI * k / 20.0)) * l, 1.21 - cos(a) * 0.2, 0.01 + sin(a) * profond)
			bande.append([ou, 0.01, 0.022 if soldat else 0.026, blanc if soldat else CUIR[2], dos])
			if not soldat and k in [2, 3, 4, 5, 6, 7, 8]:
				m.boule(ou + Vector3(0, 0, 0.016), Vector3(0.008, 0.024, 0.008), laiton, dos, 5, 4)
		m.tube(bande, 5, Vector3(0.35 * s, 1.0, 0.0).normalized(), false)
	if quoi.begins_with("fusilier"):   # le sac, la couverture roulée, la gamelle
		var toile := Color(0.36, 0.27, 0.18)
		m.tube([[Vector3(0, 1.12, -0.21), 0.17, 0.075, toile.darkened(0.2), dos], [Vector3(0, 1.14, -0.215), 0.18, 0.085, toile, dos], [Vector3(0, 1.38, -0.21), 0.18, 0.08, toile, dos], [Vector3(0, 1.41, -0.2), 0.165, 0.066, toile.lightened(0.05), dos]], 8)
		m.tube([[Vector3(-0.2, 1.455, -0.2), 0.05, 0.05, Color(0.5, 0.5, 0.47), dos], [Vector3(-0.19, 1.455, -0.2), 0.056, 0.056, Color(0.56, 0.56, 0.52), dos], [Vector3(0.19, 1.455, -0.2), 0.056, 0.056, Color(0.56, 0.56, 0.52), dos], [Vector3(0.2, 1.455, -0.2), 0.05, 0.05, Color(0.5, 0.5, 0.47), dos]], 9, Vector3.UP)
		m.boule(Vector3(0, 1.27, -0.305), Vector3(0.062, 0.055, 0.03), FER.darkened(0.1), dos, 9, 5)
	if quoi == "reserviste":   # le brassard aux couleurs du camp
		m.tube([[Vector3(0.196, 1.33, 0.0), 0.064, 0.068, marque, [[BRAS_G, 1.0]]], [Vector3(0.203, 1.24, 0.0), 0.06, 0.064, marque, [[BRAS_G, 1.0]]]], 10, Vector3.RIGHT, false)
	match quoi:
		"cuirassier":   # casque d'acier, cimier de laiton, crinière
			var acier := FER.lightened(0.16)
			m.tube([[Vector3(0, 1.728, -0.012), 0.104, 0.118, laiton, t], [Vector3(0, 1.752, -0.012), 0.106, 0.12, laiton, t], [Vector3(0, 1.756, -0.012), 0.102, 0.116, acier, t], [Vector3(0, 1.81, -0.014), 0.094, 0.108, acier, t], [Vector3(0, 1.86, -0.016), 0.062, 0.076, acier, t], [Vector3(0, 1.885, -0.016), 0.02, 0.03, acier, t]], 16)
			var cimier := []
			for k in 8:
				var a := lerpf(-0.9, 1.5, k / 7.0)
				cimier.append([Vector3(0, 1.79 + cos(a) * 0.12, -0.016 - sin(a) * 0.12), 0.012, 0.014 + 0.022 * cos(a * 0.6), laiton, t])
			m.tube(cimier, 7)
			m.tube([[Vector3(0, 1.84, -0.13), 0.02, 0.03, cuir, t], [Vector3(0, 1.72, -0.16), 0.03, 0.026, cuir, t, 0.2], [Vector3(0, 1.55, -0.17), 0.034, 0.024, cuir, [[TETE, 0.5], [TORSE, 0.5]], 0.25], [Vector3(0, 1.38, -0.19), 0.014, 0.014, cuir, dos, 0.2]], 7)
			m.tube([[Vector3(0, 1.735, 0.09), 0.075, 0.02, acier.darkened(0.2), t], [Vector3(0, 1.725, 0.145), 0.05, 0.02, acier.darkened(0.2), t], [Vector3(0, 1.722, 0.165), 0.02, 0.008, acier.darkened(0.2), t]], 8, Vector3.RIGHT)
		"pillard_caban":   # feutre à bord mou, et l'écharpe de guède
			var feutre := Color(0.17, 0.13, 0.1)
			m.tube([[Vector3(0, 1.735, -0.012), 0.19, 0.205, feutre.darkened(0.2), t, 0.05], [Vector3(0, 1.75, -0.012), 0.186, 0.2, feutre, t, 0.05], [Vector3(0, 1.765, -0.012), 0.108, 0.12, feutre, t], [Vector3(0, 1.83, -0.014), 0.1, 0.112, feutre, t, 0.03], [Vector3(0, 1.865, -0.014), 0.07, 0.08, feutre.lightened(0.05), t, 0.05], [Vector3(0, 1.85, -0.014), 0.02, 0.03, feutre, t]], 16)
			m.tube([[Vector3(0, 1.768, -0.012), 0.112, 0.124, marque, t], [Vector3(0, 1.8, -0.013), 0.107, 0.119, marque, t]], 14, Vector3.RIGHT, false)
			m.tube([[Vector3(0, 1.44, 0.006), 0.15, 0.122, marque, dos, 0.05], [Vector3(0, 1.48, 0.01), 0.112, 0.112, marque.lightened(0.06), [[TORSE, 0.7], [TETE, 0.3]], 0.06], [Vector3(0, 1.53, 0.012), 0.078, 0.086, marque, [[TORSE, 0.4], [TETE, 0.6]], 0.05]], 14, Vector3.RIGHT, false)
		_:   # le képi : bandeau sombre, turban de couleur, fond plat, visière de cuir
			m.tube([[Vector3(0, 1.732, -0.012), 0.099, 0.112, TUNIQUE.darkened(0.2), t], [Vector3(0, 1.77, -0.012), 0.099, 0.112, TUNIQUE, t], [Vector3(0, 1.772, -0.012), 0.1, 0.113, laiton, t], [Vector3(0, 1.78, -0.012), 0.099, 0.112, laiton, t], [Vector3(0, 1.782, -0.013), 0.098, 0.111, marque, t],
				[Vector3(0, 1.838, -0.006), 0.089, 0.098, marque, t], [Vector3(0, 1.848, -0.004), 0.084, 0.092, marque.darkened(0.12), t], [Vector3(0, 1.842, -0.004), 0.05, 0.056, marque.darkened(0.2), t]], 16)
			m.tube([[Vector3(0, 1.74, 0.076), 0.08, 0.02, cuir, t], [Vector3(0, 1.73, 0.12), 0.066, 0.028, cuir, t], [Vector3(0, 1.718, 0.156), 0.032, 0.01, cuir, t]], 8, Vector3.RIGHT)
			m.boule(Vector3(0, 1.812, 0.097), Vector3(0.014, 0.014, 0.006), laiton, t, 7, 4)


## Le cheval de guerre : même charpente que le cerf, en plus fort ; housse aux couleurs du camp, selle, bride.
## trait : celui des voitures, sans housse ni selle, avec son collier et ses traits.
static func _maille_cheval(trait_ := false) -> ArrayMesh:
	var m := Mailleur.new()
	var robe := Color(0.27, 0.16, 0.09) if not trait_ else Color(0.42, 0.38, 0.35)
	var crin := Color(0.07, 0.05, 0.04)
	var c := [[0, 1.0]]
	var e := [[1, 1.0]]
	var t := [[2, 1.0]]
	m.tube([[Vector3(0, 1.03, -0.76), 0.1, 0.12, robe, c], [Vector3(0, 1.0, -0.66), 0.2, 0.22, robe, c], [Vector3(0, 0.98, -0.44), 0.245, 0.26, robe, c], [Vector3(0, 0.95, -0.1), 0.23, 0.245, robe, c], [Vector3(0, 0.94, 0.2), 0.235, 0.265, robe, c],
		[Vector3(0, 0.99, 0.46), 0.2, 0.26, robe, [[0, 0.8], [1, 0.2]]], [Vector3(0, 1.08, 0.62), 0.13, 0.18, robe, [[0, 0.4], [1, 0.6]]]], 14)
	m.tube([[Vector3(0, 1.06, 0.48), 0.13, 0.22, robe, [[0, 0.5], [1, 0.5]]], [Vector3(0, 1.26, 0.62), 0.1, 0.165, robe, e], [Vector3(0, 1.44, 0.73), 0.08, 0.125, robe, [[1, 0.8], [2, 0.2]]], [Vector3(0, 1.58, 0.82), 0.07, 0.09, robe, t]], 11)
	m.tube([[Vector3(0, 1.63, 0.76), 0.055, 0.05, robe, t], [Vector3(0, 1.62, 0.85), 0.078, 0.088, robe, t], [Vector3(0, 1.53, 0.99), 0.066, 0.078, robe, t], [Vector3(0, 1.42, 1.13), 0.05, 0.055, robe, t],
		[Vector3(0, 1.34, 1.22), 0.05, 0.05, robe.darkened(0.3), t], [Vector3(0, 1.315, 1.25), 0.036, 0.034, crin, t]], 10)
	for k in 7:   # la crinière
		var u := k / 6.0
		m.boule(Vector3(0.0, lerpf(1.24, 1.68, u), lerpf(0.42, 0.72, u)), Vector3(0.03, 0.07, 0.055), crin, e if u < 0.75 else t, 7, 4, 0.3)
	m.tube([[Vector3(0, 1.1, -0.78), 0.04, 0.04, crin, c], [Vector3(0, 1.0, -0.88), 0.055, 0.05, crin, c, 0.2], [Vector3(0, 0.72, -0.9), 0.06, 0.05, crin, c, 0.25], [Vector3(0, 0.45, -0.87), 0.02, 0.02, crin, c]], 8)
	for s in [1.0, -1.0]:
		m.tube([[Vector3(s * 0.042, 1.67, 0.79), 0.018, 0.022, robe, t], [Vector3(s * 0.05, 1.73, 0.79), 0.012, 0.022, robe, t], [Vector3(s * 0.052, 1.79, 0.8), 0.003, 0.005, robe, t]], 6)
		m.boule(Vector3(s * 0.068, 1.585, 0.93), Vector3(0.012, 0.015, 0.017), Color(0.03, 0.02, 0.02), t, 6, 4)
		for av in [true, false]:
			var h: int = (3 if s > 0.0 else 5) if av else (7 if s > 0.0 else 9)
			var z := 0.42 if av else -0.46
			var z2 := 0.43 if av else -0.52
			var g := 0.095 if av else 0.125
			m.tube([[Vector3(s * 0.13, 0.98, z), g, g * 1.35, robe, [[0, 0.5], [h, 0.5]]], [Vector3(s * 0.14, 0.76, z), g * 0.78, g * 0.98, robe, [[h, 1.0]]], [Vector3(s * 0.14, 0.58, (z + z2) * 0.5), 0.052, 0.06, robe, [[h, 1.0]]],
				[Vector3(s * 0.14, 0.46, z2), 0.045, 0.05, robe, [[h, 0.5], [h + 1, 0.5]]], [Vector3(s * 0.14, 0.26, z2 + 0.01), 0.031, 0.036, crin, [[h + 1, 1.0]]], [Vector3(s * 0.14, 0.1, z2 + 0.01), 0.04, 0.045, crin, [[h + 1, 1.0]], 0.2],
				[Vector3(s * 0.14, 0.05, z2 + 0.02), 0.04, 0.05, crin, [[h + 1, 1.0]]], [Vector3(s * 0.14, 0.0, z2 + 0.03), 0.05, 0.06, crin.lightened(0.1), [[h + 1, 1.0]]]], 8)
		m.tube([[Vector3(s * 0.075, 1.6, 0.83), 0.006, 0.012, CUIR[2], t], [Vector3(s * 0.058, 1.42, 1.09), 0.006, 0.012, CUIR[2], t]], 5)   # la bride, puis les rênes
		m.tube([[Vector3(s * 0.056, 1.41, 1.1), 0.006, 0.006, CUIR[2], t], [Vector3(s * 0.12, 1.36, 0.6), 0.006, 0.006, CUIR[2], e], [Vector3(s * 0.05, 1.38, 0.3), 0.006, 0.006, CUIR[2], c]], 4, Vector3.UP)
	m.tube([[Vector3(0, 1.43, 1.05), 0.062, 0.02, CUIR[2], t], [Vector3(0, 1.41, 1.09), 0.06, 0.02, CUIR[2], t]], 9, Vector3.RIGHT, false)
	if trait_:   # le collier bourré, ses attelles de laiton, la sellette et les deux traits
		m.tube([[Vector3(0, 1.13, 0.5), 0.2, 0.31, CUIR[2].darkened(0.35), [[0, 0.6], [1, 0.4]]], [Vector3(0, 1.15, 0.6), 0.2, 0.31, CUIR[2].darkened(0.35), [[0, 0.5], [1, 0.5]]]], 14, Vector3.RIGHT, false)
		m.tube([[Vector3(0, 1.13, 0.54), 0.212, 0.322, BRONZE.lightened(0.15), [[0, 0.6], [1, 0.4]]], [Vector3(0, 1.135, 0.56), 0.212, 0.322, BRONZE.lightened(0.15), [[0, 0.6], [1, 0.4]]]], 14, Vector3.RIGHT, false)
		m.tube([[Vector3(0, 0.95, -0.02), 0.25, 0.268, CUIR[2].darkened(0.3), c], [Vector3(0, 0.95, 0.06), 0.25, 0.268, CUIR[2].darkened(0.3), c]], 14, Vector3.RIGHT, false)
		for s in [1.0, -1.0]:
			m.tube([[Vector3(s * 0.235, 1.02, 0.5), 0.012, 0.022, CUIR[2].darkened(0.3), c], [Vector3(s * 0.27, 0.98, 0.0), 0.012, 0.022, CUIR[2].darkened(0.3), c], [Vector3(s * 0.28, 0.95, -0.85), 0.012, 0.022, CUIR[2].darkened(0.3), c]], 5, Vector3.UP)
		return m.finir(matiere())
	# La housse, bordée de clair : une selle de drap qui tombe des deux côtés, devant et derrière le cavalier.
	for z in [[-0.8, -0.12, 0.29], [0.1, 0.56, 0.275]]:
		for s in [1.0, -1.0]:
			var l := []
			for k in 7:
				var a := lerpf(0.0, 1.0, k / 6.0)
				var x: float = s * (sin(minf(a * 1.9, 1.0) * PI * 0.5) * float(z[2]) + maxf(0.0, a - 0.53) * 0.12)
				var y := 1.25 - (1.0 - cos(minf(a * 1.9, 1.0) * PI * 0.5)) * 0.3 - maxf(0.0, a - 0.53) * 0.85
				l.append([Vector3(x, y, (z[0] + z[1]) * 0.5), (z[1] - z[0]) * 0.5, 0.008, OCRE if k < 6 else Color(0.84, 0.78, 0.64), c])
			m.tube(l, 8, Vector3.BACK)
	m.tube([[Vector3(0, 1.21, -0.24), 0.17, 0.04, CUIR[2], c], [Vector3(0, 1.235, -0.1), 0.18, 0.045, CUIR[2], c], [Vector3(0, 1.23, 0.08), 0.15, 0.045, CUIR[2], c]], 10)   # la selle, ses deux arçons
	m.tube([[Vector3(0, 1.22, -0.25), 0.15, 0.03, CUIR[2].darkened(0.3), c], [Vector3(0, 1.36, -0.3), 0.12, 0.022, CUIR[2].darkened(0.3), c], [Vector3(0, 1.4, -0.31), 0.05, 0.015, CUIR[2].darkened(0.3), c]], 9)
	m.tube([[Vector3(0, 1.22, 0.1), 0.12, 0.03, CUIR[2].darkened(0.3), c], [Vector3(0, 1.34, 0.13), 0.08, 0.022, CUIR[2].darkened(0.3), c]], 9)
	return m.finir(matiere())


## Cerf ou biche ; ou chèvre sauvage : même charpente, poil gris-brun, cornes en arrière, barbiche.
static func maille_bete(espece: String, male: bool) -> ArrayMesh:
	var cle := "%s%s" % [espece, male]
	if _mailles.has(cle):
		return _mailles[cle]
	if espece in ["cheval", "trait"]:
		_mailles[cle] = _maille_cheval(espece == "trait")
		return _mailles[cle]
	var m := Mailleur.new()
	var chevre := espece == "chevre"
	var robe := Color(0.47, 0.3, 0.17) if not chevre else (Color(0.36, 0.28, 0.21) if male else Color(0.55, 0.46, 0.36))
	var ventre := Color(0.66, 0.53, 0.38) if not chevre else Color(0.8, 0.75, 0.66)
	var noir := Color(0.12, 0.09, 0.07)
	var c := [[0, 1.0]]
	m.tube([[Vector3(0, 1.02, -0.68), 0.09, 0.11, ventre, c], [Vector3(0, 1.0, -0.58), 0.17, 0.19, robe, c], [Vector3(0, 0.98, -0.36), 0.2, 0.22, robe, c], [Vector3(0, 0.95, -0.05), 0.19, 0.215, robe, c],
		[Vector3(0, 0.95, 0.24), 0.195, 0.235, robe, c], [Vector3(0, 1.0, 0.45), 0.16, 0.21, robe, [[0, 0.8], [1, 0.2]]], [Vector3(0, 1.08, 0.58), 0.11, 0.15, robe, [[0, 0.4], [1, 0.6]]]], 12)
	m.tube([[Vector3(0, 1.08, 0.5), 0.1, 0.14, robe, [[0, 0.4], [1, 0.6]]], [Vector3(0, 1.26, 0.6), 0.082, 0.11, robe.darkened(0.1), [[1, 1.0]], 0.08], [Vector3(0, 1.42, 0.68), 0.068, 0.085, robe, [[1, 0.7], [2, 0.3]]],
		[Vector3(0, 1.53, 0.74), 0.062, 0.07, robe, [[2, 1.0]]]], 10)
	m.tube([[Vector3(0, 1.57, 0.68), 0.05, 0.05, robe, [[2, 1.0]]], [Vector3(0, 1.57, 0.76), 0.07, 0.075, robe, [[2, 1.0]]], [Vector3(0, 1.53, 0.87), 0.052, 0.056, robe, [[2, 1.0]]],
		[Vector3(0, 1.49, 0.98), 0.035, 0.036, ventre, [[2, 1.0]]], [Vector3(0, 1.475, 1.03), 0.026, 0.024, noir, [[2, 1.0]]]], 9)
	for s in [1.0, -1.0]:
		m.tube([[Vector3(s * 0.06, 1.61, 0.7), 0.016, 0.026, robe, [[2, 1.0]]], [Vector3(s * 0.13, 1.66, 0.69), 0.012, 0.036, robe, [[2, 1.0]]], [Vector3(s * 0.19, 1.69, 0.68), 0.004, 0.008, robe, [[2, 1.0]]]], 6, Vector3.UP)
		m.boule(Vector3(s * 0.057, 1.575, 0.82), Vector3(0.012, 0.012, 0.014), noir, [[2, 1.0]], 6, 4)
		for av in [true, false]:
			var h: int = (3 if s > 0.0 else 5) if av else (7 if s > 0.0 else 9)
			var z := 0.42 if av else -0.46
			var z2 := 0.43 if av else -0.52
			var e := 0.075 if av else 0.1
			m.tube([[Vector3(s * 0.11, 0.98, z), e, e * 1.35, robe, [[0, 0.5], [h, 0.5]]], [Vector3(s * 0.125, 0.78, z), e * 0.75, e * 0.95, robe, [[h, 1.0]]], [Vector3(s * 0.13, 0.6, (z + z2) * 0.5), 0.042, 0.05, robe, [[h, 1.0]]],
				[Vector3(s * 0.13, 0.47, z2), 0.033, 0.038, robe, [[h, 0.5], [h + 1, 0.5]]], [Vector3(s * 0.13, 0.26, z2 + 0.01), 0.022, 0.025, robe.darkened(0.15), [[h + 1, 1.0]]],
				[Vector3(s * 0.13, 0.08, z2 + 0.01), 0.024, 0.028, robe.darkened(0.25), [[h + 1, 1.0]]], [Vector3(s * 0.13, 0.0, z2 + 0.03), 0.032, 0.042, noir, [[h + 1, 1.0]]]], 7)
		var tete := [[2, 1.0]]
		if chevre:
			var corne := Color(0.3, 0.26, 0.22)
			var l := 1.0 if male else 0.55
			m.tube([[Vector3(s * 0.035, 1.61, 0.75), 0.028, 0.032, corne, tete], [Vector3(s * 0.06, 1.61 + 0.2 * l, 0.7), 0.024, 0.028, corne, tete, 0.1], [Vector3(s * 0.1, 1.61 + 0.32 * l, 0.72 - 0.2 * l), 0.017, 0.02, corne, tete, 0.1],
				[Vector3(s * 0.15, 1.61 + 0.28 * l, 0.72 - 0.42 * l), 0.005, 0.006, corne, tete]], 6, Vector3.BACK)
		elif male:
			var bois := Color(0.6, 0.48, 0.33)
			m.tube([[Vector3(s * 0.035, 1.63, 0.74), 0.016, 0.016, bois, tete], [Vector3(s * 0.12, 1.78, 0.66), 0.014, 0.014, bois, tete], [Vector3(s * 0.24, 1.95, 0.6), 0.011, 0.011, bois, tete], [Vector3(s * 0.25, 2.13, 0.68), 0.004, 0.004, bois, tete]], 5, Vector3.BACK)
			for a in [[Vector3(s * 0.06, 1.68, 0.72), Vector3(s * 0.09, 1.76, 0.86)], [Vector3(s * 0.15, 1.83, 0.64), Vector3(s * 0.2, 1.92, 0.79)], [Vector3(s * 0.24, 1.95, 0.6), Vector3(s * 0.36, 2.07, 0.55)]]:
				m.tube([[a[0], 0.011, 0.011, bois, tete], [a[1], 0.003, 0.003, bois, tete]], 5, Vector3.BACK)
	if chevre:   # barbiche, poil long sur l'échine et le poitrail
		m.tube([[Vector3(0, 1.47, 0.92), 0.03, 0.025, robe.darkened(0.3), [[2, 1.0]]], [Vector3(0, 1.36, 0.9), 0.02, 0.016, robe.darkened(0.4), [[2, 1.0]], 0.2], [Vector3(0, 1.28, 0.89), 0.004, 0.004, robe.darkened(0.4), [[2, 1.0]]]], 6)
		m.tube([[Vector3(0, 1.1, -0.6), 0.07, 0.11, robe.darkened(0.25), c, 0.2], [Vector3(0, 0.99, -0.3), 0.23, 0.25, robe, c, 0.16], [Vector3(0, 0.95, 0.0), 0.225, 0.26, robe, c, 0.16], [Vector3(0, 0.97, 0.3), 0.215, 0.27, robe.darkened(0.12), c, 0.16],
			[Vector3(0, 1.05, 0.52), 0.13, 0.19, robe.darkened(0.2), [[0, 0.6], [1, 0.4]], 0.16]], 12)
	m.tube([[Vector3(0, 1.08, -0.7), 0.03, 0.02, robe, c], [Vector3(0, 1.0, -0.78), 0.035, 0.02, Color(0.85, 0.8, 0.7), c], [Vector3(0, 0.93, -0.79), 0.01, 0.01, ventre, c]], 6)
	_mailles[cle] = m.finir(matiere())
	return _mailles[cle]


## Squelette, avec son maillage dessous. os : SQUELETTE ou SQUELETTE_CERF.
static func squelette(maille: ArrayMesh, os: Array) -> Skeleton3D:
	var sk := Skeleton3D.new()
	for o in os:
		sk.add_bone(o[0])
	for k in os.size():
		var parent := int(os[k][1])
		if parent >= 0:
			sk.set_bone_parent(k, parent)
		var ici: Vector3 = os[k][2]
		sk.set_bone_rest(k, Transform3D(Basis(), ici - (os[parent][2] if parent >= 0 else Vector3.ZERO)))
	sk.reset_bone_poses()
	var peau := Skin.new()
	for k in os.size():
		peau.add_bind(k, Transform3D(Basis(), -(os[k][2] as Vector3)))
	var mi := MeshInstance3D.new()
	mi.name = "Maille"
	mi.mesh = maille
	mi.skin = peau
	mi.custom_aabb = AABB(Vector3(-1.2, -0.2, -1.4), Vector3(2.4, 2.6, 2.8))
	sk.add_child(mi)
	mi.skeleton = NodePath("..")
	return sk


# --- Objets tenus ------------------------------------------------------------------------

static func _objet(cle: String) -> ArrayMesh:
	if _mailles.has(cle):
		return _mailles[cle]
	var m := Mailleur.new()
	var bois := Color(0.4, 0.27, 0.16)
	var silex := Color(0.3, 0.31, 0.33)
	var s := [[0, 1.0]]
	match cle:
		"hache", "pic":   # manche le long de +Z depuis la main, pierre au bout
			m.tube([[Vector3(0, 0, -0.14), 0.014, 0.016, bois, s], [Vector3(0, 0, 0.5), 0.013, 0.015, bois, s]], 6)
			var r := 0.13 if cle == "pic" else 0.1
			m.tube([[Vector3(0, r, 0.44), 0.006, 0.012, silex, s], [Vector3(0, 0.05, 0.44), 0.026, 0.045, silex, s, 0.15], [Vector3(0, -0.04, 0.44), 0.03, 0.05, silex, s, 0.15],
				[Vector3(0, -r, 0.44), 0.006 if cle == "pic" else 0.008, 0.014 if cle == "pic" else 0.065, silex.lightened(0.2), s]], 7)
			m.tube([[Vector3(0, 0, 0.4), 0.024, 0.026, CUIR[1], s, 0.1], [Vector3(0, 0, 0.48), 0.024, 0.026, CUIR[1], s, 0.1]], 7)
		"lance":
			m.tube([[Vector3(0, 0, -0.85), 0.012, 0.012, bois, s], [Vector3(0, 0, 0.0), 0.016, 0.016, bois, s], [Vector3(0, 0, 0.95), 0.012, 0.012, bois, s]], 6)
			m.tube([[Vector3(0, 0, 0.92), 0.018, 0.012, CUIR[1], s, 0.1], [Vector3(0, 0, 0.98), 0.03, 0.009, silex, s], [Vector3(0, 0, 1.13), 0.003, 0.002, silex.lightened(0.2), s]], 6)
			m.tube([[Vector3(0, 0, 0.72), 0.02, 0.02, OCRE, s], [Vector3(0, 0, 0.8), 0.02, 0.02, OCRE, s]], 6)
		"massue":  # bois noueux, plus lourd au bout
			m.tube([[Vector3(0, 0, -0.12), 0.016, 0.018, bois.darkened(0.2), s], [Vector3(0, 0, 0.2), 0.019, 0.021, bois.darkened(0.2), s, 0.1], [Vector3(0, 0, 0.42), 0.036, 0.038, bois.darkened(0.3), s, 0.2],
				[Vector3(0, 0, 0.56), 0.05, 0.052, bois.darkened(0.35), s, 0.3], [Vector3(0, 0, 0.64), 0.03, 0.03, bois.darkened(0.35), s, 0.2]], 8)
			m.tube([[Vector3(0, 0, -0.04), 0.022, 0.024, GUEDE, s], [Vector3(0, 0, 0.05), 0.022, 0.024, GUEDE, s]], 7)
		"bouclier":   # osier tendu de peau, bombé vers +X, marqué d'ocre
			var cuir := Color(0.52, 0.38, 0.24)
			m.tube([[Vector3(-0.03, 0, 0), 0.3, 0.3, Color(0.36, 0.25, 0.15), s, 0.04], [Vector3(0.0, 0, 0), 0.315, 0.315, Color(0.36, 0.25, 0.15), s, 0.04], [Vector3(0.015, 0, 0), 0.285, 0.285, cuir, s], [Vector3(0.04, 0, 0), 0.215, 0.215, cuir, s],
				[Vector3(0.042, 0, 0), 0.2, 0.2, OCRE, s], [Vector3(0.056, 0, 0), 0.145, 0.145, OCRE, s], [Vector3(0.058, 0, 0), 0.135, 0.135, cuir.lightened(0.1), s], [Vector3(0.075, 0, 0), 0.06, 0.06, cuir.lightened(0.1), s]], 18, Vector3.UP)
		"epee":       # lame de fer en feuille, garde et pommeau de bronze
			var fer := Color(0.66, 0.68, 0.7)
			m.tube([[Vector3(0, 0, -0.1), 0.02, 0.022, BRONZE, s], [Vector3(0, 0, -0.07), 0.022, 0.026, BRONZE, s], [Vector3(0, 0, -0.06), 0.014, 0.016, CUIR[2], s], [Vector3(0, 0, 0.045), 0.014, 0.017, CUIR[2], s]], 8)
			m.tube([[Vector3(0, 0, 0.045), 0.02, 0.06, BRONZE, s], [Vector3(0, 0, 0.07), 0.018, 0.055, BRONZE, s]], 8)
			m.tube([[Vector3(0, 0, 0.07), 0.007, 0.028, fer, s], [Vector3(0, 0, 0.25), 0.007, 0.024, fer, s], [Vector3(0, 0, 0.42), 0.007, 0.035, fer.lightened(0.1), s], [Vector3(0, 0, 0.53), 0.005, 0.022, fer, s], [Vector3(0, 0, 0.61), 0.001, 0.002, fer.lightened(0.2), s]], 6)
		"pique":      # l'arme de l'infanterie lourde : longue hampe de frêne, fer en feuille, talon de bronze
			m.tube([[Vector3(0, 0, -1.02), 0.004, 0.004, BRONZE, s], [Vector3(0, 0, -0.9), 0.02, 0.02, BRONZE, s], [Vector3(0, 0, -0.88), 0.014, 0.014, bois, s], [Vector3(0, 0, 0.0), 0.018, 0.018, bois, s], [Vector3(0, 0, 1.2), 0.013, 0.013, bois, s]], 7)
			m.tube([[Vector3(0, 0, 1.17), 0.019, 0.019, BRONZE, s], [Vector3(0, 0, 1.23), 0.017, 0.017, BRONZE, s], [Vector3(0, 0, 1.3), 0.008, 0.035, Color(0.66, 0.68, 0.7), s], [Vector3(0, 0, 1.48), 0.001, 0.002, Color(0.8, 0.82, 0.84), s]], 6)
			m.tube([[Vector3(0, 0, -0.08), 0.022, 0.022, CUIR[2], s], [Vector3(0, 0, 0.12), 0.022, 0.022, CUIR[2], s]], 7)
		"rondache":   # petit bouclier de bois peint, bordé et bossé de bronze
			m.tube([[Vector3(-0.02, 0, 0), 0.27, 0.27, BRONZE.darkened(0.2), s], [Vector3(0.012, 0, 0), 0.275, 0.275, BRONZE, s], [Vector3(0.016, 0, 0), 0.245, 0.245, BRONZE, s], [Vector3(0.018, 0, 0), 0.24, 0.24, OCRE, s], [Vector3(0.045, 0, 0), 0.155, 0.155, OCRE, s],
				[Vector3(0.047, 0, 0), 0.145, 0.145, Color(0.82, 0.77, 0.66), s], [Vector3(0.055, 0, 0), 0.09, 0.09, Color(0.82, 0.77, 0.66), s], [Vector3(0.057, 0, 0), 0.08, 0.08, BRONZE, s], [Vector3(0.1, 0, 0), 0.03, 0.03, BRONZE.lightened(0.1), s]], 18, Vector3.UP)
		"aspis":      # grand bouclier rond de bronze, large bord, soleil d'ocre
			m.tube([[Vector3(-0.05, 0, 0), 0.4, 0.4, CUIR[2], s], [Vector3(-0.015, 0, 0), 0.43, 0.43, BRONZE.darkened(0.15), s], [Vector3(0.0, 0, 0), 0.43, 0.43, BRONZE, s], [Vector3(0.004, 0, 0), 0.375, 0.375, BRONZE, s], [Vector3(0.05, 0, 0), 0.345, 0.345, OCRE, s],
				[Vector3(0.085, 0, 0), 0.26, 0.26, OCRE, s], [Vector3(0.087, 0, 0), 0.25, 0.25, BRONZE.lightened(0.08), s], [Vector3(0.108, 0, 0), 0.15, 0.15, BRONZE.lightened(0.08), s], [Vector3(0.12, 0, 0), 0.05, 0.05, BRONZE.lightened(0.15), s]], 22, Vector3.UP)
			for k in 12:   # les rayons
				var u := Vector3(0, sin(TAU * k / 12.0), cos(TAU * k / 12.0))
				m.tube([[Vector3(0.1, 0, 0) + u * 0.22, 0.016, 0.016, BRONZE.lightened(0.08), s], [Vector3(0.066, 0, 0) + u * 0.33, 0.002, 0.002, BRONZE.lightened(0.08), s]], 5, Vector3.RIGHT)
		"arbalete":   # arbrier le long de +Z, arc d'acier en travers, étrier au bout, carreau en place
			m.tube([[Vector3(0, -0.03, -0.3), 0.02, 0.045, bois, s], [Vector3(0, 0.0, -0.05), 0.02, 0.026, bois, s], [Vector3(0, 0.01, 0.46), 0.019, 0.022, bois, s]], 8)
			var arc := []
			for k in 9:
				var a := (k - 4) / 4.0
				arc.append([Vector3(a * 0.36, 0.022, 0.44 - a * a * 0.13), 0.016 - 0.007 * absf(a), 0.009, FER, s])
			m.tube(arc, 6, Vector3.UP)
			for x in [-1.0, 1.0]:
				m.tube([[Vector3(x * 0.355, 0.024, 0.315), 0.003, 0.003, Color(0.85, 0.8, 0.7), s], [Vector3(0, 0.032, 0.1), 0.003, 0.003, Color(0.85, 0.8, 0.7), s]], 4, Vector3.UP)
				m.tube([[Vector3(x * 0.035, 0.01, 0.46), 0.006, 0.006, FER, s], [Vector3(x * 0.04, 0.01, 0.53), 0.006, 0.006, FER, s], [Vector3(0, 0.01, 0.56), 0.006, 0.006, FER, s]], 5, Vector3.UP)
			m.tube([[Vector3(0, 0.036, 0.1), 0.007, 0.007, bois.lightened(0.2), s], [Vector3(0, 0.036, 0.4), 0.006, 0.006, bois.lightened(0.2), s], [Vector3(0, 0.036, 0.47), 0.001, 0.001, FER, s]], 5)
			m.tube([[Vector3(0, -0.03, 0.0), 0.006, 0.008, FER, s], [Vector3(0, -0.075, -0.13), 0.005, 0.006, FER, s]], 5)
		"mousquet":   # crosse, fût de noyer, canon de fer, platine à mèche, baguette
			var noyer := Color(0.36, 0.22, 0.12)
			m.tube([[Vector3(0, -0.115, -0.44), 0.021, 0.056, noyer.darkened(0.15), s], [Vector3(0, -0.1, -0.4), 0.023, 0.06, noyer, s], [Vector3(0, -0.055, -0.2), 0.021, 0.042, noyer, s], [Vector3(0, -0.022, -0.05), 0.019, 0.026, noyer, s],
				[Vector3(0, -0.006, 0.08), 0.022, 0.026, noyer, s], [Vector3(0, -0.004, 0.5), 0.02, 0.021, noyer, s], [Vector3(0, 0.0, 0.88), 0.017, 0.017, noyer, s]], 8)
			m.tube([[Vector3(0, 0.024, -0.02), 0.021, 0.021, FER.darkened(0.2), s], [Vector3(0, 0.024, 0.3), 0.018, 0.018, FER.darkened(0.1), s], [Vector3(0, 0.024, 1.04), 0.0145, 0.0145, FER, s], [Vector3(0, 0.024, 1.06), 0.018, 0.018, FER, s], [Vector3(0, 0.024, 1.08), 0.017, 0.017, FER, s], [Vector3(0, 0.024, 1.081), 0.009, 0.009, Color(0.03, 0.03, 0.03), s]], 8)
			m.tube([[Vector3(0.026, 0.005, -0.03), 0.006, 0.022, FER, s], [Vector3(0.026, 0.005, 0.1), 0.006, 0.02, FER, s]], 6)
			m.tube([[Vector3(0.03, 0.01, 0.08), 0.005, 0.006, FER, s], [Vector3(0.03, 0.065, 0.06), 0.005, 0.006, FER, s], [Vector3(0.028, 0.075, 0.03), 0.007, 0.007, Color(1.0, 0.45, 0.1), s]], 5, Vector3.BACK)
			m.tube([[Vector3(0, -0.03, 0.02), 0.005, 0.007, FER, s], [Vector3(0, -0.075, -0.1), 0.004, 0.006, FER, s]], 5)
			m.tube([[Vector3(0, -0.026, 0.3), 0.004, 0.004, noyer.lightened(0.2), s], [Vector3(0, -0.02, 1.02), 0.004, 0.004, noyer.lightened(0.2), s]], 5)
			for z in [0.36, 0.7]:
				m.tube([[Vector3(0, 0.008, z), 0.024, 0.036, BRONZE, s], [Vector3(0, 0.008, z + 0.025), 0.024, 0.036, BRONZE, s]], 8)
		"fusil":      # crosse de noyer, long canon d'acier, culasse mobile et son levier, chargeur, baïonnette
			var noyer := Color(0.33, 0.19, 0.1)
			var acier := FER.darkened(0.25)
			m.tube([[Vector3(0, -0.105, -0.42), 0.02, 0.058, FER, s], [Vector3(0, -0.1, -0.405), 0.022, 0.06, noyer.darkened(0.1), s], [Vector3(0, -0.06, -0.22), 0.02, 0.042, noyer, s], [Vector3(0, -0.024, -0.08), 0.018, 0.025, noyer, s],
				[Vector3(0, -0.008, 0.06), 0.022, 0.028, noyer, s], [Vector3(0, -0.004, 0.45), 0.02, 0.022, noyer, s], [Vector3(0, 0.002, 0.72), 0.016, 0.016, noyer, s]], 8)
			m.tube([[Vector3(0, 0.024, -0.08), 0.015, 0.016, FER, s], [Vector3(0, 0.024, 0.1), 0.019, 0.019, FER, s], [Vector3(0, 0.024, 0.12), 0.016, 0.016, acier, s], [Vector3(0, 0.024, 0.88), 0.0115, 0.0115, acier, s], [Vector3(0, 0.024, 0.881), 0.006, 0.006, Color(0.03, 0.03, 0.03), s]], 8)
			m.tube([[Vector3(0.018, 0.024, 0.03), 0.006, 0.006, FER, s], [Vector3(0.055, 0.012, 0.025), 0.006, 0.006, FER, s]], 5, Vector3.UP)
			m.boule(Vector3(0.062, 0.008, 0.024), Vector3.ONE * 0.013, FER, s, 7, 5)
			m.tube([[Vector3(0, -0.085, 0.06), 0.012, 0.04, FER.darkened(0.3), s], [Vector3(0, -0.02, 0.06), 0.013, 0.045, FER.darkened(0.3), s]], 6)
			m.tube([[Vector3(0, -0.03, 0.0), 0.005, 0.007, FER, s], [Vector3(0, -0.07, -0.09), 0.004, 0.006, FER, s]], 5)
			m.tube([[Vector3(0, 0.05, 0.86), 0.003, 0.01, acier, s], [Vector3(0, 0.04, 0.88), 0.003, 0.004, acier, s]], 4)
			m.tube([[Vector3(0, -0.004, 0.76), 0.009, 0.013, BRONZE, s], [Vector3(0, -0.004, 0.86), 0.008, 0.012, BRONZE, s], [Vector3(0, -0.002, 0.87), 0.004, 0.013, FER.lightened(0.25), s], [Vector3(0, 0.0, 1.22), 0.003, 0.009, FER.lightened(0.25), s], [Vector3(0, 0.0, 1.3), 0.001, 0.001, FER.lightened(0.3), s]], 6)
			for z in [0.34, 0.64]:
				m.tube([[Vector3(0, 0.01, z), 0.022, 0.034, FER, s], [Vector3(0, 0.01, z + 0.02), 0.022, 0.034, FER, s]], 8)
		"tire_feu":   # la poignée et sa corde : elle fait partir l'étoupille du canon d'acier
			m.tube([[Vector3(-0.06, 0, 0), 0.013, 0.013, bois, s], [Vector3(0.06, 0, 0), 0.013, 0.013, bois, s]], 6, Vector3.UP)
			m.tube([[Vector3(0, 0, 0), 0.005, 0.005, Color(0.75, 0.68, 0.52), s], [Vector3(0, -0.03, 0.5), 0.005, 0.005, Color(0.75, 0.68, 0.52), s], [Vector3(0, 0.0, 1.0), 0.005, 0.005, Color(0.75, 0.68, 0.52), s]], 4)
		"balle":      # on n'en voit que le trait
			m.tube([[Vector3(0, 0, -0.45), 0.001, 0.001, Color(1.0, 0.85, 0.55), s], [Vector3(0, 0, 0.0), 0.012, 0.012, Color(1.0, 0.82, 0.5), s], [Vector3(0, 0, 0.05), 0.016, 0.016, Color(0.4, 0.38, 0.36), s], [Vector3(0, 0, 0.08), 0.004, 0.004, Color(0.4, 0.38, 0.36), s]], 5)
		"carreau":
			m.tube([[Vector3(0, 0, -0.2), 0.009, 0.009, bois, s], [Vector3(0, 0, 0.16), 0.009, 0.009, bois, s]], 5)
			m.tube([[Vector3(0, 0, 0.15), 0.014, 0.014, FER, s], [Vector3(0, 0, 0.24), 0.002, 0.002, FER, s]], 4)
			m.tube([[Vector3(0, 0, -0.2), 0.028, 0.003, Color(0.62, 0.5, 0.34), s], [Vector3(0, 0, -0.08), 0.01, 0.002, Color(0.62, 0.5, 0.34), s]], 5)
		"boulet":
			m.boule(Vector3.ZERO, Vector3.ONE * 0.16, Color(0.4, 0.39, 0.37), s, 10, 7, 0.06)
		"boutefeu":   # la mèche au bout d'un bâton : elle met le feu à la poudre
			m.tube([[Vector3(0, 0, -0.25), 0.013, 0.013, bois, s], [Vector3(0, 0, 0.85), 0.011, 0.011, bois, s]], 6)
			m.tube([[Vector3(0, 0, 0.8), 0.018, 0.018, Color(0.7, 0.62, 0.46), s, 0.2], [Vector3(0, 0, 0.93), 0.013, 0.013, Color(0.7, 0.62, 0.46), s, 0.2], [Vector3(0, 0, 0.96), 0.008, 0.008, Color(1.0, 0.45, 0.1), s]], 6)
		"joute":      # la lance du chevalier : longue, sa rondelle devant la main, son pennon
			m.tube([[Vector3(0, 0, -0.75), 0.02, 0.02, bois, s], [Vector3(0, 0, -0.1), 0.026, 0.026, bois, s], [Vector3(0, 0, 1.75), 0.013, 0.013, bois, s]], 7)
			m.tube([[Vector3(0, 0, 0.1), 0.03, 0.03, FER, s], [Vector3(0, 0, 0.13), 0.075, 0.075, FER, s], [Vector3(0, 0, 0.24), 0.026, 0.026, FER, s]], 10)
			m.tube([[Vector3(0, 0, 1.73), 0.018, 0.018, FER, s], [Vector3(0, 0, 1.79), 0.008, 0.028, FER, s], [Vector3(0, 0, 1.95), 0.001, 0.002, FER.lightened(0.2), s]], 6)
			m.tube([[Vector3(0, 0.0, 1.55), 0.09, 0.004, OCRE, s], [Vector3(0, 0.2, 1.53), 0.055, 0.004, OCRE, s], [Vector3(0, 0.36, 1.5), 0.004, 0.002, OCRE, s]], 6, Vector3.BACK)
		"ecu":        # pointe vers le bas : le bas, c'est -Z, la main tient les rênes
			var bord: Color = FER.darkened(0.15)
			var clair := Color(0.86, 0.81, 0.68)
			for r in [[1.0, 0.0, bord, bord], [0.92, 0.012, OCRE, clair]]:
				var l := []
				for q in [[-0.44, 0.012], [-0.36, 0.075], [-0.24, 0.14], [-0.1, 0.19], [0.02, 0.205], [0.021, 0.205], [0.12, 0.208], [0.121, 0.208], [0.26, 0.205], [0.262, 0.17]]:
					l.append([Vector3(float(r[1]) + 0.05 - float(q[1]) * 0.12, 0, q[0] * r[0]), float(q[1]) * r[0], 0.014 + float(q[1]) * 0.12, r[3] if q[0] > 0.02 and q[0] <= 0.12 else r[2], s])
				m.tube(l, 12, Vector3.UP)
		"fronde":     # deux cordes et la poche, où attend la pierre
			var corde := Color(0.72, 0.62, 0.45)
			for x in [-0.012, 0.012]:
				m.tube([[Vector3(x * 0.4, 0, 0), 0.005, 0.005, corde, s], [Vector3(x, 0, 0.5), 0.005, 0.005, corde, s]], 4)
			m.boule(Vector3(0, 0, 0.54), Vector3(0.035, 0.026, 0.055), CUIR[2], s, 7, 5)
			m.boule(Vector3(0, 0.012, 0.54), Vector3(0.026, 0.026, 0.03), Color(0.56, 0.55, 0.52), s, 6, 4)
		"caillou":
			m.boule(Vector3.ZERO, Vector3(0.055, 0.045, 0.05), Color(0.58, 0.57, 0.54), s, 7, 5, 0.2)
		"houe":    # manche, lame de bois de cerf en travers
			m.tube([[Vector3(0, 0, -0.2), 0.014, 0.016, bois, s], [Vector3(0, 0, 0.72), 0.013, 0.015, bois, s]], 6)
			m.tube([[Vector3(0, 0.05, 0.7), 0.03, 0.022, Color(0.75, 0.68, 0.55), s], [Vector3(0, -0.1, 0.68), 0.045, 0.014, Color(0.7, 0.62, 0.48), s], [Vector3(0, -0.24, 0.62), 0.028, 0.006, Color(0.8, 0.74, 0.62), s]], 7)
		"pelle":   # celle des éboueurs : manche de frêne, fer plat un peu relevé
			m.tube([[Vector3(0, 0, -0.35), 0.014, 0.016, bois, s], [Vector3(0, 0, 0.62), 0.013, 0.015, bois, s]], 6)
			m.tube([[Vector3(0, 0.0, 0.58), 0.02, 0.022, FER.darkened(0.2), s], [Vector3(0, -0.012, 0.66), 0.11, 0.012, FER, s], [Vector3(0, -0.02, 0.82), 0.115, 0.01, FER, s], [Vector3(0, 0.0, 0.94), 0.09, 0.005, FER.lightened(0.15), s]], 8)
		"baton":   # le bâton blanc de l'agent
			m.tube([[Vector3(0, 0, -0.06), 0.015, 0.015, Color(0.1, 0.09, 0.09), s], [Vector3(0, 0, 0.06), 0.016, 0.016, Color(0.1, 0.09, 0.09), s], [Vector3(0, 0, 0.07), 0.015, 0.015, ECRU.lightened(0.4), s], [Vector3(0, 0, 0.4), 0.017, 0.017, ECRU.lightened(0.4), s]], 7)
		"lance_eau":   # la lance à incendie : le tuyau de toile qui pend, le raccord, l'ajutage de laiton
			var cuivre := BRONZE.lightened(0.18)
			m.tube([[Vector3(0, 0, -0.12), 0.026, 0.026, cuivre, s], [Vector3(0, 0, 0.05), 0.024, 0.024, cuivre, s], [Vector3(0, 0, 0.42), 0.012, 0.012, cuivre, s], [Vector3(0, 0, 0.46), 0.016, 0.016, cuivre.lightened(0.1), s]], 8)
			m.tube([[Vector3(0, 0, -0.1), 0.032, 0.032, cuivre.darkened(0.2), s], [Vector3(0, 0, -0.16), 0.032, 0.032, cuivre.darkened(0.2), s]], 8)
			m.tube([[Vector3(0, 0, -0.14), 0.025, 0.025, LIN[0].darkened(0.1), s], [Vector3(0, -0.06, -0.34), 0.025, 0.025, LIN[0].darkened(0.1), s], [Vector3(0, -0.3, -0.52), 0.025, 0.025, LIN[0].darkened(0.15), s], [Vector3(0, -0.75, -0.62), 0.025, 0.025, LIN[0].darkened(0.2), s], [Vector3(0, -1.28, -0.75), 0.024, 0.024, LIN[0].darkened(0.3), s]], 7)
		"arc":     # bois courbé dans le plan vertical, corde
			var pts := []
			for k in 9:
				var a := lerpf(-1.15, 1.15, k / 8.0)
				pts.append([Vector3(0, sin(a) * 0.62, cos(a) * 0.62 - 0.56), 0.013 + 0.006 * cos(a), 0.014 + 0.006 * cos(a), bois, s])
			m.tube(pts, 6, Vector3.RIGHT)
			m.tube([[Vector3(0, -0.565, -0.307), 0.003, 0.003, Color(0.85, 0.8, 0.7), s], [Vector3(0, 0.565, -0.307), 0.003, 0.003, Color(0.85, 0.8, 0.7), s]], 4)
		"fleche":
			m.tube([[Vector3(0, 0, -0.35), 0.007, 0.007, bois, s], [Vector3(0, 0, 0.35), 0.006, 0.006, bois, s]], 5)
			m.tube([[Vector3(0, 0, 0.33), 0.014, 0.006, silex, s], [Vector3(0, 0, 0.42), 0.002, 0.002, silex, s]], 5)
			m.tube([[Vector3(0, 0, -0.35), 0.025, 0.003, Color(0.85, 0.82, 0.76), s], [Vector3(0, 0, -0.22), 0.012, 0.002, Color(0.6, 0.55, 0.48), s]], 5)
		"grain":   # panier d'épis
			m.tube([[Vector3(0, -0.12, 0), 0.13, 0.13, Color(0.5, 0.38, 0.22), s, 0.05], [Vector3(0, 0.02, 0), 0.18, 0.18, Color(0.58, 0.45, 0.27), s, 0.05], [Vector3(0, 0.05, 0), 0.17, 0.17, Color(0.45, 0.33, 0.18), s, 0.05]], 10)
			for k in 14:
				var d := Vector3(cos(k * 2.4), 0, sin(k * 2.4)) * 0.036 * sqrt(k)
				m.tube([[d + Vector3(0, 0.02, 0), 0.008, 0.008, Color(0.7, 0.55, 0.25), s], [d * 1.4 + Vector3(0, 0.17, 0), 0.016, 0.016, Color(0.83, 0.65, 0.28), s], [d * 1.6 + Vector3(0, 0.27, 0), 0.004, 0.004, Color(0.88, 0.72, 0.36), s]], 5)
		"lait":    # outre de peau, bouchée de blanc
			m.boule(Vector3(0, -0.02, 0), Vector3(0.17, 0.13, 0.14), Color(0.55, 0.4, 0.26), s, 10, 6, 0.08)
			m.tube([[Vector3(0, 0.08, 0), 0.05, 0.05, Color(0.45, 0.32, 0.2), s], [Vector3(0, 0.15, 0), 0.04, 0.04, Color(0.4, 0.28, 0.18), s], [Vector3(0, 0.165, 0), 0.036, 0.036, Color(0.93, 0.9, 0.83), s]], 8)
		"baies":   # panier porté devant soi
			m.tube([[Vector3(0, -0.11, 0), 0.12, 0.12, Color(0.5, 0.38, 0.22), s, 0.05], [Vector3(0, 0.02, 0), 0.17, 0.17, Color(0.58, 0.45, 0.27), s, 0.05], [Vector3(0, 0.06, 0), 0.165, 0.165, Color(0.45, 0.33, 0.18), s, 0.05]], 10)
			for k in 11:
				m.boule(Vector3(cos(k * 2.4) * 0.035 * sqrt(k), 0.07 + 0.012 * (k % 3), sin(k * 2.4) * 0.035 * sqrt(k)), Vector3.ONE * 0.034, Color(0.62, 0.07, 0.12), s, 6, 4)
		"bois":
			for k in 5:
				var y := 0.075 * (k / 2)
				var x := (k % 2) * 0.09 - 0.045 + (0.02 if k == 4 else 0.0)
				m.tube([[Vector3(-0.42, y, x), 0.042, 0.042, bois.darkened(0.1), s, 0.1], [Vector3(0.42 - 0.03 * k, y, x), 0.036, 0.036, bois.lightened(0.05), s, 0.1]], 7, Vector3.UP)
		"pierre":
			for k in 4:
				m.boule(Vector3(0.09 * (k % 2) - 0.045, 0.05 + 0.08 * (k / 2), 0.05 * (k % 3) - 0.05), Vector3(0.1, 0.075, 0.09), Color(0.5, 0.49, 0.47), s, 7, 5, 0.3)
		"viande":
			m.boule(Vector3(0, 0.05, 0), Vector3(0.2, 0.09, 0.11), Color(0.5, 0.13, 0.1), s, 9, 5, 0.12)
			m.tube([[Vector3(0.14, 0.06, 0), 0.02, 0.02, Color(0.88, 0.83, 0.72), s], [Vector3(0.3, 0.09, 0), 0.026, 0.026, Color(0.9, 0.86, 0.76), s]], 6, Vector3.UP)
		"poisson":
			for k in 2:
				var z := 0.07 * k - 0.03
				m.tube([[Vector3(-0.24, 0.02, z), 0.005, 0.055, Color(0.45, 0.52, 0.56), s], [Vector3(-0.17, 0.02, z), 0.012, 0.018, Color(0.5, 0.57, 0.6), s], [Vector3(0.0, 0.02, z), 0.036, 0.055, Color(0.62, 0.68, 0.7), s],
					[Vector3(0.14, 0.02, z), 0.028, 0.036, Color(0.5, 0.56, 0.6), s], [Vector3(0.2, 0.02, z), 0.008, 0.01, Color(0.42, 0.48, 0.5), s]], 8, Vector3.BACK)
	var a := m.finir(matiere())
	# Ces objets ne sont pas souples : sans os ni poids.
	var tab := a.surface_get_arrays(0)
	tab[Mesh.ARRAY_BONES] = null
	tab[Mesh.ARRAY_WEIGHTS] = null
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tab)
	me.surface_set_material(0, matiere())
	_mailles[cle] = me
	return me


# --- Une personne à l'écran --------------------------------------------------------------

## Corps, outil en main et charge portée. poser() place les os selon le geste.
class Figure extends Node3D:
	const FONDU_S := 0.18           # pour passer d'un geste à l'autre
	const COURT := 2.4               # au-delà, elle court (m/s) ; elle marche de nouveau sous MARCHE
	const MARCHE := 2.0
	const PAUME := Vector3(0.001, -0.055, 0.014)   # dans la main
	const HAMPES := ["lance", "pique", "boutefeu", "mousquet", "fusil"]
	const SELLE := Vector3(0.0, 1.5, -0.1)   # les hanches du cavalier (m)
	const EN_SELLE := ["chevalier", "explorateur"]
	const CHEVAL := 1.18               # taille du cheval, par rapport au modèle
	const HAUTE := 0.41               # cuisse, puis jambe jusqu'à la cheville (m)
	const BASSE := 0.42
	const Corps := preload("res://bench/ages/corps.gd")
	var sk: Skeleton3D
	var _main: BoneAttachment3D
	var _outil: MeshInstance3D
	var _bouclier: MeshInstance3D      # au bras gauche
	var _armure: MeshInstance3D
	var _mailles := false              # Protections défensives : il porte un haubert
	var monture: Cerf                  # son cheval, s'il en monte un
	var _femme := false
	var _k := 0
	var _age := 1
	var _tenue := ""
	var _charge: MeshInstance3D
	var _tenu := ""
	var _porte := ""
	var habit := ""
	var _phase := 0.0
	var _chute := 0.0
	var _geste := ""           # mouvement en cours
	var _foulee := 0.0         # part de la foulée en cours
	var _fondu := 1.0          # de la pose quittée à celle du geste
	var _pose: Array[Quaternion] = []
	var _quittee: Array[Quaternion] = []
	var _but: Array[Quaternion] = []
	var _hanches := Vector3(0.0, 0.93, 0.0)
	var _hanches_quittees := _hanches
	var _hanches_but := _hanches
	var _pillard := false

	func _init(femme: bool, k: int, age := 1, pillard := false, avec := "") -> void:
		_femme = femme
		_k = k
		_age = age
		_pillard = pillard
		habit = avec
		sk = Corps.squelette(Corps.maille_personne(femme, k, age, pillard, habit), Corps.SQUELETTE)
		sk.scale = Vector3.ONE * (0.95 if femme else 1.0 + 0.012 * (k % 4))
		add_child(sk)
		var main := BoneAttachment3D.new()
		sk.add_child(main)
		main.bone_name = "main_d"
		_main = main
		_outil = MeshInstance3D.new()
		_outil.position = PAUME
		main.add_child(_outil)
		_charge = MeshInstance3D.new()
		sk.add_child(_charge)
		_phase = k * 0.37
		_foulee = fposmod(_phase, 1.0)
		for o in Corps.SQUELETTE.size():
			_pose.append(Quaternion.IDENTITY)
		_quittee = _pose.duplicate()
		_but = _pose.duplicate()

	## Couchée à terre, sans connaissance.
	func coucher() -> void:
		_changer("mort")
		_jouer("mort", Corps.geste("mort").length)
		_poser_les_os(1.0)

	## Sous un toit qui roule : sa silhouette n'a pas à se voir au travers.
	func en_voiture() -> void:
		for mi in sk.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = Corps.matiere()

	func tenir(outil: String) -> void:
		if outil != _tenu:
			_tenu = outil
			_outil.mesh = Corps._objet(outil) if not outil in ["", "barre", "brancards"] else null   # dessinés avec la machine ou la charrette
			_main.bone_name = "main_g" if outil == "arc" else "main_d"   # l'arc se tient à gauche

	## Bouclier au bras gauche et armure, selon l'arme ; rien pour les autres. mailles : elles protègent aussi les simples
	## soldats.
	func equiper(arme: String, mailles := false) -> void:
		if arme == _tenue and mailles == _mailles:
			return
		_tenue = arme
		_mailles = mailles
		var quoi: Array = (Corps.TENUES.get(arme, ["", ""]) as Array).duplicate()
		if mailles:
			quoi[1] = Corps.RENFORTS.get(arme, quoi[1])
		if _age > 4:
			quoi[1] = Corps.REFAITS.get(quoi[1], quoi[1])
		if _age > 5:
			quoi[1] = Corps.MODERNES.get(quoi[1], quoi[1])
		if (arme in EN_SELLE) != (monture != null):
			if monture:
				monture.queue_free()
				monture = null
			else:
				monture = Cerf.new("cheval", true, int(_phase * 10.0))
				monture.sk.scale = Vector3.ONE * CHEVAL
				add_child(monture)
		if _age > 3 and not _pillard:   # sous un haubert, une cotte courte aux couleurs du camp ; sous l'uniforme, le pantalon
			var dessous := habit
			if (Corps.HABITS_DE_FER.get(quoi[1], [""]) as Array)[0] == "mailles":
				dessous = "arme"
			elif quoi[1] in Corps.DE_BUFFLE:
				dessous = "soldat"
			elif quoi[1] in Corps.DE_DRAP:
				dessous = "appele" if quoi[1] == "reserviste" else "troupe"
			(sk.get_node("Maille") as MeshInstance3D).mesh = Corps.maille_personne(_femme, _k, _age, false, dessous)
		elif quoi[1] == "pillard_caban":   # sous le caban, une chemise courte
			(sk.get_node("Maille") as MeshInstance3D).mesh = Corps.maille_personne(_femme, _k, _age, true, "caban")
		if _bouclier == null and quoi[0] != "":
			var bras := BoneAttachment3D.new()
			sk.add_child(bras)
			bras.bone_name = "avant_g"
			_bouclier = MeshInstance3D.new()
			_bouclier.position = Vector3(0.075, -0.17, 0.0)
			bras.add_child(_bouclier)
		if _bouclier:
			_bouclier.visible = quoi[0] != ""
			_bouclier.mesh = Corps._objet(quoi[0]) if quoi[0] != "" else null
		if _armure == null and quoi[1] != "":
			_armure = sk.get_node("Maille").duplicate()   # le même squelette
			sk.add_child(_armure)
		if _armure:
			_armure.visible = quoi[1] != ""
			_armure.mesh = Corps.maille_armure(quoi[1], _femme) if quoi[1] != "" else null

	## Tombe, puis s'enfonce dans l'herbe. Vrai quand il n'y a plus rien à voir.
	func tomber(dt: float) -> bool:
		_chute += dt
		_changer("mort")
		_jouer("mort", minf(_chute, Corps.geste("mort").length))
		_poser_les_os(dt if monture == null else dt * 0.35)   # de plus haut
		sk.position.y = -maxf(0.0, _chute - 9.0) * 0.12
		if monture:
			monture.poser(0.0, 0.0, false, true, dt)
			monture.position = Vector3(0.9, -maxf(0.0, _chute - 9.0) * 0.2, -0.3)
		return _chute > 12.0

	func porter(quoi: String) -> void:
		if quoi != _porte:
			_porte = quoi
			_charge.mesh = Corps._objet(quoi) if quoi != "" else null
			_charge.position = Vector3(0, 1.06, 0.27)

	## Un autre mouvement commence : on part de la pose du moment.
	func _changer(nom: String) -> void:
		if nom == _geste:
			return
		_geste = nom
		_quittee = _pose.duplicate()
		_hanches_quittees = _hanches
		_fondu = 0.0

	## La pose de la bibliothèque à cette seconde.
	func _jouer(nom: String, s: float) -> void:
		var a: Animation = Corps.geste(nom)
		for o in _but.size():
			_but[o] = a.rotation_track_interpolate(o, s)
		_hanches_but = a.position_track_interpolate(_but.size(), s)

	func _poser_les_os(dt: float) -> void:
		_fondu = minf(1.0, _fondu + dt / FONDU_S)
		var f := smoothstep(0.0, 1.0, _fondu)
		for o in _but.size():
			_pose[o] = _but[o] if f >= 1.0 else _quittee[o].slerp(_but[o], f)
			sk.set_bone_pose_rotation(o, _pose[o])
		_hanches = _hanches_quittees.lerp(_hanches_but, f)
		sk.set_bone_pose_position(Corps.BASSIN, _hanches)

	func _os(o: int, x: float, y := 0.0, z := 0.0) -> void:
		_but[o] = Quaternion.from_euler(Vector3(x, y, z))

	## geste : "" (debout), "marche", "parler", "cueillir" et "frappe" sont ceux de la bibliothèque ; "hache", "pic",
	## "lance", "arc", "pecher" sont calculés. t : secondes. Au combat, "estoc", "frappe", "fronde" et "pousser" :
	## t est la part du temps entre deux coups ; le coup part à 1.
	func poser(geste: String, t: float, vitesse: float, dt: float) -> void:
		var c := t + _phase
		if monture:
			_chevaucher(geste, c, vitesse, dt)
			_poser_les_os(dt)
			return
		match geste:
			"marche": _aller(vitesse, dt)
			"", "parler": _attendre(c, "attente" if geste == "" else "parler")
			"cueillir":   # un genou à terre, les mains à l'ouvrage
				_changer("genoux")
				_jouer("genoux", fposmod(c, Corps.geste("genoux").length))
			"arbalete", "mousquet":   # le coup part, on recharge (l'étrier au pied, ou la poudre et la balle), on vise ; t : part du temps entre deux coups
				var f := fposmod(t, 1.0)
				var nom := "tirer" if f < 0.16 else ("recharger" if f < 0.78 else "viser")
				_changer(nom)
				var l: float = Corps.geste(nom).length
				_jouer(nom, clampf(f / 0.16, 0.0, 1.0) * l if f < 0.16 else ((f - 0.16) / 0.62 * l if f < 0.78 else fposmod(c, l)))
			"fusil":      # le coup part, la main droite tire et repousse la culasse, on vise de nouveau
				var f := fposmod(t, 1.0)
				var nom := "tirer" if f < 0.2 else "viser"
				_changer(nom)
				var l: float = Corps.geste(nom).length
				_jouer(nom, f / 0.2 * l if f < 0.2 else fposmod(c, l))
				var culasse := sin(PI * clampf((f - 0.24) / 0.34, 0.0, 1.0))
				_but[Corps.AVANT_D] *= Quaternion.from_euler(Vector3(-0.55 * culasse, 0.0, 0.0))
				_but[Corps.BRAS_D] *= Quaternion.from_euler(Vector3(0.3 * culasse, 0.0, 0.0))
			"arroser":    # la lance tenue à deux mains, qui balaie le feu
				_changer("viser")
				_jouer("viser", fposmod(c, Corps.geste("viser").length))
				_but[Corps.TORSE] *= Quaternion.from_euler(Vector3(-0.06, 0.16 * sin(c * 0.9), 0.0))
			"canon":      # il charge, puis approche la mèche, ou tend la corde
				var f := fposmod(t, 1.0)
				if f > 0.08 and f < 0.72:
					_changer("genoux")
					_jouer("genoux", fposmod((f - 0.08) * 7.0, Corps.geste("genoux").length))
				else:
					_changer("viser")
					_jouer("viser", 0.0)
			"conduire":   # assis, les mains sur le volant
				_changer("assis")
				_jouer("assis", fposmod(c, Corps.geste("assis").length))
				for g in [Corps.BRAS_G, Corps.BRAS_D]:
					_os(g, -0.75)
					_os(g + 1, -0.75)
			"frappe":
				_changer("epee")
				var a: Animation = Corps.geste("epee")
				_jouer("epee", fposmod(c * a.length + float(a.get_meta("coup")), a.length))
			_:
				_changer("~" + geste)
				_ouvrer(geste, c, t)
		_poser_les_os(dt)
		_orienter_l_outil(geste)

	## En selle : les jambes de part et d'autre du cheval, l'écu au bras gauche, la lance levée ; au combat, couchée, elle
	## va et vient avec le bras.
	func _chevaucher(geste: String, c: float, vitesse: float, dt: float) -> void:
		monture.poser(c, vitesse if geste == "marche" else 0.0, false, false, dt)
		_changer("selle")
		_jouer("assis", fposmod(c, Corps.geste("assis").length))
		var trot := monture.sk.position.y
		var k := 1.0 / sk.scale.y
		_hanches_but = Vector3(0.0, SELLE.y + trot * 1.1, SELLE.z) * k
		_os(Corps.BASSIN, 0.0)
		_os(Corps.TORSE, 0.05 + trot * 0.4)
		for s in [1.0, -1.0]:
			var g := Corps.CUISSE_G if s > 0.0 else Corps.CUISSE_D
			_os(g, -0.95, 0.0, s * 0.62)
			_os(g + 1, 1.0, 0.0, -s * 0.5)
			_os(Corps.PIED_G if s > 0.0 else Corps.PIED_D, -0.15)
		_os(Corps.BRAS_G, -0.15, 0.0, 0.35)
		_os(Corps.AVANT_G, -1.35, 0.0, -0.1)
		_os(Corps.BRAS_D, 0.1, 0.0, -0.3)
		_os(Corps.AVANT_D, -1.35)
		_os(Corps.MAIN_D, 0.0)
		_outil.rotation = Vector3(-0.1, 0.0, 0.0)
		if geste == "charge":   # t : part du temps entre deux coups ; le coup porte à 1
			var f := fposmod(c, 1.0)
			var pique := smoothstep(0.82, 1.0, f) + 1.0 - smoothstep(0.0, 0.4, f)
			_os(Corps.TORSE, 0.12 + pique * 0.2, -0.3 + pique * 0.55)
			_os(Corps.TETE, -0.05, 0.25 - pique * 0.45)
			_os(Corps.BRAS_D, 0.75 - pique * 1.1, 0.0, -0.35)
			_os(Corps.AVANT_D, -1.75 + pique * 0.75)
			_outil.rotation.x = 0.93 + pique * 0.15   # la lance reste à l'horizontale

	## Marche ou course, au pas de ce qu'elle avance : ses pieds ne glissent pas.
	func _aller(vitesse: float, dt: float) -> void:
		var nom := "pousser" if _tenu == "barre" else ("course" if vitesse > (MARCHE if _geste == "course" else COURT) else "marche")
		_changer(nom)
		var a: Animation = Corps.geste(nom)
		_foulee = fposmod(_foulee + vitesse * dt / (float(a.get_meta("foulee")) * sk.scale.y), 1.0)
		_jouer(nom, _foulee * a.length)
		if _porte != "":
			_os(Corps.TORSE, 0.02)
			_bras_charges()
		elif _tenu == "brancards":    # elle tire la charrette, la barre devant elle
			_os(Corps.TORSE, 0.24)
			_os(Corps.BRAS_G, -0.3, 0.0, 0.1)
			_os(Corps.BRAS_D, -0.3, 0.0, -0.1)
			_os(Corps.AVANT_G, -1.05)
			_os(Corps.AVANT_D, -1.05)
		elif _tenu in HAMPES:
			_os(Corps.BRAS_D, 0.05, 0.0, -0.12)
			_os(Corps.AVANT_D, -1.2)
			_os(Corps.MAIN_D, 0.0)

	func _attendre(c: float, nom: String) -> void:
		_changer(nom)
		_jouer(nom, fposmod(c, Corps.geste(nom).length))
		if _porte != "":
			_bras_charges()
		elif _tenu == "brancards":
			_os(Corps.AVANT_G, -1.25)
			_os(Corps.AVANT_D, -1.25)
		elif _tenu != "":
			_os(Corps.BRAS_D, 0.04, 0.0, -0.1)
			_os(Corps.AVANT_D, -1.25)
			_os(Corps.MAIN_D, 0.0)

	## Les gestes calculés.
	func _ouvrer(geste: String, c: float, t: float) -> void:
		var j := 0.0      # flexion des genoux
		for o in _but.size():
			_but[o] = Quaternion.IDENTITY
		match geste:
			"hache":      # grands coups de côté
				var f := fposmod(c * 0.95, 1.0)
				var coup := smoothstep(0.0, 0.55, f) - smoothstep(0.62, 0.74, f)
				_os(Corps.TORSE, 0.2 - coup * 0.12, -0.55 + coup * 1.25, 0.0)
				_os(Corps.TETE, 0.05, 0.25 - coup * 0.6, 0.0)
				_os(Corps.BRAS_D, -1.05 - coup * 0.5, 0.0, 0.3)
				_os(Corps.AVANT_D, -0.45 - coup * 0.55, 0.0, 0.0)
				_os(Corps.BRAS_G, -1.05 - coup * 0.5, 0.0, -0.5)
				_os(Corps.AVANT_G, -0.5 - coup * 0.35, 0.0, 0.0)
				j = 0.28
			"pic":        # de haut en bas, penché
				var f := fposmod(c * 0.9, 1.0)
				var coup := smoothstep(0.0, 0.6, f) - smoothstep(0.66, 0.76, f)
				_os(Corps.TORSE, 0.62 - coup * 0.5, 0.0, 0.0)
				_os(Corps.TETE, -0.12, 0.0, 0.0)
				_os(Corps.BRAS_D, -0.75 - coup * 1.75, 0.0, 0.12)
				_os(Corps.BRAS_G, -0.75 - coup * 1.7, 0.0, -0.3)
				_os(Corps.AVANT_D, -0.25 - coup * 0.65, 0.0, 0.0)
				_os(Corps.AVANT_G, -0.35 - coup * 0.65, 0.0, 0.0)
				j = 0.4
			"lance":      # bras armé, puis jet
				var f := fposmod(c * 0.8, 1.0)
				var coup := smoothstep(0.0, 0.5, f) - smoothstep(0.55, 0.68, f)
				_os(Corps.TORSE, 0.12 - coup * 0.22, 0.35 - coup * 0.95, 0.0)
				_os(Corps.TETE, 0.0, -0.2 + coup * 0.75, 0.0)
				_os(Corps.BRAS_D, -1.55 - coup * 0.5, 0.0, -0.35)
				_os(Corps.BRAS_G, -1.1, 0.0, 0.2)
				_os(Corps.AVANT_D, -0.25 - coup * 1.35, 0.0, 0.0)
				_os(Corps.AVANT_G, -0.3, 0.0, 0.0)
				j = 0.25
			"arc":        # de profil, l'arc tendu devant, la main droite tire la corde
				var f := fposmod(c * 0.8, 1.0)
				var tire := smoothstep(0.0, 0.5, f) - smoothstep(0.6, 0.64, f)
				_os(Corps.TORSE, 0.02, -0.75, 0.0)
				_os(Corps.TETE, 0.0, 0.7, 0.0)
				_os(Corps.BRAS_G, -1.5, 0.75, 0.0)
				_os(Corps.AVANT_G, -0.05, 0.0, 0.0)
				_os(Corps.BRAS_D, -1.45 + tire * 0.15, 0.55 - tire * 1.1, 0.0)
				_os(Corps.AVANT_D, -0.7 - tire * 1.5, 0.0, 0.0)
				j = 0.12
			"estoc":      # derrière le bouclier, la lance pique droit devant
				var f := fposmod(c, 1.0)
				var pique := smoothstep(0.86, 1.0, f) + 1.0 - smoothstep(0.0, 0.35, f)
				_os(Corps.TORSE, 0.12 + pique * 0.14, -0.55 + pique * 0.85, 0.0)
				_os(Corps.TETE, 0.0, 0.45 - pique * 0.7, 0.0)
				_os(Corps.BRAS_D, 0.35 - pique * 1.55, 0.0, -0.12)
				_os(Corps.AVANT_D, -1.75 + pique * 1.35, 0.0, 0.0)
				_os(Corps.BRAS_G, -0.55, 0.0, 0.3)
				_os(Corps.AVANT_G, -1.15, 0.0, -0.75)
				j = 0.3 + pique * 0.12
			"fronde":     # elle tourne au-dessus de la tête, puis le bras se détend
				var f := fposmod(c, 1.0)
				var jet := smoothstep(0.9, 1.0, f) + 1.0 - smoothstep(0.0, 0.25, f)
				_os(Corps.TORSE, 0.02 + jet * 0.28, -0.4 + jet * 0.7, 0.0)
				_os(Corps.TETE, 0.0, 0.35 - jet * 0.55, 0.0)
				_os(Corps.BRAS_D, -2.55 + jet * 1.35, 0.0, -0.3)
				_os(Corps.AVANT_D, -0.35 + jet * 0.2, 0.0, 0.0)
				_os(Corps.BRAS_G, -1.2 + jet * 0.7, 0.0, 0.3)
				_os(Corps.AVANT_G, -0.35, 0.0, 0.0)
				_outil.rotation = Vector3(0.0, -f * TAU * 4.0, 0.0)
				j = 0.22
			"pousser":    # arc-bouté, les deux mains sur la barre ; t : part du temps entre deux coups
				var f := fposmod(t, 1.0)
				var elan_ := smoothstep(0.8, 1.0, f) + 1.0 - smoothstep(0.0, 0.3, f)
				_os(Corps.TORSE, 0.42 + elan_ * 0.12, 0.0, 0.0)
				_os(Corps.TETE, -0.25, 0.0, 0.0)
				_os(Corps.BRAS_D, -1.5 - elan_ * 0.2, 0.0, 0.0)
				_os(Corps.BRAS_G, -1.5 - elan_ * 0.2, 0.0, 0.0)
				_os(Corps.AVANT_D, -0.75 + elan_ * 0.6, 0.0, 0.0)
				_os(Corps.AVANT_G, -0.75 + elan_ * 0.6, 0.0, 0.0)
				j = 0.42
			"pecher":     # lance pointée vers l'eau, coup bref
				var f := fposmod(c * 0.42, 1.0)
				var coup := smoothstep(0.7, 0.78, f) - smoothstep(0.84, 1.0, f)
				_os(Corps.TORSE, 0.38 + coup * 0.3, 0.25, 0.0)
				_os(Corps.TETE, 0.2, -0.2, 0.0)
				_os(Corps.BRAS_D, -1.1 - coup * 0.35, 0.0, -0.1)
				_os(Corps.BRAS_G, -1.0 - coup * 0.35, 0.35, 0.0)
				_os(Corps.AVANT_D, -0.95 + coup * 0.75, 0.0, 0.0)
				_os(Corps.AVANT_G, -0.6 + coup * 0.4, 0.0, 0.0)
				j = 0.45
		var bas := 0.03 + 0.41 * (2.0 - cos(j * 1.1) - cos(j * 0.45))
		_camper(Corps.CUISSE_G, 0.19 + j * 0.12, bas)
		_camper(Corps.CUISSE_D, -0.15 - j * 0.12, bas)
		_hanches_but = Vector3(0.0, 0.93 - bas, 0.0)

	## Un pied posé à plat, à z m devant le bassin, quand celui-ci descend de bas : la cuisse et la jambe suivent.
	func _camper(cuisse: int, z: float, bas: float) -> void:
		var h := HAUTE + BASSE - bas
		var d := minf(sqrt(h * h + z * z), HAUTE + BASSE - 0.001)
		var genou := PI - acos((HAUTE * HAUTE + BASSE * BASSE - d * d) / (2.0 * HAUTE * BASSE))
		_os(cuisse, -atan2(z, h) - acos((HAUTE * HAUTE + d * d - BASSE * BASSE) / (2.0 * HAUTE * d)))
		_os(cuisse + 1, genou)
		_but[Corps.PIED_G if cuisse == Corps.CUISSE_G else Corps.PIED_D] = (_but[cuisse] * _but[cuisse + 1]).inverse()

	## La lance se tient couchée vers l'avant ; les outils prolongent l'avant-bras.
	func _orienter_l_outil(geste: String) -> void:
		_outil.visible = _tenu != "tire_feu" or _geste == "viser"   # la corde ne se voit que tendue
		if _tenu == "fronde":
			if geste != "fronde":
				_outil.rotation = Vector3(PI * 0.5 - 0.1, 0.0, 0.0)   # elle pend
			return
		_outil.rotation = Vector3(0.0 if _tenu == "lance" or geste == "frappe" else 0.35, 0.0, 0.0)
		if _tenu == "arbalete":
			_outil.rotation.x = PI * 0.5 if geste == "arbalete" else 0.5
		elif _tenu == "mousquet":   # en joue ; dressé pour le charger ; sinon porté droit, contre l'épaule
			_outil.rotation.x = PI * 0.5 if geste == "mousquet" and _geste != "recharger" else -0.42
		elif _tenu == "fusil":
			_outil.rotation.x = PI * 0.5 if geste == "fusil" else -0.42
		elif _tenu == "lance_eau":
			_outil.rotation.x = PI * 0.5 - 0.12 if geste == "arroser" else 1.1
		elif _tenu == "baton":   # au côté, dans la marche ; levé quand il parle
			_outil.rotation.x = 1.25 if _geste in ["marche", "course", "attente"] else 0.1
		elif _tenu == "tire_feu":   # tendue vers la culasse
			_outil.rotation.x = 1.95
		elif _tenu == "boutefeu":
			_outil.rotation.x = 1.2 if _geste == "viser" else -0.3
		elif _tenu == "arc":
			_outil.rotation.x = PI * 0.5 if geste == "arc" else 0.2
		elif _tenu == "lance":
			_outil.rotation.x = {"lance": 0.0, "pecher": 0.95, "estoc": 1.35}.get(geste, 0.25)
		elif _tenu == "pique":   # dressée au repos, couchée au combat
			_outil.rotation.x = 1.35 if geste == "estoc" else -0.33

	func _bras_charges() -> void:
		_os(Corps.BRAS_G, -0.45)
		_os(Corps.BRAS_D, -0.45)
		_os(Corps.AVANT_G, -1.15, 0.0, -0.32)
		_os(Corps.AVANT_D, -1.15, 0.0, 0.32)
		_os(Corps.MAIN_G, 0.0)
		_os(Corps.MAIN_D, 0.0)


## Un cerf ou une chèvre : marche, court, broute, tombe.
class Cerf extends Node3D:
	const Corps := preload("res://bench/ages/corps.gd")
	var sk: Skeleton3D
	var _phase := 0.0
	var _cou := 0.0
	var _chute := 0.0

	var _taille := 1.0

	func _init(espece: String, male: bool, k: int) -> void:
		sk = Corps.squelette(Corps.maille_bete(espece, male), Corps.SQUELETTE_CERF)
		_taille = (1.0 if male else 0.86) * (0.72 if espece == "chevre" else 1.0)
		sk.scale = Vector3.ONE * _taille
		add_child(sk)
		_phase = k * 1.7

	## part : 0 à la naissance, 1 adulte.
	func grandir(part: float) -> void:
		sk.scale = Vector3.ONE * _taille * lerpf(0.5, 1.0, part)

	func _tourner(o: int, x: float, y := 0.0) -> void:
		sk.set_bone_pose_rotation(o, Quaternion.from_euler(Vector3(x, y, 0.0)))

	func poser(t: float, vitesse: float, broute: bool, mort: bool, dt: float) -> void:
		var c := t + _phase
		if mort:
			_chute = minf(1.0, _chute + dt * 2.2)
			var e := _chute * _chute
			sk.rotation.z = e * PI * 0.5
			sk.position = Vector3(e * 0.55, e * 0.16, 0.0)
			for o in [3, 5, 7, 9]:
				_tourner(o, 0.35 * e if o < 7 else -0.35 * e)
				_tourner(o + 1, 0.3 * e)
			_tourner(1, 0.25 * e)
			_tourner(2, 0.2 * e)
			return
		var rythme := 5.0 if vitesse < 2.5 else 11.0
		var a := clampf(vitesse * 0.28, 0.0, 0.75)
		var galop := vitesse > 2.5
		for p in [[3, 0.0], [5, PI if not galop else 0.5], [7, PI if not galop else PI], [9, 0.0 if not galop else PI + 0.5]]:
			var w := sin(c * rythme + p[1])
			var w2 := cos(c * rythme + p[1])
			_tourner(p[0], -w * a)
			_tourner(p[0] + 1, (maxf(0.0, w2) * a * 1.3) * (1.0 if p[0] < 7 else 0.9))
		_cou = lerpf(_cou, 1.0 if broute and vitesse < 0.1 else 0.0, 1.0 - exp(-2.5 * dt))
		_tourner(1, _cou * 1.55 + sin(c * rythme) * a * 0.1)
		_tourner(2, _cou * 0.15 + sin(c * 5.0) * 0.05 * _cou, sin(c * 0.6) * 0.4 * (1.0 - _cou))
		_tourner(0, sin(c * rythme) * 0.07 if galop else 0.0)
		sk.position.y = absf(sin(c * rythme * 0.5)) * 0.14 if galop else 0.0
