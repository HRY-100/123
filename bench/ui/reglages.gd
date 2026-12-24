extends "res://bench/ui/fenetre.gd"
## Paramètres, répartis en onglets. Les onglets sont à gauche ; sur un écran étroit, ils passent
## au-dessus et chaque choix passe sous son libellé. Chaque changement est appliqué aussitôt.
## Le satellite marque l'onglet ; les lignes montent ou descendent selon l'onglet choisi.

const Satellite := preload("res://bench/ui/satellite.gd")
const Roulis := preload("res://bench/ui/roulis.gd")

const ICONES := {"Affichage": "ecran", "Graphismes": "image", "Interface": "gear", "Jeu": "flag", "Réalisme": "weather", "Son": "son"}
const POURCENTS := ["0", "25", "50", "75", "100"]

## Onglet → phrase d'introduction et lignes [libellé, clé, choix, défaut, explication, type] ;
## type « b » : oui/non, « s » : taille de l'interface.
const ONGLETS := {
	"Affichage": ["La fenêtre du jeu et sa fluidité.", [
		["Mode", "affichage", ["Fenêtre", "Plein écran"], 1, "", ""],
		["Taille de la fenêtre", "fenetre", ["1280×720", "1600×900", "1920×1080"], 1, "En mode Fenêtre.", ""],
		["Synchronisation verticale", "vsync", ["Non", "Oui"], 1, "Évite que l'image se déchire.", "b"],
		["Images par seconde", "limite_ips", ["30", "60", "120", "Libre"], 1, "Le maximum à ne pas dépasser.", ""]]],
	"Graphismes": ["La beauté de l'image contre la vitesse du jeu.", [
		["Qualité automatique", "qualite_auto", ["Non", "Oui"], 1, "Baisse les réglages les plus coûteux sous 60 images par seconde, puis les remonte.", "b"],
		["Résolution 3D", "resolution", ["67 %", "80 %", "100 %"], 2, "Plus basse : plus rapide.", ""],
		["Anticrénelage", "msaa", ["Désactivé", "2×", "4×"], 1, "Adoucit les bords.", ""],
		["Ombres", "ombres", ["Simples", "Douces"], 1, "", ""],
		["Reflets à l'écran", "ssr", ["Non", "Oui"], 1, "Eau et routes. Coûteux.", "b"],
		["Lumière renvoyée", "ssil", ["Non", "Oui"], 1, "Murs et sol. Coûteux.", "b"],
		["Ombre des angles", "ssao", ["Non", "Oui"], 1, "", "b"],
		["Reflets sur les vitres", "reflets", ["Non", "Oui"], 0, "Très coûteux.", "b"],
		["Herbe en 3D", "herbe", ["Non", "Oui"], 1, "Change à la prochaine ville ouverte.", "b"]]],
	"Interface": ["Les textes, les boutons et leurs mouvements.", [
		["Taille de l'interface", "echelle", ["Petite", "Normale", "Grande", "Très grande"], 1, "S'ajoute à l'adaptation automatique à l'écran.", "s"],
		["Animations", "animations", ["Réduites", "Normales"], 1, "Réduites : écran d'accueil calme, panneaux sans mouvement.", "b"],
		["Mesures à l'écran", "mesures", ["Non", "Oui"], 0, "Images par seconde et mémoire.", "b"]]],
	"Jeu": ["Le confort de la partie.", [
		["Sauvegarde automatique", "sauvegarde_auto", ["Non", "Oui"], 1, "À chaque fin de mois et en quittant.", "b"],
		["Rattrapage d'absence", "rattrapage", ["Désactivé", "Activé"], 1, "La ville vit sans vous : 1 jour par minute, 30 au plus.", ""],
		["Météo automatique", "meteo_auto", ["Non", "Oui"], 1, "", "b"]]],
	"Réalisme": ["Ce qui peut arriver à la ville. S'applique aussi à la partie en cours.", [
		["Épisodes climatiques", "episodes", ["Désactivés", "Réduits", "Normaux"], 1, "Canicule, inondation, sécheresse.", ""],
		["Pannes des réseaux", "pannes", ["Désactivées", "Réduites", "Normales"], 1, "Électricité, eau, déchets.", ""],
		["Décès liés aux incidents", "deces_incidents", ["Désactivés", "Réduits", "Réalistes"], 1, "Quand les secours arrivent trop tard.", ""],
		["Élections municipales", "elections", ["Aucune", "3 ans", "6 ans", "9 ans"], 2, "Durée du mandat. 6 ans : 18 jours de jeu.", ""],
		["Fin de partie par faillite", "fin_faillite", ["Désactivée", "Activée"], 1, "Après 12 mois de tutelle.", ""]]],
	"Son": ["La musique change avec l'âge. Les bruits de la ville et de l'interface arriveront plus tard.", [
		["Volume général", "son_general", POURCENTS, 4, "", ""],
		["Musique", "son_musique", POURCENTS, 2, "", ""],
		["Ambiance de la ville", "son_ambiance", POURCENTS, 3, "Circulation, pluie.", ""],
		["Sons de l'interface", "son_interface", POURCENTS, 2, "", ""]]],
}

static var dernier := "Affichage"   # onglet rouvert la fois suivante

var lire: Callable       # (clé, défaut) → valeur
var ecrire: Callable     # (clé, valeur) : enregistre et applique
var onglet := ""
var satellite := Satellite.new(Satellite.GAUCHE)
var _deux: BoxContainer
var _barre: BoxContainer
var _page: VBoxContainer
var _boutons := {}


func _init(lire_: Callable, ecrire_: Callable) -> void:
	super(1560.0, 720.0)
	lire = lire_
	ecrire = ecrire_


func _ready() -> void:
	titrer("Paramètres")
	pied.add_child(Kit.vide_extensible())
	pied.add_child(Kit.principal(Kit.bouton("Terminé", fermer, 220.0, 66.0)))
	# Les onglets restent en place ; seule la page défile.
	_deux = BoxContainer.new()
	_deux.add_theme_constant_override("separation", 26)
	_pile.remove_child(defil)
	_pile.add_child(_deux)
	_pile.move_child(_deux, 1)
	_barre = BoxContainer.new()
	_barre.add_theme_constant_override("separation", 8)
	_deux.add_child(_barre)
	_deux.add_child(defil)
	defil.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for nom in ONGLETS:
		var o := Kit.bouton(nom, montrer.bind(nom), 0.0, 62.0)
		o.toggle_mode = true
		o.add_theme_font_size_override("font_size", 23)
		for st in ["normal", "hover", "pressed", "hover_pressed"]:
			var c := Kit.cadre(Color(Kit.LIMBE, 0.07) if st == "hover" else Kit.RIEN, Kit.ROND, Kit.RIEN, 12)
			c.content_margin_left = 52.0
			o.add_theme_stylebox_override(st, c)
		o.add_theme_color_override("font_color", Color(0.765, 0.792, 0.839))
		if fx:
			fx.set_icon(o, ICONES[nom], 26)
		_barre.add_child(o)
		_boutons[nom] = o
	var m := MarginContainer.new()   # la barre de défilement ne touche pas les choix
	m.add_theme_constant_override("margin_right", 16)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	corps.add_child(m)
	_page = Kit.pile(12)
	m.add_child(_page)
	satellite.fx = fx
	satellite.retrait = 28.0
	cadre.add_child(satellite)
	montrer(dernier)


func ouvrir() -> void:
	montrer(onglet if onglet != "" else dernier)   # les valeurs ont pu changer ailleurs
	super()


## Les onglets au-dessus de la page si la place manque en largeur.
func ajuster() -> void:
	if _barre and is_visible_in_tree():
		var haut := etroite()
		_deux.vertical = haut
		_barre.vertical = not haut
		_barre.custom_minimum_size.x = 0.0 if haut else 290.0
		for o in _barre.get_children():
			(o as Button).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			(o as Button).alignment = HORIZONTAL_ALIGNMENT_CENTER if haut else HORIZONTAL_ALIGNMENT_LEFT
			(o as Button).add_theme_font_size_override("font_size", 20 if haut else 23)
			for st in ["normal", "hover", "pressed", "hover_pressed"]:
				(o as Button).get_theme_stylebox(st).content_margin_left = 12.0 if haut else 52.0
		satellite.cote = Satellite.HAUT if haut else Satellite.GAUCHE
	super()
	if _barre and is_visible_in_tree() and etroite():
		defil.custom_minimum_size.y = maxf(120.0, defil.custom_minimum_size.y - 88.0)


func _elements() -> Array:
	return [_barre] + _page.get_children()


func montrer(nom: String) -> void:
	var avant := ONGLETS.keys().find(onglet)
	onglet = nom if ONGLETS.has(nom) else "Affichage"
	dernier = onglet
	for k in _boutons:
		(_boutons[k] as Button).set_pressed_no_signal(k == onglet)
	satellite.viser(_boutons[onglet])
	Kit.vider(_page)
	_page.add_child(Kit.texte(21, ONGLETS[onglet][0], Kit.DISCRET, true))
	for r in ONGLETS[onglet][1]:
		_page.add_child(_ligne(r))
	defil.scroll_vertical = 0
	Kit.focaliser(_page)
	var ici := ONGLETS.keys().find(onglet)
	if ici != avant and avant >= 0 and fx and not fx.reduce and is_visible_in_tree():
		Orbite.monter(_page, 1 if ici > avant else -1)


## Libellé et explication à gauche, choix à droite ; les choix passent dessous si la place manque.
func _ligne(r: Array) -> PanelContainer:
	var boite := PanelContainer.new()
	var st := Kit.cadre(Kit.RIEN, 0, Kit.RIEN, 10)
	st.border_width_top = 1
	st.border_color = Color(Kit.LISERE, 0.13)
	st.content_margin_left = 4.0
	st.content_margin_right = 4.0
	boite.add_theme_stylebox_override("panel", st)
	var f := Kit.flot(12)
	boite.add_child(f)
	var v := Kit.pile(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.custom_minimum_size.x = 380
	var t := Kit.texte(23, r[0], Kit.TEXTE, true)
	t.add_theme_font_override("font", Kit.police("fort"))
	v.add_child(t)
	if String(r[4]) != "":
		v.add_child(Kit.texte(18, r[4], Kit.DISCRET, true))
	f.add_child(v)
	var seg := Roulis.new(r[2], valeur(r), 580.0, fx)
	seg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seg.choisi.connect(func(i: int): choisir(r, i))
	f.add_child(seg)
	return boite


## Rang du choix en cours.
func valeur(r: Array) -> int:
	match String(r[5]):
		"b":
			return 1 if bool(lire.call(r[1], int(r[3]) == 1)) else 0
		"s":
			var i := Preferences.Echelle.CHOIX.find(float(lire.call(r[1], 1.0)))
			return 1 if i < 0 else i
	return int(lire.call(r[1], r[3]))


const Preferences := preload("res://bench/ui/preferences.gd")


func choisir(r: Array, i: int) -> void:
	var v: Variant = i
	match String(r[5]):
		"b":
			v = i == 1
		"s":
			v = Preferences.Echelle.CHOIX[i]
	ecrire.call(r[1], v)
