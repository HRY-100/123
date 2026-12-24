extends Control
## Tutoriel interactif pas à pas : chaque étape met en lumière un bouton (le reste de
## l'écran s'assombrit, cadre pulsant, flèche), peut surligner des cases sur la carte et
## déplacer la caméra. Les étapes « action » avancent toutes seules quand le joueur a fait
## ce qui est demandé ; les étapes « explication » ont un bouton Suivant.

const Kit := preload("res://bench/ui/kit.gd")

var game
var ui
var _steps: Array = []
var _i := -1
var _acc := 0.0
var _t := 0.0
var _dims: Array[ColorRect] = []
var _frame: Panel
var _arrow: Control
var _bubble: PanelContainer
var _count: Label
var _title: Label
var _text: Label
var _next: Button
var _base_roads := 0
var _cam_start := Vector3.ZERO
var _dist_start := 0.0
var _street: Array[Vector2i] = []
var _zone_cells: Array[Vector2i] = []


class Arrow extends Control:
	var dir := Vector2.DOWN
	func _draw() -> void:
		var c := Kit.LIMBE
		var s := size * 0.5
		var pts: PackedVector2Array
		if dir == Vector2.DOWN:
			pts = PackedVector2Array([Vector2(0, 0), Vector2(size.x, 0), Vector2(s.x, size.y)])
		elif dir == Vector2.UP:
			pts = PackedVector2Array([Vector2(0, size.y), Vector2(size.x, size.y), Vector2(s.x, 0)])
		elif dir == Vector2.RIGHT:
			pts = PackedVector2Array([Vector2(0, 0), Vector2(0, size.y), Vector2(size.x, s.y)])
		else:
			pts = PackedVector2Array([Vector2(size.x, 0), Vector2(size.x, size.y), Vector2(0, s.y)])
		draw_colored_polygon(pts, c)


func setup(g, u) -> void:
	game = g
	ui = u
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	for k in 4:
		var r := ColorRect.new()
		r.color = Color(0, 0, 0, 0.5)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
		_dims.append(r)
	_frame = Panel.new()
	var fs := StyleBoxFlat.new()
	fs.bg_color = Color(0, 0, 0, 0)
	fs.set_border_width_all(6)
	fs.border_color = game.Charte.LIMBE
	fs.set_corner_radius_all(16)
	_frame.add_theme_stylebox_override("panel", fs)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	_arrow = Arrow.new()
	_arrow.size = Vector2(56, 44)
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_arrow)
	_bubble = PanelContainer.new()
	_bubble.custom_minimum_size = Vector2(760, 0)
	_bubble.add_theme_stylebox_override("panel", game.Charte.cadre(Color(game.Charte.FOND, 0.94), 30, Color(game.Charte.LIMBE, 0.2), 22))
	add_child(_bubble)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_bubble.add_child(box)
	_count = game._label(20, false)
	_count.modulate = Color(0.6, 0.8, 1.0)
	box.add_child(_count)
	_title = game.Charte.titre(28, "", game.Charte.TEXTE, true)
	box.add_child(_title)
	_text = game._label(25, false)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(720, 0)
	box.add_child(_text)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	_next = game._make_button("Suivant", 220.0, false)
	_next.pressed.connect(_advance)
	row.add_child(_next)
	var skip: Button = game._make_button("Passer l'étape", 240.0, false)
	skip.pressed.connect(_advance)
	row.add_child(skip)
	var quit: Button = game._make_button("Quitter", 180.0, false)
	quit.pressed.connect(stop)
	row.add_child(quit)
	_build_steps()


# --- Étapes ------------------------------------------------------------------------------

func _s(chapter: String, title: String, text: String, target: Callable, check: Callable, enter := Callable()) -> Dictionary:
	return {"chapter": chapter, "title": title, "text": text, "target": target, "check": check, "enter": enter}


func _none() -> Control:
	return null


func _build_steps() -> void:
	var T = game.Tool
	_steps = [
		_s("Bienvenue", "Bienvenue maire !", "Vous allez bâtir une ville vivante : chaque habitant a un logement, un travail, des trajets et un moral. Ce tutoriel vous montre les bases, puis les dynamiques de la ville.", _none, Callable()),
		_s("Caméra", "Se déplacer", "Glissez avec le clic gauche ou droit (ou ZQSD / flèches) pour vous déplacer, molette pour zoomer, clic milieu glissé (ou A / E) pour pivoter. Double-cliquez pour zoomer vers un point. Essayez !", _none,
			func(): return game._goal_target.distance_to(_cam_start) > 30.0 or absf(game._goal_dist - _dist_start) > _dist_start * 0.25,
			_enter_camera),
		_s("Routes", "Les routes d'abord", "Tout commence par les routes : un bâtiment ne pousse que le long d'une rue. Cliquez sur « Route » (raccourci 2).", func(): return game._tool_buttons[T.ROAD],
			func(): return game._tool == T.ROAD),
		_s("Routes", "Tracer une rue", "Choisissez « Rue », puis cliquez-glissez depuis la route de départ le long des cases surlignées. Le coût s'affiche pendant le tracé ; un clic droit abandonne le tracé, la flèche à gauche (Ctrl+Z) défait une erreur.", func(): return game._sub_rows[T.ROAD],
			func(): return game._road_count >= _base_roads + 4,
			_enter_street),
		_s("Zones", "Les zones", "Les zones indiquent ce qui peut se construire : R logements, C commerces, B bureaux, I industrie, A agriculture. Cliquez sur « Résid. » (raccourci 3).", func(): return game._tool_buttons[T.RES],
			func(): return game._tool == T.RES),
		_s("Zones", "Zoner des logements", "Cliquez-glissez le long de votre rue pour zoner les cases surlignées. On construit jusqu'à 3 cases de la route ; en rouge, une case n'est pas desservie.", _none,
			func(): return ui._zones(game.Z_RES) >= 8,
			func(): _show_cells(_zone_cells)),
		_s("Demande", "La demande", "Ces jauges montrent ce que la ville réclame. Un bâtiment n'apparaît que si sa zone est demandée : des logements attirent des clients pour les commerces, qui offrent des emplois…", func(): return game._demand_bars[1].get_parent().get_parent(), Callable()),
		_s("Zones", "Commerces et agriculture", "Zonez quelques cases de commerce (« Comm. ») et d'agriculture (« Agri. ») : ils donnent du travail aux habitants et nourrissent la ville.", func(): return game._tool_buttons[T.COM],
			func(): return ui._zones(game.Z_COM) >= 4 and ui._zones(game.Z_AGRI) >= 4,
			func(): _show_cells([])),
		_s("Réseaux", "Électricité et eau", "Sans électricité ni eau, personne ne vient habiter. Ouvrez « Service ».", func(): return game._tool_buttons[T.SERVICE],
			func(): return game._tool == T.SERVICE),
		_s("Réseaux", "Une centrale", "Choisissez la centrale électrique et posez-la au bord d'une route. Le courant circule par les routes reliées entre elles.", func(): return game._svc_buttons[game.S_POWER],
			func(): return game._count_kind(game.S_POWER) >= 1),
		_s("Réseaux", "Un château d'eau", "Posez maintenant un château d'eau, lui aussi au bord d'une route reliée.", func(): return game._svc_buttons[game.S_WATER],
			func(): return game._count_kind(game.S_WATER) >= 1),
		_s("Réseaux", "Les pastilles", "Au-dessus des bâtiments, des pastilles signalent les problèmes : jaune = pas d'électricité, bleu = pas d'eau, rouge = incendie, gris = abandonné.", _none, Callable()),
		_s("Temps", "Faire passer le temps", "Accélérez le temps. Les chantiers (échafaudages, grues) deviennent des bâtiments, puis les habitants emménagent peu à peu.", func(): return game._speed_buttons[4.0],
			func(): return game._sim_speed >= 2.0),
		_s("Temps", "Les premiers habitants", "Attendez d'avoir 40 habitants. La date et l'heure défilent au pied de la planète : la journée a ses heures de pointe, la semaine ses week-ends.", func(): return game._hud_pop,
			func(): return game._pop >= 40),
		_s("Fiche", "Inspecter un bâtiment", "Choisissez l'outil « Caméra », puis cliquez sur un immeuble : sa fiche s'ouvre à côté, reliée par un trait. « Régler » vous donne de quoi résoudre un problème, « Tout voir » montre le détail.", func(): return game._tool_buttons[T.CAMERA],
			func(): return ui._info_id >= 0),
		_s("Gestion", "La carte vivante", "Ouvrez « Gestion » : chaque ligne de gauche colore la ville. « À régler » mène de chaque problème à sa solution ; un clic sur un quartier, puis sur un bâtiment, donne le détail ; la frise du bas revoit un jour passé.", func(): return game._budget_button,
			func(): return game._gestion.visible_now()),
		_s("Budget", "La règle d'or", "Gardez un solde mensuel positif. Les impôts rapportent selon les habitants réellement logés et les entreprises qui tournent ; un impôt trop élevé fait fuir. Six mois dans le rouge : faillite.", func(): return game._hud_money, Callable(),
			func(): game._gestion.close()),
		_s("Emploi", "Emploi et chômage", "Les habitants sont embauchés près de chez eux. Sans emplois proches, le chômage monte, le quartier décline : immeubles abandonnés, sans-abri, soupes populaires. Cliquez sur les vues, à gauche (raccourci V : vue suivante), puis choisissez « Chômage ».", func(): return game._view_button,
			func(): return game._view == 10),
		_s("Services", "Services publics", "Au palier Village (300 habitants), cliniques, écoles, police et pompiers se débloquent. Chacun a une zone d'effet et une capacité : saturé, il perd en efficacité. La vue « Services » montre leur couverture.", func(): return game._view_button, Callable(),
			_reset_view),
		_s("Trafic", "Trafic et transports", "Les voitures sont les habitants partis au travail : bouchons vers 8 h et 18 h. Avenues, routes de délestage et lignes de bus (outil « Lignes », avec un dépôt) raccourcissent les trajets.", func(): return null if game._tool_buttons[T.BUSLINE].disabled else game._tool_buttons[T.BUSLINE], Callable()),
		_s("Aide", "Conseils et Annuler", "Les conseils, à droite, listent les problèmes de la ville et vous emmènent sur place avec « Voir ». À gauche, la flèche annule la dernière action.", func(): return game._advice_button, Callable()),
		_s("Plaisir", "Flânerie et météo", "Le promeneur, à gauche, vous emmène dans vos rues à hauteur d'homme, ou en plans de cinéma. Le nuage change le temps.", func(): return game._flan_button, Callable()),
		_s("Objectif", "À vous de jouer !", "Premier objectif : 300 habitants pour devenir un Village. Gardez un œil sur la demande, le moral, le budget et les conseils. Bonne construction !", _none, Callable()),
	]


func _enter_camera() -> void:
	_cam_start = game._goal_target
	_dist_start = game._goal_dist


func _enter_street() -> void:
	_base_roads = game._road_count
	_suggest_street()


func _reset_view() -> void:
	game._view = 0
	game.nommer_vue()
	game._update_view()


## Rue conseillée : vers le nord depuis la route de départ, sur une colonne constructible.
func _suggest_street() -> void:
	var N: int = game.N
	var row := N >> 1
	_street.clear()
	_zone_cells.clear()
	for dx in [4, -4, 8, -8, 12, 2]:
		var x: int = (N >> 1) + int(dx)
		var ok := true
		var cells: Array[Vector2i] = []
		for k in range(1, 9):
			var i := (row - k) * N + x
			if not game._buildable(i) or game._road[i] != 0 or game._lot[i] >= 0:
				ok = false
				break
			cells.append(Vector2i(x, row - k))
		if ok:
			_street = cells
			for c in cells:
				if game._buildable(c.y * N + c.x + 1):
					_zone_cells.append(Vector2i(c.x + 1, c.y))
			break
	_show_cells(_street)
	if not _street.is_empty():
		game._look_at_pos(game._cell_pos(_street[3].x, _street[3].y))


func _show_cells(cells: Array) -> void:
	var typed: Array[Vector2i] = []
	for c in cells:
		typed.append(c)
	game._fill_plain(game._tuto_mmi, typed, Color(0.35, 0.65, 1.0, 0.45), 0.4)


# --- Déroulement -------------------------------------------------------------------------

func start() -> void:
	visible = true
	_i = -1
	_advance()


func stop() -> void:
	visible = false
	_i = -1
	_show_cells([])


func _advance() -> void:
	_i += 1
	if _i >= _steps.size():
		stop()
		game._show_toast("Tutoriel terminé. Bonne construction !")
		return
	var st: Dictionary = _steps[_i]
	if st.enter.is_valid():
		st.enter.call()
	_count.text = "Étape %d / %d — %s" % [_i + 1, _steps.size(), st.chapter]
	_title.text = st.title
	_text.text = st.text
	_next.visible = not st.check.is_valid()
	_next.text = "Terminer" if _i == _steps.size() - 1 else "Suivant"


func _process(delta: float) -> void:
	if not visible or _i < 0:
		return
	_t += delta
	var st: Dictionary = _steps[_i]
	_acc += delta
	if _acc > 0.25 and st.check.is_valid():
		_acc = 0.0
		if st.check.call():
			game._show_toast("Bien joué !")
			_advance()
			return
	# Cadre, assombrissement et flèche autour de la cible.
	var target: Control = st.target.call()
	var vs := get_viewport_rect().size
	_bubble.custom_minimum_size.x = minf(760.0, vs.x - 60.0)
	_text.custom_minimum_size.x = _bubble.custom_minimum_size.x - 40.0
	var has := target != null and target.is_visible_in_tree()
	_frame.visible = has
	_arrow.visible = has
	if has:
		var r := target.get_global_rect().grow(8.0)
		_frame.position = r.position
		_frame.size = r.size
		_frame.modulate = Color(1, 1, 1, 0.55 + 0.45 * sin(_t * 5.0))
		_dims[0].position = Vector2.ZERO
		_dims[0].size = Vector2(vs.x, r.position.y)
		_dims[1].position = Vector2(0, r.end.y)
		_dims[1].size = Vector2(vs.x, vs.y - r.end.y)
		_dims[2].position = Vector2(0, r.position.y)
		_dims[2].size = Vector2(r.position.x, r.size.y)
		_dims[3].position = Vector2(r.end.x, r.position.y)
		_dims[3].size = Vector2(vs.x - r.end.x, r.size.y)
		for d in _dims:
			d.visible = true
		# Bulle et flèche : au-dessus si la cible est en bas, à gauche si elle est à droite.
		var bob := sin(_t * 6.0) * 8.0
		var bs := _bubble.get_combined_minimum_size()
		if r.position.y > vs.y * 0.55:
			_arrow.dir = Vector2.DOWN
			_arrow.position = Vector2(r.get_center().x - 28, r.position.y - 54 + bob)
			var x := clampf(r.get_center().x - bs.x * 0.5, 20, vs.x - bs.x - 20)
			_bubble.position = Vector2(x, minf(r.position.y - 70, game._cadran.bord(x, x + bs.x) - 20) - bs.y)
		elif r.position.x > vs.x * 0.6:
			_arrow.dir = Vector2.RIGHT
			_arrow.position = Vector2(r.position.x - 60 + bob, r.get_center().y - 22)
			_bubble.position = Vector2(r.position.x - 80 - bs.x, clampf(r.get_center().y - bs.y * 0.5, 120, vs.y - bs.y - 20))
		else:
			_arrow.dir = Vector2.UP
			_arrow.position = Vector2(r.get_center().x - 28, r.end.y + 10 - bob)
			_bubble.position = Vector2(clampf(r.get_center().x - bs.x * 0.5, 20, vs.x - bs.x - 20), r.end.y + 66)
		_arrow.queue_redraw()
	else:
		for d in _dims:
			d.visible = false
		var bs := _bubble.get_combined_minimum_size()
		_bubble.position = Vector2((vs.x - bs.x) * 0.5, game._cadran.haut_libre() + 72.0 * game._cadran.e)
