extends Node3D
## Vue du monde (lot R1) : la carte affichée et ses voisines de près, la planète de loin.
## On passe de l'une à l'autre en zoomant, avec un fondu. Formes simples (décision : beaux
## modèles plus tard).
##
## Commandes : molette = zoom ; ZQSD ou flèches = se déplacer ; clic droit glissé = se déplacer ;
## vue planète : clic gauche sur une carte = y descendre ; Espace = pause ; + / - = vitesse ;
## Échap = accueil.

signal niveau_change(niveau: String)

const PITCH := deg_to_rad(55.0)
const ALT_MIN := 40.0
const ALT_MAX_CARTE := 4500.0        ## au-delà : passage à la vue planète
const RAYON_PLANETE := 1000.0
const ALT_PLANETE_ENTREE := 1500.0
const ALT_PLANETE_MIN := 550.0       ## en deçà : retour à la vue de près
const ALT_PLANETE_MAX := 5000.0
const VITESSES := [1.0, 2.0, 4.0, 8.0]

var graine := 1
var planete: Planete
var sim: SimulationMonde
var niveau := "carte"                ## "carte" ou "planete"
var focus := Vector3.ZERO            ## point visé dans le monde « déplié » (mètres)
var altitude := 900.0
var lonlat_planete := Vector2.ZERO
var altitude_planete := ALT_PLANETE_ENTREE
var pause := false
var vitesse_index := 0
var carte_focus := Vector2i(-1, -1)

var _camera: Camera3D
var _monde_pres: Node3D
var _monde_loin: Node3D
var _morceaux := {}                  # Vector2i (colonne dépliée, ligne) → MeshInstance3D
var _maillages := {}                 # Vector2i (carte) → ArrayMesh
var _objets_villes := []             # [{ville, noeud, x0}]
var _objets_routes := []             # [{route, noeud, x0}]
var _hud: Label
var _fondu: ColorRect
var _accu := 0.0
var _glisse := false
var _mat_terrain: StandardMaterial3D


func _ready() -> void:
	planete = Planete.new(graine)
	sim = SimulationMonde.creer_depart(planete)
	_mat_terrain = StandardMaterial3D.new()
	_mat_terrain.vertex_color_use_as_albedo = true
	_mat_terrain.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_terrain.roughness = 0.95
	_construire_scene()
	if sim != null:
		var v: Ville = sim.villes[1]
		focus = Vector3((v.cellule.x + 0.5) * Planete.TAILLE_CASE, 0, (v.cellule.y + 0.5) * Planete.TAILLE_CASE)
		_creer_villes_et_routes()
	_mettre_a_jour_morceaux()
	_placer_camera()


func _construire_scene() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.70, 0.86)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.66, 0.72)
	e.ambient_light_energy = 0.55
	env.environment = e
	add_child(env)
	var soleil := DirectionalLight3D.new()
	soleil.rotation = Vector3(deg_to_rad(-50), deg_to_rad(-35), 0)
	soleil.light_energy = 1.1
	soleil.shadow_enabled = true
	add_child(soleil)

	_camera = Camera3D.new()
	_camera.near = 1.0
	_camera.far = 60000.0
	_camera.fov = 55.0
	add_child(_camera)

	_monde_pres = Node3D.new()
	_monde_pres.name = "MondePres"
	add_child(_monde_pres)
	_monde_loin = Node3D.new()
	_monde_loin.name = "MondeLoin"
	_monde_loin.visible = false
	add_child(_monde_loin)
	_construire_planete()

	var calque := CanvasLayer.new()
	add_child(calque)
	_hud = Label.new()
	_hud.position = Vector2(16, 12)
	_hud.add_theme_font_size_override("font_size", 18)
	_hud.add_theme_color_override("font_outline_color", Color.BLACK)
	_hud.add_theme_constant_override("outline_size", 6)
	calque.add_child(_hud)
	var aide := Label.new()
	aide.text = "Molette : zoom (dézoomer jusqu'à la planète)   ZQSD / flèches / clic droit : se déplacer   Vue planète : clic sur une carte   Espace : pause   + / - : vitesse   Échap : accueil"
	aide.add_theme_font_size_override("font_size", 15)
	aide.add_theme_color_override("font_outline_color", Color.BLACK)
	aide.add_theme_constant_override("outline_size", 5)
	aide.anchor_top = 1.0
	aide.anchor_bottom = 1.0
	aide.offset_top = -34
	aide.offset_left = 16
	calque.add_child(aide)
	_fondu = ColorRect.new()
	_fondu.color = Color(0, 0, 0, 0)
	_fondu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fondu.set_anchors_preset(Control.PRESET_FULL_RECT)
	calque.add_child(_fondu)


func _construire_planete() -> void:
	var img := planete.image_planete(1024)
	# Limites des 32 cartes
	for i in Planete.COLONNES + 1:
		var x := clampi(int(float(i) / Planete.COLONNES * img.get_width()), 0, img.get_width() - 1)
		for y in img.get_height():
			var lat := 90.0 - (y + 0.5) / img.get_height() * 180.0
			if absf(lat) <= Planete.LAT_MAX:
				img.set_pixel(x, y, img.get_pixel(x, y).darkened(0.45))
	for j in Planete.LIGNES + 1:
		var lat := Planete.LAT_MAX - float(j) / Planete.LIGNES * 2.0 * Planete.LAT_MAX
		var y := clampi(int((90.0 - lat) / 180.0 * img.get_height()), 0, img.get_height() - 1)
		for x in img.get_width():
			img.set_pixel(x, y, img.get_pixel(x, y).darkened(0.45))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.uv1_offset = Vector3(0.5, 0, 0)
	mat.roughness = 0.9
	var sphere := SphereMesh.new()
	sphere.radius = RAYON_PLANETE
	sphere.height = RAYON_PLANETE * 2.0
	sphere.radial_segments = 128
	sphere.rings = 64
	var mi := MeshInstance3D.new()
	mi.mesh = sphere
	mi.material_override = mat
	mi.name = "Globe"
	_monde_loin.add_child(mi)


func _creer_villes_et_routes() -> void:
	var mat_route := StandardMaterial3D.new()
	mat_route.albedo_color = Color(0.55, 0.40, 0.24)
	mat_route.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mat_hutte := StandardMaterial3D.new()
	mat_hutte.albedo_color = Color(0.62, 0.45, 0.28)
	var mat_toit := StandardMaterial3D.new()
	mat_toit.albedo_color = Color(0.80, 0.70, 0.40)
	var mat_passage := StandardMaterial3D.new()
	mat_passage.albedo_color = Color(0.95, 0.80, 0.15)
	mat_passage.emission_enabled = true
	mat_passage.emission = Color(0.6, 0.45, 0.0)

	for v in sim.villes:
		var n := Node3D.new()
		n.name = "Ville_" + v.nom
		var rng := RandomNumberGenerator.new()
		rng.seed = v.id * 977
		for k in 7:
			var a := k * TAU / 7.0 + rng.randf() * 0.4
			var r := 22.0 + rng.randf() * 30.0
			var hutte := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 8.0
			cyl.bottom_radius = 8.0
			cyl.height = 7.0
			hutte.mesh = cyl
			hutte.material_override = mat_hutte
			var toit := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 10.0
			cone.height = 8.0
			toit.mesh = cone
			toit.material_override = mat_toit
			toit.position.y = 7.5
			hutte.add_child(toit)
			var lx := v.cellule.x + 0.5 + cos(a) * r / Planete.TAILLE_CASE
			var ly := v.cellule.y + 0.5 + sin(a) * r / Planete.TAILLE_CASE
			hutte.position = Vector3(cos(a) * r, Carte.metres(planete.hauteur(lx, ly)) + 3.0, sin(a) * r)
			n.add_child(hutte)
		var etiquette := Label3D.new()
		etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		etiquette.fixed_size = true
		etiquette.pixel_size = 0.0012
		etiquette.font_size = 28
		etiquette.outline_size = 10
		etiquette.no_depth_test = true
		etiquette.position.y = Carte.metres(planete.hauteur(v.cellule.x + 0.5, v.cellule.y + 0.5)) + 45.0
		etiquette.name = "Etiquette"
		n.add_child(etiquette)
		_monde_pres.add_child(n)
		var x0 := (v.cellule.x + 0.5) * Planete.TAILLE_CASE
		n.position = Vector3(x0, 0, (v.cellule.y + 0.5) * Planete.TAILLE_CASE)
		_objets_villes.append({"ville": v, "noeud": n, "x0": x0})

		# Repère sur la planète
		var marque := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 9.0
		s.height = 18.0
		marque.mesh = s
		marque.material_override = mat_passage
		var ll := Planete.cellule_vers_lonlat(v.cellule.x + 0.5, v.cellule.y + 0.5)
		marque.position = Planete.point_sphere(ll) * (RAYON_PLANETE + 4.0)
		var lab := Label3D.new()
		lab.text = v.nom
		lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lab.fixed_size = true
		lab.pixel_size = 0.0012
		lab.font_size = 24
		lab.outline_size = 8
		lab.position = Vector3(0, 22, 0)
		marque.add_child(lab)
		_monde_loin.add_child(marque)

	for r in sim.routes:
		var mi := MeshInstance3D.new()
		mi.mesh = MaillageCarte.ruban_route(planete, r.chemin)
		mi.material_override = mat_route
		mi.name = "Route_%s_%s" % [r.a.nom, r.b.nom]
		var conteneur := Node3D.new()
		conteneur.add_child(mi)
		for pa in r.passages:
			var poteau := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 1.5
			cyl.bottom_radius = 1.5
			cyl.height = 14.0
			poteau.mesh = cyl
			poteau.material_override = mat_passage
			var g: Vector2i = pa["avant"]
			var gx := float(g.x)
			# même dépliage que le ruban : on repart du premier point du chemin
			var dx := g.x - r.chemin[0].x
			if dx > Planete.largeur_globale() / 2:
				gx -= Planete.largeur_globale()
			elif dx < -Planete.largeur_globale() / 2:
				gx += Planete.largeur_globale()
			var gb: Vector2i = pa["apres"]
			var bord_x := (gx + 0.5 + (gb.x - g.x if absi(gb.x - g.x) <= 1 else 0) * 0.5) * Planete.TAILLE_CASE
			poteau.position = Vector3(bord_x, Carte.metres(planete.hauteur(g.x + 0.5, g.y + 0.5)) + 7.0, (g.y + 0.5 + (gb.y - g.y) * 0.5) * Planete.TAILLE_CASE)
			poteau.name = "Passage"
			var lab := Label3D.new()
			lab.text = "passage %d,%d → %d,%d" % [pa["de"].x, pa["de"].y, pa["vers"].x, pa["vers"].y]
			lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lab.fixed_size = true
			lab.pixel_size = 0.001
			lab.font_size = 20
			lab.outline_size = 8
			lab.position.y = 12.0
			poteau.add_child(lab)
			conteneur.add_child(poteau)
		_monde_pres.add_child(conteneur)
		_objets_routes.append({"route": r, "noeud": conteneur, "x0": (r.chemin[0].x + 0.5) * Planete.TAILLE_CASE})


func largeur_monde_m() -> float:
	return Planete.largeur_globale() * Planete.TAILLE_CASE


func _carte_depliee_du_focus() -> Vector2i:
	var gx := focus.x / Planete.TAILLE_CASE
	var gy := clampf(focus.z / Planete.TAILLE_CASE, 0.0, Planete.hauteur_globale_max() - 0.001)
	return Vector2i(int(floor(gx / Planete.CELLULES)), int(floor(gy / Planete.CELLULES)))


## Construit ou place les morceaux de terrain : la carte visée et ses 8 voisines.
func _mettre_a_jour_morceaux() -> void:
	var cd := _carte_depliee_du_focus()
	var voulus := {}
	for dj in [-1, 0, 1]:
		for di in [-1, 0, 1]:
			var j: int = cd.y + dj
			if j < 0 or j >= Planete.LIGNES:
				continue
			voulus[Vector2i(cd.x + di, j)] = true
	for cle in _morceaux.keys():
		if not voulus.has(cle):
			_morceaux[cle].queue_free()
			_morceaux.erase(cle)
	for cle in voulus:
		if _morceaux.has(cle):
			continue
		var c := Vector2i(Planete.replier_colonne(cle.x), cle.y)
		if not _maillages.has(c):
			_maillages[c] = MaillageCarte.construire(planete.carte(c))
		var mi := MeshInstance3D.new()
		mi.mesh = _maillages[c]
		mi.material_override = _mat_terrain
		mi.name = "Carte_%d_%d" % [c.x, c.y]
		mi.position = Vector3(cle.x * Planete.CELLULES * Planete.TAILLE_CASE, 0, cle.y * Planete.CELLULES * Planete.TAILLE_CASE)
		_monde_pres.add_child(mi)
		_morceaux[cle] = mi
	var c_focus := Vector2i(Planete.replier_colonne(cd.x), cd.y)
	if c_focus != carte_focus:
		carte_focus = c_focus
		if sim != null:
			sim.definir_carte_affichee(c_focus)
	# objets placés sur la copie la plus proche du point visé (la planète fait le tour)
	var Wm := largeur_monde_m()
	for o in _objets_villes + _objets_routes:
		var k := roundf((focus.x - o["x0"]) / Wm)
		var n: Node3D = o["noeud"]
		if o.has("ville"):
			n.position.x = o["x0"] + k * Wm
		else:
			n.position.x = k * Wm


func morceaux_affiches() -> int:
	return _morceaux.size()


func _placer_camera() -> void:
	if niveau == "carte":
		_camera.position = focus + Vector3(0, altitude * sin(PITCH), altitude * cos(PITCH))
		_camera.look_at(focus, Vector3.UP)
	else:
		_camera.position = Planete.point_sphere(lonlat_planete) * (RAYON_PLANETE + altitude_planete)
		_camera.look_at(Vector3.ZERO, Vector3.UP)


func zoomer(facteur: float) -> void:
	if niveau == "carte":
		altitude = clampf(altitude * facteur, ALT_MIN, ALT_MAX_CARTE * 1.01)
		if altitude > ALT_MAX_CARTE:
			passer_a_planete()
			return
	else:
		altitude_planete = clampf(altitude_planete * facteur, ALT_PLANETE_MIN * 0.99, ALT_PLANETE_MAX)
		if altitude_planete < ALT_PLANETE_MIN:
			passer_a_carte(lonlat_planete)
			return
	_placer_camera()


func passer_a_planete() -> void:
	niveau = "planete"
	lonlat_planete = Planete.cellule_vers_lonlat(focus.x / Planete.TAILLE_CASE, focus.z / Planete.TAILLE_CASE)
	altitude_planete = ALT_PLANETE_ENTREE
	_monde_pres.visible = false
	_monde_loin.visible = true
	_fondre()
	_placer_camera()
	niveau_change.emit(niveau)


func passer_a_carte(ll: Vector2) -> void:
	niveau = "carte"
	ll.y = clampf(ll.y, -Planete.LAT_MAX + 0.01, Planete.LAT_MAX - 0.01)
	var g := Planete.lonlat_vers_cellule(ll)
	# reste sur la même copie du monde que le point visé actuel (pas de saut de longitude)
	var x := g.x * Planete.TAILLE_CASE
	var Wm := largeur_monde_m()
	x += roundf((focus.x - x) / Wm) * Wm
	focus = Vector3(x, 0, g.y * Planete.TAILLE_CASE)
	altitude = ALT_MAX_CARTE * 0.85
	_monde_pres.visible = true
	_monde_loin.visible = false
	_mettre_a_jour_morceaux()
	_fondre()
	_placer_camera()
	niveau_change.emit(niveau)


func _fondre() -> void:
	_fondu.color.a = 1.0
	var tw := create_tween()
	tw.tween_property(_fondu, "color:a", 0.0, 0.35)


func deplacer(d: Vector2) -> void:
	if niveau == "carte":
		focus.x += d.x * altitude * 0.9
		focus.z = clampf(focus.z + d.y * altitude * 0.9, 0.0, Planete.hauteur_globale_max() * Planete.TAILLE_CASE - 1.0)
		_mettre_a_jour_morceaux()
	else:
		var k := altitude_planete / RAYON_PLANETE * 40.0
		lonlat_planete.x = wrapf(lonlat_planete.x + d.x * k, -180.0, 180.0)
		lonlat_planete.y = clampf(lonlat_planete.y - d.y * k, -Planete.LAT_MAX, Planete.LAT_MAX)
	_placer_camera()


func _process(delta: float) -> void:
	var d := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		d.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		d.x += 1
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		d.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		d.y += 1
	if d != Vector2.ZERO:
		deplacer(d * delta)

	if sim != null and not pause:
		_accu += delta * VITESSES[vitesse_index]
		while _accu >= SimulationMonde.SECONDES_PAR_MOIS:
			_accu -= SimulationMonde.SECONDES_PAR_MOIS
			sim.avancer_mois()
	_actualiser_hud()


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoomer(0.88)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoomer(1.0 / 0.88)
		elif ev.button_index == MOUSE_BUTTON_LEFT and niveau == "planete":
			var ll = lonlat_sous_ecran(ev.position)
			if ll != null and absf(ll.y) < Planete.LAT_MAX:
				passer_a_carte(ll)
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_RIGHT:
		_glisse = ev.pressed
	if ev is InputEventMouseMotion and _glisse:
		var h := float(get_viewport().get_visible_rect().size.y)
		deplacer(-ev.relative / h * 1.2)
	if ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.physical_keycode:
			KEY_SPACE:
				pause = not pause
			KEY_KP_ADD, KEY_EQUAL:
				vitesse_index = mini(vitesse_index + 1, VITESSES.size() - 1)
			KEY_KP_SUBTRACT, KEY_6, KEY_MINUS:
				vitesse_index = maxi(vitesse_index - 1, 0)
			KEY_ESCAPE:
				get_tree().change_scene_to_file("res://scenes/accueil.tscn")


## Longitude/latitude du point de la planète sous une position de l'écran (null = dans le vide).
func lonlat_sous_ecran(pos: Vector2):
	var o := _camera.project_ray_origin(pos)
	var dir := _camera.project_ray_normal(pos)
	var b := o.dot(dir)
	var c := o.length_squared() - RAYON_PLANETE * RAYON_PLANETE
	var disc := b * b - c
	if disc < 0.0:
		return null
	var p := o + dir * (-b - sqrt(disc))
	p = p.normalized()
	return Vector2(rad_to_deg(atan2(p.x, p.z)), rad_to_deg(asin(p.y)))


func _actualiser_hud() -> void:
	if sim == null:
		_hud.text = "Aucun départ possible sur cette planète (graine %d)" % graine
		return
	var lignes := []
	var noms_mois := ["janvier", "février", "mars", "avril", "mai", "juin", "juillet", "août", "septembre", "octobre", "novembre", "décembre"]
	lignes.append("An %d, %s   %s   vitesse ×%d" % [sim.annee() + 1, noms_mois[sim.mois_de_l_annee()], "PAUSE" if pause else "", int(VITESSES[vitesse_index])])
	if niveau == "carte":
		lignes.append("Vue de près — carte %d,%d (altitude %d m)" % [carte_focus.x, carte_focus.y, int(altitude)])
	else:
		lignes.append("Vue planète — %d cartes (altitude %d)" % [Planete.COLONNES * Planete.LIGNES, int(altitude_planete)])
	lignes.append("")
	for v in sim.villes:
		lignes.append("%s (carte %d,%d) : %d habitants, réserve %d%s — %s" % [v.nom, v.carte.x, v.carte.y, int(v.population), int(v.stock), "  PÉNURIE" if v.penurie else "", "détail" if v.detaillee else "résumé"])
	for r in sim.routes:
		lignes.append("Route %s – %s : %d cases, %d passage(s), %.0f transportés/mois" % [r.a.nom, r.b.nom, r.longueur(), r.passages.size(), r.transporte_dernier_mois])
	_hud.text = "\n".join(lignes)
	for o in _objets_villes:
		var v: Ville = o["ville"]
		(o["noeud"].get_node("Etiquette") as Label3D).text = "%s\n%d hab." % [v.nom, int(v.population)]
