extends "res://outils/tests/test_ville6.gd"
## La zone de bureaux de l'Âge VI et ce qui va avec : son ouverture, ses directeurs et leurs employés, les services et la
## part, le Grand projet, les rayons du Grand magasin, la part payée en pièces, l'écran, la sauvegarde. En huit parties, à
## lancer en même temps : godot --headless --path . -s res://outils/tests/test_bureaux.gd --
## papiers|ouverture|services|projet|rayons|argent|fiches|retour
## Sans nom : toutes, l'une après l'autre. Écrit dans user://essai_bureaux_*.json.

const Age7 := preload("res://bench/ages/age7.gd")

var bu                     # bureaux.gd


func _tout() -> void:
	var a := OS.get_cmdline_user_args()
	var parties: Array = Array(a) if not a.is_empty() else ["papiers", "ouverture", "services", "projet", "rayons", "argent", "fiches", "retour"]
	Fichier.chemin = "user://essai_bureaux_%s.json" % parties[0]
	Preferences.chemin = "user://essai_bureaux_%s.cfg" % parties[0]
	OS.add_logger(journal)
	for p in parties:
		print("--- ", p)
		if p != "papiers":
			await _age6()
		await call("_" + p)
	check("aucune erreur de script", journal.erreurs.is_empty(), str(journal.erreurs).left(300))
	OS.remove_logger(journal)
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


# --- Outils ------------------------------------------------------------------------------------------------

## Une petite ville à l'entrée de l'Âge VI, où rien n'arrive tout seul.
func _age6() -> void:
	await _nouveau()
	await _passe()
	await _cite()
	z = v.zones
	apprendre(["3A1", "3A4", "3D4"])
	await _ville()
	_tenir()
	await renaitre()
	_tenir()
	await renaitre()
	_tenir()
	_revoir()
	es = Essai.new(c)
	dits = []
	c.combat.dans = 1e9
	co._prochain = 1e9
	z._pousse = -1.0e9
	calmer()


## Plus aucun incendie, ni vol, ni malaise.
func calmer() -> void:
	v.equipes.depuis = -1.0e9
	v.equipes.tirage = {}
	v.equipes.incidents.clear()


func _revoir() -> void:
	super()
	bu = v.bureaux


## Le Centre de transmissions, relié.
func centre() -> Dictionary:
	riche(9000)
	var b := poser("transmissions", c.monde.site, 20.0)
	c.avancer(1.0)
	return b


## Des bureaux tenus et des maisons habitées, le long d'une même rue. Rend [bureaux, maisons].
func quartier_(bureaux: int, maisons: int) -> Array:
	peuple(9 + bureaux + maisons)
	c.gens.arreter(g)
	var q := zone("bureaux", bureaux + 2)
	var l := [loger(g.slice(0, bureaux), "bureaux", q)]
	z.ouvertes["residentielle"] = true
	peindre("residentielle", q + axe * 48.0, 44.0)
	l.append(loger(g.slice(bureaux, bureaux + maisons), "residentielle", q + axe * 24.0))
	z._pousse = -1.0e9
	return l


func rendus() -> int:
	return bu.rendus.reduce(func(x, y): return x + y, 0)


# --- Le document -------------------------------------------------------------------------------------------

func _papiers() -> void:
	var tout := FileAccess.get_file_as_string(ARBRE)
	var six := tout.get_slice("## Âge VI :", 1).get_slice("\n## ", 0)
	var zo: Dictionary = Age3.ZONES.bureaux
	check("la zone : à l'Âge VI, avec le Centre de transmissions et le Télégraphe", tout.contains("| Bureaux | VI | Centre de transmissions + B2 |") and zo.age == 6 and Age6.BATS[zo.monument].nom == "Centre de transmissions" and zo.savoirs == ["6B2"])
	check("son monument est celui de l'âge", six.contains("- **Bureaux :** Centre de transmissions. **Cette zone s'ouvre ici.**"))
	check("le Télégraphe l'ouvre", Age6.EVOS["6B2"][4].begins_with("Ouvre la zone de bureaux"), Age6.EVOS["6B2"][4])
	check("le Grand projet, mot pour mot", tout.contains("| Bureaux | Grand projet | %s |" % Age3.POUVOIRS.projet.sert), Age3.POUVOIRS.projet.sert)
	check("ce qu'il change est ce qu'il dit", Age6.PROJET == 0.5)
	check("un service à huit pièces ; un bureau pour cinq maisons ; un objet par jour pour dix habitants, et cinquante gardés", [Age6.SERVICE, Age6.BUREAU_POUR, Age6.RAYON_POUR, Age6.RAYON_GARDE] == [8.0, 5, 10, 50])
	check("les rayons : la ville plus contente, un quart d'arrivées en plus", tout.contains("| VI | Grand magasin | Rayons | Les habitants achètent les produits de vos usines | Ville plus contente, arrivées + 25 % |") and Age6.RAYONS == 1.25)
	check("la part : en nature jusqu'à l'Âge V, de l'argent à partir de l'Âge VI", tout.contains("une part des récoltes et des ventes aux Âges III à V, de l'argent à partir de l'Âge VI. Toutes les zones la versent."))
	check("cinq zones, cinq bâtiments, cinq pouvoirs, dans l'ordre du document", Age3.ZONES.keys() == ["agricole", "residentielle", "commerciale", "industrielle", "bureaux"] and Age3.LOGIS.keys() == ["fermette", "logis", "boutique", "fabrique", "bureau"] and Age3.POUVOIRS.keys() == ["moisson", "appel", "foire", "commande", "projet"], str(Age3.POUVOIRS.keys()))
	var teintes: Array = Age3.ZONES.values().map(func(x): return x.couleur)
	check("cinq couleurs bien à elles", range(5).all(func(i): return range(i).all(func(j): return Vector3(teintes[i].r - teintes[j].r, teintes[i].g - teintes[j].g, teintes[i].b - teintes[j].b).length() > 0.4)))
	var icones: Dictionary = load("res://bench/ui_fx.gd").ICON_PATHS
	var info: Dictionary = Age3.LOGIS.bureau
	check("chaque icône existe", [zo, info, Age3.POUVOIRS.projet].all(func(x): return icones.has(x.icone)))
	check("cent bois, deux cents fer, un directeur et quatre employés", info.bois == 100 and info.pierre == 200 and info.temps == 80.0 and info.equipe == 5 and info.famille == 10)
	check("il prend dix mètres sur dix, toute sa parcelle", info.demi == 5.0 and Zones.FOND.bureaux * 2.0 == 10.0 and Zones.MAISON.bureaux * 2 + 1 == Zones.FOND.bureaux)
	check("il ne se pose pas à la main", not "bureau" in Age6.MENU.reduce(func(l, p): return l + p[1], []) and Age2.BATIMENTS.has("bureau"))
	check("un métier et un titre pour ceux qui y travaillent", Age6.METIERS.bureau == ["Employé de bureau", "Employée de bureau"] and Age6.DIRECTEUR == ["Directeur", "Directrice"])
	var modeles: Array = [info.modele, "age_07/AGE07_BUREAU"].reduce(func(l, m): return l + ["", "_OS", "_B", "_B_OS"].map(func(fin): return m + fin), [])
	check("chaque modèle existe, à l'Âge VI et à l'Âge VII", modeles.all(func(m): return ResourceLoader.exists(Dessin._chemin(m))), str(modeles.filter(func(m): return not ResourceLoader.exists(Dessin._chemin(m)))))
	for m in [info.modele, info.modele + "_B", "age_07/AGE07_BUREAU", "age_07/AGE07_BUREAU_B"]:
		var haut: float = info.haut if m.begins_with("age_06") else Age7.REFAITS.bureau.haut
		var boite := _maille_de(load(Dessin._chemin(m)).instantiate()).get_aabb()
		var loin := maxf(maxf(-boite.position.x, boite.end.x), -boite.position.z)
		check("%s remplit son terrain carré, contre ses voisins" % m.get_file(), loin <= info.demi and loin > info.demi - 0.1 and boite.end.z <= info.demi + 1.0 and absf(boite.end.y - haut) < 4.0, "%.2f, devant %.2f, haut %.1f" % [loin, boite.end.z, boite.end.y])


# --- Elle s'ouvre, elle pousse -----------------------------------------------------------------------------------

func _ouverture() -> void:
	check("à l'Âge VI, cinq zones", z.types() == ["agricole", "residentielle", "commerciale", "industrielle", "bureaux"], str(z.types()))
	check("elle dit tout ce qu'elle demande", z.attend("bureaux") == "Demande : Centre de transmissions en service, Télégraphe", z.attend("bureaux"))
	var ce := centre()
	check("le Centre de transmissions seul ne suffit pas", z.attend("bureaux") == "Demande : Télégraphe" and not z.ouvertes.has("bureaux"), z.attend("bureaux"))
	check("fermée, elle n'a pas de Grand projet", z.refuse("projet") == "La zone de bureaux n'est pas ouverte" and not z.lancer("projet") and not bu.projet, z.refuse("projet"))
	dits = []
	apprendre(["6B2"])
	c.avancer(1.0)
	check("le Télégraphe connu, elle s'ouvre, et on le dit", z.attend("bureaux") == "" and dit("zone_ouverte").any(func(d): return d.type == "bureaux") and "de bureaux" in message() and bu.monument().n == ce.n, message())
	peuple(22)
	c.gens.arreter(g)
	var q := zone("bureaux", 7)
	check("le bureau n'est pas dans le menu Bâtir : la zone le bâtit", not "bureau" in v.types())
	riche(0)
	z._pousse = 0.0
	c.avancer(21.0)
	z._pousse = -1.0e9
	var neufs: Array = z.vides("bureaux")
	check("des bureaux sortent de terre tout seuls, sans rien payer", neufs.size() >= 1 and neufs.all(func(x): return x.type == "bureau"), str(neufs.size()))
	batir_zone("bureaux", 5)
	neufs = z.vides("bureaux")
	check("fini mais vide, il ne sert à rien et n'emploie personne", neufs[0].fini and z.places(neufs[0]) == 0 and v.par_atelier(neufs[0]) == 5)
	check("deux personnes vont s'y installer", z.installer(g.slice(0, 2), "bureaux", q) == 2)
	attendre(func(): return g.slice(0, 2).all(func(p): return p.habitant > 0), 300.0)
	var p = g[0]
	var b: Dictionary = z.maison(p)
	check("elles y habitent, une chacune", b.type == "bureau" and b.habitant == p.n and z.maison(g[1]) != b)
	attendre(func(): return p.ordre.get("type", "") == "fabriquer" and p.etat == "travail", 120.0)
	c.avancer(2.0)
	check("les voilà à la direction", z.metier(p) == Age6.DIRECTEUR[int(p.femme)] and p.poste == b.n, z.metier(p))
	check("on travaille à l'intérieur, on le lit", p.dedans() and c.gens.activite(p) == "Travaille au bureau", c.gens.activite(p))
	check("sa famille : dix personnes au plus", z.famille_max(b) == 10, str(z.famille_max(b)))
	var formes := {}
	for x in loger(g.slice(2, 5), "bureaux", q) + [b, z.maison(g[1])]:
		await images(2)
		formes[modele(x).resource_path.get_file()] = true
	check("les bureaux ont deux formes", formes.size() == 2 and formes.keys().all(func(x): return x.begins_with("AGE06_BUREAU")), str(formes.keys()))
	# Sans ouvrage : un bureau pour cinq maisons ou fermes habitées.
	var seul = g.filter(func(x): return x.obeit() and x.habitant == 0)[0]
	c.gens.arreter(g.filter(func(x): return x.obeit()))
	batir_zone("bureaux", z.vides("bureaux").size() + 1)
	z.ouvertes["residentielle"] = true
	var vide_ := b.merged({"n": 89999, "type": "logis", "habitant": 0, "membres": 0.0}, true)
	v.batiments[89999] = vide_
	z.perimer()
	var tenus: int = v.batiments.values().filter(func(x): return x.type == "bureau" and not Zones.vide(x)).size()
	var de_trop: int = (tenus + 1) * Age6.BUREAU_POUR - v.batiments.values().filter(func(x): return x.type in ["logis", "fermette"] and not Zones.vide(x)).size()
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
	check("sans ouvrage, on va d'abord vers les maisons ; un bureau de plus pour cinq maisons ou fermes habitées", tenus >= 5 and vers.values() == ["residentielle", "residentielle", "bureaux"], "%s, %d bureaux" % [vers, tenus])
	# À l'Âge V, rien de tout cela.
	v.age = 5
	z.ouvertes.erase("bureaux")
	check("à l'Âge V, elle n'existe pas encore", not "bureaux" in z.types() and z.attend("bureaux") == "Demande : l'Âge VI", z.attend("bureaux"))
	v.age = 6
	c._parti = true


# --- Ce qu'ils rapportent --------------------------------------------------------------------------------------------

func _services() -> void:
	centre()
	apprendre(["6B2"])
	poser("grenier", c.monde.site, 20.0)
	poser("marche", c.monde.site, 20.0)
	var l := quartier_(1, 6)
	var b: Dictionary = l[0][0]
	var tous: Array = l[0] + l[1]
	attendre(func():
		for x in tous:
			x.nourri = 1.0
			x.jeune = 0.0
		return au_travail(b) == 5, 200.0)
	var employes: Array = g.filter(func(p): return p.habitant > 0 and p.poste == b.n and b.habitant != p.n)
	check("quatre employés rejoignent le directeur, venus de la zone résidentielle", au_travail(b) == 5 and employes.size() == 4 and employes.all(func(p): return z.maison(p).type == "logis" and z.metier(p) == Age6.METIERS.bureau[int(p.femme)]), str(employes.map(z.metier)))
	check("pas un de plus", z.places(b) == 5 and v.par_atelier(b) == 5)
	var chef = c.gens.personne(b.habitant)
	bu.rendus = [0]
	bu._midi = 0.0
	bu._pieces = 0.0
	var salaire: float = employes[0].gagne
	chef.gagne = 0.0
	ouvrer(60.0, tous)
	check("un service toutes les quinze secondes : vingt en une demi-journée à cinq", absi(rendus() - 20) <= 2, str(rendus()))
	check("ce que la fiche annonce", pres(bu.par_jour(5), 40.0 * Age6.SERVICE, 0.1), "%.1f" % bu.par_jour(5))
	check("un employé reçoit son salaire", pres(employes[0].gagne - salaire, Age3.SALAIRE * 0.5, 0.3), "%.2f" % (employes[0].gagne - salaire))
	check("le directeur vit de ses services, sans salaire", pres(chef.gagne, rendus() * Age6.SERVICE * (100 - z.part) / 100.0, 0.5), "%.1f" % chef.gagne)
	# La part, au centime près, payée tout de suite.
	c.gens.arreter(g)
	for part in Age3.PARTS:
		z.part = part
		bu._pieces = 0.0
		chef.gagne = 0.0
		c.gens.stock["or"] = 0
		var gagne: int = co._comptes[-1]
		for _k in 50:
			bu.servir(b)
		check("à %d %% : votre part en pièces, le reste au directeur" % part, absi(c.gens.stock["or"] - int(50 * Age6.SERVICE * part / 100.0)) <= 1 and pres(chef.gagne, 50 * Age6.SERVICE * (100 - part) / 100.0, 0.01), "%d, %.1f" % [c.gens.stock["or"], chef.gagne])
		check("elle compte dans vos ventes", co._comptes[-1] - gagne == c.gens.stock["or"], str(co._comptes))
	z.part = 20
	# L'électricité.
	check("sans électricité, l'allure ordinaire", v.rendement(b) == 1.0, str(v.rendement(b)))
	va.courant = true
	check("avec elle, moitié plus de services", v.rendement(b) == Age6.COURANT and Age6.COURANT == 1.5 and pres(bu.par_jour(5), 60.0 * Age6.SERVICE, 0.1), str(v.rendement(b)))
	va.courant = false
	# Sans le Centre de transmissions.
	var ce: Dictionary = bu.monument()
	var n: int = rendus()
	v.retirer(ce)
	check("sans le Centre de transmissions, plus rien", bu.manque() == "le Centre de transmissions" and v.manque_atelier(b) == bu.manque() and not bu.servir(b) and rendus() == n, bu.manque())
	centre()
	check("il revient, ils reprennent", bu.manque() == "" and bu.servir(b))
	# Le directeur s'absente : le bureau ferme.
	chef.prete = JOUR
	check("le directeur donne un coup de main : le bureau n'emploie plus personne", z.places(b) == 0)
	chef.prete = 0.0
	# Le compte de chaque jour.
	bu.rendus = [9]
	bu._midi = JOUR - 1.0
	bu.avancer(1.5)
	check("un nouveau jour : hier est gardé, aujourd'hui repart de zéro", bu.rendus == [9, 0], str(bu.rendus))
	bu.rendus[-1] = 4
	bu._midi = JOUR - 1.0
	bu.avancer(1.5)
	check("avant-hier est oublié", bu.rendus == [4, 0], str(bu.rendus))
	c._parti = true


# --- Le Grand projet -----------------------------------------------------------------------------------------------

func _projet() -> void:
	centre()
	apprendre(["6B2"])
	c.avancer(1.0)
	var um: Dictionary = {}
	vapeur_connue()
	um = poser("usine_mecanique", c.monde.site, 20.0)
	riche(9000)
	var plein: float = v.duree("6A3")
	check("sans lui, le temps ordinaire", v.duree_prevue("6A3") == plein)
	check("il se lance", z.refuse("projet") == "" and z.lancer("projet") and bu.projet, z.refuse("projet"))
	check("il attend une recherche, et le dit", z.refuse("projet") == "Prêt : lancez une recherche" and not z.lancer("projet"), z.refuse("projet"))
	check("la prochaine prendra deux fois moins de temps, au même prix", v.duree_prevue("6A3") == plein * 0.5 and v.prix_de("6A3") == Age6.prix_evo("6A3"), "%.0f %.0f" % [v.duree_prevue("6A3"), plein])
	check("le passage d'âge aussi", v.duree_prevue(Age2.PASSAGE) == v.duree(Age2.PASSAGE) * 0.5)
	check("mais ni un camion, ni une arrivée", v.duree_prevue("personne") == v.duree("personne"))
	check("une arrivée ne le prend pas", v.lancer(v.batiments[0], "personne") and bu.projet and not v.batiments[0].file[-1].get("vite", false), v.empeche(v.batiments[0], "personne"))
	check("la première recherche le prend", v.lancer(um, "6A3") and not bu.projet and um.file[-1].vite and v.duree_de(um.file[-1]) == plein * 0.5, v.empeche(um, "6A3"))
	v.annuler(um, um.file.size() - 1)
	check("annulée, il attend la suivante", bu.projet and um.file.is_empty())
	riche(9000)
	v.lancer(um, "6A3")
	c.avancer(1.0)
	check("elle avance deux fois plus vite", pres(v.avance("6A3"), um.file[0].t / (plein * 0.5), 0.001), str(v.avance("6A3")))
	um.file[0].t = plein * 0.5 - 1.0
	c.avancer(1.5)
	check("et se termine à mi-temps", v.sait("6A3") and um.file.is_empty())
	check("la suivante prend tout son temps", v.duree_prevue("6A4") == v.duree("6A4"))
	check("il faut attendre avant un autre", z.refuse("projet") == "Encore %d jours d'attente" % int(Age3.POUVOIR_J), z.refuse("projet"))
	z.attente.projet = 0.0
	v.retirer(bu.monument())
	c.avancer(1.0)
	check("sans le Centre de transmissions, il se refuse", z.refuse("projet") == "Le Centre de transmissions n'est pas en service", z.refuse("projet"))
	c._parti = true


# --- Les rayons du Grand magasin ------------------------------------------------------------------------------------------

func _rayons() -> void:
	apprendre(["4A1", "4A2"])
	var ha := poser("marche", c.monde.site, 20.0)
	poser("grenier", c.monde.site, 20.0)
	c.avancer(1.0)
	check("le Grand magasin est là", not ha.is_empty() and v.infos(ha).nom == "Grand magasin")
	peuple(14)
	c.gens.arreter(g)
	var logis: Array = loger(g.slice(0, 4), "residentielle", zone("residentielle", 5))
	for b in logis:
		b.membres = 5.0
	z._compter()
	var stock: Dictionary = c.gens.stock
	for o in Age4.BIENS:
		stock[o] = Age6.RAYON_GARDE
	c.avancer(1.0)
	check("on vous laisse cinquante objets de chaque sorte", co.en_rayon().is_empty() and not co.garnis, str(co.en_rayon()))
	stock.bien = Age6.RAYON_GARDE + 10
	stock.tissu = Age6.RAYON_GARDE + 3
	check("le reste est en rayon, le plus nombreux d'abord", co.en_rayon() == [["bien", 10], ["tissu", 3]], str(co.en_rayon()))
	check("un objet par jour pour dix habitants", pres(co.envies(), c.gens.installes().size() / 10.0) and Age6.RAYON_POUR == 10, "%.2f" % co.envies())
	stock["or"] = 0
	co._du = 0.0
	co._envie = 0.95
	co.rayons = [0]
	var valeur: float = Age4.valeur("bien") / Age4.LOT_BIENS * co.ventes()
	co._garnir(JOUR * 0.1 / co.envies())
	check("ils en achètent un, au prix du marché", stock.bien == Age6.RAYON_GARDE + 9 and co.rayons == [1] and co.garnis and pres(co._du, valeur, 0.01), "%s %.2f %.2f" % [stock.bien, co._du, valeur])
	c.avancer(1.0)
	check("les pièces arrivent dans votre caisse", stock["or"] >= int(valeur) and stock["or"] <= int(valeur) + 1, str(stock["or"]))
	# La ville plus contente, et plus d'arrivées.
	var b: Dictionary = logis[0]
	co.garnis = true
	var avec: Array = z.humeur(b)
	co.garnis = false
	var sans: Array = z.humeur(b)
	check("garnis, chaque famille est plus contente, et sait dire pourquoi", "les rayons sont garnis" in str(avec) and not "rayons" in str(sans) and avec[0] >= sans[0], "%s, sans : %s" % [avec, sans])
	var mieux := 0                     # l'humeur a trois degrés : il faut une famille juste au bord
	for part in Age3.PARTS:
		for nourri in [0.0, 1.0]:
			z.part = part
			b.nourri = nourri
			co.garnis = true
			var a: int = z.humeur(b)[0]
			co.garnis = false
			mieux += a - int(z.humeur(b)[0])
	z.part = Age3.PART
	check("d'un degré, si elle hésitait", mieux >= 1, str(mieux))
	var ferme: Dictionary = loger([g[4]], "agricole", zone("agricole", 1))[0]   # elle n'a pas besoin de métier : même humeur dans les deux cas
	var arrivees := func(garnis: bool) -> float:
		var n := 0.0
		for _k in 20:
			ferme.merge({"membres": 1.0, "nourri": 1.0, "jeune": 0.0}, true)
			co.garnis = garnis
			z._t = Zones.PAUSE
			z.avancer(0.0)
			n += ferme.membres - 1.0
		return n
	z.part = Age3.PARTS[0]
	c.gens.stock.bien = 0
	var n_avec: float = arrivees.call(true)
	var n_sans: float = arrivees.call(false)
	check("et un quart de personnes en plus arrivent", z.humeur(ferme)[0] == 2 and n_sans > 0.0 and pres(n_avec / n_sans, 1.25, 0.02), "%.3f contre %.3f, %s" % [n_avec, n_sans, z.humeur(ferme)])
	z.part = 20
	co._envie = 0.99
	for o in Age4.BIENS:
		stock[o] = 0
	co._garnir(JOUR * 0.1)
	check("rayons vides, on repart les mains vides", not co.garnis and co.rayons == [1])
	co.rayons = [5]
	co._midi = JOUR - 1.0
	co.avancer(1.5)
	check("un nouveau jour : hier est gardé", co.rayons == [5, 0], str(co.rayons))
	v.retirer(ha)
	stock.bien = 500
	co.garnis = true
	co._garnir(1.0)
	check("sans Grand magasin, pas de rayons", not co.garnis and stock.bien == 500)
	poser("marche", c.monde.site, 20.0)
	v.age = 5
	stock.bien = 500
	co._envie = 5.0
	co._garnir(1.0)
	check("ni à l'Âge V", not co.garnis and stock.bien == 500)
	v.age = 6
	c._parti = true


# --- La part, en pièces ------------------------------------------------------------------------------------------------------

func _argent() -> void:
	manufacture()
	var b: Dictionary = faubourg(1, 0)[0][0]
	c.gens.arreter(g)
	var stock: Dictionary = c.gens.stock
	var maitre = c.gens.personne(b.habitant)
	var prix := Age4.valeur("bien") / Age4.LOT_BIENS
	var cout := 10.0 * Age3.VALEUR / Age3.LOT
	check("à l'Âge VI, la part n'est plus en nature", not z.en_nature())
	z.part = 20
	stock.merge({"bois": 5000, "pierre": 5000, "or": 0, "bien": 0}, true)
	ind._biens = 0.0
	ind._pieces = 0.0
	maitre.gagne = 0.0
	for _k in 100:
		ind.fabriquer(b)
	check("les biens de votre part sont vendus et payés", stock.bien == 0 and absf(stock["or"] - (cout * 100.0 + prix * 20.0)) <= 1.0, "%s, attendu %.0f" % [stock["or"], cout * 100.0 + prix * 20.0])
	check("le maître n'y perd rien", pres(maitre.gagne, 100.0 * (prix * 0.8 - cout), 0.5), "%.1f" % maitre.gagne)
	# Les récoltes.
	var ferme: Dictionary = loger([g[4]], "agricole", zone("agricole", 2))[0]
	var paysan = c.gens.personne(ferme.habitant)
	stock.merge({"or": 0, "nourriture": 1000}, true)
	z.vivres = 0.0
	z._prix = 0.0
	z._du = 0.0
	paysan.gagne = 0.0
	var garde: int = z._partager(100.0, ferme, paysan)
	check("rien n'entre dans la réserve", garde == 0 and stock.nourriture == 1000, "%d, %d" % [garde, stock.nourriture])
	check("votre part arrive en pièces, au prix du marché", stock["or"] == int(20.0 * Age3.VALEUR / Age3.LOT) and stock["or"] == 4, str(stock["or"]))
	print("vivres ", z.vivres)
	v.age = 5
	stock.merge({"or": 0, "nourriture": 1000}, true)
	garde = z._partager(100.0, ferme, paysan)
	check("à l'Âge V, elle allait dans la réserve", z.en_nature() and garde == 20 and stock.nourriture == 1020 and stock["or"] == 0, "%d, %d" % [garde, stock.nourriture])
	v.age = 6
	# La Grande moisson dit ce qu'elle rapporte.
	var champ: Dictionary = v.actifs("parcelles").filter(func(x): return int(x.get("chez", 0)) == ferme.n)[0]
	champ.merge({"phase": "mure", "grain": 300.0}, true)
	z.attente.moisson = 0.0
	stock["or"] = 0
	dits = []
	check("la Grande moisson paie en pièces", z.lancer("moisson") and dit("pouvoir")[0]["or"] == stock["or"] and stock["or"] >= 10 and stock.nourriture == 1020, str(dit("pouvoir")))
	c._parti = true


# --- L'écran ------------------------------------------------------------------------------------------------------------------

func _fiches() -> void:
	var ord = c.hud.ordres
	var mots := func() -> Array: return ord.cases.map(func(x): return x.bouton.text.get_slice("\n \n", 0).strip_edges().replace("\n", " "))
	var ce := centre()
	apprendre(["6B2", "4A1", "4A2"])
	c.avancer(1.0)
	peuple(12)
	c.gens.arreter(g)
	await touche(KEY_V)
	await images(6)
	check("l'outil Zones propose la cinquième", mots.call() == ["Zone agricole", "Zone résidentielle", "Zone commerciale", "Zone industrielle", "Zone de bureaux", "Effacer une zone", "Coup de main"], str(mots.call()))
	await appuyer(ord.cases[4].bouton)
	await images(3)
	check("un clic la prend", c.commandes.pose == "zone_bureaux", c.commandes.pose)
	check("son aide dit le prix d'un bureau", Ordres.prix_texte(v.prix_bat("bureau")) in ord.cases[4].bouton.tooltip_text, ord.cases[4].bouton.tooltip_text)
	var q := rue("bureaux", 4)
	riche(9000)
	await voir(q, 70.0)
	var a := ecran(q - Vector2.ONE * 18.0)
	var d := ecran(q + Vector2.ONE * 18.0)
	await bouger(a)
	bouton(a, MOUSE_BUTTON_LEFT, true)
	for i in 4:
		await bouger(a.lerp(d, (i + 1) / 4.0), MOUSE_BUTTON_MASK_LEFT)
	await images(3)
	bouton(d, MOUSE_BUTTON_LEFT, false)
	await images(4)
	check("glisser la trace, et elle est dessinée", z.mailles.values().has("bureaux") and c.dessin.zones._cadres.bureaux.visible, str(z.mailles.size()))
	await clic(ecran(q), MOUSE_BUTTON_RIGHT)
	peindre("bureaux", q, 60.0)
	batir_zone("bureaux", 1)
	z._pousse = -1.0e9
	var b: Dictionary = z.vides("bureaux")[0]
	c.commandes.choisir([])
	c.commandes.objet = {"genre": "batiment", "n": b.n}
	await images(4)
	check("vide, sa fiche dit qu'il ne sert à rien", c.hud._titre.text == "Bureaux" and "Bureau vide : il ne sert à rien" in textes(c.hud._milieu), textes(c.hud._milieu))
	z.installer([g[0]], "bureaux", b.pos)
	attendre(func(): return g[0].habitant > 0, 200.0)
	b = z.maison(g[0])
	b.membres = 5.0
	attendre(func():
		b.nourri = 1.0
		b.jeune = 0.0
		return au_travail(b) == 1, 200.0)
	c.commandes.objet = {"genre": "batiment", "n": b.n}
	await images(4)
	var fiche := textes(c.hud._milieu)
	check("tenu : qui le dirige, combien y travaillent, ce qu'il rapporte", g[0].nom in fiche and "1 sur 5 au travail" in fiche and "Services : 64 pièces par jour" in fiche, fiche)
	bu.rendus = [30, 10]
	c.commandes.objet = {"genre": "zone", "type": "bureaux", "n": 0, "pos": b.pos}
	await images(4)
	fiche = textes(c.hud._milieu)
	check("la zone : les services d'aujourd'hui et d'hier, votre part", c.hud._titre.text == "Zone de bureaux" and "1 bureau tenu" in fiche and "Aujourd'hui : 10 services, 16 pièces pour vous ; hier : 30 services" in fiche and "Avec l'électricité, ils en rendraient moitié plus" in fiche, fiche)
	# Le Centre de transmissions.
	c.commandes.objet = {"genre": "batiment", "n": ce.n}
	await images(6)
	fiche = textes(c.hud._milieu)
	check("le Centre de transmissions est le monument de la zone", "Monument de la zone de bureaux" in fiche and "Aujourd'hui : 10 services" in fiche, fiche)
	var gp: Button = ord.cases.filter(func(x): return x.code == "projet")[0].bouton
	check("il propose le Grand projet", "Grand" in gp.text and "La prochaine recherche prend 2 fois moins de temps" in gp.tooltip_text, gp.tooltip_text)
	await appuyer(gp)
	await images(4)
	check("un clic le lance, on le dit", bu.projet and "Grand projet lancé" in message() and "Grand projet prêt : lancez une recherche" in textes(c.hud._milieu), message())
	var um := poser("hopital", c.monde.site, 20.0)
	riche(9000)
	c.commandes.objet = {"genre": "batiment", "n": um.n}
	await images(4)
	var ca: Button = case_de("6C1")
	check("la recherche annonce son temps deux fois plus court", Ordres.duree_texte(v.duree("6C1") * 0.5) in ca.tooltip_text, ca.tooltip_text)
	await appuyer(ca)
	await images(4)
	check("en cours, sa fiche dit pourquoi", "par le Grand projet" in textes(c.hud._contenu), textes(c.hud._contenu))
	# Le Grand magasin, la part, l'aide, Gestion.
	var ha := poser("marche", c.monde.site, 18.0)
	c.avancer(1.0)
	c.commandes.objet = {"genre": "batiment", "n": ha.n}
	for o in Age4.BIENS:
		c.gens.stock[o] = 0
	co.garnis = false
	c.avancer(0.1)
	await images(4)
	check("rayons vides : on dit ce qu'ils vendent", "Rayons : vides. Ils vendent ce que vous gardez au-delà de 50" in textes(c.hud._milieu), textes(c.hud._milieu))
	c.gens.stock.bien = 300
	co.rayons = [7, 2]
	await images(4)
	check("garnis : ce qui s'y vend", "Rayons : 2 objets vendus aujourd'hui, 7 hier ; plus de familles arrivent" in textes(c.hud._milieu), textes(c.hud._milieu))
	check("la part se dit en pièces", "Votre part, payée en pièces : récoltes, ventes, biens et services" in textes(c.hud._contenu), textes(c.hud._contenu))
	c.commandes.objet = {}
	c.hud.aide.ouvrir()
	await images(3)
	check("l'aide a sa partie sur les bureaux", "Zones, puis Zone de bureaux" in textes(c.hud.aide) and "puis Grand projet" in textes(c.hud.aide))
	await touche(KEY_ESCAPE)
	c.gestion.ouvrir("zones")
	await images(20)
	var volet := textes(c.gestion)
	check("Gestion : la zone, ses services, et de quoi la tracer", "Zone de bureaux : " in volet and "10 services" in volet and "Tracer : zone de bureaux" in str(c.gestion.detail()), volet.left(900))
	check("sa légende a les cinq zones", c.gestion.legende()[1].map(func(x): return x[0]).slice(0, 5) == ["Agricole", "Résidentielle", "Commerciale", "Industrielle", "Bureaux"], str(c.gestion.legende()))
	c.gestion.fermer()
	await images(3)
	for f in [Vector2i(1024, 576), Vector2i(1920, 1080)]:
		root.size = f
		c.commandes.objet = {"genre": "batiment", "n": ce.n}
		await images(6)
		check("à %d × %d, la fiche du Centre de transmissions et ses cases restent dans l'écran" % [f.x, f.y], root.get_visible_rect().encloses(c.hud._milieu.get_global_rect().grow(-2.0)) and ord.cases.all(func(e): return root.get_visible_rect().encloses(e.bouton.get_global_rect().grow(-2.0))))
		await touche(KEY_V)
		await images(6)
		check("les sept cases de l'outil Zones aussi", ord.cases.size() == 7 and ord.cases.all(func(e): return root.get_visible_rect().encloses(e.bouton.get_global_rect().grow(-2.0))), str(ord.cases.size()))
		await touche(KEY_ESCAPE)
	c._parti = true


# --- La sauvegarde --------------------------------------------------------------------------------------------------------------------

func _etat_bureaux() -> Dictionary:
	return {"bureaux": [bu.projet, bu.rendus, snappedf(bu._pieces, 0.01)], "rayons": [co.garnis, co.rayons, snappedf(co._envie, 0.01)], "ouverte": z.ouvertes.has("bureaux"), "mailles": z.mailles.values().count("bureaux"),
		"qui": v.batiments.values().filter(func(b): return b.type == "bureau").map(func(b): return [b.n, b.habitant, int(b.membres), b.pos]), "metiers": g.map(func(p): return [p.n, z.metier(p), p.poste] if p.habitant > 0 else []),
		"file": v.batiments.values().map(func(b): return b.file.map(func(e): return [e.quoi, e.get("vite", false)])), "attente": roundi(z.attente.projet), "reserve": c.gens.stock}


func _retour() -> void:
	centre()
	apprendre(["6B2", "4A1", "4A2"])
	poser("marche", c.monde.site, 18.0)
	var um := poser("hopital", c.monde.site, 20.0)
	var l := quartier_(2, 5)
	attendre(func():
		for b in l[0] + l[1]:
			b.nourri = 1.0
			b.jeune = 0.0
		return au_travail(l[0][0]) >= 3, 200.0)
	riche(9000)
	z.lancer("projet")
	v.lancer(um, "6C1")
	z.attente.projet = 0.0
	z.lancer("projet")
	ouvrer(20.0, l[0] + l[1])
	co.garnis = true
	co.rayons = [3, 1]
	var avant := _etat_bureaux()
	check("de quoi garder : deux bureaux, leurs employés, un projet prêt et un autre en cours", avant.qui.size() == 2 and bu.projet and um.file[0].vite and rendus() > 0 and avant.metiers.filter(func(x): return not x.is_empty() and "Employé" in x[1]).size() >= 2, str(avant).left(500))
	c.enregistrer()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Fichier.chemin))
	check("version du jour", int(d.version) == Fichier.VERSION and Fichier.VERSION == 24, str(d.version))
	await ouvrir({"action": "reprendre"})
	_noter()
	_tenir()
	_revoir()
	calmer()
	var apres := _etat_bureaux()
	var faux := avant.keys().filter(func(x): return str(avant[x]) != str(apres[x]))
	check("tout revient", faux.is_empty(), str(faux.map(func(x): return [x, avant[x], apres[x]])).left(900))
	var n: int = rendus()
	attendre(func(): return rendus() > n, 60.0)
	check("les bureaux reprennent leur ouvrage", rendus() > n, str(bu.rendus))
	# Une partie de la version 23 : l'Âge VI sans ses bureaux.
	c.enregistrer()
	d = JSON.parse_string(FileAccess.get_file_as_string(Fichier.chemin))
	d.version = 23
	d.village.erase("bureaux")
	d.village.erase("equipes")
	for x in ["garnis", "rayons", "envie"]:
		d.village.commerce.erase(x)
	d.village.zones.attente.erase("projet")
	d.village.zones.zones.erase("bureaux")
	d.village.zones.ouvertes.erase("bureaux")
	d.village.vapeur.erase("tenu")
	d.village.batiments = d.village.batiments.filter(func(x): return x.type != "bureau")
	for x in d.gens:
		for champ in ["equipe", "depart", "garde", "ronde", "bord"]:
			x.erase(champ)
		x.merge({"habitant": 0, "poste": 0, "ordre": {}, "etat": "repos"}, true)
	var f := FileAccess.open(Fichier.chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	await ouvrir({"action": "reprendre"})
	_noter()
	_tenir()
	_revoir()
	check("une partie de la version 23 se rouvre, sans bureaux ni urgence", v.age == 6 and not bu.projet and bu.rendus == [0] and v.equipes.incidents.is_empty() and v.equipes.bilans.size() == 3 and not co.garnis and va.sans_rupture() == 0, str(bu.ecrire()))
	c.avancer(2.0)
	check("la zone s'y ouvre tout de suite : le Centre et le Télégraphe y étaient", z.attend("bureaux") == "" and z.ouvertes.has("bureaux"), z.attend("bureaux"))
	c._parti = true
