extends "res://outils/tests/test_village.gd"
## Les combats de l'Âge II : combattants, raids, palissade fermée, ordres, écran, sauvegarde. Avec de vrais
## clics et de vraies touches, puis en faisant passer le temps du jeu. En sept parties, à lancer en même
## temps : godot --headless --path . -s res://outils/tests/test_combat.gd --
## former|raid|regles|palissade|ordres|ecran|reprise
## Sans nom : toutes, l'une après l'autre. Écrit dans user://essai_combat_*.json.

const Combat := preload("res://bench/ages/combat.gd")
const R := 22.0            # demi-côté du village fermé

var k: Combat
var dits: Array = []       # [événement, données], tels que l'écran les reçoit


func _tout() -> void:
	var a := OS.get_cmdline_user_args()
	var parties: Array = Array(a) if not a.is_empty() else ["former", "raid", "regles", "palissade", "ordres", "ecran", "reprise"]
	Fichier.chemin = "user://essai_combat_%s.json" % parties[0]
	Preferences.chemin = "user://essai_combat.cfg"
	for p in parties:
		print("--- ", p)
		await _nouveau()
		await _passe()
		_ecouter()
		await call("_" + p)
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


## Note ce que les combats disent, sans le cacher à l'écran.
func _ecouter() -> void:
	k = c.combat
	dits = []
	var avant := k.sur
	k.sur = func(quoi, d):
		dits.append([quoi, d])
		avant.call(quoi, d)
	c.gens.sur = k.sur


func dit(quoi: String) -> Array:
	return dits.filter(func(e): return e[0] == quoi).map(func(e): return e[1])


## Des combattants tout prêts, à cet endroit du village.
func armer(armes: Array, ou := Vector2(0, 14)) -> Array:
	var l := []
	for i in armes.size():
		var p = c.gens.accueillir(v.batiments[0], armes[i])
		p.pos = c.monde.point_libre(c.monde.site + ou + Vector2((i % 5) * 1.6 - 3.2, i / 5 * 1.6))
		c.gens.arreter([p])
		l.append(p)
	return l


## Un pillard seul, là où l'essai le veut.
func venir(q: Vector2, nb := 1) -> Combat.Pillard:
	k._arriver(c.monde.point_libre(q), nb)
	return k.pillards[-1]


## Les combattants s'en vont loin de ce que l'essai regarde.
func ecarter() -> void:
	for p in c.gens.combattants():
		c.gens.arreter([p])
		p.pos = c.monde.point_libre(c.monde.site + Vector2(85, 85))


## Laisse finir le raid en cours ; rend son bilan.
func finir(limite := 400.0) -> Dictionary:
	attendre(func(): return not k.en_cours(), limite, 0.1)
	return dit("raid_fini")[-1] if not dit("raid_fini").is_empty() else {}


# --- Former un combattant ----------------------------------------------------------------------------

func _former() -> void:
	var t0: Dictionary = v.batiments[0]
	poser("maison", c.monde.site, 16.0)
	poser("maison", c.monde.site, 20.0)
	check("sans la Défense villageoise : ni défenseur, ni frondeur", "Défense villageoise" in v.empeche(t0, "defenseur") and "Défense villageoise" in v.empeche(t0, "frondeur") and v.empeche(t0, "archer") != "", v.empeche(t0, "defenseur"))
	c.commandes.tente()
	await images(3)
	check("ils se préparent à la maison communautaire, et y attendent leur évolution", ["defenseur", "frondeur", "archer"].all(func(x): return case_de(x) != null) and case_de("defenseur").modulate.a < 0.6)
	apprendre(["2E1", "F2"])
	riche(200)
	await images(3)
	var bulle: String = case_de("defenseur").tooltip_text.replace("\u00a0", " ")
	check("la bulle dit ses points de vie et ses coups", "45 points de vie" in bulle and "5 dégâts toutes les 1,2 s, au contact" in bulle, bulle)
	check("celle du frondeur, sa portée", "4 dégâts toutes les 1,8 s, jusqu'à 10 m" in case_de("frondeur").tooltip_text.replace("\u00a0", " "), case_de("frondeur").tooltip_text)
	var n: int = g.size()
	await appuyer(case_de("defenseur"))
	check("un clic : le prix est pris, il se prépare", t0.file.size() == 1 and c.gens.stock.nourriture == 140 and c.gens.stock.bois == 180, str(c.gens.stock))
	v.lancer(t0, "frondeur")
	check("un frondeur coûte 40 nourriture et 20 pierre", c.gens.stock.nourriture == 100 and c.gens.stock.pierre == 180)
	attendre(func(): return g.size() == n + 2, 80.0)
	var d = g[n]
	var f = g[n + 1]
	check("ils arrivent l'un après l'autre, armés et en pleine santé", d.arme == "defenseur" and f.arme == "frondeur" and d.vie == 45.0 and f.vie == 30.0 and v.vie_max(d) == 45, "%s %s" % [d.arme, d.vie])
	check("ils ne comptent pas parmi les personnes sans ouvrage, mais dans la population", not d in c.gens.sans_ouvrage() and c.gens.combattants() == [d, f] and c.gens.activite(d) == "Monte la garde")
	await images(2)
	check("le message dit qui est formé", message() == "Frondeur formé : %s." % f.nom, message())
	riche()
	v.lancer(t0, "defenseur")
	v.annuler(t0, 0)
	check("annuler rend tout", t0.file.is_empty() and c.gens.stock.nourriture == 550 and c.gens.stock.bois == 550)
	var avant := []
	while g.size() < v.logements() - 1:
		c.gens.accueillir(t0)
	v.lancer(t0, "archer")
	check("il lui faut une place pour dormir : la dernière est prise", "place" in v.empeche(t0, "defenseur") and "place" in v.empeche(t0, "personne"), v.empeche(t0, "defenseur"))
	v.annuler(t0, 0)
	# Il ne travaille pas.
	var bois := proche("arbre")
	c.gens.recolter([d], bois)
	check("envoyé sur un arbre, il y va mais ne coupe pas", d.ordre.type == "aller" and d.etat == "marche")
	attendre(func(): return d.etat == "repos", 80.0)
	c.avancer(8.0)
	check("et n'a rien dans les mains", d.charge == 0 and c.monde.gisements[bois.n].reste == bois.max)
	# Le tissage et le cuivre.
	apprendre(["2C2"])
	check("le Tissage leur profite aussi", v.vie_max(d) == 63 and d.vie == 63.0 and v.vie_max(f) == 42, "%d %d" % [v.vie_max(d), v.vie_max(f)])
	apprendre(["2E2"])
	check("les Pointes de cuivre aussi", "7,5 dégâts" in c.hud._charge(d), c.hud._charge(d))
	avant = g.map(func(p): return p.nom)
	check("jamais deux personnes du même prénom", avant.all(func(x): return avant.count(x) == 1))


# --- Un raid, de bout en bout --------------------------------------------------------------------------

func _raid() -> void:
	var site: Vector2 = c.monde.site
	check("le premier raid vient quatre jours après le passage", absf(k.dans - 4.0 * Age.JOUR) < 5.0, str(k.dans))
	k.dans = 5.0
	c.avancer(4.0)
	check("pas avant l'heure", not k.en_cours() and dit("raid").is_empty())
	riche(100)
	c.avancer(2.0)
	var r := dit("raid")
	check("trois pillards arrivent, au loin", r.size() == 1 and r[0].nb == 3 and k.pillards.size() == 3 and k.pillards.all(func(x): return x.pos.distance_to(site) > 150.0), str(k.pillards.map(func(x): return int(x.pos.distance_to(site)))))
	var a: float = (k.pillards[0].pos - site).angle()
	check("le message dit d'où ils viennent", r[0].cote == Combat.COTES[posmod(roundi(a / (TAU / 8.0)), 8)] and message() == "Raid ! 3 pillards arrivent %s.\nIls viennent prendre vos réserves." % r[0].cote, message())
	check("le nord est en haut, l'est à droite", k.cote(site + Vector2(0, -50)) == "du nord" and k.cote(site + Vector2(50, 0)) == "de l'est" and k.cote(site + Vector2(-50, 50)) == "du sud-ouest")
	# Personne pour se défendre : ils se servent et s'en vont, sans frapper personne.
	var b := finir()
	check("sans défense : chacun emporte 20 et repart", b.partis == 3 and b.tues == 0 and b.perdu == {"nourriture": 60} and c.gens.stock.nourriture == 40, "%s %s" % [b, c.gens.stock.nourriture])
	check("ils ne s'en prennent pas à ceux qui travaillent", b.morts == 0 and g.all(func(p): return p.vie == v.vie_max(p)))
	check("le bilan le dit", message() == "Le raid est fini : ils ont emporté 60 nourriture.", message())
	check("le suivant viendra trois jours après, plus nombreux", absf(k.dans - 3.0 * Age.JOUR) < 1.0 and k.raids == 1)
	# Il ne reste plus de nourriture : du bois, puis de la pierre.
	c.gens.stock.nourriture = 0
	c.gens.stock.bois = 30
	c.gens.stock.pierre = 5
	var x := venir(site + Vector2(0, 70), 3)
	b = finir()
	check("plus de nourriture : du bois, puis de la pierre", b.perdu.get("bois", 0) == 30 and b.perdu.get("pierre", 0) == 5 and c.gens.stock.bois == 0, str(b))
	c.gens.stock.pierre = 0
	venir(site + Vector2(0, 70), 1)
	b = finir()
	check("rien à prendre : il repart les mains vides, et le raid finit", b.partis == 1 and b.perdu.is_empty() and message() == "Raid repoussé.", "%s %s" % [b, message()])
	# Le nombre suit les raids et la taille du village.
	k.raids = 9
	check("un petit village n'en voit jamais plus de trois", k.attaquer() and k.pillards.size() == 3, str(k.pillards.size()))
	k.pillards.clear()
	c.avancer(0.1)
	while g.size() < 40:
		c.gens.accueillir(v.batiments[0])
	k.raids = 3
	check("40 personnes, quatrième raid : six", k.attaquer() and k.pillards.size() == 6, str(k.pillards.size()))
	k.pillards.clear()
	c.avancer(0.1)
	k.raids = 30
	check("jamais plus d'un pour cinq personnes", k.attaquer() and k.pillards.size() == 8, str(k.pillards.size()))
	k.pillards.clear()
	c.avancer(0.1)
	# Avec trois défenseurs, sans un seul ordre.
	riche(100)
	k.raids = 0
	var l := armer(["defenseur", "defenseur", "defenseur"])
	var postes := l.map(func(p): return p.pos)
	k.attaquer()
	b = finir()
	check("trois défenseurs laissés seuls repoussent le premier raid", b.tues >= 2 and b.morts == 0 and b.perdu.is_empty() and c.gens.stock.nourriture == 100, str(b))
	check("« Raid repoussé », et combien sont tombés", message().begins_with("Raid repoussé : ") and ("pillards sur 3 sont tombés" in message()), message())
	attendre(func(): return l.all(func(p): return p.etat == "repos"), 60.0)
	check("puis chacun reprend son poste", range(3).all(func(i): return l[i].pos.distance_to(postes[i]) < 1.5), str(range(3).map(func(i): return snappedf(l[i].pos.distance_to(postes[i]), 0.1))))
	x = null


# --- Les règles, une par une --------------------------------------------------------------------------------

func _regles() -> void:
	var site: Vector2 = c.monde.site
	c.gens.arreter(g)
	# Coups : 5 dégâts toutes les 1,2 s contre 25 points de vie.
	var l := armer(["defenseur"], Vector2(0, 16))
	var d = l[0]
	var x := venir(d.pos + Vector2(3.0, 0.0))
	c.gens.attaquer([d], x)
	var t := attendre(func(): return x.vie < 25.0, 20.0, 0.05)
	var t0 := attendre(func(): return x.vie <= 0.0, 20.0, 0.05)
	check("un défenseur abat un pillard en cinq coups, un toutes les 1,2 s", absf(t0 - 4.8) < 0.15 and dit("pillard_tombe").size() == 1, "%.2f puis %.2f s" % [t, t0])
	check("et en a reçu autant qu'il faut : 3 toutes les 1,4 s", absf(d.vie - (45.0 - 3.0 * floorf((t + t0) / 1.4))) <= 3.01, str(d.vie))
	c.avancer(0.2)
	# On se remet après le combat.
	var vie: float = d.vie
	c.avancer(6.0)
	check("blessé, il ne se remet pas tout de suite", d.vie == vie, str(d.vie))
	c.avancer(12.0)
	check("puis d'un point toutes les deux secondes", d.vie > vie + 3.0 and d.vie < vie + 7.0, "%.1f → %.1f" % [vie, d.vie])
	attendre(func(): return d.vie == 45.0, 60.0)
	check("jusqu'à tous ses points de vie, sans dépasser", d.vie == 45.0)
	# Les pierres portent à 10 m, et touchent quand elles arrivent.
	var f = armer(["frondeur"], Vector2(-8, 16))[0]
	c.gens.arreter([d])
	d.pos = site + Vector2(60, 60)
	x = venir(f.pos + Vector2(0, 26.0))
	c.gens.attaquer([f], x)
	attendre(func(): return not k.tirs.is_empty(), 20.0, 0.05)
	var loin: float = f.pos.distance_to(x.pos)
	check("un frondeur lance de loin", loin > 7.0 and loin <= 10.01 and k.tirs[0].objet == "caillou" and x.vie == 25.0, "%.1f m" % loin)
	attendre(func(): return x.vie < 25.0, 3.0, 0.05)
	check("la pierre touche en arrivant : 4 dégâts", x.vie == 21.0 and k.tirs.is_empty(), str(x.vie))
	check("et le pillard se retourne contre lui", x.cible == f.n)
	k.pillards.clear()
	c.avancer(0.1)
	apprendre(["F1", "F2"])
	var ar = armer(["archer"], Vector2(-8, 16))[0]
	check("la portée grandit avec l'Archerie, celle de l'archer plus encore", k.portee(f) == 20.0 and k.portee(ar) == 26.0, "%s %s" % [k.portee(f), k.portee(ar)])
	# Deux tiers tombés : le dernier s'enfuit.
	ecarter()
	riche(100)
	venir(site + Vector2(0, 90), 3)
	c.avancer(8.0)
	k.toucher(k.pillards[0], 99.0, null)
	c.avancer(0.2)
	check("un sur trois tombé : les autres continuent", k.pillards.all(func(q): return q.etat != "part"))
	k.toucher(k.pillards[0], 99.0, null)
	c.avancer(0.2)
	check("deux sur trois : le dernier s'enfuit", k.pillards.size() == 1 and k.pillards[0].etat == "part" and k.activite(k.pillards[0]) == "S'enfuit")
	finir()
	# Rattrapé, il rend ce qu'il a pris.
	x = venir(site + Vector2(0, 40))
	attendre(func(): return x.etat == "part", 60.0)
	check("il repart moins vite, les bras pleins", c.gens.stock.nourriture == 80 and x.butin == {"nourriture": 20} and k.activite(x) == "Repart avec 20 nourriture")
	k.toucher(x, 99.0, null)
	check("abattu en chemin, il rend ce qu'il emportait", c.gens.stock.nourriture == 100)
	c.avancer(0.2)
	# Une personne sans arme se bat si on le lui demande, puis retourne à son travail.
	c.gens.recolter([g[0]], proche("arbre"))
	attendre(func(): return g[0].etat == "travail", 60.0)
	x = venir(g[0].pos + Vector2(0, 14))
	x.vie = 4.0
	c.gens.attaquer([g[0]], x)
	check("une personne sans arme attaque aussi si on le lui dit", g[0].etat == "combat")
	attendre(func(): return x.vie <= 0.0, 40.0, 0.1)
	c.avancer(0.3)
	check("puis reprend son travail", x.vie <= 0.0 and g[0].ordre.get("type", "") == "recolter" or g[0].genre() == "arbre", str(g[0].ordre))
	# Mourir.
	apprendre(["2D3"])
	var me := poser("menuiserie", site, 16.0)
	me.chariots = 1
	c.gens.employer([g[1]], me)
	attendre(func(): return g[1].chariot, 60.0)
	var m = g[1]
	var n: int = g.size()
	dits.clear()
	x = venir(site + Vector2(0, 60))
	k.blesser(m, 99.0, x)
	check("à zéro point de vie, on meurt : la population baisse, le chariot revient", g.size() == n - 1 and not m in g and me.chariots == 1 and m.etat == "mort" and dit("mort").size() == 1 and c.gens.personne(m.n) == null, "%d sur %d, %d, %s, %s" % [g.size(), n, me.chariots, m.etat, dit("mort").map(func(e): return e.p.nom)])
	check("les autres gardent leur numéro", g.all(func(p): return c.gens.personne(p.n) == p))
	var neuf = c.gens.accueillir(v.batiments[0])
	check("et le sien ne ressert pas", neuf.n > g.slice(0, -1).map(func(p): return p.n).max() and neuf.n != m.n)
	k.pillards.clear()
	c.avancer(0.1)
	# À son poste : il ne poursuit pas jusqu'au bout de la carte.
	d = armer(["defenseur"], Vector2(0, 16))[0]
	var poste: Vector2 = d.pos
	x = venir(poste + Vector2(0, 30))
	x.etat = "part"
	x.sortie = poste + Vector2(0, 150)
	attendre(func(): return d.etat == "combat", 5.0, 0.1)
	check("un pillard à 30 m : il y va de lui-même", d.etat == "combat" and d.ordre.poste.distance_to(poste) < 0.1)
	attendre(func(): return d.etat != "combat", 60.0, 0.1)
	check("il renonce quand le pillard est trop loin de son poste", x.vie > 0.0 and absf(x.pos.distance_to(poste) - 55.0) < 4.0 and d.ordre.get("garde", false), "%.0f m" % x.pos.distance_to(poste))
	attendre(func(): return d.etat == "repos", 60.0)
	check("et y revient", d.pos.distance_to(poste) < 1.5)
	k.pillards.clear()
	c.avancer(0.1)
	x = venir(poste + Vector2(0, 45))
	x.etat = "part"
	c.avancer(0.2)
	check("à 45 m, il ne bouge pas", d.etat == "repos")
	k.pillards.clear()
	c.avancer(0.1)
	# Un ordre du joueur passe avant tout.
	c.gens.aller([d], poste + Vector2(20, 0))
	x = venir(poste + Vector2(6, 6))
	c.avancer(0.5)
	check("en route sur ordre, il ne s'arrête pas pour combattre", d.etat == "marche" and d.ordre.type == "aller")


# --- Un village fermé --------------------------------------------------------------------------------------

func _palissade() -> void:
	apprendre(["2E1"])
	var site: Vector2 = c.monde.site
	c.gens.arreter(g)
	var coins := [Vector2(-R, -R), Vector2(R, -R), Vector2(R, R), Vector2(-R, R)]
	for e in c.monde.gisements.values():   # la ligne passe partout
		var q: Vector2 = (e.pos - site).abs()
		if absf(maxf(q.x, q.y) - R) < 5.0 and e.genre != "poisson":
			c.monde.epuiser(e)
	for b in v.batiments.values():
		if b.n > 0:
			v.retirer(b)
	for i in 4:
		riche(3000)
		v.palisser(v.caler(site + coins[i]), v.caler(site + coins[(i + 1) % 4]))
	for b in v.batiments.values():
		if b.type == "palissade":
			v.batir(b, 1, 1000.0)
	var portes: Array = k._portes()
	check("quatre côtés, quatre portes", portes.size() >= 4, "%d portes, %d longueurs" % [portes.size(), v.finis("palissade").size()])
	var dedans: Vector2i = c.monde.maille_libre(site + Vector2(0, 9), 3)
	var dehors: Vector2i = c.monde.maille_libre(site + Vector2(0, 60), 5)
	var ferme: bool = c.monde.trajet(dehors, dedans, portes).is_empty()
	check("les gens du village passent par les portes, les pillards non", not c.monde.trajet(dehors, dedans, []).is_empty() and ferme)
	riche(100)
	k.sur = func(quoi, d): dits.append([quoi, d])
	var x := venir(site + Vector2(0, 70))
	var murs: int = v.finis("palissade").size()
	attendre(func(): return x.fait == "frappe" or x.etat == "pille", 80.0, 0.1)
	check("porte fermée : le pillard s'en prend à la palissade", x.fait == "frappe" and x.mur > 0 and k.activite(x) == "Abat la palissade", "%s %s" % [x.fait, x.etat])
	var m: Dictionary = v.batiments.get(x.mur, {})
	if m.is_empty():
		return
	attendre(func(): return m.has("pv"), 5.0, 0.1)
	check("la longueur attaquée le dit, avec ce qui tient encore", m.pv == 147.0 and "Les pillards l'abattent : 98 %" in c.hud._etat_batiment(m).replace("\u00a0", " "), c.hud._etat_batiment(m))
	var t := attendre(func(): return not dit("breche").is_empty(), 120.0, 0.1)
	check("seul, il met plus d'une minute à passer", t > 60.0 and t < 80.0 and v.finis("palissade").size() == murs - 1, "%.0f s" % t)
	attendre(func(): return x.etat == "part", 60.0, 0.1)
	check("puis entre par la brèche et se sert", x.butin == {"nourriture": 20})
	finir()
	# Pendant ce temps, le frondeur lance par-dessus.
	k.pillards.clear()
	c.avancer(0.1)
	for i in 4:
		v.palisser(v.caler(site + coins[i]), v.caler(site + coins[(i + 1) % 4]))
	for b in v.batiments.values():
		if b.type == "palissade" and not b.fini:
			v.batir(b, 1, 1000.0)
	var f = armer(["frondeur"], Vector2(4, R - 5.0))[0]
	x = venir(Vector2(f.pos.x, site.y + R + 5.0))
	c.gens.attaquer([f], x)
	attendre(func(): return x.vie < 25.0 or not k.en_cours(), 20.0, 0.1)
	check("un frondeur touche par-dessus la palissade", x.vie < 25.0 and f.pos.y < site.y + R, "%s" % x.vie)
	k.pillards.clear()
	c.avancer(0.1)
	check("le raid fini, la palissade abîmée est relevée", v.batiments.values().all(func(b): return not b.has("pv")))
	# Un vrai raid contre un village tout fermé finit toujours.
	k.dans = 0.1
	riche(100)
	c.avancer(0.5)
	check("un village fermé reçoit aussi des raids", c.monde.trajet(dehors, dedans, k._portes()).is_empty() and k.en_cours() and k.pillards.size() >= 3)
	var pire := 0
	var s := 0.0
	while k.en_cours() and s < 500.0:
		var u := Time.get_ticks_usec()
		c.avancer(0.1)
		pire = maxi(pire, Time.get_ticks_usec() - u)
		s += 0.1
	check("et ils en finissent", not k.en_cours(), "%.0f s, pas le plus long %.1f ms" % [s, pire / 1000.0])
	# Quinze pillards devant un village fermé : la carte n'est parcourue en vain qu'une fois.
	while g.size() < 80:
		c.gens.accueillir(v.batiments[0])
	for i in 4:
		v.palisser(v.caler(site + coins[i]), v.caler(site + coins[(i + 1) % 4]))
	for b in v.batiments.values():
		if b.type == "palissade" and not b.fini:
			v.batir(b, 1, 1000.0)
	k.raids = 20
	k.attaquer()
	var nb := k.pillards.size()
	var l := []
	for i in 300:
		var u := Time.get_ticks_usec()
		c.avancer(0.1)
		l.append((Time.get_ticks_usec() - u) / 1000.0)
	l.sort()
	k.pillards.clear()
	c.avancer(0.1)
	check("quinze pillards devant un village fermé ne ralentissent pas le jeu", nb == 15 and l[-8] < 40.0 and l[150] < 12.0, "le plus long %.0f ms, le huitième %.0f ms, d'ordinaire %.1f ms" % [l[-1], l[-8], l[150]])
	# Plus une seule porte : personne ne sort, mais les pillards viennent quand même.
	riche()
	for b in v.finis("palissade"):
		if b.porte:
			v.retirer(b)
			v.batir(v.fonder("palissade", b.pos, {"tour": b.tour, "etire": b.etire, "porte": false}), 1, 1000.0)
	c.monde.calculer_zones()
	check("sans porte, le village est coupé du reste", k._portes().is_empty() and c.monde.zone(site + Vector2(0, 12)) != c.monde.zone(site + Vector2(0, 60)))
	k.raids = 0
	check("et un raid y vient quand même", k.attaquer() and k.pillards.size() >= 3)


# --- Donner des ordres, avec la souris ----------------------------------------------------------------------------

func _ordres() -> void:
	apprendre(["2E1", "F2"])
	var site: Vector2 = c.monde.site
	c.gens.arreter(g)
	var l := armer(["defenseur", "defenseur", "frondeur"], Vector2(0, 15))
	riche(100)
	var x := venir(site + Vector2(6, 30))
	x.pos = site + Vector2(6, 24)
	eloigner(x.pos)
	await voir(site + Vector2(0, 18), 34.0)
	c.commandes.choisir([l[0], l[1]])
	await bouger(ecran(x.pos, 0.9))
	await images(2)
	check("sous la souris, un pillard : « Attaquer le pillard »", c.commandes.survol.get("genre", "") == "pillard" and c.hud._indice_texte.text == "Attaquer le pillard", "%s %s" % [c.commandes.survol, c.hud._indice_texte.text])
	await clic(ecran(x.pos, 0.9), MOUSE_BUTTON_RIGHT)
	check("clic droit : les deux l'attaquent", l[0].etat == "combat" and l[1].etat == "combat" and int(l[0].ordre.r) == x.n and l[2].etat != "combat")
	# Même au contact, le clic droit désigne le pillard et non celui qui le combat.
	c.gens.arreter(l)
	l[0].pos = x.pos + Vector2(0.0, 0.5)
	c.commandes.choisir([l[1]])
	await images(3)
	await clic(ecran(x.pos, 0.9), MOUSE_BUTTON_RIGHT)
	check("dans une mêlée aussi", l[1].etat == "combat" and l[1].ordre.get("type", "") == "attaquer", str(l[1].ordre))
	c.gens.arreter(l)
	l[0].pos = site + Vector2(-3, 15)
	# Maj : à la suite.
	c.commandes.choisir([l[1]])
	c.gens.aller([l[1]], site + Vector2(-8, 18))
	await images(2)
	await clic(ecran(x.pos, 0.9), MOUSE_BUTTON_RIGHT, true)
	check("Maj : d'abord là-bas, puis le pillard", l[1].ordre.type == "aller" and l[1].file.size() == 1 and l[1].file[0].type == "attaquer")
	c.gens.arreter(l)
	# Clic gauche : sa fiche.
	c.commandes.choisir([])
	await images(2)
	await clic(ecran(x.pos, 0.9))
	await images(3)
	check("clic gauche sur lui : sa fiche", c.commandes.objet.get("genre", "") == "pillard" and c.hud._titre.text == "Pillard" and "25 points de vie sur 25" in _fiche().replace("\u00a0", " ") and "Vient piller les réserves" in _fiche(), _fiche())
	k.toucher(x, 99.0, null)
	c.avancer(0.1)
	await images(3)
	check("tombé, sa fiche se ferme", c.commandes.objet.is_empty() and not c.hud._milieu.visible)
	# Double-clic : ceux du même métier.
	for p in g:
		if p.arme == "":
			p.pos = site + Vector2(-6 + p.n * 1.4, 20)
	await images(3)
	await clic(corps(l[0]))
	await clic(corps(l[0]))
	check("double-clic sur un défenseur : les défenseurs", c.commandes.choix == [l[0], l[1]], noms(c.commandes.choix))
	c.commandes._dernier_choix = null
	await clic(corps(g[0]))
	await clic(corps(g[0]))
	check("sur un habitant : les habitants", c.commandes.choix.size() == 8 and c.commandes.choix.all(func(p): return p.arme == ""), noms(c.commandes.choix))
	# Bâtir : seulement les habitants.
	c.commandes.choisir(l)
	await images(3)
	check("des combattants seuls : « Bâtir » et « Rapporter » éteints, « S'arrêter » non", outil(Ordres.BATIR).disabled and outil(Ordres.RAPPORTER).disabled and not outil(Ordres.ARRETER).disabled and "les combattants ne travaillent pas" in outil(Ordres.BATIR).tooltip_text)
	await touche(KEY_B)
	check("et la touche B n'ouvre rien", not c.commandes.grille and not c.hud.ordres.ouvert())
	await bouger(ecran(c.monde.point_libre(site + Vector2(-12, 24))))
	var bois := proche("arbre")
	eloigner(bois.pos)
	await voir(bois.pos, 30.0)
	await bouger(ecran(bois.pos, 0.8))
	check("sur un arbre, on leur dit seulement d'y aller", c.commandes.survol.get("genre", "") == "arbre" and c.commandes.intention() == "Aller là", "%s %s" % [c.commandes.survol, c.commandes.intention()])
	riche()
	c.commandes.choisir([l[0], g[0]])
	c.commandes.preparer("maison")
	var ici := endroit("maison", site, 18.0)
	await voir(ici, 40.0)
	await clic(ecran(ici))
	check("choix mêlé : l'habitant bâtit, le combattant reste", g[0].ordre.get("type", "") == "batir" and l[0].ordre.is_empty(), "%s %s" % [g[0].ordre, l[0].ordre])
	c.commandes.choisir([l[0], g[0], g[1]])
	c.commandes.pose = "palissade"
	var a := couloir(6)
	c.commandes._trace = a
	await voir(a + Vector2(5, 0), 40.0)
	c.commandes._tracer(ecran(a + Vector2(10, 0)), false)
	var pal: Array = v.batiments.values().filter(func(b): return b.type == "palissade")
	check("la palissade se partage entre les habitants seulement", pal.size() == 6 and g[0].bat() == pal[0].n and g[1].bat() == pal[3].n and l[0].ordre.is_empty(), str([pal.size(), g[0].bat(), g[1].bat()]))
	# Un groupe oublie ses morts.
	c.commandes.choisir(l)
	await touche(KEY_1, false, true)
	c.gens.mourir(l[1])
	await images(2)
	check("un mort n'est plus choisi", c.commandes.choix == [l[0], l[2]], noms(c.commandes.choix))
	c.commandes.choisir([])
	await touche(KEY_1)
	check("ni dans son groupe", c.commandes.choix == [l[0], l[2]] and c.commandes.groupes[1].size() == 2, noms(c.commandes.choix))
	c._parti = true


func _fiche() -> String:
	var t := []
	for e in c.hud._contenu.find_children("*", "Label", true, false):
		t.append(e.text)
	return " | ".join(t)


# --- Ce que l'on voit -----------------------------------------------------------------------------------------------

func _ecran() -> void:
	apprendre(["2E1", "F2"])
	var site: Vector2 = c.monde.site
	var icones: Dictionary = load("res://bench/ui_fx.gd").ICON_PATHS
	check("chaque icône existe", Age2.COMBATTANTS.values().all(func(e): return icones.has(e.icone)) and icones.has("massue"))
	c.gens.arreter(g)
	var l := armer(["defenseur", "frondeur", "archer"], Vector2(0, 15))
	await images(3)
	var tenus := l.map(func(p): return c.dessin._figures[p.n])
	check("chacun a son corps à l'écran", tenus.all(func(f): return is_instance_valid(f)))
	check("et ses armes : lance et bouclier, fronde, arc", tenus.map(func(f): return f._tenu) == ["lance", "fronde", "arc"] and tenus[0]._bouclier != null and tenus[0]._bouclier.visible and tenus[1]._bouclier == null, str(tenus.map(func(f): return f._tenu)))
	# La fiche d'un combattant.
	c.commandes.choisir([l[1]])
	await images(3)
	var t := _fiche().replace("\u00a0", " ")
	check("sa fiche : son métier, ses points de vie, ce qu'il fait, ses coups", "Frondeur" in t and "30 points de vie sur 30" in t and "Monte la garde" in t and "4 dégâts toutes les 1,8 s, jusqu'à 10 m" in t, t)
	k.blesser(l[1], 10.0, venir(site + Vector2(0, 90)))
	await images(12)
	check("blessé, elle le montre aussitôt", "20 points de vie sur 30" in _fiche().replace("\u00a0", " "), _fiche())
	c.commandes.choisir(l)
	await images(14)
	var barres: Array = c.hud._vies.keys().filter(func(b): return b.visible)
	check("plusieurs choisis : une barre sous le seul blessé, aux deux tiers", c.hud._vies.size() == 3 and barres.size() == 1 and c.hud._vies[barres[0]][0] == l[1] and absf(barres[0].size.x / c.hud._vies[barres[0]][1] - 0.67) < 0.02)
	# Les pillards.
	await images(2)
	check("chaque pillard a son corps", k.pillards.all(func(x): return c.dessin._pillards.has(x.n)) and c.dessin._pillards.size() == 1, str(c.dessin._pillards.size()))
	var x: Combat.Pillard = k.pillards[0]
	check("et une massue", c.dessin._pillards[x.n]._tenu == "massue")
	# Une porte se ferme devant eux.
	riche()
	var a := couloir(9)
	v.palisser(a, a + Vector2(16, 0))
	var porte: Dictionary = {}
	for b in v.batiments.values():
		if b.type == "palissade":
			v.batir(b, 1, 1000.0)
			if b.porte:
				porte = b
	await images(3)
	var de_loin := modele(porte)
	x.pos = porte.pos + Vector2(0, 8)
	await images(3)
	check("la porte est ouverte, puis se ferme quand un pillard approche", de_loin == c.dessin._maille(Age2.PORTE.modele) and c.dessin._batis[porte.n].noeud.get_child(0).mesh == c.dessin._maille(Age2.BATS.palissade.modele))
	k.toucher(x, 99.0, l[0])
	await images(3)
	check("abattu, il tombe", c.dessin._pillards.is_empty() and c.dessin._tombes.size() == 1, "%d %d" % [c.dessin._pillards.size(), c.dessin._tombes.size()])
	c.avancer(0.1)
	await images(3)
	check("le raid repoussé se dit", message() == "Raid repoussé : 1 pillard sur 1 est tombé.", message())
	var mort = l[2]
	c.gens.mourir(mort)
	await images(4)
	check("un mort est annoncé, et son corps tombe", message() == "%s est mort%s au combat." % [mort.nom, "e" if mort.femme else ""] and not c.dessin._figures.has(mort.n) and c.dessin._tombes.size() >= 1, message())
	# Ce qui est volé se voit.
	riche(100)
	x = venir(site + Vector2(0, 40))
	attendre(func(): return x.etat == "part" or x.vie <= 0.0, 60.0)
	k.pillards.clear()
	c.avancer(0.1)
	ecarter()
	x = venir(site + Vector2(0, 40))
	attendre(func(): return not dit("vol").is_empty(), 60.0)
	check("ce qu'il prend s'affiche en moins, et se dit", dit("vol").size() >= 1 and c.hud._flottants.any(func(f): return f.combien == -20) and message() == "Les pillards se servent dans vos réserves.", message())
	k.pillards.clear()
	c.avancer(0.1)
	# Les textes du nouvel âge et de l'aide.
	var dit_age := Passage.changements(v, g).map(func(e): return e[1] + " " + e[2])
	check("le nouvel âge prévient des pillards", dit_age.any(func(e): return "Des pillards viendront" in e and "Dans 4 jours, puis tous les 3 jours" in e), str(dit_age))
	c.hud.aide.ouvrir()
	await images(2)
	var aide := " ".join(c.hud.aide.find_children("*", "Label", true, false).map(func(e): return e.text))
	check("l'aide dit comment attaquer", "Clic droit sur un pillard" in aide and "du même métier" in aide)
	c.hud.aide.fermer()
	# La Gestion compte les combattants, et supporte une mort pendant qu'elle est ouverte.
	c.gestion.ouvrir()
	await images(4)
	c.gestion.choisir("logement")
	await images(3)
	check("Gestion : combien de combattants", "dont 2 combattants" in c.gestion._explication().replace("\u00a0", " "), c.gestion._explication())
	var p = c.gens.combattants()[0]
	c.gestion.voir_objet(100000 + p.n)
	await images(3)
	c.gens.mourir(p)
	await images(4)
	c.gestion.voir_objet(100000 + p.n)
	await images(3)
	check("et la fiche d'un mort s'y ferme", c.gestion.objet == -1, str(c.gestion.objet))
	c.gestion.fermer(true)
	c._parti = true


# --- Enregistrer en plein raid -----------------------------------------------------------------------------------------

func _etat_combat() -> Dictionary:
	return {"raids": k.raids, "dans": snappedf(k.dans, 0.01), "bilan": k.bilan, "pillards": k.pillards.map(func(x): return [x.n, x.vie, x.etat, x.butin, x.but]),
		"gens": g.map(func(p): return [p.n, p.nom, p.arme, snappedf(p.vie, 0.01), p.ordre.get("type", ""), p.ordre.get("poste", Vector2.ZERO).snappedf(0.01), int(p.ordre.get("r", 0))])}


func _reprise() -> void:
	apprendre(["2E1"])
	riche(100)
	c.gens.arreter(g)
	var site: Vector2 = c.monde.site
	var l := armer(["defenseur", "frondeur"], Vector2(0, 16))
	c.gens.mourir(g[2])
	k.raids = 2
	k.dans = 0.1
	c.avancer(0.2)
	k.pillards[0].pos = site + Vector2(2, 34)
	k.pillards[1].pos = site + Vector2(60, 0)
	k.pillards[1].etat = "part"
	k.pillards[1].butin = {"nourriture": 20}
	k.bilan.tues = 0
	attendre(func(): return l[0].etat == "combat" and k.pillards[0].vie < 25.0, 30.0, 0.1)
	var avant := _etat_combat()
	var la := k.pillards.map(func(x): return x.pos)
	check("prêt : un défenseur au combat, un pillard blessé, un autre chargé", l[0].etat == "combat" and k.pillards.size() == 3 and k.pillards[0].vie < 25.0 and k.pillards[1].butin.size() == 1, str(avant.pillards))
	c.enregistrer()
	await ouvrir({"action": "reprendre"})
	c._fx.reduce = true
	_noter()
	_ecouter()
	await images(3)
	var apres := _etat_combat()
	for e in avant:
		check("en plein raid, repris à l'identique : %s" % e, avant[e] == apres[e], "" if avant[e] == apres[e] else "%s\n   /  %s" % [avant[e], apres[e]])
	check("et chacun à sa place", range(3).all(func(i): return k.pillards[i].pos.distance_to(la[i]) < 0.5), str(k.pillards.map(func(x): return x.pos)))
	check("le mort n'est pas revenu, et son numéro reste libre", g.size() == 9 and c.gens.personne(3) == null and c.gens.accueillir(v.batiments[0]).n == 11, str(g.map(func(p): return p.n)))
	var b := finir()
	check("et le raid va jusqu'à son bilan", not b.is_empty() and b.nb == 3 and b.tues + b.partis == 3 and k.raids == 3, str(b))
	# Un village d'avant les combats.
	var d: Dictionary = c.etat()
	d["version"] = Fichier.VERSION
	d.erase("combat")
	for p in d.gens:
		p.erase("arme")
	var f := FileAccess.open(Fichier.chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	await ouvrir({"action": "reprendre"})
	c._fx.reduce = true
	_noter()
	_ecouter()
	check("un village d'avant les combats se rouvre : le premier raid dans quatre jours", v.age == 2 and k.raids == 0 and absf(k.dans - 480.0) < 1.0 and not k.en_cours() and c.gens.combattants().is_empty(), "%s %s %s %s %s" % [v.age, k.dans, k.raids, k.bilan, noms(c.gens.combattants())])
	c._parti = true
