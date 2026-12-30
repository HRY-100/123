extends CanvasLayer
## Interface : menu principal, nouvelle partie, menu pause, paramètres, emplacements de
## sauvegarde, tutoriel, fiche d'un bâtiment, barre du mode Flânerie.

const TutorialScript := preload("res://bench/tutorial.gd")
const Kit := preload("res://bench/ui/kit.gd")
const Orbite := preload("res://bench/ui/orbite.gd")
const Preferences := preload("res://bench/ui/preferences.gd")
const Reglages := preload("res://bench/ui/reglages.gd")
const Charger := preload("res://bench/ui/charger.gd")
const Confirmation := preload("res://bench/ui/confirmation.gd")
const MenuAccueil := preload("res://bench/ui/menu_accueil.gd")
const Parties := preload("res://bench/parties.gd")
const Fiche := preload("res://bench/ui/fiche.gd")
const TestReel := preload("res://bench/ui/test_reel.gd")

var game
var _root: Control
var _menu: Control           # menu d'accueil devant la partie (open_menu) ; vide sinon
var _pause: Control
var _pause_box: VBoxContainer
var _sum_box: VBoxContainer        # résumé de la partie (menu pause)
var _settings: Reglages
var _slots: Charger
var _confirmation: Confirmation
var _cfg := ConfigFile.new()
var _new_name := "Ma ville"
var _btn_planete: Button   # pause : « Retour à la planète » (villes d'une planète seulement)
var _new_size := 64   # côté de la carte en cases (taille de carte, 20 déc.)
var _info: Fiche
var _info_label: Label
var _pause_row: HBoxContainer
var _pause_voile: ColorRect
var _info_id := -1
var _info_quotes: Label
var _info_up: Button
var _flan_bar: HFlowContainer
var _advice: PanelContainer
var _tutorial
var _advice_box: VBoxContainer
var _flan_mode_btn: Button
var _test_reel


func setup(g) -> void:
	game = g
	layer = 126
	_root = Control.new()
	_root.theme = game._theme
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_load_settings()
	game.get_tree().root.size_changed.connect(_fenetre_changee)
	_menu = Control.new()
	_menu.visible = false
	_root.add_child(_menu)
	_build_pause()
	_build_info()
	_build_flan_bar()
	_root.resized.connect(_adapter)
	_adapter.call_deferred()
	_build_advice()
	_slots = Charger.new()
	_slots.enregistrer_ici.connect(_enregistrer)
	_slots.partie_choisie.connect(_ouvrir_partie)
	_slots.ville_choisie.connect(_load_slot)
	_settings = Reglages.new(_opt, _regler)
	_confirmation = Confirmation.new()
	_slots.confirmation = _confirmation
	for f in [_slots, _settings, _confirmation]:
		f.fx = game._fx
		_root.add_child(f)
	_tutorial = TutorialScript.new()
	_root.add_child(_tutorial)
	_tutorial.setup(game, self)
	_test_reel = TestReel.new()
	_root.add_child(_test_reel)


# --- Confirmation des actions importantes --------------------------------------------------

## Demande une confirmation ; cb est appelé seulement si le joueur confirme.
func confirm(title: String, text: String, ok_text: String, cb: Callable, danger := true) -> void:
	_confirmation.demander(title, text, ok_text, cb, danger)


func informer(titre: String, texte: String, ok: String) -> void:
	_confirmation.informer(titre, texte, ok)


# --- Outils ----------------------------------------------------------------------------

func _panel(style_alpha := 0.9) -> PanelContainer:
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(Kit.FOND, style_alpha)
	st.set_corner_radius_all(16)
	st.set_content_margin_all(22)
	p.add_theme_stylebox_override("panel", st)
	return p


func _btn(text: String, cb: Callable, width := 420.0) -> Button:
	var b: Button = game._make_button(text, width, false)
	b.pressed.connect(cb)
	return b


func _clear(box: Container) -> void:
	for c in box.get_children():
		c.queue_free()


## Ville choisie à l'écran d'accueil (emplacement ou sauvegarde automatique). Si elle ne peut pas
## être ouverte, le menu d'accueil reste devant la carte de départ, avec un message.
func charger_depuis_accueil(slot: int) -> void:
	_menu.visible = false
	await _load_slot(slot)
	if not game._booted:
		await game._carte_de_depart()


## Menu d'accueil devant la carte en cours : seulement quand la partie est ouverte sans passer
## par l'écran d'accueil (tests), ou quand une ville de la planète n'a pas pu s'ouvrir.
func open_menu() -> void:
	if game._vitrine:
		return
	if not (_menu is MenuAccueil):
		var m := MenuAccueil.new(_cfg)
		m.apres_reglage = _apply_settings
		_root.add_child(m)
		_root.move_child(m, _menu.get_index())
		_menu.queue_free()
		_menu = m
	_menu.visible = true
	game._ui_layer.visible = false
	game._set_speed(0.0)
	game._flan.enter(true)   # plans cinématiques en fond


## Texte de confirmation de « Quitter » : selon que la sauvegarde automatique est active (I-01-11).
func _quit_text() -> String:
	if game.autosave_enabled():
		if game.auto_sur_planete():
			return "La partie en cours sera enregistrée avant de quitter."
		return "La partie en cours sera enregistrée dans la sauvegarde automatique, pas dans vos emplacements."
	return "La partie en cours n'est pas sauvegardée automatiquement en quittant. Pensez à sauvegarder depuis le menu pause."


func _close_menu() -> void:
	_menu.visible = false
	_slots.visible = false
	_pause.visible = false
	_settings.visible = false
	game._flan.exit()
	game._ui_layer.visible = true
	game._set_speed(1.0)


## Ville de la planète déjà notée dans game._ville_adr (étape 5) : chargement puis rattrapage
## d'absence ; si le fichier manque ou est refusé, retour au menu principal avec un message.
## en_memoire : la ville est déjà là (game_scene.gd, reprendre), il ne manque que le rattrapage.
func entrer_ville_planete(en_memoire := false) -> void:
	_menu.visible = false
	hide_info()
	if en_memoire or await game._load(game.SLOT_PLANETE, true):
		if not en_memoire:
			game._noter_fichier()
		if game._fond:
			# Derrière la planète : la ville est mise à jour avant d'être montrée. Rien n'est écrit
			# tant que la caméra n'est pas arrivée.
			var venu: String = game.planete_appliquer_attente()
			var jours: int = game.absence_days()
			await game.catch_up(jours)
			game.absence_rattrapee(jours)
			await game.attendre_vue()
			game.planete_solder_attente()
			_close_menu()
			if venu != "":
				game._show_toast(venu)
			if venu != "" or not game._pl_part.is_empty():
				game.planete_sauver()
			return
		_close_menu()
		var txt: String = game.planete_appliquer_attente()   # étape 6 : crédits, routes, ménages venus
		await game.catch_up(game.absence_days())
		if txt != "":
			game._show_toast(txt)
		if txt != "" or not game._pl_part.is_empty():
			game.planete_sauver()   # ce qui attendait est appliqué : la fiche et la ville restent d'accord
	else:
		await game._carte_de_depart()
		await game.attendre_vue()
		game._show_toast("Cette ville n'a pas pu être ouverte")


## Nouvelle partie sur le carré de la planète déjà noté dans game._planete (étape 4).
func fonder_sur_planete(nom: String, taille: int) -> void:
	_new_name = nom
	_new_size = taille if taille in game.MAP_SIZES else 128
	await _start_new(game.MAP_PLANETE, false)


func _start_new(map_type: int, tutorial: bool) -> void:
	_menu.visible = false
	var argent := Parties.argent_depart()   # difficulté de la partie en cours
	await game._new_game(map_type, _new_name, argent if argent >= 0.0 else float(Parties.DIFFICULTES[1][1]), _new_size)
	_close_menu()
	if tutorial:
		start_tutorial()


# --- Emplacements de sauvegarde ---------------------------------------------------------

## Fenêtre « Sauvegarder » ou « Charger » du menu pause (ui/charger.gd).
func open_slots(mode: String) -> void:
	_slots.enregistrer = mode == "save"
	_slots.ville_en_cours = game._city_name if game._ville_de_planete() else ""
	_slots.ouvrir()


func _close_slots() -> void:
	_slots.fermer()


## slot 0 : la partie en cours, sur sa planète ; 1 à 3 : une copie dans un emplacement.
func _enregistrer(slot: int) -> void:
	_slots.visible = false
	_pause.visible = false   # l'aperçu ne doit pas montrer le menu
	await game.get_tree().process_frame
	await game.get_tree().process_frame
	if slot > 0:
		game._save(slot)
	elif game.planete_sauver():
		game._show_toast("Partie enregistrée")
	else:
		game._show_toast("La partie n'a pas pu être enregistrée")
	close_pause(true)


## Une autre partie, depuis la pause : même chemin que l'écran d'accueil.
func _ouvrir_partie(p: Dictionary) -> void:
	if not Parties.ouvrir(p):
		game._show_toast("Cette partie est introuvable")
		return
	var r := Parties.reprise(p)
	game.PlaneteLien.demande = r[0]
	game.get_tree().change_scene_to_file(r[1])


func _load_slot(s: int) -> void:
	_slots.visible = false
	if await game._load(s):
		Parties.suivre(game._planete if game._ville_de_planete() else {})
		_close_menu()
		await game.catch_up(game.absence_days())   # I-09-01 : rattrapage d'absence (chargement depuis l'interface seulement)
	elif game._load_question != "":
		# Fichier modifié hors du jeu ou trop de réparations (P7-D4) : le joueur décide. La
		# ville en cours n'a pas été touchée.
		confirm("Charger %s ?" % game._slot_name(s), "Attention : %s. La ville actuelle n'a pas été touchée." % game._load_question,
			"Charger quand même", _load_slot_forced.bind(s), true)


func _load_slot_forced(s: int) -> void:
	if await game._load(s, true):
		Parties.suivre(game._planete if game._ville_de_planete() else {})
		_close_menu()
		await game.catch_up(game.absence_days())   # I-09-01


# --- Menu pause --------------------------------------------------------------------------

var _paused_speed := 1.0


func _build_pause() -> void:
	_pause = Control.new()
	_pause.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.visible = false
	_root.add_child(_pause)
	var shade := ColorRect.new()
	shade.color = Color(Kit.FOND, 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.add_child(shade)
	_pause_voile = shade
	var row := HBoxContainer.new()
	row.anchor_left = 0.5
	row.anchor_right = 0.5
	row.anchor_top = 0.5
	row.anchor_bottom = 0.5
	row.grow_vertical = Control.GROW_DIRECTION_BOTH
	row.add_theme_constant_override("separation", 30)
	_pause.add_child(row)
	_pause_row = row
	var nav := PanelContainer.new()
	nav.custom_minimum_size = Vector2(690, 0)
	nav.add_theme_stylebox_override("panel", game._sbox(Color(Kit.FOND, 0.95), 30, game.UI_LINE, 33))
	row.add_child(nav)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	var defil := ScrollContainer.new()   # fenêtre basse : le menu défile au lieu de déborder
	defil.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	nav.add_child(defil)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	defil.add_child(box)
	box.add_child(Kit.titre(34, "Pause"))
	var resume := _btn("Reprendre", close_pause, 620.0)
	resume.custom_minimum_size.y = 84
	resume.alignment = HORIZONTAL_ALIGNMENT_LEFT
	game._accent_button(resume)
	box.add_child(resume)
	box.add_child(game._text(18, "Outils de test", game.UI_MUTED))
	var real_test := _btn("Mode test en jeu réel", _open_real_test, 620.0)
	real_test.alignment = HORIZONTAL_ALIGNMENT_LEFT
	real_test.custom_minimum_size.y = 66
	box.add_child(real_test)
	var tests := HBoxContainer.new()
	tests.add_theme_constant_override("separation", 12)
	for pair in [["Mesurer les performances", _measure], ["Test d'endurance (30 min)", _endurance]]:
		var b := _btn(pair[0], pair[1], 300.0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 20)
		game._ghost_button(b, Kit.DOUX)
		tests.add_child(b)
	box.add_child(tests)
	# Étape 5 : ville d'une planète → retour à la planète (enregistre la ville d'abord).
	_btn_planete = _btn("Retour à la planète", func(): close_pause(true); game.retour_planete(), 620.0)
	_btn_planete.alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(_btn_planete)
	var two := HBoxContainer.new()
	two.add_theme_constant_override("separation", 12)
	var sv := _btn("Sauvegarder", func(): open_slots("save"), 300.0)
	sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	two.add_child(sv)
	var ld := _btn("Charger", func(): open_slots("load"), 300.0)
	ld.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	two.add_child(ld)
	box.add_child(two)
	for pair in [["Paramètres", open_settings], ["Revoir le tutoriel", _restart_tutorial]]:
		var b := _btn(pair[0], pair[1], 620.0)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		box.add_child(b)
	var quit := _btn("Quitter vers le menu principal", func(): confirm("Revenir au menu principal ?", _quit_text(), "Quitter la partie", _to_main_menu), 620.0)
	quit.alignment = HORIZONTAL_ALIGNMENT_LEFT
	game._ghost_button(quit, Kit.MAUVAIS)
	box.add_child(quit)
	var sum := PanelContainer.new()
	sum.custom_minimum_size = Vector2(570, 0)
	sum.add_theme_stylebox_override("panel", game._sbox(Color(Kit.FOND, 0.95), 30, game.UI_LINE, 33))
	row.add_child(sum)
	_sum_box = VBoxContainer.new()
	_sum_box.add_theme_constant_override("separation", 18)
	sum.add_child(_sum_box)
	_pause_box = box


## Résumé de la partie affiché à côté du menu pause.
func _fill_summary() -> void:
	_clear(_sum_box)
	var g = game
	var head := VBoxContainer.new()
	head.add_child(g._text(20, "Votre ville", g.UI_MUTED))
	head.add_child(g._text(33, "%s · %s" % [g._city_name, g.MILESTONES[g._milestone][0]]))
	head.add_child(g._text(20, "%s · %s" % [g._map_name(), g._date_text()], g.UI_MUTED))
	_sum_box.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 15)
	grid.add_theme_constant_override("v_separation", 15)
	var net: float = g._last_net
	for e in [["Habitants", g._fmt(g._pop), g.UI_TEXT], ["Moral", "%d %%" % roundi(g._avg_sat * 100.0), _status_col(g._avg_sat, 0.55, 0.35)],
			["Trésorerie", "%s €" % g._fmt(int(g._money)), g.UI_BAD if g._money < 0.0 else g.UI_TEXT],
			["Solde mensuel", "%s%s €" % ["+" if net >= 0.0 else "", g._fmt(int(net))], g.UI_GOOD if net >= 0.0 else g.UI_BAD]]:
		var c := PanelContainer.new()
		c.custom_minimum_size = Vector2(240, 0)
		c.add_theme_stylebox_override("panel", g._sbox(g.UI_CARD, 18, Color(0, 0, 0, 0), 18))
		var v := VBoxContainer.new()
		v.add_child(g._text(18, e[0], g.UI_MUTED))
		v.add_child(g._text(30, e[1], e[2]))
		c.add_child(v)
		grid.add_child(c)
	_sum_box.add_child(grid)
	var nxt := "aucun (sommet atteint)"
	if g._milestone + 1 < g.MILESTONES.size():
		nxt = "%s à %s habitants" % [g.MILESTONES[g._milestone + 1][0], g._fmt(int(g.MILESTONES[g._milestone + 1][1]))]
	var nm: int = g._missions.missions.size() if g._missions else 0
	_sum_box.add_child(g._text(20, "Prochain palier : %s.\nDemandes de quartier en cours : %d." % [nxt, nm], g.UI_MUTED, 500.0))


func _status_col(v: float, good: float, bad: float) -> Color:
	return game.UI_GOOD if v >= good else (game.UI_WARN if v >= bad else game.UI_BAD)


func _measure() -> void:
	close_pause()
	game._diag.start_measure()


func _endurance() -> void:
	close_pause()
	game._diag.start_endurance()


func _open_real_test() -> void:
	close_pause()
	_test_reel.configurer(game, game._diag)
	_test_reel.ouvrir()


func _restart_tutorial() -> void:
	close_pause()
	start_tutorial()


func _to_main_menu() -> void:
	_pause.visible = false
	game._autosave("retour à l'accueil")
	Parties.fermer()
	game.get_tree().change_scene_to_file("res://bench/accueil/accueil.tscn")


func open_pause() -> void:
	_paused_speed = game._sim_speed if game._sim_speed > 0.0 else 1.0
	game._set_speed(0.0)
	hide_info()
	_fill_summary()
	_btn_planete.visible = game._map_type == game.MAP_PLANETE and not game._planete.is_empty()
	Orbite.revenir(_pause)
	_pause.visible = true
	_pause_voile.modulate.a = 1.0
	if not game._fx.reduce:   # même ouverture que les autres fenêtres
		_pause_voile.modulate.a = 0.0
		Orbite.voiler(_pause_voile, 1.0, 0.3)
		Orbite.ouvrir(_pause_row, _pause_row.get_global_rect, game._fx.origine(_pause.size * 0.5))
		Orbite.lever_contenu(_pause_box.get_children())


func close_pause(force := false) -> void:
	if not _pause.visible and not force:
		return
	if force or game._fx.reduce or not _pause.is_visible_in_tree():
		_pause.visible = false
	else:
		Orbite.eclipser(_pause, _pause_row, _pause_row.get_global_rect, _pause_voile)
	_slots.visible = false
	_settings.visible = false
	game._set_speed(_paused_speed)


# --- Paramètres --------------------------------------------------------------------------

func _opt(key: String, def):
	return _cfg.get_value("jeu", key, def)


func _load_settings() -> void:
	_cfg.load(Preferences.chemin)
	_apply_settings()


func _apply_settings() -> void:
	Preferences.appliquer(_cfg, game.get_tree().root)
	game.terrain_grass = bool(_opt("herbe", true))
	# Sonde de reflets : 4 à 9 ms de GPU par image mesurés sur téléphone → désactivée par défaut
	# (à remesurer sur le PC de référence).
	game.use_probe = bool(_opt("reflets", false))
	if game._weather:
		game._weather.auto = bool(_opt("meteo_auto", true))
	if game._diag:
		# Anticrénelage, ombres, herbe, sonde, effets d'écran et résolution : un seul endroit les
		# applique, diagnostics.apply_quality, avec le niveau de qualité en cours.
		game._diag.regler(bool(_opt("qualite_auto", true)), int(_opt("qualite_niveau", 0)))
		game._diag.set_overlay(bool(_opt("mesures", false)))
	game.vibrations = false   # sans objet sur PC ; l'option n'est plus affichée
	if game._fx:
		game._fx.reduce = not bool(_opt("animations", true))


## Dernier niveau de la qualité automatique, gardé pour la prochaine ville ou la prochaine partie.
func garder_niveau(n: int) -> void:
	if DisplayServer.get_name() == "headless":
		return   # sans écran, le niveau n'apprend rien sur la carte graphique
	_cfg.set_value("jeu", "qualite_niveau", n)
	_cfg.save(Preferences.chemin)


## Taille de l'interface selon la fenêtre et le choix du joueur (ui/echelle.gd).
## Fenêtre redimensionnée : même taille d'interface choisie.
func _fenetre_changee() -> void:
	if not game.is_inside_tree():
		return   # ville gardée en mémoire : la planète s'en charge
	Preferences.Echelle.reappliquer(game.get_tree().root)


func _apply_scale() -> void:
	Preferences.Echelle.appliquer(game.get_tree().root, float(_opt("echelle", 1.0)))


func open_settings() -> void:
	_settings.ouvrir()


func _close_settings() -> void:
	_settings.fermer()


func _regler(key: String, v) -> void:
	_cfg.set_value("jeu", key, v)
	_cfg.save(Preferences.chemin)
	_apply_settings()


# --- Tutoriel --------------------------------------------------------------------------

func start_tutorial() -> void:
	_tutorial.start()


func stop_tutorial() -> void:
	_tutorial.stop()


func _zones(z: int) -> int:
	var n := 0
	for i in game._zone.size():
		n += int(game._zone[i] == z)
	for b in game._bld.values():
		n += int(int(b.kind) == z) * int(b.w * b.d)
	return n


# --- Fiche d'un bâtiment ----------------------------------------------------------------

func _build_info() -> void:
	_info = Fiche.new(game)
	_root.add_child(_info)
	_info_label = _info.detail
	_info_quotes = _info.avis
	_info_up = _info.amelio
	_info_up.pressed.connect(_upgrade_pressed)


func _center_info() -> void:
	if game._bld.has(_info_id):
		var b: Dictionary = game._bld[_info_id]
		game._look_at_pos(game._cell_pos(b.x + (b.w - 1) * 0.5, b.z + (b.d - 1) * 0.5))


func _ask_demolish() -> void:
	var id := _info_id
	if not game._bld.has(id):
		return
	confirm("Démolir ce bâtiment ?", "Coût : %d €. Les habitants ou les emplois disparaissent. Vous pourrez revenir en arrière avec « Annuler »." % game.COST_ERASE,
		"Démolir", func(): hide_info(); game._demolish(id))


func _upgrade_pressed() -> void:
	if _info_id >= 0 and game._bld.has(_info_id):
		var b: Dictionary = game._bld[_info_id]
		if int(b.kind) == game.Z_RES:
			game._toggle_social(_info_id)
		else:
			game._upgrade_service(_info_id)
		_refresh_info()


## Montant en euros sans retour à la ligne au milieu du nombre.
func _amt(v: float) -> String:
	return game._fmt(int(v)).replace(" ", "\u00a0")


func show_info(id: int) -> void:
	if game._sub_rows.has(game._tool):   # la fiche couvrirait les options de l'outil
		game._set_tool(game.Tool.CAMERA)
	_info_id = id
	_refresh_info()
	if _info_id >= 0:
		var b: Dictionary = game._bld[id]
		_info.ouvrir(game._cell_pos(b.x + (b.w - 1) * 0.5, b.z + (b.d - 1) * 0.5) + Vector3(0, 4, 0))


func hide_info() -> void:
	_info_id = -1
	_info.fermer()
	game._clear_preview()


## Remède à un problème : prend l'outil et le service qui manquent.
func _poser_service(k: int) -> Callable:
	return func():
		game._set_tool(game.outil_de(k))
		game._set_service(k)


func _voir(vue: int) -> Callable:
	return func(): game._pick_view(vue)


## Couleur d'une valeur de 0 à 1 : 0 bonne, 1 moyenne, 2 mauvaise.
func _etat(v: float) -> int:
	return 0 if v >= 0.55 else (1 if v >= 0.35 else 2)


func _pct(v: float) -> String:
	return "%d %%" % int(clampf(v, 0.0, 1.0) * 100.0)


func _refresh_info() -> void:
	if not game._bld.has(_info_id):
		hide_info()
		return
	var b: Dictionary = game._bld[_info_id]
	var kind := int(b.kind)
	var N: int = game.N
	var nn := N * N
	var i: int = b.z * N + b.x
	var cov: PackedFloat32Array = game._cov
	var cells: int = b.w * b.d
	var lines: Array[String] = []
	var problems := []   # [texte, remède]
	var titre := ""
	var sorte := ""
	var jauges := []     # [nom, texte, 0 à 1, état] : 0 bon, 1 moyen, 2 mauvais, -1 neutre
	if kind >= game.S_POWER:
		var s: Dictionary = game.SVC[kind]
		var slv: int = game._svc_lv(b)
		var has_lv: bool = game.SVC_LV_NAMES.has(kind)
		titre = str(game._svc_name(b))
		sorte = ("Défense" if kind in game.DEFENSE else "Service public") + (" · niveau %d / 3" % slv if has_lv else "")
		lines.append("%s  (%d × %d)%s" % [game._svc_name(b), b.w, b.d, ("   niveau %d / 3" % slv) if has_lv else ""])
		if float(b.get("build", 0.0)) > 0.0:
			lines.append("TRAVAUX EN COURS : %d %%  (le service continue de fonctionner)" % int(game._build_progress(b) * 100.0))
		lines.append("Entretien : %s €/mois   Budget : %d %%" % [game._fmt(int(s.upkeep * game.SVC_LV_UPKEEP[slv] * game._budget_f(kind))), roundi(game._budget_f(kind) * 100.0)])
		if int(s.radius) > 0:
			lines.append("Zone d'effet : %d cases" % roundi(int(s.radius) * game.SVC_LV_RADIUS[slv]))
		if kind == game.S_POWER or kind == game.S_WATER:
			lines.append("Production : %d unités" % int((game.POWER_CAP if kind == game.S_POWER else game.WATER_CAP) * game.SVC_LV_CAP[slv]))
		elif kind == game.S_SHELTER:
			lines.append("Places : %d" % int(game.SHELTER_CAP * game.SVC_LV_CAP[slv]))
		elif kind == game.S_DUMP or kind == game.S_INCIN:
			lines.append("Déchets traités : %d unités   (réseau : %d / %d utilisées)" % [int(int(game.WASTE_CAP[kind]) * (game.SVC_LV_CAP[slv] if has_lv else 1.0)), int(game._waste_use), int(game._waste_cap)])
		elif kind == game.S_SEWAGE:
			lines.append("Eaux usées traitées : %d unités   (réseau : %d / %d utilisées)" % [int(game.SEWAGE_CAP * game.SVC_LV_CAP[slv]), int(game._sewage_use), int(game._sewage_cap)])
		if game._dispatch and (kind == game.S_FIRE or kind == game.S_HEALTH or kind == game.S_POLICE):
			var vn: String = ["camions", "ambulances", "voitures"][[game.S_FIRE, game.S_HEALTH, game.S_POLICE].find(kind)]
			lines.append("Véhicules : %d %s, %d sortis en ce moment" % [game._dispatch.units_of(b), vn, game._dispatch.busy_of(_info_id)])
		if b.has("load"):
			lines.append("Fréquentation : %d %% de la capacité%s" % [int(float(b.load) * 100.0),
				"  — SATURÉ, construisez-en un autre ou augmentez le budget" if float(b.load) > 1.0 else ""])
		var gi = game._institutions
		if gi and gi.is_inst(kind):
			# I-05-02 (05_04 §M) : effectif, qualité, file de la clinique, liste d'attente.
			var fi: Dictionary = gi.inst_at(_info_id)
			if fi.is_empty():
				lines.append("Personnel : pas encore recruté")
				problems.append(["Aucun agent en poste : le service ne fonctionne pas encore", null])
				jauges.append(["Personnel", "0", 0.0, 2])
			else:
				var nd := int(fi.need[0]) + int(fi.need[1]) + int(fi.need[2])
				var hd := int(fi.held[0]) + int(fi.held[1]) + int(fi.held[2])
				lines.append("Personnel : %d / %d agents (%d %%)   Qualité : %d %%" % [hd, nd, int(gi.rate_at(_info_id) * 100.0), int(float(fi.q) * 100.0)])
				jauges.append(["Personnel", "%d / %d" % [hd, nd], float(hd) / maxf(nd, 1.0), 0 if hd >= nd else (1 if hd * 2 >= nd else 2)])
				jauges.append(["Qualité", _pct(float(fi.q)), float(fi.q), _etat(float(fi.q))])
				if hd < nd:
					problems.append(["Postes vacants : %d (recrutement parmi les chômeurs de la ville)" % (nd - hd), null])
				if kind == game.S_HEALTH:
					lines.append("File d'attente : %d personnes, attente moyenne %.1f jours" % [int(round(float(fi.qn))), float(fi.wait)])
			if kind == game.S_SCHOOL and gi.queue_len(_info_id) > 0:
				lines.append("Liste d'attente : %d élèves" % gi.queue_len(_info_id))
		var scit = game._citizens
		if scit:
			if kind == game.S_SCHOOL:
				lines.append("Élèves inscrits : %d" % scit.workers_at(_info_id))
			if kind == game.S_PARKING:
				lines.append("Places : %d occupées / %d" % [int(scit.park_used(_info_id)), int(scit.park_cap(_info_id))])
		if kind == game.S_POWER or kind == game.S_WATER:
			var use: int = game._power_use if kind == game.S_POWER else game._water_use
			var cap: int = game._power_cap if kind == game.S_POWER else game._water_cap
			var part := float(use) / maxf(cap, 1.0)
			jauges.append(["Réseau utilisé", _pct(part), part, 0 if part < 0.85 else (1 if part < 1.0 else 2)])
			if use > cap:
				problems.append(["Le réseau manque de capacité : %d demandés pour %d" % [use, cap], _poser_service(kind)])
		elif kind == game.S_DUMP or kind == game.S_INCIN or kind == game.S_SEWAGE:
			var use: int = int(game._sewage_use if kind == game.S_SEWAGE else game._waste_use)
			var cap: int = int(game._sewage_cap if kind == game.S_SEWAGE else game._waste_cap)
			var part := float(use) / maxf(cap, 1.0)
			jauges.append(["Réseau utilisé", _pct(part), part, 0 if part < 0.85 else (1 if part < 1.0 else 2)])
			if use > cap:
				problems.append(["Le réseau manque de capacité : %d demandés pour %d" % [use, cap], _poser_service(kind)])
		if b.has("load"):
			var charge := float(b.load)
			jauges.append(["Fréquentation", "%d %%" % int(charge * 100.0), charge, 0 if charge < 0.9 else (1 if charge <= 1.0 else 2)])
			if charge > 1.0:
				problems.push_front(["Saturé : un autre bâtiment, ou plus de budget", _poser_service(kind)])
		if jauges.size() < 3:
			var bud := roundi(game._budget_f(kind) * 100.0)
			jauges.append(["Budget", "%d %%" % bud, bud / 150.0, -1 if bud >= 100 else 1])
		if jauges.size() < 3:
			jauges.append(["Valeur du sol", _pct(game._land[i]), game._land[i], -1])
		if jauges.size() < 3:
			var bruit: float = game._noise[i]
			jauges.append(["Bruit", _pct(bruit), bruit, 0 if bruit < 0.3 else (1 if bruit < 0.5 else 2)])
	else:
		var names := ["", "Logements", "Commerce", "Bureaux", "Industrie", "Ferme"]
		var dn: String = game.DENS_NAMES[clampi(int(b.get("dens", 1)), 0, 2)]
		titre = names[kind]
		sorte = "%s · niveau %d · quartier %s" % [dn, b.level, game._quarter_name(game._quarter(i))]
		lines.append("%s · %s  (%d × %d)   niveau %d" % [names[kind], dn, b.w, b.d, b.level])
		var hp := float(b.get("hp", 100.0))
		var etat := "bon état" if hp >= 80.0 else ("abîmé" if hp >= 50.0 else ("délabré" if hp >= 20.0 else "en ruine"))
		lines.append("État : %d / 100 PV (%s)%s" % [int(ceil(hp)), etat, "   noirci par un incendie" if float(b.get("soot", 0.0)) > 0.2 else ""])
		if float(b.get("build", 0.0)) > 0.0:
			var what := "SURÉLÉVATION" if bool(b.get("reno", false)) else "CHANTIER"
			lines.append("%s : %d %%" % [what, int(game._build_progress(b) * 100.0)])
		if kind == game.Z_RES:
			# Vrais habitants : ménages avec agents et ménages pondérés (I-02-02).
			var cit = game._citizens
			var people: int = cit.home_count(_info_id) if cit else 0
			lines.append("Habitants : %d / %d logés   Étages : %d" % [people, b.floors * cells * 6, b.floors])
			jauges.append(["Habitants", "%d / %d" % [people, b.floors * cells * 6], float(people) / maxf(b.floors * cells * 6, 1.0), -1])
			if cit:
				var nh := 0
				var inc := 0.0
				var rent := 0.0
				var grp := 0   # personnes sans agent (ménages pondérés)
				for h in cit.hh.n:
					if cit.hh.home[h] == _info_id:
						var w: int = cit.hh.weight[h]
						nh += w
						inc += cit.hh.income[h] * w
						rent += cit.hh.rent[h] * w
						if not cit.hh_has_agents(h):
							grp += int(cit.hh.size[h]) * w
				if nh > 0:
					lines.append("Ménages : %d%s%s" % [nh, "   revenu moyen %s €/mois" % game._fmt(int(inc / nh)),
						("   dont %d habitants suivis en ménages pondérés" % grp) if grp > 0 else ""])
				# Loyer d'un ménage de 2 personnes ici, et taux d'effort des ménages logés.
				var r2: float = cit.hh.rent_for(game, b, 2)
				lines.append("%s · génération %s · loyer %s\u00a0€/mois (2\u00a0pers.)%s" % ["Logement social" if bool(b.get("soc", false)) else "Loyer libre",
					game.DENS_NAMES[clampi(int(b.get("dens", 1)), 0, 2)], _amt(r2),
					("   taux d'effort %d %%" % int(100.0 * rent / maxf(1.0, inc))) if nh > 0 else ""])
				var vac: int = maxi(0, b.floors * cells * 6 - people)
				if vac > 0:
					lines.append("Places libres : %d" % vac)
			lines.append("Trajet domicile-travail : %d min   Chômage ici : %d %%" % [int(b.get("commute", 0.0)), int(float(b.get("unemp", 0.0)) * 100.0)])
		elif game._economy:
			# Entreprise du bâtiment (economy.gd) : type, postes, comptes du mois.
			var eco = game._economy
			var fe: Dictionary = eco.firm_at(_info_id)
			var cap: int = eco.capacity(b)
			if fe.is_empty():
				# I-03-03 : local vacant (entreprise fermée, ou bâtiment neuf sans demande).
				if b.has("fc"):
					lines.append("Local vacant depuis %d jour%s · %d emplois possibles" % [maxi(0, int(game._last_day) - int(b.fc)),
						"s" if maxi(0, int(game._last_day) - int(b.fc)) > 1 else "", cap])
				else:
					lines.append("Local en attente d'une entreprise · %d emplois possibles" % cap)
				jauges.append(["Emplois", "0 / %d" % cap, 0.0, 1])
			else:
				var acc: Array = eco.accounts(_info_id, b)
				var op: int = int(fe.open[0]) + int(fe.open[1]) + int(fe.open[2])
				titre = str(eco.type_name(b)).left(1).to_upper() + str(eco.type_name(b)).substr(1)
				lines.append("Entreprise : %s · activité %d %%" % [eco.type_name(b), int(eco.activity(b) * 100.0)])
				jauges.append(["Emplois", "%d / %d" % [int(acc[2]), op], float(acc[2]) / maxf(op, 1.0), 0 if int(acc[2]) >= op else 1])
				if kind != game.Z_COM:
					jauges.append(["Activité", _pct(eco.activity(b)), eco.activity(b), _etat(eco.activity(b))])
				lines.append("Emplois : %d occupés / %d ouverts / %d possibles (sans diplôme %d, qualifiés %d, supérieurs %d)" % [int(acc[2]), op, cap,
					int(fe.held[0]), int(fe.held[1]), int(fe.held[2])])
				lines.append("Chiffre d'affaires %s\u00a0€/mois · charges %s\u00a0€/mois · trésorerie %s\u00a0€" % [_amt(acc[0]), _amt(acc[1]),
					_amt(b.get("ec", 0.0))])
				if float(b.get("ec", 0.0)) < 0.0:
					problems.append(["Entreprise en difficulté (fermeture sous %s\u00a0€ de trésorerie)" % _amt(eco.CASH_FAIL * float(acc[1])), null])
			var wcit = game._citizens
			if wcit:
				lines.append("Stationnement : %d / %d places%s" % [int(wcit.park_used(_info_id)), int(wcit.park_cap(_info_id)),
					("   (%d %% des voitures hier sans place)" % int(float(b.get("pfail", 0.0)) * 100.0)) if float(b.get("pfail", 0.0)) > 0.0 else ""])
				if float(b.get("pfail", 0.0)) > 0.3:
					problems.append(["Pas assez de places de stationnement", _poser_service(game.S_PARKING)])
		if kind == game.Z_COM:
			lines.append("Clientèle : %d %% du besoin" % int(float(b.get("customers", 0.0)) * 100.0))
			var cl := float(b.get("customers", 0.0))
			jauges.append(["Clients", "%d %%" % int(cl * 100.0), cl, _etat(cl)])
		if jauges.is_empty():
			jauges.append(["État", "%d %%" % int(hp), hp / 100.0, _etat(hp / 100.0)])
		jauges.append(["Satisfaction", _pct(b.sat), float(b.sat), _etat(float(b.sat))])
		if jauges.size() < 3:
			jauges.append(["Valeur du sol", _pct(game._land[i]), game._land[i], -1])
		lines.append("Satisfaction : %s   Valeur foncière : %s" % [_pct(b.sat), _pct(game._land[i])])
		lines.append("Électricité : %s   Eau : %s   Déchets : %s   Eaux usées : %s" % ["oui" if b.power else "NON", "oui" if b.water else "NON",
			"oui" if bool(b.get("waste", true)) else "NON", "oui" if bool(b.get("sewer", true)) else "NON"])
		lines.append("Rue éclairée la nuit : %s   Quartier %s (criminalité %s)" % ["oui" if game._light_at(i) > 0.0 else "NON",
			game._quarter_name(game._quarter(i)), _pct(game._q_crime[game._quarter(i)]) if game._q_crime.size() > 0 else "—"])
		lines.append("Santé %s · École %s · Police %s · Pompiers %s · Bus %s" % [
			_pct(cov[i]), _pct(cov[nn + i]), _pct(cov[2 * nn + i]), _pct(cov[3 * nn + i]), _pct(cov[5 * nn + i])])
		lines.append("Pollution %s · Bruit %s · Criminalité %s" % [_pct(game._pollution[i]), _pct(game._noise[i]), _pct(game._crime[i])])
		if not b.power and kind != game.Z_AGRI:
			problems.append(["Pas d'électricité", _poser_service(game.S_POWER)])
		if not b.water:
			problems.append(["Pas d'eau", _poser_service(game.S_WATER)])
		if not bool(b.get("waste", true)):
			problems.append(["Déchets non collectés", _poser_service(game.S_DUMP)])
		if not bool(b.get("sewer", true)):
			problems.append(["Eaux usées non traitées", _poser_service(game.S_SEWAGE)])
		if game._light_at(i) <= 0.0:
			problems.append(["Rue sans éclairage la nuit", _voir(11)])
		if game._pollution[i] > 0.4:
			problems.append(["Trop de pollution", _voir(4)])
		if game._noise[i] > 0.5:
			problems.append(["Trop de bruit", _voir(14)])
		if game._crime[i] > 0.4:
			problems.append(["Criminalité élevée", _poser_service(game.S_POLICE)])
		if kind == game.Z_RES:
			if cov[i] < 0.2:
				problems.append(["Pas de clinique proche", _poser_service(game.S_HEALTH)])
			if cov[nn + i] < 0.2:
				problems.append(["Pas d'école proche", _poser_service(game.S_SCHOOL)])
			if float(b.get("sick", 0.0)) > 0.3:
				problems.append(["Habitants malades", _poser_service(game.S_HEALTH)])
		if cov[3 * nn + i] < 0.2:
			problems.append(["Pas de pompiers proches", _poser_service(game.S_FIRE)])
		if int(b.get("fire", 0)) > 0:
			problems.push_front(["En feu", _poser_service(game.S_FIRE)])
		if int(b.get("occ", 0)) == game.OCC_CONDEMNED:
			problems.push_front(["Bâtiment condamné : démolition dans %d jour(s)" % maxi(0, game.DEMOLISH_DAYS - (game._last_day - int(b.get("condemned_on", game._last_day)))), null])
		elif game.is_abandoned(b):
			problems.push_front(["Bâtiment abandonné", null])
		if kind == game.Z_RES and float(b.get("unemp", 0.0)) > 0.25:
			problems.append(["Chômage élevé dans le quartier : il manque des emplois proches", _voir(10)])
		if game._misery[i] > 0.2:
			problems.append(["Campement de sans-abri à proximité", _poser_service(game.S_SHELTER)])
		if kind == game.Z_RES and float(b.get("commute", 0.0)) > 30.0:
			problems.append(["Trajets trop longs : routes, bus ou emplois proches", _voir(9)])
		if kind == game.Z_COM and float(b.get("customers", 1.0)) < 0.5:
			problems.append(["Pas assez de clients", null])
		if kind != game.Z_RES and game._vacancy > 0.2:
			problems.append(["Manque de main-d'œuvre", null])
	# Avis des habitants (ou de l'employeur), tirés de l'état réel du bâtiment.
	var quotes: Array[String] = []
	if game._missions:
		quotes = game._missions.resident_quotes(_info_id)
	_info.remplir({"id": _info_id, "titre": titre, "sorte": sorte, "jauges": jauges.slice(0, 3), "problemes": problems, "lignes": lines, "avis": quotes})
	# Agrandissement d'un service : niveau suivant, prix, palier requis.
	_info_up.visible = false
	_info_up.disabled = false
	if kind == game.Z_RES and not game.is_abandoned(b):
		# Logement social : loyers divisés par deux, réservé aux ménages modestes ; la ville
		# paie la différence avec le loyer libre.
		_info_up.visible = true
		_info_up.text = "Remettre au loyer libre" if bool(b.get("soc", false)) else "Passer en logement social (loyers −50 %, payé par la ville)"
	if kind >= game.S_POWER and game.SVC_LV_NAMES.has(kind):
		var lv: int = game._svc_lv(b)
		_info_up.visible = true
		if lv >= 3:
			_info_up.text = "Niveau maximal atteint"
			_info_up.disabled = true
		elif float(b.get("build", 0.0)) > 0.0:
			_info_up.text = "Travaux en cours…"
			_info_up.disabled = true
		else:
			var need: int = game.SVC_LV_UNLOCK[lv + 1]
			var cost := int(game.SVC[kind].cost * game.SVC_LV_COST[lv + 1])
			var nxt: String = game.SVC_LV_NAMES[kind][lv]
			var size: Vector2i = game.SVC_LV_SIZE[kind][lv]
			if game._milestone < need:
				_info_up.text = "Agrandir en %s — au palier %s" % [nxt, game.MILESTONES[need][0]]
				_info_up.disabled = true
			else:
				# Le bâtiment grandit : il lui faut de la place autour (démolitions possibles).
				var spot: Dictionary = game._expansion_spot(_info_id, lv + 1)
				if spot.is_empty():
					_info_up.text = "Agrandir en %s (%d × %d) — pas de place autour" % [nxt, size.x, size.y]
					_info_up.disabled = true
				else:
					var nv: int = spot.victims.size()
					cost += nv * game.COST_ERASE
					_info_up.text = "Agrandir en %s (%d × %d) — %s €%s" % [nxt, size.x, size.y, game._fmt(cost),
						("\n%d bâtiment(s) démoli(s)" % nv) if nv > 0 else ""]
					_info_up.disabled = game._money < cost
	var sel: Array[Vector2i] = []
	for z in range(b.z, b.z + b.d):
		for x in range(b.x, b.x + b.w):
			sel.append(Vector2i(x, z))
	game._fill_plain(game._preview_mmi, sel, Color(1.0, 1.0, 1.0, 0.35), 0.35)


# --- Adaptation à la fenêtre ---------------------------------------------------------------

func _adapter() -> void:
	var t := _root.size
	if t.x < 10.0:
		return
	# Pause : le résumé de la ville s'efface si les deux panneaux ne tiennent pas côte à côte.
	var cote := t.x >= 1360.0
	(_pause_row.get_child(1) as Control).visible = cote
	var nav := _pause_row.get_child(0) as Control
	var larg := 1290.0 if cote else minf(690.0, t.x - 60.0)
	nav.custom_minimum_size.x = 690.0 if cote else larg
	_pause_row.offset_left = -larg * 0.5
	_pause_row.offset_right = larg * 0.5
	(nav.get_child(0) as Control).custom_minimum_size.y = minf(_pause_box.get_combined_minimum_size().y, t.y - 40.0 - 66.0)


# --- Conseils --------------------------------------------------------------------------

func _build_advice() -> void:
	var p: Dictionary = game._cadran.panneau("Conseils", true)
	_advice = p.cadre
	_advice_box = p.boite
	_root.add_child(_advice)


func toggle_advice() -> void:
	_advice.visible = not _advice.visible
	if _advice.visible:
		_refresh_advice()


func _refresh_advice() -> void:
	_clear(_advice_box)
	for e in game._advice():
		var row := Kit.rangee(12)
		row.add_child(Kit.texte(22, str(e[0]), Kit.TEXTE, true))
		if e[1] != null:
			var p: Vector3 = e[1]
			var b := _btn("Voir", func(): game._look_at_pos(p), 100.0)
			b.custom_minimum_size.y = 52
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			b.add_theme_font_size_override("font_size", 21)
			row.add_child(b)
		_advice_box.add_child(row)


# --- Barre du mode Flânerie -------------------------------------------------------------

func _build_flan_bar() -> void:
	_flan_bar = HFlowContainer.new()
	_flan_bar.anchor_top = 1.0
	_flan_bar.anchor_bottom = 1.0
	_flan_bar.anchor_right = 1.0
	_flan_bar.offset_left = 24
	_flan_bar.offset_right = -24
	_flan_bar.offset_top = -24
	_flan_bar.offset_bottom = -24
	_flan_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_flan_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flan_bar.add_theme_constant_override("h_separation", 10)
	_flan_bar.add_theme_constant_override("v_separation", 10)
	_flan_bar.visible = false
	_root.add_child(_flan_bar)
	_flan_bar.add_child(_btn("Retour", exit_flanerie, 200.0))
	_flan_mode_btn = _btn("Cinéma", _toggle_cinema, 220.0)
	_flan_bar.add_child(_flan_mode_btn)
	for pair in [["Avancer", 1.0], ["Courir", 2.0], ["Reculer", -1.0]]:
		var b: Button = game._make_button(pair[0], 200.0, false)
		var v: float = pair[1]
		b.button_down.connect(func(): game._flan.walk = v)
		b.button_up.connect(func(): game._flan.walk = 0.0)
		_flan_bar.add_child(b)


func enter_flanerie() -> void:
	hide_info()
	game._ui_layer.visible = false
	_flan_bar.visible = true
	game._flan.enter(false)
	_flan_mode_btn.text = "Cinéma"


func exit_flanerie() -> void:
	_flan_bar.visible = false
	game._flan.exit()
	game._ui_layer.visible = true


func _toggle_cinema() -> void:
	game._flan.cinema = not game._flan.cinema
	game._flan._shot_t = game._flan.SHOT_S
	_flan_mode_btn.text = "Balade" if game._flan.cinema else "Cinéma"


func _process(delta: float) -> void:
	if game == null:
		return
	if _info_id >= 0 and Engine.get_process_frames() % 30 == 0:
		_refresh_info()
	if _advice.visible and Engine.get_process_frames() % 120 == 0:
		_refresh_advice()
