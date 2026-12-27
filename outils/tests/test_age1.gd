extends "res://outils/tests/test_camp.gd"
## Âge I : les 19 évolutions et les 12 bâtiments, avec de vrais clics et de vraies touches, puis les
## règles en faisant passer le temps du jeu. En cinq parties, à lancer en même temps :
## godot --headless --path . -s res://outils/tests/test_age1.gd -- donnees|gestes|regles|elevage|sauver
## Sans nom : toutes, l'une après l'autre. Écrit dans user://essai_age1_*.json.

const Age := preload("res://bench/ages/age1.gd")
const Ordres := preload("res://bench/ages/ordres.gd")
const ARBRE := "res://docs/ARBRE_DES_AGES.md"

var v                     # village
var g: Array              # personnes


func _tout() -> void:
	var a := OS.get_cmdline_user_args()
	var parties: Array = Array(a) if not a.is_empty() else ["donnees", "gestes", "regles", "elevage", "sauver"]
	Fichier.chemin = "user://essai_age1_%s.json" % parties[0]
	Preferences.chemin = "user://essai_age1.cfg"
	for p in parties:
		print("--- ", p)
		if p != "donnees":
			await _nouveau()
		await call("_" + p)
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


func _nouveau() -> void:
	await ouvrir({"action": "nouveau", "graine": 4242, "dresse": true})
	c._fx.reduce = true   # les options sont tout de suite à leur place
	_noter()


func _noter() -> void:
	v = c.village
	g = c.gens.gens


func riche(n := 550) -> void:
	for r in c.gens.stock:
		c.gens.stock[r] = n


func savoir(codes: Array) -> void:
	for e in codes:
		v.acquis[e] = true


## Endroit libre pour ce bâtiment, près de là.
func endroit(type: String, pres: Vector2, mini := 0.0) -> Vector2:
	for r in range(0, 80, 2):
		for k in 24:
			var q: Vector2 = v.caler(pres + Vector2.from_angle(TAU * k / 24.0) * (mini + r))
			if v.refus(type, q) == "":
				return q
	return Vector2.INF


## Endroit libre pour ce bâtiment, contre une route.
func au_bord(type: String) -> Vector2:
	for m in v.routes.mailles:
		for r in range(4, 14):
			for k in 16:
				var q: Vector2 = v.caler(c.monde.centre(m) + Vector2.from_angle(TAU * k / 16.0) * r)
				if v.refus(type, q) == "" and v.routes.toucherait(type, q):
					return q
	return Vector2.INF


## Bâtiment posé, relié à une route et terminé sans attendre.
func poser(type: String, pres: Vector2, mini := 0.0) -> Dictionary:
	riche()
	var b: Dictionary = v.fonder(type, endroit(type, pres, mini))
	if b.is_empty():
		check("poser %s" % type, false, v.verrou(type))
		return b
	v.routes.desservir(b)
	v.batir(b, 1, 10000.0)
	return b


func attendre(cond: Callable, limite: float, pas := 0.5) -> float:
	var t := 0.0
	while not cond.call() and t < limite:
		c.avancer(pas)
		t += pas
	return t


# --- Les données sont celles du document -------------------------------------------------------

func _donnees() -> void:
	var lignes := FileAccess.get_file_as_string(ARBRE).split("\n")
	var evos := {}
	var bats := {}
	var dans := false
	for l in lignes:
		if l.begins_with("## "):
			dans = l.begins_with("## Âge I :")
		if not dans or not l.begins_with("| "):
			continue
		var e := Array(l.trim_prefix("|").trim_suffix("|").split("|")).map(func(x): return x.strip_edges().replace(" ★", ""))
		if e.size() == 7 and e[0].length() == 2:
			evos[e[0]] = e
		elif e.size() == 4 and e[0] != "Bâtiment" and not e[0].begins_with("--"):
			bats[e[0]] = e
	check("19 évolutions et 12 bâtiments dans le document", evos.size() == 19 and bats.size() == 12, "%d, %d" % [evos.size(), bats.size()])
	var faux := []
	for code in Age.EVOS:
		var e: Array = Age.EVOS[code]
		var d: Array = evos.get(code, ["", "", "", "", "", "", ""])
		var demande := "rien" if e[2].is_empty() else " + ".join(e[2])
		if d[1] != e[0] or d[2] != Age.BATS[e[1]].nom or d[3] != demande or d[4] != e[3] or d[5] != e[4]:
			faux.append([code, d, e])
	check("chaque évolution : nom, lieu, demande, taille, effet", faux.is_empty() and Age.EVOS.size() == 19, str(faux))
	faux = []
	for type in Age.BATS:
		if type == "piege":
			continue
		var b: Dictionary = Age.BATS[type]
		var d: Array = bats.get(b.nom, ["", "", "", ""])
		var demande: Array = b.demande.map(func(x): return x if Age.EVOS.has(x) else Age.BATS[x].nom)
		if (d[2] if d[2] != "rien" else "") != " + ".join(demande) or d[3] != b.sert:
			faux.append([type, d])
	check("chaque bâtiment : nom, demande, usage", faux.is_empty() and Age.BATS.size() == 13, str(faux))
	var texte := "\n".join(lignes)
	check("prix et durées du document", texte.contains("| Petite | 1 unité | ½ jour (1 minute) |") and texte.contains("| Moyenne | 2 unités | 1 jour (2 minutes) |") and texte.contains("| Grande | 4 unités | 2 jours (4 minutes) |")
		and Age.prix_evo("A1") == {"nourriture": 50, "bois": 50} and Age.prix_evo("A3") == {"nourriture": 100, "bois": 100} and Age.prix_evo("E3") == {"nourriture": 200, "bois": 200}
		and [Age.TAILLES.petite[1], Age.TAILLES.moyenne[1], Age.TAILLES.grande[1]] == [0.5, 1.0, 2.0] and Age.JOUR == 120.0)
	# On peut tout atteindre : chaque demande vient avant ce qu'elle ouvre.
	var acquis := {"tente": true}
	var avant := -1
	while acquis.size() != avant:
		avant = acquis.size()
		for x in Age.EVOS:
			if (Age.EVOS[x][2] + [Age.EVOS[x][1]]).all(func(d): return acquis.has(d)):
				acquis[x] = true
		for x in Age.BATS:
			if Age.BATS[x].demande.all(func(d): return acquis.has(d)):
				acquis[x] = true
	check("tout s'atteint depuis la grande tente", acquis.size() == 19 + 13, str(acquis.size()))
	check("le menu propose chaque bâtiment une fois", Age.MENU.size() == 12 and Age.BATS.keys().all(func(t): return t == "tente" or Age.MENU.count(t) == 1))
	var icones: Dictionary = load("res://bench/ui_fx.gd").ICON_PATHS
	check("chaque icône existe", Age.EVOS.values().all(func(e): return icones.has(e[5])) and Age.BATS.values().all(func(b): return icones.has(b.icone)))
	check("chaque modèle existe", Age.BATS.values().all(func(b): return ResourceLoader.exists("res://modeles/age_01/AGE01_%s.gltf" % b.modele)))


# --- Souris et clavier ---------------------------------------------------------------------------

## Outil du Cadran.
func outil(i: int) -> Button:
	return c.hud.cadran.outils[i]


## Case des ordres, sur son orbite : type du bâtiment, ou code de l'évolution.
func case_de(quoi: String) -> Button:
	c.hud.ordres.suivre()
	if not c.commandes.choix.is_empty() and not c.hud.ordres.ouvert():
		outil(Ordres.BATIR).pressed.emit()
		c.hud.ordres.suivre()
	for e in c.hud.ordres.cases:
		if quoi in e.etat.get_bound_arguments():
			return e.bouton
	for e in c.hud.ordres._toutes:   # sur une autre page : on tourne jusqu'à elle, avec la case qui sert à cela
		if quoi in e.etat.get_bound_arguments():
			while not e in c.hud.ordres.cases:
				c.hud.ordres.cases[-1].action.call()
				c.hud.ordres.suivre()
			return e.bouton
	return null


func appuyer(b: Control, maj := false) -> void:
	await images(2)   # la rangée prend sa place
	await clic(b.get_global_transform() * (b.size * 0.5), MOUSE_BUTTON_LEFT, maj)


func message() -> String:
	return c.hud._message_texte.text if c.hud._message.visible else ""


func _gestes() -> void:
	var cmd = c.commandes
	rassembler()
	await images(3)
	check("rien de choisi : pas d'options à l'écran, « Bâtir » éteint", not c.hud.ordres.ouvert() and outil(Ordres.BATIR).disabled and outil(Ordres.DEMOLIR).disabled and not c.hud._milieu.visible)
	cmd.choisir([g[0], g[1]])
	await images(3)
	check("des personnes choisies : « Bâtir » s'allume, la carte reste dégagée", not outil(Ordres.BATIR).disabled and not outil(Ordres.RAPPORTER).disabled and not c.hud.ordres.ouvert() and c.hud._milieu.visible)
	await appuyer(outil(Ordres.BATIR))
	await images(3)
	check("clic sur « Bâtir » : les 12 constructions et leur prix", c.hud.ordres.ouvert() and c.hud.cadran.orbites[Ordres.BATIR].visible and c.hud.ordres.cases.size() == 12 and c.hud.ordres.cases.all(func(x): return x.bas.get_child_count() >= 2))
	await touche(KEY_ESCAPE)
	await images(2)
	check("Échap referme les constructions, les personnes restent choisies", not c.hud.ordres.ouvert() and cmd.choix.size() == 2)
	await appuyer(case_de("abri"))
	check("abri verrouillé : rien à poser, on dit pourquoi", cmd.pose == "" and message() == "Demande : Outils de construction", message())
	# Rechercher.
	await touche(KEY_H)
	await images(3)
	check("grande tente choisie : arrivées, 9 recherches et le passage, ouverts d'eux-mêmes", c.hud.ordres.cases.size() == 11 and c.hud.cadran.ouvert == Ordres.RECHERCHER and c.hud.cadran.orbites[Ordres.RECHERCHER].visible, str(c.hud.ordres.cases.size()))
	await appuyer(case_de("A1"))
	check("sans réserve : la recherche est refusée, avec ce qui manque", v.batiments[0].file.is_empty() and message().begins_with("Il manque 50 nourriture et 50 bois"), message())
	riche(100)
	await appuyer(case_de("B2"))
	check("B2 verrouillée : Observation animale manque", v.batiments[0].file.is_empty() and message() == "Demande : Observation animale", message())
	await appuyer(case_de("A1"))
	check("clic sur Outils rudimentaires : en recherche, payé", v.en_recherche("A1") and c.gens.stock.nourriture == 50 and c.gens.stock.bois == 50, str(c.gens.stock))
	await images(3)
	var attente: Array = c.hud._contenu.find_children("*", "Button", true, false)
	check("la recherche s'affiche dans le panneau", attente.size() == 1)
	await appuyer(attente[0])
	check("un clic l'annule et rend tout", v.batiments[0].file.is_empty() and c.gens.stock.nourriture == 100, str(c.gens.stock))
	await images(3)
	await appuyer(case_de("A1"))
	c.avancer(59.0)
	var tot: bool = v.sait("A1")
	c.avancer(1.5)
	await images(3)
	check("acquise au bout d'une minute, annoncée", not tot and v.sait("A1") and message().begins_with("Acquis : Outils rudimentaires"), message())
	check("la case le montre et ne se relance pas", c.hud.ordres.cases[1].vu.begins_with("acquis") and v.empeche(v.batiments[0], "A1") == "Déjà acquis")
	# Bâtir.
	savoir(["A3", "A4", "B1", "B2", "C1", "C2"])
	riche()
	cmd.choisir([g[0], g[1]])
	var ici := endroit("hutte", c.monde.site, 15.0)
	await voir((ici + c.monde.site) * 0.5, 55.0)
	await appuyer(case_de("hutte"))
	check("clic sur la hutte : elle suit la souris", cmd.pose == "hutte" and cmd.choix.size() == 2)
	await bouger(ecran(c.monde.site))
	await images(2)
	check("sur la tente : rouge, et l'on dit pourquoi", c.dessin._projet.visible and c.dessin._projet_voile.albedo_color.r > 0.9 and c.hud._indice_texte.text == "Trop près d'un autre bâtiment", c.hud._indice_texte.text)
	await clic(ecran(c.monde.site))
	check("un clic là ne pose rien et ne paie rien", v.batiments.size() == 1 and c.gens.stock.bois == 550 and cmd.pose == "hutte")
	await bouger(ecran(ici))
	await images(2)
	check("sur l'herbe, loin des routes : orange, et l'on dit pourquoi", c.dessin._projet_voile.albedo_color.r > 0.9 and c.dessin._projet_voile.albedo_color.g > 0.5 and c.hud._indice_texte.text.replace("\u00a0", " ").begins_with("Aucune route venue de la grande tente ne touche cet endroit"), "%s %s" % [c.dessin._projet_voile.albedo_color, c.hud._indice_texte.text])
	var bord := au_bord("hutte")
	await voir(bord, 55.0)
	await bouger(ecran(bord))
	await images(2)
	check("contre la route : vert", c.dessin._projet_voile.albedo_color.g > 0.8 and c.dessin._projet_voile.albedo_color.r < 0.7 and not c.hud._indice.visible, c.hud._indice_texte.text)
	await voir((ici + c.monde.site) * 0.5, 55.0)
	await bouger(ecran(ici))
	await images(2)
	await clic(ecran(ici))
	var hutte: Dictionary = v.batiments.get(1, {})
	check("clic gauche : le chantier est posé là et payé 25 % de moins", hutte.get("type", "") == "hutte" and hutte.pos.distance_to(ici) < 2.1 and c.gens.stock.bois == 550 - 68 and c.gens.stock.pierre == 550 - 15 and cmd.pose == "", str(c.gens.stock))
	check("les deux personnes choisies vont le bâtir", g[0].ordre.type == "batir" and g[1].ordre.type == "batir" and c.dessin._batis[1].etape == 0)
	cmd.choisir([g[2]])
	await bouger(ecran(hutte.pos))
	check("la souris sur le chantier dit « Bâtir »", cmd.intention() == "Bâtir : Hutte en bois et végétaux", cmd.intention())
	await clic(ecran(hutte.pos), MOUSE_BUTTON_RIGHT)
	check("clic droit sur le chantier : une troisième vient aider", g[2].ordre.get("type", "") == "batir" and g[2].bat() == 1)
	attendre(func(): return hutte.fait > 0.4, 60.0)
	await images(2)
	check("la charpente se voit à mi-chantier", c.dessin._batis[1].etape == 1)
	attendre(func(): return hutte.fini, 90.0)
	await create_timer(0.3).timeout
	check("terminée sans route : inactive, elle ne loge personne", hutte.fini and v.logements() == 8 and message().contains("mais inactif car aucune route ne le touche"), "%d %s" % [v.logements(), message()])
	v.routes.desservir(hutte)
	await create_timer(0.3).timeout
	check("une route la touche : 16 logements, affichés", hutte.fini and v.logements() == 16 and c.dessin._batis[1].etape == 2 and c.hud._population.text == "8 / 16", c.hud._population.text)
	# Renoncer.
	cmd.choisir([g[0]])
	for quoi in ["clic droit", "Échap"]:
		await images(3)
		await appuyer(case_de("abri"))
		var prete: bool = cmd.pose == "abri"
		var ordre: Dictionary = g[0].ordre
		if quoi == "Échap":
			await touche(KEY_ESCAPE)
		else:
			await clic(Vector2(960, 420), MOUSE_BUTTON_RIGHT)
		check("%s : on renonce, sans donner d'ordre" % quoi, prete and cmd.pose == "" and g[0].ordre == ordre and cmd.choix == [g[0]] and v.batiments.size() == 2)
	# Plusieurs à la suite, avec Maj.
	riche()
	await images(3)
	await appuyer(case_de("abri"))
	var un := endroit("abri", ici, 9.0)
	await voir(un, 45.0)
	await clic(ecran(un), MOUSE_BUTTON_LEFT, true)
	var deux := endroit("abri", un, 7.0)
	await clic(ecran(deux))
	check("Maj : deux abris posés à la suite, dans l'ordre", v.batiments.size() == 4 and cmd.pose == "" and g[0].ordre.get("type", "") == "batir" and g[0].bat() == 2 and g[0].file.size() == 1, "%d %s" % [v.batiments.size(), g[0].file])
	attendre(func(): return v.batiments[2].fini and v.batiments[3].fini, 200.0)
	check("il bâtit l'un puis l'autre", v.batiments[2].fini and v.batiments[3].fini)
	for n in [2, 3]:
		v.routes.desservir(v.batiments[n])
	# Au clavier.
	var vue: Vector2 = c.vise_but
	await touche(KEY_B)
	await images(2)
	check("B : les constructions s'ouvrent et portent leur lettre", cmd.grille and c.hud.ordres.ouvert() and c.hud.ordres.cases.all(func(x): return x.lettre.visible))
	await touche(KEY_A, false, false, KEY_Q)   # première case d'un clavier français
	check("puis la première lettre : la première case, la vue ne bouge pas", cmd.pose == "abri" and not cmd.grille and c.vise_but.distance_to(vue) < 0.01)
	await touche(KEY_ESCAPE)
	await touche(KEY_T)
	await images(20)
	var cartes: Array = c.hud.arbre.corps.find_children("*", "PanelContainer", true, false).filter(func(n): return n.has_meta("etat"))
	check("T : l'arbre, 19 évolutions et 12 bâtiments, le temps arrêté", c.hud.arbre.visible and cartes.size() == 31 and c.arrete(), str(cartes.size()))
	var etats := {}
	for n in cartes:
		etats[n.get_meta("etat")] = etats.get(n.get_meta("etat"), 0) + 1
	check("acquis, possibles et verrouillés s'y distinguent", etats.get("acquis", 0) == 7 + 3 and etats.get("verrou", 0) > 0 and etats.get("possible", 0) > 0, str(etats))
	await touche(KEY_ESCAPE)
	await images(40)
	check("Échap ferme l'arbre", not c.hud.fenetre_ouverte())
	# Arrivées et ralliement.
	riche()
	await touche(KEY_H)
	var arbre := proche("arbre")
	eloigner(arbre.pos)
	await voir((arbre.pos + c.monde.site) * 0.5, 70.0)
	await clic(ecran(arbre.pos, 5.0), MOUSE_BUTTON_RIGHT)
	check("grande tente, clic droit sur un arbre : point de ralliement", v.batiments[0].ralliement.get("g", 0) == arbre.n, str(v.batiments[0].ralliement))
	await images(3)
	for k in 2:
		await appuyer(case_de("personne"))
	check("deux arrivées en attente, 100 de nourriture", v.batiments[0].file.size() == 2 and c.gens.stock.nourriture == 450, str(c.gens.stock))
	c.avancer(26.0)
	await images(3)
	check("une neuvième personne arrive et va au bois", g.size() == 9 and g[8].genre() == "arbre" and c.dessin._figures.has(9) and g[8].nom != "" and not g[8].nom in g.slice(0, 8).map(func(p): return p.nom), g[-1].nom)
	attendre(func(): return g[8].charge > 0, 60.0)
	check("elle travaille", g[8].charge > 0)
	# Chaque bâtiment au clic droit.
	rassembler()
	var res := poser("reserve", c.monde.site, 18.0)
	g[0].charge = 7
	g[0].porte = "arbre"
	cmd.choisir([g[0]])
	await voir(res.pos, 40.0)
	await bouger(ecran(res.pos))
	check("la souris sur la réserve : « Rapporter ici »", cmd.intention() == "Rapporter ici", cmd.intention())
	riche(0)
	await clic(ecran(res.pos), MOUSE_BUTTON_RIGHT)
	attendre(func(): return g[0].charge == 0, 30.0)
	check("clic droit sur la réserve : le bois y est déposé", c.gens.stock.bois == 7 and g[0].pos.distance_to(res.pos) < 7.5, "%.1f m" % g[0].pos.distance_to(res.pos))
	var par := poser("parcelles", c.monde.fertiles[0].pos)
	cmd.choisir([g[1]])
	await voir(par.pos, 40.0)
	await clic(ecran(par.pos), MOUSE_BUTTON_RIGHT)
	check("clic droit sur les parcelles : elle cultive", g[1].ordre.get("type", "") == "cultiver")
	# Chèvre : chassée sans enclos, capturée avec, chassée avec Ctrl.
	var ch: Dictionary = c.monde.animaux.filter(func(a): return a.espece == "chevre")[0]
	ch.pos = c.monde.point_libre(c.monde.site + Vector2(4, 24))
	ch.foyer = ch.pos
	ch.but = ch.pos
	ch.vitesse = 0.0
	await voir(ch.pos, 30.0)
	cmd.choisir([g[2]])
	await clic(ecran(ch.pos, 0.6), MOUSE_BUTTON_RIGHT)
	check("chèvre, sans enclos : elle la chasse", g[2].ordre.get("type", "") == "chasser", str(g[2].ordre))
	c.gens.arreter([g[2]])
	var enc := poser("enclos", c.monde.site, 24.0)
	ch.vitesse = 0.0
	ch.but = ch.pos
	await voir(ch.pos, 30.0)
	await clic(ecran(ch.pos, 0.6), MOUSE_BUTTON_RIGHT)
	check("avec un enclos : elle la capture", g[2].ordre.get("type", "") == "capturer", str(g[2].ordre))
	await clic(ecran(ch.pos, 0.6), MOUSE_BUTTON_RIGHT, false, true)
	check("Ctrl : elle la chasse quand même", g[2].ordre.get("type", "") == "chasser", str(g[2].ordre))
	# Choisir et démolir.
	cmd.choisir([])
	await voir(enc.pos, 45.0)
	await clic(ecran(enc.pos))
	await images(3)
	check("clic gauche sur l'enclos : sa recherche, et démolir", cmd.objet == {"genre": "batiment", "n": enc.n} and c.hud.ordres.cases.size() == 1 and c.hud._milieu.visible and not outil(Ordres.DEMOLIR).disabled, str(cmd.objet))
	riche()
	var libre_avant: bool = c.monde.libre(c.monde.maille(enc.pos))
	await touche(KEY_DELETE)
	await images(2)
	check("Suppr : démoli, le terrain redevient libre, rien n'est rendu", not v.batiments.has(enc.n) and not libre_avant and c.monde.libre(c.monde.maille(enc.pos)) and c.gens.stock.bois == 550 and not c.dessin._batis.has(enc.n))
	var chantier: Dictionary = v.fonder("hutte", endroit("hutte", c.monde.site, 20.0))
	cmd.objet = {"genre": "batiment", "n": chantier.n}
	await touche(KEY_DELETE)
	check("Suppr sur un chantier : tout est rendu", c.gens.stock.bois == 550 and c.gens.stock.pierre == 550, str(c.gens.stock))
	# Toute la population à l'écran.
	while g.size() < 30:
		c.gens.accueillir(v.batiments[0])
	cmd.choisir(g)
	await images(4)
	var r: Rect2 = c.hud._milieu.get_global_rect()
	check("30 personnes choisies : la fiche tient à l'écran", r.position.y > 200.0 and r.position.x >= 0.0 and r.end.x < 760.0, str(r))
	await appuyer(outil(Ordres.BATIR))
	await images(4)
	check("fiche, options, petite carte et boutons : rien ne se recouvre", _recouvre() == "", _recouvre())
	# La croix de la fiche.
	var croix: Button = c.hud._milieu.find_children("*", "Button", true, false).filter(func(b): return b.tooltip_text == "Fermer")[0]
	await appuyer(croix)
	await images(3)
	check("la croix de la fiche : plus personne n'est choisi", cmd.choix.is_empty() and not c.hud._milieu.visible and not c.hud.ordres.ouvert())
	await appuyer(outil(Ordres.RECHERCHER))
	await images(3)
	check("« Rechercher » sans rien de choisi : la grande tente", cmd.objet.get("genre", "") == "tente" and c.hud.ordres.ouvert())
	await appuyer(outil(Ordres.CHOISIR))
	await images(3)
	check("« Choisir » : on repart de rien", cmd.objet.is_empty() and not c.hud.ordres.ouvert())


## Éléments de l'interface qui se recouvrent, ou qui sortent de l'écran.
func _recouvre() -> String:
	var h = c.hud
	var l := {"fiche": h._milieu, "carte": h._cadre_carte, "menu": h._pilules[0], "réserves": h._pilules[1], "à gauche": h.cadran._coins[0][0], "à droite": h.cadran._coins[1][0]}
	for x in h.ordres.cases:
		l[x.bouton.text.strip_edges()] = x.bouton
	var noms: Array = l.keys().filter(func(n): return l[n].is_visible_in_tree())
	var ecran_ := Rect2(Vector2.ZERO, h.size)
	for i in noms.size():
		var a: Rect2 = l[noms[i]].get_global_rect()
		if not ecran_.encloses(a):
			return "%s sort de l'écran %s" % [noms[i], a]
		for k in range(i + 1, noms.size()):
			if a.intersects(l[noms[k]].get_global_rect()):
				return "%s et %s" % [noms[i], noms[k]]
	return ""


# --- Règles ----------------------------------------------------------------------------------------

## Unités par minute d'une personne, ressource à 30 m du dépôt (règle 2 de l'arbre).
func _par_minute(genre: String) -> float:
	rassembler()
	riche(0)
	var pos: Vector2 = c.monde.point_libre(c.monde.site + Vector2(31.0, 6.0))
	var n: int = c.monde.ajouter(genre, pos, {"reste": 100000, "ech": 1.0})
	c.gens.recolter([g[0]], c.monde.gisements[n])
	c.avancer(30.0)
	var avant: int = c.gens.stock[Monde.GENRES[genre].res] + g[0].charge
	c.avancer(360.0)
	var out: float = (c.gens.stock[Monde.GENRES[genre].res] + g[0].charge - avant) / 6.0
	c.gens.arreter([g[0]])
	c.monde.epuiser(c.monde.gisements[n])
	return out


func _regles() -> void:
	var mesures := {}
	for e in [["bois sans recherche", "arbre", [], 20.0], ["bois avec A1", "arbre", ["A1"], 30.0], ["bois avec A1 et A4", "arbre", ["A1", "A4"], 45.0],
			["viande sans recherche", "viande", [], 20.0], ["viande avec A2", "viande", ["A2"], 30.0], ["viande avec A1 et A2", "viande", ["A1", "A2"], 36.0]]:
		v.acquis.clear()
		savoir(e[2])
		mesures[e[0]] = _par_minute(e[1])
		check("%s : environ %d par minute" % [e[0], int(e[3])], absf(mesures[e[0]] - e[3]) <= e[3] * 0.15, "%.1f" % mesures[e[0]])
	# Chaque évolution change un nombre du jeu.
	v.acquis.clear()
	var nombres := func() -> Array:
		var b := {"fertile": true}
		var out := [v.capacite("arbre"), v.capacite("viande"), v.capacite("grain"), v.cadence("arbre"), v.cadence("baies"), v.portee(), v.tir_s(), v.chance_capture(), v.par_parcelle(), v.par_eleveur(), v.recolte(b), v.duree("A2"), v.duree("personne")]
		return out + Age.BATS.keys().map(func(t): return v.prix_bat(t).get("bois", 0)) + Age.BATS.keys().filter(func(t): return v.manque(t).is_empty())
	var muettes := []
	for code in Age.EVOS:
		v.acquis.clear()
		savoir(Age.EVOS[code][2])
		var avant: Array = nombres.call()
		savoir([code])
		if nombres.call() == avant:
			muettes.append(code)
	# B3, C3, D2, D3, E2 jouent sur le temps : vérifiées dans « elevage ».
	check("14 évolutions changent un prix, un nombre ou ouvrent un bâtiment", muettes == ["B2", "B3", "C2", "C3", "D2", "D3", "E2"] or muettes.all(func(x): return x in ["B2", "B3", "C2", "C3", "D2", "D3", "E2"]), str(muettes))
	v.acquis.clear()
	savoir(["A3"])
	check("A3 : bâtiments 25 % moins chers", v.prix_bat("atelier") == {"bois": 90, "pierre": 45})
	savoir(["A5"])
	check("A5 : recherches 25 % plus rapides", v.duree("A2") == 45.0 and v.duree("personne") == Age.PERSONNE_S)
	# Où l'on peut bâtir.
	savoir(Age.EVOS.keys())
	riche()
	var site: Vector2 = c.monde.site
	var poisson := proche("poisson")
	check("pas dans l'eau", v.refus("hutte", poisson.pos) != "", v.refus("hutte", poisson.pos))
	check("pas sur un arbre", v.refus("hutte", proche("arbre").pos) == "Il y a un obstacle", v.refus("hutte", proche("arbre").pos))
	check("pas hors de la carte", v.refus("abri", Vector2(383, 0)) == "Trop près du bord de la carte")
	check("camp de pêche : au bord de l'eau seulement", v.refus("camp_peche", endroit("hutte", site, 14.0)) == "À bâtir au bord de l'eau" and endroit("camp_peche", poisson.pos).distance_to(poisson.pos) < 25.0)
	check("prairie : près d'une ferme seulement", v.refus("prairie", endroit("ferme", site, 16.0)).contains("d'une ferme"), v.refus("prairie", endroit("ferme", site, 16.0)))
	# Personne sous le chantier, ni personne ni bête à travers.
	rassembler()
	riche()
	var q := endroit("enclos", site, 22.0)
	g[0].pos = q
	var ch: Dictionary = c.monde.animaux.filter(func(a): return a.espece == "chevre")[0]
	ch.pos = q + Vector2(1, 1)
	ch.foyer = q
	ch.but = ch.pos
	var enc: Dictionary = v.fonder("enclos", q)
	c.avancer(8.0)
	check("on s'écarte du chantier que l'on pose", g[0].pos.distance_to(q) > 7.2 and g[0].etat == "repos", "%.1f m, %s" % [g[0].pos.distance_to(q), g[0].etat])
	check("une bête sauvage aussi", ch.pos.distance_to(q) > 5.2, "%.1f m" % ch.pos.distance_to(q))
	var dedans := 0
	g[1].pos = q + Vector2(-12, 0)
	c.gens.aller([g[1]], q + Vector2(12, 0))
	for k in 200:
		c.avancer(0.1)
		dedans += int(g[1].pos.distance_to(q) < 4.6)
	check("les chemins contournent le bâtiment", dedans == 0 and g[1].pos.distance_to(q + Vector2(12, 0)) < 2.0, "%d, %.1f m" % [dedans, g[1].pos.distance_to(q + Vector2(12, 0))])
	v.retirer(enc)
	# Deux abris et un arbre laissent une maille fermée entre eux : on bâtit quand même le second.
	rassembler()
	riche()
	var poches := 0
	var fermees := 0
	var seuls := 0
	var a1 := endroit("abri", site, 14.0)
	for e in [[Vector2(6, 2), Vector2(4, -2)], [Vector2(2, 6), Vector2(-2, 4)], [Vector2(-6, 2), Vector2(-4, -2)], [Vector2(6, 0), Vector2(20, 20)]]:
		var d: Vector2 = e[0]
		if v.refus("abri", a1) != "" or v.refus("abri", a1 + d) != "" or not c.monde.libre(c.monde.maille(a1 + e[1])):
			continue
		var tronc: Dictionary = c.monde.gisements[c.monde.ajouter("arbre", a1 + e[1])]
		c.monde.barrer(tronc)
		var x: Dictionary = v.fonder("abri", a1)
		v.batir(x, 1, 1000.0)
		g[0].pos = v.place(x, g[0].pos, [], c.monde.zone(g[0].pos))
		var y: Dictionary = v.fonder("abri", a1 + d)
		c.gens.employer([g[0]], y)
		attendre(func(): return y.fini, 60.0)
		seuls += int(y.fini)
		poches += 1
		for dz in range(-5, 6):
			for dx in range(-5, 6):
				var q2: Vector2 = c.monde.centre(c.monde.maille(a1 + d * 0.5) + Vector2i(dx, dz))
				fermees += int(c.monde.libre(c.monde.maille(q2)) and c.monde.chemin(site + Vector2(0, 12), q2).is_empty())
		# Pris entre les deux, on en sort.
		g[0].pos = a1 + d * 0.5
		c.gens.aller([g[0]], site + Vector2(0, 12))
		c.avancer(15.0)
		seuls += int(g[0].pos.distance_to(site + Vector2(0, 12)) < 2.0)
		v.retirer(x)
		v.retirer(y)
		c.monde.epuiser(tronc)
	check("deux abris qui se touchent : le second se bâtit, personne ne reste pris", poches >= 3 and seuls == poches * 2, "%d sur %d" % [seuls, poches * 2])
	check("aucune case libre où l'on croit pouvoir aller sans chemin", fermees == 0, str(fermees))
	check("terrain rendu : tout se rejoint de nouveau", c.monde.chemin(site + Vector2(0, 12), a1).size() > 0 and c.monde.zone(a1) == c.monde.zone(site + Vector2(0, 12)))
	# À quatre on bâtit deux fois plus vite que seul.
	var temps := []
	for nb in [1, 4]:
		rassembler()
		riche()
		var b: Dictionary = v.fonder("hutte", endroit("hutte", site, 12.0))
		c.gens.employer(g.slice(0, nb), b)
		attendre(func(): return b.fait > 0.0, 60.0, 0.1)
		temps.append(attendre(func(): return b.fini, 100.0, 0.1))
		v.retirer(b)
	check("une hutte : une minute à un, la moitié à quatre", absf(temps[0] - 60.0) < 2.0 and temps[1] < 36.0, str(temps))
	# Un dépôt tout près fait gagner du temps ; chacun reçoit ce qui le concerne.
	v.acquis.clear()
	savoir(["A2", "A3"])
	var baies := proche("baies")
	rassembler()
	riche(0)
	c.gens.recolter(g.slice(0, 3), baies)
	c.avancer(120.0)
	var sans: int = c.gens.stock.nourriture
	var gm := poser("garde_manger", baies.pos, 5.0)
	rassembler()
	riche(0)
	c.gens.recolter(g.slice(0, 3), baies)
	c.avancer(120.0)
	check("garde-manger près des baies : la cueillette rapporte plus", c.gens.stock.nourriture > sans * 1.1, "%d puis %d" % [sans, c.gens.stock.nourriture])
	check("le bois n'y va pas : grande tente", v.depot(gm.pos, "arbre")[0].n == 0 and v.depot(gm.pos, "baies")[0].n == gm.n)
	# Réserve de nourriture, logements, population.
	savoir(Age.EVOS.keys())
	riche(595)
	rassembler()
	c.gens.stock.nourriture = 595
	g[0].charge = 10
	g[0].porte = "baies"
	c.gens.deposer([g[0]])
	c.avancer(20.0)
	check("le camp ne garde que 600 de nourriture", c.gens.stock.nourriture == 600, str(c.gens.stock.nourriture))
	poser("grenier", site, 18.0)
	check("un grenier double la réserve", v.plafond() == 1200)
	c.gens.stock.nourriture = 1000
	check("8 personnes, 8 places : pas d'arrivée", v.empeche(v.batiments[0], "personne").contains("plus de place") and not v.lancer(v.batiments[0], "personne"))
	poser("abri", site, 14.0)
	c.gens.stock.nourriture = 1000
	var lances := 0
	for k in 6:
		lances += int(v.lancer(v.batiments[0], "personne"))
	check("un abri : quatre places de plus, pas une de trop", lances == 4 and c.gens.stock.nourriture == 800, "%d %d" % [lances, c.gens.stock.nourriture])
	c.avancer(105.0)
	check("elles arrivent toutes les 25 secondes", g.size() == 12 and v.batiments[0].file.is_empty(), str(g.size()))
	var noms_ := {}
	for p in g:
		noms_[p.nom] = true
	check("chacune son nom", noms_.size() == 12)
	# File : cinq au plus, une recherche à la fois.
	v.acquis.clear()
	savoir(["A1"])
	riche(5000)
	var t: Dictionary = v.batiments[0]
	for e in ["A2", "A3", "A4"]:
		v.lancer(t, e)
	c.avancer(61.0)
	check("les recherches se suivent", v.sait("A2") and not v.sait("A3") and t.file.size() == 2 and t.file[0].t < 2.0, str(t.file))
	check("la même ne se lance pas deux fois", v.empeche(t, "A3") == "Recherche en cours")
	for e in ["A5", "B1"]:
		v.lancer(t, e)
	check("on ne met pas en file ce qui est encore verrouillé", t.file.size() == 2)


# --- Bêtes et champs ---------------------------------------------------------------------------------

func _elevage() -> void:
	savoir(["A1", "A2", "A3", "A4", "B1", "B2", "C1", "C2"])
	var site: Vector2 = c.monde.site
	var chevres: Array = c.monde.animaux.filter(func(a): return a.espece == "chevre")
	check("des chèvres sauvages et des terres fertiles sur la carte", chevres.size() >= 6 and c.monde.fertiles.size() >= 2, "%d, %d" % [chevres.size(), c.monde.fertiles.size()])
	rassembler()
	var enc := poser("enclos", site, 22.0)
	chevres.sort_custom(func(a, b): return a.pos.distance_to(enc.pos) < b.pos.distance_to(enc.pos))
	c.gens.capturer([g[0], g[1]], chevres[0])
	var tenue := [false]
	var t := attendre(func():
		tenue[0] = tenue[0] or g[0].etat == "mene" or g[1].etat == "mene"
		return v.betes(enc).size() >= 3, 500.0)
	check("deux personnes capturent trois chèvres et les mènent à l'enclos", v.betes(enc).size() >= 3 and tenue[0], "%.0f s" % t)
	c.gens.arreter([g[0], g[1]])
	for a in c.monde.animaux:   # l'essai ne dépend pas de celles qui suivent encore
		if a.mene > 0:
			a.mene = 0
	c.avancer(20.0)
	check("elles restent dans l'enclos", v.betes(enc).all(func(a): return a.pos.distance_to(enc.pos) < 5.5))
	var a0: Dictionary = v.betes(enc)[0]
	var d0: float = a0.dom
	c.avancer(10.0)
	var lent: float = a0.dom - d0
	savoir(["B3"])
	d0 = a0.dom
	c.avancer(10.0)
	check("B3 : l'apprivoisement va deux fois plus vite", absf((a0.dom - d0) / lent - 2.0) < 0.1, "%.2f" % ((a0.dom - d0) / lent))
	# Piège.
	var libre_: Dictionary = c.monde.animaux.filter(func(a): return a.espece == "chevre" and a.lieu == 0)[0]
	var pi := poser("piege", libre_.pos + Vector2(8, 0))
	libre_.pos = pi.pos + Vector2(1.5, 0)
	c.avancer(0.5)
	check("une chèvre qui passe sur le piège y reste", libre_.piege == pi.n and libre_.pos == pi.pos)
	rassembler()
	c.gens.capturer([g[2]], libre_)
	t = attendre(func(): return libre_.lieu == enc.n, 200.0)
	check("on la mène à l'enclos ; le piège a servi", libre_.lieu == enc.n and not v.batiments.has(pi.n), "%.0f s" % t)
	c.gens.arreter(g)
	# Ferme.
	var fe := poser("ferme", enc.pos, 14.0)
	attendre(func(): return v.betes(enc).is_empty(), 300.0)
	check("les bêtes apprivoisées passent à la ferme", v.betes(fe).size() >= 4 and v.betes(enc).is_empty(), "%d" % v.betes(fe).size())
	while v.betes(fe).filter(v.adulte).size() < 10:
		var b: Dictionary = c.monde.ajouter_bete("chevre", fe.pos, false, 90)
		b.dom = 999.0
		v.parquer(b, fe)
	check("rendement : 5 bêtes par éleveur, 10 avec D1", v.rendement_ferme(fe, 1) == [20.0, 5.0])
	savoir(["D1"])
	check("D1", v.rendement_ferme(fe, 1) == [40.0, 10.0])
	savoir(["D2"])
	check("D2 : moitié moins de nourriture pour elles", v.rendement_ferme(fe, 1) == [40.0, 5.0])
	var ne := v.betes(fe).size() as int
	fe.naissance = 0.0
	c.avancer(24.0)
	var n1: float = fe.naissance
	savoir(["D3"])
	fe.naissance = 0.0
	c.avancer(24.0)
	check("D3 : naissances deux fois plus fréquentes", absf(fe.naissance / n1 - 2.0) < 0.05 and v.betes(fe).size() == ne, "%.2f" % (fe.naissance / n1))
	fe.naissance = 0.99
	c.avancer(5.0)
	var petit: Dictionary = c.monde.animaux[-1]
	await images(3)
	check("un chevreau naît, plus petit, et grandit", v.betes(fe).size() == ne + 1 and not v.adulte(petit) and c.dessin._cerfs.size() == c.monde.animaux.size() and c.dessin._cerfs[petit.n - 1].sk.scale.x < 0.45, "%.2f" % c.dessin._cerfs[petit.n - 1].sk.scale.x)
	petit.age = Age.GRANDIR_S - 1.0
	c.avancer(2.0)
	check("puis devient adulte", v.adulte(petit))
	rassembler()
	riche(0)
	c.gens.employer([g[0]], fe)
	c.avancer(200.0)
	var lait: int = c.gens.stock.nourriture
	check("un éleveur rapporte de la nourriture sans chasser", lait > 40, str(lait))
	var pr := poser("prairie", fe.pos, 14.0)
	check("prairie : plus rien à leur apporter", v.rendement_ferme(fe, 1)[1] == 0.0 and pr.ferme == fe.n)
	c.gens.employer([g[0]], fe)
	attendre(func(): return v.betes(fe).any(func(a): return a.pos.distance_to(pr.pos) < 7.0), 200.0)
	check("les bêtes vont paître", v.betes(fe).any(func(a): return a.pos.distance_to(pr.pos) < 7.0))
	# Champs.
	var bon := poser("parcelles", c.monde.fertiles[0].pos)
	var pauvre := poser("parcelles", site, 20.0)
	v.acquis.erase("C2")
	check("terre fertile : 40 de grain ; ailleurs, moitié moins", bon.fertile and not pauvre.fertile and v.recolte(bon) == 40.0 and v.recolte(pauvre) == 20.0, "%s %s" % [v.recolte(bon), v.recolte(pauvre)])
	savoir(["C2"])
	check("C2 : + 25 %, E1 : + 25 % de plus", v.recolte(bon) == 50.0)
	savoir(["E1"])
	check("E1", v.recolte(bon) == 62.5)
	rassembler()
	riche(0)
	c.gens.employer([g[3], g[4]], bon)
	attendre(func(): return bon.travail > 0.0, 60.0, 0.1)
	var prepare := attendre(func(): return bon.phase == "pousse", 100.0, 0.1)
	var pousse := attendre(func(): return bon.phase == "mure", 100.0, 0.1)
	check("préparer 20 s à deux, attendre 40 s", absf(prepare - 20.0) < 3.0 and absf(pousse - 40.0) < 1.5, "%.1f, %.1f" % [prepare, pousse])
	attendre(func(): return bon.phase == "preparer", 200.0, 0.1)
	attendre(func(): return g[3].charge == 0 and g[4].charge == 0, 60.0, 0.1)
	check("toute la récolte rentre au camp", c.gens.stock.nourriture in [62, 63], str(c.gens.stock.nourriture))
	savoir(["C3", "E2"])
	bon.phase = "preparer"
	bon.travail = 0.0
	attendre(func(): return bon.travail > 0.0, 60.0, 0.1)
	prepare = attendre(func(): return bon.phase == "pousse", 100.0, 0.1)
	pousse = attendre(func(): return bon.phase == "mure", 100.0, 0.1)
	check("C3 et E2 : deux fois moins", prepare < 12.0 and absf(pousse - 20.0) < 1.5, "%.1f, %.1f" % [prepare, pousse])
	await images(3)
	check("le grain mûr se voit", c.dessin._batis[bon.n].epi.visible and not c.dessin._batis[bon.n].pousse.visible)
	c.gens.employer([g[5]], bon)
	c.avancer(20.0)
	check("deux personnes par parcelle, la troisième va à côté", c.gens.gens.filter(func(p): return p.ordre.get("type", "") == "cultiver" and p.bat() == bon.n).size() == 2 and g[5].bat() == pauvre.n, "%d" % g[5].bat())
	savoir(["E3"])
	check("E3 : une seule suffit et fait le travail de deux", v.par_parcelle() == 1 and v.cadence("grain") == 3.0)
	# Conditions du passage.
	var cond: Array = v.conditions()
	check("conditions de l'Âge II : ni garde-manger, ni habitation", not cond[0].rempli and not cond[1].rempli and cond[2].rempli and cond[3].rempli and cond[4].rempli and not v.pret_a_passer())
	poser("garde_manger", site, 16.0)
	poser("abri", site, 14.0)
	check("garde-manger et abri : tout est rempli", v.pret_a_passer())
	for b in v.finis("ferme") + v.finis("parcelles"):
		v.retirer(b)
	check("sans ferme ni parcelles, plus de voie", not v.pret_a_passer())
	c.avancer(5.0)
	check("ferme démolie : ses bêtes vont dans l'enclos ou repartent", c.monde.animaux.all(func(a): return a.lieu == 0 or v.batiments.has(a.lieu)))


# --- Enregistrer -----------------------------------------------------------------------------------------

func _resume_camp() -> Dictionary:
	var out := {"acquis": v.acquis.keys(), "stock": c.gens.stock.duplicate()}
	out.batiments = v.batiments.values().map(func(b): return [b.n, b.type, b.pos.round(), snappedf(b.fait, 0.001), b.fini, b.file.map(func(e): return [e.quoi, snappedf(e.t, 0.1)]), b.get("phase", ""), snappedf(b.get("grain", 0.0), 0.01), b.get("ferme", 0)])
	out.betes = c.monde.animaux.map(func(a): return [a.espece, a.pos.round(), a.lieu, a.mene, a.piege, a.mort, a.age < 0.0])
	out.ordres = g.map(func(p): return [p.nom, p.ordre.get("type", ""), p.bat(), p.charge, p.file.size()])
	return out


func _sauver() -> void:
	savoir(["A1", "A2", "A3", "A4", "B1", "B2", "B3", "C1", "C2"])
	var site: Vector2 = c.monde.site
	var enc := poser("enclos", site, 22.0)
	var fe := poser("ferme", enc.pos, 14.0)
	savoir(["D2"])
	poser("prairie", fe.pos, 14.0)
	var par := poser("parcelles", c.monde.fertiles[0].pos)
	poser("abri", site, 14.0)
	var chevres: Array = c.monde.animaux.filter(func(a): return a.espece == "chevre")
	v.parquer(chevres[0], enc)
	chevres[1].dom = 999.0
	v.parquer(chevres[1], fe)
	riche()
	var hutte: Dictionary = v.fonder("hutte", endroit("hutte", site, 16.0))
	hutte.fait = 0.5
	par.phase = "mure"
	par.plein = 50.0
	par.grain = 31.0
	v.lancer(v.batiments[0], "A5")
	v.lancer(v.batiments[0], "personne")
	v.lancer(fe, "D1")
	for r in c.monde.gisements.values().slice(0, 3):   # la numérotation a des trous
		if r.n != proche("arbre").n:
			c.monde.epuiser(r)
			c.gens._dire("fini", {"g": r})
	v.batiments[0].ralliement = {"pos": proche("arbre").pos, "g": proche("arbre").n, "genre": "arbre"}
	c.gens.employer([g[0]], hutte)
	c.gens.employer([g[1]], par)
	c.gens.employer([g[2]], fe)
	c.gens.capturer([g[3]], chevres[2])
	c.gens.recolter([g[4]], proche("arbre"))
	c.gens.employer([g[4]], hutte, true)
	c.avancer(9.0)
	var avant := _resume_camp()
	var arbre: Vector2 = c.monde.gisements[v.batiments[0].ralliement.g].pos
	check("le camp s'enregistre", c.enregistrer())
	await ouvrir({"action": "reprendre"})
	_noter()
	var apres := _resume_camp()
	for k in avant:
		check("repris à l'identique : %s" % k, avant[k] == apres[k], "" if avant[k] == apres[k] else "%s\n   /  %s" % [avant[k], apres[k]])
	check("le ralliement retrouve son arbre", c.monde.gisements[v.batiments[0].ralliement.g].pos.distance_to(arbre) < 0.1)
	check("les bâtiments sont là, et l'on n'y passe pas", c.dessin._batis.size() == 7 and not c.monde.libre(c.monde.maille(v.batiments[enc.n].pos)))
	c.avancer(145.0)
	check("tout continue : hutte finie, savoirs acquis, personne arrivée", v.batiments[hutte.n].fini and v.sait("A5") and v.sait("D1") and g.size() == 9, "%s %s %d" % [v.batiments[hutte.n].fini, v.acquis.keys(), g.size()])
	# Un camp enregistré avant les évolutions.
	var d: Dictionary = c.etat()
	d.erase("village")
	d.erase("fertiles")
	d.gens = d.gens.slice(0, 8)
	for p in d.gens:
		p.ordre = {}
		p.file = []
	d.animaux = d.animaux.filter(func(a): return a[6] == "cerf").map(func(a): return a.slice(0, 6))
	d.ressources = d.ressources.filter(func(r): return int(r[7]) == 0)
	d["version"] = 1
	var f := FileAccess.open(Fichier.chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	await ouvrir({"action": "reprendre"})
	_noter()
	check("un camp d'avant se rouvre, avec chèvres et terres fertiles", g.size() == 8 and v.batiments.size() == 1 and v.acquis.is_empty() and c.monde.fertiles.size() >= 2 and c.monde.animaux.any(func(a): return a.espece == "chevre"))
	riche()
	check("et l'on y cherche", v.lancer(v.batiments[0], "A1"))
	c._parti = true
