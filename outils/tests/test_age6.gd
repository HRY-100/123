extends "res://outils/tests/test_industrie.gd"
## Le passage à l'Âge VI : les données du document, les conditions une à une, les dépenses, les tissus et les paysans que
## l'on compte, ce qui change et ce qui reste, la ville refaite avec ses fabriques, l'écran, la sauvegarde. En huit
## parties, à lancer en même temps : godot --headless --path . -s res://outils/tests/test_age6.gd --
## texte|conditions|comptes|passer|rues|ecran|garder|accueil
## Sans nom : toutes, l'une après l'autre. Écrit dans user://essai_age6_*.json.

const OBLIGE6 := ["Savoirs des manufactures", "Industrie", "Métiers"]
const CHOIX6 := ["Trésor", "Terres lointaines", "Administration", "Tissus"]
const PRIX6 := {"or": 2400, "pierre": 1200}


func _tout() -> void:
	var a := OS.get_cmdline_user_args()
	var parties: Array = Array(a) if not a.is_empty() else ["texte", "conditions", "comptes", "passer", "rues", "ecran", "garder", "accueil"]
	Fichier.chemin = "user://essai_age6_%s.json" % parties[0]
	Preferences.chemin = "user://essai_age6_%s.cfg" % parties[0]
	OS.add_logger(journal)
	for p in parties:
		print("--- ", p)
		if p != "texte":
			await _nouveau()
			await _passe()
			await _cite()
			z = v.zones
			apprendre(["3A1", "3A4", "3D4"])
			await _ville()
			_tenir()
			await renaitre()
			_tenir()
			_revoir()
			dits = []
			c.combat.dans = 1e9
			co._prochain = 1e9
			es = Essai.new(c)
		await call("_" + p)
	check("aucune erreur de script", journal.erreurs.is_empty(), str(journal.erreurs).left(300))
	OS.remove_logger(journal)
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


# --- Outils ------------------------------------------------------------------------------------------------

## Une fonderie royale et une Manufacture royale reliées, et tous les savoirs qu'elles demandent.
func usines() -> void:
	manufacture()
	apprendre(["4A3", "5A1"])
	poser("metallurgie", c.monde.site, 20.0)
	c.avancer(1.0)


## Ce que la condition dit entre parenthèses.
func manque_a(nom: String) -> String:
	return ligne(nom).get_slice("(", 1).trim_suffix(")")


# --- Le document ------------------------------------------------------------------------------------------

func _texte() -> void:
	var doc := FileAccess.get_file_as_string(ARBRE)
	var cinq := doc.get_slice("## Âge V :", 1).get_slice("\n## ", 0)
	var six := doc.get_slice("## Âge VI :", 1).get_slice("\n## ", 0)
	var demandes := cinq.get_slice("### Passage à l'Âge VI", 1)
	check("la recherche : 8 unités, 4 jours, à l'hôtel de ville", demandes.contains("**Recherche de passage :** 8 unités, 4 jours, à : Hôtel de ville.") and Age6.UNITES == 8 and Age6.JOURS == 4.0)
	check("son prix, en unités de l'Âge V : 2 400 pièces et 1 200 fer", cinq.contains("**Unité de coût :** 300 pièces + 150 fer.") and Age6.prix() == PRIX6, str(Age6.prix()))
	check("les trois obligations du document", ["- Sciences, mécanismes et production manufacturière connus.", "- Manufacture royale, fer produit et charbon assuré : un gisement trouvé, ou un contrat signé à la Bourse.", "- Moins de la moitié des travailleurs aux champs"].all(func(x): return demandes.contains(x)) and demandes.get_slice("**Obligatoire**", 1).get_slice("**Au choix", 0).count("\n- ") == OBLIGE6.size() and Age6.CHAMPS == 0.5)
	check("deux au choix sur quatre, les mêmes", ["**Au choix, 2 sur 4**", "- Trésor de 12 mois de dépenses", "- Cartographie, galion et commerce lointain.", "- Administration et fiscalité.", "- Production régulière de tissus."].all(func(x): return demandes.contains(x)) and demandes.get_slice("**Au choix", 1).count("\n- ") == CHOIX6.size() and Age6.SAVOIRS == 2 and Village.VOIES[5] == 2 and Age6.TRESOR_J == 12)
	check("le bâtiment principal change sur place", six.contains("| Préfecture ★ | Hôtel de ville (V) | rien | Bâtiment principal |") and Age6.FORMES.tente.nom == "Préfecture" and Age6.FORMES.tente.sert == "Bâtiment principal")
	check("les monuments des zones sont ceux du tableau", doc.contains("| VI | Halle aux grains ★ | Préfecture | Grand magasin ★ |") and Age6.FORMES.grenier.nom == "Halle aux grains" and Age6.FORMES.halle.nom == "Grand magasin")
	check("la date d'entrée et son année", doc.contains("| VI Révolution industrielle | 1800 |") and Age2.DATES[6] == "l'an 1800" and Age2.ANNEES[6] == 1800)
	check("une date et un nom pour chaque âge du jeu", Age2.DATES.size() == Fichier.AGES + 1 and Age2.ANNEES.size() == Fichier.AGES + 1 and load("res://bench/parties.gd").LIEUX.size() == Fichier.AGES + 1 and Fichier.AGES >= 6)
	var modeles: Array = Age6.FORMES.values().map(func(f): return f.modele)
	for x in Age6.REFAITS.values() + Age6.ETAGES.values() + Age6.IMMEUBLES.values():
		modeles.append_array(["", "_OS"].map(func(fin): return x.modele + fin))
	for x in ["FERMETTE", "FABRIQUE", "LOGIS", "LOGIS_ETAGE", "LOGIS_IMMEUBLE", "BOUTIQUE", "BOUTIQUE_ETAGE", "BOUTIQUE_IMMEUBLE"]:
		modeles.append_array(["_B", "_B_OS"].map(func(fin): return "age_06/AGE06_" + x + fin))
	check("chaque modèle existe, avec sa charpente et sa variante", modeles.all(func(m): return ResourceLoader.exists(Dessin._chemin(m))), str(modeles.filter(func(m): return not ResourceLoader.exists(Dessin._chemin(m)))))
	check("on refait les mêmes maisons qu'à l'Âge V, et les fabriques", Age6.REFAITS.keys() == Age5.REFAITS.keys() + ["fabrique"] and Age6.ETAGES.keys() == Age5.ETAGES.keys() and Age6.IMMEUBLES.keys() == Age5.IMMEUBLES.keys())
	check("avec les mêmes places", Age6.ETAGES.keys().all(func(x): return ["famille", "loge"].all(func(q): return Age6.ETAGES[x].get(q, 0) == Age5.ETAGES[x].get(q, 0))))
	var hauts := {}
	for x in Age6.FORMES.values() + Age6.ETAGES.values() + Age6.IMMEUBLES.values():
		var haut := _haut_de(Dessin._chemin(x.modele))
		if absf(haut - x.haut) > 4.0:
			hauts[x.modele] = [haut, x.haut]
	check("la hauteur donnée à chacun est celle de son modèle, à la cheminée près", hauts.is_empty(), str(hauts))
	var icones: Dictionary = load("res://bench/ui_fx.gd").ICON_PATHS
	check("chaque icône existe", Age6.FORMES.values().all(func(f): return not f.has("icone") or icones.has(f.icone)))
	var noms_ := {}
	for r in Age6.RACINES:
		for f in Age6.FINS:
			for s in f:
				noms_[r + s] = true
	check("360 prénoms, tous différents", noms_.size() == 360 and Age6.RACINES.size() * Age6.FINS.size() * 2 == 360, str(noms_.size()))
	check("aucun n'était porté à l'Âge V", Age5.RACINES.all(func(r): return Age5.FINS.all(func(f): return not noms_.has(r + f[0]) and not noms_.has(r + f[1]))))
	var sommets := func(femme: bool, age: int) -> PackedVector3Array: return Corps.maille_personne(femme, 1, age).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	check("d'autres habits qu'à l'Âge V, pour les femmes et pour les hommes", [true, false].all(func(s): return sommets.call(s, 6) != sommets.call(s, 5)))
	# Les fumées sortent des cheminées : une par conduit, au-dessus du toit, dans la cour.
	var feux: Dictionary = Fumee.CHEMINEES
	check("les fabriques de l'âge fument, chacune par ses cheminées", feux["age_06/AGE06_FABRIQUE"].size() == 1 and feux["age_06/AGE06_FABRIQUE_B"].size() == 2 and ["age_06/AGE06_FABRIQUE", "age_06/AGE06_FABRIQUE_B"].all(func(m): return feux[m].all(func(q): return _tuyau(Dessin._chemin(m), q))), str(feux))


## Le sommet de ce modèle.
func _haut_de(ou: String) -> float:
	return _maille_de(load(ou).instantiate()).get_aabb().end.y


## Il y a bien un conduit juste sous ce point : des sommets du modèle à moins de 70 cm, à 60 cm près en hauteur.
func _tuyau(ou: String, q: Vector3) -> bool:
	var m := _maille_de(load(ou).instantiate())
	var pres_ := 0
	for i in m.get_surface_count():
		for p: Vector3 in m.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
			if absf(p.y - q.y) < 0.6 and Vector2(p.x - q.x, p.z - q.z).length() < 0.7:
				pres_ += 1
	return pres_ > 6


# --- Les conditions et la recherche ---------------------------------------------------------------------------

func _conditions() -> void:
	z._pousse = -1.0e9
	var s: Dictionary = c.gens.stock
	s["or"] = 0
	check("à l'entrée de l'Âge V : sept conditions, dont quatre au choix", v.conditions().map(func(x): return x.nom) == OBLIGE6 + CHOIX6 and v.conditions().filter(func(x): return x.choix).map(func(x): return x.nom) == CHOIX6)
	check("rien n'est rempli, sauf les métiers : personne ne cultive", remplies4() == ["Métiers"], str(remplies4()))
	check("aucun nombre d'habitants à atteindre", not v.conditions().any(func(x): return "habitant" in x.texte))
	check("la recherche se refuse, avec la première qui manque", v.empeche(t, Age2.PASSAGE).begins_with("Il manque : ") and not v.lancer(t, Age2.PASSAGE), v.empeche(t, Age2.PASSAGE))
	# L'industrie, pièce par pièce.
	var dits_: Array[String] = [manque_a("Industrie")]
	manufacture()
	dits_.append(manque_a("Industrie"))
	apprendre(["4A3"])
	var fo := poser("metallurgie", c.monde.site, 20.0)
	c.avancer(1.0)
	dits_.append(manque_a("Industrie"))
	apprendre(["5A1"])
	v.royaume.charbon.clear()
	c.avancer(1.0)
	dits_.append(manque_a("Industrie"))
	check("l'industrie nomme ce qui manque, jusqu'au charbon", dits_ == ["il manque : manufacture royale, fonderie royale, charbon", "il manque : fonderie royale, charbon", "il manque : fonderie royale, charbon", "il manque : charbon"] and not "Industrie" in remplies4(), str(dits_))
	v.royaume.charbon.append(c.monde.site + Vector2(90, 0))
	check("un gisement suffit", "Industrie" in remplies4() and not "manque" in ligne("Industrie"), ligne("Industrie"))
	v.royaume.charbon.clear()
	halle()
	garnir()
	check("un contrat aussi", not "Industrie" in remplies4() and v.contrats.signer("charbon") and "Industrie" in remplies4(), v.contrats.refuse("charbon"))
	fo.route = false
	check("sans route, la fonderie ne compte pas", manque_a("Industrie") == "il manque : fonderie royale", ligne("Industrie"))
	fo.route = true
	ma.route = false
	check("ni la manufacture", manque_a("Industrie") == "il manque : manufacture royale", ligne("Industrie"))
	ma.route = true
	# Les savoirs : manufacture() a donné les deux derniers.
	var etapes := ["Savoirs des manufactures" in remplies4()]
	for code in ["5A1", "5A2", "5A3"]:
		v.acquis.erase(code)
		etapes.append("Savoirs des manufactures" in remplies4())
		v.acquis[code] = true
	check("il faut les trois savoirs", etapes == [true, false, false, false], str(etapes))
	# Les métiers.
	peuple(20)
	c.gens.arreter(g)
	var fermes: Array = loger(g.slice(0, 10), "agricole", zone("agricole", 10, 60))
	c.avancer(1.0)
	var qui: int = v.travailleurs().size()
	check("la moitié aux champs, c'est trop", fermes.size() == 10 and qui == 20 and "(10 sur 20)" in ligne("Métiers") and not "Métiers" in remplies4(), ligne("Métiers"))
	c.gens.arreter(g.slice(0, 10))
	check("un paysan qui se repose reste un paysan", "(10 sur 20)" in ligne("Métiers"), ligne("Métiers"))
	peuple(21)
	check("une personne de plus ailleurs : c'est bon", "(10 sur 21)" in ligne("Métiers") and "Métiers" in remplies4(), ligne("Métiers"))
	g[-1].arme = "defenseur"
	check("un soldat n'est pas un travailleur", "(10 sur 20)" in ligne("Métiers") and not "Métiers" in remplies4(), ligne("Métiers"))
	g[-1].arme = ""
	var pa := poser("parcelles", c.monde.fertiles[0].pos)
	c.gens.employer([g[-1]], pa)
	attendre(func(): return "(11 sur 21)" in ligne("Métiers"), 60.0)
	check("quelqu'un que l'on envoie cultiver compte aussi", "(11 sur 21)" in ligne("Métiers") and not "Métiers" in remplies4(), ligne("Métiers"))
	c.gens.arreter([g[-1]])
	peuple(24)
	c.avancer(1.0)
	garnir()
	s["or"] = 0
	check("les trois obligations, sans aucun choix : la demande le dit", remplies4() == OBLIGE6 and v.attend_passage() == "2 des quatre conditions au choix : trésor, terres lointaines, administration, tissus", "%s %s" % [remplies4(), v.attend_passage()])
	# Les choix, un par un.
	co._sorties = [0]
	s["or"] = Age6.TRESOR_MIN - 1
	var avant: bool = "Trésor" in remplies4()
	s["or"] = Age6.TRESOR_MIN
	check("le trésor : 3 000 pièces au moins ; un seul choix ne suffit pas", not avant and "Trésor" in remplies4() and "12 mois de dépenses en caisse : 3 000 pièces (3 000)" in ligne("Trésor") and not v.pret_a_passer(), ligne("Trésor"))
	co._sorties = [400]
	co._comptes = [0]
	co._midi = 1.0
	check("plus si la ville dépense plus", not "Trésor" in remplies4() and "4 800 pièces (3 000)" in ligne("Trésor"), ligne("Trésor"))
	co._sorties = [0]
	apprendre(["5C1"])
	avant = "Administration" in remplies4()
	apprendre(["5C2"])
	check("l'administration : les deux savoirs", not avant and "Administration" in remplies4() and v.pret_a_passer(), v.attend_passage())
	v.acquis.erase("5C1")
	check("la fiscalité seule ne suffit pas", not "Administration" in remplies4() and not v.pret_a_passer())
	ind.tissus = [60, 60, 60]
	avant = "Tissus" in remplies4()
	ind.tissus = [60, 59, 75, 400]
	avant = avant or "Tissus" in remplies4()
	check("les tissus : trois jours entiers, sans un jour plus faible ; aujourd'hui ne compte pas", not avant and "(59)" in ligne("Tissus"), ligne("Tissus"))
	ind.tissus = [60, 91, 75, 0]
	check("soixante par jour, trois jours de suite", "Tissus" in remplies4() and "60 tissus par jour, 3 jours de suite (60)" in ligne("Tissus") and v.pret_a_passer(), ligne("Tissus"))
	ind.tissus = [0]
	apprendre(["4A4", "4C1", "5B1"])
	var na := naval()
	garnir()
	s["or"] = 3000
	apprendre(["5B2"])
	avant = "Terres lointaines" in remplies4()
	v.royaume.decouvrir("valdora")
	v.cite.atteler(na, "valdora", true)
	avant = avant or "Terres lointaines" in remplies4()
	v.cite.atteler(na, "valdora", true, "galion")
	check("les terres lointaines : un galion, pas un simple navire", not avant and "Terres lointaines" in remplies4() and v.pret_a_passer(), v.attend_passage())
	v.acquis.erase("5B1")
	check("et la Cartographie", not "Terres lointaines" in remplies4())
	v.acquis["5B1"] = true
	# La recherche.
	s.pierre = 1199
	check("il faut 1 200 de fer", v.empeche(t, Age2.PASSAGE) == "Il manque 1 fer.", v.empeche(t, Age2.PASSAGE))
	s.pierre = 1200
	s["or"] = 3000
	check("elle se lance et se paie", v.lancer(t, Age2.PASSAGE) and s.pierre == 0 and s["or"] == 600, str(s))
	check("la payer n'entame ni le trésor ni les dépenses", co.depenses() == 0.0 and "Trésor" in remplies4() and "(3 000)" in ligne("Trésor") and v.pret_a_passer(), ligne("Trésor"))
	check("aucune crise", not cr.en_cours() and dit("crise").is_empty())
	check("une seule recherche à la fois", v.empeche(t, Age2.PASSAGE) == "Recherche en cours")
	v.annuler(t, 0)
	check("annulée : tout est rendu", s.pierre == 1200 and s["or"] == 3000, str(s))
	v.lancer(t, Age2.PASSAGE)
	check("quatre jours, un quart de moins avec l'écriture", pres(v.duree(Age2.PASSAGE), 4.0 * JOUR * (Age3.ECRITURE if v.sait("3B1") else 1.0) * (Age4.PRESSE if v.sait("4B3") else 1.0)), str(v.duree(Age2.PASSAGE)))
	garnir()
	c.avancer(JOUR)
	var a: float = v.avance(Age2.PASSAGE)
	check("elle avance", a > 0.2, str(a))
	fo.route = false
	c.avancer(5.0)
	check("une condition perdue : elle attend et dit pourquoi", v.avance(Age2.PASSAGE) == a and "fonderie royale" in v.attend(t), v.attend(t))
	fo.route = true
	attendre(func():
		s.nourriture = 9000
		return v.age == 6, JOUR * 6.0, 5.0)
	check("au bout des quatre jours : l'Âge VI, à quelques personnes", v.age == 6 and v.habitants() < 120 and not v.en_recherche(Age2.PASSAGE), "%d %d %.2f %s" % [v.age, v.habitants(), v.avance(Age2.PASSAGE), v.attend(t)])
	c._parti = true


# --- Les dépenses et les tissus -----------------------------------------------------------------------------------

func _comptes() -> void:
	usines()
	halle()
	garnir()
	var s: Dictionary = c.gens.stock
	co._comptes = [0]
	co._sorties = [0]
	co._midi = 0.0
	var avant: int = s["or"]
	v.cite.echanger(ha, "bois", true)
	var achat: int = avant - s["or"]
	check("un achat au marché est une dépense", achat > 0 and co._sorties == [achat], "%d %s" % [achat, co._sorties])
	v.cite.echanger(ha, "bois", false)
	check("une vente n'en retire rien", co._sorties == [achat] and co.benefice() > -achat, str(co._sorties))
	v._payer({"or": 300})
	check("bâtir, chercher ou former n'en est pas une", co._sorties == [achat])
	# Un contrat : chaque livraison.
	v.contrats.signer("charbon")
	dits = []
	avant = s["or"]
	attendre(func(): return not dit("livraison").is_empty(), JOUR * 3.0)
	check("une livraison d'un contrat en est une", not dit("livraison").is_empty() and co._sorties.reduce(func(x, y): return x + y, 0) == achat + v.contrats.prix("charbon"), "%s, %d" % [co._sorties, v.contrats.prix("charbon")])
	v.contrats.rompre("charbon")
	# Ce que l'on rend à la banque.
	apprendre(["5C3"])
	var ba := poser("banque", c.monde.site, 26.0)
	riche(5000)
	co._sorties = [0]
	co._comptes = [3000]
	co._midi = 60.0
	check("on emprunte : ce n'est pas une dépense", v.royaume.emprunter(ba) and co._sorties == [0], v.royaume.refuse_emprunt(ba))
	z.part = 0.0
	avant = v.royaume.du
	v.royaume.avancer(JOUR)
	check("rendre l'emprunt en est une", avant > v.royaume.du and co._sorties == [avant - v.royaume.du], "%d %s" % [avant - v.royaume.du, co._sorties])
	# La moyenne d'un jour.
	co._comptes = [0]
	co._sorties = [100]
	co._midi = 30.0
	check("la première journée compte entière", pres(co.depenses(), 100.0) and Age6.tresor(co.depenses()) == Age6.TRESOR_MIN, str(co.depenses()))
	co._comptes = [0, 0, 0]
	co._sorties = [1000, 1000, 500]
	co._midi = JOUR * 0.5
	check("puis la moyenne des jours passés : 2 500 pièces en deux jours et demi", pres(co.depenses(), 1000.0) and Age6.tresor(co.depenses()) == 12000, str(co.depenses()))
	co._comptes = [0, 0, 0, 0, 0]
	co._sorties = [900, 1, 2, 3, 4]
	co._midi = JOUR - 1.0
	co._compter_le_jour(1.5)
	check("un jour s'oublie après cinq, comme les gains", co._sorties == [1, 2, 3, 4, 0] and co._comptes.size() == 5, str(co._sorties))
	# Des tissus, avec de vrais tisserands.
	var ti := poser("manufacture_tissus", c.monde.site, 24.0)
	poser("point_eau", c.monde.site, 14.0)
	peuple(24)
	c.gens.arreter(g)
	riche(5000)
	s.nourriture = 50000
	s.tissu = 0
	c.gens.employer(g.slice(0, 3), ti)
	attendre(func(): return s.tissu > 0, 90.0)
	check("chaque tissu se compte le jour où il est fait", ind.tissus[-1] == s.tissu and s.tissu > 0, "%s %d" % [ind.tissus, s.tissu])
	ind.tissus = [0]
	ind._midi = 0.0
	var vus := []
	for _j in 3:
		attendre(func(): return ind.tissus.size() > vus.size() + 1, JOUR * 1.5)
		vus.append(ind.tissus_par_jour())
	check("trois tisserands en font assez, trois jours de suite", vus.slice(0, 2) == [0, 0] and vus[2] >= Age6.TISSUS and ind.tissus.size() == 4, "%s %s" % [vus, ind.tissus])
	attendre(func(): return ind.tissus[-1] > 5 and ind._midi > 20.0, JOUR * 1.5)
	c.gens.arreter(g)
	var fait: int = ind.tissus[-1]
	attendre(func(): return ind.tissus[-1] == 0, JOUR * 1.5)
	check("le plus ancien s'oublie", ind.tissus.size() == 4 and ind.tissus[2] == fait, "%s, %d" % [ind.tissus, fait])
	c._parti = true


# --- Ce qui change et ce qui reste ----------------------------------------------------------------------------------

func _passer() -> void:
	completer()
	check("la ville complète est prête", v.pret_a_passer() and es.manques.is_empty(), "%s %s" % [v.attend_passage(), es.manques])
	check("elle remplit les sept conditions", remplies4() == OBLIGE6 + CHOIX6, str(remplies4()))
	var savait: Array = v.acquis.keys()
	var places: Array = v.batiments.values().map(func(b): return [b.n, b.type, b.pos, b.fait, b.tour])
	var qui: Array = g.map(func(p): return [p.nom, p.pos, p.femme, p.habitant, p.poste, p.arme])
	var stock: Dictionary = c.gens.stock.duplicate()
	var dire := func(): return [v.logements(), v.habitants(), v.cadence("arbre"), v.routes.mailles.size(), v.degats(), v.plafond(), z.part, v.territoire(), v.population_max(), co.benefice(), co.depenses(), v.contrats.signes.duplicate(), ind.tissus.duplicate(), v.royaume.regions.duplicate()]
	var avant: Array = dire.call()
	var autres := {}
	var types: Array = v.types()
	for x in types:
		autres[x] = v.forme(x).nom
	check("les noms d'avant", [v.infos(t).nom, v.forme("grenier").nom, v.forme("halle").nom] == ["Hôtel de ville", "Ferme royale", "Bourse"])
	v._passer()
	check("l'Âge VI : toujours une ville, dirigée de la préfecture", v.age == 6 and [v.lieu(), v.du_lieu(), v.le_lieu(), v.maison(), v.de_la_maison(), v.a_la_maison()] == ["ville", "de la ville", "la ville", "la préfecture", "de la préfecture", "à la préfecture"], str([v.lieu(), v.maison(), v.de_la_maison(), v.a_la_maison()]))
	check("le Grand magasin, dans une phrase", [v.la_halle(), v.de_la_halle(), v.a_la_halle()] == ["le Grand magasin", "du Grand magasin", "au Grand magasin"], str([v.la_halle(), v.de_la_halle(), v.a_la_halle()]))
	check("les mêmes bâtiments, aux mêmes places, et les mêmes réserves", v.batiments.values().map(func(b): return [b.n, b.type, b.pos, b.fait, b.tour]) == places and c.gens.stock == stock)
	check("les évolutions connues le restent, aucune n'est donnée", v.acquis.keys() == savait)
	check("trois bâtiments changent de nom, tous les autres gardent le leur", [v.infos(t).nom, v.forme("grenier").nom, v.forme("halle").nom] == ["Préfecture", "Halle aux grains", "Grand magasin"] and autres.keys().filter(func(x): return v.forme(x).nom != autres[x]).all(func(x): return x in ["tente", "grenier", "halle", "marche"]), str(autres.keys().filter(func(x): return v.forme(x).nom != autres[x])))
	check("logements, habitants, travail, routes, réserve, part, comptes et contrats ne changent pas", dire.call() == avant, "%s\n%s" % [avant, dire.call()])
	check("les huit bâtiments de l'âge à bâtir, rien de perdu", v.types().filter(func(x): return not x in types) == Age6.BATS.keys() and types.all(func(x): return x in v.types()), str(v.types().filter(func(x): return not x in types)))
	check("la Halle aux grains moud toujours, le Grand magasin tient les foires et les contrats, l'industrie tourne", v.sait("4B2") and z.refuse("foire") == "" and v.actifs("grenier").size() > 0 and v.actifs("halle").size() == 1 and v.contrats.refuse("bois") == "" and not ind.monument().is_empty() and z.refuse("commande") == "", "%s %s %s" % [z.refuse("foire"), v.contrats.refuse("bois"), z.refuse("commande")])
	check("chacun a un descendant, au même endroit, dans la même maison, au même travail, avec la même arme", range(g.size()).all(func(i): return g[i].ancetre == qui[i][0] and g[i].nom != qui[i][0] and g[i].pos == qui[i][1] and g[i].habitant == qui[i][3] and g[i].poste == qui[i][4] and g[i].arme == qui[i][5]))
	check("des prénoms du XIXe siècle, tous différents", g.all(func(p): return Age6.RACINES.any(func(r): return p.nom.begins_with(r))) and range(g.size()).all(func(i): return range(i).all(func(j): return g[i].nom != g[j].nom)), noms(g).left(300))
	check("l'âge suivant a ses sept conditions, aucune n'est remplie", v.conditions().size() == 7 and remplies4().is_empty() and v.empeche(t, Age2.PASSAGE).begins_with("Il manque : ") and not es.dernier_age(), v.empeche(t, Age2.PASSAGE))
	await laisser_passer()
	c.hud.nouvel_age.fermer()
	garnir()
	c.combat.dans = 1e9
	c.avancer(0.5)
	check("le moulin tourne à la Halle aux grains", v.moulin and v.infos(v.actifs("grenier")[0]).nom == "Halle aux grains")
	check("chaque modèle de l'âge est posé", [[t, "PREFECTURE"], [v.actifs("grenier")[0], "HALLE_AUX_GRAINS"], [v.actifs("halle")[0], "GRAND_MAGASIN"]].all(func(x): return ("age_06/AGE06_" + x[1]) in modele(x[0]).resource_path), str([modele(t).resource_path, modele(v.actifs("halle")[0]).resource_path]))
	var h: Dictionary = v.actifs("halle")[0]
	h.route = false
	check("inactif, il le dit au masculin", v.halle_inactive().begins_with("le Grand magasin est inactif : ") and v.contrats.refuse("bois").begins_with("Le Grand magasin est inactif : "), v.contrats.refuse("bois"))
	h.route = true
	dits = []
	_ecouter()
	check("la ville accueille encore", v.lancer(t, "personne"), v.empeche(t, "personne"))
	attendre(func(): return dit("arrivee").size() > 0, 200.0)
	check("avec un prénom de l'Âge VI, sans ancêtre", g[-1].ancetre == "" and Age6.RACINES.any(func(r): return g[-1].nom.begins_with(r)), g[-1].nom)
	c.combat.dans = 1.0
	c.avancer(3.0)
	check("les raids continuent", c.combat.en_cours())
	c.combat.pillards.clear()
	c._parti = true


# --- La ville refaite, fabriques comprises --------------------------------------------------------------------------------

func _rues() -> void:
	manufacture()
	peuple(26)
	c.gens.arreter(g)
	z._pousse = -1.0e9
	var fermes: Array = loger(g.slice(0, 5), "agricole", zone("agricole", 5, 60))
	var logis: Array = loger(g.slice(5, 8), "residentielle", zone("residentielle", 3))
	var usines_: Array = loger(g.slice(8, 10), "industrielle", zone("industrielle", 3))
	var toutes: Array = fermes + logis + usines_
	garnir()
	check("à l'Âge V : maisons et fermes de l'âge, fabriques à elles", toutes.size() == 10 and (fermes + logis).all(func(b): return b.get("refait", 0) == 5 and _de_l_age(b, 5)) and usines_.all(func(b): return not b.has("refait") and "AGE05_FABRIQUE" in modele(b).resource_path), str(toutes.map(func(b): return b.get("refait", 0))))
	await renaitre()
	var r = v.rues
	r.pause = true
	c.avancer(0.5)
	var attendues: Array = toutes.map(func(b): return b.n)
	var prevues: Array = []
	for type in r.reste:
		for x in r.reste[type]:
			prevues.append_array(x)
	attendues.sort()
	prevues.sort()
	check("toutes sont à refaire, les fabriques aussi", prevues == attendues and r.reste.has("industrielle") and r.faites == 0, "%s\n%s" % [prevues, attendues])
	check("en attendant, chacune garde l'aspect qu'elle avait", toutes.all(func(b): return "AGE05_" in modele(b).resource_path), str(toutes.map(func(b): return modele(b).resource_path.get_file())))
	r.pause = false
	garnir()
	c.gens.stock.pierre = 1000
	var devant: Array = r.reste.keys().reduce(func(l, x): return l + r.reste[x][0], [])
	c.avancer(0.5)
	check("cinq fer par bâtiment", c.gens.stock.pierre == 1000 - Age4.RUE_PIERRE * devant.size(), "%d bâtiments, %d" % [devant.size(), 1000 - c.gens.stock.pierre])
	var vu := ""
	for _i in 400:
		if vu == "" and r.en_cours():
			c.avancer(1.0)
			for n in r.chantiers():
				if r.etape(v.batiments[n]) == 1 and v.batiments[n].type == "fabrique":
					c.dessin._edifier(v.batiments[n])
					vu = modele(v.batiments[n]).resource_path
	check("une fabrique passe par sa charpente de l'Âge VI", "AGE06_FABRIQUE" in vu and "_OS." in vu, vu)
	garnir()
	attendre(func(): return not r.en_cours(), JOUR * 5.0, 1.0)
	check("tout est refait dans les matières de l'Âge VI", not r.en_cours() and toutes.all(func(b): return b.refait == 6 and _de_l_age(b, 6)), str(toutes.map(func(b): return [b.get("refait", 0), modele(b).resource_path.get_file()])))
	check("les habitants sont restés chez eux", toutes.all(func(b): return b.habitant > 0))
	apprendre(["4A4"])
	await images(4)
	check("les Techniques de construction ajoutent l'étage de l'Âge VI", logis.all(func(b): return "AGE06_LOGIS_ETAGE" in modele(b).resource_path and z.famille_max(b) == 20), modele(logis[0]).resource_path)
	apprendre(["5D2"])
	await images(4)
	check("les immeubles, l'étage d'après, avec moitié plus de places", logis.all(func(b): return "AGE06_LOGIS_IMMEUBLE" in modele(b).resource_path and z.famille_max(b) == int(20 * Age5.IMMEUBLE)), "%s %d" % [modele(logis[0]).resource_path, z.famille_max(logis[0])])
	var neuve := poser("maison", c.monde.site + Vector2(60, -60))
	await images(3)
	check("une maison neuve est déjà de l'âge", neuve.refait == 6 and "AGE06_MAISON_IMMEUBLE" in modele(neuve).resource_path and v.logements() > 0 and v.infos(neuve).loge == int(30 * Age5.IMMEUBLE), modele(neuve).resource_path)
	batir_zone("industrielle", 1)
	await images(3)
	var derniere: Dictionary = v.finis("fabrique")[-1]
	check("une fabrique neuve aussi", derniere.refait == 6 and _de_l_age(derniere, 6), str([derniere.get("refait", 0), modele(derniere).resource_path]))
	c._parti = true


# --- L'écran ----------------------------------------------------------------------------------------------------------------

func _ecran() -> void:
	completer()
	garnir()
	await touche(KEY_H)
	await images(6)
	var bulle: String = case_de(Age2.PASSAGE).tooltip_text.replace("\u00a0", " ")
	check("la case du passage : ce qui change, le prix, la durée, et pas de crise", case_de(Age2.PASSAGE).text.begins_with("Passer à\nl'Âge VI") and ["Passer à l'Âge VI · Révolution industrielle", "la ville se refait rue par rue", "2 400 pièces, 1 200 fer"].all(func(x): return x in bulle) and not "crise" in bulle, bulle)
	await touche(KEY_T)
	await images(3)
	var arbre_: String = textes(c.hud.arbre)
	check("l'arbre dit les sept conditions", "Vers l'Âge VI · Révolution industrielle" in arbre_ and v.conditions().all(func(x): return str(x.texte).replace("\u00a0", " ") in arbre_) and arbre_.count("Au choix : ") == 4, arbre_.left(900))
	await touche(KEY_ESCAPE)
	c.gestion.ouvrir("passage")
	await images(4)
	var dit_: Array = c.gestion._passage()[3].l.map(func(x): return [x.nom, x.val])
	check("Gestion : sept conditions, cinq à remplir", dit_.map(func(x): return x[0]) == OBLIGE6 + CHOIX6 and dit_.all(func(x): return x[1] == "rempli") and c.gestion.ch.passage_sur() == 5 and c.gestion.ch.passage() == 5, "%d sur %d %s" % [c.gestion.ch.passage(), c.gestion.ch.passage_sur(), dit_])
	check("la phrase et la fiche disent trois conditions, comme les règles", v.demande().begins_with("Les trois premières, et deux") and str(c.gestion.ch.fiches.passage[6]) == "Trois conditions, et deux des quatre autres au choix.", "%s / %s" % [v.demande(), c.gestion.ch.fiches.passage[6]])
	var rangs: Array = c.gestion.find_children("*", "Button", true, false).filter(func(b): return b.get("genre") == "effet" and b.is_visible_in_tree())
	check("chaque phrase tient dans sa ligne, et les lignes ne se chevauchent pas", rangs.size() == 7 and rangs.all(func(b): return b._dessous.get_size().x <= b.size.x + 1.0 and b.custom_minimum_size.y >= b._dessous.get_size().y + 24.0) and range(1, rangs.size()).all(func(i): return rangs[i].position.y >= rangs[i - 1].position.y + rangs[i - 1].size.y), str(rangs.map(func(b): return [b._dessous.get_line_count(), b.custom_minimum_size.y])))
	c.gestion.fermer()
	await images(2)
	# Le passage.
	v.lancer(t, Age2.PASSAGE)
	for e in t.file:
		e.t = v.duree(Age2.PASSAGE) - 2.0
	garnir()
	c.gens.stock.pierre = 0
	c.avancer(3.0)
	c.pause = false
	c._fx.reduce = false
	await images(4)
	check("l'écran du passage couvre le jeu", c.passage != null and c.arrete() and v.age == 6)
	var dates := {}
	var debut := Time.get_ticks_msec()
	while c.passage != null and not dates.has("Vers " + Age2.DATES[6]) and Time.get_ticks_msec() - debut < 12000:
		for l in c.passage.find_children("*", "Label", true, false):
			if "l'an " in l.text or "av. J.-C." in l.text:
				dates[l.text] = true
		await process_frame
	check("la date court de l'an 1450 à l'an 1800", dates.has("Vers l'an 1800") and dates.keys().filter(func(x): return x.begins_with("l'an ") and int(x.trim_prefix("l'an ")) > 1450 and int(x.trim_prefix("l'an ")) < 1800).size() >= 3, str(dates.keys()).left(300))
	await touche(KEY_ESCAPE)
	await laisser_passer()
	c._fx.reduce = true
	c.pause = true
	check("les couleurs et la musique sont celles de l'Âge VI", Kit.age == 6 and root.get_node("Musique").morceau.begins_with("age_06_"), root.get_node("Musique").morceau)
	check("le coin dit la ville", c.hud._camp_titre.text == "La ville" and c.hud._camp_age.text == "Âge VI · Révolution industrielle", c.hud._camp_titre.text + c.hud._camp_age.text)
	var annonce := textes(c.hud.nouvel_age)
	check("une fenêtre dit ce qui a changé", c.hud.nouvel_age.visible and ["Âge VI · Révolution industrielle", "l'an 1800", "La préfecture", "La Halle aux grains", "Elle a remplacé la Ferme royale", "Le Grand magasin", "Il a remplacé la Bourse", "La ville se refait rue par rue", "contre 5 fer par maison", "%s descend %s" % [g[0].nom, Passage.de(g[0].ancetre)], "Rien n'est perdu", "%d évolutions" % v.combien_acquises()].all(func(x): return x in annonce), annonce)
	check("elle tient à l'écran", root.get_visible_rect().encloses(c.hud.nouvel_age.find_children("*", "PanelContainer", true, false)[0].get_global_rect()), str(c.hud.nouvel_age.find_children("*", "PanelContainer", true, false)[0].get_global_rect()))
	await touche(KEY_ESCAPE)
	await images(3)
	check("Échap la ferme", not c.hud.fenetre_ouverte())
	garnir()
	c.avancer(1.0)
	await images(3)
	var bandeau = c.hud._bandeau
	check("le bandeau dit les rues", bandeau.visible and bandeau._titre.text == "La ville se refait : 0 rue sur %d" % v.rues.total and "matières de l'Âge VI" in bandeau._texte.text, bandeau._titre.text + bandeau._texte.text)
	# Le reste de l'écran.
	c.commandes.choisir([])
	await touche(KEY_H)
	await images(3)
	check("la préfecture : arrivées, et le passage à l'Âge VII", c.hud._titre.text == "Préfecture" and case_de(Age2.PASSAGE).text.begins_with("Passer à\nl'Âge VII") and case_de("famille") != null, c.hud._titre.text)
	for x in [["halle", "Grand magasin"], ["grenier", "Halle aux grains"]]:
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
	var evos: Array = Age6.EVOS.values().map(func(e): return e[0])
	check("l'arbre : l'Âge VI d'abord, évolutions puis bâtiments, ensuite les autres âges, chacun une fois", cartes.size() == une_fois.size() and evos.all(func(n): return cartes.find(n) in range(evos.size())) and (["Préfecture", "Halle aux grains", "Grand magasin"] + Age6.BATS.values().map(func(b): return b.nom)).all(func(n): return cartes.find(n) in range(evos.size(), evos.size() + 3 + Age6.BATS.size() + 1)) and [Age5, Age4, Age3, Age2].all(func(A): return A.EVOS.values().all(func(e): return une_fois.has(e[0]))) and ["Hôtel de ville", "Ferme royale", "Bourse"].all(func(n): return not une_fois.has(n)) and "Âge VI · Bâtiments" in tout, "%d %d %s" % [cartes.size(), une_fois.size(), cartes.slice(0, 24)])
	check("il dit la suite : l'Âge VII", "Vers l'Âge VII · Ère moderne" in tout and not "pas encore dans le jeu" in tout, tout.left(400))
	await touche(KEY_ESCAPE)
	for f in ["aide", "pause"]:
		c.hud.get(f).ouvrir()
		await images(2)
		var mots := textes(c.hud.get(f))
		check("aux mots de l'Âge VI : " + f, ["hôtel de ville", "Ferme royale", "Bourse", "bâtiment administratif", "Grande Halle", "le grenier"].all(func(x): return not x in mots), mots)
		c.hud.get(f).fermer()
	for page in ["ouvrage", "logement", "nourriture", "bois", "pierre", "distance", "champs", "zones", "evolutions"]:
		if not c.gestion.ouverte():
			c.gestion.ouvrir(page)
		else:
			c.gestion.choisir(page)
		await images(2)
		var lu := textes(c.gestion)
		check("Gestion, %s : aux mots de l'âge" % page, ["ôtel de ville", "Ferme royale", "Bourse"].all(func(x): return not x in lu), lu.left(300))
	check("Gestion s'ouvre page par page, « Vers l'âge suivant » à la fin", c.gestion.ouverte() and c.gestion.entete().nom == "La ville" and c.gestion.groupes()[-1][1] == ["evolutions", "passage"], str(c.gestion.groupes()[-1]))
	c.gestion.fermer()
	c._parti = true


# --- Enregistrer ---------------------------------------------------------------------------------------------------------------------

func _garder() -> void:
	z._pousse = -1.0e9
	usines()
	halle()
	quartier(3, 3)
	garnir()
	v.cite.echanger(ha, "pierre", true)
	ind.tissus = [21, 22, 23, 4]
	var sorties: Array = co._sorties.duplicate()
	c.avancer(5.0)
	c.gens.arreter(g)
	var depense: float = co.depenses()
	await rouvrir()
	_revoir()
	check("les dépenses et les tissus se gardent", sorties[-1] > 0 and co._sorties == sorties and pres(co.depenses(), depense) and ind.tissus == [21, 22, 23, 4], "%s %s %s" % [sorties, co._sorties, ind.tissus])
	garnir()
	await renaitre()
	garnir()
	c.enregistrer()
	var ecrit: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Fichier.chemin))
	check("au format du jour", int(ecrit.version) == Fichier.VERSION and Fichier.VERSION >= 23 and Fichier.AGES >= 6 and Fichier.age(Fichier.lire()) == 6)
	attendre(func(): return v.rues.faites >= 1, JOUR * 5.0, 1.0)
	c.avancer(5.0)
	v.rues.pause = true
	var refaits := func(): return v.batiments.values().map(func(b): return [b.n, int(b.get("refait", 0))])
	var avant := _tout_dire()
	avant.ancetres = g.map(func(p): return [p.nom, p.ancetre, p.femme])
	avant.maisons = _etat_zones().maisons
	avant.refaits = refaits.call()
	avant.noms = v.batiments.values().map(func(b): return v.infos(b).nom)
	avant.erase("betes")
	var rues_: Dictionary = v.rues.ecrire()
	await rouvrir()
	_revoir()
	var apres := _tout_dire()
	apres.ancetres = g.map(func(p): return [p.nom, p.ancetre, p.femme])
	apres.maisons = _etat_zones().maisons
	apres.refaits = refaits.call()
	apres.noms = v.batiments.values().map(func(b): return v.infos(b).nom)
	for x in avant:
		check("ville reprise à l'identique : %s" % x, avant[x] == apres[x], "" if avant[x] == apres[x] else ("%s\n   /  %s" % [avant[x], apres[x]]).left(400))
	var r: Dictionary = v.rues.ecrire()
	check("les rues reprennent où elles en étaient", rues_.reste == r.reste and rues_.faites == r.faites and rues_.faites >= 1 and rues_.total == r.total and r.pause, "%s\n%s" % [rues_, r])
	check("aux couleurs et à la musique de l'Âge VI, sans rejouer le passage", Kit.age == 6 and c.passage == null and not c.hud.nouvel_age.visible and root.get_node("Musique").morceau.begins_with("age_06_"), root.get_node("Musique").morceau)
	check("l'accueil sait que la partie est à l'Âge VI", Menu.age_en_cours() == 6 and Menu.reprise().texte.begins_with("la ville de l'Âge VI, jour "), Menu.reprise().get("texte", ""))
	# Une ville de l'Âge V enregistrée avant ce passage (version 20).
	c.enregistrer()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Fichier.chemin))
	d["version"] = 20
	d.village.age = 5
	d.village.commerce.comptes = [120, 40, 0]
	d.village.commerce.erase("sorties")
	d.village.industrie.erase("tissus")
	d.village.rues = {"reste": {}, "pas": {}, "t": {}, "faites": 0, "total": 0, "pause": false}
	for b in d.village.batiments:
		if b.has("refait"):
			b.refait = 5
	var f := FileAccess.open(Fichier.chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	await ouvrir({"action": "reprendre"})
	_noter()
	_reprendre()
	_revoir()
	check("une ville d'avant se rouvre à l'Âge V, ses maisons comme elle les avait", v.age == 5 and Kit.age == 5 and v.infos(t).nom == "Hôtel de ville" and v.batiments.values().filter(func(b): return Age3.LOGIS.has(b.type)).all(func(b): return _de_l_age(b, 5)), str(refaits.call()))
	check("ses dépenses et ses tissus partent de zéro, jour pour jour avec ses gains", co._comptes == [120, 40, 0] and co._sorties == [0, 0, 0] and ind.tissus == [0], "%s %s %s" % [co._comptes, co._sorties, ind.tissus])
	c.avancer(JOUR)
	check("et la journée tourne", co._sorties.size() == co._comptes.size() and co._comptes.size() == 4 and ind.tissus.size() == 2, "%s %s" % [co._comptes, ind.tissus])
	c._parti = true


# --- L'écran d'accueil --------------------------------------------------------------------------------------------------------------------

func _accueil() -> void:
	await renaitre()
	c.enregistrer()
	c._parti = true
	check("la partie est à l'Âge VI", Menu.age_en_cours() == 6)
	Kit.prendre(1)
	load("res://bench/accueil/accueil.gd").decor_actif = true   # d'habitude, les essais sans écran s'en passent
	change_scene_to_file("res://bench/accueil/accueil.tscn")
	var debut := Time.get_ticks_msec()
	while Time.get_ticks_msec() - debut < 30000 and not (current_scene and current_scene.get("decor") != null):
		await process_frame
	await images(30)
	var a = current_scene
	check("la halle de la machine s'ouvre", a.decor != null and a.decor.get_script().resource_path.ends_with("decor_06.gd") and Kit.age == 6)
	var m = a.menu
	check("« Continuer » nomme la ville", "la ville de l'Âge VI" in m._info.text, m._info.text)
	for taille in [Vector2i(1280, 720), Vector2i(1024, 768), Vector2i(1920, 1080)]:
		root.size = taille
		await images(6)
		var vu: Rect2 = root.get_visible_rect()
		var lignes: Array = range(m.combien()).map(func(i): return m.place(i))
		var mots: Array = range(m.combien()).map(func(i): return m.mot(i))
		check("%d × %d : chaque plaque tient à l'écran, sans en toucher une autre, et son nom dedans" % [taille.x, taille.y], lignes.all(func(x): return vu.encloses(x)) and range(lignes.size()).all(func(i): return lignes[i].grow(1.0).encloses(mots[i]) and range(i).all(func(j): return not lignes[i].grow(-1.0).intersects(lignes[j].grow(-1.0)))), "%s %s" % [lignes, mots])
		check("%d × %d : le nom est au milieu de sa plaque" % [taille.x, taille.y], range(lignes.size()).all(func(i): return absf(mots[i].get_center().x - lignes[i].get_center().x) < 2.0), str(mots))
		check("%d × %d : le fronton, les plaques, l'étiquette du bas et le coin ne se touchent pas" % [taille.x, taille.y], lignes[0].position.y >= m.fronton() and vu.encloses(m.pied()) and vu.encloses(m.coin()) and not m.coin().intersects(m.pied()) and lignes.all(func(x): return not x.intersects(m.coin()) and not x.intersects(m.pied())), "%.0f %s %s %s" % [m.fronton(), lignes[0], m.pied(), m.coin()])
		check("%d × %d : la phrase du bas tient sur son étiquette" % [taille.x, taille.y], m._info.get_line_count() * m._info.get_line_height() <= m._info.size.y + 1.0, "%d lignes de %d dans %.0f" % [m._info.get_line_count(), m._info.get_line_height(), m._info.size.y])
	var crans := []
	for i in m.combien():
		var b: Button = m.boutons.values()[i]
		if b.disabled:
			continue
		b.grab_focus()
		await images(4)
		crans.append(a.decor._vise == i)
	check("le levier va au numéro du choix visé", crans.size() >= 5 and crans.all(func(x): return x), str(crans))
	# Un tour de la machine : le balancier, la bielle et la manivelle restent attachés.
	var ecarts := []
	for q in 24:
		var x: float = a.decor.incliner(TAU * q / 24.0)
		var bout: Vector2 = Vector2.from_angle(x) * a.decor.BALANCIER
		var bouton: Vector2 = a.decor.VOLANT + Vector2.from_angle(TAU * q / 24.0) * a.decor.MANIVELLE
		ecarts.append(absf(x) if pres(bout.distance_to(bouton), a.decor.BIELLE, 0.1) else NAN)
	check("le balancier se balance, sans jamais se décrocher", ecarts.max() < 0.6 and ecarts.max() > 0.1 and ecarts.all(func(x): return not is_nan(x)), str(ecarts))
