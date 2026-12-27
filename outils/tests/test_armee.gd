extends "res://outils/tests/test_cite.gd"
## L'armée de l'Âge III : le camp militaire, les deux infanteries, la machine de siège, les formations et le
## repaire fortifié des pillards. Avec de vrais clics et de vraies touches, puis en faisant passer le temps du
## jeu. En huit parties, à lancer en même temps :
## godot --headless --path . -s res://outils/tests/test_armee.gd --
## nombres|soldats|formations|repaire|assaut|machine|ecran|reprise
## Sans nom : toutes, l'une après l'autre. Écrit dans user://essai_armee_*.json.

const Repaire := preload("res://bench/ages/repaire.gd")
const SOLDATS := ["leger", "lourd", "machine"]

var k                      # les combats
var r                      # le repaire
var camp_m := {}           # le camp militaire


func _tout() -> void:
	var a := OS.get_cmdline_user_args()
	var parties: Array = Array(a) if not a.is_empty() else ["nombres", "soldats", "formations", "repaire", "assaut", "machine", "ecran", "reprise"]
	Fichier.chemin = "user://essai_armee_%s.json" % parties[0]
	Preferences.chemin = "user://essai_armee.cfg"
	for p in parties:
		print("--- ", p)
		if p != "nombres":
			await _nouveau()
			await _passe()
			await _cite()
			k = c.combat
			r = k.repaire
			if p != "repaire":
				camp_m = poser("camp_militaire", c.monde.site, 24.0)
		await call("_" + p)
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


## Des combattants tout prêts autour de ce point : lever([[5, "lourd"], [2, "machine"]], q).
func lever(l: Array, q: Vector2) -> Array:
	var out := []
	for e in l:
		for _i in e[0]:
			var p = c.gens.accueillir(v.batiments[0], e[1])
			@warning_ignore("integer_division")
			p.pos = c.monde.point_libre(q + Vector2(out.size() % 6, out.size() / 6) * 1.3, c.monde.zone(q))
			c.gens.arreter([p])
			out.append(p)
	return out


func renvoyer(l: Array) -> void:
	for p in l:
		c.gens.gens.erase(p)


## Note aussi ce que disent les combats.
func _ecouter() -> void:
	super()
	c.combat.sur = v.sur


func vivants(l: Array) -> Array:
	return l.filter(func(p): return p.etat != "mort")


func debout_(l: Array) -> int:
	return vivants(l).size()


## Une prairie sans rien dessus, sur 44 m de long et 24 de large.
func plaine() -> Vector2:   # hors de portée d'un château
	for pas in range(20, 130, 4):
		for i in 32:
			var a: Vector2 = c.monde.centre(c.monde.maille(c.monde.site + Vector2.from_angle(TAU * i / 32.0) * pas))
			if v.finis("chateau").all(func(b): return b.pos.distance_to(a) > 60.0) and range(-6, 16).all(func(x): return range(-6, 7).all(func(y): return c.monde.libre(c.monde.maille(a + Vector2(x, y) * 2.0)))):
				return a
	return Vector2.INF


## Devant la porte du repaire, à tant de mètres d'elle.
func devant(m: float) -> Vector2:
	return c.monde.point_libre(r.devant() + Vector2(r.sens) * m, c.monde.zone(r.devant()))


func porte() -> Dictionary:
	return r.pieces.values().filter(func(m): return m.type == "porte")[0]


func ferme() -> bool:
	return c.monde.zone(r.pos + Vector2(6, 6)) != c.monde.zone(r.devant())


# --- Les nombres -------------------------------------------------------------------------------------------

func _nombres() -> void:
	var trois := FileAccess.get_file_as_string(ARBRE).get_slice("## Âge III :", 1).get_slice("\n## ", 0)
	check("le document nomme le camp militaire et ses deux évolutions", trois.contains("| Camp militaire | neuf | rien |") and trois.contains("| E1 | Infanterie organisée") and trois.contains("| E2 | Machines de siège"))
	check("trois soldats de plus que les trois combattants du village", Age2.COMBATTANTS.keys().slice(0, 6) == ["defenseur", "frondeur", "archer"] + SOLDATS, str(Age2.COMBATTANTS.keys()))
	check("le camp militaire les forme, une fois l'évolution acquise", SOLDATS.all(func(s): return Age2.COMMANDES[s].lieu == "camp_militaire") and SOLDATS.map(func(s): return Age2.COMMANDES[s].demande) == ["3E1", "3E1", "3E2"])
	check("chacun son prix et son temps", SOLDATS.map(func(s): return Age2.COMMANDES[s].prix) == [{"nourriture": 60, "bois": 30}, {"nourriture": 80, "pierre": 60}, {"nourriture": 50, "bois": 200, "pierre": 50}] and SOLDATS.map(func(s): return Age2.COMMANDES[s].temps) == [20.0, 30.0, 60.0])
	var leger: Dictionary = Age3.SOLDATS.leger
	var lourd: Dictionary = Age3.SOLDATS.lourd
	check("la légère court, la lourde tient et frappe plus", leger.allure > 1.0 and lourd.allure < 1.0 and lourd.vie > leger.vie and lourd.degats / lourd.coup_s > leger.degats / leger.coup_s)
	check("la machine : 5 fois plus aux murs, comme l'arbre le dit", Age3.SOLDATS.machine.mur == 5.0 and "5 fois plus de dégâts aux murs" in trois and leger.mur == 1.0 and lourd.mur == 1.0)
	var f: Dictionary = Age3.FORMATIONS
	check("quatre formations, chacune son avantage", f.keys() == ["", "ligne", "colonne", "carre"] and f.ligne.coups > 1.0 and f.colonne.allure > 1.0 and f.carre.recus < 1.0 and f.carre.allure < 1.0 and f[""].size() == 4)
	var icones: Dictionary = load("res://bench/ui_fx.gd").ICON_PATHS
	check("chaque icône existe", f.values().all(func(x): return icones.has(x.icone)) and SOLDATS.all(func(s): return icones.has(Age3.SOLDATS[s].icone)) and icones.has("repaire") and icones.has("formation"))
	var modeles := ["BELIER", "BELIER_POUTRE", "REPAIRE_MUR", "REPAIRE_PORTE", "REPAIRE_TOUR", "REPAIRE_MAISON", "REPAIRE_TENTE", "REPAIRE_FEU"].map(func(m): return Dessin.Armee.MODELE + m)
	check("chaque modèle existe", modeles.all(func(m): return ResourceLoader.exists(Dessin._chemin(m))), str(modeles.filter(func(m): return not ResourceLoader.exists(Dessin._chemin(m)))))
	check("la poutre part en arrière, puis frappe quand le coup porte", Dessin.Armee.balancer(0.8) < -0.7 and Dessin.Armee.balancer(0.6) < -0.3 and Dessin.Armee.balancer(0.9999) > 0.5 and absf(Dessin.Armee.balancer(0.3)) < 0.01)


# --- Le camp militaire et ses soldats --------------------------------------------------------------------------

func _soldats() -> void:
	riche(2000)
	check("le camp militaire sert, relié au centre", v.en_service(camp_m) and v.infos(camp_m).nom == "Camp militaire")
	check("sans l'évolution, il ne forme personne", v.empeche(camp_m, "leger") == "Demande : Infanterie organisée" and not v.lancer(camp_m, "leger") and camp_m.file.is_empty(), v.empeche(camp_m, "leger"))
	check("les machines viennent après l'infanterie", "Infanterie organisée" in v.verrou("3E2"), v.verrou("3E2"))
	check("la recherche se fait au camp militaire", v.lancer(camp_m, "3E1") and camp_m.file.size() == 1, str(camp_m.file))
	attendre(func(): return v.sait("3E1"), 400.0)
	check("elle ouvre les deux infanteries, pas la machine", v.empeche(camp_m, "leger") == "" and v.empeche(camp_m, "lourd") == "" and v.empeche(camp_m, "machine") == "Demande : Machines de siège", v.empeche(camp_m, "machine"))
	# L'infanterie légère, de bout en bout.
	riche(2000)
	var nb: int = c.gens.gens.size()
	var q: Vector2 = c.monde.point_libre(camp_m.pos + Vector2(0, 26))
	camp_m.ralliement = {"pos": q}
	check("un clic : le prix est pris, elle se prépare", v.lancer(camp_m, "leger") and c.gens.stock.nourriture == 1940 and c.gens.stock.bois == 1970, str(c.gens.stock))
	c.avancer(19.0)
	check("rien avant 20 s", c.gens.gens.size() == nb)
	c.avancer(1.5)
	var p = c.gens.gens[-1]
	check("puis la voilà : tous ses points de vie, devant le camp militaire", c.gens.gens.size() == nb + 1 and p.arme == "leger" and p.vie == float(v.vie_max(p)) and p.pos.distance_to(camp_m.pos) < 14.0, "%s %.0f %.1f" % [p.arme, p.vie, p.pos.distance_to(camp_m.pos)])
	check("on le dit", message() == "Infanterie légère prête : %s." % p.nom, message())
	attendre(func(): return p.etat == "repos", 40.0)
	check("elle va où l'on a dit", p.pos.distance_to(q) < 2.0, "%.1f" % p.pos.distance_to(q))
	# Une personne de plus : elle mange et dort comme les autres.
	check("elle compte parmi les habitants", v.habitants() >= nb + 1 and p in c.gens.combattants())
	var places: int = v.logements()
	peuple(places)
	check("sans place pour dormir, on n'en forme pas", not v.lancer(camp_m, "lourd") or not attendre(func(): return c.gens.gens.size() > places, 40.0) < 40.0, str(c.gens.gens.size()))
	peuple(8)
	# Les allures.
	var l := lever([[1, "leger"], [1, "lourd"], [1, "machine"], [1, "defenseur"]], c.monde.site + Vector2(0, 14))
	check("la légère va plus vite, la lourde et la machine moins", k.allure(l[0]) > k.allure(l[3]) and k.allure(l[3]) > k.allure(l[1]) and k.allure(l[1]) > k.allure(l[2]))
	var ou := plaine()
	var temps := []
	for i in 3:
		l[i].pos = ou
		c.gens.aller([l[i]], ou + Vector2(18, 0))
		temps.append(attendre(func(): return l[i].etat == "repos", 60.0, 0.1))
	check("et cela se voit sur 18 m", temps[0] < temps[1] and temps[1] < temps[2] and pres(temps[1] / temps[0], 1.2 / 0.85, 0.12), str(temps))
	# Un raid : la lourde tient plus longtemps que la légère.
	renvoyer(l)
	l = lever([[1, "leger"], [1, "lourd"]], c.monde.site + Vector2(0, 14))
	var duree := []
	for s in l:
		var x = k.Pillard.new()
		var fait := 0
		while s.vie > 0.0 and fait < 200:
			k.blesser(s, k.DEGATS, x)
			fait += 1
		duree.append(fait)
	check("la lourde encaisse près de deux fois plus de coups", duree[1] > duree[0] * 1.6, str(duree))


# --- Les formations -------------------------------------------------------------------------------------------------

func _formations() -> void:
	var ou := plaine()
	var l := lever([[4, "leger"], [4, "lourd"], [2, "archer"]], ou)
	check("sans formation, chacun pour soi", c.gens.formation(l) == "" and l.all(func(p): return k.rang(p, "coups") == 1.0 and k.rang(p, "recus") == 1.0))
	var au_but := func() -> bool: return l.all(func(p): return p.etat == "repos")
	var but := ou + Vector2(16, 0)
	var etendue := {}
	for f in ["ligne", "colonne", "carre"]:
		c.gens.former(l, f)
		attendre(au_but, 40.0)
		var u: Vector2 = (but - l.reduce(func(s, p): return s + p.pos, Vector2.ZERO) / l.size()).normalized()
		c.gens.aller(l, but)
		attendre(au_but, 90.0)
		var m: Vector2 = l.reduce(func(s, p): return s + p.pos, Vector2.ZERO) / l.size()
		var long := l.map(func(p): return (p.pos - m).dot(u))
		var large := l.map(func(p): return (p.pos - m).dot(u.orthogonal()))
		etendue[f] = [large.max() - large.min(), long.max() - long.min()]
		check("%s : tous l'ont prise, et elle compte" % Age3.FORMATIONS[f].nom, c.gens.formation(l) == f and l.all(func(p): return p.serre))
		var devant_ := l.filter(func(p): return p.arme == "lourd").map(func(p): return (p.pos - m).dot(u))
		var derriere := l.filter(func(p): return p.arme == "archer").map(func(p): return (p.pos - m).dot(u))
		check("%s : l'infanterie lourde devant, les archers derrière" % Age3.FORMATIONS[f].nom, devant_.min() >= derriere.max() - 0.3, "%s %s" % [devant_, derriere])
		but = ou if but != ou else ou + Vector2(16, 0)
	check("la ligne est large, la colonne est longue, le carré ramassé", etendue.ligne[0] > etendue.ligne[1] * 2.0 and etendue.colonne[1] > etendue.colonne[0] * 1.2 and maxf(etendue.carre[0], etendue.carre[1]) < 4.5, str(etendue))
	# Ce qu'elles changent.
	var p = l[0]
	c.gens.former(l, "ligne")
	attendre(au_but, 40.0)
	c.avancer(1.0)
	check("en ligne : 20 % de dégâts en plus", pres(k.elan(p), 1.2) and k.rang(p, "recus") == 1.0)
	c.gens.former(l, "carre")
	attendre(au_but, 40.0)
	c.avancer(1.0)
	var vie: float = p.vie
	k.blesser(p, 10.0, null)
	check("en carré : 30 % de dégâts reçus en moins", pres(vie - p.vie, 7.0), "%.2f" % (vie - p.vie))
	# La marche : du même pas, celui du plus lent, et la colonne presse le pas.
	var temps := {}
	for f in ["ligne", "colonne", "carre"]:
		c.gens.former(l, f)
		attendre(au_but, 40.0)
		c.gens.aller(l, but)
		c.avancer(0.1)
		temps[f] = float(p.ordre.get("allure", 0.0))
		attendre(au_but, 90.0)
		but = ou if but != ou else ou + Vector2(16, 0)
	check("tous au pas du plus lent ; + 25 % en colonne, − 20 % en carré", pres(temps.ligne, 0.85) and pres(temps.colonne, 0.85 * 1.25) and pres(temps.carre, 0.85 * 0.8), str(temps))
	# Il faut être assez, et serrés.
	c.gens.former(l, "ligne")
	attendre(au_but, 40.0)
	for q in l.slice(4):
		q.pos = q.pos + Vector2(0, 30)
		c.gens.arreter([q])
	c.avancer(1.0)
	check("à quatre, elle ne compte plus", l.slice(0, 4).all(func(q): return not q.serre and k.elan(q) == 1.0))
	c.gens.former(l, "")
	check("libre de nouveau", l.all(func(q): return q.formation == "" and k.elan(q) == 1.0))
	var paysan = c.gens.gens[0]
	c.gens.former([paysan], "carre")
	check("une personne sans arme n'en prend pas", paysan.formation == "")


# --- Le repaire ------------------------------------------------------------------------------------------------------

func _repaire() -> void:
	var site: Vector2 = c.monde.site
	var d: float = r.pos.distance_to(site)
	check("le passage à l'Âge III l'a dressé, loin de la cité", r.debout() and d >= Age3.REPAIRE_LOIN[0] and d <= Age3.REPAIRE_LOIN[1], "%.0f m" % d)
	var types: Array = r.pieces.values().map(func(m): return m.type)
	check("une maison, une porte, une enceinte complète", types.count("maison") == 1 and types.count("porte") == 1 and types.count("mur") == 39 and types[0] == "maison", str(types.size()))
	check("douze gardes à l'intérieur", r.gardes().size() == Age3.GARDES and r.gardes().all(func(x): return maxf(absf(x.pos.x - r.pos.x), absf(x.pos.y - r.pos.y)) < 9.0 and c.monde.zone(x.pos) == c.monde.zone(r.pos + Vector2(6, 6))))
	check("on n'y entre pas : l'enceinte est fermée", ferme() and c.monde.chemin(r.devant(), r.pos + Vector2(6, 6)).is_empty())
	check("on peut venir jusqu'à la porte, qui regarde la cité", not c.monde.chemin(site + Vector2(0, 9), r.devant()).is_empty() and Vector2(r.sens).dot(site - r.pos) > 0.0)
	check("plus d'arbre ni de pierre dans l'enceinte", c.monde.pres(r.pos, 9.0).is_empty())
	apprendre(["3A1"])
	var pres_ : Vector2 = r.pos + (site - r.pos).normalized() * 50.0
	check("on ne bâtit pas à côté", v.refus("stockage", pres_) == "À 60 m au moins du repaire des pillards", v.refus("stockage", pres_))
	# Les raids en partent.
	dits = []
	check("un raid part", k.attaquer() and dit("raid").size() == 1 and dit("raid")[0].repaire)
	var pillards: Array = k.pillards.filter(func(x): return not x.garde)
	check("devant sa porte", not pillards.is_empty() and pillards.all(func(x): return x.pos.distance_to(r.devant()) < 9.0) and dit("raid")[0].pos == r.devant(), str(pillards.size()))
	c.avancer(8.0)
	check("les gardes restent chez eux, le raid s'en va vers la cité", r.gardes().size() == Age3.GARDES and r.gardes().all(func(x): return x.pos.distance_to(r.pos) < 12.0) and pillards.all(func(x): return x.pos.distance_to(site) < d - 14.0))
	for x in pillards:
		k.toucher(x, 999.0, null)
	c.avancer(0.2)
	check("le raid repoussé finit, même avec les gardes au repaire", not k.en_cours() and dit("raid_fini").size() == 1 and dit("raid_fini")[0].tues == pillards.size())
	# Les gardes et ceux qui approchent.
	var l := lever([[1, "archer"]], devant(60.0))
	c.avancer(4.0)
	check("à 60 m de la porte, ils ne tirent pas", l[0].vie == float(v.vie_max(l[0])) and k.tirs.is_empty())
	l[0].pos = devant(12.0)
	c.avancer(6.0)
	check("à 12 m, ils tirent par-dessus l'enceinte", l[0].vie < float(v.vie_max(l[0])) or l[0].etat == "mort")
	check("sans en sortir", r.gardes().all(func(x): return maxf(absf(x.pos.x - r.pos.x), absf(x.pos.y - r.pos.y)) < 10.0))
	renvoyer(l)
	var paysan = c.gens.gens[0]
	paysan.pos = devant(6.0)
	c.gens.arreter([paysan])
	var vie: float = paysan.vie
	k.tirs.clear()
	c.avancer(4.0)
	check("une personne sans arme passe sans être visée", paysan.vie >= vie)
	paysan.pos = site + Vector2(0, 10)
	# L'abri et la relève.
	var x = r.gardes()[0]
	k.tirs.append({"de": r.devant(), "n": x.n, "t": 0.0, "duree": 0.1, "objet": "fleche", "degats": 10.0, "par": 0})
	vie = x.vie
	c.avancer(0.3)
	check("derrière son mur, une flèche ne lui fait que la moitié", pres(vie - x.vie, 5.0), "%.1f" % (vie - x.vie))
	k.toucher(x, 999.0, null)
	k.toucher(r.gardes()[0], 999.0, null)
	check("deux gardes tombés", r.gardes().size() == Age3.GARDES - 2 and not k.en_cours())
	c.avancer(JOUR * 0.9)
	check("personne ne les remplace avant un jour", r.gardes().size() == Age3.GARDES - 2)
	c.avancer(JOUR * 0.2)
	check("un premier au bout d'un jour", r.gardes().size() == Age3.GARDES - 1, str(r.gardes().size()))
	c.avancer(JOUR * 1.1)
	check("l'autre le lendemain", r.gardes().size() == Age3.GARDES, str(r.gardes().size()))
	c.avancer(JOUR * 1.5)
	check("jamais plus de douze", r.gardes().size() == Age3.GARDES)


# --- L'assaut ---------------------------------------------------------------------------------------------------------

func _assaut() -> void:
	dits = []
	var l := lever([[5, "leger"]], devant(30.0))
	c.gens.assaillir(l, porte().n)
	attendre(func(): return debout_(l) == 0 or not r.debout(), 240.0)
	check("cinq fantassins légers n'y suffisent pas", debout_(l) == 0 and r.debout() and ferme() and r.gardes().size() >= 8, "%d gardes" % r.gardes().size())
	check("la porte, elle, a souffert", porte().vie < Age3.REPAIRE_MUR)
	# Une vraie armée.
	riche(2000)
	l = lever([[12, "lourd"], [2, "machine"]], devant(30.0))
	var n: int = porte().n
	c.gens.assaillir(l, n)
	check("deux machines, deux longueurs différentes", l.slice(12).map(func(p): return p.ordre.m).filter(func(m): return m == n).size() == 1 and l[12].ordre.m != l[13].ordre.m)
	var t := attendre(func(): return not dit("repaire_breche").is_empty(), 120.0, 0.2)
	check("une brèche s'ouvre en moins d'une minute et demie", t < 90.0 and not ferme() and dit("repaire_breche").size() == 1, "%.0f s" % t)
	check("elle se dit", "abattue" in message() and "entrer" in message(), message())
	var ouverte: int = dit("repaire_breche")[0].m.n
	check("ce mur n'est plus là", not r.pieces.has(ouverte) and r.debout())
	t = attendre(func(): return not r.debout(), 180.0, 0.2)
	check("puis la maison du chef tombe", t < 150.0 and r.detruit and dit("repaire_detruit").size() == 1 and debout_(l) >= 5, "%.0f s, %d debout" % [t, debout_(l)])
	check("le message : plus de raid", "Le repaire des pillards est détruit" in message(), message())
	check("tout l'enclos est ouvert", r.pieces.is_empty() and c.monde.libre(c.monde.maille(r.pos)) and not ferme())
	attendre(func(): return k.pillards.is_empty(), 200.0)
	check("puis il n'y a plus personne", k.pillards.is_empty() and not k.en_cours())
	attendre(func(): return vivants(l).all(func(p): return p.etat == "repos"), 60.0)
	check("les vainqueurs attendent vos ordres", vivants(l).all(func(p): return p.etat == "repos"), str(vivants(l).map(func(p): return p.etat)))
	k.dans = 1.0
	c.avancer(JOUR * 3.0)
	check("trois jours, et pas un raid", dit("raid").is_empty() and k.pillards.is_empty())
	check("sa place n'est plus interdite", not "repaire" in v.refus("stockage", r.pos), v.refus("stockage", r.pos))


# --- Les machines -----------------------------------------------------------------------------------------------------

func _machine() -> void:
	r.gardes().map(func(x): return x).all(func(x): k.pillards.erase(x); return true)   # sans les gardes : les coups seuls
	r._releve = -1e9
	var pt := porte()
	var par_minute := func(quoi: String, m: Dictionary) -> float:
		var p = lever([[1, quoi]], r.pos + (m.pos - r.pos) * 1.6)[0]
		c.gens.assaillir([p], m.n)
		attendre(func(): return m.vie < Repaire.plein(m), 60.0, 0.1)
		c.avancer(0.05)
		var avant: float = m.vie
		c.avancer(30.0)
		var out: float = (avant - m.vie) * 2.0
		renvoyer([p])
		c.gens.arreter([])
		return out
	var cote := func(a: Vector2) -> Dictionary: return r.mur_pres(r.pos + a * 10.0)
	var u := Vector2(r.sens)
	var belier: float = par_minute.call("machine", cote.call(u.orthogonal()))
	var lourd: float = par_minute.call("lourd", cote.call(-u.orthogonal()))
	var fleche: float = par_minute.call("archer", cote.call(-u))
	var force: float = v.degats()
	check("une machine : 12 dégâts × 5, toutes les 2,4 s", pres(belier, 1500.0 * force, 125.0 * force), "%.0f" % belier)
	check("un fantassin lourd : 9, toutes les 1,5 s", pres(lourd, 360.0 * force, 30.0), "%.0f" % lourd)
	check("une flèche contre un mur : le quart", pres(fleche, 4.0 * 0.25 * 60.0 / 1.5 * force, 5.0), "%.0f" % fleche)
	# Sa place : en face, à la longueur de sa poutre, les fantassins à côté.
	var l := lever([[5, "lourd"], [1, "machine"]], devant(14.0))
	c.gens.assaillir(l, pt.n)
	attendre(func(): return l.all(func(p): return p.pos.distance_to(pt.pos) < 4.4 and p.chemin.is_empty()), 60.0, 0.2)
	var m = l[5]
	check("elle se met bien en face, à 3,7 m", pres(m.pos.distance_to(pt.pos), 3.7, 0.5) and absf((m.pos - pt.pos).dot(u.orthogonal())) < 0.5, "%.2f" % m.pos.distance_to(pt.pos))
	check("personne ne se tient dans la machine", l.slice(0, 5).all(func(p): return absf((p.pos - m.pos).dot(u.orthogonal())) > 1.1 or absf((p.pos - m.pos).dot(u)) > 1.9), str(l.slice(0, 5).map(func(p): return (p.pos - m.pos).snappedf(0.1))))
	check("ni dans le mur", l.all(func(p): return c.monde.libre(c.monde.maille(p.pos))))
	# Elle ne vise que les murs.
	renvoyer(l.slice(0, 5))
	k.dans = 0.0
	c.gens.arreter([m])
	m.pos = c.monde.site + Vector2(0, 16)
	var x = k.Pillard.new()
	x.n = 9999
	x.pos = m.pos + Vector2(3, 0)
	x.etat = "vient"
	k.bilan = {"nb": 1, "tues": 0, "partis": 0, "morts": 0, "perdu": {}}
	k.pillards.append(x)
	k.guetter(m)
	check("un pillard à côté : elle n'y touche pas", m.etat == "repos" and m.ordre.is_empty(), m.etat)
	dits = []
	c.gens.attaquer([m], x)
	check("même si on le lui demande", m.etat != "combat" or m.ordre.type != "attaquer", str(m.ordre))


# --- Ce que l'on voit et ce que l'on touche -----------------------------------------------------------------------------

func _ecran() -> void:
	apprendre(["3E1", "3E2"])
	riche(3000)
	var ord = c.hud.ordres
	await images(4)
	# Le camp militaire.
	await _choisir_bat(camp_m)
	var l_ := func() -> Array: return ord.cases.map(func(x): return x.code)
	var mots := func() -> Array: return ord.cases.map(func(x): return x.bouton.text.strip_edges())
	check("il propose ses recherches et ses soldats", SOLDATS.all(func(s): return s in l_.call()), str(l_.call()))
	await appuyer(case_de("lourd"))
	check("un clic forme un fantassin lourd", camp_m.file.any(func(e): return "lourd" in str(e)), str(camp_m.file))
	attendre(func(): return c.gens.combattants().size() == 1, 60.0)
	await images(3)
	check("la fiche les compte", "Infanterie lourde : 1" in c.hud._etat_batiment(camp_m), c.hud._etat_batiment(camp_m))
	# L'outil Formation.
	var ou: Vector2 = devant(50.0)
	var l := lever([[4, "lourd"], [3, "leger"], [2, "archer"], [1, "machine"]], ou)
	await images(4)
	check("neuf outils au cadran", c.hud.cadran.outils.size() == 9)
	c.commandes.choisir([c.gens.gens[0]])
	await images(3)
	check("une personne sans arme : l'outil est éteint", outil(Ordres.FORMER).disabled)
	c.commandes.choisir(l)
	await images(12)
	check("des combattants : il s'ouvre de lui-même sur ses quatre choix", not outil(Ordres.FORMER).disabled and mots.call() == ["Libre", "Ligne", "Colonne", "Carré"], str(mots.call()))
	await appuyer(ord.cases[3].bouton)
	check("un clic : tous en carré", l.all(func(p): return p.formation == "carre"))
	await images(3)
	await touche(KEY_B)
	await images(3)
	check("B : chaque formation porte sa lettre", c.commandes.grille and ord.cases.all(func(x): return x.lettre.visible))
	await touche(Ordres.TOUCHES[1])
	await images(3)
	check("puis la deuxième lettre : tous en ligne", l.all(func(p): return p.formation == "ligne"), l[0].formation)
	c.gens.former(l, "")
	# Leurs corps et leurs armes.
	await images(3)
	var tenus := l.map(func(p): return c.dessin._figures[p.n]._tenu)
	check("chacun ses armes : pique, épée, arc, bélier", tenus[0] == "pique" and tenus[4] == "epee" and tenus[7] == "arc" and tenus[9] == "barre", str(tenus))
	check("la machine a son corps à l'écran", c.dessin.armee._machines.has(l[9].n) and c.dessin.armee._machines[l[9].n].noeud.visible)
	# Le repaire.
	voir(r.pos, 60.0)
	await images(3)
	var a = c.dessin.armee
	check("le repaire est dessiné", a._pieces.size() == 41 and a._sol != null and a._decor != null, str(a._pieces.size()))
	check("ses gardes aussi, l'arc à la main", r.gardes().all(func(x): return c.dessin._pillards.has(x.n)) and c.dessin._pillards[r.gardes()[0].n]._tenu == "arc")
	var pt := porte()
	voir(pt.pos, 30.0)
	await images(3)
	var q := ecran(pt.pos, 3.4)
	check("sous le pointeur, la porte", c.commandes.sous(q).get("genre", "") == "repaire" and c.commandes.sous(q).get("n", 0) == pt.n, "%s, porte %d" % [c.commandes.sous(q), pt.n])
	await clic(q)
	check("un clic gauche : sa fiche", c.commandes.objet.get("genre", "") == "repaire" and "Repaire des pillards" in textes(c.hud), str(c.commandes.objet))
	c.commandes.choisir(l)
	await images(2)
	bouger(ecran(pt.pos, 3.4))
	await images(3)
	check("le pointeur dit ce qui se passera", c.commandes.intention() == "Abattre la porte", c.commandes.intention())
	await clic(ecran(pt.pos, 3.4), MOUSE_BUTTON_RIGHT)
	check("un clic droit : tous à l'assaut", l.all(func(p): return p.ordre.get("type", "") == "assaillir"), str(l.map(func(p): return p.ordre.get("type", ""))))
	r.frapper(pt, 400.0)
	await images(3)
	check("il l'a perdu en points de vie", pt.vie <= Age3.REPAIRE_MUR - 400.0 and pt.vie > 0.0)
	r.frapper(pt, 9999.0)
	await images(3)
	check("la porte tombe à l'écran", not a._pieces.has(pt.n) and message() == "La porte du repaire est abattue : vos combattants peuvent entrer.", message())
	c.commandes.choisir([l[0]])
	await images(3)
	check("la fiche d'un seul combattant", c.hud._milieu.visible and l[0].nom in textes(c.hud._milieu))
	k.blesser(l[0], 9999.0, null)
	await images(3)
	check("il meurt : elle se ferme", not c.hud._milieu.visible and c.commandes.choix.is_empty())
	c.commandes.objet = {"genre": "repaire", "n": 1}
	await images(3)
	check("la fiche de la maison du chef", c.hud._milieu.visible and "Maison du chef" in textes(c.hud._milieu))
	var restent: Array = r.gardes()
	r.frapper(r.pieces[1], 99999.0)
	check("les gardes encore debout s'enfuient", restent.size() >= 6 and restent.all(func(x): return x.etat == "part"), str(restent.map(func(x): return x.etat)))
	await images(3)
	check("tout s'écroule", a._pieces.is_empty() and "détruit" in message() and not c.hud._milieu.visible, message())
	# L'aide et Gestion.
	c.hud.aide.ouvrir()
	await images(3)
	check("l'aide a sa partie sur l'armée", "Ligne, Colonne ou Carré" in textes(c.hud.aide) and "repaire des pillards" in textes(c.hud.aide))
	await touche(KEY_ESCAPE)
	await touche(KEY_T)
	await images(3)
	check("l'arbre a sa branche Armée", "Armée" in textes(c.hud.arbre) and "Infanterie organisée" in textes(c.hud.arbre))
	await touche(KEY_ESCAPE)


# --- Sauver et reprendre ------------------------------------------------------------------------------------------------

func _etat_armee() -> Dictionary:
	return {
		"pieces": r.pieces.values().map(func(m): return [m.n, m.type, m.pos, m.vie]),
		"gardes": r.gardes().map(func(x): return [x.n, x.pos, x.vie, x.poste]),
		"soldats": c.gens.combattants().map(func(p): return [p.n, p.arme, p.formation, p.pos, float(p.vie), p.etat, p.ordre.get("type", ""), str(p.ordre.get("m", 0))]),
		"repaire": [r.pos, r.sens, r.detruit], "ferme": ferme(),
	}


## La même chose, à un quart de mètre et à un point de vie près : une image a pu passer à l'ouverture.
func _pareil(a, b) -> bool:
	if a is Array:
		return b is Array and a.size() == b.size() and range(a.size()).all(func(i): return _pareil(a[i], b[i]))
	if a is Vector2:
		return a.distance_to(b) < 0.25
	return absf(a - b) < 1.0 if a is float else a == b


func _reprise() -> void:
	apprendre(["3E1", "3E2"])
	riche(3000)
	var l := lever([[8, "lourd"], [2, "machine"]], devant(24.0))
	c.gens.former(l, "ligne")
	c.gens.assaillir(l, porte().n)
	attendre(func(): return r.pieces.size() < 41, 120.0, 0.2)
	c.avancer(1.0)
	c.enregistrer()
	var avant := _etat_armee()
	await ouvrir({"action": "reprendre"})
	k = c.combat
	r = k.repaire
	c._fx.reduce = true
	k.dans = 1e9
	_noter()
	_ecouter()
	var apres := _etat_armee()
	for quoi in avant:
		check("repris en plein assaut : " + quoi, _pareil(avant[quoi], apres[quoi]), "%s\n%s" % [str(avant[quoi]).left(300), str(apres[quoi]).left(300)])
	await images(4)
	check("le repaire est redessiné, brèche comprise", c.dessin.armee._pieces.size() == r.pieces.size() and r.pieces.size() < 41)
	attendre(func(): return not r.debout(), 200.0, 0.2)
	check("l'assaut continue jusqu'au bout", r.detruit)
	c.enregistrer()
	await ouvrir({"action": "reprendre"})
	k = c.combat
	r = k.repaire
	_noter()
	_ecouter()
	check("détruit, il le reste", r.detruit and not r.debout() and r.gardes().is_empty())
	await images(3)
	check("et rien ne se redresse", c.dessin.armee._pieces.is_empty())
	k.dans = 1.0
	c.avancer(JOUR * 2.0)
	check("ni raid, ni garde", dit("raid").is_empty() and k.pillards.is_empty())
	# Une partie d'avant l'armée.
	c.enregistrer()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Fichier.chemin))
	d["version"] = 8
	for bloc in d.values():
		if bloc is Dictionary:
			bloc.erase("repaire")
	d.erase("repaire")
	var f := FileAccess.open(Fichier.chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	await ouvrir({"action": "reprendre"})
	k = c.combat
	r = k.repaire
	check("une cité d'avant l'armée reçoit son repaire", r.debout() and r.gardes().size() == Age3.GARDES and ferme())
