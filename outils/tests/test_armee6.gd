extends "res://outils/tests/test_armee5.gd"
## L'armée de l'Âge VI : le fort moderne et la réserve, les armes à répétition, l'artillerie rayée, les fusils des
## pillards et leur fort retranché. En neuf parties, à lancer en même temps :
## godot --headless --path . -s res://outils/tests/test_armee6.gd --
## texte|formes|cadence|fort|appel|fusils|prise|fiches|reouvrir
## Sans nom : toutes, l'une après l'autre. Écrit dans user://essai_armee6_*.json.

const Essai := preload("res://bench/ages/essai.gd")
const Reserve := preload("res://bench/ages/reserve.gd")
const TROIS := ["6C2", "6E1", "6E2"]

var es                     # bâtit les rues, comme l'environnement de test
var re                     # la réserve


func _tout() -> void:
	var a := OS.get_cmdline_user_args()
	var parties: Array = Array(a) if not a.is_empty() else ["texte", "formes", "cadence", "fort", "appel", "fusils", "prise", "fiches", "reouvrir"]
	Fichier.chemin = "user://essai_armee6_%s.json" % parties[0]
	Preferences.chemin = "user://essai_armee6_%s.cfg" % parties[0]
	OS.add_logger(journal)
	for p in parties:
		print("--- ", p)
		if p != "texte":
			await _nouveau()
			await _passe()
			await _cite()
			_tenir()
			apprendre(["3A1", "3A2", "3A4", "3D4", "3E1", "3E2"])
			await _ville()
			apprendre(["4A3", "4A4", "4C2", "4E1", "4E2"])
			var arme: bool = not p in ["fusils", "prise"]   # ceux-là regardent leur fort
			if arme:
				chat = batir_("chateau", 30.0)
				ars = batir_("arsenal", 30.0)
			await _ville()
			apprendre(["5A1", "5A2", "5A3", "5E1", "5E2", "5E3", "F1"])
			if arme:
				man = batir_("manufacture_armes", 30.0)
			if p != "fusils":   # celui-là regarde ce que le passage change
				await _ville()
				if p != "formes":
					apprendre(["6A1", "6A2"])
		await call("_" + p)
	check("aucune erreur de script", journal.erreurs.is_empty(), str(journal.erreurs).left(300))
	OS.remove_logger(journal)
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


func _tenir() -> void:
	super()
	re = v.reserve
	es = Essai.new(c)


## Une rue de maisons ou de fabriques, avec quelqu'un dans chacune, et tant de personnes à diriger.
func habiter(types: Array, n: int) -> void:
	for t in types:
		es.peupler_zone(t)
	es.loger_tous(n)
	es.peuple(n)
	riche(9000)


## Tous ceux qui ne gardent pas leur fort sont tombés : le raid finit.
func abattre() -> void:
	for x in k.pillards.duplicate():
		if not x.garde:
			x.vie = 0.1
			k.toucher(x, 99999.0, null)
	c.avancer(1.0)


func fusilier(q: Vector2):
	var x = pillard(q)
	x.fusil = true
	return x


# --- Le document ----------------------------------------------------------------------------------------------

func _texte() -> void:
	var six := FileAccess.get_file_as_string(ARBRE).get_slice("## Âge VI :", 1).get_slice("\n## ", 0)
	check("le document nomme la réserve, les fusils et l'artillerie", ["| C2 | Fortifications et réserve | Fort moderne | rien | moyenne | Ouvre la mobilisation : 1 habitant sur 20 prend les armes en cas d'alerte", "| E1 | Armes à répétition | Manufacture d'armes |", "| E2 | Artillerie rayée | Manufacture d'armes |"].all(func(x): return six.contains(x)))
	check("les trois effets sont ceux du document", TROIS.all(func(e): return six.contains(Age6.EVOS[e][4])), str(TROIS.map(func(e): return Age6.EVOS[e][4])))
	check("et leurs lieux, leurs tailles", TROIS.map(func(e): return [Age6.EVOS[e][1], Age6.EVOS[e][3]]) == [["chateau", "moyenne"], ["manufacture_armes", "moyenne"], ["manufacture_armes", "moyenne"]])
	check("leurs nombres aussi", Age6.RESERVE == 20 and Age6.CADENCE == 2.0 and Age6.RAYURE == 1.5)
	check("le fort moderne remplace la forteresse, après la Sidérurgie", six.contains("| Fort moderne | Forteresse bastionnée (V) | A2 |") and Age6.FORMES.chateau.nom == "Fort moderne" and Age6.FORMES.chateau.demande2 == ["5E3", "6A2"])
	check("la manufacture d'armes aussi suit la Sidérurgie", Age6.FORMES.manufacture_armes.nom == "Manufacture d'armes" and Age6.FORMES.manufacture_armes.demande2 == ["6A2"])
	check("la dernière évolution de l'âge est là", Age6.EVOS.size() == 14 and Age6.BRANCHES.map(func(b): return b[0]) == ["A", "B", "C", "D", "E"])
	check("un fort moderne atteint les canons des pillards", Age6.REGION > Age5.CANON_PORTEE and Age4.REGION < Age5.CANON_PORTEE)
	check("un fusil de pillard porte un peu moins que les vôtres, et bien plus que ses poings", Age6.FUSIL_PORTEE < 20.0 * Age5.SOLDATS.mousquetaire.portee and Age6.FUSIL_PORTEE > k_pres())
	var ap: Dictionary = Age6.SOLDATS.reserviste
	var fu: Dictionary = Age5.SOLDATS.mousquetaire
	check("un réserviste : le fusil d'un fusilier, en moins bon", ap.coup_s == fu.coup_s and ap.portee == fu.portee and ap.degats < fu.degats and ap.vie < fu.vie and ap.jet == "balle")
	check("il ne se forme pas", not Age2.COMMANDES.has("reserviste") and Age2.COMBATTANTS.has("reserviste") and ap.prix.is_empty())
	check("le canon peut être rayé, pas la bombarde", Age5.SOLDATS.canon.raye == "6E2" and not Age4.SOLDATS.bombarde.has("raye"))
	var icones: Dictionary = load("res://bench/ui_fx.gd").ICON_PATHS
	check("chaque icône existe", (TROIS.map(func(e): return Age6.EVOS[e][5]) + [ap.icone, Age6.TENUES.mousquetaire.icone, Age6.FORMES.chateau.icone, Age6.FORMES.manufacture_armes.icone]).all(func(x): return icones.has(x)))
	var A = Dessin.Armee
	var ouvrages: Array = [Age6.FORMES.chateau.modele, Age6.FORMES.manufacture_armes.modele]
	var modeles: Array = [A.CANON_ACIER, A.CANON_ACIER + "_TUBE", A.CANON_ACIER + "_ROUE"] + ["MUR", "PORTE", "TOUR", "DONJON"].map(func(m): return A.RETRANCHE + m) + ouvrages + ouvrages.map(func(m): return m + "_OS")
	check("chaque modèle existe", modeles.all(func(m): return ResourceLoader.exists(Dessin._chemin(m))), str(modeles.filter(func(m): return not ResourceLoader.exists(Dessin._chemin(m)))))
	var formes: Array = Corps.DE_DRAP.map(func(x): return Corps.maille_armure(x, false))
	check("les uniformes sont tous là", formes.size() == 6 and formes.all(func(m): return m.get_surface_count() > 0 and m.get_aabb().size.y > 0.8))
	check("plus personne ne porte le buffle", Corps.DE_BUFFLE.filter(func(x): return x != "pillard_morion").all(func(x): return Corps.MODERNES.has(x)) and Corps.MODERNES.values().all(func(x): return x in Corps.DE_DRAP))
	check("le fusil est plus long qu'un mousquet n'est épais", Corps._objet("fusil").get_aabb().size.z > 1.5 and Corps._objet("fusil").get_aabb().size.x < 0.2, str(Corps._objet("fusil").get_aabb()))
	check("les phrases du document sont dans l'aide", TROIS.all(func(e): return Age6.NOTES.has(e)))


func k_pres() -> float:
	return preload("res://bench/ages/combat.gd").PRES


# --- Les bâtiments et ce qu'ils forment ---------------------------------------------------------------------------

func _formes() -> void:
	riche(9000)
	check("au début de l'âge, ce sont toujours la forteresse et la manufacture de la Renaissance", v.infos(chat).nom == "Forteresse bastionnée" and "AGE05" in v.infos(man).modele, "%s %s" % [v.infos(chat).nom, v.infos(man).modele])
	check("la forteresse garde sa portée", ch.region() == Age4.REGION and not ch.moderne() and ch.au() == "à la forteresse")
	check("ses recherches attendent la Sidérurgie", v.empeche(chat, "6C2") == "Demande : Sidérurgie" and v.empeche(man, "6E1") == "Demande : Sidérurgie", "%s / %s" % [v.empeche(chat, "6C2"), v.empeche(man, "6E1")])
	check("la manufacture ne fait pas encore de canon", not v.se_lance("canon", "manufacture_armes") and v.se_lance("mousquetaire", "manufacture_armes"))
	check("un fusilier s'appelle déjà ainsi", v.nom("mousquetaire") == "Fusilier" and v.icone("mousquetaire") == "fusil" and v.commande("mousquetaire").prix == Age5.SOLDATS.mousquetaire.prix, v.nom("mousquetaire"))
	var place: Vector2 = chat.pos
	apprendre(["6A1", "6A2"])
	check("la Sidérurgie en fait un Fort moderne, au même endroit", v.infos(chat).nom == "Fort moderne" and chat.pos == place and v.en_service(chat) and ch.moderne(), v.infos(chat).nom)
	check("son nom suit partout", ch.le_nom() == "le fort" and ch.au() == "au fort" and ch.du() == "du fort" and ch.complet() == "Le fort est plein.")
	check("il défend soixante mètres", ch.region() == 60.0)
	check("la manufacture passe à l'acier", "AGE06" in v.infos(man).modele and v.se_lance("canon", "manufacture_armes"), v.infos(man).modele)
	check("neufs, ils ne prennent que du fer", v.forme("chateau").bois == 0 and v.forme("chateau").pierre == 1200 and v.forme("manufacture_armes").pierre == 500)
	for e in [[chat, "6C2"], [man, "6E1"], [man, "6E2"]]:
		var s: Dictionary = c.gens.stock.duplicate()
		check("%s se cherche là : 1 000 pièces, 500 fer" % v.nom(e[1]), v.lancer(e[0], e[1]) and s["or"] - c.gens.stock["or"] == 1000 and s.pierre - c.gens.stock.pierre == 500, "%s %s %s" % [v.empeche(e[0], e[1]), s, c.gens.stock])
	attendre(func(): return TROIS.all(func(e): return v.sait(e)), 2500.0, 1.0)
	check("et finit par aboutir", TROIS.all(func(e): return v.sait(e)), str(v.acquis.keys()))
	# De bout en bout.
	peuple(8)
	riche(3000)
	check("la manufacture et la fonderie d'artillerie font toutes deux des canons", v.empeche(man, "canon") == "" and v.empeche(ars, "canon") == "", "%s %s" % [v.empeche(man, "canon"), v.empeche(ars, "canon")])
	check("mais la bombarde reste à la fonderie", not v.se_lance("bombarde", "manufacture_armes") and v.empeche(ars, "bombarde") == "")
	check("les prix n'ont pas changé", v.lancer(man, "mousquetaire") and v.lancer(man, "canon") and c.gens.stock.nourriture == 2920 and c.gens.stock.bois == 2850 and c.gens.stock.pierre == 2830 and c.gens.stock["or"] == 2740, str(c.gens.stock))
	attendre(func(): return c.gens.combattants().size() == 1, 90.0, 0.5)
	check("un fusilier est prêt, et on le dit ainsi", message().begins_with("Fusilier prêt"), message())
	attendre(func(): return c.gens.combattants().size() == 2, 160.0, 0.5)
	check("puis un canon, de la manufacture", c.gens.combattants().map(func(p): return p.arme) == ["mousquetaire", "canon"], str(c.gens.combattants().map(func(p): return p.arme)))
	await images(3)
	check("à l'écran aussi", "AGE06_FORT" in modele(chat).resource_path and "AGE06_MANUFACTURE_ARMES" in modele(man).resource_path, modele(chat).resource_path)


# --- Tirer plus vite, tirer plus loin -------------------------------------------------------------------------------

func _cadence() -> void:
	var ou := plaine()
	var S_ := {"mousquetaire": 2.2, "reserviste": 2.2, "arbaletrier": 2.2, "canon": 5.0, "bombarde": 5.0}
	var rythme := func(arme: String) -> int:
		var x = pillard(ou, true)
		x.vie = 1e7
		var p = lever([[1, arme]], ou)[0]
		p.pos = ou + Vector2(9, 0)
		p.vie = 1e7
		c.gens.attaquer([p], x)
		attendre(func(): return x.vie < 1e7, 14.0, 0.05)
		dits = []
		c.avancer(22.0)
		var n := dit("coup_de_feu").filter(func(e): return e.par == p.n).size()
		renvoyer([p])
		sans_pillards()
		return n
	var volees := func() -> int:
		var x = pillard(a_(chat, 40.0))
		x.vie = 1e7
		chat["tir"] = 0.0
		var n := 0
		var avant := 0.0
		for i in 400:
			ch.avancer(chat, 0.05)
			n += int(chat.tir < avant)
			avant = chat.tir
		sans_pillards()
		return n
	check("avant : un coup toutes les 2,2 s", S_.keys().all(func(a): return v.coup_s(Age2.COMBATTANTS[a]) == S_[a]), str(S_.keys().map(func(a): return v.coup_s(Age2.COMBATTANTS[a]))))
	var fu: int = rythme.call("mousquetaire")
	var vo: int = volees.call()
	check("un fusilier tire dix fois en 22 s, le fort dix volées en 20 s", absi(fu - 10) <= 1 and absi(vo - 10) <= 1, "%d %d" % [fu, vo])
	apprendre(["6E1"])
	check("les fusils tirent deux fois plus vite, et rien d'autre", v.coup_s(Age2.COMBATTANTS.mousquetaire) == 1.1 and v.coup_s(Age2.COMBATTANTS.reserviste) == 1.1 and ["arbaletrier", "canon", "bombarde"].all(func(a): return v.coup_s(Age2.COMBATTANTS[a]) == S_[a]))
	var fu2: int = rythme.call("mousquetaire")
	var vo2: int = volees.call()
	check("vingt fois en 22 s, et vingt volées en 20 s", absi(fu2 - 20) <= 1 and absi(vo2 - 20) <= 1, "%d %d" % [fu2, vo2])
	check("un réserviste aussi", absi(rythme.call("reserviste") - 20) <= 1)
	# Le canon rayé.
	var pt := porte()
	var portee := func(arme: String) -> float:
		var p = lever([[1, arme]], devant(90.0))[0]
		pt.vie = 1e9
		c.gens.assaillir([p], pt.n)
		attendre(func(): return pt.vie < 1e9, 240.0, 0.1)
		var d: float = p.pos.distance_to(pt.pos)
		renvoyer([p])
		k.tirs.clear()
		return d
	for x in r.gardes():
		k.pillards.erase(x)
	r._releve = -1e9
	check("avant : le canon porte à quarante mètres", v.portee_de(Age2.COMBATTANTS.canon) == 40.0)
	var ca: float = portee.call("canon")
	apprendre(["6E2"])
	check("l'Artillerie rayée porte le canon à soixante, et lui seul", v.portee_de(Age2.COMBATTANTS.canon) == 60.0 and v.portee_de(Age2.COMBATTANTS.bombarde) == 40.0 and v.portee_de(Age2.COMBATTANTS.mousquetaire) == 26.0, str(["canon", "bombarde", "mousquetaire"].map(func(a): return v.portee_de(Age2.COMBATTANTS[a]))))
	var ca2: float = portee.call("canon")
	var bo: float = portee.call("bombarde")
	check("il s'arrête d'autant plus loin de leur porte", ca2 > ca + 15.0 and ca2 <= 63.0 and bo < ca + 4.0, "%.0f, puis %.0f ; bombarde %.0f" % [ca, ca2, bo])


# --- Le fort moderne et les canons des pillards ---------------------------------------------------------------------

func _fort() -> void:
	riche(3000)
	peuple(10)
	k.dans = 1e9
	var loin = pillard(a_(chat, 66.0))
	var pres_ = pillard(a_(chat, 55.0))
	for x in [loin, pres_]:
		x.vie = 1e7
	chat["tir"] = 0.0
	for i in 200:
		ch.avancer(chat, 0.05)
	check("il vise à 55 m, pas à 66", ch.cibles(chat) == [pres_], str(ch.cibles(chat).size()))
	sans_pillards()
	# Un canon des pillards s'arrête à portée de ses fusils.
	var x = canonnier(a_(chat, 78.0))
	dits = []
	attendre(func(): return x.fait == "canonne", 120.0, 0.1)
	check("il s'arrête à moins de 50 m", x.pos.distance_to(chat.pos) <= Age5.CANON_PORTEE, "%.1f" % x.pos.distance_to(chat.pos))
	var t := attendre(func(): return x.vie <= 0.0 or not x in k.pillards, 200.0, 0.1)
	check("le fort l'abat à lui seul", not x in k.pillards and chat.fini and dit("chateau_tombe").is_empty(), "%.0f s, vie %.0f, fort %s" % [t, x.vie, chat.get("pv", "entier")])
	c.avancer(1.0)
	sans_pillards()
	# Aussi solide que la forteresse.
	x = canonnier(a_(chat, 49.0))
	x.vie = 1e9
	chat.erase("pv")
	attendre(func(): return chat.has("pv"), 30.0, 0.1)
	check("un boulet lui prend 67 points, comme à la forteresse, sur 4 500 : la Sidérurgie le renforce", k.mur_plein(chat) == 4500.0 and pres(4500.0 - chat.get("pv", 0.0), 200.0 / 3.0, 0.2), str(chat.get("pv", 0.0)))
	check("on sait ce que le canonnier vise", k.activite(x) == "Bombarde le fort", k.activite(x))
	chat.pv = 10.0
	attendre(func(): return not chat.fini, 60.0, 0.1)
	check("en ruine, le message dit le fort", message().begins_with("Le fort est en ruine"), message())
	sans_pillards()
	v.batir(chat, 1, 10000.0)
	# Un raid entier contre le fort seul.
	dits = []
	c.gens.gens = c.gens.gens.filter(func(p): return p.arme == "")
	var avant: int = c.gens.gens.size()
	k.attaquer(16)
	t = attendre(func(): return not k.en_cours(), 420.0, 0.2)
	check("un raid de seize ne le prend pas", chat.fini and not k.en_cours() and c.gens.gens.size() == avant and dit("raid_fini").size() == 1, "%.0f s, %s" % [t, dit("raid_fini")])
	# Les abrités tirent aussi, le fort plein le dit.
	c.gens.abriter(c.gens.gens.slice(0, 5), chat)
	attendre(func(): return ch.abrites(chat).size() == 5, 120.0)
	check("qui s'y abrite tire avec la garnison", ch.tireurs(chat) == Age4.TIREURS + 1 and c.gens.activite(ch.abrites(chat)[0]) == "À l'abri du fort", "%d %s" % [ch.tireurs(chat), c.gens.activite(ch.abrites(chat)[0])])
	ch.sortir(chat)


# --- La réserve ------------------------------------------------------------------------------------------------------

func _appel() -> void:
	habiter(["residentielle", "industrielle"], 24)
	c.combat.dans = 1e9
	var tenants: Array = c.gens.gens.filter(func(p): return p.habitant > 0)
	check("des habitants installés, et d'autres que l'on dirige", tenants.size() >= 4 and c.gens.gens.size() - tenants.size() >= 24, "%d %d" % [tenants.size(), c.gens.gens.size()])
	check("sans l'évolution, personne", re.refuse() == "Demande : Fortifications et réserve" and re.lever(c.monde.site).is_empty())
	k.attaquer(6)
	check("un raid passe, et chacun reste à son ouvrage", re.appeles().is_empty() and dit("reserve").is_empty())
	abattre()
	apprendre(["6C2"])
	v.zones.maison(tenants[0]).membres = 40.0   # une grande ville
	v.zones.perimer()
	v.zones._compter()
	@warning_ignore("integer_division")
	check("un habitant sur vingt, au moins un", re.combien() == v.habitants() / 20 and v.habitants() >= 60, "%d sur %d" % [re.combien(), v.habitants()])
	check("elle ne se lève pas sans alerte", re.refuse() == "La réserve ne se lève qu'en cas d'alerte, quand un raid arrive" and re.lever(c.monde.site).is_empty(), re.refuse())
	# Une fabrique dont le maître part : elle ferme.
	var maitre: Array = tenants.filter(func(p): return v.zones.maison(p).type == "fabrique")
	check("quelqu'un tient une fabrique", not maitre.is_empty())
	tenants.map(func(p): p.pos = c.monde.site + Vector2(0, 9))
	maitre[0].pos = v.devant(chat, 5.0)   # le plus près du fort : il part le premier
	maitre[0].vie = v.vie_max(maitre[0]) * 0.5
	var avant: Array = tenants.map(func(p): return p.habitant)
	dits = []
	k.attaquer(8)
	var l: Array = re.appeles()
	check("un raid arrive : ils prennent les armes", l.size() == re.combien() and l.size() >= 3 and dit("reserve").size() == 1, "%d %d" % [l.size(), dit("reserve").size()])
	check("l'annonce le dit, après celle du raid", "pillards" in message() and "%d réservistes prennent les armes et se rangent devant le fort" % l.size() in message(), message())
	check("les habitants installés d'abord, le plus proche du fort en tête", l.all(func(p): return p.habitant > 0) and maitre[0] in l, str(l.map(func(p): return p.habitant)))
	check("chacun a un fusil et obéit", l.all(func(p): return p.arme == "reserviste" and p.obeit() and p.absente()) and tenants.filter(func(p): return not p in l).all(func(p): return not p.obeit()))
	check("un blessé reste blessé", pres(maitre[0].vie, 0.5 * v.vie_max(maitre[0]), 0.6) and v.vie_max(maitre[0]) > 0.0, "%.1f sur %.1f" % [maitre[0].vie, v.vie_max(maitre[0])])
	check("sa fabrique ferme", not v.zones._tenue(v.zones.maison(maitre[0])) and "est mobilisé" in c.hud._etat_batiment(v.zones.maison(maitre[0])), c.hud._etat_batiment(v.zones.maison(maitre[0])))
	check("on sait ce qu'il fait", l.any(func(p): return c.gens.activite(p) == "Rejoint la réserve"), str(l.map(func(p): return c.gens.activite(p))))
	check("la réserve ne se lève pas deux fois", re.refuse() == "La réserve est déjà levée" and re.lever(c.monde.site).is_empty())
	for x in k.pillards:   # le temps de voir où ils se rangent
		if not x.garde:
			x.pos = x.sortie
			x.etat = "attend"
	k.pillards.filter(func(x): return not x.garde).map(func(x): x.vie = 1e7)
	attendre(func(): return l.all(func(p): return p.etat in ["repos", "combat"]), 90.0, 0.2)
	check("ils se rangent devant le fort", l.all(func(p): return p.pos.distance_to(v.devant(chat, 4.0)) < 12.0 or p.etat == "combat"), str(l.map(func(p): return "%.0f %s" % [p.pos.distance_to(v.devant(chat, 4.0)), p.etat])))
	c.gens.aller([l[0]], c.monde.point_libre(chat.pos + Vector2(0, 26)))
	check("et se dirigent comme des soldats", l[0].ordre.get("type", "") == "aller", str(l[0].ordre))
	abattre()
	check("le raid fini, chacun rend son arme", re.appeles().is_empty() and dit("reserve_rentre").size() == 1 and dit("reserve_rentre")[0].nb == l.size())
	check("et rentre chez soi", tenants.map(func(p): return p.habitant) == avant and l.all(func(p): return p.arme == "" and not p.obeit() and v.zones.maison(p).get("habitant", 0) == p.n), "%s %s" % [avant, tenants.map(func(p): return p.habitant)])
	attendre(func(): return v.zones._tenue(v.zones.maison(maitre[0])), 20.0)
	check("la fabrique rouvre", v.zones._tenue(v.zones.maison(maitre[0])))
	# Sur ordre seulement.
	re.d_office = false
	dits = []
	k.attaquer(5)
	check("si l'on préfère, elle attend un ordre", re.appeles().is_empty() and dit("reserve").is_empty() and re.refuse() == "", re.refuse())
	check("on la lève", re.lever(c.monde.site).size() == re.combien() and not dit("reserve")[0].raid)
	check("on la renvoie avant la fin", re.renvoyer() == re.combien() and re.appeles().is_empty() and k.en_cours())
	abattre()
	re.d_office = true
	# Le drapeau du fort, si l'on en a mis un.
	var q: Vector2 = c.monde.point_libre(chat.pos + Vector2(0, 30))
	chat.ralliement = {"pos": q}
	k.attaquer(5)
	check("ils vont au drapeau du fort", re.appeles().all(func(p): return p.ordre.pos.distance_to(q) < 8.0), str(re.appeles().map(func(p): return p.ordre.get("pos", ""))))
	# Un mort ne rentre pas ; sa maison se libère.
	var mort = re.appeles()[0]
	var logis: Dictionary = v.zones.maison(mort)
	var autres: int = re.appeles().size() - 1
	c.gens.mourir(mort)
	abattre()
	check("un réserviste mort laisse sa maison", logis.get("habitant", 0) != mort.n and dit("reserve_rentre")[-1].nb == autres, "%s %s" % [logis.get("habitant", 0), dit("reserve_rentre")])
	# Pas de fort : pas de réserve.
	ch._tomber(chat)
	k.attaquer(5)
	check("sans fort en service, personne n'a d'arme", re.refuse() == "Il faut un fort moderne en service" and re.appeles().is_empty(), re.refuse())
	abattre()
	v.batir(chat, 1, 10000.0)
	# Sans habitants installés : ceux que l'on dirige, qui reprennent leur ouvrage.
	for p in c.gens.gens.filter(func(x): return x.habitant > 0):
		c.gens.mourir(p)
	peuple(44)
	var cueille: Array = c.gens.gens.filter(func(p): return p.arme == "")
	var arbre: Dictionary = proche("arbre")
	c.gens.recolter(cueille, arbre)
	c.avancer(2.0)
	var abrite = cueille[0]
	abrite.pos = v.devant(chat, 5.0)   # le plus près du fort : il partirait le premier
	c.gens.abriter([abrite], chat)
	c.avancer(1.0)
	k.attaquer(5)
	l = re.appeles()
	check("sans habitants installés, on appelle ceux que l'on dirige", l.size() == re.combien() and l.size() == v.habitants() / 20 and l.all(func(p): return p.rappel.get("type", "") == "recolter"), "%d %s" % [l.size(), l.map(func(p): return p.rappel.get("type", ""))])
	check("pas qui s'abrite", not abrite in l)
	abattre()
	check("après, ils retournent à leur arbre", l.all(func(p): return p.ordre.get("type", "") == "recolter" and p.rappel.is_empty()), str(l.map(func(p): return p.ordre.get("type", ""))))


# --- Les pillards de l'Âge VI ------------------------------------------------------------------------------------------

func _fusils() -> void:
	riche(3000)
	peuple(8)
	check("à l'Âge V : pas de fusil, quinze pillards au plus", k.nombre_max() == 15 and r.bastion and not r.retranche)
	k.attaquer(12)
	check("aucun fusil dans leurs raids", k.pillards.all(func(x): return not x.fusil))
	sans_pillards()
	dits = []
	k.dans = 5.0
	await _passer_et_regarder()
	var q: Vector2 = r.pos
	check("à l'Âge VI, leur fort est retranché, au même endroit", r.debout() and r.retranche and r.bastion and r.pierre and r.pos == q and dit("repaire_refait").size() == 1)
	check("entier : 41 pièces neuves, douze gardes en armure", r.pieces.size() == 41 and r.pieces.values().all(func(m): return m.vie == Repaire.plein(m)) and r.gardes().size() == Age3.GARDES and r.gardes().all(func(x): return x.armure) and ferme(), "%d %d" % [r.pieces.size(), r.gardes().size()])
	check("du répit au moins jusqu'au prochain raid", k.dans >= 3.9 * JOUR, "%.1f j" % (k.dans / JOUR))
	check("la fenêtre du passage le dit", ["Le fort des pillards", "retranché", "fusil", "Fortifications et réserve", "sur 20"].all(func(m): return m in _fenetre_dite), _fenetre_dite.left(700))
	# Des raids plus nombreux, un fusil sur deux.
	check("trente pillards au plus", k.nombre_max() == 30)
	k.attaquer(20)
	var l: Array = k.pillards.filter(func(x): return not x.garde)
	check("sur vingt, neuf fusils et deux canons", l.filter(func(x): return x.fusil).size() == 9 and l.filter(func(x): return x.canon).size() == 2 and l.all(func(x): return not (x.canon and x.fusil)), "%d %d" % [l.filter(func(x): return x.fusil).size(), l.filter(func(x): return x.canon).size()])
	check("l'alerte le dit", ", avec 2 canons et 9 fusils" in message(), message())
	sans_pillards()
	# Un fusil tire de loin sur qui porte une arme, et sur lui seul.
	var ou := plaine()
	var x = fusilier(ou)
	x.sortie = ou
	x.vie = 1e7
	var p = lever([[1, "lourd"]], ou + Vector2(15, 0))[0]
	p.vie = 1e7
	var civil = c.gens.gens.filter(func(y): return y.arme == "")[0]
	civil.pos = ou + Vector2(0, 5)
	c.gens.arreter([civil])
	var vie: float = civil.vie
	dits = []
	for i in 600:
		p.pos = ou + Vector2(15, 0)
		p.etat = "repos"
		p.ordre = {}
		civil.pos = ou + Vector2(0, 5)
		c.avancer(0.05)
	var tirs := dit("coup_de_feu").filter(func(e): return e.par == x.n)
	check("il tire toutes les trois secondes, sans s'approcher", absi(tirs.size() - 10) <= 1 and x.pos.distance_to(ou) < 2.5 and x.fait == "tire", "%d, à %.1f m, %s" % [tirs.size(), x.pos.distance_to(ou), x.fait])
	check("deux fois plus fort qu'une massue", tirs.all(func(e): return e.objet == "balle" and pres(e.degats, k.DEGATS * 2.0)), str(tirs.slice(0, 1)))
	check("sur le soldat, pas sur qui n'a pas d'arme", tirs.all(func(e): return e.p == p.n) and civil.vie == vie)
	p.pos = ou + Vector2(30, 0)
	c.avancer(0.5)
	check("hors de portée, il reprend sa route", x.fait != "tire", x.fait)
	renvoyer([p])
	sans_pillards()
	# Sans fusil, il faut qu'on l'approche.
	x = pillard(ou)
	x.sortie = ou
	p = lever([[1, "lourd"]], ou + Vector2(15, 0))[0]
	c.avancer(0.2)
	check("un pillard sans fusil ne s'en prend à personne à quinze mètres", x.cible == 0 and x.fait != "tire", "%d %s" % [x.cible, x.fait])
	renvoyer([p])
	sans_pillards()
	# Leurs gardes.
	var garde = r.gardes()[0]
	p = lever([[1, "lourd"]], devant(20.0))[0]
	p.vie = 1e7
	var ici: Vector2 = c.monde.point_libre(garde.pos + Vector2(r.sens) * 12.0, c.monde.zone(r.devant()))
	dits = []
	for i in 600:
		p.pos = ici
		c.avancer(0.05)
	var par_garde := {}
	for e in dit("coup_de_feu"):
		par_garde[e.par] = par_garde.get(e.par, 0) + 1
	check("leurs gardes tirent deux fois plus vite qu'à l'arquebuse, aussi fort", r.coup_s() == Age3.GARDE_COUP_S and par_garde.values().max() >= 17 and dit("coup_de_feu").all(func(e): return pres(e.degats, k.DEGATS * 2.0)), str(par_garde))
	renvoyer([p])
	await images(4)
	var ar = c.dessin.armee
	check("leur fort est dessiné retranché", ar._pieces.size() == r.pieces.size() and (ar._pieces[1] as MeshInstance3D).mesh == c.dessin._maille(Dessin.Armee.RETRANCHE + "DONJON"))
	check("ses gardes ont un fusil et un caban", r.gardes().all(func(y): return c.dessin._pillards[y.n]._tenu == "fusil" and c.dessin._pillards[y.n]._armure.mesh == Corps.maille_armure("pillard_caban", false)), str(r.gardes().map(func(y): return c.dessin._pillards[y.n]._tenu)))


# --- L'assaut -----------------------------------------------------------------------------------------------------------------

func _prise() -> void:
	riche(3000)
	peuple(8)
	var pt := porte()
	r.frapper(pt, 120.0)
	var coup: float = Repaire.plein(pt) - pt.vie
	r.frapper(pt, 120.0, true)
	check("ses murs valent des bastions", pres(coup, 30.0) and pres(Repaire.plein(pt) - pt.vie - coup, 40.0), "%.0f %.0f" % [coup, Repaire.plein(pt) - pt.vie - coup])
	pt.vie = Repaire.plein(pt)
	var l := lever([[8, "lourd"], [6, "chevalier"], [10, "mousquetaire"], [4, "canon"]], devant(60.0))
	dits = []
	c.gens.assaillir(l, r.mur_pres(devant(30.0)).n)
	var t := attendre(func(): return not r.debout() or debout_(l) == 0, 500.0, 0.2)
	check("quatre canons et vingt-quatre soldats le prennent", not r.debout() and r.detruit and dit("repaire_detruit").size() == 1 and debout_(l) >= 16, "%.0f s, %d debout" % [t, debout_(l)])
	attendre(func(): return k.pillards.is_empty(), 200.0)
	k.dans = 1.0
	c.avancer(JOUR * 2.0)
	check("deux jours, et pas un raid", dit("raid").is_empty() and k.pillards.is_empty())
	check("une cité qui l'a détruit le voit revenir à l'âge suivant", r.fortifier() and r.debout() and r.retranche and not r.detruit)


# --- Ce que l'on voit et ce que l'on touche ---------------------------------------------------------------------------------

func _boutons(n: Node) -> Array:
	return n.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree())


func _bouton(n: Node, mot: String) -> Button:
	var l := _boutons(n).filter(func(b): return mot in b.text)
	return l[0] if not l.is_empty() else null


func _fiches() -> void:
	peuple(8)
	rassembler()
	riche(9000)
	var ord = c.hud.ordres
	await images(4)
	await _choisir_bat(man)
	check("la manufacture propose le fusilier, le canon et ses deux recherches", ["mousquetaire", "canon", "6E1", "6E2"].all(func(x): return case_de(x) != null) and case_de("bombarde") == null, str(ord.cases.map(func(x): return x.code)))
	check("on y lit « fusilier »", "fusilier" in c.village.commande("mousquetaire").court and "fusil" in ord._aide(man, "mousquetaire").to_lower() and "Mousquetaire" not in ord._aide(man, "mousquetaire"), ord._aide(man, "mousquetaire"))
	await appuyer(case_de("6E1"))
	check("un clic lance la recherche", man.file.any(func(e): return e.quoi == "6E1"), "%s %s" % [man.file, message()])
	apprendre(["6E1", "6E2"])
	check("l'aide donne la nouvelle cadence et la nouvelle portée", "1,1 s" in ord._aide(man, "mousquetaire") and "60 m" in ord._aide(man, "canon"), "%s\n%s" % [ord._aide(man, "mousquetaire"), ord._aide(man, "canon")])
	# Les soldats.
	var l := lever([[1, "mousquetaire"], [1, "canon"], [1, "bombarde"], [1, "reserviste"], [1, "lourd"]], devant(56.0))
	await images(4)
	check("la fiche de la manufacture les compte", "1 fusilier" in c.hud._etat_batiment(man) and "1 canon" in c.hud._etat_batiment(man), c.hud._etat_batiment(man))
	var f: Array = l.map(func(p): return c.dessin._figures[p.n])
	check("le fusil en main, l'uniforme sur le dos", f[0]._tenu == "fusil" and f[3]._tenu == "fusil" and f[0]._armure.mesh == Corps.maille_armure("fusilier_fer", l[0].femme) and f[1]._armure.mesh == Corps.maille_armure("artilleur", l[1].femme) and f[3]._armure.mesh == Corps.maille_armure("reserviste", l[3].femme) and f[4]._armure.mesh == Corps.maille_armure("cuirassier", l[4].femme), str(f.map(func(x): return x._tenu)))
	check("le réserviste garde ses habits, le soldat a un pantalon", (f[3].sk.get_node("Maille") as MeshInstance3D).mesh != (f[0].sk.get_node("Maille") as MeshInstance3D).mesh)
	var ar = c.dessin.armee
	var canon: Mesh = (ar._machines[l[1].n].affut.get_child(0) as MeshInstance3D).mesh
	check("son canon est d'acier", canon == c.dessin._maille(Dessin.Armee.CANON_ACIER) and ar._machines[l[1].n].roues.size() == 2)
	# Ceux des pillards.
	k.attaquer(8)
	await images(4)
	var ca: Object = k.pillards.filter(func(y): return y.canon)[0]
	var x: Object = k.pillards.filter(func(y): return y.fusil)[0]
	check("le leur est resté de bronze", (ar._machines[-ca.n].affut.get_child(0) as MeshInstance3D).mesh == c.dessin._maille(Dessin.Armee.CANON))
	check("un fusil dans les mains de qui en a un, une massue pour les autres", c.dessin._pillards[x.n]._tenu == "fusil" and c.dessin._pillards[k.pillards.filter(func(y): return not y.garde and not y.fusil and not y.canon)[0].n]._tenu == "massue")
	c.commandes.choisir([])
	c.commandes.objet = {"genre": "pillard", "n": x.n}
	await images(3)
	check("sa fiche dit qu'il a un fusil", "·  fusil" in textes(c.hud._contenu), textes(c.hud._contenu))
	sans_pillards()
	renvoyer(l)
	# Le fort et la réserve.
	await _choisir_bat(chat)
	check("la fiche du fort", c.hud._titre.text == "Fort moderne" and "1 volée par s, jusqu'à 60" in c.hud._etat_batiment(chat) and not "Réserve" in c.hud._etat_batiment(chat), c.hud._etat_batiment(chat))
	check("sans l'évolution, pas de bouton", _bouton(c.hud._contenu, "réserve") == null and case_de("6C2") != null)
	apprendre(["6C2"])
	await images(4)
	check("la fiche ouverte gagne ses boutons sans qu'on y touche", _bouton(c.hud._contenu, "Lever la réserve") != null)
	check("elle dit combien prendraient les armes", "Réserve : %d habitant" % re.combien() in c.hud._etat_batiment(chat), c.hud._etat_batiment(chat))
	await appuyer(_bouton(c.hud._contenu, "Lever la réserve"))
	check("hors alerte, on dit pourquoi elle ne se lève pas", "qu'en cas d'alerte" in message() and re.appeles().is_empty(), message())
	await appuyer(_bouton(c.hud._contenu, "À chaque raid : oui"))
	await images(3)
	check("un clic : elle attendra un ordre", not re.d_office and _bouton(c.hud._contenu, "À chaque raid : non") != null)
	k.attaquer(5)
	for y in k.pillards:
		y.vie = 1e7
	await _choisir_bat(chat)
	await appuyer(_bouton(c.hud._contenu, "Lever la réserve"))
	await images(3)
	check("pendant un raid, elle se lève", re.appeles().size() == re.combien() and "sous les armes" in c.hud._etat_batiment(chat) and ("prend les armes" in message() or "prennent les armes" in message()), message())
	await appuyer(_bouton(c.hud._contenu, "Renvoyer la réserve"))
	await images(3)
	check("et se renvoie", re.appeles().is_empty() and _bouton(c.hud._contenu, "Lever la réserve") != null)
	sans_pillards()
	c.commandes.choisir([g[0], g[1]])
	voir(chat.pos, 70.0)
	await images(3)
	bouger(ecran(chat.pos, 4.0))
	await images(3)
	check("le pointeur dit « au fort »", c.commandes.intention() == "S'abriter au fort : 50 places", c.commandes.intention())
	ch._tomber(chat)
	await images(4)
	check("en ruine : ses murs ouverts se voient", "AGE06_FORT_OS" in modele(chat).resource_path, modele(chat).resource_path)
	v.batir(chat, 1, 10000.0)
	# La fumée des forges.
	voir(man.pos, 60.0)
	v.vapeur.chauffe = true
	c.dessin.industrie._t = 0.0
	c.dessin.industrie.montrer(0.1)
	check("les cheminées de la manufacture fument quand les machines chauffent", c.dessin.industrie._fumees.get(man.n, []).size() == 2, str(c.dessin.industrie._fumees.keys()))
	# L'arbre, l'aide.
	c.commandes.choisir([])
	c.hud.aide.ouvrir()
	await images(3)
	var aide := textes(c.hud.aide)
	check("l'aide parle de la réserve et du fort moderne", "La réserve" in aide and "un habitant sur 20" in aide and "un fort moderne les atteint" in aide and "le château fort ou le fort moderne" in aide, aide.right(900))
	await touche(KEY_ESCAPE)
	await touche(KEY_T)
	await images(4)
	var dit_ := textes(c.hud.arbre)
	check("l'arbre a la réserve et la branche Armes de l'Âge VI", ["Fortifications et réserve", "Armes à répétition", "Artillerie rayée"].all(func(m): return m in dit_) and not "l'armée de l'Âge VI" in dit_, dit_.left(400))
	await touche(KEY_ESCAPE)


# --- Sauver et reprendre ------------------------------------------------------------------------------------------------------

func _etat6() -> Dictionary:
	return _etat5().merged({
		"retranche": [r.retranche],
		"fusils": k.pillards.map(func(x): return [x.n, x.fusil]),
		"reserve": [v.reserve.d_office, v.reserve.appeles().map(func(p): return [p.n, p.habitant, p.poste, str(p.rappel.get("type", "")), str(p.rappel.get("n", ""))])],
	})


func _reouvrir() -> void:
	habiter(["residentielle"], 60)
	c.combat.dans = 1e9
	apprendre(TROIS)
	var travail: Array = c.gens.gens.filter(func(p): return p.habitant == 0 and p.arme == "")
	c.gens.recolter(travail, proche("arbre"))
	c.avancer(1.0)
	for p in c.gens.gens.filter(func(x): return x.habitant > 0).slice(2):   # deux habitants, puis des bûcherons
		c.gens.mourir(p)
	k.attaquer(10)
	c.avancer(3.0)
	var l: Array = re.appeles()
	check("des habitants et des bûcherons sous les armes", l.size() >= 3 and l.any(func(p): return p.habitant > 0) and l.any(func(p): return p.rappel.get("type", "") == "recolter"), str(l.map(func(p): return [p.habitant, p.rappel.get("type", "")])))
	re.d_office = false
	k.tirs.clear()
	c.enregistrer()
	var avant := _etat6()
	await _rouvrir()
	re = v.reserve
	var apres := _etat6()
	for quoi in avant:
		check("repris : " + quoi, _pareil(avant[quoi], apres[quoi]), "%s\n%s" % [str(avant[quoi]).left(300), str(apres[quoi]).left(300)])
	await images(4)
	check("le fort est redessiné retranché", (c.dessin.armee._pieces[1] as MeshInstance3D).mesh == c.dessin._maille(Dessin.Armee.RETRANCHE + "DONJON"))
	var bucherons: Array = re.appeles().filter(func(p): return p.habitant == 0)
	abattre()
	check("le raid fini, les bûcherons retrouvent leur arbre", re.appeles().is_empty() and not bucherons.is_empty() and bucherons.all(func(p): return p.ordre.get("type", "") == "recolter"), str(bucherons.map(func(p): return p.ordre.get("type", ""))))
	# Une ville d'avant l'armée de l'Âge VI : leur fort se retranche, et rien d'autre ne manque.
	c.enregistrer()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Fichier.chemin))
	check("version du jour", int(d.version) == Fichier.VERSION and Fichier.VERSION >= 23, str(d.version))
	d["version"] = 22
	d.combat.repaire.erase("retranche")
	d.village.erase("reserve")
	for e in d.combat.get("pillards", []):
		e.erase("fusil")
	for e in d.gens:
		if e is Dictionary:
			e.erase("rappel")
	var f := FileAccess.open(Fichier.chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	await _rouvrir()
	check("une ville d'avant voit leur fort retranché", r.retranche and r.bastion and r.debout() and r.pieces.size() == 41 and r.gardes().size() == Age3.GARDES and ferme() and k.dans > 0.0, "%s %d %d" % [r.retranche, r.pieces.size(), r.gardes().size()])
	check("et on le lui dit", "retranché leur fort" in message(), message())
	check("sa réserve se lèvera seule", v.reserve.d_office and v.reserve.appeles().is_empty())
	c.enregistrer()
	await _rouvrir()
	check("une seule fois", dit("repaire_refait").is_empty() and r.retranche)
