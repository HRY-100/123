extends "res://outils/tests/test_age4.gd"
## La ville de l'Âge IV après le passage : ses évolutions, 5 bâtiments neufs (l'armée : test_armee4.gd), la Grande Halle et le moulin, les biens
## d'artisans, les livres, les navires marchands, les maisons à étages. En huit parties, à lancer en même temps :
## godot --headless --path . -s res://outils/tests/test_ville4.gd --
## donnees|effets|etages|ateliers|halle|navires|menus|sauver
## Sans nom : toutes, l'une après l'autre. Écrit dans user://essai_ville4_*.json.


func _tout() -> void:
	var a := OS.get_cmdline_user_args()
	var parties: Array = Array(a) if not a.is_empty() else ["donnees", "effets", "etages", "ateliers", "halle", "navires", "menus", "sauver"]
	Fichier.chemin = "user://essai_ville4_%s.json" % parties[0]
	Preferences.chemin = "user://essai_ville4_%s.cfg" % parties[0]
	OS.add_logger(journal)
	for p in parties:
		print("--- ", p)
		if p != "donnees":
			await _nouveau()
			await _passe()
			await _cite()
			z = v.zones
			apprendre(["3A1", "3A4", "3D4"])
			if p != "etages":
				await _ville()
			_tenir()
		await call("_" + p)
	check("aucune erreur de script", journal.erreurs.is_empty(), str(journal.erreurs).left(300))
	OS.remove_logger(journal)
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


# --- Outils ------------------------------------------------------------------------------------------------

func _ville() -> void:
	v._passer()
	await laisser_passer()
	c.hud.nouvel_age.fermer()
	c.pause = true
	riche()
	await images(3)


## Un chantier naval en service, à l'endroit le plus proche du centre où l'eau est assez profonde.
func naval() -> Dictionary:
	var ici := Vector2.INF
	for r in range(20, 220, 6):
		for i in 48:
			var q: Vector2 = v.caler(c.monde.site + Vector2.from_angle(TAU * i / 48.0) * r)
			if ici == Vector2.INF and v.refus("chantier_naval", q) == "":
				ici = q
	check("une rive pour le chantier naval", ici != Vector2.INF)
	riche(5000)
	var b: Dictionary = v.fonder("chantier_naval", ici)
	v.routes.desservir(b)
	v.batir(b, 1, 10000.0)
	return b


# --- Le document -------------------------------------------------------------------------------------------

func _donnees() -> void:
	var quatre := FileAccess.get_file_as_string(ARBRE).get_slice("## Âge IV :", 1).get_slice("\n## ", 0)
	var evos := {}
	var bats := {}
	for l in quatre.split("\n"):
		var e := Array(l.trim_prefix("|").trim_suffix("|").split("|")).map(func(x): return x.strip_edges().replace(" ★", "").replace(" ◆", ""))
		if l.begins_with("| ") and e.size() == 7 and e[0].length() == 2:
			evos[e[0]] = e
		elif l.begins_with("| ") and e.size() == 4 and e[0] != "Bâtiment":
			bats[e[0]] = e
	check("12 évolutions et 12 bâtiments dans le document", evos.size() == 12 and bats.size() == 12, "%d, %d" % [evos.size(), bats.size()])
	check("toutes y sont, et pas une de plus", evos.keys().all(func(x): return Age4.EVOS.has("4" + x)) and Age4.EVOS.size() == 12)
	var nom_ := func(type: String) -> String: return Age4.FORMES.get(type, {}).get("nom", Age4.BATS.get(type, {}).get("nom", Age3.FORMES.get(type, {}).get("nom", Age2.BATIMENTS[type].nom)))
	var faux := []
	for code in Age4.EVOS:
		var e: Array = Age4.EVOS[code]
		var d: Array = evos.get(code.substr(1), ["", "", "", "", "", "", ""])
		var demande := ", ".join(e[2].map(func(x): return x.substr(1) if x.begins_with("4") else Age2.EVOLUTIONS[x][0] + " (Âge II)"))
		if d[1] != e[0] or d[2] != nom_.call(e[1]) or d[3] != ("rien" if demande == "" else demande) or d[4] != e[3] or d[5] != e[4]:
			faux.append([code, d, e])
	check("chaque évolution : nom, lieu, demande, taille, effet", faux.is_empty(), str(faux))
	faux = []
	for type in Age4.FORMES.keys() + Age4.BATS.keys():
		var b: Dictionary = Age4.FORMES.get(type, Age4.BATS.get(type, {}))
		var d: Array = bats.get(b.nom, ["", "", "", ""])
		var demande: String = b.get("demande2", "").trim_prefix("4") if Age4.FORMES.has(type) else " + ".join(b.demande.map(func(x): return "Marché" if x == "marche" else x.substr(1)))
		if d[2] != ("rien" if demande == "" else demande) or d[3] != b.sert or (d[1] == "neuf") != Age4.BATS.has(type):
			faux.append([type, d, demande])
	check("chaque bâtiment : nom, demande, usage, neuf ou non", faux.is_empty(), str(faux))
	check("aucun bâtiment ne manque", bats.keys().filter(func(n): return not (Age4.FORMES.values() + Age4.BATS.values()).any(func(b): return b.nom == n) and not n in ["Marché", "Forge"]).is_empty())
	check("une unité : 150 bois et 100 pièces", quatre.contains("**Unité de coût :** 150 bois + 100 pièces.") and Age4.prix_evo("4D1") == {"bois": 150, "or": 100} and Age4.prix_evo("4A1") == {"bois": 300, "or": 200}, str(Age4.prix_evo("4A1")))
	check("les évolutions d'avant gardent leur prix", Age2.prix_evo("A1") == Age.prix_evo("A1") and Age3.prix_evo("3A4") == {"nourriture": 150, "pierre": 100})
	check("un prix et un temps pour chaque bâtiment", Age4.BATS.values().all(func(b): return b.bois > 0 and b.pierre > 0 and b.temps > 0.0 and b.demi >= b.barre))
	var menu: Array = Age4.MENU.reduce(func(l, p): return l + p[1], [])
	check("« Bâtir » : une page de plus, chaque bâtiment une fois, neuf au plus par page", Age4.MENU.size() == 4 and menu.all(func(x): return menu.count(x) == 1) and Age4.MENU.all(func(p): return p[1].size() <= 9) and Age4.BATS.keys().all(func(x): return menu.has(x) or x == "halle"), str(menu))
	check("l'Âge III ne connaît rien de l'Âge IV", Age3.EVOS_III.keys().all(func(x): return not x.begins_with("4")) and Age3.EVOS_III.size() == 49 and not Age3.BATS_III.has("domaine"), str(Age3.EVOS_III.size()))
	var modeles: Array = Age4.BATS.values().map(func(f): return f.modele) + Age4.BATS.values().map(func(f): return f.modele + "_OS") + Age4.ETAGES.values().map(func(f): return f.modele) + Age4.ETAGES.values().map(func(f): return f.modele + "_OS") + [Dessin.NAVIRE, Dessin.VOILURE, Dessin.AILES]
	check("chaque modèle existe, avec son chantier", modeles.all(func(m): return ResourceLoader.exists(Dessin._chemin(m))), str(modeles.filter(func(m): return not ResourceLoader.exists(Dessin._chemin(m)))))
	var icones: Dictionary = load("res://bench/ui_fx.gd").ICON_PATHS
	check("chaque icône existe", (Age4.BATS.values().map(func(b): return b.icone) + Age4.EVOS.values().map(func(e): return e[5]) + ["bien", "livre"]).all(func(x): return icones.has(x)))
	check("un livre et un bien valent 5 et 3 fois leurs matières", Age4.valeur("bien") == 60.0 and Age4.valeur("livre") == 100.0, "%s %s" % [Age4.valeur("bien"), Age4.valeur("livre")])


# --- Les évolutions ------------------------------------------------------------------------------------------

func _effets() -> void:
	var site: Vector2 = c.monde.site
	var prix_avant: Dictionary = v.prix_de("4A1").duplicate()
	check("une recherche se paie en bois et en pièces", prix_avant == {"bois": 300, "or": 200}, str(prix_avant))
	check("sans l'Artisanat urbain, pas d'atelier", v.verrou("echoppe") == "Demande : Artisanat urbain", v.verrou("echoppe"))
	check("le chantier naval et l'université demandent les Techniques de construction", v.verrou("chantier_naval") == "Demande : Techniques de construction" and v.verrou("universite") == v.verrou("chantier_naval"), v.verrou("universite"))
	check("le domaine ne demande rien", v.verrou("domaine") == "", v.verrou("domaine"))
	riche(1000)
	check("la recherche se lance au bâtiment administratif", v.lancer(t, "4A1") and c.gens.stock.bois == 700 and c.gens.stock["or"] == 800, str(c.gens.stock))
	c.avancer(v.duree("4A1") + 1.0)
	check("et ouvre l'atelier", v.sait("4A1") and v.verrou("echoppe") == "", v.verrou("echoppe"))
	# Domaine : charrue, moulins, collier.
	var do_ := poser("domaine", site, 26.0)
	check("les trois recherches des champs se font au domaine", ["4B1", "4B2", "4D1"].all(func(x): return v.empeche(do_, x) == "") and v.empeche(do_, "4B1") == "", str(["4B1", "4B2", "4D1"].map(func(x): return v.empeche(do_, x))))
	var riche_ := {"n": 9001, "type": "parcelles", "fertile": true, "pos": site + Vector2(500, 500)}
	var pauvre := riche_.merged({"fertile": false}, true)
	var r0: float = v.recolte(riche_)
	var p0: float = v.recolte(pauvre)
	apprendre(["4B1"])
	check("charrue lourde : + 25 % sur les bonnes terres, et les terres pauvres les valent", pres(v.recolte(riche_), r0 * 1.25) and pres(v.recolte(pauvre), r0 * 1.25) and p0 < r0, "%.1f %.1f → %.1f %.1f" % [r0, p0, v.recolte(riche_), v.recolte(pauvre)])
	var gr := poser("grenier", site, 20.0)
	c.avancer(0.5)
	check("avant les Moulins, un grenier est un grenier", v.infos(gr).nom == "Grenier" and v.moudre(100.0) == 100.0)
	var plafond: int = v.plafond()
	var ou: Vector2 = gr.pos
	apprendre(["4B2"])
	c.avancer(0.5)
	await images(3)
	check("le grenier devient moulin, au même endroit, et garde sa réserve", v.infos(gr).nom == "Moulin" and v.plafond() == plafond and gr.pos == ou, v.infos(gr).nom)
	check("on le voit, avec ses ailes", c.dessin._batis[gr.n].has("ailes") and c.dessin._batis[gr.n].noeud.find_children("*", "MeshInstance3D", true, false).any(func(x): return "AGE04_MOULIN" in x.mesh.resource_path))
	check("quatre paysans nourrissent autant que cinq", v.moudre(100.0) == 125.0)
	var p = g[0]
	p.porte = "grain"
	p.charge = 40
	riche(0)
	p.pos = c.monde.point_libre(gr.pos + Vector2(0, 7))
	c.gens.deposer([p])
	attendre(func(): return p.charge == 0, 60.0)
	check("40 grains rapportés en donnent 50", c.gens.stock.nourriture == 50, str(c.gens.stock.nourriture))
	gr.route = false
	c.avancer(0.5)
	check("un moulin sans route ne moud pas", v.moudre(100.0) == 100.0)
	gr.route = true
	c.avancer(0.5)
	check("collier d'épaule : un chariot porte deux fois plus", v.charges() == 5)
	apprendre(["4D1"])
	check("dix charges à la fois", v.charges() == 10)
	# Métallurgie, imprimerie.
	var pi: float = v.cadence("pierre")
	var ar: float = v.cadence("arbre")
	apprendre(["4A3"])
	check("métallurgie : la pierre et le fer rentrent moitié plus vite, pas le bois", pres(v.cadence("pierre"), pi * 1.5) and v.cadence("arbre") == ar)
	apprendre(["4A4"])
	var un := poser("universite", site, 30.0)
	var temps: float = v.duree("4C1")
	riche(1000)
	check("l'imprimerie se cherche à l'université", v.empeche(un, "4B3") == "" and v.lancer(un, "4B3"), v.empeche(un, "4B3"))
	c.avancer(v.duree("4B3") + 1.0)
	check("les recherches durent un quart de moins", v.sait("4B3") and pres(v.duree("4C1"), temps * 0.75, 0.1), "%.0f %.0f" % [temps, v.duree("4C1")])
	check("et l'atelier d'imprimerie s'ouvre", v.verrou("imprimerie") == "", v.verrou("imprimerie"))
	# Le paysan de la zone porte aussi son grain au domaine.
	poser("marche", site, 18.0)
	c.avancer(1.0)
	check("le domaine reçoit les récoltes de la zone", z._relais.any(func(b): return b.type == "domaine"), str(z._relais.map(func(b): return b.type)))
	c._parti = true


# --- Maisons à étages ----------------------------------------------------------------------------------------

func _etages() -> void:
	poser("grenier", c.monde.site, 20.0)
	poser("marche", c.monde.site, 20.0)
	peuple(14)
	var logis: Array = loger(g.slice(0, 3), "residentielle", zone("residentielle", 3))
	var fermes: Array = loger(g.slice(3, 5), "agricole", zone("agricole", 2))
	var ma := poser("maison", c.monde.site, 16.0)
	await _ville()
	garnir()
	var place0: int = z.famille_max(logis[0])
	var ferme0: int = z.famille_max(fermes[0])
	var loge0: int = v.infos(ma).loge
	attendre(func(): return not v.rues.en_cours(), JOUR * 5.0, 1.0)
	check("les rues sont refaites", logis.all(func(b): return b.get("refait", false)) and fermes.all(func(b): return b.get("refait", false)))
	check("refaire une maison n'y met pas plus de monde", z.famille_max(logis[0]) == place0, "%d %d" % [z.famille_max(logis[0]), place0])
	await images(3)
	check("elles n'ont pas d'étage", not "ETAGE" in modele(logis[0]).resource_path, modele(logis[0]).resource_path)
	apprendre(["4A4"])
	await images(4)
	check("Techniques de construction : deux fois plus d'habitants sur la même place", z.famille_max(logis[0]) == place0 * 2, "%d %d" % [z.famille_max(logis[0]), place0])
	check("les maisons déjà refaites prennent un étage", logis.all(func(b): return "LOGIS_ETAGE" in modele(b).resource_path), modele(logis[0]).resource_path)
	check("pas les fermes", z.famille_max(fermes[0]) == ferme0 and not "ETAGE" in modele(fermes[0]).resource_path)
	var libre := v.logements() as int
	var neuve := poser("maison", c.monde.site, 16.0)
	await images(4)
	check("une maison neuve a son étage et loge deux fois plus", v.infos(neuve).loge == loge0 * 2 and v.logements() == libre + loge0 * 2 and "MAISON_ETAGE" in modele(neuve).resource_path, "%d %d %s" % [v.infos(neuve).loge, loge0, modele(neuve).resource_path])
	check("on le voit avant de la poser", v.neuf("maison").loge == loge0 * 2 and "MAISON_ETAGE" in str(v.neuf("maison").modele), str(v.neuf("maison").modele))
	check("une maison d'avant, hors des zones, reste comme elle est", v.infos(ma).loge == (loge0 * 2 if ma.get("refait", false) else loge0))
	garnir()
	var habitants: int = v.habitants()
	c.avancer(JOUR * 2.0)
	check("les familles grandissent au-delà de l'ancienne limite", logis.any(func(b): return b.membres > place0) or v.habitants() > habitants, "%s %d" % [logis.map(func(b): return snappedf(b.membres, 0.1)), place0])
	c._parti = true


# --- Biens d'artisans et livres ----------------------------------------------------------------------------

func _ateliers() -> void:
	var site: Vector2 = c.monde.site
	apprendre(["4A1", "4A3", "4A4", "4B3"])
	var ec := poser("echoppe", site, 18.0)
	riche(0)
	c.gens.stock.bois = 12
	c.gens.stock.pierre = 100
	c.commandes.choisir([g[0], g[1], g[2]])
	await voir(ec.pos, 40.0)
	await bouger(ecran(ec.pos))
	check("la souris sur l'atelier : « Fabriquer des biens »", c.commandes.intention() == "Fabriquer des biens", c.commandes.intention())
	await clic(ecran(ec.pos), MOUSE_BUTTON_RIGHT)
	c.avancer(20.0)
	check("deux personnes au plus y travaillent", c.gens.occupes(ec.n, "fabriquer") == 2, str(c.gens.occupes(ec.n, "fabriquer")))
	attendre(func(): return c.gens.stock.bien >= 2, 90.0, 0.1)
	c.avancer(40.0)
	check("un bien coûte 5 bois et 5 pierre ; sans bois, elles attendent", c.gens.stock.bien == 2 and c.gens.stock.bois == 2 and c.gens.stock.pierre == 90 and v.manque_atelier(ec) == "du bois", "%s %s" % [c.gens.stock, v.manque_atelier(ec)])
	check("la fiche le dit", "Attend du bois" in c.hud._etat_batiment(ec) and "par bien" in c.hud._etat_batiment(ec), c.hud._etat_batiment(ec))
	c.gens.stock.bois = 100
	c.gens.stock.pierre = 0
	c.avancer(20.0)
	check("sans pierre, elles attendent aussi", v.manque_atelier(ec) == "de la pierre", v.manque_atelier(ec))
	c.gens.arreter(g)
	var im := poser("imprimerie", site, 18.0)
	riche(0)
	c.gens.stock.bois = 50
	c.gens.employer([g[3]], im)
	attendre(func(): return c.gens.stock.livre >= 2, 120.0, 0.1)
	check("un livre coûte 10 bois", c.gens.stock.livre == 2 and c.gens.stock.bois == 30, str(c.gens.stock))
	c.gens.arreter(g)
	# Vendre au marché.
	var m := poser("marche", site, 20.0)
	riche(1000)
	c.gens.stock["or"] = 0
	var ci = v.cite
	check("dix biens valent trois fois leurs matières", ci.prix_vente("bien") == 43 and ci.prix_vente("bois") == 14 and ci.lot("bien") == 10 and ci.lot("bois") == 100, "%d %d" % [ci.prix_vente("bien"), ci.prix_vente("bois")])
	check("dix livres, cinq fois", ci.prix_vente("livre") == 72, str(ci.prix_vente("livre")))
	check("vendre : dix partent, les pièces arrivent, le prix baisse", ci.echanger(m, "bien", false) and c.gens.stock.bien == 990 and c.gens.stock["or"] == 43 and pres(ci.cours.bien, 0.9) and ci.cours.livre == 1.0, str(c.gens.stock))
	c.gens.stock.livre = 9
	check("il en faut dix", ci.refuse(m, "livre", false) == "Il manque 1 livre.", ci.refuse(m, "livre", false))
	c.avancer(JOUR * 5.2)
	check("le prix revient en cinq jours", ci.cours.bien == 1.0, str(ci.cours.bien))
	# Au marché, à l'écran.
	riche(1000)
	c.commandes.choisir([])
	c.commandes.objet = {"genre": "batiment", "n": m.n}
	await images(4)
	check("le marché les vend, et n'en achète pas", c.hud.ordres._toutes.filter(func(e): return e.code == "lot>bien").size() == 1 and c.hud.ordres._toutes.filter(func(e): return e.code == "lot>livre").size() == 1 and c.hud.ordres._toutes.filter(func(e): return e.code == "lot>bois").size() == 2, str(c.hud.ordres._toutes.map(func(e): return e.code)))
	c._parti = true


# --- La Grande Halle -----------------------------------------------------------------------------------------

func _halle() -> void:
	var site: Vector2 = c.monde.site
	var ci = v.cite
	apprendre(["3B3"])
	var m1 := poser("marche", site, 16.0)
	var m2 := poser("marche", site, 26.0)
	riche(1000)
	check("elle ne se bâtit pas", not "halle" in v.types())
	check("les Réseaux marchands se cherchent au marché", v.lancer(m2, "4A2"), v.empeche(m2, "4A2"))
	c.avancer(v.duree("4A2") + 1.0)
	check("le marché où on les a cherchés devient la Grande Halle, l'autre reste un marché", v.infos(m2).nom == "Grande Halle" and v.infos(m1).nom == "Marché" and v.finis("halle") == [m2] and v.finis("marche").size() == 2)
	check("on le dit", dit("halle").size() == 1)
	await images(4)
	check("et on le voit", "AGE04_GRANDE_HALLE" in modele(m2).resource_path, modele(m2).resource_path)
	check("elle fait tout ce que fait un marché", v.empeche(m2, "caravane>korra") == "" and ci.places() == 6 and ci.refuse(m2, "bois", false) == "", v.empeche(m2, "caravane>korra"))
	# Le gain de chaque vente.
	riche(1000)
	check("chaque vente rapporte moitié plus", ci.prix_vente("bois") == 21 and ci.prix_achat("bois") == 27, "%d %d" % [ci.prix_vente("bois"), ci.prix_achat("bois")])
	check("les caravanes aussi", Age3.VOISINES.keys().map(func(x): return ci.gain(x)) == [60, 135, 285], str(Age3.VOISINES.keys().map(func(x): return ci.gain(x))))
	var pire := -INF
	for allie in ["", "korra"]:
		ci.allie = allie
		for res in Cite.RESSOURCES:
			for depart in [0.3, 0.33, 0.5, 0.9, 1.0, 1.4, 2.8, 3.0]:
				for ordre in [[true, false], [true, true, false, false], [true, false, true, false]]:
					ci.cours[res] = depart
					ci.achetes = {}
					riche(1000)
					for x in ordre:
						ci.echanger(m1, res, x)
					if s_de(res) == 1000:
						pire = maxf(pire, s_de("or") - 1000)
	ci.allie = ""
	check("mais acheter pour revendre ne fait toujours rien gagner", pire <= 0.0 and pire > -INF, str(pire))
	# Un autre marché démoli n'y change rien.
	v.retirer(poser("marche", site, 36.0))
	check("un marché de moins, la Grande Halle reste la seule", v.finis("halle") == [m2] and v.infos(m1).nom == "Marché", str(v.finis("halle").size()))
	# Démolie, une autre prend sa suite.
	v.retirer(m2)
	await images(3)
	check("démolie, l'autre marché prend sa suite", v.infos(m1).nom == "Grande Halle" and v.finis("halle").size() == 1)
	v.retirer(m1)
	var m3 := poser("marche", site, 16.0)
	check("plus aucun marché : le prochain le devient", v.infos(m3).nom == "Grande Halle")
	var m4 := poser("marche", site, 26.0)
	check("il n'y en a qu'une par ville", v.infos(m4).nom == "Marché" and v.finis("halle").size() == 1)
	c._parti = true


func s_de(res: String) -> int:
	return c.gens.stock[res]


# --- Les navires ---------------------------------------------------------------------------------------------

func _navires() -> void:
	var ci = v.cite
	var s: Dictionary = c.gens.stock
	apprendre(["4A4"])
	check("loin de l'eau, pas de chantier naval", v.refus("chantier_naval", endroit("universite", c.monde.site, 26.0)) != "")
	var na := naval()
	var eau: Vector2 = c.monde.vers_l_eau(na.pos, 13.0)
	check("il est au bord de l'eau, et la regarde, d'un quart de tour à l'autre", eau != Vector2.ZERO and Vector2(sin(na.tour), cos(na.tour)).dot(eau) > 0.7 and is_equal_approx(na.tour, snappedf(na.tour, PI * 0.5)), "%s %.2f" % [eau, na.tour])
	check("un navire demande la navigation", v.empeche(na, "navire>korra") == "Demande : Navigation maritime et fluviale", v.empeche(na, "navire>korra"))
	check("elle se cherche au chantier naval", v.empeche(na, "4C1") == "", v.empeche(na, "4C1"))
	apprendre(["4C1"])
	riche(1000)
	check("il se paie 400 bois et 150 pièces", v.lancer(na, "navire>korra") and s.bois == 600 and s["or"] == 850, str(s))
	riche(1000)
	v.lancer(na, "navire>thalis")
	riche(1000)
	check("deux par chantier naval", v.empeche(na, "navire>ombrane") == "2 navires au plus par chantier naval", v.empeche(na, "navire>ombrane"))
	c.avancer(81.0)
	check("le premier attend à quai, sur l'eau", ci.caravanes.size() == 1 and ci.caravanes[0].navire and c.monde.navigable(c.monde.maille(ci.caravanes[0].pos)) and ci.caravanes[0].pos.distance_to(na.pos) < Village.QUAI_R, str(ci.caravanes))
	check("il ne compte pas parmi les caravanes des marchés", ci.places() == 0)
	await images(3)
	check("on le voit, avec sa voile", c.dessin._convois.has(ci.caravanes[0].n) and c.dessin._convois[ci.caravanes[0].n].get("voiles", []).size() == 1)
	var x: Dictionary = ci.caravanes[0]
	var quai: Vector2 = x.pos
	var saut := 0.0
	var terre := 0
	c.avancer(5.0)
	var ici: Vector2 = x.pos
	var t0 := 0.0
	while x.etat == "part" and t0 < 500.0:
		c.avancer(0.5)
		t0 += 0.5
		saut = maxf(saut, x.pos.distance_to(ici))
		terre += int(not c.monde.navigable(c.monde.maille(x.pos)))
		ici = x.pos
	check("il suit la rivière jusqu'au bord de la carte, sans passer par la terre", x.etat == "loin" and terre == 0 and maxf(absf(x.pos.x), absf(x.pos.y)) > c.monde.cote * 0.5 - 30.0, "%s, %d à terre, %s" % [x.etat, terre, x.pos])
	check("sans sauter", saut > 1.0 and saut <= 2.5, "%.1f" % saut)
	s["or"] = 0
	attendre(func(): return dit("caravane_rentree").size() > 0, 800.0)
	check("il rapporte cinq fois ce que rapporte une caravane", s["or"] == 200 and dit("caravane_rentree")[0]["or"] == 200, str(s["or"]))
	check("et repart seul", x.pos.distance_to(quai) < 14.0)
	c.avancer(6.0)
	check("sans autre ordre", x.etat == "part")
	apprendre(["4A2"])
	check("les Réseaux marchands valent aussi pour lui", ci.gain("korra", true) == 300, str(ci.gain("korra", true)))
	# Chantier naval démoli.
	v.retirer(na)
	attendre(func(): return ci.caravanes.is_empty(), 1500.0, 1.0)
	check("sans chantier naval, les navires s'en vont", ci.caravanes.is_empty() and dit("caravane_partie").size() >= 1, str(ci.caravanes.map(func(q): return q.etat)))
	c._parti = true


# --- L'écran ------------------------------------------------------------------------------------------------

func _menus() -> void:
	var site: Vector2 = c.monde.site
	riche(5000)
	c.commandes.choisir([g[0], g[1]])
	await images(3)
	check("« Bâtir » s'ouvre à la page « Ville »", case_de("domaine") != null and Age4.MENU[0][1].all(func(x): return case_de(x) != null))
	await appuyer(case_de("echoppe"))
	check("un bâtiment pas encore ouvert : refusé, on dit pourquoi", c.commandes.pose == "" and "Artisanat urbain" in message(), message())
	await appuyer(case_de("domaine"))
	check("le domaine se pose", c.commandes.pose == "domaine", c.commandes.pose)
	await touche(KEY_ESCAPE)
	apprendre(Age4.EVOS.keys())
	var l := {}
	for type in ["marche", "domaine", "echoppe", "imprimerie", "universite", "grenier"]:
		l[type] = poser(type, site, 18.0)
	l.chantier_naval = naval()
	riche(5000)
	check("chacun a sa fiche", l.values().all(func(b): return c.hud._etat_batiment(b) != ""))
	c.commandes.choisir([])
	for type in l:
		c.commandes.objet = {"genre": "batiment", "n": l[type].n}
		await images(3)
		check("%s : son titre et ce qu'il fait" % type, c.hud._titre.text == v.infos(l[type]).nom, c.hud._titre.text)
	c.commandes.objet = {"genre": "batiment", "n": l.chantier_naval.n}
	await images(3)
	check("trois navires au choix", Age3.VOISINES.keys().all(func(x): return case_de("navire>" + x) != null))
	check("et rien de l'Âge V : ni galion, ni ses recherches", Age5.LOINTAINES.keys().all(func(x): return case_de("galion>" + x) == null) and case_de("5B2") == null and case_de("5D1") == null)
	await appuyer(case_de("navire>korra"))
	check("un clic le commande", l.chantier_naval.file.size() == 1)
	c.commandes.objet = {}
	await touche(KEY_T)
	await images(4)
	var cartes: Array = c.hud.arbre.find_children("*", "PanelContainer", true, false).filter(func(p): return p.has_meta("nom"))
	var noms_ := cartes.map(func(p): return p.get_meta("nom"))
	check("l'arbre commence par les douze évolutions de l'Âge IV", noms_.slice(0, 12).all(func(n): return Age4.EVOS.values().any(func(e): return e[0] == n)), str(noms_.slice(0, 12)))
	check("la Grande Halle y est acquise", cartes.filter(func(p): return p.get_meta("nom") == "Grande Halle")[0].get_meta("etat") == "acquis")
	await touche(KEY_ESCAPE)
	# Gestion.
	c.gestion.ouvrir("evolutions")
	await images(4)
	var volet := str(c.gestion.detail())
	check("Gestion : les évolutions des quatre âges, sur 61", ["acquises sur 61", "Âge IV, par branche", "Âge III, par branche", "Âge I, par branche"].all(func(m): return m in volet), volet.left(300))
	var res: Array = c.gestion.reserves().map(func(r): return r[2])
	check("poteries, tissus, biens et livres tiennent en un seul bouton", res.any(func(x): return x.begins_with("Objets d'artisans") and "Livres" in x), str(res))
	c.gestion.fermer()
	await images(3)
	for f in [Vector2i(1024, 576), Vector2i(1920, 1080)]:
		root.size = f
		c.commandes.choisir([g[0], g[1]])
		await images(4)
		check("à %d × %d, les cases de « Bâtir » restent dans l'écran" % [f.x, f.y], case_de("domaine") != null and c.hud.ordres.cases.all(func(e): return root.get_visible_rect().encloses(e.bouton.get_global_rect().grow(-2.0))))
	c._parti = true


# --- La sauvegarde ---------------------------------------------------------------------------------------------

func _etat4() -> Dictionary:
	var ci = v.cite
	return {"age": v.age, "sait": v.acquis.keys(), "halle": v.finis("halle").map(func(b): return b.n), "noms": v.batiments.values().map(func(b): return v.infos(b).nom), "stock": c.gens.stock.values(), "achetes": ci.achetes, "cours": ci.cours.values().map(func(x): return snappedf(x, 0.001)),
		"navires": ci.caravanes.map(func(x): return [x.vers, x.navire, x.etat, x.m, (x.pos as Vector2).snapped(Vector2.ONE * 4.0)]), "logements": v.logements(), "charges": v.charges(), "metiers": g.map(func(p): return p.ordre.get("type", ""))}


func _sauver() -> void:
	var site: Vector2 = c.monde.site
	apprendre(["3B3"] + Age4.EVOS.keys())
	var m := poser("marche", site, 16.0)
	for type in ["grenier", "echoppe", "imprimerie", "domaine", "maison"]:
		poser(type, site, 18.0)
	var na := naval()
	riche(3000)
	v.lancer(m, "caravane>korra")
	v.lancer(na, "navire>korra")
	v.lancer(na, "navire>thalis")
	attendre(func(): return v.cite.caravanes.size() == 3, 400.0)
	attendre(func(): return v.cite.caravanes.any(func(x): return x.navire and x.etat == "part" and x.pos.distance_to(na.pos) > 40.0), 400.0)
	v.cite.echanger(m, "bois", true)
	v.cite.echanger(m, "livre", false)
	c.gens.employer([g[2]], v.finis("echoppe")[0])
	c.avancer(1.0)
	var avant := _etat4()
	check("de quoi garder : la halle, deux navires, un achat", avant.halle.size() == 1 and avant.navires.filter(func(x): return x[1]).size() == 2 and avant.achetes == {"bois": 1} and "Moulin" in avant.noms, str(avant))
	c.enregistrer()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Fichier.chemin))
	await ouvrir({"action": "reprendre"})
	_noter()
	_reprendre()
	var apres := _etat4()
	var faux := avant.keys().filter(func(x): return str(avant[x]) != str(apres[x]))
	check("tout revient", faux.is_empty(), str(faux.map(func(x): return [x, avant[x], apres[x]])))
	check("les navires en route ont retrouvé leur chemin", v.cite.caravanes.filter(func(x): return x.etat in ["part", "revient"]).all(func(x): return not x.chemin.is_empty()))
	# Une partie de la version 11 : l'Âge IV sans ses évolutions.
	d.version = 11
	for x in ["bien", "livre"]:
		d.stock.erase(x)
		d.village.cite.cours.erase(x)
	d.village.cite.erase("achetes")
	d.village.cite.caravanes = d.village.cite.caravanes.filter(func(x): return not x.navire)
	for x in d.village.cite.caravanes:
		x.erase("navire")
	d.village.acquis = d.village.acquis.filter(func(x): return not x.begins_with("4"))
	d.village.batiments = d.village.batiments.filter(func(x): return not Age4.BATS.has(x.type))
	for x in d.village.batiments:
		x.erase("halle")
	for x in d.gens:
		if x.ordre.get("type", "") == "fabriquer":
			x.ordre = {}
	var f := FileAccess.open(Fichier.chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	await ouvrir({"action": "reprendre"})
	_noter()
	_reprendre()
	c.avancer(5.0)
	check("une partie de la version 11 s'ouvre encore", v.age == 4 and v.finis("halle").is_empty() and c.gens.stock.bien == 0 and c.gens.stock.livre == 0 and v.cite.cours.livre == 1.0 and v.cite.caravanes.size() == 1 and not v.cite.caravanes[0].navire, str(_etat4()))
	riche(3000)
	check("et ses évolutions se cherchent", v.lancer(v.batiments[0], "4A1"), v.empeche(v.batiments[0], "4A1"))
	c._parti = true
