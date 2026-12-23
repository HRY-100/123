extends "res://bench/city_life.gd"
## Scène de jeu : démarrage, boucle, caméra, gestes, outils, annuler, sauvegardes, interface.
## (Partie de la scène de jeu ; voir city_data.gd.)


func _ready() -> void:
	var boot_us := Time.get_ticks_usec()
	_clean_save_orphans()   # .tmp laissés par un arrêt pendant une sauvegarde (I-01-08)
	_ledger.setup(self)   # grand livre (I-01-06) : avant toute écriture de la caisse
	_loading = LoadingScript.new()
	add_child(_loading)
	_fond = bool(PlaneteLien.demande.get("fond", false))
	if _fond:
		_loading.commencer_en_fond()
		process_mode = Node.PROCESS_MODE_DISABLED   # rien ne tourne tant que tout n'est pas créé
	else:
		_loading.start("Préparation de la ville…")
	await get_tree().process_frame
	await get_tree().process_frame
	lod0_end = 220.0
	use_real_textures = true
	day_cycle_s = DAY_LENGTH
	_loading.step("Matériaux, ciel et modèles 3D…", 0.04)
	await get_tree().process_frame
	await _monter()
	_loading.step("Mise en route du trafic…", 0.1)
	await get_tree().process_frame

	_sim = CitySimScript.new()
	_sim.name = "Trafic"
	_sim.use_road_mask = true
	_sim.road_mask = _road
	_sim.grid_lines = N
	_sim.block_size = CELL
	_sim.cell_size = 4.0
	_sim.lane_offset = 3.0
	_sim.vehicle_share = 1.0
	_sim.agents = 0
	_sim.chunk_m = 96.0
	_sim.vehicle_kinds = true
	_sim.trip_mode = true      # phase 3a : voitures des vrais trajets des habitants
	add_child(_sim)

	_fx = FxScript.new()
	add_child(_fx)
	_fx.setup(self)
	await _souffler()
	_setup_input_map()   # raccourcis clavier (PC)
	_build_ui()
	await _souffler()
	_set_speed(1.0)
	_set_tool(Tool.CAMERA)
	await _souffler()
	_setup_render()
	await _souffler()
	_weather = WeatherScript.new()
	add_child(_weather)
	_weather.setup(self)
	await _souffler()
	_peds = PedsScript.new()
	add_child(_peds)
	_peds.setup(self)
	await _souffler()
	_fleet = FleetScript.new()
	add_child(_fleet)
	_fleet.setup(self)
	await _souffler()
	_dispatch = DispatchScript.new()
	_dispatch.name = "Secours"
	add_child(_dispatch)
	_dispatch.setup(self)
	await _souffler()
	_routes = RoutesScript.new()
	_routes.setup(self)
	_routes.rebuild()
	await _souffler()
	_ev = EventsScript.new()
	_ev.setup(self)
	await _souffler()
	_economy = EconomyScript.new()
	_economy.setup(self)
	_institutions = InstitutionsScript.new()
	_institutions.setup(self)
	_aids = AidScript.new()
	_aids.setup(self)
	_social = SocialScript.new()
	_social.setup(self)
	_satisf = SatisfactionScript.new()
	_satisf.setup(self)
	_logistics = LogisticsScript.new()
	_logistics.setup(self)
	_climate = ClimateScript.new()
	_climate.setup(self)
	await _souffler()
	_environ = EnvironmentScript.new()
	_environ.setup(self)
	_policies = PoliciesScript.new()   # I-08-02
	_policies.setup(self)
	_gov = GovernanceScript.new()   # I-08-03
	_gov.setup(self)
	_gov.reset()
	_politics = PoliticsScript.new()   # I-08-04
	_politics.setup(self)
	_mobility = MobilityScript.new()
	_mobility.setup(self)
	await _souffler()
	_citizens = CitizensScript.new()
	add_child(_citizens)
	_citizens.setup(self)
	_demography = DemographyScript.new()
	_demography.setup(self)
	await _souffler()
	_flan = FlanerieScript.new()
	add_child(_flan)
	_flan.setup(self)
	await _souffler()
	_ui = GameUIScript.new()
	add_child(_ui)
	_ui.setup(self)
	await _souffler()
	_diag = DiagScript.new()
	add_child(_diag)
	_diag.setup(self)
	await _souffler()
	_missions = MissionsScript.new()
	add_child(_missions)
	_missions.setup(self)
	await _souffler()
	_gestion = GestionScript.new()
	add_child(_gestion)
	_gestion.setup(self)
	await _souffler()
	_clock = SimClockScript.new()   # ordre quotidien fixe (I-01-02)
	_clock.setup(self)
	_subscribe_day_steps(_clock)
	_ui._apply_settings()   # réglages enregistrés (dont qualité automatique, mesures)
	process_mode = Node.PROCESS_MODE_INHERIT
	await _souffler()

	# Arrivée depuis la planète : fonder une ville (étape 4) ou entrer dans une ville (étape 5).
	# Un seul chargement : ni carte de départ, ni passage par le menu d'accueil.
	var dem: Dictionary = PlaneteLien.demande
	PlaneteLien.demande = {}
	if not _planete_valide(dem).is_empty():
		await _depuis_planete(dem)
		if _fond:
			_fond = false
			_loading.finir_en_fond()
			montrable.emit()
		print("Ville de la planète prête en %.1f s" % ((Time.get_ticks_usec() - boot_us) / 1000000.0))
		return
	await _carte_de_depart()
	var boot_s := (Time.get_ticks_usec() - boot_us) / 1000000.0
	print("Démarrage complet en %.1f s (objectif < 15 s)" % boot_s)
	_show_toast("Ville prête en %.1f s" % boot_s)


## Mêmes étapes que bench_scene._ready(), avec des pauses pendant une préparation en fond.
func _monter() -> void:
	_slice_us = Time.get_ticks_usec()
	_rng.seed = random_seed
	_ensure_singletons()
	_build_environment()
	await _souffler()
	_build_materials()
	await _souffler()
	_build_ground()
	await _souffler()
	await _build_city()
	await _souffler()
	_add_benchmark(_build_camera_path())
	_update_day_night()


## _compute_effects(), avec une pause entre les étapes pendant une préparation en fond.
func _effets_en_tranches() -> void:
	for k in FX_STAGES:
		await _souffler()
		_effects_stage(k)


## Attend que la caméra arrive. Rien n'a encore été écrit sur le disque : on peut renoncer.
func attendre_vue() -> void:
	if not _fond:
		return
	_set_speed(0.0)
	while not _dirty.is_empty():   # bâtiments construits un peu à chaque image
		await get_tree().process_frame
	if _pgen:
		vue_de_haut = await Raccord.carte(self)
	_update_day_night()   # la planète prend cette lumière
	prete.emit()
	await feu_vert


# --- Arrivée depuis la planète (planete/raccord.gd) ----------------------------------------
var vue_de_haut := {}       # la ville réduite à deux images, pour le raccord avec la planète
var _vue_tenue := false     # la caméra attend, au même endroit que celle de la planète
var _arrivee := 0.0         # s : fin de l'arrivée, la caméra rejoint sa place en douceur
const T_ARRIVEE := 3.0      # s


## Place la caméra au-dessus du centre, exactement comme celle de la planète.
func tenir_vue(recul: float, cap: float) -> void:
	if _planete_neuve:
		_goal_yaw = cap   # ville nouvelle : pas de demi-tour à l'arrivée
	_target = Vector3.ZERO
	_dist_cam = recul
	_yaw = cap
	_cam_sol = maxf(_ground_h(0.0, 0.0), 0.0)
	_cam_min = 0.0
	_vue_tenue = true
	_update_camera(0.0)


# --- Départ vers la planète (planete/remontee.gd) ------------------------------------------
var remontee: Node          # remontée en cours, ou null
var _depart := {}           # vue et vitesse à rendre si le joueur reste en ville
var _t_depart := 0.0


## La caméra monte au-dessus du centre de la carte, le temps s'arrête, l'interface s'efface.
func quitter_vue(recul: float) -> void:
	_depart = {"but": _goal_target, "recul": _goal_dist, "cap": _goal_yaw, "vitesse": _sim_speed}
	_t_depart = 0.0
	_cancel_drag()
	_touches.clear()
	_ui_layer.visible = false
	_set_speed(0.0)
	_goal_target = Vector3.ZERO
	_goal_dist = recul


## Le joueur reste : tout reprend où c'était.
func reprendre_vue() -> void:
	_goal_target = _depart.but
	_goal_dist = _depart.recul
	_goal_yaw = _depart.cap
	_set_speed(_depart.vitesse)
	_depart = {}
	_arrivee = T_ARRIVEE
	_ui_layer.visible = true


## La ville telle qu'elle est maintenant, vue de haut, calculée par tranches.
func reduire_vue() -> void:
	if _pgen == null:
		vue_de_haut = {}
		return
	_en_tranches = true
	vue_de_haut = await Raccord.carte(self)
	_en_tranches = false


# --- Zoom arrière jusqu'à la planète -------------------------------------------------------
const POUSSEE := 0.6        # zoom arrière demandé au-delà de la limite, en logarithme [PI] : environ 5 crans
var _pousse := 0.0
var _pousse_ms := 0


## Tous les zooms de la ville passent ici. Dans une ville de planète, insister au plus haut
## fait remonter vers la planète.
func _zoomer(f: float) -> void:
	var but := _goal_dist * f
	_goal_dist = clampf(but, DIST_MIN, _dist_max())
	if f <= 1.0:
		_pousse = 0.0
		return
	if but <= _dist_max() or _map_type != MAP_PLANETE or _planete.is_empty() or remontee != null or _fond:
		return
	var t := Time.get_ticks_msec()
	if t - _pousse_ms > 1200:
		_pousse = 0.0
	if _pousse == 0.0:
		_show_toast("Continuez à dézoomer pour remonter vers la planète")
	_pousse_ms = t
	_pousse += log(but / _dist_max())
	if _pousse >= POUSSEE:
		_pousse = 0.0
		retour_planete()


func lacher_vue() -> void:
	_vue_tenue = false
	_arrivee = T_ARRIVEE


## Carte montrée derrière le menu d'accueil, puis ouverture du menu.
func _carte_de_depart() -> void:
	await _generate_terrain()
	_loading.step("Tracé de la première avenue…", 0.98)
	await get_tree().process_frame
	_start_roads()
	_booted = true
	_ui.open_menu()
	_loading.finish()


## Demande venue de la planète. « fonder » : nouvelle partie sur le carré, aussitôt enregistrée
## sur la planète. « entrer » : chargement de la ville du carré, puis rattrapage d'absence.
var _planete_neuve := false   # ville fondée à l'instant


func _depuis_planete(dem: Dictionary) -> void:
	var pl := _planete_valide(dem)
	_ui_layer.visible = false   # l'interface apparaît une fois la ville prête
	if str(dem.get("action", "fonder")) == "entrer":
		_ville_adr = pl
		await _ui.entrer_ville_planete()
		return
	_planete = pl
	_planete_neuve = true
	await _ui.fonder_sur_planete(str(dem.get("nom", "Ma ville")), int(dem.get("taille", 128)))
	planete_sauver()


# --- Villes de la planète (étape 5) --------------------------------------------------------

const SLOT_PLANETE := 103   # emplacement interne : fichier de la ville dans le dossier de sa planète
var _ville_adr := {}        # adresse de la ville que vise SLOT_PLANETE


## Enregistre la ville en cours dans le dossier de sa planète et met à jour son résumé
## (ce que la planète montre d'elle). Renvoie true si c'est fait.
func planete_sauver() -> bool:
	if _map_type != MAP_PLANETE or _planete.is_empty():
		return false
	_ville_adr = _planete
	var pl := _planete
	DirAccess.make_dir_recursive_absolute(PlaneteRegistre.dossier(int(pl.graine), int(pl.niveau)))
	if not _save(SLOT_PLANETE):
		return false
	# Étape 6 : le résumé dit aussi ce que la ville offre aux villes reliées ; ce qu'elle leur
	# doit et les ménages partis chez elles leur sont versés dans la même écriture.
	var ok := PlaneteRegistre.noter_ville(int(pl.graine), int(pl.niveau), int(pl.face), int(pl.x), int(pl.y), {
		"nom": _city_name, "pop": int(_pop), "argent": int(_money), "date_jeu": _date_text(), "jour": _day_index(),
		"taille": N, "saved_unix": int(Time.get_unix_time_from_system()), "echanges": pl_resume_echanges(),
		"commerce_villes": int(round(_trade_villes))}, _pl_credits, _pl_migr,
		{"systeme": pl.get("systeme", [int(pl.graine), int(pl.niveau)]), "genre": str(pl.get("genre", ""))})
	if ok:
		_pl_credits = {}
		_pl_migr = {}
	return ok


## Étape 6 : à l'ouverture d'une ville de planète, ce qui l'attendait (crédits des villes qui
## lui ont acheté, coûts des routes construites depuis la planète, ménages venus des villes
## reliées). Renvoie le texte du bandeau, ou "".
func planete_appliquer_attente() -> String:
	if _map_type != MAP_PLANETE or _planete.is_empty():
		return ""
	var pl := _planete
	var at := PlaneteRegistre.prendre_attente(int(pl.graine), int(pl.niveau), int(pl.face), int(pl.x), int(pl.y), _fond)
	var morceaux: Array = []
	if float(at.argent) != 0.0:
		_ledger.post("commerce_villes", float(at.argent))
		morceaux.append("ventes aux villes reliées %+d €" % int(round(float(at.argent))))
	if float(at.routes) > 0.0:
		_ledger.post("travaux", -float(at.routes))
		morceaux.append("routes construites −%d €" % int(round(float(at.routes))))
	if float(at.terra) > 0.0:
		_ledger.post("travaux", -float(at.terra))
		morceaux.append("terraformation −%d €" % int(round(float(at.terra))))
	var nm := mini(int(at.menages), PlaneteEchanges.ARRIVEES_MAX)
	if nm > 0 and _citizens:
		var venus := 0
		for _i in nm:
			if _citizens._add_household("ville_reliee") > 0:
				venus += 1
		_compute_stats()
		morceaux.append("%d ménage%s venu%s des villes reliées (%d attendu%s)" % [venus, "s" if venus > 1 else "", "s" if venus > 1 else "", int(at.menages), "s" if int(at.menages) > 1 else ""])
	if morceaux.is_empty():
		return ""
	var txt := "Depuis votre départ : " + ", ".join(morceaux)
	_log_event(txt, "info")
	return txt


## Entrée confirmée : ce que planete_appliquer_attente() a versé en fond quitte la fiche.
func planete_solder_attente() -> void:
	var pl := _planete
	if not pl.is_empty():
		PlaneteRegistre.prendre_attente(int(pl.graine), int(pl.niveau), int(pl.face), int(pl.x), int(pl.y))


## Pause → « Retour à la planète » : enregistre la ville puis ouvre la planète sur son carré.
## Si l'enregistrement échoue, on reste dans la ville (rien n'est perdu).
func retour_planete() -> void:
	if remontee != null and not remontee.annule:
		return
	if not planete_sauver():
		_show_toast("La ville n'a pas pu être enregistrée : retour à la planète annulé")
		return
	var pl := _planete
	var dem := {"action": "planete", "graine": pl.graine, "niveau": pl.niveau, "face": pl.face, "x": pl.x, "y": pl.y,
		"genre": str(pl.get("genre", "")), "systeme": pl.get("systeme", [pl.graine, pl.niveau])}
	if remontee != null:
		remontee.reprendre()
	else:
		remontee = Remontee.remonter(self, dem)


## Taille de carte (côté en cases, une valeur de MAP_SIZES). Réalloue les grilles de la ville
## et de l'environnement ; la ville en cours doit être effacée ou rechargée juste après.
## Renvoie vrai si la taille a changé (terrain à régénérer).
func _set_map_size(n: int) -> bool:
	if not n in MAP_SIZES:
		push_warning("Taille de carte %d inconnue : 64 gardé" % n)
		n = 64
	if n == N:
		return false
	N = n
	_alloc_grids()
	_candidates.clear()   # cases constructibles de l'ancienne carte
	if _environ:
		_environ._alloc()
	if _peds:
		_peds.clear_map()
	if _sim:
		_sim._pending_grid = N   # appliqué avec le prochain réseau (fil de calcul à l'arrêt)
	return true


## Nouvelle partie sur une carte donnée (menu principal) ; « size » : côté de la carte en cases.
func _new_game(map_type: int, city_name: String = "Ma ville", money: float = 50000.0, size: int = 64) -> void:
	_set_map_size(size)
	_map_type = map_type
	_map_seed = randi() % 100000
	if map_type == MAP_PLANETE and not _planete.is_empty():
		# Décor et simulation semés depuis l'adresse du carré : même carré, même graine.
		_map_seed = absi(hash([_planete.graine, _planete.niveau, _planete.face, _planete.x, _planete.y])) % 100000
	elif map_type != MAP_PLANETE:
		_planete = {}
	_registry.set_game_seed(_map_seed)   # générateurs de la simulation semés depuis la graine de la partie (I-01-07)
	_clear_city()
	_pl_charger()   # planète, étape 6 : villes reliées (aucune hors planète)
	_ledger.open(money)   # grand livre (I-01-06)
	_city_name = city_name if city_name.strip_edges() != "" else "Ma ville"
	_tax = [0, 9, 9, 9, 9, 9]
	_tax_vote = [0, 9, 9, 9, 9, 9]   # I-08-01
	_tax_fonc = 3
	_tax_fonc_vote = 3
	for k in _budget.keys():
		_budget[k] = 100
	_fleet.lines.clear()
	_loading.start("Nouvelle ville : %s" % _city_name)
	await get_tree().process_frame
	await _generate_terrain()
	_start_roads()
	_compute_effects()
	_fleet.rebuild()
	_goal_target = Vector3.ZERO
	_map_button.text = "Carte : " + _map_name()
	_booted = true   # venue de la planète : première carte de cette scène
	await _loading.finish()
	await attendre_vue()
	_auto_start()


## Adresse de carré lue dans une sauvegarde : complète et dans les bornes, sinon {}.
func _planete_valide(v) -> Dictionary:
	if typeof(v) != TYPE_DICTIONARY:
		return {}
	for k in ["graine", "niveau", "face", "x", "y"]:
		if not (v as Dictionary).has(k):
			return {}
	var niv := int(v.niveau)
	if niv < PlaneteGen.NIVEAU_MIN or niv > PlaneteGen.NIVEAU_MAX:
		return {}
	var n := 1 << niv
	if int(v.face) < 0 or int(v.face) > 5 or int(v.x) < 0 or int(v.x) >= n or int(v.y) < 0 or int(v.y) >= n:
		return {}
	var out := {"graine": int(v.graine), "niveau": niv, "face": int(v.face), "x": int(v.x), "y": int(v.y)}
	# Version du sol du système solaire ; absente (villes d'avant) : ancien sol, le terrain ne bouge pas.
	if PlaneteGen.SOLAIRES.has(out.graine):
		out["sol"] = clampi(int(v.get("sol", 1)), 1, PlaneteGen.VERSION)
	# Carte à l'endroit sur la planète ; absent (villes d'avant) : image miroir, gardée telle quelle.
	if bool(v.get("endroit", false)):
		out["endroit"] = true
	# Système planétaire : genre du corps et système (graine et niveau de la planète maison).
	# Absents des sauvegardes d'avant : la planète est alors la maison de son propre système.
	var ge := str(v.get("genre", ""))
	out["genre"] = ge if ge in PlaneteGen.GENRES and ge != "tellurique" else ""
	var sg = v.get("systeme", [])
	if typeof(sg) == TYPE_ARRAY and sg.size() == 2 and int(sg[1]) >= PlaneteGen.NIVEAU_MIN and int(sg[1]) <= PlaneteGen.NIVEAU_MAX:
		out["systeme"] = [int(sg[0]), int(sg[1])]
	else:
		out["systeme"] = [int(v.graine), niv]
	return out


func _clear_city() -> void:
	for id in _chunks.keys():
		_chunks[id].queue_free()
	_chunks.clear()
	_dirty.clear()
	_bld.clear()
	_lot.fill(-1)
	_road.fill(0)
	_zone.fill(0)
	_zdens.fill(0)
	_oneway.fill(0)
	_rbt.fill(0)
	_mood = 0.0
	_contracts.clear()
	_demand_bonus = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	_cranes.clear()
	if _crane_mm:
		_crane_mm.visible_instance_count = 0
	if _missions:
		_missions.reset()
	if _gestion:
		_gestion.reset()
	if _dispatch:
		_dispatch.reset()
	_q_relief.fill(0.0)
	_net_grace = NET_GRACE_DAYS
	_ledger.open(50000.0)
	_registry.reset()   # nouvelle partie : identifiants repartent de 1
	_milestone = 0
	_undo.clear()   # les actions d'une autre ville ne sont plus annulables
	_settle_demand = 0.0
	_month_index = 0
	_month_start = 0   # le 1er janvier est le jour 0
	_time = fposmod(0.08 - start_time_of_day, 1.0) * day_cycle_s   # 1er janvier, 8 h
	_last_day = -1
	_homeless = 0.0
	_land_m.fill(1.0)   # I-04-03 : facteur de tension neutre
	_street = 0
	_camps.clear()
	_misery.fill(0.0)
	if _camp_root:
		_camp_root.queue_free()
		_camp_root = null
	if _citizens:
		_citizens.reset()
	if _demography:
		_demography.reset()
	if _ev:
		_ev.reset()
	if _institutions:
		_institutions.reset()
	if _aids:
		_aids.reset()
	if _social:
		_social.reset()
	if _satisf:
		_satisf.reset()
	if _logistics:
		_logistics.reset()
	if _climate:
		_climate.reset()
	if _environ:
		_environ.reset()
	if _policies:
		_policies.reset()
	if _gov:
		_gov.reset()
	if _politics:
		_politics.reset()
	if _mobility:
		_mobility.reset()
	if _economy:
		_economy.reset()
	if _fleet:
		_fleet.reset_city()
	_loans.clear()
	_neg_months = 0
	_saved_unix = 0   # I-09-01 : pas de rattrapage pour une nouvelle partie
	_catchup_left = 0
	_events.clear()
	_refresh_locks()


func _build_camera_path() -> Path3D:
	return null


func _add_benchmark(_path: Path3D) -> void:
	_cam = Camera3D.new()
	_cam.name = "CameraJeu"
	_cam.fov = 60.0
	_cam.near = 0.1
	_cam.far = 8000.0
	add_child(_cam)
	_cam.current = true
	_update_camera(1.0)


# --- Boucle ----------------------------------------------------------------------

func _process(delta: float) -> void:
	if not _booted:
		return
	super._process(delta)
	var now := Time.get_ticks_usec()
	var dt := 0.016 if _last_frame_us == 0 else minf((now - _last_frame_us) / 1000000.0, 0.1)
	_last_frame_us = now
	_frame_dt = dt  # lue par citoyens, piétons, bus/camions et météo (traités après ce nœud)
	if _flan == null or not _flan.active:
		if _depart.is_empty():
			_pc_camera_keys(dt)
		_update_camera(dt)
		if _pc_look > 0:
			_pc_release_look()   # sortie de Flânerie pendant un regard
	_sun.directional_shadow_max_distance = 160.0 if (_flan and _flan.active) else clampf(_dist_cam * 2.2, 120.0, _shadow_cap)
	if _probe and _probe.visible and Vector2(_probe.position.x - _target.x, _probe.position.z - _target.z).length() > 120.0:
		_probe.position = Vector3(_target.x, 40.0, _target.z)
	if _sim:
		_sim.set_night(_night)

	var sim_dt := dt * _sim_speed
	_grow_acc += sim_dt
	var tries := 0
	while _grow_acc >= GROW_EVERY and tries < 8:
		_grow_acc -= GROW_EVERY
		_spawn_one()
		tries += 1
	if tries >= 8:
		_grow_acc = minf(_grow_acc, GROW_EVERY)

	var t0 := Time.get_ticks_usec()
	_advance_city(sim_dt)
	_stats_acc += dt
	if _stats_acc >= 0.5:
		_stats_acc = 0.0
		_compute_stats()
	_prof_add("ville", Time.get_ticks_usec() - t0)
	_crane_acc += dt
	if _crane_acc >= 0.5 and not minimized:   # grues : rien à voir fenêtre réduite (I-01-11)
		_crane_acc = 0.0
		_collect_cranes()
	if not minimized:
		_update_cranes()
	# Effets de la ville (couvertures, réseaux, foncier, trajets, moral, fenêtres) : une
	# étape par image, une fois par seconde — jamais tout d'un coup (évite les à-coups).
	_effects_acc += dt
	if _fx_step < 0 and _effects_acc >= 1.0:
		_effects_acc = 0.0
		_fx_step = 0
	if _fx_step >= 0:
		_effects_stage(_fx_step)
		_fx_step += 1
		if _fx_step >= FX_STAGES:
			_fx_step = -1
			_update_view()
	# Étapes du jour et fin de mois : horloge simulée, ordre fixe, au plus 6 ms par image.
	_clock.advance()
	_autosave_tick()      # fin de mois : sauvegarde automatique une fois la journée terminée (I-01-11)
	_poll_minimized(dt)   # fenêtre réduite (I-01-11)

	var t2 := Time.get_ticks_usec()
	var done := 0
	for id in _dirty.keys():
		_rebuild_chunk(id)
		_dirty.erase(id)
		done += 1
		if done >= 2:
			break
	_prof_add("reconstruction", Time.get_ticks_usec() - t2)

	_sync_traffic(false)
	var t3 := Time.get_ticks_usec()
	_update_ui(dt)
	_prof_add("interface", Time.get_ticks_usec() - t3)


# --- Caméra ----------------------------------------------------------------------

# Recul maximal de la caméra : proportionnel à la taille de la carte (900 m en 64, inchangé).
func _dist_max() -> float:
	return DIST_MAX * float(N) / 64.0


var _cam_sol := 0.0   # hauteur du sol au point visé
var _cam_min := 0.0   # hauteur du sol sous la caméra


func _update_camera(dt: float) -> void:
	var k := 1.0 - exp(-10.0 * dt)
	if _vue_tenue:
		k = 0.0
	elif _arrivee > 0.0:   # départ lent, puis la vivacité habituelle
		_arrivee = maxf(_arrivee - dt, 0.0)
		var a := 1.0 - _arrivee / T_ARRIVEE
		k = 1.0 - exp(-10.0 * a * a * dt)
	if not _depart.is_empty():   # départ vers la planète : montée douce
		_t_depart += dt
		k = 1.0 - exp(-2.6 * smoothstep(0.0, 1.0, _t_depart) * dt)
	_target = _target.lerp(_goal_target, k)
	_dist_cam = lerpf(_dist_cam, _goal_dist, k)
	_yaw = lerp_angle(_yaw, _goal_yaw, k)
	var t := clampf(inverse_lerp(log(DIST_MIN), log(DIST_MAX * 0.8), log(_dist_cam)), 0.0, 1.0)
	var e := deg_to_rad(lerpf(4.0, 68.0, smoothstep(0.0, 1.0, t)))
	var pos := _target + Vector3(sin(_yaw) * cos(e), sin(e), cos(_yaw) * cos(e)) * _dist_cam
	if _hv_n > 0:   # la caméra suit le relief, et ne passe pas dessous
		_cam_sol = lerpf(_cam_sol, maxf(_ground_h(_target.x, _target.z), 0.0), k)
		_cam_min = lerpf(_cam_min, maxf(_ground_h(pos.x, pos.z), 0.0), k)
	pos.y = maxf(pos.y + _cam_sol, _cam_min + 1.7)
	var look := _target + Vector3.UP * (lerpf(1.6, 0.0, t) + _cam_sol)
	_cam.global_position = pos
	if pos.distance_squared_to(look) > 0.0001:
		_cam.look_at(look, Vector3.UP)


func _ground_at(screen: Vector2) -> Variant:
	var from := _cam.project_ray_origin(screen)
	var dir := _cam.project_ray_normal(screen)
	if dir.y > -0.0001:
		return null
	if from.y <= _cam_sol:
		return null
	var p := from + dir * ((_cam_sol - from.y) / dir.y)
	if p.distance_to(_target) > _dist_cam * 6.0 + 200.0:
		return null
	return p


func _pan(prev: Vector2, now: Vector2) -> void:
	var a = _ground_at(prev)
	var b = _ground_at(now)
	if a == null or b == null:
		return
	var move: Vector3 = a - b
	move.y = 0.0
	move = move.limit_length(_dist_cam * 0.5)
	var lim := N * CELL * 0.5
	_goal_target = (_goal_target + move).clamp(Vector3(-lim, 0, -lim), Vector3(lim, 0, lim))


func _two_finger_state() -> Array:
	var keys := _touches.keys()
	var p0: Vector2 = _touches[keys[0]]
	var p1: Vector2 = _touches[keys[1]]
	return [p0.distance_to(p1), (p1 - p0).angle(), (p0 + p1) * 0.5]


# --- Toucher ---------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not _booted:
		return
	if _pc_input(event):   # souris et clavier (PC), voir la fin du fichier
		get_viewport().set_input_as_handled()
		return
	if _flan and _flan.active:
		if event is InputEventScreenDrag:
			_flan.look(event.relative)
		return
	if event is InputEventScreenTouch and _tool == Tool.CAMERA:
		# Toucher bref sans glisser : fiche du bâtiment.
		if event.pressed and _touches.is_empty():
			_tap_pos = event.position
			_tap_ms = Time.get_ticks_msec()
		elif not event.pressed and _touches.size() == 1 and Time.get_ticks_msec() - _tap_ms < 300 \
				and event.position.distance_to(_tap_pos) < 25.0:
			var now := Time.get_ticks_msec()
			if now - _last_tap_ms < 350 and event.position.distance_to(_last_tap_pos) < 60.0:
				# Double toucher : zoom avant vers ce point.
				var gp = _ground_at(event.position)
				if gp != null:
					_goal_target = Vector3(gp.x, 0, gp.z)
					_zoomer(0.45)
				_ui.hide_info()
				_last_tap_ms = 0
				_touches.erase(event.index)
				return
			_last_tap_ms = now
			_last_tap_pos = event.position
			var c := _cell_at(event.position)
			if c.x >= 0 and _lot[c.y * N + c.x] >= 0:
				_ui.show_info(_lot[c.y * N + c.x])
			else:
				_ui.hide_info()
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
			if _touches.size() == 1:
				_tool_start(event.position)
			elif _touches.size() == 2:
				_cancel_drag()
				_pinch = _two_finger_state()
		else:
			if _touches.size() == 1 and _dragging:
				_tool_end()
			_touches.erase(event.index)
			if _touches.size() == 2:
				_pinch = _two_finger_state()
	elif event is InputEventScreenDrag:
		_touches[event.index] = event.position
		if _touches.size() == 1:
			if _tool == Tool.CAMERA:
				_pan(event.position - event.relative, event.position)
			elif _dragging:
				_tool_drag(event.position)
		elif _touches.size() >= 2 and _pinch.size() == 3:
			var cur := _two_finger_state()
			if _pinch[0] > 10.0 and cur[0] > 10.0:
				_zoomer(_pinch[0] / cur[0])
			_goal_yaw += angle_difference(_pinch[1], cur[1])
			_pan(_pinch[2], cur[2])
			_pinch = cur
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoomer(0.88)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoomer(1.14)


func _tool_start(pos: Vector2) -> void:
	if _tool == Tool.CAMERA:
		return
	var c := _cell_at(pos)
	if c.x < 0:
		return
	_dragging = true
	_drag_a = c
	_drag_b = c
	_update_preview()


func _tool_drag(pos: Vector2) -> void:
	var c := _cell_at(pos)
	if c.x >= 0 and c != _drag_b:
		_drag_b = c
		_update_preview()


func _tool_end() -> void:
	_dragging = false
	match _tool:
		Tool.ROAD when _road_type == R_ONEWAY:
			_apply_oneway(_drag_a, _drag_b)
		Tool.ROAD when _road_type == R_ROUNDABOUT:
			_toggle_roundabout(_drag_b)
		Tool.ROAD:
			# Une route passe partout : sur les zones (la case perd son zonage) et à travers
			# les bâtiments, qui sont alors démolis (coût de démolition en plus).
			# Tracer sur une route existante d'un type inférieur l'améliore (on paie la différence).
			var todo: Array[int] = []
			var victims := {}
			var cost := 0
			var bridges := 0
			for c in _road_path(_drag_a, _drag_b):
				var idx := c.y * N + c.x
				var cur := int(_road[idx])
				if cur >= _road_type:
					continue
				var mul := BRIDGE_MUL if _terrain[idx] == T_WATER else 1
				bridges += int(mul > 1)
				cost += (ROAD_COST[_road_type] - ROAD_COST[cur]) * mul
				todo.append(idx)
				if _lot[idx] >= 0:
					victims[_lot[idx]] = true
			var pente: int = _relief.cout(todo)
			cost += victims.size() * COST_ERASE + pente
			var what: String = ROAD_NAMES[_road_type].to_lower()
			if bridges > 0:
				what += " + %d case(s) de pont" % bridges
			if not victims.is_empty():
				what += " + %d démolition(s)" % victims.size()
			if pente > 0:
				what += " + terrassement"
			if not todo.is_empty() and _pay(cost, what):
				var rec := _undo_begin("route", cost)
				rec.sol = _relief.memo(todo)
				for id in victims.keys():
					_undo_keep_building(rec, id)
					_remove_building(id)
				for idx in todo:
					rec.cells.append([idx, int(_road[idx]), int(_zone[idx])])
					_road[idx] = _road_type
					_zone[idx] = 0
				_relief.router(todo)
				_undo_push(rec)
				_on_roads_changed()
		Tool.RES, Tool.COM, Tool.OFF, Tool.IND, Tool.AGRI:
			var z := _tool - Tool.RES + 1
			var todo := _zone_cells(z)
			var zcost := _zone_cost(todo.size())
			if not todo.is_empty() and _pay(zcost, "zonage " + DENS_NAMES[_density].to_lower()):
				var rec := _undo_begin("zonage", zcost)
				for idx in todo:
					rec.cells.append([idx, int(_road[idx]), int(_zone[idx]), int(_zdens[idx])])
					_zone[idx] = z
					_zdens[idx] = _density
				_undo_push(rec)
				_on_zones_changed()
				if _density > 0 and _zone_has_buildings(todo):
					_show_toast("Zone densifiée : les bâtiments existants seront reconstruits plus haut au fil des mois")
		Tool.SERVICE, Tool.LEISURE:
			_place_service(_drag_b)
		Tool.BUSLINE:
			_fleet.toggle_stop(_drag_b.y * N + _drag_b.x)
		Tool.ERASE:
			var cells := _rect(_drag_a, _drag_b)
			var n := 0
			for c in cells:
				var idx := c.y * N + c.x
				if _road[idx] != 0 or _lot[idx] >= 0 or _relief.a_decor(idx):
					n += 1
			if n > 0 and _pay(n * COST_ERASE, "démolition"):
				var rec := _undo_begin("démolition", n * COST_ERASE)
				var emprise := cells.map(func(c: Vector2i) -> int: return c.y * N + c.x)
				rec.sol = _relief.memo(emprise)
				_relief.defricher(emprise)
				for c in cells:
					var idx := c.y * N + c.x
					if _lot[idx] >= 0:
						_undo_keep_building(rec, _lot[idx])
						_remove_building(_lot[idx])
					rec.cells.append([idx, int(_road[idx]), int(_zone[idx])])
					_road[idx] = 0
					_zone[idx] = 0
				_undo_push(rec)
				_on_roads_changed()
	_clear_preview()
	_cost_panel.visible = false


func _cancel_drag() -> void:
	_dragging = false
	_clear_preview()
	if _cost_panel:
		_cost_panel.visible = false


# --- Annuler ---------------------------------------------------------------------------

func _undo_begin(what: String, cost: int) -> Dictionary:
	# Sens uniques et ronds-points gardés en entier (2 × 4 Ko) : une route effacée les retire.
	return {"what": what, "cost": cost, "cells": [], "buildings": [], "placed": -1, "oneway": _oneway.duplicate(), "rbt": _rbt.duplicate()}


func _undo_keep_building(rec: Dictionary, id: int) -> void:
	if _bld.has(id):
		rec.buildings.append([id, _bld[id].duplicate(true)])


func _undo_push(rec: Dictionary) -> void:
	_undo.append(rec)
	if _undo.size() > 10:
		_undo.pop_front()


## Annule la dernière action : cases rétablies, bâtiments démolis reconstruits, service
## posé retiré, argent rendu.
func _undo_last() -> void:
	if _undo.is_empty():
		_show_toast("Rien à annuler")
		return
	var rec: Dictionary = _undo.pop_back()
	var rembourse := int(rec.cost)
	if rec.has("engage"):   # I-08-01 : équipement payé par tranches : on rend ce qui a été payé
		rembourse += int(round(_ledger.cancel_engagement(int(rec.engage))))
	if int(rec.placed) >= 0 and _bld.has(int(rec.placed)):
		_remove_building(int(rec.placed))
	var cells: Array = rec.cells
	for k in range(cells.size() - 1, -1, -1):
		var e: Array = cells[k]
		_road[int(e[0])] = int(e[1])
		_zone[int(e[0])] = int(e[2])
		if e.size() > 3:
			_zdens[int(e[0])] = int(e[3])
	if rec.has("sol"):
		var occupees := {}
		for e in rec.buildings:   # reconstruits juste après : leur terrasse reste
			for i in _cases(Vector2i(e[1].x, e[1].z), Vector2i(e[1].w, e[1].d)):
				occupees[i] = true
		_relief.rendre(rec.sol.filter(func(m): return not occupees.has(int(m[0])) or int(m[1]) == _relief.TERRASSE))
	if rec.has("oneway"):
		_oneway = rec.oneway
		_rbt = rec.rbt
	for e in rec.buildings:
		var id: int = e[0]
		var b: Dictionary = e[1]
		b.build = 0.0
		_bld[id] = b
		for z in range(b.z, b.z + b.d):
			for x in range(b.x, b.x + b.w):
				_lot[z * N + x] = id
		_mark_dirty_cell(b.x, b.z)
	_ledger.post("travaux", rembourse)   # annulation : la dépense est remboursée
	_on_roads_changed()
	_compute_effects()
	_show_toast("Annulé : %s (+%s €)" % [rec.what, _fmt(rembourse)])


func _pay(amount: int, what: String) -> bool:
	if amount <= 0:
		return true
	if _money < amount:
		_show_toast("Fonds insuffisants pour %s : %s € requis. Empruntez (Gestion › Budget) ou attendez les recettes." % [what, _fmt(amount)])
		return false
	_ledger.post("travaux", -amount)
	_show_toast("−%d € (%s)" % [amount, what])
	return true


## Point du sol sous le curseur, relief compris : la pente cache ce qui est derrière elle.
func _sol_vise(screen: Vector2) -> Variant:
	var haut: float = _relief.hmax()
	if haut <= 0.0:
		return _ground_at(screen)
	var from := _cam.project_ray_origin(screen)
	var dir := _cam.project_ray_normal(screen)
	var loin := _dist_cam * 6.0 + 200.0
	var t := 0.0
	if from.y > haut:
		if dir.y > -0.0001:
			return null
		t = (haut - from.y) / dir.y
	while t < loin:
		var p := from + dir * t
		if p.y <= maxf(_ground_h(p.x, p.z), 0.0):
			var a := maxf(t - 4.0, 0.0)
			var b := t
			for _k in 7:
				var m := (a + b) * 0.5
				var q := from + dir * m
				if q.y <= maxf(_ground_h(q.x, q.z), 0.0):
					b = m
				else:
					a = m
			return from + dir * b
		t += 4.0
	return null


func _cell_at(screen: Vector2) -> Vector2i:
	var p = _sol_vise(screen)
	if p == null:
		return Vector2i(-1, -1)
	var half := (N - 1) * 0.5
	var x := roundi(p.x / CELL + half)
	var z := roundi(p.z / CELL + half)
	if x < 0 or z < 0 or x >= N or z >= N:
		return Vector2i(-1, -1)
	return Vector2i(x, z)


# --- Aperçu, routes, zones ---------------------------------------------------------

func _update_preview() -> void:
	if _cost_panel and _tool != Tool.CAMERA and _tool != Tool.BUSLINE:
		var cost := _preview_cost()
		_cost_label.text = "Coût : %s €" % _fmt(cost) + ("   (fonds insuffisants)" if cost > _money else "")
		_cost_label.add_theme_color_override("font_color", Color(1.0, 0.5, 0.45) if cost > _money else Color(0.93, 0.95, 0.98))
		_cost_panel.visible = true
	_update_preview_cells()


func _update_preview_cells() -> void:
	var cells: Array[Vector2i] = _road_path(_drag_a, _drag_b) if _tool == Tool.ROAD else _rect(_drag_a, _drag_b)
	var col := Color(0.9, 0.9, 0.9, 0.5)
	if _tool == Tool.ERASE:
		col = Color(1.0, 0.25, 0.2, 0.45)
	elif _tool >= Tool.RES and _tool <= Tool.AGRI:
		col = ZONE_COLORS[_tool - Tool.RES + 1]
		col.a = 0.55
	if _tool == Tool.BUSLINE:
		var ok := _road[_drag_b.y * N + _drag_b.x] != 0
		var one: Array[Vector2i] = [_drag_b]
		_fill_plain(_preview_mmi, one, Color(0.95, 0.72, 0.1, 0.6) if ok else Color(1, 0.25, 0.2, 0.55), 0.35)
		return
	if _tool == Tool.SERVICE or _tool == Tool.LEISURE:
		var size: Vector2i = SVC[_svc_type].size
		var ok := _service_spot_ok(_drag_b, size)
		cells = _rect(_drag_b, _drag_b + size - Vector2i.ONE)
		var scols: Array[Color] = []
		for c in cells:
			var ci := c.y * N + c.x
			if not ok:
				scols.append(Color(1.0, 0.25, 0.2, 0.55))
			elif ci >= 0 and ci < N * N and _lot[ci] >= 0:
				scols.append(Color(1.0, 0.6, 0.15, 0.6))   # bâtiment démoli pour faire place
			else:
				scols.append(Color(0.3, 1.0, 0.4, 0.55))
		_fill_plain(_preview_mmi, cells, scols, 0.35)
		return
	if _tool == Tool.ROAD and _road_type == R_ROUNDABOUT:
		var ri := _drag_b.y * N + _drag_b.x
		var rok := ri >= 0 and ri < N * N and (_rbt[ri] != 0 or _roundabout_ok(ri))
		var one: Array[Vector2i] = [_drag_b]
		_fill_plain(_preview_mmi, one, Color(0.3, 1.0, 0.4, 0.55) if rok else Color(1, 0.25, 0.2, 0.55), 0.35)
		return
	if _tool == Tool.ROAD and _road_type == R_ONEWAY:
		var ok_cells := {}
		for e in _oneway_plan(_drag_a, _drag_b):
			ok_cells[int(e[0])] = true
		var ocols: Array[Color] = []
		for c in cells:
			ocols.append(Color(0.3, 0.75, 1.0, 0.6) if ok_cells.has(c.y * N + c.x) else Color(0.5, 0.5, 0.5, 0.35))
		_fill_plain(_preview_mmi, cells, ocols, 0.35)
		return
	if _tool == Tool.ROAD:
		# Aperçu de route : blanc, et rouge là où un bâtiment sera démoli.
		var cols: Array[Color] = []
		for c in cells:
			var ci := c.y * N + c.x
			if _lot[ci] >= 0:
				cols.append(Color(1.0, 0.3, 0.2, 0.6))
			elif _terrain[ci] == T_HILL and _road[ci] == 0:
				cols.append(Color(0.95, 0.8, 0.45, 0.6))   # pente : terrassement compris
			elif _terrain[ci] == T_WATER:
				cols.append(Color(0.4, 0.75, 1.0, 0.6))
			else:
				cols.append(col)
		_fill_plain(_preview_mmi, cells, cols, 0.35)
		return
	_fill_plain(_preview_mmi, cells, col, 0.35)


## Coût de l'action en cours (affiché pendant le glisser).
func _preview_cost() -> int:
	match _tool:
		Tool.ROAD when _road_type == R_ONEWAY:
			return _oneway_plan(_drag_a, _drag_b).size() * int(ROAD_COST[R_ONEWAY])
		Tool.ROAD when _road_type == R_ROUNDABOUT:
			var ri := _drag_b.y * N + _drag_b.x
			return int(ROAD_COST[R_ROUNDABOUT]) if ri >= 0 and ri < N * N and _rbt[ri] == 0 else 0
		Tool.ROAD:
			var cost := 0
			var victims := {}
			for c in _road_path(_drag_a, _drag_b):
				var idx := c.y * N + c.x
				var cur := int(_road[idx])
				if cur >= _road_type:
					continue
				cost += _relief.cout([idx])
				cost += (ROAD_COST[_road_type] - ROAD_COST[cur]) * (BRIDGE_MUL if _terrain[idx] == T_WATER else 1)
				if _lot[idx] >= 0:
					victims[_lot[idx]] = true
			return cost + victims.size() * COST_ERASE
		Tool.RES, Tool.COM, Tool.OFF, Tool.IND, Tool.AGRI:
			return _zone_cost(_zone_cells(_tool - Tool.RES + 1).size())
		Tool.ERASE:
			var n := 0
			for c in _rect(_drag_a, _drag_b):
				var idx := c.y * N + c.x
				n += int(_road[idx] != 0 or _lot[idx] >= 0 or _relief.a_decor(idx))
			return n * COST_ERASE
		Tool.SERVICE, Tool.LEISURE:
			return int(SVC[_svc_type].cost) + _service_victims(_drag_b, SVC[_svc_type].size).size() * COST_ERASE + _relief.cout(_cases(_drag_b, SVC[_svc_type].size))
	return 0


## Cases que le zonage en cours modifie : cases libres (nouvelle zone ou densité) et cases
## bâties de la même zone (changement de densité, reconstruction plus tard).
func _zone_cells(z: int) -> Array[int]:
	var todo: Array[int] = []
	for c in _rect(_drag_a, _drag_b):
		var idx := c.y * N + c.x
		if _road[idx] != 0 or _terrain[idx] == T_WATER:
			continue
		if _lot[idx] >= 0:
			var b = _bld.get(_lot[idx])
			if b == null or int(b.kind) != z or int(_zdens[idx]) == _density:
				continue
		elif _zone[idx] == z and int(_zdens[idx]) == _density:
			continue
		todo.append(idx)
	return todo


func _zone_cost(n: int) -> int:
	return int(round(n * COST_ZONE * float(DENS_ZONE_COST[_density])))


func _zone_has_buildings(cells: Array[int]) -> bool:
	for idx in cells:
		if _lot[idx] >= 0:
			return true
	return false


func _clear_preview() -> void:
	_preview_mmi.multimesh.instance_count = 0


# --- Sauvegarde (format 11, I-01-08, 07_01 §6) ------------------------------------------------

const SaveMigrations = preload("res://bench/save_migrations.gd")
const HouseholdsRef = preload("res://bench/households.gd")
const Raccord := preload("res://bench/planete/raccord.gd")
const Remontee := preload("res://bench/planete/remontee.gd")
const PlaneteLien = preload("res://bench/planete/planete_lien.gd")
const PlaneteRegistre = preload("res://bench/planete/planete_registre.gd")

var _load_report: Array = []    # lignes du dernier rapport de chargement (migrations, réparations)
var _load_question := ""        # avertissement qui attend l'accord du joueur (empreinte, réparations)
var _save_stop_after := 0       # tests seulement : arrêt simulé après l'étape 1 à 5 de l'écriture (T-SAV-02)
var _save_truncate := false     # tests seulement : .tmp écrit à moitié, comme un disque plein (T-SAV-03)
var _slot_meta_full_reads := 0  # nombre de lectures complètes faites par _slot_meta (T-SAV-13)


func _slot_path(slot: int) -> String:
	if slot == SLOT_PLANETE:
		var v := _ville_adr
		if v.is_empty():
			return "user://planetes/aucune_ville.json"
		return PlaneteRegistre.chemin_ville(int(v.graine), int(v.niveau), int(v.face), int(v.x), int(v.y))
	if slot == AUTO_A or slot == AUTO_B:
		return auto_base + ("_a.json" if slot == AUTO_A else "_b.json")
	return "user://ville_%d.json" % slot


## Aperçu de la ville (capture d'écran réduite) affiché sur l'écran de chargement.
func _thumb_path(slot: int) -> String:
	if slot == SLOT_PLANETE:
		return _slot_path(slot).trim_suffix(".json") + ".png"
	if slot == AUTO_A or slot == AUTO_B:
		return auto_base + ("_a.png" if slot == AUTO_A else "_b.png")   # jamais écrit (I-01-11)
	return "user://ville_%d.png" % slot


## Nom d'un emplacement dans les messages : « l'emplacement 2 », « la sauvegarde automatique ».
func _slot_name(slot: int) -> String:
	if slot == SLOT_PLANETE:
		return "la ville de la planète"
	return "la sauvegarde automatique" if slot == AUTO_A or slot == AUTO_B else "l'emplacement %d" % slot


func _save_thumb(slot: int) -> void:
	if _fond:
		return   # la planète est encore à l'écran
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return
	var w := 540
	img.resize(w, int(w * img.get_height() / float(img.get_width())), Image.INTERPOLATE_BILINEAR)
	img.save_png(_thumb_path(slot))


## Fichier à lire pour un emplacement : la sauvegarde, sinon sa copie de secours (arrêt
## pendant l'écriture, 07_01 §6.2), sinon l'ancienne sauvegarde unique pour l'emplacement 1.
## "" si l'emplacement est vide.
func _slot_file(slot: int) -> String:
	var path := _slot_path(slot)
	if FileAccess.file_exists(path):
		return path
	if FileAccess.file_exists(path + ".bak"):
		return path + ".bak"
	if slot == 1 and FileAccess.file_exists(SAVE_PATH):
		return SAVE_PATH
	return ""


## Résumé d'un emplacement (carte, population, date) pour l'écran des sauvegardes. Format 11 :
## seul le bloc « meta », en tête du fichier, est lu (4 premiers Ko, S11) ; formats 1 à 10 :
## lecture complète, comme avant.
func _slot_meta(slot: int) -> Dictionary:
	var path := _slot_file(slot)
	if path == "":
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var head := f.get_buffer(4096)
	f.close()
	var fin := SaveMigrations.meta_end(head)
	if fin > 0:
		var m = JSON.parse_string(head.slice(8, fin + 1).get_string_from_utf8())
		if typeof(m) == TYPE_DICTIONARY:
			return {"map": _map_name(int(m.get("map", 0))), "pop": int(m.get("pop", 0)),
				"date": str(m.get("saved_local", "")), "name": str(m.get("name", "Ma ville")),
				"format": int(m.get("format", 0)), "bak": path.ends_with(".bak"), "auto": int(m.get("auto", 0))}
	_slot_meta_full_reads += 1
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY:
		return {}
	return {"map": _map_name(int(data.get("map", 0))), "pop": int(data.get("pop", 0)),
		"date": str(data.get("date", "")), "name": str(data.get("name", "Ma ville")),
		"format": int(data.get("version", 1)), "bak": path.ends_with(".bak")}


## I-08-01 (étape 12 de la migration, partie budget, 05_08 §L) : sans section « fiscal »,
## taux votés = taux appliqués et impôt foncier à 3 ; aucun changement du numéro de format.
func _load_fiscal(fi) -> void:
	_tax_vote = _tax.duplicate()
	_tax_fonc = 3
	_tax_fonc_vote = 3
	if fi is Dictionary:
		if fi.get("vote") is Array and (fi.vote as Array).size() >= 6:
			for z in range(1, 6):
				_tax_vote[z] = clampi(int(fi.vote[z]), 0, TAX_MAX)
		_tax_fonc = clampi(int(fi.get("fonc", 3)), 0, TAX_MAX)
		_tax_fonc_vote = clampi(int(fi.get("fonc_vote", _tax_fonc)), 0, TAX_MAX)


## Constantes du jeu passées aux migrations (fonctions pures de save_migrations.gd).
func _save_ctx(map_n: int = -1) -> Dictionary:
	return {"n": map_n if map_n > 0 else N, "day_length": day_cycle_s, "grace_days": NET_GRACE_DAYS,
		"profiles": HouseholdsRef.PROFILES.size(), "max_mem": HouseholdsRef.MAX_MEM, "indiv_max": CitizensScript.INDIV_MAX,
		"z_res": Z_RES}


## Contenu d'une sauvegarde au format 11, sans « meta ».
func _save_dict() -> Dictionary:
	# I-02-02 : la population écrite est la somme des ménages au moment d'écrire (INV-01), sans
	# toucher à _pop, que la simulation lit (une sauvegarde ne doit rien changer à la partie).
	var pop_ecrite: int = _citizens.total()
	var blds := []
	for id in _bld.keys():
		var b: Dictionary = _bld[id]
		blds.append({"bid": id, "k": b.kind, "x": b.x, "z": b.z, "w": b.w, "d": b.d, "fl": b.floors, "h": b.h,
			"f": [b.face.x, b.face.z], "c": (b.base as Color).to_html(false), "lv": b.level, "oc": int(b.get("occ", OCC_OCCUPIED)),
			"fi": int(b.get("fire", 0)), "bu": float(b.get("build", 0.0)), "b0": float(b.get("build0", 0.0)),
			"dn": int(b.get("dens", 1)), "rn": bool(b.get("reno", false)), "up": int(b.get("up", 0)),
			"st": snappedf(float(b.get("sat", 0.5)), 0.001)})
		var e: Dictionary = blds[blds.size() - 1]
		if int(b.get("vacant_since", -1)) >= 0:   # statut d'occupation (I-01-09)
			e.vs = int(b.vacant_since)
		if int(b.get("condemned_on", -1)) >= 0:
			e.co = int(b.condemned_on)
		if float(b.get("hp", 100.0)) < 100.0:   # points de vie (facultatif : absent = 100)
			e.hp = snappedf(float(b.hp), 0.01)
		if float(b.get("soot", 0.0)) > 0.0:
			e.so = snappedf(float(b.soot), 0.001)
		if bool(b.get("works", false)):   # I-08-01 : chantier neuf d'un équipement (hors service)
			e.wk = true
		if bool(b.get("susp", false)):    # I-08-01 : chantier suspendu (tranche impossible)
			e.su = true
		if b.has("et"):   # entreprise (version 7)
			e.et = int(b.et)
			e.ea = snappedf(float(b.get("ea", 0.8)), 0.001)
			if b.has("ec"):
				e.ec = int(round(float(b.ec)))
			if int(b.get("firm", -1)) > 0:   # I-03-01 : entreprise du local et jour d'ouverture
				e.fid = int(b.firm)
				e.fo = int(b.get("fo", -1))
				var ef: Dictionary = _economy.firms.get(int(b.firm), {}) if _economy else {}
				if int(ef.get("off", 0)) > 0:   # I-03-03 : coupure en cours, jours sous le seuil
					e.eo = int(ef.off)
				if int(ef.get("fail", 0)) > 0:
					e.ff = int(ef.fail)
		elif b.has("fc"):   # I-03-03 : local vacant depuis le jour « fc »
			e.fc = int(b.fc)
		elif int(b.get("firm", -1)) > 0 and InstitutionsScript.is_inst(int(b.kind)):   # I-05-02 : institution
			e.fid = int(b.firm)
			e.fo = int(b.get("fo", -1))
		if bool(b.get("soc", false)):
			e.soc = true
	var out := {
		"version": SAVE_VERSION,
		"clock": {"time": _time, "day": _day_index(), "month_index": _month_index, "month_start_day": _month_start,
			"step": 0, "catching_up": false},   # toujours entre deux journées (flush avant l'écriture)
		"registry": {"counters": _registry.save_data(), "rng": _registry.rng_states()},
		"ledger": _ledger.save_data(),
		"bus": _ev.save_bus() if _ev else {"next_eid": 1, "next_day": []},
		"people": _citizens.save_data() if _citizens else {}, "demo": _demography.save_data() if _demography else {}, "zdens": Marshalls.raw_to_base64(_zdens), "oneway": Marshalls.raw_to_base64(_oneway), "rbt": Marshalls.raw_to_base64(_rbt), "mood": _mood, "contracts": _contracts,
		"dbonus": _demand_bonus, "missions": _missions.save_data() if _missions else {},
		"gestion": _gestion.save_data() if _gestion else {}, "weather": _weather.state if _weather else 0, "money": _money, "map": _map_type, "seed": _map_seed,
		"road": Marshalls.raw_to_base64(_road), "zone": Marshalls.raw_to_base64(_zone),
		"buildings": blds,
		"tax": _tax, "fiscal": {"vote": _tax_vote, "fonc": _tax_fonc, "fonc_vote": _tax_fonc_vote}, "budget": _budget, "loans": _loans, "milestone": _milestone,
		"lines": _fleet.save_data(), "grace": _net_grace, "dispatch": _dispatch.save_data() if _dispatch else {}, "economy": _economy.save_data() if _economy else {}, "inst": _institutions.save_data() if _institutions else {}, "aides": _aids.save_data() if _aids else {}, "mobilite": _mobility.save_data() if _mobility else {}, "logistique": _logistics.save_data() if _logistics else {}, "climat": _climate.save_data() if _climate else {}, "env": _environ.save_data() if _environ else {}, "politiques": _policies.save_data() if _policies else {}, "gouvernance": _gov_save(), "politique": _politics.save_data() if _politics else {}, "satisfaction": _satisf.save_data() if _satisf else {}, "social": _social.save_data() if _social else {}, "pop": pop_ecrite, "settle_demand": _settle_demand, "homeless": _homeless, "land_m": Array(_land_m), "name": _city_name,
		"camera": [_goal_target.x, _goal_target.z, _goal_dist, _goal_yaw],
	}
	# Taille de carte : écrite seulement si elle n'est pas 64, pour que les sauvegardes d'une
	# carte de 64 restent identiques à celles d'avant (clé facultative, format 11 inchangé).
	if N != 64:
		out["map_n"] = N
	# Carte « Planète » : adresse du carré (clé facultative, absente des autres cartes).
	if _map_type == MAP_PLANETE:
		out["planete"] = _planete
	# Terrasses et défrichage : clé facultative, absente si rien n'est bâti sur une pente.
	var rel: Array = _relief.save_data()
	if not rel.is_empty():
		out["relief"] = rel
	return out


## Sauvegarde dans l'emplacement « slot ». Renvoie true si le fichier est écrit et relu.
## auto_seq > 0 : sauvegarde automatique (I-01-11) ; numéro d'ordre noté dans « meta », sans
## vignette (capture d'écran coûteuse, impossible fenêtre réduite).
func _save(slot: int = 1, auto_seq: int = 0) -> bool:
	if _clock:
		_clock.flush()   # journée en cours terminée avant d'écrire : état cohérent
	var data := _save_dict()
	var rest := JSON.stringify(data, "", false)   # clés dans l'ordre d'insertion
	var meta := {"format": SAVE_VERSION, "game": "CITE", "name": _city_name, "map": _map_type, "pop": int(data.pop),
		"date_jeu": _date_text(), "saved_unix": int(Time.get_unix_time_from_system()),
		"saved_local": Time.get_datetime_string_from_system(false, true),
		"echelle_euros": _ledger.ECHELLE_EUROS, "hash": SaveMigrations.sha256(rest.to_utf8_buffer())}
	if auto_seq > 0:
		meta.auto = auto_seq
	if _catchup_left > 0:   # I-09-01 : sauvegarde écrite pendant un rattrapage : le reste sera repris
		meta.rattrapage_reste = _catchup_left
	var text := "{\"meta\":" + JSON.stringify(meta, "", false) + "," + rest.substr(1)
	var why := _write_save(_slot_path(slot), text, (data.buildings as Array).size(), int((data.people as Dictionary).get("n", 0)))
	if why == "arrêt simulé":
		return false
	if why != "":
		push_warning("Sauvegarde %d non écrite : %s" % [slot, why])
		if auto_seq > 0:
			_show_toast("Échec de la sauvegarde automatique (%s) : la précédente est conservée" % why)
		else:
			_show_toast("Échec de la sauvegarde (%s) : l'emplacement %d est inchangé" % [why, slot])
		return false
	if auto_seq > 0:
		_show_toast("Sauvegarde automatique faite")
		return true
	_save_thumb(slot)   # en dernier : une vignette manquante n'invalide jamais une sauvegarde
	if slot == SLOT_PLANETE:
		_show_toast("Ville enregistrée sur la planète (%d bâtiments)" % _bld.size())
	else:
		_show_toast("Ville sauvegardée dans l'emplacement %d (%d bâtiments)" % [slot, _bld.size()])
	return true


## Écriture atomique (07_01 §6.2) : 1. texte prêt ; 2. « .tmp » écrit et fermé ; 3. « .tmp »
## relu et contrôlé ; 4. ancien fichier renommé en « .bak » (après copie « .v10.json » d'un
## fichier d'ancien format, P7-D1) ; 5. « .tmp » renommé. Renvoie "" si tout va bien, sinon
## la cause ; le fichier d'origine reste alors intact.
func _write_save(path: String, text: String, n_blds: int, n_people: int) -> String:
	if _save_stop_after == 1:
		return "arrêt simulé"
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return "écriture impossible (%s)" % error_string(FileAccess.get_open_error())
	f.store_string(text.substr(0, text.length() / 2) if _save_truncate else text)
	var err := f.get_error()
	f.close()
	if err != OK:
		DirAccess.remove_absolute(tmp)
		return "écriture interrompue (%s)" % error_string(err)
	if _save_stop_after == 2:
		return "arrêt simulé"
	var rd := _read_save_file(tmp)
	var bad := ""
	if rd.error != "":
		bad = rd.error
	elif int(rd.meta.get("format", 0)) != SAVE_VERSION:
		bad = "format"
	elif not rd.hash_ok:
		bad = "empreinte"
	elif (rd.data.get("buildings", []) as Array).size() != n_blds or int((rd.data.get("people", {}) as Dictionary).get("n", 0)) != n_people:
		bad = "contenu incomplet"
	if bad != "":
		DirAccess.remove_absolute(tmp)
		return "relecture : " + bad
	if _save_stop_after == 3:
		return "arrêt simulé"
	if FileAccess.file_exists(path) and not _is_v11_file(path):
		var copie := _v10_copy_path(path)
		if DirAccess.copy_absolute(path, copie) != OK:
			DirAccess.remove_absolute(tmp)
			return "copie de l'ancienne sauvegarde impossible"
		print("Sauvegarde d'ancien format conservée : ", copie)
	var bak := path + ".bak"
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(bak):
			DirAccess.remove_absolute(bak)
		if DirAccess.rename_absolute(path, bak) != OK:
			DirAccess.remove_absolute(tmp)
			return "copie de secours impossible"
	if _save_stop_after == 4:
		return "arrêt simulé"
	if DirAccess.rename_absolute(tmp, path) != OK:
		if FileAccess.file_exists(bak) and not FileAccess.file_exists(path):
			DirAccess.rename_absolute(bak, path)   # l'ancien fichier reprend sa place
		return "renommage impossible"
	if _save_stop_after == 5:
		return "arrêt simulé"
	return ""


# --- Sauvegarde automatique (I-01-11, décision P7-D2 A) ---------------------------------
# Deux fichiers en rotation, distincts des 3 emplacements du joueur : le plus ancien des deux
# est remplacé à chaque fin de mois et à la fermeture du jeu. Même écriture atomique que les
# emplacements du joueur (I-01-08), sans vignette. Désactivable (Paramètres › Jeu).

const AUTO_A := 101   # identifiants internes des deux fichiers, jamais montrés au joueur
const AUTO_B := 102
var auto_base := "user://ville_auto"   # tests : autre nom, pour ne jamais toucher la vraie sauvegarde automatique
var autosave_in_tests := false         # sous un script de test (-s), coupée sauf si le test la demande
var autosave_count := 0                # sauvegardes automatiques écrites depuis le démarrage (tests)
var _partie_active := false            # vrai après « Nouvelle partie » ou un chargement réussi ; la ville du menu au démarrage n'en est pas une
var _auto_month := -1                  # repère _month_index de la dernière fin de mois vue
var _auto_due := false


## Nouvelle partie ou chargement : la prochaine sauvegarde automatique sera celle de la
## prochaine fin de mois (pas de sauvegarde juste après un chargement).
func _auto_start() -> void:
	_partie_active = true
	_auto_month = _month_index
	_auto_due = false


func autosave_enabled() -> bool:
	if _ui == null or not bool(_ui._opt("sauvegarde_auto", true)):
		return false
	if get_tree().get_script() != null and not autosave_in_tests:
		return false   # script de test : la sauvegarde automatique du joueur n'est jamais touchée
	return _partie_active and not _fond and _depart.is_empty()   # déjà enregistrée au départ


## Appelée à chaque image après l'horloge : une fin de mois passée (le repère _month_index a
## avancé) déclenche la sauvegarde dès que toutes les étapes du jour sont faites. Jamais
## pendant une étape de l'horloge : _save termine la journée (flush) avant d'écrire.
func _autosave_tick() -> void:
	if _month_index != _auto_month:
		_auto_month = _month_index
		_auto_due = autosave_enabled()
	if _auto_due and _clock and _clock.pending() == 0:
		_auto_due = false
		_autosave("mois")


## Fichier automatique le plus récent (AUTO_A ou AUTO_B), 0 s'il n'y en a aucun.
func latest_auto() -> int:
	var sa := int(_slot_meta(AUTO_A).get("auto", 0))
	var sb := int(_slot_meta(AUTO_B).get("auto", 0))
	if sa <= 0 and sb <= 0:
		return 0
	return AUTO_A if sa >= sb else AUTO_B


## Écrit la sauvegarde automatique dans le plus ancien des deux fichiers (numéro d'ordre de
## « meta », illisible ou absent = 0). Renvoie le fichier écrit (AUTO_A ou AUTO_B), 0 sinon.
func _autosave(why: String) -> int:
	if not autosave_enabled():
		return 0
	var sa := int(_slot_meta(AUTO_A).get("auto", 0))
	var sb := int(_slot_meta(AUTO_B).get("auto", 0))
	var slot := AUTO_A if sa <= sb else AUTO_B
	if not _save(slot, maxi(sa, sb) + 1):
		return 0
	autosave_count += 1
	print("Sauvegarde automatique (%s) : %s" % [why, _slot_path(slot)])
	return slot


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _booted:
		_autosave("fermeture")   # écriture complète avant que le jeu se ferme
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_min_acc = 1.0   # état de la fenêtre relu à l'image suivante


# --- Fenêtre réduite (I-01-11, décision P7-D6 A) -----------------------------------------
# Réduite : 20 images par seconde [PI], rendu coupé (RenderingServer) et 3D désactivée, voitures, piétons et
# grues non dessinés, mesures et qualité automatique suspendues. La simulation continue à la
# même vitesse de jeu (elle suit le temps écoulé de l'image ; le trafic garde sa cadence de
# 10 calculs par seconde en temps réel). Tout est rétabli au retour de la fenêtre.

const MIN_FPS := 20   # [PI]
var minimized := false
var min_forced := -1   # tests : 1 = réduite, 0 = normale, -1 = suit la fenêtre
var _min_acc := 0.0
var _fps_before := 0


func _poll_minimized(dt: float) -> void:
	_min_acc += dt
	if _min_acc < 0.5:
		return
	_min_acc = 0.0
	var want := minimized
	if min_forced >= 0:
		want = min_forced == 1
	elif DisplayServer.get_name() != "headless":
		want = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MINIMIZED
	if want != minimized:
		_set_minimized(want)


func _set_minimized(on: bool) -> void:
	if on == minimized:
		return
	minimized = on
	if on:
		_fps_before = Engine.max_fps
		Engine.max_fps = MIN_FPS
	else:
		Engine.max_fps = _fps_before
	RenderingServer.render_loop_enabled = not on
	# Des dessins forcés (force_draw, source non identifiée, probablement le module de terrain)
	# passent outre la coupure du rendu : sans la 3D, ils ne coûtent presque rien (I-01-11).
	get_viewport().disable_3d = on
	if _sim:
		_sim.render_vehicles = not on
	if _peds:
		_peds.set_process(not on)
		_peds.visible = not on
	if _diag:
		_diag.suspend(on)
	print("Fenêtre %s : %s images par seconde au plus" % ["réduite" if on else "rétablie", str(Engine.max_fps) if Engine.max_fps > 0 else "sans limite"])


## Vrai si le fichier commence par le bloc « meta » du format 11.
func _is_v11_file(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var head := f.get_buffer(8)
	f.close()
	return head == "{\"meta\":".to_utf8_buffer()


## Nom libre pour la copie d'une sauvegarde d'ancien format : « ville_N.v10.json », puis
## « ville_N.v10.2.json »… Une copie existante n'est jamais remplacée (P7-D1).
func _v10_copy_path(path: String) -> String:
	var base := path.trim_suffix(".json")
	var p := base + ".v10.json"
	var k := 2
	while FileAccess.file_exists(p):
		p = "%s.v10.%d.json" % [base, k]
		k += 1
	return p


## Lit un fichier de sauvegarde. Renvoie {data, meta, hash_ok, error} ; « meta » est vide et
## « hash_ok » vrai pour les formats 1 à 10, qui n'ont pas d'empreinte.
func _read_save_file(path: String) -> Dictionary:
	var out := {"data": {}, "meta": {}, "hash_ok": true, "error": ""}
	var raw := FileAccess.get_file_as_bytes(path)
	if raw.is_empty():
		out.error = "fichier vide ou absent"
		return out
	var fin := SaveMigrations.meta_end(raw)
	if fin > 0:
		var m = JSON.parse_string(raw.slice(8, fin + 1).get_string_from_utf8())
		if typeof(m) == TYPE_DICTIONARY:
			out.meta = m
		var rest := PackedByteArray([0x7B])
		rest.append_array(raw.slice(fin + 2))
		out.hash_ok = SaveMigrations.sha256(rest) == str(out.meta.get("hash", ""))
	var data = JSON.parse_string(raw.get_string_from_utf8())
	if typeof(data) != TYPE_DICTIONARY:
		out.error = "fichier illisible"
		return out
	data.erase("meta")
	out.data = data
	return out


## Au démarrage : les « .tmp » orphelins (arrêt entre les étapes 2 et 5 de l'écriture) sont
## supprimés. L'ancien fichier, ou sa copie « .bak », reste chargeable. Renvoie leur nombre.
func _clean_save_orphans() -> int:
	var dir := DirAccess.open("user://")
	if dir == null:
		return 0
	var n := 0
	for fname in dir.get_files():
		if fname.begins_with("ville") and fname.ends_with(".json.tmp"):
			if dir.remove(fname) == OK:
				n += 1
	if n > 0:
		print("Sauvegarde : %d fichier(s) temporaire(s) orphelin(s) supprimé(s)" % n)
	return n


## Contrôle du contenu d'une sauvegarde AVANT d'effacer la ville en cours : champs
## obligatoires présents et du bon type. Renvoie "" si tout va bien, sinon le problème.
## Lit tous les formats (heure en « time » jusqu'au format 10, en « clock.time » au format 11 ;
## couleur en 3 nombres ou en hexadécimal).
func _save_problem(data: Dictionary) -> String:
	var map_n := int(data.get("map_n", 64))   # absent : carte de 64 (toutes les sauvegardes d'avant)
	if not map_n in MAP_SIZES:
		return "taille de carte inconnue (%d)" % map_n
	for k in ["road", "zone"]:
		if not data.get(k) is String:
			return "champ « %s » absent" % k
	var num := func(v) -> bool: return v is float or v is int
	if not num.call(data.get("money")):
		return "champ « money » absent ou invalide"
	var clk = data.get("clock")
	if not num.call(data.get("time")) and not (clk is Dictionary and num.call(clk.get("time"))):
		return "champ « time » absent ou invalide"
	if not data.get("buildings") is Array:
		return "liste des bâtiments absente"
	for e in data.buildings:
		if not e is Dictionary:
			return "bâtiment illisible"
		for k in ["k", "x", "z", "w", "d", "fl", "h"]:
			if not num.call(e.get(k)):
				return "bâtiment incomplet (%s)" % k
		var col = e.get("c")
		if not (e.get("f") is Array and e.f.size() >= 2 and ((col is Array and col.size() >= 3) or col is String)):
			return "bâtiment incomplet (orientation ou couleur)"
		if int(e.x) < 0 or int(e.z) < 0 or int(e.x) + int(e.w) > map_n or int(e.z) + int(e.d) > map_n:
			return "bâtiment hors de la carte"
	if data.has("tax"):
		if not (data.get("tax") is Array and data.tax.size() >= 6 and data.get("budget") is Dictionary
				and data.get("loans") is Array and num.call(data.get("milestone"))):
			return "finances incomplètes"
	if data.has("camera") and not (data.camera is Array and data.camera.size() >= 4):
		return "caméra invalide"
	return ""


## Charge l'emplacement « slot ». Lecture, contrôle, migration jusqu'au format 11 et
## réparation des références se font en mémoire, avant d'effacer la ville en cours. Si le
## fichier a été modifié hors du jeu (empreinte) ou si plus de 5 % des personnes ont dû être
## réparées (P7-D4), rien n'est chargé sans « force » : _load_question dit pourquoi, et
## l'écran des emplacements demande l'accord du joueur.
func _load(slot: int = 1, force: bool = false) -> bool:
	_load_question = ""
	var path := _slot_file(slot)
	if path == "":
		_show_toast(("Aucune sauvegarde automatique" if slot == AUTO_A or slot == AUTO_B else "Emplacement %d vide" % slot))
		return false
	var rd := _read_save_file(path)
	if rd.error != "":
		_show_toast("Sauvegarde illisible")
		return false
	_saved_unix = int(rd.meta.get("saved_unix", 0)) if rd.meta is Dictionary else 0   # I-09-01
	_catchup_left = int(rd.meta.get("rattrapage_reste", 0)) if rd.meta is Dictionary else 0
	var data: Dictionary = rd.data
	var version := int(data.get("version", 1))
	if version > SAVE_VERSION:
		_show_toast("Sauvegarde faite par une version plus récente du jeu (format %d)" % version)
		return false
	var why := _save_problem(data)
	if why != "":
		push_warning("Sauvegarde %d refusée : %s" % [slot, why])
		_show_toast("Sauvegarde endommagée (%s) : la ville actuelle est conservée" % why)
		return false
	var mig := SaveMigrations.migrate(data, _save_ctx(int(data.get("map_n", 64))))
	data = mig.data
	why = SaveMigrations.problem(data)
	if why != "":
		push_warning("Sauvegarde %d refusée : %s" % [slot, why])
		_show_toast("Sauvegarde endommagée (%s) : la ville actuelle est conservée" % why)
		return false
	var rep := SaveMigrations.repair(data, _save_ctx(int(data.get("map_n", 64))))
	var report: Array = []
	if path.ends_with(".bak"):
		report.append("copie de secours chargée : le fichier principal manque")
	report.append_array(mig.report)
	report.append_array(rep.lines)
	var warn: Array = []
	if version >= 11 and not rd.hash_ok:
		warn.append("le fichier a été modifié hors du jeu (empreinte différente)")
	if float(rep.share) > SaveMigrations.SEUIL_REPARATION:
		warn.append("%d personnes sur %d ont dû être réparées (%d %%)" % [int(rep.repaired), int(rep.people), int(round(float(rep.share) * 100.0))])
	if not warn.is_empty():
		if not force:
			_load_question = " ; ".join(warn)
			push_warning("Sauvegarde %d : %s" % [slot, _load_question])
			_show_toast("Chargement en attente de votre accord : " + _load_question)
			return false
		for w in warn:
			report.append("chargé malgré l'avertissement : " + str(w))
	var road := Marshalls.base64_to_raw(data.road)
	var zone := Marshalls.base64_to_raw(data.zone)
	var map_n := int(data.get("map_n", 64))
	if road.size() != map_n * map_n or zone.size() != map_n * map_n:
		_show_toast("Sauvegarde incompatible")
		return false
	var resized := _set_map_size(map_n)
	for id in _chunks.keys():
		_chunks[id].queue_free()
	_chunks.clear()
	_bld.clear()
	_lot.fill(-1)
	_undo.clear()
	_camps.clear()
	_misery.fill(0.0)
	if _camp_root:
		_camp_root.queue_free()
		_camp_root = null
	var mt := int(data.get("map", 0))  # anciennes sauvegardes : plaine
	var ms := int(data.get("seed", 1234))
	# Générateurs ressemés depuis la graine de la partie ; les états sauvegardés (format 11)
	# sont remis à la fin du chargement, après les calculs qu'il fait.
	_registry.set_game_seed(ms)
	var pl: Dictionary = {}
	if mt == MAP_PLANETE:
		pl = _planete_valide(data.get("planete", {}))
		if pl.is_empty():
			mt = 0   # adresse absente ou fausse : plaine (la ville reste chargée)
	var loading := not _booted or resized or mt != _map_type or ms != _map_seed or pl != _planete
	if loading:
		_map_type = mt
		_map_seed = ms
		_planete = pl
		_loading.start("Chargement de %s…" % str(data.get("name", "la ville")))
		await get_tree().process_frame
		await _generate_terrain()
		_map_button.text = "Carte : " + _map_name()
	await _souffler()
	if _fond:
		process_mode = Node.PROCESS_MODE_DISABLED   # rien ne tourne pendant la lecture, coupée en tranches
	_pl_charger()   # planète, étape 6 : villes reliées (aucune hors planète)
	_relief.load_data(data.get("relief"))
	_road = road
	_zone = zone
	var zd := Marshalls.base64_to_raw(str(data.get("zdens", "")))
	if zd.size() == N * N:
		_zdens = zd
	else:
		_zdens.fill(1)   # ancienne sauvegarde : densité « Ville » (celle d'avant les densités)
	# Version 9 : sens uniques et ronds-points (absents : double sens partout, aucun rond-point).
	var ow := Marshalls.base64_to_raw(str(data.get("oneway", "")))
	var rb := Marshalls.base64_to_raw(str(data.get("rbt", "")))
	_oneway = ow if ow.size() == N * N else _zero_grid()
	_rbt = rb if rb.size() == N * N else _zero_grid()
	_clean_road_rules()
	_mood = float(data.get("mood", 0.0))
	_contracts.clear()
	for c in data.get("contracts", []):
		_contracts.append([int(c[0]), float(c[1]), str(c[2]) if c.size() > 2 else ""])
	var dbn: Array = data.get("dbonus", [])
	for z in 6:
		_demand_bonus[z] = float(dbn[z]) if z < dbn.size() else 0.0
	await _souffler()
	if _missions:
		_missions.load_data(data.get("missions", {}))
	await _souffler()
	if _gestion:
		_gestion.load_data(data.get("gestion", {}))
	_ledger.open(float(data.money))   # grand livre ouvert avec le solde, puis mois en cours et historique
	_ledger.load_data(data.get("ledger", {}) if data.get("ledger") is Dictionary else {})
	var clk: Dictionary = data.clock
	_time = float(clk.time)
	_last_day = -1
	_registry.load_data(data.registry.counters)   # identifiants gardés tels quels (07_01 §3.2)
	for e in data.buildings:
		await _souffler()
		var id := int(e.bid)
		var col := Color.html(str(e.c))
		var b := {"kind": int(e.k), "x": int(e.x), "z": int(e.z), "w": int(e.w), "d": int(e.d),
			"floors": int(e.fl), "h": float(e.h), "face": Vector3(e.f[0], 0, e.f[1]), "col": col, "base": col,
			"level": int(e.get("lv", 1)), "occ": clampi(int(e.get("oc", OCC_OCCUPIED)), OCC_OCCUPIED, OCC_CONDEMNED),
			"vacant_since": int(e.get("vs", -1)), "condemned_on": int(e.get("co", -1)), "sat": float(e.get("st", 0.5)), "power": false, "water": false, "road": -1,
			"fire": int(e.get("fi", 0)), "build": float(e.get("bu", 0.0)), "build0": float(e.get("b0", 0.0)),
			"dens": int(e.get("dn", 1)), "reno": bool(e.get("rn", false))}
		if int(e.get("up", 0)) > 0:
			b.up = int(e.up)
		if e.has("hp"):
			b.hp = clampf(float(e.hp), 1.0, 100.0)
		if e.has("so"):
			b.soot = clampf(float(e.so), 0.0, 1.0)
		if bool(e.get("wk", false)):
			b.works = true
		if bool(e.get("su", false)):
			b.susp = true
		if is_abandoned(b):   # façade assombrie, comme au moment de l'abandon (set_occupancy)
			b.col = Color(col.r * 0.45, col.g * 0.45, col.b * 0.45)
		if _economy:
			_economy.load_building(b, e)   # entreprise (version 7) ; créée au premier jour sinon
		if bool(e.get("soc", false)):
			b.soc = true
		_bld[id] = b
		b.road = _frontage_road(b)
		for z in range(b.z, b.z + b.d):
			for x in range(b.x, b.x + b.w):
				_lot[z * N + x] = id
		_mark_dirty_cell(b.x, b.z)
	if data.has("tax"):
		for z in range(1, 6):
			_tax[z] = int(data.tax[z])
		_load_fiscal(data.get("fiscal"))
		for k in _budget.keys():
			_budget[k] = 100   # services ajoutés depuis cette sauvegarde : 100 %
		for k in data.budget.keys():
			_budget[int(k)] = int(data.budget[k])  # les clés JSON reviennent en texte
		_loans.clear()
		for l in data.loans:
			_loans.append([int(l[0]), int(l[1])])
		_milestone = int(data.milestone)
	_refresh_locks()
	if data.has("camera"):
		_goal_target = Vector3(data.camera[0], 0, data.camera[1])
		_goal_dist = data.camera[2]
		_goal_yaw = data.camera[3]
	_fleet.reset_city()   # véhicules de la ville précédente (camions compris) retirés
	_fleet.load_data(data.get("lines", []) if data.get("lines") is Array else [])
	if _fleet.fare_notice:   # I-06-02 (05_05 §L) : première migration des lignes
		report.append("lignes de bus : tarif de 1,50 € par trajet appliqué (réglable, 0 = gratuité)")
		_show_toast("Bus : tarif de 1,50 € par trajet appliqué. Réglez-le ligne par ligne (0 € = gratuité).")
	await _souffler()
	if _dispatch:
		_dispatch.load_data(data.get("dispatch", {}) if typeof(data.get("dispatch")) == TYPE_DICTIONARY else {})
	_month_index = int(clk.month_index)
	_month_start = int(clk.month_start_day)
	_homeless = float(data.get("homeless", 0.0))
	# I-04-03 (05_03 §C.9) : facteur de tension de la valeur foncière par quartier (absent : 1).
	_land_m.fill(1.0)
	var lm = data.get("land_m")
	if lm is Array and (lm as Array).size() == _land_m.size():
		for q in _land_m.size():
			_land_m[q] = clampf(float(lm[q]), 0.85, 1.15)
	await _souffler()
	if _weather:
		_weather.state = clampi(int(data.get("weather", 0)), 0, 2)
	_city_name = str(data.get("name", "Ma ville"))
	await _souffler()
	if _ev:
		_ev.reset()
		_ev.load_bus(data.get("bus", {}) if data.get("bus") is Dictionary else {})
	await _souffler()
	if _economy:
		_economy.reset(true)   # I-03-03 : chargement ; registre des entreprises refait d'après les locaux
		_economy.load_data(data.get("economy", {}) if data.get("economy") is Dictionary else {})   # I-03-04
	await _souffler()
	if _institutions:   # I-05-02 : sans section « inst », effectif complet à la première journée (étape 8)
		_institutions.reset(true)
		_institutions.load_data(data.get("inst", {}) if data.get("inst") is Dictionary else {})
	await _souffler()
	if _aids:   # I-05-04 : sans section « aides », aucune aide d'urgence en mémoire
		_aids.load_data(data.get("aides", {}) if data.get("aides") is Dictionary else {})
	await _souffler()
	if _citizens:
		_citizens.reset()   # sans habitants sauvegardés (versions 1 à 5) : recréés d'après la population
		if typeof(data.get("people")) == TYPE_DICTIONARY and not data.people.is_empty():
			if not _citizens.load_data(data.people):
				push_warning("Sauvegarde %d : habitants illisibles, recréés d'après la population" % slot)
				report.append("habitants illisibles : recréés d'après la population")
		# I-04-02 (05_03 §L) : les sans-abri sont des ménages. Fichier sans états : l'ancien nombre
		# devient des ménages d'une personne à l'état « Rue » ; ensuite, toujours dérivé.
		if _citizens.n_pers > 0:
			var pe = data.get("people")
			if pe is Dictionary and not (pe as Dictionary).has("hh_state") and _homeless >= 1.0:
				var nb: int = _citizens.add_street_households(int(round(_homeless)))
				report.append("%d sans-abri devenus des ménages d'une personne à l'état « Rue »" % nb)
			_citizens.update_homeless()
	await _souffler()
	if _social:   # I-07-02 : sans section, aucun lien et amorçage de 3 jours (étape 10)
		_social.load_data(data.get("social", {}) if data.get("social") is Dictionary else {})
	await _souffler()
	if _satisf:   # I-07-01 : sans section, dimensions nouvelles prises à leur cible au premier jour
		_satisf.load_data(data.get("satisfaction", {}) if data.get("satisfaction") is Dictionary else {})
	await _souffler()
	if _environ:   # I-07-05 : sans section « env », air à l'équilibre, sols et eau estimés (05_07 §L)
		_environ.load_data(data.get("env", {}) if data.get("env") is Dictionary else {})
	await _souffler()
	if _climate:   # I-07-04 : sans section « climat », la météo simulée repart au prochain jour
		_climate.load_data(data.get("climat", {}) if data.get("climat") is Dictionary else {})
	await _souffler()
	if _policies:   # I-08-02 (étape 12) : sans section « politiques », contrats convertis en politiques « contrat »
		_policies.load_data(data.get("politiques", {}) if data.get("politiques") is Dictionary else {}, data.get("contracts", []) if data.get("contracts") is Array else [])
		_contracts.clear()
		if _environ:
			for q in _policies.quarters_with("bassins"):
				_environ.set_retention(int(q), true)
	await _souffler()
	if _gov:   # I-08-03 (étape 12) : sans section « gouvernance », 30 jours sans fin de partie ; mois négatifs repris
		var gd: Dictionary = data.get("gouvernance", {}) if data.get("gouvernance") is Dictionary else {}
		_neg_months = int(gd.get("neg", 0))
		_gov.load_data(gd, _neg_months)
	await _souffler()
	if _politics:   # I-08-04 (étape 12) : sans section « politique », partis créés, premier scrutin un mandat après le chargement
		_politics.load_data(data.get("politique", {}) if data.get("politique") is Dictionary else {})
	await _souffler()
	if _logistics:   # I-06-04 : sans section « logistique », stocks posés au premier jour
		_logistics.load_data(data.get("logistique", {}) if data.get("logistique") is Dictionary else {})
	await _souffler()
	if _mobility:   # I-06-01 : sans section « mobilite », voitures tirées au premier jour (étape 9)
		_mobility.load_data(data.get("mobilite", {}) if data.get("mobilite") is Dictionary else {})
	await _souffler()
	if _demography:   # I-02-03 : clé facultative, absente des fichiers d'avant
		_demography.load_data(data.get("demo", {}) if data.get("demo") is Dictionary else {})
	# I-02-02 : demande d'installation ; avant, la clé « residents » tenait la population
	# (même flux d'attractivité), reprise comme demande.
	_settle_demand = float(data.get("settle_demand", data.get("residents", -1.0)))
	# Phase 5 : déchets et eaux usées (délai de grâce posé par la migration 9 → 10 ; garde
	# si la valeur manque).
	_net_grace = int(data.get("grace", -1))
	if _net_grace < 0:
		_net_grace = _day_index() + NET_GRACE_DAYS
	await _souffler()
	_on_roads_changed()
	# I-02-02 : les effets recalculés ici (clientèle des commerces, occupation des logements)
	# lisent _pop ; c'est celle de la ville chargée, pas celle de la partie d'avant.
	_pop = _citizens.total() if _citizens and _citizens.n_pers > 0 else int(float(data.get("pop", 0)))
	# I-02-04b (D-33 A, D-34 A) : le résultat du chargement ne dépend que du fichier. Valeurs
	# dérivées de la partie d'avant remises à zéro (santé et chômage moyens, interpellations
	# récentes, non sauvegardées), puis statistiques avant les effets : ceux-ci lisent la capacité
	# des logements et le chômage, que _compute_stats calcule. Statistiques refaites ensuite.
	_sick_avg = 0.0
	_unemployment = 0.0
	_q_relief.fill(0.0)
	await _souffler()
	_compute_stats()
	_pop = _citizens.total() if _citizens and _citizens.n_pers > 0 else int(float(data.get("pop", 0)))
	_fx_loading = true    # D-39 A : durées de trajet à la vitesse par défaut (pas le trafic d'avant)
	await _effets_en_tranches()
	# I-09-02 (D-269) : seconde passe. La première pose les sources d'air avant l'étape des réseaux
	# et lit donc la charge électrique de la partie d'avant (power_factor) ; la seconde lit celle
	# de la ville chargée. Le résultat du chargement ne dépend plus que du fichier.
	await _effets_en_tranches()
	_fx_loading = false
	await _souffler()
	if _citizens:
		_citizens.sign_missing_leases()   # I-04-05 (D-122 A) : après la valeur foncière de cette ville
	# Satisfaction : celle du fichier est remise après les calculs du chargement. Elle a été
	# calculée avec l'état complet de la partie (population, trajets, stationnement, emplois),
	# que le chargement ne reconstruit pas tout de suite : recalculée ici, elle reprenait des
	# valeurs de la partie d'avant (constat de I-01-07, §4.3). Le calcul normal la reprend ensuite.
	for e in data.buildings:
		if e.has("st") and _bld.has(int(e.bid)):
			_bld[int(e.bid)].sat = clampf(float(e.st), 0.0, 1.0)
	if _settle_demand < 0.0:   # ancienne sauvegarde : logements considérés comme pleins
		_settle_demand = 1e9
	await _souffler()
	_compute_stats()
	_update_street()
	await _souffler()
	_place_camps()   # campements de la ville chargée (pas de l'ancienne)
	# I-02-04b (D-35 A) : horloge calée sur le jour sauvegardé (clock.day, écrit par _day_index),
	# déjà traité ; le jour suivant est le premier joué, sans jour sauté. D-36 A : heure du jour
	# de la ville chargée.
	_clock.cale(_day_index())
	_update_hour()
	var rngs = data.registry.get("rng", {})
	if rngs is Dictionary:
		_registry.load_rng_states(rngs)   # format 11 : le hasard reprend exactement où il était (P7-D3)
	_load_report = report
	for l in report:
		print("Chargement de l'emplacement %d : %s" % [slot, l])
	if _ev and not (rep.lines as Array).is_empty():
		_ev.post("info", "Chargement : " + " ; ".join(rep.lines))
	process_mode = Node.PROCESS_MODE_INHERIT
	_booted = true   # venue de la planète : première carte de cette scène
	if loading:
		_loading.finish()
	var suite := ""
	if int(mig.from) < SAVE_VERSION:
		suite += " — ancienne sauvegarde (format %d) convertie" % int(mig.from)
	if not (rep.lines as Array).is_empty():
		suite += " — %d réparation(s), voir le journal" % (rep.lines as Array).size()
	_show_toast("Ville chargée (%d bâtiments)%s" % [_bld.size(), suite])
	_auto_start()
	return true


# --- Interface ---------------------------------------------------------------------

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	_ui_layer = layer
	layer.layer = 124
	add_child(layer)
	_theme = _make_theme()
	_hud_root = Control.new()
	_hud_root.name = "HUD"
	_hud_root.theme = _theme
	_hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_hud_root)
	var root := _hud_root

	# --- Barre du haut : menu, ville et date, argent, population, moral, demande, vitesse.
	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", _panel_style(Color(0.024, 0.031, 0.047, 0.86), 0))
	top.anchor_right = 1.0
	top.offset_bottom = 108
	root.add_child(top)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 26)
	top.add_child(bar)
	var menu_b := _make_button("Menu", 150.0, false)
	menu_b.pressed.connect(func(): _ui.open_pause())
	bar.add_child(menu_b)
	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", 0)
	bar.add_child(who)
	_hud_city = _label(30, false)
	who.add_child(_hud_city)
	_hud_date = _label(22, false)
	_hud_date.modulate = Color(1, 1, 1, 0.7)
	who.add_child(_hud_date)
	bar.add_child(_spacer())
	_hud_money = _label(32, false)
	bar.add_child(_hud_money)
	_hud_net = _label(24, false)
	bar.add_child(_hud_net)
	_hud_pop = _label(24, false)
	bar.add_child(_hud_pop)
	_hud_sat = _label(24, false)
	bar.add_child(_hud_sat)
	# Demande R C B I A : petites jauges verticales.
	var dem := HBoxContainer.new()
	dem.add_theme_constant_override("separation", 6)
	dem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(dem)
	for z in range(1, 6):
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pb := ProgressBar.new()
		pb.min_value = 0
		pb.max_value = 100
		pb.show_percentage = false
		pb.fill_mode = ProgressBar.FILL_BOTTOM_TO_TOP
		pb.custom_minimum_size = Vector2(22, 56)
		pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fill := StyleBoxFlat.new()
		var zc: Color = ZONE_COLORS[z]
		fill.bg_color = Color(zc.r, zc.g, zc.b, 1.0)
		fill.set_corner_radius_all(4)
		pb.add_theme_stylebox_override("fill", fill)
		col.add_child(pb)
		var l := _label(18, false)
		l.text = ZONE_SHORT[z]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)
		dem.add_child(col)
		_demand_bars[z] = pb
	for spd in SPEEDS:
		var b := _make_button("II" if spd <= 0.0 else "x%d" % int(spd), 78.0, true)
		b.pressed.connect(_set_speed.bind(spd))
		bar.add_child(b)
		_speed_buttons[spd] = b

	# --- Notification (sous la barre du haut).
	_toast_panel = PanelContainer.new()
	_toast_panel.add_theme_stylebox_override("panel", _sbox(Color(0.024, 0.031, 0.047, 0.9), 999, UI_LINE, 16))
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_right = 0.5
	_toast_panel.offset_left = -560
	_toast_panel.offset_right = 560
	_toast_panel.offset_top = 118
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_toast_panel)
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 14)
	trow.alignment = BoxContainer.ALIGNMENT_CENTER
	trow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_child(trow)
	_toast_icon = TextureRect.new()
	_toast_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_toast_icon.custom_minimum_size = Vector2(30, 30)
	trow.add_child(_toast_icon)
	_toast = _label(25, false)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_toast.custom_minimum_size.x = 1120 - 32 - 30 - 14   # largeur fixe : le retour à la ligne ne gonfle pas la hauteur
	trow.add_child(_toast)

	# --- Panneau « Infos » (statistiques détaillées), repliable, à gauche.
	_info_panel = PanelContainer.new()
	_info_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.06, 0.07, 0.09, 0.8), 16))
	_info_panel.offset_left = 18
	_info_panel.offset_top = 122
	_info_panel.offset_right = 900
	_info_panel.visible = false
	_info_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_info_panel)
	_stats_label = _label(22, false)
	_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats_label.custom_minimum_size = Vector2(860, 0)
	_info_panel.add_child(_stats_label)

	# --- Colonne de droite : vues, budget, infos, météo, flânerie.
	var side := VBoxContainer.new()
	side.anchor_left = 1.0
	side.anchor_right = 1.0
	side.offset_left = -238
	side.offset_right = -18
	side.offset_top = 122
	side.add_theme_constant_override("separation", 10)
	root.add_child(side)
	# « Gestion » remplace Budget et Infos : tableau de bord complet (gestion.gd).
	var gb := _make_button("Gestion", 220.0, false)
	gb.pressed.connect(func(): _gestion.open())
	_accent_button(gb)
	side.add_child(gb)
	_budget_button = gb
	_view_button = _make_button("Vue : Normal", 220.0, false)
	_view_button.pressed.connect(_toggle_view_menu)
	side.add_child(_view_button)
	var wb := _make_button("Météo", 220.0, false)
	wb.pressed.connect(func(): _weather.cycle())
	side.add_child(wb)
	var fb := _make_button("Flânerie", 220.0, false)
	fb.pressed.connect(func(): _ui.enter_flanerie())
	side.add_child(fb)
	_flan_button = fb
	var ub := _make_button("Annuler", 220.0, false)
	ub.pressed.connect(_undo_last)
	side.add_child(ub)
	_advice_button = _make_button("Conseils", 220.0, false)
	_advice_button.pressed.connect(func(): _ui.toggle_advice())
	side.add_child(_advice_button)
	_side_col = side   # missions.gd y ajoute « Missions » et « Journal »
	side.add_theme_constant_override("separation", 6)
	var side_icons := ["gestion", "layers", "weather", "walk", "undo", "bulb"]
	var si := 0
	for c in side.get_children():
		(c as Button).custom_minimum_size.y = 62   # 9 boutons : la colonne tient au-dessus de la barre d'outils
		(c as Button).alignment = HORIZONTAL_ALIGNMENT_LEFT
		if si < side_icons.size():
			_fx.set_icon(c as Button, side_icons[si], 28)
		si += 1
	# Menu déroulant des vues (à gauche de la colonne), animé à l'ouverture.
	_view_menu = PanelContainer.new()
	_view_menu.add_theme_stylebox_override("panel", _sbox(Color(0.024, 0.031, 0.047, 0.95), 21, UI_LINE, 12))
	_view_menu.anchor_left = 1.0
	_view_menu.anchor_right = 1.0
	_view_menu.offset_left = -238 - 18 - 330
	_view_menu.offset_right = -238 - 18
	_view_menu.offset_top = 122
	_view_menu.visible = false
	root.add_child(_view_menu)
	var vlist := VBoxContainer.new()
	vlist.add_theme_constant_override("separation", 4)
	_view_menu.add_child(vlist)
	for vi in VIEWS.size():
		var vb := _make_button(VIEWS[vi], 300.0, true)
		vb.custom_minimum_size.y = 56
		vb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		vb.add_theme_font_size_override("font_size", 21)
		vb.pressed.connect(_pick_view.bind(vi))
		vlist.add_child(vb)
	_fx.register_panel(_view_menu, "right", vlist)
	_fx.set_icon(menu_b, "menu", 28)
	# Infobulles (PC) : raccourcis clavier.
	menu_b.tooltip_text = "Menu pause   [Échap]"
	gb.tooltip_text = "Tableau de bord de gestion   [G]"
	_view_button.tooltip_text = "Vues thématiques   [V : vue suivante]"
	wb.tooltip_text = "Changer la météo"
	fb.tooltip_text = "Se promener dans la ville (ZQSD pour marcher, bouton de souris tenu pour regarder)"
	ub.tooltip_text = "Annuler la dernière action   [Ctrl+Z]"
	_advice_button.tooltip_text = "Conseils   [Tab]"
	for spd in _speed_buttons.keys():
		_speed_buttons[spd].tooltip_text = "Pause   [Espace]" if spd <= 0.0 else "Vitesse x%d   [F%d]" % [int(spd), SPEEDS.find(spd)]

	# Coût de l'action en cours, au-dessus des options d'outil.
	_cost_panel = PanelContainer.new()
	_cost_panel.anchor_left = 0.5
	_cost_panel.anchor_right = 0.5
	_cost_panel.anchor_top = 1.0
	_cost_panel.anchor_bottom = 1.0
	_cost_panel.offset_left = -300
	_cost_panel.offset_right = 300
	_cost_panel.offset_top = -300
	_cost_panel.offset_bottom = -236
	_cost_panel.visible = false
	_cost_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_cost_panel)
	_cost_label = _label(28, false)
	_cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cost_panel.add_child(_cost_label)
	_build_markers()

	# --- Barre d'outils du bas (défilable si l'écran est étroit).
	var dock := PanelContainer.new()
	dock.add_theme_stylebox_override("panel", _panel_style(Color(0.06, 0.07, 0.09, 0.85), 0))
	dock.anchor_top = 1.0
	dock.anchor_bottom = 1.0
	dock.anchor_right = 1.0
	dock.offset_top = -108
	root.add_child(dock)
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dock.add_child(scroll)
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 8)
	scroll.add_child(tools)
	for t in TOOL_NAMES.size():
		var b := _make_button(TOOL_NAMES[t], 138.0, true)
		if t >= Tool.RES and t <= Tool.AGRI:
			var zc: Color = ZONE_COLORS[t - Tool.RES + 1]
			var line := StyleBoxFlat.new()   # liseré de la couleur de la zone
			line.bg_color = Color(0.13, 0.15, 0.19, 0.95)
			line.border_width_bottom = 6
			line.border_color = Color(zc.r, zc.g, zc.b)
			line.set_corner_radius_all(12)
			b.add_theme_stylebox_override("normal", line)
		b.pressed.connect(_set_tool.bind(t))
		b.custom_minimum_size.y = 84
		b.add_theme_font_size_override("font_size", 21)
		_fx.set_icon(b, ["camera", "road", "home", "shop", "office", "factory", "farm", "eraser", "service", "park", "bus"][t], 30, true)
		tools.add_child(b)
		_tool_buttons[t] = b
		b.tooltip_text = "%s   [%s]" % [PC_TOOL_HINTS[t], PC_TOOL_KEYS[t]]

	# --- Rangées secondaires (au-dessus de la barre d'outils, selon l'outil).
	var road_row := _make_sub_row(layer, Tool.ROAD)
	for t in [R_STREET, R_AVENUE, R_HIGHWAY, R_ONEWAY, R_ROUNDABOUT]:
		var label: String = "%s  %d €" % [ROAD_NAMES[t], ROAD_COST[t]] if t != R_ONEWAY else "%s  %d €/case" % [ROAD_NAMES[t], ROAD_COST[t]]
		var b := _make_button(label, 230.0 if t < R_ONEWAY else 260.0, true)
		b.pressed.connect(_set_road_type.bind(t))
		road_row.add_child(b)
		_road_buttons[t] = b
	_set_road_type(R_STREET)
	# Densité des zones : une rangée par outil de zone (mêmes trois choix partout).
	for t in range(Tool.RES, Tool.AGRI + 1):
		var drow := _make_sub_row(layer, t)
		for d in 3:
			var label: String = DENS_NAMES[d] if t != Tool.AGRI else ["Maraîchage", "Céréales", "Intensive"][d]
			var db := _make_button("%s\n%d €/case" % [label, int(round(COST_ZONE * float(DENS_ZONE_COST[d])))], 210.0, true)
			db.add_theme_font_size_override("font_size", 22)
			db.pressed.connect(_set_density.bind(d))
			drow.add_child(db)
			_dens_buttons.append([d, db])
	_set_density(0)
	for pair in [[Tool.SERVICE, SERVICES], [Tool.LEISURE, LEISURE]]:
		var row := _make_sub_row(layer, pair[0])
		for k in pair[1]:
			var cost: int = SVC[k].cost
			var b := _make_button("%s\n%s €" % [SVC[k].name, _fmt(cost)], 150.0, true)
			b.add_theme_font_size_override("font_size", 22)
			b.pressed.connect(_set_service.bind(k))
			row.add_child(b)
			_svc_buttons[k] = b
	_set_service(S_POWER)
	_refresh_locks()
	var bus_row := _make_sub_row(layer, Tool.BUSLINE)
	var nl := _make_button("Nouvelle ligne", 260.0, false)
	nl.pressed.connect(func(): _fleet.new_line())
	bus_row.add_child(nl)
	var dl := _make_button("Supprimer la ligne", 300.0, false)
	dl.pressed.connect(func(): _fleet.delete_line())
	bus_row.add_child(dl)
	# I-06-02 (05_05 §C.5) : nombre de bus et tarif de la ligne en cours.
	for r in [["Bus −", "buses", -1], ["Bus +", "buses", 1], ["Tarif −", "fare", -0.5], ["Tarif +", "fare", 0.5]]:
		var lb := _make_button(r[0], 150.0, false)
		lb.pressed.connect(_line_setting.bind(str(r[1]), float(r[2])))
		bus_row.add_child(lb)

	# Bouton de carte conservé hors écran (les cartes se choisissent dans le menu).
	_map_button = _make_button("Carte : " + _map_name(), 220.0, false)


func _line_setting(what: String, d: float) -> void:
	var li: int = _fleet.cur_line
	if li < 0 or li >= _fleet.lines.size():
		_show_toast("Choisissez d'abord une ligne")
		return
	var l: Dictionary = _fleet.lines[li]
	if what == "buses":
		_fleet.set_buses(li, int(l.get("buses", 1)) + int(d))
		_show_toast("Ligne %d : %d bus demandés%s" % [li + 1, int(l.buses), " (conducteurs ou bus insuffisants)" if _fleet.buses_capped else ""])
	else:
		_fleet.set_fare(li, float(l.get("fare", _fleet.FARE_DEFAULT)) + d)
		_show_toast("Ligne %d : %s" % [li + 1, "gratuite" if float(l.fare) <= 0.0 else "%s € par trajet" % String.num(float(l.fare), 2)])


## Thème commun de l'interface : panneaux sombres translucides, boutons arrondis, accent bleu.
func _make_theme() -> Theme:
	var th := Theme.new()
	th.default_font_size = 26
	var mk := func(bg: Color, border: Color) -> StyleBoxFlat:
		var st := StyleBoxFlat.new()
		st.bg_color = bg
		st.set_corner_radius_all(14)
		st.set_border_width_all(2)
		st.border_color = border
		st.set_content_margin_all(10)
		return st
	th.set_stylebox("normal", "Button", mk.call(Color(UI_BTN, 0.95), UI_LINE))
	th.set_stylebox("hover", "Button", mk.call(UI_BTN.lightened(0.08), UI_LINE.lightened(0.15)))
	th.set_stylebox("pressed", "Button", mk.call(UI_ACCENT, UI_ACCENT))
	th.set_stylebox("hover_pressed", "Button", mk.call(UI_ACCENT.lightened(0.08), UI_ACCENT))
	th.set_stylebox("disabled", "Button", mk.call(Color(0.07, 0.08, 0.1, 0.8), Color(1, 1, 1, 0.04)))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", UI_TEXT)
	th.set_color("font_pressed_color", "Button", Color.WHITE)
	th.set_color("font_hover_color", "Button", Color.WHITE)
	th.set_color("font_hover_pressed_color", "Button", Color.WHITE)
	th.set_color("font_disabled_color", "Button", Color(0.5, 0.53, 0.58))
	th.set_color("font_color", "Label", UI_TEXT)
	th.set_stylebox("panel", "PanelContainer", _panel_style(UI_BG, 24))
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.08)
	bg.set_corner_radius_all(4)
	th.set_stylebox("background", "ProgressBar", bg)
	th.set_stylebox("normal", "LineEdit", mk.call(UI_CARD, UI_LINE))
	th.set_stylebox("focus", "LineEdit", mk.call(UI_CARD, UI_ACCENT))
	th.set_color("font_color", "LineEdit", UI_TEXT)
	# Infobulles (PC).
	th.set_stylebox("panel", "TooltipPanel", _sbox(Color(0.024, 0.031, 0.047, 0.96), 10, UI_LINE, 10))
	th.set_color("font_color", "TooltipLabel", UI_TEXT)
	th.set_font_size("font_size", "TooltipLabel", 20)
	return th


func _update_ui(dt: float) -> void:
	_update_toast(dt)
	# Les textes ne changent pas à chaque image : 4 mises à jour par seconde suffisent
	# (la mise en forme et le recalcul des libellés coûtent cher).
	if Engine.get_process_frames() % 15 != 0:
		return
	var traffic := ""
	if _sim and _sim.vehicle_count() > 0:
		traffic = "\nTrafic : %d km/h moy.   %d %% à l'arrêt   %d livraisons" % [
			int(_sim.stat_avg_speed * 3.6), int(_sim.stat_stopped * 100.0), _fleet.deliveries if _fleet else 0]
	if _info_panel.visible:
		_fill_stats(traffic)
	for z in _demand_bars.keys():
		_demand_bars[z].value = maxf(_demand[z], 0.0) * 100.0
	_hud_city.text = "%s · %s" % [_city_name, MILESTONES[_milestone][0]]
	var meteo: String = _climate.banner(_hour) if _climate else ""   # I-07-04 : température, ciel, vent
	_hud_date.text = _date_text() + ("  ·  " + meteo if meteo != "" else "")
	_fx.count(_hud_money, float(_hud_shown.get("m", _money)), _money, func(v: float) -> String: return "%s €" % _fmt(int(v)))
	_hud_shown["m"] = _money
	_hud_money.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4) if _money < 0.0 else Color(0.93, 0.95, 0.98))
	_hud_money.tooltip_text = ""
	_hud_net.text = "%s%s €/mois" % ["+" if _last_net >= 0.0 else "", _fmt(int(_last_net))]
	_hud_net.add_theme_color_override("font_color", UI_GOOD if _last_net >= 0.0 else UI_BAD)
	_fx.count(_hud_pop, float(_hud_shown.get("p", _pop)), float(_pop), func(v: float) -> String: return "%s hab." % _fmt(int(v)))
	_hud_shown["p"] = _pop
	_hud_sat.text = "Moral %d %%" % int(_avg_sat * 100.0)
	if _satisf and Engine.get_process_frames() % 30 == 0:   # I-07-01 : les sept dimensions en infobulle
		var tip := "Moral : moyenne des logements habités.\n"
		for k in 7:
			tip += "\n%s : %d %%" % [_satisf.NAMES[k], int(round(100.0 * float(_satisf.city[k])))]
		_hud_sat.tooltip_text = tip
	_hud_sat.add_theme_color_override("font_color", UI_GOOD if _avg_sat >= 0.55 else (UI_WARN if _avg_sat >= 0.35 else UI_BAD))
	_update_markers()
	if Engine.get_process_frames() % 60 == 0:
		var adv := _advice()
		var urgent := adv.size() - (1 if adv[0][1] == null and adv.size() == 1 and String(adv[0][0]).begins_with("Tout") else 0)
		_advice_button.text = "Conseils (%d)" % urgent if urgent > 0 else "Conseils"


## Statistiques détaillées (panneau « Infos »).
func _fill_stats(traffic: String) -> void:
	_stats_label.text = "Budget : %s €  (%s / mois)\nPopulation : %d   Emplois : %d   Nourriture : %d\nÉlectricité : %d / %d   Eau : %d / %d   Satisfaction : %d %%\nBâtiments : %d   Véhicules : %d   Outil : %s%s" % [
		_fmt(int(_money)), ("+" if _last_net >= 0.0 else "") + _fmt(int(_last_net)),
		_pop, _jobs, _food, _power_use, _power_cap, _water_use, _water_cap, int(_avg_sat * 100.0),
		_bld.size(), _sim.vehicle_count() if _sim else 0, TOOL_NAMES[_tool], traffic]
	var next := ""
	if _milestone + 1 < MILESTONES.size():
		next = " — %s / %s hab. pour « %s »" % [_fmt(_pop), _fmt(int(MILESTONES[_milestone + 1][1])), MILESTONES[_milestone + 1][0]]
	_stats_label.text += "\nPalier : %s%s\nCriminalité %d %%   Malades %d %%   Diplômés %d   Desserte bus %d %%" % [
		MILESTONES[_milestone][0], next, int(_crime_avg * 100), int(_sick_avg * 100), _educated, int(_transit_avg * 100)]
	_stats_label.text += "\n%s   Chômage %d %%   Postes vacants %d %%   Trajet moyen %d min   Logements occupés %d %%" % [
		_date_text(), int(_unemployment * 100), int(_vacancy * 100), int(_commute_avg),
		int(100.0 * _pop / maxf(1.0, float(_housing)))]
	if _citizens:
		_stats_label.text += "\nDehors : %d à pied, %d en voiture, %d en bus   Au travail %d   En sortie %d   Sans-abri %d (rue %d)" % [
			_citizens.walkers, _citizens.drivers, _citizens.riders, _citizens.at_work, _citizens.at_fun, int(_homeless), _street]
	if not _events.is_empty():
		_stats_label.text += "\n» " + _events[0]


func _update_toast(dt: float) -> void:
	if _toast_t > 0.0:
		_toast_t -= dt
		if _toast_t <= 0.0:
			_toast.text = ""
			if _toasts.is_empty():
				if _toast_panel:
					_toast_panel.visible = false
			else:
				_show_toast(_toasts.pop_front())


func _make_sub_row(_layer: CanvasLayer, tool: int) -> HBoxContainer:
	var panel := PanelContainer.new()
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 18.0
	panel.offset_top = -222.0
	panel.offset_bottom = -116.0
	panel.visible = false
	_hud_root.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)
	_sub_rows[tool] = panel
	_fx.register_panel(panel, "up", row)
	return row


func _set_road_type(t: int) -> void:
	_road_type = t
	for k in _road_buttons.keys():
		_road_buttons[k].button_pressed = k == t
	if _tool == Tool.ROAD:
		if t == R_ONEWAY:
			_show_toast("Sens unique : glissez le long d'une rue dans le sens voulu (40 €/case). Glisser dans l'autre sens l'inverse ; glisser deux fois dans le même sens rend le double sens.")
		elif t == R_ROUNDABOUT:
			_show_toast("Rond-point : cliquez sur un carrefour (1 500 €). On cède le passage aux voitures déjà engagées. Recliquez pour le retirer.")
		else:
			var hint: String = ["", "dessert les bâtiments", "plus rapide, 2 voies par sens, terre-plein planté", "très rapide, 2 voies par sens, sans accès riverain, bruyante"][t]
			_show_toast("%s : %d €/case (pont x%d) — %s" % [ROAD_NAMES[t], ROAD_COST[t], BRIDGE_MUL, hint])


func _set_density(d: int) -> void:
	_density = d
	for pair in _dens_buttons:
		pair[1].button_pressed = int(pair[0]) == d
	if _tool >= Tool.RES and _tool <= Tool.AGRI:
		var hint: String = ["maisons et petits bâtiments, 1 à 2 étages, loyers modérés", "immeubles de 3 à 6 étages, loyers moyens",
			"tours et grands ensembles modernes, loyers élevés (plus de services nécessaires)"][d]
		hint += " — re-zoner un quartier existant le fait passer à la génération suivante, une étape à la fois"
		_show_toast("Zone %s : %s" % [DENS_NAMES[d], hint])


func _set_service(k: int) -> void:
	_svc_type = k
	for key in _svc_buttons.keys():
		_svc_buttons[key].button_pressed = key == k
	if _tool == Tool.SERVICE or _tool == Tool.LEISURE:
		_show_toast("%s : %s €, entretien %s €/mois" % [SVC[k].full, _fmt(SVC[k].cost), _fmt(SVC[k].upkeep)])


func _set_tool(t: int) -> void:
	_tool = t
	_cancel_drag()
	for k in _sub_rows.keys():
		_sub_rows[k].visible = k == t
	if t == Tool.BUSLINE:
		_show_toast("Cliquez sur une route pour ajouter ou retirer un arrêt de la ligne en cours")
	if t == Tool.SERVICE and not (_svc_type in SERVICES):
		_set_service(S_POWER)
	elif t == Tool.LEISURE and not (_svc_type in LEISURE):
		_set_service(S_PARK)
	for k in _tool_buttons.keys():
		_tool_buttons[k].button_pressed = k == t


## Démolition depuis la fiche d'un bâtiment (annulable, coût de démolition).
func _demolish(id: int) -> void:
	if not _bld.has(id):
		return
	if not _pay(COST_ERASE, "démolition"):
		return
	var b: Dictionary = _bld[id]
	var rec := _undo_begin("démolition", COST_ERASE)
	_undo_keep_building(rec, id)
	_remove_building(id)
	_undo_push(rec)
	if int(b.kind) == S_BUS:
		_fleet.rebuild()
	_on_zones_changed()
	_compute_effects()
	_show_toast("Bâtiment démoli (−%d €) — « Annuler » le reconstruit" % COST_ERASE)


func _toggle_view_menu() -> void:
	_view_menu.visible = not _view_menu.visible
	var list := _view_menu.get_child(0)
	for i in list.get_child_count():
		(list.get_child(i) as Button).button_pressed = i == _view


func _pick_view(i: int) -> void:
	_view = i
	_view_button.text = "Vue : " + VIEWS[i]
	_update_view()
	_view_menu.visible = false
	_show_toast("Vue « %s » — « Vue » ou V pour en changer" % VIEWS[i] if i > 0 else "Vue normale")


func _set_speed(spd: float) -> void:
	_sim_speed = spd
	day_speed = spd
	if _sim:
		_sim.sim_speed = spd
	for k in _speed_buttons.keys():
		_speed_buttons[k].button_pressed = is_equal_approx(k, spd)


# --- Souris et clavier (PC Windows) ----------------------------------------------
# Ajouté au portage Windows (livraison F0). Le code tactile ci-dessus reste en place, non
# maintenu. Les raccourcis sont des actions de la carte des entrées : ils sont déclarés ici
# s'ils n'existent pas, et peuvent être redéfinis dans Projet > Paramètres > Contrôles.
# « p » = touche physique (même position en AZERTY et en QWERTY : ZQSD = WASD),
# « l » = touche logique (la lettre imprimée), « c » = logique avec Ctrl.

const PC_KEYS := {
	"cite_cam_avant": [["p", KEY_W], ["p", KEY_UP]],
	"cite_cam_arriere": [["p", KEY_S], ["p", KEY_DOWN]],
	"cite_cam_gauche": [["p", KEY_A], ["p", KEY_LEFT]],
	"cite_cam_droite": [["p", KEY_D], ["p", KEY_RIGHT]],
	"cite_pivot_gauche": [["p", KEY_Q]],
	"cite_pivot_droite": [["p", KEY_E]],
	"cite_zoom_avant": [["l", KEY_KP_ADD], ["l", KEY_PLUS], ["l", KEY_EQUAL], ["l", KEY_PAGEUP]],
	"cite_zoom_arriere": [["l", KEY_KP_SUBTRACT], ["l", KEY_MINUS], ["l", KEY_PAGEDOWN]],
	"cite_echap": [["l", KEY_ESCAPE]],
	"cite_annuler": [["c", KEY_Z]],
	"cite_pause": [["l", KEY_SPACE]],
	"cite_vitesse_1": [["l", KEY_F1]],
	"cite_vitesse_2": [["l", KEY_F2]],
	"cite_vitesse_3": [["l", KEY_F3]],
	"cite_vitesse_4": [["l", KEY_F4]],
	"cite_gestion": [["l", KEY_G]],
	"cite_journal": [["l", KEY_J]],
	"cite_missions": [["l", KEY_M]],
	"cite_vue": [["l", KEY_V]],
	"cite_conseils": [["l", KEY_TAB]],
	"cite_flanerie_cinema": [["l", KEY_C]],
	"cite_courir": [["l", KEY_SHIFT]],
	"cite_outil_1": [["p", KEY_1], ["p", KEY_KP_1]],
	"cite_outil_2": [["p", KEY_2], ["p", KEY_KP_2]],
	"cite_outil_3": [["p", KEY_3], ["p", KEY_KP_3]],
	"cite_outil_4": [["p", KEY_4], ["p", KEY_KP_4]],
	"cite_outil_5": [["p", KEY_5], ["p", KEY_KP_5]],
	"cite_outil_6": [["p", KEY_6], ["p", KEY_KP_6]],
	"cite_outil_7": [["p", KEY_7], ["p", KEY_KP_7]],
	"cite_outil_8": [["p", KEY_8], ["p", KEY_KP_8]],
	"cite_outil_9": [["p", KEY_9], ["p", KEY_KP_9]],
	"cite_outil_10": [["p", KEY_0], ["p", KEY_KP_0]],
	"cite_outil_11": [["l", KEY_L]],
}
## Raccourci affiché dans l'infobulle de chaque outil (même ordre que Tool).
const PC_TOOL_KEYS := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "L"]
const PC_TOOL_HINTS := [
	"Caméra : glisser pour se déplacer, clic sur un bâtiment pour sa fiche, double clic pour zoomer",
	"Route : cliquer-glisser pour tracer ; clic droit annule le tracé",
	"Zone résidentielle : cliquer-glisser pour zoner",
	"Zone commerciale : cliquer-glisser pour zoner",
	"Zone de bureaux : cliquer-glisser pour zoner",
	"Zone industrielle : cliquer-glisser pour zoner",
	"Zone agricole : cliquer-glisser pour zoner",
	"Effacer : cliquer-glisser sur ce qu'il faut démolir",
	"Service public : cliquer pour poser (aperçu au survol)",
	"Loisirs : cliquer pour poser (aperçu au survol)",
	"Lignes de bus : cliquer sur une route pour ajouter ou retirer un arrêt",
]
const PC_DRAG_PX := 5.0        # au-delà, un clic devient un glisser
const PC_ROT_MOUSE := 0.006    # radians par pixel (clic milieu)
const PC_ROT_KEYS := 1.8       # radians par seconde (A / E)
const PC_PAN_KEYS := 1.1       # distance de caméra parcourue par seconde (ZQSD)
const PC_ZOOM_KEYS := 1.6      # facteur de zoom logarithmique par seconde (+ / −)

var _pc_left := false
var _pc_left_pos := Vector2.ZERO
var _pc_left_moved := false
var _pc_right := false
var _pc_right_pos := Vector2.ZERO
var _pc_right_moved := false
var _pc_mid := false
var _pc_look := 0               # boutons tenus pour regarder en Flânerie
var _pc_hover_key := ""
var _pc_speed_before := 1.0


## Déclare les raccourcis absents de la carte des entrées.
func _setup_input_map() -> void:
	for action in PC_KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for k in PC_KEYS[action]:
			var ev := InputEventKey.new()
			if k[0] == "p":
				ev.physical_keycode = k[1]
			else:
				ev.keycode = k[1]
				ev.ctrl_pressed = k[0] == "c"
			InputMap.action_add_event(action, ev)


## Un écran plein (menu, pause, paramètres, emplacements, confirmation) bloque la carte.
func _pc_modal_open() -> bool:
	if _ui == null:
		return true
	return _ui._menu.visible or _ui._pause.visible or _ui._settings.visible \
		or _ui._slots.visible or _ui._cf_shade.visible


func _pc_typing() -> bool:
	var f := get_viewport().gui_get_focus_owner()
	return f is LineEdit or f is TextEdit


## Point d'entrée, appelé au début de _unhandled_input. Renvoie vrai si l'événement est traité.
func _pc_input(event: InputEvent) -> bool:
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return false   # souris simulée par un écran tactile : laissée au code tactile
	if event is InputEventKey and event.is_action_pressed("cite_echap"):
		_pc_escape()
		return true
	if _pc_modal_open():
		return false
	if _flan and _flan.active:
		return _pc_flan_input(event)
	if event is InputEventKey:
		return _pc_key(event)
	if event is InputEventMouseButton:
		return _pc_mouse_button(event)
	if event is InputEventMouseMotion:
		return _pc_mouse_motion(event)
	return false


## Échap : ferme ce qui est ouvert, du plus récent au plus général ; sinon menu pause.
func _pc_escape() -> void:
	if _ui == null:
		return
	if _ui._cf_shade.visible:
		_ui._confirm_cancel()
	elif _ui._settings.visible:
		_ui._close_settings()
	elif _ui._slots.visible:
		_ui._close_slots()
	elif _ui._pause.visible:
		_ui.close_pause()
	elif _ui._menu.visible:
		if _ui._np.visible:
			_ui._show_main_menu()
	elif _flan and _flan.active:
		_pc_release_look()
		_ui.exit_flanerie()
	elif _dragging:
		_cancel_drag()
		_pc_left = false
	elif _view_menu.visible:
		_view_menu.visible = false
	elif _gestion and _gestion.visible_now():
		_gestion.close()
	elif _missions and (_missions._mis_panel.visible or _missions._jr_panel.visible):
		_missions._mis_panel.visible = false
		_missions._jr_panel.visible = false
	elif _ui._info.visible:
		_ui.hide_info()
	elif _ui._advice.visible:
		_ui.toggle_advice()
	elif _tool != Tool.CAMERA:
		_set_tool(Tool.CAMERA)
	else:
		_ui.open_pause()


func _pc_key(e: InputEventKey) -> bool:
	if not e.pressed or e.echo:
		return false
	if e.is_action_pressed("cite_annuler"):
		_undo_last()
	elif e.is_action_pressed("cite_pause"):
		if _sim_speed > 0.0:
			_pc_speed_before = _sim_speed
			_set_speed(0.0)
		else:
			_set_speed(_pc_speed_before)
	elif e.is_action_pressed("cite_gestion"):
		if _gestion.visible_now():
			_gestion.close()
		else:
			_gestion.open()
	elif e.is_action_pressed("cite_journal"):
		_missions.toggle_journal()
	elif e.is_action_pressed("cite_missions"):
		_missions.toggle_missions()
	elif e.is_action_pressed("cite_vue"):
		_pick_view((_view + 1) % VIEWS.size())
	elif e.is_action_pressed("cite_conseils"):
		_ui.toggle_advice()
	else:
		for i in 4:
			if e.is_action_pressed("cite_vitesse_%d" % (i + 1)):
				_set_speed(SPEEDS[i + 1])
				return true
		for t in TOOL_NAMES.size():
			if e.is_action_pressed("cite_outil_%d" % (t + 1)):
				if not _tool_buttons[t].disabled:
					_set_tool(t)
				return true
		return false
	return true


func _pc_mouse_button(e: InputEventMouseButton) -> bool:
	match e.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			if e.pressed:
				_zoomer(0.88)
			return true
		MOUSE_BUTTON_WHEEL_DOWN:
			if e.pressed:
				_zoomer(1.14)
			return true
		MOUSE_BUTTON_LEFT:
			if e.pressed:
				if e.double_click and _tool == Tool.CAMERA:
					# Double clic : zoom avant vers ce point (comme le double toucher).
					var gp = _ground_at(e.position)
					if gp != null:
						_goal_target = Vector3(gp.x, 0, gp.z)
						_zoomer(0.45)
					_ui.hide_info()
					_pc_left = false
					return true
				_pc_left = true
				_pc_left_pos = e.position
				_pc_left_moved = false
				if _tool != Tool.CAMERA:
					_tool_start(e.position)
			else:
				if not _pc_left:
					return true
				_pc_left = false
				if _tool != Tool.CAMERA:
					if _dragging:
						_tool_end()
					_pc_hover_key = ""
				elif not _pc_left_moved:
					# Clic sans glisser : fiche du bâtiment.
					var c := _cell_at(e.position)
					if c.x >= 0 and _lot[c.y * N + c.x] >= 0:
						_ui.show_info(_lot[c.y * N + c.x])
					else:
						_ui.hide_info()
			return true
		MOUSE_BUTTON_RIGHT:
			if e.pressed:
				_pc_right = true
				_pc_right_pos = e.position
				_pc_right_moved = false
			else:
				if _pc_right and not _pc_right_moved:
					# Clic droit court : annule le tracé en cours, sinon revient à la caméra.
					if _dragging:
						_cancel_drag()
						_pc_left = false
					elif _tool != Tool.CAMERA:
						_set_tool(Tool.CAMERA)
				_pc_right = false
			return true
		MOUSE_BUTTON_MIDDLE:
			_pc_mid = e.pressed
			return true
	return false


func _pc_mouse_motion(e: InputEventMouseMotion) -> bool:
	if _pc_right:
		if not _pc_right_moved and e.position.distance_to(_pc_right_pos) > PC_DRAG_PX:
			_pc_right_moved = true
		if _pc_right_moved:
			_pan(e.position - e.relative, e.position)
		return true
	if _pc_left and _tool == Tool.CAMERA:
		if not _pc_left_moved and e.position.distance_to(_pc_left_pos) > PC_DRAG_PX:
			_pc_left_moved = true
		if _pc_left_moved:
			_pan(e.position - e.relative, e.position)
		return true
	if _pc_mid:
		_goal_yaw -= e.relative.x * PC_ROT_MOUSE
		return true
	if _pc_left and _dragging:
		_tool_drag(e.position)
		return true
	_pc_hover(e.position)
	return false


## Survol : la case sous le curseur montre l'aperçu de l'outil avant le clic.
func _pc_hover(pos: Vector2) -> void:
	if _tool == Tool.CAMERA or _dragging:
		return
	var c := _cell_at(pos)
	var key := "%d,%d,%d,%d,%d,%d" % [c.x, c.y, _tool, _svc_type, _density, _road_type]
	if key == _pc_hover_key:
		return
	_pc_hover_key = key
	if c.x < 0:
		_clear_preview()
		return
	_drag_a = c
	_drag_b = c
	_update_preview_cells()


## Clavier en continu : ZQSD / flèches, A / E, + / −. Appelé avant _update_camera.
func _pc_camera_keys(dt: float) -> void:
	if _pc_modal_open() or _pc_typing() or Input.is_key_pressed(KEY_CTRL):
		return
	var mv := Input.get_vector("cite_cam_gauche", "cite_cam_droite", "cite_cam_avant", "cite_cam_arriere")
	if mv != Vector2.ZERO:
		var fwd := Vector3(-sin(_goal_yaw), 0.0, -cos(_goal_yaw))
		var right := Vector3(cos(_goal_yaw), 0.0, -sin(_goal_yaw))
		var lim := N * CELL * 0.5
		_goal_target = (_goal_target + (right * mv.x - fwd * mv.y) * _dist_cam * PC_PAN_KEYS * dt) \
			.clamp(Vector3(-lim, 0, -lim), Vector3(lim, 0, lim))
	_goal_yaw += Input.get_axis("cite_pivot_gauche", "cite_pivot_droite") * PC_ROT_KEYS * dt
	var z := Input.get_axis("cite_zoom_avant", "cite_zoom_arriere")
	if z != 0.0:
		_zoomer(exp(z * PC_ZOOM_KEYS * dt))


## Flânerie : bouton gauche ou droit tenu = regarder (souris capturée) ; C = cinéma ;
## la marche (ZQSD, Maj pour courir) est lue en continu par flanerie.gd.
func _pc_flan_input(e: InputEvent) -> bool:
	if e is InputEventKey:
		if e.is_action_pressed("cite_flanerie_cinema"):
			_ui._toggle_cinema()
			return true
		return false
	if e is InputEventMouseButton and (e.button_index == MOUSE_BUTTON_LEFT or e.button_index == MOUSE_BUTTON_RIGHT):
		_pc_look = maxi(_pc_look + (1 if e.pressed else -1), 0)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if _pc_look > 0 else Input.MOUSE_MODE_VISIBLE
		return true
	if e is InputEventMouseMotion and _pc_look > 0:
		_flan.look(e.relative * 0.75)
		return true
	return false


func _pc_release_look() -> void:
	_pc_look = 0
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## I-08-03 : section « gouvernance » (avec les mois de trésorerie négative, jusqu'ici non sauvegardés).
func _gov_save() -> Dictionary:
	if _gov == null:
		return {}
	var d: Dictionary = _gov.save_data()
	d["neg"] = _neg_months
	return d



# --- Rattrapage d'absence (I-09-01, 07_02 §9.2) ------------------------------------------------

const CATCHUP_MAX := 30          # jours au plus
const CATCHUP_SUMMARY := {"naissance": "naissance(s)", "deces": "décès", "arrivee": "arrivée(s) de ménages", "depart": "départ(s) de ménages",
	"entreprise_fermee": "fermeture(s) d'entreprises", "entreprise_ouverte": "ouverture(s) d'entreprises"}


## Un jour de jeu par minute d'absence depuis l'écriture de la sauvegarde chargée, 30 au plus.
func absence_days(now_unix: int = -1) -> int:
	if _saved_unix <= 0:
		return clampi(_catchup_left, 0, CATCHUP_MAX)
	var now := now_unix if now_unix >= 0 else int(Time.get_unix_time_from_system())
	@warning_ignore("integer_division")
	return clampi(maxi(0, (now - _saved_unix) / 60) + _catchup_left, 0, CATCHUP_MAX)


## Rattrapage : n jours d'étapes de l'horloge (avec clôtures de mois) en mode prudent
## (`_catching_up` : ni épisode climatique, ni crise, ni dilemme, ni nouvelle demande, ni scrutin, ni
## fin de partie ne démarrent ; les chaînes commencées continuent). Écran d'attente, puis résumé.
func catch_up(n: int) -> Dictionary:
	n = clampi(n, 0, CATCHUP_MAX)
	if n <= 0 or (_ui and int(_ui._opt("rattrapage", 1)) == 0):
		return {}
	var t0 := Time.get_ticks_msec()
	var pop0 := _pop
	var money0 := float(_money)
	var tot0: Dictionary = _ev.total.duplicate() if _ev else {}
	var speed0 := _sim_speed
	_set_speed(0.0)
	_catching_up = true
	if _loading:
		_loading.start("Votre ville a vécu pendant votre absence (%d jour%s)…" % [n, "s" if n > 1 else ""])
	for k in n:
		_catchup_left = n - k
		if _fond:   # planète à l'écran : la journée se répartit sur plusieurs images, même ordre
			_clock.flush()
			_time += day_cycle_s
			_clock.advance()
			while _clock.pending() > 0:
				await get_tree().process_frame
				_clock.advance()
		else:
			_clock.run_days(1)
		_catchup_left = n - k - 1
		if catchup_on_day.is_valid():
			catchup_on_day.call(k + 1)
		if _loading:
			_loading.progress(float(k + 1) / float(n))
		await get_tree().process_frame
	_catching_up = false
	_catchup_left = 0
	await _effets_en_tranches()
	await _souffler()
	_compute_stats()
	if _loading:
		_loading.finish()
	var lines := []
	for kind in CATCHUP_SUMMARY:
		var dn := int(_ev.total.get(kind, 0)) - int(tot0.get(kind, 0)) if _ev else 0
		if dn > 0:
			lines.append("%d %s" % [dn, CATCHUP_SUMMARY[kind]])
	var res := {"jours": n, "ms": Time.get_ticks_msec() - t0, "pop": _pop - pop0, "solde": float(_money) - money0, "lignes": lines}
	catchup_last = res
	var txt := "Pendant votre absence (%d jour%s de jeu) : population %+d, trésorerie %+d €%s." % [n, "s" if n > 1 else "", int(res.pop), int(res.solde),
		("" if lines.is_empty() else " ; " + ", ".join(lines))]
	_log_event(txt, "rattrapage")
	if _ev:
		_ev.emit_record({"kind": "rattrapage", "src": "horloge", "ids": {}, "vals": {"jours": n, "ms": int(res.ms), "pop": int(res.pop), "solde": int(res.solde)}, "text": ""})
	if _ui and _ui.has_method("confirm") and DisplayServer.get_name() != "headless":
		_ui.confirm("Votre ville a vécu pendant votre absence", txt, "Reprendre", func(): pass, false)
	_set_speed(speed0)
	return res
