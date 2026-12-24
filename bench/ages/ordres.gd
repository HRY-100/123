extends RefCounted
## Ordres du camp sur le Cadran. Les outils suivent le bord du disque ; « Bâtir » ouvre l'orbite des
## constructions pour les personnes choisies, un bâtiment choisi ouvre celle de ses recherches.
## La touche B permet de prendre une case au clavier, à sa place dans la rangée.

const Kit := preload("res://bench/ui/kit.gd")
const Age := preload("res://bench/ages/age1.gd")
const Age2 := preload("res://bench/ages/age2.gd")
const TOUCHES := [KEY_Q, KEY_W, KEY_E, KEY_R, KEY_T, KEY_Y, KEY_A, KEY_S, KEY_D, KEY_F, KEY_G, KEY_H]   # places sur le clavier
enum {CHOISIR, BATIR, RECHERCHER, RAPPORTER, ARRETER, DEMOLIR}
## Nom, icône, explication.
const OUTILS := [["Choisir", "groupe", "Choisir des personnes ou un bâtiment sur la carte"], ["Bâtir", "batir", "Constructions (B)"],
	["Rechercher", "bulb", "Recherches du bâtiment choisi, ou de %s"], ["Rapporter", "panier", "Rapporter au dépôt le plus proche (R)"],
	["S'arrêter", "stop", "Laisser l'ouvrage en cours (X)"], ["Démolir", "eraser", "Démolir le bâtiment choisi ; un chantier est rendu (Suppr)"]]
const SIGNES := {"nourriture": "viande", "bois": "bois", "pierre": "pierre"}

var camp
var hud
var cadran
var cases: Array = []                # {bouton, action, etat, aide, prix, lettre, bas, vu} : constructions ou recherches du moment
var _batir: Array = []               # les cases des constructions, faites une fois
var _montre := ""
var _bati := false                   # l'orbite des constructions est demandée


static func prix_texte(prix: Dictionary) -> String:
	return ", ".join(prix.keys().map(func(r): return "%d %s" % [prix[r], r]))


## Les nombres et leurs signes restent ensemble en fin de ligne.
static func lier(t: String) -> String:
	for s in [[" %", "\u00a0%"], [" ;", "\u00a0;"], [" :", "\u00a0:"], ["+ ", "+\u00a0"], ["× ", "×\u00a0"]]:
		t = t.replace(s[0], s[1])
	return RegEx.create_from_string("(\\d) (?=[a-z])|(min) (?=\\d)").sub(t, "$1$2\u00a0", true)


## « 1 min 30 »
static func duree_texte(s: float) -> String:
	var n := roundi(s)
	@warning_ignore("integer_division")
	return "%d s" % n if n < 60 else ("%d min" % (n / 60) if n % 60 == 0 else "%d min %02d" % [n / 60, n % 60])


func monter() -> void:
	for i in OUTILS.size():
		var b := Kit.bouton(OUTILS[i][0], _outil.bind(i))
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		cadran.ajouter_outil(b, OUTILS[i][1])
	for t in [[BATIR, 58.0, 15.0], [RECHERCHER, 76.0, 14.0]]:
		var o: Control = cadran.ajouter_orbite(t[0])
		o.set_meta("haut", t[1])
		o.set_meta("police", t[2])
	for type in Age.MENU:
		_case(BATIR, camp.village.forme(type).court, func(): camp.commandes.preparer(type), _etat_bat.bind(type), _aide_bat.bind(type), func(): return camp.village.prix_bat(type))
	_batir = cases
	cases = []
	cadran.range_.connect(_ranger)


func _outil(i: int) -> void:
	match i:
		CHOISIR:
			fermer()
			camp.commandes.pose = ""
			if not camp.commandes.objet.is_empty():
				camp.commandes.objet = {}
		BATIR:
			_bati = not _bati
			if not _bati:
				camp.commandes.pose = ""
		RECHERCHER:
			if not camp.commandes.objet.get("genre", "") in ["batiment", "tente"]:
				camp.commandes.choisir([])
				camp.commandes.objet = {"genre": "tente", "n": 0}
		RAPPORTER:
			camp.commandes.agir({"genre": "tente", "n": -1})
		ARRETER:
			camp.commandes.arreter()
		DEMOLIR:
			camp.commandes.retirer()


func suivre() -> void:
	var cmd = camp.commandes
	var cle := ""
	if not cmd.choix.is_empty():
		cle = "gens"
	elif cmd.objet.get("genre", "") in ["batiment", "tente"]:
		var b: Dictionary = camp.village.batiments.get(cmd.objet.n, {})
		if not b.is_empty():
			cle = "%d %s" % [b.n, b.fini]
	if cle != _montre:
		_montre = cle
		if cle != "gens":
			_bati = false
		_refaire(cle)
	var outil := CHOISIR
	if cle == "gens":
		outil = BATIR if _bati else CHOISIR
	elif not cases.is_empty():
		outil = RECHERCHER
	if cadran.outil != outil:
		cadran.choisir(outil)
		cadran.ranger()
	for i in OUTILS.size():
		var b: Button = cadran.outils[i]
		b.set_pressed_no_signal(i == outil)
		b.disabled = cmd.choix.is_empty() if i in [BATIR, RAPPORTER, ARRETER] else i == DEMOLIR and (cmd.objet.get("genre", "") != "batiment" or not camp.village.batiments.has(cmd.objet.n))
		b.tooltip_text = OUTILS[i][2].replace("%s", camp.village.maison()) + ("\nIl faut d'abord choisir %s" % ("un bâtiment" if i == DEMOLIR else "des personnes") if b.disabled else "")
	for c in cases:
		_peindre(c)


## Une rangée d'options est à l'écran.
func ouvert() -> bool:
	return cadran.ouvert >= 0


## Touche B : les cases du moment prennent une lettre. Faux s'il n'y en a pas.
func lettrer() -> bool:
	_bati = not camp.commandes.choix.is_empty()
	return _bati or not cases.is_empty()


## Referme les constructions ; faux si elles ne l'étaient pas.
func fermer() -> bool:
	var avant := _bati
	_bati = false
	return avant


func _refaire(cle: String) -> void:
	if cle == "gens":
		cases = _batir
		return
	cases = []
	if cle == "":
		return
	Kit.vider(cadran.orbites[RECHERCHER])
	var b: Dictionary = camp.village.batiments[int(cle)]
	if not b.fini:
		return
	if b.type == "tente":
		_case(RECHERCHER, "Faire venir\nune personne", _lancer.bind(b, "personne"), _etat.bind(b, "personne"), _aide.bind(b, "personne"), func(): return Age.PERSONNE)
	for code in Age.EVOS:
		if Age.EVOS[code][1] == b.type:
			_case(RECHERCHER, _en_deux(Age.EVOS[code][0]), _lancer.bind(b, code), _etat.bind(b, code), _aide.bind(b, code), func(): return Age.prix_evo(code), code)
	if b.type == "tente" and camp.village.age == 1:
		_case(RECHERCHER, "Passer à\nl'Âge II", _lancer.bind(b, Age2.PASSAGE), _etat.bind(b, Age2.PASSAGE), _aide.bind(b, Age2.PASSAGE), Age2.prix, Age2.PASSAGE)
	if not cases.is_empty():
		cadran.ranger()


## Coupe un nom en deux lignes à peu près égales.
static func _en_deux(t: String) -> String:
	var mieux := -1
	for i in t.length():
		if t[i] == " " and (mieux < 0 or absi(2 * i - t.length()) < absi(2 * mieux - t.length())):
			mieux = i
	return t if mieux < 0 else t.substr(0, mieux) + "\n" + t.substr(mieux + 1)


func _case(orbite: int, nom: String, action: Callable, etat: Callable, aide: Callable, prix: Callable, code := "") -> void:
	var b := Kit.bouton(nom + "\n ", action)   # la dernière ligne est celle du prix
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = true
	var bas := Kit.rangee(4)
	bas.alignment = BoxContainer.ALIGNMENT_CENTER
	bas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(bas)
	var l := Kit.texte(18, "", Kit.sur_fond(Kit.LIMBE))
	l.add_theme_font_override("font", Kit.police("fort"))
	l.add_theme_stylebox_override("normal", Kit.cadre(Kit.LIMBE, 8, Kit.RIEN, 0))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 26
	l.position = Vector2(-7, -9)
	l.visible = false
	b.add_child(l)
	cadran.orbites[orbite].add_child(b)
	cases.append({"bouton": b, "action": action, "etat": etat, "aide": aide, "prix": prix, "code": code, "lettre": l, "bas": bas, "vu": "?"})


## Le prix se pose sur la dernière ligne du bouton.
func _ranger() -> void:
	for c in _batir + (cases if cases != _batir else []):
		var b: Button = c.bouton
		if not is_instance_valid(b):
			continue
		var h: float = Kit.police("fort").get_height(b.get_theme_font_size("font_size"))
		c.bas.position = Vector2(0, b.size.y * 0.5 + h * (b.text.count("\n") - 1) * 0.5)
		c.bas.size = Vector2(b.size.x, h)
		c.vu = "?"


func _peindre(c: Dictionary) -> void:
	var b: Button = c.bouton
	var etat: String = c.etat.call()
	var prix: Dictionary = c.prix.call()
	b.tooltip_text = c.aide.call()
	b.set_pressed_no_signal(etat == "choisi")
	c.lettre.visible = camp.commandes.grille
	if camp.commandes.grille:
		c.lettre.text = _lettre(cases.find(c))
	var fait := "%d %%" % int(camp.village.avance(c.code) * 100.0) if etat == "cours" else ""
	var manque: Array = prix.keys().filter(func(r): return camp.gens.stock[r] < prix[r])
	var vu := "%s %s %s %s" % [etat, prix, fait, manque]
	if vu == c.vu:
		return
	c.vu = vu
	b.modulate.a = 0.5 if etat == "verrou" else 1.0
	Kit.vider(c.bas)
	var taille: int = b.get_theme_font_size("font_size")
	var encre := Kit.ENCRE if etat == "choisi" else Kit.LIMBE
	if etat in ["acquis", "cours"]:
		if etat == "acquis":
			c.bas.add_child(hud._icone("acquis", int(taille * 0.9), Kit.BON))
		c.bas.add_child(_mot("Acquis" if etat == "acquis" else fait, taille, Kit.BON if etat == "acquis" else encre))
		return
	for r in prix:
		var col := Kit.MAUVAIS if r in manque and etat != "choisi" else encre
		c.bas.add_child(_mot(str(prix[r]), taille, col))
		c.bas.add_child(hud._icone(SIGNES[r], int(taille * 0.9), col))


func _mot(t: String, taille: int, col: Color) -> Label:
	var l := Kit.texte(taille, t, col)
	l.add_theme_font_override("font", Kit.police("fort"))
	return l


## Lettre imprimée à cette place : A Z E R T Y sur un clavier français.
static func _lettre(k: int) -> String:
	if k >= TOUCHES.size():
		return ""
	var c: Key = TOUCHES[k]
	if DisplayServer.get_name() != "headless":
		c = DisplayServer.keyboard_get_label_from_physical(c)
	return OS.get_keycode_string(c)


## Case prise au clavier ; faux si cette touche n'en désigne aucune.
func prendre(physique: Key) -> bool:
	var k := TOUCHES.find(physique)
	if k < 0 or k >= cases.size():
		return false
	cases[k].action.call()
	return true


# --- Bâtir -----------------------------------------------------------------------------------

func _etat_bat(type: String) -> String:
	if camp.commandes.pose == type:
		return "choisi"
	if camp.village.verrou(type) != "":
		return "verrou"
	return "pauvre" if camp.village.manque_pour(camp.village.prix_bat(type)) != "" else ""


func _aide_bat(type: String) -> String:
	var info: Dictionary = camp.village.forme(type)
	var t := "%s\n%s\n%s · %s à une personne" % [info.nom, info.sert, prix_texte(camp.village.prix_bat(type)), duree_texte(info.temps)]
	for raison in [camp.village.verrou(type), camp.village.manque_pour(camp.village.prix_bat(type))]:
		if raison != "":
			return t + "\n" + raison
	return t


# --- Chercher --------------------------------------------------------------------------------

func _lancer(b: Dictionary, quoi: String) -> void:
	var raison: String = camp.village.empeche(b, quoi)
	if raison != "":
		hud.dire(raison)
	else:
		camp.village.lancer(b, quoi)


func _etat(b: Dictionary, quoi: String) -> String:
	if quoi != "personne":
		if camp.village.sait(quoi):
			return "acquis"
		if camp.village.en_recherche(quoi):
			return "cours"
		if (camp.village.attend_passage() if quoi == Age2.PASSAGE else camp.village.verrou(quoi)) != "":
			return "verrou"
	return "pauvre" if camp.village.empeche(b, quoi) != "" else ""


func _aide(b: Dictionary, quoi: String) -> String:
	var raison: String = camp.village.empeche(b, quoi)
	var t := ""
	if quoi == "personne":
		t = "Accueillir une personne\nUne personne nomade rejoint le %s, s'il y a de quoi la nourrir et la loger.\n%s · %s" % [camp.village.lieu(), prix_texte(Age.PERSONNE), duree_texte(camp.village.duree(quoi))]
	elif quoi == Age2.PASSAGE:
		t = "Passer à l'Âge II · Néolithique\nDes générations passent : vos bâtiments changent de forme et chacun laisse sa place\nà quelqu'un de sa famille. Rien n'est perdu, et l'on ne revient pas en arrière.\n%s · %s" % [prix_texte(Age2.prix()), duree_texte(camp.village.duree(quoi))]
	else:
		t = "%s\n%s\n%s · %s" % [Age.EVOS[quoi][0], Age.EVOS[quoi][4], prix_texte(Age.prix_evo(quoi)), duree_texte(camp.village.duree(quoi))]
	return t + ("\n" + raison if raison != "" else "")
