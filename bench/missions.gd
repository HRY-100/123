extends CanvasLayer
## Gameplay (bloc « Envie de jouer ») : demandes des quartiers (missions récompensées),
## décisions à dilemme, journal local « Le Quotidien », primes en argent bien visibles,
## avis des habitants sur la fiche d'un bâtiment.

const MAX_MISSIONS := 3
const MAX_MANDAT := 5     # I-08-04 (05_08 §C.6 bis) : objectifs du mandat affichés en plus des demandes des quartiers
const JOURNAL_MAX := 30
const DISTRICT := 8      # un quartier = bloc de 8 × 8 cases

# Noms de quartiers (64 noms uniques : 32 noms × Nord / Sud).
const DISTRICT_NAMES := ["les Tilleuls", "la Gare", "Saint-Roch", "Bellevue", "le Moulin", "les Peupliers",
	"la Croix-Blanche", "le Port", "les Chênes", "Montplaisir", "la Fontaine", "les Lilas", "le Marché",
	"Beauséjour", "la Colline", "les Acacias", "le Pont", "Saint-Michel", "les Vignes", "la Prairie",
	"le Château", "les Rosiers", "Belle-Île", "le Canal", "les Charmilles", "la Roseraie", "Champfleuri",
	"le Faubourg", "les Glycines", "la Source", "le Clos", "les Platanes"]
const FIRST_NAMES := ["Camille", "Lucas", "Nora", "Hugo", "Inès", "Karim", "Léa", "Paul", "Yasmine", "Théo",
	"Chloé", "Mamadou", "Sofia", "Julien", "Amina", "Louis", "Manon", "Rachid", "Élise", "Antoine", "Zoé",
	"Mehdi", "Claire", "Bastien", "Fatou", "Gabriel", "Lina", "Victor", "Sarah", "Noah"]
const JOBS := ["infirmière", "boulanger", "étudiante", "retraité", "chauffeur de bus", "professeure", "caissier",
	"développeuse", "électricien", "comptable", "aide-soignante", "livreur", "artisan", "serveuse", "ingénieur"]

# [cas de couverture] : titre, objectif, récompense, type de service conseillé (pour le palier).
const COVER := {
	0: ["%s réclame une clinique de proximité", 0.45, 3000, 12],
	1: ["Les parents de %s veulent une école proche", 0.45, 3500, 13],
	2: ["Insécurité à %s : les habitants demandent la police", 0.4, 3000, 14],
	3: ["%s s'inquiète des incendies : une caserne est demandée", 0.4, 3000, 15],
	4: ["%s manque de verdure : les habitants veulent un parc", 0.5, 1500, 16],
	5: ["%s voudrait être desservi par le bus", 0.4, 4000, 21],
}

var game
var missions: Array = []          # missions en cours (dictionnaires)
var journal: Array = []           # [date, titre, texte], le plus récent en premier
var _next_mission_day := 3
var _next_dilemma_day := 18
var _last_week := -1
var _last_head := ""
var _week_pop := 0
var _done_count := 0
var _hw_offered := -1            # I-08-02 : début de la dernière canicule déjà proposée en dilemme
var _dilemma: Dictionary = {}
var _speed_before := 1.0

var _root: Control
var _mis_panel: PanelContainer
var _mis_box: VBoxContainer
var _jr_panel: PanelContainer
var _jr_box: VBoxContainer
var _dl_panel: PanelContainer
var _dl_shade: ColorRect
var _dl_title: Label
var _dl_text: Label
var _dl_cards: Array = []         # [{btn, title, desc, chips}] des deux choix
var _mis_button: Button
var _floats: Array = []           # [label, âge]
var _refresh_acc := 0.0


var _rng := RandomNumberGenerator.new()


func setup(g) -> void:
	game = g
	_rng = g._registry.rng("missions")   # I-01-07 : plus de tirage sur le générateur global
	layer = 125
	_root = Control.new()
	_root.theme = game._theme
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	if game._side_col:
		_mis_button = game._make_button("Missions", 220.0, false)
		_mis_button.pressed.connect(toggle_missions)
		game._side_col.add_child(_mis_button)
		var jb: Button = game._make_button("Journal", 220.0, false)
		jb.pressed.connect(toggle_journal)
		game._side_col.add_child(jb)
		_mis_button.custom_minimum_size.y = 62
		_mis_button.tooltip_text = "Demandes des quartiers   [M]"
		jb.tooltip_text = "Journal de la ville   [J]"
		jb.custom_minimum_size.y = 62
		for pair in [[_mis_button, "flag"], [jb, "news"]]:
			pair[0].alignment = HORIZONTAL_ALIGNMENT_LEFT
			game._fx.set_icon(pair[0], pair[1], 28)
	_mis_panel = _side_panel("Demandes des quartiers")
	_mis_box = _mis_panel.get_child(0).get_child(1) as VBoxContainer
	_jr_panel = _side_panel("Le Quotidien de " + str(game._city_name))
	_jr_box = _jr_panel.get_child(0).get_child(1) as VBoxContainer
	# Journal : page de quotidien (papier clair, titres à empattements).
	_jr_panel.add_theme_stylebox_override("panel", game._sbox(Color(0.953, 0.937, 0.902), 30, Color(0, 0, 0, 0), 36))
	var jt: Label = _jr_panel.get_child(0).get_child(0).get_child(0)
	jt.add_theme_color_override("font_color", Color(0.11, 0.1, 0.09))
	jt.add_theme_font_override("font", _serif())
	jt.add_theme_font_size_override("font_size", 48)
	jt.add_theme_constant_override("outline_size", 0)
	_build_dilemma()


func reset() -> void:
	missions.clear()
	journal.clear()
	_next_mission_day = 3
	_next_dilemma_day = 18
	_last_week = -1
	_last_head = ""
	_week_pop = 0
	_done_count = 0
	_hw_offered = -1
	_dilemma = {}
	if _dl_shade:
		_dl_shade.visible = false
	_refresh_mission_button()


func save_data() -> Dictionary:
	return {"missions": missions, "journal": journal, "nm": _next_mission_day, "nd": _next_dilemma_day,
		"lw": _last_week, "wp": _week_pop, "dc": _done_count, "hw": _hw_offered}


func load_data(d: Dictionary) -> void:
	reset()
	if d.is_empty():
		return
	for m in d.get("missions", []):
		var mm: Dictionary = m
		for k in ["dx", "dz", "slot", "reward", "days"]:
			if mm.has(k):
				mm[k] = int(mm[k])
		missions.append(mm)
	for j in d.get("journal", []):
		journal.append([str(j[0]), str(j[1]), str(j[2])])
	_next_mission_day = int(d.get("nm", 3))
	_next_dilemma_day = int(d.get("nd", 18))
	_last_week = int(d.get("lw", -1))
	_week_pop = int(d.get("wp", 0))
	_done_count = int(d.get("dc", 0))
	_hw_offered = int(d.get("hw", -1))
	_refresh_mission_button()


# --- Interface ---------------------------------------------------------------------

func _side_panel(title: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", game._sbox(Color(0.024, 0.031, 0.047, 0.94), 30, game.UI_LINE, 30))
	p.offset_left = 24
	p.offset_top = 132
	p.offset_right = 24 + 1140
	p.visible = false
	_root.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var t: Label = game._label(30, false)
	t.text = title
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	v.add_child(box)
	var close: Button = game._make_button("Fermer", 160.0, false)
	close.pressed.connect(func(): p.visible = false)
	head.add_child(close)
	return p


func toggle_missions() -> void:
	_mis_panel.visible = not _mis_panel.visible
	_jr_panel.visible = false
	if _mis_panel.visible:
		_fill_missions()


func toggle_journal() -> void:
	_jr_panel.visible = not _jr_panel.visible
	(_jr_panel.get_child(0).get_child(0).get_child(0) as Label).text = "Le Quotidien de " + str(game._city_name)
	_mis_panel.visible = false
	if _jr_panel.visible:
		_fill_journal()


func _clear(box: Container) -> void:
	for c in box.get_children():
		c.queue_free()


func _fill_missions() -> void:
	_clear(_mis_box)
	var pol = game.get("_politics")
	if pol and not pol.objectives.is_empty():   # I-08-04 : objectifs du mandat (promesses de la liste élue)
		var el: Dictionary = pol.lists.get(pol.elected, {})
		_mis_box.add_child(game._text(22, "Objectifs du mandat · %s" % str(el.get("liste", "")), game.UI_ACCENT))
		for o in pol.objectives.slice(0, MAX_MANDAT):
			var pr: Array = pol.promise_progress(o)
			var etat: String = {"en_cours": "en cours", "tenue": "tenue", "compromise": "compromise", "abandonnee": "abandonnée", "non_tenue": "non tenue"}.get(str(o.etat), str(o.etat))
			_mis_box.add_child(game._text(20, "• %s — %s (%s)" % [pol.PROMISES[str(o.cle)].nom, etat, str(pr[2])],
				game.UI_GOOD if str(o.etat) == "tenue" else (game.UI_BAD if str(o.etat) in ["abandonnee", "compromise", "non_tenue"] else game.UI_TEXT), 1060.0))
		if pol.next_election >= 0:
			_mis_box.add_child(game._text(19, "Échéance : élections au jour %d" % int(pol.next_election), game.UI_MUTED))
	_mis_box.add_child(game._text(20, "%d en cours · %d accomplies · récompenses versées par l'État" % [missions.size(), _done_count], game.UI_MUTED))
	if missions.is_empty():
		_mis_box.add_child(game._text(24, "Aucune demande pour l'instant. Les quartiers se manifestent quand quelque chose leur manque.", game.UI_TEXT, 1060.0))
		return
	for m in missions:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", game._sbox(game.UI_CARD, 21, Color(0.13, 0.16, 0.21), 24))
		_mis_box.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 24)
		card.add_child(row)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 10)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(v)
		v.add_child(game._text(24, str(m.title), game.UI_TEXT, 820.0))
		v.add_child(game._text(19, str(m.hint), game.UI_MUTED, 820.0))
		var prog: Array = _progress(m)
		var pb := ProgressBar.new()
		pb.show_percentage = false
		pb.custom_minimum_size = Vector2(0, 15)
		pb.value = _progress_ratio(m) * 100.0
		var fill := StyleBoxFlat.new()
		fill.bg_color = game.UI_ACCENT
		fill.set_corner_radius_all(8)
		pb.add_theme_stylebox_override("fill", fill)
		v.add_child(pb)
		var info := HBoxContainer.new()
		info.add_theme_constant_override("separation", 27)
		info.add_child(game._text(19, "Avancement : " + str(prog[1])))
		info.add_child(game._text(19, "Reste %d jours" % int(m.days), game.UI_WARN if int(m.days) < 10 else Color(0.77, 0.8, 0.86)))
		info.add_child(game._text(19, "Récompense %s €" % game._fmt(int(m.reward)), game.UI_GOOD))
		v.add_child(info)
		if int(m.get("dx", -1)) >= 0:
			var see: Button = game._make_button("Voir", 130.0, false)
			see.custom_minimum_size.y = 72
			game._accent_button(see)
			see.pressed.connect(_look_district.bind(int(m.dx), int(m.dz)))
			row.add_child(see)


## Avancement d'une demande entre 0 et 1 (pour la barre).
func _progress_ratio(m: Dictionary) -> float:
	match str(m.type):
		"cover":
			var st := _district_stats(int(m.dx), int(m.dz))
			return clampf(float(st.cov[int(m.slot)]) / maxf(float(m.target), 0.01), 0.0, 1.0)
		"jobs":
			var st := _district_stats(int(m.dx), int(m.dz))
			return clampf(1.0 - (float(st.unemp) - float(m.target)) / 0.3, 0.0, 1.0)
		"growth":
			return clampf(float(game._pop) / maxf(float(m.target), 1.0), 0.0, 1.0)
		"homeless":
			return clampf(1.0 - float(game._street) / 60.0, 0.0, 1.0)
		"traffic":
			return clampf(1.0 - (float(game._sim.stat_stopped) - 0.15) / 0.3, 0.0, 1.0) if game._sim else 0.0
	return 0.0


func _fill_journal() -> void:
	_clear(_jr_box)
	if journal.is_empty():
		_jr_box.add_child(game._text(24, "Le premier numéro paraîtra à la fin de la semaine.", Color(0.23, 0.21, 0.18)))
		return
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1060, 640)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_jr_box.add_child(scroll)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 22)
	scroll.add_child(v)
	for j in journal:
		var art := VBoxContainer.new()
		art.add_theme_constant_override("separation", 6)
		art.add_child(game._text(16, str(j[0]).to_upper(), Color(0.42, 0.4, 0.35)))
		var t: Label = game._text(32, str(j[1]), Color(0.11, 0.1, 0.09), 1020.0)
		t.add_theme_font_override("font", _serif())
		art.add_child(t)
		art.add_child(game._text(21, str(j[2]), Color(0.23, 0.21, 0.18), 1020.0))
		v.add_child(art)
		var sep := ColorRect.new()
		sep.color = Color(0.81, 0.78, 0.72)
		sep.custom_minimum_size = Vector2(0, 2)
		v.add_child(sep)


var _serif_font: SystemFont


func _serif() -> SystemFont:
	if _serif_font == null:
		_serif_font = SystemFont.new()
		_serif_font.font_names = PackedStringArray(["Noto Serif", "serif", "Georgia", "Times New Roman"])
		_serif_font.font_weight = 700
	return _serif_font


func _refresh_mission_button() -> void:
	if _mis_button:
		_mis_button.text = "Missions (%d)" % missions.size() if not missions.is_empty() else "Missions"


func _look_district(dx: int, dz: int) -> void:
	var cx := dx * DISTRICT + DISTRICT * 0.5 - 0.5
	var cz := dz * DISTRICT + DISTRICT * 0.5 - 0.5
	game._look_at_pos(game._cell_pos(cx, cz))
	_mis_panel.visible = false


func _build_dilemma() -> void:
	_dl_panel = PanelContainer.new()
	_dl_panel.add_theme_stylebox_override("panel", game._sbox(Color(0.059, 0.071, 0.094, 0.98), 33, game.UI_LINE, 48))
	_dl_panel.anchor_left = 0.5
	_dl_panel.anchor_right = 0.5
	_dl_panel.anchor_top = 0.5
	_dl_panel.anchor_bottom = 0.5
	_dl_panel.offset_left = -780
	_dl_panel.offset_right = 780
	_dl_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	# Voile plein écran : le reste de l'interface est bloqué tant que le maire n'a pas choisi.
	_dl_shade = ColorRect.new()
	_dl_shade.color = Color(0.016, 0.02, 0.03, 0.66)
	_dl_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dl_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_dl_shade.visible = false
	_root.add_child(_dl_shade)
	_dl_shade.add_child(_dl_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 27)
	_dl_panel.add_child(v)
	var head := HBoxContainer.new()
	var kicker: Label = game._text(20, "DÉCISION DU MAIRE", Color(0.5, 0.7, 1.0))
	kicker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(kicker)
	head.add_child(game._chip("Le temps est en pause", game.UI_MUTED))
	v.add_child(head)
	_dl_title = game._text(51, "", game.UI_TEXT, 1440.0)
	v.add_child(_dl_title)
	_dl_text = game._text(27, "", Color(0.77, 0.8, 0.86), 1360.0)
	v.add_child(_dl_text)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 27)
	v.add_child(row)
	_dl_cards.clear()
	for i in 2:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 230)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var first := i == 0
		b.add_theme_stylebox_override("normal", game._sbox(Color(0.1, 0.13, 0.19) if first else game.UI_CARD2, 24, game.UI_ACCENT if first else game.UI_LINE, 30))
		b.add_theme_stylebox_override("hover", game._sbox(Color(0.12, 0.16, 0.24), 24, game.UI_ACCENT, 30))
		b.pressed.connect(_choose.bind(i))
		var cv := VBoxContainer.new()
		cv.set_anchors_preset(Control.PRESET_FULL_RECT)
		cv.offset_left = 30
		cv.offset_right = -30
		cv.offset_top = 27
		cv.offset_bottom = -24
		cv.add_theme_constant_override("separation", 12)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(cv)
		var t: Label = game._text(27, "")
		var d: Label = game._text(22, "", Color(0.77, 0.8, 0.86), 600.0)
		var chips := HFlowContainer.new()
		chips.add_theme_constant_override("h_separation", 10)
		chips.add_theme_constant_override("v_separation", 8)
		chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for c in [t, d]:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cv.add_child(c)
		cv.add_child(chips)
		row.add_child(b)
		_dl_cards.append({"btn": b, "title": t, "desc": d, "chips": chips})
	v.add_child(game._text(20, "La décision paraîtra dans Le Quotidien. Ses effets s'estompent au fil des mois.", game.UI_MUTED))


## Pastilles des effets d'un choix (vert : bon, rouge : coûteux, orange : à surveiller).
func _fx_chips(fx: Dictionary) -> Array:
	var out := []
	var zn := ["", "logements", "commerces", "bureaux", "industrie", "agriculture"]
	if fx.has("money"):
		var m := int(fx.money)
		out.append(["%s%s €" % ["+" if m > 0 else "", game._fmt(m)], game.UI_GOOD if m > 0 else game.UI_BAD])
	if fx.has("contract"):
		var c: Array = fx.contract
		out.append(["%s%s €/mois · %d mois" % ["+" if float(c[1]) > 0.0 else "", game._fmt(int(c[1])), int(c[0])], game.UI_GOOD if float(c[1]) > 0.0 else game.UI_BAD])
	if fx.has("mood"):
		var md := float(fx.mood)
		out.append(["Moral %s%d pts" % ["+" if md > 0.0 else "", int(round(md * 100.0))], game.UI_GOOD if md > 0.0 else game.UI_WARN])
	if fx.has("demand"):
		for z in fx.demand.keys():
			var dv := float(fx.demand[z])
			out.append(["Demande %s %s%d %%" % [zn[int(z)], "+" if dv > 0.0 else "", int(round(dv * 100.0))], game.UI_GOOD if dv > 0.0 else game.UI_WARN])
	if fx.has("tax"):
		for z in fx.tax.keys():
			out.append(["Impôt %s %+d pts" % [zn[int(z)], int(fx.tax[z])], game.UI_WARN])
	if out.is_empty():
		out.append(["Aucun effet notable", game.UI_MUTED])
	return out


# --- Argent gagné : texte flottant -----------------------------------------------------

func float_money(amount: int, why: String) -> void:
	var l: Label = game._label(44)
	l.text = "%s%s €" % ["+" if amount >= 0 else "", game._fmt(amount)]
	l.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55) if amount >= 0 else Color(1.0, 0.45, 0.4))
	var sub: Label = game._label(22)
	sub.text = why
	sub.position = Vector2(0, 52)
	l.add_child(sub)
	var anchor: Vector2 = game._hud_money.global_position if game._hud_money else Vector2(900, 100)
	l.position = anchor + Vector2(-20, 70)
	_root.add_child(l)
	_floats.append([l, 0.0, l.position])
	if amount > 0 and game.vibrations:
		Input.vibrate_handheld(60)
	game._show_toast("%s%s € — %s" % ["+" if amount >= 0 else "", game._fmt(amount), why])


func _process(delta: float) -> void:
	for f in _floats:
		f[1] = float(f[1]) + delta
		var t: float = f[1] / 2.6
		var l: Label = f[0]
		l.position = f[2] + Vector2(0, 90.0 * ease(t, 0.4))
		l.modulate.a = clampf(1.6 - t * 1.6, 0.0, 1.0)
	while not _floats.is_empty() and float(_floats[0][1]) > 2.6:
		_floats[0][0].queue_free()
		_floats.pop_front()
	_refresh_acc += delta
	if _refresh_acc > 1.0:
		_refresh_acc = 0.0
		if _mis_panel.visible:
			_fill_missions()


# --- Journée : missions, dilemmes, journal ---------------------------------------------

func on_day() -> void:
	if game == null or not game._booted:
		return
	var day := int(game._time / game.day_cycle_s)
	_tick_missions()
	if bool(game.get("_catching_up")):   # I-09-01 : ni demande ni dilemme pendant le rattrapage
		return
	if game._pop >= 60 and day >= _next_mission_day and missions.size() < MAX_MISSIONS:
		_next_mission_day = day + 4 + _rng.randi() % 5
		_new_mission()
	# I-08-02 (05_08 §C.3) : le dilemme « canicule » suit la canicule simulée (I-07-06), une fois par épisode.
	var cl = game.get("_climate")
	if cl and cl.heatwave and int(cl.hw_start) != _hw_offered and _dilemma.is_empty() and _can_interrupt():
		_hw_offered = int(cl.hw_start)
		_dilemma = heatwave_dilemma()
		_speed_before = game._sim_speed if game._sim_speed > 0.0 else 1.0
		game._set_speed(0.0)
		call_deferred("_show_dilemma")
	if game._pop >= 150 and day >= _next_dilemma_day and _dilemma.is_empty() and _can_interrupt():
		_next_dilemma_day = day + 22 + _rng.randi() % 20
		_open_dilemma()
	@warning_ignore("integer_division")
	var week := day / 7
	if week != _last_week:
		if _last_week >= 0:
			_weekly_headline()
		_last_week = week
		_week_pop = game._pop


func _can_interrupt() -> bool:
	var ui = game._ui
	if ui == null:
		return false
	if ui._tutorial and ui._tutorial.visible:
		return false
	if (ui._menu and ui._menu.visible) or (ui._pause and ui._pause.visible):
		return false
	return not (game._flan and game._flan.active)


func headline(title: String, body: String) -> void:
	journal.push_front([game._date_text(), title, body])
	if journal.size() > JOURNAL_MAX:
		journal.pop_back()
	game._show_toast("Le Quotidien : " + title)
	if _jr_panel.visible:
		_fill_journal()


# --- Quartiers ---------------------------------------------------------------------

## Côté de la grille des quartiers : 8 sur une carte de 64, 16 sur une carte de 128.
func _side() -> int:
	@warning_ignore("integer_division")
	return int(game.N) / DISTRICT


func district_name(dx: int, dz: int) -> String:
	var side := _side()
	var idx := dz * side + dx
	var half := DISTRICT_NAMES.size()
	var nm: String = DISTRICT_NAMES[(idx * 11 + int(game._map_seed)) % half]
	@warning_ignore("integer_division")
	var mid := side / 2
	if side <= 8:
		return nm + (" Nord" if dz < mid else " Sud")
	# Grandes cartes : 4 secteurs (32 noms × 4 = 128 noms uniques).
	return nm + (" Nord" if dz < mid else " Sud") + ("-Ouest" if dx < mid else "-Est")


## Statistiques d'un quartier : habitants, couverture moyenne par service, chômage.
func _district_stats(dx: int, dz: int) -> Dictionary:
	var N: int = game.N
	var nn := N * N
	var pop := 0.0
	var cov := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var unemp := 0.0
	var occ: float = game._pop / maxf(1.0, float(game._housing))
	for b in game._bld.values():
		@warning_ignore("integer_division")
		var bdx := int(b.x) / DISTRICT
		@warning_ignore("integer_division")
		var bdz := int(b.z) / DISTRICT
		if int(b.kind) != game.Z_RES or bdx != dx or bdz != dz:
			continue
		if float(b.get("build", 0.0)) > 0.0 and not bool(b.get("reno", false)):
			continue
		var p: float = float(b.floors * b.w * b.d * 6) * occ
		var i: int = int(b.z) * N + int(b.x)
		for s in 6:
			cov[s] += game._cov[s * nn + i] * p
		unemp += float(b.get("unemp", 0.0)) * p
		pop += p
	if pop > 0.0:
		for s in 6:
			cov[s] /= pop
		unemp /= pop
	return {"pop": pop, "cov": cov, "unemp": unemp}


## Lot 5+ (I-05-03, D-146 A) : statistiques des 64 quartiers en un seul passage sur les
## bâtiments (mêmes sommes, dans le même ordre, que _district_stats appelé quartier par
## quartier ; 64 passages coûtaient 34 ms dans l'étape « missions », T-PERF-02).
func _all_district_stats() -> Array:
	var N: int = game.N
	var nn := N * N
	var occ: float = game._pop / maxf(1.0, float(game._housing))
	var out := []
	var side := _side()
	for k in side * side:
		out.append({"pop": 0.0, "cov": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0], "unemp": 0.0})
	for b in game._bld.values():
		if int(b.kind) != game.Z_RES:
			continue
		if float(b.get("build", 0.0)) > 0.0 and not bool(b.get("reno", false)):
			continue
		@warning_ignore("integer_division")
		var bdx := int(b.x) / DISTRICT
		@warning_ignore("integer_division")
		var bdz := int(b.z) / DISTRICT
		if bdx < 0 or bdx >= side or bdz < 0 or bdz >= side:
			continue
		var st: Dictionary = out[bdz * side + bdx]
		var p: float = float(b.floors * b.w * b.d * 6) * occ
		var i: int = int(b.z) * N + int(b.x)
		var cov: Array = st.cov
		for s in 6:
			cov[s] += game._cov[s * nn + i] * p
		st.unemp = float(st.unemp) + float(b.get("unemp", 0.0)) * p
		st.pop = float(st.pop) + p
	for st in out:
		if float(st.pop) > 0.0:
			for s in 6:
				st.cov[s] /= float(st.pop)
			st.unemp = float(st.unemp) / float(st.pop)
	return out


func _svc_ok(kind: int) -> bool:
	return int(game.SVC_UNLOCK.get(kind, 0)) <= int(game._milestone)


func _has_type(t: String) -> bool:
	for m in missions:
		if m.type == t:
			return true
	return false


func _has_district(dx: int, dz: int) -> bool:
	for m in missions:
		if int(m.get("dx", -1)) == dx and int(m.get("dz", -1)) == dz:
			return true
	return false


func _new_mission() -> void:
	var options: Array = []
	var tous := _all_district_stats()
	# Quartiers peuplés auxquels il manque un service.
	var side := _side()
	for dz in side:
		for dx in side:
			if _has_district(dx, dz):
				continue
			var st: Dictionary = tous[dz * side + dx]
			if float(st.pop) < 60.0:
				continue
			for slot in COVER.keys():
				var c: Array = COVER[slot]
				if not _svc_ok(int(c[3])):
					continue
				if slot == 1 and game._pop < 400:
					continue
				if float(st.cov[slot]) < float(c[1]) * 0.5:
					options.append({"type": "cover", "slot": slot, "dx": dx, "dz": dz, "w": float(st.pop)})
			if float(st.unemp) > 0.18 and float(st.pop) > 80.0:
				options.append({"type": "jobs", "dx": dx, "dz": dz, "w": float(st.pop) * 1.5})
	# Demandes à l'échelle de la ville.
	var dark := 0
	for b in game._bld.values():
		if int(b.kind) < game.S_POWER and float(b.get("build", 0.0)) <= 0.0:
			dark += int((not b.power and int(b.kind) != game.Z_AGRI) or not b.water)
	if dark >= 5 and not _has_type("grid"):
		options.append({"type": "grid", "w": 400.0 + dark * 20.0})
	if game._sim and game._sim.vehicle_count() > 120 and game._sim.stat_stopped > 0.25 and not _has_type("traffic"):
		options.append({"type": "traffic", "w": 500.0})
	if int(game._street) > 30 and not _has_type("homeless"):
		options.append({"type": "homeless", "w": 450.0})
	if not _has_type("growth"):
		options.append({"type": "growth", "w": 150.0})
	if options.is_empty():
		return
	var pol = game.get("_politics")
	if pol:   # I-08-04 : demandes dérivées de la direction de l'élu (C.6 bis)
		for o in options:
			o.w = float(o.w) * pol.mission_bias(str(o.type), int(o.get("slot", -1)))
	var total := 0.0
	for o in options:
		total += float(o.w)
	var r := _rng.randf() * total
	var pick: Dictionary = options[0]
	for o in options:
		r -= float(o.w)
		if r <= 0.0:
			pick = o
			break
	var m := _make_mission(pick)
	if m.is_empty():
		return
	missions.append(m)
	_refresh_mission_button()
	game._show_toast("Nouvelle demande : " + str(m.title))


func _make_mission(o: Dictionary) -> Dictionary:
	var m := {"type": o.type, "dx": int(o.get("dx", -1)), "dz": int(o.get("dz", -1)), "slot": int(o.get("slot", -1))}
	match str(o.type):
		"cover":
			var c: Array = COVER[int(o.slot)]
			var dn := district_name(int(o.dx), int(o.dz))
			m.title = str(c[0]) % dn
			m.target = float(c[1])
			m.reward = int(c[2]) + int(game._milestone) * 500
			m.days = 45
			m.hint = "Placez le service à portée des logements du quartier (vue « Services » pour vérifier)."
		"jobs":
			m.title = "Chômage à %s : créez des emplois à proximité" % district_name(int(o.dx), int(o.dz))
			m.target = 0.1
			m.reward = 5000 + int(game._milestone) * 800
			m.days = 60
			m.hint = "Commerces, bureaux ou industrie à quelques cases, ou une ligne de bus vers les emplois."
		"grid":
			m.title = "Des foyers privés d'électricité ou d'eau : raccordez toute la ville"
			m.target = 0.0
			m.reward = 2500 + int(game._milestone) * 500
			m.days = 30
			m.hint = "Centrales et châteaux d'eau reliés par la route au même réseau que les quartiers."
		"traffic":
			m.title = "Embouteillages : faites passer les bouchons sous 15 %"
			m.target = 0.15
			m.reward = 4000 + int(game._milestone) * 800
			m.days = 45
			m.hint = "Avenues, itinéraires parallèles, lignes de bus, emplois plus proches des logements."
		"homeless":
			m.title = "Mettez à l'abri les sans-abri (moins de 10 personnes à la rue)"
			m.target = 10.0
			m.reward = 4000 + int(game._milestone) * 600
			m.days = 60
			m.hint = "Foyers d'hébergement, emplois, logements abordables."
		"growth":
			var goal := maxi(500, int(ceil(game._pop * 1.3 / 500.0)) * 500)
			m.title = "Le conseil vise %s habitants" % game._fmt(goal)
			m.target = float(goal)
			m.reward = 3000 + int(goal * 0.25)
			m.days = 75
			m.hint = "Zonez des logements là où il y a du travail et des services ; gardez les habitants satisfaits."
		_:
			return {}
	return m


## [fait ?, texte d'avancement]
func _progress(m: Dictionary) -> Array:
	match str(m.type):
		"cover":
			var st := _district_stats(int(m.dx), int(m.dz))
			var v: float = st.cov[int(m.slot)]
			return [v >= float(m.target), "%d %% / %d %%" % [int(v * 100.0), int(float(m.target) * 100.0)]]
		"jobs":
			var st := _district_stats(int(m.dx), int(m.dz))
			return [float(st.unemp) <= float(m.target) and float(st.pop) > 0.0,
				"chômage %d %% (objectif ≤ %d %%)" % [int(float(st.unemp) * 100.0), int(float(m.target) * 100.0)]]
		"grid":
			var dark := 0
			for b in game._bld.values():
				if int(b.kind) < game.S_POWER and float(b.get("build", 0.0)) <= 0.0:
					dark += int((not b.power and int(b.kind) != game.Z_AGRI) or not b.water)
			return [dark == 0, "%d bâtiment(s) privé(s) de réseau" % dark]
		"traffic":
			var st: float = game._sim.stat_stopped if game._sim else 0.0
			return [st <= float(m.target), "%d %% de véhicules à l'arrêt (objectif ≤ 15 %%)" % int(st * 100.0)]
		"homeless":
			return [int(game._street) < int(m.target), "%d personne(s) à la rue" % int(game._street)]
		"growth":
			return [game._pop >= int(m.target), "%s / %s habitants" % [game._fmt(game._pop), game._fmt(int(m.target))]]
	return [false, "?"]


func _tick_missions() -> void:
	var keep: Array = []
	for m in missions:
		var p := _progress(m)
		if p[0]:
			_done_count += 1
			game._reward(int(m.reward), "mission accomplie")
			game._social.add_mood(0.03, -1.0, 0.15)   # I-07-02 : seul écrivain de _mood
			headline("Promesse tenue : " + _lower_first(str(m.title)),
				"La mairie a répondu à la demande. Les habitants saluent l'action municipale ; l'État verse %s €." % game._fmt(int(m.reward)))
			continue
		m.days = int(m.days) - 1
		if int(m.days) <= 0:
			game._social.add_mood(-0.04, -0.15, 1.0)
			headline("Colère : la demande est restée sans réponse",
				"« %s » : faute de réponse dans les délais, la confiance envers la mairie recule." % str(m.title))
			continue
		keep.append(m)
	missions = keep
	_refresh_mission_button()


func _lower_first(t: String) -> String:
	return t.substr(0, 1).to_lower() + t.substr(1) if t.length() > 0 else t


# --- Décisions à dilemme -------------------------------------------------------------

## Chaque dilemme : titre, texte, choix A et B avec leurs effets.
## Effets : money, mood, demand {zone: +x}, contract [mois, €/mois], tax {zone: ±points}.
func _dilemmas() -> Array:
	var g = game
	var month := int(g._month_index) % 12
	var summer := month >= 5 and month <= 7
	var list: Array = []
	if g._pop >= 300:
		list.append({"id": "usine", "title": "Un industriel veut ouvrir une usine",
			"text": "Le groupe promet 400 emplois si la ville l'exonère de taxe foncière pendant un an. Les riverains redoutent la pollution et les camions.",
			"a": ["Accepter : emplois, mais 600 €/mois de manque à gagner pendant 12 mois", {"demand": {4: 0.5}, "contract": [12, -600], "mood": -0.02}],
			"b": ["Refuser : les riverains sont rassurés", {"mood": 0.02}]})
		list.append({"id": "vert", "title": "Une subvention pour planter des arbres",
			"text": "La Région offre 8 000 € si la ville finance la plantation de 300 arbres le long des rues (coût : 3 000 €).",
			"a": ["Accepter : +5 000 € nets et des rues plus agréables", {"money": 5000, "mood": 0.03}],
			"b": ["Refuser : pas le moment", {}]})
	if summer and g._pop >= 600:
		list.append({"id": "festival", "title": "Organiser le festival d'été ?",
			"text": "Trois jours de concerts sur la grand-place. Coût : 6 000 €. Les commerçants espèrent des touristes.",
			"a": ["Oui : −6 000 € puis +2 500 €/mois de tourisme pendant 3 mois", {"money": -6000, "contract": [3, 2500], "mood": 0.05, "demand": {2: 0.2}}],
			"b": ["Non : économiser", {"mood": -0.01}]})
	if g._pop >= 1000:
		list.append({"id": "promoteur", "title": "Un promoteur veut construire des tours",
			"text": "Il rachète un terrain municipal 12 000 € et demande l'autorisation de densifier. Les habitants craignent de perdre leur vue.",
			"a": ["Vendre : +12 000 € et plus de logements demandés", {"money": 12000, "demand": {1: 0.4}, "mood": -0.04}],
			"b": ["Refuser : préserver le quartier", {"mood": 0.02}]})
	if g._count_kind(g.S_BUS) > 0:
		list.append({"id": "greve", "title": "Grève des chauffeurs de bus",
			"text": "Les chauffeurs réclament une hausse de salaire. Sans accord, la grève continue et les habitants prennent la voiture.",
			"a": ["Accorder la hausse : 400 €/mois pendant 24 mois", {"contract": [24, -400], "mood": 0.01}],
			"b": ["Refuser : la colère gronde", {"mood": -0.05, "demand": {1: -0.1}}]})
	if g._milestone >= 2 and int(g._tax[3]) > 5:
		list.append({"id": "startup", "title": "Une start-up cherche ses bureaux",
			"text": "Une entreprise du numérique (150 postes qualifiés) s'installe si l'impôt sur les bureaux baisse de 2 points.",
			"a": ["Baisser l'impôt des bureaux de 2 points", {"tax": {3: -2}, "demand": {3: 0.5}}],
			"b": ["Garder l'impôt actuel", {}]})
	if g._count_kind(g.S_SHELTER) == 0 and float(g._homeless) > 40.0:
		list.append({"id": "foyer", "title": "L'État propose de financer un foyer",
			"text": "La préfecture versera 900 €/mois pendant un an si la ville accueille des personnes sans abri.",
			"a": ["Accepter : +900 €/mois pendant 12 mois (construisez un foyer)", {"contract": [12, 900]}],
			"b": ["Refuser", {"mood": -0.02}]})
	var ind: int = g._count_kind(g.Z_IND)
	if ind >= 6:
		list.append({"id": "fermeture", "title": "Une usine menace de fermer",
			"text": "La direction demande une aide de 10 000 € pour moderniser ses machines. Sinon, 200 salariés perdront leur emploi.",
			"a": ["Aider l'usine (−10 000 €)", {"money": -10000, "mood": 0.02}],
			"b": ["Refuser : la fermeture est annoncée", {"demand": {4: -0.4}, "mood": -0.04}]})
	if g._pop >= 2000:
		list.append({"id": "jo", "title": "Accueillir l'arrivée d'une grande course cycliste ?",
			"text": "Droits d'accueil : 15 000 €. Retombées attendues pour les hôtels, cafés et commerces.",
			"a": ["Oui : −15 000 €, puis +4 000 €/mois pendant 5 mois", {"money": -15000, "contract": [5, 4000], "mood": 0.05}],
			"b": ["Non merci", {}]})
	return list


## I-08-02 : dilemme de la canicule en cours ; le texte cite le « service météo » (aucun organisme réel).
func heatwave_dilemma() -> Dictionary:
	var cl = game.get("_climate")
	var tmax := int(round(float(cl.t_mean) + 4.0)) if cl else 35
	return {"id": "canicule", "title": "Canicule annoncée",
		"text": "Le service météo annonce jusqu'à %d °C dans les prochains jours. Les personnes âgées sont les plus exposées." % tmax,
		"a": ["Ouvrir des salles rafraîchies et distribuer de l'eau (−3 000 €)", {"money": -3000, "mood": 0.02}],
		"b": ["Ne rien faire", {"mood": -0.06}]}


func _open_dilemma() -> void:
	var list := _dilemmas()
	if list.is_empty():
		return
	_dilemma = list[_rng.randi() % list.size()]
	_speed_before = game._sim_speed if game._sim_speed > 0.0 else 1.0
	game._set_speed(0.0)   # le temps s'arrête pendant que le maire décide
	# Lot 5+ (I-05-00, D-129 A) : la fenêtre (textes, pastilles) est remplie après l'étape
	# d'horloge, à la fin de l'image : la construire dans l'étape « missions » prenait jusqu'à
	# 45 ms et dépassait le budget de l'image (test_i0102, T-PERF-02). L'état de la partie
	# (dilemme tiré, temps arrêté) change, lui, dans l'étape, comme avant.
	call_deferred("_show_dilemma")


func _show_dilemma() -> void:
	if _dilemma.is_empty():
		return
	_dl_title.text = str(_dilemma.title)
	_dl_text.text = str(_dilemma.text)
	for i in 2:
		var ch: Array = _dilemma.a if i == 0 else _dilemma.b
		var txt := str(ch[0])
		var cut := txt.find(" : ")
		var card: Dictionary = _dl_cards[i]
		card.title.text = txt.substr(0, cut) if cut > 0 else txt
		var rest := txt.substr(cut + 3) if cut > 0 else ""
		card.desc.text = rest.left(1).to_upper() + rest.substr(1)
		for c in card.chips.get_children():
			c.queue_free()
		for e in _fx_chips(ch[1]):
			card.chips.add_child(game._chip(e[0], e[1]))
	_dl_shade.visible = true
	if game.vibrations:
		Input.vibrate_handheld(40)


func _choose(which: int) -> void:
	if _dilemma.is_empty():
		return
	var choice: Array = _dilemma.a if which == 0 else _dilemma.b
	var fx: Dictionary = choice[1]
	if fx.has("money"):
		var m := int(fx.money)
		if m > 0:
			game._reward(m, str(_dilemma.title))
		elif m < 0:
			game._ledger.post("decisions", m)
			float_money(m, str(_dilemma.title))
	if fx.has("mood"):
		game._social.add_mood(float(fx.mood), -0.15, 0.15)
	if fx.has("demand"):
		for z in fx.demand.keys():
			game._demand_bonus[int(z)] = clampf(float(game._demand_bonus[int(z)]) + float(fx.demand[z]), -0.8, 0.8)
	if fx.has("contract"):
		var c: Array = fx.contract
		game._policies.start_contract(int(c[0]), float(c[1]), str(_dilemma.title))   # I-08-02 : contrat = politique « contrat »
	if fx.has("tax"):
		for z in fx.tax.keys():
			game._change_tax(int(z), int(fx.tax[z]))   # I-08-01 : même chemin et même borne (0-20) que l'interface, effet différé
	headline(str(_dilemma.title) + " : le maire tranche", "Décision : " + _lower_first(str(choice[0])) + ".")
	_dilemma = {}
	_dl_shade.visible = false
	game._set_speed(_speed_before)
	game._compute_stats()


# --- Journal : un titre par semaine, tiré de la vraie simulation ---------------------------

func _weekly_headline() -> void:
	var g = game
	var cands: Array = []   # [clé, poids, titre, texte]
	var growth: int = g._pop - _week_pop
	if g._unemployment > 0.12 and g._pop > 200:
		cands.append(["chomage", g._unemployment * 10.0, "Le chômage atteint %d %%" % int(g._unemployment * 100.0),
			"Faute d'emplois à proximité, des familles quittent la ville. Les quartiers touchés se dégradent."])
	if g._sim and g._sim.vehicle_count() > 120 and g._sim.stat_stopped > 0.2:
		cands.append(["bouchons", g._sim.stat_stopped * 8.0, "Embouteillages records aux heures de pointe",
			"%d %% des véhicules à l'arrêt : les habitants réclament des avenues et des bus." % int(g._sim.stat_stopped * 100.0)])
	if int(g._street) > 20:
		cands.append(["rue", 1.5 + g._street / 50.0, "%d personnes dorment dans la rue" % int(g._street),
			"Les associations tirent la sonnette d'alarme et demandent des places en foyer."])
	if g._power_use > g._power_cap and g._power_cap > 0:
		cands.append(["courant", 3.0, "Coupures de courant dans plusieurs quartiers",
			"La demande d'électricité dépasse la production. Une nouvelle centrale devient urgente."])
	if g._crime_avg > 0.35:
		cands.append(["crime", g._crime_avg * 6.0, "Vague de cambriolages",
			"La criminalité atteint %d %% : les habitants demandent plus de police." % int(g._crime_avg * 100.0)])
	if g._money < 0.0:
		cands.append(["dette", 3.5, "Les finances de la ville dans le rouge",
			"Le trésorier alerte : sans mesures, la faillite menace d'ici quelques mois."])
	if growth > 50:
		cands.append(["croissance", 1.0 + growth / 200.0, "%s : +%s habitants en une semaine" % [g._city_name, g._fmt(growth)],
			"Les nouveaux arrivants s'installent ; les chantiers se multiplient."])
	elif growth < -30:
		cands.append(["exode", 2.0, "La ville perd des habitants", "%s départs cette semaine. Emplois et services en cause." % g._fmt(-growth)])
	if g._avg_sat > 0.72 and g._pop > 200:
		cands.append(["moral", 1.2, "Il fait bon vivre à " + str(g._city_name), "Le moral des habitants atteint %d %%." % int(g._avg_sat * 100.0)])
	if g._sick_avg > 0.25:
		cands.append(["sante", g._sick_avg * 6.0, "Les cabinets médicaux débordent", "%d %% d'habitants malades : il manque des cliniques." % int(g._sick_avg * 100.0)])
	if not g._events.is_empty():
		cands.append(["fait", 0.8, "Faits divers", str(g._events[0])])
	if cands.is_empty():
		cands.append(["calme", 0.5, "Semaine calme à " + str(g._city_name), "Rien à signaler : la ville suit son cours."])
	var best: Array = []
	var best_w := -1.0
	for c in cands:
		var w: float = float(c[1]) * _rng.randf_range(0.8, 1.2) * (0.3 if c[0] == _last_head else 1.0)
		if w > best_w:
			best_w = w
			best = c
	_last_head = str(best[0])
	headline(str(best[2]), str(best[3]))


# --- Avis des habitants (fiche d'un bâtiment) -------------------------------------------

func resident_quotes(id: int) -> Array[String]:
	var out: Array[String] = []
	if not game._bld.has(id):
		return out
	var b: Dictionary = game._bld[id]
	var kind := int(b.kind)
	if kind >= game.S_POWER:
		return out
	var N: int = game.N
	var nn := N * N
	var i: int = int(b.z) * N + int(b.x)
	var cov: PackedFloat32Array = game._cov
	var rng := RandomNumberGenerator.new()
	@warning_ignore("integer_division")
	rng.seed = id * 7919 + int(game._time / game.day_cycle_s) / 3   # mêmes avis pendant 3 jours
	var says: Array[String] = []   # avis négatifs d'abord, puis positifs
	var good: Array[String] = []
	if kind == game.Z_RES:
		var commute := float(b.get("commute", 0.0))
		var unemp := float(b.get("unemp", 0.0))
		if not b.power:
			says.append("Toujours pas d'électricité chez nous. On s'éclaire à la bougie !")
		if not b.water:
			says.append("Pas d'eau au robinet depuis des jours, c'est indigne.")
		if commute > 30.0:
			says.append("Je passe %d minutes dans les bouchons pour aller au travail." % int(commute))
		elif commute > 0.0 and commute < 12.0:
			good.append("Mon travail est à %d minutes, c'est le luxe." % maxi(3, int(commute)))
		if unemp > 0.2:
			says.append("Ici, beaucoup cherchent du travail. Il faudrait des emplois dans le quartier.")
		if cov[nn + i] < 0.2 and game._pop > 300:
			says.append("Mes enfants font une demi-heure de trajet pour aller à l'école.")
		if cov[i] < 0.2 and game._pop > 300:
			says.append("Pour voir un médecin, il faut prendre la voiture.")
		if game._pollution[i] > 0.4:
			says.append("L'air sent l'usine, on n'ouvre plus les fenêtres.")
		if game._noise[i] > 0.5:
			says.append("Le bruit de la circulation m'empêche de dormir.")
		if game._crime[i] > 0.4:
			says.append("Ma voiture a encore été fracturée. Où est la police ?")
		if game._misery[i] > 0.2:
			says.append("Des gens dorment sous les arbres du parc, ça fait mal au cœur.")
		if cov[4 * nn + i] > 0.5:
			good.append("Le parc d'à côté, c'est ce que je préfère dans le quartier.")
		if cov[5 * nn + i] > 0.4:
			good.append("Avec le bus, je n'ai plus besoin de voiture.")
		if game._land[i] > 0.65:
			good.append("Le quartier prend de la valeur, tout le monde veut habiter ici.")
		if float(b.sat) > 0.7:
			good.append("Franchement, on vit bien ici.")
		if int(b.get("dens", 1)) == 0:
			good.append("Une maison avec jardin, au calme : je ne la quitterais pour rien au monde.")
		elif int(b.get("dens", 1)) == 2:
			good.append("La vue depuis le %de étage est incroyable." % maxi(2, int(b.floors) - 1))
	else:
		if not b.power and kind != game.Z_AGRI:
			says.append("Sans électricité, impossible de travailler. Nous perdons de l'argent chaque jour.")
		if game._vacancy > 0.2:
			says.append("Nous n'arrivons pas à recruter : il manque des habitants qualifiés.")
		if kind == game.Z_COM:
			var cust := float(b.get("customers", 0.0))
			if cust < 0.5:
				says.append("Pas assez de clients. Il faudrait plus de logements autour.")
			elif cust > 0.9:
				good.append("La boutique ne désemplit pas, les affaires marchent bien.")
		if kind == game.Z_IND and game._goods_need > game._goods:
			good.append("Les commerces nous réclament plus de marchandises, nous tournons à plein.")
		if game._crime[i] > 0.4:
			says.append("Deux cambriolages ce mois-ci, nous avons dû installer des caméras.")
		if float(b.sat) > 0.7:
			good.append("L'emplacement est idéal, nous pensons nous agrandir.")
	var pool: Array[String] = []
	pool.append_array(says)
	pool.append_array(good)
	if pool.is_empty():
		pool.append("Rien de particulier à dire, la vie suit son cours.")
	var n := mini(2, pool.size())
	for k in n:
		# Priorité aux plaintes (plus utiles au joueur), puis un avis positif.
		var line: String = pool[k]
		if k >= says.size() and not good.is_empty():
			line = good[rng.randi() % good.size()]
		var who: String = FIRST_NAMES[rng.randi() % FIRST_NAMES.size()]
		var job: String = JOBS[rng.randi() % JOBS.size()] if kind == game.Z_RES else ["le gérant", "la directrice", "le responsable", "la patronne"][rng.randi() % 4]
		out.append("« %s » — %s, %s" % [line, who, job])
	return out
