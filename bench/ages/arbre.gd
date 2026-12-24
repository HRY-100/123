extends "res://bench/ui/fenetre.gd"
## L'arbre de l'Âge I : les évolutions par branche, les bâtiments, et où en est le passage à
## l'Âge II. Se consulte, comme l'arbre des technologies d'Age of Empires ; on cherche dans les
## bâtiments. Les données viennent d'age1.gd.

const Age := preload("res://bench/ages/age1.gd")
const Ordres := preload("res://bench/ages/ordres.gd")
const OCRE := Color(0.93, 0.52, 0.33)

var camp


func _init() -> void:
	super(1500.0, 900.0)
	titrer("Arbre de l'Âge I", "Préhistoire")
	pied.add_child(Kit.vide_extensible())
	pied.add_child(Kit.principal(Kit.bouton("Fermer", fermer, 220.0, 66.0)))


func montrer() -> void:
	Kit.vider(corps)
	var v = camp.village
	for br in Age.BRANCHES:
		var codes := Age.EVOS.keys().filter(func(c): return c[0] == br[0])
		var fait := codes.filter(v.sait).size()
		_rang("%s  ·  %d sur %d" % [br[1], fait, codes.size()], codes.map(_evolution))
	var bats := Age.MENU.filter(func(t): return t != "piege")
	_rang("Bâtiments", (["tente"] + bats).map(_batiment))
	corps.add_child(Kit.titre(22, "Vers l'Âge II · Néolithique", Kit.LIMBE))
	corps.add_child(Kit.texte(20, "Les trois premières conditions, et l'une des deux voies. Le passage lui-même n'est pas encore dans le jeu.", Kit.DISCRET, true))
	for c in v.conditions():
		var r := Kit.rangee(12)
		r.add_child(_image("acquis" if c[1] else "stop", 24, Kit.BON if c[1] else Kit.DISCRET))
		r.add_child(Kit.texte(22, c[0], Kit.TEXTE if c[1] else Kit.DISCRET, true))
		corps.add_child(r)


func _rang(nom: String, cartes: Array) -> void:
	corps.add_child(Kit.titre(22, nom, Kit.LIMBE))
	var f := Kit.flot(12)
	for c in cartes:
		f.add_child(c)
	corps.add_child(f)


func _image(nom: String, taille: int, col: Color) -> TextureRect:
	var t := TextureRect.new()
	t.texture = fx.icon(nom, taille, col)
	t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	return t


## etat : « acquis », « cours », « possible » ou « verrou ».
func _carte(icone: String, nom: String, effet: String, bas: String, etat: String) -> Control:
	var col: Color = {"acquis": Kit.BON, "cours": Kit.LIMBE, "possible": Kit.IVOIRE}.get(etat, Color(Kit.LIMBE, 0.16))
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Kit.cadre(Kit.CARTE if etat != "verrou" else Color(Kit.CARTE, 0.45), 18, Color(col, minf(col.a, 0.75)), 14))
	p.custom_minimum_size = Vector2(272.0, 0.0)
	p.set_meta("etat", etat)
	p.set_meta("nom", nom)
	var r := Kit.rangee(12)
	p.add_child(r)
	var im := _image(icone, 38, OCRE if etat != "verrou" else Kit.DISCRET)
	im.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	r.add_child(im)
	var v := Kit.pile(3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var t := Kit.texte(21, nom, Kit.TEXTE if etat != "verrou" else Kit.DOUX, true)
	t.add_theme_font_override("font", Kit.police("fort"))
	v.add_child(t)
	v.add_child(Kit.texte(19, Ordres.lier(effet), Kit.DOUX if etat != "verrou" else Kit.DISCRET, true))
	v.add_child(Kit.texte(18, Ordres.lier(bas), {"acquis": Kit.BON, "cours": Kit.LIMBE}.get(etat, Kit.DISCRET), true))
	r.add_child(v)
	return p


func _evolution(code: String) -> Control:
	var v = camp.village
	var e: Array = Age.EVOS[code]
	var etat := "acquis" if v.sait(code) else ("cours" if v.en_recherche(code) else ("possible" if v.verrou(code) == "" else "verrou"))
	var ou: String = Age.BATS[e[1]].nom
	var bas := ""
	match etat:
		"acquis": bas = "Acquis"
		"cours": bas = "Recherche en cours"
		"possible": bas = "%s · %s · %s" % [ou, Ordres.prix_texte(Age.prix_evo(code)), Ordres.duree_texte(v.duree(code))]
		_: bas = v.verrou(code)
	return _carte(e[5], e[0], e[4], bas, etat)


func _batiment(type: String) -> Control:
	var v = camp.village
	var info: Dictionary = Age.BATS[type]
	var n: int = v.finis(type).size()
	var etat := "acquis" if n > 0 else ("possible" if v.verrou(type) == "" else "verrou")
	var prix := Ordres.prix_texte(v.prix_bat(type))
	return _carte(info.icone, info.nom, info.sert, ("En service : %d" % n) if n > 0 else (prix if etat == "possible" else v.verrou(type)), etat)
