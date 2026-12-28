extends "res://outils/tests/test_age5.gd"
## La ville de l'Âge V : les évolutions et les bâtiments civils du document, le fer et le charbon, les manufactures,
## l'explorateur et les galions, l'intendance et la banque, les immeubles, l'écran, la sauvegarde. En huit parties, à
## lancer en même temps : godot --headless --path . -s res://outils/tests/test_ville5.gd --
## donnees|fer|ateliers|mers|tresor|immeubles|menus|sauver
## Sans nom : toutes, l'une après l'autre. Écrit dans user://essai_ville5_*.json.


func _tout() -> void:
	var a := OS.get_cmdline_user_args()
	var parties: Array = Array(a) if not a.is_empty() else ["donnees", "fer", "ateliers", "mers", "tresor", "immeubles", "menus", "sauver"]
	Fichier.chemin = "user://essai_ville5_%s.json" % parties[0]
	Preferences.chemin = "user://essai_ville5_%s.cfg" % parties[0]
	OS.add_logger(journal)
	for p in parties:
		print("--- ", p)
		if p != "donnees":
			await _nouveau()
			await _passe()
			await _cite()
			z = v.zones
			apprendre(["3A1", "3A4", "3D4"])
			await _ville()
			_tenir()
			co = v.commerce
			es = Essai.new(c)
			if p != "immeubles":
				await renaitre()
				_tenir()
				dits = []
			c.combat.dans = 1e9
		await call("_" + p)
	check("aucune erreur de script", journal.erreurs.is_empty(), str(journal.erreurs).left(300))
	OS.remove_logger(journal)
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


# --- Le document ---------------------------------------------------------------------------------------------

func _donnees() -> void:
	var cinq := FileAccess.get_file_as_string(ARBRE).get_slice("## Âge V :", 1).get_slice("\n## ", 0)
	var evos := {}
	var bats := {}
	for l in cinq.split("\n"):
		var e := Array(l.trim_prefix("|").trim_suffix("|").split("|")).map(func(x): return x.strip_edges().replace(" ★", "").replace(" ◆", ""))
		if l.begins_with("| ") and e.size() == 7 and e[0].length() == 2:
			evos[e[0]] = e
		elif l.begins_with("| ") and e.size() == 4 and e[0] != "Bâtiment":
			bats[e[0]] = e
	check("15 évolutions et 10 bâtiments dans le document", evos.size() == 15 and bats.size() == 10, "%d, %d" % [evos.size(), bats.size()])
	check("toutes les évolutions y sont, et pas une de plus", evos.keys().all(func(x): return Age5.EVOS.has("5" + x)) and Age5.EVOS.size() == 15)
	var nom_ := func(type: String) -> String: return Age5.FORMES.get(type, {}).get("nom", Age5.BATS.get(type, {}).get("nom", ""))
	var faux := []
	for code in Age5.EVOS:
		var e: Array = Age5.EVOS[code]
		var d: Array = evos.get(code.substr(1), ["", "", "", "", "", "", ""])
		var demande := ", ".join(e[2].map(func(x): return x.substr(1) if x.begins_with("5") else Age2.EVOLUTIONS[x][0] + " (Âge %s)" % Kit.ROMAINS[int(x[0])]))
		var gagne: String = d[5].replace("la manufacture et la zone industrielle", "la manufacture")   # la zone viendra avec sa propre étape
		if d[1] != e[0] or d[2] != nom_.call(e[1]) or d[3] != ("rien" if demande == "" else demande) or d[4] != e[3] or gagne != e[4]:
			faux.append([code, d, e])
	check("chaque évolution : nom, lieu, demande, taille, effet", faux.is_empty(), str(faux))
	faux = []
	for type in ["tente", "metallurgie", "echoppe", "chantier_naval", "arsenal", "chateau"] + Age5.BATS.keys():
		var b: Dictionary = Age5.FORMES.get(type, Age5.BATS.get(type, {}))
		var d: Array = bats.get(b.nom, ["", "", "", ""])
		var demande := " + ".join((Village.clefs(b) if Age5.FORMES.has(type) else b.demande).map(func(x): return x.substr(1)))
		if type == "arsenal" and b.demande == ["metallurgie"] and demande == "A1":   # la forge, que les Sciences ont changée
			demande = Age5.FORMES.metallurgie.nom
		if d[2] != ("rien" if demande == "" else demande) or not b.sert.begins_with(d[3]) and d[3] != "Tissus à vendre" or (d[1] == "neuf") != Age5.BATS.has(type):
			faux.append([type, d, demande])
	check("chaque bâtiment : nom, demande, usage, neuf ou non", faux.is_empty(), str(faux))
	check("aucun bâtiment ne manque", bats.keys().all(func(n): return (Age5.FORMES.values() + Age5.BATS.values()).any(func(b): return b.nom == n)), str(bats.keys()))
	check("une unité : 300 pièces et 150 fer ; petite, moyenne et grande en comptent 1, 2 et 4", cinq.contains("**Unité de coût :** 300 pièces + 150 fer.") and Age5.prix_evo("5D1") == {"or": 300, "pierre": 150} and Age5.prix_evo("5A1") == {"or": 600, "pierre": 300} and Age5.prix_evo("5A3") == {"or": 1200, "pierre": 600}, str(Age5.prix_evo("5A3")))
	check("les évolutions d'avant gardent leur prix", Age3.prix_evo("3A4") == {"nourriture": 150, "pierre": 100} and Age4.prix_evo("4A1") == {"bois": 300, "or": 200})
	check("un prix et un temps pour chaque bâtiment", Age5.BATS.values().all(func(b): return b.bois > 0 and b.pierre > 0 and b.temps > 0.0 and b.demi >= b.barre))
	var menu: Array = Age5.MENU.reduce(func(l, p): return l + p[1], [])
	check("« Bâtir » : chaque bâtiment une fois, neuf au plus par page", menu.all(func(x): return menu.count(x) == 1) and Age5.MENU.all(func(p): return p[1].size() <= 9) and Age4.MENU.reduce(func(l, p): return l + p[1], []).all(func(x): return x in menu) and Age5.BATS.keys().all(func(x): return x in menu), str(menu))
	check("l'Âge IV ne connaît rien de l'Âge V", Age4.EVOS_IV.size() == 61 and Age4.EVOS_IV.keys().all(func(x): return not x.begins_with("5")) and Age5.BATS.keys().all(func(x): return not Age4.BATS_IV.has(x)), str(Age4.EVOS_IV.size()))
	var modeles: Array = []
	for f in Age5.FORMES.values() + Age5.BATS.values() + Age5.IMMEUBLES.values():
		modeles.append_array([f.modele, f.modele + "_OS"])
	modeles.erase(Age5.FORMES.tente.modele + "_OS")   # l'hôtel de ville ne se bâtit pas
	modeles.append_array([Dessin.GALION, Dessin.GALION_VOILURE, Dessin.MINERAI, Dessin.CHARBON, "age_05/AGE05_LOGIS_IMMEUBLE_B", "age_05/AGE05_BOUTIQUE_IMMEUBLE_B"])
	check("chaque modèle existe, avec son chantier", modeles.all(func(m): return ResourceLoader.exists(Dessin._chemin(m))), str(modeles.filter(func(m): return not ResourceLoader.exists(Dessin._chemin(m)))))
	var icones: Dictionary = load("res://bench/ui_fx.gd").ICON_PATHS
	check("chaque icône existe", ((Age5.BATS.values() + Age5.FORMES.values()).filter(func(b): return b.has("icone")).map(func(b): return b.icone) + Age5.EVOS.values().map(func(e): return e[5]) + ["fer", "galion", "boussole"]).all(func(x): return icones.has(x)))
	check("une note au plus par évolution, et chacune la concerne", Age5.NOTES.keys().all(func(x): return Age5.EVOS.has(x)))
	check("trois régions, de plus en plus loin et de plus en plus riches", Age5.LOINTAINES.size() == 3 and Age5.LOINTAINES.values().all(func(r): return r[0] != "" and r[2] > 3.0) and Age5.LOINTAINES.valdora[3] < Age5.LOINTAINES.merakis[3] and Age5.LOINTAINES.merakis[3] < Age5.LOINTAINES.iskande[3])


# --- Le fer, le charbon, les champs -----------------------------------------------------------------------------

func _fer() -> void:
	var site: Vector2 = c.monde.site
	var rocher: Dictionary = c.monde.gisements.values().filter(func(x): return x.genre == "pierre")[0]
	check("la pierre est devenue du fer, partout où on la lit", Village.fer and Village.nom_res("pierre") == "fer" and Village.gisement("pierre")[0] == "Affleurement de minerai" and Village.gisement("arbre")[0] == c.monde.GENRES.arbre.nom and Village.dire_prix({"or": 300, "pierre": 150}) == "300 pièces et 150 fer", "%s %s" % [Village.nom_res("pierre"), Village.dire_prix({"or": 300, "pierre": 150})])
	check("les rochers sont devenus du minerai", "AGE05_MINERAI" in c.dessin._objets[rocher.n].mesh.resource_path, c.dessin._objets[rocher.n].mesh.resource_path)
	var fo := poser("metallurgie", site, 18.0)
	await images(3)
	check("la forge reste une forge sans les Sciences", v.infos(fo).nom == "Forge" and v.transformer("pierre", 10) == 10, v.infos(fo).nom)
	riche(1000)
	check("les Sciences : 600 pièces et 300 fer, à l'hôtel de ville", v.prix_de("5A1") == {"or": 600, "pierre": 300} and v.lancer(t, "5A1") and c.gens.stock["or"] == 400 and c.gens.stock.pierre == 700, str(c.gens.stock))
	c.avancer(v.duree("5A1") + 1.0)
	await images(3)
	check("la forge devient Fonderie royale, au même endroit", v.sait("5A1") and v.infos(fo).nom == "Fonderie royale" and "AGE05_FONDERIE" in modele(fo).resource_path, "%s %s" % [v.infos(fo).nom, modele(fo).resource_path])
	check("elle garde les recherches de la forge", Age2.EVOLUTIONS.keys().filter(func(e): return Age2.EVOLUTIONS[e][1] == "metallurgie").all(func(e): return v.empeche(fo, e) != "Pas ici"))
	riche(0)
	var p = g[0]
	p.porte = "pierre"
	p.charge = 20
	p.pos = c.monde.point_libre(t.pos + Vector2(0, 14))
	c.gens.deposer([p])
	attendre(func(): return p.charge == 0, 60.0)
	check("20 minerais rapportés donnent 40 fer", c.gens.stock.pierre == 40, str(c.gens.stock.pierre))
	check("le bois et le grain n'y passent pas", v.transformer("bois", 20) == 20 and v.transformer("arbre", 20) == 20)
	fo.route = false
	c.avancer(0.5)
	check("une fonderie sans route ne sert pas", v.transformer("pierre", 20) == 20)
	fo.route = true
	c.avancer(0.5)
	# Le charbon.
	var ro = v.royaume
	check("jusqu'à trois gisements de charbon, marqués et annoncés", ro.charbon.size() in [1, 2, 3] and dit("charbon").size() == 1 and dit("charbon")[0].nb == ro.charbon.size() and ("\n%d gisement" % ro.charbon.size()) in message(), "%s %s %s" % [ro.charbon, dit("charbon"), message()])
	check("loin du centre, à l'écart les uns des autres, sur la terre ferme", ro.charbon.all(func(q): return q.distance_to(site) >= Age5.CHARBON_LOIN[0] - 2.0 and c.monde.terre_ferme(q) and ro.charbon.all(func(o): return o == q or o.distance_to(q) > 60.0)), str(ro.charbon))
	check("on les voit", c.dessin._veines.size() == ro.charbon.size() and c.dessin._veines.all(func(x): return "AGE05_CHARBON" in x.mesh.resource_path))
	var q0: Vector2 = ro.charbon[0]
	check("on ne bâtit pas dessus", _refus_du_sol(q0).begins_with("Un gisement de charbon") and _refus_du_sol(q0 + Vector2(6.0, 0.0)) != "", _refus_du_sol(q0))
	var vus: Array = ro.charbon.duplicate()
	ro.charbon.clear()
	ro.reveler()
	check("toujours les mêmes sur la même carte", ro.charbon == vus, "%s %s" % [vus, ro.charbon])
	var sans := 0
	var graine: int = c.monde.alea.seed
	for i in 60:
		var alea := RandomNumberGenerator.new()
		alea.seed = hash([graine + i, "charbon"])
		sans += int(alea.randi() % Age5.CHARBON_SANS == 0)
	check("certaines terres n'en ont pas", sans > 3 and sans < 30, "%d sur 60" % sans)
	# Les champs.
	var champ := {"n": 9001, "type": "parcelles", "fertile": true, "pos": site + Vector2(500, 500)}
	var r0: float = v.recolte(champ)
	apprendre(["5A4"])
	check("rotation des cultures : récolte + 25 %", pres(v.recolte(champ), r0 * 1.25), "%.1f → %.1f" % [r0, v.recolte(champ)])
	c._parti = true


## Ce que répond le jeu quand on bâtit là, comme si tout était à portée.
func _refus_du_sol(q: Vector2) -> String:
	return v.refus("banque", v.caler(q))


# --- Les manufactures ---------------------------------------------------------------------------------------------

func _ateliers() -> void:
	var site: Vector2 = c.monde.site
	apprendre(["4A1", "4A3", "4A4"])
	var ec := poser("echoppe", site, 18.0)
	check("sans évolution, l'atelier reste un atelier : deux artisans, à leur rythme", v.infos(ec).nom == "Atelier" and v.par_atelier(ec) == 2 and v.rendement(ec) == 1.0 and not v.grand(ec), "%s %d" % [v.infos(ec).nom, v.par_atelier(ec)])
	check("la manufacture de tissus demande la Production manufacturière", v.verrou("manufacture_tissus") == "Demande : Production manufacturière", v.verrou("manufacture_tissus"))
	apprendre(["5A2"])
	check("les Mécanismes : les ateliers font moitié plus", v.rendement(ec) == 1.5 and v.infos(ec).nom == "Atelier", str(v.rendement(ec)))
	apprendre(["5A3"])
	await images(3)
	check("avec la Production manufacturière, l'atelier devient Manufacture royale", v.infos(ec).nom == "Manufacture royale" and "AGE05_MANUFACTURE" in modele(ec).resource_path and not "TISSUS" in modele(ec).resource_path, modele(ec).resource_path)
	v.acquis.erase("5A2")
	check("dix ouvriers y font comme vingt artisans", v.par_atelier(ec) == 10 and v.rendement(ec) * v.par_atelier(ec) == 20.0, "%d × %.1f" % [v.par_atelier(ec), v.rendement(ec)])
	v.acquis["5A2"] = true
	peuple(16)
	riche(5000)
	c.gens.stock.bien = 0
	check("elle garde 500 biens, au lieu de 100", v.garde("bien") == 500 and v.garde("livre") == 100, str(v.garde("bien")))
	c.gens.employer(g.slice(0, 12), ec)
	attendre(func(): return g.slice(0, 12).filter(func(p): return p.dedans()).size() >= 10, 90.0)
	var au_travail: Array = g.slice(0, 12).filter(func(p): return p.dedans())
	check("dix au plus y travaillent, à l'intérieur", au_travail.size() == 10 and c.gens.occupes(ec.n, "fabriquer") == 10, "%d %d" % [au_travail.size(), c.gens.occupes(ec.n, "fabriquer")])
	await images(3)
	check("on ne les voit plus dehors", au_travail.all(func(p): return not c.dessin._figures[p.n].visible) if "_figures" in c.dessin else true)
	var bien0: int = c.gens.stock.bien
	var bois0: int = c.gens.stock.bois
	c.avancer(60.0)
	var faits: int = c.gens.stock.bien - bien0
	check("en une minute : trois fois ce que font dix artisans, matières comptées", pres(faits, 120.0, 2.0) and bois0 - c.gens.stock.bois == faits * 5, "%d biens, %d bois" % [faits, bois0 - c.gens.stock.bois])
	c.gens.arreter(g)
	c.avancer(1.0)
	check("arrêtés, ils ressortent", g.all(func(p): return not p.dedans()))
	# Les tissus.
	var ti := poser("manufacture_tissus", site, 24.0)
	riche(1000)
	c.gens.stock.tissu = 0
	check("la manufacture de tissus : dix places, 10 de nourriture par tissu", v.par_atelier(ti) == 10 and Village.objet_de(ti.type) == "tissu" and Village.matieres(ti.type) == {"nourriture": 10})
	c.gens.employer(g.slice(0, 4), ti)
	attendre(func(): return c.gens.stock.tissu >= 4, 90.0)
	c.gens.arreter(g)
	check("elle fait des tissus avec le lin et la laine", c.gens.stock.tissu >= 4 and c.gens.stock.nourriture <= 1000 - 40, str(c.gens.stock))
	var avant: float = v.rendement(ti)
	check("les Métiers à tisser se cherchent là", v.empeche(ti, "5B3") == "" or v.empeche(ti, "5B3").begins_with("Il manque"), v.empeche(ti, "5B3"))
	apprendre(["5B3"])
	check("ils doublent les tissus, pas les biens", v.rendement(ti) == avant * 2.0 and v.rendement(ec) == 3.0, "%.1f %.1f" % [v.rendement(ti), v.rendement(ec)])
	c.gens.stock.nourriture = 5
	check("sans lin ni laine, elle attend", v.manque_atelier(ti) == "du lin et de la laine", v.manque_atelier(ti))
	var m := poser("marche", site, 20.0)
	riche(1000)
	check("les tissus se vendent au marché", v.cite.refuse(m, "tissu", false) == "" and v.cite.prix_vente("tissu") > 0 and v.cite.lot("tissu") == 10, "%s %d" % [v.cite.refuse(m, "tissu", false), v.cite.prix_vente("tissu")])
	c._parti = true


# --- L'explorateur, les navires, les galions ---------------------------------------------------------------------------

func _mers() -> void:
	var ci = v.cite
	var s: Dictionary = c.gens.stock
	apprendre(["4A4", "4C1", "4A2"])
	var na := naval()
	await images(3)
	check("le chantier naval est un Grand arsenal naval", v.infos(na).nom == "Grand arsenal naval" and "AGE05_ARSENAL_NAVAL" in modele(na).resource_path, modele(na).resource_path)
	check("l'explorateur demande la Cartographie", v.empeche(t, "explorateur") == "Demande : Cartographie", v.empeche(t, "explorateur"))
	apprendre(["5B1"])
	riche(1000)
	check("il part de l'hôtel de ville, pour 200 de nourriture et 150 bois ou pièces", v.lancer(t, "explorateur") and s.nourriture == 800 and s["or"] == 850, str(s))
	check("un seul à la fois", v.empeche(t, "explorateur") == "Un explorateur est déjà parti", v.empeche(t, "explorateur"))
	attendre(func(): return not v.royaume.en_route().is_empty(), 60.0)
	var x: Dictionary = v.royaume.en_route()
	await images(3)
	check("on le voit à cheval, sans chariots", c.dessin._convois.has(x.n) and c.dessin._convois[x.n].chars.is_empty() and c.dessin._convois[x.n].marchand.monture != null)
	check("il ne prend pas la place d'une caravane", ci.places() == 0 and x.vers == "valdora")
	attendre(func(): return x.etat == "part", 60.0)
	c.avancer(4.0)
	check("deux fois plus vite qu'un marcheur, ou presque", pres(ci._allure(x), v.allure(x.pos) * 1.9))
	var or0: int = s["or"]
	attendre(func(): return x.etat == "loin", 300.0)
	check("il quitte la carte", x.etat == "loin", x.etat)
	check("son voyage dure moitié moins que celui d'un navire", ci.absence("valdora", false, "explorateur") == ci.absence("valdora", true) * 0.5 and ci.absence("valdora", true) == 4.0 * JOUR, str(ci.absence("valdora", true)))
	attendre(func(): return dit("region").size() > 0, JOUR * 5.0)
	check("il revient avec la région de Valdora, sans pièces, et s'en va", v.royaume.regions == ["valdora"] and dit("region")[0].vers == "valdora" and v.royaume.en_route().is_empty() and s["or"] == or0 and dit("caravane_rentree").is_empty(), "%s %d" % [v.royaume.regions, s["or"] - or0])
	await images(3)
	check("il a disparu de l'écran, et on l'a dit", not c.dessin._convois.has(x.n) and "Valdora" in message(), message())
	check("la suivante est Merakis", v.royaume.prochaine() == "merakis" and v.empeche(t, "explorateur") in ["", "Il manque 200 nourriture."])
	# Les navires.
	var sans: float = ci._allure({"navire": true})
	apprendre(["5D1"])
	check("Navigation : les navires vont moitié plus vite, au loin aussi", pres(ci._allure({"navire": true}), sans * 1.5) and pres(ci.absence("korra", true), float(Age3.VOISINES.korra[2]) * JOUR / 1.5) and ci.absence("korra", false) == float(Age3.VOISINES.korra[2]) * JOUR)
	# Les galions.
	riche(3000)
	check("le galion demande la Construction navale", v.empeche(na, "galion>valdora") == "Demande : Construction navale", v.empeche(na, "galion>valdora"))
	check("qui se cherche au grand arsenal naval", v.empeche(na, "5B2") == "", v.empeche(na, "5B2"))
	apprendre(["5B2"])
	check("un port inconnu se refuse", v.empeche(na, "galion>merakis").begins_with("Port inconnu"), v.empeche(na, "galion>merakis"))
	check("un galion : 800 bois et 600 pièces", v.lancer(na, "galion>valdora") and s.bois == 2200 and s["or"] == 2400, str(s))
	for quoi in ["galion>valdora", "navire>korra", "navire>korra"]:
		v.lancer(na, quoi)
	check("deux galions au plus, et toujours deux navires", v.empeche(na, "galion>valdora").begins_with("2 galions au plus") and v.empeche(na, "navire>korra").begins_with("2 navires au plus"), "%s %s" % [v.empeche(na, "galion>valdora"), v.empeche(na, "navire>korra")])
	attendre(func(): return ci.flotte(na.n, "galion").size() == 1, 200.0)
	var ga: Dictionary = ci.flotte(na.n, "galion")[0]
	await images(3)
	check("on le voit, avec ses trois mâts", c.dessin._convois[ga.n].voiles.size() == 3 and "AGE05_GALION" in c.dessin._convois[ga.n].noeud.get_child(0).mesh.resource_path)
	check("il rapporte trois fois ce qu'un navire gagnerait là", ci.gain("valdora", true, "galion") == ci.gain("valdora", true) * 3 and ci.gain("valdora", true) == 1500, "%d %d" % [ci.gain("valdora", true, "galion"), ci.gain("valdora", true)])
	# Au mouillage : personne ne touche personne.
	attendre(func(): return ci.flotte(na.n).size() == 2 and ci.flotte(na.n, "galion").size() == 2, 700.0)
	for y in ci.caravanes:
		y.etat = "charge"
		y.t = 0.0
	c.avancer(0.1)
	await images(3)
	var lieux: Array = c.dessin._mouillages[na.n]
	var trop_pres := []
	for i in lieux.size():
		for j in i:
			var e: float = c.monde._ecart(c.monde._quille(lieux[i][0], Vector2(sin(lieux[i][1]), cos(lieux[i][1])), lieux[i][2]), c.monde._quille(lieux[j][0], Vector2(sin(lieux[j][1]), cos(lieux[j][1])), lieux[j][2]))
			if e < 4.9:
				trop_pres.append([i, j, e])
	check("à quai, quatre places, à l'écart les unes des autres, sur l'eau", lieux.size() == 4 and lieux.all(func(l): return not l.is_empty() and c.monde.navigable(c.monde.maille(l[0]))) and trop_pres.is_empty(), "%s %s" % [lieux, trop_pres])
	check("chacun a la sienne", range(4).all(func(i): return c.dessin._au_mouillage(ci.flotte(na.n, "galion" if i > 1 else "")[i % 2], i > 1) == lieux[i]))
	# Le voyage.
	dits = []
	ci.caravanes.assign(ci.caravanes.filter(func(y): return y == ga))
	attendre(func(): return ga.etat == "loin", 500.0)
	check("il suit la rivière jusqu'au bord", ga.etat == "loin" and maxf(absf(ga.pos.x), absf(ga.pos.y)) > c.monde.cote * 0.5 - 30.0, "%s %s" % [ga.etat, ga.pos])
	or0 = s["or"]
	var compte: int = co.benefice()
	attendre(func(): return dit("caravane_rentree").size() > 0, JOUR * 6.0)
	check("il rapporte 4 500 pièces, comptées comme du commerce", s["or"] - or0 >= 4500 and dit("caravane_rentree")[0]["or"] == 4500 and co.benefice() - compte >= 4000, "%d %d" % [s["or"] - or0, co.benefice() - compte])
	c._parti = true


# --- L'intendance et la banque -------------------------------------------------------------------------------------------

func _tresor() -> void:
	var site: Vector2 = c.monde.site
	var ci = v.cite
	var s: Dictionary = c.gens.stock
	poser("grenier", site, 20.0)
	poser("marche", site, 20.0)
	check("l'intendance demande l'Administration", v.verrou("intendance") == "Demande : Administration", v.verrou("intendance"))
	check("la banque ne demande rien", v.verrou("banque") == "", v.verrou("banque"))
	apprendre(["3B2"])
	for b in v.finis("civique"):
		v.retirer(b)
	check("sans bâtiment civique ni intendance, pas d'impôt", not ci.percoit())
	# Les chantiers : un par zone, puis trois.
	z._pousse = -1.0e9
	zone("residentielle", 8, 60)
	riche(9000)
	var neufs := func() -> int: return v.batiments.values().filter(func(b): return b.type == "logis").size()
	z._pousse = 0.0
	attendre(func(): return neufs.call() > 0, 60.0, 0.25)
	var un: int = neufs.call()
	apprendre(["5C1"])
	z._pousse = 0.0
	attendre(func(): return neufs.call() > un, 60.0, 0.25)
	check("Administration : trois bâtiments sortent de terre à la fois au lieu d'un", un == 1 and neufs.call() == un + 3, "%d puis %d" % [un, neufs.call()])
	z._pousse = -1.0e9
	var i := poser("intendance", site, 24.0)
	check("une intendance suffit pour l'impôt", ci.percoit() and v.en_service(i))
	peuple(20)
	c.avancer(1.0)
	var impot: float = ci.impots()
	check("la Fiscalité se cherche à l'intendance", v.empeche(i, "5C2") == "" or v.empeche(i, "5C2").begins_with("Il manque"), v.empeche(i, "5C2"))
	apprendre(["5C2"])
	check("impôts + 50 %", impot > 0.0 and pres(ci.impots(), impot * 1.5), "%.1f → %.1f" % [impot, ci.impots()])
	# La banque.
	var ba := poser("banque", site, 26.0)
	var ro = v.royaume
	riche(100)
	check("sans la Banque et le crédit, elle ne prête pas", not ro.emprunter(ba) and ro.refuse_emprunt(ba) == "Demande : Banque et crédit", ro.refuse_emprunt(ba))
	apprendre(["5C3"])
	co._comptes = [1200, 0, 0, 0, 0]
	co._midi = JOUR * 0.999
	var par_jour: float = ci.impots() + 1200.0 / 5.0
	check("elle prête trois mois de revenus : trois jours d'impôt et de commerce", absf(ro.offre() - par_jour * 3.0) <= 8.0 or ro.offre() == Age5.EMPRUNT_MIN and par_jour * 3.0 < 300.0, "%d pour %.0f par jour" % [ro.offre(), par_jour])
	co._comptes = [3000, 0, 0, 0, 0]
	var prete: int = ro.offre()
	check("tout de suite, et un dixième de plus à rendre", prete > 1500 and ro.emprunter(ba) and s["or"] == 100 + prete and ro.du == ceili(prete * 1.1), "%d %d %d" % [prete, s["or"], ro.du])
	check("ce n'est pas du commerce", co.benefice() == 3000)
	check("un seul emprunt à la fois", not ro.emprunter(ba) and "à rendre" in ro.refuse_emprunt(ba), ro.refuse_emprunt(ba))
	c.commandes.choisir([])
	c.commandes.objet = {"genre": "batiment", "n": ba.n}
	await images(3)
	check("la fiche dit ce qui reste à rendre", "à rendre" in c.hud._etat_batiment(ba), c.hud._etat_batiment(ba))
	var du: int = ro.du
	c._time = 0.0
	ci._impot = 0.0
	for b in v.finis("intendance"):
		b.route = false                     # plus d'impôt : on ne voit que ce que l'on rend
	z.part = 0.0
	s["or"] = 5000
	ro.avancer(JOUR * 3.0)
	check("la moitié est rendue en trois jours, prise dans la caisse", absi(ro.du - du / 2) <= 2 and s["or"] == 5000 - (du - ro.du), "%d sur %d, caisse %d" % [ro.du, du, s["or"]])
	s["or"] = 0
	var reste: int = ro.du
	ro.avancer(JOUR)
	check("caisse vide : rien ne part, rien ne devient négatif", ro.du == reste and s["or"] == 0)
	s["or"] = 5000
	ro.avancer(JOUR * 3.0)
	check("ce qui est dû finit rendu, au nombre près", ro.du == 0 and s["or"] == 5000 - reste and dit("emprunt_rendu").size() == 1, "%d %d" % [ro.du, s["or"]])
	check("et elle prête de nouveau", ro.refuse_emprunt(ba) == "", ro.refuse_emprunt(ba))
	c._parti = true


# --- Les immeubles -------------------------------------------------------------------------------------------------------

func _immeubles() -> void:
	poser("grenier", c.monde.site, 20.0)
	poser("marche", c.monde.site, 20.0)
	peuple(18)
	apprendre(["4A4"])
	z._pousse = -1.0e9
	var logis: Array = loger(g.slice(0, 4), "residentielle", zone("residentielle", 4))
	var fermes: Array = loger(g.slice(4, 6), "agricole", zone("agricole", 2))
	await renaitre()
	_tenir()
	z._pousse = -1.0e9
	garnir()
	var place0: int = z.famille_max(logis[0])
	var ferme0: int = z.famille_max(fermes[0])
	# Trois rues à la fois avec l'Administration : ici, quatre rues d'une maison.
	var r = v.rues
	r.reste.residentielle = logis.map(func(b): return [b.n])
	r.pas.residentielle *= 0.5        # deux fournées au lieu d'une, dans le même temps
	r.total = r.reste.values().reduce(func(n, l): return n + l.size(), 0)
	r._t.clear()
	r._ensemble.clear()
	garnir()
	r.avancer(0.1)
	check("sans l'Administration, une rue à la fois dans chaque zone", r.chantiers().size() == 1 + r.reste.agricole[0].size(), "%d %s" % [r.chantiers().size(), r.reste])
	r._t.clear()
	r._ensemble.clear()
	apprendre(["5C1"])
	garnir()
	r.avancer(0.1)
	check("avec elle, trois", r.chantiers().size() == 3 + r.reste.agricole.slice(0, 3).reduce(func(k, y): return k + y.size(), 0), "%d %s" % [r.chantiers().size(), r.reste])
	attendre(func(): garnir(); return not r.en_cours(), JOUR * 5.0, 2.0)
	await images(3)
	check("toutes sont refaites, sans immeuble encore", logis.all(func(b): return b.get("refait", 0) == 5 and "LOGIS_ETAGE" in modele(b).resource_path) and z.famille_max(logis[0]) == place0, modele(logis[0]).resource_path)
	var loge0: int = v.neuf("maison").loge
	apprendre(["5D2"])
	await images(4)
	check("Immeubles de brique : une moitié d'habitants en plus sur la même place", z.famille_max(logis[0]) == int(place0 * 1.5), "%d → %d" % [place0, z.famille_max(logis[0])])
	check("les maisons déjà refaites prennent un étage de brique", logis.all(func(b): return "AGE05_LOGIS_IMMEUBLE" in modele(b).resource_path), modele(logis[0]).resource_path)
	check("pas les fermes", z.famille_max(fermes[0]) == ferme0 and "FERMETTE" in modele(fermes[0]).resource_path)
	var libre: int = v.logements()
	var neuve := poser("maison", c.monde.site, 16.0)
	await images(3)
	check("une maison neuve est un immeuble : 45 personnes au lieu de 30", loge0 == 30 and v.infos(neuve).loge == 45 and v.logements() == libre + 45 and "AGE05_MAISON_IMMEUBLE" in modele(neuve).resource_path and "45" in v.infos(neuve).sert, "%d %s" % [v.infos(neuve).loge, v.infos(neuve).sert])
	for b in logis:
		b.membres = float(place0)
	attendre(func(): garnir(); return logis.any(func(b): return b.membres > place0 + 0.5), JOUR * 3.0, 2.0)
	check("les familles grandissent au-delà de l'ancienne limite", logis.any(func(b): return b.membres > place0), "%s %d" % [logis.map(func(b): return snappedf(b.membres, 0.1)), place0])
	c._parti = true


# --- L'écran --------------------------------------------------------------------------------------------------------------

func _menus() -> void:
	riche(9000)
	c.commandes.choisir([g[0], g[1]])
	await images(3)
	check("« Bâtir » s'ouvre à la page des manufactures", Age5.MENU[0][1].all(func(x): return case_de(x) != null))
	await appuyer(case_de("intendance"))
	check("un bâtiment pas encore ouvert : refusé, on dit pourquoi", c.commandes.pose == "" and "Administration" in message(), message())
	await appuyer(case_de("banque"))
	check("la banque se pose", c.commandes.pose == "banque", c.commandes.pose)
	await touche(KEY_ESCAPE)
	es.completer()
	check("la ville complète a tout ce que l'Âge V propose", es.manques.is_empty() and Age5.EVOS.keys().all(v.sait) and Age5.BATS.keys().all(func(x): return not v.actifs(x).is_empty()), str(es.manques))
	riche(9000)
	_noter()
	c.commandes.choisir([])
	for x in [["metallurgie", "Fonderie royale", "deux fois plus de fer"], ["echoppe", "Manufacture royale", "sur 10 au travail"], ["manufacture_tissus", "Manufacture de tissus", "nourriture"], ["chantier_naval", "Grand arsenal naval", "galion"], ["intendance", "Intendance", "chantiers à la fois"], ["banque", "Banque", "Elle en prête"]]:
		var b: Dictionary = v.actifs(x[0])[0]
		c.commandes.objet = {"genre": "batiment", "n": b.n}
		await images(3)
		check("%s : son titre et ce qu'il fait" % x[1], c.hud._titre.text == x[1] and x[2] in c.hud._etat_batiment(b), "%s | %s" % [c.hud._titre.text, c.hud._etat_batiment(b)])
	c.commandes.objet = {"genre": "batiment", "n": v.actifs("chantier_naval")[0].n}
	await images(3)
	check("trois navires et trois galions au choix", Age3.VOISINES.keys().all(func(x): return case_de("navire>" + x) != null) and Age5.LOINTAINES.keys().all(func(x): return case_de("galion>" + x) != null))
	await appuyer(case_de("galion>valdora"))
	check("un port inconnu : on dit qu'il faut un explorateur", "explorateur" in message(), message())
	await touche(KEY_H)
	await images(3)
	await appuyer(case_de("explorateur"))
	check("l'explorateur se demande à l'hôtel de ville", t.file.any(func(e): return e.quoi == "explorateur"), str(t.file))
	c.commandes.objet = {"genre": "batiment", "n": v.actifs("banque")[0].n}
	await images(3)
	var avant: int = c.gens.stock["or"]
	await appuyer(c.hud.ordres._toutes.filter(func(e): return e.code == "emprunt")[0].bouton)
	check("un clic emprunte", v.royaume.du > 0 and c.gens.stock["or"] > avant and "La banque vous prête" in message(), message())
	# L'arbre et la Gestion.
	c.commandes.objet = {}
	await touche(KEY_T)
	await images(4)
	var cartes: Array = c.hud.arbre.find_children("*", "PanelContainer", true, false).filter(func(p): return p.has_meta("nom"))
	check("l'arbre commence par les douze évolutions de l'Âge V, toutes acquises", cartes.slice(0, 12).all(func(p): return Age5.EVOS.values().any(func(e): return e[0] == p.get_meta("nom")) and p.get_meta("etat") == "acquis"), str(cartes.slice(0, 12).map(func(p): return [p.get_meta("nom"), p.get_meta("etat")])))
	await touche(KEY_ESCAPE)
	c.gestion.ouvrir("evolutions")
	await images(4)
	var volet := str(c.gestion.detail())
	check("Gestion : les évolutions des cinq âges, sur 76", ["acquises sur 76", "Âge V, par branche", "Âge IV, par branche", "Âge I, par branche"].all(func(m): return m in volet), volet.left(300))
	c.gestion.choisir("logement")
	await images(3)
	check("l'emprunt se lit avec l'impôt", "La banque attend encore" in str(c.gestion.detail()), str(c.gestion.detail()).left(400))
	check("la pierre s'y appelle fer", c.gestion.reserves().any(func(r): return "Fer" in str(r)) and not c.gestion.reserves().any(func(r): return "Pierre" in str(r)), str(c.gestion.reserves()).left(300))
	c.gestion.fermer()
	await images(3)
	c.hud.aide.ouvrir()
	await images(2)
	check("l'aide dit l'explorateur, les galions et l'emprunt, avec les mots de l'âge", ["Banque et terres lointaines", "Clic sur l'hôtel de ville, puis Explorateur", "puis un galion", "puis Emprunter"].all(func(m): return m in textes(c.hud.aide)))
	c.hud.aide.fermer()
	for f in [Vector2i(1024, 576), Vector2i(1920, 1080)]:
		root.size = f
		c.commandes.objet = {}
		c.commandes.choisir([g[0], g[1]])
		await images(4)
		check("à %d × %d, les cases de « Bâtir » restent dans l'écran" % [f.x, f.y], case_de("banque") != null and c.hud.ordres.cases.all(func(e): return root.get_visible_rect().encloses(e.bouton.get_global_rect().grow(-2.0))))
	c._parti = true


# --- La sauvegarde ------------------------------------------------------------------------------------------------------------

func _etat5() -> Dictionary:
	var ro = v.royaume
	return {"age": v.age, "sait": v.acquis.keys(), "noms": v.batiments.values().map(func(b): return v.infos(b).nom), "stock": c.gens.stock.values(), "charbon": ro.charbon, "regions": ro.regions, "du": ro.du, "par_jour": ro.par_jour(),
		"convois": v.cite.caravanes.map(func(x): return [x.vers, x.navire, x.genre, x.etat, x.m]), "dedans": g.map(func(p): return p.dedans()), "logements": v.logements(), "impots": snappedf(v.cite.impots(), 0.01), "rues": [v.rues.faites, v.rues.total, v.rues.chantiers()]}


func _sauver() -> void:
	z._pousse = -1.0e9
	es.completer()
	riche(9000)
	_noter()
	var na: Dictionary = v.actifs("chantier_naval")[0]
	v.royaume.decouvrir("valdora")
	v.lancer(t, "explorateur")
	v.lancer(na, "galion>valdora")
	v.lancer(na, "navire>korra")
	var ec: Dictionary = v.actifs("echoppe")[0]
	var libres: Array = g.filter(func(p): return p.arme == "" and p.habitant == 0).slice(0, 6)
	c.gens.employer(libres, ec)
	attendre(func(): return v.cite.caravanes.size() == 3 and libres.any(func(p): return p.dedans()), 400.0)
	v.royaume.emprunter(v.actifs("banque")[0])
	c.avancer(5.0)
	var avant := _etat5()
	check("de quoi garder : un galion, un navire, un explorateur, un emprunt, du charbon, des ouvriers", avant.convois.map(func(x): return x[2]).has("galion") and avant.convois.map(func(x): return x[2]).has("explorateur") and avant.du > 0 and avant.charbon.size() > 0 and avant.dedans.has(true) and "Fonderie royale" in avant.noms, str(avant).left(500))
	c.enregistrer()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Fichier.chemin))
	await ouvrir({"action": "reprendre"})
	_noter()
	_reprendre()
	var apres := _etat5()
	var faux := avant.keys().filter(func(x): return str(avant[x]) != str(apres[x]))
	check("tout revient", faux.is_empty(), str(faux.map(func(x): return [x, avant[x], apres[x]])).left(900))
	await images(3)
	check("et se redessine : charbon, minerai, galion, explorateur à cheval", c.dessin._veines.size() == avant.charbon.size() and v.cite.caravanes.all(func(x): return c.dessin._convois.has(x.n)) and c.dessin._convois.values().any(func(o): return o.get("voiles", []).size() == 3) and c.dessin._convois.values().any(func(o): return o.has("marchand") and o.marchand.monture != null))
	check("le fer reste du fer", Village.fer and Village.nom_res("pierre") == "fer")
	# Une partie de la version 16 : l'Âge V sans ses évolutions.
	d.version = 16
	d.village.erase("royaume")
	d.village.rues.erase("ensemble")
	d.village.cite.cours.erase("tissu")
	d.village.cite.caravanes = d.village.cite.caravanes.filter(func(x): return x.genre == "")
	for x in d.village.cite.caravanes:
		x.erase("genre")
	d.village.acquis = d.village.acquis.filter(func(x): return not x.begins_with("5"))
	d.village.batiments = d.village.batiments.filter(func(x): return not Age5.BATS.has(x.type))
	for x in d.gens:
		if x.ordre.get("type", "") == "fabriquer":
			x.ordre = {}
	var f := FileAccess.open(Fichier.chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	await ouvrir({"action": "reprendre"})
	_noter()
	_reprendre()
	check("une partie de la version 16 se rouvre, sans charbon ni emprunt", v.age == 5 and v.royaume.charbon.is_empty() and v.royaume.du == 0 and v.royaume.regions.is_empty() and v.cite.cours.tissu == 1.0 and v.cite.caravanes.all(func(x): return x.genre == ""), str(v.cite.caravanes).left(200))
	check("ses bâtiments ont le nom de leur forme sans évolution", "Forge" in v.batiments.values().map(func(b): return v.infos(b).nom) and "Atelier" in v.batiments.values().map(func(b): return v.infos(b).nom))
	c.avancer(5.0)
	apprendre(["5A1"])
	check("et les Sciences y marquent le charbon", v.royaume.charbon.size() > 0)
	c._parti = true
