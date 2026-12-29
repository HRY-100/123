extends "res://outils/tests/test_age2.gd"
## L'Âge II après le passage : 14 évolutions, 12 bâtiments, ateliers, bateaux, chariots, palissade. Avec de
## vrais clics et de vraies touches, puis en faisant passer le temps du jeu. En huit parties, à lancer en
## même temps : godot --headless --path . -s res://outils/tests/test_village.gd --
## donnees|effets|ateliers|bateaux|chariots|palissade|menus|sauver
## Sans nom : toutes, l'une après l'autre. Écrit dans user://essai_village_*.json.

const Village := preload("res://bench/ages/village.gd")


func _tout() -> void:
	var a := OS.get_cmdline_user_args()
	var parties: Array = Array(a) if not a.is_empty() else ["donnees", "effets", "ateliers", "bateaux", "chariots", "palissade", "menus", "sauver"]
	Fichier.chemin = "user://essai_village_%s.json" % parties[0]
	Preferences.chemin = "user://essai_village.cfg"
	for p in parties:
		print("--- ", p)
		if p != "donnees":
			await _nouveau()
			await _passe()
			c.combat.dans = 1e9   # les raids ont leur essai : test_combat.gd
		await call("_" + p)
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


## Un village tout neuf, venu de la voie agricole : huit personnes, trois bâtiments.
func _passe() -> void:
	preparer_passage()
	v._passer()
	await laisser_passer()
	c.hud.nouvel_age.fermer()
	rassembler()
	riche()
	await images(3)


## Comme une recherche qui se termine.
func apprendre(codes: Array) -> void:
	for code in codes:
		v._apprendre(code)
		v._dire("acquis", {"code": code, "b": v.batiments[0]})


func modele(b: Dictionary) -> Mesh:
	return c.dessin._batis[b.n].noeud.get_child(-1).mesh


## Bêtes apprivoisées et adultes dans cet enclos ou cette ferme.
func peupler(b: Dictionary, n: int) -> void:
	for k in n:
		var a: Dictionary = c.monde.ajouter_bete("chevre", b.pos, false, 90)
		a.dom = 999.0
		v.parquer(a, b)


# --- Les données sont celles du document -------------------------------------------------------

func _donnees() -> void:
	var deux := FileAccess.get_file_as_string(ARBRE).get_slice("## Âge II :", 1).get_slice("\n## ", 0)
	var evos := {}
	var bats := {}
	for l in deux.split("\n"):
		var e := Array(l.trim_prefix("|").trim_suffix("|").split("|")).map(func(x): return x.strip_edges().replace(" ★", ""))
		if l.begins_with("| ") and e.size() == 7 and e[0].length() == 2:
			evos["2" + e[0]] = e
		elif l.begins_with("| ") and e.size() == 4 and e[0] != "Bâtiment":
			bats[e[0]] = e
	check("14 évolutions et 12 bâtiments dans le document", evos.size() == 14 and bats.size() == 12, "%d, %d" % [evos.size(), bats.size()])
	var nom := func(type: String) -> String: return Age2.FORMES.get(type, {}).get("nom", Age2.BATIMENTS[type].nom)
	var faux := []
	for code in Age2.EVOS:
		var e: Array = Age2.EVOS[code]
		var d: Array = evos.get(code, ["", "", "", "", "", "", ""])
		if d[1] != e[0] or d[2] != nom.call(e[1]) or d[3] != ("rien" if e[2].is_empty() else " + ".join(e[2].map(func(x): return x.substr(1)))) or d[4] != e[3] or d[5] != e[4]:
			faux.append([code, d, e])
	check("chaque évolution : nom, lieu, demande, taille, effet", faux.is_empty() and Age2.EVOS.size() == 14, str(faux))
	faux = []
	var neufs := 0
	for type in Age2.FORMES.keys() + Age2.BATS.keys().filter(func(t): return not Age2.FORMES.has(t)):
		var b: Dictionary = Age2.FORMES.get(type, Age2.BATS.get(type, {}))
		var d: Array = bats.get(nom.call(type), ["", "", "", ""])
		if type == "maison":   # sa seconde forme vient de la Brique crue, comme le dit A4
			b = Age2.BATS.maison
		var demande: String = b.get("demande2", "") if Age2.FORMES.has(type) and type != "maison" else " + ".join(b.demande)
		if d[2] != ("rien" if demande == "" else demande.substr(1)) or d[3] != b.sert:
			faux.append([type, d, demande])
		neufs += int(d[1] == "neuf")
	check("chaque bâtiment : nom, demande, usage", faux.is_empty() and neufs == 8, "%s %d" % [faux, neufs])
	check("la brique : 15 au lieu de 10", Age2.BATS.maison.loge == 10 and Age2.FORMES.maison.loge == 15)
	check("une unité : 100 nourriture et 75 bois", deux.contains("**Unité de coût :** 100 nourriture + 75 bois.") and Age2.prix_evo("2C1") == {"nourriture": 100, "bois": 75} and Age2.prix_evo("2A1") == {"nourriture": 200, "bois": 150} and Age2.prix_evo("2C3") == {"nourriture": 400, "bois": 300})
	check("les évolutions de l'Âge I gardent leur prix", Age2.prix_evo("A1") == Age.prix_evo("A1"))
	var menu: Array = Age2.MENU[0][1] + Age2.MENU[1][1]
	check("le menu propose chaque bâtiment une fois ; la maison remplace l'abri et la hutte", Age2.BATS_II.keys().all(func(t): return menu.count(t) == int(not t in ["tente", "abri", "hutte"])) and Age2.MENU.all(func(p): return p[1].size() == 9), str(menu))
	var icones: Dictionary = load("res://bench/ui_fx.gd").ICON_PATHS
	check("chaque icône existe", Age2.EVOS.values().all(func(e): return icones.has(e[5])) and Age2.BATS.values().all(func(b): return icones.has(b.icone)) and Age2.COMMANDES.values().all(func(x): return icones.has(x.icone))
		and Ordres.SIGNES.values().all(func(x): return icones.has(x)))
	var modeles: Array = Age2.BATS.values().map(func(b): return b.modele) + Age2.BATS.values().map(func(b): return b.modele + "_OS") + [Age2.FORMES.maison.modele, Age2.PORTE.modele, Dessin.CHARIOT, Dessin.ROUE, Dessin.CHARGEMENT, Dessin.BATEAU]
	check("chaque modèle existe", modeles.all(func(m): return ResourceLoader.exists(Dessin._chemin(m))), str(modeles.filter(func(m): return not ResourceLoader.exists(Dessin._chemin(m)))))
	var ordres_: Dictionary = Age2._commandes()   # sans ce que l'Âge III y ajoute
	ordres_.erase("reserviste")   # celui-là ne se forme pas : la réserve l'appelle
	check("bateau, chariot, huit échanges, onze combattants et une famille", ordres_.size() == 22 and ordres_.values().all(func(x): return (Age2.BATS.has(x.lieu) or x.lieu == "tente") and (x.demande == "" or Age2.EVOLUTIONS.has(x.demande))))
	check("les combattants : ceux que l'arbre nomme", ["defenseur", "frondeur", "archer"].map(func(k): return Age2.COMBATTANTS[k]).all(func(x): return x.nom.to_lower() in str(Age2.EVOLUTIONS[x.demande][4]).to_lower()), str(Age2.COMBATTANTS.values().map(func(x): return Age2.EVOLUTIONS[x.demande][4])))
	check("ce qui attend une autre partie du jeu est dit", Age2.NOTES.keys() == ["2C1", "2C2", "2E2"])


# --- Ce que chaque évolution change ----------------------------------------------------------------

func _effets() -> void:
	var site: Vector2 = c.monde.site
	# Depuis ce village, tout se débloque, sans rien reprendre à l'Âge I.
	var su := 0
	var bloque := []
	for tour in 8:
		for type in Age2.MENU[0][1] + Age2.MENU[1][1]:
			if type in ["reserve", "atelier", "garde_manger", "prairie", "piege", "palissade"] or v.verrou(type) != "" or not v.finis(type).is_empty():
				continue
			poser(type, c.monde.fertiles[1].pos if type == "parcelles" else (proche("poisson").pos if type == "camp_peche" else site), 16.0 if type != "camp_peche" else 0.0)
		for code in Age2.EVOS:
			if not v.sait(code) and v.verrou(code) == "":
				apprendre([code])
	su = Age2.EVOS.keys().filter(v.sait).size()
	bloque = (Age2.MENU[0][1] + Age2.MENU[1][1]).filter(func(t): return t != "prairie" and v.verrou(t) != "")
	check("les 14 évolutions s'atteignent depuis le village", su == 14, str(Age2.EVOS.keys().filter(func(x): return not v.sait(x))))
	check("et les huit bâtiments neufs, le champ, l'élevage et le grenier", Age2.BATS.keys().all(func(t): return v.verrou(t) == "") and ["parcelles", "ferme", "grenier"].all(func(t): return v.verrou(t) == ""), str(bloque))
	for b in v.batiments.values():
		if b.n > 0:
			v.retirer(b)
	# Verrous : on dit d'abord ce qui ouvre.
	v.acquis.clear()
	v._former()
	check("rien de connu : chaque verrou nomme l'évolution qui l'ouvre", {"point_eau": "Irrigation", "stockage": "Marques administratives", "poterie": "Brique crue", "tissage": "Domestication animale", "metallurgie": "Poterie", "palissade": "Défense villageoise", "parcelles": "Agriculture", "ferme": "Domestication animale", "grenier": "Techniques de stockage"}.keys().all(func(t): return v.verrou(t).begins_with("Demande : ")) and v.verrou("point_eau") == "Demande : Irrigation" and v.verrou("grenier") == "Demande : Techniques de stockage"
		and v.verrou("maison") == "" and v.verrou("menuiserie") == "", v.verrou("grenier"))
	check("l'irrigation se cherche à un champ", v.verrou("2B1") == "Demande : Agriculture", v.verrou("2B1"))
	check("les marques demandent le stockage, les pointes le cuivre", v.verrou("2B2") == "Demande : Techniques de stockage" and "Cuivre" in v.verrou("2E2"), v.verrou("2E2"))
	# Maison.
	var m := poser("maison", site, 16.0)
	await images(3)
	var l0: int = v.logements()
	var avant := modele(m)
	apprendre(["2A4"])
	await images(3)
	check("maison : 10 places, 15 en brique, et elle change d'aspect", l0 == 18 and v.logements() == 23 and avant == c.dessin._maille(Age2.BATS.maison.modele) and modele(m) == c.dessin._maille(Age2.FORMES.maison.modele), "%d %d" % [l0, v.logements()])
	# Réserve.
	var r0: int = v.plafond()
	apprendre(["2A3"])
	var r1: int = v.plafond()
	poser("grenier", site, 20.0)
	check("réserve de nourriture : 600, puis 1 800, puis 3 600 avec un grenier", [r0, r1, v.plafond()] == [600, 1800, 3600], "%d %d %d" % [r0, r1, v.plafond()])
	# Champ, point d'eau.
	apprendre(["2A1", "2B1"])
	var champ := poser("parcelles", c.monde.fertiles[0].pos)
	var loin := poser("parcelles", c.monde.fertiles[1].pos)
	var a := [v.recolte(champ), v.recolte(loin)]
	var p := poser("point_eau", champ.pos, 9.0)
	check("point d'eau : + 50 % pour le champ voisin, rien pour l'autre", a == [80.0, 80.0] and v.recolte(champ) == 120.0 and v.recolte(loin) == 80.0, "%s %s %s" % [a, v.recolte(champ), v.recolte(loin)])
	poser("point_eau", champ.pos, 9.0)
	check("deux points d'eau ne donnent pas plus", v.recolte(champ) == 120.0)
	p.fini = false
	v.batiments.values().filter(func(b): return b.type == "point_eau").map(func(b): b.fini = false)
	check("un chantier n'arrose pas", v.recolte(champ) == 80.0)
	# Nombres.
	var cap: int = v.capacite("grain")
	apprendre(["2C1"])
	check("poterie : deux fois plus de grain porté, le reste ne change pas", v.capacite("grain") == cap * 2 and v.capacite("arbre") == 10, "%d %d" % [cap, v.capacite("grain")])
	g[0].vie = 12
	apprendre(["2C2"])
	check("tissage : 35 points de vie au lieu de 25, tout de suite et pour tous", Gens.VIE == 25 and v.vie_max() == 35 and g.all(func(x): return x.vie == 35))
	var cad := [v.cadence("arbre"), v.cadence("pierre"), v.cadence("baies")]
	apprendre(["2C3"])
	check("cuivre : bois et pierre + 50 %, pas les baies", [v.cadence("arbre"), v.cadence("pierre"), v.cadence("baies")] == [cad[0] * 1.5, cad[1] * 1.5, cad[2]])
	var coups := []
	for k in 2:
		if k == 1:
			apprendre(["2E2"])
		var cerf: Dictionary = c.monde.ajouter_bete("cerf", site + Vector2(0, 30), true, 91)
		var n := 0
		while not cerf.mort and n < 9:
			c.monde.toucher(cerf, site, v.degats())
			n += 1
		coups.append(n)
	check("pointes de cuivre : un cerf tombe en deux coups au lieu de trois", coups == [3, 2], str(coups))
	# Deux recherches à la fois.
	riche(9000)
	var t: Dictionary = v.batiments[0]
	for code in ["2A2", "2B2"]:
		v.lancer(t, code)
	c.avancer(20.0)
	check("sans la Comptabilité : une seule avance", v.en_cours(t) == [0] and t.file[1].t == 0.0)
	apprendre(["2D1"])
	c.avancer(20.0)
	check("avec : deux avancent ensemble", v.en_cours(t) == [0, 1] and absf(t.file[0].t - 40.0) < 0.6 and absf(t.file[1].t - 20.0) < 0.6, str(t.file))
	await touche(KEY_H)
	await images(3)
	check("la fiche montre les deux", c.hud._contenu.find_children("*", "Label", true, false).filter(func(l): return l.visible and " %  ·  encore " in l.text).size() == 2)
	c.avancer(125.0)
	check("elles aboutissent chacune à son heure", v.sait("2A2") and v.sait("2B2") and t.file.is_empty())
	for k in 3:
		v.lancer(t, "personne")
	c.avancer(12.0)
	check("mais on n'accueille qu'une personne à la fois", v.en_cours(t) == [0] and t.file[1].t == 0.0, str(t.file))
	# Stockage protégé.
	var s := poser("stockage", site, 30.0)
	check("le stockage protégé reçoit tout", ["arbre", "pierre", "viande", "poisson", "baies", "grain", "lait"].all(func(x): return v.depot(s.pos, x)[0].n == s.n))
	# Habitants.
	while v.logements() <= 320 and not poser("maison", site, 30.0).is_empty():
		pass
	while g.size() < 320:
		c.gens._nouvelle()
	riche(9000)
	var tous := {}
	for x in g:
		tous[x.nom] = true
	check("320 habitants au plus, tous d'un prénom différent", v.logements() > 320 and v.empeche(t, "personne") == "320 personnes au plus pour l'instant" and tous.size() == 320, "%d %s %d" % [v.logements(), v.empeche(t, "personne"), tous.size()])
	c._parti = true


# --- Ateliers et échanges --------------------------------------------------------------------------

func _ateliers() -> void:
	var site: Vector2 = c.monde.site
	apprendre(["2A2", "2A4"])
	var po := poser("poterie", site, 18.0)
	riche(0)
	c.gens.stock.bois = 9
	c.commandes.choisir([g[0], g[1], g[2]])
	await voir(po.pos, 40.0)
	await bouger(ecran(po.pos))
	check("la souris sur la poterie : « Façonner des poteries »", c.commandes.intention() == "Façonner des poteries", c.commandes.intention())
	await clic(ecran(po.pos), MOUSE_BUTTON_RIGHT)
	c.avancer(20.0)
	check("deux personnes au plus y travaillent, la troisième l'apprend", c.gens.occupes(po.n, "fabriquer") == 2 and g.filter(func(p): return p.ordre.get("type", "") == "fabriquer").size() == 2, str(c.gens.occupes(po.n, "fabriquer")))
	check("elles se tiennent devant l'atelier, là où sont les pots", g.filter(func(p): return p.ordre.get("type", "") == "fabriquer").all(func(p): return absf((p.pos - po.pos).rotated(po.tour).y - v.infos(po).demi - v.AU_MUR) < 0.2), str([g[0].pos, g[1].pos, v.centre(po)]))
	attendre(func(): return c.gens.stock.poterie >= 2, 60.0, 0.1)
	var t := attendre(func(): return c.gens.stock.poterie >= 4, 60.0, 0.1)
	check("une poterie par personne toutes les 15 secondes, pour 2 bois", absf(t - 15.0) < 1.0 and c.gens.stock.bois == 1, "%.1f s, %d bois" % [t, c.gens.stock.bois])
	c.avancer(40.0)
	check("plus de bois : elles attendent", c.gens.stock.poterie == 4 and v.manque_atelier(po) == "du bois" and "Attend du bois" in c.hud._etat_batiment(po), c.hud._etat_batiment(po))
	c.gens.stock.bois = 2
	c.avancer(1.0)
	check("du bois : l'ouvrage prêt sort tout de suite", c.gens.stock.poterie == 5 and c.gens.stock.bois == 0)
	c.gens.arreter(g)
	c.gens.stock.poterie = 99
	c.gens.stock.bois = 10
	check("cent au plus", v.fabriquer(po) and c.gens.stock.poterie == 100 and v.manque_atelier(po) == "de la place" and not v.fabriquer(po))
	# Tissage.
	var te := poser("tissage", site, 18.0)
	riche(0)
	c.gens.employer([g[3]], te)
	c.avancer(60.0)
	check("sans bête d'élevage, pas de laine", c.gens.stock.tissu == 0 and v.manque_atelier(te) == "de la laine")
	var fe := poser("ferme", site, 26.0)
	peupler(fe, 4)
	riche(0)
	c.gens.employer([g[3]], te)
	c.avancer(120.0)
	check("quatre bêtes : la laine de quatre tissus par minute, une personne en tisse autant", v.tondues() == 4 and c.gens.stock.tissu in [7, 8] and absf(v.laine + c.gens.stock.tissu - 8.0) < 0.2, "%d %.1f" % [c.gens.stock.tissu, v.laine])
	# Échanges.
	c.gens.arreter(g)
	riche(0)
	c.gens.stock.poterie = 25
	c.commandes.choisir([])
	c.commandes.objet = {"genre": "batiment", "n": po.n}
	await images(4)
	check("la poterie propose sa recherche et quatre échanges", c.hud.ordres.cases.size() == 5 and case_de("2C1") != null and case_de("poterie>or") != null, str(c.hud.ordres.cases.size()))
	await appuyer(case_de("poterie>bois"))
	check("sans la recherche Poterie : pas d'échange", po.file.is_empty() and message() == "Demande : Poterie", message())
	apprendre(["2C1"])
	await images(3)
	await appuyer(case_de("poterie>bois"))
	await appuyer(case_de("poterie>or"))
	check("deux échanges lancés, 20 poteries emportées", po.file.size() == 2 and c.gens.stock.poterie == 5, str(c.gens.stock))
	c.avancer(v.duree("poterie>bois") + 0.6)
	check("100 bois arrivent", c.gens.stock.bois == 100 and message() == "Échange fait : + 100 bois.", message())
	c.avancer(v.duree("poterie>or"))
	await images(40)   # le nombre défile
	check("puis 20 d'or, comptés en haut de l'écran", c.gens.stock.or == 20 and c.hud._nombres.or.text == "20", str(c.gens.stock.or))
	await appuyer(case_de("poterie>pierre"))
	check("il manque des poteries : refusé, on dit combien", po.file.is_empty() and message() == "Il manque 5 poteries.", message())
	apprendre(["2C2"])
	c.gens.stock.tissu = 10
	v.lancer(te, "tissu>nourriture")
	c.avancer(v.duree("tissu>nourriture") + 0.6)
	check("les tissus valent un peu plus : 120", c.gens.stock.nourriture == 120 and c.gens.stock.tissu == 0, str(c.gens.stock))
	c._parti = true


# --- Bateaux ------------------------------------------------------------------------------------------

func _bateaux() -> void:
	var site: Vector2 = c.monde.site
	var larges := func() -> Array: return c.monde.gisements.values().filter(func(x): return x.get("large", false))
	var me := poser("menuiserie", site, 18.0)
	check("avant la Menuiserie : aucun banc au large", larges.call().is_empty())
	riche()
	await voir(me.pos, 40.0)
	await clic(ecran(me.pos))
	await images(3)
	check("un clic sur la menuiserie : sa recherche, le bateau et le chariot", c.commandes.objet.get("n", 0) == me.n and c.hud.ordres.cases.size() == 3, str(c.hud.ordres.cases.size()))
	apprendre(["2D2"])
	await images(3)
	var l: Array = larges.call()
	check("la Menuiserie : des bancs apparaissent au large, et se voient", l.size() >= 3 and l.all(func(x): return x.reste == 300 and c.dessin._objets.has(x.n)), str(l.size()))
	check("aucun ne s'atteint à pied", l.all(func(x): return c.monde.place(x, site, [], c.monde.zone(site)) == Vector2.INF))
	await appuyer(case_de("bateau"))
	check("sans camp de pêche : pas de bateau", me.file.is_empty() and "camp de pêche" in message(), message())
	l.sort_custom(func(x, y): return x.pos.distance_to(site) < y.pos.distance_to(site))
	c.gens.recolter([g[0]], l[0])
	check("sans bateau : elle le dit et va à un banc de la rive", not c.monde.gisements[g[0].ordre.g].get("large", false) and g[0].embarque == 0 and "il faut un bateau" in message(), message())
	# Le camp de pêche au bord de l'eau, le plus près d'un banc.
	var ici := Vector2.INF
	for x in l:
		var e := endroit("camp_peche", x.pos)
		if e != Vector2.INF and c.monde.eau_pres(e, 18.0) != Vector2.INF and c.monde.zone(e + Vector2(0, 5)) >= 0:
			ici = e
			break
	riche()
	var camp_p: Dictionary = v.fonder("camp_peche", ici)
	v.routes.desservir(camp_p)
	v.batir(camp_p, 1, 10000.0)
	check("un bateau peut accoster devant le camp de pêche", v.quai(camp_p) != Vector2.INF)
	riche()
	await images(3)
	for k in 3:
		await appuyer(case_de("bateau"))
	check("deux bateaux par camp de pêche, pas trois", me.file.size() == 2 and c.gens.stock.bois == 550 - 200, "%d %s" % [me.file.size(), c.gens.stock.bois])
	c.avancer(41.0)
	await images(3)
	check("le premier attend à quai et se voit", camp_p.bateaux == 1 and v.a_quai(camp_p) == 1 and c.dessin._ranges.get(camp_p.n, []).size() == 1 and "1 bateau sur 2, 1 à quai" in c.hud._etat_batiment(camp_p), c.hud._etat_batiment(camp_p))
	c.avancer(41.0)
	check("puis le second", camp_p.bateaux == 2)
	# Pêcher.
	var banc: Dictionary = {}
	for x in l:
		if v.bateau_pour(camp_p.pos, x).get("n", -1) == camp_p.n:
			banc = x
			break
	check("un banc du large est à portée", not banc.is_empty())
	var pres: Vector2 = c.monde.point_libre(camp_p.pos + (camp_p.pos - v.quai(camp_p)).normalized() * 5.0)
	check("elle pêchait à pied ; elle a pris le premier bateau d'elle-même", g[0].bateau == camp_p.n)
	c.gens.arreter([g[0]])
	c.avancer(2.0)
	check("arrêtée en mer : elle y reste, à bord", g[0].bateau == camp_p.n and g[0].etat == "repos")
	c.gens.aller([g[0]], pres)
	attendre(func(): return g[0].bateau == 0 and g[0].etat == "repos", 60.0)
	for k in 3:
		g[k].charge = 0
		g[k].pos = pres + Vector2(k, 0)
	riche(0)
	c.commandes.choisir([g[0]])
	await voir((banc.pos + camp_p.pos) * 0.5, 90.0)
	await bouger(c._cam.unproject_position(Vector3(banc.pos.x, c.WATER_Y, banc.pos.y)))
	check("la souris sur le banc : « Pêcher en bateau »", c.commandes.intention() == "Pêcher en bateau", c.commandes.intention())
	await clic(c._cam.unproject_position(Vector3(banc.pos.x, c.WATER_Y, banc.pos.y)), MOUSE_BUTTON_RIGHT)
	check("clic droit : elle va prendre un bateau", g[0].embarque == camp_p.n and v.a_quai(camp_p) == 1, "%s %d" % [g[0].ordre, g[0].embarque])
	var t := attendre(func(): return g[0].bateau > 0, 60.0, 0.1)
	await images(2)
	check("la voilà à bord, sur l'eau", g[0].bateau == camp_p.n and c.dessin._bateaux.has(1) and c.dessin._bateaux[1].visible, "%.0f s" % t)
	var sec := 0
	t = 0.0
	var plein: int = 3 * v.capacite("poisson")
	while g[0].charge < plein and t < 120.0:
		c.avancer(0.2)
		t += 0.2
		sec += int(c.monde.terre_ferme(g[0].pos))
	check("elle ne passe jamais sur la terre et remplit trois charges", sec == 0 and g[0].charge == plein and c.gens.capacite(g[0], "poisson") == plein and c.gens.cadence(g[0], "poisson") == 3.0 * v.cadence("poisson"), "%d %d" % [sec, g[0].charge])
	attendre(func(): return c.gens.stock.nourriture > 0, 120.0, 0.2)
	check("elle dépose au camp de pêche sans descendre, et repart", c.gens.stock.nourriture == plein and g[0].bateau == camp_p.n and g[0].ordre.type == "recolter", str(c.gens.stock.nourriture))
	c.gens.recolter([g[1], g[2]], banc)
	c.avancer(20.0)
	check("deux bateaux : la troisième n'en a pas", [g[1].bateau, g[2].bateau].count(camp_p.n) == 1, "%d %d" % [g[1].bateau, g[2].bateau])
	# Autre ordre : elle ramène le bateau.
	c.gens.aller([g[0]], site + Vector2(0, 14))
	t = attendre(func(): return g[0].bateau == 0, 60.0, 0.2)
	check("un autre ordre : elle ramène d'abord le bateau", g[0].bateau == 0 and g[0].etat == "debarque" and v.a_quai(camp_p) == 1, "%.0f s" % t)
	attendre(func(): return g[0].etat == "repos", 200.0)
	check("puis elle y va à pied", g[0].pos.distance_to(site + Vector2(0, 14)) < 2.0, "%.1f m" % g[0].pos.distance_to(site + Vector2(0, 14)))
	# Le camp de pêche disparaît sous un pêcheur.
	c.gens.arreter([g[2]])
	c.gens.recolter([g[1]], banc)
	attendre(func(): return g[1].bateau > 0 and g[1].charge > 3, 60.0, 0.2)
	v.retirer(camp_p)
	attendre(func(): return g[1].bateau == 0 and g[1].etat != "debarque", 60.0, 0.2)
	await images(3)
	check("camp de pêche démoli : on rentre à la rive, plus rien à quai", g[1].bateau == 0 and c.monde.terre_ferme(g[1].pos) and not c.dessin._ranges.has(camp_p.n), str(g[1].etat))
	c._parti = true


# --- Chariots -----------------------------------------------------------------------------------------

func _chariots() -> void:
	var site: Vector2 = c.monde.site
	apprendre(["2A2", "2D3"])
	var me := poser("menuiserie", site, 18.0)
	riche()
	check("sans bête : pas de chariot", v.empeche(me, "chariot").contains("bête apprivoisée"), v.empeche(me, "chariot"))
	var fe := poser("ferme", site, 24.0)
	peupler(fe, 3)
	riche()
	check("deux lancés, payés 80 bois et 20 pierre chacun", v.lancer(me, "chariot") and v.lancer(me, "chariot") and c.gens.stock.bois == 550 - 160 and c.gens.stock.pierre == 550 - 40, str(c.gens.stock))
	c.avancer(81.0)
	await images(3)
	check("deux chariots, tirés par deux bêtes de l'enclos", me.chariots == 2 and v.betes(fe).size() == 1 and c.monde.animaux.filter(func(a): return a.lieu < 0).size() == 2 and c.dessin._ranges[me.n].size() == 2, "%d %d" % [me.chariots, v.betes(fe).size()])
	check("les bêtes attelées ne se choisissent plus et ne se voient plus à l'enclos", c.monde.animaux.filter(func(a): return a.lieu < 0).all(func(a): return not c.dessin._cerfs[a.n - 1].visible))
	# Le prendre.
	c.commandes.choisir([g[0]])
	await voir(me.pos, 40.0)
	await bouger(ecran(me.pos))
	check("la souris sur la menuiserie : « Prendre un chariot »", c.commandes.intention() == "Prendre un chariot", c.commandes.intention())
	await clic(ecran(me.pos), MOUSE_BUTTON_RIGHT)
	attendre(func(): return g[0].chariot, 40.0, 0.2)
	await images(3)
	check("clic droit : elle le mène, il se voit derrière elle", g[0].chariot and me.chariots == 1 and c.dessin._attelages.has(1) and c.dessin._attelages[1].noeud.visible and "chariot" in message(), message())
	# Cinq charges.
	riche(0)
	var arbre: Dictionary = c.monde.gisements[c.monde.ajouter("arbre", c.monde.point_libre(site + Vector2(31.0, 6.0)), {"reste": 5000, "ech": 1.0})]
	c.gens.recolter([g[0]], arbre)
	attendre(func(): return g[0].charge > 0, 60.0, 0.2)
	await images(2)
	check("la charge se voit dans le chariot", c.dessin._attelages[1].charge.visible)
	attendre(func(): return c.gens.stock.bois > 0, 200.0, 0.2)
	check("une personne transporte pour cinq", c.gens.stock.bois == 5 * v.capacite("arbre"), str(c.gens.stock.bois))
	c.gens.aller([g[0]], site + Vector2(-26, 18))
	for k in 60:
		c.avancer(0.1)
		await process_frame
	var o: Dictionary = c.dessin._attelages[1]
	check("le chariot suit de près et ses roues tournent", absf(o.pos.distance_to(g[0].pos) - 4.0) < 0.6 and o.tour > 2.0, "%.1f m, %.1f" % [o.pos.distance_to(g[0].pos), o.tour])
	# Un second, puis on les rend.
	c.gens.employer([g[1]], me)
	attendre(func(): return g[1].chariot, 60.0, 0.2)
	c.gens.employer([g[2]], me)
	c.avancer(20.0)
	check("plus de chariot : la troisième reste à pied", g[1].chariot and not g[2].chariot and me.chariots == 0)
	c.gens.employer([g[0], g[1]], me)
	attendre(func(): return me.chariots == 2, 60.0, 0.2)
	await images(3)
	check("ceux qui en ont un le rendent", not g[0].chariot and not g[1].chariot and me.chariots == 2 and not c.dessin._attelages[1].noeud.visible)
	riche(0)
	v.retirer(me)
	await images(3)
	check("menuiserie démolie : la moitié du prix des chariots revient", c.gens.stock.bois == 80 and c.gens.stock.pierre == 20 and not c.dessin._ranges.has(me.n), str(c.gens.stock))
	c._parti = true


# --- Palissade ----------------------------------------------------------------------------------------

## Couloir d'herbe libre de tout, assez long pour une ligne.
func couloir(n: int) -> Vector2:
	for r in range(16, 90, 2):
		for k in 24:
			var a: Vector2 = v.caler(c.monde.site + Vector2.from_angle(TAU * k / 24.0) * r)
			if range(n).all(func(i): return v.refus("palissade", a + Vector2(i * 2.0, 0)) == ""):
				return a
	return Vector2.INF


func _palissade() -> void:
	check("la Défense villageoise ouvre la palissade", v.verrou("palissade") == "Demande : Défense villageoise")
	apprendre(["2E1"])
	v.acquis.erase("A3")   # le prix entier
	riche()
	var a := couloir(9)
	var b := a + Vector2(16.0, 0.0)
	var l: Array = v.ligne(a, b + Vector2(0.4, 0.7))
	check("une ligne de 9 longueurs, une porte au milieu", l.size() == 9 and l.filter(func(e): return e[3]).size() == 1 and l[4][3] and l[0][0] == a, str(l.size()))
	check("quatre longueurs : pas de porte", v.ligne(a, a + Vector2(6, 0)).all(func(e): return not e[3]))
	var biais: Array = v.ligne(a, a + Vector2(8, 8))
	check("en biais : cinq longueurs, étirées pour se toucher", biais.size() == 5 and absf(biais[0][2] - sqrt(2.0)) < 0.001 and absf(absf(biais[0][1]) - PI * 0.25) < 0.001, str(biais.size()))
	# Avec la souris.
	c.commandes.choisir([g[0], g[1]])
	await voir((a + b) * 0.5, 45.0)
	await images(3)
	await appuyer(case_de("palissade"))
	check("clic sur Palissade : on la trace", c.commandes.pose == "palissade")
	await bouger(ecran(a))
	await images(2)
	check("avant de tracer : une longueur, son prix", c.commandes._ligne.size() == 1 and c.hud._indice_texte.text == "Appuyer, puis glisser : 5 bois par longueur", c.hud._indice_texte.text)
	bouton(ecran(a), MOUSE_BUTTON_LEFT, true)
	for k in 5:
		await bouger(ecran(a.lerp(b, (k + 1) / 5.0)), MOUSE_BUTTON_MASK_LEFT)
	await images(2)
	check("en glissant : la ligne suit la souris, avec sa porte et son prix", c.commandes._ligne.size() == 9 and c.dessin._lignes[0].multimesh.visible_instance_count == 8 and c.dessin._lignes[2].multimesh.visible_instance_count == 1 and c.hud._indice_texte.text == "18 m : 45 bois, avec une porte", c.hud._indice_texte.text)
	check("rien n'est encore posé ni payé", v.finis("palissade").is_empty() and c.gens.stock.bois == 550)
	bouton(ecran(b), MOUSE_BUTTON_LEFT, false)
	await images(3)
	var p: Array = v.batiments.values().filter(func(x): return x.type == "palissade")
	check("on relâche : neuf chantiers payés, partagés entre les deux personnes", p.size() == 9 and c.gens.stock.bois == 550 - 45 and c.commandes.pose == "" and g[0].bat() == p[0].n and g[1].bat() == p[4].n and not c.dessin._lignes[0].visible, "%d %s %d %d" % [p.size(), c.gens.stock.bois, g[0].bat(), g[1].bat()])
	var t := attendre(func(): return p.all(func(x): return x.fini), 200.0, 0.2)
	check("elles bâtissent toute la ligne d'elles-mêmes", p.all(func(x): return x.fini), "%.0f s" % t)
	await images(3)
	check("la porte a son modèle, les autres le leur", modele(p[4]) == c.dessin._maille(Age2.PORTE.modele) and modele(p[0]) == c.dessin._maille(Age2.BATS.palissade.modele) and v.infos(p[4]).nom == "Porte de la palissade")
	# On passe par la porte, pas à travers.
	var haut: Vector2 = c.monde.point_libre((a + b) * 0.5 + Vector2(-6.0, -4.0))
	g[2].pos = haut
	c.gens.aller([g[2]], (a + b) * 0.5 + Vector2(-6.0, 4.0))
	var travers := 0
	var porte := INF
	for k in 200:
		c.avancer(0.1)
		if absf(g[2].pos.y - a.y) < 0.4:
			porte = minf(porte, g[2].pos.distance_to(p[4].pos))
			travers += int(p.any(func(x): return not x.porte and x.pos.distance_to(g[2].pos) < 0.8))
	check("on passe par la porte, pas à travers les pieux", travers == 0 and g[2].pos.distance_to((a + b) * 0.5 + Vector2(-6.0, 4.0)) < 2.5, "%d, porte à %.1f m" % [travers, porte])
	# Une seconde ligne : le bois manque, une partie est occupée.
	c.gens.stock.bois = 12
	var plus: Array = v.palisser(a + Vector2(0, 2), a + Vector2(8, 2))
	check("12 bois : deux longueurs seulement", plus.size() == 2 and c.gens.stock.bois == 2, str(plus.size()))
	for x in plus:
		v.retirer(x)
	riche()
	check("un chantier annulé rend son bois ; une longueur déjà là n'est pas refaite", v.palisser(a, b).is_empty() and c.gens.stock.bois == 550)
	# Renoncer pendant le tracé.
	c.commandes.choisir([g[0]])
	await images(3)
	await appuyer(case_de("palissade"))
	bouton(ecran(a + Vector2(0, 6)), MOUSE_BUTTON_LEFT, true)
	await bouger(ecran(a + Vector2(6, 6)), MOUSE_BUTTON_MASK_LEFT)
	await touche(KEY_ESCAPE)
	bouton(ecran(a + Vector2(6, 6)), MOUSE_BUTTON_LEFT, false)
	await images(2)
	check("Échap abandonne le tracé, puis l'outil", v.batiments.values().filter(func(x): return x.type == "palissade").size() == 9 and c.commandes._trace == Vector2.INF and c.commandes.pose == "palissade")
	await touche(KEY_ESCAPE)
	check("et une seconde fois : l'outil", c.commandes.pose == "")
	# Un enclos fermé sans porte ne piège personne : les bêtes et les gens savent que c'est fermé.
	var z0: int = c.monde.zone(c.monde.site + Vector2(0, 12))
	check("la ligne n'a coupé la carte de personne", c.monde.zone(haut) == z0)
	c._parti = true


# --- Menus, arbre, Gestion -------------------------------------------------------------------------

func _menus() -> void:
	apprendre(["2A2", "2A3", "2A4", "2B2", "2C1", "2D2", "2D3", "2E1"])
	riche()
	var ord = c.hud.ordres
	c.commandes.choisir([g[0]])
	await images(3)
	await appuyer(outil(Ordres.BATIR))
	await images(4)
	var types := func() -> Array: return ord.cases.map(func(x): return x.etat.get_bound_arguments()).filter(func(x): return not x.is_empty()).map(func(x): return x[0])
	check("« Bâtir » : neuf bâtiments et la case qui tourne la page", ord.cases.size() == 10 and types.call() == Age2.MENU[0][1] and ord.cases[9].bouton.text.begins_with("Nourriture"), str(types.call()))
	check("un nom dit ce qu'il est devenu", case_de("stockage").text.begins_with("Stockage") and "Maison en matériaux locaux\n" in case_de("maison").tooltip_text)
	await appuyer(ord.cases[9].bouton)
	await images(4)
	check("un clic : l'autre page, le Cadran reste ouvert", types.call() == Age2.MENU[1][1] and ord.cases[9].bouton.text.begins_with("Village") and ord.ouvert() and c.commandes.choix == [g[0]], str(types.call()))
	check("champ et élevage y portent leur nouveau nom", case_de("parcelles").text.begins_with("Champ") and case_de("ferme").text.begins_with("Élevage"))
	var places: Array = ord.cases.map(func(x): return x.bouton.get_global_rect())
	check("aucune case n'en cache une autre", range(10).all(func(i): return range(i).all(func(j): return not places[i].grow(-2.0).intersects(places[j].grow(-2.0)))))
	await touche(KEY_ESCAPE)
	await images(2)
	await touche(KEY_B)
	await images(3)
	check("rouvert : la première page de nouveau", types.call() == Age2.MENU[0][1] and ord.cases[9].lettre.text == OS.get_keycode_string(Ordres.TOUCHES[9]), ord.cases[9].lettre.text)
	await touche(Ordres.TOUCHES[9])
	await images(3)
	check("au clavier : la dixième lettre tourne la page, le clavier reste aux cases", types.call() == Age2.MENU[1][1] and c.commandes.grille)
	await touche(Ordres.TOUCHES[1])
	check("puis une lettre prend le bâtiment de cette page", c.commandes.pose == Age2.MENU[1][1][1] or message().begins_with("Demande"), c.commandes.pose + message())
	await touche(KEY_ESCAPE)
	await touche(KEY_ESCAPE)
	# La maison communautaire.
	await touche(KEY_H)
	await images(4)
	var codes := Age2.EVOS.keys().filter(func(x): return Age2.EVOS[x][1] == "tente")
	var vues := func() -> Array: return ord.cases.map(func(e): return e.code)
	check("maison communautaire : d'abord qui faire venir, et le passage", vues.call() == ["personne", "famille", "defenseur", "frondeur", "archer", Age2.PASSAGE, ""] and ord.cases[-1].bouton.text.begins_with("Recherches\nde l'Âge II"), str(vues.call()))
	await appuyer(ord.cases[-1].bouton)
	await images(4)
	check("page suivante : les six recherches de l'Âge II, et le passage", codes.size() == 6 and vues.call() == codes + [Age2.PASSAGE, ""] and ord.cases[-1].bouton.text.begins_with("Recherches\nde l'Âge I\n"), str(vues.call()))
	await appuyer(ord.cases[-1].bouton)
	await images(4)
	var restent := Age.EVOS.keys().filter(func(x): return Age.EVOS[x][1] == "tente" and not v.sait(x))
	check("puis ce qu'il reste de l'Âge I", restent.size() > 0 and vues.call() == restent + [Age2.PASSAGE, ""] and ord.cases[-1].bouton.text.begins_with("Habitants,"), "%s %s" % [restent, vues.call()])
	await appuyer(ord.cases[-1].bouton)
	await images(4)
	check("et l'on revient à la première", vues.call()[0] == "personne", str(vues.call()))
	c.commandes.choisir([])
	c.commandes.objet = {}
	await images(3)
	await appuyer(outil(Ordres.RECHERCHER))
	await images(4)
	check("l'outil « Rechercher » ouvre à la page des recherches", vues.call() == codes + [Age2.PASSAGE, ""], str(vues.call()))
	savoir(restent)
	await images(4)
	await appuyer(outil(Ordres.RECHERCHER))
	await images(4)
	await appuyer(ord.cases[-1].bouton)
	await images(4)
	check("tout l'Âge I acquis : deux pages", vues.call()[0] == "personne" and ord.cases[-1].bouton.text.begins_with("Recherches\nde l'Âge II"), str(vues.call()))
	var aide: String = case_de("2E1").tooltip_text
	check("l'aide de la Défense villageoise : ce qu'elle ouvre, et rien n'y manque plus", "le défenseur, le frondeur et la palissade" in aide and not "viendront" in aide, aide)
	# Chaque atelier a ses recherches et ses fabrications.
	var attendu := {"poterie": 5, "tissage": 5, "metallurgie": 2, "menuiserie": 3, "stockage": 1, "parcelles": 0, "ferme": 0}
	var compte := {}
	for type in attendu:
		var b: Dictionary = poser(type, c.monde.fertiles[1].pos if type == "parcelles" else c.monde.site, 16.0)
		c.commandes.choisir([])
		c.commandes.objet = {"genre": "batiment", "n": b.n}
		await images(3)
		compte[type] = ord.cases.size() - Age.EVOS.keys().filter(func(x): return Age.EVOS[x][1] == type).size()
		attendu[type] += int(type in ["parcelles", "ferme"])   # Irrigation, Animaux de trait
	check("chaque bâtiment propose ce qui se cherche et se fabrique chez lui", compte == attendu, str(compte))
	riche()
	check("la fiche de chacun s'écrit", v.batiments.values().all(func(b): return c.hud._etat_batiment(b) != ""))
	# Compteurs.
	await images(3)
	check("quatre compteurs, dont l'or", c.hud._nombres.has("or") and c.hud._nombres.or.text == "550", str(c.hud._nombres.keys()))
	# Arbre.
	await touche(KEY_T)
	await images(4)
	var cartes: Array = c.hud.arbre.find_children("*", "PanelContainer", true, false).filter(func(p): return p.has_meta("nom"))
	var noms_ := cartes.map(func(p): return p.get_meta("nom"))
	check("l'arbre : les 14 évolutions et 12 bâtiments de l'Âge II, puis l'Âge I", noms_.slice(0, 14).all(func(n): return Age2.EVOS.values().any(func(e): return e[0] == n)) and Age2.BATS.keys().all(func(t): return v.forme(t).nom in noms_) and cartes.size() == 14 + 12 + 19 + 8, "%d %s" % [cartes.size(), noms_])
	check("l'abri et la hutte y sont remplacés par la maison", cartes.filter(func(p): return p.get_meta("nom") in ["Hutte en bois et végétaux"])[0].get_meta("etat") == "verrou")
	var etat := func(n: String) -> String: return cartes.filter(func(p): return p.get_meta("nom") == n)[0].get_meta("etat")
	check("acquis, possible, verrouillé", etat.call("Domestication animale") == "acquis" and etat.call("Tissage") == "possible" and etat.call("Pointes de cuivre") == "verrou")
	await touche(KEY_ESCAPE)
	# Gestion.
	c.gens.stock.poterie = 12
	for r in ["tissu", "bien", "livre", "charbon"]:   # le charbon n'arrive qu'à l'Âge V
		c.gens.stock[r] = 0
	c.gestion.ouvrir("evolutions")
	await images(4)
	var dit := func() -> String: return "\n".join(c.gestion.find_children("*", "Label", true, false).map(func(l): return l.text) + c.gestion.find_children("*", "Button", true, false).map(func(b): return b.text))
	var x: String = dit.call()
	var volet := str(c.gestion.detail())
	check("Gestion : les évolutions des deux âges, sur 33", ["acquises sur 33", "Âge II, par branche", "Transports et comptes", "Âge I, par branche"].all(func(m): return m in volet), volet.left(300))
	check("la recherche conseillée est de l'Âge II", "Rechercher : Irrigation" in x or "Rechercher : Tissage" in x or "Rechercher : Cuivre" in x)
	check("les poteries sont en réserve, pas les tissus", c.gestion.reserves().size() == 6 and c.gestion.reserves()[3][2] == "Poteries", str(c.gestion.reserves().map(func(r): return r[2])))
	for k in ["ouvrage", "logement", "nourriture", "bois", "pierre", "distance", "betes", "champs"]:
		c.gestion.choisir(k)
		await images(2)
		if k == "logement":
			check("pour loger, elle propose la maison", "Bâtir : maison" in dit.call())
	for b in v.batiments.values():
		c.gestion.voir_objet(b.n)
		await images(2)
	c.gestion._voir_atelier("poterie")
	await images(2)
	check("un clic sur les poteries mène à l'atelier", c.gestion.objet == v.finis("poterie")[0].n)
	c.gestion.fermer()
	c.hud.aide.ouvrir()
	await images(3)
	var aide_f: String = "\n".join(c.hud.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree()).map(func(l): return l.text))
	check("l'aide des touches parle de la palissade, du chariot et du bateau", ["Palissade", "menuiserie", "bateau"].all(func(m): return m in aide_f), aide_f.left(200))
	c._parti = true


# --- Enregistrer --------------------------------------------------------------------------------------

func _tout_dire() -> Dictionary:
	var out := _resume_camp()
	out.laine = snappedf(v.laine, 0.1)
	out.ateliers = v.batiments.values().map(func(b): return [b.n, b.get("bateaux", 0), b.get("chariots", 0), snappedf(b.get("etire", 0.0), 0.001), b.get("porte", false), snappedf(b.tour, 0.01)])
	out.bord = g.map(func(p): return [p.chariot, p.bateau, p.vie])
	out.bancs = c.monde.gisements.values().filter(func(x): return x.genre == "poisson").map(func(x): return [x.pos.round(), x.reste, x.get("large", false)])
	out.bancs.sort()
	out.chemins = v.batiments.values().filter(func(b): return b.type == "palissade").map(func(b): return c.monde.libre(c.monde.maille(b.pos)))
	return out


func _sauver() -> void:
	var site: Vector2 = c.monde.site
	apprendre(["2A2", "2A3", "2A4", "2B1", "2B2", "2C1", "2C2", "2C3", "2D1", "2D2", "2D3", "2E1"])
	for type in ["maison", "point_eau", "stockage", "poterie", "tissage", "metallurgie", "grenier"]:
		poser(type, site, 16.0)
	var me := poser("menuiserie", site, 16.0)
	var fe := poser("ferme", site, 20.0)
	peupler(fe, 4)
	var ici := Vector2.INF
	for x in c.monde.gisements.values().filter(func(q): return q.get("large", false)):
		var e := endroit("camp_peche", x.pos)
		if e != Vector2.INF and c.monde.eau_pres(e, 18.0) != Vector2.INF:
			ici = e
			break
	riche()
	var pe: Dictionary = v.fonder("camp_peche", ici)
	v.routes.desservir(pe)
	v.batir(pe, 1, 10000.0)
	riche(3000)
	v.lancer(me, "chariot")
	v.lancer(me, "bateau")
	c.avancer(82.0)
	c.gens.employer([g[0]], me)
	attendre(func(): return g[0].chariot, 60.0)
	var banc: Dictionary = {}
	for x in c.monde.gisements.values().filter(func(q): return q.get("large", false)):
		if v.bateau_pour(pe.pos, x).get("n", -1) == pe.n:
			banc = x
	g[1].pos = c.monde.point_libre(pe.pos + (pe.pos - v.quai(pe)).normalized() * 5.0)
	c.gens.recolter([g[1]], banc)
	attendre(func(): return g[1].charge > 2, 80.0)
	c.gens.employer([g[2]], v.finis("poterie")[0])
	c.gens.employer([g[3]], v.finis("tissage")[0])
	v.lancer(me, "chariot")
	v.lancer(v.batiments[0], "2E1" if not v.sait("2E1") else "A2")
	v.palisser(couloir(6), couloir(6) + Vector2(10, 0))
	c.avancer(15.0)
	check("prêt : un chariot en route, un bateau en mer, des ateliers, une ligne en chantier", g[0].chariot and g[1].bateau == pe.n and v.batiments.values().any(func(b): return b.get("porte", false)) and c.gens.stock.tissu + c.gens.stock.poterie > 0)
	var avant := _tout_dire()
	c.enregistrer()
	await ouvrir({"action": "reprendre"})
	c._fx.reduce = true
	_noter()
	await images(3)
	var apres := _tout_dire()
	for k in avant:
		check("village repris à l'identique : %s" % k, avant[k] == apres[k], "" if avant[k] == apres[k] else "%s\n   /  %s" % [avant[k], apres[k]])
	check("tout se revoit : bateau, chariot, bancs, porte", c.dessin._bateaux.has(2) and c.dessin._attelages.has(1) and c.monde.gisements.values().all(func(x): return x.genre != "poisson" or c.dessin._objets.has(x.n)))
	var pris: int = g[1].charge
	c.avancer(20.0)
	check("et le travail reprend, en mer aussi", g[1].bateau == pe.n and (g[1].charge != pris or g[1].etat != "travail"), "%d %d %s" % [pris, g[1].charge, g[1].etat])
	# Un village enregistré juste après le passage, avant cette suite (version 3).
	var d: Dictionary = c.etat()
	d["version"] = 3
	d.village.erase("laine")
	d.village.acquis = ["A1", "A2", "A3", "A4", "2A1"]
	d.village.batiments = d.village.batiments.filter(func(b): return b.type in ["tente", "garde_manger", "abri", "parcelles"])
	for b in d.village.batiments:
		for k in ["bateaux", "chariots", "etire", "porte"]:
			b.erase(k)
	for p in d.gens:
		for k in ["chariot", "bateau", "embarque", "quai"]:
			p.erase(k)
		p.ordre = {}
		p.file = []
		p.etat = "repos"
	for k in ["or", "poterie", "tissu"]:
		d.stock.erase(k)
	var f := FileAccess.open(Fichier.chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	await ouvrir({"action": "reprendre"})
	c._fx.reduce = true
	_noter()
	check("un village d'avant se rouvre, sans or ni poterie", v.age == 2 and Kit.age == 2 and c.gens.stock.or == 0 and c.gens.stock.poterie == 0 and v.laine == 0.0 and v.batiments.size() >= 3, str(c.gens.stock))
	riche()
	check("et continue l'Âge II", v.lancer(v.batiments[0], "2A3") and not v.fonder("menuiserie", endroit("menuiserie", c.monde.site, 16.0)).is_empty())
	c.avancer(10.0)
	await images(3)
	c._parti = true
