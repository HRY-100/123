extends "res://outils/tests/test_ville4.gd"
## Le commerce de l'Âge IV : la zone commerciale et ses boutiques, les clients et leurs achats, les marchands de passage
## et leurs commandes, la foire et ses caravanes, l'écran, la sauvegarde. En sept parties, à lancer en même temps :
## godot --headless --path . -s res://outils/tests/test_commerce.gd --
## textes|boutiques|ventes|commandes|foire|menus|garder
## Sans nom : toutes, l'une après l'autre. Écrit dans user://essai_commerce_*.json.

const Commerce := preload("res://bench/ages/commerce.gd")
const Foire := preload("res://bench/ages/dessin_foire.gd")

var co                     # le commerce
var ha: Dictionary         # la Grande Halle


func _tout() -> void:
	var a := OS.get_cmdline_user_args()
	var parties: Array = Array(a) if not a.is_empty() else ["textes", "boutiques", "ventes", "commandes", "foire", "menus", "garder"]
	Fichier.chemin = "user://essai_commerce_%s.json" % parties[0]
	Preferences.chemin = "user://essai_commerce_%s.cfg" % parties[0]
	OS.add_logger(journal)
	for p in parties:
		print("--- ", p)
		if p != "textes":
			await _nouveau()
			await _passe()
			await _cite()
			z = v.zones
			apprendre(["3A1", "3A4", "3D4"])
			if p == "boutiques":
				_avant()
			await _ville()
			_tenir()
			co = v.commerce
		await call("_" + p)
	check("aucune erreur de script", journal.erreurs.is_empty(), str(journal.erreurs).left(300))
	OS.remove_logger(journal)
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


# --- Outils ------------------------------------------------------------------------------------------------

func _reprendre() -> void:
	super()
	z = v.zones
	co = v.commerce
	z.relever()


func halle() -> void:
	apprendre(["4A2"])
	ha = poser("marche", c.monde.site, 18.0)
	co.commandes.clear()
	c.avancer(1.0)


## Une rue, des boutiques d'un côté du milieu et des maisons de l'autre, bâties et habitées. Rend [boutiques, maisons].
func quartier(vendent: int, habitent: int) -> Array:
	peuple(9 + vendent + habitent)
	c.gens.arreter(g)
	z._pousse = -1.0e9                 # les essais comptent les boutiques : aucune autre ne pousse
	var q := zone("commerciale", vendent + 2)
	var l := [loger(g.slice(0, vendent), "commerciale", q)]
	z.ouvertes["residentielle"] = true
	peindre("residentielle", q + axe * 48.0, 36.0)
	l.append(loger(g.slice(vendent, vendent + habitent), "residentielle", q + axe * 24.0))
	return l


## Un marchand de passage, devant la halle, qui cherche cela.
func passer_commande(res: String, lots: int) -> Dictionary:
	co._venir(0.0, "", {"res": res, "lots": lots, "prix": v.cite.prix_commande(res, lots)})
	var n: int = co.visiteurs[-1].n
	attendre(func(): return co.commandes.any(func(o): return o.n == n), 400.0)
	return co.commandes.filter(func(o): return o.n == n)[0]


# --- Le document -------------------------------------------------------------------------------------------

func _textes() -> void:
	var tout := FileAccess.get_file_as_string(ARBRE)
	var zo: Dictionary = Age3.ZONES.commerciale
	check("la zone : à l'Âge IV, avec la Grande Halle", tout.contains("| Commerciale | IV | Grande Halle |") and zo.age == 4 and zo.monument == "halle" and zo.savoir == "")
	check("la foire, mot pour mot", tout.contains("| Commerciale | Foire | %s |" % Age3.POUVOIRS.foire.sert))
	check("ce qu'elle change est ce qu'elle dit", Age4.FOIRE == 2.0 and Age4.FOIRE_J == 5.0)
	check("les commandes : cinq jours, deux fois le prix", tout.contains("| IV | Grande Halle | Commandes | Un marchand demande par exemple 200 pains en 5 jours | Payé 2 fois le prix |") and Age4.COMMANDE_J == 5.0 and Age4.COMMANDE_FOIS == 2)
	check("les boutiques étendent l'effet du marché", tout.contains("À partir de l'Âge IV, les boutiques de la zone commerciale étendent cet effet"))
	check("trois zones, trois maisons, trois pouvoirs", Age3.ZONES.keys() == ["agricole", "residentielle", "commerciale"] and Age3.LOGIS.keys() == ["fermette", "logis", "boutique"] and Age3.POUVOIRS.keys() == ["moisson", "appel", "foire"])
	check("on ne cherche que ce qui se vend au marché", Age4.COMMANDE_LOTS.keys().all(func(r): return Cite.RESSOURCES.has(r) or Age4.BIENS.has(r)) and Age4.COMMANDE_LOTS.values().all(func(l): return l[0] >= 1 and l[1] >= l[0]))
	check("200 unités font partie des commandes possibles", Commerce.combien({"res": "nourriture", "lots": 2}) == 200 and Commerce.combien({"res": "nourriture", "lots": 5}) == 500 and Commerce.combien({"res": "livre", "lots": 1}) == Age4.LOT_BIENS)
	var icones: Dictionary = load("res://bench/ui_fx.gd").ICON_PATHS
	check("chaque icône existe", [zo, Age3.LOGIS.boutique, Age3.POUVOIRS.foire].all(func(x): return icones.has(x.icone)))
	var modeles := Foire.modeles()
	for m in [Age3.LOGIS.boutique.modele, Age4.REFAITS.boutique.modele, Age4.ETAGES.boutique.modele]:
		for fin in ["", "_OS", "_B", "_B_OS"]:
			modeles.append(m + fin)
	check("chaque modèle existe", modeles.all(func(m): return ResourceLoader.exists(Dessin._chemin(m))), str(modeles.filter(func(m): return not ResourceLoader.exists(Dessin._chemin(m)))))
	var menu: Array = Age4.MENU.reduce(func(l, p): return l + p[1], [])
	check("une boutique ne se pose pas à la main", not "boutique" in menu and Age2.BATIMENTS.has("boutique"))
	var info: Dictionary = Age3.LOGIS.boutique
	check("cent bois et soixante pierre", info.bois == 100 and info.pierre == 60 and info.temps == 60.0)
	check("elle tient dans sa parcelle", Zones.MAISON.commerciale * 2.0 + 1.0 >= info.barre and (Zones.FACE + 0.5) * 2.0 >= info.barre and Zones.FOND.commerciale > Zones.MAISON.commerciale)


# --- La zone et ses boutiques ---------------------------------------------------------------------------------

## Encore à l'Âge III.
func _avant() -> void:
	check("à l'Âge III, deux zones seulement", z.types() == ["agricole", "residentielle"] and z.attend("commerciale") == "Demande : l'Âge IV", z.attend("commerciale"))
	c.avancer(1.0)
	check("elle ne s'y ouvre pas", not z.ouvertes.has("commerciale"))


func _boutiques() -> void:
	check("à l'Âge IV, trois zones", z.types() == ["agricole", "residentielle", "commerciale"])
	check("elle demande la Grande Halle", z.attend("commerciale") == "Demande : Grande Halle en service", z.attend("commerciale"))
	dits = []
	halle()
	check("la halle debout, elle s'ouvre, et on le dit", z.attend("commerciale") == "" and dit("zone_ouverte").any(func(d): return d.type == "commerciale"), z.attend("commerciale"))
	peuple(14)
	c.gens.arreter(g)
	var q := zone("commerciale", 9)
	check("la boutique n'est pas dans le menu Bâtir : la zone la bâtit", not "boutique" in v.types())
	var prix: Dictionary = v.prix_bat("boutique")
	var nues: Array = z.mailles.keys().slice(0, 25).filter(func(m): return not v.routes.mailles.has(m))
	check("une parcelle coûte une boutique, un quart de moins avec les Outils de construction", prix == {"bois": 75, "pierre": 45} and z.prix("commerciale", nues) == {"bois": ceili(nues.size() * 3.0), "pierre": ceili(nues.size() * 1.8)}, "%s %s" % [prix, z.prix("commerciale", nues)])
	riche(0)
	c.avancer(21.0)
	var neuves: Array = z.vides("commerciale")
	check("deux boutiques sortent de terre toutes seules", neuves.size() == 2 and neuves.all(func(x): return x.type == "boutique"), str(neuves.size()))
	v.batir(neuves[0], 1, 1.0e5)
	z.relever()
	co.compter()
	check("terminée mais vide, elle ne vend rien", neuves[0].fini and z.boutiques().is_empty() and co.par_jour() == 0.0)
	check("deux personnes vont s'y installer", z.installer(g.slice(0, 2), "commerciale", q) == 2)
	var t0 := attendre(func(): return g.slice(0, 2).all(func(p): return p.habitant > 0), 300.0)
	var p = g[0]
	var b: Dictionary = z.maison(p)
	check("elles les finissent et y habitent, une chacune", t0 < 200.0 and b.type == "boutique" and b.fini and b.habitant == p.n and z.maison(g[1]) != b, "%.0f s" % t0)
	check("les voilà marchands", z.metier(p) == ("Marchande" if p.femme else "Marchand") and p.poste == b.n, z.metier(p))
	attendre(func(): return p.ordre.get("type", "") == "tenir" and p.etat == "travail", 120.0)
	c.avancer(2.0)
	var rue_: Vector2 = z.porte(b) * 2.0 - Vector2(b.pos) - p.pos
	check("le marchand se tient à côté de sa porte et regarde la rue", p.pos.distance_to(z.devanture(b, 2.4)) < 1.5 and absf(angle_difference(p.cap, atan2(rue_.x, rue_.y))) < 0.3, "%.1f m, %.2f" % [p.pos.distance_to(z.devanture(b, 2.4)), angle_difference(p.cap, atan2(rue_.x, rue_.y))])
	check("on lit ce qu'il fait", c.gens.activite(p) == "Tient sa boutique", c.gens.activite(p))
	check("sa famille : dix, puis vingt avec un étage", z.famille_max(b) == 10, str(z.famille_max(b)))
	await images(3)
	check("elle a la forme de l'âge", "AGE04_BOUTIQUE" in modele(b).resource_path and not "ETAGE" in modele(b).resource_path, modele(b).resource_path)
	var deux := {}
	for x in loger(g.slice(2, 5), "commerciale", q) + [b, z.maison(g[1])]:
		await images(2)
		deux[modele(x).resource_path] = true
	check("les boutiques n'ont pas toutes la même forme", deux.size() == 2, str(deux.keys()))
	apprendre(["4A4"])
	await images(4)
	check("les Techniques de construction lui donnent un étage", z.famille_max(b) == 20 and "BOUTIQUE_ETAGE" in modele(b).resource_path, "%d %s" % [z.famille_max(b), modele(b).resource_path])
	# Sans ouvrage : une boutique pour quatre maisons ou fermes habitées. Les maisons de plus sont écrites dans la ville, loin de la rue.
	var seul = g.filter(func(x): return x.obeit() and x.habitant == 0)[0]
	c.gens.arreter(g.filter(func(x): return x.obeit()))
	z._pousse = -1.0e9
	batir_zone("commerciale", z.vides("commerciale").size() + 1)
	z.ouvertes["residentielle"] = true
	var vide_ := b.merged({"n": 89999, "type": "logis", "habitant": 0, "membres": 0.0}, true)
	v.batiments[89999] = vide_
	z.perimer()
	var tenues: int = v.batiments.values().filter(func(x): return x.type == "boutique" and not Zones.vide(x)).size()
	var de_trop: int = (tenues + 1) * Age4.BOUTIQUE_POUR - v.batiments.values().filter(func(x): return x.type in ["logis", "fermette"] and not Zones.vide(x)).size()
	var vers := {}
	for n in [0, de_trop - 1, de_trop]:
		for i in n:
			v.batiments[90000 + i] = vide_.merged({"n": 90000 + i, "habitant": 1, "membres": 1.0}, true)
		z.perimer()
		dits = []
		z._peupler([seul])
		vers[n] = dit("part_seul")[0].type
		c.gens.arreter([seul])
		for i in n:
			v.batiments.erase(90000 + i)
	v.batiments.erase(89999)
	z.perimer()
	check("sans ouvrage, on va d'abord vers les maisons ; une boutique de plus pour quatre maisons ou fermes habitées", tenues >= 5 and vers.values() == ["residentielle", "residentielle", "commerciale"], "%s, %d boutiques" % [vers, tenues])
	c._parti = true


# --- Les clients -------------------------------------------------------------------------------------------------

func _ventes() -> void:
	halle()
	garnir(5000)
	var l := quartier(2, 6)
	garnir(5000)
	var bout: Array = l[0]
	var mais: Array = l[1]
	for b in bout + mais:
		b.membres = 6.0
	co.compter()
	# Chacun à la plus proche, à 60 m au plus.
	var attendu := {bout[0].n: 0, bout[1].n: 0}
	for b in bout + mais:
		var d := [bout[0].pos.distance_to(b.pos), bout[1].pos.distance_to(b.pos)]
		if d.min() <= Age3.MARCHE_PRES:
			attendu[bout[int(d[1] < d[0])].n] += 6
	check("chaque habitant est client de la boutique la plus proche", co.clients == attendu and attendu.values().reduce(func(x, y): return x + y) >= 24, "%s %s" % [co.clients, attendu])
	check("une pièce par client et par jour", pres(co.recette(bout[0]), attendu[bout[0].n] * 1.0) and pres(co.par_jour(), co.recette(bout[0]) + co.recette(bout[1])), "%.1f" % co.recette(bout[0]))
	var tous: int = attendu.values().reduce(func(x, y): return x + y)
	var voisine: Dictionary = mais.filter(func(b): return bout[0].pos.distance_to(b.pos) <= Age3.MARCHE_PRES)[0]
	var chez: Vector2 = voisine.pos
	voisine.pos = chez + Vector2(0, 4000)
	co.compter()
	check("personne ne vient de trop loin", co.clients.values().reduce(func(x, y): return x + y) == tous - 6, "%s sur %d" % [co.clients, tous])
	voisine.pos = chez
	co.compter()
	var total := 0.0
	c.gens.stock["or"] = 0
	co._du = 0.0
	z.part = 20
	for p in g:
		p.gagne = 0.0
	var qui = c.gens.personne(bout[0].habitant)
	for k in 60:   # un jour, à membres constants
		for b in bout + mais:
			b.membres = 6.0
		co._compte = 0.0
		co._vendre(2.0)
		total += co.par_jour() * 2.0 / JOUR
	check("en un jour, votre part de 20 % est dans la caisse", s_de("or") == int(total * 0.2) and total > 20.0, "%d pour %.1f" % [s_de("or"), total])
	check("le marchand garde les 80 % qui restent", pres(qui.gagne, attendu[bout[0].n] * 0.8, 0.1), "%.2f" % qui.gagne)
	z.part = 30
	c.gens.stock["or"] = 0
	co._du = 0.0
	co._vendre(JOUR)
	check("à 30 %, vous touchez davantage", s_de("or") == int(co.par_jour() * 0.3), str(s_de("or")))
	z.part = 20
	for b in mais:
		b.membres = 10.0
	bout[0].membres = 10.0
	bout[1].membres = 10.0
	co.compter()
	var pleine: Dictionary = bout.filter(func(b): return co.clients[b.n] > Age4.CLIENTS)[0] if bout.any(func(b): return co.clients[b.n] > Age4.CLIENTS) else {}
	check("une boutique ne sert que 40 clients", pleine.is_empty() or pres(co.recette(pleine), 40.0), str(co.clients))
	co.clients[bout[0].n] = 55
	check("au-delà, les autres n'achètent pas", pres(co.recette(bout[0]), 40.0))
	co.compter()
	# L'effet du marché s'étend.
	var m: Dictionary = mais.filter(func(b): return co.servies.has(b.n))[0]
	var ma: Array = z._marches
	z._marches = [{"pos": m.pos + Vector2(500, 0), "n": -1}]
	check("loin du marché, une boutique toute proche contente la famille", "une boutique est tout près" in z.dire_humeur(m), z.dire_humeur(m))
	var avec: int = z.humeur(m)[0]
	co.servies.erase(m.n)
	check("sans elle, elle l'est moins", not "tout près" in z.dire_humeur(m) and z.humeur(m)[0] <= avec, z.dire_humeur(m))
	z._marches = ma
	# On y va faire ses courses.
	var acheteur = c.gens.personne(mais[0].habitant)
	var vu := false
	for k in 900:
		c.avancer(0.5)
		vu = vu or mais.any(func(b): return c.gens.personne(b.habitant) != null and c.gens.personne(b.habitant).ordre.get("type", "") == "courses" and v.batiments.get(c.gens.personne(b.habitant).bat(), {}).get("type", "") == "boutique")
		if vu:
			break
	check("les habitants y font leurs courses", vu and acheteur != null)
	# Un marchand ne reçoit pas de salaire en plus de ses ventes.
	qui.gagne = 0.0
	co.clients = {}
	for b in v.batiments.values():
		b.membres = minf(b.get("membres", 0.0), 0.5) if b.type != "boutique" else 1.0
	c.gens.stock["or"] = 0
	for k in 20:
		z._tenir(bout[0], 5.0, 0.0)
	check("il vit de ses ventes, pas d'un salaire", qui.gagne < 1.0, "%.2f" % qui.gagne)
	savoir(["3A4"])
	var ouvrage: Dictionary = qui.ordre
	qui.gagne = 0.0
	qui.ordre = {"type": "tenir", "n": 0}
	z.pause(qui, JOUR)
	check("ni quand il travaille ailleurs", qui.gagne == 0.0, "%.2f" % qui.gagne)
	qui.ordre = ouvrage
	# Parti aider, sa boutique est fermée.
	qui.prete = 100.0
	z.relever()
	co.compter()
	check("parti donner un coup de main, sa boutique est fermée", not bout[0] in z.boutiques() and not co.clients.has(bout[0].n) and "Fermée" in c.hud._etat_logis(bout[0]), c.hud._etat_logis(bout[0]))
	qui.prete = 0.0
	z.relever()
	co.compter()
	check("il rentre, elle rouvre", bout[0] in z.boutiques() and co.clients.has(bout[0].n))
	c._parti = true


# --- Les marchands de passage ------------------------------------------------------------------------------------

func _commandes() -> void:
	c.avancer(JOUR * 3.0)
	check("sans Grande Halle, aucun marchand", co.visiteurs.is_empty() and co.commandes.is_empty())
	halle()
	co._prochain = Age4.COMMANDE_REPIT_J * JOUR
	dits = []
	c.avancer(JOUR * 1.9)
	check("le premier se met en route au bout de deux jours, pas avant", co.visiteurs.is_empty())
	c.avancer(JOUR * 0.2)
	check("le voilà en chemin", co.visiteurs.size() == 1 and co.visiteurs[0].etat == "vient" and co.commandes.is_empty() and co.visiteurs[0].pos.distance_to(ha.pos) > 60.0, str(co.visiteurs.size()))
	await images(3)
	check("on le voit venir, chariots vides", c.dessin._convois.has(co.visiteurs[0].n) and c.dessin._convois[co.visiteurs[0].n].chars.all(func(x): return not x.charge.visible))
	attendre(func(): return not co.commandes.is_empty(), 400.0)
	var o: Dictionary = co.commandes[0]
	check("arrivé, il dit ce qu'il cherche", dit("commande").size() == 1 and dit("commande")[0].o == o and "Un marchand de passage attend" in message(), message())
	check("il se tient près de la halle, à l'écart de ses murs", co.visiteurs[0].etat == "la" and co.visiteurs[0].pos.distance_to(ha.pos) < 22.0 and co.visiteurs[0].pos.distance_to(ha.pos) > 10.0, "%.1f" % co.visiteurs[0].pos.distance_to(ha.pos))
	var ordinaire: int = floori(v.cite.valeur(o.res) * (1.0 - v.cite.taxe()) * 1.5)
	check("il paie deux fois le prix ordinaire du marché", o.prix == 2 * o.lots * ordinaire, "%d pour %d lots de %s à %d" % [o.prix, o.lots, o.res, ordinaire])
	# Ce qu'ils demandent.
	var vus := {}
	for k in 80:
		co.commandes.clear()
		co.visiteurs.clear()
		co._inviter()
		var x: Dictionary = co.visiteurs[-1].veut
		vus[x.res] = true
		if x.lots < Age4.COMMANDE_LOTS[x.res][0] or x.lots > Age4.COMMANDE_LOTS[x.res][1]:
			vus["mauvais lot"] = true
	check("jamais ce que l'on ne sait pas encore faire", vus.keys().all(func(x): return x in ["nourriture", "bois", "pierre"]) and vus.size() == 3, str(vus.keys()))
	apprendre(["4A1", "4A4", "4B3"])
	vus = {}
	for k in 120:
		co.commandes.clear()
		co.visiteurs.clear()
		co._inviter()
		vus[co.visiteurs[-1].veut.res] = true
	check("puis les biens et les livres aussi", vus.size() == 5, str(vus.keys()))
	co.visiteurs.clear()
	co._inviter()
	co._inviter()
	co._inviter()
	check("deux marchands au plus, et pas pour la même chose", co.visiteurs.size() == 2 and co.visiteurs[0].veut.res != co.visiteurs[1].veut.res, str(co.visiteurs.size()))
	# Livrer.
	co.visiteurs.clear()
	co._prochain = 1e6
	o = passer_commande("bois", 2)
	var autre := passer_commande("pierre", 3)
	check("chacun a sa place", o.place == 0 and autre.place == 1 and co.commande_en(1) == autre)
	riche(150)
	check("150 bois ne font pas 200", co.refuse(o) != "" and not co.livrer(o) and s_de("bois") == 150 and s_de("or") == 150, co.refuse(o))
	riche(1000)
	var cours: float = v.cite.cours["bois"]
	dits = []
	check("200 bois : c'est livré", co.livrer(o) and s_de("bois") == 800 and s_de("or") == 1000 + o.prix, "%d %d" % [s_de("bois"), s_de("or")])
	check("le prix du marché n'a pas bougé", v.cite.cours["bois"] == cours)
	check("on le dit, et l'autre garde sa place", dit("commande_livree").size() == 1 and co.commandes == [autre] and co.commande_en(0).is_empty() and co.commande_en(1) == autre)
	check("on ne livre pas deux fois", not co.livrer(o) and s_de("bois") == 800)
	var part: Dictionary = co.visiteurs.filter(func(x): return x.n == o.n)[0]
	await images(3)
	check("il repart, ses chariots pleins", part.etat == "repart" and c.dessin._convois[part.n].chars.all(func(x): return x.charge.visible))
	attendre(func(): return not part in co.visiteurs, 500.0)
	await images(3)
	check("et disparaît au bout de la route", not part in co.visiteurs and not c.dessin._convois.has(part.n))
	# Attendre trop.
	dits = []
	attendre(func(): return co.commandes.is_empty(), JOUR * 6.0)
	check("au bout de cinq jours, il renonce", dit("commande_perdue").size() == 1 and dit("commande_perdue")[0].o == autre and autre.t <= 0.0)
	check("il repart à vide", co.visiteurs.all(func(x): return x.etat == "repart" and not x.plein))
	# La halle sans route, puis démolie.
	o = passer_commande("nourriture", 2)
	ha.route = false
	riche(1000)
	check("sans route, la halle ne livre rien", co.refuse(o).begins_with("La Grande Halle est inactive") and not co.livrer(o), co.refuse(o))
	ha.route = true
	v.retirer(ha)
	c.avancer(1.0)
	check("démolie, le marchand s'en va", co.commandes.is_empty() and co.visiteurs.all(func(x): return x.etat == "repart"))
	c._parti = true


# --- La foire --------------------------------------------------------------------------------------------------------

func _foire() -> void:
	check("sans la zone, pas de foire", z.refuse("foire") == "La zone commerciale n'est pas ouverte" and not z.lancer("foire"), z.refuse("foire"))
	halle()
	var ci = v.cite
	riche(1000)
	var avant := {}
	for r in Cite.RESSOURCES:
		avant[r] = [ci.valeur(r) * maxf(Age3.COURS_MIN, ci.cours[r] * (1.0 - Age3.BOUGE)) * (1.0 - ci.taxe()) * 1.5, ci.prix_achat(r)]
	var voyages: Array = Age3.VOISINES.keys().map(func(x): return ci.gain(x))
	co._prochain = 1e6
	await images(3)
	check("pas de foire, pas d'étal", c.dessin.foire.get_child_count() == 0)
	check("elle s'ouvre", z.refuse("foire") == "" and z.lancer("foire") and co.foire == Age4.FOIRE_J * JOUR and "La foire est ouverte" in message(), message())
	check("chaque vente rapporte deux fois plus", avant.keys().all(func(r): return ci.prix_vente(r) == floori(avant[r][0] * 2.0 + 0.0001)), str(avant.keys().map(func(r): return [r, ci.prix_vente(r), avant[r][0]])))
	check("acheter coûte le même prix", avant.keys().all(func(r): return ci.prix_achat(r) == avant[r][1]))
	ci.achetes = {"bois": 1}
	check("ce que l'on a acheté se revend sans ce gain", ci.prix_vente("bois") == floori(avant["bois"][0] / 1.5), "%d %.1f" % [ci.prix_vente("bois"), avant["bois"][0] / 1.5])
	var pire := -INF
	for res in Cite.RESSOURCES:
		for depart in [0.3, 0.33, 0.5, 0.9, 1.0, 1.4, 2.8, 3.0]:
			for ordre in [[true, false], [true, true, false, false], [true, false, true, false]]:
				ci.cours[res] = depart
				ci.achetes = {}
				riche(1000)
				for x in ordre:
					ci.echanger(ha, res, x)
				if s_de(res) == 1000:
					pire = maxf(pire, s_de("or") - 1000)
		ci.cours[res] = 1.0
	ci.achetes = {}
	check("même pendant la foire, acheter pour revendre ne rapporte rien", pire <= 0.0 and pire > -INF, str(pire))
	# Les boutiques aussi.
	co.clients = {ha.n: 10}
	check("les boutiques vendent deux fois plus", pres(co.recette(ha), 20.0), str(co.recette(ha)))
	co.clients = {}
	check("une commande garde le prix d'un jour ordinaire", ci.prix_commande("bois", 2) == 2 * 2 * floori(ci.valeur("bois") * (1.0 - ci.taxe()) * 1.5))
	# Les étals.
	await images(3)
	var etals: Array = c.dessin.foire.get_children().filter(func(x): return "ETAL" in x.mesh.resource_path)
	check("des étals se dressent autour de la halle", etals.size() >= 4 and etals.all(func(x): return Vector2(x.position.x, x.position.z).distance_to(ha.pos) < 13.0), str(etals.size()))
	check("ni sur une route, ni dans un mur", c.dessin.foire.get_children().all(func(x): return c.monde.libre(c.monde.maille(Vector2(x.position.x, x.position.z))) and not v.routes.mailles.has(c.monde.maille(Vector2(x.position.x, x.position.z)))))
	var champ: Dictionary = {}
	for x in v.batiments.values():
		if x.n != ha.n:
			for m in v.routes.terrain(x):
				champ[m] = true
	check("ni dans un champ", c.dessin.foire.get_children().all(func(x): return not champ.has(c.monde.maille(Vector2(x.position.x, x.position.z)))))
	check("chacun tourne son comptoir vers dehors", etals.all(func(x): return Vector2(sin(x.rotation.y), cos(x.rotation.y)).dot((Vector2(x.position.x, x.position.z) - Vector2(ha.pos)).normalized()) > 0.6))
	# Une place prise par le terrain d'un voisin ne sert pas aux caravanes.
	var libres: Array = co.visiteurs.duplicate()
	co.visiteurs.clear()
	var voisin: Dictionary = v.batiments.values().filter(func(x): return x.n != ha.n)[0]
	var chez: Vector2 = voisin.pos
	var place: Vector2 = co._place(ha)
	voisin.pos = place
	var autre: Vector2 = co._place(ha)
	check("aucune caravane sur le terrain d'un voisin", not v.routes.terrain(voisin).has(c.monde.maille(autre)) and v.routes.terrain(voisin).has(c.monde.maille(place)), "%s puis %s" % [place, autre])
	voisin.pos = chez
	co.visiteurs.assign(libres)
	# Les caravanes.
	check("une caravane de chaque ville connue est en route", co.visiteurs.map(func(x): return x.vers) == Age3.VOISINES.keys() and co.visiteurs.all(func(x): return x.foire and x.etat == "vient" and x.plein))
	await images(3)
	check("on les voit venir, chargées", co.visiteurs.all(func(x): return c.dessin._convois.has(x.n) and c.dessin._convois[x.n].chars.all(func(y): return y.charge.visible)))
	riche(0)
	dits = []
	attendre(func(): return dit("caravane_foire").size() == 3, 480.0)
	check("chacune paie un voyage chez elle", dit("caravane_foire").size() == 3 and s_de("or") == voyages.reduce(func(x, y): return x + y), "%d %s" % [s_de("or"), voyages])
	check("elles arrivent avant la fin, et restent là", co.foire > 0.0 and co.visiteurs.size() == 3 and co.visiteurs.all(func(x): return x.etat == "la"), "%.0f s" % co.foire)
	var places: Array = co.visiteurs.map(func(x): return x.pos)
	var voisins: Dictionary = v.routes.voisinage(ha)
	check("aucune ne s'arrête dans un champ", voisins.size() > 20 and places.all(func(x): return not voisins.has(c.monde.maille(x))), str(voisins.size()))
	check("chacune à sa place", places[0].distance_to(places[1]) > 3.5 and places[1].distance_to(places[2]) > 3.5 and places[0].distance_to(places[2]) > 3.5)
	check("on ne la relance pas pendant qu'elle dure", z.refuse("foire").begins_with("En cours : encore") and not z.lancer("foire"), z.refuse("foire"))
	attendre(func(): return co.foire == 0.0, JOUR * 6.0)
	await images(3)
	check("cinq jours après, c'est fini : on le dit, on démonte, elles repartent", dit("foire_finie").size() == 1 and c.dessin.foire.get_child_count() == 0 and co.visiteurs.all(func(x): return x.etat == "repart"))
	check("les prix redeviennent ordinaires", ci.prix_vente("bois") == floori(avant["bois"][0] + 0.0001), str(ci.prix_vente("bois")))
	check("la suivante attend quinze jours après la première", z.refuse("foire") == "Encore 10 jours d'attente" or z.refuse("foire") == "Encore 11 jours d'attente", z.refuse("foire"))
	attendre(func(): return co.visiteurs.is_empty(), 500.0)
	check("les caravanes s'en vont au bout de la route", co.visiteurs.is_empty())
	attendre(func(): return z.refuse("foire") == "", JOUR * 12.0, 2.0)
	co._prochain = 1e6
	check("et l'on peut recommencer", z.lancer("foire"))
	v.retirer(ha)
	c.avancer(1.0)
	await images(3)
	check("plus de halle : plus de foire", co.foire == 0.0 and co.visiteurs.all(func(x): return x.etat == "repart") and c.dessin.foire.get_child_count() == 0)
	c._parti = true


# --- L'écran -----------------------------------------------------------------------------------------------------------

func _menus() -> void:
	var ord = c.hud.ordres
	var mots := func() -> Array: return ord.cases.map(func(x): return x.bouton.text.get_slice("\n \n", 0).strip_edges().replace("\n", " "))
	halle()
	peuple(12)
	c.gens.arreter(g)
	co._prochain = 1e6
	await touche(KEY_V)
	await images(6)
	check("l'outil Zones propose la troisième", mots.call() == ["Zone agricole", "Zone résidentielle", "Zone commerciale", "Effacer une zone", "Coup de main"], str(mots.call()))
	await appuyer(ord.cases[2].bouton)
	await images(3)
	check("un clic la prend", c.commandes.pose == "zone_commerciale", c.commandes.pose)
	check("son aide dit le prix d'une boutique", Ordres.prix_texte(v.prix_bat("boutique")) in ord.cases[2].bouton.tooltip_text, ord.cases[2].bouton.tooltip_text)
	var q := rue("commerciale", 5)
	riche(3000)
	await voir(q, 70.0)
	var a := ecran(q - Vector2.ONE * 18.0)
	var b := ecran(q + Vector2.ONE * 18.0)
	await bouger(a)
	bouton(a, MOUSE_BUTTON_LEFT, true)
	for i in 4:
		await bouger(a.lerp(b, (i + 1) / 4.0), MOUSE_BUTTON_MASK_LEFT)
	await images(3)
	bouton(b, MOUSE_BUTTON_LEFT, false)
	await images(4)
	check("glisser la trace", z.mailles.values().has("commerciale") and not z.libres("commerciale").is_empty(), str(z.mailles.size()))
	check("elle est dessinée", c.dessin.zones._cadres.commerciale.visible)
	await clic(ecran(q), MOUSE_BUTTON_RIGHT)
	peindre("commerciale", q, 60.0)
	batir_zone("commerciale", 1)
	z._pousse = -1.0e9
	var ici: Vector2 = Zones.milieu("commerciale", z.libres("commerciale")[0])
	await voir(ici, 45.0)
	c.commandes.choisir([g[0]])
	await bouger(ecran(ici))
	await images(3)
	check("le pointeur propose de s'installer", c.commandes.intention().begins_with("S'installer : 1 bâtiment attend quelqu'un"), c.commandes.intention())
	await clic(ecran(ici), MOUSE_BUTTON_RIGHT)
	check("un clic droit : il s'installe", g[0].ordre.get("type", "") == "installer" and v.batiments[g[0].ordre.b].type == "boutique", str(g[0].ordre))
	attendre(func(): return g[0].habitant > 0, 120.0)
	var bo: Dictionary = z.maison(g[0])
	bo.membres = 5.0
	co.compter()
	# Les fiches.
	c.commandes.choisir([])
	c.commandes.objet = {"genre": "batiment", "n": bo.n}
	await images(4)
	var fiche := textes(c.hud._milieu)
	check("la fiche de la boutique : qui la tient, ses clients, ses ventes", c.hud._titre.text == "Boutique" and g[0].nom in fiche and "5 clients" in fiche and "Ventes : 5 pièces par jour, dont 1 pour vous" in fiche, fiche)
	c.commandes.objet = {"genre": "habitant", "n": g[0].n}
	await images(4)
	fiche = textes(c.hud._milieu)
	check("celle du marchand : ses ventes, pas un salaire", "Habite : boutique" in fiche and not "travaille" in fiche and not "salaire" in fiche, fiche)
	c.commandes.objet = {"genre": "zone", "type": "commerciale", "n": 0, "pos": ici}
	await images(4)
	fiche = textes(c.hud._milieu)
	check("celle de la zone", c.hud._titre.text == "Zone commerciale" and "1 boutique habitée" in fiche and "Ventes : 5 pièces par jour" in fiche, fiche)
	# La Grande Halle : trois pages.
	c.commandes.objet = {"genre": "batiment", "n": ha.n}
	await images(6)
	var tourne := func() -> String: return ord.cases[-1].bouton.text.replace("\n", " ").strip_edges()
	check("la part du joueur dit aussi les boutiques", "ventes des boutiques" in textes(c.hud._contenu), textes(c.hud._contenu))
	check("première page : vendre et acheter", mots.call().any(func(x): return x.begins_with("Vendre")) and tourne.call() == "Routes et caravanes", tourne.call())
	await appuyer(ord.cases[-1].bouton)
	await images(4)
	check("deuxième : les caravanes", tourne.call() == "Commandes et foire", tourne.call())
	await appuyer(ord.cases[-1].bouton)
	await images(4)
	check("troisième : deux commandes et la foire", mots.call().slice(0, 3) == ["Pas de commande", "Pas de commande", "Foire"] and tourne.call() == "Vendre, acheter", str(mots.call()))
	await appuyer(ord.cases[0].bouton)
	await images(2)
	check("sans commande, un clic dit d'attendre", "Pas de commande" in message(), message())
	var o := passer_commande("bois", 3)
	riche(1000)
	await images(6)
	check("un marchand attend : la case dit quoi, et combien il paie", mots.call()[0] == "Livrer 300 bois" and ord.cases[0].gagne.call() == o.prix and "2 fois le prix" in ord.cases[0].bouton.tooltip_text, "%s\n%s" % [mots.call(), ord.cases[0].bouton.tooltip_text])
	check("la fiche de la halle aussi", "Un marchand cherche 300 bois : encore 5 jours" in textes(c.hud._milieu), textes(c.hud._milieu))
	c.gens.stock.bois = 100
	await images(3)
	await appuyer(ord.cases[0].bouton)
	await images(2)
	check("trop peu de bois : refusé, on dit pourquoi", co.commandes.size() == 1 and "bois" in message(), message())
	riche(1000)
	await images(3)
	await appuyer(ord.cases[0].bouton)
	await images(4)
	check("un clic livre", co.commandes.is_empty() and s_de("bois") == 700 and s_de("or") == 1000 + o.prix and "Commande livrée : 300 bois" in message(), message())
	check("et la case se vide", mots.call()[0] == "Pas de commande", str(mots.call()))
	await appuyer(ord.cases[2].bouton)
	await images(6)
	check("un clic ouvre la foire", co.foire > 0.0 and "La foire est ouverte pour 5 jours" in message(), message())
	check("la fiche le dit", "Foire : ventes × 2, encore 5 jours" in textes(c.hud._milieu), textes(c.hud._milieu))
	while tourne.call() != "Routes et caravanes":
		await appuyer(ord.cases[-1].bouton)
		await images(3)
	check("l'aide d'une vente le dit aussi", ord.cases.any(func(x): return "× 2 par la foire" in x.bouton.tooltip_text), ord.cases[0].bouton.tooltip_text)
	var rects: Array = ord.cases.map(func(x): return x.bouton.get_global_rect())
	check("aucune case n'en cache une autre", range(rects.size()).all(func(i): return range(i).all(func(j): return not rects[i].grow(-2.0).intersects(rects[j].grow(-2.0)))))
	# En haut, l'aide, l'arbre, Gestion.
	check("la bulle des pièces parle des boutiques", "les boutiques" in c.hud._bulle_or.tooltip_text, c.hud._bulle_or.tooltip_text)
	c.commandes.objet = {}
	c.hud.aide.ouvrir()
	await images(3)
	check("l'aide a sa partie sur le commerce", "Livrer à un marchand de passage" in textes(c.hud.aide))
	await touche(KEY_ESCAPE)
	c.gestion.ouvrir("zones")
	await images(20)
	var volet := textes(c.gestion)
	check("Gestion : la zone, ses ventes, et de quoi la tracer", "Zone commerciale : " in volet and "Ventes : " in volet and "Tracer : zone commerciale" in str(c.gestion.detail()), volet)
	check("sa légende a les trois zones", c.gestion.legende()[1].map(func(x): return x[0]).slice(0, 3) == ["Agricole", "Résidentielle", "Commerciale"], str(c.gestion.legende()))
	c.gestion.fermer()
	await images(3)
	for f in [Vector2i(1024, 576), Vector2i(1920, 1080)]:
		root.size = f
		c.commandes.objet = {"genre": "batiment", "n": ha.n}
		await images(6)
		check("à %d × %d, la fiche et les cases de la halle restent dans l'écran" % [f.x, f.y], root.get_visible_rect().encloses(c.hud._milieu.get_global_rect().grow(-2.0)) and ord.cases.all(func(e): return root.get_visible_rect().encloses(e.bouton.get_global_rect().grow(-2.0))), str(c.hud._milieu.get_global_rect()))
	c._parti = true


# --- La sauvegarde --------------------------------------------------------------------------------------------------------

func _etat_commerce() -> Dictionary:
	return {"commandes": co.commandes.map(func(o): return [o.res, o.lots, o.prix, o.place, roundi(o.t)]), "foire": roundi(co.foire), "prochain": roundi(co._prochain), "attente": z.attente.keys().map(func(x): return roundi(z.attente[x])),
		"visiteurs": co.visiteurs.map(func(x): return [x.vers, x.foire, x.plein, x.etat, x.m, x.veut.get("res", ""), (x.pos as Vector2).snapped(Vector2.ONE * 4.0), (x.but as Vector2).snapped(Vector2.ONE)]),
		"zones": z.mailles.values().count("commerciale"), "boutiques": v.batiments.values().filter(func(b): return b.type == "boutique").map(func(b): return [b.n, b.habitant, int(b.membres)]), "clients": co.clients.values(),
		"metiers": g.map(func(p): return z.metier(p) if p.habitant > 0 else ""), "or": s_de("or")}


func _garder() -> void:
	halle()
	quartier(2, 2)
	riche(3000)
	co._prochain = 5000.0
	var o := passer_commande("bois", 2)
	passer_commande("pierre", 4)
	c.avancer(JOUR * 0.5)
	z.lancer("foire")
	attendre(func(): return co.visiteurs.any(func(x): return x.foire and x.etat == "la") and co.visiteurs.any(func(x): return x.etat == "vient"), 400.0)
	c.gens.stock["or"] = 1234
	co.compter()
	var avant := _etat_commerce()
	check("de quoi garder : deux commandes, une foire, des caravanes en route et arrivées", avant.commandes.size() == 2 and avant.foire > 0 and avant.visiteurs.size() == 5 and avant.boutiques.size() == 2 and avant.zones > 50, str(avant).left(400))
	c.enregistrer()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Fichier.chemin))
	check("version du jour", int(d.version) == Fichier.VERSION, str(d.version))
	await ouvrir({"action": "reprendre"})
	_noter()
	_reprendre()
	co.compter()
	var apres := _etat_commerce()
	var faux := avant.keys().filter(func(x): return str(avant[x]) != str(apres[x]))
	check("tout revient", faux.is_empty(), str(faux.map(func(x): return [x, avant[x], apres[x]])))
	check("ceux qui sont en route ont retrouvé leur chemin", co.visiteurs.filter(func(x): return x.etat != "la").all(func(x): return not x.chemin.is_empty()))
	await images(4)
	check("les étals sont là", c.dessin.foire.get_child_count() > 3)
	var n: int = s_de("or")
	o = co.commande_en(0)
	check("la commande se livre encore, et son marchand repart", co.livrer(o) and s_de("or") == n + o.prix and co.visiteurs.filter(func(x): return x.etat == "repart").size() == 1)
	var p = c.gens.personne(v.batiments[avant.boutiques[0][0]].habitant)
	attendre(func(): return p.ordre.get("type", "") == "tenir", 60.0)
	check("le marchand tient toujours sa boutique", c.gens.activite(p).ends_with("sa boutique"), c.gens.activite(p))
	# Une ville d'avant le commerce.
	d.version = 14
	d.village.erase("commerce")
	d.village.zones.attente.erase("foire")
	d.village.zones.zones.erase("commerciale")
	d.village.zones.ouvertes.erase("commerciale")
	var f := FileAccess.open(Fichier.chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	await ouvrir({"action": "reprendre"})
	_noter()
	_reprendre()
	c.avancer(1.0)
	check("une ville d'avant le commerce s'ouvre", v.age == 4 and co.commandes.is_empty() and co.visiteurs.is_empty() and co.foire == 0.0)
	check("sa zone commerciale s'ouvre, sa foire est prête", z.ouvertes.has("commerciale") and z.refuse("foire") == "", z.refuse("foire"))
	check("et un marchand passera", co._prochain > 0.0 and co._prochain <= Age4.COMMANDE_REPIT_J * JOUR)
	c._parti = true
