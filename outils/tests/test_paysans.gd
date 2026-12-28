extends "res://outils/tests/test_industrie.gd"
## Les paysans en trop de l'Âge V : quand moins de fermes suffisent à nourrir la ville, une famille par jour quitte les
## champs et déménage dans la zone la plus récente. En cinq parties, à lancer en même temps :
## godot --headless --path . -s res://outils/tests/test_paysans.gd --
## calcul|depart|retenus|annonces|suite
## Sans nom : toutes, l'une après l'autre. Écrit dans user://essai_paysans_*.json.

var fermes: Array          # les maisons des paysans
var logis: Array           # celles du quartier


func _tout() -> void:
	var a := OS.get_cmdline_user_args()
	var parties: Array = Array(a) if not a.is_empty() else ["calcul", "depart", "retenus", "annonces", "suite"]
	Fichier.chemin = "user://essai_paysans_%s.json" % parties[0]
	Preferences.chemin = "user://essai_paysans_%s.cfg" % parties[0]
	OS.add_logger(journal)
	for p in parties:
		print("--- ", p)
		await _nouveau()
		await _passe()
		await _cite()
		z = v.zones
		apprendre(["3A1", "3A4", "3D4"])
		await _ville()
		_tenir()
		await renaitre()
		_tenir()
		_revoir()
		c.combat.dans = 1e9
		co._prochain = 1e9
		await call("_" + p)
	check("aucune erreur de script", journal.erreurs.is_empty(), str(journal.erreurs).left(300))
	OS.remove_logger(journal)
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


# --- Outils ------------------------------------------------------------------------------------------------

## Tant de fermes et de maisons habitées, et tant de fabriques vides, chaque sorte le long de sa rue. Rien d'autre ne pousse.
func campagne(nf: int, nm: int, vides: int) -> void:
	manufacture()
	peuple(nf + nm + 4)
	c.gens.arreter(g)
	z._pousse = -1.0e9
	z._partent = -1.0e9
	fermes = loger(g.slice(0, nf), "agricole", zone("agricole", nf))
	logis = loger(g.slice(nf, nf + nm), "residentielle", zone("residentielle", nm + 1))
	zone("industrielle", vides + 2)
	batir_zone("industrielle", vides)
	c.gens.stock.merge({"bois": 50000, "pierre": 50000}, true)
	z.recoltes = [0.0]
	dits = []


## Les récoltes de deux jours entiers, chacune de quoi nourrir tant d'habitants.
func moissons(n: float) -> void:
	z.recoltes = [n * Age3.REPAS, n * Age3.REPAS, 0.0]


func partis_des_champs() -> Array:
	return dit("demenage")


# --- Les comptes -------------------------------------------------------------------------------------------

func _calcul() -> void:
	var doc := FileAccess.get_file_as_string(ARBRE)
	check("la règle est celle de l'arbre", doc.contains("Les paysans en trop partent travailler dans la zone la plus récente, et déménagent si besoin."))
	check("une famille par jour, après deux jours de récoltes, dès les boutiques", Age5.PARTENT_J == 1.0 and Age5.RECOLTES_J == 2 and Age5.PARTENT_ZONE == 4)
	campagne(3, 4, 2)
	check("trois fermes, quatre maisons, deux fabriques vides", fermes.size() == 3 and logis.size() == 4 and z.vides("industrielle").size() == 2 and z._habites("agricole").size() == 3 and z._habites("residentielle").size() == 4, "%d %d %d %s" % [fermes.size(), z._habites("residentielle").size(), z.vides("industrielle").size(), g.map(func(p): return [p.habitant, p.etat, p.ordre.get("type", "")])])
	# Les récoltes, jour par jour.
	z._midi = 0.0
	z.recoltes = [100.0]
	check("le premier jour, on ne sait pas encore", z.nourris() == -1)
	z._compter_les_jours(JOUR)
	z.recoltes[-1] = 200.0
	z._compter_les_jours(JOUR - 1.0)
	check("ni le deuxième", z.nourris() == -1 and z.recoltes == [100.0, 200.0], str(z.recoltes))
	z._compter_les_jours(1.0)
	z.recoltes[-1] = 9000.0
	check("puis la moyenne des deux jours entiers, sans celui-ci", z.nourris() == 30, "%d %s" % [z.nourris(), z.recoltes])
	z._compter_les_jours(JOUR)
	check("le plus ancien s'oublie", z.recoltes == [200.0, 9000.0, 0.0], str(z.recoltes))
	# Ce qui compte : ce que le paysan rapporte, moins votre part.
	z.relever()
	z.recoltes = [0.0]
	var p = c.gens.personne(fermes[0].habitant)
	p.porte = "grain"
	p.charge = 40
	z.part = 30
	v.moulin = true
	z.livrer(p)
	v.moulin = false
	check("votre part ne nourrit personne d'autre, et le moulin compte", is_equal_approx(z.recoltes[0], 40.0 * Age4.MOULIN * 0.7), str(z.recoltes))
	z.part = Age3.PART
	p.charge = 0
	# Une ferme pour deux maisons, trois avec la Rotation des cultures.
	var la: Dictionary = z.vides("industrielle")[0]
	v.acquis.erase("5A4")
	moissons(100000.0)
	check("sans la Rotation des cultures, deux fermes ne suffisent pas à cinq maisons", not v.sait("5A4") and not z.en_trop(la))
	apprendre(["5A4"])
	check("avec elle, si", z.en_trop(la))
	var habitant: int = fermes[2].habitant
	fermes[2].habitant = 0
	fermes[2].membres = 0.0
	check("une seule, non", not z.en_trop(la))
	fermes[2].habitant = habitant
	fermes[2].membres = 1.0
	# Et des récoltes pour toutes les familles au complet.
	var pleines: int = [fermes, logis].reduce(func(n, l): return n + l.reduce(func(m, b): return m + z.famille_max(b), 0), 0)
	check("on compte les familles au complet", z.bouches() == pleines and pleines > 40, "%d %d" % [z.bouches(), pleines])
	var faut: float = pleines - z.famille_max(fermes[0]) + z.famille_max(la)
	moissons(ceilf(faut * 1.5) + 1.0)
	check("les récoltes de deux fermes les nourrissent : la troisième est de trop", z.en_trop(la), "%d pour %.0f" % [z.nourris(), faut])
	moissons(floorf(faut * 1.5) - 2.0)
	check("un peu moins, et personne ne part", not z.en_trop(la), "%d pour %.0f" % [z.nourris(), faut])


# --- Une famille par jour ------------------------------------------------------------------------------------

func _depart() -> void:
	campagne(6, 1, 4)
	apprendre(["5A4"])
	z._partent = 0.0
	z._midi = 0.0
	c.avancer(JOUR * 2.0 - 6.0)
	check("les deux premiers jours, on compte les récoltes", partis_des_champs().is_empty() and z.retient() == "Les récoltes se comptent encore", z.retient())
	attendre(func(): return not partis_des_champs().is_empty(), JOUR * 3.0)
	check("puis une famille part d'elle-même", partis_des_champs().size() == 1, "%d ; %s ; %d nourris pour %d" % [partis_des_champs().size(), z.retient(), z.nourris(), z.bouches()])
	if partis_des_champs().is_empty():
		return
	var d: Dictionary = partis_des_champs()[0]
	check("d'une ferme vers une fabrique", d.de in fermes and d.b.type == "fabrique" and d.p.habitant == d.b.n and d.b.habitant == d.p.n)
	check("toute la famille suit", d.b.membres >= 1.0 and d.de.membres == 0.0 and d.de.habitant == 0, "%.2f" % d.b.membres)
	check("la ferme reste, vide, avec son champ", v.batiments.has(d.de.n) and v.batiments.has(d.de.champ) and z.vides("agricole") == [d.de])
	attendre(func(): return au_travail(d.b) >= 1, 200.0)
	check("l'ancien paysan tient sa fabrique", z.metier(d.p) == Age5.MAITRE[int(d.p.femme)] and au_travail(d.b) >= 1, z.metier(d.p))
	c.dessin.montrer(0.1)
	await images(3)
	check("il a changé de vêtements", c.dessin.habit(d.p) == "citadin" and c.dessin._figures[d.p.n].habit == "citadin")
	var faim := 0
	for _k in 6:
		c.avancer(JOUR * 0.5)
		faim += v.batiments.values().filter(func(b): return Age3.LOGIS.has(b.type) and b.habitant > 0 and b.nourri < 0.5).size()
	check("personne n'a faim ensuite", faim == 0, str(faim))
	# Tant qu'il y a des fermes de trop, une famille chaque jour, jusqu'à la dernière ferme utile.
	var departs := []
	var n: int = partis_des_champs().size()
	z._partent = 0.0
	for k in 8 * int(JOUR):
		moissons(100000.0)
		c.avancer(0.5)
		if partis_des_champs().size() > n:
			n += 1
			departs.append(k * 0.5)
	check("s'il y en a d'autres, une chaque jour", departs.size() >= 1 and absf(departs[0] - JOUR) < 4.0 and range(1, departs.size()).all(func(k): return departs[k] - departs[k - 1] > JOUR - 1.0 and departs[k] - departs[k - 1] < JOUR + 25.0), str(departs))   # chacun rentre d'abord sa récolte
	var reste: int = z._habites("agricole").size()
	var autres: int = z._habites("residentielle").size() + z._habites("industrielle").size()
	check("il reste une ferme pour trois maisons ou fabriques", reste >= 1 and reste * Age5.FERME_POUR >= autres, "%d fermes, %d autres ; %s" % [reste, autres, z.retient()])


# --- Ce qui les retient ----------------------------------------------------------------------------------------

func _retenus() -> void:
	campagne(6, 2, 2)
	apprendre(["5A4"])
	z.relever()
	moissons(100000.0)
	check("tout est réuni : l'un d'eux peut partir", z.retient() == "", z.retient())
	# La zone la plus récente.
	check("la plus récente est la zone industrielle", z.recente() == "industrielle")
	z.ouvertes.erase("industrielle")
	z.ouvertes["commerciale"] = true
	check("avant elle, la zone commerciale", z.recente() == "commerciale" and z.retient() == "Aucun bâtiment vide : zone commerciale", z.retient())
	z.ouvertes.erase("commerciale")
	check("jamais une zone de l'Âge III", z.recente() == "" and z.retient() == "Aucune zone plus récente n'est ouverte" and not z.liberer(), z.retient())
	z.ouvertes["industrielle"] = true
	z.ouvertes["commerciale"] = true
	# Le marché, la crise, les matières, la place.
	var marches: Array = z._marches
	z._marches = []
	check("sans marché, personne ne part", z.retient() == "Il faut un marché en service" and not z.liberer(), z.retient())
	z._marches = marches
	v.crise.genre = "recolte"
	check("ni pendant une crise", v.crise.en_cours() and z.retient() == "Pas pendant une crise" and not z.liberer(), z.retient())
	v.crise.genre = ""
	c.gens.stock.pierre = 0
	check("ni vers des fabriques sans matières", z.retient() == "Les fabriques manquent de matières" and not z.liberer(), z.retient())
	c.gens.stock.pierre = 50000
	var la: Array = z._attendent("industrielle")
	la[0].fini = false
	la[1].fini = false
	z.perimer()
	check("ni vers un chantier", z.retient() == "Aucun bâtiment vide : zone industrielle" and not z.liberer(), z.retient())
	la[0].fini = true
	z.perimer()
	moissons(20.0)
	check("ni quand la ville a besoin de toutes ses fermes", z.retient() == "Aucune ferme n'est de trop" and not z.liberer(), z.retient())
	check("personne n'a bougé", partis_des_champs().is_empty() and fermes.all(func(b): return b.habitant > 0))
	# Qui part : le plus près, les mains vides, et qui n'aide pas ailleurs.
	moissons(100000.0)
	var rang := fermes.duplicate()
	rang.sort_custom(func(a, b): return a.pos.distance_squared_to(la[0].pos) < b.pos.distance_squared_to(la[0].pos))
	var qui: Array = rang.map(func(b): return c.gens.personne(b.habitant))
	for p in qui:
		p.charge = 0
	for p in qui:
		p.charge = 1
	check("un citadin ne quitte pas sa maison pour une fabrique", not z.liberer() and logis.all(func(b): return b.habitant > 0))
	for p in qui:
		p.charge = 0
	qui[0].charge = 10
	qui[1].prete = 50.0
	check("le plus près part, mais pas les bras chargés ni pendant un coup de main", z.liberer() and partis_des_champs().size() == 1 and partis_des_champs()[0].p == qui[2], str(partis_des_champs().map(func(d): return qui.find(d.p))))
	check("la fabrique n'attend plus personne", z._attendent("industrielle").is_empty())
	qui[0].charge = 0
	qui[1].prete = 0.0
	# Hors d'atteinte.
	la[1].fini = true
	z.perimer()
	var m: Vector2i = c.monde.maille(z.porte(la[1]))
	var ici: int = m.y * c.monde._cotes + m.x
	var terre: int = c.monde._zone[ici]
	c.monde._zone[ici] = c.monde._cotes * c.monde._cotes - 1
	check("personne ne traverse l'eau", z.retient() == "" and not z.liberer() and partis_des_champs().size() == 1)
	c.monde._zone[ici] = terre
	# À l'Âge IV, on reste aux champs.
	zone("commerciale", 2)
	batir_zone("commerciale", 1)
	z._partent = JOUR
	v.age = 4
	for _k in 60:
		moissons(100000.0)
		c.avancer(0.5)
	check("à l'Âge IV, personne ne part seul, même pour une boutique vide", z.recente() == "commerciale" and z.retient() == "" and partis_des_champs().size() == 1, z.retient())
	v.age = 5
	moissons(100000.0)
	attendre(func(): return partis_des_champs().size() == 2, 30.0)
	check("à l'Âge V, si", partis_des_champs().size() == 2, z.retient())
	# Une boutique, quand il n'y a pas encore de fabriques.
	z.ouvertes.erase("industrielle")
	peindre("commerciale", logis[0].pos, 60.0)
	batir_zone("commerciale", 1)
	z._partent = -1.0e9
	moissons(100000.0)
	check("sans zone industrielle, il va tenir une boutique", z.liberer() and partis_des_champs()[-1].b.type == "boutique", z.retient())


# --- Ce que le joueur en voit ------------------------------------------------------------------------------------

func _annonces() -> void:
	campagne(3, 1, 1)
	apprendre(["5A4"])
	z.relever()
	c.hud.aide.ouvrir()
	await images(3)
	check("l'aide le dit", "À l'Âge V, des fermes de trop" in textes(c.hud.aide) and "déménage seule dans une fabrique vide" in textes(c.hud.aide))
	c.hud.aide.fermer()
	z.recoltes = [0.0]
	c.gestion.ouvrir("zones")
	await images(4)
	check("Gestion n'invente pas de récoltes", not "Les récoltes nourrissent" in textes(c.gestion))
	c.gestion.fermer()
	moissons(300.0)
	c.gestion.ouvrir("zones")
	await images(4)
	check("Gestion, la ville : combien les récoltes nourrissent, et combien vous serez", "Les récoltes nourrissent 300 habitants ; il en faudra pour %d quand toutes les familles seront au complet." % z.bouches() in textes(c.gestion), textes(c.gestion).left(900))
	c.gestion.fermer()
	for p in g:
		p.charge = 0
	check("il part", z.liberer(), z.retient())
	await images(3)
	var p = partis_des_champs()[0].p
	check("un message le dit", "%s et sa famille quittent les champs pour une fabrique." % p.nom in message() and "Moins de fermes suffisent" in message(), message())
	c.commandes.choisir([p])
	await images(4)
	check("sa fiche dit son nouveau métier dès qu'il y est", attendre(func(): return z.metier(p) == Age5.MAITRE[int(p.femme)], 200.0) < 200.0, z.metier(p))
	check("il ne se dirige toujours pas", not p.obeit())


# --- Sauver, reprendre --------------------------------------------------------------------------------------------

func _suite() -> void:
	campagne(3, 1, 2)
	apprendre(["5A4"])
	z.relever()
	for p in g:
		p.charge = 0
	moissons(300.0)
	z.liberer()
	z._partent = 40.0
	z._midi = 33.0
	var d: Dictionary = partis_des_champs()[0]
	var etat := func() -> Array: return [z.recoltes, roundi(z._midi), roundi(z._partent), c.gens.personne(d.p.n).habitant, v.batiments[d.b.n].habitant, v.batiments[d.de.n].habitant, int(v.batiments[d.b.n].membres)]
	var avant: String = str(etat.call())
	c.enregistrer()
	await ouvrir({"action": "reprendre"})
	_noter()
	_tenir()
	_revoir()
	check("tout revient : les récoltes, l'heure du prochain départ, la famille dans sa fabrique", str(etat.call()) == avant, "%s puis %s" % [avant, etat.call()])
	z._pousse = -1.0e9
	co._prochain = 1e9
	c.combat.dans = 1e9
	var dt: float = attendre(func(): return z.vides("agricole").size() == 2, JOUR)
	check("le suivant part à l'heure prévue", absf(dt - (JOUR - 40.0)) < 8.0, "%.0f s ; %s" % [dt, z.retient()])
	# Une ville d'avant.
	c.enregistrer()
	var lu: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Fichier.chemin))
	for k in ["recoltes", "midi", "partent"]:
		lu.village.zones.erase(k)
	var f := FileAccess.open(Fichier.chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify(lu))
	f.close()
	await ouvrir({"action": "reprendre"})
	_noter()
	_tenir()
	_revoir()
	c.avancer(2.0)
	check("une ville d'avant s'ouvre, et compte ses récoltes depuis ce jour", v.age == 5 and z.recoltes.size() == 1 and z.retient() in ["Les récoltes se comptent encore", "Aucun bâtiment vide : zone industrielle"], z.retient())
	c._parti = true
