extends CanvasLayer
## Interface : menu principal, nouvelle partie, menu pause, paramètres, emplacements de
## sauvegarde, tutoriel, fiche d'un bâtiment, barre du mode Flânerie.

const SLOTS := 3
const TutorialScript := preload("res://bench/tutorial.gd")
const VERSION := "prototype 0.9"
const SETTINGS_PATH := "user://parametres.cfg"
const MAP_DESC := ["Grande plaine, terrain facile", "Une rivière à franchir par des ponts", "Ville côtière face à la mer",
	"Relief vallonné, place comptée", "Plans d'eau éparpillés", "Vallée cernée de sommets enneigés"]
const DIFFICULTY := [["Facile", 100000.0], ["Normal", 50000.0], ["Difficile", 25000.0]]

var game
var _root: Control
var _menu: Control
var _pause: Control
var _settings: PanelContainer
var _settings_box: VBoxContainer
var _cfg := ConfigFile.new()
var _new_name := "Ma ville"
var _new_diff := 1
var _btn_planete: Button   # pause : « Retour à la planète » (villes d'une planète seulement)
var _new_size := 64   # côté de la carte en cases (taille de carte, 20 déc.)
const SIZE_TEXT := {64: "Normale\n768 m", 96: "Grande\n1,15 km", 128: "Très grande\n1,54 km"}
var _new_tuto := true
var _menu_box: VBoxContainer
var _slots: PanelContainer
var _slots_box: VBoxContainer
var _slots_mode := "save"
var _info: PanelContainer
var _info_label: Label
var _info_id := -1
var _info_quotes: Label
var _info_up: Button
var _flan_bar: HBoxContainer
var _advice: PanelContainer
var _tutorial
var _advice_box: VBoxContainer
var _flan_mode_btn: Button


func setup(g) -> void:
	game = g
	layer = 126
	_root = Control.new()
	_root.theme = game._theme
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_load_settings()
	game.get_tree().root.size_changed.connect(_apply_scale)   # fenêtre redimensionnée (PC)
	_build_menu()
	_build_pause()
	_build_settings()
	_build_slots()
	_build_info()
	_build_flan_bar()
	_build_advice()
	_build_confirm()
	_tutorial = TutorialScript.new()
	_root.add_child(_tutorial)
	_tutorial.setup(game, self)
	# Entrées animées des panneaux.
	game._fx.register_panel(_np, "pop", _np_body)
	game._fx.register_panel(_slots, "pop", _slots_box)
	game._fx.register_panel(_settings, "pop", _settings_box)
	game._fx.register_panel(_advice, "right", _advice_box)


# --- Confirmation des actions importantes --------------------------------------------------

var _cf_shade: ColorRect
var _cf_panel: PanelContainer
var _cf_title: Label
var _cf_text: Label
var _cf_ok: Button
var _cf_cb: Callable


func _build_confirm() -> void:
	_cf_shade = ColorRect.new()
	_cf_shade.color = Color(0.016, 0.02, 0.03, 0.6)
	_cf_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cf_shade.visible = false
	_root.add_child(_cf_shade)
	_cf_panel = _center_panel(960)
	_cf_panel.visible = true
	_cf_shade.add_child(_cf_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 24)
	_cf_panel.add_child(v)
	_cf_title = game._text(36, "")
	v.add_child(_cf_title)
	_cf_text = game._text(23, "", Color(0.77, 0.8, 0.86), 870.0)
	v.add_child(_cf_text)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	var cancel := _btn("Annuler", _confirm_cancel, 0.0)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.custom_minimum_size.y = 78
	row.add_child(cancel)
	_cf_ok = _btn("Confirmer", _confirm_ok, 0.0)
	_cf_ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cf_ok.custom_minimum_size.y = 78
	row.add_child(_cf_ok)
	v.add_child(row)


## Demande une confirmation ; cb est appelé seulement si le joueur confirme.
func confirm(title: String, text: String, ok_text: String, cb: Callable, danger := true) -> void:
	_cf_title.text = title
	_cf_text.text = text
	_cf_ok.text = ok_text
	_cf_cb = cb
	var col: Color = game.UI_BAD.darkened(0.25) if danger else game.UI_ACCENT
	for st in ["normal", "hover", "pressed"]:
		_cf_ok.add_theme_stylebox_override(st, game._sbox(col.lightened(0.08) if st == "hover" else col, 14, Color(0, 0, 0, 0), 10))
	_cf_ok.add_theme_color_override("font_color", Color.WHITE)
	_cf_shade.visible = true
	game._fx.appear(_cf_shade, 0.0, 1.0)
	game._fx.pop_in(_cf_panel)


func _confirm_cancel() -> void:
	game._fx.fade_out(_cf_shade, func(): _cf_shade.visible = false)


func _confirm_ok() -> void:
	_cf_shade.visible = false
	if _cf_cb.is_valid():
		_cf_cb.call()


# --- Outils ----------------------------------------------------------------------------

func _panel(style_alpha := 0.9) -> PanelContainer:
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.06, 0.08, style_alpha)
	st.set_corner_radius_all(16)
	st.set_content_margin_all(22)
	p.add_theme_stylebox_override("panel", st)
	return p


func _btn(text: String, cb: Callable, width := 420.0) -> Button:
	var b: Button = game._make_button(text, width, false)
	b.pressed.connect(cb)
	return b


func _title(text: String, size := 40) -> Label:
	var l: Label = game._label(size)
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


# --- Menu principal (maquette « Interface du jeu ») ---------------------------------------

var _np: PanelContainer            # nouvelle partie
var _np_body: VBoxContainer
var _new_map := 1
var _slot_cards: HBoxContainer
var _slot_title: Label
var _slot_sub: Label
var _del_armed := -1
var _sum_box: VBoxContainer        # résumé de la partie (menu pause)
var _pause_box: VBoxContainer


func _build_menu() -> void:
	_menu = Control.new()
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_menu)
	# Voile sombre à gauche : la ville en plans cinématiques reste visible à droite.
	var shade := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(0.02, 0.03, 0.05, 0.9))
	grad.set_color(1, Color(0.02, 0.03, 0.05, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0.0, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	shade.texture = gt
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.anchor_bottom = 1.0
	shade.offset_right = 1500
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(shade)
	var col := VBoxContainer.new()
	col.anchor_top = 0.5
	col.anchor_bottom = 0.5
	col.offset_left = 144
	col.offset_right = 144 + 780
	col.offset_top = -470
	col.offset_bottom = 470
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 40)
	_menu.add_child(col)
	_menu_box = col
	var ver: Label = game._text(20, VERSION + " · Godot 4.7", game.UI_MUTED)
	ver.anchor_left = 1.0
	ver.anchor_right = 1.0
	ver.anchor_top = 1.0
	ver.anchor_bottom = 1.0
	ver.offset_left = -420
	ver.offset_right = -60
	ver.offset_top = -64
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_menu.add_child(ver)
	# Nouvelle partie : grand panneau centré.
	_np = _center_panel(1860)
	_menu.add_child(_np)
	_np_body = VBoxContainer.new()
	_np_body.add_theme_constant_override("separation", 30)
	_np.add_child(_np_body)
	_show_main_menu()


func _clear(box: Container) -> void:
	for c in box.get_children():
		c.queue_free()


func _heading(text: String, size: int, alpha := 1.0) -> Label:
	var l: Label = game._label(size, false)
	l.text = text
	l.modulate = Color(1, 1, 1, alpha)
	return l


## Panneau centré à l'écran (largeur en px), hauteur selon le contenu.
func _center_panel(w: float) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", game._sbox(Color(0.024, 0.031, 0.047, 0.92), 30, game.UI_LINE, 40))
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.anchor_top = 0.5
	p.anchor_bottom = 0.5
	p.offset_left = -w * 0.5
	p.offset_right = w * 0.5
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	p.visible = false
	return p


## En-tête de panneau : titre (+ sous-titre) à gauche, bouton à droite.
func _panel_head(title: String, sub: String, btn_text: String, cb: Callable, accent := false) -> HBoxContainer:
	var h := HBoxContainer.new()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(game._text(45, title))
	if sub != "":
		v.add_child(game._text(21, sub, game.UI_MUTED))
	h.add_child(v)
	var b := _btn(btn_text, cb, 200.0)
	b.custom_minimum_size.y = 66
	if accent:
		game._accent_button(b)
	h.add_child(b)
	return h


func _menu_button(text: String, cb: Callable, primary := false) -> Button:
	var b: Button = game._make_button(text, 780.0, false)
	b.custom_minimum_size.y = 96 if primary else 84
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 30 if primary else 27)
	b.pressed.connect(cb)
	if primary:
		game._accent_button(b)
	return b


func _show_main_menu() -> void:
	_np.visible = false
	_menu_box.visible = true
	_clear(_menu_box)
	var head := VBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var t: Label = game._text(150, "CITÉ")
	t.add_theme_constant_override("outline_size", 0)
	head.add_child(t)
	head.add_child(game._text(27, "Bâtissez, gérez, flânez dans votre ville.", Color(0.77, 0.8, 0.86)))
	_menu_box.add_child(head)
	var nav := PanelContainer.new()
	nav.add_theme_stylebox_override("panel", game._sbox(Color(0.024, 0.031, 0.047, 0.8), 27, game.UI_LINE, 27))
	_menu_box.add_child(nav)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 15)
	nav.add_child(box)
	var last := _latest_slot(true)   # la sauvegarde automatique compte (I-01-11)
	if last > 0:
		var meta: Dictionary = game._slot_meta(last)
		var b := _menu_button("Continuer", func(): _load_slot(last), true)
		var info: Label = game._text(20, "%s · %s hab." % [meta.get("name", "Ma ville"), game._fmt(int(meta.get("pop", 0)))], Color(0.86, 0.9, 1.0))
		info.anchor_left = 1.0
		info.anchor_right = 1.0
		info.anchor_top = 0.5
		info.anchor_bottom = 0.5
		info.offset_left = -420
		info.offset_right = -30
		info.offset_top = -14
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(info)
		box.add_child(b)
	box.add_child(_menu_button("Nouvelle partie", _show_new_game))
	box.add_child(_menu_button("Charger une partie", func(): open_slots("load")))
	# Prototype de planète (étape 3 de 10_PLANETE_ZOOM_CONTINU.md), séparé de la simulation.
	box.add_child(_menu_button("Planète (prototype)", func(): game.get_tree().change_scene_to_file("res://bench/planete/planete.tscn")))
	# Mode « Système solaire » : même vue, avec le vrai système solaire.
	box.add_child(_menu_button("Système solaire", func():
		game.PlaneteLien.demande = {"action": "solaire"}
		game.get_tree().change_scene_to_file("res://bench/planete/planete.tscn")))
	box.add_child(_menu_button("Paramètres", open_settings))
	var q := _menu_button("Quitter", func(): confirm("Quitter CITÉ ?", _quit_text(), "Quitter", _quit))
	game._ghost_button(q, Color(0.7, 0.74, 0.8))
	box.add_child(q)
	game._fx.stagger(_menu_box, 0.08)
	game._fx.stagger(box, 0.04, 0.15)


# --- Nouvelle partie ---------------------------------------------------------------------

func _show_new_game() -> void:
	_menu_box.visible = false
	_clear(_np_body)
	_np_body.add_child(_panel_head("Nouvelle partie", "", "Retour", _show_main_menu))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 36)
	var name_col := VBoxContainer.new()
	name_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_col.add_child(game._text(20, "Nom de la ville", Color(0.7, 0.74, 0.8)))
	var name_edit := LineEdit.new()
	name_edit.text = _new_name
	name_edit.placeholder_text = "Nom de la ville"
	name_edit.custom_minimum_size = Vector2(0, 72)
	name_edit.max_length = 24
	name_edit.text_changed.connect(func(t): _new_name = t)
	name_col.add_child(name_edit)
	row.add_child(name_col)
	var diff_col := VBoxContainer.new()
	diff_col.add_child(game._text(20, "Difficulté (argent de départ)", Color(0.7, 0.74, 0.8)))
	var diffs := HBoxContainer.new()
	diffs.add_theme_constant_override("separation", 12)
	for i in DIFFICULTY.size():
		var b: Button = game._make_button("%s\n%s €" % [DIFFICULTY[i][0], game._fmt(int(DIFFICULTY[i][1]))], 190.0, true)
		b.custom_minimum_size.y = 84
		b.add_theme_font_size_override("font_size", 22)
		b.button_pressed = i == _new_diff
		b.pressed.connect(_pick_diff.bind(i))
		diffs.add_child(b)
	diff_col.add_child(diffs)
	row.add_child(diff_col)
	var size_col := VBoxContainer.new()
	size_col.add_child(game._text(20, "Taille de la carte", Color(0.7, 0.74, 0.8)))
	var sizes := HBoxContainer.new()
	sizes.add_theme_constant_override("separation", 12)
	for n in game.MAP_SIZES:
		var sb: Button = game._make_button(SIZE_TEXT.get(n, "%d cases" % n), 170.0, true)
		sb.custom_minimum_size.y = 84
		sb.add_theme_font_size_override("font_size", 22)
		sb.button_pressed = n == _new_size
		sb.tooltip_text = "%d × %d cases de 12 m. Plus grande : plus de place, simulation plus lourde." % [n, n]
		sb.pressed.connect(_pick_size.bind(n))
		sizes.add_child(sb)
	size_col.add_child(sizes)
	row.add_child(size_col)
	_np_body.add_child(row)
	var maps_col := VBoxContainer.new()
	maps_col.add_theme_constant_override("separation", 10)
	maps_col.add_child(game._text(20, "Carte", Color(0.7, 0.74, 0.8)))
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 15)
	for i in game.MAP_TYPES.size():
		grid.add_child(_map_card(i))
	maps_col.add_child(grid)
	_np_body.add_child(maps_col)
	var bottom := HBoxContainer.new()
	var tuto: Button = game._make_button(("☑  " if _new_tuto else "☐  ") + "Lancer le tutoriel interactif (23 étapes)", 720.0, false)
	tuto.custom_minimum_size.y = 72
	tuto.alignment = HORIZONTAL_ALIGNMENT_LEFT
	tuto.pressed.connect(_toggle_new_tuto)
	bottom.add_child(tuto)
	bottom.add_child(game._spacer())
	var go := _btn("Fonder la ville", func(): _start_new(_new_map, _new_tuto), 340.0)
	go.custom_minimum_size.y = 84
	go.add_theme_font_size_override("font_size", 27)
	game._accent_button(go)
	bottom.add_child(go)
	_np_body.add_child(bottom)
	_np.visible = true


func _pick_diff(i: int) -> void:
	_new_diff = i
	_show_new_game()


func _pick_size(n: int) -> void:
	_new_size = n
	_show_new_game()


func _pick_map(i: int) -> void:
	_new_map = i
	_show_new_game()


func _toggle_new_tuto() -> void:
	_new_tuto = not _new_tuto
	_show_new_game()


## Carte à choisir : aperçu dessiné (eau, relief), nom et description.
func _map_card(i: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(278, 270)
	b.focus_mode = Control.FOCUS_NONE
	if i == _new_map:
		b.add_theme_stylebox_override("normal", game._sbox(game.UI_CARD, 18, Color(0.3, 0.55, 1.0), 14))
		b.add_theme_stylebox_override("hover", game._sbox(game.UI_CARD, 18, Color(0.3, 0.55, 1.0), 14))
	else:
		b.add_theme_stylebox_override("normal", game._sbox(game.UI_CARD, 18, game.UI_LINE, 14))
	b.pressed.connect(_pick_map.bind(i))
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 15
	v.offset_right = -15
	v.offset_top = 15
	v.offset_bottom = -12
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var tex := TextureRect.new()
	tex.texture = _map_preview(i)
	tex.custom_minimum_size = Vector2(0, 126)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_SCALE
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(tex)
	var n: Label = game._text(23, game.MAP_TYPES[i])
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(n)
	var d: Label = game._text(18, MAP_DESC[i], game.UI_MUTED, 240.0)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(d)
	return b


var _previews := {}


func _map_preview(i: int) -> ImageTexture:
	if _previews.has(i):
		return _previews[i]
	var img := Image.create(160, 84, false, Image.FORMAT_RGB8)
	var grass := Color(0.23, 0.35, 0.23)
	var water := Color(0.18, 0.36, 0.53)
	var hill := Color(0.42, 0.42, 0.33)
	for y in 84:
		for x in 160:
			var c := grass
			var fx := float(x)
			var fy := float(y)
			match i:
				1:
					if absf(fx - (80.0 + 12.0 * sin(fy / 12.0))) < 9.0:
						c = water
				2:
					if fx > 112.0 + 8.0 * sin(fy / 10.0):
						c = water
				3:
					if Vector2(fx - 35.0, fy - 22.0).length() < 20.0 or Vector2(fx - 130.0, fy - 60.0).length() < 20.0:
						c = hill
				4:
					if Vector2(fx - 45.0, fy - 27.0).length() < 15.0 or Vector2(fx - 118.0, fy - 57.0).length() < 17.0:
						c = water
				5:
					if fy < 16.0 + 4.0 * sin(fx / 15.0) or fy > 68.0 + 4.0 * sin(fx / 13.0):
						c = hill
			img.set_pixel(x, y, c)
	var t := ImageTexture.create_from_image(img)
	_previews[i] = t
	return t


func open_menu() -> void:
	_menu.visible = true
	_show_main_menu()
	game._ui_layer.visible = false
	game._set_speed(0.0)
	game._flan.enter(true)   # plans cinématiques en fond


## Texte de confirmation de « Quitter » : selon que la sauvegarde automatique est active (I-01-11).
func _quit_text() -> String:
	if game.autosave_enabled():
		return "La partie en cours sera enregistrée dans la sauvegarde automatique, pas dans vos emplacements."
	return "La partie en cours n'est pas sauvegardée automatiquement en quittant. Pensez à sauvegarder depuis le menu pause."


## « Quitter » ne passe pas par la fermeture de la fenêtre : sauvegarde automatique ici.
func _quit() -> void:
	game._autosave("fermeture")
	game.get_tree().quit()


func _close_menu() -> void:
	_menu.visible = false
	_np.visible = false
	_slots.visible = false
	_pause.visible = false
	_settings.visible = false
	game._flan.exit()
	game._ui_layer.visible = true
	game._set_speed(1.0)


## Ville de la planète déjà notée dans game._ville_adr (étape 5) : chargement puis rattrapage
## d'absence ; si le fichier manque ou est refusé, retour au menu principal avec un message.
func entrer_ville_planete() -> void:
	_menu.visible = false
	if await game._load(game.SLOT_PLANETE, true):
		if game._fond:
			# Derrière la planète : la ville est mise à jour avant d'être montrée. Rien n'est écrit
			# tant que la caméra n'est pas arrivée.
			var venu: String = game.planete_appliquer_attente()
			await game.catch_up(game.absence_days())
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
	_np.visible = false
	await game._new_game(map_type, _new_name, DIFFICULTY[_new_diff][1], _new_size)
	_close_menu()
	if tutorial:
		start_tutorial()


# --- Emplacements de sauvegarde ---------------------------------------------------------

func _build_slots() -> void:
	_slots = _center_panel(1740)
	_root.add_child(_slots)
	_slots_box = VBoxContainer.new()
	_slots_box.add_theme_constant_override("separation", 30)
	_slots.add_child(_slots_box)


func open_slots(mode: String) -> void:
	_slots_mode = mode
	_del_armed = -1
	_fill_slots()
	_slots.visible = true
	if _menu.visible:
		_menu_box.visible = false


func _close_slots() -> void:
	_slots.visible = false
	if _menu.visible:
		_show_main_menu()


func _fill_slots() -> void:
	_clear(_slots_box)
	var save := _slots_mode == "save"
	_slots_box.add_child(_panel_head("Sauvegarder la partie" if save else "Charger une partie",
		"%d emplacements · aperçu pris au moment de la sauvegarde" % SLOTS, "Retour", _close_slots))
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 24)
	var last := _latest_slot()
	for s in range(1, SLOTS + 1):
		cards.add_child(_slot_card(s, s == last))
	_slots_box.add_child(cards)
	if not save:
		_slots_box.add_child(_auto_row())   # chargement seulement : le joueur n'écrit jamais dedans


## Ligne « Sauvegarde automatique » de l'écran de chargement (I-01-11) : le plus récent des deux
## fichiers en rotation ; sans vignette ni suppression.
func _auto_row() -> PanelContainer:
	var s: int = game.latest_auto()
	var meta: Dictionary = game._slot_meta(s) if s > 0 else {}
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", game._sbox(game.UI_CARD, 24, game.UI_LINE, 24))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 24)
	card.add_child(h)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(game._text(20, "Sauvegarde automatique · à chaque fin de mois et en quittant", game.UI_MUTED))
	if meta.is_empty():
		v.add_child(game._text(26, "Aucune pour l'instant" if bool(_opt("sauvegarde_auto", true)) else "Désactivée (Paramètres › Jeu)"))
	else:
		v.add_child(game._text(26, "%s · %s · %s habitants" % [meta.get("name", "Ma ville"), meta.get("map", "?"), game._fmt(int(meta.get("pop", 0)))]))
		v.add_child(game._text(19, "Enregistrée le %s" % _nice_date(str(meta.get("date", ""))), game.UI_MUTED))
	var b := _btn("Charger", func(): pass, 300.0)
	b.pressed.connect(_slot_pressed_btn.bind(s, b))
	b.custom_minimum_size.y = 72
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.disabled = meta.is_empty()
	h.add_child(b)
	return card


func _slot_card(s: int, latest: bool) -> PanelContainer:
	var meta: Dictionary = game._slot_meta(s)
	var save := _slots_mode == "save"
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(540, 0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", game._sbox(game.UI_CARD, 24, Color(0.3, 0.55, 1.0) if latest else game.UI_LINE, 0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	card.add_child(v)
	var thumb := TextureRect.new()
	thumb.custom_minimum_size = Vector2(540, 225)
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var tp: String = game._thumb_path(s)
	if not meta.is_empty() and FileAccess.file_exists(tp):
		var img := Image.load_from_file(tp)
		if img:
			thumb.texture = ImageTexture.create_from_image(img)
	if thumb.texture == null:
		var ph := ColorRect.new()
		ph.color = Color(0.09, 0.11, 0.14)
		ph.custom_minimum_size = Vector2(540, 225)
		v.add_child(ph)
	else:
		v.add_child(thumb)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 9)
	var m := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 24)
	m.add_child(body)
	v.add_child(m)
	body.add_child(game._text(20, "Emplacement %d%s" % [s, "  ·  dernière partie" if latest else ""], game.UI_MUTED))
	if meta.is_empty():
		body.add_child(game._text(30, "Vide"))
		body.add_child(game._text(20, "Sauvegardez une partie ici depuis le menu pause, ou fondez une nouvelle ville." if not save else "Emplacement libre : votre partie sera enregistrée ici.", game.UI_MUTED, 480.0))
	else:
		body.add_child(game._text(30, str(meta.get("name", "Ma ville"))))
		body.add_child(game._text(21, "%s · %s habitants" % [meta.get("map", "?"), game._fmt(int(meta.get("pop", 0)))], Color(0.77, 0.8, 0.86)))
		body.add_child(game._text(19, "Enregistrée le %s" % _nice_date(str(meta.get("date", ""))), game.UI_MUTED))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var main_txt := "Enregistrer ici" if save else "Charger"
	var b := _btn(main_txt, func(): pass, 380.0)
	b.pressed.connect(_slot_pressed_btn.bind(s, b))
	b.custom_minimum_size.y = 72
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.disabled = not save and meta.is_empty()
	if (save or latest) and not b.disabled:
		game._accent_button(b)
	row.add_child(b)
	if not meta.is_empty():
		var del := _btn("", func(): _delete_slot(s), 78.0)
		del.tooltip_text = "Supprimer"
		game._fx.set_icon(del, "trash", 30)
		del.icon = game._fx.icon("trash", 30, game.UI_BAD)
		del.custom_minimum_size.y = 72
		del.add_theme_color_override("font_color", game.UI_BAD)
		row.add_child(del)
	body.add_child(row)
	return card


## « 2026-12-04T16:40:01 » → « 4 déc. 2026 à 16 h 40 ».
func _nice_date(iso: String) -> String:
	var m := ["janv.", "févr.", "mars", "avr.", "mai", "juin", "juil.", "août", "sept.", "oct.", "nov.", "déc."]
	var p := iso.replace("T", " ").split(" ")
	if p.size() < 2:
		return iso
	var d := p[0].split("-")
	var t := p[1].split(":")
	if d.size() < 3 or t.size() < 2:
		return iso
	return "%d %s %s à %s h %s" % [int(d[2]), m[clampi(int(d[1]) - 1, 0, 11)], d[0], t[0], t[1]]


## Suppression en deux temps (« Supprimer » puis « Confirmer »).
func _delete_slot(s: int) -> void:
	var meta: Dictionary = game._slot_meta(s)
	confirm("Supprimer l'emplacement %d ?" % s, "« %s » sera effacée définitivement, aperçu compris." % str(meta.get("name", "Ma ville")), "Supprimer", _do_delete_slot.bind(s))


func _do_delete_slot(s: int) -> void:
	_del_armed = -1
	# La copie de secours part avec l'emplacement (S12) ; une copie « .v10.json » d'ancien
	# format n'est jamais supprimée automatiquement (P7-D1).
	for path in [game._slot_path(s), game._slot_path(s) + ".bak", game._slot_path(s) + ".tmp", game._thumb_path(s)]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	game._show_toast("Emplacement %d supprimé" % s)
	_fill_slots()


func _slot_pressed_btn(s: int, b: Button) -> void:
	game._fx.busy(b, "Enregistrement…" if _slots_mode == "save" else "Chargement…")
	await game.get_tree().process_frame
	await _slot_pressed(s)
	game._fx.done(b)


func _slot_pressed(s: int) -> void:
	if _slots_mode == "save":
		_slots.visible = false
		_pause.visible = false   # l'aperçu ne doit pas montrer le menu
		await game.get_tree().process_frame
		await game.get_tree().process_frame
		game._save(s)
		close_pause(true)
	else:
		_load_slot(s)


func _load_slot(s: int) -> void:
	_slots.visible = false
	if await game._load(s):
		_close_menu()
		await game.catch_up(game.absence_days())   # I-09-01 : rattrapage d'absence (chargement depuis l'interface seulement)
	elif game._load_question != "":
		# Fichier modifié hors du jeu ou trop de réparations (P7-D4) : le joueur décide. La
		# ville en cours n'a pas été touchée.
		confirm("Charger %s ?" % game._slot_name(s), "Attention : %s. La ville actuelle n'a pas été touchée." % game._load_question,
			"Charger quand même", _load_slot_forced.bind(s), true)


func _load_slot_forced(s: int) -> void:
	if await game._load(s, true):
		_close_menu()
		await game.catch_up(game.absence_days())   # I-09-01


## Emplacement enregistré le plus récemment (date du fichier) ; avec auto, la sauvegarde
## automatique la plus récente compte aussi (bouton « Continuer », I-01-11).
func _latest_slot(auto := false) -> int:
	var best := 0
	var best_t := 0
	var list := range(1, SLOTS + 1)
	if auto and game.latest_auto() > 0:
		list.append(game.latest_auto())
	for s in list:
		var t := FileAccess.get_modified_time(game._slot_path(s)) if FileAccess.file_exists(game._slot_path(s)) else 0
		if t > best_t:
			best_t = t
			best = s
	return best


# --- Menu pause --------------------------------------------------------------------------

var _paused_speed := 1.0


func _build_pause() -> void:
	_pause = Control.new()
	_pause.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.visible = false
	_root.add_child(_pause)
	var shade := ColorRect.new()
	shade.color = Color(0.024, 0.031, 0.047, 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.add_child(shade)
	var row := HBoxContainer.new()
	row.anchor_left = 0.5
	row.anchor_right = 0.5
	row.anchor_top = 0.5
	row.anchor_bottom = 0.5
	row.offset_left = -630
	row.offset_right = 630
	row.grow_vertical = Control.GROW_DIRECTION_BOTH
	row.add_theme_constant_override("separation", 30)
	_pause.add_child(row)
	var nav := PanelContainer.new()
	nav.custom_minimum_size = Vector2(690, 0)
	nav.add_theme_stylebox_override("panel", game._sbox(Color(0.024, 0.031, 0.047, 0.95), 30, game.UI_LINE, 33))
	row.add_child(nav)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	nav.add_child(box)
	box.add_child(game._text(39, "Pause"))
	var resume := _btn("Reprendre", close_pause, 620.0)
	resume.custom_minimum_size.y = 84
	resume.alignment = HORIZONTAL_ALIGNMENT_LEFT
	game._accent_button(resume)
	box.add_child(resume)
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
	box.add_child(game._text(18, "Outils de test", game.UI_MUTED))
	var tests := HBoxContainer.new()
	tests.add_theme_constant_override("separation", 12)
	for pair in [["Mesurer les performances", _measure], ["Test d'endurance (30 min)", _endurance]]:
		var b := _btn(pair[0], pair[1], 300.0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 20)
		game._ghost_button(b, Color(0.77, 0.8, 0.86))
		tests.add_child(b)
	box.add_child(tests)
	var quit := _btn("Quitter vers le menu principal", func(): confirm("Revenir au menu principal ?", "Ce qui n'a pas été sauvegardé sera perdu. Sauvegardez d'abord si besoin (bouton « Sauvegarder »).", "Quitter la partie", _to_main_menu), 620.0)
	quit.alignment = HORIZONTAL_ALIGNMENT_LEFT
	game._ghost_button(quit, Color(0.97, 0.65, 0.65))
	box.add_child(quit)
	var sum := PanelContainer.new()
	sum.custom_minimum_size = Vector2(570, 0)
	sum.add_theme_stylebox_override("panel", game._sbox(Color(0.024, 0.031, 0.047, 0.95), 30, game.UI_LINE, 33))
	row.add_child(sum)
	_sum_box = VBoxContainer.new()
	_sum_box.add_theme_constant_override("separation", 18)
	sum.add_child(_sum_box)
	game._fx.register_panel(_pause, "fade", row)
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
	for e in [["Habitants", g._fmt(g._pop), g.UI_TEXT], ["Moral", "%d %%" % int(g._avg_sat * 100.0), _status_col(g._avg_sat, 0.55, 0.35)],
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


func _restart_tutorial() -> void:
	close_pause()
	start_tutorial()


func _to_main_menu() -> void:
	_pause.visible = false
	open_menu()


func open_pause() -> void:
	_paused_speed = game._sim_speed if game._sim_speed > 0.0 else 1.0
	game._set_speed(0.0)
	hide_info()
	_fill_summary()
	_btn_planete.visible = game._map_type == game.MAP_PLANETE and not game._planete.is_empty()
	_pause.visible = true
	game._fx.stagger(_pause_box, 0.03, 0.08)


func close_pause(force := false) -> void:
	if not _pause.visible and not force:
		return
	_pause.visible = false
	_slots.visible = false
	_settings.visible = false
	game._set_speed(_paused_speed)


# --- Paramètres --------------------------------------------------------------------------

func _build_settings() -> void:
	_settings = _center_panel(1860)
	_root.add_child(_settings)
	_settings_box = VBoxContainer.new()
	_settings_box.add_theme_constant_override("separation", 27)
	_settings.add_child(_settings_box)


func _opt(key: String, def):
	return _cfg.get_value("jeu", key, def)


func _load_settings() -> void:
	_cfg.load(SETTINGS_PATH)
	_apply_settings()


func _apply_settings() -> void:
	_apply_display()
	var msaa := int(_opt("msaa", 1))   # 2× par défaut (à recaler après mesure sur le PC de référence)
	game.get_viewport().msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][msaa]
	var shadows := int(_opt("ombres", 1))
	RenderingServer.directional_shadow_atlas_set_size(2048 if shadows == 0 else 4096, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(
		RenderingServer.SHADOW_QUALITY_HARD if shadows == 0 else RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
	game.terrain_grass = bool(_opt("herbe", true))
	game._set_grass_visible(game.terrain_grass and (game._diag == null or game._diag.quality < 2))
	# Sonde de reflets : 4 à 9 ms de GPU par image mesurés sur téléphone → désactivée par défaut
	# (à remesurer sur le PC de référence).
	game.use_probe = bool(_opt("reflets", false))
	if game._probe:
		game._probe.visible = game.use_probe and (game._diag == null or game._diag.quality < 5)
	if game._weather:
		game._weather.auto = bool(_opt("meteo_auto", true))
	if game._diag:
		game._diag.auto_quality = bool(_opt("qualite_auto", true))
		game._diag.set_overlay(bool(_opt("mesures", false)))
		if not game._diag.auto_quality:
			game._diag.quality = 0
	game.vibrations = false   # sans objet sur PC ; l'option n'est plus affichée
	# Volumes (0 à 4 = 0 à 100 %) : bus audio s'ils existent (le son arrive plus tard).
	for pair in [["Master", "son_general", 4], ["Musique", "son_musique", 2], ["Ambiance", "son_ambiance", 3], ["Interface", "son_interface", 2]]:
		var bus := AudioServer.get_bus_index(pair[0])
		if bus >= 0:
			var v := int(_opt(pair[1], pair[2])) / 4.0
			AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(v, 0.001)))
			AudioServer.set_bus_mute(bus, v <= 0.0)
	if game._fx:
		game._fx.reduce = not bool(_opt("animations", true))
	_apply_scale()


## Taille de l'interface : la mise en page est dessinée pour 2340 × 1080 ; elle se réduit
## ou s'agrandit pour tenir dans la fenêtre (82 % en 1920 × 1080, 109 % en 2560 × 1440,
## 164 % en 3840 × 2160), puis le choix du joueur (petite / normale / grande) s'applique.
## Recalculée quand la fenêtre change de taille.
func _apply_scale() -> void:
	var ws := Vector2(game.get_tree().root.size)
	var auto := clampf(minf(ws.x / 2340.0, ws.y / 1080.0), 0.45, 3.0) if ws.x > 0.0 else 1.0
	game.get_tree().root.content_scale_factor = float(_opt("echelle", 1.0)) * auto


var _display_applied := ""


## Fenêtre (PC) : mode, taille, synchronisation verticale, limite d'images par seconde.
## Le mode et la taille ne sont appliqués que s'ils ont changé, pour ne pas défaire un
## redimensionnement fait à la souris.
func _apply_display() -> void:
	Engine.max_fps = [30, 60, 120, 0][clampi(int(_opt("limite_ips", 1)), 0, 3)]
	if DisplayServer.get_name() == "headless":
		return
	var vs := DisplayServer.VSYNC_ENABLED if bool(_opt("vsync", true)) else DisplayServer.VSYNC_DISABLED
	if DisplayServer.window_get_vsync_mode() != vs:
		DisplayServer.window_set_vsync_mode(vs)
	var full := int(_opt("affichage", 1)) == 1
	var size: Vector2i = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)][clampi(int(_opt("fenetre", 1)), 0, 2)]
	var key := "%s %s" % [full, size]
	if key == _display_applied:
		return
	_display_applied = key
	var mode := DisplayServer.window_get_mode()
	if full:
		if mode != DisplayServer.WINDOW_MODE_FULLSCREEN and mode != DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if mode != DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var usable := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	size = size.min(usable.size)
	DisplayServer.window_set_size(size)
	DisplayServer.window_set_position(usable.position + (usable.size - size) / 2)


## [libellé, clé, options, défaut, indication, type] ; type « b » = oui/non, « s » = échelle.
const SETTINGS_ROWS := {
	"Affichage": [["Mode", "affichage", ["Fenêtre", "Plein écran"], 1, "", ""],
		["Taille de la fenêtre", "fenetre", ["1280×720", "1600×900", "1920×1080"], 1, "mode Fenêtre", ""],
		["Synchro verticale", "vsync", ["Non", "Oui"], 1, "sans déchirure", "b"],
		["Images par seconde", "limite_ips", ["30", "60", "120", "Libre"], 1, "maximum", ""]],
	"Graphismes": [["Anticrénelage", "msaa", ["Désactivé", "2×", "4×"], 1, "bords lisses", ""],
		["Ombres", "ombres", ["Simples", "Douces"], 1, "", ""],
		["Herbe en 3D", "herbe", ["Non", "Oui"], 1, "carte suivante", "b"],
		["Reflets sur les vitres", "reflets", ["Non", "Oui"], 0, "coûteux", "b"],
		["Qualité automatique", "qualite_auto", ["Non", "Oui"], 1, "vise 60 img/s", "b"]],
	"Jeu": [["Météo automatique", "meteo_auto", ["Non", "Oui"], 1, "", "b"],
		["Sauvegarde automatique", "sauvegarde_auto", ["Non", "Oui"], 1, "chaque mois, en quittant", "b"],
		["Taille de l'interface", "echelle", ["Petite", "Normale", "Grande"], 1, "", "s"],
		["Mesures à l'écran", "mesures", ["Non", "Oui"], 0, "img/s, mémoire", "b"],
		["Animations", "animations", ["Réduites", "Normales"], 1, "mouvements de l'interface", "b"],
		["Décès liés aux incidents", "deces_incidents", ["Désactivés", "Réduits", "Réalistes"], 1, "secours en retard", ""],
		["Pannes des réseaux", "pannes", ["Désactivées", "Réduites", "Normales"], 1, "électricité, eau, déchets", ""],
		["Épisodes climatiques", "episodes", ["Désactivés", "Réduits", "Normaux"], 1, "canicule, inondation, sécheresse", ""],
		["Fin de partie par faillite", "fin_faillite", ["Désactivée", "Activée"], 1, "après 12 mois de tutelle", ""],
		["Rattrapage d'absence", "rattrapage", ["Désactivé", "Activé"], 1, "1 jour par minute, 30 au plus", ""],
		["Élections municipales", "elections", ["Désactivées", "Mandat de 3 ans", "Mandat de 6 ans", "Mandat de 9 ans"], 2, "18 jours de jeu pour 6 ans", ""]],
	"Son": [["Volume général", "son_general", ["0", "25", "50", "75", "100"], 4, "", ""],
		["Musique", "son_musique", ["0", "25", "50", "75", "100"], 2, "", ""],
		["Ambiance de la ville", "son_ambiance", ["0", "25", "50", "75", "100"], 3, "trafic, pluie", ""],
		["Sons de l'interface", "son_interface", ["0", "25", "50", "75", "100"], 2, "", ""]],
}


func open_settings() -> void:
	_clear(_settings_box)
	_settings_box.add_child(_panel_head("Paramètres", "", "Terminé", _close_settings, true))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 27)
	for group in SETTINGS_ROWS.keys():
		var sec := PanelContainer.new()
		sec.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sec.add_theme_stylebox_override("panel", game._sbox(game.UI_CARD, 21, Color(0.13, 0.16, 0.21), 24))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 15)
		sec.add_child(v)
		v.add_child(game._text(24, group, Color(0.77, 0.8, 0.86)))
		for r in SETTINGS_ROWS[group]:
			v.add_child(_setting_row(r))
		cols.add_child(sec)
	_settings_box.add_child(cols)
	_settings_box.add_child(game._text(20, "La qualité automatique baisse les réglages les plus coûteux quand le jeu passe sous 60 images par seconde, puis les remonte. Le son arrivera dans une prochaine version : ses réglages sont déjà enregistrés.", game.UI_MUTED, 1700.0))
	_settings.visible = true
	if _menu.visible:
		_menu_box.visible = false


func _close_settings() -> void:
	_settings.visible = false
	if _menu.visible:
		_show_main_menu()


func _setting_value(r: Array) -> int:
	var key: String = r[1]
	match String(r[5]):
		"b":
			return 1 if bool(_opt(key, int(r[3]) == 1)) else 0
		"s":
			var i := [0.85, 1.0, 1.2].find(float(_opt(key, 1.0)))
			return 1 if i < 0 else i
	return int(_opt(key, r[3]))


func _setting_row(r: Array) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	var h := HBoxContainer.new()
	var name_l: Label = game._text(21, r[0])
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(name_l)
	if String(r[4]) != "":
		h.add_child(game._text(18, r[4], game.UI_MUTED))
	v.add_child(h)
	var seg := PanelContainer.new()
	seg.add_theme_stylebox_override("panel", game._sbox(Color(0.043, 0.055, 0.075), 15, Color(0.13, 0.16, 0.21), 4))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	seg.add_child(row)
	var cur := _setting_value(r)
	var labels: Array = r[2]
	for i in labels.size():
		var b: Button = game._make_button(labels[i], 60.0, true)
		b.custom_minimum_size.y = 54
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 20)
		b.button_pressed = i == cur
		if i != cur:
			b.add_theme_stylebox_override("normal", game._sbox(Color(0, 0, 0, 0), 12, Color(0, 0, 0, 0), 6))
		b.pressed.connect(_set_setting.bind(r, i))
		row.add_child(b)
	v.add_child(seg)
	return v


func _set_setting(r: Array, i: int) -> void:
	var v: Variant = i
	match String(r[5]):
		"b":
			v = i == 1
		"s":
			v = [0.85, 1.0, 1.2][i]
	_cfg.set_value("jeu", r[1], v)
	_cfg.save(SETTINGS_PATH)
	_apply_settings()
	open_settings()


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
	_info = PanelContainer.new()
	_info.add_theme_stylebox_override("panel", game._sbox(Color(0.024, 0.031, 0.047, 0.9), 24, game.UI_LINE, 24))
	_info.offset_left = 24
	_info.offset_right = 24 + 680
	_info.offset_top = 210
	_info.visible = false
	_root.add_child(_info)
	var box := VBoxContainer.new()
	_info.add_child(box)
	_info_label = game._label(26)
	_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_label.custom_minimum_size = Vector2(620, 0)
	box.add_child(_info_label)
	_info_quotes = game._label(23, false)
	_info_quotes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_quotes.custom_minimum_size = Vector2(620, 0)
	_info_quotes.add_theme_color_override("font_color", Color(0.95, 0.85, 0.65))
	box.add_child(_info_quotes)
	_info_up = _btn("Agrandir", _upgrade_pressed, 620.0)
	box.add_child(_info_up)
	# Actions du bâtiment : centrer la caméra, démolir (confirmé), fermer.
	var acts := HBoxContainer.new()
	acts.add_theme_constant_override("separation", 12)
	for pair in [["Centrer", _center_info, "target"], ["Démolir", _ask_demolish, "trash"], ["Fermer", hide_info, "close"]]:
		var b := _btn(pair[0], pair[1], 0.0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		game._fx.set_icon(b, pair[2], 26)
		if pair[0] == "Démolir":
			b.add_theme_color_override("font_color", game.UI_BAD)
		acts.add_child(b)
	box.add_child(acts)
	game._fx.register_panel(_info, "left")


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
	_info_id = id
	_info.visible = true
	_refresh_info()


func hide_info() -> void:
	_info_id = -1
	_info.visible = false
	game._clear_preview()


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
	var problems: Array[String] = []
	if kind >= game.S_POWER:
		var s: Dictionary = game.SVC[kind]
		var slv: int = game._svc_lv(b)
		var has_lv: bool = game.SVC_LV_NAMES.has(kind)
		lines.append("%s  (%d × %d)%s" % [game._svc_name(b), b.w, b.d, ("   niveau %d / 3" % slv) if has_lv else ""])
		if float(b.get("build", 0.0)) > 0.0:
			lines.append("TRAVAUX EN COURS : %d %%  (le service continue de fonctionner)" % int(game._build_progress(b) * 100.0))
		lines.append("Entretien : %s €/mois   Budget : %d %%" % [game._fmt(int(s.upkeep * game.SVC_LV_UPKEEP[slv] * game._budget_f(kind))), int(game._budget.get(kind, 100))])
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
				problems.append("Aucun agent en poste : le service ne fonctionne pas encore")
			else:
				var nd := int(fi.need[0]) + int(fi.need[1]) + int(fi.need[2])
				var hd := int(fi.held[0]) + int(fi.held[1]) + int(fi.held[2])
				lines.append("Personnel : %d / %d agents (%d %%)   Qualité : %d %%" % [hd, nd, int(gi.rate_at(_info_id) * 100.0), int(float(fi.q) * 100.0)])
				if hd < nd:
					problems.append("Postes vacants : %d (recrutement parmi les chômeurs de la ville)" % (nd - hd))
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
	else:
		var names := ["", "Logements", "Commerce", "Bureaux", "Industrie", "Ferme"]
		var dn: String = game.DENS_NAMES[clampi(int(b.get("dens", 1)), 0, 2)]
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
			else:
				var acc: Array = eco.accounts(_info_id, b)
				var op: int = int(fe.open[0]) + int(fe.open[1]) + int(fe.open[2])
				lines.append("Entreprise : %s · activité %d %%" % [eco.type_name(b), int(eco.activity(b) * 100.0)])
				lines.append("Emplois : %d occupés / %d ouverts / %d possibles (sans diplôme %d, qualifiés %d, supérieurs %d)" % [int(acc[2]), op, cap,
					int(fe.held[0]), int(fe.held[1]), int(fe.held[2])])
				lines.append("Chiffre d'affaires %s\u00a0€/mois · charges %s\u00a0€/mois · trésorerie %s\u00a0€" % [_amt(acc[0]), _amt(acc[1]),
					_amt(b.get("ec", 0.0))])
				if float(b.get("ec", 0.0)) < 0.0:
					problems.append("entreprise en difficulté (fermeture sous %s\u00a0€ de trésorerie)" % _amt(eco.CASH_FAIL * float(acc[1])))
			var wcit = game._citizens
			if wcit:
				lines.append("Stationnement : %d / %d places%s" % [int(wcit.park_used(_info_id)), int(wcit.park_cap(_info_id)),
					("   (%d %% des voitures hier sans place)" % int(float(b.get("pfail", 0.0)) * 100.0)) if float(b.get("pfail", 0.0)) > 0.0 else ""])
				if float(b.get("pfail", 0.0)) > 0.3:
					problems.append("pas assez de places de stationnement (parking public ?)")
		if kind == game.Z_COM:
			lines.append("Clientèle : %d %% du besoin" % int(float(b.get("customers", 0.0)) * 100.0))
		lines.append("Satisfaction : %s   Valeur foncière : %s" % [_pct(b.sat), _pct(game._land[i])])
		lines.append("Électricité : %s   Eau : %s   Déchets : %s   Eaux usées : %s" % ["oui" if b.power else "NON", "oui" if b.water else "NON",
			"oui" if bool(b.get("waste", true)) else "NON", "oui" if bool(b.get("sewer", true)) else "NON"])
		lines.append("Rue éclairée la nuit : %s   Quartier %s (criminalité %s)" % ["oui" if game._light_at(i) > 0.0 else "NON",
			game._quarter_name(game._quarter(i)), _pct(game._q_crime[game._quarter(i)]) if game._q_crime.size() > 0 else "—"])
		lines.append("Santé %s · École %s · Police %s · Pompiers %s · Bus %s" % [
			_pct(cov[i]), _pct(cov[nn + i]), _pct(cov[2 * nn + i]), _pct(cov[3 * nn + i]), _pct(cov[5 * nn + i])])
		lines.append("Pollution %s · Bruit %s · Criminalité %s" % [_pct(game._pollution[i]), _pct(game._noise[i]), _pct(game._crime[i])])
		if not b.power and kind != game.Z_AGRI:
			problems.append("pas d'électricité")
		if not b.water:
			problems.append("pas d'eau")
		if not bool(b.get("waste", true)):
			problems.append("déchets non collectés (décharge ?)")
		if not bool(b.get("sewer", true)):
			problems.append("eaux usées non traitées (station d'épuration ?)")
		if game._light_at(i) <= 0.0:
			problems.append("rue sans éclairage la nuit")
		if game._pollution[i] > 0.4:
			problems.append("trop de pollution")
		if game._noise[i] > 0.5:
			problems.append("trop de bruit")
		if game._crime[i] > 0.4:
			problems.append("criminalité élevée (police ?)")
		if kind == game.Z_RES:
			if cov[i] < 0.2:
				problems.append("pas de clinique proche")
			if cov[nn + i] < 0.2:
				problems.append("pas d'école proche")
			if float(b.get("sick", 0.0)) > 0.3:
				problems.append("habitants malades")
		if cov[3 * nn + i] < 0.2:
			problems.append("pas de pompiers proches")
		if int(b.get("fire", 0)) > 0:
			problems.append("EN FEU")
		if int(b.get("occ", 0)) == game.OCC_CONDEMNED:
			problems.append("bâtiment condamné : démolition dans %d jour(s)" % maxi(0, game.DEMOLISH_DAYS - (game._last_day - int(b.get("condemned_on", game._last_day)))))
		elif game.is_abandoned(b):
			problems.append("bâtiment abandonné")
		if kind == game.Z_RES and float(b.get("unemp", 0.0)) > 0.25:
			problems.append("chômage élevé dans le quartier (emplois proches ?)")
		if game._misery[i] > 0.2:
			problems.append("campement de sans-abri à proximité")
		if kind == game.Z_RES and float(b.get("commute", 0.0)) > 30.0:
			problems.append("trajets trop longs (routes, bus, emplois proches)")
		if kind == game.Z_COM and float(b.get("customers", 1.0)) < 0.5:
			problems.append("pas assez de clients")
		if kind != game.Z_RES and game._vacancy > 0.2:
			problems.append("manque de main-d'œuvre")
	if not problems.is_empty():
		lines.append("Problèmes : " + ", ".join(problems))
	_info_label.text = "\n".join(lines)
	# Avis des habitants (ou de l'employeur), tirés de l'état réel du bâtiment.
	var quotes: Array[String] = []
	if game._missions:
		quotes = game._missions.resident_quotes(_info_id)
	_info_quotes.text = "\n".join(quotes)
	_info_quotes.visible = not quotes.is_empty()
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


# --- Conseils --------------------------------------------------------------------------

func _build_advice() -> void:
	_advice = PanelContainer.new()
	_advice.anchor_left = 1.0
	_advice.anchor_right = 1.0
	_advice.offset_left = -1100
	_advice.offset_right = -256
	_advice.offset_top = 122
	_advice.visible = false
	_root.add_child(_advice)
	_advice_box = VBoxContainer.new()
	_advice_box.add_theme_constant_override("separation", 10)
	_advice.add_child(_advice_box)


func toggle_advice() -> void:
	_advice.visible = not _advice.visible
	if _advice.visible:
		_refresh_advice()


func _refresh_advice() -> void:
	_clear(_advice_box)
	_advice_box.add_child(_heading("Conseils", 34))
	for e in game._advice():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var l: Label = game._label(24, false)
		l.text = "• " + str(e[0])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(620, 0)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		if e[1] != null:
			var p: Vector3 = e[1]
			row.add_child(_btn("Voir", func(): game._look_at_pos(p), 140.0))
		_advice_box.add_child(row)
	_advice_box.add_child(_btn("Fermer", func(): _advice.visible = false, 780.0))


# --- Barre du mode Flânerie -------------------------------------------------------------

func _build_flan_bar() -> void:
	_flan_bar = HBoxContainer.new()
	_flan_bar.anchor_top = 1.0
	_flan_bar.anchor_bottom = 1.0
	_flan_bar.offset_left = 24
	_flan_bar.offset_top = -110
	_flan_bar.offset_bottom = -24
	_flan_bar.add_theme_constant_override("separation", 10)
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
