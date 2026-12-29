extends "res://outils/tests/test_ville5.gd"
## L'industrie de l'Âge V : la zone industrielle et ses fabriques, leur équipe, les matières qu'elles achètent et la part
## qui vous revient, la Grande commande, l'écran, la sauvegarde. En sept parties, à lancer en même temps :
## godot --headless --path . -s res://outils/tests/test_industrie.gd --
## papiers|ouverture|equipe|matieres|commande|fiches|retour
## Sans nom : toutes, l'une après l'autre. Écrit dans user://essai_industrie_*.json.

const Fumee := preload("res://bench/ages/dessin_industrie.gd")

var ind                    # l'industrie
var ma: Dictionary         # la Manufacture royale


func _tout() -> void:
	var a := OS.get_cmdline_user_args()
	var parties: Array = Array(a) if not a.is_empty() else ["papiers", "ouverture", "equipe", "matieres", "commande", "fiches", "retour"]
	Fichier.chemin = "user://essai_industrie_%s.json" % parties[0]
	Preferences.chemin = "user://essai_industrie_%s.cfg" % parties[0]
	OS.add_logger(journal)
	for p in parties:
		print("--- ", p)
		if p != "papiers":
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
		await call("_" + p)
	check("aucune erreur de script", journal.erreurs.is_empty(), str(journal.erreurs).left(300))
	OS.remove_logger(journal)
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


# --- Outils ------------------------------------------------------------------------------------------------

func _revoir() -> void:
	z = v.zones
	co = v.commerce
	ind = v.industrie


## La Manufacture royale, un grenier et un marché, tous reliés.
func manufacture() -> void:
	apprendre(["4A1"])
	ma = poser("echoppe", c.monde.site, 20.0)
	apprendre(["5A2", "5A3"])
	poser("grenier", c.monde.site, 20.0)
	poser("marche", c.monde.site, 20.0)
	c.avancer(1.0)


## Des fabriques et des maisons habitées, le long d'une même rue. Rend [fabriques, maisons].
func faubourg(fabriques: int, maisons: int) -> Array:
	peuple(9 + fabriques + maisons)
	c.gens.arreter(g)
	z._pousse = -1.0e9                 # les essais comptent les fabriques : aucune autre ne pousse
	var q := zone("industrielle", fabriques + 2)
	var l := [loger(g.slice(0, fabriques), "industrielle", q)]
	z.ouvertes["residentielle"] = true
	peindre("residentielle", q + axe * 48.0, 44.0)
	l.append(loger(g.slice(fabriques, fabriques + maisons), "residentielle", q + axe * 24.0))
	c.gens.stock.merge({"bois": 50000, "pierre": 50000, "nourriture": 50000, "or": 0, "bien": 0}, true)
	return l


## Le temps passe sans que personne ait faim ni ne s'absente pour aller au marché.
func ouvrer(s: float, l: Array) -> void:
	for _k in roundi(s * 2.0):
		for b in l:
			b.nourri = 1.0
			b.jeune = 0.0
		c.avancer(0.5)


func au_travail(b: Dictionary) -> int:
	return c.gens.occupes(b.n, "fabriquer")


func gagne_de(b: Dictionary) -> float:
	return c.gens.personne(b.habitant).gagne


# --- Le document -------------------------------------------------------------------------------------------

func _papiers() -> void:
	var tout := FileAccess.get_file_as_string(ARBRE)
	var zo: Dictionary = Age3.ZONES.industrielle
	check("la zone : à l'Âge V, avec la Manufacture royale", tout.contains("| Industrielle | V | Manufacture royale |") and zo.age == 5 and zo.forme == "Manufacture royale" and Age5.FORMES[zo.monument].nom == zo.forme)
	check("elle demande les évolutions qui font la Manufacture royale", zo.savoirs == ["5A2", "5A3"] and tout.contains("| Manufacture royale | Atelier (IV) | A2 + A3 |"))
	check("la Grande commande, mot pour mot", tout.contains("| Industrielle | Grande commande | %s |" % Age3.POUVOIRS.commande.sert), Age3.POUVOIRS.commande.sert)
	check("ce qu'elle change est ce qu'elle dit", Age5.GRANDE == 2.0 and Age5.GRANDE_J == 5.0)
	check("quatre zones, quatre bâtiments, quatre pouvoirs ; les bureaux ensuite", Age3.ZONES.keys() == ["agricole", "residentielle", "commerciale", "industrielle", "bureaux"] and Age3.LOGIS.keys() == ["fermette", "logis", "boutique", "fabrique", "bureau"] and Age3.POUVOIRS.keys() == ["moisson", "appel", "foire", "commande", "projet"], "%s %s %s" % [Age3.ZONES.keys(), Age3.LOGIS.keys(), Age3.POUVOIRS.keys()])
	var icones: Dictionary = load("res://bench/ui_fx.gd").ICON_PATHS
	check("chaque icône existe", [zo, Age3.LOGIS.fabrique, Age3.POUVOIRS.commande].all(func(x): return icones.has(x.icone)))
	var info: Dictionary = Age3.LOGIS.fabrique
	var modeles := ["", "_OS", "_B", "_B_OS"].map(func(fin): return info.modele + fin)
	check("chaque modèle existe", modeles.all(func(m): return ResourceLoader.exists(Dessin._chemin(m))), str(modeles))
	check("cent cinquante bois et autant de fer", info.bois == 150 and info.pierre == 150 and info.temps == 80.0)
	check("une équipe de trois, dont le maître", info.equipe == 3)
	check("elle prend dix mètres sur dix, toute sa parcelle", info.demi == 5.0 and Zones.FOND.industrielle * 2.0 == 10.0 and (Zones.FACE * 2 + 1) * 2.0 == 10.0 and Zones.MAISON.industrielle * 2 + 1 == Zones.FOND.industrielle)
	var menu: Array = Age5.MENU.reduce(func(l, p): return l + p[1], [])
	check("une fabrique ne se pose pas à la main", not "fabrique" in menu and Age2.BATIMENTS.has("fabrique"))
	check("la réserve gardée : trois choix, le milieu au départ", Age5.RESERVES == [300, 1000, 3000] and Age5.RESERVE == Age5.RESERVES[1])
	# La fumée sort bien des cheminées.
	check("les cheminées de chaque forme sont connues", Fumee.CHEMINEES.keys().filter(func(m): return not "age_07/" in m) == [info.modele, info.modele + "_B", "age_06/AGE06_FABRIQUE", "age_06/AGE06_FABRIQUE_B",
			"age_06/AGE06_MINE", "age_06/AGE06_CENTRALE", "age_06/AGE06_USINE_MECANIQUE", "age_06/AGE06_MANUFACTURE_ARMES", "age_06/AGE06_USINE_SIDERURGIQUE", "age_06/AGE06_PUITS", "age_06/AGE06_DECHARGE"], str(Fumee.CHEMINEES.keys()))
	for nom in Fumee.CHEMINEES:
		var m := _maille_de(load(Dessin._chemin(nom)).instantiate())
		var sommets := PackedVector3Array()
		for s in m.get_surface_count():
			sommets.append_array(m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX])
		var loin: Array = Fumee.CHEMINEES[nom].map(func(q: Vector3):
			var haut := -INF
			for x in sommets:
				if Vector2(x.x - q.x, x.z - q.z).length() < 0.9:
					haut = maxf(haut, x.y)
			return absf(q.y - haut))
		check("la fumée part du haut des cheminées : " + nom.get_file(), loin.all(func(x): return x < 0.35), str(loin))


func _maille_de(n: Node) -> Mesh:
	var l := n.find_children("*", "MeshInstance3D", true, false)
	var m: Mesh = (n if n is MeshInstance3D else l[0]).mesh
	n.free()
	return m


# --- La zone s'ouvre, les fabriques poussent ---------------------------------------------------------------------

func _ouverture() -> void:
	check("à l'Âge V, quatre zones", z.types() == ["agricole", "residentielle", "commerciale", "industrielle"], str(z.types()))
	check("elle dit tout ce qu'elle demande", z.attend("industrielle") == "Demande : Manufacture royale en service, Mécanismes, Production manufacturière", z.attend("industrielle"))
	poser("grenier", c.monde.site, 20.0)
	poser("marche", c.monde.site, 20.0)
	apprendre(["4A1"])
	ma = poser("echoppe", c.monde.site, 20.0)
	c.avancer(1.0)
	check("un simple atelier ne suffit pas", z.attend("industrielle") == "Demande : Mécanismes, Production manufacturière" and not z.ouvertes.has("industrielle"), z.attend("industrielle"))
	apprendre(["5A2"])
	c.avancer(1.0)
	check("une seule des deux évolutions non plus", z.attend("industrielle") == "Demande : Production manufacturière", z.attend("industrielle"))
	check("sans la Manufacture royale, pas de Grande commande", z.refuse("commande") == "La zone industrielle n'est pas ouverte" and not z.lancer("commande") and ind.monument().is_empty(), z.refuse("commande"))
	dits = []
	apprendre(["5A3"])
	c.avancer(1.0)
	check("la Manufacture royale en service, elle s'ouvre, et on le dit", z.attend("industrielle") == "" and dit("zone_ouverte").any(func(d): return d.type == "industrielle") and ind.monument().get("n", -1) == ma.n, z.attend("industrielle"))
	check("le nom de la zone est dans le message", "industrielle" in message(), message())
	peuple(16)
	c.gens.arreter(g)
	z._pousse = -1.0e9
	var q := zone("industrielle", 7)
	check("la fabrique n'est pas dans le menu Bâtir : la zone la bâtit", not "fabrique" in v.types())
	var prix: Dictionary = v.prix_bat("fabrique")
	var pris: Dictionary = z._pris()
	var nues: Array = z.mailles.keys().filter(func(m): return not v.routes.mailles.has(m) and not pris.has(m)).slice(0, 25)
	check("une parcelle coûte une fabrique", nues.size() == 25 and z.prix("industrielle", nues) == prix and prix == {"bois": 113, "pierre": 113}, "%s %s" % [prix, z.prix("industrielle", nues)])
	riche(0)
	z._pousse = 0.0
	c.avancer(21.0)
	z._pousse = -1.0e9
	var neuves: Array = z.vides("industrielle")
	check("des fabriques sortent de terre toutes seules, sans rien payer de plus", neuves.size() >= 1 and neuves.all(func(x): return x.type == "fabrique"), str(neuves.size()))
	batir_zone("industrielle", 5)
	neuves = z.vides("industrielle")
	check("terminée mais vide, une fabrique ne fait rien et n'emploie personne", neuves[0].fini and z.places(neuves[0]) == 0)
	riche(5000)
	check("deux personnes vont s'y installer", z.installer(g.slice(0, 2), "industrielle", q) == 2)
	attendre(func(): return g.slice(0, 2).all(func(p): return p.habitant > 0), 300.0)
	var p = g[0]
	var b: Dictionary = z.maison(p)
	check("elles y habitent, une chacune", b.type == "fabrique" and b.habitant == p.n and z.maison(g[1]) != b)
	attendre(func(): return p.ordre.get("type", "") == "fabriquer" and p.etat == "travail", 120.0)
	c.avancer(2.0)
	check("les voilà maîtres de fabrique", z.metier(p) == Age5.MAITRE[int(p.femme)] and p.poste == b.n, z.metier(p))
	check("le maître travaille devant sa porte, à la vue de tous", not p.dedans() and p.pos.distance_to(z.porte(b)) < 5.0, "%.1f m" % p.pos.distance_to(z.porte(b)))
	check("on lit ce qu'il fait", c.gens.activite(p) == "Fait des biens à vendre", c.gens.activite(p))
	check("sa famille : dix personnes au plus", z.famille_max(b) == 10, str(z.famille_max(b)))
	await images(3)
	var formes := {}
	for x in loger(g.slice(2, 5), "industrielle", q) + [b, z.maison(g[1])]:
		await images(2)
		formes[modele(x).resource_path.get_file()] = true
	check("les fabriques ont deux formes", formes.size() == 2 and formes.keys().all(func(x): return x.begins_with("AGE05_FABRIQUE")), str(formes.keys()))
	# Sans ouvrage : une fabrique pour quatre maisons ou fermes habitées.
	var seul = g.filter(func(x): return x.obeit() and x.habitant == 0)[0]
	c.gens.arreter(g.filter(func(x): return x.obeit()))
	batir_zone("industrielle", z.vides("industrielle").size() + 1)
	z.ouvertes["residentielle"] = true
	var vide_ := b.merged({"n": 89999, "type": "logis", "habitant": 0, "membres": 0.0}, true)
	v.batiments[89999] = vide_
	z.perimer()
	var tenues: int = v.batiments.values().filter(func(x): return x.type == "fabrique" and not Zones.vide(x)).size()
	var de_trop: int = (tenues + 1) * Age5.FABRIQUE_POUR - v.batiments.values().filter(func(x): return x.type in ["logis", "fermette"] and not Zones.vide(x)).size()
	var vers := {}
	for n in [0, de_trop - 1, de_trop]:
		for i in n:
			v.batiments[90000 + i] = vide_.merged({"n": 90000 + i, "habitant": 1, "membres": 1.0}, true)
		z.perimer()
		dits = []
		z._peupler([seul])
		vers[n] = dit("part_seul")[0].type
		c.gens.arreter([seul])
		for i in n:
			v.batiments.erase(90000 + i)
	v.batiments.erase(89999)
	z.perimer()
	check("sans ouvrage, on va d'abord vers les maisons ; une fabrique de plus pour quatre maisons ou fermes habitées", Age5.FABRIQUE_POUR == 4 and tenues >= 5 and vers.values() == ["residentielle", "residentielle", "industrielle"], "%s, %d fabriques" % [vers, tenues])
	c._parti = true


# --- Qui y travaille -------------------------------------------------------------------------------------------------

func _equipe() -> void:
	manufacture()
	var l := faubourg(2, 6)
	var fa: Array = l[0]
	var tous: Array = l[0] + l[1]
	attendre(func():
		for b in tous:
			b.nourri = 1.0
			b.jeune = 0.0
		return fa.all(func(b): return au_travail(b) == 3), 200.0)
	check("deux ouvriers rejoignent chaque maître", fa.all(func(b): return au_travail(b) == 3), str(fa.map(au_travail)))
	var ouvriers: Array = g.filter(func(p): return p.habitant > 0 and p.poste == fa[0].n and fa[0].habitant != p.n)
	check("ils habitent la zone résidentielle, et c'est leur métier", ouvriers.size() == 2 and ouvriers.all(func(p): return z.maison(p).type == "logis" and z.metier(p) == Age5.METIERS.fabrique[int(p.femme)]), str(ouvriers.map(z.metier)))
	check("eux travaillent à l'intérieur", ouvriers.all(func(p): return p.dedans()) and not c.gens.personne(fa[0].habitant).dedans())
	check("pas un de plus que l'équipe", z.places(fa[0]) == 3 and v.par_atelier(fa[0]) == 3)
	# Ce qu'ils font, et ce qu'ils gagnent.
	var avant: int = ind.faits.reduce(func(x, y): return x + y, 0)
	var salaire: float = ouvriers[0].gagne
	var ventes: float = fa.reduce(func(x, b): return x + gagne_de(b), 0.0)
	ind._midi = 0.0
	ouvrer(60.0, tous)
	var faits: int = ind.faits.reduce(func(x, y): return x + y, 0) - avant
	check("un ouvrier fait un bien en dix secondes avec les Mécanismes", v.rendement(fa[0]) == 1.5 and absi(faits - 36) <= 3 and ind.par_jour(fa[0], 3) * 2.0 == 72.0, "%d faits en une demi-journée" % faits)
	check("un ouvrier reçoit son salaire", pres(ouvriers[0].gagne - salaire, Age3.SALAIRE * 0.5, 0.3), "%.2f" % (ouvriers[0].gagne - salaire))
	var maitre = c.gens.personne(fa[0].habitant)
	ventes = fa.reduce(func(x, b): return x + gagne_de(b), 0.0) - ventes
	var chacune := Age4.valeur("bien") / Age4.LOT_BIENS * 0.8 - 10.0 * Age3.VALEUR / Age3.LOT
	check("un maître vit de ses ventes, sans salaire", faits > 0 and pres(ventes, faits * chacune, 0.1), "%.1f pour %d biens à %.2f" % [ventes, faits, chacune])
	# Le maître s'absente : la fabrique ferme.
	c.gens.arreter([maitre])
	maitre.prete = JOUR * 2.0
	check("le maître donne un coup de main : elle n'emploie plus personne", z.places(fa[0]) == 0)
	ouvrer(3.0, tous)
	check("ses ouvriers la quittent", au_travail(fa[0]) == 0 and ouvriers.all(func(p): return p.poste != fa[0].n), str(ouvriers.map(func(p): return p.poste)))
	check("l'autre continue", au_travail(fa[1]) == 3, str(au_travail(fa[1])))
	maitre.prete = 0.0
	c.gens.arreter([maitre])
	attendre(func():
		for b in tous:
			b.nourri = 1.0
			b.jeune = 0.0
		return au_travail(fa[0]) >= 1, 200.0)
	check("il revient : elle rouvre", au_travail(fa[0]) >= 1 and z.places(fa[0]) == 3, "%d, %d places" % [au_travail(fa[0]), z.places(fa[0])])
	# Il meurt : elle attend sa suite.
	c.gens.personne(fa[1].habitant).vie = 1.0
	z.perdre(c.gens.personne(fa[1].habitant))
	check("sans maître, elle est fermée", z.places(fa[1]) == 0)
	c._parti = true


# --- Les matières et la part ------------------------------------------------------------------------------------------------

func _matieres() -> void:
	manufacture()
	var b: Dictionary = faubourg(1, 0)[0][0]
	c.gens.arreter(g)
	var maitre = c.gens.personne(b.habitant)
	var stock: Dictionary = c.gens.stock
	var prix := Age4.valeur("bien") / Age4.LOT_BIENS
	var cout := 10.0 * Age3.VALEUR / Age3.LOT
	check("un bien prend cinq bois et cinq fer, et vaut trois fois ses matières", Village.matieres("fabrique") == {"bois": 5, "pierre": 5} and pres(prix, cout * 3.0))
	for part in Age3.PARTS:
		z.part = part
		stock.merge({"bois": 5000, "pierre": 5000, "or": 0, "bien": 0}, true)
		ind._biens = 0.0
		ind._pieces = 0.0
		maitre.gagne = 0.0
		for _k in 100:
			ind.fabriquer(b)
		check("à %d %% : votre part en biens, vos matières payées, le reste au maître" % part, absi(stock.bien - part) <= 1 and stock.bois == 4500 and stock.pierre == 4500 and absf(stock["or"] - cout * 100.0) <= 1.0 and pres(maitre.gagne, 100.0 * (prix * (1.0 - part / 100.0) - cout), 0.1),
			"%s, maître %.1f" % [stock, maitre.gagne])
	check("le maître y gagne, même à la plus lourde part", prix * 0.7 - cout > 0.0)
	# La réserve est pleine.
	z.part = 20
	stock.merge({"bois": 5000, "pierre": 5000, "or": 0, "bien": v.garde("bien")}, true)
	ind._biens = 0.0
	ind._pieces = 0.0
	for _k in 100:
		ind.fabriquer(b)
	check("réserve pleine : votre part est vendue avec le reste, et payée", stock.bien == v.garde("bien") and absf(stock["or"] - (cout * 100.0 + prix * 20.0)) <= 1.0, str(stock["or"]))
	# Ce que les fabriques vous laissent.
	for garde in Age5.RESERVES:
		ind.garde = garde
		stock.merge({"bois": garde + 12, "pierre": 9000, "bien": 0}, true)
		var n := 0
		while ind.fabriquer(b) and n < 10:
			n += 1
		check("elles vous laissent %d bois" % garde, n == 2 and stock.bois == garde + 2 and ind.manque() == "du bois", "%d faits, %d bois" % [n, stock.bois])
		stock.merge({"bois": 9000, "pierre": garde + 4}, true)
		stock.merge({"bois": garde + 10}, true)
		stock.pierre = 9000
		check("elles prennent jusque-là, pas un bien de moins : %d" % garde, ind.fabriquer(b) and ind.fabriquer(b) and stock.bois == garde and not ind.fabriquer(b), str(stock.bois))
		stock.merge({"bois": 9000, "pierre": garde + 4}, true)
		check("et %d fer" % garde, not ind.fabriquer(b) and stock.pierre == garde + 4 and v.manque_atelier(b) == "du fer", ind.manque())
	check("la Manufacture royale, elle, prend dans toute la réserve", v.manque_atelier(ma) == "", v.manque_atelier(ma))
	# On s'arrête sans rien perdre, on reprend quand les matières reviennent.
	ind.garde = 1000
	stock.merge({"bois": 1010, "pierre": 9000}, true)
	attendre(func(): return ind.manque() != "", 120.0)
	c.avancer(20.0)
	var arret: int = ind.faits.reduce(func(x, y): return x + y, 0)
	c.avancer(5.0)
	check("sans matières, elles attendent", ind.manque() == "du bois" and stock.bois >= 1000 and ind.faits.reduce(func(x, y): return x + y, 0) == arret, str(stock.bois))
	stock.bois = 5000
	attendre(func():
		b.nourri = 1.0
		b.jeune = 0.0
		return stock.bois < 5000, 150.0)
	check("elles reprennent dès qu'il y en a", stock.bois < 5000)
	# Le compte de chaque jour.
	ind.faits = [7]
	ind._midi = JOUR - 1.0
	ind.avancer(1.5)
	check("un nouveau jour : hier est gardé, aujourd'hui repart de zéro", ind.faits == [7, 0], str(ind.faits))
	ind._midi = JOUR - 1.0
	ind.faits[-1] = 3
	ind.avancer(1.5)
	check("avant-hier est oublié", ind.faits == [3, 0], str(ind.faits))
	c._parti = true


# --- La Grande commande ---------------------------------------------------------------------------------------------------------

func _commande() -> void:
	manufacture()
	var l := faubourg(1, 2)
	var tous: Array = l[0] + l[1]
	var b: Dictionary = l[0][0]
	attendre(func():
		for x in tous:
			x.nourri = 1.0
			x.jeune = 0.0
		return au_travail(b) == 3, 200.0)
	check("la fabrique tourne à trois", au_travail(b) == 3, str(au_travail(b)))
	var stock: Dictionary = c.gens.stock
	var bois: int = stock.bois
	ouvrer(50.0, tous)
	var d1: int = bois - stock.bois
	var po := poser("poterie", c.monde.site, 20.0)
	stock.merge({"bois": 50000, "pierre": 50000}, true)
	var avant := [ma, po, b].map(v.rendement)
	check("elle se lance", z.refuse("commande") == "" and z.lancer("commande") and ind.grande == JOUR * 5.0, z.refuse("commande"))
	check("on le dit", "Grande commande : pendant 5 jours" in message() and "deux fois plus de matières" in message(), message())
	check("tout ce qui se fabrique va deux fois plus vite", [ma, po, b].map(v.rendement) == avant.map(func(x): return x * 2.0), str([ma, po, b].map(v.rendement)))
	bois = stock.bois
	ouvrer(50.0, tous)
	var d2: int = bois - stock.bois
	check("et prend deux fois plus de matières", d1 >= 60 and absf(float(d2) / d1 - 2.0) < 0.15, "%d puis %d" % [d1, d2])
	check("on ne la relance pas pendant qu'elle dure", z.refuse("commande") == "En cours : encore 5 jours" and not z.lancer("commande"), z.refuse("commande"))
	dits = []
	attendre(func(): return ind.grande == 0.0, JOUR * 6.0)
	check("cinq jours après, c'est fini, et on le dit", dit("grande_finie").size() == 1 and [ma, po, b].map(v.rendement) == avant and "La Grande commande est livrée" in message(), message())
	check("la suivante attend quinze jours après la première", z.refuse("commande") in ["Encore 10 jours d'attente", "Encore 11 jours d'attente"], z.refuse("commande"))
	z.attente.commande = 0.0
	v.retirer(ma)
	c.avancer(1.0)
	check("sans la Manufacture royale, elle ne se lance pas", z.refuse("commande") == "La Manufacture royale n'est pas en service" and not z.lancer("commande"), z.refuse("commande"))
	check("les fabriques, elles, continuent", z.attend("industrielle") == "" and z.places(b) == 3)
	c._parti = true


# --- L'écran -----------------------------------------------------------------------------------------------------------------------

func _fiches() -> void:
	var ord = c.hud.ordres
	var mots := func() -> Array: return ord.cases.map(func(x): return x.bouton.text.get_slice("\n \n", 0).strip_edges().replace("\n", " "))
	manufacture()
	peuple(12)
	c.gens.arreter(g)
	co._prochain = 1e6
	await touche(KEY_V)
	await images(6)
	check("l'outil Zones propose la quatrième", mots.call() == ["Zone agricole", "Zone résidentielle", "Zone commerciale", "Zone industrielle", "Effacer une zone", "Coup de main"], str(mots.call()))
	await appuyer(ord.cases[3].bouton)
	await images(3)
	check("un clic la prend", c.commandes.pose == "zone_industrielle", c.commandes.pose)
	check("son aide dit le prix d'une fabrique", Ordres.prix_texte(v.prix_bat("fabrique")) in ord.cases[3].bouton.tooltip_text, ord.cases[3].bouton.tooltip_text)
	var q := rue("industrielle", 4)
	riche(5000)
	await voir(q, 70.0)
	var a := ecran(q - Vector2.ONE * 18.0)
	var b := ecran(q + Vector2.ONE * 18.0)
	await bouger(a)
	bouton(a, MOUSE_BUTTON_LEFT, true)
	for i in 4:
		await bouger(a.lerp(b, (i + 1) / 4.0), MOUSE_BUTTON_MASK_LEFT)
	await images(3)
	bouton(b, MOUSE_BUTTON_LEFT, false)
	await images(4)
	check("glisser la trace", z.mailles.values().has("industrielle"), str(z.mailles.size()))
	check("elle est dessinée", c.dessin.zones._cadres.industrielle.visible)
	await clic(ecran(q), MOUSE_BUTTON_RIGHT)
	peindre("industrielle", q, 60.0)
	batir_zone("industrielle", 1)
	z._pousse = -1.0e9
	var ici: Vector2 = Zones.milieu("industrielle", z.libres("industrielle")[0])
	c.commandes.choisir([g[0]])
	await voir(ici, 45.0)
	await bouger(ecran(ici))
	await images(3)
	check("le pointeur propose de s'installer", c.commandes.intention().begins_with("S'installer : 1 bâtiment attend quelqu'un"), c.commandes.intention())
	await clic(ecran(ici), MOUSE_BUTTON_RIGHT)
	check("un clic droit : il s'installe", g[0].ordre.get("type", "") == "installer" and v.batiments[g[0].ordre.b].type == "fabrique", str(g[0].ordre))
	# Vide, puis tenue.
	var fa: Dictionary = v.batiments[g[0].ordre.b]
	c.commandes.choisir([])
	c.commandes.objet = {"genre": "batiment", "n": fa.n}
	await images(4)
	check("vide, sa fiche dit qu'elle ne sert à rien", c.hud._titre.text == "Fabrique" and "Fabrique vide" in textes(c.hud._milieu), textes(c.hud._milieu))
	attendre(func():
		fa.nourri = 1.0
		fa.jeune = 0.0
		return au_travail(fa) == 1, 200.0)
	fa.membres = 5.0
	c.gens.stock.merge({"bois": 5000, "pierre": 5000}, true)
	ind.faits = [30, 12]
	await images(4)
	var fiche := textes(c.hud._milieu)
	check("la fiche de la fabrique : qui la tient, qui y travaille, ce qu'elle fait", g[0].nom in fiche and "1 sur 3 au travail" in fiche and "12 biens par jour" in fiche and "Chaque bien prend 5 bois, 5 fer" in fiche, fiche)
	# Sa fumée.
	var fu = c.dessin.industrie
	fu._t = 0.0
	await voir(fa.pos, 45.0)
	fu.montrer(0.1)
	check("elle fume tant que l'on y travaille", fu._fumees.has(fa.n) and fu._fumees[fa.n].size() == Fumee.CHEMINEES[c.dessin._modele(v.infos(fa), fa)].size() and fu._fumees[fa.n].all(func(x): return x.emitting), str(fu._fumees))
	var bout: Vector3 = fu._fumees[fa.n][0].position
	check("au-dessus de son toit", Vector2(bout.x, bout.z).distance_to(fa.pos) < 5.0 and bout.y > c.hauteur(fa.pos) + 9.0, str(bout))
	c.gens.stock.bois = 900
	fu._t = 0.0
	fu.montrer(0.1)
	check("sans matières, la fumée s'arrête", fu._fumees[fa.n].all(func(x): return not x.emitting))
	await images(3)
	check("et la fiche dit ce qui manque", "Il manque du bois : elles vous en laissent 1\u202f000" in textes(c.hud._milieu) or "Il manque du bois : elles vous en laissent 1" in textes(c.hud._milieu), textes(c.hud._milieu))
	c.gens.stock.bois = 5000
	# Son maître, la zone.
	c.commandes.objet = {"genre": "habitant", "n": g[0].n}
	g[0].salaire = 42.0
	await images(4)
	fiche = textes(c.hud._milieu)
	check("celle du maître : ses ventes, pas un salaire", "Habite : fabrique" in fiche and "Ses ventes : 42 pièces par jour" in fiche and not "salaire" in fiche, fiche)
	c.commandes.objet = {"genre": "zone", "type": "industrielle", "n": 0, "pos": ici}
	await images(4)
	fiche = textes(c.hud._milieu)
	check("celle de la zone : les biens d'aujourd'hui et d'hier", c.hud._titre.text == "Zone industrielle" and "1 fabrique habitée" in fiche and "Aujourd'hui : 12 biens, dont 2 pour vous ; hier : 30" in fiche, fiche)
	# La Manufacture royale.
	c.commandes.objet = {"genre": "batiment", "n": ma.n}
	await images(6)
	check("la Manufacture royale règle ce que les fabriques vous laissent", c.hud._titre.text == "Manufacture royale" and "Bois et fer que les fabriques vous laissent" in textes(c.hud._contenu), textes(c.hud._contenu))
	var choix: Array = c.hud._contenu.find_children("*", "Button", true, false).filter(func(x): return x.toggle_mode)
	check("trois choix, celui du milieu est pris", choix.size() == 3 and choix.map(func(x): return x.button_pressed) == [false, true, false], str(choix.map(func(x): return x.text)))
	await appuyer(choix[2])
	await images(3)
	check("un clic en change", ind.garde == 3000, str(ind.garde))
	var gc: Button = ord.cases.filter(func(x): return x.code == "commande")[0].bouton
	check("elle propose la Grande commande", "Grande" in gc.text and "2 fois plus de matières" in gc.tooltip_text, str(mots.call()))
	await appuyer(gc)
	await images(4)
	check("un clic la lance", ind.grande > 0.0 and "Grande commande : pendant 5 jours" in message(), message())
	check("la fiche le dit", "Grande commande : production × 2, encore 5 jours" in textes(c.hud._milieu), textes(c.hud._milieu))
	c.commandes.objet = {"genre": "batiment", "n": fa.n}
	await images(4)
	check("celle de la fabrique aussi", "24 biens par jour" in textes(c.hud._milieu) and "production × 2" in textes(c.hud._milieu), textes(c.hud._milieu))
	# Le centre, en haut, l'aide, l'arbre, Gestion, les textes du passage.
	var ha_ := poser("marche", c.monde.site, 18.0)
	c.commandes.objet = {"genre": "batiment", "n": ha_.n}
	await images(4)
	check("votre part dit aussi les fabriques", "biens des fabriques" in textes(c.hud._contenu), textes(c.hud._contenu))
	check("la bulle des pièces parle des fabriques", "fabriques" in c.hud._bulle_or.tooltip_text, c.hud._bulle_or.tooltip_text)
	c.commandes.objet = {}
	c.hud.aide.ouvrir()
	await images(3)
	check("l'aide a sa partie sur l'industrie", "Clic sur la Manufacture royale" in textes(c.hud.aide))
	await touche(KEY_ESCAPE)
	c.gestion.ouvrir("zones")
	await images(20)
	var volet := textes(c.gestion)
	check("Gestion : la zone, ce qu'elle fait, et de quoi la tracer", "Zone industrielle : " in volet and "Aujourd'hui : " in volet and "Tracer : zone industrielle" in str(c.gestion.detail()), volet)
	check("sa légende a les quatre zones", c.gestion.legende()[1].map(func(x): return x[0]).slice(0, 4) == ["Agricole", "Résidentielle", "Commerciale", "Industrielle"], str(c.gestion.legende()))
	var teintes: Array = Age3.ZONES.values().map(func(x): return x.couleur)
	check("quatre couleurs bien à elles", range(4).all(func(i): return range(i).all(func(j): return Vector3(teintes[i].r - teintes[j].r, teintes[i].g - teintes[j].g, teintes[i].b - teintes[j].b).length() > 0.4)))
	c.gestion.fermer()
	await images(3)
	for f in [Vector2i(1024, 576), Vector2i(1920, 1080)]:
		root.size = f
		c.commandes.objet = {"genre": "batiment", "n": ma.n}
		await images(6)
		check("à %d × %d, la fiche de la Manufacture royale et ses cases restent dans l'écran" % [f.x, f.y], root.get_visible_rect().encloses(c.hud._milieu.get_global_rect().grow(-2.0)) and ord.cases.all(func(e): return root.get_visible_rect().encloses(e.bouton.get_global_rect().grow(-2.0))))
	c._parti = true


# --- La sauvegarde --------------------------------------------------------------------------------------------------------------------

func _etat_industrie() -> Dictionary:
	return {"industrie": [roundi(ind.grande), ind.garde, ind.faits, snappedf(ind._biens, 0.01), snappedf(ind._pieces, 0.01)], "attente": roundi(z.attente.commande), "ouverte": z.ouvertes.has("industrielle"),
		"zones": z.mailles.values().count("industrielle"), "fabriques": v.batiments.values().filter(func(b): return b.type == "fabrique").map(func(b): return [b.n, b.habitant, int(b.membres), b.pos]),
		"metiers": g.map(func(p): return [p.n, z.metier(p), p.poste] if p.habitant > 0 else []), "reserve": c.gens.stock}


func _retour() -> void:
	manufacture()
	var l := faubourg(2, 4)
	var tous: Array = l[0] + l[1]
	ind.garde = 300
	attendre(func():
		for b in tous:
			b.nourri = 1.0
			b.jeune = 0.0
		return au_travail(l[0][0]) == 3, 200.0)
	z.lancer("commande")
	ouvrer(40.0, tous)
	var avant := _etat_industrie()
	var midi: float = ind._midi
	check("de quoi garder : deux fabriques, leurs ouvriers, une Grande commande, des biens faits", avant.fabriques.size() == 2 and avant.industrie[0] > 0 and ind.faits[-1] > 10 and avant.metiers.filter(func(x): return not x.is_empty() and "Ouvri" in x[1]).size() == 4, str(avant).left(500))
	c.enregistrer()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Fichier.chemin))
	check("version du jour", int(d.version) == Fichier.VERSION and Fichier.VERSION >= 23, str(d.version))
	await ouvrir({"action": "reprendre"})
	_noter()
	_tenir()
	_revoir()
	var apres := _etat_industrie()
	var faux := avant.keys().filter(func(x): return str(avant[x]) != str(apres[x]))
	check("tout revient", faux.is_empty(), str(faux.map(func(x): return [x, avant[x], apres[x]])).left(900))
	check("la journée reprend où elle en était", absf(ind._midi - midi) < 2.0 and midi > 10.0, "%.1f, %.1f" % [midi, ind._midi])
	var n: int = ind.faits[-1]
	attendre(func(): return ind.faits[-1] > n, 60.0)
	check("les fabriques reprennent leur ouvrage", ind.faits[-1] > n, str(ind.faits))
	# On démolit : le maître se dirige de nouveau, ses ouvriers cherchent un autre métier.
	var maitre = c.gens.personne(v.batiments[avant.fabriques[0][0]].habitant)
	v.retirer(v.batiments[avant.fabriques[0][0]])
	v.retirer(v.batiments[avant.fabriques[1][0]])
	c.avancer(3.0)
	check("démolies : les maîtres se dirigent de nouveau, plus personne n'y travaille", maitre.habitant == 0 and maitre.obeit() and g.all(func(p): return c.gens.activite(p) != "Fait des biens à vendre"), str(g.map(c.gens.activite)))
	# Une ville d'avant l'industrie.
	c.enregistrer()
	d = JSON.parse_string(FileAccess.get_file_as_string(Fichier.chemin))
	d.version = 18
	d.village.erase("industrie")
	d.village.zones.attente.erase("commande")
	d.village.zones.zones.erase("industrielle")
	d.village.zones.ouvertes.erase("industrielle")
	var f := FileAccess.open(Fichier.chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	await ouvrir({"action": "reprendre"})
	_noter()
	_tenir()
	_revoir()
	c.avancer(1.0)
	check("une ville d'avant l'industrie s'ouvre", v.age == 5 and ind.grande == 0.0 and ind.garde == Age5.RESERVE and ind.faits == [0], str(ind.faits))
	check("sa zone industrielle s'ouvre, sa Grande commande est prête", z.ouvertes.has("industrielle") and z.refuse("commande") == "", z.refuse("commande"))
	c._parti = true
