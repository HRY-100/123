extends "res://outils/tests/test_industrie.gd"
## Les contrats de la Bourse : signer, une livraison chaque jour au même prix, le charbon qui remplace un gisement, les
## convois qui repartent pleins, l'écran, la sauvegarde. En six parties, à lancer en même temps :
## godot --headless --path . -s res://outils/tests/test_bourse.gd --
## tableau|signer|livrer|repartir|bourse|rouvrir
## Sans nom : toutes, l'une après l'autre. Écrit dans user://essai_bourse_*.json.

const Contrats := preload("res://bench/ages/contrats.gd")

var ct                     # les contrats


func _tout() -> void:
	var a := OS.get_cmdline_user_args()
	var parties: Array = Array(a) if not a.is_empty() else ["tableau", "signer", "livrer", "repartir", "bourse", "rouvrir"]
	Fichier.chemin = "user://essai_bourse_%s.json" % parties[0]
	Preferences.chemin = "user://essai_bourse_%s.cfg" % parties[0]
	OS.add_logger(journal)
	for p in parties:
		print("--- ", p)
		if p != "tableau":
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
			peuple(9)
			c.gens.arreter(g)
			dits = []
			c.combat.dans = 1e9
			co._prochain = 1e9
		await call("_" + p)
	check("aucune erreur de script", journal.erreurs.is_empty(), str(journal.erreurs).left(300))
	OS.remove_logger(journal)
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


# --- Outils ------------------------------------------------------------------------------------------------

func _revoir() -> void:
	super()
	ct = v.contrats


## Les convois des contrats, ceux d'une matière ou tous.
func convois(res := "") -> Array:
	return co.visiteurs.filter(func(x): return x.livre == res or res == "" and x.livre != "")


## Attend qu'un convoi de cette matière décharge ou reparte plein ; rend les secondes passées.
func attendre_un_convoi(res: String) -> float:
	var n: int = dit("livraison").size() + dit("livraison_refusee").size()
	return attendre(func(): return dit("livraison").size() + dit("livraison_refusee").size() > n and convois(res).any(func(x): return x.etat == "repart"), 600.0)


# --- Le document -------------------------------------------------------------------------------------------

func _tableau() -> void:
	var doc := FileAccess.get_file_as_string(ARBRE)
	check("la fonction est celle du tableau", doc.contains("| V | Bourse | Contrats | Une livraison chaque jour, à prix fixe | Ce que votre terre n'a pas arrive quand même |") and Age5.FORMES.halle.nom == "Bourse")
	check("une fois et demie le prix, comme l'arbre", doc.contains("La matière coûte 1,5 fois son prix") and Age5.CONTRAT_FOIS == 1.5)
	check("le charbon est la matière de l'Âge V", doc.contains("Matières concernées : charbon (V)") and "charbon" in Age5.CONTRATS)
	check("les autres sont celles du marché", Age5.CONTRATS.filter(func(r): return r != "charbon") == Cite.RESSOURCES)
	check("un contrat remplace un gisement", doc.contains("**Un contrat remplace un gisement absent.**") and doc.contains("charbon assuré : un gisement trouvé, ou un contrat signé à la Bourse"))
	check("deux cents par convoi", Contrats.combien() == 200)
	var icones: Dictionary = load("res://bench/ui_fx.gd").ICON_PATHS
	check("chaque matière a son signe", Age5.CONTRATS.all(func(r): return Ordres.SIGNES.has(r) and icones.has(Ordres.signe(r))))
	check("le charbon s'appelle charbon, un ou cent", Village.nom_res("charbon", 1) == "charbon" and Village.nom_res("charbon", 100) == "charbon")
	for r in Dessin.CONTRATS:
		var m := _maille_de(load(Dessin._chemin(Dessin.CONTRATS[r])).instantiate())
		var b := m.get_aabb()
		check("le chargement tient sur le chariot : " + r, b.position.x > -0.66 and b.end.x < 0.66 and b.position.y > 0.55 and b.end.y > 1.2 and b.end.y < 2.2 and b.position.z > -1.8 and b.end.z < 0.95, str(b))


# --- Signer -----------------------------------------------------------------------------------------------------

func _signer() -> void:
	check("sans Bourse, pas de contrat", ct.refuse("pierre") == "Il faut la Bourse" and not ct.signer("pierre") and ct.signes.is_empty(), ct.refuse("pierre"))
	halle()
	riche(1000)
	check("le monument du commerce est la Bourse", v.infos(ha).nom == "Bourse")
	check("nourriture, bois et fer se signent", ["nourriture", "bois", "pierre"].all(func(r): return ct.refuse(r) == ""), str(Age5.CONTRATS.map(ct.refuse)))
	check("le charbon demande les Sciences", not v.sait("5A1") and ct.refuse("charbon") == "Demande : Sciences" and not ct.signer("charbon"), ct.refuse("charbon"))
	check("rien d'autre ne se livre", not ct.signer("or") and not ct.signer("bien") and ct.signes.is_empty())
	check("soixante pièces pour deux cents, quelle que soit la matière", Age5.CONTRATS.all(func(r): return ct.prix(r) == 60 and is_equal_approx(ct.prix(r), 1.5 * 2.0 * v.cite.valeur(r))), str(Age5.CONTRATS.map(ct.prix)))
	v.cite.cours["pierre"] = 3.0
	check("le prix ne suit pas celui du marché", ct.prix("pierre") == 60)
	v.cite.cours["pierre"] = 1.0
	ha.route = false
	check("sans route, la Bourse ne signe rien et dit pourquoi", ct.refuse("pierre").begins_with("La Bourse est inactive : ") and not ct.signer("pierre"), ct.refuse("pierre"))
	ha.route = true
	dits = []
	var vente: int = v.cite.prix_vente("pierre")
	check("un contrat de fer", ct.signer("pierre") and ct.signes == ["pierre"] and ct.signe("pierre") and not ct.signe("bois") and ct.par_jour() == 60)
	check("on le dit, avec son prix", dit("contrat").size() == 1 and "Contrat signé : 200 fer chaque jour, contre 60 pièces." in message(), message())
	check("il ne se signe pas deux fois", ct.refuse("pierre") == "Le contrat est déjà signé" and not ct.signer("pierre") and ct.signes.size() == 1)
	check("signer ne coûte rien", s_de("or") == 1000 and s_de("pierre") == 1000)
	check("signer ne change pas ce que rapporte une vente", v.cite.prix_vente("pierre") == vente and v.cite.prix_vente("bois") == vente)
	# Le charbon.
	var ro = v.royaume
	apprendre(["5A1"])
	ro.charbon.clear()
	check("sans gisement ni contrat, le charbon n'est pas assuré", not ct.assure("charbon"))
	check("les Sciences ouvrent son contrat", ct.refuse("charbon") == "" and ct.signer("charbon"))
	check("un contrat le remplace", ct.assure("charbon") and ct.assure("pierre") and not ct.assure("bois"))
	ct.rompre("charbon")
	check("rompu, il manque de nouveau", not ct.assure("charbon") and ct.signes == ["pierre"])
	ro.charbon.append(c.monde.site + Vector2(80.0, 0.0))
	check("un gisement suffit, sans contrat", ct.assure("charbon"))
	ro.charbon.clear()
	dits = []
	ct.rompre("charbon")
	check("on ne rompt pas ce qui n'est pas signé", dit("contrat").is_empty())
	# Une terre sans charbon l'annonce.
	v.acquis.erase("5A1")
	var alea := RandomNumberGenerator.new()
	var graine: int = c.monde.alea.seed
	for i in 200:
		alea.seed = hash([i, "charbon"])
		if alea.randi() % Age5.CHARBON_SANS == 0:
			c.monde.alea.seed = i
			break
	apprendre(["5A1"])
	c.monde.alea.seed = graine
	check("une terre sans charbon : les Sciences parlent du contrat", ro.charbon.is_empty() and "Pas de charbon sur cette terre : un contrat à la Bourse le remplacera." in message(), message())


# --- Livrer ------------------------------------------------------------------------------------------------------

func _livrer() -> void:
	halle()
	riche(1000)
	dits = []
	ct.signer("pierre")
	c.avancer(1.0)
	check("le premier convoi part dès la signature", convois().size() == 1 and convois("pierre").size() == 1 and convois()[0].etat == "vient")
	var x: Dictionary = convois()[0]
	check("il vient de loin, chargé", x.pos.distance_to(ha.pos) > 60.0 and x.plein, "%.0f m" % x.pos.distance_to(ha.pos))
	check("rien n'est payé en route", s_de("or") == 1000 and s_de("pierre") == 1000)
	await images(3)
	var ch: Array = c.dessin._convois[x.n].chars
	check("ses deux chariots portent du fer", ch.size() == 2 and ch.all(func(o): return o.charge.visible and "AGE05_CHARGE_FER" in o.charge.mesh.resource_path), str(ch.map(func(o): return o.charge.mesh.resource_path)))
	attendre(func(): return x.etat == "la", 600.0)
	check("il s'arrête devant la Bourse", x.etat == "la" and x.pos.distance_to(ha.pos) < 22.0 and x.pos.distance_to(ha.pos) > 6.0, "%.1f" % x.pos.distance_to(ha.pos))
	check("il décharge avant d'être payé", s_de("or") == 1000 and dit("livraison").is_empty())
	c.avancer(8.0 - 1.5)
	check("cela prend huit secondes, pas moins", dit("livraison").is_empty() and x.etat == "la")
	var compte: int = co.benefice()
	c.avancer(2.5)
	check("deux cents fer contre soixante pièces", s_de("pierre") == 1200 and s_de("or") == 940, "%d fer, %d pièces" % [s_de("pierre"), s_de("or")])
	check("le fer livré se vend sans le gain des Réseaux marchands", v.cite.prix_vente("pierre") == floori(20.0 * 0.9 * (1.0 - v.cite.taxe())) and v.cite.prix_vente("pierre") < v.cite.prix_vente("bois"), "%d, bois %d" % [v.cite.prix_vente("pierre"), v.cite.prix_vente("bois")])
	check("les comptes du commerce le savent", co.benefice() == compte - 60, str(co.benefice()))
	check("une seule livraison, bien dite", dit("livraison").size() == 1 and dit("livraison")[0].res == "pierre" and dit("livraison")[0].nb == 200 and dit("livraison")[0]["or"] == 60)
	check("les nombres montent au-dessus de la ville", c.hud._flottants.any(func(f): return f.res == "pierre" and f.combien == 200) and c.hud._flottants.any(func(f): return f.res == "or" and f.combien == -60), str(c.hud._flottants))
	check("il repart à vide", x.etat == "repart" and not x.plein)
	await images(3)
	check("ses chariots sont vides", ch.all(func(o): return not o.charge.visible))
	attendre(func(): return not x in co.visiteurs, 600.0)
	check("puis il quitte la carte", not x in co.visiteurs)
	# Un convoi par jour, ni plus ni moins.
	ct.rompre("pierre")
	co.visiteurs.clear()
	ct._attente.clear()
	riche(1000)
	dits = []
	ct.signer("bois")
	var vus := {}
	for i in roundi(JOUR * 5.0 / 2.0):
		c.avancer(2.0)
		for y in convois():
			vus[y.n] = true
	check("en cinq jours, cinq départs", vus.size() == 5, str(vus.size()))
	attendre(func(): return dit("livraison").size() == 5, 600.0)
	check("cinq livraisons, cinq fois le même prix", s_de("bois") == 2000 and s_de("or") == 700, "%d bois, %d pièces" % [s_de("bois"), s_de("or")])
	# Plusieurs contrats.
	ct.rompre("bois")
	co.visiteurs.clear()
	ct._attente.clear()
	apprendre(["5A1"])
	riche(1000)
	c.gens.stock.charbon = 0
	dits = []
	check("quatre contrats à la fois", Age5.CONTRATS.all(ct.signer) and ct.par_jour() == 240, str(ct.signes))
	c.avancer(1.0)
	check("quatre convois, chacun de son côté", convois().size() == 4 and range(4).all(func(i): return range(i).all(func(j): return convois()[i].pos.distance_to(convois()[j].pos) > 50.0)), str(convois().map(func(y): return y.pos)))
	await images(3)
	var charges: Array = Age5.CONTRATS.map(func(r): return c.dessin._convois[convois(r)[0].n].chars[0].charge.mesh.resource_path.get_file().get_slice(".", 0))
	check("chacun porte sa matière", charges == ["AGE02_CHARGEMENT", "AGE05_CHARGE_BOIS", "AGE05_CHARGE_FER", "AGE05_CHARGE_CHARBON"], str(charges))
	var places := {}
	attendre(func():
		for y in convois():
			if y.etat == "la":
				places[y.livre] = y.pos
		return places.size() == 4, 900.0)
	check("chacun a sa place devant la Bourse", places.size() == 4 and places.keys().all(func(i): return places.keys().all(func(j): return i == j or places[i].distance_to(places[j]) > 3.0)), str(places))
	attendre(func(): return Age5.CONTRATS.all(func(r): return dit("livraison").any(func(e): return e.res == r)), 200.0)
	check("le charbon livré s'accumule", s_de("charbon") >= 200 and s_de("charbon") % 200 == 0, str(s_de("charbon")))
	var faits: int = dit("livraison").size()
	check("tout est compté", s_de("or") == 1000 - 60 * faits, "%d après %d livraisons" % [s_de("or"), faits])


# --- Repartir avec son chargement ----------------------------------------------------------------------------------------

func _repartir() -> void:
	halle()
	riche(1000)
	c.gens.stock["or"] = 59
	dits = []
	ct.signer("pierre")
	attendre_un_convoi("pierre")
	var x: Dictionary = convois()[0]
	check("il manque une pièce : le convoi repart avec son fer", dit("livraison").is_empty() and dit("livraison_refusee").size() == 1 and s_de("pierre") == 1000 and s_de("or") == 59 and x.plein, str(c.gens.stock))
	check("on dit ce qui manque", "Un convoi de fer repart avec son chargement : il manque 1 pièce." in message(), message())
	await images(3)
	check("ses chariots sont encore pleins", c.dessin._convois[x.n].chars.all(func(o): return o.charge.visible))
	check("le contrat tient", ct.signe("pierre"))
	c.gens.stock["or"] = 60
	attendre(func(): return not dit("livraison").is_empty(), 600.0)
	check("le lendemain, avec juste ce qu'il faut, il est payé", s_de("pierre") == 1200 and s_de("or") == 0, str(c.gens.stock))
	# Rompre ne rend pas le gain : le fer se paierait 60 pièces et se revendrait plus cher pendant une foire.
	ct.rompre("pierre")
	co.visiteurs.clear()
	var foire: float = co.foire
	co.foire = 1.0e6
	check("contrat rompu, le fer livré se revend toujours sans gain", v.cite.prix_vente("pierre") + 5 < v.cite.prix_vente("bois") and v.cite.prix_vente("pierre") * 2 < 60, "%d, bois %d" % [v.cite.prix_vente("pierre"), v.cite.prix_vente("bois")])
	co.foire = foire
	c.avancer(JOUR * 4.9)
	check("encore quatre jours après", v.cite.achete("pierre"))
	c.avancer(JOUR * 0.2)
	check("cinq jours après la livraison, le gain revient", not v.cite.achete("pierre") and v.cite.prix_vente("pierre") == v.cite.prix_vente("bois"), "%d, bois %d" % [v.cite.prix_vente("pierre"), v.cite.prix_vente("bois")])
	# La réserve de nourriture.
	ct._attente.clear()
	riche(1000)
	c.gens.stock.nourriture = v.plafond() - 199
	dits = []
	ct.signer("nourriture")
	attendre_un_convoi("nourriture")
	check("la réserve est trop pleine : le convoi repart, rien n'est payé", s_de("nourriture") == v.plafond() - 199 and s_de("or") == 1000 and "la réserve de nourriture est pleine" in message(), message())
	c.gens.stock.nourriture = v.plafond() - 200
	attendre(func(): return not dit("livraison").is_empty(), 600.0)
	check("tout juste la place : il décharge", s_de("nourriture") == v.plafond() and s_de("or") == 940, str(s_de("nourriture")))
	ct.rompre("nourriture")
	# Rompre pendant la route.
	co.visiteurs.clear()
	ct._attente.clear()
	riche(1000)
	dits = []
	ct.signer("bois")
	c.avancer(20.0)
	x = convois()[0]
	ct.rompre("bois")
	check("rompre : le convoi en route fait demi-tour, plein", x.etat == "repart" and x.plein and ct.signes.is_empty() and ct.par_jour() == 0, x.etat)
	check("on le dit", dit("contrat")[-1].signe == false and "Contrat rompu : plus de convois de bois." in message(), message())
	ct.signer("bois")
	c.avancer(2.0)
	check("signer de nouveau n'en fait pas partir un second le même jour", convois().size() == 1 and ct.attente("bois") > 60.0, "%d, %.0f s" % [convois().size(), ct.attente("bois")])
	attendre(func(): return convois("bois").any(func(y): return y.etat == "vient"), 200.0)
	check("le suivant part un jour après le premier", convois("bois").any(func(y): return y.etat == "vient") and absf(ct.attente("bois") - JOUR) < 2.0, "%.0f" % ct.attente("bois"))
	check("rien n'a été payé pour le premier", s_de("or") == 1000 and s_de("bois") == 1000)
	# Sans route.
	ct.rompre("bois")
	co.visiteurs.clear()
	ct._attente.clear()
	dits = []
	ct.signer("bois")
	c.avancer(5.0)
	ha.route = false
	attendre_un_convoi("bois")
	check("sans route, la Bourse ne reçoit rien", dit("livraison").is_empty() and dit("livraison_refusee").size() == 1 and "la Bourse est inactive" in message(), message())
	co.visiteurs.clear()
	c.avancer(JOUR * 1.5)
	check("et plus aucun convoi ne part", convois().is_empty() and ct.signe("bois"))
	ha.route = true
	c.avancer(1.0)
	check("la route refaite, ils reviennent", convois("bois").size() == 1)
	# Plus de Bourse.
	x = convois()[0]
	dits = []
	v.retirer(ha)
	c.avancer(2.0)
	check("plus de Bourse, plus de contrats", ct.signes.is_empty() and dit("contrats_finis").size() == 1 and "La Bourse n'est plus là : les contrats sont rompus." in message(), message())
	check("les convois s'en vont", convois().all(func(y): return y.etat == "repart") and x.plein)
	c.avancer(JOUR * 2.0)
	check("aucun ne revient, et on ne le dit qu'une fois", convois().is_empty() and dit("contrats_finis").size() == 1, str(convois().size()))


# --- L'écran ---------------------------------------------------------------------------------------------------------

func _bourse() -> void:
	var ord = c.hud.ordres
	var mots := func() -> Array: return ord.cases.map(func(x): return x.bouton.text.get_slice("\n \n", 0).strip_edges().replace("\n", " "))
	var tourne := func() -> String: return ord.cases[-1].bouton.text.replace("\n", " ").strip_edges()
	halle()
	riche(1000)
	c.gens.stock.charbon = 0
	await voir(ha.pos, 60.0)
	c.commandes.objet = {"genre": "batiment", "n": ha.n}
	await images(6)
	check("sans contrat, la fiche n'en parle pas", not "Contrat" in textes(c.hud._milieu), textes(c.hud._milieu))
	for n in ["Routes et caravanes", "Commandes et foire", "Contrats de livraison"]:
		check("la case suivante mène à : " + n, tourne.call() == n, tourne.call())
		if n == "Contrats de livraison":
			check("la foire est restée avec les commandes", ord.cases.any(func(x): return x.code == "foire"), str(mots.call()))
		await appuyer(ord.cases[-1].bouton)
		await images(4)
	check("quatrième page : quatre contrats", mots.call().slice(0, 4) == ["Contrat 200 nourriture", "Contrat 200 bois", "Contrat 200 fer", "Contrat 200 charbon"] and tourne.call() == "Vendre, acheter", str(mots.call()))
	check("chacun montre son prix", ord.cases.slice(0, 4).all(func(x): return x.prix.call() == {"or": 60}))
	var fer: Dictionary = ord.cases[2]
	check("l'aide dit tout ce qu'il faut savoir", ["Contrat de fer\n", "200 chaque jour, contre 60 pièces", "1,5 fois le prix normal", "Le premier part dès la signature"].all(func(x): return x in fer.bouton.tooltip_text), fer.bouton.tooltip_text)
	check("le charbon attend les Sciences", ord.cases[3].etat.call() == "verrou" and "Demande : Sciences" in ord.cases[3].bouton.tooltip_text, ord.cases[3].bouton.tooltip_text)
	await appuyer(ord.cases[3].bouton)
	await images(3)
	check("un clic le dit aussi", ct.signes.is_empty() and "Demande : Sciences." in message(), message())
	await appuyer(fer.bouton)
	await images(4)
	check("un clic signe", ct.signes == ["pierre"] and "Contrat signé : 200 fer" in message(), message())
	check("la case reste enfoncée, les autres non", ord.cases.slice(0, 4).map(func(x): return x.bouton.button_pressed) == [false, false, true, false])
	check("la fiche de la Bourse le dit", "Contrat : fer\n200 par jour, 60 pièces" in textes(c.hud._milieu), textes(c.hud._milieu))
	check("elle est encore à sa page", mots.call().slice(0, 4).all(func(x): return x.begins_with("Contrat")), str(mots.call()))
	c.avancer(1.0)
	await images(3)
	check("son aide dit où en est le convoi", ", signé\n" in fer.bouton.tooltip_text and "Un convoi est en route." in fer.bouton.tooltip_text and "Un clic rompt le contrat" in fer.bouton.tooltip_text, fer.bouton.tooltip_text)
	ct.signer("bois")
	await images(4)
	var fiche := textes(c.hud._milieu)
	check("la fiche de la Bourse les compte", "Contrats : fer, bois\n200 de chaque par jour, 120 pièces" in fiche, fiche)
	attendre(func(): return convois("pierre").any(func(x): return x.etat == "la"), 600.0)
	await images(3)
	check("puis qu'il décharge", "Un convoi décharge devant la Bourse." in fer.bouton.tooltip_text, fer.bouton.tooltip_text)
	attendre(func(): return convois("pierre").all(func(x): return x.etat == "repart"), 60.0)
	co.visiteurs.clear()
	ct._attente["pierre"] = 50.0
	await images(3)
	check("puis quand vient le prochain", "Le prochain convoi part dans moins d'un jour." in fer.bouton.tooltip_text, fer.bouton.tooltip_text)
	await appuyer(fer.bouton)
	await images(4)
	check("un second clic rompt", ct.signes == ["bois"] and "Contrat rompu" in message() and not fer.bouton.button_pressed, message())
	apprendre(["5A1"])
	v.royaume.charbon.assign([c.monde.site + Vector2(90.0, 0.0), c.monde.site + Vector2(0.0, 90.0)])
	await images(4)
	check("avec les Sciences, le charbon se signe", ord.cases[3].etat.call() == "" and "Il compte partout comme un gisement ; votre terre en a déjà 2." in ord.cases[3].bouton.tooltip_text, ord.cases[3].bouton.tooltip_text)
	v.royaume.charbon.clear()
	await images(3)
	check("sans gisement, l'aide n'en compte pas", "Il compte partout comme un gisement. " in ord.cases[3].bouton.tooltip_text, ord.cases[3].bouton.tooltip_text)
	var rects: Array = ord.cases.map(func(x): return x.bouton.get_global_rect())
	check("aucune case n'en cache une autre", range(rects.size()).all(func(i): return range(i).all(func(j): return not rects[i].grow(-2.0).intersects(rects[j].grow(-2.0)))))
	for f in [Vector2i(1024, 576), Vector2i(1920, 1080)]:
		root.size = f
		await images(6)
		check("à %d × %d, la fiche et les cases restent dans l'écran" % [f.x, f.y], root.get_visible_rect().encloses(c.hud._milieu.get_global_rect().grow(-2.0)) and ord.cases.all(func(e): return root.get_visible_rect().encloses(e.bouton.get_global_rect().grow(-2.0))))
	# L'aide, Gestion, les textes du passage.
	c.commandes.objet = {}
	c.hud.aide.ouvrir()
	await images(3)
	check("l'aide a sa partie sur les contrats", "Les contrats de la Bourse" in textes(c.hud.aide) and "un second clic rompt le contrat" in textes(c.hud.aide))
	await touche(KEY_ESCAPE)
	c.gestion.ouvrir("bois")
	await images(20)
	check("Gestion, le bois : ce que le contrat apporte", "Un contrat en apporte 200 chaque jour, contre 60 pièces." in textes(c.gestion), textes(c.gestion).left(700))
	check("pas de charbon, pas de compteur", c.gestion.reserves().all(func(x): return x[0] != "charbon"))
	c.gestion.choisir("pierre")
	await images(12)
	check("le fer n'a plus de contrat : rien n'en est dit", not "Un contrat en apporte" in textes(c.gestion))
	c.gestion.choisir("logement")
	await images(12)
	check("Gestion, la ville : ce que les contrats coûtent", "Les contrats de la Bourse coûtent 60 pièces par jour." in textes(c.gestion), textes(c.gestion).left(700))
	c.gens.stock.charbon = 400
	var l: Array = c.gestion.reserves().filter(func(x): return x[0] == "charbon")
	check("du charbon livré : il a son compteur", l.size() == 1 and l[0][1] == "400" and "mines de l'Âge VI" in l[0][2], str(l))
	l[0][3].call()
	await images(6)
	check("un clic dessus mène à la Bourse", c.gestion.objet == ha.n and "Bourse" in textes(c.gestion), str(c.gestion.objet))
	c.gestion.fermer()
	await images(3)
	check("le passage à l'Âge V annonce les contrats", load("res://bench/ages/passage.gd")._vers_la_renaissance(v, g).any(func(x): return x[1] == "La Bourse" and "contrats : une livraison chaque jour, à prix fixe" in x[2]))
	check("les Sciences disent quoi faire sans charbon", "un contrat à la Bourse le remplace" in v.note("5A1"), v.note("5A1"))
	c._parti = true


# --- La sauvegarde --------------------------------------------------------------------------------------------------------

func _etat_des_contrats() -> Dictionary:
	return {"signes": ct.signes, "attente": Age5.CONTRATS.map(func(r): return roundi(ct.attente(r))), "sans_gain": Age5.CONTRATS.map(func(r): return v.cite.achete(r)), "stock": c.gens.stock,
		"convois": convois().map(func(x): return [x.livre, x.plein, x.etat, x.foire, (x.pos as Vector2).snapped(Vector2.ONE * 4.0), (x.but as Vector2).snapped(Vector2.ONE)])}


func _rouvrir() -> void:
	halle()
	apprendre(["5A1"])
	riche(1000)
	c.gens.stock.charbon = 0
	ct.signer("charbon")
	attendre(func(): return s_de("charbon") == 200, 600.0)
	ct.signer("pierre")
	c.avancer(12.0)
	var avant := _etat_des_contrats()
	check("de quoi garder : deux contrats, un convoi qui vient, un autre qui s'en va, du charbon", ct.signes == ["charbon", "pierre"] and avant.convois.any(func(x): return x[2] == "vient" and x[1]) and avant.convois.any(func(x): return x[2] == "repart" and not x[1]), str(avant.convois))
	c.enregistrer()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Fichier.chemin))
	check("version du jour", int(d.version) == Fichier.VERSION and Fichier.VERSION >= 23, str(d.version))
	await ouvrir({"action": "reprendre"})
	_noter()
	_tenir()
	_revoir()
	co._prochain = 1e9
	var apres := _etat_des_contrats()
	var faux := avant.keys().filter(func(x): return str(avant[x]) != str(apres[x]))
	check("tout revient", faux.is_empty(), str(faux.map(func(x): return [x, avant[x], apres[x]])).left(900))
	var n: int = s_de("pierre")
	attendre(func(): return s_de("pierre") > n, 600.0)
	check("les livraisons continuent", s_de("pierre") == n + 200, "%d puis %d" % [n, s_de("pierre")])
	# Une ville d'avant les contrats, avec un marchand de passage.
	ct.rompre("charbon")
	ct.rompre("pierre")
	co.visiteurs.clear()
	co._venir(0.0, "", {"res": "bois", "lots": 2, "prix": v.cite.prix_commande("bois", 2)})
	c.avancer(3.0)
	c.enregistrer()
	d = JSON.parse_string(FileAccess.get_file_as_string(Fichier.chemin))
	d.version = 19
	d.village.erase("contrats")
	d.stock.erase("charbon")
	for x in d.village.commerce.visiteurs:
		x.erase("livre")
	var f := FileAccess.open(Fichier.chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	await ouvrir({"action": "reprendre"})
	_noter()
	_tenir()
	_revoir()
	co._prochain = 1e9
	c.avancer(1.0)
	check("une ville d'avant les contrats s'ouvre", v.age == 5 and ct.signes.is_empty() and s_de("charbon") == 0 and co.visiteurs.size() == 1 and co.visiteurs[0].livre == "", str(co.visiteurs))
	attendre(func(): return not co.commandes.is_empty(), 600.0)
	check("son marchand arrive et dit ce qu'il cherche", co.commandes.size() == 1 and co.commandes[0].res == "bois")
	check("on y signe aussitôt", ct.signer("pierre"))
	c._parti = true
