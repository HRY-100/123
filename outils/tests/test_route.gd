extends "res://outils/tests/test_village.gd"
## Dès l'Âge I, un bâtiment qu'aucune route ne relie à la grande tente est inactif : la règle bâtiment par bâtiment, les routes
## tracées et effacées à la souris, le village de l'Âge II, les anciennes parties. En quatre parties, à lancer
## en même temps : godot --headless --path . -s res://outils/tests/test_route.gd -- inactif|trace|neolithique|reprise
## Sans nom : toutes, l'une après l'autre. Écrit dans user://essai_route_*.json.

const Commandes := preload("res://bench/ages/commandes.gd")
const Routes := preload("res://bench/ages/routes.gd")


func _tout() -> void:
	var a := OS.get_cmdline_user_args()
	var parties: Array = Array(a) if not a.is_empty() else ["inactif", "trace", "neolithique", "reprise"]
	Fichier.chemin = "user://essai_route_%s.json" % parties[0]
	Preferences.chemin = "user://essai_route.cfg"
	for p in parties:
		print("--- ", p)
		await _nouveau()
		await call("_" + p)
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


## Bâtiment terminé, loin de toute route.
func isoler(type: String, pres: Vector2, mini := 0.0) -> Dictionary:
	riche()
	for r in range(0, 80, 2):
		for k in 24:
			var q: Vector2 = v.caler(pres + Vector2.from_angle(TAU * k / 24.0) * (mini + r))
			if v.refus(type, q) == "" and not v.routes.toucherait(type, q):
				var b: Dictionary = v.fonder(type, q)
				if b.is_empty():
					check("isoler %s" % type, false, v.verrou(type))
				else:
					v.batir(b, 1, 10000.0)
				return b
	check("isoler %s : une place" % type, false)
	return {}


## Efface toutes les routes qui touchent ce bâtiment.
func couper(b: Dictionary) -> void:
	v.routes.effacer(v.routes.terrain(b, 1).filter(func(m): return v.routes.mailles.has(m)))


## La souris va de a à b, bouton gauche enfoncé.
func tirer(a: Vector2, b: Vector2) -> void:
	await rectangle(ecran(a), ecran(b))


# --- La règle ------------------------------------------------------------------------------------------

func _inactif() -> void:
	var site: Vector2 = c.monde.site
	var tente: Dictionary = v.batiments[0]
	check("au premier jour : un bout de route devant la grande tente, en service", v.routes.mailles.size() >= 3 and tente.route and v.en_service(tente) and v.logements() == 8, str(v.routes.mailles.size()))
	savoir(["A1", "A2", "A3", "A4", "B1", "B2", "B3", "C1", "C2", "C3", "D1"])
	rassembler()
	# Loger.
	var hutte := isoler("hutte", site, 20.0)
	await images(2)
	check("une hutte sans route : terminée, mais elle ne loge personne", hutte.fini and not v.en_service(hutte) and v.logements() == 8, str(v.logements()))
	check("et l'on ne peut rien y faire venir", v.empeche(hutte, "personne") == "Inactif : aucune route ne le touche", v.empeche(hutte, "personne"))
	v.routes.desservir(hutte)
	check("une route la touche : 16 places", v.en_service(hutte) and v.logements() == 16, str(v.logements()))
	couper(hutte)
	check("la route effacée : de nouveau 8", not v.en_service(hutte) and v.logements() == 8, str(v.logements()))
	# Un bout de route qui ne mène nulle part.
	var tour: Array = v.routes.terrain(hutte, 1).filter(c.monde.libre)
	tour.sort_custom(func(m, k): return c.monde.centre(m).distance_to(site) > c.monde.centre(k).distance_to(site))
	var bout: Array = tour.slice(0, 1)   # de l'autre côté
	v.routes.poser(bout)
	check("un bout de route isolé ne suffit pas", v.routes.mailles.has(bout[0]) and not v.en_service(hutte) and v.logements() == 8, str(v.logements()))
	check("et l'on dit pourquoi", v.empeche(hutte, "personne") == "Inactif : sa route ne mène pas à la grande tente", v.empeche(hutte, "personne"))
	v.routes.desservir(hutte)
	check("prolongé jusqu'à la grande tente : en service", v.en_service(hutte) and v.logements() == 16, str(v.logements()))
	var milieu: Array = v.routes.mailles.keys().filter(func(m): return not m in v.routes.terrain(hutte, 1) and not m in v.routes.terrain(tente, 1))
	v.routes.effacer(milieu)
	check("coupée au milieu : la route la touche toujours, mais elle ne sert plus", not milieu.is_empty() and v.routes.touche(hutte, v.routes.mailles) and not v.en_service(hutte), "%d" % milieu.size())
	v.routes.poser(milieu)
	check("raccordée : elle sert de nouveau", v.en_service(hutte) and v.logements() == 16)
	couper(hutte)
	# Recevoir les récoltes.
	var res := isoler("reserve", proche("arbre").pos, 4.0)
	check("une réserve sans route ne reçoit rien", v.depot(res.pos, "arbre")[0].n == 0)
	g[0].charge = 7
	g[0].porte = "arbre"
	c.commandes.choisir([g[0]])
	await voir(res.pos, 40.0)
	await clic(ecran(res.pos), MOUSE_BUTTON_RIGHT)
	c.avancer(25.0)
	check("clic droit dessus : on y va, et l'on garde sa charge", g[0].charge == 7 and message().contains("inactif, aucune route ne le touche") and g[0].pos.distance_to(res.pos) < 9.0, "%d %s %.1f" % [g[0].charge, message(), g[0].pos.distance_to(res.pos)])
	v.routes.desservir(res)
	check("reliée : le bois y va", v.depot(res.pos, "arbre")[0].n == res.n)
	# Chercher.
	riche()
	var atelier := isoler("atelier", site, 20.0)
	var code: String = Age.EVOS.keys().filter(func(e): return Age.EVOS[e][1] == "atelier" and not v.sait(e))[0]
	check("un atelier sans route : aucune recherche", not v.lancer(atelier, code) and v.empeche(atelier, code).begins_with("Inactif"), v.empeche(atelier, code))
	check("ce qui le demande reste verrouillé, et l'on dit pourquoi", "Atelier de fabrication (à relier par une route)" in v.verrou(code), v.verrou(code))
	v.routes.desservir(atelier)
	savoir(Age.EVOS[code][2])
	check("relié : la recherche part", v.verrou(code) == "" and v.lancer(atelier, code), v.empeche(atelier, code))
	c.avancer(10.0)
	var t: float = atelier.file[0].t
	couper(atelier)
	c.avancer(10.0)
	check("route effacée : elle attend une route", t > 9.0 and atelier.file[0].t == t and v.attend(atelier) == "une route", "%.1f %.1f %s" % [t, atelier.file[0].t, v.attend(atelier)])
	v.routes.desservir(atelier)
	c.avancer(10.0)
	check("route refaite : elle reprend où elle en était", absf(atelier.file[0].t - t - 10.0) < 0.6, "%.1f" % atelier.file[0].t)
	# Cultiver.
	var par := isoler("parcelles", c.monde.fertiles[0].pos)
	c.gens.employer([g[1]], par)
	c.avancer(40.0)
	check("des parcelles sans route : personne n'y travaille", par.travail == 0.0 and g[1].ordre.get("type", "") != "cultiver", "%s %s" % [par.travail, g[1].ordre])
	v.routes.desservir(par)
	c.gens.employer([g[1]], par)
	c.avancer(40.0)
	check("reliées : on les prépare", par.travail > 0.0 or par.phase != "preparer", "%s %s" % [par.travail, par.phase])
	couper(par)
	c.avancer(5.0)
	check("route effacée pendant le travail : elle s'arrête", g[1].ordre.get("type", "") != "cultiver", str(g[1].ordre))
	par.phase = "pousse"
	par.travail = 0.0
	var avant := str([par.phase, par.travail, par.grain, par.plein])
	c.avancer(60.0)
	check("et rien n'y pousse", str([par.phase, par.travail, par.grain, par.plein]) == avant, str([par.phase, par.travail, par.grain, par.plein]))
	# Élever.
	var enc := isoler("enclos", site, 22.0)
	check("un enclos sans route ne prend pas de bête", v.enclos_libre(site).is_empty())
	v.routes.desservir(enc)
	check("relié : il en prend", v.enclos_libre(site).get("n", -1) == enc.n)
	var chevre: Dictionary = c.monde.animaux.filter(func(x): return x.espece == "chevre")[0]
	v.parquer(chevre, enc)
	c.avancer(5.0)
	var dom: float = chevre.dom
	couper(enc)
	c.avancer(5.0)
	check("route effacée : la bête reste là, mais ne s'apprivoise plus", chevre.lieu == enc.n and dom > 0.0 and chevre.dom == dom, "%.2f %.2f" % [dom, chevre.dom])
	# Le passage à l'Âge II.
	v.routes.desservir(hutte)
	var gm := isoler("garde_manger", site, 16.0)
	check("condition du passage : un garde-manger sans route ne compte pas", not v.conditions()[0].rempli)
	v.routes.desservir(gm)
	v.routes.desservir(par)
	check("relié : le passage est possible", v.conditions()[0].rempli and v.pret_a_passer(), str(v.conditions()))
	couper(gm)
	check("route effacée : il attend", not v.pret_a_passer() and "garde-manger" in v.attend_passage(), v.attend_passage())
	# Tous les autres, un par un.
	var faux := []
	for type in Age.BATS:
		for d in Age.BATS[type].demande:
			if Age.EVOS.has(d):
				v.acquis[d] = true
	for type in ["grenier", "abri", "camp_peche", "ferme", "prairie", "piege"]:
		if not Age.BATS.has(type):
			continue
		var pres: Vector2 = proche("poisson").pos if type == "camp_peche" else (v.finis("ferme")[0].pos if type == "prairie" else site)
		v.routes.desservir(enc)
		var b := isoler(type, pres, 14.0 if type != "camp_peche" else 0.0)
		if b.is_empty() or v.en_service(b) or not v.empeche(b, "personne").begins_with("Inactif"):
			faux.append(type)
		v.routes.desservir(b)
		if b.is_empty() or not v.en_service(b):
			faux.append(type + " relié")
	check("abri, camp de pêche, ferme, prairie, piège : inactifs sans route, en service avec", faux.is_empty(), str(faux))
	var seule := isoler("hutte", site, 30.0)
	await touche(KEY_T)
	await images(20)
	var dits: Array = c.hud.arbre.corps.find_children("*", "Label", true, false).map(func(l): return l.text.replace("\u00a0", " "))
	check("l'arbre le dit", not v.en_service(seule) and "En service : 1 · sans route : 1" in dits, str(dits.filter(func(x): return x.begins_with("En service"))))
	await touche(KEY_ESCAPE)


# --- Tracer et effacer --------------------------------------------------------------------------------

func _trace() -> void:
	var cmd = c.commandes
	var site: Vector2 = c.monde.site
	savoir(["A1", "A2", "A3", "A4", "B1", "B2", "B3", "C1", "C2"])
	rassembler()
	riche()
	var hutte := isoler("hutte", site + Vector2(-4, 10), 16.0)
	check("terminée : le message dit qu'elle est inactive", message().contains("terminé, mais inactif car aucune route ne le touche"), message())
	cmd.objet = {"genre": "batiment", "n": hutte.n}
	await images(3)
	check("sa fiche aussi, et dit quoi faire", c.hud._contenu.find_children("*", "Label", true, false).any(func(l): return "Inactif : aucune route ne le touche" in l.text and "Tracez-en une de la grande tente jusqu'à lui" in l.text))
	check("rien à y rechercher", c.hud.ordres.cases.is_empty())
	cmd.objet = {}
	# L'outil.
	await images(2)
	check("personne de choisi : l'outil Route est allumé", cmd.choix.is_empty() and not outil(Ordres.ROUTE).disabled and c.hud.cadran.outils.size() == 7)
	await appuyer(outil(Ordres.ROUTE))
	await images(3)
	check("un clic : tracer ou effacer", cmd.pose == "route" and c.hud.ordres.cases.size() == 2 and c.hud.cadran.orbites[Ordres.ROUTE].visible and case_route("route").button_pressed)
	check("tout tient à l'écran", _recouvre() == "", _recouvre())
	await touche(KEY_ESCAPE)
	await images(2)
	check("Échap le repose", cmd.pose == "" and not c.hud.cadran.orbites[Ordres.ROUTE].visible)
	await touche(KEY_C)
	check("C le reprend", cmd.pose == "route")
	# De la route du départ à la hutte.
	await voir((hutte.pos + site + Vector2(0, 14)) * 0.5, 55.0)
	var de: Vector2 = c.monde.centre(v.routes.mailles.keys()[-1])
	var n: int = v.routes.mailles.size()
	# D'abord un bout qui part de la hutte et ne va nulle part.
	var pres: Vector2 = hutte.pos + (hutte.pos - site).normalized() * 11.0
	bouton(ecran(hutte.pos), MOUSE_BUTTON_LEFT, true)
	await bouger(ecran(pres), MOUSE_BUTTON_MASK_LEFT)
	await images(2)
	check("un bout isolé : on prévient qu'il ne mène pas à la grande tente", cmd.intention().ends_with("ne mène pas encore à la grande tente") and not "relie" in cmd.intention(), cmd.intention())
	bouton(ecran(pres), MOUSE_BUTTON_LEFT, false)
	await images(2)
	check("relâché : tracé, et la hutte reste inactive", v.routes.mailles.size() > n and not v.en_service(hutte) and "sa route ne mène pas à la grande tente" in v.empeche(hutte, "personne"), v.empeche(hutte, "personne"))
	v.routes.effacer(v.routes.mailles.keys().slice(n))
	var paye: Dictionary = c.gens.stock.duplicate()
	await bouger(ecran(de))
	bouton(ecran(de), MOUSE_BUTTON_LEFT, true)
	await bouger(ecran(hutte.pos), MOUSE_BUTTON_MASK_LEFT)
	await images(2)
	check("en tirant : la longueur, et ce que la route reliera", cmd._troncon.size() > 2 and " m de route" in cmd.intention() and "relie " + v.infos(hutte).nom in cmd.intention() and v.routes.mailles.size() == n, cmd.intention())
	check("elle se voit au sol, en vert", c.dessin.routes._voile.visible and c.dessin.routes._voile.multimesh.visible_instance_count == cmd._troncon.size())
	bouton(ecran(hutte.pos), MOUSE_BUTTON_LEFT, false)
	await images(2)
	check("relâché : la route est là, la hutte en service, sans rien payer", v.routes.mailles.size() > n and v.en_service(hutte) and v.logements() == 16 and c.gens.stock == paye, str(c.gens.stock))
	check("on le dit", message().begins_with("En service : "), message())
	check("l'outil reste en main pour la suivante", cmd.pose == "route" and cmd._trace == Vector2.INF)
	var vus := {v.routes.mailles.keys()[0]: true}
	var grandit := true
	while grandit:
		grandit = false
		for m in v.routes.mailles:
			if not vus.has(m) and [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)].any(func(d): return vus.has(m + d)):
				vus[m] = true
				grandit = true
	check("d'un seul tenant, sur du sol libre", vus.size() == v.routes.mailles.size() and v.routes.mailles.keys().all(func(m): return c.monde.libre(m)), "%d sur %d" % [vus.size(), v.routes.mailles.size()])
	# Ce que la route traverse et ne traverse pas.
	var mi: Vector2i = v.routes.mailles.keys()[-3]
	check("on ne bâtit pas sur une route", v.refus("abri", c.monde.centre(mi)) in ["Une route passe ici", "Trop près d'un autre bâtiment"] and v.refus("abri", c.monde.centre(v.routes.mailles.keys()[2])) != "", v.refus("abri", c.monde.centre(mi)))
	var loin: Vector2 = c.monde.site + Vector2(0, 90)
	var l: Array = v.routes.trace(de, proche("arbre").pos)
	check("elle s'arrête au pied d'un arbre", not l.is_empty() and l.all(func(m): return c.monde.libre(m)), str(l.size()))
	l = v.routes.trace(site - Vector2(0, 14), loin)
	check("elle contourne la grande tente, l'eau et les arbres", not l.is_empty() and l.all(func(m): return c.monde.libre(m) and not m in v.routes.terrain(v.batiments[0])), str(l.size()))
	check("on marche dessus", c.monde.libre(mi) and c.monde.chemin(site + Vector2(0, 12), c.monde.centre(mi)).size() > 0)
	# Renoncer en route.
	n = v.routes.mailles.size()
	bouton(ecran(de), MOUSE_BUTTON_LEFT, true)
	await bouger(ecran(de + Vector2(16, 6)), MOUSE_BUTTON_MASK_LEFT)
	await touche(KEY_ESCAPE)
	bouton(ecran(de + Vector2(16, 6)), MOUSE_BUTTON_LEFT, false)
	await images(2)
	check("Échap en tirant : rien n'est tracé", v.routes.mailles.size() == n and cmd.pose == "route")
	# Effacer.
	await appuyer(case_route("effacer"))
	await images(2)
	check("l'autre case : effacer", cmd.pose == "effacer" and case_route("effacer").button_pressed)
	var bout: Array = v.routes.terrain(hutte, 1).filter(func(m): return v.routes.mailles.has(m)).map(c.monde.centre)
	await bouger(ecran(bout[0]))
	bouton(ecran(bout[0]), MOUSE_BUTTON_LEFT, true)
	await bouger(ecran(bout[-1] + Vector2(0.1, 0.1)), MOUSE_BUTTON_MASK_LEFT)
	await images(2)
	check("en tirant : ce qui ne sera plus relié", "ne reliera plus " + v.infos(hutte).nom in cmd.intention() or bout.size() > 2, cmd.intention())
	bouton(ecran(bout[-1] + Vector2(0.1, 0.1)), MOUSE_BUTTON_LEFT, false)
	await images(2)
	couper(hutte)
	check("relâché : la hutte s'arrête, et on le dit", not v.en_service(hutte) and v.logements() == 8 and message().begins_with("Plus de route jusqu'à la grande tente : "), message())
	# La grande tente garde la sienne.
	await voir(site + Vector2(0, 14), 45.0)
	await tirer(de + Vector2(0, 6), site + Vector2(1, 8))
	await tirer(site + Vector2(1, 10), site + Vector2(1, 9.6))
	check("la grande tente garde toujours sa route", v.batiments[0].route and v.en_service(v.batiments[0]) and v.routes.mailles.size() >= 1, str(v.routes.mailles.size()))
	await clic(ecran(site + Vector2(10, 14)), MOUSE_BUTTON_RIGHT)
	check("clic droit : on repose l'outil", cmd.pose == "")
	# Bâtir contre la route : en service dès la fin du chantier.
	riche()
	v.routes.poser(v.routes.trace(site + Vector2(1, 10), site + Vector2(1, 24)))
	var q := au_bord("abri")
	var abri: Dictionary = v.fonder("abri", q)
	v.batir(abri, 1, 10000.0)
	check("bâti contre une route : en service dès la fin", v.en_service(abri) and message().ends_with(": terminé."), message())
	# Choisir des personnes puis C, puis de nouveau choisir.
	cmd.choisir([g[0], g[1]])
	await touche(KEY_C)
	await images(2)
	check("C garde les personnes choisies", cmd.pose == "route" and cmd.choix.size() == 2)
	await touche(KEY_C)
	await images(2)
	check("C une seconde fois : retour aux ordres", cmd.pose == "" and cmd.choix.size() == 2)
	# Démolir ne laisse pas de trace, la route reste.
	n = v.routes.mailles.size()
	v.retirer(abri)
	check("bâtiment démoli : la route reste", v.routes.mailles.size() == n)


func case_route(geste: String) -> Button:
	c.hud.ordres.suivre()
	for e in c.hud.ordres.cases:
		if geste in e.etat.get_bound_arguments() or ("Effacer" in e.nom.call()) == (geste == "effacer"):
			return e.bouton
	return null


# --- Le village de l'Âge II ----------------------------------------------------------------------------

func _neolithique() -> void:
	await _passe()
	var site: Vector2 = c.monde.site
	check("au passage, les routes restent et les bâtiments aussi", v.routes.mailles.size() > 5 and v.batiments.values().all(v.en_service), str(v.routes.mailles.size()))
	apprendre(["2A2", "2A3", "2A4", "2B1", "2B2", "2C1", "2C2", "2D1", "2D2", "2D3", "2E1"])
	rassembler()
	riche()
	# Le prix des routes, dès l'Âge II.
	var cmd = c.commandes
	var ma := isoler("maison", site, 34.0)
	var bout: Vector2 = c.monde.centre(v.routes.reliees.keys().reduce(func(a, b): return a if c.monde.centre(a).distance_to(ma.pos) < c.monde.centre(b).distance_to(ma.pos) else b))
	await voir((ma.pos + bout) * 0.5, 45.0)
	await touche(KEY_C)
	await images(2)
	check("Âge II : le prix se lit sur l'outil", "1 pierre tous les 2 m" in case_route("route").tooltip_text.replace("\u00a0", " "), case_route("route").tooltip_text)
	var l: Array = v.routes.trace(bout, ma.pos)
	var neuves: int = l.filter(func(m): return not v.routes.mailles.has(m)).size()
	c.gens.stock.pierre = neuves - 1
	await bouger(ecran(bout))
	bouton(ecran(bout), MOUSE_BUTTON_LEFT, true)
	await bouger(ecran(ma.pos), MOUSE_BUTTON_MASK_LEFT)
	await images(2)
	check("pas assez de pierre : on le dit en tirant", " : %d pierre  ·  il en manque 1" % neuves in cmd.intention(), "%d · %s" % [neuves, cmd.intention()])
	bouton(ecran(ma.pos), MOUSE_BUTTON_LEFT, false)
	await images(2)
	check("relâché : rien n'est tracé, rien n'est pris", not v.en_service(ma) and c.gens.stock.pierre == neuves - 1 and message() == "Il manque 1 pierre.", "%d %s" % [c.gens.stock.pierre, message()])
	c.gens.stock.pierre = neuves + 3
	bouton(ecran(bout), MOUSE_BUTTON_LEFT, true)
	await bouger(ecran(ma.pos), MOUSE_BUTTON_MASK_LEFT)
	await images(2)
	check("assez de pierre : le prix, et ce que l'on relie", " : %d pierre  ·  relie " % neuves in cmd.intention(), cmd.intention())
	bouton(ecran(ma.pos), MOUSE_BUTTON_LEFT, false)
	await images(2)
	check("relâché : 1 pierre par longueur neuve de 2 m", neuves > 3 and v.en_service(ma) and c.gens.stock.pierre == 3, "%d %d" % [neuves, c.gens.stock.pierre])
	check("repasser dessus ne coûte rien", v.tracer(l) == "" and c.gens.stock.pierre == 3)
	await touche(KEY_ESCAPE)
	var avec: int = v.logements()
	couper(ma)
	check("effacer ne rend pas la pierre", c.gens.stock.pierre == 3)
	check("une maison ne loge que reliée", avec > v.logements(), "%d %d" % [avec, v.logements()])
	riche()
	# Ateliers.
	var po := isoler("poterie", site, 20.0)
	c.gens.employer([g[0]], po)
	c.gens.stock.poterie = 0
	c.avancer(60.0)
	check("une poterie sans route ne produit rien", c.gens.stock.poterie == 0 and g[0].ordre.get("type", "") != "fabriquer", "%d %s" % [c.gens.stock.poterie, g[0].ordre])
	v.routes.desservir(po)
	c.gens.employer([g[0]], po)
	c.avancer(90.0)
	check("reliée : elle produit", c.gens.stock.poterie > 0, str(c.gens.stock.poterie))
	couper(po)
	c.avancer(5.0)
	var tenu: int = c.gens.stock.poterie
	c.avancer(60.0)
	check("route effacée : elle s'arrête", c.gens.stock.poterie == tenu and g[0].ordre.get("type", "") != "fabriquer", "%d %d" % [tenu, c.gens.stock.poterie])
	# Grenier.
	var plafond: int = v.plafond()
	var gr := isoler("grenier", site, 16.0)
	check("un grenier sans route ne garde rien", v.plafond() == plafond, "%d %d" % [plafond, v.plafond()])
	v.routes.desservir(gr)
	check("relié : le double", v.plafond() == plafond * 2, "%d %d" % [plafond, v.plafond()])
	# Point d'eau.
	var par: Dictionary = v.finis("parcelles")[0]
	var eau := isoler("point_eau", par.pos, 4.0)
	check("un point d'eau sans route n'arrose pas", not v.arrose(par))
	v.routes.desservir(eau)
	check("relié : il arrose", v.arrose(par))
	v.routes.desservir(ma)
	var places: int = v.logements()
	# Palissade.
	var droite := site + Vector2(-30, 40)
	v.routes.poser(v.routes.trace(droite + Vector2(5, -6), droite + Vector2(5, 6)))
	var ligne: Array = v.ligne(droite, droite + Vector2(20, 0))
	var portes := ligne.filter(func(e): return e[3])
	check("une palissade ouvre une porte là où passe une route", ligne.any(func(e): return v.routes.mailles.has(c.monde.maille(e[0])) and e[3]) and ligne.all(func(e): return e[3] or not v.routes.mailles.has(c.monde.maille(e[0]))), "%d portes" % portes.size())
	riche()
	v.palisser(droite, droite + Vector2(20, 0))
	var pal: Array = v.batiments.values().filter(func(b): return b.type == "palissade")
	for b in pal:
		v.batir(b, 1, 10000.0)
	check("et la palissade n'a pas besoin de route", not pal.is_empty() and pal.all(v.en_service) and not message().contains("inactif"), "%d %s" % [pal.size(), message()])
	check("on passe par la porte en suivant la route", v.routes.mailles.keys().all(func(m): return c.monde.libre(m)), str(v.routes.mailles.keys().filter(func(m): return not c.monde.libre(m)).map(c.monde.centre)))
	# Gestion.
	c.gestion.ouvrir()
	c.gestion.choisir("logement")
	couper(ma)
	await images(4)
	check("Gestion : « Sans route : inactif » dans la légende, et moins de places", c.gestion.legende()[1].any(func(e): return e[0] == "Sans route : inactif") and c.gestion.plan._couleur_bat(ma) == Kit.MAUVAIS and v.logements() < places, str(c.gestion.legende()))
	c.gestion.fermer()


# --- Reprendre une partie ------------------------------------------------------------------------------

func _reprise() -> void:
	savoir(["A1", "A2", "A3", "A4", "B1", "B2", "B3", "C1", "C2"])
	var site: Vector2 = c.monde.site
	var hutte := poser("hutte", site, 24.0)
	var res := isoler("reserve", site, 18.0)
	var enc := poser("enclos", site, 22.0)
	var peche := isoler("camp_peche", proche("poisson").pos)
	var avant: Array = v.routes.mailles.keys()
	avant.sort()
	check("le camp s'enregistre", c.enregistrer())
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Fichier.chemin))
	check("au format du jour, routes comprises", int(d.version) == Fichier.VERSION and d.village.get("routes", []).size() == avant.size() * 2 and not d.village.batiments[0].has("route"), "%s %d" % [d.version, d.village.get("routes", []).size()])
	await ouvrir({"action": "reprendre"})
	_noter()
	var apres: Array = v.routes.mailles.keys()
	apres.sort()
	check("les mêmes routes au retour", avant == apres, "%d %d" % [avant.size(), apres.size()])
	check("chacun retrouve son état", v.ouvert(0) and v.ouvert(hutte.n) and v.ouvert(enc.n) and not v.ouvert(res.n) and not v.ouvert(peche.n))
	check("les routes se voient", c.dessin.routes.get_child_count() > 1)
	# Une partie où un bout de route isolé suffisait encore (version 5).
	var vieille := d.duplicate(true)
	vieille.version = 5
	var seule: Vector2i = v.routes.terrain(v.batiments[res.n], 1).filter(c.monde.libre)[0]
	vieille.village.routes.append_array([seule.x, seule.y])
	await _rouvrir(vieille)
	check("version 5 : la réserve, touchée par un bout isolé, est reliée d'elle-même", v.ouvert(res.n) and v.routes.mailles.size() > avant.size() + 1 and v.gens.stock.pierre == int(d.stock.pierre), str(v.routes.mailles.size()))
	check("et ce qui était inactif le reste", not v.ouvert(peche.n))
	vieille.version = 6
	await _rouvrir(vieille)
	check("version 6 : un bout isolé ne suffit pas, rien ne s'ajoute", not v.ouvert(res.n) and v.routes.mailles.size() == avant.size() + 1, str(v.routes.mailles.size()))
	# Une partie d'avant les routes (version 4).
	d.version = 4
	d.village.erase("routes")
	await _rouvrir(d)
	check("une partie d'avant les routes : tout y reste en service", v.batiments.size() == 5 and v.batiments.values().all(v.en_service), str(v.batiments.values().map(func(b): return [b.type, b.route])))
	check("reliée par des routes qui n'écrasent rien", v.routes.mailles.keys().all(func(m): return c.monde.libre(m) and v.batiments.values().all(func(b): return not m in v.routes.terrain(b))), str(v.routes.mailles.size()))
	check("toutes mènent à la grande tente", v.routes.reliees.size() == v.routes.mailles.size())
	check("sans message qui surprend", not message().contains("Plus de route"), message())
	c._parti = true


func _rouvrir(d: Dictionary) -> void:
	var f := FileAccess.open(Fichier.chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	await ouvrir({"action": "reprendre"})
	_noter()
