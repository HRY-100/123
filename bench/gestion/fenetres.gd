extends "res://bench/ui/fenetre.gd"
## La fenêtre de Gestion : bloc agrandi, chiffre expliqué, problème et sa solution, recherche, ajout
## d'un bloc, réglages à l'essai, dossiers détaillés. Une seule fenêtre, qui garde son chemin : la
## flèche revient à ce qu'on regardait avant. Un bloc agrandi grandit depuis sa place ; le reste
## s'ouvre par un cercle de lumière ; passer d'un sujet à l'autre fait monter la suite.

const Briques := preload("res://bench/gestion/briques.gd")
const Blocs := preload("res://bench/gestion/blocs.gd")
const Chiffres := preload("res://bench/gestion/chiffres.gd")
const Plan := preload("res://bench/gestion/plan.gd")

const LARGEURS := {"bloc": 1000.0, "fait": 860.0, "pb": 760.0, "cherche": 760.0, "ajout": 820.0, "regler": 900.0, "dossier": 1420.0}
const MOTS := ["loyer", "eau", "vols", "impôts", "école", "sans-abri", "pollution", "trajet"]
const ZONES := ["Terrains", "Logements", "Commerces", "Bureaux", "Industrie", "Agriculture"]

var c                       # cockpit.gd
var genre := ""
var quoi: Variant = ""
var _chemin: Array = []     # [genre, quoi] vus avant
var _retour: Button
var _maj := Callable()      # remet le contenu à jour sur place
var _essai := {}            # réglages à l'essai : clé → valeur
var _res: Array = []        # résultats de la recherche
var _res_i := 0
var _champ: LineEdit


func _init(cockpit) -> void:
	c = cockpit
	super(1100.0)
	fx = c.fx
	cadre.get_theme_stylebox("panel").set_content_margin_all(Briques.t(24))
	_titre.add_theme_font_size_override("font_size", Briques.t(23))
	_sous.add_theme_font_size_override("font_size", Briques.t(15))
	defil.add_theme_constant_override("scrollbar_h_separation", Briques.t(10))
	_retour = c.Bloc._bouton("chev_gauche", "Revenir")
	_retour.pressed.connect(revenir)
	tete.add_child(_retour)
	tete.move_child(_retour, 0)
	var x: Button = c.Bloc._bouton("close", "Fermer  ·  Échap")
	x.pressed.connect(fermer)
	tete.add_child(x)
	for b: Control in [_retour, x]:
		b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	gui_input.connect(func(ev):   # un clic à côté ferme la fenêtre
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and not cadre.get_global_rect().has_point(ev.global_position):
			fermer())
	fermee.connect(_vidange)


func montre(g: String) -> bool:
	return visible and genre == g


func montrer(g: String, q: Variant, depuis := Rect2()) -> void:
	var deja := visible
	if deja and genre == g and str(quoi) == str(q):
		maj()
		return
	if deja:
		if genre != "cherche":
			_chemin.append([genre, quoi])
	else:
		_chemin.clear()
	_poser(g, q)
	if deja:
		if not fx.reduce:
			Orbite.monter(corps, 1)
	elif depuis.size.x > 1.0 and not fx.reduce:
		_grandir(depuis)
	else:
		ouvrir()
	if g == "cherche":
		_champ.grab_focus()


## Après une reconstruction : la même page, sans mouvement.
func remettre(g: String, q: Variant) -> void:
	visible = true
	_poser(g, q)


func revenir() -> void:
	if _chemin.is_empty():
		fermer()
		return
	var x: Array = _chemin.pop_back()
	_poser(x[0], x[1])
	if not fx.reduce:
		Orbite.monter(corps, -1)


func maj() -> void:
	if visible and _maj.is_valid():
		_maj.call()


## Le bloc devient la fenêtre : elle part de son rectangle et prend sa place.
func _grandir(r: Rect2) -> void:
	Orbite.revenir(self)
	visible = true
	ajuster()
	Kit.focaliser(self)
	voile.modulate.a = 0.0
	Orbite.voiler(voile, 1.0, 0.35)
	cadre.modulate.a = 0.0
	await get_tree().process_frame   # la fenêtre a maintenant sa taille
	if not visible:
		return
	var b := cadre.get_global_rect()
	var tw := Orbite.elan(cadre)
	cadre.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	cadre.offset_transform_position = r.get_center() - b.get_center()
	cadre.offset_transform_scale = r.size / b.size
	cadre.modulate.a = 0.5
	for p in [["offset_transform_position", Vector2.ZERO], ["offset_transform_scale", Vector2.ONE], ["modulate:a", 1.0]]:
		tw.tween_property(cadre, p[0], p[1], 0.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_viser_clavier()


func _depart_clavier() -> Control:
	return _champ if genre == "cherche" else super()


## Les pages de gestion.gd ne sont pas à cette fenêtre : elles en sortent avant qu'on la vide.
func _vidange() -> void:
	for p in [c.gestion._left, c.gestion._aside]:
		if p.get_parent():
			p.get_parent().remove_child(p)
	c.gestion._tab = 0
	_maj = Callable()
	genre = ""
	_chemin.clear()


func _poser(g: String, q: Variant) -> void:
	for p in [c.gestion._left, c.gestion._aside]:
		if p.get_parent():
			p.get_parent().remove_child(p)
	if g != "dossier":
		c.gestion._tab = 0
	genre = g
	quoi = q
	_maj = Callable()
	Kit.vider(corps)
	Kit.vider(pied)
	corps.add_theme_constant_override("separation", Briques.t(14))
	largeur = LARGEURS[g] * Briques.e
	hauteur = 0.0
	_retour.visible = not _chemin.is_empty()
	defil.scroll_vertical = 0
	call("_" + g)
	Kit.focaliser(self)
	if _maj.is_valid():
		_maj.call()
	ajuster()


func _bouton(nom: String, action: Callable, fort := false, icone := "") -> Button:
	var b := Kit.bouton(nom, action, 0.0, Briques.t(44))
	b.focus_mode = Control.FOCUS_ALL
	if fort:
		Kit.principal(b)
	else:
		Kit.ordinaire(b)
	b.add_theme_font_size_override("font_size", Briques.t(16))
	if icone != "":
		fx.set_icon(b, icone, Briques.t(19))
		if fort:
			b.add_theme_color_override("icon_normal_color", Kit.ENCRE)
	return b


func _boite() -> VBoxContainer:
	var v := Kit.pile(Briques.t(10))
	corps.add_child(v)
	return v


func _sous_titre(x: String) -> void:
	corps.add_child(Briques.etiquette(16.5, x, Kit.TEXTE, true))


func _phrase(x: String, coul := Kit.DOUX) -> Label:
	var l := Kit.texte(Briques.t(15.5), x, coul, true)
	corps.add_child(l)
	return l


## Tous les chiffres d'un thème, avec leur état et leur changement ; un clic explique le chiffre.
func _lignes_theme(th: String, sauf := "") -> Dictionary:
	var ch = c.ch
	var l := []
	for id in ch.F:
		if ch.F[id][0] == th and id != sauf:
			l.append({"k": id, "nom": ch.F[id][1], "v": ch.valeur(id), "f": ch.F[id][2], "st": ch.statut(id), "bout": ch.ecart(id)[2].get_slice(",", 0), "bulle": ch.F[id][6], "a": c.aller_fait.bind(id)})
	return {"t": "lignes", "genre": "fait", "h": 38, "l": l}


# --- Bloc agrandi -------------------------------------------------------------------------

func _bloc() -> void:
	var id: String = quoi
	var b: Array = Blocs.NOMS[id]
	var th: Array = c.ch.THEMES[b[1]]
	titrer(b[0], c.ch.F[b[2]][6] if id != "carte" else "Tournez la molette pour agrandir, glissez pour déplacer. Un clic sur un bâtiment ouvre sa fiche.")
	var v := _boite()
	if id == "carte":
		largeur = 1420.0 * Briques.e
		v.custom_minimum_size.y = clampf(_vue().y - 330.0 * Briques.e, 300.0, 1000.0)
		v.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_maj = func(): Briques.poser(v, Blocs.parts(id, "x", c), c.brique)
		pied.add_child(_bouton("Voir dans la ville", func(): c.gestion._view(Plan.CALQUES[c.calque][3]), false, "layers"))
	else:
		_sous_titre(th[3])
		var rep := _phrase("")
		_sous_titre("Tous les chiffres : " + th[0].to_lower())
		var l := _boite()
		_maj = func():
			rep.text = c.ch.reponse(b[1])
			Briques.poser(v, Blocs.parts(id, "x", c), c.brique)
			Briques.poser(l, [_lignes_theme(b[1])], c.brique)
		var f := Kit.flot(Briques.t(6))
		for k in Blocs.NOMS:
			if k != id and Blocs.NOMS[k][1] == b[1] and k != "carte":
				var p := Briques.puce(Blocs.NOMS[k][0])
				p.toggle_mode = false
				p.pressed.connect(c.agrandir.bind(k))
				f.add_child(p)
		if f.get_child_count() > 0:
			_sous_titre("Dans le même thème")
			corps.add_child(f)
		else:
			f.free()
		if b[1] == "argent":
			pied.add_child(_bouton("Régler impôts et budgets", c.aller_reglages, true, "regler"))
		pied.add_child(_bouton("Dossier complet : " + c.gestion.TABS[th[2]], c.aller_dossier.bind(th[2]), false, "folder"))
	pied.add_child(Kit.vide_extensible())
	var ep := _bouton("", func(): c.epingler(id); _nom_epingle(), false, "epingle")
	ep.name = "Epingle"
	pied.add_child(ep)
	_nom_epingle()


func _nom_epingle() -> void:
	(pied.get_node("Epingle") as Button).text = "Retirer de la ville" if quoi in c.epingles else "Garder sur la ville"


# --- Chiffre expliqué ---------------------------------------------------------------------

func _fait() -> void:
	var id: String = quoi
	var ch = c.ch
	var f: Array = ch.F[id]
	var th: Array = ch.THEMES[f[0]]
	titrer(f[1], th[0])
	var v := _boite()
	var but: String = f[5]
	_phrase((f[6] + (" " + ch._maj(but) + "." if but != "" else "")).replace(" %", "\u00a0%"))
	var kpi: int = ch.KPI.get(id, -1)
	if kpi >= 0:
		c.gestion._kpi = kpi
		corps.add_child(c.gestion._aside)
	_sous_titre("Dans le même thème")
	var l := _boite()
	_maj = func():
		Briques.poser(v, Blocs._suivi(c, id, "x", 240.0, {"aire": true}), c.brique)
		Briques.poser(l, [_lignes_theme(f[0], id)], c.brique)
		if kpi >= 0:
			c.gestion._fill_why()
			c.gestion._borner_aside()
	if f[0] == "argent":
		pied.add_child(_bouton("Régler impôts et budgets", c.aller_reglages, true, "regler"))
	pied.add_child(_bouton("Dossier complet : " + c.gestion.TABS[th[2]], c.aller_dossier.bind(th[2]), false, "folder"))


# --- Problème et solution -----------------------------------------------------------------

func _pb() -> void:
	var id: String = quoi
	var ch = c.ch
	var g = c.game
	var T = g.Tool
	var p: Dictionary = ch.probleme(id)
	var sol: Array = ch.SOLUTIONS.get(p.get("sol", id), [])
	titrer(p.get("titre", ch._maj(ch.PB_NOMS.get(id, "Rien à régler")) if id in ["elec", "eau", "dechets", "egouts"] else "Rien d'urgent de ce côté"), "")
	if p.is_empty():
		_phrase("Ce problème est réglé pour l'instant. Vous pouvez renforcer ce service avant que la ville ne grandisse.")
	else:
		var r := Kit.rangee(Briques.t(8))
		r.add_child(Briques.icone(ch.STATUT_IC[p.sev], 18, Briques.COUL_STATUT[p.sev]))
		r.add_child(Briques.etiquette(15, ch.STATUTS[p.sev], Briques.COUL_STATUT[p.sev], true))
		corps.add_child(r)
		_phrase(p.pourquoi)
		_phrase(p.effet + (" Tout régler rendrait jusqu'à %s de moral." % ch.ecrire("pts", p.gain) if p.gain >= 1.0 else ""), Kit.TEXTE)
	var fait: String = p.get("fait", "")
	if fait == "" and not p.has("titre"):
		fait = {"elec": "coupes", "eau": "seau", "dechets": "sdechets", "egouts": "segouts", "police": "cov2", "sante": "cov0", "ecole": "cov1", "pompiers": "cov3", "parcs": "cov4", "bus": "cov5", "emploi": "chomage", "foyer": "dehors"}.get(id, "")
	if not sol.is_empty():
		_sous_titre("Construire " + sol[1])
		var s: Dictionary = g.SVC[sol[0]]
		var v := _boite()
		_maj = func():
			Briques.poser(v, [{"t": "lignes", "genre": "fait", "h": 34, "l": [
				{"k": "prix", "nom": "Prix", "v": float(s.cost), "f": "e"}, {"k": "ent", "nom": "Entretien", "v": float(s.upkeep), "f": "em"},
				{"k": "reste", "nom": "Argent en caisse après l'achat", "v": g._money - float(s.cost), "f": "e", "st": 2 if g._money < float(s.cost) else -1}]}], c.brique)
	if fait != "":
		var v2 := _boite()
		var avant := _maj
		_maj = func():
			if avant.is_valid():
				avant.call()
			Briques.poser(v2, Blocs._suivi(c, fait, "m", 100.0, {"actes": [sol[0]] if not sol.is_empty() else []}), c.brique)
	var calque: String = p.get("calque", id)
	if p.get("pos") != null:
		pied.add_child(_bouton("Aller voir", c.gestion._look.bind(p.pos), false, "target"))
	elif Plan.CALQUES.has(calque) and Plan.CALQUES[calque][3] > 0:
		pied.add_child(_bouton("Voir dans la ville", c.gestion._view.bind(Plan.CALQUES[calque][3]), false, "layers"))
	pied.add_child(Kit.vide_extensible())
	if id == "emploi":
		pied.add_child(_bouton("Tracer une ligne de bus", c.gestion._tool.bind(T.BUSLINE), false, "bus"))
		pied.add_child(_bouton("Zoner des bureaux", c.gestion._tool.bind(T.OFF), false, "office"))
		pied.add_child(_bouton("Zoner des commerces", c.gestion._tool.bind(T.COM), true, "shop"))
	elif p.has("act") and (p.act as Callable).is_valid():
		pied.add_child(_bouton(p.bouton, p.act, true))
	elif not sol.is_empty():
		pied.add_child(_bouton("Choisir l'emplacement", c.gestion._tool.bind(T.LEISURE if sol[0] >= 16 and sol[0] <= 20 else T.SERVICE, sol[0]), true, "target"))


# --- Recherche ----------------------------------------------------------------------------

func game_theme() -> Theme:
	return c.game._theme


func _cherche() -> void:
	titrer("Chercher", "")
	_champ = LineEdit.new()
	_champ.placeholder_text = "loyer, eau, vols, clinique, quartier F1…"
	_champ.custom_minimum_size.y = Briques.t(52)
	_champ.add_theme_font_size_override("font_size", Briques.t(19))
	_champ.accessibility_name = "Chercher une information"
	_champ.clear_button_enabled = true
	for s in ["normal", "focus"]:
		var st: StyleBox = game_theme().get_stylebox(s, "LineEdit").duplicate()
		st.content_margin_left = Briques.t(14)
		st.content_margin_right = Briques.t(14)
		_champ.add_theme_stylebox_override(s, st)
	corps.add_child(_champ)
	var v := _boite()
	hauteur = 470.0 * Briques.e
	_res = []
	_res_i = 0
	_champ.text_changed.connect(func(_t): _res_i = 0; _montrer_resultats(v))
	_champ.gui_input.connect(func(ev):
		if ev is InputEventKey and ev.pressed and ev.keycode in [KEY_DOWN, KEY_UP] and not _res.is_empty():
			_champ.accept_event()
			_res_i = posmod(_res_i + (1 if ev.keycode == KEY_DOWN else -1), _res.size())
			_montrer_resultats(v, true))
	_champ.text_submitted.connect(func(_t):
		if _res_i < _res.size():
			_aller(_res[_res_i]))
	_montrer_resultats(v)


func _montrer_resultats(v: VBoxContainer, deja := false) -> void:
	var ch = c.ch
	var t := _champ.text.strip_edges()
	if not deja:
		_res = ch.chercher(t, c.commandes())
	if t == "":
		Briques.poser(v, [{"t": "puces", "l": MOTS.map(func(m): return [m, m]), "choisi": "", "a": func(m): _champ.text = m; _champ.caret_column = m.length(); _res_i = 0; _montrer_resultats(v); _champ.grab_focus()},
			{"t": "note", "x": "Tous les chiffres de la ville se trouvent ici, avec leur explication, ainsi que les constructions, les réglages et les quartiers."}], c.brique)
	elif _res.is_empty():
		Briques.poser(v, [{"t": "note", "forme": "v", "x": "Rien pour « %s ». Essayez un mot plus simple : eau, travail, loyer, vols." % t}], c.brique)
	else:
		var l := []
		for i in _res.size():
			var r: Dictionary = _res[i]
			l.append({"k": r.g + r.id, "nom": r.nom, "ic": r.ic, "val": r.val, "st": r.st, "note": r.ou, "choisie": i == _res_i, "a": _aller.bind(r)})
		Briques.poser(v, [{"t": "lignes", "genre": "effet", "l": l}], c.brique)


func _aller(r: Dictionary) -> void:
	match r.g:
		"chiffre": c.aller_fait(r.id)
		"sol": c.ouvrir("pb", r.id)
		"commande": c.aller_commande(r.id)
		"quartier": c.aller_quartier(int(r.id))


# --- Ajouter un bloc ----------------------------------------------------------------------

func _ajout() -> void:
	titrer("Ajouter un bloc", "Il se place à la fin de votre tableau ; glissez-le ensuite où vous voulez.")
	var l := []
	var la: Array = c.composition().map(func(x): return x[0])
	for k in Blocs.NOMS:
		if not k in la:
			var th: Array = c.ch.THEMES[Blocs.NOMS[k][1]]
			l.append({"k": k, "nom": Blocs.NOMS[k][0], "note": th[0], "ic": th[1], "a": func(): fermer(); c.ajouter(k)})
	var v := _boite()
	Briques.poser(v, [{"t": "lignes", "genre": "effet", "l": l}] if not l.is_empty() else [{"t": "note", "x": "Tous les blocs sont déjà affichés."}], c.brique)


# --- Dossiers détaillés (pages de gestion.gd) ---------------------------------------------

func _dossier() -> void:
	var i := int(quoi)
	var ge = c.gestion
	ge._tab = i
	titrer(ge.TABS[i], "Dossiers détaillés")
	hauteur = 2000.0   # toute la hauteur offerte
	var ch := []
	for k in range(1, ge.TABS.size()):
		ch.append([k, ge.TABS[k]])
	var v := _boite()
	Briques.poser(v, [{"t": "puces", "l": ch, "choisi": i, "a": ge._set_tab}], c.brique)
	corps.add_child(ge._left)
	ge._remplir_dossier()


# --- Réglages à l'essai -------------------------------------------------------------------

func _regler() -> void:
	_essai = {}
	titrer("Impôts et budgets", "Essayez : l'effet s'affiche avant de valider. Les impôts changent le 1er du mois prochain, les budgets tout de suite.")
	var g = c.game
	var grille := GridContainer.new()
	grille.columns = 1 if largeur_reelle() < 780.0 * Briques.e else 2
	grille.add_theme_constant_override("h_separation", Briques.t(34))
	grille.add_theme_constant_override("v_separation", Briques.t(16))
	corps.add_child(grille)
	var pas := []   # [clé, étiquette de valeur, actuel, unité]
	for col in [["Impôts", range(0, 6).map(func(z): return ["t%d" % z, ZONES[z], 1, 0, int(g.TAX_MAX)])],
			["Budget des services", g.BUDGET_KEYS.map(func(k): return ["b%d" % k, "Éclairage public" if k == g.B_LIGHT else ("Aide d'urgence" if k == g.B_AID else str(g.SVC[k].full)), 10, 50, int(g._gov.budget_max()) if g._gov else 150])]]:
		var v := Kit.pile(Briques.t(6))
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grille.add_child(v)
		v.add_child(Briques.etiquette(16.5, col[0], Kit.TEXTE, true))
		for x in col[1]:
			var r := Kit.rangee(Briques.t(8))
			var n := Briques.etiquette(15.5, x[1], Kit.DOUX)
			n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			r.add_child(n)
			var val := Briques.etiquette(16, "", Kit.TEXTE, true)
			val.custom_minimum_size.x = Briques.t(74)
			val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			for s in [-1, 1]:
				var b: Button = c.Bloc._bouton("moins" if s < 0 else "plus", ("Baisser : " if s < 0 else "Augmenter : ") + x[1])
				b.custom_minimum_size = Vector2(Briques.t(38), Briques.t(34))
				b.pressed.connect(func():
					var nv := clampi(_valeur(x[0]) + s * int(x[2]), x[3], x[4])
					if nv == _actuel(x[0]):
						_essai.erase(x[0])
					else:
						_essai[x[0]] = nv
					_montrer_essai(pas))
				r.add_child(b)
				if s < 0:
					r.add_child(val)
			v.add_child(r)
			pas.append([x[0], val])
	var effet := Briques.etiquette(16, "", Kit.TEXTE, true)
	effet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	effet.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	effet.name = "Effet"
	pied.add_child(effet)
	var non := _bouton("Annuler", func(): _essai = {}; _montrer_essai(pas))
	non.name = "Non"
	pied.add_child(non)
	var oui := _bouton("Appliquer", func(): _appliquer(); _montrer_essai(pas), true, "check")
	oui.name = "Oui"
	pied.add_child(oui)
	_maj = func(): _montrer_essai(pas)


func _actuel(k: String) -> int:
	var g = c.game
	var n := int(k.substr(1))
	return int(g._budget[n]) if k[0] == "b" else (int(g._tax_fonc_vote) if n == 0 else int(g._tax_vote[n]))


func _valeur(k: String) -> int:
	return int(_essai.get(k, _actuel(k)))


func _montrer_essai(pas: Array) -> void:
	for p in pas:
		var a := _actuel(p[0])
		var v := _valeur(p[0])
		var t := "%d\u00a0%%" % v
		if p[1].text != t and p[1].text != "" and not fx.reduce:   # le nombre bascule dans le sens du changement
			var tw := Orbite.elan(p[1])
			p[1].offset_transform_position = Vector2(0.0, Briques.t(12) * (1 if v > int(p[1].text) else -1))
			tw.tween_property(p[1], "offset_transform_position", Vector2.ZERO, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		p[1].text = t
		p[1].add_theme_color_override("font_color", Kit.TEXTE if v == a else Kit.LIMBE)
	var rien := _essai.is_empty()
	(pied.get_node("Non") as Button).disabled = rien
	(pied.get_node("Oui") as Button).disabled = rien
	(pied.get_node("Effet") as Label).text = "Solde prévu au budget : %s" % c.ch.ecrire("em", c.game._last_net) if rien \
		else "Effet direct : %s par mois" % c.ch.signe("e", effet_direct())


## Ce que l'essai change au bilan mensuel, avec les règles mêmes du jeu : les réglages sont posés, le
## bilan calculé, puis tout est remis. Les départs ou arrivées d'habitants qui suivraient n'y sont pas.
func effet_direct() -> float:
	var g = c.game
	var tax: Array = g._tax.duplicate()
	var fonc: int = g._tax_fonc
	var bud: Dictionary = g._budget.duplicate()
	for z in range(1, 6):
		g._tax[z] = g._tax_vote[z]
	g._tax_fonc = g._tax_fonc_vote
	var n0: float = g._monthly_flows()
	for k in _essai:
		var n := int(k.substr(1))
		if k[0] == "b":
			g._budget[n] = _essai[k]
		elif n == 0:
			g._tax_fonc = _essai[k]
		else:
			g._tax[n] = _essai[k]
	var n1: float = g._monthly_flows()
	for z in tax.size():
		g._tax[z] = tax[z]
	g._tax_fonc = fonc
	for k in bud:
		g._budget[k] = bud[k]
	g._monthly_flows()
	return n1 - n0


func _appliquer() -> void:
	var g = c.game
	for k in _essai:
		var d: int = int(_essai[k]) - _actuel(k)
		var n := int(k.substr(1))
		if k[0] == "b":
			g._change_budget(n, d)
		else:
			g._change_tax(n, d)
	var bloque: bool = g._gov and g._gov.tutelle
	_essai = {}
	c.dire("Ville sous tutelle : les taux d'impôt sont bloqués." if bloque else "C'est réglé. Les impôts changent le 1er du mois prochain.")
	c.gestion._refresh()
