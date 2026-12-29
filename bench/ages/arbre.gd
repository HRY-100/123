extends "res://bench/ui/fenetre.gd"
## L'arbre des évolutions : celles de l'âge en cours par branche et ses bâtiments, puis celles des âges
## d'avant, et où en est le passage à l'âge suivant. Se consulte, comme l'arbre des technologies d'Age
## of Empires ; on cherche dans les bâtiments. Les données viennent d'age1.gd à age7.gd.

const Age := preload("res://bench/ages/age1.gd")
const Age2 := preload("res://bench/ages/age2.gd")
const Age3 := preload("res://bench/ages/age3.gd")
const Age4 := preload("res://bench/ages/age4.gd")
const Age5 := preload("res://bench/ages/age5.gd")
const Age6 := preload("res://bench/ages/age6.gd")
const Age7 := preload("res://bench/ages/age7.gd")
const Fenetres := preload("res://bench/ages/fenetres.gd")
const Ordres := preload("res://bench/ages/ordres.gd")
const Village := preload("res://bench/ages/village.gd")

var camp


func _init() -> void:
	super(1500.0, 900.0)
	titrer(Fenetres.dire_age("Arbre de l'Âge I"), ["", Kit.NOMS[1], "Âge II, puis Âge I", "Âge III, puis Âges II et I", "Âge IV, puis Âges III, II et I", "Âge V, puis Âges IV, III, II et I", "Âge VI, puis Âges V, IV, III, II et I", "Âge VII, puis Âges VI, V, IV, III, II et I"][Kit.age])
	pied.add_child(Kit.vide_extensible())
	pied.add_child(Kit.principal(Kit.bouton("Fermer", fermer, 220.0, 66.0)))


func montrer() -> void:
	Kit.vider(corps)
	var v = camp.village
	var derniers: Array = Age5.FORMES.keys().filter(func(x): return v.forme(x).modele == Age5.FORMES[x].modele) if v.age > 4 else []   # ceux qui ont déjà leur forme de l'Âge V
	var neufs: Array = Age4.FORMES.keys().filter(func(x): return v.forme(x).modele == Age4.FORMES[x].modele) if v.age > 3 else []   # de même pour l'Âge IV
	var changes: Array = Age3.FORMES.keys().filter(func(x): return v.forme(x).modele == Age3.FORMES[x].modele)   # déjà dans leur forme de l'Âge III
	var refaits: Array = Age6.FORMES.keys().filter(func(x): return v.forme(x).modele == Age6.FORMES[x].modele) if v.age > 5 else []   # et pour l'Âge VI
	var modernes: Array = Age7.FORMES.keys() if v.age > 6 else []   # et pour l'Âge VII, dès le passage
	for l in [derniers, neufs, changes, refaits]:
		for x in modernes:
			l.erase(x)
	if v.age > 6:
		_age(7, "Âge VII · ", [], [], modernes)
		corps.add_child(Kit.texte(20, "Les évolutions et les autres bâtiments de l'Âge VII ne sont pas encore dans le jeu.", Kit.DISCRET, true))
	if v.age > 5:
		_age(6, "Âge VI · ", Age6.BRANCHES, Age6.EVOS.keys(), refaits + Age6.BATS.keys())
	if v.age > 4:
		_age(5, "Âge V · ", Age5.BRANCHES, Age5.EVOS.keys(), derniers + Age5.BATS.keys().filter(func(x): return not x in refaits))
	if v.age > 3:
		_age(4, "Âge IV · ", Age4.BRANCHES, Age4.EVOS.keys(), neufs + Age4.BATS.keys().filter(func(x): return not x in derniers and not x in refaits and not x in modernes))
	if v.age > 2:
		_age(3, "Âge III · ", Age3.BRANCHES, Age3.EVOS.keys(), changes + Age3.BATS.keys())
	changes += neufs + derniers + refaits + modernes
	if v.age > 1:
		var bats: Array = Age2.FORMES.keys() + Age2.BATS.keys().filter(func(x): return not Age2.FORMES.has(x))
		_age(2, "Âge II · ", Age2.BRANCHES, Age2.EVOS.keys(), bats.filter(func(x): return not x in changes))
		_age(1, "Âge I · ", Age.BRANCHES, Age.EVOS.keys(), Age.MENU.filter(func(x): return x != "piege" and not Age2.FORMES.has(x) and not x in changes))
	else:
		_age(1, "", Age.BRANCHES, Age.EVOS.keys(), ["tente"] + Age.MENU.filter(func(x): return x != "piege"))
	if Village.SUIVANT.has(v.age):
		_vers()


## Le passage à l'âge suivant : ses conditions, son prix, et où il en est.
func _vers() -> void:
	var v = camp.village
	corps.add_child(Kit.titre(22, "Vers l'Âge %s · %s" % [Kit.ROMAINS[v.age + 1], Kit.NOMS[v.age + 1]], Kit.LIMBE))
	var ou: String = "dans la grande tente" if v.age == 1 else v.a_la_maison()
	var pas := "Tout est prêt : la recherche se lance %s." % ou if v.pret_a_passer() else "%s ; la recherche se lance ensuite %s." % [v.demande(), ou]
	if v.en_recherche(Age2.PASSAGE):
		pas = "Passage en cours : %d %%." % int(v.avance(Age2.PASSAGE) * 100.0) + ("" if v.pret_a_passer() else " Il reprendra quand toutes les conditions seront de nouveau remplies.")
	corps.add_child(Kit.texte(20, "%s %s · %s" % [pas, Ordres.prix_texte(v.prix_de(Age2.PASSAGE)), Ordres.duree_texte(v.duree_prevue(Age2.PASSAGE))], Kit.DISCRET, true))
	for c in v.conditions():
		var r := Kit.rangee(12)
		r.add_child(_image("acquis" if c.rempli else "stop", 24, Kit.BON if c.rempli else Kit.DISCRET))
		r.add_child(Kit.texte(22, ("Au choix : %s" if c.choix else "%s") % c.texte, Kit.TEXTE if c.rempli else Kit.DISCRET, true))
		corps.add_child(r)
	if v.age == 3:
		corps.add_child(Kit.texte(22, "La crise est tirée au sort. Prévoyez de quoi tenir :", Kit.LIMBE, true))
		for x in v.crise.preparatifs():
			var r := Kit.rangee(12)
			r.add_child(_image(Age4.CRISES[x[0]].icone, 24, Kit.BON if x[2] else Kit.DISCRET))
			r.add_child(Kit.texte(22, "%s : %s" % [Age4.CRISES[x[0]].nom, x[1]], Kit.TEXTE if x[2] else Kit.DISCRET, true))
			corps.add_child(r)


## Une rangée par branche, puis les bâtiments. La lettre de la branche vient après le chiffre de l'âge.
func _age(n: int, avant: String, branches: Array, evos: Array, bats: Array) -> void:
	for br in branches:
		var codes := evos.filter(func(c): return c[mini(n - 1, 1)] == br[0])
		_rang("%s%s  ·  %d sur %d" % [avant, br[1], codes.filter(camp.village.sait).size(), codes.size()], codes.map(_evolution))
	_rang(avant + "Bâtiments", bats.map(_batiment))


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
	var im := _image(icone, 38, Kit.LIMBE if etat != "verrou" else Kit.DISCRET)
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
	var e: Array = Age2.EVOLUTIONS[code]
	var etat := "acquis" if v.sait(code) else ("cours" if v.en_recherche(code) else ("possible" if v.verrou(code) == "" else "verrou"))
	var ou: String = v.forme(e[1]).nom
	var bas := ""
	match etat:
		"acquis": bas = "Acquis"
		"cours": bas = "Recherche en cours"
		"possible": bas = "%s · %s · %s" % [ou, Ordres.prix_texte(v.prix_de(code)), Ordres.duree_texte(v.duree_prevue(code))]
		_: bas = v.verrou(code)
	return _carte(e[5], e[0], e[4] + ("\n" + v.note(code) if v.note(code) != "" else ""), bas, etat)


func _batiment(type: String) -> Control:
	var v = camp.village
	var info: Dictionary = v.neuf(type)
	var n: int = v.actifs(type).size()
	var inactifs: int = v.finis(type).size() - n
	var etat := "acquis" if n > 0 else ("possible" if v.verrou(type) == "" else "verrou")
	var bas: String = Ordres.prix_texte(v.prix_bat(type)) if etat == "possible" else v.verrou(type)
	if type == "halle":   # elle ne se bâtit pas
		etat = "acquis" if n > 0 else "verrou"
		bas = "Votre marché la devient avec les Réseaux marchands"
	if n > 0:
		bas = "En service : %d" % n + (" · sans route : %d" % inactifs if inactifs > 0 else "")
	elif inactifs > 0:
		bas = "Sans route, inactif : %d" % inactifs
	elif v.age > 1 and type in ["abri", "hutte"]:   # le menu propose la maison à leur place
		etat = "verrou"
		bas = "Remplacé par la maison" if type == "abri" else "Remplacée par la maison"
	return _carte(info.icone, info.nom, info.sert, bas, etat)
