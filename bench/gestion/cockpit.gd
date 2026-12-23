extends Control
## Le tableau de bord de Gestion : des blocs que le joueur choisit, déplace, agrandit et épingle sur
## la ville. Un seul écran répond à « comment va la ville ? » ; chaque chiffre mène à son
## explication, chaque problème à sa solution, et la recherche trouve tout le reste.
## Mouvements : les blocs se posent un à un à l'ouverture ; ils glissent quand l'ordre change ; le bloc
## agrandi grandit depuis sa place ; l'épingle se plante.

const Kit := preload("res://bench/ui/kit.gd")
const Orbite := preload("res://bench/ui/orbite.gd")
const Preferences := preload("res://bench/ui/preferences.gd")
const Briques := preload("res://bench/gestion/briques.gd")
const Blocs := preload("res://bench/gestion/blocs.gd")
const Bloc := preload("res://bench/gestion/bloc.gd")
const Grille := preload("res://bench/gestion/grille.gd")
const Courbe := preload("res://bench/gestion/courbe.gd")
const Plan := preload("res://bench/gestion/plan.gd")
const Fenetres := preload("res://bench/gestion/fenetres.gd")

const PERIODES := [[7, "7 jours"], [30, "30 jours"], [360, "Tout"]]
const EPINGLES_MAX := 3
const TEMPS_IMAGE := 5000   # µs par image pour mettre des blocs à jour pendant que la ville tourne

## Ce que la recherche trouve en plus des chiffres et des constructions : [nom, mots, icône, où].
const COMMANDES := [
	["Régler les impôts et les budgets", "taxe taux fiscalité services police école entretien baisser augmenter", "regler", "regler"],
	["Emprunter", "crédit banque argent prêt dette", "argent", "emprunt"],
	["Dossier Économie et emploi", "entreprises travail chômage salaires", "folder", "dossier:1"],
	["Dossier Logement et social", "loyer ménages expulsion sans-abri foyer social", "folder", "dossier:2"],
	["Dossier Mobilité", "bus trafic stationnement parking lignes voitures", "folder", "dossier:3"],
	["Dossier Cadre de vie", "secours pollution bruit climat santé éclairage", "folder", "dossier:4"],
	["Dossier Budget et politique", "emprunts politiques élections consultation pétition crise tutelle conseil municipal vote", "folder", "dossier:5"],
	["Liste des bâtiments", "immeubles chercher abandonnés chantier niveau quartier", "liste", "dossier:6"],
]

var gestion
var game
var ch                      # chiffres.gd
var fx
var per := 30
var calque := "moral"
var tableau := "essentiel"  # "" : « Le mien »
var mien: Array = []        # [[bloc, taille], …]
var epingles: Array = ["moral", "caisse"]
var edite := false
var batie := 0.0            # unité pour laquelle le tableau est construit
var grille: Grille
var fen: Fenetres
var defil: ScrollContainer
var _nom: Label
var _date: Label
var _temps := {}            # vitesse → bouton
var _tete: PanelContainer
var _marge: MarginContainer
var _barre: HFlowContainer
var _puces_tableau: Briques.Puces
var _puces_per: Briques.Puces
var _ajout: Button
var _organiser: Button
var _message: CenterContainer
var _texte: Label
var _file: Array = []       # blocs qui attendent leur mise à jour
var _prise := Vector2.ZERO
var _souris := Vector2.ZERO


func _init(ge, chiffres) -> void:
	gestion = ge
	game = ge.game
	ch = chiffres
	fx = game._fx
	Briques.fx = fx
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_charger()


# --- Construction (refaite quand la taille de l'interface change) ---------------------------

func batir() -> void:
	Kit.vider(self)
	_file.clear()
	var e := Briques.e
	batie = e
	var col := Kit.pile(0)
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(col)
	_tete = PanelContainer.new()
	var st := Kit.cadre(Color(Kit.ENCRE, 0.96), 0, Kit.RIEN, Briques.t(14))
	st.content_margin_left = Briques.t(22)
	st.content_margin_right = Briques.t(22)
	_tete.add_theme_stylebox_override("panel", st)
	col.add_child(_tete)
	var r := Kit.rangee(Briques.t(14))
	_tete.add_child(r)
	r.add_child(Briques.icone("planete", 30, Kit.LIMBE))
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
	var cherche := Kit.bouton("Chercher", func(): ouvrir("cherche"), 0.0, Briques.t(42))
	cherche.focus_mode = Control.FOCUS_ALL
	cherche.tooltip_text = "Chercher un chiffre, une construction, un quartier  ·  /"
	cherche.add_theme_font_size_override("font_size", Briques.t(15.5))
	fx.set_icon(cherche, "search", Briques.t(18))
	r.add_child(cherche)
	var vit := Kit.rangee(Briques.t(4))
	r.add_child(vit)
	_temps.clear()
	for v in [[0.0, "", "Pause"], [1.0, "×1", "Vitesse normale"], [2.0, "×2", "Deux fois plus vite"], [4.0, "×4", "Quatre fois plus vite"]]:
		var b := Briques.puce(v[1], 15, 42)
		b.custom_minimum_size.x = Briques.t(46)
		b.tooltip_text = v[2]
		b.accessibility_name = v[2]
		if v[1] == "":
			fx.set_icon(b, "pause", Briques.t(18))
		b.pressed.connect(func():
			gestion.vitesse(v[0])
			montrer_temps())
		vit.add_child(b)
		_temps[v[0]] = b
	var ferme := Bloc._bouton("close", "Fermer Gestion  ·  G")
	ferme.custom_minimum_size = Vector2(Briques.t(42), Briques.t(42))
	ferme.pressed.connect(gestion.close)
	r.add_child(ferme)

	_barre = HFlowContainer.new()
	_barre.add_theme_constant_override("h_separation", Briques.t(18))
	_barre.add_theme_constant_override("v_separation", Briques.t(8))
	_puces_tableau = Briques.Puces.new()
	_puces_per = Briques.Puces.new()
	for p in [_puces_tableau, _puces_per]:
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.serre = true
		_barre.add_child(p)
	_puces_per.size_flags_horizontal = Control.SIZE_FILL
	_ajout = Kit.discret(Kit.bouton("Ajouter un bloc", func(): ouvrir("ajout"), 0.0, Briques.t(38)))
	fx.set_icon(_ajout, "plus", Briques.t(17))
	_organiser = Kit.discret(Kit.bouton("Organiser", func(): organiser(not edite), 0.0, Briques.t(38)))
	for b: Button in [_ajout, _organiser]:
		b.focus_mode = Control.FOCUS_ALL
		b.add_theme_font_size_override("font_size", Briques.t(15))
		_barre.add_child(b)
	defil = ScrollContainer.new()
	defil.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	defil.size_flags_vertical = Control.SIZE_EXPAND_FILL
	defil.follow_focus = true
	col.add_child(defil)
	_marge = MarginContainer.new()
	_marge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for c in ["left", "right"]:
		_marge.add_theme_constant_override("margin_" + c, Briques.t(22))
	_marge.add_theme_constant_override("margin_top", Briques.t(12))
	_marge.add_theme_constant_override("margin_bottom", Briques.t(26))
	defil.add_child(_marge)
	var v := Kit.pile(Briques.t(12))
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marge.add_child(v)
	v.add_child(_barre)
	grille = Grille.new()
	v.add_child(grille)
	fen = Fenetres.new(self)
	add_child(fen)
	_message = CenterContainer.new()
	_message.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_message.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_message.offset_bottom = -26.0 * e
	_message.offset_top = _message.offset_bottom
	var cadre := PanelContainer.new()
	cadre.add_theme_stylebox_override("panel", Kit.cadre(Color(Kit.ENCRE, 0.97), Briques.t(22), Color(Kit.LIMBE, 0.4), Briques.t(14)))
	_message.add_child(cadre)
	_texte = Briques.etiquette(15, "")
	_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cadre.add_child(_texte)
	for p: Control in [_message, cadre]:
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_message.visible = false
	add_child(_message)
	poser_tableau(false)
	montrer_barre()
	montrer_tete()
	montrer_temps()


## La brique qui dessine une partie de bloc.
func brique(p: Dictionary) -> Control:
	match p.t:
		"courbe": return Courbe.new(ch)
		"plan": return Plan.new(ch, p.forme == "x")
	return Briques.brique(p)


# --- En-tête et barre ---------------------------------------------------------------------

func montrer_tete() -> void:
	_nom.text = game._city_name
	_date.text = "%s · %s" % [game.MILESTONES[game._milestone][0], game._date_text()]


func montrer_temps() -> void:
	for v in _temps:
		_temps[v].set_pressed_no_signal(absf(game._sim_speed - v) < 0.01)


func montrer_barre() -> void:
	var l := []
	for k in Blocs.TABLEAUX:
		l.append([k, Blocs.TABLEAUX[k][0]])
	if not mien.is_empty():
		l.append(["", "Le mien"])
	_puces_tableau.regler({"l": l, "choisi": tableau, "a": choisir_tableau})
	_puces_per.regler({"l": PERIODES, "choisi": per, "a": choisir_periode})
	_ajout.visible = edite
	_organiser.text = "Terminé" if edite else "Organiser"
	fx.set_icon(_organiser, "check" if edite else "regler", Briques.t(17))
	if edite:
		Kit.principal(_organiser)
	else:
		Kit.discret(Kit.ordinaire(_organiser))
	_organiser.add_theme_font_size_override("font_size", Briques.t(15))


func choisir_periode(p: int) -> void:
	per = p
	_garder()
	montrer_barre()
	rafraichir()


func choisir_calque(k: String) -> void:
	calque = k
	_garder()
	for b in grille.blocs:
		if b.id == "carte":
			b.rafraichir()
	fen.maj()


# --- Blocs --------------------------------------------------------------------------------

func composition() -> Array:
	return mien if tableau == "" and not mien.is_empty() else Blocs.TABLEAUX.get(tableau, Blocs.TABLEAUX.essentiel)[1]


func choisir_tableau(k: String) -> void:
	if k == tableau:
		montrer_barre()
		return
	tableau = k
	_garder()
	poser_tableau(true)
	montrer_barre()


## Met la grille en accord avec la composition choisie : les blocs communs restent et glissent.
func poser_tableau(anime: bool) -> void:
	var avant := {}
	for b in grille.blocs:
		avant[b.id] = b
	var o := []
	var neufs := []
	for x in composition():
		if not Blocs.NOMS.has(x[0]):
			continue
		var b = avant.get(x[0])
		avant.erase(x[0])
		if b == null:
			b = Bloc.new(self, x[0], x[1])
			b.tire.connect(_tirer)
			b.lache.connect(_lacher)
			grille.add_child(b)
			grille.suivre(b)
			neufs.append(b)
			b.rafraichir()
		elif b.t != x[1]:
			b.t = x[1]
			b.rafraichir()
		o.append(b)
	for b in avant.values():
		if anime and not fx.reduce:
			b.s_en_aller()
		else:
			b.queue_free()
	grille.blocs = o
	for i in o.size():
		grille.move_child(o[i], i)
		o[i].organiser(edite, i, o.size() - 1)
	grille.placer(anime)
	if anime and not fx.reduce:
		poser_un_a_un(neufs)


func poser_un_a_un(l: Array, attente := 0.0) -> void:
	for b in l:
		b.se_poser(attente + (b.place.position.x + b.place.position.y) / maxf(1.0, size.x + size.y) * 0.5)


## tout : à la suite, dans la même image ; sinon quelques blocs par image, pour ne pas gêner la ville.
func rafraichir(tout := true) -> void:
	montrer_tete()
	montrer_temps()
	if tout:
		_file.clear()
		for b in grille.blocs:
			b.rafraichir()
	else:
		_file = grille.blocs.duplicate()
	fen.maj()


func _process(_d: float) -> void:
	if not is_visible_in_tree():
		return
	var t0 := Time.get_ticks_usec()
	while not _file.is_empty():
		var b = _file.pop_front()
		if is_instance_valid(b) and not b.is_queued_for_deletion():
			b.rafraichir()
		if Time.get_ticks_usec() - t0 > TEMPS_IMAGE:
			break
	if grille and grille.tenu != null:   # bloc tenu près du bord : la page défile
		var r := defil.get_global_rect()
		var bord := 70.0 * Briques.e
		var pas := 0.0
		if _souris.y < r.position.y + bord:
			pas = -14.0
		elif _souris.y > r.end.y - bord:
			pas = 14.0
		if pas != 0.0:
			var v0 := defil.scroll_vertical
			defil.scroll_vertical += int(pas)
			if defil.scroll_vertical != v0:
				_suivre_souris()


# --- Organiser ----------------------------------------------------------------------------

func organiser(oui: bool) -> void:
	edite = oui
	for i in grille.blocs.size():
		grille.blocs[i].organiser(oui, i, grille.blocs.size() - 1)
	montrer_barre()
	if oui and not fx.reduce:   # les blocs se décollent d'un souffle : ils peuvent bouger
		for b in grille.blocs:
			var tw := Orbite.elan(b)
			b.modulate.a = 1.0
			b.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
			tw.tween_property(b, "offset_transform_scale", Vector2(0.975, 0.975), 0.12).set_trans(Tween.TRANS_SINE)
			tw.tween_property(b, "offset_transform_position", Vector2.ZERO, 0.1)
			tw.chain().tween_property(b, "offset_transform_scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Toute modification se fait sur « Le mien » : les tableaux prêts restent intacts.
func _modifier(f: Callable) -> void:
	if tableau != "":
		mien = composition().duplicate(true)
		tableau = ""
	f.call()
	_garder()
	poser_tableau(true)
	montrer_barre()


func _rang(id: String) -> int:
	for i in mien.size():
		if mien[i][0] == id:
			return i
	return -1


func deplacer(id: String, d: int) -> void:
	_modifier(func():
		var i := _rang(id)
		var j := clampi(i + d, 0, mien.size() - 1)
		if i >= 0 and i != j:
			mien.insert(j, mien.pop_at(i)))


func changer_taille(id: String) -> void:
	_modifier(func():
		var i := _rang(id)
		mien[i][1] = {"s": "m", "m": "g", "g": "s"}[mien[i][1]])


func retirer(id: String) -> void:
	if composition().size() <= 1:
		dire("Il reste un seul bloc : ajoutez-en un autre avant de le retirer.")
		return
	_modifier(func(): mien.remove_at(_rang(id)))


func ajouter(id: String) -> void:
	_modifier(func():
		if _rang(id) < 0:
			mien.append([id, Blocs.NOMS[id][3]]))
	_montrer_bloc.call_deferred(id)


func _montrer_bloc(id: String) -> void:
	await get_tree().process_frame
	for b in grille.blocs:
		if b.id == id:
			defil.ensure_control_visible(b)


func _tirer(b, p: Vector2) -> void:
	_souris = p
	if grille.tenu != b:
		grille.tenu = b
		Orbite.elan(b).kill()
		b.modulate.a = 0.92
		_prise = p - b.global_position
		return
	_suivre_souris()


func _suivre_souris() -> void:
	var b = grille.tenu
	b.offset_transform_position = _souris - _prise - (grille.global_position + b.place.position)
	var j: int = grille.sous(_souris - grille.global_position)
	if j < 0:
		return
	var cible: String = grille.blocs[j].id
	_modifier(func():
		var i := _rang(b.id)
		mien.insert(_rang(cible), mien.pop_at(i)))
	b.offset_transform_position = _souris - _prise - (grille.global_position + b.place.position)


func _lacher(b) -> void:
	if grille.tenu == null:
		return
	grille.tenu = null
	b.modulate.a = 1.0
	if fx.reduce:
		b.offset_transform_position = Vector2.ZERO
	else:
		b.glisser_depuis(b.position + b.offset_transform_position)


# --- Épingles -----------------------------------------------------------------------------

func epingler(id: String, bloc = null) -> void:
	if id in epingles:
		epingles.erase(id)
	else:
		epingles.append(id)
		if epingles.size() > EPINGLES_MAX:
			epingles.pop_front()
		if bloc and bloc.is_inside_tree():
			bloc.planter()
		dire("Épinglé : « %s » reste sur l'écran de jeu." % Blocs.NOMS[id][0])
	_garder()
	for b in grille.blocs if grille else []:
		b.montrer_epingle()
	gestion.epingles.poser()


# --- Où mènent les clics ------------------------------------------------------------------

func ouvrir(genre: String, quoi: Variant = "", depuis := Rect2()) -> void:
	fen.montrer(genre, quoi, depuis)


func agrandir(id: String, depuis := Rect2()) -> void:
	if not gestion.visible_now():   # depuis un bloc épinglé sur la ville
		gestion.open("", id)
		return
	ouvrir("bloc", id, depuis)


func aller_fait(id: String) -> void:
	ouvrir("fait", id)


func aller_pb(id: String) -> void:
	var p: Dictionary = ch.probleme(id)
	if not p.is_empty() and p.bloc != "":
		agrandir(p.bloc)
	else:
		ouvrir("pb", id)


func aller_cause(id: String) -> void:
	if ch.CAUSE_PB.has(id):
		aller_pb(ch.CAUSE_PB[id])
	else:
		aller_fait(id)


func aller_dossier(i: int) -> void:
	gestion._set_tab(i)


func aller_batiments(filtre: int) -> void:
	gestion._bflt = filtre
	gestion._bq = ""
	gestion._set_tab(6)


func aller_reglages() -> void:
	ouvrir("regler")


func aller_quartier(q: int) -> void:
	var qn := int(game.N / float(game.Q_SIZE))
	gestion._look(game._cell_pos((q % qn + 0.5) * game.Q_SIZE, (int(q / float(qn)) + 0.5) * game.Q_SIZE))


func aller_commande(id: String) -> void:
	var x := id.split(":")
	match x[0]:
		"dossier": aller_dossier(int(x[1]))
		"poser": gestion._tool(game.outil_de(int(x[1])), int(x[1]))
		"bloc": agrandir(x[1])
		"regler": aller_reglages()
		"emprunt": gestion._loan()


func commandes() -> Array:
	var l := COMMANDES.duplicate()
	for k in Blocs.NOMS:
		l.append([Blocs.NOMS[k][0], ch.THEMES[Blocs.NOMS[k][1]][0] + " bloc courbe", "gestion", "bloc:" + k])
	for k in game.DEFENSE:
		if int(game.SVC_UNLOCK.get(k, 0)) > game._milestone:
			continue   # pas encore débloqué
		var s: Dictionary = game.SVC[k]
		l.append(["Construire : %s (%s €)" % [s.full, game._fmt(int(s.cost))], "défense militaire armée soldats bâtiment", "defense", "poser:%d" % k])
	return l


# --- Messages, clavier, réglages gardés ----------------------------------------------------

func dire(texte: String) -> void:
	_texte.text = texte
	var l := _texte.get_theme_font("font").get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, _texte.get_theme_font_size("font_size")).x
	_texte.custom_minimum_size.x = minf(l + 4.0, size.x - 110.0 * Briques.e)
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


## Échap : ferme ce qui est ouvert à l'intérieur. Vrai s'il y avait quelque chose à fermer.
func echap() -> bool:
	if edite:
		organiser(false)
		return true
	return false


func _unhandled_key_input(ev: InputEvent) -> void:
	if not is_visible_in_tree() or not (ev is InputEventKey and ev.pressed and not ev.echo):
		return
	if ev.unicode == 47 or (ev.keycode == KEY_F and ev.is_command_or_control_pressed()):   # / ou Ctrl+F
		get_viewport().set_input_as_handled()
		ouvrir("cherche")


func _charger() -> void:
	var c := ConfigFile.new()
	c.load(Preferences.chemin_gestion())
	per = int(c.get_value("gestion", "periode", per))
	var k = c.get_value("gestion", "calque", calque)
	calque = k if k is String and Plan.CALQUES.has(k) else "moral"
	k = c.get_value("gestion", "tableau", tableau)
	tableau = k if k is String and (k == "" or Blocs.TABLEAUX.has(k)) else "essentiel"
	mien = []
	for x in _liste(c.get_value("gestion", "blocs", [])):
		if x is Array and x.size() == 2 and Blocs.NOMS.has(x[0]) and x[1] in ["s", "m", "g"] and _rang(x[0]) < 0:
			mien.append([x[0], x[1]])
	if mien.is_empty() and tableau == "":
		tableau = "essentiel"
	epingles = _liste(c.get_value("gestion", "epingles", epingles)).filter(func(x): return Blocs.NOMS.has(x)).slice(0, EPINGLES_MAX)


static func _liste(v: Variant) -> Array:
	return (v as Array).duplicate(true) if v is Array else []


func _garder() -> void:
	var c := ConfigFile.new()
	for x in [["periode", per], ["calque", calque], ["tableau", tableau], ["blocs", mien], ["epingles", epingles]]:
		c.set_value("gestion", x[0], x[1])
	c.save(Preferences.chemin_gestion())
