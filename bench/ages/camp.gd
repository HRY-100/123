extends "res://bench/city_build.gd"
## Âge I : le camp de 8 personnes, dirigées comme dans Age of Empires, ses évolutions et ses bâtiments ;
## puis le village de l'Âge II, au même endroit.
## Même terrain, même lumière et même interface que la ville, sans ses systèmes. La scène fait le
## monde, la caméra, le temps et la sauvegarde ; les règles sont dans monde.gd, gens.gd et
## village.gd (textes et nombres : age1.gd et age2.gd), l'image dans dessin.gd, la souris et le clavier dans commandes.gd, les panneaux dans hud.gd.

const Monde := preload("res://bench/ages/monde.gd")
const Gens := preload("res://bench/ages/gens.gd")
const Village := preload("res://bench/ages/village.gd")
const Combat := preload("res://bench/ages/combat.gd")
const Dessin := preload("res://bench/ages/dessin.gd")
const Commandes := preload("res://bench/ages/commandes.gd")
const Hud := preload("res://bench/ages/hud.gd")
const Gestion := preload("res://bench/ages/gestion_camp.gd")
const Attente := preload("res://bench/ages/attente.gd")
const Passage := preload("res://bench/ages/passage.gd")
const Age2 := preload("res://bench/ages/age2.gd")
const Fichier := preload("res://bench/ages/sauvegarde.gd")
const Preferences := preload("res://bench/ui/preferences.gd")
const Musique := preload("res://bench/ui/musique.gd")
const PlaneteLien := preload("res://bench/planete/planete_lien.gd")
const Icones := preload("res://bench/ui_fx.gd")
const Mesures := preload("res://bench/diagnostics.gd")
const ACCUEIL := "res://bench/accueil/accueil.tscn"

const PRES := 14.0
const LOIN := 170.0
const CHAMP := 40.0             # degrés
const VITESSES := [1.0, 2.0, 4.0]
const PAS_MAX := 0.1            # s : le temps du jeu avance par petits pas, à toutes les vitesses

var monde := Monde.new()
var gens := Gens.new()
var village := Village.new()
var combat := Combat.new()
var dessin: Dessin
var commandes: Commandes
var hud: Hud
var gestion: Gestion
var cfg: ConfigFile
var vitesse := 1.0
var pause := false               # temps arrêté ; les ordres restent possibles, comme dans Age of Empires
var vise := Vector2.ZERO         # point regardé, et celui vers lequel on glisse
var vise_but := Vector2.ZERO
var dist := 46.0
var dist_but := 46.0
var lacet := 0.0
var lacet_but := 0.0
var _vitrine := false            # lu par diagnostics.gd
var _repris := {}                # partie enregistrée que l'on rouvre
var _semis := []                 # ressources au départ : [genre, position]
var _collines := []              # arbres des collines de la carte : [position, échelle]
var _jour_vu := 0
var _parti := false
var passage: Passage             # l'écran du passage d'âge, tant qu'il dure
var _a_passer := false


## Réglages lus par diagnostics.gd (qualité automatique), comme le fait game_ui.gd pour la ville.
class Options extends RefCounted:
	var camp
	func _opt(cle: String, defaut):
		return Preferences.lire(camp.cfg, cle, defaut)
	func garder_niveau(n: int) -> void:
		if DisplayServer.get_name() != "headless":
			camp.cfg.set_value("jeu", "qualite_niveau", n)
			camp.cfg.save(Preferences.chemin)


func _init() -> void:
	Charte.prendre(1)


func _ready() -> void:
	var herbe_ext := get_node_or_null("/root/SimpleGrass")
	if herbe_ext:   # extension de l'éditeur, inutile en jeu
		herbe_ext.queue_free()
	var demande: Dictionary = PlaneteLien.demande
	PlaneteLien.demande = {}
	cfg = Preferences.charger()
	Preferences.appliquer(cfg, get_tree().root)
	if demande.get("action", "") == "reprendre":
		_repris = Fichier.lire()
	Charte.prendre(Fichier.age(_repris))
	Musique.jouer_age(get_tree().root, Charte.age)
	get_tree().root.size_changed.connect(_fenetre_changee)
	_loading = Attente.new()
	add_child(_loading)
	_loading.step("Préparation…", 0.02)
	await get_tree().process_frame
	await get_tree().process_frame
	N = 64
	_map_type = 1   # une rivière : il faut des poissons
	_map_seed = int(_repris.get("graine", demande.get("graine", randi() % 1000000)))
	monde.N = N
	monde.cote = N * CELL
	monde.sol = _sol_naturel
	monde.alea.seed = _map_seed + 5
	use_real_textures = true
	terrain_grass = bool(Preferences.lire(cfg, "herbe", true))
	day_cycle_s = DAY_LENGTH
	start_time_of_day = 0.07   # le matin
	_rng.seed = random_seed
	_ensure_singletons()
	_build_environment()
	_build_materials()
	_build_ground()
	_relief = preload("res://bench/relief.gd").new()
	_relief.name = "Relief"
	_relief.game = self
	add_child(_relief)
	_alloc_grids()
	_cam = Camera3D.new()   # avant le terrain : il règle ses niveaux de détail sur elle
	_cam.fov = CHAMP
	_cam.near = 0.4
	_cam.far = 6000.0
	add_child(_cam)
	_cam.look_at_from_position(Vector3(0.0, 120.0, 90.0), Vector3.ZERO)
	_cam.make_current()
	await _generate_terrain()
	if not is_inside_tree():
		return
	_loading.step("Installation %s…" % ["", "du camp", "du village", "de la cité", "de la ville"][Charte.age], 0.96)
	await _peupler()
	_setup_render()
	_probe.visible = false
	_fx = Icones.new()
	add_child(_fx)
	_fx.setup(self)
	_fx.reduce = not bool(Preferences.lire(cfg, "animations", true))
	dessin = Dessin.new()
	add_child(dessin)
	dessin.preparer(self)
	if terrain_grass:
		for bande in await Fils.tous(self, Fils.bandes(int(monde.cote / Dessin.PRE), _calcul_prairie)):
			dessin.semer(bande)
		dessin.tout_tondre()
	gens.sur = _evenement
	village.sur = _evenement
	combat.sur = _evenement
	_monter_interface()
	_diag = Mesures.new()
	add_child(_diag)
	_ui = Options.new()
	_ui.camp = self
	_diag.setup(self)
	regler()
	if _repris.is_empty():
		centrer(monde.site + Vector2(0.0, 4.0), true)
		hud.accueillir()
	else:
		var c: Array = _repris.get("vue", [monde.site.x, monde.site.y, 46.0])
		dist_but = clampf(float(c[2]), PRES, LOIN)
		dist = dist_but
		centrer(Vector2(c[0], c[1]), true)
		commandes.lire_groupes(_repris.get("groupes", {}))
	_jour_vu = jour()
	_update_day_night()
	_camera(0.0)
	dessin.montrer(0.0)
	_booted = true
	_loading.finish()
	_loading = null
	if _repris.is_empty() and _auto():
		enregistrer()


func _monter_interface() -> void:
	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 10
	add_child(_ui_layer)
	commandes = Commandes.new()
	commandes.camp = self
	_ui_layer.add_child(commandes)
	_monter_panneaux(_repris.get("gestion", {}))


## Le Cadran, les fenêtres et Gestion, aux couleurs de l'âge en cours.
func _monter_panneaux(suivi: Variant) -> void:
	hud = Hud.new()
	hud.camp = self
	hud.fx = _fx
	gestion = Gestion.new(self, _fx)
	gestion.ch.relire(suivi)
	hud.gestion = gestion
	_ui_layer.add_child(hud)
	_theme = hud.theme


# --- Le monde ----------------------------------------------------------------------------

func _rng_hash(x: int, z: int, sel: int) -> float:
	return 1.0 if sel == 77 else super(x, z, sel)   # 77 : les champs et leurs haies. Pas encore d'agriculture.


## Végétation : les arbres de la carte deviennent des ressources. Calcul pur, hors du fil principal.
func _calcul_vegetation(foret: FastNoiseLite) -> Dictionary:
	var d := super._calcul_vegetation(foret)
	var m := N * CELL * 0.5
	var bacs: Dictionary = d.arbres
	for cle in bacs:
		for i in bacs[cle][1].size():
			bacs[cle][1][i] = Dessin.vert(bacs[cle][1][i].g / 0.33)
		var xf: Array[Transform3D] = []
		var co: Array[Color] = []
		for i in bacs[cle][0].size():
			var t: Transform3D = bacs[cle][0][i]
			if absf(t.origin.x) < m and absf(t.origin.z) < m:
				_collines.append(Vector2(t.origin.x, t.origin.z))
			else:
				xf.append(t)
				co.append(bacs[cle][1][i])
		bacs[cle] = [xf, co]
	for cle in bacs.keys():
		if bacs[cle][0].is_empty():
			bacs.erase(cle)
	var c := Monde.choisir_site(_rtype, _rsize, MARGIN_CELLS, N, T_WATER, T_LAND)
	var demi := (N - 1) * 0.5
	monde.site = Vector2(c.x - demi, c.y - demi) * CELL
	if _repris.is_empty():
		_semis = monde.repartir(
			func(x: float, z: float) -> float: return smoothstep(-0.25, 0.35, foret.get_noise_2d(x / CELL + demi + MARGIN_CELLS, z / CELL + demi + MARGIN_CELLS)),
			func(q: Vector2) -> bool: return absf(q.x) < m - 5.0 and absf(q.y) < m - 5.0 and _ht_type(roundi(q.x / CELL + demi + MARGIN_CELLS), roundi(q.y / CELL + demi + MARGIN_CELLS)) == T_LAND)
		for q in _collines:
			_semis.append(["arbre", q])
	return d


## Sur la carte, l'herbe est celle du camp (_calcul_prairie), plus fine et plus dense.
func _calcul_herbe(pousses: PackedFloat64Array) -> Dictionary:
	var m := N * CELL * 0.5
	var garde := PackedFloat64Array()
	for k in range(0, pousses.size(), 4):
		if absf(pousses[k] + 1.3) > m or absf(pousses[k + 1] + 1.3) > m:
			garde.append_array(pousses.slice(k, k + 4))
	return super._calcul_herbe(garde)


## Prairie, rangées de carrés a à b : [coin du carré, touffes, fleurs], prêts pour MultiMesh.buffer
## (12 nombres pour la place, 4 pour la couleur). Calcul pur, sur les autres cœurs.
func _calcul_prairie(a: int, b: int) -> Array:
	var out := []
	var m := N * CELL * 0.5
	var zones := _bruit(303, 0.02)
	var hasard := RandomNumberGenerator.new()
	for cz in range(a, b):
		for cx in int(m * 2.0 / Dessin.PRE):
			hasard.seed = _map_seed * 7919 + cz * 1000 + cx
			var coin := Vector2(cx, cz) * Dessin.PRE - Vector2(m, m)
			var herbes := PackedFloat32Array()
			var fleurs := PackedFloat32Array()
			for _k in int(Dessin.PRE * Dessin.PRE * Dessin.TOUFFES):
				var d := Vector2(hasard.randf(), hasard.randf()) * Dessin.PRE
				var q := coin + d
				var gras := zones.get_noise_2d(q.x, q.y)
				if hasard.randf() > 0.55 + gras or q.distance_to(monde.site) < 9.0:
					continue
				var h := _sol_naturel(q.x, q.y)
				if h < -0.25 or h > 30.0:
					continue
				var fleur := gras > 0.12 and hasard.randf() < 0.07
				var t := hasard.randf() * TAU
				var e := hasard.randf_range(0.7, 1.35)
				var c := cos(t) * e
				var s := sin(t) * e
				var v := hasard.randf_range(0.82, 1.12)
				var ton: Color = Dessin.FLEURS[hasard.randi() % Dessin.FLEURS.size()] if fleur else Color(v * (1.0 - gras * 0.35), v, v * 0.9)
				var place := PackedFloat32Array([c, 0.0, s, d.x, 0.0, e, 0.0, h, -s, 0.0, c, d.y, ton.r, ton.g, ton.b, 1.0])
				if fleur:
					fleurs.append_array(place)
				else:
					herbes.append_array(place)
			out.append([coin, herbes, fleurs])
	return out


func _peupler() -> void:
	var n := int(monde.cote / Monde.PAS)
	monde.poser_grille(await Fils.tous(self, Fils.bandes(n, monde.calcul_terre)))
	monde.barrer_camp()
	gens.monde = monde
	gens.village = village
	gens.combat = combat
	village.monde = monde
	village.gens = gens
	combat.monde = monde
	combat.village = village
	combat.gens = gens
	if _repris.is_empty():
		for e in _semis:
			var ech := monde.alea.randf_range(0.8, 1.45) if e[0] == "arbre" else monde.alea.randf_range(0.85, 1.12)
			monde.ajouter(e[0], e[1], {"ech": ech, "rot": monde.alea.randf() * TAU, "ton": monde.alea.randf_range(0.75, 1.1)})
	else:
		for e in _repris.ressources:
			var n_ := monde.ajouter(Monde.GENRES.keys()[int(e[0])], Vector2(e[1], e[2]), {"reste": int(e[3]), "ech": float(e[4]), "rot": float(e[5]), "ton": float(e[6]), "animal": int(e[7])})
			if e.size() > 9 and int(e[9]) > 0:   # banc du large
				monde.gisements[n_].merge({"large": true, "max": Age2.LARGE_RESTE}, true)
	_semis = []
	_collines = []
	for g in monde.gisements.values():
		monde.barrer(g)
	if _repris.has("village"):
		_numeroter([], _repris.village.batiments)
		village.lire(_repris.village)
		combat.repaire.lire((_repris.get("combat", {}) as Dictionary).get("repaire", {}))
	else:
		village.creer()
	monde.calculer_zones()
	village.ouvrir_routes(int(_repris.get("version", 0)))
	if _repris.is_empty():
		monde.peupler()
		gens.creer()
	else:
		for a in _repris.animaux:
			var b := monde.ajouter_bete(str(a[6]) if a.size() > 6 else "cerf", Vector2(a[0], a[1]), bool(a[2]), int(a[3]))
			b.vie = float(a[4])
			b.mort = b.vie <= 0.0
			b.cap = float(a[5])
			if a.size() > 6:
				b.mene = int(a[8])
				b.piege = int(a[9])
				b.dom = float(a[10])
				b.age = float(a[11])
				if village.batiments.has(int(a[7])) and int(a[7]) > 0:
					village.parquer(b, village.batiments[int(a[7])])
				elif int(a[7]) < 0:
					monde.atteler(b)
		for g in monde.gisements.values():   # la viande retrouve sa bête
			if int(g.get("animal", 0)) > 0:
				monde.animal(int(g.animal)).gisement = g.n
		_time = float(_repris.temps)
		combat.lire(_repris.get("combat", {}))
		if village.age >= 3:   # partie d'avant l'armée
			combat.repaire.installer()
		village.cite.lire((_repris.get("village", {}) as Dictionary).get("cite", {}))
		gens.lire({"gens": _numeroter(_repris.gens, []), "stock": _repris.stock})
	if _repris.has("fertiles"):
		for f in _repris.fertiles:
			monde.fertiles.append({"pos": Vector2(f[0], f[1]), "r": float(f[2])})
	else:   # nouveau camp, ou camp d'avant les évolutions
		if not _repris.is_empty():
			monde.peupler_chevres()
		monde.semer_fertiles()


## Les ressources sont renumérotées à la lecture : les ordres et les ralliements enregistrés suivent.
func _numeroter(liste: Array, batis: Array) -> Array:
	var nouveau := {}
	var n := 1
	for e in _repris.ressources:
		nouveau[int(e[8])] = n
		n += 1
	var suivre := func(o: Dictionary, soi: Callable) -> void:
		if o.has("g"):
			o.g = nouveau.get(int(o.g), 0)
		if o.has("reprendre"):
			soi.call(o.reprendre, soi)
	for p in liste:
		suivre.call(p.ordre, suivre)
		for o in p.file:
			suivre.call(o, suivre)
	for b in batis:
		suivre.call(b.ralliement, suivre)
	return liste


# --- Le temps ----------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not _booted:
		return
	if _a_passer:
		_a_passer = false
		_changer_d_age()
	var dt := minf(delta, 0.1)
	var t := 0.0 if arrete() else dt * vitesse
	_time += t
	avancer(t)
	_camera(dt)
	_update_day_night()
	dessin.montrer(t)
	commandes.suivre(dt)
	hud.suivre(dt)
	if jour() != _jour_vu:
		gestion.finir_jour(_jour_vu)
		_jour_vu = jour()
		if _auto():
			enregistrer()


## Fait vivre le camp pendant t secondes de jeu (le test l'appelle aussi, sans image).
func avancer(t: float) -> void:
	while t > 0.0001:
		var p := minf(t, PAS_MAX)
		monde.avancer_animaux(p)
		gens.avancer(p)
		village.avancer(p)
		combat.avancer(p)
		t -= p


func arrete() -> bool:
	return pause or passage != null or (hud.fenetre_ouverte() and not gestion.ouverte())   # Gestion a ses propres boutons de temps


func jour() -> int:
	return int(start_time_of_day + _time / day_cycle_s) + 1


## 0 à 24 : le soleil se lève à 6 h.
func heure() -> float:
	return fmod(fmod(start_time_of_day + _time / day_cycle_s, 1.0) * 24.0 + 6.0, 24.0)


func regler_vitesse(v: float) -> void:
	vitesse = v
	pause = false


## Nuit plus claire que celle de la ville : il n'y a pas de lampadaires, et les ordres se donnent
## aussi la nuit [PI].
func _update_day_night() -> void:
	super._update_day_night()
	if _night > 0.0:
		_env.ambient_light_energy = maxf(_env.ambient_light_energy, 1.5 * _night)
		_env.ambient_light_color = _env.ambient_light_color.lerp(Color(0.42, 0.52, 0.78), _night)
		_env.ambient_light_sky_contribution = lerpf(_env.ambient_light_sky_contribution, 0.25, _night)
		_sun.light_energy = maxf(_sun.light_energy, 0.55 * smoothstep(0.85, 1.0, _night))
	_sun.directional_shadow_max_distance = clampf(dist * 3.0, 70.0, _shadow_cap)


func _evenement(quoi: String, d: Dictionary) -> void:
	dessin.evenement(quoi, d)
	hud.evenement(quoi, d)
	gestion.ch.evenement(quoi, d)
	if quoi == "passage":
		_a_passer = true   # l'écran suit à l'image suivante : on est au milieu d'un pas de temps


## Tout ce qui se voit change pendant que l'image est couverte ; une fenêtre dit ensuite quoi.
func _changer_d_age() -> void:
	commandes.pose = ""
	gestion.fermer()
	passage = Passage.new(_fx.reduce)
	add_child(passage)
	await passage.jouer(_habiller)
	passage = null
	hud.nouvel_age.annoncer(Age2.DATES[village.age], Passage.changements(village, gens.gens))
	if _auto():
		enregistrer()


## Couleurs, musique, corps, bâtiments et panneaux du nouvel âge.
func _habiller() -> void:
	while hud._photo:   # des portraits sont en train d'être pris
		await get_tree().process_frame
	Charte.prendre(village.age)
	Musique.jouer_age(get_tree().root, village.age)
	dessin.changer_d_age()
	var suivi: Variant = JSON.parse_string(JSON.stringify(gestion.ch.garder()))   # comme relu d'un fichier
	hud.queue_free()
	_monter_panneaux(suivi)
	for _k in 3:
		await get_tree().process_frame


func _show_toast(t: String) -> void:
	if hud:
		hud.dire(t)


# --- Caméra ------------------------------------------------------------------------------

func centrer(p: Vector2, tout_de_suite := false) -> void:
	vise_but = _dans_la_carte(p)
	if tout_de_suite:
		vise = vise_but


func _dans_la_carte(p: Vector2) -> Vector2:
	var m := monde.cote * 0.5 - 12.0
	return p.clamp(-Vector2.ONE * m, Vector2.ONE * m)


## Glisse la vue, dans le sens de l'écran ; d en parts de l'image par seconde.
func glisser(d: Vector2, dt: float) -> void:
	vise_but = _dans_la_carte(vise_but + d.rotated(-lacet) * dist * dt)


func approcher(crans: float, souris := Vector2.INF) -> void:
	var ancre := sol_vise(souris) if souris != Vector2.INF else Vector2.INF
	dist_but = clampf(dist_but * pow(0.87, crans), PRES, LOIN)
	if ancre == Vector2.INF:
		return
	# Le point sous la souris reste sous la souris, une fois la vue arrivée.
	var dir := _cam.global_basis.inverse() * _cam.project_ray_normal(souris)
	for _k in 2:
		var x := _place_camera(vise_but, dist_but, lacet_but)
		var d := x.basis * dir
		if d.y > -0.05:
			return
		var q := x.origin + d * ((maxf(hauteur(ancre), WATER_Y) - x.origin.y) / d.y)
		vise_but = _dans_la_carte(vise_but + (ancre - Vector2(q.x, q.z)).limit_length(dist_but * 2.0))


## De près la vue est rasante, de loin elle plonge.
static func inclinaison(d: float) -> float:
	return deg_to_rad(lerpf(33.0, 57.0, smoothstep(0.0, 1.0, inverse_lerp(log(PRES), log(LOIN), log(d)))))


func _camera(dt: float) -> void:
	var k := 1.0 - exp(-13.0 * dt) if dt > 0.0 else 1.0
	vise = vise.lerp(vise_but, k)
	dist = lerpf(dist, dist_but, k)
	lacet = lerp_angle(lacet, lacet_but, k)
	_cam.global_transform = _place_camera(vise, dist, lacet)


func _place_camera(but: Vector2, d: float, tour: float) -> Transform3D:
	var e := inclinaison(d)
	var c := Vector3(but.x, maxf(hauteur(but), 0.0), but.y)
	var p := c + Vector3(sin(tour) * cos(e), sin(e), cos(tour) * cos(e)) * d
	p.y = maxf(p.y, _ground_h(p.x, p.z) + 3.0)
	return Transform3D(Basis.IDENTITY, p).looking_at(c + Vector3.UP * 0.8, Vector3.UP)


## Du sol, ou du pont qui passe là.
func hauteur(p: Vector2) -> float:
	return maxf(_ground_h(p.x, p.y), village.routes.hauteur_pont(p)) if not village.routes.ponts.is_empty() else _ground_h(p.x, p.y)


## Point du sol sous ce point de l'écran, ou Vector2.INF.
func sol_vise(ecran: Vector2) -> Vector2:
	var de := _cam.project_ray_origin(ecran)
	var dir := _cam.project_ray_normal(ecran)
	if dir.y > -0.01:
		return Vector2.INF
	var t := maxf(0.0, (45.0 - de.y) / dir.y)   # rien ne dépasse 45 m sur la carte d'une rivière
	var fin := -(de.y + 1.0) / dir.y
	while t < fin:
		var p := de + dir * t
		var h := maxf(_ground_h(p.x, p.z), WATER_Y)
		if p.y <= h:
			break
		t += clampf((p.y - h) * 0.5, 0.05, 6.0)
	var q := de + dir * minf(t, fin)
	return Vector2(q.x, q.z)


# --- Réglages, sauvegarde, départ ----------------------------------------------------------

func regler() -> void:
	Preferences.appliquer(cfg, get_tree().root)
	_fx.reduce = not bool(Preferences.lire(cfg, "animations", true))
	_diag.regler(bool(Preferences.lire(cfg, "qualite_auto", true)), int(Preferences.lire(cfg, "qualite_niveau", 0)))
	_diag.set_overlay(bool(Preferences.lire(cfg, "mesures", false)))


func _fenetre_changee() -> void:
	Preferences.Echelle.reappliquer(get_tree().root)


func _auto() -> bool:
	return bool(Preferences.lire(cfg, "sauvegarde_auto", true))


func etat() -> Dictionary:
	var genres := Monde.GENRES.keys()
	var res := []
	for g in monde.gisements.values():
		res.append([genres.find(g.genre), snappedf(g.pos.x, 0.01), snappedf(g.pos.y, 0.01), g.reste, snappedf(g.get("ech", 1.0), 0.01),
			snappedf(g.get("rot", 0.0), 0.01), snappedf(g.get("ton", 1.0), 0.01), int(g.get("animal", 0)), g.n, int(g.get("large", false))])
	var betes := []
	for a in monde.animaux:
		betes.append([snappedf(a.pos.x, 0.01), snappedf(a.pos.y, 0.01), a.male, a.troupeau, a.vie, snappedf(a.cap, 0.01),
			a.espece, a.lieu, a.mene, a.piege, snappedf(a.dom, 0.1), snappedf(a.age, 0.1)])
	var d := gens.ecrire()
	d.merge({"graine": _map_seed, "temps": _time, "jour": jour(), "ressources": res, "animaux": betes,
		"village": village.ecrire(), "combat": combat.ecrire(), "fertiles": monde.fertiles.map(func(f): return [snappedf(f.pos.x, 0.01), snappedf(f.pos.y, 0.01), f.r]),
		"vue": [vise_but.x, vise_but.y, dist_but], "groupes": commandes.groupes_a_ecrire(), "gestion": gestion.ch.garder()})
	return d


func enregistrer() -> bool:
	return Fichier.ecrire(etat())


func quitter_vers_accueil() -> void:
	if _parti:
		return
	_parti = true
	if _auto():
		enregistrer()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(ACCUEIL)


func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_WM_CLOSE_REQUEST and _booted and not _parti and _auto():
		enregistrer()


func _exit_tree() -> void:
	Fils.finir(self)
