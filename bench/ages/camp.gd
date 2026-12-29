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
const Essai := preload("res://bench/ages/essai.gd")
const EssaiPanneau := preload("res://bench/ages/essai_panneau.gd")
const Age1 := preload("res://bench/ages/age1.gd")
const Age2 := preload("res://bench/ages/age2.gd")
const Fichier := preload("res://bench/ages/sauvegarde.gd")
const Preferences := preload("res://bench/ui/preferences.gd")
const Musique := preload("res://bench/ui/musique.gd")
const PlaneteLien := preload("res://bench/planete/planete_lien.gd")
const Icones := preload("res://bench/ui_fx.gd")
const Mesures := preload("res://bench/diagnostics.gd")
const Parties := preload("res://bench/parties.gd")
const PlaneteRegistre := preload("res://bench/planete/planete_registre.gd")
const Remontee := preload("res://bench/planete/remontee.gd")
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
var nom := ""                    # donné sur la planète
var _repris := {}                # partie enregistrée que l'on rouvre
var _dresse := false             # essais : la grande tente est déjà là
var _semis := []                 # ressources au départ : [genre, position]
var _collines := []              # arbres des collines de la carte : [position, échelle]
var _jour_vu := 0
var _parti := false
var passage: Passage             # l'écran du passage d'âge, tant qu'il dure
var _a_passer := false
var essai: Essai                  # environnement de test : à part des vraies parties ; null ailleurs
var panneau_essai: EssaiPanneau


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
	if not bool(PlaneteLien.demande.get("fond", false)):   # derrière la planète, l'écran est encore à elle
		Charte.prendre(1)


func _ready() -> void:
	var herbe_ext := get_node_or_null("/root/SimpleGrass")
	if herbe_ext:   # extension de l'éditeur, inutile en jeu
		herbe_ext.queue_free()
	var demande: Dictionary = PlaneteLien.demande
	PlaneteLien.demande = {}
	cfg = Preferences.charger()
	Preferences.appliquer(cfg, get_tree().root)
	_fond = bool(demande.get("fond", false))
	_planete = PlaneteLien.adresse(demande)
	if demande.has("essai"):
		essai = Essai.new(self)
		Essai.ecouter()
	var perdu := false
	if demande.get("action", "") in ["reprendre", "entrer"]:
		_repris = Fichier.lire(fichier())
		perdu = _repris.is_empty() and FileAccess.file_exists(fichier())
	if not _planete.is_empty():
		if _repris.has("planete"):   # la version du sol est celle du jour où il a été fondé
			_planete = PlaneteLien.adresse(_repris.planete)
		if Parties.id_courant() != "":
			_planete["partie"] = Parties.id_courant()
	nom = str(_repris.get("nom", demande.get("nom", "")))
	_dresse = bool(demande.get("dresse", false))
	var age := Fichier.age(_repris)
	if essai != null:
		var e: Dictionary = _repris.get("essai", demande.essai)
		essai.age = clampi(int(e.get("age", 1)), 1, Fichier.AGES)
		essai.situation = str(e.get("situation", "debut"))
		if _repris.is_empty():
			age = essai.age
			_dresse = age > 1 or essai.situation != "debut"
	if _fond:
		process_mode = Node.PROCESS_MODE_DISABLED   # rien ne tourne tant que tout n'est pas créé
	else:
		Charte.prendre(age)
		Musique.jouer_age(get_tree().root, age)
	get_tree().root.size_changed.connect(_fenetre_changee)
	_loading = Attente.new()
	_loading.muette = _fond
	add_child(_loading)
	_loading.step("Préparation…", 0.02)
	await get_tree().process_frame
	await get_tree().process_frame
	N = int(_repris.get("taille", demande.get("taille", 64)))
	if not N in MAP_SIZES:
		N = 64
	if _ville_de_planete():
		_map_type = MAP_PLANETE
		# Décor semé depuis l'adresse du carré, comme en ville : même carré, même graine.
		_map_seed = absi(hash([_planete.graine, _planete.niveau, _planete.face, _planete.x, _planete.y])) % 100000
	else:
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
	_slice_us = Time.get_ticks_usec()
	_ensure_singletons()
	_build_environment()
	await _souffler()
	_build_materials()
	await _souffler()
	_build_ground()
	await _souffler()
	_relief = preload("res://bench/relief.gd").new()
	_relief.name = "Relief"
	_relief.game = self
	add_child(_relief)
	_alloc_grids()
	_cam = Camera3D.new()   # avant le terrain : il règle ses niveaux de détail sur elle
	_cam.fov = CHAMP
	_cam.near = 0.4
	_cam.far = 8000.0
	add_child(_cam)
	_cam.look_at_from_position(Vector3(0.0, 120.0, 90.0), Vector3.ZERO)
	_cam.make_current()
	await _generate_terrain()
	if not is_inside_tree():
		return
	_loading.step("Installation %s…" % ["", "du camp", "du village", "de la cité", "de la ville"][mini(age, 4)], 0.96)
	await _peupler()
	if not is_inside_tree():
		return
	if essai != null and _repris.is_empty():
		_loading.step("La ville de test se bâtit…", 0.97)
		await _souffler()
		essai.monter()
	elif essai != null:
		essai.comparer()
	_setup_render()
	await _souffler()
	_probe.visible = false
	_fx = Icones.new()
	add_child(_fx)
	_fx.setup(self)
	_fx.reduce = not bool(Preferences.lire(cfg, "animations", true))
	await _souffler()
	dessin = Dessin.new()
	add_child(dessin)
	await dessin.preparer(self)
	if terrain_grass and not _sol_nu:
		for bande in await Fils.tous(self, Fils.bandes(int(monde.cote / Dessin.PRE), _calcul_prairie)):
			dessin.semer(bande)
			await _souffler()
		dessin.tout_tondre()
	combat.force = Age1.PILLARDS[_difficulte()]
	gens.sur = _evenement
	village.sur = _evenement
	combat.sur = _evenement
	await _souffler()
	var ecran := Charte.age   # derrière la planète, ses couleurs reviennent aussitôt
	Charte.prendre(age)
	_monter_interface()
	Charte.prendre(ecran)
	await _souffler()
	_diag = Mesures.new()
	add_child(_diag)
	_ui = Options.new()
	_ui.camp = self
	_diag.setup(self)
	regler()
	if _repris.is_empty():
		_voir_l_arrivee()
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
	if _ville_de_planete() and not _repris.is_empty():
		_entete = _entete_actuel()
	process_mode = Node.PROCESS_MODE_INHERIT
	await attendre_vue()   # derrière la planète : jusqu'à ce que le joueur arrive au-dessus
	if not is_inside_tree():
		return
	Charte.prendre(village.age)
	if essai != null:
		hud.dire("Environnement de test : %s, %s. F9 montre ou cache le panneau." % ["Âge " + Charte.ROMAINS[village.age], Essai.nom_de(essai.situation).to_lower()])
	elif _repris.is_empty():
		hud.accueillir()
	if perdu:
		hud.dire("Ce camp n'a pas pu être relu : un nouveau commence. L'ancien fichier est gardé à côté.")
	elif _fort_ancien() and combat.repaire.debout():
		hud.evenement("repaire_refait", {})   # pendant qu'on n'y était pas
	if _repris.is_empty() and (_ville_de_planete() or _auto()):   # la planète montre ce qui y est fondé
		enregistrer()
	_arrivee()


## Le premier matin : l'image montre ceux qui arrivent et l'endroit où ils vont.
func _voir_l_arrivee() -> void:
	var c := monde.site
	if not village.monte():
		c = Vector2.ZERO
		for p in gens.gens:
			c += p.pos / gens.gens.size()
		c = c.lerp(monde.site, 0.5)
		dist_but = 52.0
		dist = dist_but
	centrer(c + Vector2(0.0, 4.0), true)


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
	if essai != null:                  # par-dessus, et le même d'un âge à l'autre
		if panneau_essai == null:
			panneau_essai = EssaiPanneau.new(self)
			_ui_layer.add_child(panneau_essai)
		_ui_layer.move_child(panneau_essai, -1)
		panneau_essai.habiller()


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
	var c := Monde.choisir_site(_rtype, _rsize, MARGIN_CELLS, N, T_WATER, T_LAND, _ville_de_planete())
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
				if hasard.randf() > 0.55 + gras:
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
		for e in _repris.village.batiments:
			if int(e.n) == 0:   # la grande tente est là où on l'a posée
				monde.site = Vector2(e.pos[0], e.pos[1])
				monde.barrer_camp()
		village.lire(_repris.village)
		combat.repaire.lire((_repris.get("combat", {}) as Dictionary).get("repaire", {}))
	else:
		village.creer(_dresse or not _repris.is_empty(), Age1.VIVRES[_difficulte()])   # les parties d'avant la version 2 ont leur tente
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
		village.commerce.lire((_repris.get("village", {}) as Dictionary).get("commerce", {}))
		gens.lire({"gens": _numeroter(_repris.gens, []), "stock": _repris.stock})
		if _fort_ancien():
			combat.repaire.fortifier()
	if _repris.has("fertiles"):
		for f in _repris.fertiles:
			monde.fertiles.append({"pos": Vector2(f[0], f[1]), "r": float(f[2])})
	else:   # nouveau camp, ou camp d'avant les évolutions
		if not _repris.is_empty():
			monde.peupler_chevres()
		monde.semer_fertiles()


## Partie reprise d'avant l'armée de l'Âge IV, ou d'avant celle de l'Âge V : les pillards ont rebâti entre-temps.
func _fort_ancien() -> bool:
	var v := int(_repris.get("version", 0))
	return not _repris.is_empty() and (village.age >= 4 and v < 14 or village.age >= 5 and v < 18 or village.age >= 6 and v < 23)


## 0 facile, 1 normale, 2 difficile : celle de la partie ouverte à l'écran d'accueil ; normale hors planète.
func _difficulte() -> int:
	return clampi(int(Parties.courante.get("difficulte", 1)), 0, 2) if _ville_de_planete() else 1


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
	if essai != null:
		t = 0.0 if arrete() else essai.courir(t)
	else:
		_time += t
		avancer(t)
	if not _vue_tenue:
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
	return pause or passage != null or not _depart.is_empty() or (hud.fenetre_ouverte() and not gestion.ouverte())   # Gestion a ses propres boutons de temps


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
	_zoomer(pow(0.87, crans))
	if ancre == Vector2.INF or dist_but > LOIN:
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


## Hors planète, la vue s'arrête à LOIN. Sur une planète, le même geste mène à elle, comme dans une ville
## (game_scene.gd, _zoomer) : elle s'ouvre en silence dès que la caméra est assez haut, puis prend la suite.
func _zoomer(f: float) -> void:
	if _fond or not _ville_de_planete():
		dist_but = clampf(dist_but * f, PRES, LOIN)
		return
	var haut := haut_relais()
	var but := dist_but * f
	if remontee != null and remontee.en_fondu():
		dist_but = clampf(but, PRES, haut * ELAN_FONDU)
	elif f <= 1.0 or but < haut * ANTICIPE or is_instance_valid(descente):
		dist_but = clampf(but, PRES, maxf(haut, dist_but))
	else:
		if remontee == null:
			remontee = Remontee.ouvrir(self, _demande_planete(), false)
		else:
			remontee.annule = false
		if but <= haut or remontee.passer():
			dist_but = but
		else:
			dist_but = clampf(dist_but * sqrt(f), minf(but, haut), maxf(haut * PLAFOND_ATTENTE, dist_but))
			if Time.get_ticks_msec() - _prevenu_ms > 6000:
				_prevenu_ms = Time.get_ticks_msec()
				hud.dire("La planète arrive : continuez à dézoomer.")
	_goal_dist = dist_but


## De près la vue est rasante, de loin elle plonge. Au-delà de LOIN, sur une planète, elle rejoint
## peu à peu celle d'une ville, la même que celle de la planète à la hauteur du passage (raccord.gd).
func inclinaison(d: float) -> float:
	var e := deg_to_rad(lerpf(33.0, 57.0, smoothstep(0.0, 1.0, inverse_lerp(log(PRES), log(LOIN), log(d)))))
	return lerpf(e, Raccord.inclinaison(d, _pgen.rayon), _part_haute(d)) if d > LOIN and _pgen else e


## 0 : la vue du camp ; 1 : celle d'une ville de planète.
static func _part_haute(d: float) -> float:
	return smoothstep(log(LOIN), log(VUE_VILLE), log(d))


func _camera(dt: float) -> void:
	var k := 1.0 - exp(-13.0 * dt) if dt > 0.0 else 1.0
	vise = vise.lerp(vise_but, k)
	dist = lerpf(dist, dist_but, k)
	lacet = lerp_angle(lacet, lacet_but, k)
	var sol := maxf(hauteur(vise), 0.0)
	_cam_sol = lerpf(_cam_sol, sol, k) if dist > LOIN else sol
	_poser_la_vue()


func _poser_la_vue() -> void:
	_cam.fov = CHAMP if dist <= LOIN else lerpf(CHAMP, Raccord.champ(dist), _part_haute(dist))
	_cam.global_transform = _place_camera(vise, dist, lacet, _cam_sol)
	# Ce que la planète lit pour prendre la suite (planete.gd, remontee.gd), et la brume selon la hauteur.
	_target = Vector3(vise.x, 0.0, vise.y)
	_dist_cam = dist
	_goal_dist = dist_but
	_yaw = lacet


func _place_camera(but: Vector2, d: float, tour: float, sol := INF) -> Transform3D:
	var e := inclinaison(d)
	var c := Vector3(but.x, maxf(hauteur(but), 0.0) if sol == INF else sol, but.y)
	var p := c + Vector3(sin(tour) * cos(e), sin(e), cos(tour) * cos(e)) * d
	p.y = maxf(p.y, _ground_h(p.x, p.z) + 3.0)
	return Transform3D(Basis.IDENTITY, p).looking_at(c + Vector3.UP * 0.8 * (1.0 - _part_haute(d)), Vector3.UP)


## Du sol, ou du pont qui passe là.
func hauteur(p: Vector2) -> float:
	return maxf(_ground_h(p.x, p.y), village.routes.hauteur_pont(p)) if not village.routes.ponts.is_empty() else _ground_h(p.x, p.y)


## Point du sol sous ce point de l'écran, ou Vector2.INF.
func sol_vise(ecran: Vector2) -> Vector2:
	var de := _cam.project_ray_origin(ecran)
	var dir := _cam.project_ray_normal(ecran)
	if dir.y > -0.01:
		return Vector2.INF
	var t := maxf(0.0, (60.0 - de.y) / dir.y)   # rien ne dépasse 60 m sur la carte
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
	if not is_inside_tree():
		return   # gardé en mémoire : la planète s'en charge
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
	if _ville_de_planete():
		d.merge({"planete": _planete, "nom": nom, "taille": N})
	d.merge({"graine": _map_seed, "temps": _time, "jour": jour(), "ressources": res, "animaux": betes,
		"village": village.ecrire(), "combat": combat.ecrire(), "fertiles": monde.fertiles.map(func(f): return [snappedf(f.pos.x, 0.01), snappedf(f.pos.y, 0.01), f.r]),
		"vue": [vise_but.x, vise_but.y, dist_but], "groupes": commandes.groupes_a_ecrire(), "gestion": gestion.ch.garder()})
	if essai != null:
		d["essai"] = {"age": essai.age, "situation": essai.situation}
	return d


func enregistrer() -> bool:
	if not _ville_de_planete():
		if essai != null:
			DirAccess.make_dir_recursive_absolute(Essai.DOSSIER)
		return Fichier.ecrire(etat(), fichier())
	var pl := _planete
	DirAccess.make_dir_recursive_absolute(PlaneteRegistre.dossier(pl.graine, pl.niveau))
	if not Fichier.ecrire(etat(), fichier()):
		return false
	_entete = _entete_actuel()
	# Ce que la planète et l'écran d'accueil montrent de lui.
	var ok := PlaneteRegistre.noter_ville(pl.graine, pl.niveau, pl.face, pl.x, pl.y, {"camp": true, "nom": nom, "age": village.age,
		"jour": jour(), "pop": gens.nombre() if village.monte() else gens.gens.size(), "taille": N, "saved_unix": int(Time.get_unix_time_from_system())}, {}, {},
		{"systeme": pl.systeme, "genre": pl.genre})
	if ok:
		Parties.noter({"type": "ville", "graine": pl.graine, "niveau": pl.niveau, "face": pl.face, "x": pl.x, "y": pl.y})
	return ok


## Le fichier de ce camp : dans le dossier de sa planète, ou celui du camp hors planète.
func fichier() -> String:
	if essai != null:
		return Essai.fichier
	return Fichier.chemin if _planete.is_empty() else PlaneteRegistre.chemin_ville(_planete.graine, _planete.niveau, _planete.face, _planete.x, _planete.y)


# --- Entre le camp et la planète --------------------------------------------------------------
# Les mêmes portes qu'une ville (game_scene.gd) : descente.gd et remontee.gd passent par elles. Le joueur
# zoome, la caméra ne part jamais seule. Le temps du camp s'arrête quand on le quitte.

const RESTER := "Rester ici"
const ANTICIPE := 0.7            # part de la hauteur du passage où la planète commence à s'ouvrir [PI]
const PLAFOND_ATTENTE := 1.6     # × cette hauteur : jusqu'où monter tant qu'elle s'ouvre [PI]
const ELAN_FONDU := 8.0          # × cette hauteur : zoom demandé pendant le passage, elle le finit
const VUE_VILLE := 720.0         # m : à partir d'ici, la caméra est celle d'une ville

var vue_de_haut := {}            # le camp réduit à deux images, pour le raccord avec la planète
var planete_gardee: Node3D       # elle reste en mémoire pendant la visite
var remontee: Node               # planète en train de s'ouvrir, ou prête, derrière le camp ; ou null
var descente: Node               # planète en train de s'effacer (arrivée), libérée ensuite
var _depart := {}                # non vide : on quitte le camp
var _vue_tenue := false          # la caméra attend, au même endroit que celle de la planète
var _cam_sol := 0.0              # hauteur du sol au point regardé
var _prevenu_ms := -100000
var _entete := PackedByteArray() # début du fichier que l'état en mémoire prolonge


func _ville_de_planete() -> bool:
	return not _planete.is_empty()


func haut_relais() -> float:
	return Raccord.relais(N)


func ailleurs() -> bool:
	return passage != null


func _set_minimized(_on: bool) -> void:
	pass


## Tout est prêt derrière la planète : attend que la caméra arrive. Rien n'est encore écrit, on peut renoncer.
func attendre_vue() -> void:
	if not _fond:
		return
	_ui_layer.visible = false
	vue_de_haut = await Raccord.carte(self)
	_update_day_night()   # la planète prend cette lumière
	process_mode = Node.PROCESS_MODE_DISABLED
	_feu = FeuVert.new()
	prete.emit()
	await _feu.donne
	process_mode = Node.PROCESS_MODE_INHERIT


func donner_feu() -> void:
	_feu.donne.emit()


## Le camp entre à l'écran, avec ses couleurs et sa musique.
func _arrivee() -> void:
	if _loading:
		_loading.finish()
		_loading = null
	if not _fond:
		return
	_fond = false
	_ui_layer.visible = true
	Charte.prendre(village.age)
	Musique.jouer_age(get_tree().root, village.age)
	montrable.emit()


func tenir_vue(recul: float, cap: float, pos := Vector2.ZERO, sol := 0.0) -> void:
	vise = pos
	vise_but = pos
	dist = recul
	dist_but = recul
	lacet = cap
	lacet_but = cap
	_cam_sol = sol
	_vue_tenue = true
	_poser_la_vue()


func lacher_vue(elan := 1.0) -> void:
	_vue_tenue = false
	vise_but = _dans_la_carte(vise_but)
	if elan != 1.0:
		dist_but = clampf(dist_but * elan, PRES, haut_relais())
	_goal_dist = dist_but


## Le camp est enregistré, le temps s'arrête, l'interface s'efface. Faux : on reste.
func partir() -> bool:
	if not _depart.is_empty():
		return true
	if not enregistrer():
		hud.dire("L'enregistrement n'a pas pu se faire : retour à la planète annulé.")
		return false
	_depart = {"depuis": Time.get_ticks_msec()}
	_ui_layer.visible = false
	return true


func rester() -> void:
	_depart = {}
	_ui_layer.visible = true


func reduire_vue() -> void:
	_en_tranches = true
	var v: Dictionary = await Raccord.carte(self)
	vue_de_haut = v
	_en_tranches = false


## Pause → « Retour à la planète » : enregistre, puis un fondu une fois qu'elle est ouverte.
func retour_planete() -> void:
	if not _ville_de_planete() or not _depart.is_empty() or not partir():
		return
	if remontee != null:
		remontee.en_direct()
	else:
		remontee = Remontee.ouvrir(self, _demande_planete(), true)


## Arbres, routes et bâtiments vus de haut (raccord.gd) : [colonne, rangée, couleur, part de la case].
func marques_de_haut() -> Array:
	var cases := {}   # case → [arbres, mailles de route]
	var demi := (N - 1) * 0.5
	var compter := func(p: Vector2, quoi: int) -> void:
		var c := Vector2i(roundi(p.x / CELL + demi), roundi(p.y / CELL + demi))
		var n: Array = cases.get_or_add(c, [0, 0])
		n[quoi] += 1
	for g in monde.gisements.values():
		if g.genre == "arbre":
			compter.call(g.pos, 0)
	for m in village.routes.mailles:
		compter.call(monde.centre(m), 1)
	var l := []
	for c: Vector2i in cases:
		if cases[c][0] > 0:
			l.append([c.x, c.y, Raccord.ARBRES, minf(cases[c][0] * 0.2, 0.75)])
		if cases[c][1] > 0:
			l.append([c.x, c.y, Color(0.42, 0.34, 0.24), minf(cases[c][1] / 18.0, 0.7)])
	for b in village.batiments.values():
		l.append([roundi(b.pos.x / CELL + demi), roundi(b.pos.y / CELL + demi), Color(0.44, 0.36, 0.26), 0.6])
	return l


func _demande_planete() -> Dictionary:
	var d := _planete.duplicate()
	d["action"] = "planete"
	return d


func _entete_actuel() -> PackedByteArray:
	return PlaneteRegistre.entete_ville(_planete.graine, _planete.niveau, _planete.face, _planete.x, _planete.y)


## Quitté, le camp peut rester en mémoire hors de la scène : la planète en est responsable.
func gardable() -> bool:
	return _booted and _pgen != null and not _entete.is_empty()


func meme_ville(dem: Dictionary, terraformee: bool) -> bool:
	return ["graine", "niveau", "face", "x", "y"].all(func(k): return int(_planete.get(k, -1)) == int(dem.get(k, -2))) \
		and gardable() and terraformee == _terraformee and _entete == _entete_actuel()


## Gardé en mémoire, de retour derrière la planète : prêt à être montré.
func reprendre() -> void:
	_fond = true
	_depart = {}
	remontee = null
	_slice_us = Time.get_ticks_usec()
	process_mode = Node.PROCESS_MODE_INHERIT
	set_process(true)
	cfg = Preferences.charger()   # changés depuis la planète, peut-être
	regler()
	await attendre_vue()
	if is_inside_tree():
		_arrivee()


# --- Départ ------------------------------------------------------------------------------------

func quitter_vers_accueil() -> void:
	if _parti:
		return
	_parti = true
	if _auto():
		enregistrer()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(ACCUEIL)


func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_WM_CLOSE_REQUEST and _booted and not _fond and not _parti and _auto():
		enregistrer()
	elif quoi == NOTIFICATION_PREDELETE:
		if essai != null:
			Essai.ne_plus_ecouter()
		Fils.finir(self)   # calculs encore en cours
		if is_instance_valid(planete_gardee):
			planete_gardee.free()
