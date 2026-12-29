extends "res://outils/tests/test_armee4.gd"
## L'armée de l'Âge V : la manufacture d'armes et le mousquetaire, la fonderie d'artillerie et le canon mobile, la
## forteresse, les canons des pillards et leur fort à bastions. En huit parties, à lancer en même temps :
## godot --headless --path . -s res://outils/tests/test_armee5.gd --
## papiers|ateliers|mousquet|bastions|siege|canons|vue|reprendre
## Sans nom : toutes, l'une après l'autre. Écrit dans user://essai_armee5_*.json.

const CINQ := ["mousquetaire", "canon"]

var man := {}              # la manufacture d'armes


func _tout() -> void:
	var a := OS.get_cmdline_user_args()
	var parties: Array = Array(a) if not a.is_empty() else ["papiers", "ateliers", "mousquet", "bastions", "siege", "canons", "vue", "reprendre"]
	Fichier.chemin = "user://essai_armee5_%s.json" % parties[0]
	Preferences.chemin = "user://essai_armee5_%s.cfg" % parties[0]
	OS.add_logger(journal)
	for p in parties:
		print("--- ", p)
		if p != "papiers":
			await _nouveau()
			await _passe()
			await _cite()
			_tenir()
			apprendre(["3A1", "3A2", "3A4", "3D4", "3E1", "3E2"])
			await _ville()
			apprendre(["4A3", "4A4", "4C2", "4E1", "4E2"])
			if not p in ["bastions", "siege"]:   # ceux-là regardent leur fort
				chat = batir_("chateau", 30.0)
				ars = batir_("arsenal", 30.0)
			if p != "bastions":   # celui-là regarde ce que le passage change
				await _ville()
				if p in ["mousquet", "vue", "reprendre"]:
					apprendre(["5A1", "5A2", "5A3"])
					man = batir_("manufacture_armes", 30.0)
		await call("_" + p)
	check("aucune erreur de script", journal.erreurs.is_empty(), str(journal.erreurs).left(300))
	OS.remove_logger(journal)
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


## Un canonnier tout prêt.
func canonnier(q: Vector2):
	var x = pillard(q)
	x.canon = true
	x.sortie = q
	return x


## Entre les deux plus proches : l'écart de côté, ou d'avant en arrière s'ils sont l'un derrière l'autre.
func au_large(l: Array) -> float:
	var out := INF
	for a in l:
		for b in l:
			if a != b:
				var u := Vector2(sin(b.cap), cos(b.cap))
				var d: Vector2 = b.pos - a.pos
				out = minf(out, INF if absf(d.dot(u)) >= 4.5 else absf(d.cross(u)))
	return out


## Un endroit libre à tant de mètres de ce bâtiment, du côté du large.
func a_(b: Dictionary, m: float) -> Vector2:
	var z_: int = c.monde.zone(c.monde.site + Vector2(0, 9))
	var large: Vector2 = (b.pos - c.monde.site).normalized() if b.n > 0 else Vector2.RIGHT
	for i in 32:
		var u: Vector2 = large.rotated((i + 1) / 2 * 0.2 * (1 if i % 2 == 0 else -1))
		var q: Vector2 = c.monde.point_libre(b.pos + u * m, z_)
		if q != Vector2.INF and absf(q.distance_to(b.pos) - m) < 2.0:
			return q
	return Vector2.INF


# --- Le document ----------------------------------------------------------------------------------------------

func _papiers() -> void:
	var cinq := FileAccess.get_file_as_string(ARBRE).get_slice("## Âge V :", 1).get_slice("\n## ", 0)
	check("le document nomme les armes à feu, l'artillerie et les bastions", ["| E1 | Armes à feu | Manufacture d'armes |", "| E2 | Artillerie | Fonderie d'artillerie |", "| E3 | Fortification bastionnée ★ | Hôtel de ville | E2 |", "| Manufacture d'armes | neuf | A3 |"].all(func(x): return cinq.contains(x)))
	check("deux soldats de plus, chacun son bâtiment et son évolution", Age5.SOLDATS.keys() == CINQ and CINQ.map(func(s): return [Age2.COMMANDES[s].lieu, Age2.COMMANDES[s].demande]) == [["manufacture_armes", "5E1"], ["arsenal", "5E2"]])
	var mo: Dictionary = Age5.SOLDATS.mousquetaire
	var ar: Dictionary = Age4.SOLDATS.arbaletrier
	check("le mousquetaire : 2 fois les dégâts d'un arbalétrier, au même rythme, à la même portée", mo.degats == 2.0 * ar.degats and mo.coup_s == ar.coup_s and mo.portee == ar.portee and mo.armure == ar.armure and "2 fois les dégâts d'un arbalétrier" in cinq)
	var ca: Dictionary = Age5.SOLDATS.canon
	var bo: Dictionary = Age4.SOLDATS.bombarde
	check("le canon : 2 fois plus rapide que la bombarde, la même force", ca.allure == 2.0 * bo.allure and ["degats", "coup_s", "portee", "mur", "perce", "siege", "vie"].all(func(q): return ca[q] == bo[q]) and "2 fois plus rapide à déplacer que la bombarde" in cinq)
	check("la forteresse : 3 fois plus résistante", Age5.BASTION == 3.0 and "3 fois plus résistante au canon qu'un château" in cinq)
	check("leurs canons portent plus loin que le château, et moins que l'on ne voit venir", Age5.CANON_PORTEE > Age4.REGION and Age5.CANON_PORTEE < Age4.REGION * 1.5)
	check("un château tient quinze boulets, une forteresse quarante-cinq", Age5.CHATEAU_VIE / (ca.degats * ca.mur) == 15.0)
	var icones: Dictionary = load("res://bench/ui_fx.gd").ICON_PATHS
	check("chaque icône existe", (CINQ.map(func(s): return Age5.SOLDATS[s].icone) + [Age5.BATS.manufacture_armes.icone, Age5.FORMES.arsenal.icone, Age5.FORMES.chateau.icone] + ["5E1", "5E2", "5E3"].map(func(e): return Age5.EVOS[e][5])).all(func(x): return icones.has(x)))
	var A = Dessin.Armee
	var ouvrages: Array = [Age5.BATS.manufacture_armes.modele, Age5.FORMES.arsenal.modele, Age5.FORMES.chateau.modele]
	var modeles: Array = [A.CANON, A.CANON + "_TUBE", A.CANON + "_ROUE"] + ["MUR", "PORTE", "TOUR", "DONJON"].map(func(m): return A.BASTIONS + m) + ouvrages + ouvrages.map(func(m): return m + "_OS")
	check("chaque modèle existe", modeles.all(func(m): return ResourceLoader.exists(Dessin._chemin(m))), str(modeles.filter(func(m): return not ResourceLoader.exists(Dessin._chemin(m)))))
	check("chacun a sa tenue, et une autre avec les Protections", CINQ.all(func(s): return Corps.TENUES.has(s)) and Corps.RENFORTS.mousquetaire != Corps.TENUES.mousquetaire[1])
	var formes: Array = Corps.DE_BUFFLE.map(func(x): return Corps.maille_armure(x, false))
	check("les habits de buffle et de fer sont tous là", formes.all(func(m): return m.get_surface_count() > 0 and m.get_aabb().size.y > 0.8) and formes.size() == 5)
	check("personne ne porte plus de mailles à la Renaissance", Corps.RENFORTS.values().all(func(x): return Corps.REFAITS.get(x, x) in Corps.DE_BUFFLE))


# --- Les ateliers et ce qu'ils forment ----------------------------------------------------------------------------

func _ateliers() -> void:
	riche(5000)
	check("au début de l'âge, ce sont toujours l'arsenal et le château fort", v.infos(ars).nom == "Arsenal" and v.infos(chat).nom == "Château fort", "%s %s" % [v.infos(ars).nom, v.infos(chat).nom])
	check("la manufacture d'armes attend la Production manufacturière", v.verrou("manufacture_armes") == "Demande : Production manufacturière", v.verrou("manufacture_armes"))
	check("l'Artillerie attend que l'arsenal soit une fonderie", v.empeche(ars, "5E2") == "Demande : Sciences", v.empeche(ars, "5E2"))
	check("il forme encore des bombardes", v.empeche(ars, "bombarde") == "", v.empeche(ars, "bombarde"))
	var place: Vector2 = ars.pos
	apprendre(["5A1"])
	check("les Sciences en font une Fonderie d'artillerie, au même endroit", v.infos(ars).nom == "Fonderie d'artillerie" and ars.pos == place and ars.type == "arsenal" and v.infos(ars).metier == ["Fondeur", "Fondeuse"], v.infos(ars).nom)
	check("pas de canon mobile sans l'Artillerie", v.empeche(ars, "canon") == "Demande : Artillerie", v.empeche(ars, "canon"))
	check("elle se cherche là : 600 pièces, 300 fer", v.lancer(ars, "5E2") and c.gens.stock["or"] == 4400 and c.gens.stock.pierre == 4700, "%s %s" % [v.empeche(ars, "5E2"), c.gens.stock])
	apprendre(["5A2", "5A3"])
	check("la Production manufacturière ouvre la manufacture d'armes", v.verrou("manufacture_armes") == "", v.verrou("manufacture_armes"))
	man = batir_("manufacture_armes", 30.0)
	check("elle sert, et demande la route comme les autres", v.en_service(man))
	check("pas de mousquetaire sans les Armes à feu", v.empeche(man, "mousquetaire") == "Demande : Armes à feu", v.empeche(man, "mousquetaire"))
	riche(5000)
	check("elles se cherchent là", v.lancer(man, "5E1"), v.empeche(man, "5E1"))
	attendre(func(): return v.sait("5E1") and v.sait("5E2"), 1500.0, 1.0)
	check("l'une ouvre le mousquetaire, l'autre le canon", v.empeche(man, "mousquetaire") == "" and v.empeche(ars, "canon") == "", "%s %s" % [v.empeche(man, "mousquetaire"), v.empeche(ars, "canon")])
	# De bout en bout.
	peuple(8)
	riche(3000)
	var q: Vector2 = c.monde.point_libre(man.pos + Vector2(0, 26))
	man.ralliement = {"pos": q}
	check("les prix sont pris", v.lancer(man, "mousquetaire") and v.lancer(ars, "canon") and c.gens.stock.nourriture == 2920 and c.gens.stock.bois == 2850 and c.gens.stock.pierre == 2830 and c.gens.stock["or"] == 2740, str(c.gens.stock))
	var t := attendre(func(): return c.gens.combattants().size() == 1, 90.0, 0.5)
	check("un mousquetaire en 30 s", pres(t, 30.0, 1.6) and c.gens.combattants()[0].arme == "mousquetaire", "%.0f s" % t)
	check("on le dit", message().begins_with("Mousquetaire prêt"), message())
	t += attendre(func(): return c.gens.combattants().size() == 2, 90.0, 0.5)
	check("un canon en 75 s", pres(t, 75.0, 2.6) and c.gens.combattants()[1].arme == "canon", "%.0f s" % t)
	var mo = c.gens.combattants()[0]
	attendre(func(): return mo.etat == "repos", 60.0)
	check("il va où l'on a dit", mo.pos.distance_to(q) < 2.0, "%.1f" % mo.pos.distance_to(q))
	check("les Protections lui servent, pas au canon", pres(v.vie_max(mo) / 40.0, 1.5 * v.vie_max(c.gens.combattants()[1]) / 120.0, 0.02), "%d %d" % [v.vie_max(mo), v.vie_max(c.gens.combattants()[1])])
	var z_ = v.zones
	var tenant = c.gens.gens.filter(func(p): return p.arme == "")[0]
	tenant.poste = man.n
	check("elle emploie six armuriers des quartiers", z_.places(man) == 6 and z_.metier(tenant) == ("Armurière" if tenant.femme else "Armurier"), "%d %s" % [z_.places(man), z_.metier(tenant)])
	tenant.poste = ars.n
	check("la fonderie d'artillerie, des fondeurs", z_.metier(tenant) == ("Fondeuse" if tenant.femme else "Fondeur"), z_.metier(tenant))
	tenant.poste = 0
	# Deux fois plus vite que la bombarde, à l'allure d'un marcheur.
	var trois := lever([[1, "canon"], [1, "bombarde"], [1, "lourd"]], c.monde.site + Vector2(0, 16))
	var ou := plaine()
	var temps := []
	for p in trois:
		p.pos = ou
		c.gens.aller([p], ou + Vector2(18, 0))
		temps.append(attendre(func(): return p.etat == "repos", 90.0, 0.1))
		renvoyer([p])   # il ne gêne pas le suivant
	check("le canon va deux fois plus vite que la bombarde", pres(temps[1] / temps[0], 2.0, 0.25), str(temps))
	check("il suit une infanterie en marche", temps[0] <= temps[2] * 1.05, str(temps))
	# La forteresse.
	check("la Fortification bastionnée se cherche à l'hôtel de ville, après l'Artillerie", v.empeche(v.batiments[0], "5E3") == "", v.empeche(v.batiments[0], "5E3"))
	place = chat.pos
	apprendre(["5E3"])
	check("le château fort devient Forteresse bastionnée, au même endroit", v.infos(chat).nom == "Forteresse bastionnée" and chat.pos == place and v.en_service(chat), v.infos(chat).nom)
	riche(3000)
	check("on y forme toujours arbalétriers et chevaliers", v.empeche(chat, "arbaletrier") == "" and v.empeche(chat, "chevalier") == "", "%s %s" % [v.empeche(chat, "arbaletrier"), v.empeche(chat, "chevalier")])
	check("les cinquante places y sont", ch.places(chat) == 50)
	await images(3)
	check("à l'écran aussi", "AGE05_FORTERESSE" in modele(chat).resource_path and "AGE05_FONDERIE_ARTILLERIE" in modele(ars).resource_path and "AGE05_MANUFACTURE_ARMES" in modele(man).resource_path, modele(chat).resource_path)


# --- Le mousquet ------------------------------------------------------------------------------------------------------

func _mousquet() -> void:
	apprendre(["5E1"])
	var ou := plaine()
	var perte := func(arme: String, armure: bool) -> float:
		var x = pillard(ou, armure)
		x.vie = 1000.0
		var p = lever([[1, arme]], ou)[0]
		p.pos = ou + Vector2(9, 0)
		k.tirs.clear()
		c.gens.attaquer([p], x)
		attendre(func(): return x.vie < 1000.0, 12.0, 0.05)
		var n: float = 1000.0 - x.vie
		renvoyer([p])
		sans_pillards()
		return n
	var force: float = v.degats()
	var nu: float = perte.call("mousquetaire", false)
	var fer: float = perte.call("mousquetaire", true)
	check("une balle : 12 dégâts, 24 sur une armure", pres(nu, 12.0 * force, 0.1) and pres(fer, 24.0 * force, 0.1), "%.1f %.1f" % [nu, fer])
	check("deux fois l'arbalétrier, dans les deux cas", pres(nu, 2.0 * perte.call("arbaletrier", false), 0.1) and pres(fer, 2.0 * perte.call("arbaletrier", true), 0.1))
	# Trente secondes de tir : le rythme, et un coup de feu dit à chaque balle.
	dits = []
	var x = pillard(ou, true)
	x.vie = 100000.0
	var p = lever([[1, "mousquetaire"]], ou)[0]
	p.pos = ou + Vector2(9, 0)
	p.vie = 100000.0
	c.gens.attaquer([p], x)
	attendre(func(): return x.vie < 100000.0, 12.0, 0.05)
	dits = []
	var avant: float = x.vie
	c.avancer(22.0)
	var coups := dit("coup_de_feu").size()
	check("un coup toutes les 2,2 s, chacun dans sa fumée", absi(coups - 10) <= 1 and dit("coup_de_feu").all(func(e): return e.objet == "balle"), str(coups))
	check("et chaque balle compte", absf((avant - x.vie) / (24.0 * force) - coups) <= 1.1, "%.1f pour %d" % [(avant - x.vie) / (24.0 * force), coups])
	renvoyer([p])
	sans_pillards()
	# Il défend son poste, et tire de plus loin qu'une fronde.
	p = lever([[1, "mousquetaire"]], ou)[0]
	p.pos = ou
	x = pillard(ou + Vector2(float(Age5.SOLDATS.mousquetaire.portee) * v.portee() - 2.0, 0))
	k.guetter(p)
	check("il tire de lui-même sur qui approche à sa portée", p.ordre.get("type", "") == "attaquer", str(p.ordre))
	renvoyer([p])
	sans_pillards()
	# Un canon ne vise personne.
	var b = lever([[1, "canon"]], ou)[0]
	x = pillard(b.pos + Vector2(8, 0))
	k.guetter(b)
	c.gens.attaquer([b], x)
	check("un canon ne tire sur personne, même si on le lui demande", b.ordre.get("type", "") != "attaquer", str(b.ordre))
	renvoyer([b])
	sans_pillards()


# --- Le fort à bastions ----------------------------------------------------------------------------------------------------

func _bastions() -> void:
	var q: Vector2 = r.pos
	var sens: Vector2i = r.sens
	check("à l'Âge IV, leur fort est de pierre, sans bastion", r.debout() and r.pierre and not r.bastion and r.coup_s() == Age3.GARDE_COUP_S)
	k.attaquer()
	check("et leurs raids n'ont pas de canon", k.canons(20) == 0 and k.pillards.all(func(x): return not x.canon))
	sans_pillards()
	r.frapper(porte(), 99999.0, true)
	k.toucher(r.gardes()[0], 9999.0, null)
	dits = []
	k.dans = 5.0
	await _passer_et_regarder()
	check("à l'Âge V, il est refait avec des bastions au même endroit", r.debout() and r.pierre and r.bastion and r.pos == q and r.sens == sens and dit("repaire_refait").size() == 1)
	check("entier : 41 pièces neuves, douze gardes en armure", r.pieces.size() == 41 and r.pieces.values().all(func(m): return m.vie == Repaire.plein(m)) and r.gardes().size() == Age3.GARDES and r.gardes().all(func(x): return x.armure) and ferme(), "%d %d" % [r.pieces.size(), r.gardes().size()])
	check("quatre jours de répit au moins", k.dans >= 3.9 * JOUR, "%.1f j" % (k.dans / JOUR))
	check("la fenêtre du passage le dit", ["Le fort des pillards", "bastions", "canons", "Fortification bastionnée"].all(func(m): return m in _fenetre_dite), _fenetre_dite.left(600))
	# Ce que ses murs laissent passer.
	var m := porte()
	r.frapper(m, 120.0)
	var coup: float = Repaire.plein(m) - m.vie
	r.frapper(m, 120.0, true)
	check("un boulet y fait trois fois moins, un coup toujours quatre fois moins", pres(coup, 30.0) and pres(Repaire.plein(m) - m.vie - coup, 40.0), "%.0f %.0f" % [coup, Repaire.plein(m) - m.vie - coup])
	# Ses gardes ont des arquebuses.
	var garde = r.gardes()[0]
	var p = lever([[1, "lourd"]], devant(20.0))[0]
	p.vie = 100000.0
	var ici: Vector2 = c.monde.point_libre(garde.pos + Vector2(r.sens) * 12.0, c.monde.zone(r.devant()))
	dits = []
	var avant: float = p.vie
	for i in 600:
		p.pos = ici
		c.avancer(0.05)
	var balles := dit("coup_de_feu")
	check("ils tirent des balles, deux fois plus fortes que leurs flèches", balles.size() > 5 and balles.all(func(e): return e.objet == "balle" and pres(e.degats, k.DEGATS * 2.0)), "%d %s" % [balles.size(), str(balles.slice(0, 1)).left(200)])
	var par_garde := {}
	for e in balles:
		par_garde[e.par] = par_garde.get(e.par, 0) + 1
	check("et deux fois moins souvent : une toutes les 3 s au plus", r.coup_s() == 3.0 and par_garde.values().max() <= 11, str(par_garde))
	check("elles touchent", p.vie < avant, "%.0f" % (avant - p.vie))
	renvoyer([p])
	# Détruit à l'Âge IV, il revient aussi.
	r.frapper(r.pieces[1], 999999.0)
	k.pillards.clear()
	check("on peut le détruire", r.detruit and not r.debout())
	dits = []
	check("une cité qui l'avait détruit le voit revenir, à bastions", r.fortifier() and r.debout() and r.bastion and dit("repaire").size() == 1 and r.gardes().size() == Age3.GARDES)
	await images(4)
	var ar = c.dessin.armee
	check("il est dessiné avec ses bastions", ar._pieces.size() == r.pieces.size() and (ar._pieces[1] as MeshInstance3D).mesh == c.dessin._maille(Dessin.Armee.BASTIONS + "DONJON"))
	check("les gardes tiennent leur arquebuse", r.gardes().all(func(x): return c.dessin._pillards[x.n]._tenu == "mousquet"), str(r.gardes().map(func(x): return c.dessin._pillards[x.n]._tenu)))


# --- L'assaut -----------------------------------------------------------------------------------------------------------------

func _siege() -> void:
	apprendre(["5A1", "5A2", "5A3", "5E1", "5E2"])
	riche(3000)
	peuple(8)
	for x in r.gardes():   # d'abord les coups seuls
		k.pillards.erase(x)
	r._releve = -1e9
	var pt := porte()
	var force: float = v.degats()
	var par_minute := func(quoi: String) -> float:
		pt.vie = Repaire.plein(pt)
		var p = lever([[1, quoi]], devant(30.0))[0]
		c.gens.assaillir([p], pt.n)
		attendre(func(): return pt.vie < Repaire.plein(pt), 90.0, 0.1)
		c.avancer(0.05)
		var avant: float = pt.vie
		c.avancer(15.0)
		var out: float = (avant - pt.vie) * 4.0
		renvoyer([p])
		k.tirs.clear()
		return out
	var bo: float = par_minute.call("bombarde")
	var ca: float = par_minute.call("canon")
	check("contre un bastion, le canon et la bombarde font la même chose : le tiers d'un boulet", pres(ca, 2400.0 * force / 3.0, 60.0) and pres(bo, ca, 60.0), "%.0f %.0f" % [bo, ca])
	var mo: float = par_minute.call("mousquetaire")
	check("un mousquet n'y fait presque rien", mo < ca * 0.12, "%.0f" % mo)
	pt.vie = Repaire.plein(pt)
	for x in 99:
		if r.gardes().size() < Age3.GARDES:
			r._poster(x)
	r._releve = 0.0
	var l := lever([[8, "lourd"], [6, "chevalier"], [10, "mousquetaire"], [4, "canon"]], devant(40.0))
	dits = []
	c.gens.assaillir(l, r.mur_pres(devant(30.0)).n)
	var can: Array = l.filter(func(p): return p.arme == "canon")
	attendre(func(): return can.all(func(p): return k.en_batterie(p)) and au_large(can) > 2.4, 40.0)
	var serre := au_large(can)
	check("tous les quatre tirent en même temps", can.all(func(p): return k.en_batterie(p)))
	var t := attendre(func(): return not r.debout() or debout_(l) == 0, 500.0, 0.2)
	check("quatre canons et vingt-quatre soldats prennent le fort", not r.debout() and r.detruit and dit("repaire_detruit").size() == 1, "%.0f s, %d debout" % [t, debout_(l)])
	check("vos canons se rangent côte à côte pour tirer", serre > 2.4, "%.2f m" % serre)
	check("les canons sont restés loin", vivants(l).filter(func(p): return p.arme == "canon").all(func(p): return p.pos.distance_to(r.pos) > 14.0))
	attendre(func(): return k.pillards.is_empty(), 200.0)
	k.dans = 1.0
	c.avancer(JOUR * 2.0)
	check("deux jours, et pas un raid", dit("raid").is_empty() and k.pillards.is_empty())


# --- Les canons des pillards, le château et la forteresse -------------------------------------------------------------------

func _canons() -> void:
	riche(3000)
	peuple(10)
	var o := JOUR
	check("un canon pour huit pillards, au moins un", [1, 7, 8, 15, 16, 30].map(func(n): return k.canons(n)) == [1, 1, 1, 1, 2, 3])
	k.attaquer(17)
	var l: Array = k.pillards.filter(func(y): return not y.garde)
	check("un raid de 17 en amène deux", l.filter(func(y): return y.canon).size() == 2)
	check("l'alerte le dit", ", avec 2 canons" in message(), message())
	l = l.filter(func(y): return y.canon)
	attendre(func(): return l.all(func(y): return y.fait == "canonne"), 200.0)
	c.avancer(4.0)
	check("leurs canons aussi se rangent côte à côte", l.all(func(y): return y.fait == "canonne") and au_large(l) > 2.4, "%.2f m" % au_large(l))
	l[1].pos = l[0].pos - (chat.pos - l[0].pos).normalized() * 0.5   # presque l'un dans l'autre
	c.avancer(4.0)
	check("même arrivés l'un derrière l'autre", l.all(func(y): return y.fait == "canonne") and au_large(l) > 2.4, "%.2f m" % au_large(l))
	chat.erase("pv")
	sans_pillards()
	# Il s'arrête hors de portée du château, et tire.
	var loin := a_(chat, 70.0)
	check("un endroit d'où venir", loin != Vector2.INF)
	var x = canonnier(loin)
	dits = []
	var t := attendre(func(): return x.fait == "canonne", 120.0, 0.1)
	var d: float = x.pos.distance_to(chat.pos)
	check("il s'arrête à moins de 50 m du château, à plus de 45", t < 120.0 and d <= Age5.CANON_PORTEE and d > Age4.REGION, "%.1f m" % d)
	check("on sait ce qu'il fait", k.activite(x) == "Bombarde le château", k.activite(x))
	attendre(func(): return chat.has("pv"), 30.0, 0.1)
	check("un boulet : 200 de ses 3 000 points", pres(chat.get("pv", 0.0), 2800.0) and k.mur_plein(chat) == 3000.0, str(chat.get("pv", 0.0)))
	check("les tireurs du château ne l'atteignent pas", x.vie == x.plein() and k.tirs.all(func(y): return y.objet == "boulet"))
	var tirs := dit("canon").size()
	c.avancer(20.0)
	check("un coup toutes les 5 s", absi(dit("canon").size() - tirs - 4) <= 1, str(dit("canon").size() - tirs))
	check("on prévient une fois : d'où il tire, et quoi faire", "hors de portée" in message() and "canons" in message(), message())
	# Le raid fini, on relève ce qui tient encore.
	k.toucher(x, 99999.0, null)
	c.avancer(1.0)
	check("mort, il ne tire plus ; le château est relevé", not chat.has("pv") and k.pillards.filter(func(y): return not y.garde).is_empty(), str(chat.get("pv", "")))
	# Quinze boulets, et il tombe.
	k.dans = 1e9
	var gens_: Array = c.gens.gens.filter(func(p): return p.arme == "").slice(0, 6)
	c.gens.abriter(gens_, chat)
	attendre(func(): return ch.abrites(chat).size() == 6, 120.0)
	riche(3000)
	for i in 4:
		v.lancer(chat, "chevalier")
	var or_: int = c.gens.stock["or"]
	var voulus: int = chat.file.size()
	x = canonnier(a_(chat, 49.0))
	x.vie = 1e9
	dits = []
	attendre(func(): return not chat.fini, 200.0, 0.1)
	check("quinze boulets l'ouvrent", dit("boulet").size() == 15 and not chat.fini and chat.fait == 0.5 and dit("chateau_tombe").size() == 1 and not chat.has("pv"), "%d %s" % [dit("boulet").size(), chat.fait])
	check("tous ceux qui s'abritaient sont dehors", ch.abrites(chat).is_empty() and gens_.all(func(p): return p in c.gens.gens and not p.dedans()))
	var faits: int = c.gens.combattants().filter(func(p): return p.arme == "chevalier").size()
	check("les chevaliers qui attendaient sont rendus", chat.file.is_empty() and faits >= 1 and faits < voulus and c.gens.stock["or"] == or_ + 75 * (voulus - faits), "%d faits sur %d, %d %d" % [faits, voulus, c.gens.stock["or"], or_])
	check("on le dit, et comment le relever", "en ruine" in message() and "rien n'est à repayer" in message(), message())
	check("en ruine, il ne sert plus", not v.en_service(chat) and ch.vise(x.pos).is_empty())
	c.avancer(2.0)
	check("le canonnier va piller comme les autres", x.fait != "canonne" and x.etat == "vient", "%s %s" % [x.etat, x.fait])
	sans_pillards()
	var avant: Dictionary = c.gens.stock.duplicate()
	for p in gens_:
		p.pos = c.monde.point_libre(chat.pos + Vector2(0, 14))
	c.gens.employer(gens_, chat)
	t = attendre(func(): return chat.fini, 400.0, 0.5)
	check("on finit de le rebâtir, sans rien repayer", chat.fini and v.en_service(chat) and ["bois", "pierre"].all(func(n): return c.gens.stock[n] >= avant[n]), "%.0f s, %s → %s" % [t, avant, c.gens.stock])
	# En forteresse, trois fois plus.
	apprendre(["5E3"])
	x = canonnier(a_(chat, 49.0))
	x.vie = 1e9
	dits = []
	attendre(func(): return chat.has("pv"), 30.0, 0.1)
	check("une forteresse perd trois fois moins", pres(3000.0 - chat.get("pv", 0.0), 200.0 / 3.0, 0.2), str(chat.get("pv", 0.0)))
	check("on sait ce qu'il vise", k.activite(x) == "Bombarde la forteresse", k.activite(x))
	attendre(func(): return not chat.fini, 400.0, 0.1)
	check("quarante-cinq boulets", absi(dit("boulet").size() - 45) <= 1, str(dit("boulet").size()))
	check("elle a son nom dans le message", message().begins_with("La forteresse est en ruine"), message())
	sans_pillards()
	v.batir(chat, 1, 10000.0)
	# Sans château, ils pillent ; une ville fermée, ils percent son mur de loin.
	v.retirer(chat)
	x = canonnier(a_(v.batiments[0], 40.0))
	c.avancer(1.0)
	check("sans château, un canonnier va aux réserves, même près de l'hôtel de ville", x.fait == "marche" and x.mur == 0, x.fait)
	x.etat = "vient"
	dits = []
	attendre(func(): return x.etat != "vient", 60.0)
	check("il ne tire pas sur l'hôtel de ville", dit("canon").is_empty() and not v.batiments[0].has("pv") and x.etat in ["pille", "part"], "%d %s" % [dit("canon").size(), x.etat])
	sans_pillards()
	var mur: Dictionary = v.fonder("palissade", endroit("palissade", c.monde.site, 24.0))
	check("une longueur de rempart", not mur.is_empty(), v.verrou("palissade"))
	v.batir(mur, 1, 10000.0)
	var plein: float = k.mur_plein(mur)
	x = canonnier(a_(mur, 30.0))
	x.mur = mur.n
	x.temps = 0.0
	dits = []
	k._canonner(x, mur, 5.0)
	c.gens.arreter([])
	attendre(func(): return mur.has("pv") or not v.batiments.has(mur.n), 6.0, 0.05)
	check("un boulet sur le rempart : 200 points", dit("boulet").size() == 1 and (not v.batiments.has(mur.n) if plein <= 200.0 else pres(plein - mur.get("pv", 0.0), 200.0)), "%s sur %.0f" % [mur.get("pv", "tombé"), plein])
	check("un jour compte toujours", o == JOUR)
	sans_pillards()


# --- Ce que l'on voit et ce que l'on touche ---------------------------------------------------------------------------------

func _vue() -> void:
	apprendre(["5E1", "5E2"])
	peuple(8)
	rassembler()
	riche(3000)
	var ord = c.hud.ordres
	await images(4)
	await _choisir_bat(man)
	check("la manufacture propose son mousquetaire", case_de("mousquetaire") != null and case_de("canon") == null, str(ord.cases.map(func(x): return x.code)))
	check("son aide dit ce qu'il fait et ce qu'il coûte", "arbalétrier" in ord._aide(man, "mousquetaire") and "60" in ord._aide(man, "mousquetaire"), ord._aide(man, "mousquetaire"))
	await appuyer(case_de("mousquetaire"))
	check("un clic en forme un", man.file.any(func(e): return e.quoi == "mousquetaire"), "%s %s %s" % [man.file, v.empeche(man, "mousquetaire"), message()])
	var q: Vector2 = c.monde.point_libre(man.pos + Vector2(4, 20))
	voir(q, 50.0)
	await images(3)
	await clic(ecran(q), MOUSE_BUTTON_RIGHT)
	check("un clic droit : là où ils iront", man.ralliement.get("pos", Vector2.INF) != Vector2.INF, str(man.ralliement))
	await _choisir_bat(ars)
	check("la fonderie propose la bombarde et le canon", case_de("bombarde") != null and case_de("canon") != null)
	check("elle s'appelle Fonderie d'artillerie", c.hud._titre.text == "Fonderie d'artillerie", c.hud._titre.text)
	# Leurs corps et leurs armes.
	var l := lever([[1, "mousquetaire"], [1, "canon"], [1, "bombarde"], [1, "lourd"]], devant(56.0))
	await images(4)
	check("sa fiche les compte", "1 bombarde" in c.hud._etat_batiment(ars) and "1 canon" in c.hud._etat_batiment(ars), c.hud._etat_batiment(ars))
	var f: Array = l.map(func(p): return c.dessin._figures[p.n])
	check("mousquet et pique en main", f[0]._tenu == "mousquet" and f[3]._tenu == "pique", str(f.map(func(x): return x._tenu)))
	check("le mousquetaire garde son feutre sous la cuirasse ; le fantassin a un morion, le canonnier son tablier", f[0]._armure.mesh == Corps.maille_armure("mousquetaire_fer", l[0].femme) and f[3]._armure.mesh == Corps.maille_armure("cuirasse", l[3].femme) and f[1]._armure.mesh == Corps.maille_armure("canonnier", l[1].femme))
	var ar = c.dessin.armee
	check("le canon a son affût et ses deux roues, la bombarde les siens", ar._machines.has(l[1].n) and ar._machines[l[1].n].has("affut") and ar._machines[l[1].n].roues.size() == 2 and ar._machines[l[2].n].has("tube"))
	var z0: float = ar._machines[l[1].n].noeud.position.z
	ar.tirer(l[1])
	await images(2)
	check("quand il tire, il recule tout entier", ar._machines[l[1].n].recul > 0.0 and not is_equal_approx(ar._machines[l[1].n].affut.position.z + ar._machines[l[1].n].noeud.position.z, z0 + Dessin.Armee.ESSIEU_C), str([z0, ar._machines[l[1].n].noeud.position]))
	var enfants: int = ar.get_child_count()
	k.tirer({"de": l[0].pos, "p": l[3].n, "t": 0.0, "duree": 0.4, "objet": "balle", "degats": 0.0, "par": l[0].n})
	check("un coup de feu fait sa fumée", ar.get_child_count() > enfants, "%d %d" % [enfants, ar.get_child_count()])
	k.tirs.clear()
	# Les canonniers des pillards.
	k.attaquer(8)
	await images(4)
	var x: Object = k.pillards.filter(func(y): return y.canon)[0]
	check("l'alerte annonce un canon", ", avec un canon" in message(), message())
	check("le canon est dessiné devant son servant", ar._machines.has(-x.n))
	c.commandes.choisir([])
	c.commandes.objet = {"genre": "pillard", "n": x.n}
	await images(3)
	check("sa fiche : un canonnier", c.hud._titre.text.begins_with("Canonnier"), c.hud._titre.text)
	c.commandes.choisir([l[0]])
	c.commandes.agir({"genre": "pillard", "n": x.n})
	check("un clic droit sur lui : on l'attaque", l[0].ordre.get("type", "") == "attaquer" and int(l[0].ordre.r) == x.n, str(l[0].ordre))
	k.toucher(x, 99999.0, null)
	await images(3)
	check("tombé, son canon ne suit plus personne", not ar._machines.has(-x.n))
	sans_pillards()
	# La forteresse.
	apprendre(["5E3"])
	await images(3)
	await _choisir_bat(chat)
	check("la fiche de la forteresse", c.hud._titre.text == "Forteresse bastionnée" and "0 personne sur 50" in c.hud._etat_batiment(chat), c.hud._titre.text)
	c.commandes.choisir([g[0], g[1]])
	voir(chat.pos, 70.0)
	await images(3)
	bouger(ecran(chat.pos, 4.0))
	await images(3)
	check("le pointeur dit « à la forteresse »", c.commandes.intention() == "S'abriter à la forteresse : 50 places", c.commandes.intention())
	ch._tomber(chat)
	await images(4)
	check("en ruine : ses murs ouverts se voient", "AGE05_FORTERESSE_OS" in modele(chat).resource_path, modele(chat).resource_path)
	check("on le dit", message().begins_with("La forteresse est en ruine"), message())
	v.batir(chat, 1, 10000.0)
	await images(3)
	check("relevée, on la revoit entière", not "_OS." in modele(chat).resource_path, modele(chat).resource_path)
	# Leur fort.
	var pt := porte()
	c.commandes.choisir([l[3]])
	voir(pt.pos, 34.0)
	await images(3)
	bouger(ecran(pt.pos, 3.0))
	await images(3)
	check("sans canon ni bombarde, le pointeur prévient", c.commandes.intention() == "Abattre la porte : très long sans canon", c.commandes.intention())
	c.commandes.choisir([l[1], l[3]])
	await images(3)
	check("avec un canon, non", c.commandes.intention() == "Abattre la porte", c.commandes.intention())
	# L'arbre, l'aide.
	c.commandes.choisir([])
	c.hud.aide.ouvrir()
	await images(3)
	var aide := textes(c.hud.aide)
	check("l'aide parle des canons des pillards et de la forteresse", "Canons des pillards" in aide and "la forteresse" in aide and "canon mobile" in aide, aide.right(700))
	await touche(KEY_ESCAPE)
	await touche(KEY_T)
	await images(4)
	var dit_ := textes(c.hud.arbre)
	check("l'arbre a la branche Armes de l'Âge V", ["Armes à feu", "Artillerie", "Fortification bastionnée"].all(func(m): return m in dit_), dit_.left(300))
	await touche(KEY_ESCAPE)


# --- Sauver et reprendre ------------------------------------------------------------------------------------------------------

func _etat5() -> Dictionary:
	return _etat4().merged({
		"bastion": [r.bastion, r.pierre],
		"canonniers": k.pillards.filter(func(x): return not x.garde).map(func(x): return [x.n, x.canon, x.armure, x.etat, x.pos]),
		"chateau": [v.batiments[chat.n].fini, float(v.batiments[chat.n].get("pv", -1.0))],
	})


func _reprendre() -> void:
	apprendre(["5E1", "5E2"])
	riche(3000)
	peuple(8)
	var l := lever([[3, "mousquetaire"], [2, "canon"]], devant(34.0))
	c.gens.assaillir(l, porte().n)
	var x = canonnier(a_(chat, 49.0))
	x.vie = 1e6
	pillard(x.pos + Vector2(2, 2), true)
	k.bilan.nb = 10
	attendre(func(): return chat.has("pv") and porte().vie < Repaire.plein(porte()), 200.0, 0.1)
	check("leur canon frappe le château, les vôtres leur fort", chat.has("pv") and porte().vie < Repaire.plein(porte()), "%s" % chat.get("pv", ""))
	k.tirs.clear()
	c.enregistrer()
	var avant := _etat5()
	await _rouvrir()
	var apres := _etat5()
	for quoi in avant:
		check("repris : " + quoi, _pareil(avant[quoi], apres[quoi]), "%s\n%s" % [str(avant[quoi]).left(300), str(apres[quoi]).left(300)])
	await images(4)
	check("le fort est redessiné avec ses bastions", (c.dessin.armee._pieces[1] as MeshInstance3D).mesh == c.dessin._maille(Dessin.Armee.BASTIONS + "DONJON"))
	chat = v.batiments[chat.n]
	var pv: float = chat.pv
	attendre(func(): return chat.get("pv", 0.0) < pv, 30.0, 0.1)
	check("le canonnier reprend son tir", pres(pv - chat.get("pv", 0.0), 200.0, 1.0), "%.0f → %.0f" % [pv, chat.get("pv", 0.0)])
	sans_pillards()
	chat.erase("pv")
	# En ruine, puis reprise.
	ch._tomber(chat)
	c.enregistrer()
	await _rouvrir()
	chat = v.batiments[chat.n]
	check("un château en ruine le reste", not chat.fini and pres(chat.fait, 0.5) and not v.en_service(chat), str(chat.fait))
	v.batir(chat, 1, 10000.0)
	check("et se relève", chat.fini and v.en_service(chat))
	# Une ville d'avant l'armée de l'Âge V : leur fort de pierre reçoit ses bastions.
	c.enregistrer()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Fichier.chemin))
	check("version du jour", int(d.version) == Fichier.VERSION and Fichier.VERSION >= 23, str(d.version))
	d["version"] = 17
	d.combat.repaire.erase("bastion")
	for e in d.combat.get("pillards", []):
		e.erase("canon")
	d["gens"] = d.gens.filter(func(p): return not str(p).contains("mousquetaire") and not str(p).contains("canon"))
	var f := FileAccess.open(Fichier.chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	await _rouvrir()
	check("une ville d'avant voit leur fort refait", r.bastion and r.pierre and r.debout() and r.pieces.size() == 41 and r.gardes().size() == Age3.GARDES and ferme() and k.dans > 0.0, "%s %d %d" % [r.bastion, r.pieces.size(), r.gardes().size()])
	check("et on le lui dit", "bastions" in message(), message())
	c.enregistrer()
	await _rouvrir()
	check("une seule fois", dit("repaire_refait").is_empty() and r.bastion)
