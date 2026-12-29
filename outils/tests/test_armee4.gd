extends "res://outils/tests/test_armee.gd"
## L'armée de l'Âge IV : l'arsenal, le château fort et son abri, l'arbalétrier, le chevalier, la bombarde, les
## protections, les pillards en armure et leur fort de pierre. En huit parties, à lancer en même temps :
## godot --headless --path . -s res://outils/tests/test_armee4.gd --
## donnees|former|armure|fort|bombarde|chateau|ecran|sauver
## Sans nom : toutes, l'une après l'autre. Écrit dans user://essai_armee4_*.json.

const Journal := preload("res://outils/tests/test_age4.gd").Journal
const Corps := preload("res://bench/ages/corps.gd")
const NEUFS := ["arbaletrier", "chevalier", "bombarde"]

var journal := Journal.new()
var ch                     # les châteaux
var chat := {}             # le château fort
var ars := {}              # l'arsenal


func _tout() -> void:
	var a := OS.get_cmdline_user_args()
	var parties: Array = Array(a) if not a.is_empty() else ["donnees", "former", "armure", "fort", "bombarde", "chateau", "ecran", "sauver"]
	Fichier.chemin = "user://essai_armee4_%s.json" % parties[0]
	Preferences.chemin = "user://essai_armee4_%s.cfg" % parties[0]
	OS.add_logger(journal)
	for p in parties:
		print("--- ", p)
		if p != "donnees":
			await _nouveau()
			await _passe()
			await _cite()
			_tenir()
			apprendre(["3A1", "3A2", "3A4", "3D4", "3E1", "3E2"])
			if p != "fort":   # celui-là regarde ce que le passage change
				await _ville()
				apprendre(["4A3", "4A4"])
				if p != "bombarde":
					chat = batir_("chateau", 30.0)
					ars = batir_("arsenal", 30.0)
		await call("_" + p)
	check("aucune erreur de script", journal.erreurs.is_empty(), str(journal.erreurs).left(300))
	OS.remove_logger(journal)
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


func _tenir() -> void:
	k = c.combat
	r = k.repaire
	ch = v.chateaux
	k.dans = 1e9


func _ville() -> void:
	v._passer()
	await laisser_passer()
	c.hud.nouvel_age.fermer()
	riche()
	k.dans = 1e9
	await images(3)


## Comme « poser », mais la cité a de quoi payer un château.
func batir_(type: String, mini: float) -> Dictionary:
	riche(3000)
	var b: Dictionary = v.fonder(type, endroit(type, c.monde.site, mini))
	check("bâtir : " + type, not b.is_empty(), v.verrou(type))
	v.routes.desservir(b)
	v.batir(b, 1, 10000.0)
	return b


## Un pillard tout prêt, qui ne vient de nulle part.
func pillard(q: Vector2, armure := false):
	var x = k.Pillard.new()
	x.n = k._suivant
	k._suivant += 1
	x.pos = q
	x.etat = "vient"
	if armure:
		x.armer()
	k.pillards.append(x)
	if k.bilan.is_empty():
		k.bilan = {"nb": 1, "tues": 0, "partis": 0, "morts": 0, "perdu": {}}
	return x


func sans_pillards() -> void:
	for x in k.pillards.duplicate():
		if not x.garde:
			k.pillards.erase(x)
	k.bilan = {}
	k.tirs.clear()


# --- Le document ----------------------------------------------------------------------------------------------

func _donnees() -> void:
	var quatre := FileAccess.get_file_as_string(ARBRE).get_slice("## Âge IV :", 1).get_slice("\n## ", 0)
	check("le document nomme l'arsenal, le château fort et leurs évolutions", ["| Arsenal | neuf | A3 |", "| Château fort | neuf | A3 + A4 |", "| C2 | Poudre et artillerie | Arsenal |", "| E1 | Arbalète | Château fort |", "| E2 | Protections défensives | Forge | A3 |"].all(func(x): return quatre.contains(x)))
	check("trois soldats de plus, chacun son bâtiment et son évolution", Age4.SOLDATS.keys() == NEUFS and NEUFS.map(func(s): return [Age2.COMMANDES[s].lieu, Age2.COMMANDES[s].demande]) == [["chateau", "4E1"], ["chateau", "4E2"], ["arsenal", "4C2"]])
	var ba: Dictionary = Age4.SOLDATS.bombarde
	var ma: Dictionary = Age3.SOLDATS.machine
	check("la bombarde : 5 fois plus aux murs, de loin, et la pierre ne l'arrête pas", ba.mur == 5.0 and ba.portee == 2.0 and ba.perce and ba.siege and ba.degats / ba.coup_s > ma.degats / ma.coup_s and "murs de pierre percés" in quatre)
	check("l'arbalète : 2 fois plus à qui porte une armure, plus lente que l'arc", Age4.SOLDATS.arbaletrier.armure == 2.0 and Age4.SOLDATS.arbaletrier.coup_s > Age2.COMBATTANTS.archer.coup_s and "2 fois plus de dégâts aux soldats en armure" in quatre)
	var vies: Array = Age2.COMBATTANTS.keys().filter(func(s): return not s in Age4.SIEGE).map(func(s): return Age2.COMBATTANTS[s].vie)
	check("le chevalier : le plus solide et le plus rapide", Age4.SOLDATS.chevalier.vie == vies.max() and Age2.COMBATTANTS.values().all(func(e): return e.get("allure", 1.0) <= Age4.SOLDATS.chevalier.allure))
	check("protections : + 50 %", Age4.PROTECTION == 1.5 and "+ 50 % de points de vie" in quatre)
	var icones: Dictionary = load("res://bench/ui_fx.gd").ICON_PATHS
	check("chaque icône existe", (NEUFS.map(func(s): return Age4.SOLDATS[s].icone) + [Age4.BATS.arsenal.icone, Age4.BATS.chateau.icone, "armure"] + ["4C2", "4E1", "4E2"].map(func(e): return Age4.EVOS[e][5])).all(func(x): return icones.has(x)))
	var A = Dessin.Armee
	var modeles: Array = [A.BOMBARDE, A.BOMBARDE + "_TUBE"] + ["MUR", "PORTE", "TOUR", "DONJON"].map(func(m): return A.FORT + m) + ["arsenal", "chateau"].map(func(b): return Age4.BATS[b].modele) + ["arsenal", "chateau"].map(func(b): return Age4.BATS[b].modele + "_OS")
	check("chaque modèle existe", modeles.all(func(m): return ResourceLoader.exists(Dessin._chemin(m))), str(modeles.filter(func(m): return not ResourceLoader.exists(Dessin._chemin(m)))))
	check("chacun a sa tenue ; les mailles vont à tous ceux qui se battent à pied", NEUFS.all(func(s): return Corps.TENUES.has(s)) and Age2.COMBATTANTS.keys().filter(func(s): return not s in Age4.SIEGE and not s in ["chevalier", "reserviste"]).all(func(s): return Corps.RENFORTS.has(s)))
	var formes: Array = Corps.HABITS_DE_FER.keys().map(func(x): return Corps.maille_armure(x, false))
	check("cinq habits de fer différents, et le cheval", formes.all(func(m): return m.get_surface_count() > 0) and formes.map(func(m): return m.get_aabb().size.y).min() > 0.8 and Corps.maille_bete("cheval", true).get_aabb().size.z > 1.8)


# --- Former ----------------------------------------------------------------------------------------------------

func _former() -> void:
	riche(3000)
	check("l'arsenal et le château servent", v.en_service(ars) and v.en_service(chat))
	check("chacun demande la pierre, le château aussi la quatrième évolution de la ville", Age4.BATS.arsenal.demande == ["4A3"] and Age4.BATS.chateau.demande == ["4A3", "4A4"])
	check("rien à former sans les évolutions", v.empeche(chat, "arbaletrier") == "Demande : Arbalète" and v.empeche(chat, "chevalier") == "Demande : Protections défensives" and v.empeche(ars, "bombarde") == "Demande : Poudre et artillerie", str([v.empeche(chat, "arbaletrier"), v.empeche(chat, "chevalier"), v.empeche(ars, "bombarde")]))
	check("l'Arbalète se cherche au château, la Poudre à l'arsenal", v.lancer(chat, "4E1") and v.lancer(ars, "4C2"), "%s %s" % [v.empeche(chat, "4E1"), v.empeche(ars, "4C2")])
	attendre(func(): return v.sait("4E1") and v.sait("4C2"), 900.0, 1.0)
	check("elles ouvrent l'arbalétrier et la bombarde, pas le chevalier", v.empeche(chat, "arbaletrier") == "" and v.empeche(ars, "bombarde") == "" and v.empeche(chat, "chevalier") != "")
	# De bout en bout.
	riche(3000)
	peuple(8)
	var q: Vector2 = c.monde.point_libre(chat.pos + Vector2(0, 30))
	chat.ralliement = {"pos": q}
	check("le prix est pris", v.lancer(chat, "arbaletrier") and v.lancer(ars, "bombarde") and c.gens.stock.nourriture == 2930 and c.gens.stock.bois == 2800 and c.gens.stock.pierre == 2900 and c.gens.stock["or"] == 2810, str(c.gens.stock))
	attendre(func(): return c.gens.combattants().size() == 2, 120.0)
	var a = c.gens.combattants()[0]
	var b = c.gens.combattants()[1]
	check("l'arbalétrier d'abord, la bombarde ensuite", a.arme == "arbaletrier" and b.arme == "bombarde", "%s %s" % [a.arme, b.arme])
	check("on le dit", message().begins_with("Bombarde prête"), message())
	attendre(func(): return a.etat == "repos", 60.0)
	check("il va où l'on a dit", a.pos.distance_to(q) < 2.0, "%.1f" % a.pos.distance_to(q))
	# Protections défensives.
	var l := lever([[1, "defenseur"], [1, "lourd"], [1, "machine"]], c.monde.site + Vector2(0, 16))
	l[1].vie = 20.0
	var avant := l.map(func(p): return v.vie_max(p))
	var paysan = c.gens.gens[0]
	var canon: int = v.vie_max(b)
	var simple: int = v.vie_max(paysan)
	var forge := poser("metallurgie", c.monde.site, 20.0)
	check("elles se cherchent à la forge", v.empeche(forge, "4E2") == "", v.empeche(forge, "4E2"))
	apprendre(["4E2"])
	check("+ 50 % de points de vie, sauf aux engins", range(3).all(func(i): return pres(v.vie_max(l[i]), avant[i] * (1.5 if i < 2 else 1.0), 0.6)) and v.vie_max(b) == canon, "%s → %s" % [avant, l.map(func(p): return v.vie_max(p))])
	check("chacun les a aussitôt", l[0].vie == float(v.vie_max(l[0])), "%.0f" % l[0].vie)
	check("une personne sans arme n'y gagne rien", v.vie_max(paysan) == simple, str(v.vie_max(paysan)))
	renvoyer(l)
	check("elles ouvrent le chevalier", v.empeche(chat, "chevalier") == "", v.empeche(chat, "chevalier"))
	# Le chevalier court plus vite que tous.
	l = lever([[1, "chevalier"], [1, "leger"], [1, "bombarde"]], c.monde.site + Vector2(0, 16))
	var ou := plaine()
	var temps := []
	for p in l:
		p.pos = ou
		c.gens.aller([p], ou + Vector2(18, 0))
		temps.append(attendre(func(): return p.etat == "repos", 90.0, 0.1))
	check("le chevalier va près de deux fois plus vite qu'un marcheur, la bombarde moitié moins", temps[0] < temps[1] and temps[1] < temps[2] and pres(temps[2] / temps[0], 1.9 / 0.5, 0.6), str(temps))
	c.gens.former(l.slice(0, 2), "ligne")
	check("il prend une formation comme les autres", l[0].formation == "ligne")


# --- Les armures --------------------------------------------------------------------------------------------------

func _armure() -> void:
	apprendre(["4E1"])
	k.attaquer()
	var l: Array = k.pillards.filter(func(x): return not x.garde)
	var fer := l.filter(func(x): return x.armure)
	check("un pillard sur trois porte une armure", l.size() >= 3 and absi(fer.size() * 3 - l.size()) <= 2, "%d sur %d" % [fer.size(), l.size()])
	check("elle double ses points de vie", fer.all(func(x): return x.vie == k.Pillard.VIE * 2.0 and x.plein() == x.vie) and l.filter(func(x): return not x.armure).all(func(x): return x.vie == k.Pillard.VIE))
	check("l'alerte le dit", "dont %d en armure" % fer.size() in message(), message())
	sans_pillards()
	# L'arbalète.
	var ou := plaine()
	var perte := func(arme: String, armure: bool) -> float:
		var x = pillard(ou, armure)
		x.vie = 1000.0
		var p = lever([[1, arme]], ou)[0]
		p.pos = ou + Vector2(6, 0)
		k.tirs.clear()
		c.gens.attaquer([p], x)
		attendre(func(): return x.vie < 1000.0, 12.0, 0.05)
		var n: float = 1000.0 - x.vie
		renvoyer([p])
		sans_pillards()
		return n
	var force: float = v.degats()
	var nu: float = perte.call("arbaletrier", false)
	var arme_: float = perte.call("arbaletrier", true)
	check("un carreau : 6 dégâts, 12 sur une armure", pres(nu, 6.0 * force, 0.1) and pres(arme_, 12.0 * force, 0.1), "%.1f %.1f" % [nu, arme_])
	var fl: float = perte.call("archer", false)
	var fl2: float = perte.call("archer", true)
	check("une flèche n'en fait pas plus", pres(fl, fl2, 0.1) and fl > 0.0, "%.1f %.1f" % [fl, fl2])
	var che: float = perte.call("chevalier", true)
	check("le chevalier frappe fort, au contact", pres(che, 12.0 * force, 0.1), "%.1f" % che)
	# Une bombarde ne vise personne.
	var b = lever([[1, "bombarde"]], ou)[0]
	var x = pillard(b.pos + Vector2(8, 0))
	k.guetter(b)
	check("une bombarde ne tire pas sur un pillard", b.etat == "repos" and b.ordre.is_empty(), b.etat)
	c.gens.attaquer([b], x)
	check("même si on le lui demande", b.ordre.get("type", "") != "attaquer", str(b.ordre))
	sans_pillards()


# --- Le fort de pierre ----------------------------------------------------------------------------------------------

func _fort() -> void:
	var q: Vector2 = r.pos
	var sens: Vector2i = r.sens
	check("à l'Âge III, leur repaire est de bois", r.debout() and not r.pierre and r.gardes().all(func(x): return not x.armure))
	k.dans = 0.0
	k.attaquer()
	var venus: Array = k.pillards.filter(func(x): return not x.garde)
	check("ni aucun pillard d'un raid", venus.size() >= 3 and venus.all(func(x): return not x.armure and x.vie == k.Pillard.VIE), str(venus.size()))
	sans_pillards()
	r.frapper(porte(), 99999.0)
	r.frapper(r.pieces[1], 500.0)
	k.toucher(r.gardes()[0], 9999.0, null)
	var dedans = lever([[1, "lourd"]], devant(20.0))[0]
	dedans.pos = r.pos + Vector2(6, 6)
	var paisible = c.gens.gens[0]
	dits = []
	k.dans = 5.0
	await _passer_et_regarder()
	check("à l'Âge IV, il est rebâti en pierre au même endroit", r.debout() and r.pierre and r.pos == q and r.sens == sens and dit("repaire_refait").size() == 1)
	check("entier : 41 pièces neuves, douze gardes", r.pieces.size() == 41 and r.pieces.values().all(func(m): return m.vie == Repaire.plein(m)) and r.gardes().size() == Age3.GARDES and ferme(), "%d %d" % [r.pieces.size(), r.gardes().size()])
	check("ses gardes sont en armure", r.gardes().all(func(x): return x.armure and x.vie == x.plein()))
	check("qui était dedans se retrouve devant", dedans.pos.distance_to(r.pos) > 10.0 and c.monde.zone(dedans.pos) == c.monde.zone(r.devant()), "%.1f" % dedans.pos.distance_to(r.pos))
	check("les autres n'ont pas bougé", paisible.pos.distance_to(c.monde.site) < 40.0)
	check("quatre jours de répit au moins avant le prochain raid", k.dans >= 3.9 * JOUR, "%.1f j" % (k.dans / JOUR))
	check("la fenêtre du passage le dit", _fenetre_dite.contains("Le fort des pillards") and _fenetre_dite.contains("bombarde"), _fenetre_dite.left(300))
	# La pierre arrête les coups.
	var m := porte()
	r.frapper(m, 100.0)
	check("un coup n'y fait que le quart", pres(Repaire.plein(m) - m.vie, 25.0), "%.0f" % (Repaire.plein(m) - m.vie))
	r.frapper(m, 100.0, true)
	check("un boulet, tout", pres(Repaire.plein(m) - m.vie, 125.0), "%.0f" % (Repaire.plein(m) - m.vie))
	# Détruit à l'Âge III, il revient ailleurs ou au même endroit, une seule fois.
	c.combat.pillards.clear()
	r.frapper(r.pieces[1], 999999.0)
	check("on peut le détruire", r.detruit and not r.debout())
	r.pierre = false
	dits = []
	check("une cité qui l'avait détruit le voit revenir", r.fortifier() and r.debout() and r.pierre and not r.detruit and dit("repaire").size() == 1 and r.gardes().size() == Age3.GARDES)
	r.frapper(r.pieces[1], 999999.0)
	r.pierre = false
	v.fonder("palissade", r.pos)
	riche(3000)
	var gene := false
	for b in v.batiments.values():   # la place est prise : un bâtiment à côté
		gene = gene or b.pos.distance_to(r.pos) < Age3.REPAIRE_LIBRE
	var avant: Vector2 = r.pos
	if gene:
		r.fortifier()
		check("si sa place est prise, ils vont ailleurs", r.debout() and r.pos.distance_to(avant) > 20.0, "%.0f m" % r.pos.distance_to(avant))
	await images(4)
	check("il est dessiné en pierre", c.dessin.armee._pieces.size() == r.pieces.size() and (c.dessin.armee._pieces[1] as MeshInstance3D).mesh == c.dessin._maille(Dessin.Armee.FORT + "DONJON"))


var _fenetre_dite := ""


## Le passage, en gardant ce que dit sa fenêtre.
func _passer_et_regarder() -> void:
	v._passer()
	await laisser_passer()
	await images(3)
	_fenetre_dite = textes(c.hud.nouvel_age)
	c.hud.nouvel_age.fermer()
	await images(3)


# --- La bombarde et l'assaut ------------------------------------------------------------------------------------------

func _bombarde() -> void:
	apprendre(["4C2", "4E1", "4E2"])
	riche(3000)
	peuple(8)
	var gardes: Array = r.gardes()
	for x in gardes:   # d'abord les coups seuls
		k.pillards.erase(x)
	r._releve = -1e9
	var pt := porte()
	var force: float = v.degats()
	var par_minute := func(quoi: String, m: Dictionary) -> Array:
		var p = lever([[1, quoi]], devant(26.0))[0]
		c.gens.assaillir([p], m.n)
		attendre(func(): return m.vie < Repaire.plein(m), 90.0, 0.1)
		c.avancer(0.05)
		var avant: float = m.vie
		var loin: float = p.pos.distance_to(m.pos)
		c.avancer(30.0)
		var out := [(avant - m.vie) * 2.0, loin]
		renvoyer([p])
		return out
	var lourd: Array = par_minute.call("lourd", pt)
	pt.vie = Repaire.plein(pt)
	var ba: Array = par_minute.call("bombarde", pt)
	check("un fantassin lourd use la pierre quatre fois moins vite que le bois", pres(lourd[0], 90.0 * force, 15.0), "%.0f" % lourd[0])
	check("une bombarde ouvre la porte : 40 × 5 à chaque boulet, de loin", ba[1] > 12.0 and (not r.pieces.has(pt.n) or ba[0] >= 2000.0 * force * 0.8), str(ba))
	check("la brèche se dit", dit("repaire_breche").size() == 1 and "La porte du fort est abattue" in message(), "%d %s" % [dit("repaire_breche").size(), message()])
	var coups := dit("canon").size()
	check("chaque coup se voit partir et arriver", coups >= 2 and dit("boulet").size() >= 2 and absi(coups - dit("boulet").size()) <= 1, "%d %d" % [coups, dit("boulet").size()])
	# Une seule, à sa portée, plus loin que l'arc des gardes : ils la voient quand même.
	var seule = lever([[1, "bombarde"]], devant(38.0))[0]
	c.avancer(1.0)
	check("les gardes voient venir une bombarde à sa portée", r._alerte and seule.pos.distance_to(r.pos) > Age3.GARDE_PORTEE + Repaire.EMPRISE, "%.0f m" % seule.pos.distance_to(r.pos))
	renvoyer([seule])
	# Plusieurs, avec une armée, contre les gardes.
	for x in 99:
		if r.gardes().size() < Age3.GARDES:
			r._poster(x)
	r._releve = 0.0
	var l := lever([[8, "lourd"], [6, "chevalier"], [6, "arbaletrier"], [3, "bombarde"]], devant(40.0))
	var mur: int = r.mur_pres(devant(30.0)).n
	check("les trois bombardes visent le même mur", r.partager(l, mur).filter(func(x): return x[0].arme == "bombarde").all(func(x): return x[1] == mur))
	dits = []
	c.gens.assaillir(l, r.mur_pres(devant(30.0)).n)
	var t := attendre(func(): return not r.debout() or debout_(l) == 0, 400.0, 0.2)
	check("trois bombardes et vingt soldats prennent le fort", not r.debout() and r.detruit and dit("repaire_detruit").size() == 1, "%.0f s, %d debout" % [t, debout_(l)])
	check("le message : plus de raid", "Le fort des pillards est détruit" in message(), message())
	check("les bombardes, elles, sont restées loin", vivants(l).filter(func(p): return p.arme == "bombarde").all(func(p): return p.pos.distance_to(r.pos) > 14.0), str(vivants(l).filter(func(p): return p.arme == "bombarde").map(func(p): return snappedf(p.pos.distance_to(r.pos), 0.1))))
	attendre(func(): return k.pillards.is_empty(), 200.0)
	k.dans = 1.0
	c.avancer(JOUR * 2.0)
	check("deux jours, et pas un raid", dit("raid").is_empty() and k.pillards.is_empty())
	check("ce sol-là est de nouveau à nous", not "repaire" in v.refus("stockage", r.pos), v.refus("stockage", r.pos))


# --- Le château ----------------------------------------------------------------------------------------------------------

func _chateau() -> void:
	var site: Vector2 = c.monde.site
	c.avancer(1.0)
	check("personne dedans, deux tireurs", ch.abrites(chat).is_empty() and ch.tireurs(chat) == 2 and ch.places(chat) == 50)
	# Il tient une région.
	var loin: Vector2 = c.monde.point_libre(chat.pos + (chat.pos - site).normalized() * 60.0)
	var x = pillard(loin)
	x.etat = "tient"
	c.avancer(3.0)
	check("à 60 m, il ne tire pas", k.tirs.is_empty() and x.vie == x.plein(), "%.0f m" % x.pos.distance_to(chat.pos))
	sans_pillards()
	var volees := func(armure: bool) -> float:
		var y = pillard(c.monde.point_libre(chat.pos + Vector2(20, 0)), armure)
		y.vie = 10000.0
		var perdu := 0.0
		for i in 200:   # dix secondes, sans qu'il bouge
			var ici: Vector2 = y.pos
			c.avancer(0.05)
			y.pos = ici
		perdu = 10000.0 - y.vie
		sans_pillards()
		return perdu
	var force: float = v.degats()
	var nu: float = volees.call(false)
	var fer: float = volees.call(true)
	check("à 20 m, une volée de deux traits toutes les 2 s", nu >= 4.0 * 8.0 * force - 0.1 and nu <= 6.0 * 8.0 * force + 0.1, "%.0f" % nu)
	check("ses carreaux percent les armures", pres(fer / nu, 2.0, 0.55), "%.2f" % (fer / nu))
	# S'abriter, d'un clic droit.
	rassembler()
	var gens_: Array = c.gens.gens.filter(func(p): return p.arme == "")
	c.gens.arreter(gens_)
	var arbre: Dictionary = proche("arbre")
	c.gens.recolter([gens_[0]], arbre)
	c.commandes.choisir(gens_.slice(0, 3))
	c.commandes.agir({"genre": "batiment", "n": chat.n})
	check("un clic droit : ils y vont", gens_.slice(0, 3).all(func(p): return p.ordre.get("type", "") == "abriter") and ch.attendus(chat).size() == 3)
	check("et cela se dit", c.gens.activite(gens_[0]) == "Court s'abriter au château", c.gens.activite(gens_[0]))
	var t := attendre(func(): return ch.abrites(chat).size() == 3, 120.0)
	check("les voilà dedans, porte fermée", t < 120.0 and gens_.slice(0, 3).all(func(p): return p.dedans()), "%.0f s" % t)
	await images(2)
	check("on ne les voit plus", gens_.slice(0, 3).all(func(p): return not c.dessin._figures[p.n].visible))
	var brute = pillard(gens_[0].pos + Vector2(2, 0))
	brute.cible = gens_[0].n
	var vie: float = gens_[0].vie
	k._se_battre(brute, 0.1)
	check("un pillard ne peut plus les atteindre", brute.cible != gens_[0].n and gens_[0].vie == vie)
	sans_pillards()
	check("abrités, ils mangent et comptent toujours", gens_.slice(0, 3).all(func(p): return p in c.gens.gens))
	check("faire sortir : chacun reprend son travail", ch.sortir(chat) == 3 and ch.abrites(chat).is_empty() and gens_[0].ordre.get("type", "") == "recolter" and gens_[1].ordre.is_empty(), "%s %s" % [gens_[0].ordre, gens_[1].ordre])
	# La cloche.
	c.gens.recolter(gens_, arbre)
	var l := lever([[1, "defenseur"]], site + Vector2(0, 12))
	c.gens.abriter(l, chat)
	check("un combattant ne s'abrite pas", l[0].ordre.get("type", "") != "abriter")
	var n: int = ch.sonner(chat)
	check("l'alarme appelle tous ceux qui n'ont pas d'arme", n == gens_.size() and gens_.all(func(p): return p.ordre.get("alarme", false)) and l[0].ordre.get("type", "") != "abriter", "%d sur %d" % [n, gens_.size()])
	attendre(func(): return ch.abrites(chat).size() == n, 200.0)
	check("tous y sont ; un tireur de plus pour cinq", ch.abrites(chat).size() == n and ch.tireurs(chat) == 2 + floori(n / 5.0), "%d, %d tireurs" % [ch.abrites(chat).size(), ch.tireurs(chat)])
	k.dans = 0.0
	k.attaquer()
	c.avancer(1.0)
	check("tant que le raid dure, ils restent", ch.abrites(chat).size() == n)
	for y in k.pillards.duplicate():
		if not y.garde:
			k.toucher(y, 99999.0, null)
	c.avancer(0.5)
	k.dans = 1e9
	check("le raid fini, ils ressortent seuls au travail", ch.attendus(chat).is_empty() and gens_.all(func(p): return p.ordre.get("type", "") == "recolter"), str(gens_.map(func(p): return p.ordre.get("type", ""))))
	# Qui y est entré de lui-même y reste après le raid.
	c.gens.abriter([gens_[0]], chat)
	ch.fin_d_alerte()
	check("celui que l'on a envoyé, lui, y reste", gens_[0].ordre.get("type", "") == "abriter")
	ch.sortir(chat)
	# Cinquante places.
	apprendre(["3A3"])
	for i in 60:
		var p = c.gens.accueillir(v.batiments[0], "")
		p.pos = c.monde.point_libre(chat.pos + Vector2(0, 16) + Vector2(i % 10, i / 10.0))
		c.gens.arreter([p])
	n = ch.sonner(chat)
	check("50 places, pas une de plus", n == 50 and ch.places(chat) == 0, str(n))
	attendre(func(): return ch.abrites(chat).size() >= 50, 200.0)
	check("50 dedans : douze tireurs", ch.abrites(chat).size() == 50 and ch.tireurs(chat) == 12, str(ch.abrites(chat).size()))
	# Démoli ou coupé de la route, il les rend.
	v.retirer(chat)
	c.avancer(1.0)
	check("démoli, tous en sortent", c.gens.gens.all(func(p): return p.ordre.get("type", "") != "abriter" and not p.dedans()))


# --- Ce que l'on voit et ce que l'on touche ---------------------------------------------------------------------------------

func _ecran() -> void:
	apprendre(["4C2", "4E1", "4E2"])
	riche(3000)
	peuple(8)
	var ord = c.hud.ordres
	await images(4)
	await _choisir_bat(chat)
	check("le château propose ses deux soldats", case_de("arbaletrier") != null and case_de("chevalier") != null and case_de("bombarde") == null, str(ord.cases.map(func(x): return x.code)))
	check("sa fiche : tireurs, portée, abri", "2 tireurs" in c.hud._etat_batiment(chat) and "1 volée en 2 s, jusqu'à 45 m" in c.hud._etat_batiment(chat) and "0 personne sur 50" in c.hud._etat_batiment(chat), c.hud._etat_batiment(chat))
	var bt := func(mot: String) -> Button:
		var l: Array = c.hud._milieu.find_children("*", "Button", true, false).filter(func(b): return b.text == mot)
		return l[0] if not l.is_empty() else null
	check("ses deux boutons", bt.call("Sonner l'alarme") != null and bt.call("Faire sortir") != null)
	await appuyer(bt.call("Sonner l'alarme"))
	check("un clic : l'alarme sonne", ch.attendus(chat).size() == 8 and message() == "8 personnes courent s'abriter au château.", "%d %s" % [ch.attendus(chat).size(), message()])
	await images(3)
	check("la fiche les attend", "8 en chemin" in c.hud._etat_batiment(chat), c.hud._etat_batiment(chat))
	await appuyer(bt.call("Faire sortir"))
	check("un autre : tous repartent", ch.attendus(chat).is_empty())
	await appuyer(case_de("chevalier"))
	check("un clic forme un chevalier", chat.file.any(func(e): return e.quoi == "chevalier"), str(chat.file))
	var q: Vector2 = c.monde.point_libre(chat.pos + Vector2(4, 22))
	voir(q, 50.0)
	await images(3)
	await clic(ecran(q), MOUSE_BUTTON_RIGHT)
	check("un clic droit : là où iront ses soldats", chat.ralliement.get("pos", Vector2.INF) != Vector2.INF, str(chat.ralliement))
	await _choisir_bat(ars)
	check("l'arsenal propose la bombarde", case_de("bombarde") != null and case_de("chevalier") == null)
	check("son aide dit ce qu'elle fait", "la pierre ne l'arrête pas" in ord._aide(ars, "bombarde") and "150" in ord._aide(ars, "bombarde"), ord._aide(ars, "bombarde"))
	# Entrer au château, avec de vrais clics.
	rassembler()
	c.commandes.choisir([g[0], g[1]])
	voir(chat.pos, 70.0)
	await images(3)
	bouger(ecran(chat.pos, 5.0))
	await images(3)
	check("le pointeur le dit", c.commandes.intention() == "S'abriter au château : 50 places", c.commandes.intention())
	await clic(ecran(chat.pos, 5.0), MOUSE_BUTTON_RIGHT)
	check("un clic droit sur le château : ils y vont", g[0].ordre.get("type", "") == "abriter" and g[1].ordre.get("type", "") == "abriter")
	ch.sortir(chat)
	# Leurs corps et leurs armes.
	var l := lever([[1, "arbaletrier"], [1, "chevalier"], [1, "bombarde"], [1, "lourd"]], devant(56.0))
	await images(4)
	var f: Array = l.map(func(p): return c.dessin._figures[p.n])
	check("arbalète, lance de joute, barre et pique en main", f.map(func(x): return x._tenu) == ["arbalete", "joute", "barre", "pique"], str(f.map(func(x): return x._tenu)))
	check("le chevalier a son cheval, les autres vont à pied", f[1].monture != null and f[0].monture == null and f[2].monture == null and f[3].monture == null)
	check("avec les Protections, le fantassin porte ses mailles", f[3]._armure.mesh == Corps.maille_armure("mailles", l[3].femme) and f[0]._armure.mesh == Corps.maille_armure("mailles_chapel", l[0].femme))
	check("la bombarde a son corps à l'écran", c.dessin.armee._machines.has(l[2].n) and c.dessin.armee._machines[l[2].n].has("tube"))
	c.dessin.armee.tirer(l[2])
	await images(3)
	check("quand elle tire, le tube recule", c.dessin.armee._machines[l[2].n].tube.position.z < Dessin.Armee.TUBE.z, str(c.dessin.armee._machines[l[2].n].tube.position))
	# Le fort.
	var pt := porte()
	voir(pt.pos, 34.0)
	await images(3)
	await clic(ecran(pt.pos, 3.0))
	check("sa fiche parle du fort et du donjon", "Fort des pillards" in textes(c.hud) and "le donjon du chef" in textes(c.hud) and "en armure" in textes(c.hud), str(c.commandes.objet))
	c.commandes.choisir([l[3]])
	bouger(ecran(pt.pos, 3.0))
	await images(3)
	check("sans bombarde, le pointeur prévient", c.commandes.intention() == "Abattre la porte : très long sans bombarde", c.commandes.intention())
	c.commandes.choisir([l[2], l[3]])
	await images(3)
	check("avec elle, non", c.commandes.intention() == "Abattre la porte", c.commandes.intention())
	check("les gardes sont dessinés en mailles", c.dessin._pillards[r.gardes()[0].n]._armure != null)
	r.frapper(pt, 99999.0, true)
	await images(3)
	check("la porte tombe à l'écran", not c.dessin.armee._pieces.has(pt.n) and message() == "La porte du fort est abattue : vos combattants peuvent entrer.", message())
	c.commandes.objet = {"genre": "pillard", "n": r.gardes()[0].n}
	c.commandes.choisir([])
	c.commandes.objet = {"genre": "pillard", "n": r.gardes()[0].n}
	await images(3)
	check("la fiche d'un garde", c.hud._titre.text == "Garde du fort" and "armure" in textes(c.hud._milieu), textes(c.hud._milieu))
	# L'arbre, l'aide.
	c.commandes.objet = {}
	c.hud.aide.ouvrir()
	await images(3)
	check("l'aide parle du château et de la bombarde", "château fort" in textes(c.hud.aide) and "bombarde" in textes(c.hud.aide))
	await touche(KEY_ESCAPE)
	await touche(KEY_T)
	await images(4)
	var dit_ := textes(c.hud.arbre)
	check("l'arbre a la branche Armes", ["Poudre et artillerie", "Arbalète", "Protections défensives", "Armes"].all(func(m): return m in dit_), dit_.left(300))
	await touche(KEY_ESCAPE)
	# Les engins et les cavaliers se désignent en entier.
	voir(l[1].pos, 40.0)
	await images(3)
	check("un clic haut sur le cavalier le choisit", c.commandes.personne_sous(ecran(l[1].pos, 2.4)) == l[1])


# --- Sauver et reprendre ------------------------------------------------------------------------------------------------------

func _etat4() -> Dictionary:
	return _etat_armee().merged({
		"fort": [r.pierre], "armures": r.gardes().map(func(x): return [x.armure, x.plein()]),
		"abrites": c.gens.gens.filter(func(p): return p.ordre.get("type", "") == "abriter").map(func(p): return [p.n, p.dedans(), p.ordre.get("alarme", false), str(p.ordre.get("reprendre", {}).get("type", ""))]),
		"sait": v.acquis.keys(), "places": ch.places(v.batiments[chat.n]),
	})


func _sauver() -> void:
	apprendre(["4C2", "4E1", "4E2"])
	riche(3000)
	peuple(8)
	rassembler()
	var gens_: Array = c.gens.gens.filter(func(p): return p.arme == "")
	c.gens.recolter(gens_.slice(0, 4), proche("arbre"))
	ch.sonner(chat)
	attendre(func(): return ch.abrites(chat).size() >= 6, 200.0)
	var l := lever([[4, "lourd"], [2, "chevalier"], [2, "arbaletrier"], [2, "bombarde"]], devant(34.0))
	c.gens.assaillir(l, porte().n)
	attendre(func(): return r.pieces.size() < 41, 160.0, 0.2)
	check("l'assaut est lancé, le château garni", r.pieces.size() < 41 and ch.abrites(chat).size() >= 6, "%d %d" % [r.pieces.size(), ch.abrites(chat).size()])
	c.avancer(0.5)
	c.enregistrer()
	var avant := _etat4()
	await _rouvrir()
	var apres := _etat4()
	for quoi in avant:
		check("repris : " + quoi, _pareil(avant[quoi], apres[quoi]), "%s\n%s" % [str(avant[quoi]).left(300), str(apres[quoi]).left(300)])
	await images(4)
	check("le fort est redessiné en pierre, brèche comprise", c.dessin.armee._pieces.size() == r.pieces.size() and r.pieces.size() < 41 and (c.dessin.armee._pieces[1] as MeshInstance3D).mesh == c.dessin._maille(Dessin.Armee.FORT + "DONJON"))
	check("les abrités sortent toujours et reprennent leur travail", ch.sortir(v.batiments[chat.n]) >= 6 and c.gens.gens.filter(func(p): return p.ordre.get("type", "") == "recolter").size() == 4, str(c.gens.gens.map(func(p): return p.ordre.get("type", ""))))
	# Une ville d'avant l'armée de l'Âge IV : son repaire de bois devient un fort.
	c.enregistrer()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Fichier.chemin))
	check("version du jour", int(d.version) == Fichier.VERSION, str(d.version))
	d["version"] = 13
	d.combat.repaire.erase("pierre")
	d.combat.erase("pillards")
	d["gens"] = d.gens.filter(func(p): return not str(p).contains("bombarde") and not str(p).contains("chevalier") and not str(p).contains("arbaletrier"))
	var f := FileAccess.open(Fichier.chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	await _rouvrir()
	check("une ville d'avant voit son repaire fortifié", r.pierre and r.debout() and r.pieces.size() == 41 and r.gardes().size() == Age3.GARDES and ferme() and k.dans > 0.0, "%s %d %d" % [r.pierre, r.pieces.size(), r.gardes().size()])
	check("et on le lui dit", "rebâti leur repaire en pierre" in message(), message())


func _rouvrir() -> void:
	await ouvrir({"action": "reprendre"})
	c._fx.reduce = true
	_noter()
	var avant: float = c.combat.dans
	_tenir()
	k.dans = maxf(avant, 1e6)
	_ecouter()
	await images(2)
