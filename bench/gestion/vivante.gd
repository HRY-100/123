extends Control
## Carte vivante : l'écran de Gestion, le même pour le camp et pour la ville, aux couleurs de l'âge.
## À gauche les informations, au milieu le plan qu'elles colorent, à droite l'explication de ce qui est
## choisi, en bas une frise que l'on tire pour revoir un autre jour. On va du général au particulier :
## une information, un quartier, puis ce qui s'y trouve ; la flèche ou Échap remonte d'un cran.
## carte_ville.gd et ages/gestion_camp.gd disent ce que chacun montre.

const Kit := preload("res://bench/ui/kit.gd")
const Orbite := preload("res://bench/ui/orbite.gd")
const Briques := preload("res://bench/gestion/briques.gd")
const Courbe := preload("res://bench/gestion/courbe.gd")
const Frise := preload("res://bench/gestion/frise.gd")
const Relief := preload("res://bench/gestion/relief.gd")

const TEMPS_IMAGE := 5000   # µs par image pour tout mettre à jour pendant que le temps passe

var ch                      # releve.gd : les chiffres
var fx                      # ui_fx.gd
var cle := ""               # ligne choisie à gauche
var calque := ""            # information que le plan montre (une ligne sans lieu garde la précédente)
var quartier := -1
var objet := -1             # ce qui est choisi dans le quartier
var vu := -1                # jour revu ; -1 : aujourd'hui
var per := 30               # jours des courbes
var batie := 0.0            # unité pour laquelle l'écran est construit ; 0 : jamais
var plan: Relief
var frise: Frise
var _nom: Label
var _date: Label
var _reserves: Array = []   # boutons de l'en-tête
var _temps := {}            # vitesse → bouton
var _liste: VBoxContainer
var _volet: VBoxContainer
var _defil: ScrollContainer
var _colonnes: Array = []   # [liste, volet]
var _zone: Control
var _pied: Control          # la frise et son titre
var _titre_plan: Label
var _legende: HFlowContainer
var _frise_titre: Label
var _frise_aide: Label
var _frise_retour: Button
var _ce_volet := ""         # ce que le volet montre
var _message: CenterContainer
var _texte: Label
var _file: Array = []       # mises à jour qui attendent une image


func _init(chiffres, effets) -> void:
	ch = chiffres
	fx = effets
	Briques.fx = fx
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(_largeurs)


# --- À fournir ----------------------------------------------------------------------------

## [[titre, [clé, …]], …]
func groupes() -> Array:
	return []


## Ligne d'une information : {nom, ic} et, s'il y en a, val et st (0 à 2).
func ligne(_k: String) -> Dictionary:
	return {}


## Cette information se voit-elle sur le plan ?
func a_un_lieu(_k: String) -> bool:
	return true


func nouveau_plan() -> Relief:
	return null


## Ce que le plan reçoit (regler).
func etat_du_plan() -> Dictionary:
	return {}


## [titre, [[mot, couleur], …]]
func legende() -> Array:
	return ["", []]


## [ce que montre le volet (une suite de mots), ses briques]
func detail() -> Array:
	return ["", []]


## {ic, nom, date}
func entete() -> Dictionary:
	return {}


## [[icône, texte, bulle, action ou Callable()], …]
func reserves() -> Array:
	return []


func peut_chercher() -> bool:
	return false


func chercher() -> void:
	pass


## [[vitesse, nom, aide], …] ; 0 : pause.
func vitesses() -> Array:
	return []


func vitesse() -> float:
	return 0.0


func choisir_vitesse(_v: float) -> void:
	pass


## {titre, v (une valeur par jour), premier (premier jour gardé), actes: [[jour, icône, nom], …]}
func suivi() -> Dictionary:
	return {}


func quitter() -> void:
	pass


# --- Construction (refaite quand la taille de l'interface change) ---------------------------

func batir() -> void:
	Kit.vider(self)
	_file.clear()
	batie = Briques.e
	_ce_volet = ""
	var col := Kit.pile(0)
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(col)
	col.add_child(_entete())
	var r := Kit.rangee(0)
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(r)
	_liste = Kit.pile(Briques.t(4))
	var gauche := _colonne(_liste, 14, SIDE_RIGHT)
	r.add_child(gauche)
	var milieu := Kit.pile(0)
	milieu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(milieu)
	_zone = Control.new()
	_zone.size_flags_vertical = Control.SIZE_EXPAND_FILL
	milieu.add_child(_zone)
	plan = nouveau_plan()
	plan.set_anchors_preset(Control.PRESET_FULL_RECT)
	plan.quartier_touche.connect(voir_quartier)
	plan.objet_touche.connect(func(o): voir_objet(objet_du_plan(o)))
	_zone.add_child(plan)
	_sur_le_plan()
	_pied = _bas()
	milieu.add_child(_pied)
	_volet = Kit.pile(Briques.t(13))
	var droite := _colonne(_volet, 22, SIDE_LEFT)
	_defil = droite.get_child(0)
	r.add_child(droite)
	_colonnes = [gauche, droite]
	_largeurs()
	_message = CenterContainer.new()
	_message.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_message.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var cadre := PanelContainer.new()
	cadre.add_theme_stylebox_override("panel", Kit.cadre(Color(Kit.CARTE, 0.98), Briques.t(22), Color(Kit.LIMBE, 0.4), Briques.t(14)))
	_message.add_child(cadre)
	_texte = Briques.etiquette(15, "")
	_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cadre.add_child(_texte)
	for p: Control in [_message, cadre]:
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_message.visible = false
	add_child(_message)


## Objet du plan (rang) → ce que voir_objet attend.
func objet_du_plan(o: int) -> int:
	return o


static func _bord(fond: Color, cote: int, marge: int) -> StyleBoxFlat:
	var st := Kit.cadre(fond, 0, Kit.RIEN, marge)
	st.border_color = Color(Kit.LIMBE, 0.18)
	st.set_border_width(cote, 1)
	return st


func _colonne(contenu: VBoxContainer, marge: float, bord: int) -> PanelContainer:
	var p := PanelContainer.new()
	var st := _bord(Kit.CARTE if bord == SIDE_LEFT else Kit.FOND, bord, Briques.t(marge))
	st.content_margin_top = 0.0
	st.content_margin_bottom = 0.0
	st.content_margin_right = Briques.t(8)
	p.add_theme_stylebox_override("panel", st)
	var d := ScrollContainer.new()
	d.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	d.follow_focus = true
	p.add_child(d)
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_top", Briques.t(12 if bord == SIDE_RIGHT else 20))
	m.add_theme_constant_override("margin_bottom", Briques.t(16))
	m.add_theme_constant_override("margin_right", Briques.t(marge - 8.0))
	m.mouse_filter = Control.MOUSE_FILTER_PASS
	d.add_child(m)
	contenu.mouse_filter = Control.MOUSE_FILTER_PASS
	m.add_child(contenu)
	return p


func _largeurs() -> void:
	if _colonnes.is_empty() or not is_instance_valid(_colonnes[0]):
		return
	var large := size.x / Briques.e >= 1360.0
	_colonnes[0].custom_minimum_size.x = Briques.t(270 if large else 262)
	_colonnes[1].custom_minimum_size.x = Briques.t(380 if large else 316)


func _entete() -> Control:
	var tete := PanelContainer.new()
	var st := _bord(Kit.CREUX if not Kit.CLAIR else Kit.CARTE, SIDE_BOTTOM, Briques.t(12))
	st.content_margin_left = Briques.t(22)
	st.content_margin_right = Briques.t(22)
	tete.add_theme_stylebox_override("panel", st)
	var r := Kit.rangee(Briques.t(14))
	tete.add_child(r)
	r.add_child(Briques.icone(entete().ic, 30, Kit.LIMBE))
	var qui := Kit.pile(0)
	qui.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qui.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(qui)
	_nom = Kit.titre(Briques.t(21), "")
	_date = Briques.etiquette(14, "", Kit.DISCRET)
	for l: Label in [_nom, _date]:
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.clip_text = true
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qui.add_child(l)
	_reserves = []
	for x in reserves():
		var b := Kit.bouton("", func(): x[3].call(), 0.0, Briques.t(42))
		b.tooltip_text = x[2]
		b.accessibility_name = x[2]
		fx.set_icon(b, x[0], Briques.t(20))
		b.add_theme_font_override("font", Kit.police("fort"))
		b.add_theme_font_size_override("font_size", Briques.t(17))
		b.add_theme_color_override("icon_normal_color", Kit.LIMBE)
		for s in ["normal", "hover", "pressed", "disabled"]:
			var f := Kit.cadre(Color(Kit.LIMBE, 0.09 if s == "hover" else 0.0), Briques.t(21), Kit.RIEN, 0)
			f.content_margin_left = Briques.t(10)
			f.content_margin_right = Briques.t(10)
			b.add_theme_stylebox_override(s, f)
		if (x[3] as Callable).is_valid():
			b.focus_mode = Control.FOCUS_ALL
		else:
			b.disabled = true
			b.add_theme_color_override("font_disabled_color", Kit.TEXTE)
			b.add_theme_color_override("icon_disabled_color", Kit.LIMBE)
		r.add_child(b)
		_reserves.append(b)
	if peut_chercher():
		var c := Kit.bouton("Chercher une information     /", chercher, 0.0, Briques.t(42))
		c.focus_mode = Control.FOCUS_ALL
		c.alignment = HORIZONTAL_ALIGNMENT_LEFT
		c.add_theme_font_size_override("font_size", Briques.t(15.5))
		fx.set_icon(c, "search", Briques.t(18))
		for s in ["normal", "hover", "pressed"]:
			var f := Kit.cadre(Kit.CREUX.lerp(Kit.TEXTE, 0.0 if s == "normal" else 0.05), Briques.t(21), Color(Kit.LIMBE, 0.22 if s == "normal" else 0.5), 0)
			f.content_margin_left = Briques.t(16)
			f.content_margin_right = Briques.t(16)
			c.add_theme_stylebox_override(s, f)
		c.add_theme_color_override("font_color", Kit.DISCRET)
		r.add_child(c)
	var groupe := PanelContainer.new()
	groupe.add_theme_stylebox_override("panel", Kit.cadre(Kit.CREUX, Briques.t(21), Color(Kit.LIMBE, 0.22), 0))
	r.add_child(groupe)
	var vit := Kit.rangee(0)
	groupe.add_child(vit)
	_temps.clear()
	for v in vitesses():
		var b := Kit.bouton(v[1], func():
			choisir_vitesse(v[0])
			montrer_temps(), Briques.t(46), Briques.t(42))
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_ALL
		b.tooltip_text = v[2]
		b.accessibility_name = v[2]
		b.add_theme_font_size_override("font_size", Briques.t(15))
		if v[1] == "":
			fx.set_icon(b, "pause", Briques.t(17))
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for s in ["normal", "hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(s, Kit.cadre({"normal": Kit.RIEN, "hover": Color(Kit.LIMBE, 0.1)}.get(s, Kit.IVOIRE), Briques.t(21), Kit.RIEN, 0))
		for s in ["font_pressed_color", "font_hover_pressed_color", "icon_pressed_color", "icon_hover_pressed_color"]:
			b.add_theme_color_override(s, Kit.ENCRE)
		vit.add_child(b)
		_temps[v[0]] = b
	var ferme := Briques.rond("close", "Fermer Gestion  ·  G", 42.0)
	ferme.pressed.connect(quitter)
	r.add_child(ferme)
	return tete


## Écrit sur le plan : un halo de la couleur du fond l'isole des arbres et des bâtiments.
func _sur_plan(l: Label) -> Label:
	l.add_theme_color_override("font_outline_color", Kit.FOND)
	l.add_theme_constant_override("outline_size", Briques.t(9))
	return l


## Titre et légende en haut du plan, boutons de vue en bas.
func _sur_le_plan() -> void:
	var v := Kit.pile(Briques.t(6))
	v.set_anchors_preset(Control.PRESET_TOP_WIDE)
	v.offset_left = Briques.t(18)
	v.offset_right = -Briques.t(18)
	v.offset_top = Briques.t(14)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zone.add_child(v)
	_titre_plan = _sur_plan(Kit.titre(Briques.t(19), ""))
	v.add_child(_titre_plan)
	_legende = HFlowContainer.new()
	_legende.add_theme_constant_override("h_separation", Briques.t(16))
	_legende.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_legende)
	var b := Kit.pile(Briques.t(8))
	b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	b.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	b.grow_vertical = Control.GROW_DIRECTION_BEGIN
	b.offset_right = -Briques.t(14)
	b.offset_bottom = -Briques.t(14)
	b.offset_left = b.offset_right
	b.offset_top = b.offset_bottom
	_zone.add_child(b)
	for x in [["plus", "Rapprocher  ·  molette", 1.5], ["moins", "Éloigner  ·  molette", 1.0 / 1.5]]:
		var z := Briques.rond(x[0], x[1], 44.0)
		z.add_theme_stylebox_override("normal", Kit.cadre(Color(Kit.FOND, 0.86), Briques.t(22), Color(Kit.LIMBE, 0.3), 0))
		for s in ["hover", "pressed"]:
			z.add_theme_stylebox_override(s, Kit.cadre(Kit.CHOISI, Briques.t(22), Color(Kit.LIMBE, 0.6), 0))
		z.add_theme_color_override("icon_normal_color", Kit.TEXTE)
		z.pressed.connect(func(): plan.zoomer(x[2]))
		b.add_child(z)


func _bas() -> Control:
	var p := PanelContainer.new()
	var st := _bord(Kit.CREUX if not Kit.CLAIR else Kit.CARTE, SIDE_TOP, Briques.t(12))
	st.content_margin_left = Briques.t(18)
	st.content_margin_right = Briques.t(18)
	p.add_theme_stylebox_override("panel", st)
	var v := Kit.pile(Briques.t(4))
	p.add_child(v)
	var r := Kit.rangee(Briques.t(14))
	r.custom_minimum_size.y = Briques.t(34)
	v.add_child(r)
	_frise_titre = Briques.etiquette(15.5, "", Kit.TEXTE, true)
	r.add_child(_frise_titre)
	_frise_aide = Briques.etiquette(14, "Tirez pour revoir un autre jour", Kit.DISCRET)
	_frise_aide.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_frise_aide.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	r.add_child(_frise_aide)
	_frise_retour = Kit.principal(Kit.bouton("Revenir à aujourd'hui", func(): revoir(-1), 0.0, Briques.t(34)))
	_frise_retour.focus_mode = Control.FOCUS_ALL
	_frise_retour.add_theme_font_size_override("font_size", Briques.t(14.5))
	r.add_child(_frise_retour)
	frise = Frise.new()
	frise.tiree.connect(revoir)
	v.add_child(frise)
	return p


## La brique qui dessine une partie du volet.
func brique(p: Dictionary) -> Control:
	return Courbe.new(ch) if p.t == "courbe" else Briques.brique(p)


# --- Choisir ------------------------------------------------------------------------------

func choisir(k: String) -> void:
	cle = k
	if a_un_lieu(k):
		calque = k
	quartier = -1
	objet = -1
	montrer(1)


## Du volet d'un quartier : une autre information, sans quitter le quartier.
func colorer(k: String) -> void:
	cle = k
	calque = k
	montrer(0)


func voir_quartier(q: int) -> void:
	var sens := 1 if q >= 0 else -1
	if q >= 0 and not a_un_lieu(cle):
		cle = calque
	quartier = q
	objet = -1
	montrer(sens)


func voir_objet(o: int) -> void:
	objet = o
	if o >= 0:
		vu = -1   # le détail n'est gardé que pour aujourd'hui
	montrer(1 if o >= 0 else -1)


func reculer() -> void:
	if objet >= 0:
		voir_objet(-1)
	else:
		voir_quartier(-1)


func revoir(j: int) -> void:
	vu = j if j < ch.aujourd_hui() else -1
	objet = -1
	montrer(0)


## Jours entre celui qu'on regarde et aujourd'hui.
func recul() -> int:
	return 0 if vu < 0 else ch.aujourd_hui() - vu


## Échap : remonte d'un cran. Faux s'il n'y avait plus rien à quitter.
func echap() -> bool:
	if objet >= 0 or quartier >= 0:
		reculer()
	elif vu >= 0:
		revoir(-1)
	else:
		return false
	return true


# --- Mises à jour -------------------------------------------------------------------------

## sens : le volet suivant arrive d'en bas (1) ou d'en haut (-1) ; 0 : sans mouvement.
func montrer(sens := 0) -> void:
	_file.clear()
	for f in [montrer_tete, montrer_temps, montrer_liste, montrer_plan, montrer_volet.bind(sens), montrer_frise]:
		f.call()


## tout : dans la même image ; sinon morceau par morceau, pour ne pas gêner le jeu.
func rafraichir(tout := true) -> void:
	if tout:
		montrer()
	else:
		_file = [montrer_tete, montrer_temps, montrer_liste, montrer_plan, montrer_volet, montrer_frise]


func _process(_d: float) -> void:
	if _file.is_empty() or not is_visible_in_tree():
		return
	var t0 := Time.get_ticks_usec()
	while not _file.is_empty() and Time.get_ticks_usec() - t0 < TEMPS_IMAGE:
		_file.pop_front().call()


func montrer_tete() -> void:
	var e := entete()
	_nom.text = e.nom
	_date.text = e.date
	var l := reserves()
	for i in mini(l.size(), _reserves.size()):
		_reserves[i].text = l[i][1]


func montrer_temps() -> void:
	for v in _temps:
		_temps[v].set_pressed_no_signal(absf(vitesse() - v) < 0.01)


func montrer_liste() -> void:
	var parts := []
	for g in groupes():
		parts.append({"t": "phrase", "forme": "groupe", "x": g[0]})
		parts.append({"t": "lignes", "genre": "info", "l": g[1].map(func(k):
			var d := ligne(k)
			d.merge({"k": k, "choisie": k == cle, "a": choisir.bind(k)})
			if int(d.get("st", 0)) < 1:   # ce qui va bien ne dit rien
				d.erase("st")
			return d)})
	Briques.poser(_liste, parts, brique)


func montrer_plan() -> void:
	plan.regler(etat_du_plan())
	var l := legende()
	_titre_plan.text = l[0]
	if str(l[1]) != str(_legende.get_meta("vu", "")):
		_legende.set_meta("vu", str(l[1]))
		Kit.vider(_legende)
		for x in l[1]:
			var r := Kit.rangee(Briques.t(7))
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var c := Panel.new()
			c.custom_minimum_size = Vector2.ONE * Briques.t(11)
			c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c.add_theme_stylebox_override("panel", Kit.cadre(Briques.vue(x[1]), Briques.t(3), Kit.RIEN, 0))
			r.add_child(c)
			r.add_child(_sur_plan(Briques.etiquette(14, x[0], Kit.DOUX)))
			_legende.add_child(r)


func montrer_volet(sens := 0) -> void:
	var d := detail()
	if d[0] != _ce_volet:
		_ce_volet = d[0]
		_volet.remove_meta("forme")
		_defil.scroll_vertical = 0
	else:
		sens = 0
	Briques.poser(_volet, d[1], brique)
	if sens != 0 and not fx.reduce and is_visible_in_tree():
		Orbite.monter(_volet, sens)


func montrer_frise() -> void:
	var s := suivi()
	var passe := vu >= 0
	_frise_titre.text = "Vous revoyez : " + ch.jour_long(vu).to_lower() if passe else s.titre
	_frise_aide.visible = not passe
	_frise_retour.visible = passe
	_frise_titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL if passe else Control.SIZE_FILL
	frise.regler({"v": s.v, "jour": ch.aujourd_hui(), "premier": s.premier, "vu": vu if passe else ch.aujourd_hui(), "actes": s.actes, "dire": ch.jour_long})


# --- Messages, clavier --------------------------------------------------------------------

func dire(texte: String) -> void:
	if batie == 0.0:
		return
	_texte.text = texte
	var l := _texte.get_theme_font("font").get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, _texte.get_theme_font_size("font_size")).x
	_texte.custom_minimum_size.x = minf(l + 4.0, size.x - 110.0 * Briques.e)
	_message.offset_bottom = -_pied.size.y - 16.0 * Briques.e   # sur la carte, jamais sur la frise
	_message.offset_top = _message.offset_bottom
	fx.arreter(_message, "fx_message")
	_message.visible = true
	_message.modulate.a = 1.0
	_message.offset_transform_enabled = true
	_message.offset_transform_position = Vector2.ZERO
	var tw: Tween = fx._tween(_message, "fx_message")
	if not fx.reduce:
		_message.offset_transform_position = Vector2(0.0, 40.0)
		tw.tween_property(_message, "offset_transform_position", Vector2.ZERO, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(4.5)
	tw.tween_callback(func(): _message.visible = false)


func _unhandled_key_input(ev: InputEvent) -> void:
	if not peut_chercher() or not is_visible_in_tree() or not (ev is InputEventKey and ev.pressed and not ev.echo):
		return
	if ev.unicode == 47 or (ev.keycode == KEY_F and ev.is_command_or_control_pressed()):   # / ou Ctrl+F
		get_viewport().set_input_as_handled()
		chercher()
