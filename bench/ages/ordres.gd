extends HBoxContainer
## Ordres du camp, en bas à gauche, comme dans Age of Empires : avec des personnes choisies, la
## grille des bâtiments à poser ; avec un bâtiment choisi, ses recherches. La touche B permet de
## prendre une case au clavier, à sa place dans la grille.

const Kit := preload("res://bench/ui/kit.gd")
const Age := preload("res://bench/ages/age1.gd")
const COLONNES := 6
const COTE := 62.0
const TOUCHES := [KEY_Q, KEY_W, KEY_E, KEY_R, KEY_T, KEY_Y, KEY_A, KEY_S, KEY_D, KEY_F, KEY_G, KEY_H]   # places sur le clavier

var camp
var hud
var cases: Array = []                # {bouton, action, etat, aide, lettre}
var _montre := ""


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
		_refaire(cle)
	for c in cases:
		_peindre(c)


func vide() -> bool:
	return _montre == ""


func _refaire(cle: String) -> void:
	cases = []
	Kit.vider(self)
	if cle == "":
		return
	var g := GridContainer.new()
	g.columns = COLONNES
	g.add_theme_constant_override("h_separation", 7)
	g.add_theme_constant_override("v_separation", 7)
	var v := Kit.pile(7)
	if cle == "gens":
		for type in Age.MENU:
			_case(g, Age.BATS[type].icone, func(): camp.commandes.preparer(type), _etat_bat.bind(type), _aide_bat.bind(type))
		add_child(g)
		v.add_child(hud._bouton("stop", "S'arrêter (X)", func(): camp.commandes.arreter(), COTE))
		v.add_child(hud._bouton("panier", "Rapporter au dépôt le plus proche (R)", func(): camp.commandes.agir({"genre": "tente", "n": -1}), COTE))
		add_child(v)
		return
	var b: Dictionary = camp.village.batiments[int(cle)]
	if b.fini:
		if b.type == "tente":
			_case(g, "groupe", _lancer.bind(b, "personne"), _etat.bind(b, "personne"), _aide.bind(b, "personne"))
		for code in Age.EVOS:
			if Age.EVOS[code][1] == b.type:
				_case(g, Age.EVOS[code][5], _lancer.bind(b, code), _etat.bind(b, code), _aide.bind(b, code))
		if g.get_child_count() > 0:
			g.columns = mini(COLONNES, g.get_child_count())
			add_child(g)
		else:
			g.free()
	else:
		g.free()
	if b.n > 0:
		v.add_child(hud._bouton("eraser", "Démolir (Suppr)" if b.fini else "Annuler le chantier : tout est rendu (Suppr)", func(): camp.commandes.retirer(), COTE))
		add_child(v)


func _case(g: GridContainer, icone: String, action: Callable, etat: Callable, aide: Callable) -> void:
	var b: Button = hud._bouton(icone, "", action, COTE)
	var l := Kit.texte(17, "", Kit.IVOIRE)
	l.add_theme_font_override("font", Kit.police("fort"))
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.position = Vector2(6, 1)
	b.add_child(l)
	g.add_child(b)
	cases.append({"bouton": b, "action": action, "etat": etat, "aide": aide, "lettre": l, "vu": ""})


func _peindre(c: Dictionary) -> void:
	var e: String = c.etat.call()
	var b: Button = c.bouton
	b.tooltip_text = c.aide.call()
	c.lettre.text = _lettre(cases.find(c)) if camp.commandes.grille else ""
	if e == c.vu:
		return
	c.vu = e
	b.modulate = {"verrou": Color(1, 1, 1, 0.32), "pauvre": Color(1.0, 0.62, 0.55, 0.75), "cours": Color(0.72, 0.9, 1.0), "acquis": Color(0.62, 1.0, 0.72, 0.8), "choisi": Color(1.0, 0.72, 0.42)}.get(e, Color.WHITE)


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
	var info: Dictionary = Age.BATS[type]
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
		if camp.village.verrou(quoi) != "":
			return "verrou"
	return "pauvre" if camp.village.empeche(b, quoi) != "" else ""


func _aide(b: Dictionary, quoi: String) -> String:
	var raison: String = camp.village.empeche(b, quoi)
	var t := ""
	if quoi == "personne":
		t = "Accueillir une personne\nUne personne nomade rejoint le camp, s'il y a de quoi la nourrir et la loger.\n%s · %s" % [prix_texte(Age.PERSONNE), duree_texte(camp.village.duree(quoi))]
	else:
		t = "%s\n%s\n%s · %s" % [Age.EVOS[quoi][0], Age.EVOS[quoi][4], prix_texte(Age.prix_evo(quoi)), duree_texte(camp.village.duree(quoi))]
	return t + ("\n" + raison if raison != "" else "")
