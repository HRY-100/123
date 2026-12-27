extends "res://outils/tests/test_cite.gd"
## Les zones de l'Âge III : tracer, les parcelles, « S'installer », la vie des habitants, le marché et sa part, la
## Grande moisson, l'Appel aux familles, le coup de main. Avec de vrais clics et de vraies touches, puis en faisant
## passer le temps du jeu. En neuf parties, à lancer en même temps :
## godot --headless --path . -s res://outils/tests/test_zones.gd --
## nombres|tracer|installer|seuls|vivre|quartier|pouvoirs|ecran|reprise
## Sans nom : toutes, l'une après l'autre. Écrit dans user://essai_zones_*.json.

const Zones := preload("res://bench/ages/zones.gd")
const Combat := preload("res://bench/ages/combat.gd")
const ENTRE := ["agricole", "residentielle"]   # à l'Âge III ; la commerciale : test_commerce.gd

var z                      # les zones
var axe := Vector2.ZERO    # de la rue


func _tout() -> void:
	var a := OS.get_cmdline_user_args()
	var parties: Array = Array(a) if not a.is_empty() else ["nombres", "tracer", "installer", "seuls", "vivre", "quartier", "pouvoirs", "ecran", "reprise"]
	Fichier.chemin = "user://essai_zones_%s.json" % parties[0]
	Preferences.chemin = "user://essai_zones.cfg"
	for p in parties:
		print("--- ", p)
		if p != "nombres":
			await _nouveau()
			await _passe()
			await _cite()
			z = v.zones
		await call("_" + p)
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


## Une longue rue depuis le centre, là où la zone aurait au moins ce nombre de parcelles. Rend son milieu.
func rue(type := "agricole", lots := 6, n := 40) -> Vector2:
	var s: Vector2 = c.monde.site
	for k in 16:
		var u := Vector2.from_angle(TAU * k / 16.0)
		var l: Array = v.routes.trace(s + u * 14.0, s + u * (14.0 + n * 2.0))
		if l.size() < n - 6:
			continue
		var avant: Dictionary = v.routes.mailles.duplicate()
		v.routes.poser(l)
		v.routes.poser(v.routes.trace(s + Vector2(0.0, 12.0), s + u * 14.0))
		var milieu := s + u * (14.0 + n)
		if z.tiendraient(type, z.rectangle(milieu - Vector2.ONE * 60.0, milieu + Vector2.ONE * 60.0)).size() >= lots:
			axe = u
			return milieu
		v.routes.effacer(v.routes.mailles.keys().filter(func(m): return not avant.has(m)))
	check("une rue avec %d parcelles" % lots, false)
	return s


## La zone, ouverte et tracée des deux côtés d'une rue neuve.
func zone(type := "agricole", lots := 6, n := 40) -> Vector2:
	z.ouvertes[type] = true
	var q := rue(type, lots, n)
	z.tracer(type, q - Vector2.ONE * 60.0, q + Vector2.ONE * 60.0)
	return q


## Ces personnes sont installées tout de suite, maison et champ bâtis. Rend leurs maisons.
func loger(qui: Array, type: String, q: Vector2) -> Array:
	riche(5000)
	z.installer(qui, type, q)
	attendre(func(): return qui.all(func(p): return p.bat() > 0), 120.0)
	for p in qui:
		var b: Dictionary = v.batiments[p.bat()]
		v.batir(b, 1, 10000.0)
		if b.champ > 0:
			v.batir(v.batiments[b.champ], 1, 10000.0)
	attendre(func(): return qui.all(func(p): return p.habitant > 0), 60.0)
	c.avancer(1.0)
	return qui.map(func(p): return z.maison(p))


func _lignes(titre: String) -> String:
	return FileAccess.get_file_as_string(ARBRE).get_slice(titre, 1).get_slice("\n**", 0)


# --- Les nombres et le document ------------------------------------------------------------------------------

func _nombres() -> void:
	var tout := FileAccess.get_file_as_string(ARBRE)
	var l := {}
	for x in _lignes("**Quand chaque zone s'ouvre**").split("\n"):
		var e := Array(x.trim_prefix("|").trim_suffix("|").split("|")).map(func(y): return y.strip_edges())
		if e.size() == 5:
			l[e[0]] = e
	check("agricole : dès l'entrée dans l'âge, avec un grenier", l["Agricole"][2] == "dès l'entrée dans l'âge" and l["Agricole"][3] == "Grenier" and Age3.ZONES.agricole.habitants == 0 and Age3.ZONES.agricole.monument == "grenier" and Age3.ZONES.agricole.savoir == "")
	check("résidentielle : 600 habitants, centre et architecture", l["Résidentielle"][2] == "600" and l["Résidentielle"][3] == "Centre administratif + A2" and Age3.ZONES.residentielle.habitants == 600 and Age3.ZONES.residentielle.monument == "tente" and Age3.ZONES.residentielle.savoir == "3A2")
	check("les deux pouvoirs, mot pour mot", tout.contains("| Agricole | Grande moisson | %s |" % Age3.POUVOIRS.moisson.sert) and tout.contains("| Résidentielle | Appel aux familles | %s |" % Age3.POUVOIRS.appel.sert))
	check("ce que l'appel change est ce qu'il dit", Age3.APPEL == 2.0 and Age3.APPEL_J == 5.0)
	check("seul au bout d'une demi-journée, tant qu'il en reste plus de 8", tout.contains("après une demi-journée (1 minute)") and tout.contains("il ne reste que 8 travailleurs dirigés") and Age3.OISIF_S == 60.0 and Age.JOUR == 120.0 and Age3.DIRIGES == 8)
	check("coup de main : 10 habitants, 2 jours", tout.contains("10 habitants reviennent sous les ordres du joueur pendant 2 jours") and Age3.COUP_DE_MAIN == 10 and Age3.COUP_DE_MAIN_J == 2.0)
	check("la part : 10, 20 ou 30 %, et 20 pour commencer", tout.contains("Votre part : 10, 20 ou 30 %, au choix") and Age3.PARTS == [10, 20, 30] and Age3.PART == 20)
	var icones: Dictionary = load("res://bench/ui_fx.gd").ICON_PATHS
	check("chaque icône existe", (Age3.ZONES.values() + Age3.LOGIS.values() + Age3.POUVOIRS.values()).all(func(x): return icones.has(x.icone)) and icones.has("zone"))
	var modeles := []
	for x in Age3.LOGIS.values():
		for fin in ["", "_OS", "_B", "_B_OS"]:
			modeles.append(x.modele + fin)
	check("chaque maison a deux modèles, et leurs charpentes", modeles.all(func(m): return ResourceLoader.exists(Dessin._chemin(m))), str(modeles.filter(func(m): return not ResourceLoader.exists(Dessin._chemin(m)))))
	var menu: Array = Age3.MENU[0][1] + Age3.MENU[1][1] + Age3.MENU[2][1]
	check("une ferme et une maison du quartier ne se posent pas à la main", ["fermette", "logis"].all(func(t): return Age3.LOGIS.has(t) and not t in menu and Age2.BATIMENTS.has(t)))
	check("plus on prend, moins on est content", Age3.ACCUEIL == [0.5, 1.0, 1.5])
	check("chaque métier a un nom, chaque poste un bâtiment", Age3.POSTES.keys().all(func(t): return Age2.BATIMENTS.has(t) and Age3.POSTES[t].size() == 3 and Age3.POSTES[t][0] > 0) and Gens.METIERS.keys().all(func(t): return Age3.METIERS.has(t)))
	check("la maison et son champ tiennent dans la parcelle", ENTRE.all(func(t): return Zones.MAISON[t] * 2.0 + 1.0 >= Age3.LOGIS[Age3.ZONES[t].bat].barre and (Zones.FACE + 0.5) * 2.0 >= Age3.LOGIS[Age3.ZONES[t].bat].barre) and Zones.CHAMP + 2 < Zones.FOND.agricole)
	check("un texte pour chaque âge d'avant : la note de l'architecture", "600 habitants" in Age3.NOTES["3A2"])


# --- Tracer ------------------------------------------------------------------------------------------------------

func _tracer() -> void:
	var s: Vector2 = c.monde.site
	check("sans grenier, la zone agricole attend", z.attend("agricole") == "Demande : Grenier en service", z.attend("agricole"))
	check("la résidentielle dit ses deux manques", z.attend("residentielle") == "Demande : Architecture en pierre, 600 habitants (%d)" % v.habitants(), z.attend("residentielle"))
	var gr := poser("grenier", s, 20.0)
	c.avancer(1.0)
	check("le grenier l'ouvre, et le jeu le dit", z.attend("agricole") == "" and dit("zone_ouverte") == [{"type": "agricole"}] and "Zone agricole : ouverte" in message(), message())
	v.retirer(gr)
	c.avancer(1.0)
	check("ouverte, elle le reste", z.attend("agricole") == "" and dit("zone_ouverte").size() == 1)
	apprendre(["3A2"])
	check("à 600 habitants moins un, la résidentielle attend encore", z.attend("residentielle").contains("600 habitants"))
	peuple(600)
	c.avancer(1.0)
	check("à 600, elle s'ouvre", z.attend("residentielle") == "" and dit("zone_ouverte").size() == 2, z.attend("residentielle"))
	peuple(8)
	# Le terrain.
	var tout: Array = z.rectangle(s - Vector2.ONE * 400.0, s + Vector2.ONE * 400.0)
	var dehors := tout.filter(func(m): return c.monde.centre(m).distance_to(s) > v.territoire() or not c.monde.terre_ferme(c.monde.centre(m)))
	check("une zone va sur la terre ferme, dans le territoire", tout.size() > 1000 and dehors.is_empty(), "%d dont %d dehors" % [tout.size(), dehors.size()])
	check("sans route, aucune parcelle", z.tiendraient("agricole", z.rectangle(s + Vector2(60, -90), s + Vector2(140, -40))).is_empty())
	var q := rue("agricole", 8)
	dits = []
	var a := q - Vector2.ONE * 40.0
	var b := q + Vector2.ONE * 40.0
	var promis: Array = z.tiendraient("agricole", z.rectangle(a, b))
	var n: int = z.tracer("agricole", a, b)
	check("tracer pose la zone, et le dit une fois", n == z.mailles.size() and n > 500 and dit("zone").size() == 1 and dit("zone")[0].mailles.size() == n and z.en(q + axe.orthogonal() * 8.0) == "agricole")
	check("l'aperçu annonçait les bonnes parcelles", promis.size() == z.libres("agricole").size() and promis.map(func(x): return x.pos) == z.libres("agricole").map(func(x): return x.pos), "%d %d" % [promis.size(), z.libres("agricole").size()])
	check("retracer la même ne change rien", z.tracer("agricole", a, b) == 0 and dit("zone").size() == 1)
	# Les parcelles.
	var lots: Array = z.libres("agricole")
	var vus := {}
	var faux := []
	for x in lots:
		for m in z._sol("agricole", x.pos, x.tour):
			if vus.has(m) or v.routes.mailles.has(m) or z.mailles.get(m, "") != "agricole" or not c.monde.libre(m):
				faux.append(m)
			vus[m] = true
	check("aucune ne chevauche une autre, une route, un arbre ou l'eau", faux.is_empty() and vus.size() == lots.size() * 5 * 8, str(faux))
	check("chacune a sa porte sur une route en service", lots.all(func(x): return v.routes.reliees.has(c.monde.maille(x.pos) - Zones._vers_le_fond(x.tour) * 2)))
	check("la maison regarde la route", lots.all(func(x): return z.porte({"pos": x.pos, "tour": x.tour, "type": "fermette", "n": 1}).distance_to(c.monde.centre(c.monde.maille(x.pos) - Zones._vers_le_fond(x.tour) * 2)) < x.pos.distance_to(c.monde.centre(c.monde.maille(x.pos) - Zones._vers_le_fond(x.tour) * 2))))
	# Une route coupée, un bâtiment posé là.
	var routes: Array = v.routes.reliees.keys().filter(func(m): return c.monde.centre(m).distance_to(s) < 30.0)
	v.routes.effacer(routes)
	z.perimer()
	check("une rue coupée du centre n'a plus de parcelle", z.libres("agricole").size() < lots.size() / 2.0, "%d" % z.libres("agricole").size())
	v.routes.poser(routes)
	check("reliée, elle les retrouve", z.libres("agricole").size() == lots.size(), "%d" % z.libres("agricole").size())
	riche()
	var abri := {}
	for d in range(0, 8):
		var la: Vector2 = v.caler(lots[0].pos + Vector2(Zones._vers_le_fond(lots[0].tour)) * d)
		if abri.is_empty() and v.refus("reserve", la) == "":
			abri = v.fonder("reserve", la)
	check("un bâtiment posé sur une parcelle la prend", not abri.is_empty() and z.libres("agricole").all(func(x): return x.pos != lots[0].pos) and z.libres("agricole").size() < lots.size())
	v.retirer(abri)
	check("retiré, elle revient", z.libres("agricole").size() == lots.size())
	riche()
	var champ := {}
	for d in range(0, 8):
		var la: Vector2 = v.caler(lots[0].pos + Vector2(Zones._vers_le_fond(lots[0].tour)) * d)
		if champ.is_empty() and v.refus("parcelles", la) == "":
			champ = v.fonder("parcelles", la)
	check("un champ aussi, où l'on peut marcher", not champ.is_empty() and z.libres("agricole").all(func(x): return x.pos != lots[0].pos))
	v.retirer(champ)
	check("une ferme et une maison ne sont pas parmi ce que l'on pose", Age3.LOGIS.keys().all(func(t): return not t in v.types()) and v.types().has("parcelles"))
	# Une zone par-dessus l'autre, puis effacer.
	z.ouvertes["residentielle"] = true
	var m: int = z.tracer("residentielle", q, b)
	check("l'autre zone prend la place", m > 0 and z.en(q + Vector2.ONE * 6.0) == "residentielle" and z.mailles.size() == n)
	check("ses parcelles sont moins profondes", z.libres("residentielle").all(func(x): return z._sol("residentielle", x.pos, x.tour).size() == 25))
	var bat: int = v.batiments.size()
	z.tracer("", a, b)
	check("effacer : plus de zone, et rien de bâti ne disparaît", z.mailles.is_empty() and v.batiments.size() == bat and z.libres("agricole").is_empty())
	check("près du repaire, pas de parcelle", c.combat.repaire.debout() and Age3.REPAIRE_LIBRE == 60.0)


# --- « S'installer » ------------------------------------------------------------------------------------------------

func _installer() -> void:
	var q := zone("agricole", 6)
	riche(1000)
	var p = g[0]
	var prix: Dictionary = v.prix_bat("fermette")
	var bois: int = c.gens.stock.bois
	var pierre: int = c.gens.stock.pierre
	check("un ordre, une parcelle", z.installer([p], "agricole", q) == 1 and p.ordre.type == "installer" and c.gens.activite(p) == "Va prendre ses matériaux", c.gens.activite(p))
	var lots: int = z.libres("agricole").size()
	attendre(func(): return p.ordre.has("prix"), 60.0)
	check("il prend ses matériaux dans la réserve", c.gens.stock.bois == bois - prix.bois and c.gens.stock.pierre == pierre - prix.pierre and prix == {"bois": 60, "pierre": 15} and c.gens.activite(p) == "Porte ses matériaux à sa parcelle", "%d %d" % [bois - c.gens.stock.bois, pierre - c.gens.stock.pierre])
	c.gens.aller([p], c.monde.site)
	check("un nouvel ordre l'annule : tout revient", c.gens.stock.bois == bois and c.gens.stock.pierre == pierre and z.libres("agricole").size() == lots + 1 and p.habitant == 0)
	z.installer([p], "agricole", q)
	attendre(func(): return p.bat() > 0, 120.0)
	var b: Dictionary = v.batiments[p.bat()]
	check("il pose sa ferme, et son champ derrière", b.type == "fermette" and not b.fini and b.champ > 0 and v.batiments[b.champ].type == "parcelles" and v.batiments[b.champ].chez == b.n and v.batiments[b.champ].pos.distance_to(b.pos) > 6.0)
	attendre(func(): return b.fait > 0.3, 60.0)
	check("il la bâtit lui-même", c.gens.activite(p) == "Bâtit sa maison", c.gens.activite(p))
	c.gens.aller([p], c.monde.site)
	check("même en chantier, un ordre annule : ferme et champ s'en vont, tout est rendu", not v.batiments.has(b.n) and not v.batiments.has(b.champ) and c.gens.stock.bois == bois and c.gens.stock.pierre == pierre)
	# Jusqu'au bout.
	z.installer([p], "agricole", q)
	var nom: String = p.nom
	var t := attendre(func(): return p.habitant > 0, 240.0)
	var h: Dictionary = z.maison(p)
	check("sa maison bâtie, il est habitant", p.habitant > 0 and h.habitant == p.n and h.membres == 1.0 and p.nom == nom and t > 40.0, "%.0f s" % t)
	check("le jeu le dit", dit("installe").size() == 1 and dit("installe")[0].p == p)
	check("il ne se dirige plus", not p.obeit() and not p in c.gens.sans_ouvrage() and p in c.gens.installes())
	c.commandes.choisir([p])
	check("on ne peut plus le choisir : aucun ordre ne l'atteint", c.commandes.choix.is_empty())
	attendre(func(): return v.batiments[h.champ].fini, 120.0)
	check("il finit son champ, puis le cultive", v.batiments[h.champ].fini)
	c.avancer(5.0)
	check("paysan, chez lui", z.metier(p) in ["Paysan", "Paysanne"] and p.ordre.type == "cultiver" and p.bat() == h.champ)
	c.gens.employer([g[1]], v.batiments[h.champ])
	c.avancer(20.0)
	check("personne d'autre ne cultive son champ", g[1].bat() != h.champ and p.bat() == h.champ, str(g[1].ordre))
	check("il n'est plus à loger chez vous", v.a_loger() == g.size() - 1 and c.gens.chez_eux() == 1)
	# Qui ne s'installe pas.
	var soldat = c.gens.accueillir(v.batiments[0], "defenseur")
	check("ni un combattant, ni un habitant", z.installer([soldat, p], "agricole", q) == 0 and soldat.ordre.get("type", "") != "installer")
	# Trop de monde, réserve vide.
	peuple(20)
	var restent: int = z.libres("agricole").size()
	dits = []
	var qui: Array = g.filter(func(x): return x.obeit() and x.arme == "")
	check("plus de monde que de parcelles : les premiers y vont", z.installer(qui, "agricole", q) == mini(restent, qui.size()) and (dit("zone_pleine").size() == 1) == (qui.size() > restent), "%d pour %d" % [restent, qui.size()])
	check("chacun la sienne", z.libres("agricole").is_empty() and qui.filter(func(x): return x.ordre.get("type", "") == "installer").map(func(x): return x.ordre.pos).all(func(x): return qui.filter(func(y): return y.ordre.get("pos", Vector2.INF) == x).size() == 1))
	for r in c.gens.stock:
		c.gens.stock[r] = 0
	var x = qui.filter(func(y): return y.ordre.get("type", "") == "installer")[0]
	attendre(func(): return x.etat == "travail", 60.0)
	check("réserve vide : il attend devant", not x.ordre.has("prix") and c.gens.activite(x).begins_with("Attend ses matériaux : il manque"), c.gens.activite(x))
	c.gens.stock.bois = prix.bois
	c.gens.stock.pierre = prix.pierre
	c.avancer(1.0)
	check("de quoi bâtir arrive : un seul part", qui.filter(func(y): return y.ordre.has("prix")).size() == 1 and c.gens.stock.bois == 0)
	# Effacer la zone sous ceux qui y allaient.
	z.tracer("", q - Vector2.ONE * 60.0, q + Vector2.ONE * 60.0)
	check("la zone effacée, ceux qui y allaient renoncent", qui.all(func(y): return y.ordre.get("type", "") != "installer" or y.ordre.has("b")) and c.gens.stock.bois == prix.bois)
	check("mais la ferme habitée reste", v.batiments.has(h.n) and p.habitant == h.n)
	# Démolir, reprendre une maison vide.
	z.tracer("agricole", q - Vector2.ONE * 60.0, q + Vector2.ONE * 60.0)
	v.retirer(v.batiments[h.champ])
	check("démolir le champ démolit la ferme : il redevient travailleur", not v.batiments.has(h.n) and not v.batiments.has(h.champ) and p.habitant == 0 and p.obeit())
	var m: Dictionary = loger([p], "agricole", q)[0]
	c.gens.mourir(p)
	check("il meurt seul : la maison est vide, et sa parcelle se propose", m.habitant == 0 and m.membres == 0.0 and z.libres("agricole").any(func(y): return y.get("b", 0) == m.n))
	bois = c.gens.stock.bois
	var y = g.filter(func(w): return w.obeit() and w.arme == "")[0]
	z.installer([y], "agricole", m.pos)
	check("un autre va droit à cette maison", y.ordre.get("b", 0) == m.n and c.gens.activite(y) == "Va bâtir sa maison" or y.ordre.get("b", 0) == m.n, str(y.ordre))
	attendre(func(): return y.habitant > 0, 120.0)
	check("il s'y installe, sans rien payer", y.habitant == m.n and c.gens.stock.bois == bois)


# --- Tout seuls --------------------------------------------------------------------------------------------------------

func _seuls() -> void:
	var q := zone("agricole", 8)
	riche(5000)
	peuple(13)
	c.gens.arreter(g)
	c.avancer(50.0)
	check("avant une demi-journée, personne ne part", g.all(func(p): return p.ordre.get("type", "") != "installer"))
	c.avancer(12.0)
	var l: Array = g.filter(func(p): return p.ordre.get("type", "") == "installer")
	check("puis ils s'installent d'eux-mêmes", l.size() >= 1 and dit("part_seul").size() == l.size(), str(l.size()))
	c.avancer(60.0)
	check("mais il en reste toujours 8", g.filter(func(p): return p.habitant == 0 and p.ordre.get("type", "") != "installer").size() == 8 and dit("part_seul").size() == 5, str(dit("part_seul").size()))
	c.avancer(200.0)
	check("les cinq sont chez eux", g.filter(func(p): return p.habitant > 0).size() == 5)
	# Rien si l'on ne peut pas bâtir pour lui.
	for r in c.gens.stock:
		c.gens.stock[r] = 0
	peuple(16)
	dits = []
	c.avancer(80.0)
	check("sans matériaux, personne ne part seul", dit("part_seul").is_empty())
	riche(5000)
	var occupe = g.filter(func(p): return p.obeit())[0]
	c.gens.recolter([occupe], proche("arbre"))
	c.avancer(80.0)
	riche(5000)
	c.avancer(80.0)
	check("quelqu'un au travail ne part jamais", occupe.habitant == 0 and occupe.ordre.type == "recolter")
	# Sans parcelle.
	z.tracer("", q - Vector2.ONE * 70.0, q + Vector2.ONE * 70.0)
	peuple(24)
	dits = []
	c.avancer(80.0)
	check("sans zone, chacun attend vos ordres", dit("part_seul").is_empty())


# --- Vivre : paysans, marché, familles ------------------------------------------------------------------------------------

func _vivre() -> void:
	apprendre(["2A1", "2D3"])
	peuple(13)   # huit dirigés, cinq installés : personne ne part seul
	var q := zone("agricole", 6)
	var qui: Array = g.slice(0, 5)
	var chez: Array = loger(qui, "agricole", q)
	check("cinq fermes habitées", chez.all(func(b): return not b.is_empty() and b.fini) and z.bilan("agricole").maisons == 5)
	# Avant le marché.
	dits = []
	c.gens.stock.nourriture = 100
	c.avancer(JOUR)
	var apport: int = dit("depot").reduce(func(n, d): return n + d.garde, 0)
	check("sans marché, leurs récoltes vont toutes à la réserve", apport > 20 and c.gens.stock.nourriture == 100 + apport and z.vivres == 0.0, "%d" % apport)
	check("et aucune famille ne les rejoint", chez.all(func(b): return b.membres == 1.0))
	check("sans monnaie, pas de salaire", qui.all(func(p): return p.salaire == 0.0 and p.gagne == 0.0))
	# Le marché.
	apprendre(["3A4"])
	var ma := poser("marche", q, 0.0)
	c.avancer(1.0)
	dits = []
	c.gens.stock.nourriture = 100
	var porte := 0.0
	for _i in int(JOUR * 4.0):
		var avant := {}
		for p in qui:
			avant[p.n] = p.charge if p.porte == "grain" else 0
		c.avancer(0.5)
		for p in qui:
			if avant[p.n] > 0 and p.charge == 0:
				porte += avant[p.n]
	var garde: int = dit("depot").reduce(func(n, d): return n + d.garde, 0)
	check("au marché, 20 %% vous reviennent", porte > 60.0 and pres(garde, porte * 0.2, 1.5) and c.gens.stock.nourriture == 100 + garde, "%d sur %d" % [garde, porte])
	check("le reste nourrit la ville", z.vivres > 0.0 and z.vivres < porte * 0.8)
	check("les paysans sont payés", qui.any(func(p): return p.salaire > 0.0))
	check("les familles grandissent", chez.all(func(b): return b.membres > 1.4) and z.familles() > 0, str(chez.map(func(b): return snappedf(b.membres, 0.1))))
	check("elles comptent parmi les habitants, pas parmi les logements", v.habitants() == c.gens.nombre() + z.familles() and v.a_loger() == c.gens.nombre() - 5)
	for x in chez:
		x.membres = 5.0
	c.avancer(JOUR)
	z.vivres = 0.0
	c.avancer(JOUR * 2.0)
	check("une ferme nourrit sa famille et 4 autres habitants, comme le dit l'aide", pres(z.vivres / (2.0 * 5.0 * Age3.REPAS), 4.0, 1.0), "%.1f" % (z.vivres / (2.0 * 5.0 * Age3.REPAS)))
	# L'humeur.
	var b: Dictionary = chez[0]
	var mieux := chez.filter(func(x): return x.pos.distance_to(ma.pos) <= Age3.MARCHE_PRES)
	check("près du marché, on est content", not mieux.is_empty() and mieux.all(func(x): return z.humeur(x)[0] == 2 and "le marché est tout près" in z.humeur(x)[1]))
	z.part = 30
	check("30 % : plus personne ne l'est", chez.all(func(x): return z.humeur(x)[0] <= 1) and "votre part est lourde" in z.humeur(b)[1], str(z.humeur(b)))
	z.part = 10
	check("10 % : tout le monde l'est", chez.all(func(x): return z.humeur(x)[0] == 2))
	var arrive := {}
	for part in [10, 30]:
		z.part = part
		for x in chez:
			x.membres = 1.0
			x.jeune = 0.0
			x.nourri = 1.0
		c.avancer(JOUR * 0.5)
		arrive[part] = chez.reduce(func(n, x): return n + x.membres - 1.0, 0.0)
	check("plus la part est légère, plus on arrive", arrive[10] > arrive[30] * 1.3 and arrive[30] > 0.0, str(arrive))
	for i in 3:   # la part choisie est la part prise
		z.part = Age3.PARTS[i]
		z._du = 0.0
		var f := {"membres": 0.0, "jeune": 0.0, "nourri": 1.0}
		var n := 0
		for _k in 10:
			n += z._partager(10.0, f, null)
		check("%d %% de 100 : %d" % [Age3.PARTS[i], Age3.PARTS[i]], n == Age3.PARTS[i], str(n))
	z.part = 20
	# La table et la faim.
	z.vivres = 100.0
	var f2 := {"membres": 4.0, "jeune": JOUR, "nourri": 0.0}
	z._manger(f2)
	check("une famille de 4 mange 20 par jour", pres(z.vivres, 80.0) and f2.jeune == 0.0 and f2.nourri == 1.0)
	z.vivres = 5.0
	f2.jeune = JOUR
	z._manger(f2)
	check("un marché presque vide la nourrit au quart", pres(f2.nourri, 0.25) and pres(z.vivres, 0.0))
	z.vivres = 100.0
	f2.jeune = JOUR
	check("sa récolte ne suffit pas : le reste vient du marché", pres(z._manger(f2, 12.0), 12.0) and pres(z.vivres, 92.0) and f2.nourri == 1.0)
	b.membres = 4.0
	b.jeune = JOUR
	b.nourri = 0.0
	z._tenir(b, 1.0, 0.0)
	check("un paysan dont la récolte tarde mange aussi", b.nourri == 1.0 and b.jeune == 0.0 and pres(z.vivres, 71.8, 0.1), "%.1f" % z.vivres)
	b.nourri = 0.2
	var n0: float = b.membres
	z._tenir(b, 1.0, 1.0)
	check("une famille qui a faim est mécontente et n'accueille plus", b.membres == n0 and z.humeur(b)[0] == 0 and "la famille a faim" in z.humeur(b)[1], str(z.humeur(b)))
	b.nourri = 1.0
	z.vivres = 0.0
	z._partager(1.0e6, {"membres": 0.0, "jeune": 0.0, "nourri": 1.0}, null)
	check("un marché ne garde que %d" % Age3.VIVRES, z.vivres == Age3.VIVRES)
	# L'eau, la limite.
	for x in chez:
		x.membres = 5.0
	z._tenir(b, 1.0, 5.0)
	check("une ferme loge 5 personnes", b.membres == 5.0 and z.famille_max(b) == 5)
	apprendre(["3D2"])
	poser("aqueduc", c.monde.site, 24.0)
	check("avec l'aqueduc, 7", z.famille_max(b) == 7)
	# La mort et la suite.
	var p = qui[0]
	var age_ := g.size()
	c.gens.mourir(p)
	check("il meurt : la famille garde la maison", chez[0].habitant == 0 and chez[0].membres == 4.0 and g.size() == age_ - 1)
	dits = []
	var deuil := attendre(func(): return chez[0].habitant > 0, JOUR + 5.0)
	var suite = c.gens.personne(chez[0].habitant)
	check("un jour plus tard, l'un des siens prend sa suite", deuil > JOUR - 5.0 and suite != null and suite.habitant == chez[0].n and dit("heritier").size() == 1 and int(chez[0].membres) == 4)
	c.avancer(10.0)
	check("et retourne au champ", suite.ordre.get("type", "") == "cultiver" and suite.bat() == chez[0].champ, str(suite.ordre))


# --- Le quartier : une maison ici, un métier là-bas --------------------------------------------------------------------------

func _quartier() -> void:
	apprendre(["2A1", "2C1", "2C2", "2D3", "3A2", "3A4"])
	var s: Vector2 = c.monde.site
	poser("poterie", s, 20.0)
	poser("marche", s, 24.0)
	poser("temple", s, 24.0)
	var q := zone("residentielle", 8, 44)
	peuple(15)
	var qui: Array = g.slice(0, 7)
	var chez: Array = loger(qui, "residentielle", q)
	check("sept maisons, sans champ", chez.all(func(b): return b.type == "logis" and b.champ == 0) and z.bilan("residentielle").maisons == 7)
	c.avancer(60.0)
	var metiers := qui.map(func(p): return z.metier(p))
	var types := qui.map(func(p): return z._poste(p).get("type", ""))
	check("chacun trouve un poste", qui.all(func(p): return p.poste > 0), str(metiers))
	check("d'abord là où l'on fabrique, puis au marché et au temple", types.count("poterie") == z.places(v.finis("poterie")[0]) and types.has("marche") and types.all(func(t): return types.count(t) <= z.places(v.finis(t)[0])), str(types))
	check("le métier suit le poste", range(7).all(func(i): return types[i] != "poterie" or metiers[i] in ["Potier", "Potière"]))
	c.gens.stock.poterie = 0
	c.gens.stock.bois = 1000
	c.avancer(JOUR * 2.0)
	check("les potiers fabriquent pour la réserve", c.gens.stock.poterie >= 4 and c.gens.stock.bois < 1000, str(c.gens.stock.poterie))
	check("une journée de travail se paie", qui.all(func(p): return p.salaire > 4.0 and p.salaire <= Age3.SALAIRE), str(qui.map(func(p): return snappedf(p.salaire, 0.1))))
	# Au marché tous les jours.
	z.vivres = 1000.0
	var vus := {}
	for _i in int(JOUR * 3.0):
		c.avancer(0.5)
		for p in qui:
			vus[p.ordre.get("type", "")] = true
			if p.dedans():
				vus["dedans"] = true
	check("on va au marché, puis on rentre chez soi", vus.has("courses") and vus.has("chez") and vus.has("dedans"), str(vus.keys()))
	check("ils y mangent", z.vivres < 1000.0 and chez.all(func(b): return b.nourri > 0.9), "%.0f" % z.vivres)
	z.vivres = 0.0
	c.avancer(JOUR * 3.0)
	check("un marché vide : ils ont faim, et plus personne n'arrive", chez.all(func(b): return b.nourri < 0.5) and z.bilan("residentielle").affames == 7 and z.bilan("residentielle").humeurs[2] == 0, str(z.bilan("residentielle")))
	# Un atelier démoli.
	var potier = qui.filter(func(p): return z._poste(p).get("type", "") == "poterie")[0]
	v.retirer(v.finis("poterie")[0])
	z.vivres = 1000.0
	c.avancer(40.0)
	check("son atelier démoli, il cherche ailleurs", z._poste(potier).get("type", "") != "poterie" and potier.habitant > 0, z.metier(potier))
	for b in v.batiments.values():
		if b.type in ["temple", "metallurgie", "menuiserie", "stockage"]:
			v.retirer(b)
	c.avancer(40.0)
	var sans := qui.filter(func(p): return p.poste == 0)
	check("plus assez de postes : sans métier, moins content", not sans.is_empty() and z.metier(sans[0]) == "Sans métier" and "pas de métier" in z.humeur(z.maison(sans[0]))[1], str(qui.map(func(p): return z.metier(p))))
	# La maison coupée de la route.
	var b0: Dictionary = chez[0]
	v.routes.effacer(v.routes.mailles.keys().filter(func(m): return c.monde.centre(m).distance_to(b0.pos) < 9.0))
	check("sans route, une maison ne reçoit plus personne", not v.en_service(b0))
	var n0: float = b0.membres
	b0.nourri = 1.0
	z._tenir(b0, 1.0, 1.0)
	check("sa famille ne grandit plus", b0.membres == n0)
	check("une maison loge 10 personnes", z.famille_max(b0) == 10)
	peuple(60)
	for b in chez:
		b.membres = 10.0
	c.avancer(1.0)
	c.combat.raids = 99
	c.combat.pillards.clear()
	c.combat.attaquer()
	var raid: int = c.combat.pillards.filter(func(x): return not x.garde).size()
	check("un raid ne compte que ceux que vous logez", v.habitants() > v.a_loger() + 60 and raid > 0 and raid == mini(Combat.NOMBRE_MAX, maxi(Combat.NOMBRE, v.a_loger() / Combat.PAR_PILLARD)) and raid < mini(Combat.NOMBRE_MAX, v.habitants() / Combat.PAR_PILLARD), "%d pour %d logés, %d habitants" % [raid, v.a_loger(), v.habitants()])


# --- Les monuments et le coup de main ---------------------------------------------------------------------------------------------

func _pouvoirs() -> void:
	apprendre(["2A1", "3A4"])
	peuple(20)
	check("zone fermée, pas de pouvoir", z.refuse("moisson") == "La zone agricole n'est pas ouverte" and not z.lancer("moisson"), z.refuse("moisson"))
	poser("grenier", c.monde.site, 20.0)
	var q := zone("agricole", 6)
	check("personne d'installé, pas de coup de main", z.refuse_aide() == "Personne n'est encore installé" and z.aider().is_empty())
	var qui: Array = g.slice(0, 6)
	var chez: Array = loger(qui, "agricole", q)
	var champs: Array = chez.map(func(b): return v.batiments[b.champ])
	for x in v.finis("parcelles"):
		x.phase = "preparer"
	check("aucun champ semé : la moisson attend", z.refuse("moisson") == "Aucun champ n'a de grain en ce moment", z.refuse("moisson"))
	champs[0].phase = "pousse"
	champs[1].phase = "mure"
	champs[1].grain = 10.0
	c.gens.stock.nourriture = 0
	var attendu: int = int(roundf(v.recolte(champs[0]))) + 10
	check("elle part", z.lancer("moisson"))
	check("les champs semés sont récoltés tout de suite, mûrs ou non", c.gens.stock.nourriture == attendu and dit("pouvoir")[0].champs == 2 and champs[0].phase == "preparer" and champs[1].phase == "preparer" and champs[1].grain == 0.0, "%d pour %d" % [c.gens.stock.nourriture, attendu])
	champs[2].phase = "mure"
	champs[2].grain = 10.0
	check("elle ne repart pas avant 15 jours", z.refuse("moisson") == "Encore 15 jours d'attente" and not z.lancer("moisson"), z.refuse("moisson"))
	z.avancer(JOUR * 15.0)
	champs[2].phase = "mure"
	champs[2].grain = 10.0
	check("quinze jours plus tard, si", z.refuse("moisson") == "", z.refuse("moisson"))
	poser("marche", c.monde.site, 24.0)
	c.avancer(1.0)
	champs[2].phase = "mure"
	champs[2].grain = 100.0
	for x in v.finis("parcelles"):
		if x != champs[2]:
			x.phase = "preparer"
	c.gens.stock.nourriture = 0
	chez[2].jeune = 0.0
	z._du = 0.0
	z.vivres = 0.0
	z.lancer("moisson")
	check("avec un marché, votre part seulement", c.gens.stock.nourriture == 20 and pres(z.vivres, 80.0), "%d %.0f" % [c.gens.stock.nourriture, z.vivres])
	# L'Appel aux familles.
	check("l'appel attend la zone résidentielle", z.refuse("appel") == "La zone résidentielle n'est pas ouverte")
	z.ouvertes["residentielle"] = true
	var arrive := []
	for i in 2:
		if i == 1:
			check("l'appel part", z.lancer("appel") and z.refuse("appel") == "En cours : encore 5 jours", z.refuse("appel"))
		for b in chez:
			b.membres = 1.0
			b.nourri = 1.0
			b.jeune = 0.0
		z.avancer(10.0)
		arrive.append(chez.reduce(func(n, b): return n + b.membres - 1.0, 0.0))
	check("arrivées × 2", pres(arrive[1], arrive[0] * 2.0, 0.001) and arrive[0] > 0.0, str(arrive))
	z.avancer(JOUR * 5.0)
	check("il dure 5 jours", z.appel == 0.0 and z.refuse("appel") == "Encore 10 jours d'attente", z.refuse("appel"))
	# Le coup de main.
	dits = []
	var l: Array = z.aider()
	check("coup de main : ils se dirigent de nouveau", l.size() == 6 and l.all(func(p): return p.obeit() and p.habitant > 0) and dit("aide").size() == 1)
	check("un seul à la fois", z.refuse_aide() == "6 habitants aident déjà : encore 2 jours" and z.aider().is_empty(), z.refuse_aide())
	c.gens.aller(l, c.monde.site + Vector2(0, 30))
	c.avancer(20.0)
	check("ils obéissent", l.all(func(p): return p.pos.distance_to(c.monde.site + Vector2(0, 30)) < 12.0), str(l.map(func(p): return snappedf(p.pos.distance_to(c.monde.site + Vector2(0, 30)), 0.1))))
	var ch: Dictionary = v.fonder("reserve", endroit("reserve", c.monde.site, 16.0))
	c.gens.employer(l, ch)
	c.avancer(20.0)
	check("ils bâtissent pour vous", ch.fait > 0.0)
	check("ils ne s'installent pas une seconde fois", z.installer(l, "agricole", q) == 0)
	c.avancer(JOUR * 2.0 - 41.0)
	check("ils aident encore le deuxième jour", l.all(func(p): return p.obeit()))
	c.avancer(4.0)
	check("puis rentrent chez eux", l.all(func(p): return not p.obeit() and p.habitant > 0) and dit("aide_finie") == [{"nb": 6}], str(dit("aide_finie")))
	c.avancer(60.0)
	check("et reprennent leur travail", l.filter(func(p): return p.ordre.get("type", "") == "cultiver").size() >= 4, str(l.map(func(p): return p.ordre.get("type", ""))))
	peuple(30)
	loger(g.filter(func(p): return p.habitant == 0).slice(0, 6), "residentielle", zone("residentielle", 6))
	check("dix au plus, les plus proches du centre", c.gens.installes().size() > 10 and z.aider().size() == 10, str(c.gens.installes().size()))


# --- L'écran -------------------------------------------------------------------------------------------------------------------------

func _ecran() -> void:
	apprendre(["2A1", "3A4"])
	peuple(12)
	var ord = c.hud.ordres
	var mots := func() -> Array: return ord.cases.map(func(x): return x.bouton.text.get_slice("\n \n", 0).strip_edges().replace("\n", " "))
	check("neuf outils au cadran, les zones en dernier", c.hud.cadran.outils.size() == 9 and outil(Ordres.ZONER).text == "Zones", str(c.hud.cadran.outils.size()))
	await touche(KEY_V)
	await images(6)
	check("V ouvre l'outil Zones", c.commandes.pose == "zone_agricole" and mots.call() == ["Zone agricole", "Zone résidentielle", "Effacer une zone", "Coup de main"], str(mots.call()))
	var milieu := root.get_visible_rect().size * Vector2(0.5, 0.4)
	await bouger(milieu)
	await images(3)
	check("fermée, elle dit ce qu'il lui manque", c.commandes.intention() == "Zone agricole. Demande : Grenier en service", c.commandes.intention())
	await rectangle(milieu, milieu + Vector2(200, 120))
	check("et ne se trace pas", z.mailles.is_empty())
	await touche(KEY_ESCAPE)
	await images(3)
	check("Échap repose l'outil", c.commandes.pose == "")
	poser("grenier", c.monde.site, 20.0)
	c.avancer(1.0)
	await images(3)
	check("l'annonce de l'ouverture", "Zone agricole : ouverte" in message(), message())
	# Tracer à la souris.
	var q := rue("agricole", 6)
	riche(3000)
	await voir(q, 70.0)
	await appuyer(outil(Ordres.ZONER))
	await images(6)
	check("un clic sur l'outil", c.commandes.pose == "zone_agricole")
	var a := ecran(q - Vector2.ONE * 18.0)
	var b := ecran(q + Vector2.ONE * 18.0)
	await bouger(a)
	bouton(a, MOUSE_BUTTON_LEFT, true)
	for k in 4:
		await bouger(a.lerp(b, (k + 1) / 4.0), MOUSE_BUTTON_MASK_LEFT)
	await images(3)
	var dit_ici: String = c.commandes.intention()
	check("en glissant : combien de parcelles", dit_ici.contains("de plus"), dit_ici)
	check("ce que l'on trace se voit au sol", c.dessin.zones._trace != null and c.dessin.zones._trace.visible and c.dessin.zones._trace.multimesh.visible_instance_count == c.commandes._zone.size() and c.commandes._zone.size() > 100)
	bouton(b, MOUSE_BUTTON_LEFT, false)
	await images(4)
	check("relâcher la pose", z.mailles.size() > 100 and ENTRE.all(func(t): return t == "agricole" or not z.mailles.values().has(t)))
	var n: int = z.libres("agricole").size()
	check("l'aperçu disait vrai", n > 0 and dit_ici.begins_with(str(n)), "%s ; %d" % [dit_ici, n])
	check("la zone est dessinée, ses parcelles aussi", not c.dessin.zones._carres.is_empty() and c.dessin.zones._cadres.agricole.visible and c.dessin.zones._cadres.agricole.multimesh.visible_instance_count == n)
	check("et paraît sur la petite carte", c.hud.fond_zones != null and c.hud.fond_zones.get_image().get_used_rect().size.x > 5)
	await clic(ecran(q), MOUSE_BUTTON_RIGHT)
	await images(3)
	check("un clic droit repose l'outil", c.commandes.pose == "")
	z.tracer("agricole", q - Vector2.ONE * 60.0, q + Vector2.ONE * 60.0)
	n = z.libres("agricole").size()
	# Clic droit : s'installer.
	var lot: Dictionary = z.libres("agricole")[0]
	var p = g[0]
	var ici: Vector2 = Zones.milieu("agricole", lot)
	await voir(ici, 45.0)
	c.commandes.choisir([p])
	await bouger(ecran(ici))
	await images(3)
	check("le pointeur propose de s'installer", c.commandes.intention().begins_with("S'installer : %d parcelles libres, pour 80 bois et 20 pierre" % n) or c.commandes.intention().begins_with("S'installer : %d parcelles libres, pour" % n), c.commandes.intention())
	check("la zone s'éclaire", c.commandes._zone_ici == "agricole")
	await clic(ecran(ici), MOUSE_BUTTON_RIGHT, false, true)
	check("Ctrl : il y va, sans s'installer", p.ordre.get("type", "") != "installer")
	await clic(ecran(ici), MOUSE_BUTTON_RIGHT)
	check("un clic droit : il s'installe", p.ordre.get("type", "") == "installer", str(p.ordre))
	var arme = c.gens.accueillir(v.batiments[0], "defenseur")
	c.commandes.choisir([arme])
	await images(3)
	await clic(ecran(ici), MOUSE_BUTTON_RIGHT)
	check("un combattant y va seulement", arme.ordre.get("type", "") != "installer" and arme.but.distance_to(ici) < 8.0 if "but" in arme else arme.ordre.get("type", "") != "installer")
	# Installé : on suit sa vie.
	loger([g[1]], "agricole", q)
	var h = g[1]
	var chez: Dictionary = z.maison(h)
	attendre(func(): return not h.dedans() and h.etat == "travail", 60.0)
	c.commandes.choisir([])
	await voir(h.pos, 22.0)
	await images(3)
	await clic(corps(h))
	await images(4)
	check("un clic sur lui : sa fiche, sans le choisir", c.commandes.choix.is_empty() and c.commandes.objet == {"genre": "habitant", "n": h.n} and c.hud._titre.text == h.nom, str(c.commandes.objet))
	var fiche := textes(c.hud._milieu)
	check("son métier, sa maison, ce qu'il fait", z.metier(h) in fiche and "Habite : ferme" in fiche and c.gens.activite(h) in fiche and "sans famille" in fiche, fiche)
	await rectangle(Vector2(300, 100), Vector2(1600, 800))
	check("le rectangle ne prend que ceux qui se dirigent", not h in c.commandes.choix)
	c.commandes.choisir([h, g[2]])
	check("ni un choix par le jeu", c.commandes.choix == [g[2]])
	c.commandes.choisir([])
	await images(3)
	check("il porte ses habits de paysan", c.dessin.habit(h) == "paysan" and c.dessin._figures[h.n].habit == "paysan" and c.dessin.habit(g[2]) == "")
	c.gens._commencer(h, Zones._ordre_chez(chez))
	h.pos = z.porte(chez)
	attendre(func(): return h.dedans(), 10.0, 0.25)
	c.dessin.montrer(0.05)
	check("chez lui, on ne le voit plus, et on ne peut pas cliquer dessus", h.dedans() and not c.dessin._figures[h.n].visible and c.commandes.sous(ecran(h.pos, 0.9)).get("personne") != h)
	# Sa ferme.
	c.commandes.objet = {"genre": "batiment", "n": chez.n}
	await images(3)
	fiche = textes(c.hud._milieu)
	check("la fiche de la ferme dit qui y vit", h.nom in fiche and "personnes sur 5" in fiche, fiche)
	c.commandes.objet = {"genre": "batiment", "n": chez.champ}
	await images(3)
	check("celle du champ, à qui il est", "champ de " + h.nom in textes(c.hud._milieu))
	# La zone.
	c.commandes.objet = {}
	var libre: Vector2 = Zones.milieu("agricole", z.libres("agricole")[-1])
	await voir(libre, 45.0)
	await clic(ecran(libre))
	await images(3)
	check("un clic sur son sol : la fiche de la zone", c.commandes.objet.get("genre", "") == "zone" and c.hud._titre.text == "Zone agricole" and "1 ferme habitée" in textes(c.hud._milieu) and "parcelles libres" in textes(c.hud._milieu), textes(c.hud._milieu))
	check("elle s'éclaire, sans anneau", not c.dessin._cible.visible and c.dessin.zones._cadres.agricole.visible)
	await clic(ecran(libre) + Vector2(4, 0))
	# Le marché : la part.
	var ma := poser("marche", c.monde.site, 24.0)
	c.avancer(1.0)
	c.commandes.objet = {"genre": "batiment", "n": ma.n}
	await images(6)
	var parts: Array = c.hud._contenu.find_children("*", "Button", true, false).filter(func(x): return x.text.ends_with("%"))
	check("trois parts au marché, 20 % enfoncé", parts.map(func(x): return x.text) == ["10 %", "20 %", "30 %"] and parts.map(func(x): return x.button_pressed) == [false, true, false], str(parts.map(func(x): return x.text)))
	await appuyer(parts[2])
	await images(4)
	parts = c.hud._contenu.find_children("*", "Button", true, false).filter(func(x): return x.text.ends_with("%"))
	check("un clic : 30 %", z.part == 30 and parts[2].button_pressed and not parts[1].button_pressed)
	# Les pouvoirs.
	c.commandes.objet = {"genre": "batiment", "n": v.finis("grenier")[0].n}
	await images(6)
	check("le grenier propose la Grande moisson", mots.call().any(func(x): return x.begins_with("Grande moisson")), str(mots.call()))
	v.batiments[chez.champ].phase = "pousse"
	await appuyer(ord.cases.filter(func(x): return x.bouton.text.begins_with("Grande"))[0].bouton)
	await images(3)
	check("un clic la lance", z.attente.moisson > 0.0 and "Grande moisson" in message(), message())
	c.commandes.tente()
	await images(6)
	check("le centre administratif propose l'Appel aux familles", ord.cases.any(func(x): return x.bouton.text.contains("Appel")), str(mots.call()))
	# Le coup de main.
	await touche(KEY_V)
	await images(6)
	await appuyer(ord.cases[3].bouton)
	await images(3)
	check("coup de main : les voilà choisis, l'outil est reposé", c.commandes.choix == [h] and c.commandes.pose == "" and h.obeit(), str(c.commandes.choix.size()))
	# En haut, l'aide, Gestion.
	c.hud._acc = 0.0
	await images(12)
	check("en haut : ceux que vous logez, et tous les habitants", c.hud._population.text == "%d / %d" % [v.a_loger(), v.logements()] and c.hud._entrees[-1][4].text == "sur %d hab." % v.habitants(), "%s %s" % [c.hud._population.text, c.hud._entrees[-1][4].text])
	c.hud.aide.ouvrir()
	await images(3)
	check("l'aide a sa partie sur les zones", "Tracer une zone" in textes(c.hud.aide) and "Coup de main" in textes(c.hud.aide))
	await touche(KEY_ESCAPE)
	c.gestion.ouvrir("zones")
	await images(20)
	var volet := textes(c.gestion)
	check("Gestion a ses zones", "Habitants installés" in volet and "Zone agricole : " in volet and c.gestion.plan.calque == "zones", volet.left(300))
	c.gestion.fermer()
	await images(3)
	# Sans nourriture.
	h.prete = 0.0
	chez.nourri = 0.2
	await images(3)
	check("affamée, la fiche le dit", "a faim" in c.hud._etat_logis(chez) and "1 famille a faim" in c.hud._etat_zone("agricole"), c.hud._etat_logis(chez))
	# Les deux modèles.
	c.commandes.objet = {}
	var vus := {}
	var fermes := loger(g.filter(func(y): return y.obeit() and y.habitant == 0 and y.arme == "").slice(0, 5), "agricole", q)
	await images(4)
	for x in fermes:
		vus[c.dessin._batis[x.n].noeud.get_child(0).mesh] = true
	check("les fermes n'ont pas toutes la même forme", vus.size() == 2, str(vus.size()))


# --- Sauver et reprendre ----------------------------------------------------------------------------------------------------------------

func _etat_zones() -> Dictionary:
	return {
		"zones": z.mailles.keys().map(func(m): return [m, z.mailles[m]]), "ouvertes": z.ouvertes.keys(), "part": z.part, "vivres": z.vivres, "attente": z.attente, "appel": z.appel,
		"maisons": v.batiments.values().filter(func(b): return Age3.LOGIS.has(b.type)).map(func(b): return [b.n, b.pos, b.habitant, b.champ, snappedf(b.membres, 0.01), snappedf(b.nourri, 0.01), snappedf(b.jeune, 0.1)]),
		"gens": g.map(func(p): return [p.n, p.nom, p.habitant, p.poste, snappedf(p.prete, 0.1), snappedf(p.salaire, 0.1), p.ordre.get("type", ""), p.bat()]),
		"libres": ENTRE.map(func(t): return z.libres(t).size()), "habitants": v.habitants(),
		"humeurs": v.batiments.values().filter(func(b): return Age3.LOGIS.has(b.type)).map(func(b): return [b.n, z.dire_humeur(b)]),
	}


func _reprise() -> void:
	apprendre(["2A1", "2C1", "3A2", "3A4"])
	poser("grenier", c.monde.site, 20.0)
	poser("marche", c.monde.site, 24.0)
	poser("poterie", c.monde.site, 20.0)
	peuple(16)
	var q := zone("agricole", 8)
	z.ouvertes["residentielle"] = true
	z.tracer("residentielle", q, q + axe * 60.0 + Vector2.ONE * 40.0)
	loger(g.slice(0, 3), "agricole", q)
	if not z.libres("residentielle").is_empty():
		loger(g.slice(3, 5), "residentielle", q)
	z.part = 10
	z.lancer("appel")
	c.avancer(JOUR * 1.5)
	z.installer(g.slice(5, 7), "agricole", q)   # en chemin
	z.aider()
	c.avancer(3.0)
	c.enregistrer()
	var avant := _etat_zones()
	await ouvrir({"action": "reprendre"})
	_reprendre()
	var apres := _etat_zones()
	for quoi in avant:
		var a: Variant = avant[quoi]
		var b: Variant = apres[quoi]
		if quoi in ["zones", "ouvertes"]:
			a.sort()
			b.sort()
		check("repris : " + quoi, a == b or (quoi == "vivres" and pres(a, b, 0.5)) or (quoi == "attente" and pres(a.appel, b.appel, 1.0)) or (quoi == "appel" and pres(a, b, 1.0)), "%s\n%s" % [str(a).left(400), str(b).left(400)])
	await images(4)
	var dz = c.dessin.zones
	var marche_ := 0.0                 # le liseré ne fait pas de marche : au plus la pente du sol affiché
	for m in z.mailles:
		var o: Vector2 = c.monde.centre(m)
		for d in dz.COTES:
			marche_ = maxf(marche_, absf(dz._sol(o + Vector2(d)) - dz._sol(o + Vector2(d) * 0.76)))
	check("le bord des zones suit le sol affiché", marche_ < 0.8, "%.2f m" % marche_)
	check("les zones sont redessinées", not c.dessin.zones._carres.is_empty() and c.hud.fond_zones != null)
	c.avancer(JOUR * 3.0)
	check("ceux qui étaient en chemin sont chez eux", g.filter(func(p): return p.habitant > 0).size() >= 7, str(g.filter(func(p): return p.habitant > 0).size()))
	check("le coup de main s'est fini", g.all(func(p): return p.prete == 0.0))
	# Une cité d'avant les zones.
	z.tracer("", c.monde.site - Vector2.ONE * 300.0, c.monde.site + Vector2.ONE * 300.0)
	for b in v.batiments.values().filter(func(x): return Age3.LOGIS.has(x.type)):
		v.retirer(b)
	c.enregistrer()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Fichier.chemin))
	check("la sauvegarde est de la version du jeu", int(d.version) == Fichier.VERSION)
	d["version"] = 9
	for bloc in d.values():
		if bloc is Dictionary:
			bloc.erase("zones")
	for x in d.gens.gens if d.get("gens") is Dictionary and d.gens.has("gens") else []:
		for cle in ["habitant", "poste", "prete", "oisif", "gagne", "salaire", "compte"]:
			(x as Dictionary).erase(cle)
	var f := FileAccess.open(Fichier.chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	await ouvrir({"action": "reprendre"})
	_reprendre()
	check("une cité d'avant les zones s'ouvre : rien de tracé, 20 %", z.mailles.is_empty() and z.part == 20 and g.size() >= 16 and g.all(func(p): return p.habitant == 0 and p.obeit()))
	c.avancer(2.0)
	check("et son grenier ouvre la zone agricole", z.attend("agricole") == "")


func _reprendre() -> void:
	c._fx.reduce = true
	c.combat.dans = 1e9
	_noter()
	z = v.zones
	_ecouter()
