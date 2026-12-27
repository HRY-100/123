extends "res://outils/tests/test_age1.gd"
## Le passage à l'Âge II : la recherche et ses conditions, les trois voies, les descendants, les
## bâtiments qui changent de forme, l'écran, la sauvegarde. En cinq parties, à lancer en même temps :
## godot --headless --path . -s res://outils/tests/test_age2.gd -- texte|recherche|voies|ecran|garder
## Sans nom : toutes, l'une après l'autre. Écrit dans user://essai_age2_*.json.

const Age2 := preload("res://bench/ages/age2.gd")
const Kit := preload("res://bench/ui/kit.gd")
const Menu := preload("res://bench/ui/menu_accueil.gd")
const Dessin := preload("res://bench/ages/dessin.gd")
const Passage := preload("res://bench/ages/passage.gd")


func _tout() -> void:
	var a := OS.get_cmdline_user_args()
	var parties: Array = Array(a) if not a.is_empty() else ["texte", "recherche", "voies", "ecran", "garder"]
	Fichier.chemin = "user://essai_age2_%s.json" % parties[0]
	Preferences.chemin = "user://essai_age2.cfg"
	for p in parties:
		print("--- ", p)
		if p != "texte":
			await _nouveau()
		await call("_" + p)
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


## Garde-manger, abri et voie choisie : l'Âge II peut se rechercher.
func preparer_passage(voie := "agricole") -> void:
	savoir(["A1", "A2", "A3", "A4", "C1", "C2", "B1", "B2", "B3"])
	var site: Vector2 = c.monde.site
	poser("garde_manger", site, 16.0)
	poser("abri", site, 14.0)
	if voie != "pastorale":
		savoir(["C3"])
		poser("parcelles", c.monde.fertiles[0].pos)
	if voie != "agricole":
		savoir(["D1"])
		var enc := poser("enclos", site, 22.0)
		var fe := poser("ferme", enc.pos, 14.0)
		for a in c.monde.animaux.filter(func(x): return x.espece == "chevre").slice(0, 2):
			a.dom = 999.0
			v.parquer(a, fe)


## Laisse passer l'écran du passage.
func laisser_passer() -> void:
	await images(3)
	var t := Time.get_ticks_msec()
	Engine.time_scale = PRESSE
	while (c.passage != null or c._a_passer) and Time.get_ticks_msec() - t < 20000:
		await process_frame
	Engine.time_scale = 1.0
	await images(4)


# --- Le document ----------------------------------------------------------------------------------

func _texte() -> void:
	var doc := FileAccess.get_file_as_string(ARBRE)
	var un := doc.get_slice("## Âge I :", 1).get_slice("\n## ", 0)
	var deux := doc.get_slice("## Âge II :", 1).get_slice("\n## ", 0)
	check("la recherche : 8 unités, 3 jours, à la grande tente", un.contains("**Recherche de passage :** 8 unités, 3 jours, à : Grande tente communautaire.") and Age2.UNITES == 8 and Age2.JOURS == 3.0)
	check("son prix : 400 nourriture et 400 bois", Age2.prix() == {"nourriture": 400, "bois": 400}, str(Age2.prix()))
	var faux := []
	for type in ["tente", "parcelles", "ferme"]:   # le reste de l'Âge II : test_village.gd
		var f: Dictionary = Age2.FORMES[type]
		if not deux.contains("| %s | %s (I) | %s | %s |" % [f.nom, Age.BATS[type].nom, f.demande2.substr(1) if f.demande2 != "" else "rien", f.sert]):
			faux.append(type)
	check("les trois bâtiments qui changent de forme", faux.is_empty() and deux.count("(I) |") == 3, "%s %d" % [faux, deux.count("(I) |")])
	check("les dates d'entrée", doc.contains("| I Préhistoire | %s |" % Age2.DATES[1]) and doc.contains("| II Néolithique | %s |" % Age2.DATES[2]) and Age2.ANNEES[1] == -12000 and Age2.ANNEES[2] == -8000)
	check("la voie donne ses évolutions", deux.contains("La voie choisie à l'Âge I donne déjà A1 (agricole), A2 (pastorale) ou les deux (mixte)."))
	check("chaque modèle existe", Age2.FORMES.values().all(func(f): return not f.has("modele") or ResourceLoader.exists(Dessin._chemin(f.modele))) and ResourceLoader.exists(Dessin._chemin(Age2.FORMES.ferme.modele + "_OS")))
	var icones: Dictionary = load("res://bench/ui_fx.gd").ICON_PATHS
	check("chaque icône existe", Age2.EVOS.values().all(func(e): return icones.has(e[5])) and Age2.FORMES.values().all(func(f): return not f.has("icone") or icones.has(f.icone)))
	var accueil: Dictionary = load("res://bench/accueil/accueil.gd").DECORS
	var paysages: Dictionary = load("res://bench/accueil/ages/paysage.gd").PLANCHES
	check("chaque âge jouable a son écran d'accueil", range(1, Fichier.AGES + 1).all(func(n): return accueil.has(n) and load(accueil[n]) != null and load(accueil[n]).can_instantiate() and paysages[n].all(func(i): return i == "" or ResourceLoader.exists("res://bench/accueil/ages/images/" + i))))
	check("trente prénoms pour chaque sexe, tous différents", Age2.RACINES.size() == 30 and Age2.RACINES.all(func(r): return Age2.RACINES.count(r) == 1))
	check("d'Aro, de Kia", Passage.de("Aro") == "d'Aro" and Passage.de("Ila") == "d'Ila" and Passage.de("Kia") == "de Kia")


# --- La recherche -----------------------------------------------------------------------------------

func _recherche() -> void:
	var tente: Dictionary = v.batiments[0]
	riche()
	check("au départ : refusé, avec la première condition qui manque", not v.lancer(tente, Age2.PASSAGE) and v.empeche(tente, Age2.PASSAGE).begins_with("Il manque : ") and "garde-manger" in v.empeche(tente, Age2.PASSAGE), v.empeche(tente, Age2.PASSAGE))
	await touche(KEY_H)
	await images(3)
	check("la case est là, grisée", case_de(Age2.PASSAGE) != null and case_de(Age2.PASSAGE).modulate.a < 0.6)
	await appuyer(case_de(Age2.PASSAGE))
	check("un clic dit ce qui manque", "garde-manger" in message(), message())
	preparer_passage()
	var par: Dictionary = v.finis("parcelles")[0]
	check("tout est prêt", v.pret_a_passer() and v.attend_passage() == "", v.attend_passage())
	riche(399)
	check("il faut 400 de chaque", not v.lancer(tente, Age2.PASSAGE) and v.empeche(tente, Age2.PASSAGE).begins_with("Il manque 1 nourriture et 1 bois"), v.empeche(tente, Age2.PASSAGE))
	riche(500)
	await images(3)
	check("la case s'allume, avec son prix", case_de(Age2.PASSAGE).modulate.a == 1.0 and "400 nourriture, 400 bois · 6 min" in case_de(Age2.PASSAGE).tooltip_text, case_de(Age2.PASSAGE).tooltip_text)
	await appuyer(case_de(Age2.PASSAGE))
	check("un clic la lance et la paie", v.en_recherche(Age2.PASSAGE) and c.gens.stock.nourriture == 100 and c.gens.stock.bois == 100, str(c.gens.stock))
	check("une seule à la fois", v.empeche(tente, Age2.PASSAGE) == "Recherche en cours")
	c.avancer(60.0)
	check("au bout d'une demi-journée : un sixième", absf(v.avance(Age2.PASSAGE) - 1.0 / 6.0) < 0.01, "%.3f" % v.avance(Age2.PASSAGE))
	# Une condition tombe : elle attend ; la condition revient : elle reprend.
	v.retirer(par)
	c.avancer(50.0)
	await images(3)
	check("parcelles perdues : la recherche attend et dit pourquoi", absf(v.avance(Age2.PASSAGE) - 1.0 / 6.0) < 0.01 and v.attend(tente) == "une voie, les champs ou l'élevage", v.attend(tente))
	check("la fiche le dit aussi", c.hud._contenu.find_children("*", "Label", true, false).any(func(l): return "attend : une voie" in l.text))
	poser("parcelles", c.monde.fertiles[0].pos)
	c.avancer(60.0)
	check("de nouvelles parcelles : elle reprend où elle en était", absf(v.avance(Age2.PASSAGE) - 2.0 / 6.0) < 0.01, "%.3f" % v.avance(Age2.PASSAGE))
	c.gens.stock.nourriture = 0
	c.gens.stock.bois = 0
	v.annuler(tente, 0)
	check("annulée : tout est rendu", c.gens.stock.nourriture == 400 and c.gens.stock.bois == 400 and not v.en_recherche(Age2.PASSAGE), str(c.gens.stock))
	savoir(["A5"])
	v.lancer(tente, Age2.PASSAGE)
	c.avancer(268.0)
	var tot: int = v.age
	c.avancer(3.0)
	check("avec la Transmission des savoirs : 4 min 30", tot == 1 and v.age == 2, "%d %d" % [tot, v.age])
	check("et l'on ne la cherche plus : la suivante mène à l'Âge III", v.nom(Age2.PASSAGE) == "Passage à l'Âge III" and v.empeche(tente, Age2.PASSAGE).begins_with("Il manque : ") and not v.lancer(tente, Age2.PASSAGE), v.empeche(tente, Age2.PASSAGE))
	c._parti = true


# --- Les trois voies ----------------------------------------------------------------------------------

func _voies() -> void:
	var attendu := {"agricole": [true, false], "pastorale": [false, true], "mixte": [true, true]}
	for voie in attendu:
		if voie != "agricole":
			await _nouveau()
		preparer_passage(voie)
		var bon: Dictionary = v.finis("parcelles")[0] if voie != "pastorale" else {}
		var avant := [v.recolte(bon) if not bon.is_empty() else 0.0, v.rendement_ferme(v.finis("ferme")[0], 1) if voie != "agricole" else []]
		var savait: Array = v.acquis.keys()
		var places: Array = v.batiments.values().map(func(b): return [b.n, b.type, b.pos])
		var qui: Array = g.map(func(p): return [p.nom, p.pos, p.femme])
		c.gens.recolter([g[0], g[1]], proche("arbre"))
		g[2].charge = 7
		g[2].porte = "arbre"
		g[3].vie = 11
		var loge: int = v.logements()
		var stock: Dictionary = c.gens.stock.duplicate()
		v._passer()
		check("%s : Agriculture et Domestication animale" % voie, [v.sait("2A1"), v.sait("2A2")] == attendu[voie] and savait.all(v.sait) and v.combien_acquises() == savait.size() + attendu[voie].count(true))
		check("%s : les mêmes bâtiments, aux mêmes places" % voie, v.batiments.values().map(func(b): return [b.n, b.type, b.pos]) == places and v.logements() == loge and c.gens.stock == stock)
		check("%s : leurs nouveaux noms" % voie, [v.forme("tente").nom, v.forme("parcelles").nom, v.forme("ferme").nom] == ["Maison communautaire", "Champ" if attendu[voie][0] else "Parcelles agricoles primitives", "Enclos d'élevage" if attendu[voie][1] else "Ferme d'élevage primitive"])
		if attendu[voie][0]:
			check("%s : deux fois la récolte d'une parcelle" % voie, v.recolte(bon) == avant[0] * 2.0, "%s %s" % [avant[0], v.recolte(bon)])
		if attendu[voie][1]:
			var r: Array = v.rendement_ferme(v.finis("ferme")[0], 1)
			check("%s : deux fois plus de nourriture par bête, même fourrage" % voie, r[0] == avant[1][0] * 2.0 and r[0] > 0.0 and r[1] == avant[1][1], "%s %s" % [avant[1], r])
		check("%s : chacun a un descendant, au même endroit" % voie, g.size() == 8 and range(8).all(func(k): return g[k].ancetre == qui[k][0] and g[k].nom != qui[k][0] and g[k].pos == qui[k][1]))
		check("%s : quatre femmes, quatre hommes, prénoms différents" % voie, g.filter(func(p): return p.femme).size() == 4 and g.all(func(p): return g.filter(func(q): return q.nom == p.nom).size() == 1), noms(g))
		check("%s : même travail, même charge, en bonne santé" % voie, g[0].ordre.get("type", "") == "recolter" and g[2].charge == 7 and g[3].vie == Gens.VIE)
		await laisser_passer()
	# On peut bâtir la nouvelle forme directement, et le village grandit encore.
	riche()
	var neuf: Dictionary = v.fonder("parcelles", endroit("parcelles", c.monde.fertiles[1].pos))
	v.routes.desservir(neuf)
	v.batir(neuf, 1, 10000.0)
	await images(3)
	check("un champ se bâtit directement", v.infos(neuf).nom == "Champ" and c.dessin._batis[neuf.n].epi.multimesh.instance_count == 14 * 17)
	c.hud.nouvel_age.fermer()
	riche()
	v.lancer(v.batiments[0], "personne")
	c.avancer(30.0)
	check("une nouvelle venue n'a pas d'ancêtre au camp", g.size() == 9 and g[8].ancetre == "" and g[8].nom.ends_with("ila"), noms(g))
	var tous := {}
	while g.size() < 60:
		c.gens._nouvelle()
	for p in g:
		tous[p.nom] = true
	check("soixante prénoms différents", tous.size() == 60, str(tous.size()))
	check("au-delà de soixante, c'est la place qui manque", v.empeche(v.batiments[0], "personne") == "Il n'y a plus de place : bâtissez une maison", v.empeche(v.batiments[0], "personne"))
	c._parti = true


# --- L'écran --------------------------------------------------------------------------------------------

func _ecran() -> void:
	preparer_passage("mixte")
	c.gens.recolter([g[0], g[1]], proche("arbre"))
	for n in 3:   # Gestion se souvient de ces trois jours
		c.gestion.finir_jour(n + 1)
	await images(3)
	var vieux = c.hud
	var figure = c.dessin._figures[1]
	var fond := Kit.FOND
	riche()
	c.commandes.tente()
	await images(6)
	var fiche: float = c.hud._milieu.size.y
	check("avant : Âge I", Kit.age == 1 and c.hud._camp_titre.text == "Le camp" and c.gestion.groupes()[-1][1] == ["evolutions", "passage"])
	c.gestion.ouvrir("passage")
	await images(3)
	var passer: Array = c.gestion.find_children("*", "Button", true, false).filter(func(b): return "Passer à l'Âge II" in b.text or b.find_children("*", "Label", true, false).any(func(l): return "Passer à l'Âge II" in l.text))
	check("Gestion propose aussi le passage", passer.size() == 1, str(passer.size()))
	passer[0].pressed.emit()
	check("et le lance", v.en_recherche(Age2.PASSAGE))
	c.gestion.fermer()
	await images(3)
	c.avancer(361.0)
	var temps: float = c._time
	c.pause = false
	c._fx.reduce = false      # la vraie mise en scène
	await images(4)
	check("l'écran du passage couvre le jeu et arrête le temps", c.passage != null and c.arrete())
	await create_timer(1.6).timeout
	var date: Array = c.passage.find_children("*", "Label", true, false).filter(func(l): return "av. J.-C." in l.text) if c.passage else []
	check("la date court", date.size() == 1 and date[0].text != Age2.DATES[1] and date[0].text != Age2.DATES[2], date[0].text if not date.is_empty() else "")
	var debut := Time.get_ticks_msec()
	await touche(KEY_ESCAPE)     # abrège, sans ouvrir le menu
	await laisser_passer()
	check("une touche l'abrège", Time.get_ticks_msec() - debut < 3000, "%d ms" % (Time.get_ticks_msec() - debut))
	c.pause = true
	check("le temps n'a pas avancé pendant l'écran", c._time - temps < 0.6, "%.2f" % (c._time - temps))
	check("les couleurs et la musique sont celles de l'Âge II", Kit.age == 2 and Kit.FOND != fond and root.get_node("Musique").morceau == "age_02_1", root.get_node("Musique").morceau)
	check("l'interface est refaite, une seule fois", not is_instance_valid(vieux) and c._ui_layer.get_children().filter(func(n): return n is Control).size() == 2 and c.hud._camp_titre.text == "Le village" and c.hud._camp_age.text == "Âge II · Néolithique")
	await images(6)
	check("la fiche de ce qui était choisi est refaite à sa taille", c.hud._milieu.visible and c.hud._titre.text == "Maison communautaire" and c.hud._milieu.size.y < fiche + 60.0, "%d %d" % [fiche, c.hud._milieu.size.y])
	check("une fenêtre dit ce qui a changé", c.hud.nouvel_age.visible and not c.hud.pause.visible)
	var dit := "\n".join(c.hud.nouvel_age.find_children("*", "Label", true, false).map(func(l): return l.text))
	check("elle nomme maison, champ, enclos et descendants", ["Âge II · Néolithique", "8 000 av. J.-C.", "maison communautaire", "Vos parcelles sont devenues un champ", "Votre ferme est devenue un enclos d'élevage", "%s descend %s" % [g[0].nom, Passage.de(g[0].ancetre)]].all(func(t): return t in dit), dit)
	await touche(KEY_ESCAPE)
	await images(3)
	check("Échap la ferme", not c.hud.fenetre_ouverte())
	check("des corps neufs, à la même place", c.dessin._figures.size() == 8 and not is_instance_valid(figure) and c.dessin._anneaux.size() == 8 and Vector2(c.dessin._figures[1].position.x, c.dessin._figures[1].position.z).distance_to(g[0].pos) < 0.1)
	var vus: Array = ["tente", "parcelles", "ferme"].map(func(t): return c.dessin._batis[v.finis(t)[0].n].noeud.get_child(-1 if t != "parcelles" else 0))
	check("les trois bâtiments ont leur nouveau modèle", range(3).all(func(k): return vus[k] is MeshInstance3D and vus[k].mesh == c.dessin._maille(Age2.FORMES[["tente", "parcelles", "ferme"][k]].modele)))
	check("le suivi des jours est gardé", c.gestion.ch.serie("nourriture").size() == 4 and c.gestion.ch.actes().size() > 0, str(c.gestion.ch.serie("nourriture").size()))
	check("Gestion : le passage suivant à préparer, les mots du village", c.gestion.groupes()[-1][1] == ["evolutions", "passage"] and c.gestion.ligne("passage").nom == "Vers l'Âge III" and c.gestion.entete().nom == "Le village" and "village" in c.gestion.ch.F.personnes[1])
	for k in ["ouvrage", "logement", "nourriture", "bois", "pierre", "distance", "betes", "champs", "evolutions"]:
		if not c.gestion.ouverte():
			c.gestion.ouvrir(k)
		else:
			c.gestion.choisir(k)
		await images(2)
	c.gestion.voir_objet(0)
	await images(2)
	c.gestion.voir_objet(c.gestion.PlanCamp.PERSONNE + 1)
	await images(2)
	check("Gestion s'ouvre à l'Âge II, page par page", c.gestion.ouverte())
	c.gestion.fermer()
	await images(2)
	await touche(KEY_H)
	await images(3)
	check("la maison communautaire : arrivées, 3 combattants, le passage suivant et l'autre page", c.hud._titre.text == "Maison communautaire" and c.hud.ordres.cases.size() == 7 and case_de(Age2.PASSAGE).text.begins_with("Passer à\nl'Âge III"), "%s %d" % [c.hud._titre.text, c.hud.ordres.cases.size()])
	c.commandes.choisir([g[0]])
	await images(3)
	check("la fiche dit de qui elle descend", c.hud._contenu.find_children("*", "Label", true, false).any(func(l): return l.text == "Descend " + Passage.de(g[0].ancetre)))
	check("« Bâtir » propose le champ et l'élevage", ["Champ", "Élevage"].all(func(n): return c.hud.ordres._batir.any(func(x): return x.bouton.text.begins_with(n))))
	await touche(KEY_T)
	await images(3)
	var cartes: Array = c.hud.arbre.find_children("*", "PanelContainer", true, false).filter(func(p): return p.has_meta("nom"))
	check("l'arbre : l'Âge II d'abord, puis tout l'Âge I", c.hud.arbre.visible and cartes.size() == 14 + 12 + 19 + 8 and cartes[0].get_meta("nom") == "Agriculture" and cartes[0].get_meta("etat") == "acquis", str(cartes.size()))
	await touche(KEY_ESCAPE)
	c.avancer(20.0)
	await images(3)
	check("et le travail continue", g[0].ordre.get("type", "") == "recolter")
	c._parti = true


# --- Enregistrer ------------------------------------------------------------------------------------------

func _garder() -> void:
	preparer_passage("mixte")
	riche()
	v.lancer(v.batiments[0], Age2.PASSAGE)
	c.avancer(100.0)
	var part: float = v.avance(Age2.PASSAGE)
	c.enregistrer()
	await ouvrir({"action": "reprendre"})
	c._fx.reduce = true
	_noter()
	check("en pleine recherche : elle reprend où elle en était", v.age == 1 and Kit.age == 1 and absf(v.avance(Age2.PASSAGE) - part) < 0.01 and part > 0.2, "%.3f %.3f" % [part, v.avance(Age2.PASSAGE)])
	c.avancer(270.0)
	await laisser_passer()
	check("le passage enregistre le village tout seul", v.age == 2 and Fichier.age(Fichier.lire()) == 2)
	c.hud.nouvel_age.fermer()
	c.gens.employer([g[1]], v.finis("parcelles")[0])
	c.avancer(5.0)
	var avant := _resume_camp()
	avant.ancetres = g.map(func(p): return [p.nom, p.ancetre, p.femme])
	c.enregistrer()
	Kit.prendre(1)
	await ouvrir({"action": "reprendre"})
	_noter()
	var apres := _resume_camp()
	apres.ancetres = g.map(func(p): return [p.nom, p.ancetre, p.femme])
	for k in avant:
		check("village repris à l'identique : %s" % k, avant[k] == apres[k], "" if avant[k] == apres[k] else "%s\n   /  %s" % [avant[k], apres[k]])
	check("aux couleurs et à la musique de l'Âge II, sans rejouer le passage", v.age == 2 and Kit.age == 2 and c.passage == null and not c.hud.nouvel_age.visible and root.get_node("Musique").morceau == "age_02_1" and c.hud._camp_titre.text == "Le village")
	check("avec ses nouvelles formes", v.infos(v.batiments[0]).nom == "Maison communautaire" and c.dessin._batis[0].noeud.get_child(-1).mesh == c.dessin._maille(Age2.FORMES.tente.modele))
	# L'accueil.
	check("l'accueil sait que la partie est à l'Âge II", Menu.age_en_cours() == 2 and Menu.reprise().texte.begins_with("le village de l'Âge II, jour "), Menu.reprise().get("texte", ""))
	# Un camp enregistré avant le passage (version 2).
	var d: Dictionary = c.etat()
	d.village.erase("age")
	d.village.acquis = d.village.acquis.filter(func(x): return not Age2.EVOS.has(x))
	for p in d.gens:
		p.erase("ancetre")
	d["version"] = 2
	var f := FileAccess.open(Fichier.chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	await ouvrir({"action": "reprendre"})
	_noter()
	check("un camp d'avant se rouvre à l'Âge I", v.age == 1 and Kit.age == 1 and v.forme("tente").nom == "Grande tente communautaire" and g.all(func(p): return p.ancetre == "") and Menu.age_en_cours() == 1)
	riche()
	check("et peut passer à l'Âge II", v.lancer(v.batiments[0], Age2.PASSAGE), v.empeche(v.batiments[0], Age2.PASSAGE))
	c._parti = true
