extends "res://outils/tests/test_commerce.gd"
## Le passage à l'Âge V : les données du document, les conditions une à une, les comptes du commerce, ce qui change
## et ce qui reste, la ville refaite une deuxième fois, l'écran, la sauvegarde. En huit parties, à lancer en même
## temps : godot --headless --path . -s res://outils/tests/test_age5.gd --
## texte|conditions|comptes|passer|rues|ecran|garder|accueil
## Sans nom : toutes, l'une après l'autre. Écrit dans user://essai_age5_*.json.

const Essai := preload("res://bench/ages/essai.gd")
const OBLIGE5 := ["Savoirs de la ville", "Monuments", "Commerce"]
const CHOIX5 := ["Imprimerie", "Navigation", "Poudre", "Moulin"]
const PRIX5 := {"bois": 1200, "or": 800}

var es                     # bâtit la ville complète, comme l'environnement de test


func _tout() -> void:
	var a := OS.get_cmdline_user_args()
	var parties: Array = Array(a) if not a.is_empty() else ["texte", "conditions", "comptes", "passer", "rues", "ecran", "garder", "accueil"]
	Fichier.chemin = "user://essai_age5_%s.json" % parties[0]
	Preferences.chemin = "user://essai_age5_%s.cfg" % parties[0]
	OS.add_logger(journal)
	for p in parties:
		print("--- ", p)
		if p != "texte":
			await _nouveau()
			await _passe()
			await _cite()
			z = v.zones
			apprendre(["3A1", "3A4", "3D4"])
			if p != "rues":
				await _ville()
			_tenir()
			co = v.commerce
			es = Essai.new(c)
		await call("_" + p)
	check("aucune erreur de script", journal.erreurs.is_empty(), str(journal.erreurs).left(300))
	OS.remove_logger(journal)
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


# --- Outils ------------------------------------------------------------------------------------------------

## La ville complète, prête à passer.
func completer() -> void:
	z._pousse = -1.0e9
	es.completer()
	es.remplir()
	c.combat.dans = 1e9
	_noter()


## L'Âge V s'ouvre et sa fenêtre est fermée.
func renaitre() -> void:
	v._passer()
	await laisser_passer()
	c.hud.nouvel_age.fermer()
	c.pause = true
	await images(3)


## On voit cette maison refaite à cet âge, et non sa charpente.
func _de_l_age(b: Dictionary, a: int) -> bool:
	var ou: String = modele(b).resource_path
	return ("age_%02d/AGE%02d_" % [a, a]) + str(b.type).to_upper() in ou and not "_OS." in ou


func ligne(nom: String) -> String:
	return v.conditions().filter(func(x): return x.nom == nom)[0].texte.replace("\u00a0", " ")


# --- Le document ------------------------------------------------------------------------------------------

func _texte() -> void:
	var doc := FileAccess.get_file_as_string(ARBRE)
	var quatre := doc.get_slice("## Âge IV :", 1).get_slice("\n## ", 0)
	var cinq := doc.get_slice("## Âge V :", 1).get_slice("\n## ", 0)
	var demandes := quatre.get_slice("### Passage à l'Âge V", 1)
	check("la recherche : 8 unités, 4 jours, au bâtiment administratif", demandes.contains("**Recherche de passage :** 8 unités, 4 jours, à : Bâtiment administratif.") and Age5.UNITES == 8 and Age5.JOURS == 4.0)
	check("son prix, en unités de l'Âge IV : 1 200 bois et 800 pièces", quatre.contains("**Unité de coût :** 150 bois + 100 pièces.") and Age5.prix() == PRIX5, str(Age5.prix()))
	check("les trois obligations du document", ["- Artisanat urbain, réseaux marchands et métallurgie connus.", "- Grande Halle et bâtiment administratif.", "- Commerce bénéficiaire."].all(func(x): return demandes.contains(x)) and demandes.get_slice("**Obligatoire**", 1).get_slice("**Au choix", 0).count("\n- ") == OBLIGE5.size())
	check("deux au choix sur quatre, les mêmes", ["**Au choix, 2 sur 4**", "- Imprimerie.", "- Navigation et chantier naval.", "- Poudre et artillerie.", "- Un moulin en service."].all(func(x): return demandes.contains(x)) and demandes.get_slice("**Au choix", 1).count("\n- ") == CHOIX5.size() and Age5.SAVOIRS == 2 and Village.VOIES[4] == 2)
	check("le bâtiment principal change sur place", cinq.contains("| Hôtel de ville ★ | Bâtiment administratif (IV) | rien | Bâtiment principal |") and Age5.FORMES.tente.nom == "Hôtel de ville" and Age5.FORMES.tente.sert == "Bâtiment principal")
	check("les monuments des zones sont ceux du tableau", doc.contains("| V | Ferme royale ★ | Hôtel de ville | Bourse ★ | Manufacture royale |") and Age5.FORMES.grenier.nom == "Ferme royale" and Age5.FORMES.halle.nom == "Bourse")
	check("la date d'entrée et son année", doc.contains("| V Renaissance | 1450 |") and Age2.DATES[5] == "l'an 1450" and Age2.ANNEES[5] == 1450)
	check("une date et un nom pour chaque âge du jeu", Age2.DATES.size() == Fichier.AGES + 1 and Age2.ANNEES.size() == Fichier.AGES + 1 and load("res://bench/parties.gd").LIEUX.size() == Fichier.AGES + 1)
	var modeles: Array = Age5.FORMES.values().map(func(f): return f.modele)
	for x in Age5.REFAITS.values() + Age5.ETAGES.values():
		modeles.append_array(["", "_OS"].map(func(fin): return x.modele + fin))
	for x in ["FERMETTE", "LOGIS", "LOGIS_ETAGE", "BOUTIQUE", "BOUTIQUE_ETAGE"]:
		modeles.append_array(["_B", "_B_OS"].map(func(fin): return "age_05/AGE05_" + x + fin))
	check("chaque modèle existe, avec sa charpente et sa variante", modeles.all(func(m): return ResourceLoader.exists(Dessin._chemin(m))), str(modeles.filter(func(m): return not ResourceLoader.exists(Dessin._chemin(m)))))
	check("on refait les mêmes maisons qu'à l'Âge IV, avec les mêmes places", Age5.REFAITS.keys() == Age4.REFAITS.keys() and Age5.ETAGES.keys() == Age4.ETAGES.keys() and Age5.ETAGES.keys().all(func(x): return ["famille", "loge"].all(func(q): return Age5.ETAGES[x].get(q, 0) == Age4.ETAGES[x].get(q, 0))))
	var icones: Dictionary = load("res://bench/ui_fx.gd").ICON_PATHS
	check("chaque icône existe", Age5.FORMES.values().all(func(f): return not f.has("icone") or icones.has(f.icone)))
	var noms_ := {}
	for r in Age5.RACINES:
		for f in Age5.FINS:
			for s in f:
				noms_[r + s] = true
	check("360 prénoms, tous différents", noms_.size() == 360 and Age5.RACINES.size() * Age5.FINS.size() * 2 == 360, str(noms_.size()))
	check("aucun n'était porté à l'Âge IV", Age4.RACINES.all(func(r): return Age4.FINS.all(func(f): return not noms_.has(r + f[0]) and not noms_.has(r + f[1]))))
	var sommets := func(femme: bool, age: int) -> PackedVector3Array: return Corps.maille_personne(femme, 1, age).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	check("d'autres habits qu'à l'Âge IV, pour les femmes et pour les hommes", [true, false].all(func(s): return sommets.call(s, 5) != sommets.call(s, 4)))
	# Une seule image par matière pour tous les âges, avec ses images réduites (de loin, elle grésillerait), et
	# compressée dans la mémoire de la carte graphique.
	var commun := "res://modeles/commun/"
	var brutes := []
	var lourdes := []
	var matieres := 0
	for f in DirAccess.get_files_at(commun):
		if f.ends_with(".jpg.import"):
			matieres += 1
			var cf := ConfigFile.new()
			cf.load(commun + f)
			if not cf.get_value("params", "mipmaps/generate", false):
				brutes.append(f)
			var relief: bool = f.ends_with("_normal.jpg.import")
			if cf.get_value("params", "compress/mode", 0) != 2 or cf.get_value("params", "compress/normal_map", 0) != int(relief):
				lourdes.append(f)
	check("chaque matière des modèles a ses images réduites pour la vue de loin", matieres > 100 and brutes.is_empty(), "%d %d %s" % [matieres, brutes.size(), brutes.slice(0, 4)])
	check("chaque matière est compressée pour la carte graphique, les reliefs à leur façon", lourdes.is_empty(), "%d %s" % [lourdes.size(), lourdes.slice(0, 4)])
	var doubles := []
	for a in range(1, Fichier.AGES + 1):
		for f in DirAccess.get_files_at("res://modeles/age_%02d/" % a):
			if f.begins_with("tex_"):
				doubles.append(f)
	check("aucune image recopiée dans le dossier d'un âge", doubles.is_empty(), "%d %s" % [doubles.size(), doubles.slice(0, 4)])


# --- Les conditions et la recherche ---------------------------------------------------------------------------

func _conditions() -> void:
	z._pousse = -1.0e9
	check("à l'entrée de l'Âge IV : sept conditions, quatre au choix, aucune remplie", v.conditions().map(func(x): return x.nom) == OBLIGE5 + CHOIX5 and v.conditions().filter(func(x): return x.choix).map(func(x): return x.nom) == CHOIX5 and remplies4() == [], str(remplies4()))
	check("aucun nombre d'habitants à atteindre", not v.conditions().any(func(x): return "habitant" in x.texte))
	check("la recherche se refuse, avec la première qui manque", v.empeche(t, Age2.PASSAGE).begins_with("Il manque : ") and not v.lancer(t, Age2.PASSAGE), v.empeche(t, Age2.PASSAGE))
	var etapes := []
	for code in ["4A1", "4A3", "4A2"]:
		apprendre([code])
		etapes.append("Savoirs de la ville" in remplies4())
	for code in ["4A1", "4A3", "4A2"]:
		v.acquis.erase(code)
		etapes.append("Savoirs de la ville" in remplies4())
		v.acquis[code] = true
	check("il faut les trois savoirs", etapes == [false, false, true, false, false, false], str(etapes))
	var sans: String = ligne("Monuments")
	halle()
	check("il manquait la Grande Halle, et le texte la nomme", sans.ends_with("(il manque : grande halle)") and "Monuments" in remplies4() and not "manque" in ligne("Monuments"), sans)
	ha.route = false
	check("sans route, elle ne compte pas", not "Monuments" in remplies4())
	ha.route = true
	# Le commerce.
	garnir()
	check("aucun commerce : zéro pièce, condition non remplie", not "Commerce" in remplies4() and "(0 pièces)" in ligne("Commerce"), ligne("Commerce"))
	v.cite.echanger(ha, "bois", true)
	check("un achat seul : le commerce perd", not "Commerce" in remplies4() and "(− " in ligne("Commerce"), ligne("Commerce"))
	for _i in 2:
		v.cite.echanger(ha, "pierre", false)
	var oui := "Commerce" in remplies4()
	check("deux ventes de plus : il rapporte", oui and "(+ " in ligne("Commerce") and "%d jours" % Age5.COMPTES_J in ligne("Commerce"), ligne("Commerce"))
	check("les trois obligations, sans aucun choix : la demande le dit", remplies4() == OBLIGE5 and v.attend_passage().begins_with("2 des quatre conditions au choix"), "%s %s" % [remplies4(), v.attend_passage()])
	# Les choix, un par un.
	apprendre(["4B3"])
	check("l'imprimerie : le savoir suffit ; un seul choix ne suffit pas", "Imprimerie" in remplies4() and not v.pret_a_passer())
	apprendre(["4B2"])
	sans = str("Moulin" in remplies4())
	var gr := poser("grenier", c.monde.site, 20.0)
	garnir()
	check("le moulin : le savoir et un moulin en service", sans == "false" and "Moulin" in remplies4() and v.pret_a_passer(), v.attend_passage())
	v.acquis.erase("4B2")
	check("un simple grenier n'est pas un moulin", not "Moulin" in remplies4() and not v.pret_a_passer())
	apprendre(["4C2"])
	check("la poudre : le savoir suffit", "Poudre" in remplies4() and v.pret_a_passer())
	v.acquis.erase("4C2")
	apprendre(["4C1", "4A4"])
	sans = str("Navigation" in remplies4())
	var na := naval()
	garnir()
	check("la navigation : le savoir et un chantier naval en service", sans == "false" and "Navigation" in remplies4() and v.pret_a_passer(), v.attend_passage())
	na.route = false
	check("un chantier naval sans route ne compte pas", not "Navigation" in remplies4() and not v.pret_a_passer())
	na.route = true
	# La recherche.
	c.gens.stock.bois = 1199
	check("il faut 1 200 de bois", v.empeche(t, Age2.PASSAGE) == "Il manque 1 bois.", v.empeche(t, Age2.PASSAGE))
	c.gens.stock.bois = 1200
	c.gens.stock["or"] = 799
	check("et 800 pièces", "Il manque 1 pièce" in v.empeche(t, Age2.PASSAGE), v.empeche(t, Age2.PASSAGE))
	c.gens.stock["or"] = 800
	var compte: int = co.benefice()
	check("elle se lance et se paie", v.lancer(t, Age2.PASSAGE) and c.gens.stock.bois == 0 and c.gens.stock["or"] == 0, str(c.gens.stock))
	check("la payer n'est pas une perte du commerce", co.benefice() == compte and v.pret_a_passer(), str(co.benefice()))
	check("aucune crise cette fois", not cr.en_cours() and dit("crise").is_empty())
	check("une seule recherche à la fois", v.empeche(t, Age2.PASSAGE) == "Recherche en cours")
	v.annuler(t, 0)
	check("annulée : tout est rendu", c.gens.stock.bois == 1200 and c.gens.stock["or"] == 800, str(c.gens.stock))
	v.lancer(t, Age2.PASSAGE)
	v.acquis.erase("4B3")
	var ecriture: bool = v.sait("3B1")
	check("quatre jours, un quart de moins avec l'écriture, et moins encore avec l'imprimerie", pres(v.duree(Age2.PASSAGE), 4.0 * JOUR * (Age3.ECRITURE if ecriture else 1.0)) and pres(_avec("4B3", func(): return v.duree(Age2.PASSAGE)), v.duree(Age2.PASSAGE) * Age4.PRESSE), str(v.duree(Age2.PASSAGE)))
	apprendre(["4B2"])
	garnir()
	c.avancer(JOUR)
	var a: float = v.avance(Age2.PASSAGE)
	check("elle avance", a > 0.2, str(a))
	gr.route = false
	c.avancer(5.0)
	check("une condition perdue : elle attend et dit pourquoi", v.avance(Age2.PASSAGE) == a and v.attend(t).begins_with("2 des quatre conditions"), v.attend(t))
	gr.route = true
	attendre(func(): return v.age == 5, JOUR * 6.0, 5.0)
	check("au bout des quatre jours : l'Âge V, à quelques personnes", v.age == 5 and v.habitants() < 60 and not v.en_recherche(Age2.PASSAGE), "%d %.2f %s" % [v.age, v.avance(Age2.PASSAGE), v.attend(t)])
	c._parti = true


# --- Les comptes du commerce ------------------------------------------------------------------------------------

func _comptes() -> void:
	halle()
	quartier(3, 4)
	garnir()
	co._comptes = [0]
	co._midi = 0.0
	var avant: int = c.gens.stock["or"]
	v.cite.echanger(ha, "bois", false)
	var vendu: int = c.gens.stock["or"] - avant
	check("une vente au marché entre dans les comptes, au même nombre", vendu > 0 and co.benefice() == vendu, "%d %d" % [vendu, co.benefice()])
	avant = c.gens.stock["or"]
	v.cite.echanger(ha, "pierre", true)
	check("un achat en sort", co.benefice() == vendu + c.gens.stock["or"] - avant and c.gens.stock["or"] < avant, str(co.benefice()))
	# Une commande.
	var o := passer_commande("bois", 2)
	garnir()
	var ici: int = co.benefice()
	check("une commande livrée compte", co.livrer(o) and co.benefice() == ici + int(o.prix), "%d + %d → %d" % [ici, o.prix, co.benefice()])
	# Ce que les boutiques vendent aux habitants.
	garnir()
	z.vivres = 1e6
	ici = co.benefice()
	avant = c.gens.stock["or"]
	attendre(func(): return c.gens.stock["or"] > avant, JOUR * 2.0, 1.0)
	check("la part des boutiques aussi", c.gens.stock["or"] > avant and co.benefice() - ici == c.gens.stock["or"] - avant, "%d %d" % [co.benefice() - ici, c.gens.stock["or"] - avant])
	# Une caravane qui revient.
	v.batiments.values().map(func(b): b.membres = 0.0 if b.has("membres") else 0.0)   # plus de clients : elle seule rapporte
	z._compter()
	co.compter()
	co._du = 0.0
	v.cite.atteler(ha, "korra")
	var ca: Dictionary = v.cite.caravanes[-1]
	attendre(func(): return ca.etat == "revient", JOUR * 6.0, 1.0)
	ici = co.benefice()
	avant = c.gens.stock["or"]
	dits = []
	attendre(func(): return not dit("caravane_rentree").is_empty(), JOUR * 3.0, 0.5)
	check("une caravane rentrée aussi", not dit("caravane_rentree").is_empty() and co.benefice() - ici == c.gens.stock["or"] - avant and co.benefice() - ici >= dit("caravane_rentree")[0]["or"] and dit("caravane_rentree")[0]["or"] > 0, "%d %d %s" % [co.benefice() - ici, c.gens.stock["or"] - avant, dit("caravane_rentree")])
	ici = co.benefice()
	avant = c.gens.stock["or"]
	v._payer({"or": 300})
	check("bâtir ou chercher n'est pas du commerce", co.benefice() == ici and c.gens.stock["or"] == avant - 300)
	# Cinq jours, celui-ci compris.
	z.part = 0.0
	co._comptes = [70]
	co._midi = 0.0
	for j in Age5.COMPTES_J - 1:
		co._compter_le_jour(JOUR)
	var encore: int = co.benefice()
	co._compter_le_jour(JOUR)
	check("un gain compte pendant cinq jours, puis s'oublie", encore == 70 and co.benefice() == 0 and co._comptes.size() == 5 and Age5.COMPTES_J == 5, "%d %d %s" % [encore, co.benefice(), co._comptes])
	co._comptes = [0]
	co._midi = JOUR - 1.0
	co._compter_le_jour(1.5)
	check("le jour change au bon moment", co._comptes.size() == 2 and pres(co._midi, 0.5), "%s %.2f" % [co._comptes, co._midi])
	c._parti = true


# --- Ce qui change et ce qui reste ----------------------------------------------------------------------------------

func _passer() -> void:
	completer()
	check("la ville complète est prête", v.pret_a_passer() and es.manques.is_empty(), "%s %s" % [v.attend_passage(), es.manques])
	c.gens.combattants()[0].vie = 20.0
	var savait: Array = v.acquis.keys()
	var places: Array = v.batiments.values().map(func(b): return [b.n, b.type, b.pos, b.fait, b.tour])
	var qui: Array = g.map(func(p): return [p.nom, p.pos, p.femme, p.habitant, p.poste, p.arme])
	var stock: Dictionary = c.gens.stock.duplicate()
	var dire := func(): return [v.logements(), v.habitants(), v.cadence("arbre"), v.routes.mailles.size(), v.degats(), v.plafond(), z.part, v.territoire(), v.population_max(), co.benefice()]
	var avant: Array = dire.call()
	var autres := {}
	var types: Array = v.types()
	for x in types:
		autres[x] = v.forme(x).nom
	check("les noms d'avant", [v.infos(t).nom, v.forme("grenier").nom, v.forme("halle").nom] == ["Bâtiment administratif", "Moulin", "Grande Halle"], str([v.infos(t).nom, v.forme("grenier").nom, v.forme("halle").nom]))
	v._passer()
	check("l'Âge V : toujours une ville, dirigée de l'hôtel de ville", v.age == 5 and [v.lieu(), v.du_lieu(), v.le_lieu(), v.maison(), v.de_la_maison(), v.a_la_maison()] == ["ville", "de la ville", "la ville", "l'hôtel de ville", "de l'hôtel de ville", "à l'hôtel de ville"], str([v.lieu(), v.maison(), v.de_la_maison(), v.a_la_maison()]))
	check("les mêmes bâtiments, aux mêmes places, et les mêmes réserves", v.batiments.values().map(func(b): return [b.n, b.type, b.pos, b.fait, b.tour]) == places and c.gens.stock == stock)
	check("les évolutions connues le restent, aucune n'est donnée", v.acquis.keys() == savait)
	check("quatre bâtiments changent de nom", [v.infos(t).nom, v.forme("grenier").nom, v.forme("halle").nom, v.forme("chantier_naval").nom] == ["Hôtel de ville", "Ferme royale", "Bourse", "Grand arsenal naval"])
	check("tous les autres gardent le leur", autres.keys().all(func(x): return x in ["tente", "grenier", "halle", "marche", "chantier_naval"] or v.forme(x).nom == autres[x]), str(autres.keys().filter(func(x): return v.forme(x).nom != autres[x])))
	check("logements, habitants, travail, routes, réserve, part et comptes ne changent pas", dire.call() == avant, "%s\n%s" % [avant, dire.call()])
	check("trois bâtiments de plus à poser", v.types().filter(func(x): return not x in types) == Age5.BATS.keys() and types.all(func(x): return x in v.types()), str(v.types().filter(func(x): return not x in types)))
	check("la Ferme royale moud toujours, la Bourse tient toujours les foires", v.sait("4B2") and z.refuse("foire") == "" and v.actifs("grenier").size() > 0 and v.actifs("halle").size() == 1, z.refuse("foire"))
	check("chacun a un descendant, au même endroit, dans la même maison, au même travail, avec la même arme", range(g.size()).all(func(i): return g[i].ancetre == qui[i][0] and g[i].nom != qui[i][0] and g[i].pos == qui[i][1] and g[i].habitant == qui[i][3] and g[i].poste == qui[i][4] and g[i].arme == qui[i][5]))
	check("des prénoms de la Renaissance, tous différents", g.all(func(p): return Age5.RACINES.any(func(r): return p.nom.begins_with(r))) and range(g.size()).all(func(i): return range(i).all(func(j): return g[i].nom != g[j].nom)), noms(g).left(300))
	check("l'âge suivant demande déjà ses conditions", v.conditions().size() == 7 and v.empeche(t, Age2.PASSAGE).begins_with("Il manque : ") and not es.dernier_age(), v.empeche(t, Age2.PASSAGE))
	await laisser_passer()
	c.hud.nouvel_age.fermer()
	garnir()
	c.combat.dans = 1e9
	c.avancer(0.5)
	check("le moulin tourne à la Ferme royale", v.moulin and v.infos(v.actifs("grenier")[0]).nom == "Ferme royale")
	check("chaque modèle de l'âge est posé", [[t, "HOTEL_DE_VILLE"], [v.actifs("grenier")[0], "FERME_ROYALE"], [v.actifs("halle")[0], "BOURSE"]].all(func(x): return ("age_05/AGE05_" + x[1]) in modele(x[0]).resource_path), str([modele(t).resource_path, modele(v.actifs("halle")[0]).resource_path]))
	dits = []
	_ecouter()
	check("la ville accueille encore", v.lancer(t, "personne"), v.empeche(t, "personne"))
	attendre(func(): return dit("arrivee").size() > 0, 200.0)
	check("avec un prénom de l'Âge V, sans ancêtre", g[-1].ancetre == "" and Age5.RACINES.any(func(r): return g[-1].nom.begins_with(r)), g[-1].nom)
	c.combat.dans = 1.0
	c.avancer(3.0)
	check("les raids continuent", c.combat.en_cours())
	c.combat.pillards.clear()
	c._parti = true


# --- La ville refaite une deuxième fois ------------------------------------------------------------------------------------

func _rues() -> void:
	poser("grenier", c.monde.site, 20.0)
	poser("marche", c.monde.site, 20.0)
	peuple(24)
	z._pousse = -1.0e9
	var fermes: Array = loger(g.slice(0, 10), "agricole", zone("agricole", 10, 60))
	var logis: Array = loger(g.slice(10, 13), "residentielle", zone("residentielle", 3))
	await _ville()
	garnir()
	var r = v.rues
	var premiere: Array = r.reste.agricole[0].duplicate()
	attendre(func(): return premiere.all(func(n): return v.batiments[n].get("refait", 0) == 4), JOUR * 5.0, 1.0)
	check("à l'Âge IV : la première rue de fermes est refaite, pas la seconde", r.en_cours() and premiere.all(func(n): return _de_l_age(v.batiments[n], 4)) and fermes.any(func(b): return b.get("refait", 0) == 0), str(fermes.map(func(b): return b.get("refait", 0))))
	# La rue suivante est payée quand l'âge passe.
	c.avancer(1.0)
	var en_travaux: Array = r.chantiers().duplicate()
	check("la seconde est payée et en travaux", en_travaux.size() > 0 and en_travaux.all(func(n): return v.batiments[n].get("refait", 0) == 0), "%s %s %s" % [en_travaux, r.ecrire(), c.gens.stock])
	var pierre: int = c.gens.stock.pierre
	r.pause = true
	await renaitre()
	check("l'âge passe au milieu des travaux : le prix de la rue est rendu", c.gens.stock.pierre == pierre + Age4.RUE_PIERRE * en_travaux.size(), "%d + %d → %d" % [pierre, Age4.RUE_PIERRE * en_travaux.size(), c.gens.stock.pierre])
	var toutes: Array = []
	for type in r.reste:
		for x in r.reste[type]:
			toutes.append_array(x)
	var attendues: Array = (fermes + logis).map(func(b): return b.n)
	toutes.sort()
	attendues.sort()
	check("toutes les maisons des zones sont à refaire, celles déjà refaites à l'Âge IV aussi", toutes == attendues and r.faites == 0 and r.total == r.reste.values().reduce(func(n, x): return n + x.size(), 0), "%s\n%s" % [toutes, attendues])
	check("en attendant, chacune garde l'aspect qu'elle avait", premiere.all(func(n): return _de_l_age(v.batiments[n], 4)) and en_travaux.all(func(n): return not "age_04" in modele(v.batiments[n]).resource_path and not "age_05" in modele(v.batiments[n]).resource_path), str(en_travaux.map(func(n): return modele(v.batiments[n]).resource_path)))
	r.pause = false
	garnir()
	c.gens.stock.pierre = 1000
	var devant: Array = r.reste.keys().reduce(func(l, x): return l + r.reste[x][0], [])
	c.avancer(0.5)
	check("cinq pierres par maison, comme à l'Âge IV", c.gens.stock.pierre == 1000 - Age4.RUE_PIERRE * devant.size(), "%d maisons, %d" % [devant.size(), 1000 - c.gens.stock.pierre])
	var vu := ""
	for _i in 400:
		if vu == "" and r.en_cours():
			c.avancer(1.0)
			for n in r.chantiers():
				if r.etape(v.batiments[n]) == 1 and v.batiments[n].type == "fermette":
					c.dessin._edifier(v.batiments[n])
					vu = modele(v.batiments[n]).resource_path
	check("la charpente est celle de l'Âge V", "AGE05_FERMETTE" in vu and "_OS." in vu, vu)
	garnir()
	attendre(func(): return not r.en_cours(), JOUR * 5.0, 1.0)
	check("tout est refait dans les matières de l'Âge V, même la rue qui avait un âge de retard", not r.en_cours() and (fermes + logis).all(func(b): return b.refait == 5 and _de_l_age(b, 5)), str((fermes + logis).map(func(b): return b.refait)))
	check("les habitants sont restés chez eux", (fermes + logis).all(func(b): return b.habitant > 0))
	apprendre(["4A4"])
	await images(4)
	check("les Techniques de construction, apprises après coup, ajoutent l'étage de l'Âge V", logis.all(func(b): return "AGE05_LOGIS_ETAGE" in modele(b).resource_path and z.famille_max(b) == 20), modele(logis[0]).resource_path)
	var neuve := poser("maison", c.monde.site + Vector2(60, -60))
	await images(3)
	check("une maison neuve est déjà de la Renaissance", neuve.refait == 5 and "AGE05_MAISON_ETAGE" in modele(neuve).resource_path, modele(neuve).resource_path)
	c._parti = true


# --- L'écran ----------------------------------------------------------------------------------------------------------------

func _ecran() -> void:
	completer()
	garnir()
	await touche(KEY_H)
	await images(6)
	var bulle: String = case_de(Age2.PASSAGE).tooltip_text.replace("\u00a0", " ")
	check("la case du passage : ce qui change, le prix, la durée, et pas de crise", case_de(Age2.PASSAGE).text.begins_with("Passer à\nl'Âge V") and ["Passer à l'Âge V · Renaissance", "la ville se refait rue par rue", "1 200 bois, 800 pièces"].all(func(x): return x in bulle) and not "crise" in bulle, bulle)
	await touche(KEY_T)
	await images(3)
	var arbre_: String = textes(c.hud.arbre)
	check("l'arbre dit les sept conditions", "Vers l'Âge V · Renaissance" in arbre_ and v.conditions().all(func(x): return str(x.texte).replace("\u00a0", " ") in arbre_) and arbre_.count("Au choix : ") == 4 and not "crise" in arbre_.get_slice("Vers l'Âge V", 1).left(900), arbre_.left(900))
	await touche(KEY_ESCAPE)
	c.gestion.ouvrir("passage")
	await images(4)
	var dit_: Array = c.gestion._passage()[3].l.map(func(x): return [x.nom, x.val])
	check("Gestion : sept conditions, cinq à remplir", dit_.map(func(x): return x[0]) == OBLIGE5 + CHOIX5 and dit_.all(func(x): return x[1] == "rempli") and c.gestion.ch.passage_sur() == 5 and c.gestion.ch.passage() == 5, "%d sur %d %s" % [c.gestion.ch.passage(), c.gestion.ch.passage_sur(), dit_])
	check("la phrase et la fiche disent trois conditions, comme les règles", v.demande().begins_with("Les trois premières, et deux") and str(c.gestion.ch.fiches.passage[6]) == "Trois conditions, et deux des quatre autres au choix.", "%s / %s" % [v.demande(), c.gestion.ch.fiches.passage[6]])
	var rangs: Array = c.gestion.find_children("*", "Button", true, false).filter(func(b): return b.get("genre") == "effet" and b.is_visible_in_tree())
	var police: Font = Kit.police("texte")
	check("aucune phrase n'est coupée au bord : elle passe à la ligne", rangs.size() == 7 and rangs.any(func(b): return b._dessous.get_line_count() > 1) and rangs.all(func(b): return b._dessous.get_size().x <= b.size.x + 1.0 and b.custom_minimum_size.y >= b._dessous.get_size().y + 24.0) and police != null, str(rangs.map(func(b): return [b._dessous.get_line_count(), b.custom_minimum_size.y])))
	check("et les lignes ne se chevauchent pas", range(1, rangs.size()).all(func(i): return rangs[i].position.y >= rangs[i - 1].position.y + rangs[i - 1].size.y))
	c.gestion.choisir("ouvrage")
	await images(3)
	var attendent: int = c.gens.sans_ouvrage().size()
	check("les soldats au repos ne sont pas comptés sans ouvrage", c.gens.combattants().size() >= 6 and not c.gens.combattants().any(func(p): return c.gens.attend(p)) and _somme_ouvrage() == attendent, "%d pour %d" % [_somme_ouvrage(), attendent])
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
	check("l'écran du passage couvre le jeu", c.passage != null and c.arrete() and v.age == 5)
	var dates := {}
	var debut := Time.get_ticks_msec()
	while c.passage != null and not dates.has("Vers " + Age2.DATES[5]) and Time.get_ticks_msec() - debut < 12000:
		for l in c.passage.find_children("*", "Label", true, false):
			if "l'an " in l.text or "av. J.-C." in l.text:
				dates[l.text] = true
		await process_frame
	check("la date court de l'an 500 à l'an 1450", dates.has("Vers l'an 1450") and dates.keys().filter(func(x): return x.begins_with("l'an ") and int(x.trim_prefix("l'an ")) > 500 and int(x.trim_prefix("l'an ")) < 1450).size() >= 3, str(dates.keys()).left(300))
	await touche(KEY_ESCAPE)
	await laisser_passer()
	c._fx.reduce = true
	c.pause = true
	check("les couleurs et la musique sont celles de l'Âge V", Kit.age == 5 and root.get_node("Musique").morceau.begins_with("age_05_"), root.get_node("Musique").morceau)
	check("le coin dit la ville", c.hud._camp_titre.text == "La ville" and c.hud._camp_age.text == "Âge V · Renaissance", c.hud._camp_titre.text + c.hud._camp_age.text)
	var annonce := textes(c.hud.nouvel_age)
	check("une fenêtre dit ce qui a changé", c.hud.nouvel_age.visible and ["Âge V · Renaissance", "l'an 1450", "L'hôtel de ville", "La Ferme royale", "Elle a remplacé le moulin", "La Bourse", "La ville se refait rue par rue", "%s descend %s" % [g[0].nom, Passage.de(g[0].ancetre)], "Rien n'est perdu", "%d évolutions" % v.combien_acquises()].all(func(x): return x in annonce), annonce)
	await touche(KEY_ESCAPE)
	await images(3)
	check("Échap la ferme", not c.hud.fenetre_ouverte())
	garnir()
	c.avancer(1.0)
	await images(3)
	var bandeau = c.hud._bandeau
	check("le bandeau dit les rues", bandeau.visible and bandeau._titre.text == "La ville se refait : 0 rue sur %d" % v.rues.total and "matières de l'Âge V" in bandeau._texte.text, bandeau._titre.text + bandeau._texte.text)
	# Le reste de l'écran.
	c.commandes.choisir([])
	await touche(KEY_H)
	await images(3)
	check("l'hôtel de ville : arrivées, et le passage suivant", c.hud._titre.text == "Hôtel de ville" and c.hud.ordres._toutes.any(func(e): return e.code == Age2.PASSAGE) and case_de("famille") != null, c.hud._titre.text)
	for x in [["halle", "Bourse"], ["grenier", "Ferme royale"]]:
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
	var neuves: Array = Age5.EVOS.values().map(func(e): return e[0])
	check("l'arbre : les évolutions de l'Âge V d'abord, ses bâtiments, puis les autres âges, chacun une fois", cartes.size() == une_fois.size() and cartes.slice(0, neuves.size()).all(func(n): return n in neuves) and ["Hôtel de ville", "Ferme royale", "Bourse", "Grand arsenal naval", "Banque"].all(func(n): return cartes.find(n) in range(neuves.size(), neuves.size() + 9)) and [Age4, Age3, Age2].all(func(A): return A.EVOS.values().all(func(e): return une_fois.has(e[0]))) and not une_fois.has("Grande Halle") and "Âge V · Bâtiments" in textes(c.hud.arbre), "%d %d %s" % [cartes.size(), une_fois.size(), cartes.slice(0, 5)])
	await touche(KEY_ESCAPE)
	for f in ["aide", "pause"]:
		c.hud.get(f).ouvrir()
		await images(2)
		var mots := textes(c.hud.get(f))
		check("aux mots de l'Âge V : " + f, ["bâtiment administratif", "Grande Halle", "le grenier", "centre administratif", "maison communautaire", "grande tente"].all(func(x): return not x in mots), mots)
		c.hud.get(f).fermer()
	for page in ["ouvrage", "logement", "nourriture", "bois", "pierre", "distance", "champs", "zones", "evolutions"]:
		if not c.gestion.ouverte():
			c.gestion.ouvrir(page)
		else:
			c.gestion.choisir(page)
		await images(2)
	check("Gestion s'ouvre page par page, avec « Vers l'Âge VI »", c.gestion.ouverte() and c.gestion.entete().nom == "La ville" and c.gestion.groupes()[-1][1] == ["evolutions", "passage"], str(c.gestion.groupes()[-1]))
	c.gestion.fermer()
	c._parti = true


## Personnes sans ouvrage, additionnées lieu par lieu comme le fait la Gestion.
func _somme_ouvrage() -> int:
	var n := 0.0
	for x in c.gestion.valeurs("ouvrage"):
		n += 0.0 if is_nan(x) else x
	return roundi(n)


# --- Enregistrer ---------------------------------------------------------------------------------------------------------------------

func _garder() -> void:
	z._pousse = -1.0e9
	halle()
	poser("grenier", c.monde.site, 20.0)
	quartier(3, 3)
	peuple(g.size() + 10)
	loger(g.slice(-10), "agricole", zone("agricole", 10, 60))   # deux rues : une refaite, l'autre en travaux
	garnir()
	v.cite.echanger(ha, "pierre", false)
	c.avancer(JOUR * 0.3)
	var comptes: Array = co._comptes.duplicate()
	var gain: int = co.benefice()
	var midi: float = co._midi
	await rouvrir()
	co = v.commerce
	check("les comptes du commerce se gardent", gain > 0 and co.benefice() == gain and co._comptes == comptes and midi > JOUR * 0.3 - 1.0 and pres(co._midi, midi), "%d %d %s %.1f" % [gain, co.benefice(), co._comptes, co._midi])
	attendre(func(): return not v.rues.en_cours(), JOUR * 5.0, 1.0)
	garnir()
	await renaitre()
	garnir()
	c.enregistrer()
	var ecrit: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Fichier.chemin))
	check("au format du jour", int(ecrit.version) == Fichier.VERSION and Fichier.VERSION == 23 and Fichier.AGES == 6 and Fichier.age(Fichier.lire()) == 5)
	attendre(func(): return v.rues.faites >= 1, JOUR * 5.0, 1.0)   # la première rue de fermes, avant les autres zones
	c.avancer(10.0)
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
	var apres := _tout_dire()
	apres.ancetres = g.map(func(p): return [p.nom, p.ancetre, p.femme])
	apres.maisons = _etat_zones().maisons
	apres.refaits = refaits.call()
	apres.noms = v.batiments.values().map(func(b): return v.infos(b).nom)
	for x in avant:
		check("ville reprise à l'identique : %s" % x, avant[x] == apres[x], "" if avant[x] == apres[x] else ("%s\n   /  %s" % [avant[x], apres[x]]).left(400))
	check("des maisons de deux âges à la fois, et chacune garde son aspect", [4, 5].all(func(a): return avant.refaits.any(func(x): return x[1] == a and v.rues.etape(v.batiments[x[0]]) == 0)) and avant.refaits.filter(func(x): return x[1] > 0 and Age3.LOGIS.has(v.batiments[x[0]].type) and v.rues.etape(v.batiments[x[0]]) == 0).all(func(x): return _de_l_age(v.batiments[x[0]], x[1])), "%s %s" % [avant.refaits, rues_])
	var r: Dictionary = v.rues.ecrire()
	check("les rues reprennent où elles en étaient", rues_.reste == r.reste and rues_.faites == r.faites and rues_.total == r.total and r.pause and rues_.t.size() == r.t.size() and rues_.t.keys().all(func(x): return r.t.has(x) and pres(rues_.t[x], r.t[x], 0.2)), "%s\n%s" % [rues_, r])
	check("aux couleurs et à la musique de l'Âge V, sans rejouer le passage", Kit.age == 5 and c.passage == null and not c.hud.nouvel_age.visible and root.get_node("Musique").morceau.begins_with("age_05_"), root.get_node("Musique").morceau)
	check("l'accueil sait que la partie est à l'Âge V", Menu.age_en_cours() == 5 and Menu.reprise().texte.begins_with("la ville de l'Âge V, jour "), Menu.reprise().get("texte", ""))
	# Une ville de l'Âge IV enregistrée avant ce passage (version 15).
	c.enregistrer()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Fichier.chemin))
	d["version"] = 15
	d.village.age = 4
	for cle in ["comptes", "midi"]:
		d.village.commerce.erase(cle)
	d.village.rues = {"reste": {}, "pas": {}, "t": {}, "faites": 0, "total": 0, "pause": false}
	var oui := 0
	for b in d.village.batiments:
		if b.has("refait"):
			b.refait = true
			oui += 1
	var f := FileAccess.open(Fichier.chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	await ouvrir({"action": "reprendre"})
	_noter()
	_reprendre()
	co = v.commerce
	check("une ville d'avant se rouvre à l'Âge IV, ses maisons refaites comme elle les avait", v.age == 4 and Kit.age == 4 and oui > 0 and v.infos(t).nom == "Bâtiment administratif" and v.batiments.values().filter(func(b): return b.get("refait", 0) > 0).all(func(b): return b.refait == 4) and v.batiments.values().filter(func(b): return Age3.LOGIS.has(b.type)).all(func(b): return _de_l_age(b, 4)), str(refaits.call()))
	check("ses comptes partent de zéro", co.benefice() == 0 and co._comptes == [0], str(co._comptes))
	c._parti = true


# --- L'écran d'accueil --------------------------------------------------------------------------------------------------------------------

func _accueil() -> void:
	await renaitre()
	c.enregistrer()
	c._parti = true
	check("la partie est à l'Âge V", Menu.age_en_cours() == 5)
	Kit.prendre(1)
	load("res://bench/accueil/accueil.gd").decor_actif = true   # d'habitude, les essais sans écran s'en passent
	change_scene_to_file("res://bench/accueil/accueil.tscn")
	var debut := Time.get_ticks_msec()
	while Time.get_ticks_msec() - debut < 30000 and not (current_scene and current_scene.get("decor") != null):
		await process_frame
	await images(30)
	var a = current_scene
	check("la table du cartographe s'ouvre", a.decor != null and a.decor.get_script().resource_path.ends_with("decor_05.gd") and Kit.age == 5)
	var m = a.menu
	check("« Continuer » nomme la ville", "la ville de l'Âge V" in m._info.text, m._info.text)
	var libres: Array = m.boutons.values().filter(func(b): return not b.disabled)
	for taille in [Vector2i(1280, 720), Vector2i(1024, 768), Vector2i(1920, 1080)]:
		root.size = taille
		await images(6)
		var vu: Rect2 = root.get_visible_rect()
		var mots: Array = range(m.combien()).map(func(i): return m.mot(i))
		check("%d × %d : chaque nom tient à l'écran, sans en toucher un autre" % [taille.x, taille.y], mots.all(func(x): return vu.encloses(x)) and range(mots.size()).all(func(i): return range(i).all(func(j): return not mots[i].intersects(mots[j]))), str(mots))
		check("%d × %d : la phrase du bas, la version et les essais ne se touchent pas" % [taille.x, taille.y], not Rect2(m._version.position, m._version.size).intersects(Rect2(m._essais.position, m._essais.size)) and vu.encloses(m.coin()) and not m.coin().intersects(Rect2(m._info.position, m._info.size)) and mots.all(func(x): return not x.intersects(m.coin()) and not x.intersects(Rect2(m._info.position, m._info.size))), "%s %s" % [m.coin(), Rect2(m._info.position, m._info.size)])
	for b in libres:
		b.grab_focus()
		await images(4)
	check("on passe d'un choix à l'autre sans faute", a.decor != null)
	check("une gravure sous la loupe et un port sur la côte pour chaque choix", range(m.combien()).all(func(i): return ResourceLoader.exists("res://bench/accueil/ages/images/gravure_%d.jpg" % i)) and not ResourceLoader.exists("res://bench/accueil/ages/images/gravure_%d.jpg" % m.combien()) and m.RETRAITS.size() == m.combien(), str(m.combien()))
