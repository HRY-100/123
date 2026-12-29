extends "res://outils/tests/test_age3.gd"
## L'Âge III après le passage : 16 évolutions, 6 bâtiments neufs, le rempart, le marché, l'impôt, les caravanes,
## l'alliance, les routes pavées, les ponts et les villages. Avec de vrais clics et de vraies touches, puis en
## faisant passer le temps du jeu. En neuf parties, à lancer en même temps :
## godot --headless --path . -s res://outils/tests/test_cite.gd --
## donnees|effets|marche|voisins|ponts|villages|menus|vue|sauver
## Sans nom : toutes, l'une après l'autre. Écrit dans user://essai_cite_*.json.

const Age4 := preload("res://bench/ages/age4.gd")
const Age5 := preload("res://bench/ages/age5.gd")
const Age6 := preload("res://bench/ages/age6.gd")
const Cite := preload("res://bench/ages/cite.gd")
const Routes := preload("res://bench/ages/routes.gd")
const JOUR := 120.0

var dits: Array = []       # [événement, données], tels que l'écran les reçoit


func _tout() -> void:
	var a := OS.get_cmdline_user_args()
	var parties: Array = Array(a) if not a.is_empty() else ["donnees", "effets", "marche", "voisins", "ponts", "villages", "menus", "vue", "sauver"]
	Fichier.chemin = "user://essai_cite_%s.json" % parties[0]
	Preferences.chemin = "user://essai_cite.cfg"
	for p in parties:
		print("--- ", p)
		if p != "donnees":
			await _nouveau()
			await _passe()
			await _cite()
		await call("_" + p)
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


## Une petite cité : huit personnes, tous les savoirs du village, aucun de l'Âge III.
func _cite() -> void:
	apprendre(Age2.EVOS.keys())
	v._passer()
	await laisser_passer()
	c.hud.nouvel_age.fermer()
	c.combat.dans = 1e9
	riche()
	_ecouter()
	await images(3)


## Note ce que le jeu dit, sans le cacher à l'écran.
func _ecouter() -> void:
	dits = []
	var avant: Callable = v.sur
	v.sur = func(quoi, d):
		dits.append([quoi, d])
		avant.call(quoi, d)
	c.gens.sur = v.sur


func dit(quoi: String) -> Array:
	return dits.filter(func(e): return e[0] == quoi).map(func(e): return e[1])


func pres(a: float, b: float, e := 0.01) -> bool:
	return absf(a - b) <= e


## Les deux rives d'une eau à franchir : [de, vers], sans arbre ni bâtiment autour ; r : jusqu'où chercher.
func rives(r := 170.0) -> Array:
	var m = c.monde
	var z: int = m.zone(m.site + Vector2(0, 9))
	var mieux := []
	var dmin := INF
	for k in 90:
		var u := Vector2.from_angle(TAU * k / 90.0)
		var ici := Vector2.INF
		var d := 14.0
		while d < r:
			var q: Vector2 = m.centre(m.maille(m.site + u * d))
			if m.libre(m.maille(q)):
				if ici != Vector2.INF and ici.distance_to(q) > 8.0 and ici.distance_to(q) < 36.0 and _que_de_l_eau(ici, q) and d < dmin:
					mieux = [ici - u * 6.0, q + u * 6.0]
					dmin = d
				ici = q
			d += 2.0
	return mieux


func _que_de_l_eau(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b))
	for k in range(2, n - 1):
		if float(c.monde.sol.call(a.lerp(b, float(k) / n).x, a.lerp(b, float(k) / n).y)) >= 0.0:
			return false
	return c.monde.zone(a) == c.monde.zone(c.monde.site + Vector2(0, 9))


# --- Les données sont celles du document ----------------------------------------------------------------

func _donnees() -> void:
	var trois := FileAccess.get_file_as_string(ARBRE).get_slice("## Âge III :", 1).get_slice("\n## ", 0)
	var evos := {}
	var bats := {}
	for l in trois.split("\n"):
		var e := Array(l.trim_prefix("|").trim_suffix("|").split("|")).map(func(x): return x.strip_edges().replace(" ★", "").replace(" ◆", ""))
		if l.begins_with("| ") and e.size() == 7 and e[0].length() == 2:
			evos["3" + e[0]] = e
		elif l.begins_with("| ") and e.size() == 4 and e[0] != "Bâtiment":
			bats[e[0]] = e
	check("16 évolutions et 10 bâtiments dans le document", evos.size() == 16 and bats.size() == 10, "%d, %d" % [evos.size(), bats.size()])
	var nom := func(type: String) -> String: return Age3.FORMES.get(type, {}).get("nom", Age2.BATIMENTS[type].nom)
	var faux := []
	for code in Age3.EVOS:
		var e: Array = Age3.EVOS[code]
		var d: Array = evos.get(code, ["", "", "", "", "", "", ""])
		var demande := ", ".join(e[2].map(func(x): return x.substr(1) if x.begins_with("3") else Age2.EVOLUTIONS[x][0] + " (Âge II)"))
		if d[1] != e[0] or d[2] != nom.call(e[1]) or d[3] != ("rien" if demande == "" else demande) or d[4] != e[3]:
			faux.append([code, d, e])
	check("chaque évolution : nom, lieu, demande, taille", faux.is_empty() and Age3.EVOS.size() == 16 and Age3.EVOS.keys().all(func(x): return evos.has(x)), str(faux))
	# Deux effets disent ce que le jeu a déjà : ni métaux, ni zones.
	var autres := {"3A2": ["le rempart, le temple et la zone résidentielle", "le rempart et le temple"], "3A3": ["Bois, pierre et métaux", "Bois et pierre"]}
	faux = []
	for code in Age3.EVOS:
		var d: String = evos[code][5]
		if autres.has(code):
			d = d.replace(autres[code][0], autres[code][1])
		if d != Age3.EVOS[code][4]:
			faux.append([code, d, Age3.EVOS[code][4]])
	check("et son effet", faux.is_empty() and "zone résidentielle" in Age3.NOTES["3A2"], str(faux))
	faux = []
	var neufs := 0
	for type in Age3.FORMES.keys() + Age3.BATS.keys():
		var b: Dictionary = Age3.FORMES.get(type, Age3.BATS.get(type, {}))
		var d: Array = bats.get(nom.call(type), ["", "", "", ""])
		var demande: String = b.get("demande2", "") if Age3.FORMES.has(type) else " + ".join(b.demande)
		if d[2] != ("rien" if demande == "" else demande.substr(1)) or (d[3] != b.sert and type != "marche"):
			faux.append([type, d, demande])
		neufs += int(d[1] == "neuf")
	check("chaque bâtiment : nom, demande, usage", faux.is_empty() and neufs == 6, "%s %d" % [faux, neufs])
	check("un prix et un temps pour chacun", Age3.BATS.values().all(func(b): return b.pierre > 0 and b.temps > 0.0 and b.demi > 0.0) and Age3.FORMES.palissade.pierre > 0)
	check("une unité : 150 nourriture et 100 pierre", trois.contains("**Unité de coût :** 150 nourriture + 100 pierre.") and Age3.prix_evo("3A4") == {"nourriture": 150, "pierre": 100} and Age3.prix_evo("3A1") == {"nourriture": 300, "pierre": 200}, str(Age3.prix_evo("3A1")))
	check("les évolutions d'avant gardent leur prix", Age2.prix_evo("A1") == Age.prix_evo("A1") and Age2.prix_evo("2C1") == {"nourriture": 100, "bois": 75})
	var menu: Array = Age3.MENU[0][1] + Age3.MENU[1][1] + Age3.MENU[2][1]
	check("le menu propose chaque bâtiment une fois", Age2.BATIMENTS.keys().all(func(t): return menu.count(t) == int(not t in ["tente", "abri", "hutte", "halle"] + Age3.LOGIS.keys() + Age4.MENU[0][1] + Age5.MENU[0][1] + Age5.MENU[1][1] + Age6.MENU[0][1] + Age6.MENU[1][1])) and Age3.MENU.all(func(p): return p[1].size() <= 9), str(menu))
	check("l'Âge II ne connaît rien de l'Âge III", Age2.EVOS_II.keys().all(func(x): return not x.begins_with("3")) and Age2.EVOS_II.size() == 33 and not Age2.BATS_II.has("marche") and Age2.EVOLUTIONS.size() == 49 + Age4.EVOS.size() + Age5.EVOS.size() + Age6.EVOS.size(), "%d %d" % [Age2.EVOS_II.size(), Age2.EVOLUTIONS.size()])
	var icones: Dictionary = load("res://bench/ui_fx.gd").ICON_PATHS
	var trois_c: Array = Age2.COMMANDES.values().filter(func(x): return x.demande.begins_with("3"))
	check("chaque icône existe", Age3.EVOS.values().all(func(e): return icones.has(e[5])) and Age3.BATS.values().all(func(b): return icones.has(b.icone)) and trois_c.all(func(x): return icones.has(x.icone)) and icones.has(Age3.FORMES.palissade.icone),
		str(Age3.EVOS.values().map(func(e): return e[5]).filter(func(x): return not icones.has(x))))
	var modeles: Array = Age3.BATS.values().map(func(b): return b.modele) + Age3.BATS.values().map(func(b): return b.modele + "_OS") + [Age3.FORMES.palissade.modele, Age3.PORTE.modele]
	check("chaque modèle existe", modeles.all(func(m): return ResourceLoader.exists(Dessin._chemin(m))), str(modeles.filter(func(m): return not ResourceLoader.exists(Dessin._chemin(m)))))
	check("trois caravanes, trois alliances et trois soldats", trois_c.size() == 9 and trois_c.all(func(x): return Age3.BATS.has(x.lieu) and Age3.EVOS.has(x.demande)))
	var l: Array = Age3.VOISINES.values()
	check("plus la cité est loin, plus elle rapporte", range(1, 3).all(func(i): return l[i][2] > l[i - 1][2] and l[i][3] > l[i - 1][3]))


# --- Ce que chaque évolution change -----------------------------------------------------------------------

func _effets() -> void:
	var site: Vector2 = c.monde.site
	var t: Dictionary = v.batiments[0]
	# Verrous.
	check("rien de l'Âge III n'est donné", v.age == 3 and Age3.EVOS.keys().all(func(x): return not v.sait(x)))
	check("chaque verrou nomme ce qui l'ouvre", {"marche": "Monnaie", "civique": "Écriture", "bourg": "Réseaux de production", "temple": "Architecture en pierre", "aqueduc": "Conduites d'eau"}.keys().all(func(x): return v.verrou(x) == "Demande : " + {"marche": "Monnaie", "civique": "Écriture", "bourg": "Réseaux de production", "temple": "Architecture en pierre", "aqueduc": "Conduites d'eau"}[x]), v.verrou("bourg"))
	check("la palissade reste ouverte", v.verrou("palissade") == "" and v.forme("palissade").nom == "Palissade")
	poser("metallurgie", site, 20.0)
	check("les demandes entre évolutions", v.verrou("3B2").contains("Monnaie") and v.verrou("3C1").contains("Administration territoriale") and v.verrou("3D1").contains("Architecture en pierre") and v.verrou("3D4").contains("Travail du fer")
		and v.verrou("3B3") == "Demande : Marché" and v.verrou("3C3") == "Demande : Temple" and v.verrou("3D3") == "Demande : Bâtiment civique" and v.verrou("3C2") == "Demande : Village", "%s | %s | %s" % [v.verrou("3B2"), v.verrou("3B3"), v.verrou("3D4")])
	# Tout s'atteint, sans rien d'autre.
	var fonde := {}
	for _tour in 6:
		for type in Age3.BATS:
			if v.verrou(type) == "" and v.finis(type).is_empty():
				var ou: Vector2 = site
				var mini := 20.0
				if type == "bourg":
					mini = Age3.BOURG_LOIN + 2.0
				poser(type, ou, mini)
				fonde[type] = true
		for code in Age3.EVOS:
			if not v.sait(code) and v.verrou(code) == "":
				apprendre([code])
	check("les 16 évolutions et les 6 bâtiments s'atteignent", Age3.EVOS.keys().all(v.sait) and fonde.size() == 6, "%s %s" % [Age3.EVOS.keys().filter(func(x): return not v.sait(x)), fonde.keys()])
	for b in v.batiments.values():
		if b.n > 0:
			v.retirer(b)
	for code in Age3.EVOS:
		v.acquis.erase(code)
	v._former()
	# A1 : le territoire.
	var loin := endroit("maison", site + Vector2(0, 190))
	var hors := []
	for k in 40:
		var q: Vector2 = v.caler(site + Vector2.from_angle(TAU * k / 40.0) * 200.0)
		hors.append(v.refus("maison", q))
	check("on bâtit à moins de 150 m du centre, et on dit pourquoi", hors.all(func(x): return x.begins_with("Hors du territoire : à moins de 150 m du centre administratif") or x.begins_with("Trop près du bord")) and (loin == Vector2.INF or loin.distance_to(site) <= 150.0), str(hors[0]))
	apprendre(["3A1"])
	loin = endroit("maison", site + Vector2(0, 190))
	check("l'administration territoriale double le territoire", v.territoire() == 300.0 and loin != Vector2.INF and loin.distance_to(site) > 150.0 and v.refus("maison", site + Vector2(0, 310)).begins_with("Hors du territoire : à moins de 300 m"), "%s %s" % [loin, v.refus("maison", site + Vector2(0, 310))])
	# A2 : le rempart.
	riche()
	var mur: Dictionary = v.fonder("palissade", endroit("palissade", site, 40.0))
	v.batir(mur, 1, 1000.0)
	var k: Object = c.combat
	var vie: float = k.mur_plein(mur)
	var p0: Dictionary = v.prix_bat("palissade")
	apprendre(["3A2"])
	check("la palissade devient un rempart, sur place, deux fois plus solide", v.infos(mur).nom == "Rempart" and vie == 150.0 and k.mur_plein(mur) == 300.0, "%s %.0f" % [v.infos(mur).nom, k.mur_plein(mur)])
	check("un mur neuf se paie en pierre", p0.has("bois") and not p0.has("pierre") and v.prix_bat("palissade").keys() == ["pierre"], "%s %s" % [p0, v.prix_bat("palissade")])
	check("sa porte aussi change", v.porte().nom == "Porte du rempart" and v.porte().modele == Age3.PORTE.modele)
	# A3, D4 : les cadences.
	var cad := [v.cadence("arbre"), v.cadence("pierre"), v.cadence("baies"), v.cadence("grain")]
	apprendre(["3A3"])
	check("travail du fer : bois et pierre + 50 %, rien d'autre", [v.cadence("arbre"), v.cadence("pierre"), v.cadence("baies"), v.cadence("grain")] == [cad[0] * 1.5, cad[1] * 1.5, cad[2], cad[3]])
	apprendre(["3D4"])
	check("araire : quatre paysans font le travail de cinq", pres(v.cadence("grain") * 4.0, cad[3] * 5.0, 0.0001) and v.cadence("baies") == cad[2] and v.cadence("lait") == v.cadence("baies") / cad[2] * v.cadence("lait"))
	var champ := poser("parcelles", c.monde.fertiles[0].pos)
	champ.travail = 0.0
	var pr := []
	for sait in [true, false]:
		champ.travail = 0.0
		if not sait:
			v.acquis.erase("3D4")
		v.preparer(champ, 1.0) if v.has_method("preparer") else null
		pr.append(champ.travail)
	check("et préparent le champ un quart plus vite", pr[1] > 0.0 and pres(pr[0] / pr[1], 1.25, 0.001), str(pr))
	# B1 : l'écriture.
	var d0 := [v.duree("3B3"), v.duree("A1"), v.duree(Age2.PASSAGE), v.duree("famille")]
	apprendre(["3B1"])
	check("écriture : toute recherche dure un quart de moins, pas les arrivées", pres(v.duree("3B3"), d0[0] * 0.75) and pres(v.duree("A1"), d0[1] * 0.75) and v.duree("famille") == d0[3], "%s" % [d0])
	# D2 : l'aqueduc.
	apprendre(["3D2"])
	check("l'aqueduc se bâtit au bord de l'eau", v.refus("aqueduc", endroit("maison", site, 10.0)) in ["À bâtir au bord de l'eau"], v.refus("aqueduc", endroit("maison", site, 10.0)))
	poser("maison", site, 16.0)
	poser("maison", site, 16.0)
	var l0: int = v.logements()
	var aq := poser("aqueduc", site, 10.0)
	check("un aqueduc : moitié plus d'habitants par logement", not aq.is_empty() and v.logements() == Age2.BATS.maison.loge * 0 + _loges(1.5) and l0 == _loges(1.0) and v.logements() > l0, "%d %d" % [l0, v.logements()])
	poser("aqueduc", site, 10.0)
	check("deux aqueducs ne donnent pas plus", v.logements() == _loges(1.5))
	for b in v.actifs("aqueduc"):
		b.route = false
	check("sans route, il n'amène rien", v.logements() == l0, str(v.logements()))
	# C3 : le temple.
	var te := poser("temple", site, 20.0)
	c.avancer(0.1)
	check("un temple sans les cultes communs ne change rien", v.cite.ferveur(te.pos) == 1.0)
	apprendre(["3C3"])
	c.avancer(0.1)
	check("cultes communs : + 25 % à moins de 50 m du temple, rien au-delà", v.cite.ferveur(te.pos + Vector2(49, 0)) == 1.25 and v.cite.ferveur(te.pos + Vector2(51, 0)) == 1.0)
	poser("temple", te.pos, 14.0)
	c.avancer(0.1)
	check("deux temples ne donnent pas plus", v.cite.ferveur(te.pos) == 1.25)
	# Et cela se voit au travail.
	var ab: Dictionary = c.monde.gisements[c.monde.ajouter("baies", c.monde.point_libre(te.pos + Vector2(0, 12)), {"reste": 5000, "max": 5000})]
	var recolte := func() -> float:
		rassembler()
		riche()
		c.gens.recolter([g[0]], ab)
		attendre(func(): return g[0].etat == "travail", 60.0, 0.1)
		g[0].temps = 0.0
		g[0].charge = 0
		var n0: int = ab.reste
		c.avancer(6.0)
		return n0 - ab.reste + g[0].temps
	var avec: float = recolte.call()
	for b in v.actifs("temple"):
		b.route = false
	var sans: float = recolte.call()
	check("la cueillette voisine va un quart plus vite", pres(avec / maxf(sans, 0.01), 1.25, 0.04), "%.2f %.2f" % [avec, sans])
	c._parti = true


## Places de tous les logements, chacun multiplié et arrondi.
func _loges(f: float) -> int:
	return v.actifs("tente").reduce(func(n, b): return n + int(v.infos(b).loge * f), 0) + v.actifs("maison").reduce(func(n, b): return n + int(v.infos(b).loge * f), 0)


# --- Le marché et l'impôt -------------------------------------------------------------------------------

func _marche() -> void:
	var site: Vector2 = c.monde.site
	var s: Dictionary = c.gens.stock
	check("avant la monnaie, on parle d'or", v.nom_res("or", 5) == "or")
	apprendre(["3A4"])
	check("après, de pièces", v.nom_res("or", 5) == "pièces" and v.nom_res("or", 1) == "pièce")
	var m := poser("marche", site, 16.0)
	var ci = v.cite
	riche(1000)
	s["or"] = 100
	check("100 de bois : 18 de moins que le prix d'achat n'est jamais rendu", ci.prix_achat("bois") == 27 and ci.prix_vente("bois") == 14, "%d %d" % [ci.prix_achat("bois"), ci.prix_vente("bois")])
	check("acheter : les pièces partent, le bois arrive", ci.echanger(m, "bois", true) and s["or"] == 73 and s.bois == 1100, str(s))
	check("et le prix monte de 10 %, pour cette ressource seulement", pres(ci.cours.bois, 1.1) and ci.cours.pierre == 1.0 and ci.prix_achat("bois") == 30, "%s %d" % [ci.cours, ci.prix_achat("bois")])
	check("vendre : l'inverse", ci.echanger(m, "pierre", false) and s["or"] == 87 and s.pierre == 900 and pres(ci.cours.pierre, 0.9), str(s))
	# Acheter puis revendre, ou l'inverse, ne rapporte jamais.
	var pire := -INF
	for allie in ["", "korra"]:
		ci.allie = allie
		for res in Cite.RESSOURCES:
			for depart in [0.3, 0.33, 0.5, 0.9, 1.0, 1.4, 2.8, 3.0]:
				for ordre in [[true, false], [false, true], [true, true, false, false], [false, false, true, true]]:
					ci.cours[res] = depart
					riche(1000)
					for x in ordre:
						ci.echanger(m, res, x)
					if s[res] == 1000:
						pire = maxf(pire, s["or"] - 1000)
	ci.allie = ""
	check("acheter puis revendre ne fait jamais gagner de pièces", pire <= 0.0 and pire > -INF, str(pire))
	# Retour au prix normal en cinq jours.
	for res in ci.cours:
		ci.cours[res] = 1.0
	riche(1000)
	for _k in 3:
		ci.echanger(m, "bois", true)
	var haut: float = ci.cours.bois
	c.avancer(JOUR * 2.5)
	var moitie: float = ci.cours.bois
	c.avancer(JOUR * 2.6)
	check("le prix revient en cinq jours", pres(moitie - 1.0, (haut - 1.0) / 2.0, 0.01) and ci.cours.bois == 1.0, "%.3f %.3f %.3f" % [haut, moitie, ci.cours.bois])
	# Les refus.
	riche(1000)
	s["or"] = 10
	check("sans assez de pièces", ci.refuse(m, "bois", true) == "Il manque 17 pièces." and not ci.echanger(m, "bois", true), ci.refuse(m, "bois", true))
	s.bois = 40
	check("sans assez de bois", ci.refuse(m, "bois", false) == "Il manque 60 bois." and not ci.echanger(m, "bois", false), ci.refuse(m, "bois", false))
	riche(1000)
	s.nourriture = v.plafond() - 50
	check("la réserve de nourriture est pleine", ci.refuse(m, "nourriture", true) == "La réserve de nourriture est pleine", ci.refuse(m, "nourriture", true))
	m.route = false
	check("un marché sans route ne vend rien", ci.refuse(m, "bois", true).begins_with("Inactif") and not ci.echanger(m, "bois", true), ci.refuse(m, "bois", true))
	m.route = true
	# L'impôt.
	apprendre(["3B1"])
	var civ := poser("civique", site, 16.0)
	riche(0)
	c.avancer(JOUR)
	check("pas d'impôt sans la loi", s["or"] == 0 and not ci.percoit(), str(s["or"]))
	apprendre(["3B2"])
	peuple(40)
	c.avancer(JOUR)
	check("une pièce par habitant et par jour : 40", s["or"] in [39, 40], str(s["or"]))
	c.avancer(JOUR * 0.5)
	check("20 de plus en une demi-journée", s["or"] in [59, 60], str(s["or"]))
	civ.route = false
	c.avancer(JOUR * 0.5)
	check("sans bâtiment civique en service, plus rien ne rentre", s["or"] in [59, 60], str(s["or"]))
	c._parti = true


# --- Les cités voisines -----------------------------------------------------------------------------------

func _voisins() -> void:
	var site: Vector2 = c.monde.site
	var s: Dictionary = c.gens.stock
	var ci = v.cite
	apprendre(["3A4", "3B1"])
	var m := poser("marche", site, 16.0)
	check("une caravane demande les routes commerciales", v.empeche(m, "caravane>korra") == "Demande : Routes commerciales", v.empeche(m, "caravane>korra"))
	apprendre(["3B3"])
	riche(1000)
	check("elle se prépare au marché et se paie", v.lancer(m, "caravane>korra") and s.bois == 900 and s.nourriture == 950, str(s))
	v.lancer(m, "caravane>thalis")
	v.lancer(m, "caravane>ombrane")
	check("trois par marché", v.empeche(m, "caravane>korra") == "3 caravanes au plus par marché", v.empeche(m, "caravane>korra"))
	c.avancer(41.0)
	check("la première attend devant le marché", ci.caravanes.size() == 1 and ci.caravanes[0].pos.distance_to(m.pos) < 12.0 and dit("caravane").size() == 1)
	var x: Dictionary = ci.caravanes[0]
	s["or"] = 0
	c.avancer(5.0)
	var bords := []
	for vers in Age3.VOISINES:
		var q: Vector2 = ci.sortie(vers, m.pos)
		bords.append(q)
		check("elle sort de la carte vers " + Age3.VOISINES[vers][0], maxf(absf(q.x), absf(q.y)) > c.monde.cote * 0.5 - 14.0 and not c.monde.chemin(m.pos + Vector2(0, 9), q).is_empty(), str(q))
	check("chacune de son côté", bords[0].distance_to(bords[1]) > 150.0 and bords[1].distance_to(bords[2]) > 150.0)
	var saut := 0.0
	var lent := 0.0
	var ici: Vector2 = x.pos
	var t0 := 0.0
	while x.etat == "part" and t0 < 400.0:
		c.avancer(0.5)
		t0 += 0.5
		saut = maxf(saut, x.pos.distance_to(ici))
		if x.etat == "part" and x.pos.distance_to(ici) > 0.0:
			lent = maxf(lent, x.vitesse)
		ici = x.pos
	check("elle marche jusqu'au bord, sans sauter", x.etat == "loin" and x.pos.distance_to(bords[0]) < 1.0 and saut <= 1.51 and lent <= 3.01, "%s %.2f %.2f" % [x.etat, saut, lent])
	var t1 := attendre(func(): return x.etat == "revient", 100.0)
	check("elle reste un quart de jour à Korra", pres(t1, JOUR * 0.25, 1.1), str(t1))
	var or0: int = s["or"]
	attendre(func(): return x.etat == "charge", 400.0)
	check("elle rapporte 40 pièces à son retour, puis repart seule", s["or"] == or0 + 40 and dit("caravane_rentree").size() >= 1 and x.pos.distance_to(m.pos) < 12.0, "%d %d" % [or0, s["or"]])
	c.avancer(6.0)
	check("sans autre ordre", x.etat == "part")
	# Le trajet : plus loin rapporte plus par voyage, et la durée est celle du voyage.
	check("les voyages : 40, 90, 190 pièces, taxe comprise", Age3.VOISINES.keys().map(func(z): return ci.gain(z)) == [40, 90, 190])
	# Le marché coupé de sa route.
	attendre(func(): return x.etat == "charge", 600.0)
	m.route = false
	c.avancer(20.0)
	check("marché sans route : elle attend devant", x.etat == "charge")
	m.route = true
	c.avancer(6.0)
	check("et repart quand il en retrouve une", x.etat == "part")
	# L'alliance.
	var civ := poser("civique", site, 16.0)
	riche(1000)
	check("une alliance demande la diplomatie", v.empeche(civ, "alliance>korra") == "Demande : Diplomatie", v.empeche(civ, "alliance>korra"))
	apprendre(["3D3"])
	check("elle se conclut au bâtiment civique : 150 pièces", v.lancer(civ, "alliance>korra") and s["or"] == 850, str(s["or"]))
	riche(1000)
	check("une à la fois", v.empeche(civ, "alliance>thalis") == "Des envoyés sont déjà en route", v.empeche(civ, "alliance>thalis"))
	c.avancer(61.0)
	check("alliés", ci.allie == "korra" and dit("alliance").size() == 1 and v.empeche(civ, "alliance>korra") == "Vous êtes déjà alliés")
	check("plus de taxe : au marché, et avec Korra", ci.taxe() == 0.0 and ci.prix_achat("pierre") == 22 and ci.prix_vente("pierre") == 18 and ci.gain("korra") == 50 and ci.gain("thalis") == 90, "%d %d" % [ci.prix_achat("pierre"), ci.prix_vente("pierre")])
	# Le raid.
	var n0: int = g.size()
	var h0: int = v.habitants()
	var libre: bool = v.empeche(v.batiments[0], "personne") == ""
	var k: Object = c.combat
	k._arriver(c.monde.point_libre(site + Vector2(-150, 60)), 3)
	var aide: Array = g.filter(func(p): return p.renfort)
	check("un raid : six défenseurs alliés arrivent", aide.size() == 6 and g.size() == n0 + 6 and aide.all(func(p): return p.arme == "defenseur") and dit("renforts").size() == 1, "%d %d" % [aide.size(), g.size()])
	check("ils ne comptent ni dans les habitants ni dans les logements", v.habitants() == h0 and (v.empeche(v.batiments[0], "personne") == "") == libre)
	check("ils viennent du côté de Korra, à pied", aide.all(func(p): return p.pos.distance_to(site) < 100.0 and p.pos.distance_to(site) > 30.0) and aide.all(func(p): return not p.chemin.is_empty()))
	c.gens.aller([aide[0]], site + Vector2(4, 12))
	check("on les dirige comme les nôtres", aide[0].etat == "marche" or not aide[0].chemin.is_empty(), aide[0].etat)
	attendre(func(): return not k.en_cours(), 400.0, 0.1)
	check("ils battent les pillards", not k.en_cours() and dits.any(func(e): return true))
	c.avancer(60.0)
	check("puis rentrent chez eux", g.filter(func(p): return p.renfort).is_empty() and g.size() <= n0 and dit("quitte").size() >= 4, "%d %d" % [g.size(), dit("quitte").size()])
	# Sans bâtiment civique.
	v.retirer(civ)
	k._arriver(c.monde.point_libre(site + Vector2(-150, 60)), 1)
	check("sans bâtiment civique, l'allié n'est pas prévenu", g.filter(func(p): return p.renfort).is_empty())
	for p in k.pillards.duplicate():
		p.vie = 0.0
	c._parti = true


# --- Routes pavées et ponts ---------------------------------------------------------------------------------

func _ponts() -> void:
	var m = c.monde
	var site: Vector2 = m.site
	var r = v.routes
	var s: Dictionary = c.gens.stock
	var b := rives()
	check("la carte a une eau à franchir", b.size() == 2, str(b))
	if b.is_empty():
		return
	var avant: Array = r.trace(b[0], b[1])
	check("avant l'ingénierie, aucune route ne passe sur l'eau", avant.all(func(x): return m.terre_ferme(m.centre(x))))
	var a_pied: PackedVector2Array = m.chemin(b[0], b[1])
	apprendre(["3A2", "3D1"])
	riche(1000)
	check("une route pavée : 2 pierres tous les 2 m", r.pierre() == 2 and v.routes.prix([m.maille(site + Vector2(30, 30))]) == {"pierre": 2} or r.mailles.has(m.maille(site + Vector2(30, 30))))
	var l: Array = r.trace(b[0], b[1])
	var eau: Array = l.filter(func(x): return not m.terre_ferme(m.centre(x)))
	check("la route franchit l'eau, d'un seul tenant", eau.size() >= 3 and range(1, l.size()).all(func(i): return (l[i] - l[i - 1]).length() == 1.0 or absi(l[i].x - l[i - 1].x) <= 1 and absi(l[i].y - l[i - 1].y) <= 1), "%d sur %d" % [eau.size(), l.size()])
	var prix: Dictionary = r.prix(l)
	check("le pont se paie en plus : 5 pierres et 3 bois tous les 2 m", prix == {"pierre": 2 * l.filter(func(x): return not r.mailles.has(x)).size() + 5 * eau.size(), "bois": 3 * eau.size()}, str(prix))
	s.bois = 0
	check("sans bois, pas de pont", v.tracer(l) == "Il manque %d bois." % prix.bois and r.ponts.is_empty())
	riche(1000)
	check("tracer pose le pont", v.tracer(l) == "" and r.ponts.size() == 1 and s.bois == 1000 - prix.bois and s.pierre == 1000 - prix.pierre, str(s))
	var po: Dictionary = r.ponts[0]
	check("ses deux bouts sont sur la terre", not po.a in po.mailles and not po.b in po.mailles and m.sol.call(m.centre(po.a).x, m.centre(po.a).y) > -1.0 and m.sol.call(m.centre(po.b).x, m.centre(po.b).y) > -1.0, "%s %s %s" % [po, m.sol.call(m.centre(po.a).x, m.centre(po.a).y), m.sol.call(m.centre(po.b).x, m.centre(po.b).y)])
	# On y passe.
	var p = g[0]
	p.pos = m.point_libre(b[0])
	c.gens.aller([p], b[1])
	var dessus := false
	var t0 := 0.0
	while not p.chemin.is_empty() and p.etat != "repos" and t0 < 120.0:
		c.avancer(0.1)
		t0 += 0.1
		dessus = dessus or m.ponts.has(m.maille(p.pos))
	check("on le traverse à pied", dessus and p.pos.distance_to(b[1]) < 4.0, "%s %.1f" % [dessus, p.pos.distance_to(b[1])])
	var court := _long(b[0], m.chemin(b[0], b[1]))
	check("et le chemin raccourcit", a_pied.is_empty() or court < _long(b[0], a_pied) * 0.8, "%.0f au lieu de %.0f" % [court, _long(b[0], a_pied)])
	check("les bateaux passent dessous", po.mailles.filter(m.navigable).size() * 2 >= po.mailles.size() or po.mailles.all(func(x): return m.sol.call(m.centre(x).x, m.centre(x).y) > -1.0), str(po.mailles.map(m.navigable)))
	check("une seconde route ne repaie pas le pont", r.prix(r.trace(b[0], b[1])) == {})
	# La vitesse.
	var droite := []
	for i in 40:
		var q: Vector2i = m.maille(site + Vector2(0, 40)) + Vector2i(i, 0)
		droite.append(q)
	var piste := _piste(40)
	var temps := []
	for pave in [false, true]:
		if pave:
			r.poser(piste)
		p.pos = m.centre(piste[0])
		c.gens.aller([p], m.centre(piste[-1]))
		temps.append(attendre(func(): return p.chemin.is_empty() or p.etat == "repos", 120.0, 0.05))
	check("on marche moitié plus vite sur la route", pres(temps[0] / temps[1], 1.5, 0.08), str(temps))
	var x0: PackedVector2Array = m.chemin(m.centre(piste[0]) + Vector2(0, 4), m.centre(piste[-1]) + Vector2(0, 4))
	var sur := 0
	for i in range(1, x0.size()):
		for z in 20:
			sur += int(m.paves.has(m.maille(x0[i - 1].lerp(x0[i], z / 20.0)))) if x0[i - 1].distance_to(x0[i]) > 20.0 else 0
	check("et l'on fait un petit détour pour la prendre", sur >= 15, str(sur))
	# Effacer le pont : celui qui est dessus regagne la rive.
	p.pos = m.centre(po.mailles[po.mailles.size() / 2])
	c.gens.arreter([p])
	var q2 = g[1]
	q2.pos = m.point_libre(b[0])
	c.gens.aller([q2], b[1])
	c.avancer(0.2)
	r.effacer([po.mailles[1]])
	check("effacer un bout du pont l'enlève tout entier", r.ponts.is_empty() and po.mailles.all(func(x): return not m.libre(x) and not r.mailles.has(x)))
	check("qui était dessus regagne la rive", m.terre_ferme(p.pos), str(p.pos))
	c.avancer(20.0)
	check("qui allait y passer ne marche pas sur l'eau", m.terre_ferme(q2.pos), str(q2.pos))
	# Trop large.
	var large: Array = r._par_un_pont(m.maille(b[0]), m.maille(b[1]), {})
	check("sans pont, la route sait encore passer", not large.is_empty())
	c._parti = true


func _long(de: Vector2, l: PackedVector2Array) -> float:
	var d := 0.0
	for q in l:
		d += de.distance_to(q)
		de = q
	return d


## n mailles libres d'affilée, vers l'est, près du camp.
func _piste(n: int) -> Array:
	var m = c.monde
	var c0: Vector2i = m.maille(m.site)
	for rayon in range(8, 120):
		for dy in [rayon, -rayon]:
			for dx in range(-60, 60, 4):
				var l := range(n).map(func(i): return c0 + Vector2i(dx + i, dy))
				if l.all(func(x): return range(-2, 5).all(func(j): return m.libre(x + Vector2i(0, j))) and not v.routes.mailles.has(x)):
					return l
	return []


# --- Les villages ---------------------------------------------------------------------------------------------

func _villages() -> void:
	var site: Vector2 = c.monde.site
	var s: Dictionary = c.gens.stock
	apprendre(["3A1", "3A2", "3A4", "3B1", "3B2", "3C1"])
	poser("civique", site, 16.0)
	var pres_du := endroit("maison", site, 20.0)
	check("un village se bâtit loin du centre", v.refus("bourg", pres_du).begins_with("Trop près") or v.refus("bourg", pres_du).begins_with("Il y a") or v.refus("bourg", pres_du).begins_with("Le terrain"), v.refus("bourg", pres_du))
	var q := endroit("bourg", site, Age3.BOURG_LOIN)
	check("à 70 m au moins", q != Vector2.INF and q.distance_to(site) >= 70.0)
	var plein: int = v.plafond()
	var b := poser("bourg", site, Age3.BOURG_LOIN)
	check("il garde 1 800 de nourriture en plus", v.plafond() == plein + 1800, "%d %d" % [plein, v.plafond()])
	var voisin := Vector2.INF
	for k in 48:
		var z: Vector2 = v.caler(b.pos + Vector2.from_angle(TAU * k / 48.0) * 40.0)
		if z.distance_to(site) > 72.0 and "autre village" in v.refus("bourg", z):
			voisin = z
	check("deux villages ne se touchent pas", voisin != Vector2.INF)
	# Dépôt : on rapporte là, pas au centre.
	var arbre: Dictionary = c.monde.gisements[c.monde.ajouter("baies", c.monde.point_libre(b.pos + Vector2(0, 14)), {"reste": 100000, "max": 100000})]
	rassembler()
	g[0].pos = c.monde.point_libre(b.pos + Vector2(3, 12))
	c.gens.recolter([g[0]], arbre)
	var loin := [0.0]
	attendre(func():
		loin[0] = maxf(loin[0], g[0].pos.distance_to(b.pos))
		return s.nourriture > 0, 200.0, 0.2)
	check("on y rapporte les récoltes", s.nourriture > 0 and loin[0] < 30.0, "%d %.0f" % [s.nourriture, loin[0]])
	# Les domaines.
	c.avancer(JOUR)
	check("sans les domaines autonomes, personne ne s'y installe", v.cite.domaines() == 0 and v.habitants() == 8)
	apprendre(["3C2"])
	c.avancer(JOUR * 2.0)
	check("50 habitants en deux jours", v.cite.domaines() in [49, 50], str(v.cite.domaines()))
	c.avancer(JOUR * 2.1)
	check("100 en quatre, pas plus", v.cite.domaines() == 100 and v.habitants() == 108 and g.size() == 8, str(v.habitants()))
	check("ils ne prennent pas de logement", v.empeche(v.batiments[0], "personne") == "" or v.logements() <= 8, v.empeche(v.batiments[0], "personne"))
	s["or"] = 0
	c.avancer(JOUR)
	check("et paient l'impôt : 108 pièces par jour", s["or"] in [107, 108], str(s["or"]))
	b.route = false
	c.avancer(1.0)
	check("un village coupé de la route ne compte plus", v.cite.domaines() == 0 and v.plafond() == plein)
	b.route = true
	c.avancer(1.0)
	check("ses habitants l'attendaient", v.cite.domaines() == 100)
	v.retirer(b)
	c.avancer(1.0)
	check("démoli, ils s'en vont", v.cite.domaines() == 0 and v.habitants() == 8)
	c._parti = true


# --- L'écran ------------------------------------------------------------------------------------------------

func _choisir_bat(b: Dictionary) -> void:
	c.commandes.choisir([])
	c.commandes.objet = {"genre": "batiment" if b.n > 0 else "tente", "n": b.n}
	await images(4)


func _menus() -> void:
	var ord = c.hud.ordres
	var s: Dictionary = c.gens.stock
	var types := func() -> Array: return ord.cases.map(func(x): return x.etat.get_bound_arguments()).filter(func(x): return not x.is_empty()).map(func(x): return x[0])
	var vues := func() -> Array: return ord.cases.map(func(e): return e.code)
	var tourne := func() -> String: return ord.cases[-1].bouton.text.replace("\n", " ").strip_edges()
	riche()
	# Bâtir : trois pages.
	c.commandes.choisir([g[0]])
	await images(3)
	await appuyer(outil(Ordres.BATIR))
	await images(4)
	for k in 3:
		check("« Bâtir », page « %s »" % Age3.MENU[k][0], types.call() == Age3.MENU[k][1] and tourne.call() == Age3.MENU[(k + 1) % 3][0], "%s → %s" % [types.call(), tourne.call()])
		var places: Array = ord.cases.map(func(x): return x.bouton.get_global_rect())
		check("aucune case n'en cache une autre", range(places.size()).all(func(i): return range(i).all(func(j): return not places[i].grow(-2.0).intersects(places[j].grow(-2.0)))))
		await appuyer(ord.cases[-1].bouton)
		await images(4)
	check("et l'on revient à la première", types.call() == Age3.MENU[0][1], str(types.call()))
	check("rien n'est encore ouvert, sauf la palissade et le camp militaire", Age3.MENU[0][1].filter(func(x): return v.verrou(x) == "") == ["camp_militaire", "palissade"] and "Demande : Monnaie" in case_de("marche").tooltip_text and case_de("palissade").text.begins_with("Palissade"), case_de("marche").tooltip_text)
	# Le centre administratif.
	await touche(KEY_ESCAPE)
	await touche(KEY_ESCAPE)
	await touche(KEY_H)
	await images(4)
	var codes := Age3.EVOS.keys().filter(func(x): return Age3.EVOS[x][1] == "tente")
	check("le centre : qui faire venir, puis les recherches de l'Âge III", vues.call() == ["personne", "famille", "defenseur", "frondeur", "archer", "appel", "passage", ""] and tourne.call() == "Recherches de l'Âge III", "%s %s" % [vues.call(), tourne.call()])
	await appuyer(ord.cases[-1].bouton)
	await images(4)
	var restent := Age.EVOS.keys().filter(func(x): return Age.EVOS[x][1] == "tente" and not v.sait(x))
	check("ses sept recherches et le passage, puis ce qu'il reste de l'Âge I : rien de l'Âge II, tout y est su", codes.size() == 7 and vues.call() == codes + ["passage", ""] and tourne.call() == ("Recherches de l'Âge I" if not restent.is_empty() else "Habitants, combattants"), "%s %s" % [vues.call(), tourne.call()])
	await appuyer(case_de("3A4"))
	await images(3)
	check("un clic lance la Monnaie, au prix de l'Âge III", v.en_recherche("3A4") and s.nourriture == 550 - Age3.prix_evo("3A4").nourriture and s.pierre == 550 - Age3.prix_evo("3A4").pierre, str(s))
	check("une évolution verrouillée dit ce qu'elle demande", "Demande : Administration territoriale" in case_de("3C1").tooltip_text, case_de("3C1").tooltip_text)
	check("son aide dit ce qui viendra plus tard", "seuls les murs reçoivent des coups" in case_de("3A2").tooltip_text)
	check("avant la Monnaie, on compte l'or", c.hud._actifs["or"][1] == "Or" and v.nom_res("or", 3) == "or")
	c.avancer(200.0)
	await create_timer(0.3).timeout
	check("acquise, elle s'annonce, et l'or devient des pièces", v.sait("3A4") and message().begins_with("Acquis : Monnaie") and c.hud._actifs["or"][0].text == "Pièces" and "au marché" in c.hud._bulle_or.tooltip_text and v.nom_res("or", 3) == "pièces", message() + " / " + c.hud._actifs["or"][0].text)
	# Le marché.
	apprendre(["3B1", "3A2", "3A1", "3C1", "3D1"])
	riche()
	var m := poser("marche", c.monde.site, 16.0)
	riche(500)
	await _choisir_bat(m)
	var dits_ := func() -> Array: return ord.cases.map(func(x): return x.bouton.text.replace("\n", " ").strip_edges())
	check("le marché : vendre et acheter les trois ressources, puis les caravanes", dits_.call() == ["Vendre 100 nourriture", "Acheter 100 nourriture", "Vendre 100 bois", "Acheter 100 bois", "Vendre 100 pierre", "Acheter 100 pierre", "Routes et caravanes"], str(dits_.call()))
	var bas := func(k: int) -> String: return "".join(ord.cases[k].bas.find_children("*", "Label", true, false).map(func(l): return l.text))
	check("chaque case dit ce qu'elle rapporte ou coûte", bas.call(2).replace("\u00a0", " ") == "+ %d" % v.cite.prix_vente("bois") and bas.call(3) == str(v.cite.prix_achat("bois")), "%s %s" % [bas.call(2), bas.call(3)])
	var gain: int = v.cite.prix_vente("bois")
	await appuyer(ord.cases[2].bouton)
	await images(3)
	check("un clic vend 100 bois", s.bois == 400 and s["or"] == 500 + gain, str(s))
	check("le prix de la vente suivante a baissé, à l'écran aussi", v.cite.prix_vente("bois") < gain and bas.call(2).replace("\u00a0", " ") == "+ %d" % v.cite.prix_vente("bois"), bas.call(2))
	var cout: int = v.cite.prix_achat("pierre")
	await appuyer(ord.cases[5].bouton)
	await images(3)
	check("un clic achète 100 pierre", s.pierre == 600 and s["or"] == 500 + gain - cout, str(s))
	check("l'aide dit la taxe et le retour du prix", "taxe de 20 % comprise" in ord.cases[2].bouton.tooltip_text.replace("\u00a0", " ") and "en 5 jours" in ord.cases[2].bouton.tooltip_text.replace("\u00a0", " "), ord.cases[2].bouton.tooltip_text)
	s["or"] = 0
	await images(2)
	await appuyer(ord.cases[3].bouton)
	check("sans pièces, le marché dit ce qui manque", message().begins_with("Il manque ") and message().ends_with("pièces.") and s.bois == 400, message())
	await appuyer(ord.cases[-1].bouton)
	await images(4)
	check("l'autre page : la recherche et les trois caravanes", vues.call() == ["3B3", "caravane>korra", "caravane>thalis", "caravane>ombrane", ""] and tourne.call() == "Vendre, acheter", str(vues.call()))
	check("sans les routes commerciales, une caravane est fermée", "Demande : Routes commerciales" in case_de("caravane>korra").tooltip_text)
	apprendre(["3B3"])
	riche()
	await appuyer(case_de("caravane>thalis"))
	await images(3)
	check("un clic en prépare une", m.file.size() == 1 and m.file[0].quoi == "caravane>thalis" and s.bois == 450, str(m.file))
	c.avancer(41.0)
	await images(4)
	check("elle est prête : on le dit, et la fiche la compte", "Thalis" in message() and "1 caravane sur 3" in c.hud._etat_batiment(m), message() + " / " + c.hud._etat_batiment(m))
	# Le bâtiment civique.
	var ci := poser("civique", c.monde.site, 16.0)
	await _choisir_bat(ci)
	check("le bâtiment civique : lois, diplomatie et trois alliances", vues.call() == ["3B2", "3D3", "alliance>korra", "alliance>thalis", "alliance>ombrane"], str(vues.call()))
	check("sa fiche, avant la loi", "pas encore d'impôt" in c.hud._etat_batiment(ci))
	apprendre(["3B2", "3D3"])
	riche()
	await images(3)
	check("puis ce que l'impôt rapporte", "Impôt : %d pièces par jour" % v.habitants() in c.hud._etat_batiment(ci) and "Pas encore d'alliée" in c.hud._etat_batiment(ci), c.hud._etat_batiment(ci))
	await appuyer(case_de("alliance>korra"))
	c.avancer(61.0)
	await images(4)
	check("l'alliance se conclut, se dit et se voit", v.cite.allie == "korra" and "Korra" in message() and "Alliée : Korra" in c.hud._etat_batiment(ci) and "Acquis" in case_de("alliance>korra").get_child(0).get_children().map(func(x): return x.text if x is Label else ""), message())
	await _choisir_bat(m)
	check("au marché, plus de taxe", "sans taxe : vous êtes alliés à Korra" in ord.cases[0].bouton.tooltip_text.replace("\u00a0", " "), ord.cases[0].bouton.tooltip_text)
	# Chaque fiche s'écrit ; la forge et le temple ont leurs recherches.
	apprendre(["3C2", "3C3", "3D2"])
	poser("temple", c.monde.site, 20.0)
	var attendu := {"temple": 1, "metallurgie": 4}
	for type in attendu:
		await _choisir_bat(v.finis(type)[0] if not v.finis(type).is_empty() else poser(type, c.monde.site, 20.0))
		check("ce qui se cherche ici : " + type, ord.cases.size() == attendu[type], str(vues.call()))
	check("la fiche de chacun s'écrit", v.batiments.values().all(func(b): return c.hud._etat_batiment(b) != "") and "50 m" in c.hud._etat_batiment(v.finis("temple")[0]))
	# L'arbre.
	await touche(KEY_T)
	await images(4)
	var cartes: Array = c.hud.arbre.find_children("*", "PanelContainer", true, false).filter(func(p): return p.has_meta("nom"))
	var noms_ := cartes.map(func(p): return p.get_meta("nom"))
	var une_fois := {}
	for n in noms_:
		une_fois[n] = true
	check("l'arbre : 16 évolutions et 10 bâtiments de l'Âge III d'abord", noms_.slice(0, 16).all(func(n): return Age3.EVOS.values().any(func(e): return e[0] == n)) and noms_.slice(16, 26) == ["Centre administratif", "Grenier", "Forge", "Rempart", "Marché", "Bâtiment civique", "Village", "Temple", "Aqueduc", "Camp militaire"], str(noms_.slice(0, 27)))
	check("chaque chose une seule fois, les Âges II et I ensuite", une_fois.size() == noms_.size() and Age2.EVOS.values().all(func(e): return une_fois.has(e[0])) and Age.EVOS.values().all(func(e): return une_fois.has(e[0])) and not une_fois.has("Palissade"), str(noms_.size()))
	check("il ne manque plus rien de l'Âge III", not "ne sont pas encore dans le jeu" in textes(c.hud.arbre))
	await touche(KEY_ESCAPE)
	# Gestion.
	c.gestion.ouvrir("evolutions")
	await images(4)
	var volet := str(c.gestion.detail())
	check("Gestion : 49 évolutions, les trois âges par branche", ["acquises sur 49", "Âge III, par branche", "Écrits et commerce", "Âge II, par branche", "Âge I, par branche"].all(func(x): return x in volet), volet.left(300))
	var barres: Array = c.gestion._evolutions().filter(func(x): return x.get("forme", "") == "b3")
	check("ses cinq branches comptent 16 évolutions", barres.size() == 1 and barres[0].l.map(func(x): return int(x.val.get_slice(" sur ", 1))) == [4, 3, 3, 4, 2], str(barres.map(func(b): return b.l.map(func(x): return x.val))))
	check("les pièces sont en réserve", c.gestion.reserves().any(func(r): return r[2] == "Pièces"), str(c.gestion.reserves().map(func(r): return r[2])))
	c.gestion._voir_atelier("or")
	await images(2)
	check("un clic sur les pièces mène au marché", c.gestion.objet == m.n)
	c.gestion.choisir("logement")
	await images(3)
	check("le logement dit ce que rapporte l'impôt", "L'impôt rapporte %d pièces par jour." % v.habitants() in c.gestion._explication(), c.gestion._explication())
	for b in v.batiments.values():
		c.gestion.voir_objet(b.n)
		await images(1)
	c.gestion.fermer()
	c._parti = true


# --- Ce que l'on voit sur la carte ------------------------------------------------------------------------

func _vue() -> void:
	var m = c.monde
	var d = c.dessin
	var r = v.routes
	# Le rempart remplace la palissade.
	apprendre(["2E1"])
	riche()
	var a := couloir(9)
	var q := a + Vector2(16.0, 0.0)
	var l: Array = v.palisser(a, q)
	for b in l:
		v.batir(b, 1, 1000.0)
	await images(3)
	check("une palissade d'abord", modele(l[0]) == d._maille(Age2.BATS.palissade.modele) and modele(l[4]) == d._maille(Age2.PORTE.modele))
	apprendre(["3A2"])
	await images(3)
	check("l'Architecture en pierre la change en rempart, porte comprise", modele(l[0]) == d._maille(Age3.FORMES.palissade.modele) and modele(l[4]) == d._maille(Age3.PORTE.modele) and v.infos(l[4]).nom == "Porte du rempart")
	c.combat._arriver(m.point_libre(l[4].pos + Vector2(0.0, 5.0)), 2)
	await images(4)
	check("un raid ferme sa porte", modele(l[4]) == d._maille(Age3.PORTE.clos), str(c.combat.pillards.size()))
	c.combat.pillards.clear()
	c.combat.bilan = {}
	c.combat.dans = 1e9
	c.avancer(1.0)
	await images(4)
	check("et le calme la rouvre", modele(l[4]) == d._maille(Age3.PORTE.modele))
	riche()
	c.commandes.choisir([g[0]])
	await voir(a, 45.0)
	await appuyer(case_de("palissade"))
	await bouger(ecran(a + Vector2(0, 6)))
	await images(3)
	check("on trace un rempart, payé en pierre", c.hud._indice_texte.text == "Appuyer, puis glisser : %d pierre par longueur" % v.prix_bat("palissade").pierre and d._lignes[0].multimesh.mesh == d._maille(Age3.FORMES.palissade.modele), c.hud._indice_texte.text)
	await touche(KEY_ESCAPE)
	await touche(KEY_ESCAPE)
	# Les routes pavées et le pont, avec la souris.
	var terre: Texture2D = d.routes._matiere.albedo_texture
	apprendre(["3D1"])
	await images(3)
	check("l'Ingénierie civile pave les routes", d.routes._matiere.albedo_texture != terre and "tex_sol" in d.routes._matiere.albedo_texture.resource_path)
	var b2 := rives()
	riche(1000)
	c.commandes.choisir([])
	await voir((b2[0] + b2[1]) * 0.5, 70.0)
	await touche(KEY_C)
	await images(3)
	check("l'aide de l'outil dit le prix d'un pont", "un pont droit de 44 m au plus" in ord_route().tooltip_text.replace("\u00a0", " "), ord_route().tooltip_text)
	bouton(ecran(b2[0]), MOUSE_BUTTON_LEFT, true)
	for k in 5:
		await bouger(ecran(b2[0].lerp(b2[1], (k + 1) / 5.0)), MOUSE_BUTTON_MASK_LEFT)
	await images(3)
	var dit_: String = c.commandes.intention()
	check("en tirant : la longueur, le pont et les deux prix", ", avec un pont : " in dit_ and " pierre et " in dit_ and dit_.contains(" bois"), dit_)
	c.gens.stock.bois = 0
	await images(3)
	check("sans bois, on le dit", "il manque " in c.commandes.intention() and not c.commandes._troncon_bon, c.commandes.intention())
	c.gens.stock.bois = 1000
	await images(2)
	bouton(ecran(b2[1]), MOUSE_BUTTON_LEFT, false)
	await images(4)
	check("on relâche : le pont est là, une travée tous les 4 m environ", r.ponts.size() == 1 and d.routes._ponts.size() == 1 and absi(d.routes._ponts.values()[0].get_child_count() - roundi(r.ponts[0].long / 4.0)) <= 1, "%d %d" % [r.ponts.size(), d.routes._ponts.size()])
	if r.ponts.is_empty():
		c._parti = true
		return
	await touche(KEY_ESCAPE)
	var po: Dictionary = r.ponts[0]
	var milieu: Vector2 = po.de + po.u * po.long * 0.5
	check("on marche sur son tablier, au-dessus de l'eau", c.hauteur(milieu) > c.WATER_Y + 0.8 and absf(c.hauteur(milieu) - Routes.tablier(po, 0.5)) < 0.001, "%.2f" % c.hauteur(milieu))
	check("à ses bouts, il touche le sol", absf(Routes.tablier(po, 0.0) - m.sol.call(po.de.x, po.de.y)) < 0.1)
	g[0].pos = milieu
	await images(3)
	check("une personne y est debout", absf(d._figures[g[0].n].position.y - c.hauteur(milieu)) < 0.05, "%.2f" % d._figures[g[0].n].position.y)
	var travee: MeshInstance3D = d.routes._ponts.values()[0].get_child(0)
	check("ses travées suivent sa direction", absf(Vector2(travee.transform.basis.x.x, travee.transform.basis.x.z).normalized().dot(po.u)) > 0.999)
	r.effacer([po.mailles[0]])
	await images(3)
	check("effacé, il disparaît de l'image", d.routes._ponts.is_empty() and c.hauteur(milieu) < c.WATER_Y)
	# Une caravane.
	apprendre(["3A4", "3B3"])
	var ma := poser("marche", m.site, 16.0)
	riche()
	v.lancer(ma, "caravane>ombrane")
	c.avancer(41.0)
	await images(3)
	check("une caravane : un marchand et deux chariots", d._convois.size() == 1 and d._convois.values()[0].chars.size() == 2)
	var x: Dictionary = v.cite.caravanes[0]
	for k in 60:
		c.avancer(0.5)
		await process_frame
	var co: Dictionary = d._convois[x.n]
	check("elle roule, les chariots en file derrière", x.etat == "part" and co.chars[0].pos.distance_to(x.pos) < 4.3 and co.chars[1].pos.distance_to(co.chars[0].pos) < 5.5 and co.chars[1].pos.distance_to(co.chars[0].pos) > 3.0 and co.chars[0].charge.visible, "%s %.1f %.1f" % [x.etat, co.chars[0].pos.distance_to(x.pos), co.chars[1].pos.distance_to(co.chars[0].pos)])
	attendre(func(): return x.etat == "loin", 300.0)
	await images(3)
	check("au bord de la carte, elle disparaît", x.etat == "loin" and not co.marchand.visible and not co.chars[0].noeud.visible, x.etat)
	# Les renforts d'un allié s'en vont.
	apprendre(["3B1", "3D3"])
	poser("civique", m.site, 16.0)
	v.cite.allier("korra")
	var nb: int = d._figures.size()
	var rf: Array = v.cite.secourir()
	await images(3)
	check("les renforts ont leur corps", d._figures.size() == nb + 6 and rf.size() == 6)
	check("ils ne comptent pas dans la population", c.hud._population.text.begins_with("%d / " % c.gens.nombre()) or await _peu_apres(func(): return c.hud._population.text.begins_with("%d / " % c.gens.nombre())), c.hud._population.text)
	for p in rf:
		c.gens.quitter(p)
	await images(3)
	check("ils repartent sans laisser de corps", d._figures.size() == nb and d._tombes.is_empty(), str(d._figures.size()))
	c._parti = true


func _peu_apres(cond: Callable) -> bool:
	await create_timer(0.3).timeout
	return cond.call()


func ord_route() -> Button:
	return c.hud.ordres._voirie[0].bouton


# --- Sauvegarde -----------------------------------------------------------------------------------------------

func _etat_cite() -> Dictionary:
	var ci = v.cite
	return {"cours": ci.cours.values().map(func(x): return snappedf(x, 0.001)), "allie": ci.allie, "n": ci.caravanes.map(func(x): return [x.vers, x.etat, x.m, (x.pos as Vector2).snapped(Vector2.ONE * 4.0), snappedf(x.t, 5.0) if x.etat in ["charge", "loin"] else 0.0]),
		"ponts": v.routes.ecrire_ponts(), "pav": c.monde.paves.size(), "domaines": ci.domaines(), "or": c.gens.stock["or"], "age": v.age, "acquis": v.acquis.keys(), "mur": v.batiments.values().filter(func(b): return b.type == "palissade").map(func(b): return v.infos(b).nom),
		"passe": c.monde.ponts.keys().all(c.monde.libre), "renforts": g.filter(func(p): return p.renfort).size(), "habitants": v.habitants()}


func _sauver() -> void:
	var site: Vector2 = c.monde.site
	apprendre(Age3.EVOS.keys())
	var m := poser("marche", site, 16.0)
	poser("civique", site, 16.0)
	poser("bourg", site, Age3.BOURG_LOIN)
	riche()
	v.fonder("palissade", endroit("palissade", site, 44.0))
	var b := rives()
	riche(1000)
	v.routes.poser(v.routes.trace(b[0], b[1]))
	v.lancer(m, "caravane>korra")
	v.lancer(m, "caravane>ombrane")
	v.lancer(m, "caravane>thalis")
	v.cite.echanger(m, "bois", true)
	v.cite.allier("thalis")
	attendre(func(): return v.cite.caravanes.size() == 3 and v.cite.caravanes[0].etat == "part" and v.cite.caravanes[2].etat == "charge", 300.0)
	c.combat._arriver(c.monde.point_libre(site + Vector2(-150, 60)), 2)
	c.avancer(2.0)
	var avant := _etat_cite()
	check("de quoi garder : un pont, trois caravanes, un allié, des renforts", avant.ponts.size() == 1 and avant.n.size() == 3 and avant.renforts == 6 and avant.domaines > 0, str(avant))
	c.enregistrer()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Fichier.chemin))
	check("la sauvegarde est de la version du jeu", int(d.version) == Fichier.VERSION, str(d.version))
	await ouvrir({"action": "reprendre"})
	_noter()
	var apres := _etat_cite()
	var faux := avant.keys().filter(func(x): return str(avant[x]) != str(apres[x]))
	check("tout revient", faux.is_empty(), str(faux.map(func(x): return [x, avant[x], apres[x]])))
	check("les caravanes en route ont retrouvé leur chemin", v.cite.caravanes.filter(func(x): return x.etat in ["part", "revient"]).all(func(x): return not x.chemin.is_empty()))
	c.avancer(5.0)
	check("et avancent", v.cite.caravanes[0].etat in ["part", "loin"] and v.cite.caravanes[0].pos.distance_to(avant.n[0][3]) > 6.0)
	check("on passe toujours sur le pont", c.monde.zone(c.monde.point_libre(b[0])) == c.monde.zone(c.monde.point_libre(b[1])))
	# Une partie d'avant la version 8.
	d.version = 7
	for x in ["cite", "ponts"]:
		d.village.erase(x)
	d.village.acquis = d.village.acquis.filter(func(x): return not x.begins_with("3"))
	d.village.batiments = d.village.batiments.filter(func(x): return not Age3.BATS.has(x.type))
	for x in d.gens.gens if d.has("gens") and d.gens is Dictionary and d.gens.has("gens") else []:
		x.erase("renfort")
	var f := FileAccess.open(Fichier.chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	await ouvrir({"action": "reprendre"})
	_noter()
	c.avancer(5.0)
	check("une partie de la version 7 s'ouvre encore", v.age == 3 and v.cite.cours.bois == 1.0 and v.cite.allie == "" and v.cite.caravanes.is_empty() and v.routes.ponts.is_empty(), str(_etat_cite()))
	check("et ses savoirs de l'Âge II sont là", Age2.EVOS.keys().all(v.sait))
	c._parti = true
