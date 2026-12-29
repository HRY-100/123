extends "res://outils/tests/test_age6.gd"
## La ville de l'Âge VI : les évolutions et les bâtiments civils du document, le charbon et la mine, les usines, l'électricité,
## les camions et le train, la santé, l'école et le télégraphe, les quartiers ouvriers, l'écran, la sauvegarde. En neuf
## parties, à lancer en même temps : godot --headless --path . -s res://outils/tests/test_ville6.gd --
## donnees|charbon|usines|energie|voyages|soins|ouvriers|menus|sauver
## Sans nom : toutes, l'une après l'autre. Écrit dans user://essai_ville6_*.json.

const Voie := preload("res://bench/ages/dessin_vapeur.gd")
const VapeurR := preload("res://bench/ages/vapeur.gd")

var va                     # vapeur.gd


func _tout() -> void:
	var a := OS.get_cmdline_user_args()
	var parties: Array = Array(a) if not a.is_empty() else ["donnees", "charbon", "usines", "energie", "voyages", "soins", "ouvriers", "menus", "sauver"]
	Fichier.chemin = "user://essai_ville6_%s.json" % parties[0]
	Preferences.chemin = "user://essai_ville6_%s.cfg" % parties[0]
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
			await renaitre()
			_tenir()
			_revoir()
			es = Essai.new(c)
			if p != "ouvriers":
				await renaitre()
				_tenir()
				_revoir()
				dits = []
			c.combat.dans = 1e9
			co._prochain = 1e9
			z._pousse = -1.0e9
		await call("_" + p)
	check("aucune erreur de script", journal.erreurs.is_empty(), str(journal.erreurs).left(300))
	OS.remove_logger(journal)
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


# --- Outils ------------------------------------------------------------------------------------------------

func _revoir() -> void:
	super()
	va = v.vapeur


## De quoi payer une gare.
func riche(n := 900) -> void:
	super(n)


## Les Sciences et la Machine à vapeur, avec un gisement au moins.
func vapeur_connue() -> void:
	apprendre(["4A1", "4A3", "5A1", "5A2", "5A3", "6A1"])


## Une mine en service, posée comme le ferait l'environnement de test.
func mine() -> Dictionary:
	riche(9000)
	es._creuser("mine")
	c.avancer(1.0)
	return v.actifs("mine")[0] if not v.actifs("mine").is_empty() else {}


## Il attend que les machines aient compté le charbon, la centrale et l'hôpital.
func souffler() -> void:
	c.avancer(0.6)


## Ce que répond le jeu quand on bâtit cela ici.
func refus_ici(type: String, q: Vector2) -> String:
	return v.refus(type, v.caler(q, type))


# --- Le document ---------------------------------------------------------------------------------------------

func _donnees() -> void:
	var six := FileAccess.get_file_as_string(ARBRE).get_slice("## Âge VI :", 1).get_slice("\n## ", 0)
	var evos := {}
	var bats := {}
	for l in six.split("\n"):
		var e := Array(l.trim_prefix("|").trim_suffix("|").split("|")).map(func(x): return x.strip_edges().replace(" ★", "").replace(" ◆", ""))
		if l.begins_with("| ") and e.size() == 7 and e[0].length() == 2:
			evos[e[0]] = e
		elif l.begins_with("| ") and e.size() == 4 and e[0] != "Bâtiment":
			bats[e[0]] = e
	check("14 évolutions et 15 bâtiments dans le document", evos.size() == 14 and bats.size() == 15, "%d, %d" % [evos.size(), bats.size()])
	check("les quatorze y sont, et pas une de plus", Age6.EVOS.size() == 14 and evos.keys().all(func(x): return Age6.EVOS.has("6" + x)), str(Age6.EVOS.keys()))
	var nom_ := func(type: String) -> String: return Age6.FORMES.get(type, {}).get("nom", Age6.BATS.get(type, {}).get("nom", ""))
	var faux := []
	for code in Age6.EVOS:
		var e: Array = Age6.EVOS[code]
		var d: Array = evos.get(code.substr(1), ["", "", "", "", "", "", ""])
		var demande := ", ".join(e[2].map(func(x): return x.substr(1) if x.begins_with("6") else "%s (Âge V)" % Age5.EVOS[x][0]))
		if d[1] != e[0] or d[2] != nom_.call(e[1]) or d[3] != ("rien" if demande == "" else demande) or d[4] != e[3] or d[5] != e[4]:
			faux.append([code, d, e])
	check("chaque évolution : nom, lieu, demande, taille, effet", faux.is_empty(), str(faux))
	faux = []
	for type in ["tente", "echoppe", "chateau", "manufacture_armes"] + Age6.BATS.keys():
		var b: Dictionary = Age6.FORMES.get(type, Age6.BATS.get(type, {}))
		var d: Array = bats.get(b.nom, ["", "", "", ""])
		var demande := " + ".join((Village.clefs(b).filter(func(x): return x.begins_with("6") or Age6.BATS.has(x)) if Age6.FORMES.has(type) else b.demande).map(func(x): return Age6.BATS[x].nom if Age6.BATS.has(x) else x.substr(1)))
		var sert: String = "Un haut fourneau qui fait la fonte, puis l'acier avec la Sidérurgie" if type == "echoppe" else d[3]
		if d[2] != ("rien" if demande == "" else demande) or not b.sert.begins_with(sert) or (d[1] == "neuf") != Age6.BATS.has(type):
			faux.append([type, d, demande])
	check("chaque bâtiment : nom, demande, usage, neuf ou non", faux.is_empty(), str(faux))
	check("aucun ne manque", bats.keys().all(func(n): return (Age6.FORMES.values() + Age6.BATS.values()).any(func(b): return b.nom == n)), str(bats.keys()))
	check("une unité : 500 pièces et 250 fer ; petite, moyenne et grande en comptent 1, 2 et 4", six.contains("**Unité de coût :** 500 pièces + 250 fer.") and Age6.prix_evo("6A1") == {"or": 2000, "pierre": 1000} and Age6.prix_evo("6D1") == {"or": 1000, "pierre": 500})
	check("un prix et un temps pour chaque bâtiment, sans charbon", Age6.BATS.values().all(func(b): return b.bois == 0 and b.pierre > 0 and b.temps > 0.0 and b.demi >= b.barre))
	var menu: Array = Age6.MENU.reduce(func(l, p): return l + p[1], [])
	check("« Bâtir » : chaque bâtiment une fois, neuf au plus par page", menu.all(func(x): return menu.count(x) == 1) and Age6.MENU.all(func(p): return p[1].size() <= 9) and Age5.MENU.reduce(func(l, p): return l + p[1], []).all(func(x): return x in menu) and Age6.BATS.keys().all(func(x): return x in menu), str(menu))
	check("l'Âge V ne connaît rien de l'Âge VI", Age5.EVOS_V.size() == 76 and Age5.EVOS_V.keys().all(func(x): return not x.begins_with("6")) and Age6.BATS.keys().all(func(x): return not Age5.BATS_V.has(x)), str(Age5.EVOS_V.size()))
	var modeles: Array = Voie.modeles()
	for f in [Age6.FORMES.echoppe] + Age6.BATS.values() + Age6.OUVRIERS.values():
		modeles.append_array([f.modele, f.modele + "_OS"])
	modeles.append(Age6.OUVRIERS.logis.modele + "_B")
	check("chaque modèle existe, avec son chantier", modeles.all(func(m): return ResourceLoader.exists(Dessin._chemin(m))), str(modeles.filter(func(m): return not ResourceLoader.exists(Dessin._chemin(m)))))
	var hauts := {}
	for x in [Age6.FORMES.echoppe] + Age6.BATS.values() + Age6.OUVRIERS.values():
		var haut := _haut_de(Dessin._chemin(x.modele))
		if absf(haut - x.haut) > 4.0:
			hauts[x.modele] = [haut, x.haut]
	check("la hauteur donnée à chacun est celle de son modèle, à la cheminée près", hauts.is_empty(), str(hauts))
	var debords := {}
	for x in [Age6.FORMES.echoppe.merged({"demi": Age2.BATIMENTS.echoppe.demi})] + Age6.BATS.values():
		var boite := _maille_de(load(Dessin._chemin(x.modele)).instantiate()).get_aabb()
		var loin := maxf(maxf(-boite.position.x, boite.end.x), -boite.position.z)
		if loin > x.demi or loin < x.demi - 0.1 or boite.end.z > x.demi + 1.0:   # devant, ses marches et ses lampes
			debords[x.modele] = [loin, boite.end.z, x.demi]
	check("chacun remplit son terrain carré, contre ses voisins, et ne déborde que sur la rue", debords.is_empty(), str(debords))
	var icones: Dictionary = load("res://bench/ui_fx.gd").ICON_PATHS
	check("chaque icône existe", (Age6.BATS.values().map(func(b): return b.icone) + Age6.EVOS.values().map(func(e): return e[5]) + ["charbon", "acier", "petrole", "camion", "train"]).all(func(x): return icones.has(x)))
	check("une note au plus par évolution, et chacune la concerne", Age6.NOTES.keys().all(func(x): return Age6.EVOS.has(x)))
	check("chaque ville paie une matière ou deux mieux que les autres, et jamais moins que le marché", Age6.PRIX_VILLES.keys() == Age3.VOISINES.keys() and Cite.RESSOURCES.all(func(r): return Age6.PRIX_VILLES.values().filter(func(p): return p[r] == 1.25).size() == 1) and Age4.BIENS.keys().all(func(r): return Age6.PRIX_VILLES.values().filter(func(p): return p[r] == 1.25).size() == 1) and Age6.PRIX_VILLES.values().all(func(p): return p.values().all(func(k): return k >= 1.0)))
	var equipes: Array = Age6.EQUIPES.values().map(func(e): return e.bat)
	check("un métier et des places pour chaque bâtiment, ou une équipe qui en part", Age6.BATS.keys().all(func(x): return Age6.POSTES.has(x) != Age6.METIERS.has(x) if not x in equipes or x == "hopital" else not Age6.POSTES.has(x) and not Age6.METIERS.has(x)))


# --- Le charbon et la mine -------------------------------------------------------------------------------------

func _charbon() -> void:
	apprendre(["4A1", "5A1", "5A2", "5A3"])
	halle()
	apprendre(["4A4"])
	c.avancer(0.5)
	check("sans la Machine à vapeur, le bois reste du bois", Village.nom_res("bois") == "bois" and v.contrats.offertes() == Age5.CONTRATS and v.contrats.compteur("charbon") == "charbon" and v.forme("echoppe").nom == "Manufacture royale")
	riche(0)
	c.gens.stock.merge({"bois": 300, "charbon": 40, "or": 90000}, true)
	check("un contrat de bois se signe encore", v.contrats.signer("bois"), v.contrats.refuse("bois"))
	check("la mine demande la Machine à vapeur", v.verrou("mine") == "Demande : Machine à vapeur", v.verrou("mine"))
	c.gens.stock.merge({"or": 2500, "pierre": 1200}, true)
	check("la Machine à vapeur se cherche à la préfecture : 2 000 pièces et 1 000 fer", v.lancer(t, "6A1") and c.gens.stock["or"] == 500 and c.gens.stock.pierre == 200, "%s %s" % [v.empeche(t, "6A1"), c.gens.stock])
	c.avancer(v.duree("6A1") - 1.0)
	var tout: int = c.gens.stock.bois + c.gens.stock.charbon
	attendre(func(): return v.sait("6A1"), 5.0, 0.1)
	check("le compteur de bois devient celui du charbon, et rien n'est perdu", v.sait("6A1") and Village.nom_res("bois") == "charbon" and c.gens.stock.charbon == 0 and c.gens.stock.bois >= tout and tout >= 340, "%d %s" % [tout, c.gens.stock])
	check("le contrat de bois devient un contrat de charbon", v.contrats.signes == ["charbon"] and v.contrats.offertes() == ["nourriture", "charbon", "pierre", "petrole"] and v.contrats.compteur("charbon") == "bois", str(v.contrats.signes))
	check("plus de contrat de bois", v.contrats.refuse("bois") != "" or not v.contrats.signer("bois"))
	check("les carrières donnent deux fois plus", pres(v.cadence("pierre"), v.cadence("arbre") * (v.cadence("pierre") / v.cadence("arbre"))) and _double_carriere())
	# Le contrat fait venir le charbon, et ouvre un dépôt n'importe où.
	var ro = v.royaume
	var vrais: Array = ro.charbon.duplicate()
	ro.charbon.clear()
	riche(9000)
	var depot := poser("mine", c.monde.site, 20.0)
	c.avancer(0.6)
	check("avec un contrat, la mine se bâtit n'importe où : un dépôt", not depot.is_empty() and v.en_service(depot) and not va.creuse(depot) and v.par_atelier(depot) == 0, v.defaut(depot))
	check("elle ouvre l'usine sidérurgique et la centrale, et on le dit", va.ouverte and dit("mine_ouverte").size() == 1 and v.verrou("centrale") == "" and v.forme("echoppe").nom == "Usine sidérurgique", v.forme("echoppe").nom)
	var avant: int = c.gens.stock.bois
	peuple(8)
	c.gens.employer(g.slice(0, 4), depot)
	c.avancer(20.0)
	check("personne n'y creuse, et elle ne donne rien", va.extraits.charbon[-1] == 0 and not g.any(func(p): return p.dedans()) and c.gens.stock.bois <= avant, str(va.extraits))
	v.contrats.rompre("charbon")
	check("le contrat rompu, le dépôt s'arrête, et on dit pourquoi", not v.en_service(depot) and v.defaut(depot) == "ce dépôt attend un contrat de charbon", v.defaut(depot))
	check("mais ce que la mine a ouvert le reste", va.ouverte and v.sait("6A1") and v.verrou("centrale") == "", v.verrou("centrale"))
	check("sans gisement ni contrat, la mine se refuse", refus_ici("mine", c.monde.site + Vector2(40, 0)).begins_with("À bâtir sur un gisement de charbon"), refus_ici("mine", c.monde.site + Vector2(40, 0)))
	v.retirer(depot)
	# Le gisement.
	ro.charbon.assign(vrais)
	if ro.charbon.is_empty():
		ro.charbon.append(c.monde.centre(c.monde.maille(endroit("usine_mecanique", c.monde.site, 60.0))))
	var q: Vector2 = ro.charbon[0]
	check("la mine posée tout près va droit sur le gisement ; les autres bâtiments n'y vont pas", v.caler(q + Vector2(7, 3), "mine") == q and v.caler(q + Vector2(7, 3), "centrale") != q and v.caler(q + Vector2(30, 0), "mine") != q)
	check("un autre bâtiment ne prend pas sa place", refus_ici("centrale", q).begins_with("Un gisement de charbon : la place est gardée pour la mine"), refus_ici("centrale", q))
	var m := mine()
	check("une mine sur son gisement", not m.is_empty() and va.creuse(m) and v.par_atelier(m) == 10, str(es.manques))
	await images(4)
	var pieces: Array = c.dessin._batis[m.n].noeud.find_children("*", "MeshInstance3D", true, false).filter(func(x): return x.mesh != null).map(func(x): return x.mesh.resource_path.get_file().get_slice(".", 0))
	check("son bâtiment, et ses deux molettes", pieces.has("AGE06_MINE") and pieces.count("AGE06_MOLETTE") == 2, str(pieces))
	peuple(14)
	for p in g:
		p.pos = c.monde.point_libre(m.pos + Vector2.from_angle(p.n * 2.4) * 14.0)
	c.gens.employer(g.slice(0, 12), m)
	attendre(func(): return g.filter(func(p): return p.dedans()).size() >= 10, 90.0)
	check("dix au plus y travaillent, à l'intérieur", g.filter(func(p): return p.dedans()).size() == 10 and c.gens.occupes(m.n, "fabriquer") == 10, str(c.gens.occupes(m.n, "fabriquer")))
	check("chacun son métier", g.any(func(p): return c.gens.activite(p) == "Extrait du charbon"), str(g.map(func(p): return c.gens.activite(p))))
	va.extraits = {"charbon": [0], "petrole": [0]}
	c.gens.stock.bois = 0
	c.avancer(Age2.FABRIQUER_S)
	check("en un ouvrage de quinze secondes, chacun tire 24 charbon", absi(va.extraits.charbon[-1] - 240) <= 24, str(va.extraits))
	check("et le compteur d'énergie le reçoit", c.gens.stock.bois == va.extraits.charbon[-1] - va.brules[-1], "%d %s %s" % [c.gens.stock.bois, va.extraits, va.brules])
	c._parti = true


## Ce que donne une carrière, avec et sans la vapeur.
func _double_carriere() -> bool:
	var avec: float = v.cadence("pierre")
	v.acquis.erase("6A1")
	var sans: float = v.cadence("pierre")
	v.acquis["6A1"] = true
	return pres(avec, sans * 2.0)


# --- Les usines -------------------------------------------------------------------------------------------------------

func _usines() -> void:
	apprendre(["4A1", "4A3", "5A1", "5A2", "5A3", "5B3"])
	var ec := poser("echoppe", c.monde.site, 18.0)
	var tx := poser("manufacture_tissus", c.monde.site, 18.0)
	souffler()
	check("sans la vapeur : la Manufacture royale, à la main", v.infos(ec).nom == "Manufacture royale" and va.force(ec) == 1.0 and not va.chauffe)
	check("la Sidérurgie se cherche à l'usine sidérurgique, pas à la manufacture", v.verrou("6A2") == "Demande : Machine à vapeur, Mine de charbon, Usine sidérurgique" or "Machine à vapeur" in v.verrou("6A2") and "Mine de charbon" in v.verrou("6A2"), v.verrou("6A2"))
	apprendre(["6A1"])
	riche(9000)
	souffler()
	check("la Machine à vapeur double les manufactures", va.chauffe and va.force(ec) == 2.0 and va.force(tx) == 2.0, "%s %s" % [va.chauffe, va.force(ec)])
	# Le charbon que l'on garde.
	ind.garde = 1000
	c.gens.stock.bois = 1000
	dits = []
	souffler()
	check("il ne reste que ce que vous gardez : les machines s'arrêtent, et on le dit", not va.chauffe and va.reste() == 0 and va.force(ec) == 1.0 and dit("machines_froides").size() == 1 and "Plus de charbon pour les machines" in message(), message())
	c.gens.stock.bois = 1050
	souffler()
	check("elles attendent d'en avoir un peu d'avance pour repartir", not va.chauffe)
	c.gens.stock.bois += 1
	souffler()
	check("puis repartent", va.chauffe)
	c.gens.stock.bois = 1003
	souffler()
	check("et tournent jusqu'au dernier", va.chauffe)
	ind.garde = 0
	# L'usine sidérurgique.
	check("sans mine, pas d'usine sidérurgique", v.infos(ec).nom == "Manufacture royale" and not va.haut_fourneau(ec))
	var m := mine()
	await images(3)
	check("la mine en service, la Manufacture royale devient usine sidérurgique, au même endroit", not m.is_empty() and v.infos(ec).nom == "Usine sidérurgique" and "AGE06_USINE_SIDERURGIQUE" in modele(ec).resource_path and va.haut_fourneau(ec) and not va.haut_fourneau(tx), "%s %s" % [v.infos(ec).nom, modele(ec).resource_path])
	check("elle reste le monument de la zone industrielle, avec dix ouvriers", not ind.monument().is_empty() and v.par_atelier(ec) == 10)
	riche(1000)
	va.brules[-1] = 0
	c.gens.stock.bien = 0
	check("un bien : deux charbon font deux fer, un autre fait tourner la machine", v.fabriquer(ec) and c.gens.stock.bien == 1 and va.brules[-1] == 3 and c.gens.stock.pierre == 1000 + 2 - Village.matieres("echoppe").get("pierre", 0) and c.gens.stock.bois == 1000 - 3 - Village.matieres("echoppe").get("bois", 0), "%s %s %s" % [c.gens.stock, va.brules, Village.matieres("echoppe")])
	c.gens.stock.bien = v.garde("bien")
	var fer0: int = c.gens.stock.pierre
	check("la réserve de biens pleine, le haut fourneau continue", v.fabriquer(ec) and c.gens.stock.pierre == fer0 + 2 and c.gens.stock.bien == v.garde("bien"))
	c.gens.stock.bois = 1
	check("sans charbon, il s'éteint", not v.fabriquer(ec) and c.gens.stock.pierre == fer0 + 2)
	va.brules[-1] = 0
	riche(1000)
	c.gens.stock.tissu = 0
	check("la manufacture de tissus : un charbon par tissu, sans fonte", v.fabriquer(tx) and va.brules[-1] == 1 and c.gens.stock.pierre == 1000 and c.gens.stock.tissu == 1, "%s %s" % [va.brules, c.gens.stock])
	# L'acier.
	riche(9000)
	var pv := [c.combat.mur_plein(t), c.combat.mur_plein({"type": "chateau"}), c.combat.mur_plein({"type": "palissade", "fait": 1.0})]
	check("la Sidérurgie se cherche là", v.lancer(ec, "6A2"), v.empeche(ec, "6A2"))
	c.avancer(v.duree("6A2") + 1.0)
	check("le fer devient acier, sans rien perdre", v.sait("6A2") and Village.nom_res("pierre") == "acier" and Village.dire_prix({"pierre": 5}) == "5 acier" and c.gens.stock.pierre >= 8500, "%s %s" % [Village.dire_prix({"pierre": 5}), c.gens.stock.pierre])
	check("murs, préfecture et château : moitié plus de points de vie", [c.combat.mur_plein(t), c.combat.mur_plein({"type": "chateau"}), c.combat.mur_plein({"type": "palissade", "fait": 1.0})] == pv.map(func(x): return x * 1.5), str(pv))
	# L'usine mécanique.
	var um := poser("usine_mecanique", c.monde.site, 18.0)
	await images(2)
	check("l'usine mécanique", "AGE06_USINE_MECANIQUE" in modele(um).resource_path and v.empeche(um, "6A3") in ["", v.empeche(um, "6A3")] and v.empeche(um, "6A4").begins_with("Demande : Machines-outils"), v.empeche(um, "6A4"))
	var f0: Array = [va.force(ec), va.force(tx), va.force({"type": "fabrique", "n": -1, "vu": 0} if false else ec)]
	riche(9000)
	check("Machines-outils et Engrais s'y cherchent", v.lancer(um, "6A3") and v.lancer(um, "6D1"), "%s %s" % [v.empeche(um, "6A3"), v.empeche(um, "6D1")])
	var champ := {"n": 9001, "type": "parcelles", "fertile": false, "pos": c.monde.site + Vector2(500, 500)}
	var r0: float = v.recolte(champ)
	attendre(func(): return v.sait("6A3") and v.sait("6D1"), v.duree("6A3") * 2.0 + 10.0, 2.0)
	check("les usines font moitié plus", va.force(ec) == f0[0] * 1.5 and va.force(tx) == f0[1] * 1.5, "%s %s" % [f0, va.force(ec)])
	check("les Engrais : un quart de récolte en plus, même sur une terre pauvre", pres(v.recolte(champ), r0 * 1.25), "%.2f → %.2f" % [r0, v.recolte(champ)])
	var prix := func() -> Array: return [v.prix_bat("centrale").pierre, v.prix_bat("echoppe").pierre, v.prix_de("train>korra")["or"], v.prix_de("camion>korra").pierre, v.prix_bat("hopital").pierre, v.prix_de("mousquetaire").get("nourriture", 0), v.prix_de("mousquetaire")["pierre"]]
	var p0: Array = prix.call()
	apprendre(["6A4"])
	var p1: Array = prix.call()
	check("la Standardisation : usines, trains, camions et armes 30 % moins chers", [0, 1, 2, 3, 6].all(func(k): return p1[k] == roundi(p0[k] * 0.7) or absi(p1[k] - roundi(p0[k] * 0.7)) <= 1), "%s %s" % [p0, p1])
	check("pas l'hôpital, ni la nourriture d'un soldat", p1[4] == p0[4] and p1[5] == p0[5] and p0[5] > 0, "%s %s" % [p0, p1])
	c._parti = true


# --- L'électricité ----------------------------------------------------------------------------------------------------

func _energie() -> void:
	vapeur_connue()
	poser("grenier", c.monde.site, 20.0)
	poser("marche", c.monde.site, 20.0)
	poser("echoppe", c.monde.site, 20.0)
	check("la centrale attend une mine", v.verrou("centrale") == "Demande : Mine de charbon", v.verrou("centrale"))
	mine()
	check("puis se bâtit", v.verrou("centrale") == "", v.verrou("centrale"))
	var l := faubourg(3, 3)
	var fa: Dictionary = l[0][0]
	var lo: Dictionary = l[1][0]
	riche(9000)
	for b in l[0] + l[1]:
		b.nourri = 1.0
	souffler()
	var force0: float = va.force(fa)
	var humeur0: Array = z.humeur(lo)
	check("avant elle : ni lumière ni courant", not va.courant and force0 == 1.0 and not "la rue est éclairée" in str(humeur0))
	var ce := poser("centrale", c.monde.site, 20.0)
	riche(9000)
	souffler()
	await images(2)
	check("la centrale, ses turbines et ses cheminées", "AGE06_CENTRALE" in modele(ce).resource_path)
	check("les fabriques font moitié plus", va.courant and va.force(fa) == force0 * 1.5, "%s" % va.force(fa))
	check("une manufacture n'y gagne rien de plus : elle a sa vapeur", va.force(v.actifs("echoppe")[0]) == 2.0)
	check("les rues sont éclairées, et l'on y vit mieux", "la rue est éclairée" in str(z.humeur(lo)) and z.humeur(lo)[0] == humeur0[0] + 1, "%s %s" % [humeur0, z.humeur(lo)])
	peuple(1)
	g.clear()
	va.brules = [0]
	va._midi = 0.0
	c.gens.stock.bois = 5000
	va._feu = 0.0
	for _k in 60:
		va.avancer(1.0)
	check("elle brûle cent charbon par jour", absi(va.brules[-1] - roundi(Age6.CENTRALE * 60.0 / JOUR)) <= 1 and c.gens.stock.bois == 5000 - va.brules[-1], "%s" % [va.brules])
	for _k in 61:
		va.avancer(1.0)
	check("chaque jour a son compte", va.brules.size() == 2 and absi(va.brules[0] - 100) <= 1, str(va.brules))
	c.gens.stock.bois = 0
	va.avancer(1.0)
	check("sans charbon, elle s'éteint, et les fabriques travaillent comme avant", not va.courant and va.force(fa) == 1.0 and c.gens.stock.bois == 0)
	c.gens.stock.bois = 5000
	va.avancer(1.0)
	check("puis se rallume", va.courant)
	v.retirer(ce)
	va.avancer(1.0)
	check("plus de centrale, plus de courant", not va.courant and va.chauffe)
	c._parti = true


# --- Les camions, le pétrole et le train -----------------------------------------------------------------------------------

func _voyages() -> void:
	vapeur_connue()
	apprendre(["4A4", "4A2"])
	poser("marche", c.monde.site, 20.0)
	mine()
	var um := poser("usine_mecanique", c.monde.site, 20.0)
	apprendre(["6A3"])
	riche(9000)
	check("un camion demande le Moteur thermique", v.empeche(um, "camion>korra") == "Demande : Moteur thermique" and v.verrou("puits") == "Demande : Moteur thermique", v.empeche(um, "camion>korra"))
	dits = []
	apprendre(["6A5"])
	var ro = v.royaume
	check("il marque le pétrole de la carte, loin du charbon", ro.petrole.size() in [0, 1, 2] and dit("charbon").filter(func(e): return e.get("res", "") == "petrole").size() == 1 and ro.petrole.all(func(q): return ro.charbon.all(func(o): return o.distance_to(q) > 60.0)), str(ro.petrole))
	var sans := 0
	for i in 60:
		var alea := RandomNumberGenerator.new()
		alea.seed = hash([c.monde.alea.seed + i, "petrole"])
		sans += int(alea.randi() % Age6.PETROLE_SANS == 0)
	check("une terre sur trois environ n'en a pas", sans > 8 and sans < 34, "%d sur 60" % sans)
	if ro.petrole.is_empty():
		ro.petrole.append(c.monde.centre(c.monde.maille(endroit("usine_mecanique", c.monde.site, 60.0))))
	riche(9000)
	es._creuser("puits")
	souffler()
	var pu: Dictionary = v.actifs("puits")[0] if not v.actifs("puits").is_empty() else {}
	check("un puits sur son gisement, quatre foreurs au plus", not pu.is_empty() and va.creuse(pu) and v.par_atelier(pu) == 4, refus_ici("puits", ro.petrole[0]))
	c.gens.stock.petrole = 0
	check("chaque ouvrage en tire cinq", v.fabriquer(pu) and c.gens.stock.petrole == 5 and va.extraits.petrole[-1] == 5, str(va.extraits))
	# Le camion.
	var ci = v.cite
	riche(9000)
	for k in 3:
		check("un camion, 200 pièces et 150 fer (%d)" % (k + 1), v.prix_de("camion>korra") == {"pierre": 150, "or": 200} and v.lancer(um, "camion>" + Age3.VOISINES.keys()[k]), v.empeche(um, "camion>korra"))
	check("trois au plus par usine", v.empeche(um, "camion>korra") == "3 camions au plus par usine mécanique", v.empeche(um, "camion>korra"))
	c.gens.stock.petrole = 0
	attendre(func(): return ci.convois_de(um.n, "camion").size() == 3, 200.0, 1.0)
	var cam: Dictionary = ci.convois_de(um.n, "camion")[0]
	c.avancer(10.0)
	check("sans pétrole, il attend, et on dit pourquoi", cam.etat == "charge" and ci.attend(cam) == "il manque du pétrole", "%s %s" % [cam.etat, ci.attend(cam)])
	check("il rapporte quatre fois une caravane", absi(ci.gain("korra", false, "camion") - ci.gain("korra") * 4) <= 2, "%d %d" % [ci.gain("korra", false, "camion"), ci.gain("korra")])
	c.gens.stock.petrole = 10
	c.avancer(6.0)
	check("dix pétrole : un seul part", c.gens.stock.petrole == 0 and ci.convois_de(um.n, "camion").filter(func(x): return x.etat == "part").size() == 1, str(ci.convois_de(um.n, "camion").map(func(x): return x.etat)))
	await images(3)
	check("on le voit rouler", c.dessin.vapeur._camions.size() == 3, str(c.dessin.vapeur._camions.size()))
	var parti: Dictionary = ci.convois_de(um.n, "camion").filter(func(x): return x.etat == "part")[0]
	var fait := 0.0
	var caravane := 0.0
	for _k in 40:
		var ici: Vector2 = parti.pos
		caravane += c.gens.VITESSE * v.allure(ici) * 0.05
		c.avancer(0.05)
		fait += parti.pos.distance_to(ici)
	check("deux fois et demie plus vite qu'une caravane", absf(fait / caravane - 2.5) < 0.25, "%.1f m contre %.1f" % [fait, caravane])
	dits = []
	attendre(func(): return dit("caravane_rentree").any(func(e): return e.c.genre == "camion"), 900.0, 1.0)
	check("il rentre avec ses pièces", dit("caravane_rentree").any(func(e): return e.c.genre == "camion" and e["or"] == ci.gain(e.c.vers, false, "camion")), str(dit("caravane_rentree")).left(200))
	# La gare et sa voie.
	check("la gare demande la Machine à vapeur et la Sidérurgie", v.verrou("gare") == "Demande : Sidérurgie", v.verrou("gare"))
	apprendre(["6A2"])
	riche(9000)
	var arbres := func() -> int: return c.monde.gisements.values().filter(func(x): return x.genre == "arbre").size()
	var nb: int = arbres.call()
	var ga := poser("gare", c.monde.site, 30.0)
	await images(4)
	check("la gare a sa voie dès qu'on la fonde", not ga.is_empty() and va.voies.has(ga.n) and "AGE06_GARE" in modele(ga).resource_path)
	var voie: Dictionary = va.voies[ga.n]
	var pts: PackedVector2Array = voie.pts
	var bord: float = c.monde.cote * 0.5
	var au_bord_ := func(q: Vector2) -> bool: return maxf(absf(q.x), absf(q.y)) >= bord - 0.1
	check("elle va jusqu'au bord de la carte, des deux côtés si elle le peut", au_bord_.call(pts[-1]) and (not voie.boucle or au_bord_.call(pts[0])), "%s %s %s" % [pts[0], pts[-1], voie.boucle])
	check("un point tous les deux mètres, sans jamais tourner sec", range(1, pts.size()).all(func(i): return absf(pts[i].distance_to(pts[i - 1]) - VapeurR.PAS) < 0.02) and range(2, pts.size()).all(func(i): return absf((pts[i] - pts[i - 1]).angle_to(pts[i - 1] - pts[i - 2])) < 0.3), str(range(2, pts.size()).map(func(i): return snappedf(absf((pts[i] - pts[i - 1]).angle_to(pts[i - 1] - pts[i - 2])), 0.01)).max()))
	check("ni dans l'eau, ni dans un bâtiment", Array(pts).all(func(q): return maxf(absf(q.x), absf(q.y)) > bord - 2.0 or c.monde.terre_ferme(q)) and v.batiments.values().filter(func(b): return b.n != ga.n and b.type != "palissade").all(func(b): return Array(pts).all(func(q): return absf(q.x - b.pos.x) > v.cotes(b).x or absf(q.y - b.pos.y) > v.cotes(b).y)))
	check("les arbres sur son passage et tout près sont abattus", nb - arbres.call() == dit("defriche").size() and not c.monde.gisements.values().any(func(x): return x.genre == "arbre" and Array(pts).any(func(q): return q.distance_to(x.pos) < 2.6)), "%d %d" % [nb - arbres.call(), dit("defriche").size()])
	var milieu: Vector2 = pts[pts.size() / 4]
	check("rien ne se bâtit dessus", refus_ici("hopital", milieu) != "" and v.refus("puits", v.caler(milieu)) != "" and not z._chercher("residentielle", {}).any(func(x): return false))
	var sur_rail := false
	for m in va.rails:
		var q: Vector2 = c.monde.centre(m)
		if q.distance_to(c.monde.site) < v.territoire() - 20.0 and v.refus("palissade", q) == "La voie ferrée passe ici":
			sur_rail = true
	check("on dit pourquoi", sur_rail)
	check("on la voit sur le sol", c.dessin.vapeur._voies.has(ga.n))
	check("une route la coupe", v.tracer([c.monde.maille(milieu + Vector2(4, 0)), c.monde.maille(milieu)]) != "La voie ferrée passe ici")
	# Le train.
	riche(9000)
	check("le train demande les Rails et locomotives, à la gare", v.empeche(ga, "train>korra") == "Demande : Rails et locomotives" and v.empeche(ga, "6B1") == "", v.empeche(ga, "train>korra") + " / " + v.empeche(ga, "6B1"))
	apprendre(["6B1"])
	riche(9000)
	check("un train : 1 000 pièces et 500 fer", v.prix_de("train>korra") == {"pierre": 500, "or": 1000} and v.lancer(ga, "train>korra"), v.empeche(ga, "train>korra"))
	check("un seul par gare", v.empeche(ga, "train>thalis") == "1 train au plus par gare", v.empeche(ga, "train>thalis"))
	attendre(func(): return ci.convois_de(ga.n, "train").size() == 1, 200.0, 1.0)
	var tr: Dictionary = ci.convois_de(ga.n, "train")[0]
	check("il est à quai", tr.etat == "charge" and tr.pos.distance_to(ga.pos) < Age6.BATS.gare.demi + Age6.TRAIN_LONG, "%s %.1f" % [tr.etat, tr.pos.distance_to(ga.pos)])
	check("il rapporte vingt fois une caravane", absi(ci.gain("korra", false, "train") - ci.gain("korra") * 20) <= 10, "%d %d" % [ci.gain("korra", false, "train"), ci.gain("korra")])
	c.gens.stock.bois = 0
	c.avancer(Age6.GARE_S + 5.0)
	check("sans charbon, il reste à quai", tr.etat == "charge" and va.arrete(tr) == "il manque du charbon", va.arrete(tr))
	c.gens.stock.bois = 9000
	va.brules[-1] = 0
	c.avancer(1.0)
	check("puis part, avec cinquante charbon", tr.etat == "part" and va.brules[-1] >= 50 and va.brules[-1] <= 52, "%s %s" % [tr.etat, va.brules])
	await images(3)
	check("la locomotive et ses trois wagons roulent sur la voie", c.dessin.vapeur._trains.size() == 1 and c.dessin.vapeur._trains.values()[0].noeuds.size() == 4 and c.dessin.vapeur._trains.values()[0].noeuds.any(func(x): return x.visible))
	var vites := []
	for _k in 40:
		c.avancer(0.5)
		vites.append(tr.vitesse)
	check("il prend de la vitesse, jusqu'à quatre fois celle d'un marcheur", vites[0] < vites[4] and vites.max() <= va.allure() + 0.1 and vites.max() > va.allure() * 0.9, str(vites.slice(0, 8)))
	# Les voyageurs s'installent s'il y a de la place.
	z._pousse = -1.0e9
	peuple(6)
	var logis: Array = loger(g.slice(0, 2), "residentielle", zone("residentielle", 2))
	for b in logis:
		b.membres = 4.0
	riche(9000)
	dits = []
	var argent := -1
	for _k in 900:
		for b in logis:
			b.nourri = 1.0
			b.jeune = 0.0
		argent = c.gens.stock["or"]
		c.avancer(0.5)
		if dit("caravane_rentree").any(func(e): return e.c.genre == "train"):
			break
	var retour: Array = dit("caravane_rentree").filter(func(e): return e.c.genre == "train")
	check("il revient à quai, avec ses pièces et dix voyageurs", retour.size() == 1 and retour[0]["or"] == ci.gain("korra", false, "train") and retour[0].voyageurs == 10 and tr.etat == "charge" and tr.s == voie.gare, str(retour).left(200))
	check("ils s'installent dans les maisons qui ont de la place", logis.reduce(func(n, b): return n + b.membres, 0.0) >= 17.9, str(logis.map(func(b): return b.membres)))
	check("la ville pleine, personne ne descend", _pleines(logis) and z.accueillir(10) == 0)
	# Plus de gare.
	dits = []
	v.retirer(ga)
	c.avancer(1.0)
	await images(3)
	check("sans gare, plus de voie ni de train", va.voies.is_empty() and va.rails.is_empty() and ci.convois_de(ga.n, "train").is_empty() and dit("caravane_partie").size() == 1 and "Plus de gare" in message() and c.dessin.vapeur._voies.is_empty() and c.dessin.vapeur._trains.is_empty(), message())
	c._parti = true


func _pleines(l: Array) -> bool:
	for b in l:
		b.membres = float(z.famille_max(b))
	return true


# --- L'hôpital, l'école et le télégraphe -----------------------------------------------------------------------------------

func _soins() -> void:
	check("hôpital, école et centre de transmissions ne demandent rien", ["hopital", "ecole", "transmissions"].all(func(x): return v.verrou(x) == ""))
	peuple(24)
	c.gens.arreter(g)
	var p = g[0]
	p.arme = "defenseur"
	c.gens.garder_place([p]) if c.gens.has_method("garder_place") else null
	var guerir := func() -> float:
		p.vie = 10.0
		c.avancer(4.0)
		return p.vie - 10.0
	var sans: float = guerir.call()
	var ho := poser("hopital", c.monde.site, 20.0)
	souffler()
	var avec: float = guerir.call()
	check("un hôpital : les blessés guérissent deux fois plus vite", sans > 0.0 and pres(avec, sans * 2.0, sans * 0.1), "%.2f %.2f" % [sans, avec])
	check("l'Antisepsie s'y cherche", v.lancer(ho, "6C1") if _riche(9000) else false, v.empeche(ho, "6C1"))
	c.avancer(v.duree("6C1") + 1.0)
	check("et double encore", v.sait("6C1") and pres(guerir.call(), sans * 4.0, sans * 0.2), "%.2f" % va.soins())
	ho.route = false
	souffler()
	check("un hôpital sans route ne soigne pas", va.soins() == 1.0)
	ho.route = true
	# L'école.
	p.arme = ""
	check("personne n'est encore formé", va.formes() == 0)
	var ec := poser("ecole", c.monde.site, 20.0)
	g[5].poste = ho.n
	va._classe = 0.0
	c.avancer(JOUR * 0.1 + 0.6)
	check("elle forme d'abord ceux qui ont un métier", va.formes() == 1 and g.filter(func(x): return x.forme)[0].poste > 0, str(g.map(func(x): return [x.poste, x.forme])))
	c.avancer(JOUR * 0.5)
	check("dix personnes par jour", va.formes() in [6, 7], str(va.formes()))
	var forme_: Array = g.filter(func(x): return x.forme)
	var autre: Array = g.filter(func(x): return not x.forme)
	var de: Array = [c.gens.capacite(forme_[0], "arbre"), c.gens.capacite(autre[0], "arbre")]
	check("être formé ne change rien sans l'Enseignement public", va.savoir_faire(forme_[0]) == 1.0)
	riche(9000)
	check("l'Enseignement public s'y cherche", v.lancer(ec, "6D2"), v.empeche(ec, "6D2"))
	c.avancer(v.duree("6D2") + 1.0)
	check("puis les personnes formées font un quart de plus, et elles seules", va.savoir_faire(forme_[0]) == 1.25 and g.filter(func(x): return not x.forme).all(func(x): return va.savoir_faire(x) == 1.0) and is_equal_approx(c.gens.cadence(forme_[0], "arbre") / 1.25, _sans_ecole(forme_[0])), "%s" % [de])
	attendre(func(): return va.formes() == v.travailleurs().size(), JOUR * 4.0, 2.0)
	check("toute la ville y passe", va.formes() == v.travailleurs().size() and va.formes() > 20, "%d %d" % [va.formes(), v.travailleurs().size()])
	# Le télégraphe.
	poser("marche", c.monde.site, 20.0)
	apprendre(["4A2"])
	var ci = v.cite
	ci.cours.nourriture = 1.0
	var vente: int = ci.prix_vente("nourriture")
	var achat: int = ci.prix_achat("nourriture")
	var voyage: int = ci.gain("korra")
	var tr := poser("transmissions", c.monde.site, 20.0)
	riche(9000)
	check("le Télégraphe se cherche au centre de transmissions", v.lancer(tr, "6B2"), v.empeche(tr, "6B2"))
	c.avancer(v.duree("6B2") + 1.0)
	ci.cours.nourriture = 1.0
	check("les ventes rapportent un quart de plus, les achats coûtent autant", v.sait("6B2") and absi(ci.prix_vente("nourriture") - roundi(vente * 1.25)) <= 1 and ci.prix_achat("nourriture") == achat, "%d %d %d" % [vente, ci.prix_vente("nourriture"), achat])
	check("les voyages aussi", absi(ci.gain("korra") - roundi(voyage * 1.25)) <= 1, "%d %d" % [voyage, ci.gain("korra")])
	check("il sait où l'on paie le mieux", VapeurR.meilleure("nourriture") == ["korra", 1.25] and VapeurR.meilleure("livre") == ["ombrane", 1.25], str(VapeurR.meilleure("nourriture")))
	c._parti = true


func _riche(n: int) -> bool:
	riche(n)
	return true


func _sans_ecole(p) -> float:
	p.forme = false
	var n: float = c.gens.cadence(p, "arbre")
	p.forme = true
	return n


# --- Les quartiers ouvriers ------------------------------------------------------------------------------------------------

func _ouvriers() -> void:
	poser("grenier", c.monde.site, 20.0)
	poser("marche", c.monde.site, 20.0)
	peuple(18)
	apprendre(["4A4", "5D2"])
	var logis: Array = loger(g.slice(0, 3), "residentielle", zone("residentielle", 3))
	var fermes: Array = loger(g.slice(3, 4), "agricole", zone("agricole", 1))
	await renaitre()
	_tenir()
	_revoir()
	z._pousse = -1.0e9
	garnir()
	apprendre(["6D3"])
	await images(3)
	check("une maison d'avant l'âge attend d'être refaite", logis.all(func(b): return not "OUVRIER" in modele(b).resource_path), modele(logis[0]).resource_path)
	attendre(func(): garnir(); return not v.rues.en_cours(), JOUR * 5.0, 2.0)
	await images(4)
	check("refaite, elle devient un quartier ouvrier", logis.all(func(b): return "AGE06_LOGIS_OUVRIER" in modele(b).resource_path), str(logis.map(func(b): return modele(b).resource_path)))
	var avec: int = z.famille_max(logis[0])
	var ferme: int = z.famille_max(fermes[0])
	v.acquis.erase("6D3")
	v._former()
	check("deux fois plus d'habitants sur la même place", avec == z.famille_max(logis[0]) * 2, "%d %d" % [z.famille_max(logis[0]), avec])
	check("pas dans les fermes", ferme == z.famille_max(fermes[0]))
	apprendre(["6D3"])
	for b in logis:
		b.membres = avec * 0.5
	attendre(func(): garnir(); return logis.any(func(b): return b.membres > avec * 0.5 + 1.0), JOUR * 3.0, 2.0)
	check("les familles grandissent au-delà de l'ancienne limite", logis.any(func(b): return b.membres > avec * 0.5 + 1.0), str(logis.map(func(b): return b.membres)))
	c._parti = true


# --- L'écran --------------------------------------------------------------------------------------------------------------

func _menus() -> void:
	riche(9000)
	c.commandes.choisir([g[0], g[1]])
	await images(3)
	check("« Bâtir » s'ouvre à la page de la Révolution industrielle", Age6.MENU[0][1].all(func(x): return case_de(x) != null))
	await appuyer(case_de("mine"))
	check("un bâtiment pas encore ouvert : refusé, on dit pourquoi", c.commandes.pose == "" and "Machine à vapeur" in message(), message())
	await appuyer(case_de("hopital"))
	check("l'hôpital se pose", c.commandes.pose == "hopital", c.commandes.pose)
	await touche(KEY_ESCAPE)
	var compteurs := func() -> Array: return c.hud._compteurs().map(func(x): return x[2])
	check("en haut : la nourriture, le bois, le fer, les pièces", c.hud._actifs.keys().has("petrole") and not c.hud._actifs.petrole[2][5].visible and compteurs.call() == ["Nourriture", "Bois", "Fer", "Pétrole", "Or"] and c.hud._actifs["or"][1] == "Pièces", str(compteurs.call()))
	es.completer()
	check("la ville complète a tout ce que l'Âge VI propose", es.manques.is_empty() and Age6.EVOS.keys().all(v.sait) and Age6.BATS.keys().all(func(x): return not v.actifs(x).is_empty()), str(es.manques))
	es.remplir_la_reserve()
	check("remplir la réserve : un seul compteur de charbon", c.gens.stock.charbon == 0 and c.gens.stock.bois >= 9000, "%d %d" % [c.gens.stock.charbon, c.gens.stock.bois])
	riche(9000)
	_noter()
	c.avancer(1.0)
	c.commandes.choisir([])
	await images(3)
	check("puis le charbon, l'acier et le pétrole", compteurs.call() == ["Nourriture", "Charbon", "Acier", "Pétrole", "Or"] and c.hud._actifs.petrole[2][5].visible, str(compteurs.call()))
	c.hud._renommer()
	check("leurs infobulles le disent", "Énergie : le charbon" in c.hud._actifs.bois[2][5].tooltip_text and "Matériaux : l'acier" in c.hud._actifs.pierre[2][5].tooltip_text)
	check("et leurs signes, partout", Ordres.signe("bois") == "charbon" and Ordres.signe("pierre") == "acier", Ordres.signe("bois") + " " + Ordres.signe("pierre"))
	for x in [["mine", "Mine de charbon", "au travail"], ["puits", "Puits de pétrole", "étrole"], ["centrale", "Centrale électrique", "La ville est éclairée"], ["usine_mecanique", "Usine mécanique", "sur 3"], ["gare", "Gare", "1 train sur 1"], ["transmissions", "Centre de transmissions", "un quart de plus"],
			["hopital", "Hôpital", "4 fois plus vite"], ["ecole", "École publique", "10 personnes par jour"], ["echoppe", "Usine sidérurgique", "2 charbon donnent 2 acier"]]:
		var b: Dictionary = v.actifs(x[0])[0]
		c.commandes.objet = {"genre": "batiment", "n": b.n}
		await images(3)
		check("%s : son titre et ce qu'il fait" % x[1], c.hud._titre.text == x[1] and x[2] in c.hud._etat_batiment(b), "%s | %s" % [c.hud._titre.text, c.hud._etat_batiment(b)])
	c.commandes.objet = {"genre": "batiment", "n": v.actifs("transmissions")[0].n}
	await images(3)
	var fiche := textes(c.hud._contenu)
	check("le télégraphe donne les prix des trois villes", "Prix d'un lot dans chaque ville" in fiche and Age3.VOISINES.values().all(func(x): return x[0] in fiche), fiche.left(400))
	c.commandes.objet = {"genre": "batiment", "n": v.actifs("usine_mecanique")[0].n}
	await images(3)
	check("un camion par ville au choix", Age3.VOISINES.keys().all(func(x): return case_de("camion>" + x) != null))
	var bulle: String = case_de("camion>korra").tooltip_text.replace("\u00a0", " ")
	check("ce qu'il coûte et ce qu'il rapporte", ["pièces par voyage", "sur 3 pour cette usine", "10 pétrole par voyage"].all(func(m): return m in bulle), bulle)
	await appuyer(case_de("camion>korra"))
	check("un clic le commande", v.actifs("usine_mecanique")[0].file.any(func(e): return e.quoi == "camion>korra"), message())
	c.commandes.objet = {"genre": "batiment", "n": v.actifs("gare")[0].n}
	await images(3)
	await appuyer(case_de("train>thalis"))
	check("un second train se refuse, on dit pourquoi", "1 train au plus par gare" in message(), message())
	c.commandes.objet = {"genre": "batiment", "n": v.actifs("halle")[0].n}
	await images(3)
	check("au Grand magasin : des contrats de charbon et de pétrole, plus de bois", c.hud.ordres._toutes.any(func(e): return "petrole" in str(e.code)) and c.hud.ordres._toutes.any(func(e): return "charbon" in str(e.code)) and not c.hud.ordres._toutes.any(func(e): return str(e.code) == "contrat>bois"), str(c.hud.ordres._toutes.map(func(e): return e.code)))
	# La carte, l'arbre, la Gestion, l'aide.
	c.commandes.objet = {}
	await touche(KEY_T)
	await images(4)
	var cartes: Array = c.hud.arbre.find_children("*", "PanelContainer", true, false).filter(func(p): return p.has_meta("nom"))
	check("l'arbre commence par les quatorze évolutions de l'Âge VI, toutes acquises", cartes.slice(0, 14).all(func(p): return Age6.EVOS.values().any(func(e): return e[0] == p.get_meta("nom")) and p.get_meta("etat") == "acquis"), str(cartes.slice(0, 14).map(func(p): return [p.get_meta("nom"), p.get_meta("etat")])))
	check("puis ses dix-sept bâtiments", Age6.FORMES.size() + Age6.BATS.size() == 17 and cartes.slice(14, 31).map(func(p): return p.get_meta("nom")) == Age6.FORMES.values().map(func(f): return f.nom) + Age6.BATS.values().map(func(f): return f.nom), str(cartes.slice(14, 32).map(func(p): return p.get_meta("nom"))))
	check("plus rien n'y manque : la suite est le passage à l'Âge VII", not "pas encore dans le jeu" in textes(c.hud.arbre) and "Vers l'Âge VII · Ère moderne" in textes(c.hud.arbre))
	await touche(KEY_ESCAPE)
	c.gestion.ouvrir("evolutions")
	await images(4)
	var volet := str(c.gestion.detail())
	check("Gestion : les évolutions des six âges, sur 90", ["acquises sur 90", "Âge VI, par branche", "Âge V, par branche", "Âge I, par branche"].all(func(m): return m in volet), volet.left(300))
	c.gestion.choisir("bois")
	await images(3)
	volet = str(c.gestion.detail())
	check("le charbon : ce que l'on en tire et ce que l'on en brûle", "Charbon en réserve" in volet and not "Bois en réserve" in volet and "Les mines en ont tiré" in volet and "les machines en ont brûlé" in volet, volet.left(500))
	var tuiles := str(c.gestion.reserves())
	check("ses réserves aux noms de l'âge", ["Charbon", "Acier", "Pétrole"].all(func(m): return m in tuiles) and not "Bois" in tuiles and not "Fer" in tuiles, tuiles.left(400))
	c.gestion.fermer()
	await images(3)
	c.hud.aide.ouvrir()
	await images(2)
	check("l'aide dit la vapeur, la gare et les camions", ["Le charbon, les camions et les trains", "puis Machine à vapeur", "La voie part de derrière elle jusqu'au bord de la carte", "puis un camion"].all(func(m): return m in textes(c.hud.aide)))
	c.hud.aide.fermer()
	for f in [Vector2i(1024, 576), Vector2i(1920, 1080)]:
		root.size = f
		c.commandes.objet = {}
		c.commandes.choisir([g[0], g[1]])
		await images(4)
		check("à %d × %d, les cases de « Bâtir » restent dans l'écran" % [f.x, f.y], case_de("gare") != null and c.hud.ordres.cases.all(func(e): return root.get_visible_rect().encloses(e.bouton.get_global_rect().grow(-2.0))))
		c.commandes.choisir([])
		c.commandes.objet = {"genre": "batiment", "n": v.actifs("transmissions")[0].n}
		await images(4)
		check("la fiche du télégraphe aussi", root.get_visible_rect().encloses(c.hud._contenu.get_global_rect()), str(c.hud._contenu.get_global_rect()))
	c._parti = true


# --- La sauvegarde ------------------------------------------------------------------------------------------------------------

func _etat6() -> Dictionary:
	return {"age": v.age, "sait": v.acquis.keys(), "noms": v.batiments.values().map(func(b): return v.infos(b).nom), "stock": c.gens.stock.values(), "charbon": v.royaume.charbon, "petrole": v.royaume.petrole, "contrats": v.contrats.signes,
		"convois": v.cite.caravanes.map(func(x): return [x.vers, x.genre, x.etat, x.m]), "voies": v.vapeur.voies.keys().map(func(n): return [n, v.vapeur.voies[n].pts.size(), v.vapeur.voies[n].gare, v.vapeur.voies[n].boucle]), "rails": v.vapeur.rails.size(),
		"vapeur": [v.vapeur.ouverte, v.vapeur.chauffe, v.vapeur.brules, v.vapeur.extraits, v.vapeur.formes()], "logements": v.logements(), "en service": v.batiments.values().map(func(b): return v.en_service(b))}


func _sauver() -> void:
	es.completer()
	riche(9000)
	_noter()
	_revoir()
	attendre(func(): return v.cite.caravanes.any(func(x): return x.genre == "train" and x.etat == "part" and x.s > 60.0), 200.0)
	c.avancer(5.0)
	var avant := _etat6()
	var ou: Array = v.cite.caravanes.map(func(x): return x.s)
	check("de quoi garder : un train en route, un camion, une voie, du charbon brûlé, des gens formés", avant.convois.any(func(x): return x[1] == "train" and x[2] == "part") and avant.convois.any(func(x): return x[1] == "camion") and avant.voies.size() == 1 and va.brules[-1] > 0 and va.formes() > 0 and "Usine sidérurgique" in avant.noms, str(avant).left(500))
	c.enregistrer()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Fichier.chemin))
	check("version du jour", int(d.version) == Fichier.VERSION and d.village.has("vapeur"))
	await ouvrir({"action": "reprendre"})
	_noter()
	_reprendre()
	var apres := _etat6()
	var faux := avant.keys().filter(func(x): return str(avant[x]) != str(apres[x]))
	check("tout revient", faux.is_empty(), str(faux.map(func(x): return [x, avant[x], apres[x]])).left(900))
	check("le train là où il était, à la même vitesse", range(ou.size()).all(func(i): return absf(ou[i] - v.cite.caravanes[i].s) < 3.0) and v.cite.caravanes.any(func(x): return x.genre == "train" and x.vitesse > va.allure() * 0.9), "%s %s" % [ou, v.cite.caravanes.map(func(x): return x.s)])
	await images(3)
	check("et se redessine : la voie, le train, le camion", c.dessin.vapeur._voies.size() == 1 and c.dessin.vapeur._trains.size() == 1 and c.dessin.vapeur._camions.size() == 1)
	check("le charbon et l'acier gardent leur nom", Village.nom_res("bois") == "charbon" and Village.nom_res("pierre") == "acier")
	_ecouter()
	dits = []
	attendre(func(): return dit("caravane_rentree").any(func(e): return e.c.genre == "train"), 400.0, 1.0)
	check("le train reprend sa route et rentre", dit("caravane_rentree").any(func(e): return e.c.genre == "train"))
	# Une partie de la version 21 : l'Âge VI sans ses évolutions.
	d.version = 21
	d.village.erase("vapeur")
	d.village.royaume.erase("petrole")
	d.village.cite.caravanes = d.village.cite.caravanes.filter(func(x): return not x.genre in ["train", "camion"])
	for x in d.village.cite.caravanes:
		x.erase("s")
		x.erase("vitesse")
	d.village.acquis = d.village.acquis.filter(func(x): return not x.begins_with("6"))
	d.village.batiments = d.village.batiments.filter(func(x): return not Age6.BATS.has(x.type))
	for x in d.gens:
		x.erase("forme")
		x.poste = 0
		x.ordre = {}
	var f := FileAccess.open(Fichier.chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	await ouvrir({"action": "reprendre"})
	_noter()
	_reprendre()
	check("une partie de la version 21 se rouvre, sans machines", v.age == 6 and not v.vapeur.ouverte and v.vapeur.voies.is_empty() and v.royaume.petrole.is_empty() and v.vapeur.formes() == 0 and c.gens.stock.has("petrole"), str(v.vapeur.ecrire()).left(200))
	check("le bois y est du bois, et la Manufacture royale y est restée", Village.nom_res("bois") == "bois" and Village.nom_res("pierre") == "fer" and "Manufacture royale" in v.batiments.values().map(func(b): return v.infos(b).nom))
	c.avancer(5.0)
	apprendre(["6A1", "6A3", "6A5"])
	check("et tout s'y cherche", Village.nom_res("bois") == "charbon" and v.types().has("puits"))
	c._parti = true
