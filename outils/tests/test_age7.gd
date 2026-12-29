extends "res://outils/tests/test_bureaux.gd"
## Le passage à l'Âge VII : les données du document, les conditions une à une, les jours sans rupture, ce qui change et ce
## qui reste, la ville refaite avec ses bureaux, l'écran, la sauvegarde, l'accueil. En sept parties, à lancer en même
## temps : godot --headless --path . -s res://outils/tests/test_age7.gd --
## lecture|exigences|passage7|rues7|ecran7|garder7|accueil7
## Sans nom : toutes, l'une après l'autre. Écrit dans user://essai_age7_*.json.

const OBLIGE7 := ["Savoirs des moteurs", "Grands ouvrages", "Acier et pétrole"]
const CHOIX7 := ["Télégraphe", "Santé", "Train", "Armée de réserve"]
const PRIX7 := {"or": 4000, "pierre": 2000}


func _tout() -> void:
	var a := OS.get_cmdline_user_args()
	var parties: Array = Array(a) if not a.is_empty() else ["lecture", "exigences", "passage7", "rues7", "ecran7", "garder7", "accueil7"]
	Fichier.chemin = "user://essai_age7_%s.json" % parties[0]
	Preferences.chemin = "user://essai_age7_%s.cfg" % parties[0]
	OS.add_logger(journal)
	for p in parties:
		print("--- ", p)
		if p != "lecture":
			await _age6()
		await call("_" + p)
	check("aucune erreur de script", journal.erreurs.is_empty(), str(journal.erreurs).left(300))
	OS.remove_logger(journal)
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


# --- Outils ------------------------------------------------------------------------------------------------

## La ville de l'Âge VI au complet, prête à passer.
func completer6() -> void:
	completer()
	calmer()


## L'Âge VII s'ouvre, et sa fenêtre est fermée.
func moderne() -> void:
	await renaitre()
	calmer()


func garnir(n := 9000) -> void:
	super(n)
	c.gens.stock.pierre = maxi(c.gens.stock.pierre, 3000)
	c.gens.stock.petrole = 500
	c.gens.stock.charbon = 5000


# --- Le document ------------------------------------------------------------------------------------------

func _lecture() -> void:
	var doc := FileAccess.get_file_as_string(ARBRE)
	var six := doc.get_slice("## Âge VI :", 1).get_slice("\n## ", 0)
	var sept := doc.get_slice("## Âge VII :", 1).get_slice("\n## ", 0)
	var demandes := six.get_slice("### Passage à l'Âge VII", 1)
	check("la recherche : 8 unités, 5 jours, à la préfecture", demandes.contains("**Recherche de passage :** 8 unités, 5 jours, à : Préfecture.") and Age7.UNITES == 8 and Age7.JOURS == 5.0)
	check("son prix, en unités de l'Âge VI : 4 000 pièces et 2 000 acier", six.contains("**Unité de coût :** 500 pièces + 250 fer.") and Age7.prix() == PRIX7, str(Age7.prix()))
	check("les trois obligations du document", ["- Moteur thermique, machines-outils et standardisation connus.", "- Usine sidérurgique, usine mécanique, gare et centrale électrique.", "- Acier et pétrole livrés sans rupture."].all(func(x): return demandes.contains(x)) and Age6.EVOS["6A5"][0] == "Moteur thermique" and Age6.EVOS["6A3"][0] == "Machines-outils" and Age6.EVOS["6A4"][0] == "Standardisation")
	check("deux au choix sur quatre, les mêmes", ["**Au choix, 2 sur 4**", "- Télégraphe.", "- Antisepsie et hôpital.", "- Deux villes reliées par le train.", "- Fort moderne et armée de réserve."].all(func(x): return demandes.contains(x)) and Age7.SAVOIRS == 2 and Village.VOIES[6] == 2)
	check("le bâtiment principal change sur place", sept.contains("| Centre de contrôle | Préfecture (VI) | rien | Bâtiment principal |") and Age7.FORMES.tente.nom == "Centre de contrôle" and Age7.FORMES.tente.sert == "Bâtiment principal")
	check("les monuments des zones sont ceux du document", sept.contains("- **Agricole :** Ferme mécanisée ★.") and sept.contains("- **Commerciale :** Palais des expositions ★.") and Age7.FORMES.grenier.nom == "Ferme mécanisée" and Age7.FORMES.halle.nom == "Palais des expositions")
	check("la date d'entrée et son année", doc.contains("| VII Ère moderne | 1914 |") and Age2.DATES[7] == "l'an 1914" and Age2.ANNEES[7] == 1914)
	check("une date et un nom pour chaque âge du jeu", Age2.DATES.size() == Fichier.AGES + 1 and Age2.ANNEES.size() == Fichier.AGES + 1 and load("res://bench/parties.gd").LIEUX.size() == Fichier.AGES + 1 and Fichier.AGES == 7)
	var modeles: Array = Age7.FORMES.values().map(func(f): return f.modele)
	for x in Age7.REFAITS.values() + Age7.ETAGES.values() + Age7.IMMEUBLES.values() + Age7.OUVRIERS.values():
		modeles.append_array(["", "_OS"].map(func(fin): return x.modele + fin))
	for x in ["FERMETTE", "FABRIQUE", "BUREAU", "LOGIS", "LOGIS_ETAGE", "LOGIS_IMMEUBLE", "LOGIS_OUVRIER", "BOUTIQUE", "BOUTIQUE_ETAGE", "BOUTIQUE_IMMEUBLE"]:
		modeles.append("age_07/AGE07_" + x + "_B")
	var manque_: Array = modeles.filter(func(m): return not ResourceLoader.exists(Dessin._chemin(m)))
	check("chaque modèle existe, avec sa charpente et sa variante", manque_.is_empty(), str(manque_))
	check("on refait les mêmes maisons qu'à l'Âge VI, et les bureaux", Age7.REFAITS.keys() == Age6.REFAITS.keys() + ["bureau"] and Age7.ETAGES.keys() == Age6.ETAGES.keys() and Age7.IMMEUBLES.keys() == Age6.IMMEUBLES.keys() and Age7.OUVRIERS.keys() == Age6.OUVRIERS.keys())
	check("avec les mêmes places", Age7.ETAGES.keys().all(func(x): return ["famille", "loge"].all(func(q): return Age7.ETAGES[x].get(q, 0) == Age6.ETAGES[x].get(q, 0))))
	var hauts := {}
	for x in Age7.FORMES.values() + Age7.ETAGES.values() + Age7.IMMEUBLES.values() + Age7.OUVRIERS.values() + [Age7.REFAITS.bureau]:
		var haut := _haut_de(Dessin._chemin(x.modele))
		if absf(haut - x.haut) > 4.0:
			hauts[x.modele] = [haut, x.haut]
	check("la hauteur donnée à chacun est celle de son modèle, à la cheminée près", hauts.is_empty(), str(hauts))
	var icones: Dictionary = load("res://bench/ui_fx.gd").ICON_PATHS
	check("chaque icône existe", Age7.FORMES.values().all(func(f): return not f.has("icone") or icones.has(f.icone)))
	# Personne ne dépasse chez le voisin : le modèle neuf tient dans le terrain de l'ancien.
	var larges := []
	for type in Age7.REFAITS:
		for x in [Age7.REFAITS, Age7.ETAGES, Age7.IMMEUBLES, Age7.OUVRIERS]:
			if not x.has(type):
				continue
			var avant := _maille_de(load(Dessin._chemin({Age7.REFAITS: Age6.REFAITS, Age7.ETAGES: Age6.ETAGES, Age7.IMMEUBLES: Age6.IMMEUBLES, Age7.OUVRIERS: Age6.OUVRIERS}[x].get(type, {}).get("modele", Age6.BATS.get("bureau", {}).get("modele", "age_06/AGE06_BUREAU")))).instantiate()).get_aabb()
			var apres := _maille_de(load(Dessin._chemin(x[type].modele)).instantiate()).get_aabb()
			if apres.end.x > avant.end.x + 0.3 or apres.position.x < avant.position.x - 0.3 or apres.position.z < avant.position.z - 0.3:
				larges.append([x[type].modele, apres, avant])
	check("chaque maison neuve tient sur le terrain de l'ancienne", larges.is_empty(), str(larges))
	var noms_ := {}
	for r in Age7.RACINES:
		for f in Age7.FINS:
			for s in f:
				noms_[r + s] = true
	check("360 prénoms, tous différents", noms_.size() == 360 and Age7.RACINES.size() * Age7.FINS.size() * 2 == 360, str(noms_.size()))
	check("aucun n'était porté à l'Âge VI", Age6.RACINES.all(func(r): return Age6.FINS.all(func(f): return not noms_.has(r + f[0]) and not noms_.has(r + f[1]))))
	var sommets := func(femme: bool, age: int) -> PackedVector3Array: return Corps.maille_personne(femme, 1, age).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	check("d'autres habits qu'à l'Âge VI, pour les femmes et pour les hommes", [true, false].all(func(s): return sommets.call(s, 7) != sommets.call(s, 6)))
	var feux: Dictionary = Fumee.CHEMINEES
	var sept_: Array = feux.keys().filter(func(m): return "age_07/" in m)
	check("les fabriques de l'âge fument, chacune par ses cheminées", sept_.has("age_07/AGE07_FABRIQUE") and sept_.has("age_07/AGE07_FABRIQUE_B") and sept_.all(func(m): return feux[m].all(func(q): return _tuyau(Dessin._chemin(m), q))), str(sept_.map(func(m): return [m, feux[m], _haut_de(Dessin._chemin(m))])))


# --- Les conditions et la recherche ---------------------------------------------------------------------------

func _exigences() -> void:
	var s: Dictionary = c.gens.stock
	check("à l'entrée de l'Âge VI : sept conditions, dont quatre au choix", v.conditions().map(func(x): return x.nom) == OBLIGE7 + CHOIX7 and v.conditions().filter(func(x): return x.choix).map(func(x): return x.nom) == CHOIX7)
	check("rien n'est rempli", remplies4() == [], str(remplies4()))
	check("aucun nombre d'habitants à atteindre", not v.conditions().any(func(x): return "habitant" in x.texte))
	check("la recherche se refuse, avec la première qui manque", v.empeche(t, Age2.PASSAGE).begins_with("Il manque : ") and not v.lancer(t, Age2.PASSAGE), v.empeche(t, Age2.PASSAGE))
	# Les savoirs.
	vapeur_connue()
	apprendre(["6A2", "6A3", "6A4", "6A5"])
	var etapes := ["Savoirs des moteurs" in remplies4()]
	for code in ["6A5", "6A3", "6A4"]:
		v.acquis.erase(code)
		etapes.append("Savoirs des moteurs" in remplies4())
		v.acquis[code] = true
	check("il faut les trois savoirs", etapes == [true, false, false, false], str(etapes))
	# Les ouvrages, un par un.
	riche(9000)
	mine()
	var dits_: Array[String] = [manque_a("Grands ouvrages")]
	var bats := {}
	for type in ["echoppe", "usine_mecanique", "gare", "centrale"]:
		riche(9000)
		bats[type] = poser(type, c.monde.site, 22.0)
		c.avancer(1.0)
		dits_.append(manque_a("Grands ouvrages") if "manque" in ligne("Grands ouvrages") else "")
	check("la condition nomme ce qui manque, ouvrage par ouvrage", dits_ == ["il manque : usine sidérurgique, usine mécanique, gare, centrale électrique", "il manque : usine mécanique, gare, centrale électrique", "il manque : gare, centrale électrique", "il manque : centrale électrique", ""] and "Grands ouvrages" in remplies4(), str(dits_))
	bats.gare.route = false
	check("sans route, la gare ne compte pas", manque_a("Grands ouvrages") == "il manque : gare" and not "Grands ouvrages" in remplies4(), ligne("Grands ouvrages"))
	bats.gare.route = true
	# L'acier et le pétrole.
	va.tenu = 0.0
	s.pierre = 9000
	s.petrole = 500
	c.avancer(JOUR * 0.5)
	check("une demi-journée ne fait pas un jour", va.sans_rupture() == 0 and "(0)" in ligne("Acier et pétrole"), ligne("Acier et pétrole"))
	c.avancer(JOUR * 1.6)
	check("deux jours et un peu : pas encore", va.sans_rupture() == 2 and not "Acier et pétrole" in remplies4() and "200 acier et 20 pétrole au moins en réserve, 3 jours de suite (2)" in ligne("Acier et pétrole"), ligne("Acier et pétrole"))
	s.petrole = 19
	c.avancer(1.0)
	check("dix-neuf pétrole : rupture, tout est à refaire", va.sans_rupture() == 0 and va.tenu == 0.0, str(va.tenu))
	s.petrole = 20
	s.pierre = 199
	c.avancer(1.0)
	check("cent quatre-vingt-dix-neuf acier aussi", va.tenu == 0.0, str(va.tenu))
	for _j in 8:
		s.pierre = 9000
		s.petrole = 500
		c.avancer(JOUR * 0.4)
	check("trois jours de suite : c'est rempli", "Acier et pétrole" in remplies4() and va.sans_rupture() >= 3, ligne("Acier et pétrole"))
	v.acquis.erase("6A2")
	check("sans la Sidérurgie, ce n'est que du fer", not va.approvisionnee())
	v.acquis["6A2"] = true
	check("les trois obligations, sans aucun choix : la demande le dit", remplies4().slice(0, 3) == OBLIGE7 and not v.pret_a_passer(), "%s %s" % [remplies4(), v.attend_passage()])
	# Les choix, un par un.
	var avant := remplies4()
	apprendre(["6B2"])
	check("le télégraphe, seul, ne suffit pas", not "Télégraphe" in avant and "Télégraphe" in remplies4() and not v.pret_a_passer() and v.attend_passage() == "2 des quatre conditions au choix : télégraphe, santé, train, armée de réserve", v.attend_passage())
	apprendre(["6C1"])
	avant = remplies4()
	riche(9000)
	var ho := poser("hopital", c.monde.site, 22.0)
	c.avancer(1.0)
	check("la santé : l'Antisepsie et un hôpital", not "Santé" in avant and "Santé" in remplies4() and v.pret_a_passer(), v.attend_passage())
	ho.route = false
	check("un hôpital sans route ne compte pas", not "Santé" in remplies4() and not v.pret_a_passer())
	apprendre(["6B1"])
	v.vapeur.ouverte = true
	v._former()
	riche(9000)
	avant = remplies4()
	v.cite.atteler(bats.gare, "korra", true, "train")
	check("le train : relié pour de bon, pas seulement connu", not "Train" in avant and "Train" in remplies4() and v.pret_a_passer(), str(remplies4()))
	ho.route = true
	check("l'armée de réserve n'est pas remplie par une forteresse", not "Armée de réserve" in remplies4())
	var savait: Dictionary = v.acquis.duplicate()
	apprendre(["4A3", "4A4", "5E3"])
	riche(9000)
	poser("chateau", c.monde.site, 30.0)
	riche(9000)
	apprendre(["6C2"])
	var fort := ["Armée de réserve" in remplies4()]
	v.acquis.erase("6A2")              # sans la Sidérurgie, ce n'est plus un fort moderne
	fort.append("Armée de réserve" in remplies4())
	v.acquis.clear()
	v.acquis.merge(savait)
	v._former()
	check("il faut un fort moderne, et sa réserve", fort == [true, false], str(fort))
	# La recherche.
	riche(9000)
	s.pierre = 1999
	check("il faut 2 000 d'acier", v.empeche(t, Age2.PASSAGE) == "Il manque 1 acier.", v.empeche(t, Age2.PASSAGE))
	s.pierre = 2000
	s["or"] = 4500
	va.tenu = Age7.STOCK_J * JOUR
	check("elle se lance et se paie", v.lancer(t, Age2.PASSAGE) and s.pierre == 0 and s["or"] == 500, str(s))
	c.avancer(0.5)
	check("la payer ne fait pas une rupture d'acier", va.sans_rupture() >= 3 and v.pret_a_passer(), ligne("Acier et pétrole"))
	v.annuler(t, 0)
	check("annulée : tout est rendu", s.pierre == 2000 and s["or"] == 4500, str(s))
	v.lancer(t, Age2.PASSAGE)
	var plein: float = v.duree(Age2.PASSAGE)
	check("cinq jours, moins ce que gagnent l'écriture, la presse et la science", plein <= 5.0 * JOUR and plein > 1.5 * JOUR, "%.0f s" % plein)
	garnir()
	c.avancer(JOUR * 0.5)
	var a: float = v.avance(Age2.PASSAGE)
	check("elle avance", a > 0.05, str(a))
	bats.centrale.route = false
	c.avancer(5.0)
	check("une condition perdue : elle attend et dit pourquoi", v.avance(Age2.PASSAGE) == a and "centrale électrique" in v.attend(t), v.attend(t))
	bats.centrale.route = true
	attendre(func():
		garnir()
		calmer()
		return v.age == 7, JOUR * 7.0, 5.0)
	check("au bout : l'Âge VII, à quelques personnes", v.age == 7 and not v.en_recherche(Age2.PASSAGE), "%d %.2f %s" % [v.age, v.avance(Age2.PASSAGE), v.attend(t)])
	c._parti = true


# --- Ce qui change et ce qui reste ----------------------------------------------------------------------------------

func _passage7() -> void:
	completer6()
	check("la ville complète est prête", v.pret_a_passer() and es.manques.is_empty(), "%s %s" % [v.attend_passage(), es.manques])
	check("elle remplit les sept conditions", remplies4() == OBLIGE7 + CHOIX7, str(remplies4()))
	var savait: Array = v.acquis.keys()
	var places: Array = v.batiments.values().map(func(b): return [b.n, b.type, b.pos, b.fait, b.tour])
	var qui: Array = g.map(func(p): return [p.nom, p.pos, p.femme, p.habitant, p.poste, p.arme, p.equipe, p.depart])
	var stock: Dictionary = c.gens.stock.duplicate()
	var dire := func(): return [v.logements(), v.habitants(), v.routes.mailles.size(), v.degats(), v.plafond(), z.part, v.territoire(), co.benefice(), co.depenses(), v.contrats.signes.duplicate(), v.vapeur.ecrire(), v.cite.caravanes.size(), v.equipes.bilans.duplicate(true), v.bureaux.ecrire()]
	var avant: Array = dire.call()
	var autres := {}
	var types: Array = v.types()
	for x in types:
		autres[x] = v.forme(x).nom
	v._passer()
	check("l'Âge VII : toujours une ville, dirigée du centre de contrôle", v.age == 7 and [v.lieu(), v.maison(), v.de_la_maison(), v.a_la_maison()] == ["ville", "le centre de contrôle", "du centre de contrôle", "au centre de contrôle"], str([v.lieu(), v.maison(), v.de_la_maison(), v.a_la_maison()]))
	check("le Palais des expositions, dans une phrase", [v.la_halle(), v.de_la_halle(), v.a_la_halle()] == ["le Palais des expositions", "du Palais des expositions", "au Palais des expositions"], str([v.la_halle(), v.de_la_halle(), v.a_la_halle()]))
	check("les mêmes bâtiments, aux mêmes places, et les mêmes réserves", v.batiments.values().map(func(b): return [b.n, b.type, b.pos, b.fait, b.tour]) == places and c.gens.stock == stock)
	check("les évolutions connues le restent, aucune n'est donnée", v.acquis.keys() == savait)
	var changes: Array = autres.keys().filter(func(x): return v.forme(x).nom != autres[x])
	check("trois bâtiments changent de nom, tous les autres gardent le leur", [v.infos(t).nom, v.forme("grenier").nom, v.forme("halle").nom] == ["Centre de contrôle", "Ferme mécanisée", "Palais des expositions"] and changes.all(func(x): return x in ["tente", "grenier", "halle", "marche"]), str(changes))
	check("rien d'autre ne change : logements, routes, part, comptes, contrats, machines, équipes, bureaux", dire.call() == avant, "%s\n%s" % [avant, dire.call()])
	check("rien de neuf à bâtir pour l'instant, rien de perdu", v.types() == types, str(v.types().filter(func(x): return not x in types)))
	check("chacun a un descendant, au même endroit, dans la même maison, au même travail, dans la même équipe", range(g.size()).all(func(i): return g[i].ancetre == qui[i][0] and g[i].nom != qui[i][0] and [g[i].pos, g[i].femme, g[i].habitant, g[i].poste, g[i].arme, g[i].equipe, g[i].depart] == qui[i].slice(1)))
	check("des prénoms de 1914, tous différents", g.all(func(p): return Age7.RACINES.any(func(r): return Age7.FINS.any(func(f): return p.nom == r + f[int(not p.femme)]))) and range(mini(g.size(), 360)).all(func(i): return range(i).all(func(j): return g[i].nom != g[j].nom)), noms(g).left(300))
	check("pas d'âge suivant pour l'instant", v.conditions().is_empty() and v.empeche(t, Age2.PASSAGE) == "L'âge suivant n'est pas encore dans le jeu" and es.dernier_age(), v.empeche(t, Age2.PASSAGE))
	await laisser_passer()
	c.hud.nouvel_age.fermer()
	garnir()
	c.avancer(0.5)
	check("chaque modèle de l'âge est posé", [[t, "CENTRE_DE_CONTROLE"], [v.actifs("grenier")[0], "FERME_MECANISEE"], [v.actifs("halle")[0], "PALAIS_DES_EXPOSITIONS"]].all(func(x): return ("age_07/AGE07_" + x[1]) in modele(x[0]).resource_path), str([modele(t).resource_path, modele(v.actifs("grenier")[0]).resource_path, modele(v.actifs("halle")[0]).resource_path]))
	# La ville vit : les équipes, les bureaux, les raids.
	dits = []
	_ecouter()
	var i: Dictionary = v.equipes.arriver("incendie", v.finis("logis")[0])
	attendre(func(): garnir(); return not i in v.equipes.incidents, 90.0)
	check("les pompiers éteignent toujours", v.equipes.bilans.incendie == [1, 0] and not dit("incident_regle").is_empty(), str(v.equipes.bilans))
	c.combat.dans = 1.0
	c.avancer(3.0)
	check("les raids continuent", c.combat.en_cours())
	c.combat.pillards.clear()
	c._parti = true


# --- La ville refaite, bureaux compris --------------------------------------------------------------------------------

func _rues7() -> void:
	completer6()
	c.avancer(0.5)
	var refaits: Array = v.batiments.values().filter(func(b): return Age7.REFAITS.has(b.type) and b.fini and (b.type != "maison" or z.en(b.pos) == "residentielle"))   # hors des zones, une maison reste comme elle est
	check("des maisons, des fermes, des boutiques, des fabriques et des bureaux à refaire", ["fermette", "logis", "boutique", "fabrique", "bureau"].all(func(x): return refaits.any(func(b): return b.type == x)), str(refaits.map(func(b): return b.type)))
	var places_: Array = refaits.filter(func(b): return b.type == "logis").map(z.famille_max)
	await moderne()
	var r = v.rues
	r.pause = true
	c.avancer(0.5)
	var prevues: Array = []
	for type in r.reste:
		for x in r.reste[type]:
			prevues.append_array(x)
	prevues.sort()
	var attendues: Array = refaits.map(func(b): return b.n)
	attendues.sort()
	check("toutes sont à refaire, les bureaux aussi", prevues == attendues and r.reste.has("bureaux") and r.faites == 0, str(attendues.filter(func(n): return not n in prevues).map(func(n): return v.batiments[n])))
	check("en attendant, chacune garde l'aspect qu'elle avait", refaits.all(func(b): return "AGE06_" in modele(b).resource_path), str(refaits.filter(func(b): return not "AGE06_" in modele(b).resource_path).map(func(b): return modele(b).resource_path)))
	r.pause = false
	garnir()
	var fer: int = c.gens.stock.pierre
	var devant: Array = r.reste.keys().reduce(func(l, x): return l + r.reste[x][0], [])
	r.avancer(0.01)
	check("cinq acier par bâtiment", c.gens.stock.pierre == fer - Age4.RUE_PIERRE * devant.size(), "%d bâtiments, %d" % [devant.size(), fer - c.gens.stock.pierre])
	var vu := ""
	var tours := 0
	while r.en_cours() and tours < 700:
		tours += 1
		garnir()
		calmer()
		c.avancer(1.0)
		if vu == "":
			for n in r.chantiers():
				if r.etape(v.batiments[n]) == 1 and v.batiments[n].type == "bureau":
					c.dessin._edifier(v.batiments[n])
					vu = modele(v.batiments[n]).resource_path
	check("un bureau passe par sa charpente de l'Âge VII", "AGE07_BUREAU" in vu and "_OS." in vu, vu)
	check("tout est refait dans les matières de l'Âge VII", not r.en_cours() and refaits.all(func(b): return b.refait == 7 and _de_l_age(b, 7)), str(refaits.filter(func(b): return not _de_l_age(b, 7)).map(func(b): return [b.get("refait", 0), modele(b).resource_path.get_file()])))
	check("les logements modernes gardent leurs places", refaits.filter(func(b): return b.type == "logis").all(func(b): return "AGE07_LOGIS_OUVRIER" in modele(b).resource_path) and refaits.filter(func(b): return b.type == "logis").map(z.famille_max) == places_ and places_.max() == 90, str(places_))   # 45 en immeuble, le double en logement ouvrier
	check("les habitants sont restés chez eux", refaits.all(func(b): return not Age3.LOGIS.has(b.type) or b.habitant > 0 or b.membres == 0.0))
	riche(9000)
	var neuve := poser("maison", c.monde.site, 20.0)
	await images(3)
	check("une maison neuve est déjà de l'âge", neuve.refait == 7 and "AGE07_MAISON" in modele(neuve).resource_path, modele(neuve).resource_path)
	c._parti = true


# --- L'écran ----------------------------------------------------------------------------------------------------------------

func _ecran7() -> void:
	completer6()
	garnir()
	c.commandes.choisir([])
	await touche(KEY_H)
	await images(6)
	var ca: Button = case_de(Age2.PASSAGE)
	var bulle: String = ca.tooltip_text.replace("\u00a0", " ")
	check("la case du passage : ce qui change, le prix, la durée, et pas de crise", ca.text.begins_with("Passer à\nl'Âge VII") and ["Passer à l'Âge VII · Ère moderne", "la ville se refait rue par rue", "4 000 pièces, 2 000 acier"].all(func(x): return x in bulle) and not "crise" in bulle, "%s / %s" % [ca.text, bulle])
	await touche(KEY_T)
	await images(3)
	var arbre_: String = textes(c.hud.arbre)
	check("l'arbre dit les sept conditions", "Vers l'Âge VII · Ère moderne" in arbre_ and v.conditions().all(func(x): return str(x.texte).replace("\u00a0", " ") in arbre_) and arbre_.count("Au choix : ") == 4, arbre_.left(900))
	await touche(KEY_ESCAPE)
	c.gestion.ouvrir("passage")
	await images(4)
	var dit_: Array = c.gestion._passage()[3].l.map(func(x): return [x.nom, x.val])
	check("Gestion : sept conditions, cinq à remplir", dit_.map(func(x): return x[0]) == OBLIGE7 + CHOIX7 and dit_.all(func(x): return x[1] == "rempli") and c.gestion.ch.passage_sur() == 5 and c.gestion.ch.passage() == 5, "%d sur %d %s" % [c.gestion.ch.passage(), c.gestion.ch.passage_sur(), dit_])
	check("la phrase et la fiche disent trois conditions, comme les règles", v.demande().begins_with("Les trois premières, et deux"), v.demande())
	var rangs: Array = c.gestion.find_children("*", "Button", true, false).filter(func(b): return b.get("genre") == "effet" and b.is_visible_in_tree())
	check("chaque phrase tient dans sa ligne, et les lignes ne se chevauchent pas", rangs.size() == 7 and rangs.all(func(b): return b._dessous.get_size().x <= b.size.x + 1.0 and b.custom_minimum_size.y >= b._dessous.get_size().y + 24.0) and range(1, rangs.size()).all(func(i): return rangs[i].get_global_rect().position.y >= rangs[i - 1].get_global_rect().end.y - 1.0), str(rangs.map(func(b): return b.get_global_rect())))
	c.gestion.fermer()
	await images(2)
	# Le passage.
	v.lancer(t, Age2.PASSAGE)
	for e in t.file:
		e.t = v.duree(Age2.PASSAGE) - 2.0
	garnir()
	c.avancer(3.0)
	c.pause = false
	c._fx.reduce = false
	await images(4)
	check("l'écran du passage couvre le jeu", c.passage != null and c.arrete() and v.age == 7)
	var dates := {}
	var debut := Time.get_ticks_msec()
	while c.passage != null and not dates.has("Vers " + Age2.DATES[7]) and Time.get_ticks_msec() - debut < 12000:
		for l in c.passage.find_children("*", "Label", true, false):
			if "l'an " in l.text:
				dates[l.text] = true
		await process_frame
	check("la date court de l'an 1800 à l'an 1914", dates.has("Vers l'an 1914") and dates.keys().filter(func(x): return x.begins_with("l'an ") and int(x.trim_prefix("l'an ")) > 1800 and int(x.trim_prefix("l'an ")) < 1914).size() >= 3, str(dates.keys()).left(300))
	await touche(KEY_ESCAPE)
	await laisser_passer()
	c._fx.reduce = true
	c.pause = true
	calmer()
	check("les couleurs et la musique sont celles de l'Âge VII", Kit.age == 7 and root.get_node("Musique").morceau.begins_with("age_07_"), root.get_node("Musique").morceau)
	check("le coin dit la ville", c.hud._camp_titre.text == "La ville" and c.hud._camp_age.text == "Âge VII · Ère moderne", c.hud._camp_titre.text + c.hud._camp_age.text)
	var annonce := textes(c.hud.nouvel_age)
	var mots_ := ["Âge VII · Ère moderne", "l'an 1914", "Le centre de contrôle", "Il a remplacé la préfecture", "La Ferme mécanisée", "Elle a remplacé la Halle aux grains", "Le Palais des expositions", "Il a remplacé le Grand magasin", "La ville se refait rue par rue", "contre 5 acier par maison", "%s descend %s" % [g[0].nom, Passage.de(g[0].ancetre)], "Rien n'est perdu", "vos équipes, votre armée", "%d évolutions" % v.combien_acquises(), "La suite de l'Âge VII"]
	check("une fenêtre dit ce qui a changé", c.hud.nouvel_age.visible and mots_.all(func(x): return x in annonce), str(mots_.filter(func(x): return not x in annonce)) + annonce)
	var cadre: Rect2 = c.hud.nouvel_age.find_children("*", "PanelContainer", true, false)[0].get_global_rect()
	check("elle tient à l'écran", root.get_visible_rect().encloses(cadre), str(cadre))
	await touche(KEY_ESCAPE)
	await images(3)
	check("Échap la ferme", not c.hud.fenetre_ouverte())
	garnir()
	c.avancer(1.0)
	await images(3)
	var bandeau = c.hud._bandeau
	check("le bandeau dit les rues", bandeau.visible and bandeau._titre.text == "La ville se refait : 0 rue sur %d" % v.rues.total and "matières de l'Âge VII" in bandeau._texte.text, bandeau._titre.text + bandeau._texte.text)
	# Le reste de l'écran.
	c.commandes.choisir([])
	await touche(KEY_H)
	await images(3)
	check("le centre de contrôle : arrivées, sans passage", c.hud._titre.text == "Centre de contrôle" and not c.hud.ordres._toutes.any(func(e): return e.code == Age2.PASSAGE) and case_de("famille") != null, c.hud._titre.text)
	for x in [["halle", "Palais des expositions"], ["grenier", "Ferme mécanisée"]]:
		c.commandes.objet = {"genre": "batiment", "n": v.actifs(x[0])[0].n}
		await images(3)
		check("la fiche dit « %s »" % x[1], c.hud._titre.text == x[1], c.hud._titre.text)
	c.commandes.objet = {}
	await touche(KEY_T)
	await images(3)
	var cartes: Array = c.hud.arbre.find_children("*", "PanelContainer", true, false).filter(func(p): return p.has_meta("nom")).map(func(p): return p.get_meta("nom"))
	var une_fois := {}
	for n in cartes:
		une_fois[n] = true
	var tout: String = textes(c.hud.arbre)
	check("l'arbre : l'Âge VII d'abord, puis tout le reste, chacun une fois", cartes.size() == une_fois.size() and cartes.slice(0, 3) == ["Centre de contrôle", "Ferme mécanisée", "Palais des expositions"] and [Age6, Age5, Age4, Age3, Age2].all(func(A): return A.EVOS.values().all(func(e): return une_fois.has(e[0]))), str(cartes.filter(func(n): return cartes.count(n) > 1)))
	check("il dit ce qui n'est pas encore là", "Les évolutions et les autres bâtiments de l'Âge VII ne sont pas encore dans le jeu." in tout, tout.left(400))
	await touche(KEY_ESCAPE)
	for f in ["aide", "pause"]:
		c.hud.get(f).ouvrir()
		await images(2)
		var lus := textes(c.hud.get(f))
		check("aux mots de l'Âge VII : " + f, ["préfecture", "Préfecture", "Halle aux grains", "Grand magasin"].all(func(x): return not x in lus), str(["préfecture", "Préfecture", "Halle aux grains", "Grand magasin"].filter(func(x): return x in lus)))
		c.hud.get(f).fermer()
	for page in ["ouvrage", "logement", "nourriture", "bois", "pierre", "distance", "champs", "zones", "evolutions"]:
		if not c.gestion.ouverte():
			c.gestion.ouvrir(page)
		else:
			c.gestion.choisir(page)
		await images(2)
		var lu := textes(c.gestion)
		check("Gestion, %s : aux mots de l'âge" % page, ["réfecture", "Halle aux grains", "Grand magasin"].all(func(x): return not x in lu), lu.left(300))
	check("Gestion s'ouvre page par page, sans « Vers l'âge suivant »", c.gestion.ouverte() and c.gestion.entete().nom == "La ville" and c.gestion.groupes()[-1][1] == ["evolutions"], str(c.gestion.groupes()[-1]))
	c.gestion.fermer()
	c._parti = true


# --- Enregistrer ---------------------------------------------------------------------------------------------------------------------

func _garder7() -> void:
	quartier(3, 3)
	garnir()
	v.acquis["6A2"] = true
	va.tenu = 250.0
	await rouvrir()
	_revoir()
	calmer()
	check("les jours sans rupture se gardent", absf(va.tenu - 250.0) < 3.0, str(va.tenu))
	await moderne()
	garnir()
	c.enregistrer()
	var ecrit: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Fichier.chemin))
	check("au format du jour", int(ecrit.version) == Fichier.VERSION and Fichier.VERSION == 24 and Fichier.AGES == 7 and Fichier.age(Fichier.lire()) == 7)
	attendre(func(): garnir(); calmer(); return v.rues.faites >= 1, JOUR * 5.0, 1.0)
	c.avancer(5.0)
	v.rues.pause = true
	var etat := func(): return {"refaits": v.batiments.values().map(func(b): return [b.n, int(b.get("refait", 0))]), "noms": v.batiments.values().map(func(b): return v.infos(b).nom), "gens": g.map(func(p): return [p.nom, p.ancetre, p.femme, p.habitant, p.equipe]), "acquis": v.acquis.keys(), "maisons": _etat_zones().maisons}
	var avant: Dictionary = etat.call()
	var rues_: Dictionary = v.rues.ecrire()
	await rouvrir()
	_revoir()
	var apres: Dictionary = etat.call()
	for x in avant:
		check("ville reprise à l'identique : %s" % x, avant[x] == apres[x], "" if avant[x] == apres[x] else ("%s\n   /  %s" % [avant[x], apres[x]]).left(400))
	var r: Dictionary = v.rues.ecrire()
	check("les rues reprennent où elles en étaient", rues_.reste == r.reste and rues_.faites == r.faites and rues_.faites >= 1 and rues_.total == r.total and r.pause, "%s\n%s" % [rues_, r])
	check("aux couleurs et à la musique de l'Âge VII, sans rejouer le passage", Kit.age == 7 and c.passage == null and not c.hud.nouvel_age.visible and root.get_node("Musique").morceau.begins_with("age_07_"), root.get_node("Musique").morceau)
	check("l'accueil sait que la partie est à l'Âge VII", Menu.age_en_cours() == 7 and Menu.reprise().texte.begins_with("la ville de l'Âge VII, jour "), Menu.reprise().get("texte", ""))
	# Une ville de l'Âge VI enregistrée avant les bureaux et les équipes (version 23).
	c.enregistrer()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Fichier.chemin))
	d["version"] = 23
	d.village.age = 6
	d.village.erase("equipes")
	d.village.erase("bureaux")
	d.village.vapeur.erase("tenu")
	d.village.rues = {"reste": {}, "pas": {}, "t": {}, "faites": 0, "total": 0, "pause": false}
	for b in d.village.batiments:
		if b.has("refait"):
			b.refait = 6
	for p in d.gens.gens if d.gens is Dictionary and d.gens.has("gens") else []:
		p.erase("equipe")
	var f := FileAccess.open(Fichier.chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	await ouvrir({"action": "reprendre"})
	_reprendre()
	_revoir()
	check("une ville d'avant se rouvre à l'Âge VI, ses maisons comme elle les avait", v.age == 6 and Kit.age == 6 and v.infos(t).nom == "Préfecture" and v.batiments.values().filter(func(b): return Age3.LOGIS.has(b.type)).all(func(b): return _de_l_age(b, 6)))
	check("sans équipe, sans incident, sans bureau, les jours sans rupture à zéro", g.all(func(p): return p.equipe == "") and v.equipes.incidents.is_empty() and va.tenu < 2.0 and v.finis("bureau").is_empty(), "%s %s" % [v.equipes.incidents, va.tenu])
	c.avancer(JOUR)
	check("et la journée tourne", v.age == 6)
	c._parti = true


# --- L'écran d'accueil --------------------------------------------------------------------------------------------------------------------

func _accueil7() -> void:
	await moderne()
	c.enregistrer()
	c._parti = true
	check("la partie est à l'Âge VII", Menu.age_en_cours() == 7)
	Kit.prendre(1)
	load("res://bench/accueil/accueil.gd").decor_actif = true   # d'habitude, les essais sans écran s'en passent
	change_scene_to_file("res://bench/accueil/accueil.tscn")
	var debut := Time.get_ticks_msec()
	while Time.get_ticks_msec() - debut < 30000 and not (current_scene and current_scene.get("decor") != null):
		await process_frame
	await images(30)
	var a = current_scene
	check("le salon du poste de radio s'ouvre", a.decor != null and a.decor.get_script().resource_path.ends_with("decor_07.gd") and Kit.age == 7)
	var m = a.menu
	check("« Continuer » nomme la ville", "la ville de l'Âge VII" in m._info.text, m._info.text)
	for taille in [Vector2i(1280, 720), Vector2i(1024, 768), Vector2i(1920, 1080)]:
		root.size = taille
		await images(6)
		var vu: Rect2 = root.get_visible_rect()
		var lignes: Array = range(m.combien()).map(func(i): return m.place(i))
		var mots: Array = range(m.combien()).map(func(i): return m.mot(i))
		var ici := "%d × %d" % [taille.x, taille.y]
		check(ici + " : chaque nom tient sur le cadran, sans en toucher un autre", lignes.all(func(x): return m.coffre().encloses(x)) and range(1, lignes.size()).all(func(i): return mots[i].position.y >= mots[i - 1].end.y - 1.0), str(mots))
		check(ici + " : le poste, le titre et le coin tiennent à l'écran et ne se touchent pas", vu.encloses(m.coffre()) and vu.encloses(m.coin()) and m.coffre().position.y >= m.fronton() - 1.0 and not m.coffre().intersects(m.coin()), "%s %s %.0f %s" % [vu, m.coffre(), m.fronton(), m.coin()])
		check(ici + " : la phrase du bas tient sur son étiquette", m._info.get_line_count() * m._info.get_line_height() <= m._info.size.y + 1.0, "%d lignes de %d dans %.0f" % [m._info.get_line_count(), m._info.get_line_height(), m._info.size.y])
		# Les longueurs d'onde, à droite du cadran, ne passent pas sur les noms.
		var de = a.decor
		var u: float = de._u()
		var fin: float = (de._cadran.x + de._cadran.z) / u - 9.0 * de._k / u
		var large: float = Kit.police("texte").get_string_size("550", HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(8, int(9.5 * de._k / u))).x
		check(ici + " : les noms ne vont pas jusqu'aux longueurs d'onde", mots.all(func(x): return x.end.x < fin - large - 2.0), "%s contre %.0f" % [mots.map(func(x): return roundi(x.end.x)), fin - large])
	var crans := []
	for i in m.combien():
		var b: Button = m.boutons.values()[i]
		if b.disabled:
			continue
		b.grab_focus()
		await images(4)
		crans.append(a.decor._vise == i)
	check("l'aiguille va au choix visé", crans.size() >= 5 and crans.all(func(x): return x), str(crans))
	debut = Time.get_ticks_msec()
	while absf(a.decor._aiguille - a.decor._but()) > 3.0 and Time.get_ticks_msec() - debut < 8000:
		await process_frame
	check("et s'y arrête", absf(a.decor._aiguille - a.decor._but()) <= 3.0, "%.1f contre %.1f" % [a.decor._aiguille, a.decor._but()])
