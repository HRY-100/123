extends "res://outils/tests/test_village.gd"
## Le passage à l'Âge III : les données du document, les conditions une à une, la famille qui vient, ce qui
## change et ce qui reste, l'écran, la sauvegarde. En cinq parties, à lancer en même temps :
## godot --headless --path . -s res://outils/tests/test_age3.gd -- texte|recherche|voies|ecran|garder
## Sans nom : toutes, l'une après l'autre. Écrit dans user://essai_age3_*.json.

const Age3 := preload("res://bench/ages/age3.gd")
const OBLIGE := ["Savoirs du village", "Grenier et champs", "Réserve"]
const CHOIX := ["Irrigation", "Cuivre", "Marques", "Échanges"]


func _tout() -> void:
	var a := OS.get_cmdline_user_args()
	var parties: Array = Array(a) if not a.is_empty() else ["texte", "recherche", "voies", "ecran", "garder"]
	Fichier.chemin = "user://essai_age3_%s.json" % parties[0]
	Preferences.chemin = "user://essai_age3.cfg"
	for p in parties:
		print("--- ", p)
		if p != "texte":
			await _nouveau()
			await _passe()
			c.combat.dans = 1e9
		await call("_" + p)
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


# --- Outils -----------------------------------------------------------------------------------------

## Le village compte ce nombre de personnes.
func peuple(n: int) -> void:
	while g.size() > n:
		g.pop_back()
	while g.size() < n:
		var p = c.gens._nouvelle()
		p.pos = c.monde.point_libre(c.monde.site + Vector2.from_angle(p.n * 2.4) * (6.0 + 0.12 * p.n))


## Les trois obligations, sans rien de ce qui est au choix.
func obliger() -> void:
	apprendre(["2A1", "2A2", "2A3"])
	poser("grenier", c.monde.site, 20.0)
	while v.actifs("parcelles").size() < Age3.CHAMPS:
		poser("parcelles", c.monde.fertiles[v.actifs("parcelles").size() % 2].pos)
	peuple(300)
	riche(3100)


func choisir(quoi: String) -> void:
	match quoi:
		"Irrigation":
			apprendre(["2B1"])
			poser("point_eau", c.monde.site, 14.0)
		"Cuivre":
			apprendre(["2C3"])
		"Marques":
			apprendre(["2B2"])
			poser("stockage", c.monde.site, 18.0)
		"Échanges":
			apprendre(["2C1", "2C2"])
			v.echanges = {"poterie": 1, "tissu": 1}


## Défait ce que choisir a fait.
func oublier(quoi: String) -> void:
	for code in {"Irrigation": ["2B1"], "Cuivre": ["2C3"], "Marques": ["2B2"], "Échanges": ["2C1", "2C2"]}[quoi]:
		v.acquis.erase(code)
	for type in {"Irrigation": ["point_eau"], "Marques": ["stockage"]}.get(quoi, []):
		for b in v.finis(type):
			v.retirer(b)
	if quoi == "Échanges":
		v.echanges = {"poterie": 0, "tissu": 0}


func remplie(nom: String) -> bool:
	return v.conditions().filter(func(x): return x.nom == nom)[0].rempli


## Conditions remplies, dans l'ordre.
func remplies() -> Array:
	return v.conditions().filter(func(x): return x.rempli).map(func(x): return x.nom)


func textes(n: Node) -> String:
	return "\n".join(n.find_children("*", "Label", true, false).map(func(l): return l.text)).replace("\u00a0", " ")


# --- Le document ----------------------------------------------------------------------------------

func _texte() -> void:
	var doc := FileAccess.get_file_as_string(ARBRE)
	var deux := doc.get_slice("## Âge II :", 1).get_slice("\n## ", 0)
	var trois := doc.get_slice("## Âge III :", 1).get_slice("\n## ", 0)
	var demandes := deux.get_slice("### Passage à l'Âge III", 1)
	check("la recherche : 8 unités, 3 jours, à la maison communautaire", demandes.contains("**Recherche de passage :** 8 unités, 3 jours, à : Maison communautaire.") and Age3.UNITES == 8 and Age3.JOURS == 3.0)
	check("son prix, en unités de l'Âge II : 800 nourriture et 600 bois", deux.contains("**Unité de coût :** 100 nourriture + 75 bois.") and Age3.prix() == {"nourriture": 800, "bois": 600}, str(Age3.prix()))
	check("trois champs, 30 jours de nourriture, 2 au choix sur 4", ["grenier et trois champs", "- 30 jours de nourriture", "**Au choix, 2 sur 4**"].all(func(t): return demandes.contains(t)) and [Age3.CHAMPS, Age3.RESERVE_JOURS, Age3.SAVOIRS] == [3, 30, 2])
	check("autant de lignes au choix que dans le document", demandes.get_slice("**Au choix", 1).count("\n- ") == CHOIX.size())
	check("aucun objectif de population, à aucun âge ni pour gagner", doc.contains("**Aucun objectif de population.**") and RegEx.create_from_string("(?m)^- [\\d ]+ habitants").search_all(doc).is_empty() and not doc.contains("Démographie") and not doc.contains("Habitants pour passer"))
	var faux := []
	for type in Age3.FORMES:
		var f: Dictionary = Age3.FORMES[type]
		var avant: Dictionary = Age2.BATIMENTS[type].merged(Age2.FORMES.get(type, {}), true)
		if not trois.contains("| %s | %s (II) | %s | %s |" % [f.nom, avant.nom, str(f.get("demande2", "3rien")).substr(1), f.sert]):
			faux.append(type)
	check("les trois bâtiments qui changent sur place ; le quatrième, le rempart, attend l'Architecture en pierre", faux.is_empty() and trois.count("(II) | rien |") == 3 and Age3.FORMES.size() == 4 and Age3.FORMES.palissade.demande2 == "3A2", str(faux))
	check("la date d'entrée", doc.contains("| III Antiquité | %s |" % Age2.DATES[3]) and Age2.ANNEES[3] == -800)
	check("chaque modèle existe, et son chantier", Age3.FORMES.values().all(func(f): return ResourceLoader.exists(Dessin._chemin(f.modele))) and ["grenier", "metallurgie"].all(func(x): return ResourceLoader.exists(Dessin._chemin(Age3.FORMES[x].modele + "_OS"))))
	var icones: Dictionary = load("res://bench/ui_fx.gd").ICON_PATHS
	check("chaque icône existe", Age3.FORMES.values().all(func(f): return not f.has("icone") or icones.has(f.icone)))
	var noms_ := {}
	for r in Age3.RACINES:
		for f in Age3.FINS:
			for s in f:
				noms_[r + s] = true
	check("360 prénoms, tous différents", noms_.size() == 360 and noms_.size() > Age2.POPULATION_MAX, str(noms_.size()))
	check("aucun n'était porté à l'Âge II", Age2.RACINES.all(func(r): return Age2.FINS.all(func(f): return not noms_.has(r + f[0]) and not noms_.has(r + f[1]))))
	var corps := load("res://bench/ages/corps.gd")
	var sommets := func(femme: bool, age: int) -> PackedVector3Array: return corps.maille_personne(femme, 1, age).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	check("d'autres habits qu'à l'Âge II, pour les femmes et pour les hommes", [true, false].all(func(s): return sommets.call(s, 3) != sommets.call(s, 2)))
	check("30 jours de réserve : 0,25 par personne et par jour", Age3.reserve(300) == 2250 and Age3.reserve(1) == 8, "%d %d" % [Age3.reserve(300), Age3.reserve(1)])


# --- Les conditions et la recherche ------------------------------------------------------------------

func _recherche() -> void:
	var t: Dictionary = v.batiments[0]
	v.acquis.erase("2A1")
	c.gens.stock.nourriture = 0
	check("à l'entrée de l'Âge II : sept conditions, aucune remplie", v.conditions().map(func(x): return x.nom) == OBLIGE + CHOIX and v.conditions().filter(func(x): return x.choix).map(func(x): return x.nom) == CHOIX and remplies() == [], str(remplies()))
	riche(3100)
	check("la recherche se refuse, avec la première qui manque", v.empeche(t, Age2.PASSAGE) == "Il manque : agriculture, domestication et stockage connus" and not v.lancer(t, Age2.PASSAGE), v.empeche(t, Age2.PASSAGE))
	c.gens.stock.nourriture = 0
	# Une par une.
	var etapes := []
	for code in ["2A1", "2A2", "2A3"]:
		apprendre([code])
		etapes.append(remplie("Savoirs du village"))
	for code in ["2A1", "2A2", "2A3"]:   # et chacun compte
		v.acquis.erase(code)
		etapes.append(remplie("Savoirs du village"))
		apprendre([code])
	check("il faut les trois savoirs", etapes == [false, false, true, false, false, false], str(etapes))
	etapes = []
	poser("grenier", c.monde.site, 20.0)
	for k in 4:
		etapes.append([v.actifs("parcelles").size(), remplie("Grenier et champs")])
		if k < 3:
			poser("parcelles", c.monde.fertiles[k % 2].pos)
	check("un grenier et trois champs", etapes.slice(0, 3) == [[1, false], [2, false], [3, true]], str(etapes))
	var gr: Dictionary = v.finis("grenier")[0]
	v.retirer(gr)
	var sans := remplie("Grenier et champs")
	poser("grenier", c.monde.site, 20.0)
	check("les champs seuls ne suffisent pas", not sans and remplie("Grenier et champs"))
	peuple(40)
	c.gens.stock.nourriture = 299
	sans = remplie("Réserve")
	c.gens.stock.nourriture = 300
	check("40 personnes : 300 de nourriture en réserve", not sans and remplie("Réserve"))
	peuple(8)
	riche(3100)
	check("à huit, les trois obligations sont remplies : aucun nombre d'habitants à atteindre", g.size() == 8 and remplies() == OBLIGE and not v.conditions().any(func(x): return "habitant" in x.texte), str(remplies()))
	peuple(300)
	c.gens.stock.nourriture = 300
	check("et la réserve à garder suit leur nombre", not remplie("Réserve") and v.conditions()[2].texte.contains("2250 pour 300 personnes"), v.conditions()[2].texte)
	riche(3100)
	check("les trois obligations remplies, et il manque encore les savoirs au choix", remplies() == OBLIGE and v.attend_passage().begins_with("2 des quatre savoirs au choix"), "%s %s" % [remplies(), v.attend_passage()])
	# Les choix, un par un.
	apprendre(["2B1"])
	sans = remplie("Irrigation")
	poser("point_eau", c.monde.site, 14.0)
	check("irrigation : le savoir et le point d'eau", not sans and remplie("Irrigation"))
	oublier("Irrigation")
	apprendre(["2B2"])
	sans = remplie("Marques")
	poser("stockage", c.monde.site, 18.0)
	check("marques : le savoir et le stockage protégé", not sans and remplie("Marques"))
	oublier("Marques")
	apprendre(["2A4", "2C1", "2C2"])
	sans = remplie("Échanges")
	poser("poterie", c.monde.site, 16.0)
	poser("tissage", c.monde.site, 16.0)
	c.gens.stock.poterie = 50
	c.gens.stock.tissu = 50
	var vu := []
	for quoi in ["poterie>bois", "tissu>bois"]:
		var b: Dictionary = v.finis(Age2.COMMANDES[quoi].lieu)[0]
		check("l'échange se lance : " + quoi, v.lancer(b, quoi), v.empeche(b, quoi))
		c.avancer(v.duree(quoi) + 1.0)
		vu.append([v.echanges.duplicate(), remplie("Échanges")])
	check("échanges : un lot de chaque donné aux nomades, avec les deux savoirs", not sans and vu == [[{"poterie": 1, "tissu": 0}, false], [{"poterie": 1, "tissu": 1}, true]], str(vu))
	# Chaque paire suffit, un seul non.
	oublier("Échanges")
	var seuls := []
	var paires := []
	for i in 4:
		choisir(CHOIX[i])
		riche(3100)
		seuls.append(v.pret_a_passer())
		for j in range(i + 1, 4):
			choisir(CHOIX[j])
			riche(3100)   # poser refait les réserves à sa façon
			paires.append(v.pret_a_passer())
			oublier(CHOIX[j])
		oublier(CHOIX[i])
	check("un seul savoir au choix ne suffit jamais", seuls == [false, false, false, false], str(seuls))
	check("les six paires suffisent toutes", paires == [true, true, true, true, true, true], "%s %s" % [paires, remplies()])
	# La recherche.
	choisir("Cuivre")
	choisir("Marques")
	c.gens.stock.nourriture = 2250
	c.gens.stock.bois = 599
	check("il faut 600 de bois", v.empeche(t, Age2.PASSAGE) == "Il manque 1 bois.", v.empeche(t, Age2.PASSAGE))
	c.gens.stock.bois = 600
	check("payer ne doit pas entamer les 30 jours", not v.lancer(t, Age2.PASSAGE) and v.empeche(t, Age2.PASSAGE) == "Il manque 800 nourriture : 30 jours doivent rester une fois le passage payé.", v.empeche(t, Age2.PASSAGE))
	c.gens.stock.nourriture = 3050
	check("elle se lance et se paie", v.lancer(t, Age2.PASSAGE) and c.gens.stock.nourriture == 2250 and c.gens.stock.bois == 0, str(c.gens.stock))
	c.gens.stock.nourriture = 2249
	c.avancer(5.0)
	check("la réserve entamée : la recherche attend 30 jours de nourriture", v.avance(Age2.PASSAGE) == 0.0 and v.attend(t).begins_with("30 jours de nourriture : 2250"), v.attend(t))
	c.gens.stock.nourriture = 2250
	c.avancer(60.0)
	check("la réserve refaite, elle avance aussitôt : un sixième en une demi-journée", absf(v.avance(Age2.PASSAGE) - 1.0 / 6.0) < 0.01, "%.3f" % v.avance(Age2.PASSAGE))
	peuple(8)
	c.avancer(30.0)
	check("des habitants perdus, il en reste huit : la recherche continue", absf(v.avance(Age2.PASSAGE) - 0.25) < 0.01 and v.attend(t) == "", "%.3f %s" % [v.avance(Age2.PASSAGE), v.attend(t)])
	savoir(["A5"])
	var reste: float = v.duree(Age2.PASSAGE) - 90.0
	check("avec la Transmission des savoirs : 4 min 30 en tout", v.duree(Age2.PASSAGE) == 270.0, str(v.duree(Age2.PASSAGE)))
	c.avancer(reste - 10.0)
	var tot: int = v.age
	c.avancer(20.0)
	check("puis la cité, à huit personnes : Âge III, et de nouvelles conditions pour la suite", tot == 2 and v.age == 3 and g.size() == 8 and v.empeche(t, Age2.PASSAGE) == "Il manque : administration, architecture en pierre et monnaie", "%d %d %s" % [tot, v.age, v.empeche(t, Age2.PASSAGE)])
	c._parti = true


# --- La famille, ce qui change et ce qui reste -----------------------------------------------------------

func _voies() -> void:
	var t: Dictionary = v.batiments[0]
	var site: Vector2 = c.monde.site
	# Une famille vient.
	v.batiments.values().filter(func(b): return b.n > 0 and v.infos(b).loge > 0).map(func(b): v.retirer(b))
	poser("maison", site, 16.0)
	riche(249)
	check("une famille : 250 de nourriture", v.empeche(t, "famille") == "Il manque 1 nourriture.", v.empeche(t, "famille"))
	riche(1000)
	var n0: int = g.size()
	check("il y a dix places", v.logements() == 18 and n0 == 8, "%d %d" % [v.logements(), n0])
	check("elle se paie", v.lancer(t, "famille") and c.gens.stock.nourriture == 750, str(c.gens.stock.nourriture))
	v.lancer(t, "famille")
	check("deux familles attendues : plus une place", v.empeche(t, "personne") == "Il n'y a plus de place : bâtissez une maison", v.empeche(t, "personne"))
	c.avancer(26.0)
	await images(2)
	check("cinq personnes arrivent ensemble, et on le dit", g.size() == n0 + 5 and "et les siens rejoignent le village : 5 personnes" in message(), "%d %s" % [g.size(), message()])
	c.avancer(26.0)
	check("puis la suivante", g.size() == n0 + 10, str(g.size()))
	poser("maison", site, 16.0)
	peuple(24)
	check("quatre places ne suffisent pas à une famille", v.logements() == 28 and v.empeche(t, "famille").begins_with("Il n'y a") and v.empeche(t, "personne") == "", "%d %s" % [v.logements(), v.empeche(t, "famille")])
	while v.logements() <= 330 and not poser("maison", site, 30.0).is_empty():
		pass
	peuple(316)
	check("320 personnes au plus, famille comprise", v.empeche(t, "famille").begins_with("320 personnes au plus") and v.empeche(t, "personne") == "", v.empeche(t, "famille"))
	# Le passage.
	obliger()
	for quoi in CHOIX:
		choisir(quoi)
	apprendre(["2D1", "2D3", "2E1", "2E2"])
	g.pop_back()   # un départ, puis quelqu'un dont le rang redonnerait le prénom d'un vivant
	c.gens._numero = g[10].n + 2 * Age2.RACINES.size() * Age2.FINS.size()
	c.gens._nouvelle().pos = g[10].pos
	check("un prénom porté par un vivant n'est pas redonné", g[-1].nom != g[10].nom and g.size() == 300, g[-1].nom)
	var forge := poser("metallurgie", site, 22.0)
	var arc: Dictionary = poser("palissade", site, 34.0)
	g[4].arme = "defenseur"
	g[4].vie = 20.0
	g[5].chariot = true
	c.gens.recolter([g[0], g[1]], proche("arbre"))
	g[2].charge = 7
	g[2].porte = "arbre"
	riche(3100)
	var savait: Array = v.acquis.keys()
	var places: Array = v.batiments.values().map(func(b): return [b.n, b.type, b.pos, b.fait])
	var qui: Array = g.map(func(p): return [p.nom, p.pos, p.femme])
	var stock: Dictionary = c.gens.stock.duplicate()
	var avant := [v.logements(), v.recolte(v.finis("parcelles")[0]), v.cadence("arbre"), v.routes.mailles.size(), v.degats(), v.prix_route(4) if v.has_method("prix_route") else 0]
	var reserve: int = v.plafond()
	var recherches := Age2.EVOS.keys().filter(func(x): return Age2.EVOS[x][1] == "metallurgie")
	check("tout est prêt", v.pret_a_passer(), v.attend_passage())
	v._passer()
	check("les mêmes bâtiments, aux mêmes places, et les mêmes réserves", v.batiments.values().map(func(b): return [b.n, b.type, b.pos, b.fait]) == places and c.gens.stock == stock)
	check("les évolutions connues le restent, aucune n'est donnée", v.acquis.keys() == savait)
	check("trois nouveaux noms, sur place", [v.forme("tente").nom, v.forme("grenier").nom, v.forme("metallurgie").nom] == ["Centre administratif", "Grenier", "Forge"] and v.forme("parcelles").nom == "Champ" and v.infos(arc).nom == "Palissade", str([v.forme("tente").nom, v.forme("grenier").nom, v.forme("metallurgie").nom]))
	check("le grenier agrandi garde deux fois plus : 7 200", reserve == 3600 and v.plafond() == 7200, "%d %d" % [reserve, v.plafond()])
	check("logements, récolte, travail, routes et dégâts ne changent pas", [v.logements(), v.recolte(v.finis("parcelles")[0]), v.cadence("arbre"), v.routes.mailles.size(), v.degats(), v.prix_route(4) if v.has_method("prix_route") else 0] == avant, str(avant))
	check("la forge garde les recherches du cuivre", v.en_service(forge) and recherches.size() > 0 and recherches.all(func(x): return Age2.EVOLUTIONS[x][1] == "metallurgie"))
	check("chacun a un descendant, au même endroit", g.size() == 300 and range(300).all(func(k): return g[k].ancetre == qui[k][0] and g[k].nom != qui[k][0] and g[k].pos == qui[k][1]))
	var tous := {}
	for p in g:
		tous[p.nom] = true
	check("300 prénoms différents, à la mode de l'Âge III", tous.size() == 300 and g.all(func(p): return Age3.RACINES.any(func(r): return p.nom.begins_with(r))), str(tous.size()))
	check("autant de femmes que d'hommes", absi(2 * g.filter(func(p): return p.femme).size() - 300) <= 2, str(g.filter(func(p): return p.femme).size()))
	check("même travail, même charge, même chariot, même arme, tous en bonne santé", g[0].ordre.get("type", "") == "recolter" and g[2].charge == 7 and g[5].chariot and g[4].arme == "defenseur" and g.all(func(p): return p.vie == v.vie_max(p)))
	await laisser_passer()
	c.hud.nouvel_age.fermer()
	riche(3100)
	peuple(300)
	check("la cité accueille encore", v.lancer(t, "famille"), v.empeche(t, "famille"))
	c.avancer(26.0)
	check("les nouveaux venus portent un prénom de l'Âge III, sans ancêtre au village", g.size() == 305 and g[-1].ancetre == "" and Age3.RACINES.any(func(r): return g[-1].nom.begins_with(r)), g[-1].nom)
	# Bâtir directement une forge.
	riche(3100)
	var neuve := poser("metallurgie", site, 22.0)
	await images(3)
	check("une forge neuve se bâtit directement", v.infos(neuve).nom == "Forge" and modele(neuve) == c.dessin._maille(Age3.FORMES.metallurgie.modele))
	c._parti = true


# --- L'écran --------------------------------------------------------------------------------------------

func _ecran() -> void:
	obliger()
	choisir("Cuivre")
	choisir("Marques")
	apprendre(["2A4", "2C1"])
	var forge := poser("metallurgie", c.monde.site, 22.0)
	peuple(300)
	for n in 3:
		c.gestion.finir_jour(n + 1)
	var figure = c.dessin._figures.get(1)
	riche(3100)
	await touche(KEY_H)
	await images(6)
	check("avant : Âge II, et la case du passage avec son prix", Kit.age == 2 and case_de(Age2.PASSAGE).text.begins_with("Passer à\nl'Âge III") and "800 nourriture, 600 bois · 6 min" in case_de(Age2.PASSAGE).tooltip_text.replace("\u00a0", " "), case_de(Age2.PASSAGE).tooltip_text)
	await touche(KEY_T)
	await images(3)
	var arbre_: String = textes(c.hud.arbre)
	check("l'arbre dit les sept conditions du passage", c.hud.arbre.visible and "Vers l'Âge III · Antiquité" in arbre_ and "à la maison communautaire" in arbre_ and v.conditions().all(func(x): return x.texte in arbre_) and arbre_.count("Au choix : ") == 4)
	await touche(KEY_ESCAPE)
	c.gestion.ouvrir("passage")
	await images(3)
	check("la phrase et la fiche de Gestion disent trois conditions, comme les règles", v.conditions().filter(func(x): return not x.choix and not x.get("encours", false)).size() == 3 and v.demande().begins_with("Les trois premières") and str(c.gestion.ch.fiches.passage[6]).begins_with("Trois conditions, "), "%s / %s" % [v.demande(), c.gestion.ch.fiches.passage[6]])
	check("Gestion compte les conditions remplies", c.gestion.ch.passage() == 5 and c.gestion.ch.passage_sur() == 5, "%d %d" % [c.gestion.ch.passage(), c.gestion.ch.passage_sur()])
	c.gestion.fermer()
	await images(2)
	v.lancer(v.batiments[0], Age2.PASSAGE)
	riche(3100)
	c.avancer(361.0)
	c.pause = false
	c._fx.reduce = false
	await images(4)
	check("l'écran du passage couvre le jeu", c.passage != null and c.arrete())
	await create_timer(1.6).timeout
	var date: Array = c.passage.find_children("*", "Label", true, false).filter(func(l): return "av. J.-C." in l.text) if c.passage else []
	check("la date court de 8 000 à 800 av. J.-C.", date.size() == 1 and date[0].text != Age2.DATES[2] and date[0].text != Age2.DATES[3], date[0].text if not date.is_empty() else "")
	await touche(KEY_ESCAPE)
	await laisser_passer()
	c.pause = true
	check("les couleurs et la musique sont celles de l'Âge III", Kit.age == 3 and root.get_node("Musique").morceau == "age_03_1", root.get_node("Musique").morceau)
	check("le coin dit la cité", c.hud._camp_titre.text == "La cité" and c.hud._camp_age.text == "Âge III · Antiquité", c.hud._camp_titre.text + c.hud._camp_age.text)
	var dit := textes(c.hud.nouvel_age)
	check("une fenêtre dit ce qui a changé, et ce que l'on peut chercher maintenant", c.hud.nouvel_age.visible and ["Âge III · Antiquité", "800 av. J.-C.", "Le centre administratif", "Le grenier est agrandi", "7 200", "La forge", "%s descend %s" % [g[0].nom, Passage.de(g[0].ancetre)], "16 évolutions à chercher"].all(func(x): return x in dit), dit)
	await touche(KEY_ESCAPE)
	await images(3)
	check("Échap la ferme", not c.hud.fenetre_ouverte())
	check("les trois bâtiments ont leur nouveau modèle", ["tente", "grenier", "metallurgie"].all(func(x): return modele(v.finis(x)[0]) == c.dessin._maille(Age3.FORMES[x].modele)))
	check("300 corps neufs, à leur place", c.dessin._figures.size() == 300 and c.dessin._figures[1] != figure and Vector2(c.dessin._figures[1].position.x, c.dessin._figures[1].position.z).distance_to(g[0].pos) < 0.1, str(c.dessin._figures.size()))
	check("Gestion : le passage suivant à préparer, et les mots de la cité", c.gestion.groupes()[-1][1] == ["evolutions", "passage"] and c.gestion.entete().nom == "La cité" and "dans la cité" in str(c.gestion.ch.F).to_lower() and not " village" in str(c.gestion.ch.F.personnes), str(c.gestion.ch.F.personnes))
	for k in ["ouvrage", "logement", "nourriture", "bois", "pierre", "distance", "champs", "evolutions"]:
		if not c.gestion.ouverte():
			c.gestion.ouvrir(k)
		else:
			c.gestion.choisir(k)
		await images(2)
	c.gestion.voir_objet(0)
	await images(2)
	check("Gestion s'ouvre à l'Âge III, page par page", c.gestion.ouverte())
	c.gestion.fermer()
	await images(2)
	await touche(KEY_H)
	await images(3)
	check("le centre administratif : arrivées, combattants et passage suivant", c.hud._titre.text == "Centre administratif" and c.hud.ordres._toutes.any(func(e): return e.code == Age2.PASSAGE) and case_de("famille") != null, c.hud._titre.text)
	c.commandes.choisir([])
	c.commandes.objet = {"genre": "batiment", "n": forge.n}
	await images(3)
	check("la forge s'appelle ainsi, propose le fer, et encore le cuivre", c.hud._titre.text == "Forge" and c.hud.ordres.cases.map(func(e): return e.code) == ["3A3", "3D4", "2C3", "2E2"], "%s %d" % [c.hud._titre.text, c.hud.ordres.cases.size()])
	c.commandes.choisir([g[0]])
	await images(3)
	check("la fiche dit de qui elle descend", ("Descend " + Passage.de(g[0].ancetre)) in textes(c.hud._contenu))
	check("« Bâtir » propose la forge et le grenier", ["Forge", "Grenier"].all(func(n): return c.hud.ordres._batir.any(func(x): return x.bouton.text.begins_with(n))))
	await touche(KEY_T)
	await images(3)
	var cartes: Array = c.hud.arbre.find_children("*", "PanelContainer", true, false).filter(func(p): return p.has_meta("nom")).map(func(p): return p.get_meta("nom"))
	var une_fois := {}
	for n in cartes:
		une_fois[n] = true
	check("l'arbre : l'Âge III d'abord, puis les Âges II et I, chacun une fois", cartes.slice(16, 19) == ["Centre administratif", "Grenier", "Forge"] and cartes.size() == une_fois.size() and Age2.EVOS.values().all(func(e): return une_fois.has(e[0])) and Age.EVOS.values().all(func(e): return une_fois.has(e[0])) and not "ne sont pas encore dans le jeu" in textes(c.hud.arbre), str(cartes.size()))
	await touche(KEY_ESCAPE)
	for f in ["aide", "pause"]:
		c.hud.get(f).ouvrir()
		await images(2)
		var mots := textes(c.hud.get(f))
		check("aux mots de la cité : " + f, ["grande tente", "le camp", "au camp", "du camp", "village", "maison communautaire"].all(func(x): return not x in mots.replace("au camp de pêche", "").replace("le camp militaire", "")), mots)
		c.hud.get(f).fermer()
	c._parti = true


# --- Enregistrer ------------------------------------------------------------------------------------------

func _garder() -> void:
	obliger()
	choisir("Cuivre")
	choisir("Échanges")
	apprendre(["2A4"])
	poser("metallurgie", c.monde.site, 22.0)
	peuple(300)
	riche(3100)
	v.echanges = {"poterie": 2, "tissu": 3}
	v.lancer(v.batiments[0], Age2.PASSAGE)
	riche(3100)
	c.avancer(100.0)
	var part: float = v.avance(Age2.PASSAGE)
	c.enregistrer()
	var ecrit: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Fichier.chemin))
	check("au format du jeu", int(ecrit.version) == Fichier.VERSION and Fichier.VERSION >= 10)
	await ouvrir({"action": "reprendre"})
	c._fx.reduce = true
	_noter()
	c.combat.dans = 1e9
	check("en pleine recherche : elle reprend où elle en était, les échanges comptés", v.age == 2 and Kit.age == 2 and part > 0.2 and absf(v.avance(Age2.PASSAGE) - part) < 0.01 and v.echanges == {"poterie": 2, "tissu": 3} and v.pret_a_passer(), "%.3f %.3f %s" % [part, v.avance(Age2.PASSAGE), v.echanges])
	c.avancer(265.0)
	await laisser_passer()
	check("le passage enregistre la cité tout seul", v.age == 3 and Fichier.age(Fichier.lire()) == 3, str(v.age))
	c.hud.nouvel_age.fermer()
	c.gens.employer([g[1]], v.finis("parcelles")[0])
	c.avancer(5.0)
	var avant := _tout_dire()
	avant.ancetres = g.map(func(p): return [p.nom, p.ancetre, p.femme])
	c.enregistrer()
	Kit.prendre(1)
	await ouvrir({"action": "reprendre"})
	_noter()
	var apres := _tout_dire()
	apres.ancetres = g.map(func(p): return [p.nom, p.ancetre, p.femme])
	for k in avant:
		check("cité reprise à l'identique : %s" % k, avant[k] == apres[k], "" if avant[k] == apres[k] else ("%s\n   /  %s" % [avant[k], apres[k]]).left(400))
	check("aux couleurs et à la musique de l'Âge III, sans rejouer le passage", v.age == 3 and Kit.age == 3 and c.passage == null and not c.hud.nouvel_age.visible and root.get_node("Musique").morceau == "age_03_1" and c.hud._camp_titre.text == "La cité")
	check("avec ses nouvelles formes", ["tente", "grenier", "metallurgie"].all(func(x): return modele(v.finis(x)[0]) == c.dessin._maille(Age3.FORMES[x].modele)))
	check("l'accueil sait que la partie est à l'Âge III", Menu.age_en_cours() == 3 and Menu.reprise().texte.begins_with("la cité de l'Âge III, jour "), Menu.reprise().get("texte", ""))
	# Un village enregistré avant ce passage (version 6).
	var d: Dictionary = c.etat()
	d["version"] = 6
	d.village.age = 2
	d.village.erase("echanges")
	var f := FileAccess.open(Fichier.chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	await ouvrir({"action": "reprendre"})
	_noter()
	check("un village d'avant se rouvre à l'Âge II, sans échange compté", v.age == 2 and Kit.age == 2 and v.forme("tente").nom == "Maison communautaire" and v.echanges == {"poterie": 0, "tissu": 0} and not remplie("Échanges"), str(v.echanges))
	choisir("Irrigation")
	c.combat.dans = 1e9
	peuple(300)
	riche(3100)
	check("et peut passer à l'Âge III", v.lancer(v.batiments[0], Age2.PASSAGE), v.empeche(v.batiments[0], Age2.PASSAGE))
	# Un fichier d'une version plus récente du jeu.
	d["version"] = Fichier.VERSION + 1
	f = FileAccess.open(Fichier.chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	check("une partie d'une version plus récente ne s'ouvre pas", Fichier.lire().is_empty())
	c._parti = true
