extends CanvasLayer
## Tableau de bord « Gestion » (maquette validée) : 6 onglets, 8 indicateurs avec tendance,
## alertes avant crise, « Pourquoi ? » qui remonte les causes à partir des vraies données,
## leviers qui mènent directement à l'outil ou au réglage concerné.

const HIST_DAYS := 360            # historique quotidien conservé (12 mois de jeu)
const TABS := ["Vue d'ensemble", "Économie et emploi", "Logement et social", "Mobilité", "Cadre de vie", "Budget et politique", "Bâtiments"]
const B_FILTERS := ["Tous", "Problèmes", "Sans électricité", "Sans eau", "Abandonnés", "Services saturés", "En chantier"]
const B_SORTS := ["Moral", "Taille", "Étages", "Quartier"]
const ZONE_LABEL := ["", "Logements", "Commerce", "Bureaux", "Industrie", "Ferme"]
const KPI_NAMES := ["Moral des habitants", "Chômage", "Sans-abri", "Délinquance", "Trajet moyen", "Santé", "Électricité et eau", "Finances",
	"Taux d'effort", "Entreprises"]

## Petite courbe de tendance (12 mois).
class Spark extends Control:
	var values: PackedFloat32Array = PackedFloat32Array()
	var color := Color.WHITE

	func _draw() -> void:
		if values.size() < 2:
			draw_line(Vector2(0, size.y * 0.5), Vector2(size.x, size.y * 0.5), Color(color, 0.5), 3.0)
			return
		var mn := values[0]
		var mx := values[0]
		for v in values:
			mn = minf(mn, v)
			mx = maxf(mx, v)
		var r := maxf(mx - mn, 0.0001)
		var pts := PackedVector2Array()
		for i in values.size():
			pts.append(Vector2(i * size.x / (values.size() - 1), size.y - 3.0 - (values[i] - mn) / r * (size.y - 6.0)))
		draw_polyline(pts, color, 3.0, true)


var game
var _root: Control
var _tabs_row: HBoxContainer
var _left: VBoxContainer
var _aside: VBoxContainer
var _pol_q := 27                  # I-08-02 : quartier ciblé par les politiques (Gestion › Budget)
var _date_l: Label
var _tab := 0
var _kpi := 0
var _hist: Array = []              # 8 tableaux de valeurs quotidiennes
var _speed_before := 1.0
var _acc := 0.0
var _anim := true                  # animer la page au prochain affichage (ouverture, changement d'onglet)
var _alert_flt := 0                # 0 toutes, 1 critiques, 2 à surveiller
var _alert_all := false
var _bq := ""                      # recherche (onglet Bâtiments)
var _bflt := 0
var _bsort := 0
var _blist: VBoxContainer
var _bcount: Label
var _last_sig := ""
var _tabs_for := -1
var _ov_cards: Array = []          # références des cartes de la vue d'ensemble (mise à jour sur place)
var _ov_kpi := -1
var _ov_alert: Control
var _why_key := ""
var _wn := {}                      # références du panneau « Pourquoi ? »
var _cache_frame := -1
var _cache := {}


func setup(g) -> void:
	game = g
	layer = 125
	_hist.clear()
	for k in KPI_NAMES.size():
		_hist.append([])
	_root = Control.new()
	_root.theme = game._theme
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)
	var bg := ColorRect.new()
	bg.color = Color(0.063, 0.078, 0.106, 0.985)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(bg)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override("separation", 0)
	_root.add_child(col)
	# En-tête : titre, ville et date, onglets, pause, fermer.
	var head := PanelContainer.new()
	head.add_theme_stylebox_override("panel", game._sbox(Color(0.043, 0.055, 0.075), 0, Color(0, 0, 0, 0), 21))
	col.add_child(head)
	var hr := HBoxContainer.new()
	hr.add_theme_constant_override("separation", 36)
	head.add_child(hr)
	var who := VBoxContainer.new()
	who.custom_minimum_size = Vector2(330, 0)
	who.add_child(game._text(33, "Gestion de la ville"))
	_date_l = game._text(18, "", game.UI_MUTED)
	who.add_child(_date_l)
	hr.add_child(who)
	_tabs_row = HBoxContainer.new()
	_tabs_row.add_theme_constant_override("separation", 9)
	_tabs_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hr.add_child(_tabs_row)
	var close_b: Button = game._make_button("Fermer", 160.0, false)
	close_b.custom_minimum_size.y = 72
	close_b.pressed.connect(close)
	hr.add_child(close_b)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 30)
	var mg := MarginContainer.new()
	mg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		mg.add_theme_constant_override("margin_" + side, 30)
	mg.add_child(body)
	col.add_child(mg)
	var ls := ScrollContainer.new()
	ls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ls.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(ls)
	_left = VBoxContainer.new()
	_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_left.add_theme_constant_override("separation", 21)
	ls.add_child(_left)
	var ap := PanelContainer.new()
	ap.custom_minimum_size = Vector2(640, 0)
	ap.add_theme_stylebox_override("panel", game._sbox(game.UI_CARD2, 24, game.UI_LINE, 27))
	body.add_child(ap)
	var as_scroll := ScrollContainer.new()
	as_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ap.add_child(as_scroll)
	_aside = VBoxContainer.new()
	_aside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aside.add_theme_constant_override("separation", 21)
	as_scroll.add_child(_aside)


# --- Ouverture -------------------------------------------------------------------------

func open() -> void:
	if _root.visible:
		return
	_speed_before = game._sim_speed if game._sim_speed > 0.0 else 1.0
	game._set_speed(0.0)
	game._ui.hide_info()
	_root.visible = true
	_anim = true
	_refresh()
	game._fx.appear(_root, 0.0, 0.985)


func close() -> void:
	if not _root.visible:
		return
	_root.visible = false
	game._set_speed(_speed_before)


func visible_now() -> bool:
	return _root.visible


func _process(delta: float) -> void:
	if not _root.visible:
		return
	_acc += delta
	if _acc > 2.0:
		_acc = 0.0
		# Gestion met le jeu en pause à l'ouverture : tant que la ville n'a pas bougé, rien
		# à reconstruire (avant : reconstruction complète toutes les 2 s, 15 à 25 ms).
		var sig := _city_signature()
		if sig == _last_sig:
			return
		_last_sig = sig
		if _tab == 6:
			_fill_buildings()   # la recherche en cours n'est pas reconstruite
		else:
			_refresh()


## Empreinte de l'état affiché : temps de jeu, argent, bâtiments, habitants.
func _city_signature() -> String:
	return "%.3f|%d|%d|%d|%d" % [game._time, int(game._money), game._bld.size(), game._pop, game._month_index]


## Cache par image : les calculs qui parcourent tous les bâtiments ne sont faits qu'une fois
## par image, même si plusieurs cartes ou le panneau « Pourquoi ? » les demandent.
func _cached(key: String, f: Callable) -> Variant:
	var fr := Engine.get_process_frames()
	if fr != _cache_frame:
		_cache_frame = fr
		_cache.clear()
	if not _cache.has(key):
		_cache[key] = f.call()
	return _cache[key]


# --- Historique (une valeur par jour de jeu) -------------------------------------------

func on_day() -> void:
	var v := _kpi_raw()
	for k in v.size():
		var h: Array = _hist[k]
		h.append(v[k])
		if h.size() > HIST_DAYS:
			h.pop_front()


func save_data() -> Dictionary:
	return {"hist": _hist}


func load_data(d: Dictionary) -> void:
	_hist.clear()
	var h: Array = d.get("hist", [])
	for k in KPI_NAMES.size():
		var arr: Array = []
		if k < h.size():
			for x in h[k]:
				arr.append(float(x))
		_hist.append(arr)


func reset() -> void:
	load_data({})


## Valeurs brutes des 10 indicateurs, dans l'ordre de KPI_NAMES.
func _kpi_raw() -> Array:
	var g = game
	var load := 0.0
	if g._power_cap > 0 or g._power_use > 0:
		load = maxf(load, float(g._power_use) / maxf(1.0, float(g._power_cap)))
	if g._water_cap > 0 or g._water_use > 0:
		load = maxf(load, float(g._water_use) / maxf(1.0, float(g._water_cap)))
	var effort: float = float(g._citizens.hh.median_effort) if g._citizens else 0.0
	var eco = g._economy
	var diff: float = float(eco.in_difficulty) / maxf(1.0, float(eco.count)) if eco else 0.0
	return [float(g._avg_sat), float(g._unemployment), float(g._homeless), float(g._crime_avg),
		float(g._commute_avg), 1.0 - float(g._sick_avg), load, float(g._last_net), effort, diff]


# --- Construction de l'affichage --------------------------------------------------------

func _refresh() -> void:
	_last_sig = _city_signature()
	_date_l.text = "%s · %s · %s" % [game._city_name, game.MILESTONES[game._milestone][0], game._date_text()]
	if _tabs_for != _tab or _tabs_row.get_child_count() == 0:
		_tabs_for = _tab
		_clear(_tabs_row)
		for i in TABS.size():
			var b: Button = game._make_button(TABS[i], 0.0, false)
			b.custom_minimum_size = Vector2(0, 66)
			b.add_theme_font_size_override("font_size", 20)
			if i == _tab:
				game._accent_button(b)
			b.pressed.connect(_set_tab.bind(i))
			_tabs_row.add_child(b)
	# Vue d'ensemble déjà affichée, même indicateur choisi : mise à jour sur place des
	# 8 cartes (seule la carte des alertes, de longueur variable, est reconstruite).
	if _tab == 0 and not _anim and _ov_kpi == _kpi and _ov_cards.size() == KPI_NAMES.size() \
			and is_instance_valid(_ov_cards[0].p) and _ov_cards[0].p.get_parent() != null:
		_update_overview()
		_fill_why()
		return
	_clear(_left)
	_ov_cards.clear()
	match _tab:
		0: _page_overview()
		1: _page_economy()
		2: _page_housing()
		3: _page_mobility()
		4: _page_life()
		5: _page_budget()
		6: _page_buildings()
	_fill_why()
	if _anim:
		_anim = false
		game._fx.stagger(_left, 0.04)


func _set_tab(i: int) -> void:
	_tab = i
	_anim = true
	_refresh()


func _pick_kpi(i: int) -> void:
	_kpi = i
	_refresh()


func _clear(c: Node) -> void:
	for ch in c.get_children():
		ch.queue_free()


func _h2(text: String, sub := "") -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.add_child(game._text(24, text))
	if sub != "":
		h.add_child(game._text(19, sub, game.UI_MUTED))
	return h


func _card(margin := 21) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", game._sbox(game.UI_CARD2, 21, Color(0.13, 0.16, 0.21), margin))
	return p


## [texte de valeur, statut 0 bon / 1 à surveiller / 2 critique, texte de tendance]
func _kpi_view(k: int) -> Array:
	var g = game
	var v: Array = _kpi_raw()
	var x: float = v[k]
	var h: Array = _hist[k]
	var old: float = float(h[0]) if h.size() > 1 else x
	var span := "%d jours" % h.size() if h.size() < 330 else "12 mois"
	match k:
		0:
			return ["%d %%" % int(x * 100.0), 0 if x >= 0.55 else (1 if x >= 0.35 else 2), "%+d pts sur %s" % [int(round((x - old) * 100.0)), span]]
		1:
			return ["%d %%" % int(x * 100.0), 0 if x <= 0.07 else (1 if x <= 0.12 else 2), "%+d pts sur %s" % [int(round((x - old) * 100.0)), span]]
		2:
			return [g._fmt(int(x)), 0 if x <= 5.0 else (1 if x <= 30.0 else 2), "dont %d à la rue · %+d sur %s" % [int(g._street), int(x - old), span]]
		3:
			return ["%d %%" % int(x * 100.0), 0 if x <= 0.25 else (1 if x <= 0.4 else 2), "%+d pts sur %s" % [int(round((x - old) * 100.0)), span]]
		4:
			return ["%d min" % int(x), 0 if x <= 25.0 else (1 if x <= 40.0 else 2), "%+d min sur %s" % [int(round(x - old)), span]]
		5:
			return ["%d %%" % int(x * 100.0), 0 if x >= 0.8 else (1 if x >= 0.65 else 2), "%+d pts sur %s" % [int(round((x - old) * 100.0)), span]]
		6:
			return ["%d %%" % int(x * 100.0), 0 if x <= 0.85 else (1 if x <= 1.0 else 2), "de la capacité utilisée"]
		8:
			if g._citizens == null or g._citizens.hh.n == 0 or g._citizens.hh.median_rent <= 0.0:
				return ["—", 0, "calculé à la fin du premier jour"]
			return ["%d %%" % int(x * 100.0), 0 if x <= 0.25 else (1 if x <= 0.33 else 2), "médiane · %+d pts sur %s" % [int(round((x - old) * 100.0)), span]]
		9:
			var eco = g._economy
			if eco == null or int(eco.count) == 0:
				return ["—", 0, "calculé à la fin du premier jour"]
			return ["%d %%" % int(x * 100.0), 0 if x <= 0.1 else (1 if x <= 0.25 else 2), "en difficulté sur %d · %d fermeture%s ce mois" % [
				int(eco.count) if eco else 0, (g._ev.count_month("faillite") + g._ev.count_month("entreprise_fermee")) if g._ev else 0, "s" if g._ev and (g._ev.count_month("faillite") + g._ev.count_month("entreprise_fermee")) > 1 else ""]]
		_:
			return ["%s%s €/mois" % ["+" if x >= 0.0 else "", g._fmt(int(x))], 0 if x >= 0.0 else (1 if g._money > -x * 24.0 else 2), "Trésorerie %s\u00a0€" % g._fmt(int(g._money)).replace(" ", "\u00a0")]


func _status_color(s: int) -> Color:
	return [game.UI_GOOD, game.UI_WARN, game.UI_BAD][s]


func _page_overview() -> void:
	var top := HBoxContainer.new()
	top.add_child(_h2("Indicateurs clés", "· tendance"))
	top.add_child(game._spacer())
	for pair in [["Bon", 0], ["À surveiller", 1], ["Critique", 2]]:
		top.add_child(game._text(18, "● " + pair[0], _status_color(pair[1])))
	top.add_theme_constant_override("separation", 18)
	_left.add_child(top)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	_ov_cards.clear()
	_ov_kpi = _kpi
	for k in KPI_NAMES.size():
		grid.add_child(_kpi_card(k))
	_left.add_child(grid)
	_ov_alert = _alerts_card()
	_left.add_child(_ov_alert)


## Mise à jour sur place de la vue d'ensemble (textes, couleurs, courbes).
func _update_overview() -> void:
	for k in KPI_NAMES.size():
		var c: Dictionary = _ov_cards[k]
		var kv := _kpi_view(k)
		var col: Color = _status_color(kv[1])
		if int(c.status) != int(kv[1]):
			# Statut changé : nouvelle pastille à la même place.
			var r1: Node = c.chip.get_parent()
			var idx: int = c.chip.get_index()
			r1.remove_child(c.chip)
			c.chip.queue_free()
			c.chip = game._chip(["Bon", "À surveiller", "Critique"][kv[1]], col)
			r1.add_child(c.chip)
			r1.move_child(c.chip, idx)
			c.status = int(kv[1])
		_set_text(c.val, kv[0])
		var fs := 39 if str(kv[0]).length() < 10 else 30
		if c.val.get_theme_font_size("font_size") != fs:
			c.val.add_theme_font_size_override("font_size", fs)
		_set_text(c.trend, kv[2])
		var pts := _spark_points(k)
		if c.spark.color != col or c.spark.values != pts:
			c.spark.color = col
			c.spark.values = pts
			c.spark.queue_redraw()
	if is_instance_valid(_ov_alert):
		_left.remove_child(_ov_alert)
		_ov_alert.queue_free()
	_ov_alert = _alerts_card()
	_left.add_child(_ov_alert)


func _set_text(l: Control, t: String) -> void:
	if l.get("text") != t:
		l.set("text", t)


## Ne touche la couleur que si elle change (ré-appliquer la même relance la mise en forme).
func _set_color(l: Control, c: Color) -> void:
	if l.get_theme_color("font_color") != c:
		l.add_theme_color_override("font_color", c)


## Remplace l'action d'un bouton reconstruit sur place.
func _rebind(b: Button, cb: Callable) -> void:
	for c in b.pressed.get_connections():
		b.pressed.disconnect(c.callable)
	b.pressed.connect(cb)


func _alerts_card() -> PanelContainer:
	var al := _card(24)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	al.add_child(v)
	var alerts := _alerts()
	var hh := HBoxContainer.new()
	var t := _h2("Alertes avant crise")
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hh.add_child(t)
	var crit := 0
	for a in alerts:
		if int(a.sev) >= 2:
			crit += 1
	for f in 3:
		var n: int = [alerts.size(), crit, alerts.size() - crit][f]
		var fb: Button = game._make_button("%s (%d)" % [["Toutes", "Critiques", "À surveiller"][f], n], 0.0, false)
		fb.custom_minimum_size = Vector2(0, 54)
		fb.add_theme_font_size_override("font_size", 18)
		if f == _alert_flt:
			game._accent_button(fb)
		fb.pressed.connect(_set_alert_flt.bind(f))
		hh.add_child(fb)
	hh.add_theme_constant_override("separation", 10)
	v.add_child(hh)
	var shown: Array = []
	for a in alerts:
		if _alert_flt == 0 or (_alert_flt == 1 and int(a.sev) >= 2) or (_alert_flt == 2 and int(a.sev) < 2):
			shown.append(a)
	if shown.is_empty():
		v.add_child(game._text(21, "Rien d'urgent : la ville tourne bien." if alerts.is_empty() else "Aucune alerte dans ce filtre — cliquez sur « Toutes ».", game.UI_GOOD))
	var lim := shown.size() if _alert_all else 3
	for a in shown.slice(0, lim):
		v.add_child(_alert_row(a))
	if shown.size() > 3:
		var more: Button = game._make_button("Voir les %d alertes" % shown.size() if not _alert_all else "Réduire", 0.0, false)
		more.custom_minimum_size = Vector2(0, 56)
		more.add_theme_font_size_override("font_size", 19)
		more.pressed.connect(_toggle_alert_all)
		v.add_child(more)
	return al


func _spark_points(k: int) -> PackedFloat32Array:
	var h: Array = _hist[k]
	var pts := PackedFloat32Array()
	if h.size() > 1:
		var step := maxi(1, int(h.size() / 12.0))
		var i := 0
		while i < h.size():
			pts.append(float(h[i]))
			i += step
	pts.append(float(_kpi_raw()[k]))
	return pts


func _kpi_card(k: int) -> PanelContainer:
	var kv := _kpi_view(k)
	var col: Color = _status_color(kv[1])
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", game._sbox(game.UI_CARD2, 21, Color(0.3, 0.55, 1.0) if k == _kpi else Color(0.13, 0.16, 0.21), 18))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var r1 := HBoxContainer.new()
	var name_l: Label = game._text(19, KPI_NAMES[k], Color(0.7, 0.74, 0.8))
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r1.add_child(name_l)
	var chip: Control = game._chip(["Bon", "À surveiller", "Critique"][kv[1]], col)
	r1.add_child(chip)
	v.add_child(r1)
	var val: Label = game._text(39 if str(kv[0]).length() < 10 else 30, kv[0])
	v.add_child(val)
	var r3 := HBoxContainer.new()
	r3.add_theme_constant_override("separation", 10)
	var dl: Label = game._text(17, kv[2], game.UI_MUTED, 150.0)
	dl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r3.add_child(dl)
	var sp := Spark.new()
	sp.custom_minimum_size = Vector2(110, 45)
	sp.color = col
	sp.values = _spark_points(k)
	r3.add_child(sp)
	v.add_child(r3)
	var why: Button = game._make_button("Pourquoi ?", 0.0, false)
	why.custom_minimum_size.y = 54
	why.add_theme_font_size_override("font_size", 19)
	if k == _kpi:
		game._accent_button(why)
	else:
		game._ghost_button(why, Color(0.56, 0.73, 1.0))
	why.pressed.connect(_pick_kpi.bind(k))
	v.add_child(why)
	_ov_cards.append({"p": p, "chip": chip, "status": int(kv[1]), "val": val, "trend": dl, "spark": sp})
	return p


func _alert_row(a: Dictionary) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 18)
	var dot: Label = game._text(24, "●", game.UI_BAD if int(a.sev) >= 2 else game.UI_WARN)
	r.add_child(dot)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(game._text(21, a.title))
	v.add_child(game._text(18, a.detail, game.UI_MUTED, 600.0))
	r.add_child(v)
	if a.pos != null:
		var see: Button = game._make_button("Voir sur la carte", 0.0, false)
		see.custom_minimum_size = Vector2(230, 66)
		see.add_theme_font_size_override("font_size", 19)
		see.pressed.connect(_look.bind(a.pos))
		r.add_child(see)
	if a.act != null:
		var act: Button = game._make_button("Agir", 0.0, false)
		act.custom_minimum_size = Vector2(120, 66)
		game._accent_button(act)
		act.pressed.connect(a.act)
		r.add_child(act)
	return r


func _look(p: Vector3) -> void:
	close()
	game._look_at_pos(p)


## Ouvre l'outil concerné (outil, type de service ou de route), tableau de bord fermé.
func _tool(t: int, sub := -1) -> void:
	close()
	game._set_tool(t)
	if t == game.Tool.SERVICE or t == game.Tool.LEISURE:
		if sub >= 0:
			game._set_service(sub)
	elif t == game.Tool.ROAD and sub > 0:
		game._set_road_type(sub)


func _view(i: int) -> void:
	close()
	game._view = i
	game._view_button.text = "Vue : " + game.VIEWS[i]
	game._update_view()


# --- Alertes (calculées sur l'état réel de la ville) ------------------------------------

func _alerts() -> Array:
	var g = game
	var out: Array = []
	var no_p := 0
	var no_w := 0
	var p_pos = null
	for b in g._bld.values():
		if int(b.kind) >= g.S_POWER or float(b.get("build", 0.0)) > 0.0:
			continue
		if not b.power and int(b.kind) != g.Z_AGRI:
			no_p += 1
			if p_pos == null:
				p_pos = g._cell_pos(b.x, b.z)
		if not b.water:
			no_w += 1
	if no_p > 0:
		out.append({"sev": 2, "title": "%d bâtiment(s) sans électricité" % no_p, "detail": "Production %d / %d : construisez ou agrandissez une centrale reliée par la route." % [g._power_use, g._power_cap],
			"pos": p_pos, "act": _tool.bind(g.Tool.SERVICE, g.S_POWER)})
	if no_w > 0:
		out.append({"sev": 2, "title": "%d bâtiment(s) sans eau" % no_w, "detail": "Capacité %d / %d : un château d'eau relié au même réseau routier." % [g._water_use, g._water_cap],
			"pos": null, "act": _tool.bind(g.Tool.SERVICE, g.S_WATER)})
	# Phase 5 : déchets et eaux usées (rouge après le délai de grâce, orange avant).
	var no_g := 0
	var no_s := 0
	for b in g._bld.values():
		if int(b.kind) < g.S_POWER and float(b.get("build", 0.0)) <= 0.0:
			no_g += int(not bool(b.get("waste", true)))
			no_s += int(not bool(b.get("sewer", true)))
	var grace: int = g.net_grace_left()
	var gtxt := (" Pénalités dans %d jours." % grace) if grace > 0 else ""
	if no_g > 0:
		out.append({"sev": 1 if grace > 0 else 2, "title": "%d bâtiment(s) sans collecte des déchets" % no_g,
			"detail": "Capacité %d / %d : une décharge (ou un incinérateur) reliée au même réseau routier.%s" % [g._waste_use, g._waste_cap, gtxt],
			"pos": null, "act": _tool.bind(g.Tool.SERVICE, g.S_DUMP)})
	if no_s > 0:
		out.append({"sev": 1 if grace > 0 else 2, "title": "%d bâtiment(s) sans traitement des eaux usées" % no_s,
			"detail": "Capacité %d / %d : une station d'épuration reliée au même réseau routier.%s" % [g._sewage_use, g._sewage_cap, gtxt],
			"pos": null, "act": _tool.bind(g.Tool.SERVICE, g.S_SEWAGE)})
	# Phase 4 : secours qui attendent un véhicule, rues sans éclairage.
	var dp = g._dispatch
	if dp and int(dp.last.waited) >= 3:
		out.append({"sev": 1, "title": "Secours : %d incidents ont attendu un véhicule hier" % int(dp.last.waited),
			"detail": "Tous les véhicules étaient sortis : agrandissez une caserne, une clinique ou un commissariat, ou augmentez leur budget.",
			"pos": null, "act": _set_tab.bind(4)})
	if g._lit_share < 0.8 and g._road_count > 20:
		out.append({"sev": 1, "title": "%d %% des rues sans éclairage la nuit" % int((1.0 - g._lit_share) * 100.0),
			"detail": "Pas de centrale sur leur réseau routier : la délinquance y monte.", "pos": null, "act": _tool.bind(g.Tool.SERVICE, g.S_POWER)})
	for b in g._bld.values():
		if int(b.kind) >= g.S_POWER and float(b.get("load", 0.0)) > 1.0:
			out.append({"sev": 1, "title": "%s saturé(e) à %d %%" % [g._svc_name(b), int(float(b.load) * 100.0)], "detail": "Efficacité en baisse : agrandissez-le ou construisez-en un autre à côté.",
				"pos": g._cell_pos(b.x, b.z), "act": _tool.bind(g.Tool.SERVICE, int(b.kind))})
	if g._unemployment > 0.12 and g._pop > 200:
		out.append({"sev": 2 if g._unemployment > 0.18 else 1, "title": "Chômage à %d %%" % int(g._unemployment * 100.0), "detail": "Sans emploi pendant des mois, des ménages finissent par être expulsés.",
			"pos": null, "act": _tool.bind(g.Tool.COM, -1)})
	if int(g._street) > 20:
		out.append({"sev": 1, "title": "%d personnes à la rue" % int(g._street), "detail": "Foyers pleins : il faut des places d'hébergement et des emplois.",
			"pos": null, "act": _tool.bind(g.Tool.SERVICE, g.S_SHELTER)})
	if g._sim and g._sim.vehicle_count() > 120 and g._sim.stat_stopped > 0.3:
		out.append({"sev": 1, "title": "Embouteillages : %d %% des véhicules à l'arrêt" % int(g._sim.stat_stopped * 100.0), "detail": "Avenues, itinéraires parallèles, lignes de bus.",
			"pos": null, "act": _tool.bind(g.Tool.BUSLINE, -1)})
	var cit = g._citizens
	if cit and cit.park_last.size() == 3 and float(cit.park_last[0]) >= 30.0:
		var pf: float = float(cit.park_last[2]) / float(cit.park_last[0])
		if pf > 0.2:
			out.append({"sev": 1, "title": "Stationnement : %d %% des voitures sans place" % int(pf * 100.0), "detail": "Elles tournent pour se garer (trajets plus longs, commerces moins fréquentés) : construisez un parking public près des emplois.",
				"pos": null, "act": _tool.bind(g.Tool.SERVICE, g.S_PARKING)})
	if g._money < 0.0:
		out.append({"sev": 2, "title": "Trésorerie négative", "detail": ("Ville sous tutelle : %d mois sans redressement (fin de partie à 12)." % int(g._gov.tutelle_neg)) if g._gov and g._gov.tutelle else "Tutelle financière après 6 mois dans le rouge (%d mois pour l'instant)." % int(g._neg_months),
			"pos": null, "act": _set_tab.bind(5)})
	if g._missions:
		for m in g._missions.missions:
			if int(m.days) < 10:
				out.append({"sev": 1, "title": "Demande bientôt expirée : %d jours" % int(m.days), "detail": str(m.title), "pos": null, "act": null})
	# Indicateurs dans le rouge sans alerte dédiée : renvoi vers leur « Pourquoi ? ».
	for k in [0, 3, 5, 4]:
		var kv := _kpi_view(k)
		if int(kv[1]) >= 2:
			out.append({"sev": 2, "title": "%s : %s (critique)" % [KPI_NAMES[k], kv[0]], "detail": "Cliquez sur « Agir » pour voir les causes et les leviers.",
				"pos": null, "act": _pick_kpi.bind(k)})
	out.sort_custom(func(a, b): return int(a.sev) > int(b.sev))
	return out


# --- « Pourquoi ? » : chaîne de causes et leviers ---------------------------------------

func _fill_why() -> void:
	var kv := _kpi_view(_kpi)
	var w := _why(_kpi)
	var chain: Array = w.chain
	var levers: Array = w.levers
	# Même indicateur, même nombre de lignes et de leviers : mise à jour sur place.
	var key := "%d|%d|%d" % [_kpi, chain.size(), levers.size()]
	if key == _why_key and not _wn.is_empty() and is_instance_valid(_wn.title) and _wn.title.get_parent() != null:
		_set_text(_wn.title, "%s : %s" % [KPI_NAMES[_kpi], kv[0]])
		_set_text(_wn.summary, w.summary)
		for i in chain.size():
			_set_color(_wn.dots[i], _why_dot(i, chain.size(), kv[1]))
			_set_text(_wn.ct[i], chain[i][0])
			_set_text(_wn.cd[i], chain[i][1])
		for j in levers.size():
			var l: Array = levers[j]
			var refs: Array = _wn.lev[j]
			_set_text(refs[0], l[0])
			_set_text(refs[1], l[1])
			_set_text(refs[2], "Revers : " + str(l[2]))
			_set_text(refs[3], l[3])
			_rebind(refs[3], l[4])
		return
	_why_key = key
	_clear(_aside)
	_wn = {"dots": [], "ct": [], "cd": [], "lev": []}
	var head := VBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(game._text(18, "POURQUOI ?", Color(0.5, 0.7, 1.0)))
	_wn.title = game._text(30, "%s : %s" % [KPI_NAMES[_kpi], kv[0]], game.UI_TEXT, 570.0)
	head.add_child(_wn.title)
	_wn.summary = game._text(19, w.summary, game.UI_MUTED, 570.0)
	head.add_child(_wn.summary)
	_aside.add_child(head)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 0)
	for i in chain.size():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		var mark := VBoxContainer.new()
		mark.custom_minimum_size = Vector2(21, 0)
		var dot: Label = game._text(24, "●", _why_dot(i, chain.size(), kv[1]))
		mark.add_child(dot)
		row.add_child(mark)
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ct: Label = game._text(21, chain[i][0], game.UI_TEXT, 520.0)
		var cd: Label = game._text(18, chain[i][1], game.UI_MUTED, 520.0)
		tv.add_child(ct)
		tv.add_child(cd)
		var pad := Control.new()
		pad.custom_minimum_size = Vector2(0, 12)
		tv.add_child(pad)
		row.add_child(tv)
		cv.add_child(row)
		_wn.dots.append(dot)
		_wn.ct.append(ct)
		_wn.cd.append(cd)
	_aside.add_child(cv)
	_aside.add_child(_h2("Leviers possibles", "· effets estimés"))
	for l in levers:
		var c := PanelContainer.new()
		c.add_theme_stylebox_override("panel", game._sbox(Color(0.106, 0.129, 0.173), 18, Color(0.15, 0.18, 0.24), 15))
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 15)
		c.add_child(r)
		var lv := VBoxContainer.new()
		lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var lt: Label = game._text(21, l[0], game.UI_TEXT, 380.0)
		var ld: Label = game._text(18, l[1], game.UI_MUTED, 380.0)
		var lr: Label = game._text(18, "Revers : " + str(l[2]), game.UI_WARN, 380.0)
		lv.add_child(lt)
		lv.add_child(ld)
		lv.add_child(lr)
		r.add_child(lv)
		var b: Button = game._make_button(l[3], 0.0, false)
		b.custom_minimum_size = Vector2(156, 66)
		b.add_theme_font_size_override("font_size", 19)
		game._accent_button(b)
		b.pressed.connect(l[4])
		r.add_child(b)
		_aside.add_child(c)
		_wn.lev.append([lt, ld, lr, b])
	if levers.is_empty():
		_aside.add_child(game._text(19, "Rien à corriger pour l'instant.", game.UI_GOOD))


func _why_dot(i: int, n: int, status: int) -> Color:
	return _status_color(status) if i == 0 else (game.UI_WARN if i == n - 1 else Color(0.42, 0.48, 0.56))


## Moyennes, sur les logements habités, de ce qui fait baisser le moral (en points).
func _moral_factors() -> Dictionary:
	return _cached("moral", _moral_factors_calc)


func _moral_factors_calc() -> Dictionary:
	var g = game
	var N: int = g.N
	var nn := N * N
	var f := {"power": 0.0, "water": 0.0, "unemp": 0.0, "commute": 0.0, "pollution": 0.0, "noise": 0.0, "crime": 0.0,
		"sick": 0.0, "misery": 0.0, "services": 0.0}
	var cnt := {"power": 0, "water": 0}
	var n := 0
	var worst = null
	var worst_sat := 2.0
	for b in g._bld.values():
		if int(b.kind) != g.Z_RES or (float(b.get("build", 0.0)) > 0.0 and not bool(b.get("reno", false))):
			continue
		var i: int = int(b.z) * N + int(b.x)
		n += 1
		if not b.power:
			f.power += 0.35
			cnt.power += 1
		if not b.water:
			f.water += 0.3
			cnt.water += 1
		f.unemp += 0.45 * float(b.get("unemp", 0.0))
		f.commute += 0.25 * smoothstep(15.0, 45.0, float(b.get("commute", 0.0)))
		f.pollution += 0.4 * minf(g._pollution[i], 1.0)
		f.noise += 0.15 * minf(g._noise[i], 1.0)
		f.crime += 0.3 * g._crime[i]
		f.sick += 0.2 * float(b.get("sick", 0.0))
		f.misery += 0.2 * minf(g._misery[i], 1.0)
		var cov: float = g._cov_bonus(i, nn)
		f.services += 0.65 - cov
		if float(b.sat) < worst_sat:
			worst_sat = float(b.sat)
			worst = g._cell_pos(b.x, b.z)
	if n > 0:
		for k in f.keys():
			f[k] = f[k] / n * 100.0
	return {"f": f, "cnt": cnt, "n": n, "worst": worst}


## Couverture moyenne d'un service (0 santé, 1 école, 2 police, 3 pompiers, 4 parcs, 5 bus) sur les logements.
func _res_cov(slot: int) -> float:
	return float(_cached("cov", _res_cov_all)[slot])


## Les 6 couvertures en un seul passage sur les bâtiments.
func _res_cov_all() -> Array:
	var g = game
	var N: int = g.N
	var nn := N * N
	var s := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var n := 0
	for b in g._bld.values():
		if int(b.kind) == g.Z_RES:
			var i := int(b.z) * N + int(b.x)
			for slot in 6:
				s[slot] += g._cov[slot * nn + i]
			n += 1
	if n > 0:
		for slot in 6:
			s[slot] /= n
	return s


func _why(k: int) -> Dictionary:
	var g = game
	var T = g.Tool
	match k:
		0:
			var mf := _moral_factors()
			var f: Dictionary = mf.f
			if int(mf.n) == 0:
				return {"summary": "Aucun logement habité pour l'instant.", "chain": [["Moral", "Zonez des logements le long des routes."]], "levers": [["Zoner des logements", "Les premiers habitants arrivent en quelques jours", "Il faudra des emplois et des services", "Zoner", _tool.bind(T.RES, -1)]]}
			var names := {"power": "Bâtiments sans électricité", "water": "Bâtiments sans eau", "unemp": "Chômage dans les quartiers", "commute": "Trajets trop longs",
				"pollution": "Pollution", "noise": "Bruit", "crime": "Délinquance", "sick": "Maladies", "misery": "Campements de sans-abri", "services": "Services publics trop loin"}
			var keys: Array = f.keys()
			keys.sort_custom(func(a, b): return float(f[a]) > float(f[b]))
			var chain: Array = [["Moral %d %%" % int(g._avg_sat * 100.0), "Moyenne de %d logements habités" % int(mf.n)]]
			if g._satisf:   # I-07-01 : dimension la plus basse
				var lo: Array = g._satisf.lowest()
				chain.append(["Dimension la plus basse", "%s : %d %%" % [g._satisf.NAMES[int(lo[0])], int(round(100.0 * float(lo[1])))]])
			var levers: Array = []
			for key in keys.slice(0, 3):
				var pts: float = f[key]
				if pts < 1.0:
					continue
				var detail := ""
				match str(key):
					"power": detail = "%d logement(s) privé(s) de courant" % int(mf.cnt.power)
					"water": detail = "%d logement(s) privé(s) d'eau" % int(mf.cnt.water)
					"unemp": detail = "chômage moyen %d %% dans la ville" % int(g._unemployment * 100.0)
					"commute": detail = "trajet moyen %d min" % int(g._commute_avg)
					"services": detail = "couverture la plus faible : %s" % _weakest_service()
					_: detail = "effet moyen sur les logements"
				var lab := "%s (+%d pts possibles)" if str(key) == "services" else "%s (−%d pts)"
				chain.append([lab % [names[key], int(round(pts))], detail])
				levers.append_array(_levers_for(str(key)))
			chain.append(["Cause racine", _root_cause(str(keys[0]))])
			return {"summary": "Les causes qui pèsent le plus sur le moral, calculées sur tous les logements.", "chain": chain, "levers": levers.slice(0, 3)}
		1:
			var workers: float = g._adults * 0.9
			return {"summary": "Rapport entre les actifs et les emplois proches.",
				"chain": [["Chômage %d %%" % int(g._unemployment * 100.0), "%s actifs pour %s emplois" % [g._fmt(int(workers)), g._fmt(int(g._jobs))]],
					["Postes vacants : %d %%" % int(g._vacancy * 100.0), "Des emplois existent mais restent loin ou inaccessibles" if g._vacancy > 0.1 else "Peu de postes libres"],
					["Trajet moyen : %d min" % int(g._commute_avg), "Au-delà de 30 min, les habitants renoncent aux emplois lointains"],
					["Cause racine", "Pas assez d'emplois près des logements" if g._jobs < workers else "Emplois mal desservis (routes, bus)"]],
				"levers": [["Zoner des commerces ou bureaux près des logements", "Crée des emplois à quelques cases", "Plus de trafic local", "Zoner", _tool.bind(T.COM, -1)],
					["Ligne de bus vers les zones d'emploi", "Rend accessibles les postes vacants", "Entretien du dépôt", "Lignes", _tool.bind(T.BUSLINE, -1)],
					["Baisser l'impôt des entreprises", "La demande d'emplois augmente", "Recettes en baisse", "Budget", _set_tab.bind(5)]]}
		2:
			var places := 0
			for b in g._bld.values():
				if int(b.kind) == g.S_SHELTER:
					places += int(g.SHELTER_CAP * g.SVC_LV_CAP[g._svc_lv(b)] * (g._institutions.rate_of(b) if g._institutions else 1.0))   # I-05-02 : × taux d'effectif
			return {"summary": "Les sans-abri viennent des expulsions : 3 mois d'impayés, puis 1 mois de procédure.",
				"chain": [["%d sans-abri" % int(g._homeless), "%d à la rue, le reste en foyer" % int(g._street)],
					["Places en foyer : %d" % places, "Pleines" if int(g._street) > 0 else "Suffisantes pour l'instant"],
					["Chômage %d %%" % int(g._unemployment * 100.0), "Après des mois sans emploi, le loyer n'est plus payé"],
					["Cause racine", "Chômage durable et manque de places d'hébergement"]],
				"levers": [["Foyer d'hébergement", "+150 places (450 au niveau 3)", "Entretien mensuel", "5 000 €", _tool.bind(T.SERVICE, g.S_SHELTER)],
					["Créer des emplois", "Moins d'expulsions dans les mois qui viennent", "Effet lent", "Zoner", _tool.bind(T.COM, -1)]]}
		3:
			return {"summary": "La délinquance monte là où police, emplois et entretien manquent.",
				"chain": [["Délinquance %d %%" % int(g._crime_avg * 100.0), "Moyenne sur les cases bâties"],
					["Couverture police : %d %%" % int(_res_cov(2) * 100.0), "Moyenne sur les logements"],
					["Chômage %d %%" % int(g._unemployment * 100.0), "Le désœuvrement augmente le risque"],
					["Cause racine", "Police trop loin" if _res_cov(2) < 0.3 else "Chômage et quartiers dégradés"]],
				"levers": [["Commissariat", "Fait reculer la délinquance dans son rayon", "Agit sur les effets, pas sur les causes", "3 000 €", _tool.bind(T.SERVICE, g.S_POLICE)],
					["Créer des emplois", "Effet plus lent mais durable", "Il faut de la demande", "Zoner", _tool.bind(T.OFF, -1)],
					["Parcs et places", "Quartiers plus agréables et plus valorisés", "Petit entretien", "Loisirs", _tool.bind(T.LEISURE, g.S_PARK)]]}
		4:
			var stopped: float = g._sim.stat_stopped if g._sim else 0.0
			return {"summary": "Distance aux emplois, bouchons et desserte en bus.",
				"chain": [["Trajet moyen %d min" % int(g._commute_avg), "Domicile vers travail"],
					["%d %% des véhicules à l'arrêt" % int(stopped * 100.0), "Mesuré sur le réseau en ce moment"],
					["Desserte en bus : %d %%" % int(g._transit_avg * 100.0), "Part des habitants près d'un arrêt"],
					["Cause racine", "Bouchons sur les axes principaux" if stopped > 0.25 else "Emplois loin des logements"]],
				"levers": [["Ligne de bus", "Moins de voitures sur les axes desservis", "Entretien du dépôt", "Lignes", _tool.bind(T.BUSLINE, -1)],
					["Avenue ou itinéraire parallèle", "Débit plus élevé", "Démolitions possibles", "Route", _tool.bind(T.ROAD, g.R_AVENUE)],
					["Emplois près des logements", "Trajets plus courts", "Mixité des usages à prévoir", "Zoner", _tool.bind(T.COM, -1)]]}
		5:
			var mf := _moral_factors()
			return {"summary": "La santé dépend des cliniques proches et de la pollution.",
				"chain": [["Santé %d %%" % int((1.0 - g._sick_avg) * 100.0), "Part d'habitants en bonne santé"],
					["Couverture santé : %d %%" % int(_res_cov(0) * 100.0), "Moyenne sur les logements"],
					["Pollution : −%d pts de moral" % int(round(float(mf.f.pollution))), "Industrie et centrales près des logements"],
					["Cause racine", "Cliniques trop loin" if _res_cov(0) < 0.4 else "Pollution près des logements"]],
				"levers": [["Clinique", "Soigne les habitants de son rayon", "Entretien mensuel", "4 000 €", _tool.bind(T.SERVICE, g.S_HEALTH)],
					["Parcs entre industrie et logements", "Moins de nuisances ressenties", "Prend de la place", "Loisirs", _tool.bind(T.LEISURE, g.S_PARK)]]}
		6:
			return {"summary": "Production comparée à la consommation, réseau par réseau.",
				"chain": [["Électricité : %d / %d" % [g._power_use, g._power_cap], "Unités consommées / produites"],
					["Eau : %d / %d" % [g._water_use, g._water_cap], "Unités consommées / produites"],
					["Cause racine", "Production en retard sur la croissance" if g._power_use >= g._power_cap or g._water_use >= g._water_cap else "Réseau suffisant pour l'instant"]],
				"levers": [["Centrale électrique", "+800 unités (×3,2 au niveau 3)", "Pollution autour", "8 000 €", _tool.bind(T.SERVICE, g.S_POWER)],
					["Château d'eau", "+600 unités (×3,2 au niveau 3)", "Entretien mensuel", "5 000 €", _tool.bind(T.SERVICE, g.S_WATER)]]}
		8:
			var H = g._citizens.hh
			return {"summary": "Part du revenu des ménages qui part dans le loyer (valeur médiane).",
				"chain": [["Taux d'effort médian %d %%" % int(H.median_effort * 100.0), "Loyer médian %s €/mois, revenu médian %s €/mois" % [g._fmt(int(H.median_rent)), g._fmt(int(H.median_income))]],
					["%d %% des ménages au-delà de 33 %%" % int(H.high_effort_share * 100.0), "Au-delà de 40 %, ils cherchent moins cher ; au-delà de 60 %, ils peuvent quitter la ville"],
					["Logement social : %d ménages" % int(H.social_households), "Aide de la ville : %s €/mois" % g._fmt(int(H.social_subsidy))],
					["Cause racine", "Revenus faibles (chômage, aides)" if g._unemployment > 0.1 else ("Loyers élevés : quartiers chers et génération récente" if H.median_rent > 450.0 else "Petits revenus (étudiants, personnes seules)")]],
				"levers": [["Logement social", "Loyers −50 % dans un immeuble : ouvrez sa fiche", "La ville paie la différence", "Choisir", _set_tab.bind(6)],
					["Zoner en génération Ancien", "Logements aux loyers modérés", "Moins d'habitants par case", "Zoner", _tool.bind(T.RES, -1)],
					["Créer des emplois", "Des salaires à la place des aides", "Effet lent", "Zoner", _tool.bind(T.OFF, -1)]]}
		9:
			var eco = g._economy
			var fails: int = (g._ev.count_month("faillite") + g._ev.count_month("entreprise_fermee")) if g._ev else 0
			var weakest := "clientèle des commerces" if eco.cust_avg < 0.4 else ("diplômés pour les bureaux" if g._educated < g._jobs * 0.2 else "postes vacants")
			return {"summary": "Comptes des entreprises : chiffre d'affaires, salaires, loyer des locaux, impôt.",
				"chain": [["%d entreprises, %d en difficulté" % [int(eco.count), int(eco.in_difficulty)], "Trésorerie négative ; fermeture après 2 jours sous un demi-mois de charges"],
					["Fermetures ce mois : %d" % fails, "Le local devient vacant ; une reprise est possible 2 jours après, selon la demande"],
					["Clientèle des commerces : %d %%" % int(eco.cust_avg * 100.0), "Il faut des habitants à proximité, avec des revenus"],
					["Postes vacants : %d %%" % int(g._vacancy * 100.0), "Sans employés, le chiffre d'affaires baisse"],
					["Cause racine", "Manque de " + weakest]],
				"levers": [["Zoner des logements près des commerces", "Plus de clients", "Il faut des emplois pour eux", "Zoner", _tool.bind(T.RES, -1)],
					["Écoles", "Plus de diplômés pour les bureaux", "Entretien mensuel", "École", _tool.bind(T.SERVICE, g.S_SCHOOL)],
					["Baisser l'impôt des entreprises", "Moins de charges", "Recettes en baisse", "Budget", _set_tab.bind(5)]]}
		_:
			return {"summary": "Détail du bilan mensuel, versé chaque jour par trentièmes.",
				"chain": [["Solde %s%s €/mois" % ["+" if g._last_net >= 0.0 else "", g._fmt(int(g._last_net))], "Trésorerie %s\u00a0€" % g._fmt(int(g._money)).replace(" ", "\u00a0")],
					["Recettes fiscales : %s €" % g._fmt(int(g._flow_income)), "Habitants logés et entreprises actives"],
					["Entretien : −%s €" % g._fmt(int(g._flow_upkeep)), "Services, routes"],
					["Commerce ext. %s €, dotation +%s €, contrats %s €, emprunts −%s €" % [g._fmt(int(g._trade_net)), g._fmt(int(g._subsidy)), g._fmt(int(g._flow_deals)), g._fmt(int(g._flow_loans))], "Autres flux du mois"],
					["Cause racine", "Dépenses plus rapides que les recettes" if g._last_net < 0.0 else "Budget équilibré"]],
				"levers": [["Ajuster impôts et budgets", "Effet dès le mois suivant", "Un impôt trop haut fait fuir", "Budget", _set_tab.bind(5)],
					["Relancer l'emploi", "Plus d'actifs imposables", "Effet lent", "Zoner", _tool.bind(T.OFF, -1)]]}


func _weakest_service() -> String:
	var names := ["santé", "école", "police", "pompiers", "parcs", "bus"]
	var best := 0
	var low := 2.0
	for s in 6:
		var c := _res_cov(s)
		if c < low:
			low = c
			best = s
	return "%s (%d %%)" % [names[best], int(low * 100.0)]


func _levers_for(key: String) -> Array:
	var g = game
	var T = g.Tool
	match key:
		"power": return [["Centrale électrique", "Rétablit le courant des logements reliés", "Pollution autour", "8 000 €", _tool.bind(T.SERVICE, g.S_POWER)]]
		"water": return [["Château d'eau", "Rétablit l'eau des logements reliés", "Entretien mensuel", "5 000 €", _tool.bind(T.SERVICE, g.S_WATER)]]
		"unemp": return [["Zoner des emplois près des logements", "Le chômage recule en quelques mois", "Plus de trafic", "Zoner", _tool.bind(T.COM, -1)]]
		"commute": return [["Ligne de bus", "Trajets plus courts, moins de voitures", "Entretien du dépôt", "Lignes", _tool.bind(T.BUSLINE, -1)]]
		"pollution", "noise": return [["Parcs entre industrie et logements", "Moins de nuisances", "Prend de la place", "Loisirs", _tool.bind(T.LEISURE, g.S_PARK)]]
		"crime": return [["Commissariat", "Moins de délinquance dans son rayon", "Agit sur les effets", "3 000 €", _tool.bind(T.SERVICE, g.S_POLICE)]]
		"sick": return [["Clinique", "Soigne les habitants proches", "Entretien mensuel", "4 000 €", _tool.bind(T.SERVICE, g.S_HEALTH)]]
		"misery": return [["Foyer d'hébergement", "Met des sans-abri à l'abri", "Entretien mensuel", "5 000 €", _tool.bind(T.SERVICE, g.S_SHELTER)]]
		"services": return [["Construire le service manquant", "Couverture la plus faible : " + _weakest_service(), "Entretien mensuel", "Service", _tool.bind(T.SERVICE, -1)]]
	return []


func _root_cause(key: String) -> String:
	match key:
		"power", "water": return "Production d'électricité ou d'eau en retard sur les logements"
		"unemp": return "Pas assez d'emplois près des logements"
		"commute": return "Emplois loin des logements, peu de transports"
		"pollution", "noise": return "Industrie et grands axes trop près des habitations"
		"crime": return "Police trop loin, chômage, quartiers dégradés"
		"sick": return "Cliniques trop loin ou saturées"
		"misery": return "Chômage durable et manque de places en foyer"
	return "Services publics pas encore construits près des quartiers"


# --- Onglets thématiques ------------------------------------------------------------------

## Tableau de valeurs : [[libellé, valeur], …] dans une carte.
func _table(title: String, rows: Array) -> PanelContainer:
	var c := _card(24)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	c.add_child(v)
	v.add_child(_h2(title))
	for r in rows:
		var h := HBoxContainer.new()
		var l: Label = game._text(20, r[0], Color(0.7, 0.74, 0.8))
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		h.add_child(game._text(21, r[1], r[2] if r.size() > 2 else game.UI_TEXT))
		v.add_child(h)
	return c


func _actions(items: Array) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 12)
	f.add_theme_constant_override("v_separation", 12)
	for it in items:
		var b: Button = game._make_button(it[0], 0.0, false)
		b.custom_minimum_size.y = 66
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(it[1])
		f.add_child(b)
	return f


func _two(a: Control, b: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(a)
	h.add_child(b)
	return h


func _page_economy() -> void:
	var g = game
	var dem := []
	for z in range(1, 6):
		dem.append([["", "Logements", "Commerces", "Bureaux", "Industrie", "Agriculture"][z], "%d %%" % int(float(g._demand[z]) * 100.0)])
	_left.add_child(_two(_table("Emploi", [["Habitants", g._fmt(g._pop)], ["Actifs", g._fmt(int(g._adults))], ["Emplois", g._fmt(int(g._jobs))],
			["Chômage", "%d %%" % int(g._unemployment * 100.0), g.UI_BAD if g._unemployment > 0.12 else g.UI_TEXT],
			["Postes vacants", "%d %%" % int(g._vacancy * 100.0)], ["Diplômés", g._fmt(int(g._educated))]]),
		_table("Demande par zone", dem)))
	var eco = g._economy
	if eco:
		var types: Array = eco.by_type.keys()
		types.sort_custom(func(a, b): return int(eco.by_type[a]) > int(eco.by_type[b]))
		var trows := []
		for tn in types.slice(0, 6):
			trows.append([tn, g._fmt(int(eco.by_type[tn]))])
		_left.add_child(_two(_table("Entreprises", [["Entreprises", g._fmt(int(eco.count))],
				["En difficulté", "%s (%d %%)" % [g._fmt(int(eco.in_difficulty)), int(100.0 * eco.in_difficulty / maxf(1.0, eco.count))],
					g.UI_BAD if eco.in_difficulty > eco.count * 0.25 else g.UI_TEXT],
				["Fermetures ce mois", str((g._ev.count_month("faillite") + g._ev.count_month("entreprise_fermee")) if g._ev else 0)],
				["Employés", g._fmt(int(eco.employees))],
				["Chiffre d'affaires", "%s €/mois" % g._fmt(int(eco.revenue))],
				["Salaires versés", "%s €/mois" % g._fmt(int(eco.wages))],
				["Résultat", "%s%s €/mois" % ["+" if eco.profit >= 0.0 else "", g._fmt(int(eco.profit))], g.UI_BAD if eco.profit < 0.0 else g.UI_TEXT]]),
			_table("Types d'entreprises", trows if not trows.is_empty() else [["—", "aucune entreprise"]])))
	var chaine := [["Marchandises produites", g._fmt(int(g._goods))], ["Besoin des commerces", g._fmt(int(g._goods_need))],
		["Matières premières requises", g._fmt(int(g._raw_need))], ["Nourriture produite", g._fmt(int(g._food))],
		["Commerce extérieur", "%s €/mois" % g._fmt(int(g._trade_net))]]
	if not g._pl_part.is_empty():
		# Planète, étape 6 : achats aux villes reliées par une route.
		var fx: Dictionary = g._pl_flux
		var noms := []
		for o in g._pl_part:
			noms.append(str(o.nom))
		chaine.append(["Villes reliées", ", ".join(noms)])
		chaine.append(["Commerce entre villes", "%s €/mois" % g._fmt(int(g._trade_villes))])
		chaine.append(["Acheté aux villes reliées", "biens %d · nourriture %d · électricité %d · eau %d" % [int(fx.get("q_biens", 0.0)), int(fx.get("q_nourr", 0.0)), g._pl_used_pw, g._pl_used_wa]])
	_left.add_child(_table("Chaîne des marchandises", chaine))
	_left.add_child(_actions([["Vue « Chômage » sur la carte", _view.bind(10)], ["Zoner des commerces", _tool.bind(g.Tool.COM, -1)],
		["Zoner des bureaux", _tool.bind(g.Tool.OFF, -1)], ["Zoner de l'industrie", _tool.bind(g.Tool.IND, -1)]]))


func _page_housing() -> void:
	var g = game
	var places := 0
	var soups := 0
	for b in g._bld.values():
		if int(b.kind) == g.S_SHELTER:
			places += int(g.SHELTER_CAP * g.SVC_LV_CAP[g._svc_lv(b)] * (g._institutions.rate_of(b) if g._institutions else 1.0))   # I-05-02 : × taux d'effectif
		elif int(b.kind) == g.S_SOUP:
			soups += 1
	_left.add_child(_two(_table("Logement", [["Capacité des logements", g._fmt(int(g._housing))], ["Habitants logés", g._fmt(g._pop)],
			["Taux d'occupation", "%d %%" % int(100.0 * g._pop / maxf(1.0, float(g._housing)))],
			["Moral moyen", "%d %%" % int(g._avg_sat * 100.0)]]),
		_table("Précarité", [["Sans-abri", g._fmt(int(g._homeless))], ["Dont à la rue", g._fmt(int(g._street)), g.UI_BAD if int(g._street) > 20 else g.UI_TEXT],
			["Places en foyer", g._fmt(places)], ["Soupes populaires", str(soups)], ["Campements", str(g._camps.size())]])))
	if g._satisf:   # I-07-01 (05_06 §C.7) : satisfaction par dimension, moyenne des logements
		var rows := []
		for k in 7:
			var v: float = float(g._satisf.city[k])
			rows.append([g._satisf.NAMES[k], "%d %%" % int(round(100.0 * v)), g.UI_BAD if v < 0.4 else g.UI_TEXT])
		_left.add_child(_table("Satisfaction par dimension", rows))
	var so = g._social
	if so:   # I-07-02 (05_06 §M) : vie sociale (indicateurs simulés, jamais de personne nommée)
		var ages := ["moins de 15 ans", "15-29 ans", "30-44 ans", "45-59 ans", "60-74 ans", "75 ans et plus"]
		var worst := 0
		for k in 6:
			if float(so.iso_by_age[k]) > float(so.iso_by_age[worst]):
				worst = k
		_left.add_child(_table("Vie sociale", [
			["Liens actifs (agents simulés)", "%s sur %s" % [g._fmt(int(so.active_total)), g._fmt(int(so.links_total))]],
			["Liens créés / rompus hier", "%d / %d" % [int(so.created_day), int(so.broken_day)]],
			["Risque d'isolement élevé", "%s personnes" % g._fmt(int(so.iso_high)), g.UI_BAD if int(so.iso_high) > 0 else g.UI_TEXT],
			["Tranche la plus exposée", "%s (%d %%)" % [ages[worst], int(round(100.0 * float(so.iso_by_age[worst])))]],
			["Plaintes en cours (dont tensions)", "%d (%d)" % [so.complaints_total(), so.tensions_total()], g.UI_BAD if so.tensions_total() > 0 else g.UI_TEXT],
			["Cohésion", "%d %%" % int(round(100.0 * float(so.cohesion)))],
			["Amorçage des liens", "en cours" if so.booting() else "terminé"]]))
		# I-07-03 (05_06 §C.5) : participation associative, bénévoles, fêtes de quartier.
		var part: Dictionary = so.participation()
		var best_q := -1
		for q in part:
			if best_q < 0 or float(part[q]) > float(part[best_q]):
				best_q = int(q)
		var n_soups := 0
		for b in g._bld.values():
			n_soups += int(int(b.kind) == g.S_SOUP)
		_left.add_child(_table("Associations et culture", [
			["Adhérents (agents simulés)", g._fmt(so.members.size())],
			["Participation la plus forte", ("%d %% (quartier %d)" % [int(round(100.0 * float(part[best_q]))), best_q]) if best_q >= 0 else "aucune maison des associations"],
			["Bénévoles de la soupe populaire", g._fmt(so.volunteers())],
			["Repas par soupe et par jour", ("%d" % int(so.soup_capacity(n_soups))) if n_soups > 0 else "aucune soupe ouverte"],
			["Fêtes de quartier", g._fmt(int(so.fetes_total))]]))
	# I-07-05 (05_07 §M) : environnement ; valeurs de jeu, indicatives (« indicateur simulé »).
	if g._environ:
		var E = g._environ
		var am: float = E.air_mean()
		var nbad := 0
		for q in E.q_bad.size():
			nbad += int(E.q_bad[q])
		var em: Dictionary = E.emis
		var top := ""
		var topv := 0.0
		for k in em:
			if float(em[k]) > topv:
				topv = float(em[k])
				top = str(k)
		_left.add_child(_table("Environnement (indicateurs simulés)", [
			["Qualité de l'air moyenne", "%s (%s)" % ["bonne" if am < 0.3 else ("moyenne" if am < 0.6 else "mauvaise"), str(snappedf(am, 0.01))]],
			["Quartiers à l'air mauvais", g._fmt(nbad), g.UI_BAD if nbad > 0 else g.UI_TEXT],
			["Première source d'émissions", top if top != "" else "aucune"],
			["Logements exposés au bruit (jour · nuit)", "%d %% · %d %%" % [int(round(100.0 * E.exp_day)), int(round(100.0 * E.exp_night))]],
			["Qualité de l'eau des plans d'eau", ("%d %%" % int(round(100.0 * E.water_mean()))) if E.water_q.size() > 0 else "aucun plan d'eau"],
			["Eau distribuée", "dégradée" if E.water_bad else "bonne", g.UI_BAD if E.water_bad else g.UI_TEXT],
			["Cases de sol pollué", g._fmt(int(E.soil_cells))],
			["Ménages stressés (> 0,6)", ("%d %%" % int(round(100.0 * g._satisf.stress_hi))) if g._satisf else "—"],
			["Risque sanitaire simulé le plus haut", "%s (quartier %d)" % [str(snappedf(float(E.risk_max()[1]), 0.01)), int(E.risk_max()[0])]],
			["Épisode climatique", _episode_text(g)],
			["Dernière inondation", ("%d cases, %d bâtiments abîmés" % [E.flooded_cells, E.flood_damaged]) if E.flooded_cells > 0 else "aucune aujourd'hui"]]))
	# I-04-02 (05_03 §M) : ménages par état du parcours, aides au logement.
	if g._citizens:
		var HS = g._citizens.hh
		var st: Array = HS.by_state
		_left.add_child(_two(_table("Parcours des ménages", [["En difficulté (effort > 33 %, dette)", g._fmt(int(st[HS.HS_DIFF]))],
				["Loyers impayés", g._fmt(int(st[HS.HS_IMPAYE])), g.UI_BAD if int(st[HS.HS_IMPAYE]) > 0 else g.UI_TEXT],
				["En procédure d'expulsion", g._fmt(int(st[HS.HS_PROC])), g.UI_BAD if int(st[HS.HS_PROC]) > 0 else g.UI_TEXT],
				["Hébergés (foyer ou tiers)", g._fmt(int(st[HS.HS_HEBERGE]))], ["À la rue", g._fmt(int(st[HS.HS_RUE]))],
				["Expulsés depuis le début", g._fmt(int(g._citizens.expelled_total))]]),
			_table("Aides au logement", [["Ménages aidés", g._fmt(int(HS.housing_aid_n))],
				["Montant", "%s €/mois" % g._fmt(int(HS.housing_aid_m))],
				["Condition", "revenu < 1 400 € par unité de consommation"]])))
		# I-05-04 (05_04 §C.6) : chaque aide et son financeur.
		var A = g._aids
		var pm: Dictionary = HS.prog_m
		var pn: Dictionary = HS.prog_n
		var nat := 0.0
		for k in pm:
			nat += float(pm[k])
		_left.add_child(_two(_table("Aides nationales (État, hors caisse)", [
				["Pensions", "%s pers. · %s €/mois" % [g._fmt(int(pn.PENSION)), g._fmt(int(pm.PENSION))]],
				["Allocation chômage (24 mois)", "%s pers. · %s €/mois" % [g._fmt(int(pn.AID_UNEMP)), g._fmt(int(pm.AID_UNEMP))]],
				["Droits épuisés", g._fmt(int(HS.unemp_expired)), g.UI_BAD if int(HS.unemp_expired) > 0 else g.UI_TEXT],
				["Allocation enfant (< 1 400 €/UC)", "%s ménages · %s €/mois" % [g._fmt(int(pn.AID_CHILD)), g._fmt(int(pm.AID_CHILD))]],
				["Revenu minimum", "%s ménages · %s €/mois" % [g._fmt(int(pn.AID_MIN)), g._fmt(int(pm.AID_MIN))]],
				["Transferts nationaux reçus", "%s €/mois" % g._fmt(int(nat))]]),
			_table("Aides de la ville (caisse)", [
				["Logement social", "%s €/mois" % g._fmt(int(HS.social_subsidy))],
				["Aide au logement", "%s €/mois" % g._fmt(int(HS.housing_aid_m))],
				["Aide d'urgence ce mois", "%s ménages · %s €" % [g._fmt(int(A.month_n)), g._fmt(int(A.month_paid))] if A else "—"],
				["Plafond du mois (budget %d %%)" % int(g._budget.get(g.B_AID, 100)), "%s €" % g._fmt(int(A.cap_month())) if A else "—"],
				["Éligibles non couverts", g._fmt(int(A.month_uncovered)) if A else "—", g.UI_BAD if A and int(A.month_uncovered) > 0 else g.UI_TEXT]])))
	var cit = g._citizens
	if cit:
		var H = cit.hh
		var prof_rows := []
		for p in H.PROFILES.size():
			prof_rows.append([H.PROFILES[p].name, "%s ménages · %s hab." % [g._fmt(int(H.by_prof_hh[p])), g._fmt(int(H.by_prof_people[p]))]])
		_left.add_child(_two(_table("Ménages", [["Ménages", g._fmt(int(H.by_prof_hh.reduce(func(a, x): return a + int(x), 0)))],
				["Habitants suivis un par un", g._fmt(cit.count)],
				["Habitants des ménages pondérés", g._fmt(int(round(cit.grp_total)))],
				["Revenu médian", "%s €/mois" % g._fmt(int(H.median_income))],
				["Revenu moyen", "%s €/mois" % g._fmt(int(H.mean_income))],
				["Revenu faible (< %s €)" % g._fmt(int(H.LOW_INCOME)), "%d %%" % int(H.low_income_share * 100.0),
					g.UI_BAD if H.low_income_share > 0.35 else g.UI_TEXT]]),
			_table("Profils des ménages", prof_rows)))
		var dm = g._demography
		if dm:
			# I-02-03 : dernière année de vie complète (3 jours de jeu), taux pour 1 000 habitants.
			var ly: Dictionary = dm.last_year()
			var nat := "—" if ly.is_empty() else "%s ‰" % String.num(float(ly.natalite), 1)
			var mor := "—" if ly.is_empty() else "%s ‰" % String.num(float(ly.mortalite), 1)
			var sol := 0 if ly.is_empty() else int(ly.births) - int(ly.deaths)
			_left.add_child(_two(_table("Naissances et décès (dernière année de vie)", [
					["Naissances", "—" if ly.is_empty() else g._fmt(int(ly.births))],
					["Décès", "—" if ly.is_empty() else g._fmt(int(ly.deaths))],
					["Dont liés aux incidents", "—" if ly.is_empty() else g._fmt(int(ly.inc)), g.UI_BAD if not ly.is_empty() and int(ly.inc) > 0 else g.UI_TEXT],
					["Solde naturel", "—" if ly.is_empty() else "%s%s" % ["+" if sol >= 0 else "", g._fmt(sol)]]]),
				_table("Taux", [["Natalité", nat], ["Mortalité", mor],
					["Espérance de vie à la naissance", "%s ans" % String.num(dm.life_expectancy_all(), 1)],
					["Blessés graves (année en cours)", g._fmt(int(dm.hurt_n))],
					["Enfants placés (année en cours)", g._fmt(int(dm.placed))]])))
			# I-02-04 : formation et séparation des ménages, année de vie en cours.
			_left.add_child(_two(_table("Ménages formés (année en cours)", [
					["Mises en couple", g._fmt(int(dm.couples))],
					["Dont partenaire venu d'ailleurs", g._fmt(int(dm.outside))],
					["Départs du foyer", g._fmt(int(dm.leaves))]]),
				_table("Séparations et départs (année en cours)", [
					["Séparations", g._fmt(int(dm.separations))],
					["Jeunes partis faute de logement", g._fmt(int(dm.young_gone)), g.UI_BAD if int(dm.young_gone) > 0 else g.UI_TEXT],
					["Séparés partis faute de logement", g._fmt(int(dm.sep_gone))]])))
		var free := maxi(0, int(g._housing) - int(g._pop))
		_left.add_child(_two(_table("Loyers", [["Loyer médian", "%s €/mois" % g._fmt(int(H.median_rent))],
				["Taux d'effort médian", "%d %%" % int(H.median_effort * 100.0), g.UI_BAD if H.median_effort > 0.33 else g.UI_TEXT],
				["Ménages au-delà de 33 %", "%d %%" % int(H.high_effort_share * 100.0)],
				["Déménagements ce mois", g._fmt(g._ev.count_month("demenagement")) if g._ev else "0"],
				["Départs ce mois", g._fmt(g._ev.count_month("depart")) if g._ev else "0"]]),
			_table("Logements libres et sociaux", [["Places libres", g._fmt(free)],
				["Ménages en logement social", g._fmt(int(H.social_households))],
				["Aide de la ville", "%s €/mois" % g._fmt(int(H.social_subsidy))],
				["Loyer selon la génération", "Ancien ×0,8 · Récent ×1 · Nouvelle ×1,35"]])))
	_left.add_child(game._text(19, "Revenus recalculés chaque jour de jeu : salaires, pensions et aides. Loyer = base × taille du ménage × quartier (valeur foncière) × génération, divisé par deux en logement social (bouton sur la fiche d'un immeuble). Les montants sont des réglages du jeu, pas des données réelles.", game.UI_MUTED, 1300.0))
	_left.add_child(_actions([["Vue « Satisfaction »", _view.bind(6)], ["Vue « Valeur foncière »", _view.bind(5)],
		["Foyer d'hébergement", _tool.bind(g.Tool.SERVICE, g.S_SHELTER)], ["Zoner des logements", _tool.bind(g.Tool.RES, -1)]]))


func _page_mobility() -> void:
	var g = game
	var sim = g._sim
	var cit = g._citizens
	var lines: int = g._fleet.lines.size() if g._fleet else 0
	_left.add_child(_two(_table("Circulation", [["Trajet moyen", "%d min" % int(g._commute_avg)],
			["Vitesse moyenne", "%d km/h" % int(float(sim.stat_avg_speed) * 3.6) if sim else "—"],
			["Véhicules à l'arrêt", "%d %%" % int(float(sim.stat_stopped) * 100.0) if sim else "—"],
			["Habitants en voiture (en ce moment)", g._fmt(int(cit.drivers)) if cit else "—"]]),
		_table("Habitants dehors, par mode", [["À pied", g._fmt(int(cit.walkers)) if cit else "—"],
			["En bus", g._fmt(int(cit.riders)) if cit else "—"],
			["En deux-roues", g._fmt(int(cit.cyclists)) if cit else "—"],
			["En taxi", g._fmt(int(cit.taxis)) if cit else "—"],
			["Livraisons", g._fmt(int(g._fleet.deliveries)) if g._fleet else "—"]])))
	if g._fleet and lines > 0:
		_left.add_child(_bus_table(g._fleet))
	if cit and not cit.trips_last.is_empty():
		_left.add_child(_two(_trips_table(cit), _parking_table(cit)))
		var mob = g._mobility
		if mob:   # I-06-01 (05_05 §C.2) : voitures des ménages
			_left.add_child(_table("Voitures des ménages", [
				["Ménages motorisés", "%s / %s (%d %%)" % [g._fmt(int(mob.motorised)), g._fmt(int(mob.households_w)), int(100.0 * mob.motorised / maxf(1.0, float(mob.households_w)))]],
				["Voitures", g._fmt(int(mob.cars_total))],
				["Voitures vendues ce mois (impayés)", g._fmt(int(mob.sold_month)), g.UI_BAD if int(mob.sold_month) > 0 else g.UI_TEXT],
				["Coût", "%d € par mois et par voiture" % int(mob.CAR_MONTH)]]))
			# I-06-03 (05_05 §C.6, §C.8) : congestion par quartier et écart d'accès
			var wq: Array = mob.worst_quarter()
			var qside: int = int(g.N) / int(mob.QS)
			_left.add_child(_table("Congestion et accès", [
				["Congestion de la ville", "%d %%" % int(round(100.0 * float(mob.cong_city)))],
				["Quartier le plus encombré", ("quartier %d-%d : %d %%" % [int(wq[0]) % qside + 1, int(wq[0]) / qside + 1, int(round(100.0 * float(wq[1])))]) if int(wq[0]) >= 0 else "—",
					g.UI_BAD if float(wq[1]) > 0.5 else g.UI_TEXT],
				["Écart d'accès (postes à 30 min, voiture − sans voiture)", g._fmt(int(round(float(mob.gap_city))))]]))
		var lg = g._logistics
		if lg:   # I-06-04 (05_05 §C.7) : livraisons reliées aux stocks des commerces
			_left.add_child(_table("Livraisons des commerces", [
				["Commandes du jour (importées)", "%d (%d)" % [int(lg.ordered_day), int(lg.imported_day)]],
				["Livrées à l'heure", ("%d / %d (%d %%)" % [int(lg.on_time_day), int(lg.delivered_day), int(round(100.0 * lg.on_time_share()))]) if int(lg.delivered_day) > 0 else "—",
					g.UI_BAD if lg.on_time_share() < 0.8 else g.UI_TEXT],
				["Échecs (route coupée)", str(int(lg.failed_day)), g.UI_BAD if int(lg.failed_day) > 0 else g.UI_TEXT],
				["Commerces en rupture", str(int(lg.ruptures)), g.UI_BAD if int(lg.ruptures) > 0 else g.UI_TEXT],
				["Commandes en cours", str(lg.orders.size())]]))
	if sim and sim.trip_mode:
		_left.add_child(_table("Voitures affichées (un échantillon des trajets en voiture)", [["Sur les routes", str(int(sim.on_road))],
			["Arrivées et garées", g._fmt(int(sim.arrived))], ["En recherche de place", str(int(sim.searching))],
			["Arrêtées à un carrefour", "%d %%" % int(float(sim.stat_junction_wait) * 100.0)],
			["Durée moyenne d'un trajet", ("%d s" % int(sim.avg_trip_s)) if sim.avg_trip_s > 0.0 else "—"], ["Trajets en attente de départ", g._fmt(int(sim.queued_trips()))]]))
		var fl = g._fleet
		_left.add_child(_two(_table("Voies et priorités", [["Dépassements (avenues, autoroutes)", g._fmt(int(sim.lane_changes))],
				["Voitures arrêtées pour les secours", g._fmt(int(sim.yields))],
				["Rues à sens unique", "%d cases" % _count_grid(g._oneway)],
				["Ronds-points", str(_count_grid(g._rbt))]]),
			_table("Véhicules de secours", [["En intervention", str(fl.emergencies_now()) if fl else "—"],
				["Départs des pompiers", g._fmt(int(fl.emerg_runs[fl.K_FIRE])) if fl else "—"],
				["Départs des ambulances", g._fmt(int(fl.emerg_runs[fl.K_AMB])) if fl else "—"],
				["Patrouilles de police", g._fmt(int(fl.emerg_runs[fl.K_POLICE])) if fl else "—"]])))
	_left.add_child(_actions([["Vue « Transports »", _view.bind(9)], ["Tracer une ligne de bus", _tool.bind(g.Tool.BUSLINE, -1)],
		["Construire une avenue", _tool.bind(g.Tool.ROAD, g.R_AVENUE)], ["Dépôt de bus", _tool.bind(g.Tool.SERVICE, g.S_BUS)],
		["Parking public", _tool.bind(g.Tool.SERVICE, g.S_PARKING)]]))


## Lignes de bus (phase 3b) : voyageurs qui attendent, à bord, montées de la veille.
func _bus_table(fl) -> PanelContainer:
	var rows := []
	for li in fl.lines.size():
		var st: int = fl.lines[li].stops.size()
		var ok: bool = li < fl._routes_ok.size() and fl._routes_ok[li]
		var up: float = float(fl.boarded_last[li]) if li < fl.boarded_last.size() else 0.0
		var f := float(fl.lines[li].get("fare", fl.FARE_DEFAULT))
		var ph: float = float(fl.ontime_last[li]) if li < fl.ontime_last.size() else -1.0
		rows.append(["Ligne %d (%d arrêts)" % [li + 1, st],
			("%d / %d bus · %s · %s à bord · %s attendent · %s montées hier · à l'heure %s" % [fl.buses_of(li), int(fl.lines[li].get("buses", 0)), "gratuite" if f <= 0.0 else "%s €" % String.num(f, 2),
				game._fmt(int(fl.on_board(li))), game._fmt(int(fl.waiting(li))), game._fmt(int(up)), "—" if ph < 0.0 else "%d %%" % int(ph * 100.0)]) if ok else "hors service (arrêts non reliés ou pas de dépôt)"])
	rows.append(["Ont renoncé hier (plus d'une heure d'attente)", game._fmt(int(fl.gave_up_last))])
	rows.append(["Recettes d'hier (tarifs et abonnements)", "%s €" % game._fmt(int(fl.fares_last))])
	return _table("Lignes de bus", rows)


func _count_grid(arr) -> int:
	var n := 0
	for v in arr:
		n += int(int(v) != 0)
	return n


## Trajets de la veille par motif, avec la part de chaque mode (phase 3a).
func _trips_table(cit) -> PanelContainer:
	var rows := []
	var tot := 0.0
	for p in cit.trips_last.size():
		var m: Array = cit.trips_last[p]
		var n := 0.0
		for v in m:
			n += float(v)
		tot += n
		var share := "—"
		if n > 0.0:
			var pc := func(k: int) -> int: return int(float(m[k]) * 100.0 / n) if k < m.size() else 0
			share = "%s  (pied %d %%, voiture %d %%, bus %d %%, 2 roues %d %%, taxi %d %%)" % [game._fmt(int(n)), pc.call(0), pc.call(1), pc.call(2), pc.call(3), pc.call(4)]
		rows.append([cit.PURPOSE_NAMES[p], share])
	rows.append(["Total", game._fmt(int(tot))])
	return _table("Trajets d'hier par motif", rows)


## Stationnement de la veille : arrivées en voiture, parkings publics, sans place.
func _parking_table(cit) -> PanelContainer:
	var g = game
	var pk: Array = cit.park_last
	var arr: float = float(pk[0])
	var fail := float(pk[2]) / arr if arr > 0.0 else 0.0
	var lots: int = cit._lot_ids.size()
	var used := 0.0
	for id in cit._lot_ids:
		used += cit.park_used(id)
	return _table("Stationnement", [["Arrivées en voiture", g._fmt(int(arr))],
		["Garées dans un parking public", g._fmt(int(pk[1]))],
		["Sans place (cherchent ailleurs)", "%d %%" % int(fail * 100.0), g.UI_BAD if fail > 0.2 else g.UI_TEXT],
		["Parkings publics", str(lots)],
		["Places occupées en ce moment", "%s / %s" % [g._fmt(int(used)), g._fmt(lots * int(cit.PARK_LOT_CAP))] if lots > 0 else "—"]])


func _page_life() -> void:
	var g = game
	_left.add_child(_two(_table("Couverture des services (logements)", [["Santé", "%d %%" % int(_res_cov(0) * 100.0)], ["École", "%d %%" % int(_res_cov(1) * 100.0)],
			["Police", "%d %%" % int(_res_cov(2) * 100.0)], ["Pompiers", "%d %%" % int(_res_cov(3) * 100.0)],
			["Parcs et places", "%d %%" % int(_res_cov(4) * 100.0)], ["Bus", "%d %%" % int(_res_cov(5) * 100.0)]]),
		_table("Qualité de vie", [["Santé", "%d %%" % int((1.0 - g._sick_avg) * 100.0)], ["Délinquance", "%d %%" % int(g._crime_avg * 100.0)],
			["Diplômés", g._fmt(int(g._educated))], ["Humeur (décisions)", "%+d pts" % int(round(g._mood * 100.0))]])))
	# I-05-02 (05_04 §M) : institutions publiques, effectifs, files et listes d'attente.
	var gi = g._institutions
	if gi and g._economy:
		var nd := 0
		var hd := 0
		var sous := 0
		var attente := 0.0
		var nclin := 0
		for f in g._economy.firms.values():
			if not bool(f.get("pub", false)):
				continue
			var n_i := int(f.need[0]) + int(f.need[1]) + int(f.need[2])
			var h_i := mini(int(f.held[0]), int(f.need[0])) + mini(int(f.held[1]), int(f.need[1])) + mini(int(f.held[2]), int(f.need[2]))
			nd += n_i
			hd += h_i
			sous += int(h_i < n_i)
			if int(f.kind) == g.S_HEALTH:
				attente += float(f.wait)
				nclin += 1
		_left.add_child(_table("Services publics (personnel)", [["Agents en poste", "%s / %s" % [g._fmt(hd), g._fmt(nd)]],
			["Institutions en sous-effectif", str(sous)], ["Élèves en liste d'attente", g._fmt(gi.waiting_total())],
			["Attente moyenne en clinique", "%.1f jours" % (attente / nclin) if nclin > 0 else "—"],
			["Santé moyenne des habitants", "%d %%" % int(gi.sante_avg * 100.0)],
			["Besoins de soins sans clinique accessible (jour)", g._fmt(gi.no_access_day)],
			["Malaises dus à l'attente ou au manque d'accès", g._fmt(gi.total_malaises)],
			["Pannes de réseau en cours", str(gi.outages.size()), g.UI_BAD if not gi.outages.is_empty() else g.UI_TEXT],
			["Réglage des pannes", ["Désactivées", "Réduites", "Normales"][gi.outage_level()]]]))
	# Phases 4 et 5 : délinquance par quartier, secours, déchets et eaux usées.
	var worst := -1
	for q in g._q_crime.size():
		if worst < 0 or g._q_crime[q] > g._q_crime[worst]:
			worst = q
	var dp = g._dispatch
	var lt: Dictionary = dp.last if dp else {}
	_left.add_child(_two(_table("Délinquance par quartier", [
			["Quartier le plus touché", ("%s (%d %%)" % [g._quarter_name(worst), int(g._q_crime[worst] * 100.0)]) if worst >= 0 else "—"],
			["Quartiers au-delà de 35 %", str(_count_over(g._q_crime, 0.35))],
			["Rues éclairées la nuit", "%d %%" % int(g._lit_share * 100.0), g.UI_BAD if g._lit_share < 0.8 else g.UI_TEXT],
			["Éclairage public (budget)", "%d %% · %s €/mois" % [int(g._budget[g.B_LIGHT]), g._fmt(int(g._flow_light))]],
			["Cambriolages hier", str(int(lt.n[3]) if dp else 0)],
			["Auteurs interpellés hier", str(int(lt.theft_caught) if dp else 0)]]),
		_rescue_table(dp)))
	if dp:
		_left.add_child(_two(_results_table(dp), _vehicles_table(dp)))
	var grace: int = g.net_grace_left()
	var no_w := 0
	var no_s := 0
	for b in g._bld.values():
		if int(b.kind) < g.S_POWER and float(b.get("build", 0.0)) <= 0.0:
			no_w += int(not bool(b.get("waste", true)))
			no_s += int(not bool(b.get("sewer", true)))
	_left.add_child(_two(_table("Déchets", [["Capacité utilisée", "%s / %s unités" % [g._fmt(int(g._waste_use)), g._fmt(int(g._waste_cap))]],
			["Bâtiments sans collecte", g._fmt(no_w), g.UI_BAD if no_w > 0 and grace == 0 else g.UI_TEXT],
			["Tournées des bennes", g._fmt(int(g._fleet.collections)) if g._fleet else "—"],
			["Pénalités", ("dans %d jours" % grace) if grace > 0 else "en vigueur"]]),
		_table("Eaux usées", [["Capacité utilisée", "%s / %s unités" % [g._fmt(int(g._sewage_use)), g._fmt(int(g._sewage_cap))]],
			["Bâtiments non raccordés", g._fmt(no_s), g.UI_BAD if no_s > 0 and grace == 0 else g.UI_TEXT],
			["Effet du manque", "moral −15 %, maladie, nuisance"],
			["Pénalités", ("dans %d jours" % grace) if grace > 0 else "en vigueur"]])))
	_left.add_child(game._text(19, "Délais en secondes de jeu : les véhicules roulent à vitesse réelle alors qu'une journée dure 2 minutes. Incendie : sauvé si les pompiers arrivent en 40 s, endommagé ensuite, perdu après 80 s. Malaise : soigné sur place en 25 s, hospitalisé jusqu'à 60 s, état grave au-delà. Cambriolage : auteurs interpellés si la police arrive en 30 s.", game.UI_MUTED, 1300.0))
	_left.add_child(_actions([["Vue « Criminalité »", _view.bind(7)], ["Vue « Éclairage »", _view.bind(11)], ["Vue « Déchets »", _view.bind(12)],
		["Vue « Eaux usées »", _view.bind(13)], ["Décharge", _tool.bind(g.Tool.SERVICE, g.S_DUMP)], ["Station d'épuration", _tool.bind(g.Tool.SERVICE, g.S_SEWAGE)]]))
	_left.add_child(_actions([["Vue « Services »", _view.bind(3)], ["Vue « Pollution »", _view.bind(4)],
		["Vue « Éducation »", _view.bind(8)], ["Construire un service", _tool.bind(g.Tool.SERVICE, -1)]]))


func _count_over(arr: PackedFloat32Array, th: float) -> int:
	var n := 0
	for v in arr:
		n += int(v > th)
	return n


## Secours de la veille : incidents et délai moyen d'arrivée, par type (phase 4).
func _rescue_table(dp) -> PanelContainer:
	var rows := []
	if dp == null:
		return _table("Secours hier", [["—", "—"]])
	for t in 4:
		var d: float = dp.avg_delay(t, dp.last)
		rows.append([dp.TYPE_NAMES[t], "%d · délai moyen %s · en cours %d" % [int(dp.last.n[t]), ("%d s" % int(d)) if d >= 0.0 else "—", dp.open_count(t)]])
	rows.append(["Incidents qui ont attendu un véhicule", str(int(dp.last.waited)), g_bad(int(dp.last.waited) > 0)])
	return _table("Secours hier", rows)


func g_bad(b: bool) -> Color:
	return game.UI_BAD if b else game.UI_TEXT


func _results_table(dp) -> PanelContainer:
	var t: Dictionary = dp.totals
	return _table("Résultats depuis le début", [["Incendies : sauvés / endommagés / perdus", "%d / %d / %d" % [int(t.fire_saved), int(t.fire_damaged), int(t.fire_lost)]],
		["Malaises et blessés : soignés / hospitalisés / état grave", "%d / %d / %d" % [int(t.med_ok), int(t.med_hosp), int(t.med_grave)]],
		["Accidents dégagés", str(int(t.acc_cleared))],
		["Cambriolages : interpellés / butin emporté", "%d / %d" % [int(t.theft_caught), int(t.theft_loss)]],
		["Patrouilles", str(int(t.patrols))]])


func _vehicles_table(dp) -> PanelContainer:
	var rows := []
	for e in [[dp.K_FIRE, "Camions de pompiers"], [dp.K_AMB, "Ambulances"], [dp.K_POLICE, "Voitures de police"]]:
		var st: Array = dp.fleet_state(int(e[0]))
		rows.append([e[1], ("%d sortis sur %d" % [int(st[1]), int(st[0])]) if int(st[0]) > 0 else "aucune station", g_bad(int(st[0]) == 0)])
	rows.append(["Par station", "2 véhicules, 3 au niveau 2, 5 au niveau 3 (× budget)"])
	return _table("Véhicules de secours", rows)


func _page_budget() -> void:
	var g = game
	_left.add_child(_table("Bilan mensuel", [["Recettes fiscales", "+%s €" % g._fmt(int(g._flow_income)), g.UI_GOOD],
		["  dont impôt foncier", "+%s €" % g._fmt(int(g._flow_fonc))],
		["Entretien (services, routes, éclairage)", "−%s €" % g._fmt(int(g._flow_upkeep)), g.UI_BAD],
		["  dont éclairage public", "−%s €" % g._fmt(int(g._flow_light))],
		["  dont salaires publics (institutions)", "−%s €" % g._fmt(int(g._flow_pubwage))],
		["Commerce extérieur", "%s €" % g._fmt(int(g._trade_net))], ["Dotation de l'État", "+%s €" % g._fmt(int(g._subsidy))],
		["Contrats (décisions)", "%s €" % g._fmt(int(g._flow_deals))], ["Emprunts", "−%s €" % g._fmt(int(g._flow_loans))],
		["Solde", "%s%s €" % ["+" if g._last_net >= 0.0 else "", g._fmt(int(g._last_net))], g.UI_GOOD if g._last_net >= 0.0 else g.UI_BAD]]))
	_left.add_child(_sections_table(g))
	var taxes := _card(24)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 10)
	taxes.add_child(tv)
	tv.add_child(_h2("Impôts", "· taux voté, appliqué au mois suivant (0 à 20)"))
	for z in range(1, 6):
		var vt := int(g._tax_vote[z])
		tv.add_child(_stepper(["", "Logements", "Commerces", "Bureaux", "Industrie", "Agriculture"][z],
			("%d %%" % vt) + ("" if vt == int(g._tax[z]) else " (%d %% ce mois)" % int(g._tax[z])), _tax.bind(z, -1), _tax.bind(z, 1)))
	tv.add_child(_stepper("Impôt foncier", ("%d %%" % g._tax_fonc_vote) + ("" if g._tax_fonc_vote == g._tax_fonc else " (%d %% ce mois)" % g._tax_fonc), _tax.bind(0, -1), _tax.bind(0, 1)))
	var budgets := _card(24)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 10)
	budgets.add_child(bv)
	bv.add_child(_h2("Budget des services", "· moins de budget = moins de portée"))
	for k in g.BUDGET_KEYS:
		var bname: String = "Éclairage public" if k == g.B_LIGHT else ("Aide d'urgence" if k == g.B_AID else str(g.SVC[k].name))
		bv.add_child(_stepper(bname, "%d %%" % int(g._budget[k]), _bud.bind(k, -10), _bud.bind(k, 10)))
	_left.add_child(_two(taxes, budgets))
	var loans := "Emprunts : %d / %d (%s € chacun, 24 mois)" % [g._loans.size(), g.LOAN_MAX, g._fmt(g.LOAN_AMOUNT)]
	var deals := []
	if g._policies:   # I-08-02 : contrats = politiques « contrat »
		for c in g._policies.contracts():
			deals.append("%s : %s €/mois, %d mois" % [str(c.libelle) if str(c.libelle) != "" else "Contrat", g._fmt(int(c.montant)), int(c.mois_restants)])
	_left.add_child(game._text(20, loans + ("\nContrats en cours : " + " · ".join(deals) if not deals.is_empty() else ""), Color(0.77, 0.8, 0.86), 1300.0))
	_left.add_child(_actions([["Emprunter %s €" % g._fmt(g.LOAN_AMOUNT), _loan]]))
	if g._policies:
		_policies_block(g)
	if g.get("_gov"):
		_gov_block(g)
	if g.get("_politics"):
		_politics_block(g)


## I-08-02 (05_08 §M) : politiques municipales : catalogue (lancement sur la ville ou sur le
## quartier ciblé), politiques en instruction ou en cours, résultats mesurés (estimations).
func _policies_block(g) -> void:
	var P = g._policies
	@warning_ignore("integer_division")
	var qn: int = (g.N / g.Q_SIZE) * (g.N / g.Q_SIZE)
	_pol_q = clampi(_pol_q, 0, qn - 1)
	_left.add_child(_h2("Politiques municipales", "· dossier instruit par l'administration, coût de départ par tranches, résultat mesuré"))
	_left.add_child(_stepper("Quartier ciblé", g._quarter_name(_pol_q), _pol_q_step.bind(-1), _pol_q_step.bind(1)))
	var acts := []
	for k in P.CATALOG.keys():
		var m: Dictionary = P.CATALOG[k]
		acts.append(["%s (%s € + %s €/mois, %d mois%s)" % [m.nom, g._fmt(int(m.cout)), g._fmt(int(m.mois)), int(m.duree), "" if str(m.cible) == "ville" else ", quartier"], _pol_start.bind(k)])
	_left.add_child(_actions(acts))
	var rows := []
	for p in P.list.values():
		if str(p.m) == "contrat":
			continue
		var m: Dictionary = P.CATALOG[str(p.m)]
		var lieu: String = "ville" if int(p.q) < 0 else g._quarter_name(int(p.q))
		var etat := "dossier en instruction depuis %d jours" % [g._last_day - int(p.depot)] if str(p.etat) == "instruction" else (
			"en cours jusqu'au jour %d, %s € payés" % [int(p.fin), g._fmt(int(p.paye))] if str(p.etat) == "active" else ("suspendue (tutelle)" if g._gov and g._gov.tutelle else "suspendue (fonds insuffisants)"))
		rows.append(["%s · %s" % [m.nom, lieu], etat, g.UI_BAD if str(p.etat) == "suspendue" else g.UI_TEXT])
	if rows.is_empty():
		rows.append(["Aucune politique en cours", ""])
	_left.add_child(_table("Politiques en cours", rows))
	var res := []
	for r in P.results:
		res.append(["%s · %s" % [r.nom, "ville" if int(r.q) < 0 else g._quarter_name(int(r.q))],
			"%s : %.3f → %.3f (tendance %.3f) — estimation" % [P.IND_NAMES[str(P.CATALOG[str(r.modele)].ind)], float(r.v0), float(r.v1), float(r.projection)],
			g.UI_GOOD if bool(r.favorable) else g.UI_BAD])
	if not res.is_empty():
		_left.add_child(_table("Résultats mesurés", res))


func _pol_q_step(d: int) -> void:
	_pol_q += d
	_refresh()


func _pol_start(model: String) -> void:
	var id: int = game._policies.propose(model, _pol_q)
	var gv = game._gov
	var txt := "Politique déjà en cours sur cette cible"
	if id > 0:
		txt = "Politique proposée : dossier au service %s" % gv.SERVICE_NAMES[gv.service_for(model)] if gv else "Politique proposée"
	game._show_toast(txt)
	_refresh()


## I-08-03 (05_08 §C.4, C.5, C.7, C.8, C.9) : administration, opinion, participation, crise, tutelle.
func _gov_block(g) -> void:
	var G = g._gov
	_left.add_child(_h2("Gouvernance", "· administration, opinion, participation, crises"))
	if G.tutelle:
		_left.add_child(game._text(21, "VILLE SOUS TUTELLE depuis le jour %d : impôts relevés et bloqués, investissements de plus de %s € gelés, politiques suspendues sauf les aides, emprunts refusés. %d mois positifs sur 3 pour la levée ; %d mois sans redressement sur 12." % [G.tutelle_start, g._fmt(g._ledger.TRANCHE_MIN), G.tutelle_pos, G.tutelle_neg], g.UI_BAD, 1300.0))
	var rows := []
	for s in G.SERVICES:
		var d: float = G.estimated_delay(s)
		rows.append([G.SERVICE_NAMES[s], "%d agents · %d dossiers en attente · délai %s" % [G.agents(s), (G.queues[s] as Array).size(), "bloqué (aucun agent)" if d == INF else "%d jours" % int(ceil(d))],
			g.UI_BAD if d == INF or d > 20.0 else g.UI_TEXT])
	_left.add_child(_table("Administration (%d agents, %s €/mois)" % [G.agents_total(), g._fmt(int(G.agents_total() * G.AGENT_COST))], rows))
	_left.add_child(_stepper("Budget de l'administration", "%d %%" % G.admin_budget, _adm.bind(-10), _adm.bind(10)))
	var op := []
	op.append(["Approbation générale", "%d %%" % int(G.general * 100.0), g.UI_GOOD if G.general >= 0.5 else g.UI_BAD])
	for gname in G.GROUPS:
		var a: float = float(G.by_group.get(gname, 0.5))
		op.append([G.GROUP_NAMES[gname], "%d %%" % int(a * 100.0), g.UI_GOOD if a >= 0.5 else (g.UI_BAD if a < 0.35 else g.UI_TEXT)])
	op.append(["Quartier ciblé (%s)" % g._quarter_name(_pol_q), "%d %%" % int(G.approval_q(_pol_q) * 100.0)])
	_left.add_child(_table("Opinion (estimation)", op))
	var acts := [["Consulter le quartier ciblé sur une rénovation (%s €)" % g._fmt(int(G.CONSULT_COST)), _consult.bind("renovation")],
		["Consulter le quartier ciblé sur une zone à faibles émissions (%s €)" % g._fmt(int(G.CONSULT_COST)), _consult.bind("zfe")]]
	if G.crisis.is_empty():
		for k in G.declarable():
			acts.append(["Déclarer l'état de crise : %s" % G.CRISIS_TYPES[k], _crisis.bind(k)])
	_left.add_child(_actions(acts))
	var part := []
	if not G.crisis.is_empty():
		part.append(["État de crise", "%s depuis le jour %d (budgets jusqu'à 200 %%)" % [G.CRISIS_TYPES[str(G.crisis.type)], int(G.crisis.debut)], g.UI_BAD])
	for c in G.consultations.slice(maxi(0, G.consultations.size() - 4)):
		part.append(["Consultation · %s · %s" % [g._policies.CATALOG[str(c.model)].nom, g._quarter_name(int(c.q))],
			"en cours jusqu'au jour %d" % int(c.fin) if str(c.etat) == "en_cours" else "avis %s (participation %d %%) · %s" % [str(c.avis), int(float(c.participation) * 100.0), str(c.etat).replace("_", " ")]])
	for p in G.petitions.slice(maxi(0, G.petitions.size() - 4)):
		var cn := str(p.cause)   # I-09-02 : indice de cause (social.gd) → nom lisible
		if cn.is_valid_int() and g._social and int(cn) >= 0 and int(cn) < g._social.CAUSE_NAMES.size():
			cn = str(g._social.CAUSE_NAMES[int(cn)])
		part.append(["Pétition · %s · %s" % [g._quarter_name(int(p.q)), cn], str(p.etat)])
	if G.protests_total > 0:
		part.append(["Manifestations depuis le chargement", str(G.protests_total)])
	if not part.is_empty():
		_left.add_child(_table("Participation et crises", part))


func _adm(d: int) -> void:
	game._gov.admin_budget = clampi(int(game._gov.admin_budget) + d, 50, 150)
	_refresh()


func _consult(model: String) -> void:
	var id: int = game._gov.consult(model, _pol_q)
	game._show_toast("Consultation lancée : avis dans %d jours" % game._gov.CONSULT_DAYS if id > 0 else "Fonds insuffisants pour la consultation")
	_refresh()


func _crisis(kind: String) -> void:
	if game._gov.declare(kind):
		game._show_toast("État de crise déclaré : budgets des services jusqu'à 200 %")
	_refresh()


func _stepper(label: String, value: String, minus: Callable, plus: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var l: Label = game._text(20, label, Color(0.7, 0.74, 0.8))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var m: Button = game._make_button("−", 66.0, false)
	m.custom_minimum_size.y = 54
	m.pressed.connect(minus)
	h.add_child(m)
	var v: Label = game._text(21, value)
	v.custom_minimum_size = Vector2(90, 0)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(v)
	var p: Button = game._make_button("+", 66.0, false)
	p.custom_minimum_size.y = 54
	p.pressed.connect(plus)
	h.add_child(p)
	return h


## I-08-01 (05_08 §M) : budget par section (dernier mois clos et mois en cours), épargne brute,
## engagements d'investissement (reste à payer, chantiers suspendus).
func _sections_table(g) -> PanelContainer:
	var L = g._ledger
	var last: Dictionary = {}
	var rep: Array = L.report(1)
	if not rep.is_empty():
		last = rep[0].ecritures
	var s1: Dictionary = L.by_section(last)
	var s0: Dictionary = L.by_section(L.month)
	var rows := []
	for k in ["recettes", "fonctionnement", "investissement", "dette"]:
		rows.append([L.SECTION_NAMES[k], "%s € (en cours : %s €)" % [g._fmt(int(s1[k])), g._fmt(int(s0[k]))]])
	var eb: float = L.epargne_brute(last)
	rows.append(["Épargne brute (recettes − fonctionnement)", "%s €" % g._fmt(int(eb)), g.UI_GOOD if eb >= 0.0 else g.UI_BAD])
	var n_susp := 0
	for bid in L.engagements.keys():
		if g._bld.has(bid) and bool(g._bld[bid].get("susp", false)):
			n_susp += 1
	rows.append(["Engagements d'investissement (reste à payer)", "%s € sur %d chantier%s" % [g._fmt(int(L.engaged_left())), L.engagements.size(), "s" if L.engagements.size() > 1 else ""]])
	if n_susp > 0:
		rows.append(["Chantiers suspendus (tranche impossible)", str(n_susp), g.UI_BAD])
	return _table("Budget par section (mois clos)", rows)


func _tax(z: int, d: int) -> void:
	game._change_tax(z, d)
	_refresh()


func _bud(k: int, d: int) -> void:
	game._change_budget(k, d)
	_refresh()


func _loan() -> void:
	var g = game
	g._ui.confirm("Emprunter %s € ?" % g._fmt(g.LOAN_AMOUNT),
		"Remboursement : %d mensualités de %s € (total %s €). Emprunts en cours : %d / %d." % [g.LOAN_MONTHS, g._fmt(g.LOAN_PAYMENT), g._fmt(g.LOAN_MONTHS * g.LOAN_PAYMENT), g._loans.size(), g.LOAN_MAX],
		"Emprunter", _do_loan, false)


func _do_loan() -> void:
	game._take_loan()
	_refresh()


func _set_alert_flt(f: int) -> void:
	_alert_flt = f
	_refresh()


func _toggle_alert_all() -> void:
	_alert_all = not _alert_all
	_refresh()


# --- Bâtiments : recherche instantanée, filtres, tri, accès direct ------------------------

func _page_buildings() -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	var t := _h2("Bâtiments", "· cliquez sur une ligne pour la voir sur la carte")
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	_bcount = game._text(19, "", game.UI_MUTED)
	head.add_child(_bcount)
	_left.add_child(head)
	# Recherche
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 12)
	var q := LineEdit.new()
	q.placeholder_text = "Rechercher : type, quartier, service (ex. « école », « Bellevue »)"
	q.text = _bq
	q.clear_button_enabled = true
	q.right_icon = game._fx.icon("search", 28, game.UI_MUTED)
	q.custom_minimum_size = Vector2(0, 66)
	q.add_theme_font_size_override("font_size", 21)
	q.add_theme_stylebox_override("normal", game._sbox(game.UI_CARD2, 14, game.UI_LINE, 14))
	q.add_theme_stylebox_override("focus", game._sbox(game.UI_CARD2, 14, game.UI_ACCENT, 14))
	q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q.text_changed.connect(_on_bq)
	srow.add_child(q)
	for si in B_SORTS.size():
		var sb: Button = game._make_button(B_SORTS[si], 0.0, false)
		sb.custom_minimum_size = Vector2(0, 66)
		sb.add_theme_font_size_override("font_size", 18)
		sb.toggle_mode = true
		sb.button_pressed = si == _bsort
		if si == _bsort:
			game._accent_button(sb)
		sb.pressed.connect(_set_bsort.bind(si))
		srow.add_child(sb)
	_left.add_child(srow)
	# Filtres
	var frow := HFlowContainer.new()
	frow.add_theme_constant_override("h_separation", 10)
	frow.add_theme_constant_override("v_separation", 10)
	for fi in B_FILTERS.size():
		var fb: Button = game._make_button(B_FILTERS[fi], 0.0, false)
		fb.custom_minimum_size = Vector2(0, 56)
		fb.add_theme_font_size_override("font_size", 18)
		if fi == _bflt:
			game._accent_button(fb)
		fb.pressed.connect(_set_bflt.bind(fi))
		frow.add_child(fb)
	_left.add_child(frow)
	# Liste
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 620)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_left.add_child(sc)
	_blist = VBoxContainer.new()
	_blist.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_blist.add_theme_constant_override("separation", 6)
	sc.add_child(_blist)
	_fill_buildings()


func _on_bq(t: String) -> void:
	_bq = t
	_fill_buildings()


func _set_bflt(i: int) -> void:
	_bflt = i
	_refresh()


func _set_bsort(i: int) -> void:
	_bsort = i
	_refresh()


func _b_district(b: Dictionary) -> String:
	if game._missions:
		return game._missions.district_name(int(b.x) / 8, int(b.z) / 8)
	return "%d, %d" % [b.x, b.z]


func _b_label(b: Dictionary) -> String:
	var k := int(b.kind)
	if k >= game.S_POWER:
		return game._svc_name(b)
	return "%s · %s" % [ZONE_LABEL[k], game.DENS_NAMES[clampi(int(b.get("dens", 1)), 0, 2)]]


## Problèmes réels du bâtiment (texte court), vide si tout va bien.
func _b_issues(b: Dictionary) -> Array:
	var out: Array = []
	var k := int(b.kind)
	if k < game.S_POWER:
		if game.is_abandoned(b):
			out.append(game.OCC_NAMES[int(b.get("occ", 0))])   # abandonné ou condamné
		if not b.power and k != game.Z_AGRI:
			out.append("sans électricité")
		if not b.water:
			out.append("sans eau")
		if float(b.sat) < 0.3:
			out.append("moral bas")
	elif float(b.get("load", 0.0)) > 1.0:
		out.append("saturé %d %%" % int(float(b.load) * 100.0))
	if int(b.get("fire", 0)) > 0:
		out.append("incendie")
	return out


func _b_match(b: Dictionary, issues: Array) -> bool:
	var k := int(b.kind)
	var works := float(b.get("build", 0.0)) > 0.0
	match _bflt:
		1: if issues.is_empty(): return false
		2: if k >= game.S_POWER or b.power or k == game.Z_AGRI or works: return false
		3: if k >= game.S_POWER or b.water or works: return false
		4: if k >= game.S_POWER or not game.is_abandoned(b): return false
		5: if k < game.S_POWER or float(b.get("load", 0.0)) <= 1.0: return false
		6: if not works: return false
	if _bq.strip_edges() != "":
		var hay := ("%s %s %s" % [_b_label(b), _b_district(b), " ".join(issues)]).to_lower()
		for w in _bq.to_lower().split(" ", false):
			if not hay.contains(w):
				return false
	return true


func _fill_buildings() -> void:
	if _blist == null or not is_instance_valid(_blist):
		return
	_clear(_blist)
	var rows: Array = []
	for id in game._bld:
		var b: Dictionary = game._bld[id]
		var issues := _b_issues(b)
		if _b_match(b, issues):
			rows.append([id, b, issues])
	match _bsort:
		0: rows.sort_custom(func(a, c): return float(a[1].sat) < float(c[1].sat))
		1: rows.sort_custom(func(a, c): return int(a[1].w) * int(a[1].d) > int(c[1].w) * int(c[1].d))
		2: rows.sort_custom(func(a, c): return int(a[1].floors) > int(c[1].floors))
		3: rows.sort_custom(func(a, c): return _b_district(a[1]) < _b_district(c[1]))
	_bcount.text = "%d résultat(s)%s" % [rows.size(), " · 60 premiers affichés" if rows.size() > 60 else ""]
	if rows.is_empty():
		var empty := VBoxContainer.new()
		empty.add_theme_constant_override("separation", 12)
		if game._bld.is_empty():
			empty.add_child(game._text(22, "Aucun bâtiment pour l'instant : tracez une route puis une zone, les constructions arrivent seules.", game.UI_MUTED, 1100.0))
			var go: Button = game._make_button("Tracer une route", 0.0, false)
			game._accent_button(go)
			go.custom_minimum_size = Vector2(320, 66)
			go.pressed.connect(_tool.bind(game.Tool.ROAD, -1))
			empty.add_child(go)
		else:
			empty.add_child(game._text(22, "Aucun bâtiment ne correspond. Effacez la recherche ou choisissez le filtre « Tous ».", game.UI_MUTED, 1100.0))
			var reset_b: Button = game._make_button("Réinitialiser les filtres", 0.0, false)
			reset_b.custom_minimum_size = Vector2(360, 66)
			reset_b.pressed.connect(_reset_bfilters)
			empty.add_child(reset_b)
		_blist.add_child(empty)
		return
	for r in rows.slice(0, 60):
		_blist.add_child(_b_row(int(r[0]), r[1], r[2]))


func _reset_bfilters() -> void:
	_bq = ""
	_bflt = 0
	_refresh()


func _b_row(id: int, b: Dictionary, issues: Array) -> Button:
	var row := Button.new()
	row.custom_minimum_size = Vector2(0, 72)
	row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_theme_stylebox_override("normal", game._sbox(game.UI_CARD2, 12, Color(0, 0, 0, 0), 12))
	row.add_theme_stylebox_override("hover", game._sbox(game.UI_BTN, 12, game.UI_LINE, 12))
	row.add_theme_stylebox_override("pressed", game._sbox(game.UI_BTN, 12, game.UI_ACCENT, 12))
	row.pressed.connect(_open_building.bind(id))
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 18
	h.offset_right = -18
	h.add_theme_constant_override("separation", 18)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(h)
	var works := float(b.get("build", 0.0)) > 0.0
	var col: Color = game.UI_BAD if not issues.is_empty() else (game.UI_WARN if works else game.UI_GOOD)
	var dot: Label = game._text(22, "●", col)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(dot)
	var name_l: Label = game._text(21, _b_label(b))
	name_l.custom_minimum_size.x = 430
	name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(name_l)
	var dist: Label = game._text(19, _b_district(b), game.UI_MUTED)
	dist.custom_minimum_size.x = 300
	dist.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(dist)
	var info := "%d étage(s)" % int(b.floors)
	if int(b.kind) < game.S_POWER:
		info += " · moral %d %%" % int(float(b.sat) * 100.0)
	if works:
		info += " · chantier %d %%" % int(game._build_progress(b) * 100.0)
	var il: Label = game._text(19, info, game.UI_MUTED)
	il.custom_minimum_size.x = 380
	il.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(il)
	var iss: Label = game._text(19, ", ".join(issues) if not issues.is_empty() else "RAS", col)
	iss.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	iss.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	iss.clip_text = true
	h.add_child(iss)
	return row


func _open_building(id: int) -> void:
	if not game._bld.has(id):
		_fill_buildings()
		return
	var b: Dictionary = game._bld[id]
	close()
	game._look_at_pos(game._cell_pos(b.x + (b.w - 1) * 0.5, b.z + (b.d - 1) * 0.5))
	game._ui.show_info(id)


## I-07-06 : épisode climatique en cours et réglage.
func _episode_text(g) -> String:
	var cl = g._climate
	if cl == null:
		return "—"
	var t := []
	if cl.heatwave:
		t.append("canicule")
	if cl.drought:
		t.append("sécheresse")
	if int(cl.flood_day) == int(cl.day) and int(cl.day) >= 0:
		t.append("inondation")
	return ("%s (réglage « %s »)" % [", ".join(t) if not t.is_empty() else "aucun", cl.EP_LEVELS[cl.level()]])



## I-08-04 (05_08 §C.6, C.6 bis, §M) : vie politique : calendrier, listes et promesses, sondage,
## revendications du quartier ciblé, candidat du joueur, résultats, objectifs et score de mandat.
var _cand_dir := {}
var _cand_prom: Array = []


func _politics_block(g) -> void:
	var Po = g._politics
	var el: Dictionary = Po.lists.get(Po.elected, {})
	var cal := "élections désactivées" if Po.next_election < 0 else ("second tour au jour %d" % Po.round2_day if Po.round2_day >= 0 else
		("campagne en cours, scrutin au jour %d" % Po.next_election if Po.campaign else "prochain scrutin au jour %d (campagne 6 jours avant)" % Po.next_election))
	_left.add_child(_h2("Vie politique", "· majorité : %s · %s" % [str(el.get("liste", "")), cal]))
	var rows := []
	var last_poll: Dictionary = Po.polls[-1] if not Po.polls.is_empty() else {}
	for lid in Po.candidates():
		var l: Dictionary = Po.lists[lid]
		var noms := []
		for k in l.promesses:
			noms.append(Po.PROMISES[str(k)].nom)
		var intent := ""
		if last_poll.has("parts") and last_poll.parts.has(lid):
			intent = " · sondage %d %% (± 3)" % int(float(last_poll.parts[lid]) * 100.0)
		rows.append(["%s%s" % [str(l.liste), " (vous)" if bool(l.joueur) else ""], "crédibilité %d %%%s · %s" % [int(float(l.cred) * 100.0), intent, " ; ".join(noms)],
			g.UI_ACCENT if bool(l.joueur) else g.UI_TEXT])
	_left.add_child(_table("Listes et promesses", rows))
	var dem := []
	for t in Po.top_demands(_pol_q):
		dem.append([str(Po.DEMAND_NAMES.get(str(t[0]), str(t[0]))), "%d %%" % int(float(t[1]) * 100.0)])
	if dem.is_empty():
		dem.append(["Aucune revendication forte", ""])
	_left.add_child(_table("Revendications · %s" % g._quarter_name(_pol_q), dem))
	var acts := []
	for k in Po.PARTIES:
		acts.append(["Se présenter avec %s" % Po.PARTIES[k].nom, _cand_party.bind(k)])
	_left.add_child(_actions(acts))
	# Candidat créé : direction (7 axes, pas de 0,25) et 3 à 5 promesses.
	if _cand_dir.is_empty():
		_cand_dir = (Po.lists[Po.player].dir as Dictionary).duplicate()
		_cand_prom = (Po.lists[Po.player].promesses as Array).duplicate()
	for a in Po.AXES:
		_left.add_child(_stepper("%s (%s ↔ %s)" % [Po.AXIS_NAMES[a], Po.AXIS_POLES[a][0], Po.AXIS_POLES[a][1]], "%+.2f" % float(_cand_dir[a]), _cand_axis.bind(a, -0.25), _cand_axis.bind(a, 0.25)))
	var pacts := []
	for k in Po.PROMISES:
		pacts.append(["%s %s" % ["☑" if _cand_prom.has(k) else "☐", Po.PROMISES[k].nom], _cand_toggle.bind(k)])
	_left.add_child(_actions(pacts))
	_left.add_child(_actions([["Créer mon candidat (%d promesses, %d contraire(s) à la direction)" % [_cand_prom.size(), Po.contrary_count(_cand_dir, _cand_prom)], _cand_create]]))
	var obj := []
	for o in Po.objectives:
		var pr: Array = Po.promise_progress(o)
		obj.append([Po.PROMISES[str(o.cle)].nom, "%s · %s" % [str(o.etat).replace("_", " "), str(pr[2])], g.UI_GOOD if str(o.etat) == "tenue" else (g.UI_BAD if str(o.etat) in ["abandonnee", "compromise", "non_tenue"] else g.UI_TEXT)])
	for h in Po.mandate_history.slice(maxi(0, Po.mandate_history.size() - 3)):
		obj.append(["Mandat %s (jours %d à %d)" % [str(h.liste), int(h.debut), int(h.fin)], "score %d %%" % int(float(h.score) * 100.0)])
	if not obj.is_empty():
		_left.add_child(_table("Objectifs du mandat et historique", obj))
	if not Po.results.is_empty():
		var r: Dictionary = Po.results[-1]
		var res := []
		for lid in r.parts:
			res.append([str(Po.lists[lid].liste) if Po.lists.has(lid) else str(lid), "%d %% · %d siège(s)" % [int(float(r.parts[lid]) * 100.0), int(Po.seats.get(lid, 0))]])
		res.append(["Participation", "%d %%" % int(float(r.participation) * 100.0)])
		_left.add_child(_table("Dernier scrutin (jour %d, tour %d)" % [int(r.day), int(r.tour)], res))


func _cand_party(k: String) -> void:
	game._politics.choose_party(k)
	_cand_dir = {}
	game._show_toast("Votre liste : %s" % game._politics.PARTIES[k].nom)
	_refresh()


func _cand_axis(a: String, d: float) -> void:
	_cand_dir[a] = clampf(float(_cand_dir[a]) + d, -1.0, 1.0)
	_refresh()


func _cand_toggle(k: String) -> void:
	if _cand_prom.has(k):
		_cand_prom.erase(k)
	elif _cand_prom.size() < 5:
		_cand_prom.append(k)
	_refresh()


func _cand_create() -> void:
	var id: String = game._politics.create_candidate("Votre candidat", "Liste de %s" % game._city_name, _cand_dir, _cand_prom)
	game._show_toast("Candidat créé" if id != "" else "Choisissez de 3 à 5 promesses")
	_refresh()
