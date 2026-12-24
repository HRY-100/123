extends Control
## Panneaux du camp, rangés comme dans Age of Empires : ressources et âge en haut ; en bas, les
## ordres, ce qui est choisi et la petite carte. Style « Orbite » (ui/kit.gd).

const Kit := preload("res://bench/ui/kit.gd")
const Monde := preload("res://bench/ages/monde.gd")
const Gens := preload("res://bench/ages/gens.gd")
const Fenetres := preload("res://bench/ages/fenetres.gd")
const Ordres := preload("res://bench/ages/ordres.gd")
const Arbre := preload("res://bench/ages/arbre.gd")
const Age := preload("res://bench/ages/age1.gd")
const Reglages := preload("res://bench/ui/reglages.gd")
const Preferences := preload("res://bench/ui/preferences.gd")
const CARTE := 250.0                  # côté de la petite carte
const OCRE := Color(0.93, 0.52, 0.33)

## Ressource, icône, nom, explication.
const COMPTEURS := [[Monde.RES_NOURRITURE, "viande", "Nourriture", "Viande, poisson et baies"], [Monde.RES_BOIS, "bois", "Énergie : le bois", "Il chauffe, cuit et sert à bâtir"],
	[Monde.RES_PIERRE, "pierre", "Matériaux : la pierre", "Pour les outils et les abris"], ["", "echange", "Argent", "Pas encore : à l'Âge I, on échange"]]

var camp
var fx
var _nombres := {}
var _actifs := {}
var _temps: Label
var _date: Label
var _population: Label
var _bulle_population: Control
var _bulle_nourriture: Control
var _oisifs: Button
var _vitesses := {}
var _gauche: PanelContainer
var _milieu: PanelContainer
var _contenu: VBoxContainer
var _carte: Control
var _fond_carte: ImageTexture
var _indice: PanelContainer
var _indice_texte: Label
var _message: PanelContainer
var _message_texte: Label
var _message_t := 0.0
var _portraits := {}
var _photo := false                  # des portraits sont en train d'être pris
var _repete := {}                    # message → temps avant de pouvoir le redire
var _montre := ""                    # ce que le panneau du milieu affiche déjà
var _vivants := {}                   # étiquettes mises à jour sans tout refaire
var _acc := 0.0
var _flottants: Array = []           # « +10 » qui montent au-dessus de la tente
var pause: Fenetres.Pause
var aide: Fenetres.Aide
var arbre: Arbre
var ordres: Ordres
var reglages: Reglages


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = Kit.theme()
	_haut()
	_bas()
	_messages()
	_fenetres()
	_peindre_carte()


func _panneau(ancre: Vector2, marge := 14) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Kit.cadre(Color(Kit.FOND, 0.88), 24, Color(Kit.LIMBE, 0.14), marge))
	p.anchor_left = ancre.x
	p.anchor_right = ancre.x
	p.anchor_top = ancre.y
	p.anchor_bottom = ancre.y
	p.grow_horizontal = [Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN][int(ancre.x * 2.0)]
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN if ancre.y > 0.5 else Control.GROW_DIRECTION_END
	var dx: float = [16.0, 0.0, -16.0][int(ancre.x * 2.0)]
	var dy := -16.0 if ancre.y > 0.5 else 14.0
	p.set_meta("coin", Vector2(dx, dy))
	_ranger(p)
	add_child(p)
	return p


## Le panneau reprend la taille de son contenu, sans quitter son bord.
func _ranger(p: Control) -> void:
	var c: Vector2 = p.get_meta("coin")
	p.offset_left = c.x
	p.offset_right = c.x
	p.offset_top = c.y
	p.offset_bottom = c.y


func _icone(nom: String, taille: int, col := Kit.TEXTE) -> TextureRect:
	var t := TextureRect.new()
	t.texture = fx.icon(nom, taille, col)
	t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _bouton(icone: String, aide_: String, action: Callable, cote := 60.0) -> Button:
	var b := Kit.bouton("", action, cote, cote)
	b.icon = fx.icon(icone, int(cote * 0.5))
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.tooltip_text = aide_
	b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(st, Kit.cadre({"normal": Color(Kit.BOUTON, 0.9), "hover": Color(Kit.LIMBE, 0.16), "disabled": Color(Kit.BOUTON, 0.5)}.get(st, Kit.CHOISI), 16, Color(Kit.LIMBE, 0.18 if st != "hover" else 0.5), 4))
	return b


# --- En haut ---------------------------------------------------------------------------------

func _haut() -> void:
	var g := Kit.rangee(26)
	_panneau(Vector2(0, 0), 14).add_child(g)
	for c in COMPTEURS:
		var r := Kit.rangee(9)
		r.tooltip_text = "%s\n%s" % [c[2], c[3]]
		r.mouse_filter = Control.MOUSE_FILTER_PASS
		r.add_child(_icone(c[1], 34, OCRE if c[0] != "" else Kit.DISCRET))
		var n := Kit.texte(28, "0" if c[0] != "" else "–", Kit.TEXTE if c[0] != "" else Kit.DISCRET)
		n.add_theme_font_override("font", Kit.police("fort"))
		n.custom_minimum_size.x = 46.0 if c[0] != "" else 0.0
		r.add_child(n)
		if c[0] != "":
			_nombres[c[0]] = n
			var a := Kit.texte(20, "", Kit.DISCRET)   # combien de personnes y travaillent
			a.custom_minimum_size.x = 26.0
			a.size_flags_vertical = Control.SIZE_SHRINK_END
			r.add_child(a)
			_actifs[c[0]] = a
		if c[0] == Monde.RES_NOURRITURE:
			_bulle_nourriture = r
		g.add_child(r)
	var m := Kit.pile(0)
	_panneau(Vector2(0.5, 0), 12).add_child(m)
	var t := Kit.titre(24, "Âge I · Préhistoire")
	_date = Kit.texte(20, "", Kit.DISCRET)
	for l in [t, _date]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		m.add_child(l)
	var d := Kit.rangee(10)
	_panneau(Vector2(1, 0), 10).add_child(d)
	var pop := Kit.rangee(8)
	_bulle_population = pop
	pop.mouse_filter = Control.MOUSE_FILTER_PASS
	pop.add_child(_icone("groupe", 30, OCRE))
	_population = Kit.texte(26, "", Kit.TEXTE)
	_population.add_theme_font_override("font", Kit.police("fort"))
	pop.add_child(_population)
	d.add_child(pop)
	d.add_child(_vide(8))
	var groupe := ButtonGroup.new()
	for v in [0.0] + camp.VITESSES:
		var b := _bouton("pause", "Arrêter le temps (P)" if v == 0.0 else "Vitesse ×%d (F%d)" % [int(v), camp.VITESSES.find(v) + 1],
			func(): camp.pause = not camp.pause if v == 0.0 else false, 50.0)
		if v > 0.0:
			b.icon = null
			b.text = "×%d" % int(v)
			b.add_theme_font_size_override("font_size", 21)
			b.pressed.connect(func(): camp.regler_vitesse(v))
		b.toggle_mode = true
		b.button_group = groupe
		_vitesses[v] = b
		d.add_child(b)
	d.add_child(_vide(8))
	d.add_child(_bouton("evolutions", "Arbre de l'Âge I (T)", ouvrir_arbre, 50.0))
	d.add_child(_bouton("menu", "Menu (F10)", ouvrir_pause, 50.0))


func _vide(l: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.x = l
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


# --- En bas ----------------------------------------------------------------------------------

func _bas() -> void:
	_gauche = _panneau(Vector2(0, 1))
	ordres = Ordres.new()
	ordres.camp = camp
	ordres.hud = self
	ordres.add_theme_constant_override("separation", 14)
	_gauche.add_child(ordres)
	_milieu = _panneau(Vector2(0.5, 1), 16)
	_contenu = Kit.pile(10)
	_milieu.add_child(_contenu)
	var d := _panneau(Vector2(1, 1), 10)
	var v := Kit.pile(10)
	d.add_child(v)
	var r := Kit.rangee(10)
	v.add_child(r)
	_oisifs = _bouton("oisif", "Personnes sans ouvrage (touche :)", func(): camp.commandes.oisif(Input.is_key_pressed(KEY_SHIFT)), 54.0)
	_oisifs.custom_minimum_size.x = 112.0
	_oisifs.add_theme_font_size_override("font_size", 24)
	_oisifs.add_theme_font_override("font", Kit.police("fort"))
	_oisifs.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	r.add_child(_oisifs)
	r.add_child(Kit.vide_extensible())
	r.add_child(_bouton("home", "La grande tente (H)", func(): camp.commandes.tente(), 54.0))
	r.add_child(_bouton("clavier", "Toutes les commandes", func(): aide.ouvrir(), 54.0))
	_carte = Control.new()
	_carte.custom_minimum_size = Vector2.ONE * CARTE
	_carte.clip_contents = true
	_carte.draw.connect(_dessiner_carte)
	_carte.gui_input.connect(_sur_la_carte)
	v.add_child(_carte)


func _messages() -> void:
	_indice = _panneau(Vector2.ZERO, 9)
	_indice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_indice_texte = Kit.texte(20, "")
	_indice.add_child(_indice_texte)
	_indice.visible = false
	_message = _panneau(Vector2(0.5, 0), 14)
	_message.set_meta("coin", Vector2(0, 110))
	_ranger(_message)
	_message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_message_texte = Kit.texte(23, "")
	_message_texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.add_child(_message_texte)
	_message.visible = false


func dire(t: String, duree := 0.0) -> void:
	_message_texte.text = t
	_ranger(_message)
	_message.visible = true
	_message.modulate.a = 1.0
	_message_t = duree if duree > 0.0 else 2.4 + t.length() / 35.0


func accueillir() -> void:
	dire("Quatre hommes, quatre femmes et une grande tente.\nChoisissez-les au clic gauche ou au rectangle, puis clic droit sur un arbre, un buisson, une pierre, un cerf ou l'eau.\nLes premières recherches se lancent dans la grande tente (H).", 14.0)


## Le même message ne revient pas sans arrêt.
func _dire_une_fois(t: String, attente := 25.0) -> void:
	if float(_repete.get(t, 0.0)) <= 0.0:
		dire(t)
	_repete[t] = attente


func evenement(quoi: String, d: Dictionary) -> void:
	match quoi:
		"depot":
			for f in _flottants:   # plusieurs dépôts presque ensemble : un seul nombre
				if f.res == d.res and f.t < 0.7:
					f.combien += d.combien
					return
			_flottants.append({"combien": d.combien, "res": d.res, "t": 0.0, "pos": d.p.pos})
		"impossible":
			dire("%s ne peut pas aller là." % d.p.nom)
		"epuise":
			dire("%s n'a plus rien à récolter près d'ici." % d.p.nom)
		"complet":
			dire("%s : il n'y a plus de place pour y travailler." % camp.village.infos(d.b).nom)
		"plein":
			_dire_une_fois("Le camp ne sait garder que %d de nourriture. %s" % [camp.village.plafond(), "Bâtissez un grenier." if camp.village.finis("grenier").is_empty() else "Le reste est perdu."])
		"sans_enclos":
			dire("Il n'y a plus de place dans un enclos.")
		"echappe":
			_dire_une_fois("La chèvre s'est échappée : %s recommence." % d.p.nom, 6.0)
		"capture":
			dire("%s a capturé une chèvre." % d.p.nom)
		"piege":
			dire("Une chèvre est prise au piège : envoyez quelqu'un la chercher.")
		"enclos":
			_dire_une_fois("Une chèvre est dans l'enclos. Elle sera apprivoisée dans %s." % Ordres.duree_texte(Age.APPRIVOISER_S / (2.0 if camp.village.sait("B3") else 1.0)))
		"apprivoisee":
			dire("Une chèvre est apprivoisée.")
		"naissance":
			_dire_une_fois("Un chevreau est né.", 40.0)
		"arrivee":
			dire("%s rejoint le camp." % d.p.nom)
		"bati":
			dire("%s : terminé." % camp.village.infos(d.b).nom)
			_montre = ""
		"acquis":
			dire("Acquis : %s\n%s" % [Age.EVOS[d.code][0], Age.EVOS[d.code][4]], 6.0)


# --- Fenêtres --------------------------------------------------------------------------------

func _fenetres() -> void:
	reglages = Reglages.new(func(k, x): return Preferences.lire(camp.cfg, k, x), func(k, x):
		camp.cfg.set_value("jeu", k, x)
		camp.cfg.save(Preferences.chemin)
		camp.regler())
	aide = Fenetres.Aide.new()
	pause = Fenetres.Pause.new([["Reprendre", func(): pause.fermer()], ["Enregistrer", _enregistrer], ["Paramètres", func(): reglages.ouvrir()],
		["Arbre de l'Âge I", ouvrir_arbre], ["Commandes", func(): aide.ouvrir()], ["Retour à l'accueil", func(): camp.quitter_vers_accueil()]])
	arbre = Arbre.new()
	arbre.camp = camp
	for f in [pause, reglages, aide, arbre]:
		f.fx = fx
		add_child(f)


func _enregistrer() -> void:
	pause.fermer()
	dire("Camp enregistré." if camp.enregistrer() else "Le camp n'a pas pu être enregistré.")


func ouvrir_pause() -> void:
	pause.ouvrir()


func ouvrir_arbre() -> void:
	arbre.montrer()
	arbre.ouvrir()


func fenetre_ouverte() -> bool:
	return pause.visible or reglages.visible or aide.visible or arbre.visible


# --- Petite carte ----------------------------------------------------------------------------

func _peindre_carte() -> void:
	var n := 128
	var im := Image.create_empty(n, n, false, Image.FORMAT_RGB8)
	var pas: float = camp.monde.cote / n
	for y in n:
		for x in n:
			var p: Vector2 = Vector2(x + 0.5, y + 0.5) * pas - Vector2.ONE * camp.monde.cote * 0.5
			var h: float = camp.hauteur(p)
			im.set_pixel(x, y, Color(0.16, 0.34, 0.45) if h < -0.6 else Color(0.36, 0.4, 0.22).lerp(Color(0.55, 0.51, 0.42), clampf(h / 26.0, 0.0, 1.0)))
	for g in camp.monde.gisements.values():
		if g.genre == "arbre":
			var c := Vector2i((g.pos / camp.monde.cote + Vector2.ONE * 0.5) * n)
			im.set_pixelv(c.clamp(Vector2i.ZERO, Vector2i(n - 1, n - 1)), Color(0.14, 0.24, 0.12))
	_fond_carte = ImageTexture.create_from_image(im)


func _vers_carte(p: Vector2) -> Vector2:
	return (p / camp.monde.cote + Vector2.ONE * 0.5) * CARTE


func _dessiner_carte() -> void:
	_carte.draw_texture_rect(_fond_carte, Rect2(Vector2.ZERO, Vector2.ONE * CARTE), false)
	for g in camp.monde.gisements.values():
		if g.genre != "arbre":
			_carte.draw_circle(_vers_carte(g.pos), 1.8, {"baies": Color(0.86, 0.2, 0.3), "pierre": Color(0.82, 0.82, 0.84), "poisson": Color(0.6, 0.88, 1.0), "viande": Color(0.8, 0.45, 0.3)}[g.genre])
	for a in camp.monde.animaux:
		if not a.mort:
			_carte.draw_circle(_vers_carte(a.pos), 1.8, Color(0.93, 0.74, 0.42) if a.espece == "cerf" else Color(0.96, 0.93, 0.82))
	if camp.village.sait("C1"):
		for f in camp.monde.fertiles:
			_carte.draw_circle(_vers_carte(f.pos), f.r / camp.monde.cote * CARTE, Color(0.62, 0.86, 0.3, 0.45))
	for b in camp.village.batiments.values():
		if b.n > 0:
			var c := _vers_carte(b.pos)
			_carte.draw_rect(Rect2(c - Vector2(2.5, 2.5), Vector2(5, 5)), OCRE if b.fini else Color(OCRE, 0.5))
	var t := _vers_carte(camp.monde.site)
	_carte.draw_rect(Rect2(t - Vector2(4, 4), Vector2(8, 8)), OCRE)
	for p in camp.gens.gens:
		_carte.draw_circle(_vers_carte(p.pos), 2.6, Kit.IVOIRE if p in camp.commandes.choix else OCRE)
	# Ce que montre l'image.
	var vue := get_viewport_rect().size
	var coins := PackedVector2Array()
	for c in [Vector2.ZERO, Vector2(vue.x, 0), vue, Vector2(0, vue.y), Vector2.ZERO]:
		var q: Vector2 = camp.sol_vise(c)
		coins.append(_vers_carte(q if q != Vector2.INF else camp.vise))
	_carte.draw_polyline(coins, Color(Kit.IVOIRE, 0.9), 1.5, true)
	_carte.draw_rect(Rect2(Vector2.ZERO, Vector2.ONE * CARTE), Color(Kit.LIMBE, 0.3), false, 2.0)


func _sur_la_carte(ev: InputEvent) -> void:
	var clic: bool = ev is InputEventMouseButton and ev.pressed
	if not (clic or (ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT)):
		return
	var p: Vector2 = (ev.position / CARTE - Vector2.ONE * 0.5) * camp.monde.cote
	if clic and ev.button_index == MOUSE_BUTTON_RIGHT:
		if not camp.commandes.choix.is_empty():
			camp.commandes.aller(p, ev.shift_pressed)
	elif not clic or ev.button_index == MOUSE_BUTTON_LEFT:
		camp.centrer(p)


# --- Ce qui est choisi -------------------------------------------------------------------------

## Photographie les personnes qui n'ont pas encore de portrait : les huit premières, puis celles qui arrivent.
func _prendre_portraits() -> void:
	var qui: Array = camp.gens.gens.filter(func(p): return not _portraits.has(p.n))
	if _photo or qui.is_empty() or DisplayServer.get_name() == "headless":
		return
	_photo = true
	_portraits.merge(await camp.dessin.portraits(qui))
	_photo = false
	_montre = ""


func _portrait(p, cote: float) -> Control:
	var c := PanelContainer.new()
	c.custom_minimum_size = Vector2.ONE * cote
	c.add_theme_stylebox_override("panel", Kit.cadre(Color(0.2, 0.14, 0.1), 14, Color(OCRE, 0.55), 2))
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := TextureRect.new()
	t.texture = _portraits.get(p.n, fx.icon("groupe", int(cote * 0.5), OCRE))
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(t)
	return c


func _choix_texte(p) -> String:
	return "%s\n%s" % [camp.gens.activite(p), _charge(p)]


func _charge(p) -> String:
	return "Porte %d sur %d : %s" % [p.charge, camp.village.capacite(p.porte), Monde.GENRES[p.porte].charge] if p.charge > 0 else "Ne porte rien"


func _remplir() -> void:
	var cmd = camp.commandes
	var cle := ""
	if not cmd.choix.is_empty():
		cle = "gens " + " ".join(cmd.choix.map(func(p): return str(p.n)))
	elif not cmd.objet.is_empty():
		cle = "%s %d" % [cmd.objet.genre, cmd.objet.n]
		if cmd.objet.genre in ["batiment", "tente"]:   # la file change : le panneau se refait
			cle += " " + " ".join(camp.village.batiments[cmd.objet.n].file.map(func(e): return e.quoi))
	ordres.suivre()
	_gauche.visible = ordres.get_child_count() > 0
	if _gauche.get_combined_minimum_size() != _gauche.size:
		_ranger(_gauche)
	_milieu.visible = cle != ""
	if cle != _montre:
		_montre = cle
		_vivants = {}
		for c in _contenu.get_children():
			_contenu.remove_child(c)
			c.queue_free()
		if cmd.choix.size() == 1:
			_une(cmd.choix[0])
		elif cmd.choix.size() > 1:
			_plusieurs(cmd.choix)
		elif cle != "":
			_chose(cmd.objet)
		_ranger(_milieu)
	for l in _vivants:
		(l as Label).text = _vivants[l].call()


func _une(p) -> void:
	var r := Kit.rangee(18)
	r.add_child(_portrait(p, 124.0))
	var v := Kit.pile(4)
	v.custom_minimum_size.x = 330.0
	v.add_child(Kit.titre(24, p.nom))
	v.add_child(Kit.texte(20, "%s · %d points de vie sur %d" % ["Femme" if p.femme else "Homme", p.vie, Gens.VIE], Kit.DISCRET))
	var a := Kit.texte(22, "")
	_vivants[a] = func() -> String: return _choix_texte(p)
	v.add_child(a)
	r.add_child(v)
	_contenu.add_child(r)


func _plusieurs(qui: Array) -> void:
	var cote := 84.0 if qui.size() <= 8 else (58.0 if qui.size() <= 24 else 44.0)
	var r := GridContainer.new()
	r.columns = 8 if qui.size() <= 8 else (12 if qui.size() <= 24 else 15)
	r.add_theme_constant_override("h_separation", 8 if qui.size() <= 8 else 5)
	r.add_theme_constant_override("v_separation", 5)
	for p in qui:
		var b := _bouton("groupe", "%s\n%s" % [p.nom, "Clic : cette personne seule. Maj + clic : la retirer."], func(): pass, cote)
		b.icon = null
		var t := _portrait(p, cote)
		t.set_anchors_preset(Control.PRESET_FULL_RECT)
		b.add_child(t)
		b.pressed.connect(func():
			if Input.is_key_pressed(KEY_SHIFT):
				camp.commandes._basculer(p)
			else:
				camp.commandes.choisir([p]))
		var c := Kit.texte(18, "", Kit.IVOIRE)
		c.add_theme_color_override("font_outline_color", Color.BLACK)
		c.add_theme_constant_override("outline_size", 6)
		c.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		c.offset_left = -30.0
		c.offset_top = -27.0
		_vivants[c] = func() -> String: return str(p.charge) if p.charge > 0 else ""
		b.add_child(c)
		r.add_child(b)
	_contenu.add_child(r)
	var l := Kit.texte(20, "", Kit.DISCRET, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 460.0
	_vivants[l] = func() -> String: return _resume(qui)
	_contenu.add_child(l)


## « 3 coupent du bois, 2 sans ouvrage »
func _resume(qui: Array) -> String:
	var n := {}
	for p in qui:
		var a: String = "En route" if p.etat in ["marche", "retour", "vers"] else camp.gens.activite(p)
		n[a] = int(n.get(a, 0)) + 1
	return "%d personnes  ·  " % qui.size() + "  ·  ".join(n.keys().map(func(k): return "%s : %d" % [k, n[k]]))


func _chose(o: Dictionary) -> void:
	var r := Kit.rangee(18)
	var titre := ""
	var detail := func() -> String: return ""
	var ic := "tente"
	match o.genre:
		"tente", "batiment":
			var b: Dictionary = camp.village.batiments[o.n]
			titre = camp.village.infos(b).nom
			ic = camp.village.infos(b).icone
			detail = func() -> String: return _etat_batiment(b) if camp.village.batiments.has(b.n) else ""
		"cerf":
			var a: Dictionary = camp.monde.animal(o.n)
			titre = {"cerf": "Cerf" if a.male else "Biche", "chevre": "Bouc" if a.male else "Chèvre"}[a.espece]
			ic = "viande" if a.espece == "cerf" else "chevre"
			detail = func() -> String: return _etat_bete(a)
		_:
			titre = Monde.GENRES[o.genre].nom
			ic = {"arbre": "bois", "baies": "baies", "pierre": "pierre", "poisson": "poisson", "viande": "viande"}[o.genre]
			detail = func() -> String: return "Reste %d sur %d" % [camp.monde.gisements[o.n].reste, camp.monde.gisements[o.n].max] if camp.monde.gisements.has(o.n) else ""
	r.add_child(_icone(ic, 60, OCRE))
	var v := Kit.pile(4)
	v.add_child(Kit.titre(24, titre))
	var l := Kit.texte(22, "", Kit.DOUX)
	_vivants[l] = detail
	v.add_child(l)
	r.add_child(v)
	_contenu.add_child(r)
	if o.genre in ["tente", "batiment"] and not camp.village.batiments[o.n].file.is_empty():
		_contenu.add_child(_attente(camp.village.batiments[o.n]))


## Recherches et arrivées en cours, la première avec son avancement ; un clic l'annule et la rend.
func _attente(b: Dictionary) -> Control:
	var r := Kit.rangee(8)
	for i in b.file.size():
		var quoi: String = b.file[i].quoi
		var nom: String = "Une personne" if quoi == "personne" else Age.EVOS[quoi][0]
		r.add_child(_bouton("groupe" if quoi == "personne" else Age.EVOS[quoi][5], "%s\nClic : annuler, tout est rendu." % nom, func(): camp.village.annuler(b, i), 54.0))
		if i == 0:
			var l := Kit.texte(20, "", Kit.DOUX)
			l.custom_minimum_size.x = 250.0
			_vivants[l] = func() -> String:
				if b.file.is_empty():
					return ""
				return "%s\n%d %%  ·  encore %s" % [nom, int(b.file[0].t / camp.village.duree(b.file[0].quoi) * 100.0), Ordres.duree_texte(maxf(camp.village.duree(b.file[0].quoi) - b.file[0].t, 0.0))]
			r.add_child(l)
	return r


static func _pluriel(n: int, mot: String) -> String:
	return "%d %s%s" % [n, mot, "s" if n > 1 else ""]


func _etat_batiment(b: Dictionary) -> String:
	var v = camp.village
	if not b.fini:
		var n: int = v.occupes_au(b)
		return "En chantier : %d %%  ·  %s" % [int(b.fait * 100.0), "personne n'y travaille" if n == 0 else _pluriel(n, "personne")]
	match b.type:
		"tente": return "Loge 8 personnes. Reçoit toutes les récoltes."
		"parcelles":
			var terre := "Terre fertile" if b.fertile else "Terre pauvre : moitié moins de grain"
			var n: int = camp.gens.occupes(b.n, "cultiver")
			var phase: String = {"preparer": "champ à préparer, %d %%" % int(b.travail * 100.0), "pousse": "le grain pousse, %d %%" % int(b.travail * 100.0), "mure": "%d grain à récolter" % int(b.grain)}[b.phase]
			return "%s\n%s  ·  %d sur %d au travail" % [terre, phase.substr(0, 1).to_upper() + phase.substr(1), n, v.par_parcelle()]
		"ferme":
			var l: Array = v.betes(b)
			var n: int = camp.gens.occupes(b.n, "elever")
			var g: Array = v.rendement_ferme(b, n)
			var jeunes: int = l.filter(func(a): return not v.adulte(a)).size()
			return "%s sur %d%s  ·  %d au travail\n%d nourriture par minute%s" % [_pluriel(l.size(), "bête"), Age.FERME_PLACES, ", dont " + _pluriel(jeunes, "jeune") if jeunes > 0 else "", n, roundi(g[0] - g[1]), "" if g[1] == 0.0 else ", %d gardées pour elles" % roundi(g[1])]
		"enclos":
			var l: Array = v.betes(b)
			var prets: int = l.filter(v.privee).size()
			return "%s sur %d%s%s" % [_pluriel(l.size(), "bête"), Age.ENCLOS_PLACES, ", dont " + _pluriel(prets, "apprivoisée") if prets > 0 else "", "\nBâtissez une ferme d'élevage pour elles" if prets > 0 and v.finis("ferme").is_empty() else ""]
		"piege": return "Une chèvre est prise" if camp.commandes._dans_le_piege(b) > 0 else "Attend qu'une chèvre passe"
	return v.infos(b).sert


func _etat_bete(a: Dictionary) -> String:
	if a.espece == "cerf":
		return "%d viande une fois abattu" % int(Monde.GENRES.viande.reste)
	if not camp.village.adulte(a):
		return "Chevreau, adulte dans %s" % Ordres.duree_texte(Age.GRANDIR_S - a.age)
	if camp.village.privee(a):
		return "Apprivoisée"
	if a.lieu > 0:
		return "S'apprivoise : %d %%" % int(a.dom / Age.APPRIVOISER_S * 100.0)
	return "Sauvage  ·  %d viande, ou à capturer vivante" % Monde.VIANDE_CHEVRE


# --- À chaque image ------------------------------------------------------------------------------

func suivre(dt: float) -> void:
	_remplir_vite(dt)
	var t: String = camp.commandes.intention()
	_indice.visible = t != ""
	if t != "":
		if _indice_texte.text != t:
			_indice_texte.text = t
			_indice.reset_size()
		var m := get_viewport().get_mouse_position() + Vector2(22, 20)
		_indice.position = m.min(size - _indice.size - Vector2(8, 8))
	if _message_t > 0.0:
		_message_t -= dt
		_message.modulate.a = clampf(_message_t / 0.4, 0.0, 1.0)
		_message.visible = _message_t > 0.0
	for m in _repete:
		_repete[m] -= dt
	for f in _flottants.duplicate():
		f.t += dt
		if f.t > 1.6:
			_flottants.erase(f)
	queue_redraw()


func _remplir_vite(dt: float) -> void:
	_remplir()
	_acc -= dt
	if _acc > 0.0:
		return
	_acc = 0.12
	_carte.queue_redraw()
	var qui: Dictionary = camp.gens.a_la_tache()
	for r in _nombres:
		_nombres[r].text = Kit.nombre(camp.gens.stock[r])
		_actifs[r].text = str(qui[r]) if qui[r] > 0 else ""
	_date.text = "Jour %d  ·  %d h%s" % [camp.jour(), int(camp.heure()), "  ·  temps arrêté" if camp.pause else ""]
	var loge: int = camp.village.logements()
	_population.text = "%d / %d" % [camp.gens.gens.size(), loge]
	_population.add_theme_color_override("font_color", Kit.TEXTE if camp.gens.gens.size() < loge or loge == 8 else OCRE)
	_bulle_population.tooltip_text = "Population\n%d personnes, %d places pour dormir, %d au plus à l'Âge I" % [camp.gens.gens.size(), loge, Age.POPULATION_MAX]
	var plein: int = camp.village.plafond()
	_bulle_nourriture.tooltip_text = "Nourriture\nViande, poisson, baies, grain et lait\nLe camp sait en garder %d%s" % [plein, "" if plein > Age.RESERVE_NOURRITURE else " ; le double avec un grenier"]
	_nombres[Monde.RES_NOURRITURE].add_theme_color_override("font_color", OCRE if camp.gens.stock[Monde.RES_NOURRITURE] >= plein else Kit.TEXTE)
	_prendre_portraits()
	var o: int = camp.gens.sans_ouvrage().size()
	_oisifs.text = str(o)
	_oisifs.modulate = Color.WHITE if o == 0 else Color(1.0, 0.86, 0.62)
	for v in _vitesses:
		_vitesses[v].set_pressed_no_signal(camp.pause if v == 0.0 else not camp.pause and is_equal_approx(v, camp.vitesse))


func _draw() -> void:
	for f in _flottants:
		var p := Vector3(f.pos.x, camp.hauteur(f.pos) + 2.4 + f.t * 0.9, f.pos.y)
		if camp._cam == null or camp._cam.is_position_behind(p):
			continue
		var e: Vector2 = camp._cam.unproject_position(p)
		var a := clampf((1.6 - f.t) / 0.5, 0.0, 1.0)
		var ic: Texture2D = fx.icon({Monde.RES_NOURRITURE: "viande", Monde.RES_BOIS: "bois", Monde.RES_PIERRE: "pierre"}[f.res], 26, OCRE)
		draw_string_outline(Kit.police("fort"), e, "+%d" % f.combien, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 7, Color(0, 0, 0, a * 0.8))
		draw_string(Kit.police("fort"), e, "+%d" % f.combien, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(Kit.IVOIRE, a))
		if ic:
			draw_texture(ic, e + Vector2(44, -22), Color(1, 1, 1, a))
