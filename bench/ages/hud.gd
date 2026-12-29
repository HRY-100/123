extends Control
## Interface du camp, disposée comme le Cadran de la ville (ui/cadran.gd) aux couleurs de l'âge : les
## ordres sur le bord du disque (ordres.gd), le menu et les réserves en haut, ce qui est choisi à
## gauche, la petite carte à droite.

const Kit := preload("res://bench/ui/kit.gd")
const Monde := preload("res://bench/ages/monde.gd")
const Gens := preload("res://bench/ages/gens.gd")
const Fenetres := preload("res://bench/ages/fenetres.gd")
const Ordres := preload("res://bench/ages/ordres.gd")
const Passage := preload("res://bench/ages/passage.gd")
const Arbre := preload("res://bench/ages/arbre.gd")
const Gestion := preload("res://bench/ages/gestion_camp.gd")
const Cadran := preload("res://bench/ui/cadran.gd")
const ROCHE := preload("res://bench/accueil/ages/images/roche.jpg")
const Age := preload("res://bench/ages/age1.gd")
const Age2 := preload("res://bench/ages/age2.gd")
const Age3 := preload("res://bench/ages/age3.gd")
const Age4 := preload("res://bench/ages/age4.gd")
const Commerce := preload("res://bench/ages/commerce.gd")
const Village := preload("res://bench/ages/village.gd")
const Vapeur := preload("res://bench/ages/vapeur.gd")
const Cite := preload("res://bench/ages/cite.gd")
const Age5 := preload("res://bench/ages/age5.gd")
const Age6 := preload("res://bench/ages/age6.gd")
const Bandeau := preload("res://bench/ages/bandeau.gd")
const Repaire := preload("res://bench/ages/repaire.gd")
const Reglages := preload("res://bench/ui/reglages.gd")
const Preferences := preload("res://bench/ui/preferences.gd")
const CARTE := 172.0                  # côté de la petite carte, en unités du Cadran
const FICHE := 350.0                  # largeur de ce qui est choisi
const REFAIRE := "?"
const OCRE := Color(0.93, 0.52, 0.33)

## Ressource, icône, nom court, nom, explication.
const COMPTEURS := [[Monde.RES_NOURRITURE, "viande", "Nourriture", "Nourriture", "Viande, poisson et baies"], [Monde.RES_BOIS, "bois", "Bois", "Énergie : le bois", "Il chauffe, cuit et sert à bâtir"],
	[Monde.RES_PIERRE, "pierre", "Pierre", "Matériaux : la pierre", "Pour les outils et les abris"], ["", "echange", "Argent", "Argent", "Pas encore : pour l'instant, on échange"]]
const COMPTEUR_FER := [Monde.RES_PIERRE, "fer", "Fer", "Matériaux : le fer", "Le minerai des affleurements ; une Fonderie royale en tire deux fois plus de fer"]   # dès l'Âge V, à la place de la pierre
const COMPTEUR_CHARBON := [Monde.RES_BOIS, "charbon", "Charbon", "Énergie : le charbon", "Il fait tourner les machines, chauffe et sert à bâtir. Le bois coupé y va aussi, en charbon de bois"]   # avec la Machine à vapeur
const COMPTEUR_ACIER := [Monde.RES_PIERRE, "acier", "Acier", "Matériaux : l'acier", "Le minerai des affleurements, et les hauts fourneaux des usines sidérurgiques"]   # avec la Sidérurgie
const COMPTEUR_PETROLE := ["petrole", "petrole", "Pétrole", "Carburant : le pétrole", "Tiré des puits ou livré par contrat ; les camions en brûlent à chaque voyage"]   # avec le Moteur thermique
const COMPTEUR_OR := ["or", "or", "Or", "Or", "On en reçoit contre des poteries ou des tissus. La Monnaie, à l'Âge III, en fera des pièces"]
const PIECES := "Pièces\nPar la vente au marché, l'impôt, les caravanes et, dès l'Âge IV, les boutiques"
const PIECES_V := ". Les fabriques vous paient leur %s et leur %s"

var camp
var fx
var cadran: Cadran
var _pilules: Array = []             # en haut : menu ; réserves ; Gestion
var _menu: Button
var _b_gestion: Button
var gestion: Gestion                 # posée par camp.gd
var hauteurs := PackedFloat32Array() # du sol, 128 × 128 : la petite carte et le plan de Gestion
var _entrees: Array = []             # [icône, son nom, sa couleur, nombre, nom] de chaque réserve
var _nombres := {}
var _actifs := {}
var _camp_titre: Label
var _camp_age: Label
var _date: Label
var _population: Label
var _bulle_population: Control
var _bulle_nourriture: Control
var _bulle_or: Control
var _oisifs: Button
var _vitesses := {}
var _milieu: PanelContainer          # fiche de ce qui est choisi
var _titre: Label
var _contenu: VBoxContainer
var _cadre_carte: PanelContainer
var _carte: Control
var _fond_carte: ImageTexture
var fond_zones: ImageTexture         # les zones, un point par maille : la petite carte et le plan de Gestion
var _indice: PanelContainer
var _indice_texte: Label
var _bandeau: Bandeau                 # la crise, puis les rues que l'on refait
var _message: PanelContainer
var _message_texte: Label
var _message_t := 0.0
var _portraits := {}
var _photo := false                  # des portraits sont en train d'être pris
var _repete := {}                    # message → temps avant de pouvoir le redire
var _montre := ""                    # ce que la fiche affiche déjà ; REFAIRE : à refaire, ou à fermer si plus rien n'est choisi
var _vivants := {}                   # étiquettes mises à jour sans tout refaire
var _vies := {}                      # barre d'un blessé → [personne, longueur]
var _acc := 0.0
var _sous := 0.0                      # bas des pastilles du haut
var a_droite := 0.0                   # place prise au bord par le panneau de l'environnement de test : la petite carte se range à côté
var _flottants: Array = []           # « +10 » qui montent au-dessus de la tente
var pause: Fenetres.Pause
var aide: Fenetres.Aide
var arbre: Arbre
var nouvel_age: Fenetres.NouvelAge     # ce que le passage a changé
var ordres := Ordres.new()
var reglages: Reglages


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = Kit.theme()
	cadran = Cadran.new(fx)
	if Kit.age == 1:
		cadran.matiere(ROCHE, 1.0)
	add_child(cadran)
	ordres.camp = camp
	ordres.hud = self
	ordres.cadran = cadran
	ordres.monter()
	_haut()
	_temps()
	_coins()
	_fiche()
	_petite_carte()
	_messages()
	add_child(gestion.hote())
	_fenetres()
	_peindre_carte()
	cadran.resized.connect(_disposer)
	_disposer()
	cadran.lever()


func _panneau(ancre: Vector2, marge := 14) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Kit.cadre(Color(Kit.FOND, 0.92), 24, Color(Kit.LIMBE, 0.2), marge))
	_ancrer(p, ancre)
	add_child(p)
	return p


func _ancrer(p: Control, ancre: Vector2) -> void:
	p.anchor_left = ancre.x
	p.anchor_right = ancre.x
	p.anchor_top = ancre.y
	p.anchor_bottom = ancre.y
	p.grow_horizontal = [Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN][int(ancre.x * 2.0)]
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN if ancre.y > 0.5 else Control.GROW_DIRECTION_END


## Pose un panneau à cette distance de son ancre, à la taille de son contenu.
static func _poser(p: Control, ici: Vector2) -> void:
	p.offset_left = ici.x
	p.offset_right = ici.x
	p.offset_top = ici.y
	p.offset_bottom = ici.y


func _icone(nom: String, taille: int, col := Kit.TEXTE) -> TextureRect:
	var t := TextureRect.new()
	t.texture = fx.icon(nom, taille, col)
	t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _bouton(icone: String, aide_: String, action: Callable, cote := 60.0) -> Button:
	var b := Kit.bouton("", action, cote, cote)
	b.icon = fx.icon(icone, int(cote * 0.5), Color.WHITE)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.tooltip_text = aide_
	b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(st, Kit.cadre({"normal": Color(Kit.BOUTON, 0.9), "hover": Color(Kit.LIMBE, 0.16), "disabled": Color(Kit.BOUTON, 0.5)}.get(st, Kit.CHOISI), 16, Color(Kit.LIMBE, 0.18 if st != "hover" else 0.5), 4))
	return b


## Bouton rond d'un coin ou d'une pastille.
func _rond(icone: String, nom: String, touche: String, action: Callable, a_gauche := false) -> Button:
	var b := Kit.bouton("", action, 0.0, 0.0)
	b.focus_mode = Control.FOCUS_NONE
	return cadran.rond(b, icone, nom, touche, a_gauche)


# --- En haut ---------------------------------------------------------------------------------

func _haut() -> void:
	for i in 3:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", Cadran.cadre_pilule())
		_ancrer(p, Vector2(i * 0.5, 0.0))
		add_child(p)
		_pilules.append(p)
	var g := Kit.rangee(14)
	_pilules[0].add_child(g)
	_menu = _rond("menu", "Menu", "F10", ouvrir_pause)
	g.add_child(_menu)
	var v := Kit.pile(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	g.add_child(v)
	_camp_titre = Kit.titre(25, camp.nom if camp.nom != "" else _maj(camp.village.le_lieu()))   # le nom choisi sur la planète
	_camp_age = Kit.texte(23, "Âge %s · %s" % [Kit.ROMAINS[Kit.age], Kit.NOMS[Kit.age]], Kit.DISCRET)
	v.add_child(_camp_titre)
	v.add_child(_camp_age)
	g.add_child(_vide(14))
	var m := Kit.rangee(26)
	_pilules[1].add_child(m)
	m.add_child(_vide(1))
	for c in _compteurs():
		var n := _entree(m, c[1], c[2], c[0] != "")
		var r: Control = _entrees[-1][5]
		r.tooltip_text = "%s\n%s" % [c[3], c[4]]
		n.text = "0" if c[0] != "" else "–"
		if c[0] != "":
			_nombres[c[0]] = n
			_actifs[c[0]] = [_entrees[-1][4], c[2], _entrees[-1]]
		if c[0] == "or":
			_bulle_or = r
		if c[0] == Monde.RES_NOURRITURE:
			_bulle_nourriture = r
	if _nombres.has("petrole"):
		_actifs.petrole[2][5].visible = camp.village.sait("6A5")
	_population = _entree(m, "home", "Personnes", true)
	_bulle_population = _entrees[-1][5]
	m.add_child(_vide(1))
	_b_gestion = _rond("gestion", "Gestion", "G", func(): gestion.ouvrir(), true)
	_pilules[2].add_child(_b_gestion)


## Les réserves montrées en haut, dans l'ordre.
func _compteurs() -> Array:
	if camp.village.age == 1:
		return COMPTEURS
	return [COMPTEURS[0], COMPTEUR_CHARBON if Village.charbon else COMPTEURS[1], (COMPTEUR_ACIER if Village.acier else COMPTEUR_FER) if Village.fer else COMPTEURS[2]] + ([COMPTEUR_PETROLE] if camp.village.age >= 6 else []) + [COMPTEUR_OR]


## La Machine à vapeur, la Sidérurgie ou le Moteur thermique vient d'être connu : le compteur change de nom et de signe.
func _renommer() -> void:
	for c in _compteurs():
		if _actifs.has(c[0]) and c[0] != "or":
			var e: Array = _actifs[c[0]][2]
			e[1] = c[1]
			_actifs[c[0]][1] = c[2]
			e[5].tooltip_text = "%s\n%s" % [c[3], c[4]]
			(e[0] as TextureRect).texture = fx.icon(c[1], roundi(e[0].custom_minimum_size.y), e[2])
	if _actifs.has("petrole"):
		_actifs.petrole[2][5].visible = camp.village.sait("6A5")


func _entree(m: Control, icone: String, nom: String, vive: bool) -> Label:
	var r := Kit.rangee(9)
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	m.add_child(r)
	var col := Kit.LIMBE if vive else Kit.DISCRET
	var ic := _icone(icone, 34, col)
	r.add_child(ic)
	var v := Kit.pile(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(v)
	var n := Kit.texte(28, "", Kit.TEXTE if vive else Kit.DISCRET)
	n.add_theme_font_override("font", Kit.police("fort"))
	var l := Kit.texte(20, nom, Kit.DISCRET)
	v.add_child(n)
	v.add_child(l)
	_entrees.append([ic, icone, col, n, l, r])
	return n


func _vide(l: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.x = l
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


# --- Sur le disque et dans les coins ------------------------------------------------------------

func _temps() -> void:
	_date = Kit.texte(23, "")
	_date.add_theme_font_override("font", Kit.police("fort"))
	_date.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_date.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cadran.temps.add_child(_date)
	var r := Kit.rangee(4)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cadran.temps.add_child(r)
	var groupe := ButtonGroup.new()
	for v in [0.0] + camp.VITESSES:
		var b := Kit.bouton("" if v == 0.0 else "×%d" % int(v), func():
			if v == 0.0:
				camp.pause = not camp.pause
			else:
				camp.regler_vitesse(v), 0.0, 0.0)
		b.tooltip_text = "Arrêter le temps (P)" if v == 0.0 else "Vitesse ×%d (F%d)" % [int(v), camp.VITESSES.find(v) + 1]
		b.focus_mode = Control.FOCUS_NONE
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for st in ["normal", "hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(st, Kit.cadre({"normal": Kit.RIEN, "hover": Color(Kit.LIMBE, 0.1)}.get(st, Kit.CHOISI), 22, Kit.RIEN, 0))
		b.add_theme_color_override("font_pressed_color", Kit.LIMBE)
		b.toggle_mode = true
		b.button_group = groupe
		_vitesses[v] = b
		r.add_child(b)


func _coins() -> void:
	var g := cadran.coin(false)
	_oisifs = _rond("oisif", "Personnes sans ouvrage", ":", func(): camp.commandes.oisif(Input.is_key_pressed(KEY_SHIFT)))
	g.add_child(_oisifs)
	g.add_child(_rond(camp.village.forme("tente").icone, _maj(camp.village.maison()), "H", func(): camp.commandes.tente()))
	var d := cadran.coin(true)
	d.add_child(_rond("evolutions", Fenetres.dire_age("Arbre de l'Âge I"), "T", ouvrir_arbre, true))
	d.add_child(_rond("clavier", "Toutes les commandes", "", func(): aide.ouvrir(), true))


func _fiche() -> void:
	var p := cadran.panneau("", false, FICHE)
	_milieu = p.cadre
	_titre = p.titre
	_contenu = p.boite
	add_child(_milieu)


func _petite_carte() -> void:
	_cadre_carte = PanelContainer.new()
	_cadre_carte.add_theme_stylebox_override("panel", Kit.cadre(Color(Kit.FOND, 0.9), 26, Color(Kit.LIMBE, 0.2), 11))
	_ancrer(_cadre_carte, Vector2(1, 0))
	_cadre_carte.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_cadre_carte)
	_carte = Control.new()
	_carte.clip_contents = true
	_carte.draw.connect(_dessiner_carte)
	_carte.gui_input.connect(_sur_la_carte)
	_cadre_carte.add_child(_carte)


## Place et taille de chaque élément selon la fenêtre ; ui/echelle.gd garantit au moins 1200 × 760.
func _disposer() -> void:
	if cadran.size.x < 10.0:
		return
	cadran.ranger()
	var e: float = cadran.e
	for l in [[_camp_titre, 17.0], [_camp_age, 14.5], [_date, 15.5]]:
		(l[0] as Label).add_theme_font_size_override("font_size", roundi(l[1] * e))
	for x in _entrees:
		(x[0] as TextureRect).texture = fx.icon(x[1], roundi(24.0 * e), x[2])
		(x[3] as Label).add_theme_font_size_override("font_size", roundi(19.0 * e))
		(x[4] as Label).add_theme_font_size_override("font_size", roundi(13.5 * e))
		(x[3] as Label).custom_minimum_size.x = 76.0 * e
	_date.custom_minimum_size.x = 170.0 * e
	for v in _vitesses:
		var b: Button = _vitesses[v]
		b.custom_minimum_size = Vector2(47.0, 44.0) * e
		b.add_theme_font_size_override("font_size", roundi(16.0 * e))
		if v == 0.0:
			b.icon = fx.icon("pause", roundi(18.0 * e), Color.WHITE)
	cadran.taille_ronde(_menu)
	cadran.taille_ronde(_b_gestion)
	var marge := 14.0 * e
	var hp := 0.0
	for p: PanelContainer in _pilules:
		hp = maxf(hp, p.get_combined_minimum_size().y)
	for i in _pilules.size():
		var p: PanelContainer = _pilules[i]
		_poser(p, Vector2([marge, 0.0, -marge][i], marge))
		p.offset_bottom = marge + hp
	_message_texte.add_theme_font_size_override("font_size", roundi(16.0 * e))
	_bandeau.tailler(e)
	_sous = marge + hp + 10.0
	_ranger_bandeau()
	_carte.custom_minimum_size = Vector2.ONE * CARTE * e
	_cadre_carte.reset_size()
	_poser(_cadre_carte, Vector2(-16.0 * e - a_droite, minf(cadran.haut_options(size.x - (CARTE + 24.0) * e - a_droite), cadran.haut_coin(true)) - 12.0 * e))


## Le bandeau sous la pastille du milieu, et le message sous lui.
func _ranger_bandeau() -> void:
	_bandeau.suivre()
	_poser(_bandeau, Vector2(0, _sous))
	_message.set_meta("coin", Vector2(0, _sous + (_bandeau.get_combined_minimum_size().y + 8.0 if _bandeau.visible else 0.0)))
	_poser(_message, _message.get_meta("coin"))


func _messages() -> void:
	_bandeau = Bandeau.new(camp, self)
	_ancrer(_bandeau, Vector2(0.5, 0))
	add_child(_bandeau)
	_indice = _panneau(Vector2.ZERO, 9)
	_indice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_indice_texte = Kit.texte(20, "")
	_indice.add_child(_indice_texte)
	_indice.visible = false
	_message = _panneau(Vector2(0.5, 0), 14)
	_message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_message_texte = Kit.texte(23, "")
	_message_texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.add_child(_message_texte)
	_message.visible = false


func dire(t: String, duree := 0.0) -> void:
	_message_texte.text = t
	_message.reset_size()
	_poser(_message, _message.get_meta("coin", Vector2.ZERO))
	_message.visible = true
	_message.modulate.a = 1.0
	_message_t = duree if duree > 0.0 else 2.4 + t.length() / 35.0


func accueillir() -> void:
	if camp.village.monte():
		return
	var plus: Dictionary = camp.village.charrette.get("vivres", {})
	dire("Huit personnes arrivent. L'une d'elles tire une charrette : elle porte de quoi bâtir la grande tente%s.\nChoisissez-les au rectangle, prenez Bâtir (B), puis Grande tente, et posez-la où vous voulez.\nClic droit : marcher, ou récolter un arbre, un buisson, une pierre, un cerf, du poisson." % (", et %s" % Ordres.prix_texte(plus) if not plus.is_empty() else ""), 16.0)


## Le même message ne revient pas sans arrêt.
func _dire_une_fois(t: String, attente := 25.0) -> void:
	if float(_repete.get(t, 0.0)) <= 0.0:
		dire(t)
	_repete[t] = attente


func evenement(quoi: String, d: Dictionary) -> void:
	match quoi:
		"depot":
			for f in _flottants:   # plusieurs dépôts presque ensemble : un seul nombre
				if f.res == d.res and f.t < 0.7 and f.combien > 0:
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
			var v = camp.village
			var conseil := "Bâtissez %s." % v.un_grenier() if v.finis("grenier").is_empty() else "Menez une route %s." % v.au_grenier() if v.actifs("grenier").is_empty() else ("Cherchez les techniques de stockage." if v.age > 1 and not v.sait("2A3") else "Le reste est perdu.")
			_dire_une_fois("%s ne sait garder que %s de nourriture. %s" % [_maj(v.le_lieu()), Kit.nombre(v.plafond()), conseil])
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
			var ou: String = camp.village.le_lieu()
			dire("%s : %s." % [_pret(d.p.arme), d.p.nom] if d.p.arme != "" else ("%s rejoint %s." % [d.p.nom, ou] if d.nb == 1 else "%s et les siens rejoignent %s : %d personnes." % [d.p.nom, ou, d.nb]))
			_montre = REFAIRE
		"raid":
			var fer: int = camp.combat.pillards.filter(func(x): return x.armure and not x.garde).size()
			var et := ", dont %d en armure" % fer if fer > 0 else ""
			if d.canons > 0:
				et += (", avec un canon" if d.canons == 1 else ", avec %d canons" % d.canons)
			if d.get("fusils", 0) > 0:
				et += " et %s" % _pluriel(d.fusils, "fusil")
			if d.grand:
				dire("Grand raid ! %d pillards arrivent %s%s.\nIls viennent abattre %s : défendez-l%s." % [d.nb, d.cote, et, camp.village.maison(), "a" if camp.village.maison().begins_with("la ") else "e"], 9.0)
			else:
				dire("Raid ! %d pillards arrivent %s%s.\nIls viennent %sprendre vos réserves." % [d.nb, d.cote, et, ("de leur fort " if camp.combat.repaire.pierre else "de leur repaire ") if d.repaire else ""], 7.0)
		"canon" when d.has("x"):   # ceux des pillards
			var au_mur: bool = d.x.mur > 0
			_dire_une_fois("Les pillards bombardent %s, hors de portée de ses tirs.\nAllez à leurs canons : leurs servants se battent mal." % ("le rempart" if au_mur else camp.village.chateaux.le_nom()), 60.0)
		"chateau_tombe":
			dire("%s est en ruine : ceux qui s'y abritaient sont dehors.\nClic droit sur ses murs avec des travailleurs pour finir de les rebâtir : rien n'est à repayer." % _maj(camp.village.chateaux.le_nom()), 10.0)
			_montre = REFAIRE
		"reserve":   # au début d'un raid, à la suite de son annonce
			var qui := "1 réserviste prend les armes et se range" if d.qui.size() == 1 else "%d réservistes prennent les armes et se rangent" % d.qui.size()
			dire("%s%s devant le fort." % [_message_texte.text + "\n" if d.raid else "", qui], 9.0 if d.raid else 5.0)
			_montre = REFAIRE
		"reserve_rentre":
			_montre = REFAIRE
		"raid_fini" when not d.get("grand", false) or camp.village.crise.genre != "pillards":   # « crise_finie » le dira
			dire(_fin_du_raid(d), 7.0)
		"crise":
			var c: Dictionary = Age4.CRISES[d.genre]
			dire("%s. %s\n%s" % [c.nom, c.dit, c.faire], 10.0)
			_montre = REFAIRE
		"crise_finie":
			var nom: String = Age4.CRISES[d.genre].nom
			dire("%s : la cité a tenu.\nLa recherche va à son terme." % nom if d.tenue else "%s : la cité n'a pas tenu.\nLa recherche s'arrête et son prix est rendu. Relancez-la quand vous serez prêts." % nom, 9.0)
			_montre = REFAIRE
		"rue_refaite":
			if d.reste == 0:
				dire("Toute la ville est refaite.", 5.0)
			_montre = REFAIRE
		"vol":
			_flottants.append({"combien": -d.combien, "res": d.res, "t": 0.0, "pos": d.x.pos})
			_dire_une_fois("Les pillards se servent dans vos réserves.", 30.0)
		"breche":
			dire("Les pillards ont ouvert une brèche dans %s." % ("le rempart" if camp.village.forme("palissade").nom == "Rempart" else "la palissade"))
		"repaire_breche":
			var ou := "fort" if camp.combat.repaire.pierre else "repaire"
			dire(("Une brèche est ouverte dans le %s : vos combattants peuvent entrer." if d.m.type != "porte" else "La porte du %s est abattue : vos combattants peuvent entrer.") % ou, 5.0)
			_montre = REFAIRE
		"repaire_detruit":
			dire("Le %s des pillards est détruit.\nPlus aucun raid ne viendra." % ("fort" if camp.combat.repaire.pierre else "repaire"), 9.0)
			_montre = REFAIRE
		"repaire_refait":
			var ici: String = camp.combat.du_cote(camp.combat.repaire.pos)
			if camp.combat.repaire.retranche:
				dire("Les pillards ont retranché leur fort, %s, et leurs gardes ont des fusils.\nSeuls la bombarde et le canon entament ces murs." % ici, 9.0)
				_montre = REFAIRE
				return
			dire("Les pillards ont donné des bastions à leur fort, %s.\nSeuls la bombarde et le canon entament ces murs, trois fois moins vite que la pierre." % ici if camp.combat.repaire.bastion else "Les pillards ont rebâti leur repaire en pierre, %s.\nSeule la bombarde perce ces murs." % ici, 9.0)
			_montre = REFAIRE
		"mort":
			dire("%s est mort%s au combat." % [d.p.nom, "e" if d.p.femme else ""])
			_montre = REFAIRE
		"bati" when Age3.LOGIS.has(d.b.type) or d.b.get("chez", 0) > 0:   # « installe » le dira
			_montre = REFAIRE
		"bati" when d.b.n == 0:
			dire("La grande tente est debout. Elle reçoit les récoltes et on y cherche les premières techniques (H).\nUn bâtiment ne sert que si une route le touche : tracez-les depuis celle de la grande tente (C).", 12.0)
			if camp.commandes.objet.get("genre", "") == "batiment" and camp.commandes.objet.n == 0:
				camp.commandes.objet = {"genre": "tente", "n": 0}
			_montre = REFAIRE
		"sans_materiaux":
			_dire_une_fois("Les matériaux de la grande tente sont sur la charrette.\nChoisissez une personne, clic droit sur la charrette, puis clic droit sur le chantier.")
		"bati":
			dire("%s : terminé%s." % [camp.village.infos(d.b).nom, "" if camp.village.en_service(d.b) else ", mais inactif car " + _faute(d.b)])
			_montre = REFAIRE
		"zone":
			_peindre_zones()
			_montre = REFAIRE
		"zone_ouverte":
			dire("%s : ouverte.\nTracez-la le long d'une route (V) : les bâtiments y poussent seuls.\nVides, ils ne servent à rien : les personnes sans ouvrage s'y installent, ou celles que vous y envoyez d'un clic droit.\n%s." % [Age3.ZONES[d.type].nom, Age3.ZONES[d.type].sert], 9.0)
		"zone_pleine":
			dire("%s : pas de bâtiment vide pour %s. %s" % [Age3.ZONES[d.type].nom, _pluriel(d.nb, "personne"),
				"D'autres sortent bientôt de terre." if not camp.village.zones.libres(d.type).is_empty() else "Agrandissez-la, ou menez-y une route."])
		"part_seul":
			if float(_repete.get(quoi, 0.0)) <= 0.0:
				dire("%s n'avait rien à faire et va s'installer : %s." % [d.p.nom, str(Age3.ZONES[d.type].nom).to_lower()])
			_repete[quoi] = 25.0
		"installe":
			dire("%s s'installe avec sa famille : %s. Un clic sur %s pour suivre sa vie." % [d.p.nom, str(camp.village.infos(d.b).nom).to_lower(), "elle" if d.p.femme else "lui"])
			_portraits.erase(d.p.n)
			_montre = REFAIRE
		"demenage":
			dire("%s et sa famille quittent les champs pour une %s.\nMoins de fermes suffisent à nourrir la ville." % [d.p.nom, str(camp.village.infos(d.b).nom).to_lower()])
			_portraits.erase(d.p.n)
			_montre = REFAIRE
		"reserve_vend":
			dire("Les récoltes ne suffisent plus : le marché achète de la nourriture à votre réserve.\n%d pièces les %d ; il vous en laisse %s." % [int(Age3.VALEUR), Age3.LOT, Village.milliers(camp.village.zones.garde)])
		"heritier":
			dire("%s prend la suite dans la maison de famille." % d.p.nom)
			_montre = REFAIRE
		"aide":
			dire("%s viennent donner un coup de main pendant %d jours." % [_pluriel(d.qui.size(), "habitant"), int(Age3.COUP_DE_MAIN_J)], 5.0)
		"aide_finie":
			dire("Le coup de main est fini : %s chez %s." % [_pluriel(d.nb, "habitant") + (" rentrent" if d.nb > 1 else " rentre"), "eux" if d.nb > 1 else "soi"])
			_montre = REFAIRE
		"pouvoir":
			dire({"appel": "Appel aux familles : deux fois plus d'arrivées pendant %d jours." % int(Age3.APPEL_J),
				"foire": "La foire est ouverte pour %d jours : chaque vente rapporte deux fois plus.\nUne caravane de chaque cité connue est en route." % int(Age4.FOIRE_J),
				"commande": "Grande commande : pendant %d jours, tout ce qui se fabrique se fait deux fois plus vite,\net prend deux fois plus de matières." % int(Age5.GRANDE_J),
				"projet": "Grand projet lancé : la prochaine recherche prendra deux fois moins de temps."}.get(d.quoi,
				"Grande moisson : %s, %s." % [_pluriel(d.champs, "champ récolté").replace("champ récoltés", "champs récoltés"), "+ %d dans la réserve" % d.garde if camp.village.zones.en_nature() else "+ %s pièces" % Village.milliers(d.get("or", 0))]), 5.0)
			_montre = REFAIRE
		"route":
			if not d.perdus.is_empty():
				dire("Plus de route jusqu%s : %s. %s." % ["'" + camp.village.a_la_maison(), camp.village.liste(d.perdus), "Inactif" if d.perdus.size() == 1 else "Inactifs"])
			elif not d.gagnes.is_empty():
				dire("En service : %s." % camp.village.liste(d.gagnes))
		"inactif":
			_dire_une_fois("%s : inactif, %s." % [camp.village.infos(d.b).nom, _faute(d.b)], 8.0)
		"acquis":
			var note: String = camp.village.note(d.code)
			if d.code == "5A1":
				var nb: int = camp.village.royaume.charbon.size()
				note = ("Pas de charbon sur cette terre : un contrat %s le remplacera." % camp.village.a_la_halle() if nb == 0 else ("1 gisement de charbon est marqué sur la carte." if nb == 1 else "%d gisements de charbon sont marqués sur la carte." % nb)) + "\n" + note
			elif d.code == "6A5":
				var nb: int = camp.village.royaume.petrole.size()
				note = "Pas de pétrole sur cette terre : un contrat %s le remplacera." % camp.village.a_la_halle() if nb == 0 else ("1 gisement de pétrole est marqué" if nb == 1 else "%d gisements de pétrole sont marqués" % nb) + " sur la carte."
			if d.code in ["6A1", "6A2", "6A5"]:
				_renommer()
			_montre = REFAIRE   # la fiche ouverte montre ce que cela change
			dire("Acquis : %s\n%s%s" % [Age2.EVOLUTIONS[d.code][0], Age2.EVOLUTIONS[d.code][4], "\n" + note if note != "" else ""], 6.0)
		"caravane" when d.c.genre == "explorateur":
			dire("L'explorateur part à la recherche d'une région et de son port.")
			_montre = REFAIRE
		"region":
			dire("L'explorateur est de retour : la région de %s est sur vos cartes, à %d jours de mer.\n%s" % [_cite(d.vers), int(Cite.ville(d.vers)[2]), "Un galion peut aller dans son port." if camp.village.sait("5B2") else "Il faut la Construction navale pour y envoyer des galions."], 7.0)
			_montre = REFAIRE
		"emprunt":
			_flottants.append({"combien": d["or"], "res": "or", "t": 0.0, "pos": camp.village.finis("banque")[0].pos})
			dire("La banque vous prête %s pièces.\nVous en rendrez %s en %d jours, prises dans la caisse." % [Village.milliers(d["or"]), Village.milliers(d.du), int(Age5.RENDRE_J)], 6.0)
			_montre = REFAIRE
		"emprunt_rendu":
			dire("L'emprunt est rendu : la banque peut prêter de nouveau.")
			_montre = REFAIRE
		"caravane" when d.c.genre == "galion":
			dire("Un galion est prêt : il va et vient seul entre le grand arsenal naval et %s." % _cite(d.c.vers))
			_montre = REFAIRE
		"caravane" when d.c.genre == "camion":
			dire("Un camion est prêt : il va et vient seul entre l'usine mécanique et %s." % _cite(d.c.vers))
			_montre = REFAIRE
		"caravane" when d.c.genre == "train":
			dire("Un train est à quai : il va et vient seul entre la gare et %s." % _cite(d.c.vers))
			_montre = REFAIRE
		"mine_ouverte":
			dire("Le charbon ouvre deux chantiers : la Manufacture royale peut laisser la place à l'usine sidérurgique,\net la centrale électrique peut se bâtir.", 7.0)
			_montre = REFAIRE
		"machines_froides":
			_dire_une_fois("Plus de charbon pour les machines : elles s'arrêtent, et l'on travaille à la main.\nVous en gardez %s pour vous." % Village.milliers(camp.village.industrie.garde), 60.0)
		"sans_voie":
			dire("Aucune voie ferrée ne trouve de passage d'ici au bord de la carte : bâtissez la gare ailleurs.", 6.0)
		"caravane":
			dire(("Un navire est prêt : il va et vient seul entre son quai et %s." if d.c.navire else "Une caravane est prête : elle va et vient seule entre le marché et %s.") % _cite(d.c.vers))
			_montre = REFAIRE
		"caravane_rentree":
			_flottants.append({"combien": d["or"], "res": "or", "t": 0.0, "pos": d.c.pos})
			if d.get("voyageurs", 0) > 0:
				_dire_une_fois("Le train arrive de %s : %s." % [_cite(d.c.vers), "un voyageur s'installe en ville" if d.voyageurs == 1 else "%d voyageurs s'installent en ville" % d.voyageurs], 60.0)
			_montre = REFAIRE
		"caravane_partie":
			_dire_une_fois({"camion": "Plus d'usine mécanique : ses camions s'en vont.", "train": "Plus de gare : son train s'en va."}.get(d.c.genre, "Plus de quai : les navires s'en vont." if d.c.navire else "Plus de marché : les caravanes s'en vont."))
		"halle":
			dire("Le marché devient %s, le monument du commerce." % camp.village.la_halle(), 5.0)
			_montre = REFAIRE
		"grande_finie":
			dire("La Grande commande est livrée : les ateliers reprennent leur rythme ordinaire.")
			_montre = REFAIRE
		"foire_finie":
			dire("La foire est finie : les prix redeviennent ordinaires.")
			_montre = REFAIRE
		"caravane_foire":
			_flottants.append({"combien": d["or"], "res": "or", "t": 0.0, "pos": d.c.pos})
			dire("La caravane de %s arrive à la foire : elle achète pour %d pièces." % [_cite(d.c.vers), d["or"]])
		"commande":
			dire("Un marchand de passage attend devant %s.\nIl cherche %s et en donne %s pièces, %d fois le prix du marché. Il attend %d jours." % [camp.village.la_halle(), _demande(d.o), Village.milliers(d.o.prix), Age4.COMMANDE_FOIS, int(Age4.COMMANDE_J)], 8.0)
		"commande_livree":
			_flottants.append({"combien": int(d.o.prix), "res": "or", "t": 0.0, "pos": camp.village.finis("halle")[0].pos})
			dire("Commande livrée : %s, contre %s pièces." % [_demande(d.o), Village.milliers(d.o.prix)])
		"commande_perdue":
			dire("Le marchand n'attend plus : il repart sans %s." % _demande(d.o))
		"contrat":
			dire("Contrat signé : %d %s chaque jour, contre %s pièces." % [camp.village.contrats.combien(), Village.nom_res(d.res), Village.milliers(camp.village.contrats.prix(d.res))] if d.signe else "Contrat rompu : plus de convois de %s." % Village.nom_res(d.res))
		"contrats_finis":
			dire("%s n'est plus là : les contrats sont rompus." % _maj(camp.village.la_halle()))
		"livraison":
			_flottants.append({"combien": d.nb, "res": d.res, "t": 0.0, "pos": d.c.pos})
			_flottants.append({"combien": -d["or"], "res": "or", "t": 0.0, "pos": camp.village.finis("halle")[0].pos})
		"livraison_refusee":
			_dire_une_fois("Un convoi de %s repart avec son chargement : %s." % [Village.nom_res(d.res), d.raison])
		"alliance":
			dire("Alliance avec %s : %d défenseurs viendront à chaque raid, et la taxe disparaît." % [_cite(d.vers), Age3.RENFORTS], 6.0)
			_montre = REFAIRE
		"renforts":
			dire("%s envoie %d défenseurs : ils sont à vos ordres jusqu'à la fin du raid." % [_cite(d.vers), d.nb], 6.0)
		"quitte":
			_montre = REFAIRE
		"bateau":
			dire("Un bateau est prêt : clic droit sur des poissons pour le prendre au camp de pêche.")
			_montre = REFAIRE
		"chariot":
			dire("Un chariot est prêt : choisissez une personne, puis clic droit sur la menuiserie.")
			_montre = REFAIRE
		"echange":
			dire("Échange fait : + %d %s." % [d.garde, camp.village.nom_res(d.res, d.garde)])
		"attelage":
			dire("%s mène un chariot : %d charges à la fois." % [d.p.nom, camp.village.charges()] if d.p.chariot else "%s a rendu son chariot." % d.p.nom)
		"sans_chariot":
			dire("Il n'y a plus de chariot ici.")
		"equipe":
			dire({"pompiers": "Les pompiers sont à la caserne : ils partent seuls à chaque incendie.", "police": "La police est au commissariat : elle patrouille, et court après les voleurs.",
				"hopital": "Les ambulances sont à l'hôpital : elles partent seules chercher les malades.", "eboueurs": "Les éboueurs sont à la décharge : ils font la tournée des rues."}[d.k] + "\nChoisissez-les pour leur donner un ordre, d'un clic droit.", 6.0)
			_montre = REFAIRE
		"incident":
			var chez := str(camp.village.infos(d.b).nom).to_lower()
			dire("%s : %s.\n%s" % [Age6.INCIDENTS[d.i.genre].nom, chez, {"pompiers": "Les pompiers partent.", "police": "La police y court.", "hopital": "L'ambulance part."}[d.k] if d.vient else "Personne ne peut venir : il faut %s en service." % {"pompiers": "une caserne de pompiers", "police": "un commissariat", "hopital": "un hôpital"}[d.k]], 6.0)
			_montre = REFAIRE
		"incident_regle":
			_dire_une_fois({"incendie": "L'incendie est éteint.", "vol": "Le voleur est arrêté : rien n'a été pris.", "malaise": "Le malade est soigné ; l'ambulance le ramène à l'hôpital."}[d.i.genre], 6.0)
			_montre = REFAIRE
		"incident_manque":
			var nom: String = _maj(str(camp.village.infos(d.b).nom).to_lower())
			if d.i.genre == "vol":
				_flottants.append({"combien": -d["or"], "res": "or", "t": 0.0, "pos": d.b.pos})
			dire({"incendie": "%s : le feu a gagné, il n'en reste que la moitié debout.\nVos ouvriers iront rebâtir, sans rien repayer." % nom, "vol": "Le voleur s'est enfui avec %s pièces." % Village.milliers(d["or"]), "malaise": "Personne n'est venu à temps : la famille a perdu l'un des siens."}[d.i.genre], 7.0)
			_montre = REFAIRE
		"brule", "soigne":
			_montre = REFAIRE
		"sans_bateau":
			_dire_une_fois("%s : ce banc est trop loin de la rive, il faut un bateau libre dans un camp de pêche proche." % d.p.nom, 12.0)


## Pourquoi il est inactif ; (C) quand une route suffit.
func _faute(b: Dictionary) -> String:
	return camp.village.defaut(b) + (" (C)" if not b.route else "")


## « Défenseur prêt », « Infanterie lourde prête »
func _pret(arme: String) -> String:
	return "%s prêt%s" % [camp.village.nom(arme), "e" if Age3.SOLDATS.has(arme) or arme == "bombarde" else ""]


static func _cite(vers: String) -> String:
	return Cite.ville(vers)[0]


## Ce que le raid laisse : ceux qui sont tombés, et ce qui manque.
func _fin_du_raid(d: Dictionary) -> String:
	var l := []
	if d.tues > 0:
		l.append("%s sur %d %s" % [_pluriel(d.tues, "pillard"), d.nb, "est tombé" if d.tues == 1 else "sont tombés"])
	if d.morts > 0:
		l.append("%s a perdu %s" % [camp.village.le_lieu(), _pluriel(d.morts, "personne")])
	if not d.perdu.is_empty():
		l.append("ils ont emporté " + " et ".join(d.perdu.keys().map(func(r): return "%d %s" % [d.perdu[r], camp.village.nom_res(r, d.perdu[r])])))
	return ("Raid repoussé" if d.perdu.is_empty() else "Le raid est fini") + (" : " + ", ".join(l) if not l.is_empty() else "") + "."


# --- Fenêtres --------------------------------------------------------------------------------

func _fenetres() -> void:
	reglages = Reglages.new(func(k, x): return Preferences.lire(camp.cfg, k, x), func(k, x):
		camp.cfg.set_value("jeu", k, x)
		camp.cfg.save(Preferences.chemin)
		camp.regler())
	aide = Fenetres.Aide.new()
	nouvel_age = Fenetres.NouvelAge.new()
	pause = Fenetres.Pause.new([["Reprendre", func(): pause.fermer()], ["Enregistrer", _enregistrer], ["Paramètres", func(): reglages.ouvrir()],
		[Fenetres.dire_age("Arbre de l'Âge I"), ouvrir_arbre], ["Commandes", func(): aide.ouvrir()]] + ([["Retour à la planète", func(): pause.fermer(); camp.retour_planete()]] if camp._ville_de_planete() else []) + [["Retour à l'accueil", func(): camp.quitter_vers_accueil()]])
	arbre = Arbre.new()
	arbre.camp = camp
	for f in [pause, reglages, aide, arbre, nouvel_age]:
		f.fx = fx
		add_child(f)


func _enregistrer() -> void:
	pause.fermer()
	var e := "enregistrée" if camp.village.age >= 3 else "enregistré"
	dire("%s %s." % [_maj(camp.village.lieu()), e] if camp.enregistrer() else "%s n'a pas pu être %s." % [_maj(camp.village.le_lieu()), e])


func ouvrir_pause() -> void:
	pause.ouvrir()


func ouvrir_arbre() -> void:
	arbre.montrer()
	arbre.ouvrir()


func fenetre_ouverte() -> bool:
	return pause.visible or reglages.visible or aide.visible or arbre.visible or nouvel_age.visible or gestion.ouverte() \
		or (camp.panneau_essai != null and camp.panneau_essai.fenetre.visible)


# --- Petite carte ----------------------------------------------------------------------------

func _peindre_carte() -> void:
	var n := 128
	var im := Image.create_empty(n, n, false, Image.FORMAT_RGB8)
	var pas: float = camp.monde.cote / n
	var plaine := Color(0.36, 0.4, 0.22)
	if camp._sol_nu:   # désert, neige, autre monde : le sol tel qu'il est
		plaine = Color(camp._sol_couleur).lerp(Color.BLACK, 0.25)
	for y in n:
		for x in n:
			var p: Vector2 = Vector2(x + 0.5, y + 0.5) * pas - Vector2.ONE * camp.monde.cote * 0.5
			var h: float = camp.hauteur(p)
			hauteurs.append(h)
			im.set_pixel(x, y, Color(0.16, 0.34, 0.45) if h < -0.6 else plaine.lerp(Color(0.55, 0.51, 0.42), clampf(h / 26.0, 0.0, 1.0)))
	for g in camp.monde.gisements.values():
		if g.genre == "arbre":
			var c := Vector2i((g.pos / camp.monde.cote + Vector2.ONE * 0.5) * n)
			im.set_pixelv(c.clamp(Vector2i.ZERO, Vector2i(n - 1, n - 1)), Color(0.14, 0.24, 0.12))
	_fond_carte = ImageTexture.create_from_image(im)
	_peindre_zones()


func _peindre_zones() -> void:
	var m: Dictionary = camp.village.zones.mailles
	var n := int(camp.monde.cote / Monde.PAS)
	var im := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	for c: Vector2i in m:
		im.set_pixelv(c, Color(Age3.ZONES[m[c]].couleur, 0.45))
	fond_zones = ImageTexture.create_from_image(im) if not m.is_empty() else null


func _vers_carte(p: Vector2) -> Vector2:
	return (p / camp.monde.cote + Vector2.ONE * 0.5) * _carte.size.x


func _dessiner_carte() -> void:
	_carte.draw_texture_rect(_fond_carte, Rect2(Vector2.ZERO, _carte.size), false)
	for g in camp.monde.gisements.values():
		if g.genre != "arbre":
			_carte.draw_circle(_vers_carte(g.pos), 1.8, {"baies": Color(0.86, 0.2, 0.3), "pierre": Color(0.85, 0.5, 0.36) if Village.fer else Color(0.82, 0.82, 0.84), "poisson": Color(0.6, 0.88, 1.0), "viande": Color(0.8, 0.45, 0.3)}[g.genre])
	for q in camp.village.royaume.charbon:
		_carte.draw_circle(_vers_carte(q), 4.6, Color.WHITE)
		_carte.draw_circle(_vers_carte(q), 3.6, Color(0.06, 0.05, 0.05))
	for q in camp.village.royaume.petrole:   # un anneau : le pétrole
		_carte.draw_circle(_vers_carte(q), 4.6, Color.WHITE)
		_carte.draw_circle(_vers_carte(q), 3.6, Color(0.06, 0.05, 0.05))
		_carte.draw_circle(_vers_carte(q), 1.6, Color(0.95, 0.7, 0.25))
	for a in camp.monde.animaux:
		if not a.mort:
			_carte.draw_circle(_vers_carte(a.pos), 1.8, Color(0.93, 0.74, 0.42) if a.espece == "cerf" else Color(0.96, 0.93, 0.82))
	if camp.village.sait("C1"):
		for f in camp.monde.fertiles:
			_carte.draw_circle(_vers_carte(f.pos), f.r / camp.monde.cote * _carte.size.x, Color(0.62, 0.86, 0.3, 0.45))
	if fond_zones:
		_carte.draw_texture_rect(fond_zones, Rect2(Vector2.ZERO, _carte.size), false)
	for m in camp.village.routes.mailles:
		_carte.draw_rect(Rect2(_vers_carte(camp.monde.centre(m)) - Vector2(0.8, 0.8), Vector2(1.6, 1.6)), Color(0.72, 0.58, 0.4))
	for v in camp.village.vapeur.voies.values():
		_carte.draw_polyline(PackedVector2Array(Array(v.pts).map(_vers_carte)), Color(0.12, 0.1, 0.1), 2.0)
	for b in camp.village.batiments.values():
		if b.n > 0:
			var c := _vers_carte(b.pos)
			_carte.draw_rect(Rect2(c - Vector2(2.5, 2.5), Vector2(5, 5)), Color(OCRE, 0.5) if not b.fini else (OCRE if camp.village.en_service(b) else Kit.MAUVAIS))
	if camp.village.batiments.has(0):
		var t := _vers_carte(camp.monde.site)
		_carte.draw_rect(Rect2(t - Vector2(4, 4), Vector2(8, 8)), OCRE if camp.village.monte() else Color(OCRE, 0.5))
	else:   # pas encore de camp : la charrette
		_carte.draw_rect(Rect2(_vers_carte(camp.village.charrette.pos) - Vector2(3, 3), Vector2(6, 6)), OCRE)
	for p in camp.gens.gens:
		_carte.draw_circle(_vers_carte(p.pos), 2.6, Kit.IVOIRE if p in camp.commandes.choix else OCRE)
	for c in camp.village.convois():
		if c.etat != "loin":
			_carte.draw_circle(_vers_carte(c.pos), 2.6, Kit.BON)
	if camp.combat.repaire.debout():   # le repaire : une enceinte rouge
		var r := Rect2(_vers_carte(camp.combat.repaire.pos), Vector2.ZERO).grow(5.0)
		_carte.draw_rect(r.grow(1.0), Color.WHITE)
		_carte.draw_rect(r, camp.commandes.ENNEMI)
		_carte.draw_rect(r.grow(-3.0), Color(0.09, 0.07, 0.06))
	for x in camp.combat.pillards:
		if x.garde and x.etat == "garde":
			continue
		var q := _vers_carte(x.pos).clamp(Vector2.ONE * 5.0, _carte.size - Vector2.ONE * 5.0)
		_carte.draw_circle(q, 5.0, Color.WHITE)
		_carte.draw_circle(q, 3.8, camp.commandes.ENNEMI)
	# Ce que montre l'image.
	var vue := get_viewport_rect().size
	var coins := PackedVector2Array()
	for c in [Vector2.ZERO, Vector2(vue.x, 0), vue, Vector2(0, vue.y), Vector2.ZERO]:
		var q: Vector2 = camp.sol_vise(c)
		coins.append(_vers_carte(q if q != Vector2.INF else camp.vise))
	_carte.draw_polyline(coins, Color(Kit.IVOIRE, 0.9), 1.5, true)
	for i in camp.village.equipes.incidents:   # une urgence bat jusqu'à ce qu'elle soit réglée
		var q := _vers_carte(i.pos)
		_carte.draw_circle(q, 6.0 + 1.5 * sin(Time.get_ticks_msec() * 0.008), Color.WHITE)
		_carte.draw_circle(q, 4.2, Color(1.0, 0.45, 0.1) if i.genre == "incendie" else (Color(0.2, 0.55, 0.95) if i.genre == "vol" else Color(0.15, 0.65, 0.3)))
	var alerte: bool = camp.combat.en_cours()   # le cadre bat tant qu'un raid dure
	_carte.draw_rect(Rect2(Vector2.ZERO, _carte.size), Color(camp.commandes.ENNEMI, 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.006)) if alerte else Color(Kit.LIMBE, 0.3), false, 6.0 if alerte else 2.0)


func _sur_la_carte(ev: InputEvent) -> void:
	var clic: bool = ev is InputEventMouseButton and ev.pressed
	if not (clic or (ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT)):
		return
	var p: Vector2 = (ev.position / _carte.size.x - Vector2.ONE * 0.5) * camp.monde.cote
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
	_montre = REFAIRE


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
	if p.equipe != "":
		return {"eboueurs": "Tombereau %s" % ("vide" if p.bord < 1.0 else "plein à %d %%" % mini(100, ceili(p.bord / Age6.TOMBEREAU * 100.0))), "hopital": "Un malade à bord" if p.bord > 0.0 else "Ambulance libre"}.get(p.equipe, Age6.EQUIPES[p.equipe].sert)
	if p.arme != "":
		var rang := ""
		if p.formation != "":
			rang = "\nFormation : %s%s" % [Age3.FORMATIONS[p.formation].nom.to_lower(), "" if p.serre else ", trop peu serrée pour compter"]
		return _maj(Ordres.coups(Age2.COMBATTANTS[p.arme], camp.village)) + ("\nAux murs seulement, %d fois plus" % int(Age2.COMBATTANTS[p.arme].mur) if camp.combat.siege(p) else ("\nIl perce les armures : %d fois plus à qui en porte une" % int(Age2.COMBATTANTS[p.arme].armure) if Age2.COMBATTANTS[p.arme].has("armure") else "")) + rang
	return "Porte %d sur %d : %s" % [p.charge, camp.gens.capacite(p, p.porte), Monde.GENRES[p.porte].charge] if p.charge > 0 else "Ne porte rien"


func _remplir() -> void:
	var cmd = camp.commandes
	var cle := ""
	if not cmd.choix.is_empty():
		cle = "gens " + " ".join(cmd.choix.map(func(p): return str(p.n)))
	elif not cmd.objet.is_empty():
		cle = "%s %d %s" % [cmd.objet.genre, cmd.objet.n, cmd.objet.get("type", "")]
		if cmd.objet.genre in ["batiment", "tente"]:   # la file change : le panneau se refait
			cle += " " + " ".join(camp.village.batiments[cmd.objet.n].file.map(func(e): return e.quoi)) + str(camp.village.zones.part)
	if cle != "" and cle == _montre and not _milieu.visible:   # sa croix : plus rien n'est choisi
		cmd.choix.clear()
		cmd.objet = {}
		cle = ""
	ordres.suivre()
	if cle != _montre:
		_montre = cle
		_vivants = {}
		_vies = {}
		for c in _contenu.get_children():
			_contenu.remove_child(c)
			c.queue_free()
		if cmd.choix.size() == 1:
			_une(cmd.choix[0])
		elif cmd.choix.size() > 1:
			_plusieurs(cmd.choix)
		elif cmd.objet.get("genre", "") == "habitant":
			_habitant(camp.gens.personne(cmd.objet.n))
		elif cle != "":
			_chose(cmd.objet)
		_milieu.visible = cle != ""
	for l in _vivants:
		(l as Label).text = _vivants[l].call()
	for v in _vies:
		var part: float = clampf(_vies[v][0].vie / camp.village.vie_max(_vies[v][0]), 0.0, 1.0)
		v.visible = part < 1.0
		v.size = Vector2(_vies[v][1] * part, 4.0)


## Place intérieure de la fiche.
func _largeur() -> float:
	return cadran.zone_panneau(false, FICHE).size.x - 48.0


func _une(p) -> void:
	_titre.text = p.nom
	var r := Kit.rangee(18)
	r.add_child(_portrait(p, 80.0 * cadran.e))
	var v := Kit.pile(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var vie := _ligne(14.0, "", Kit.DISCRET)
	_vivants[vie] = func() -> String:
		var titre: String = camp.village.equipes.titre(p)   # « Pompière » dit déjà que c'est une femme
		return "%s · %d points de vie sur %d" % [titre if titre != "" else (camp.village.nom(p.arme) + " · " if p.arme != "" else "") + ("Femme" if p.femme else "Homme"), ceili(p.vie), camp.village.vie_max(p)]
	v.add_child(vie)
	if p.ancetre != "":
		v.add_child(_ligne(14.0, "Descend " + Passage.de(p.ancetre), Kit.DISCRET))
	var a := _ligne(15.5, "")
	_vivants[a] = func() -> String: return _choix_texte(p)
	v.add_child(a)
	r.add_child(v)
	_contenu.add_child(r)


## Quelqu'un qui s'est installé : on le regarde vivre.
func _habitant(p) -> void:
	var z = camp.village.zones
	_titre.text = p.nom
	var r := Kit.rangee(18)
	r.add_child(_portrait(p, 80.0 * cadran.e))
	var v := Kit.pile(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	for x in [[15.5, Kit.TEXTE, func() -> String: return z.metier(p) + _famille(z.maison(p))], [14.0, Kit.DISCRET, func() -> String: return "Descend " + Passage.de(p.ancetre) if p.ancetre != "" else ("Femme" if p.femme else "Homme")], [15.5, Kit.TEXTE, func() -> String: return camp.gens.activite(p)]]:
		var l := _ligne(x[0], "", x[1])
		_vivants[l] = x[2]
		v.add_child(l)
	r.add_child(v)
	_contenu.add_child(r)
	var bas := _ligne(14.0, "", Kit.DOUX)
	_vivants[bas] = func() -> String: return _vie_de(p)
	_contenu.add_child(bas)


## « , 5 personnes à la maison »
func _famille(b: Dictionary) -> String:
	return "" if b.is_empty() else (", %d personnes à la maison" % int(b.membres) if b.membres >= 2.0 else ", sans famille")


func _vie_de(p) -> String:
	var z = camp.village.zones
	var b: Dictionary = z.maison(p)
	if b.is_empty():
		return ""
	var l := ["Habite : " + str(camp.village.infos(b).nom).to_lower()]
	if b.champ == 0 and p.poste > 0 and p.poste != b.n and camp.village.batiments.has(p.poste):
		l[0] += "  ·  travaille : " + str(camp.village.infos(camp.village.batiments[p.poste]).nom).to_lower()
	l.append(("Famille " if b.membres >= 2.0 else "Humeur : ") + str(z.dire_humeur(b)).to_lower())
	if camp.village.sait("3A4"):
		l.append(("%s : %d pièces par jour" % ["Ses ventes" if b.champ > 0 or b.type in camp.village.zones.CHEZ_SOI else "Son salaire", roundi(p.salaire)]) if p.salaire > 0.0 else "Sa première journée n'est pas finie")
	if p.forme:
		l.append(("Formée" if p.femme else "Formé") + " à l'école publique" + (" : production + 25 %" if camp.village.sait("6D2") else ""))
	if p.prete > 0.0:
		l.append("Donne un coup de main : encore %s" % z.jours(p.prete))
	return "\n".join(l)


static func _maj(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)


## Texte de la fiche, à l'échelle du Cadran, qui passe à la ligne.
func _ligne(taille: float, t: String, col := Kit.TEXTE) -> Label:
	var l := Kit.texte(roundi(taille * cadran.e), t, col, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _plusieurs(qui: Array) -> void:
	_titre.text = "%d personnes" % qui.size()
	var r := GridContainer.new()
	r.columns = 5 if qui.size() <= 10 else (8 if qui.size() <= 24 else 10)
	var cote := floorf((_largeur() - 6.0 * (r.columns - 1)) / r.columns)
	for sens in ["h", "v"]:
		r.add_theme_constant_override(sens + "_separation", 6)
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
		var c := Kit.texte(18, "", Color.WHITE)
		c.add_theme_color_override("font_outline_color", Color.BLACK)
		c.add_theme_constant_override("outline_size", 6)
		c.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		c.offset_left = -30.0
		c.offset_top = -27.0
		_vivants[c] = func() -> String: return str(p.charge) if p.charge > 0 else ""
		b.add_child(c)
		if p.arme != "":
			var arme := _icone(camp.village.icone(p.arme), roundi(cote * 0.36), Kit.LIMBE)
			arme.position = Vector2(4, 4)
			b.add_child(arme)
		if p.equipe != "":
			var insigne := _icone(Age6.EQUIPES[p.equipe].icone, roundi(cote * 0.36), Kit.LIMBE)
			insigne.position = Vector2(4, 4)
			b.add_child(insigne)
		var vie := ColorRect.new()   # blessé : ce qu'il lui reste
		vie.color = camp.commandes.VIE
		vie.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vie.position = Vector2(4.0, cote - 7.0)
		_vies[vie] = [p, cote - 8.0]
		b.add_child(vie)
		r.add_child(b)
	_contenu.add_child(r)
	var l := _ligne(14.0, "", Kit.DISCRET)
	_vivants[l] = func() -> String: return _resume(qui)
	_contenu.add_child(l)


## « 3 coupent du bois, 2 sans ouvrage »
func _resume(qui: Array) -> String:
	var n := {}
	for p in qui:
		var a: String = "En route" if p.etat in ["marche", "retour", "vers"] else camp.gens.activite(p)
		n[a] = int(n.get(a, 0)) + 1
	return "  ·  ".join(n.keys().map(func(k): return "%s : %d" % [k, n[k]]))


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
		"charrette":
			titre = "Charrette"
			ic = "chariot"
			detail = func() -> String:
				var c: Dictionary = camp.village.charrette
				var qui = camp.gens.personne(c.get("par", 0))
				return ("Porte la grande tente : %s" % Ordres.prix_texte(Age.CHARRETTE) + (", et %s" % Ordres.prix_texte(c.vivres) if not c.get("vivres", {}).is_empty() else "") if c.get("pleine", false) else "Vide") + ("\n%s la tire" % qui.nom if qui else "\nClic droit avec une personne : elle la tire")
		"zone":
			titre = Age3.ZONES[o.type].nom
			ic = Age3.ZONES[o.type].icone
			detail = func() -> String: return _etat_zone(o.type)
		"cerf":
			var a: Dictionary = camp.monde.animal(o.n)
			titre = {"cerf": "Cerf" if a.male else "Biche", "chevre": "Bouc" if a.male else "Chèvre"}[a.espece]
			ic = "viande" if a.espece == "cerf" else "chevre"
			detail = func() -> String: return _etat_bete(a)
		"repaire":
			titre = "Fort des pillards" if camp.combat.repaire.pierre else "Repaire des pillards"
			ic = "repaire"
			detail = func() -> String:
				var m: Dictionary = camp.combat.repaire.pieces.get(o.n, {})
				return "%s : %s points de vie sur %s\n%s. Les raids partent d'ici :\nabattez %s, il n'y en aura plus." % [{"maison": "Donjon du chef" if camp.combat.repaire.pierre else "Maison du chef", "porte": "Porte", "mur": "Enceinte"}[m.type],
					Kit.nombre(ceili(m.vie)), Kit.nombre(int(Repaire.plein(m))), _pluriel(camp.combat.repaire.gardes().size(), "garde") + (" en armure" if camp.combat.repaire.pierre else ""), "le donjon du chef" if camp.combat.repaire.pierre else "la maison du chef"] if not m.is_empty() else ""
		"pillard":
			var qui = camp.combat.pillard(o.n)
			titre = ("Garde du fort" if camp.combat.repaire.pierre else "Garde du repaire") if qui and qui.garde else (("Canonnier" if qui.canon else "Pillard") + (" en armure" if qui.armure else "") if qui else "Pillard")
			ic = (("fusil" if camp.combat.repaire.retranche else "mousquet") if camp.combat.repaire.bastion else "arc") if qui and qui.garde else ("canon" if qui and qui.canon else ("armure" if qui and qui.armure else "massue"))
			detail = func() -> String:
				var x = camp.combat.pillard(o.n)
				return "%d points de vie sur %d%s\n%s" % [ceili(x.vie), int(x.plein()), "  ·  fusil" if x.fusil else ("  ·  armure" if x.armure and x.garde else ""), camp.combat.activite(x)] if x else ""
		_:
			titre = Village.gisement(o.genre)[0]
			ic = {"arbre": "bois", "baies": "baies", "pierre": Ordres.signe("pierre"), "poisson": "poisson", "viande": "viande"}[o.genre]
			detail = func() -> String: return "Reste %d sur %d" % [camp.monde.gisements[o.n].reste, camp.monde.gisements[o.n].max] if camp.monde.gisements.has(o.n) else ""
	_titre.text = titre
	r.add_child(_icone(ic, roundi(40.0 * cadran.e), Kit.LIMBE))
	var l := _ligne(15.0, "", Kit.DOUX)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_vivants[l] = detail
	r.add_child(l)
	_contenu.add_child(r)
	if o.genre == "batiment" and camp.village.batiments[o.n].type == "marche" and camp.village.batiments[o.n].fini and camp.village.age > 2:
		_contenu.add_child(_part())
		if camp.village.age > 4:
			_contenu.add_child(_nourriture_gardee())
	if o.genre == "batiment" and camp.village.batiments[o.n].type == "echoppe" and camp.village.batiments[o.n].fini and camp.village.zones.ouvertes.has("industrielle"):
		_contenu.add_child(_reserve_gardee())
	if o.genre == "batiment" and camp.village.batiments[o.n].type == "transmissions" and camp.village.batiments[o.n].fini and camp.village.sait("6B2"):
		_contenu.add_child(_prix_des_villes())
	if o.genre == "batiment" and camp.village.batiments[o.n].type == "chateau" and camp.village.batiments[o.n].fini:
		_contenu.add_child(_cloche(camp.village.batiments[o.n]))
		if camp.village.sait("6C2") and camp.village.chateaux.moderne():
			_contenu.add_child(_reserve())
	if o.genre in ["tente", "batiment"] and not camp.village.batiments[o.n].file.is_empty():
		_contenu.add_child(_attente(camp.village.batiments[o.n]))


## La part des récoltes que le joueur garde.
func _part() -> Control:
	return _choix(["Votre part des récoltes des paysans", "Votre part des récoltes des paysans et des ventes des boutiques", "Votre part des récoltes, des ventes des boutiques et des biens des fabriques", "Votre part, payée en pièces : récoltes, ventes, biens et services"][mini(camp.village.age, 6) - 3],
		Age3.PARTS, "%d %%", camp.village.zones.part, ["Les habitants installés sont plus contents : davantage de familles arrivent", "Ni l'un ni l'autre", "Les habitants installés sont mécontents : moins de familles arrivent"],
		func(n: int): camp.village.zones.part = n)


## La nourriture que le marché n'achète pas, quand les récoltes ne suffisent plus aux habitants.
func _nourriture_gardee() -> Control:
	return _choix("Nourriture que le marché vous laisse", Age5.RESERVES, "%s", camp.village.zones.garde,
		["Il achète presque tout quand les habitants ont faim", "De quoi former et rechercher", "Il n'achète que le surplus d'une grosse réserve"],
		func(n: int): camp.village.zones.garde = n)


## Ce que chaque ville paie un lot, et la meilleure ; le télégraphe le dit.
func _prix_des_villes() -> Control:
	var v := Kit.pile(6)
	v.add_child(_ligne(14.0, "Prix d'un lot dans chaque ville, en pièces", Kit.DISCRET))
	var g := GridContainer.new()
	g.columns = Age6.PRIX_VILLES.size() + 1
	g.add_theme_constant_override("h_separation", roundi(14.0 * cadran.e))
	v.add_child(g)
	g.add_child(_ligne(13.0, ""))
	for c in Age6.PRIX_VILLES:
		g.add_child(_ligne(13.0, _cite(c), Kit.DISCRET))
	for res in Cite.RESSOURCES + Age4.BIENS.keys():
		var mieux: Array = Vapeur.meilleure(res)
		var nom_ := _ligne(13.5, _maj(Village.nom_res(res, 2)), Kit.DOUX)
		nom_.autowrap_mode = TextServer.AUTOWRAP_OFF
		g.add_child(nom_)
		for c in Age6.PRIX_VILLES:
			var l := _ligne(14.0, "", Kit.LIMBE if c == mieux[0] else Kit.TEXTE)
			_vivants[l] = func() -> String: return Village.milliers(roundi(camp.village.cite.prix_vente(res) * float(Age6.PRIX_VILLES[c][res]) / float(mieux[1])))
			g.add_child(l)
	return v


## Le bois et le fer que les fabriques ne prennent pas ; avec la vapeur, le charbon que les machines ne brûlent pas.
func _reserve_gardee() -> Control:
	return _choix("%s et %s que les fabriques%s vous laissent" % [_maj(Village.nom_res("bois")), Village.nom_res("pierre"), " et les machines" if camp.village.sait("6A1") else ""], Age5.RESERVES, "%s", camp.village.industrie.garde,
		["Elles achètent presque tout : beaucoup de biens, peu de matières pour bâtir", "De quoi bâtir et fabriquer", "Elles n'achètent que le surplus d'une grosse réserve"],
		func(n: int): camp.village.industrie.garde = n)


## Une ligne, et ses boutons : un seul est choisi.
func _choix(texte: String, valeurs: Array, forme: String, choisi: int, aides: Array, action: Callable) -> Control:
	var v := Kit.pile(6)
	v.add_child(_ligne(14.0, texte, Kit.DISCRET))
	var r := Kit.rangee(8)
	v.add_child(r)
	for i in valeurs.size():
		var n: int = valeurs[i]
		var b := Kit.bouton(forme % (Village.milliers(n) if forme == "%s" else n), action.bind(n), 74.0 * cadran.e, 36.0 * cadran.e)
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		b.set_pressed_no_signal(choisi == n)
		b.add_theme_font_size_override("font_size", roundi(15.0 * cadran.e))
		b.tooltip_text = aides[i]
		r.add_child(b)
	return v


## Appeler au château ceux qui n'ont pas d'arme, ou les en faire sortir.
func _cloche(b: Dictionary) -> Control:
	var r := Kit.rangee(8)
	for x in [["Sonner l'alarme", "Tous ceux qui n'ont pas d'arme, à moins de %d m, courent s'y abriter.\nIls ressortent seuls à la fin du raid et reprennent leur travail." % int(Age4.CLOCHE), func():
			if not camp.village.en_service(b):
				dire("%s est inacti%s : %s." % [_maj(camp.village.chateaux.le_nom()), "f" if not camp.village.chateaux.bastionne() or camp.village.chateaux.moderne() else "ve", camp.village.defaut(b)])
				return
			var n: int = camp.village.chateaux.sonner(b)
			dire("%s s'abriter %s." % ["1 personne court" if n == 1 else "%d personnes courent" % n, camp.village.chateaux.au()] if n > 0 else (camp.village.chateaux.complet() if camp.village.chateaux.places(b) == 0 else "Personne à mettre à l'abri dans les environs."))],
		["Faire sortir", "Chacun ressort et reprend son travail", func():
			if camp.village.chateaux.sortir(b) == 0:
				dire("Personne n'est à l'abri ici.")]]:
		var bt := Kit.bouton(x[0], x[2], 190.0 * cadran.e, 36.0 * cadran.e)
		bt.focus_mode = Control.FOCUS_NONE
		bt.add_theme_font_size_override("font_size", roundi(15.0 * cadran.e))
		bt.tooltip_text = x[1]
		r.add_child(bt)
	return r


## La mobilisation : lever la réserve ou la renvoyer, et la laisser ou non se lever seule à chaque raid.
func _reserve() -> Control:
	var reserve = camp.village.reserve
	var r := Kit.rangee(8)
	for x in [["Renvoyer la réserve", "Chacun rend son fusil et reprend son travail", func(): reserve.renvoyer()] if not reserve.appeles().is_empty() else
			["Lever la réserve", "Un habitant sur %d prend un fusil, le temps d'un raid.\nIls se rangent devant le fort, ou à son drapeau s'il en a un." % Age6.RESERVE, func():
			if reserve.refuse() != "":
				dire(reserve.refuse() + ".")
			else:
				reserve.lever(camp.village.monde.site)],
		["À chaque raid : %s" % ("oui" if reserve.d_office else "non"), "Oui : la réserve se lève seule dès qu'un raid est annoncé.\nNon : elle attend votre ordre.", func():
			reserve.d_office = not reserve.d_office
			_montre = REFAIRE]]:
		var bt := Kit.bouton(x[0], x[2], 190.0 * cadran.e, 36.0 * cadran.e)
		bt.focus_mode = Control.FOCUS_NONE
		bt.add_theme_font_size_override("font_size", roundi(15.0 * cadran.e))
		bt.tooltip_text = x[1]
		r.add_child(bt)
	return r


func _etat_zone(type: String) -> String:
	var z = camp.village.zones
	var d: Dictionary = z.bilan(type)
	if z.attend(type) != "":
		return z.attend(type)
	var nom: String = {"agricole": "ferme", "commerciale": "boutique", "industrielle": "fabrique"}.get(type, "maison")
	var tenus: String = ("1 %s habitée" % nom if d.maisons == 1 else "%d %ss habitées" % [d.maisons, nom]) if type != "bureaux" else ("1 bureau tenu" if d.maisons == 1 else "%d bureaux tenus" % d.maisons)
	var l := [tenus + (", %d en chantier" % d.chantiers if d.chantiers > 0 else "") + (", %d vide%s" % [d.vides, "s" if d.vides > 1 else ""] if d.vides > 0 else ""),
		"Plus de place : agrandissez la zone le long d'une route" if d.libres == 0 else ("1 bâtiment va encore y pousser" if d.libres == 1 else "%d bâtiments vont encore y pousser" % d.libres)]
	if d.attendent > 0:
		l.append("%s quelqu'un : une personne sans ouvrage, ou celle que vous y envoyez" % ("1 bâtiment attend" if d.attendent == 1 else "%d bâtiments attendent" % d.attendent))
	if d.habitants > 0:
		l.append("%s : %s, %s" % [_pluriel(d.habitants, "habitant"), _pluriel(d.humeurs[2], "content"), _pluriel(d.humeurs[0], "mécontent")])
	if type == "commerciale" and d.maisons > 0:
		l.append(_ventes(camp.village.commerce.par_jour()))
	if type == "industrielle" and d.maisons > 0:
		l.append(_biens())
	if type == "bureaux" and d.maisons > 0:
		l.append(_services())
	if d.affames > 0:
		l.append("%s : il manque un marché, ou des fermes" % ("1 famille a faim" if d.affames == 1 else "%d familles ont faim" % d.affames))
	elif d.habitants > 0 and camp.village.actifs("marche").is_empty():
		l.append("Sans marché, aucune famille ne les rejoint")
	return "\n".join(l)


## La foire en cours, les marchands qui attendent devant la Grande Halle, les contrats signés à la Bourse.
func _etat_halle() -> String:
	var c = camp.village.commerce
	var t: String = "\nFoire : ventes × 2, encore " + camp.village.zones.jours(c.foire) if c.foire > 0.0 else ""
	for o in c.commandes:
		t += "\nUn marchand cherche %s : encore %s" % [_demande(o), camp.village.zones.jours(o.t)]
	var ct = camp.village.contrats
	if not ct.signes.is_empty():
		t += "\nContrat%s : %s\n%d %spar jour, %s pièces" % ["s" if ct.signes.size() > 1 else "", ", ".join(ct.signes.map(func(r): return Village.nom_res(r))), ct.combien(), "de chaque " if ct.signes.size() > 1 else "", Village.milliers(ct.par_jour())]
	if camp.village.age >= 6:
		var n: int = c.rayons[-1]
		t += "\nRayons : %s" % (("%s aujourd'hui%s ; plus de familles arrivent" % ["1 objet vendu" if n == 1 else "%d objets vendus" % n, ", %d hier" % c.rayons[0] if c.rayons.size() > 1 else ""]) if c.garnis or not c.en_rayon().is_empty() \
			else "vides. Ils vendent ce que vous gardez au-delà de %d : poteries, tissus, biens, livres" % Age6.RAYON_GARDE)
	return t


## « Aujourd'hui : 34 services, 54 pièces pour vous ; hier : 68 »
func _services() -> String:
	var bu = camp.village.bureaux
	var n: int = bu.rendus[-1]
	return "Aujourd'hui : %s, %d pièces pour vous" % [_pluriel(n, "service"), roundi(n * Age6.SERVICE * camp.village.zones.part / 100.0)] + (" ; hier : %s" % _pluriel(bu.rendus[0], "service") if bu.rendus.size() > 1 else "") \
		+ ("" if camp.village.vapeur.courant else "\nAvec l'électricité, ils en rendraient moitié plus")


## « Acheté à votre réserve : 120 aujourd'hui, 340 hier »
func _achats() -> String:
	var a: Array = camp.village.zones.achats
	return "\nAcheté à votre réserve : %s aujourd'hui, %s hier" % [Village.milliers(a[1]), Village.milliers(a[0])] if a != [0, 0] else ""


## « Aujourd'hui : 38 biens, dont 8 pour vous ; hier : 52 », et ce qui les arrête ou les presse.
func _biens() -> String:
	var ind = camp.village.industrie
	var n: int = ind.faits[-1]
	return ("Aujourd'hui : %s, dont %d pour vous" if camp.village.zones.en_nature() else "Aujourd'hui : %s, dont %d vendus pour vous") % [_pluriel(n, "bien"), roundi(n * camp.village.zones.part / 100.0)] + (" ; hier : %d" % ind.faits[0] if ind.faits.size() > 1 else "") + _allure()


## Ce qui presse les fabriques, ou les arrête.
func _allure() -> String:
	var ind = camp.village.industrie
	return ("\nIl manque %s : elles vous en laissent %s" % [ind.manque(), Village.milliers(ind.garde)] if ind.manque() != "" else "") + _grande()


func _grande() -> String:
	var ind = camp.village.industrie
	return "\nGrande commande : production × 2, encore " + camp.village.zones.jours(ind.grande) if ind.grande > 0.0 else ""


## Un habitant qui n'est pas à son ouvrage.
static func _ailleurs(p) -> String:
	return "est mobilisé" + ("e" if p.femme else "") if p.arme != "" else "donne un coup de main"


## Une fabrique : son maître, son équipe, ce qu'elle fait.
func _etat_fabrique(b: Dictionary, p) -> String:
	var v = camp.village
	if p.absente():
		return "\nFermée : son maître %s" % _ailleurs(p)
	var n: int = camp.gens.occupes(b.n, "fabriquer")
	return "\n%d sur %d au travail  ·  %s par jour\nChaque bien prend %s" % [n, v.par_atelier(b), _pluriel(roundi(v.industrie.par_jour(b, n)), "bien"), Ordres.prix_texte(v.matieres(b.type))] + _allure()


## Un bureau : son directeur, ses employés, ce qu'ils rapportent.
func _etat_bureau(b: Dictionary, p) -> String:
	var v = camp.village
	if p.absente():
		return "\nFermé : son directeur %s" % _ailleurs(p)
	if v.bureaux.manque() != "":
		return "\nAttend %s : sans télégraphe, aucune commande n'arrive" % v.bureaux.manque()
	var n: int = camp.gens.occupes(b.n, "fabriquer")
	return "\n%d sur %d au travail\n%s" % [n, v.par_atelier(b), _ventes(v.bureaux.par_jour(n)).replace("Ventes", "Services")]


## Ce qui arrive ici, et combien de temps il reste.
func _etat_urgence(i: Dictionary) -> String:
	var eq = camp.village.equipes
	var n: int = eq.y_vont(i).size()
	return "%s : encore %s pour agir\n%s\n" % [Age6.INCIDENTS[i.genre].nom, Ordres.duree_texte(maxf(1.0, eq.reste(i))),
		{"incendie": "%s en route ou sur place" % _pluriel(n, "pompier"), "vol": "%s en route ou sur place" % _pluriel(n, "agent"), "malaise": "Une ambulance arrive"}[i.genre] if n > 0 else "Personne n'y va : choisissez %s, clic droit ici" % {"incendie": "des pompiers", "vol": "des agents", "malaise": "une ambulance"}[i.genre]]


## Qui part d'ici, et ce qu'ils font ; ce qu'ils ont réglé.
func _etat_equipe(b: Dictionary) -> String:
	var eq = camp.village.equipes
	var k: String = eq.du(b.type)
	var info: Dictionary = Age6.EQUIPES[k]
	var l: Array = eq.de(b)
	var t := "%s : %d sur %d" % [info.nom, l.size(), int(info.nb)]
	if not l.is_empty():
		t += "\n" + _resume(l)
	if info.pour != "":
		var bi: Array = eq.bilans[info.pour]
		var mots: Array = {"incendie": ["Incendies éteints", "bâtiments brûlés"], "vol": ["Voleurs arrêtés", "enfuis"], "malaise": ["Malades soignés", "arrivés trop tard"]}[info.pour]
		if bi[0] + bi[1] > 0:
			t += "\n%s : %d  ·  %s : %d" % [mots[0], bi[0], mots[1], bi[1]]
	else:
		t += "\nOrdures reçues : %s" % Village.milliers(int(b.get("recu", 0.0)))
	return t


## Une ferme, une maison, une boutique, une fabrique ou un bureau : qui y vit, et comment.
func _etat_logis(b: Dictionary) -> String:
	var z = camp.village.zones
	var vend: bool = b.type == "boutique"
	if b.habitant == 0:
		if b.type == "bureau" and b.membres < 1.0:
			return "Bureau vide : il ne sert à rien\nUne personne sans ouvrage y viendra. Travailleur choisi, clic droit ici : il s'y installe"
		return "%s vide : elle ne sert à rien\nUne personne sans ouvrage y viendra. Travailleur choisi, clic droit ici : il s'y installe" % {"boutique": "Boutique", "fermette": "Ferme", "fabrique": "Fabrique"}.get(b.type, "Maison") if b.membres < 1.0 else "La famille est en deuil : l'un des siens prendra la suite"
	var p = camp.gens.personne(b.habitant)
	var clients: int = camp.village.commerce.clients.get(b.n, 0)
	return "%s, %s  ·  %s sur %d\n%s" % [p.nom, str(z.metier(p)).to_lower(), _pluriel(int(b.membres), "personne"), z.famille_max(b), z.dire_humeur(b)] \
		+ (("\nFermée : son marchand %s" % _ailleurs(p) if p.absente() else "\n%s%s\n%s" % [_pluriel(clients, "client") if clients > 0 else "Aucun client à moins de %d m" % int(Age3.MARCHE_PRES),
			", %d servis au plus" % Age4.CLIENTS if clients > Age4.CLIENTS else "", _ventes(camp.village.commerce.recette(b))]) if vend else "") + (_etat_fabrique(b, p) if b.type == "fabrique" else (_etat_bureau(b, p) if b.type == "bureau" else "")) \
		+ ("\nLes ordures s'entassent depuis %d jours : il faut des éboueurs" % int(camp.village.equipes.jours(b)) if camp.village.equipes.sale(b) else "")


## « Ventes : 23 pièces par jour, dont 6 pour vous »
func _ventes(x: float) -> String:
	return "Ventes : %d pièces par jour, dont %d pour vous" % [roundi(x), roundi(x * camp.village.zones.part / 100.0)] + (" (foire)" if camp.village.commerce.foire > 0.0 else "")


## Recherches et arrivées en cours, la première avec son avancement ; un clic l'annule et la rend.
func _attente(b: Dictionary) -> Control:
	var v := Kit.pile(8)
	var r := Kit.rangee(8)
	v.add_child(r)
	for i in b.file.size():
		var quoi: String = b.file[i].quoi
		var bt := _bouton("groupe" if quoi == "personne" else camp.village.icone(quoi), "%s\nClic : annuler, tout est rendu." % _nom_attendu(quoi), func(): camp.village.annuler(b, i), 38.0 * cadran.e)
		r.add_child(bt)
	for k in 2:   # la seconde ligne ne sert qu'avec la Comptabilité
		var l := _ligne(13.5, "", Kit.DOUX)
		_vivants[l] = func() -> String:
			var rangs: Array = camp.village.en_cours(b)
			l.visible = k < rangs.size()
			if not l.visible:
				return ""
			var e: Dictionary = b.file[rangs[k]]
			var duree: float = camp.village.duree_de(e)
			var fait := int(e.t / duree * 100.0)
			var attend: String = camp.village.attend(b, rangs[k])
			if attend != "":
				return "%s\n%d %%  ·  attend : %s" % [_nom_attendu(e.quoi), fait, attend]
			return "%s%s\n%d %%  ·  encore %s" % [_nom_attendu(e.quoi), ", par le Grand projet" if e.get("vite", false) else "", fait, Ordres.duree_texte(maxf(duree - e.t, 0.0))]
		v.add_child(l)
	return v


func _nom_attendu(quoi: String) -> String:
	return "Une personne" if quoi == "personne" else camp.village.nom(quoi)


## « 200 nourriture » : ce que cherche un marchand de passage.
static func _demande(o: Dictionary) -> String:
	return "%d %s" % [Commerce.combien(o), Village.nom_res(o.res, Commerce.combien(o))]


static func _pluriel(n: int, mot: String) -> String:
	return "%d %s%s" % [n, mot, "s" if n > 1 else ""]


func _etat_batiment(b: Dictionary) -> String:
	var v = camp.village
	var urgence: Dictionary = v.equipes.chez(b)
	if not urgence.is_empty():
		return _etat_urgence(urgence) + _ordinaire(b)
	return _ordinaire(b)


func _ordinaire(b: Dictionary) -> String:
	var v = camp.village
	if not b.fini:
		var n: int = v.occupes_au(b)
		if b.n == 0 and not v.charrette_a(b):
			return "En chantier : %d %%\nAttend la charrette et ses matériaux" % int(b.fait * 100.0)
		return ("À rebâtir après l'incendie : %d %%  ·  %s" if b.get("abime", false) else "En chantier : %d %%  ·  %s") % [int(b.fait * 100.0), "personne n'y travaille" if n == 0 else _pluriel(n, "personne")]
	if b.route and not v.en_service(b):   # une mine sans gisement
		return "Inactif : %s." % v.defaut(b)
	if not v.en_service(b):
		return "Inactif : %s.\nTracez-en une %s jusqu'à lui (C)." % [v.defaut(b), v.de_la_maison()]
	if b.has("pv"):
		return "Les pillards l'abattent : %d %% tient encore" % ceili(b.pv / camp.combat.mur_plein(b) * 100.0)
	match b.type:
		"fermette", "logis", "boutique", "fabrique", "bureau": return _etat_logis(b)
		"commissariat", "caserne", "decharge": return _etat_equipe(b)
		"tente": return "Loge 8 personnes. Reçoit toutes les récoltes."
		"poterie", "tissage", "echoppe", "imprimerie", "manufacture_tissus":
			var objet: String = v.objet_de(b.type)
			var attend: String = v.manque_atelier(b)
			var n: int = camp.gens.occupes(b.n, "fabriquer")
			if v.vapeur.haut_fourneau(b):
				return "%s en réserve  ·  %d sur %d au travail\n%s par %s\n%s" % ["%d %s" % [camp.gens.stock[objet], v.nom_res(objet, camp.gens.stock[objet])], n, v.par_atelier(b), Ordres.prix_texte(v.matieres(b.type)), objet,
					("Haut fourneau : avec chaque bien, %d charbon donnent %d %s" % [Age6.FONTE[0], Age6.FONTE[1], Village.nom_res("pierre")]) if v.vapeur.chauffe else "Haut fourneau éteint : pas assez de charbon"] + ("\nAttend %s" % attend if attend != "" and n > 0 else "") + _grande()
			return "%s en réserve  ·  %d sur %d au travail%s%s" % ["%d %s" % [camp.gens.stock[objet], v.nom_res(objet, camp.gens.stock[objet])], n, v.par_atelier(b),
				"\n%s par %s" % [Ordres.prix_texte(v.matieres(b.type)), objet] if b.type != "tissage" else "\nLaine pour %s, tondue sur %s" % [_pluriel(int(v.laine), "tissu"), _pluriel(v.tondues(), "bête")],
				"\nAttend %s" % attend if attend != "" and n > 0 else ""] + _grande()
		"camp_militaire":
			var l := []
			for a in Age3.SOLDATS:
				var n: int = camp.gens.gens.filter(func(p): return p.arme == a).size()
				if n > 0:
					l.append("%s : %d" % [v.nom(a), n])
			return ("  ·  ".join(l) if not l.is_empty() else v.infos(b).sert + (". Cherchez l'Infanterie organisée" if not v.sait("3E1") else "")) + "\nClic droit sur la carte : là où iront les soldats"
		"chateau":
			var dedans: int = v.chateaux.abrites(b).size()
			var viennent: int = v.chateaux.attendus(b).size() - dedans
			var reserve := ""
			if v.sait("6C2") and v.chateaux.moderne():
				var leves: int = v.reserve.appeles().size()
				reserve = "\nRéserve : %s" % ("%d sous les armes" % leves if leves > 0 else "%s à chaque alerte" % _pluriel(v.reserve.combien(), "habitant"))
			return "%s : 1 volée %s, jusqu'à %d m\nÀ l'abri : %s sur %d%s" % [_pluriel(v.chateaux.tireurs(b), "tireur"), "par s" if v.chateaux.volee_s() == 1.0 else "en %d s" % int(v.chateaux.volee_s()), int(v.chateaux.region()), _pluriel(dedans, "personne"), Age4.ABRI, ", %d en chemin" % viennent if viennent > 0 else ""] + reserve
		"arsenal", "manufacture_armes":
			var l := []
			for a in ["mousquetaire", "bombarde", "canon"].filter(func(x): return v.se_lance(x, b.type)):
				var n: int = camp.gens.gens.filter(func(p): return p.arme == a).size()
				if n > 0:
					l.append(_pluriel(n, str(v.nom(a)).to_lower().trim_suffix(" mobile")))
			return ("  ·  ".join(l) if not l.is_empty() else v.infos(b).sert) + "\nClic droit sur la carte : là où %s iront" % ("elles" if v.age < 5 else "ils")
		"chantier_naval":
			if v.quai(b) == Vector2.INF:
				return "L'eau est trop basse ici pour un navire"
			var l: Array = v.cite.du_marche(b.n)
			var galions := "  ·  %s sur %d" % [_pluriel(v.cite.flotte(b.n, "galion").size(), "galion"), Age5.GALIONS] if v.sait("5B2") else ""
			return "%s sur %d%s, dont %d en voyage\nIls vont et viennent par la rivière" % [_pluriel(v.cite.flotte(b.n).size(), "navire"), Age4.NAVIRES, galions, l.filter(func(c): return c.etat != "charge").size()] if v.sait("4C1") else v.infos(b).sert
		"banque":
			if v.royaume.du > 0:
				return "Encore %s pièces à rendre, %d par jour" % [Village.milliers(v.royaume.du), v.royaume.par_jour()]
			return "Revenus : %s pièces par jour\nElle en prête %s" % [Village.milliers(v.royaume.revenu()), Village.milliers(v.royaume.offre())] if v.sait("5C3") else v.infos(b).sert
		"mine", "puits": return _etat_mine(b)
		"centrale":
			return ("La ville est éclairée : plus de familles arrivent\nLes fabriques font moitié plus de biens" if v.vapeur.courant else "Éteinte : pas assez de charbon") + "\nBrûle %d charbon par jour ; toutes vos machines : %s hier" % [Age6.CENTRALE, Village.milliers(v.vapeur.brules[0]) if v.vapeur.brules.size() > 1 else "0"]
		"usine_mecanique":
			return "Fait les machines et y cherche mieux" if not v.sait("6A5") else _etat_convois(b, "camion")
		"gare":
			return ("Sa voie traverse la carte\n" if v.vapeur.voies.get(b.n, {}).get("boucle", false) else "Sa voie va jusqu'au bord de la carte\n") + ("Pas encore de train : cherchez les Rails et locomotives" if not v.sait("6B1") else _etat_convois(b, "train"))
		"transmissions":
			var ici := "Monument de la zone de bureaux\n" + (_services() if v.bureaux.rendus.any(func(x): return x > 0) else "Les bureaux y prennent leurs commandes")
			return ici + ("\nVos ventes rapportent un quart de plus" if v.sait("6B2") else "") + ("\nGrand projet prêt : lancez une recherche" if v.bureaux.projet else "")
		"hopital":
			return "Malades et blessés guérissent %d fois plus vite\n" % int(v.vapeur.soins()) + _etat_equipe(b)
		"ecole":
			return "Forme %d personnes par jour\n%s sur %d%s" % [Age6.ECOLIERS, _pluriel(v.vapeur.formes(), "personne formée").replace("personne formées", "personnes formées"), v.travailleurs().size(), " : elles produisent + 25 %" if v.sait("6D2") else "\nCherchez l'Enseignement public : elles produiront plus"]
		"intendance":
			return "Impôt : %d pièces par jour\nDans chaque zone, %d chantiers à la fois" % [roundi(v.cite.impots() if v.cite.percoit() else 0.0), Age5.CHANTIERS]
		"metallurgie":
			return v.infos(b).sert + ("\nChaque charge de minerai donne deux fois plus de fer" if v.sait("5A1") else "")
		"universite":
			return v.infos(b).sert + ("\nRecherches plus courtes d'un quart, grâce aux livres" if v.sait("4B3") else "")
		"grenier":
			return v.infos(b).sert + ("\nLe grain moulu nourrit un quart de plus" if v.sait("4B2") else "")
		"menuiserie":
			var menes: int = camp.gens.gens.filter(func(p): return p.chariot).size()
			return "%s ici, %d en route\nClic droit : en prendre un, ou le rendre" % [_pluriel(b.chariots, "chariot"), menes] if b.chariots + menes > 0 else v.infos(b).sert
		"camp_peche":
			var peche := "Dépôt pour les poissons"
			if v.quai(b) == Vector2.INF:
				return peche + ("\nL'eau est trop basse ici pour un bateau" if v.sait("2D2") else "")
			return peche + ("\n%s sur %d, %d à quai" % [_pluriel(b.bateaux, "bateau"), Age2.BATEAUX, v.a_quai(b)] if v.sait("2D2") else "")
		"point_eau":
			var n: int = v.finis("parcelles").filter(func(c): return c.pos.distance_to(b.pos) <= Age2.ARROSE_R).size()
			return "Arrose %s à moins de %d m\nRécolte + 50 %%" % [_pluriel(n, "champ"), int(Age2.ARROSE_R)]
		"parcelles":
			var terre := "Terre fertile" if b.fertile else "Terre pauvre : moitié moins de grain"
			var n: int = camp.gens.occupes(b.n, "cultiver")
			var phase: String = {"preparer": "champ à préparer, %d %%" % int(b.travail * 100.0), "pousse": "le grain pousse, %d %%" % int(b.travail * 100.0), "mure": "%d grain à récolter" % int(b.grain)}[b.phase]
			var qui: String = "%d sur %d au travail" % [n, v.par_parcelle()]
			if b.get("chez", 0) > 0:
				var p = camp.gens.personne(v.batiments[b.chez].habitant)
				qui = "champ de " + str(p.nom) if p else "champ d'une ferme vide"
			return "%s%s\n%s  ·  %s" % [terre, "  ·  arrosée" if v.arrose(b) else "", phase.substr(0, 1).to_upper() + phase.substr(1), qui]
		"ferme":
			var l: Array = v.betes(b)
			var n: int = camp.gens.occupes(b.n, "elever")
			var g: Array = v.rendement_ferme(b, n)
			var jeunes: int = l.filter(func(a): return not v.adulte(a)).size()
			return "%s sur %d%s  ·  %d au travail\n%d nourriture par minute%s" % [_pluriel(l.size(), "bête"), Age.FERME_PLACES, ", dont " + _pluriel(jeunes, "jeune") if jeunes > 0 else "", n, roundi(g[0] - g[1]), "" if g[1] == 0.0 else ", %d gardées pour elles" % roundi(g[1])]
		"enclos":
			var l: Array = v.betes(b)
			var prets: int = l.filter(v.privee).size()
			return "%s sur %d%s%s" % [_pluriel(l.size(), "bête"), Age.ENCLOS_PLACES, ", dont " + _pluriel(prets, "apprivoisée") if prets > 0 else "", ("\nBâtissez %s d'élevage pour elles" % ("un enclos" if v.sait("2A2") else "une ferme")) if prets > 0 and v.finis("ferme").is_empty() else ""]
		"marche":
			var l: Array = v.cite.du_marche(b.n)
			var dehors: int = l.filter(func(c): return c.etat != "charge").size()
			return "Achète et vend par lots de %d%s" % [Age3.LOT, "\n%s sur %d, dont %d en voyage" % [_pluriel(l.size(), "caravane"), Age3.CARAVANES, dehors] if v.sait("3B3") else ""] \
				+ ("\nNourriture pour les habitants : %d" % int(v.zones.vivres) if v.zones.familles() + v.gens.chez_eux() > 0 else "") + _achats() + (_etat_halle() if b.get("halle", false) else "")
		"civique":
			var dit := "Impôt : %d pièces par jour" % roundi(v.cite.impots()) if v.sait("3B2") else "Sans loi, pas encore d'impôt"
			return dit + ("\nAlliée : " + _cite(v.cite.allie) if v.cite.allie != "" else ("\nPas encore d'alliée" if v.sait("3D3") else ""))
		"bourg":
			return "Reçoit toutes les récoltes, garde %s nourriture de plus%s" % [Kit.nombre(Age3.BOURG_GARDE), "\n%d habitants sur %d vivent de ses champs" % [int(b.habitants), Age3.DOMAINE] if v.sait("3C2") else ""]
		"temple":
			return "Production + 25 %% à moins de %d m" % int(Age3.TEMPLE_R) if v.sait("3C3") else v.infos(b).sert
		"aqueduc":
			return "Habitants par logement + 50 %\nUn seul suffit pour toute la cité"
		"piege": return "Une chèvre est prise" if camp.commandes._dans_le_piege(b) > 0 else "Attend qu'une chèvre passe"
	return v.infos(b).sert


## Une mine ou un puits : son équipe et ce qu'elle tire du sol ; ou un simple dépôt, que le contrat remplit.
func _etat_mine(b: Dictionary) -> String:
	var v = camp.village
	var res: String = Age6.EXTRAIT[b.type][0]
	var nom: String = Village.LIVRES[res]
	if not v.vapeur.creuse(b):
		return "Dépôt : le %s arrive par contrat\n%d par jour" % [nom, v.contrats.combien()]
	var x: Array = v.vapeur.extraits[res]
	return "%d sur %d au travail%s\n%s : %s aujourd'hui, %s hier" % [camp.gens.occupes(b.n, "fabriquer"), v.par_atelier(b), "\nDes habitants viendront, ou envoyez-en d'un clic droit" if camp.gens.occupes(b.n, "fabriquer") == 0 else "",
		_maj(nom), Village.milliers(x[-1]), Village.milliers(x[0] if x.size() > 1 else 0)]


## Les camions d'une usine, le train d'une gare : où ils sont, et ce qu'ils attendent.
func _etat_convois(b: Dictionary, genre: String) -> String:
	var l: Array = camp.village.cite.convois_de(b.n, genre)
	var t := "%s sur %d" % [_pluriel(l.size(), genre), Age6.CAMIONS if genre == "camion" else Age6.TRAINS]
	for c in l:
		var attend: String = (camp.village.cite.attend(c) if genre == "camion" else camp.village.vapeur.arrete(c)) if c.etat == "charge" else ""
		t += "\n%s : %s" % [_cite(c.vers), {"charge": "attend, " + attend if attend != "" else "charge", "part": "en chemin", "loin": "sur place", "revient": "sur le retour"}[c.etat]]
	return t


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
	if _bandeau.suivre():
		_ranger_bandeau()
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
	if camp.village.monnaie and _actifs.has("or") and _actifs["or"][1] == "Or":
		_actifs["or"][1] = "Pièces"
		_bulle_or.tooltip_text = PIECES + (PIECES_V % [Village.nom_res("bois"), Village.nom_res("pierre")] if camp.village.age >= 5 else "")
	for r in _nombres:
		_nombres[r].text = Kit.nombre(camp.gens.stock[r])
		_actifs[r][0].text = "%s · %d" % [_actifs[r][1], qui[r]] if int(qui.get(r, 0)) > 0 else _actifs[r][1]
	_date.text = "Jour %d  ·  %d h" % [camp.jour(), int(camp.heure())]
	cadran.eclairer(camp.heure())
	var loge: int = camp.village.logements()
	var nous: int = camp.village.a_loger()
	_population.text = "%d / %d" % [nous, loge]
	_population.add_theme_color_override("font_color", Kit.TEXTE if nous < loge or loge == 8 else Kit.LIMBE)
	_bulle_population.tooltip_text = "Population\n%d personnes, %d places pour dormir, %d au plus %s" % [nous, loge, camp.village.population_max(), "à l'Âge I" if camp.village.age == 1 else "pour l'instant"]
	var chez_eux: int = camp.village.zones.familles() + camp.gens.chez_eux()
	if chez_eux > 0:
		_bulle_population.tooltip_text += "\nEt %d habitants installés dans les zones, familles comprises" % chez_eux
	if camp.village.cite.domaines() > 0:
		_bulle_population.tooltip_text += "\nEt %d habitants qui vivent seuls dans les villages" % camp.village.cite.domaines()
	_entrees[-1][4].text = "Personnes" if chez_eux + camp.village.cite.domaines() == 0 else "sur %s hab." % Kit.nombre(camp.village.habitants())
	var plein: int = camp.village.plafond()
	var mieux: String = " ; %s avec %s" % ["le double" if camp.village.age < 3 else "%d fois plus" % (2 * Age3.GRENIER), camp.village.un_grenier()] if camp.village.actifs("grenier").is_empty() else ""
	if camp.village.age > 1 and not camp.village.sait("2A3"):
		mieux += " ; 3 fois plus avec les techniques de stockage"
	_bulle_nourriture.tooltip_text = "Nourriture\n" + ("Viande, poisson, baies, grain et lait" if camp.village.age < 5 else "Les produits des marchés : grain, viande, poisson et lait") + "\n%s sait en garder %d%s" % [_maj(camp.village.le_lieu()), plein, mieux]
	_nombres[Monde.RES_NOURRITURE].add_theme_color_override("font_color", Kit.LIMBE if camp.gens.stock[Monde.RES_NOURRITURE] >= plein else Kit.TEXTE)
	_prendre_portraits()
	var o: int = camp.gens.sans_ouvrage().size()
	cadran.pastille(_oisifs, o)
	for v in _vitesses:
		_vitesses[v].set_pressed_no_signal(camp.pause if v == 0.0 else not camp.pause and is_equal_approx(v, camp.vitesse))


func _draw() -> void:
	for f in _flottants:
		var p := Vector3(f.pos.x, camp.hauteur(f.pos) + 2.4 + f.t * 0.9, f.pos.y)
		if camp._cam == null or camp._cam.is_position_behind(p):
			continue
		var e: Vector2 = camp._cam.unproject_position(p)
		var a := clampf((1.6 - f.t) / 0.5, 0.0, 1.0)
		var ic: Texture2D = fx.icon(Ordres.signe(f.res), 26, OCRE)
		draw_string_outline(Kit.police("fort"), e, "%+d" % f.combien, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 7, Color(0, 0, 0, a * 0.8))
		draw_string(Kit.police("fort"), e, "%+d" % f.combien, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(Kit.IVOIRE if f.combien > 0 else camp.commandes.ENNEMI, a))
		if ic:
			draw_texture(ic, e + Vector2(44, -22), Color(1, 1, 1, a))
