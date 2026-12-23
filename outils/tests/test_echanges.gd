extends SceneTree
## Étape 6 de 10_PLANETE_ZOOM_CONTINU.md : routes et échanges entre les villes.
##
## Planète de test (graine 90002, niveau 6, dossier vidé au départ).
## 1. Règles seules (planete_echanges.gd) : distance et coût d'une route, refus (même ville,
##    trop loin, déjà reliées, trésorerie), répartition entre villes reliées, argent conservé
##    (ce que paie la ville jouée = ce que reçoivent les autres), ville d'accueil des ménages.
## 2. Parcours : villes A et B fondées ; sur la planète, A → « Relier à une autre ville » → B
##    → « Construire la route » (route dans la fiche, coût en attente pour A, route dessinée) ;
##    B offre (résumé) biens, nourriture, électricité, eau, emplois ; entrée dans A : coût de
##    la route prélevé, B reliée ; ville automatique sans centrale ni château d'eau : le réseau
##    reçoit l'électricité et l'eau de B (contre-épreuve : sans B, rien) ; un jour de budget
##    avec un manque de biens et de nourriture : achats à B, crédit de B égal ; deux départs
##    pour chômage : un ménage promis à B ; retour : crédit et ménage en attente pour B,
##    résumé d'échanges de A ; entrée dans B : crédit encaissé, attente vidée.
##     godot --headless --path . -s res://outils/tests/test_echanges.gd

const Registre := preload("res://bench/planete/planete_registre.gd")
const Echanges := preload("res://bench/planete/planete_echanges.gd")
const Gen := preload("res://bench/planete/planete_gen.gd")
const GRAINE := 90002
const NIV := 6

var ok := 0
var ko := 0
var t := 0.0
var lance := false
var A := Vector3i(-1, -1, -1)
var B := Vector3i(-1, -1, -1)


func check(name: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", name, detail])


func _initialize() -> void:
	load("res://bench/planete/planete_registre.gd").racine = "user://planetes_tests/"   # pas les villes du joueur
	_vider(Registre.dossier(GRAINE, NIV))
	var p = (load("res://bench/planete/planete.tscn") as PackedScene).instantiate()
	root.add_child(p)
	current_scene = p


func _vider(dos: String) -> void:
	var d := DirAccess.open(dos)
	if d == null:
		return
	for f in d.get_files():
		DirAccess.remove_absolute(dos + f)


func _process(dt: float) -> bool:
	t += dt
	if not lance and t > 0.5:
		lance = true
		_suite()
	if t > 900.0:
		print("TEST délai dépassé")
		quit(1)
	return false


func attendre(cond: Callable, n := 20000) -> bool:
	for k in n:
		if cond.call():
			return true
		_zoomer_vers_la_ville()
		await process_frame
	return false


## La caméra ne descend jamais seule : quand une ville se prépare, le « joueur » zoome.
func _zoomer_vers_la_ville() -> void:
	var d = root.get_node_or_null("Descente")
	if d and is_instance_valid(d.planete) and d.etat < 3:
		d.planete._zoom(0.97)


func _jeu_pret(adr: Vector3i) -> bool:
	var g = current_scene
	return g != null and g.name == "GameScene" and g._booted and g._map_type == g.MAP_PLANETE \
		and g._planete.get("face", -1) == adr.x and g._planete.get("x", -1) == adr.y and g._planete.get("y", -1) == adr.z \
		and g._road.count(0) < g._road.size() and not g._loading._active


func _planete_prete() -> bool:
	return current_scene != null and current_scene.name == "Planete" and current_scene.gen != null


func _regles() -> void:
	var gen = Gen.new(GRAINE, NIV)
	var a := Vector3i(4, 10, 10)
	var b := Vector3i(4, 13, 14)
	var d := Echanges.distance_carres(gen, a, b)
	check("distance : entre 3,5 et 5 carrés entre (10,10) et (13,14)", d > 3.5 and d < 5.0, "%.2f" % d)
	check("coût : carré entamé compté", Echanges.cout_route(d) == int(ceil(d)) * Echanges.COUT_CARRE and Echanges.cout_route(2.0) == 2 * Echanges.COUT_CARRE)
	var f := {"graine": GRAINE, "niveau": NIV, "villes": {"4_10_10": {"nom": "A", "argent": 50000}, "4_13_14": {"nom": "B", "argent": 50000}, "4_30_30": {"nom": "C"}}}
	check("refus : même ville", Echanges.refus_route(f, gen, a, a, 99999) != "")
	check("refus : carré sans ville", Echanges.refus_route(f, gen, a, Vector3i(4, 11, 11), 99999) != "")
	check("refus : trop loin", Echanges.refus_route(f, gen, a, Vector3i(4, 30, 30), 9999999).begins_with("Trop loin"))
	check("refus : trésorerie", Echanges.refus_route(f, gen, a, b, 100).begins_with("Trésorerie"))
	check("route possible", Echanges.refus_route(f, gen, a, b, 50000) == "")
	Echanges.ajouter_route(f, gen, a, b)
	check("route notée, coût en attente pour la ville de départ", Echanges.routes(f).size() == 1 and int(f.attente["4_10_10"].routes) == Echanges.cout_route(d))
	check("refus : déjà reliées (dans les deux sens)", Echanges.refus_route(f, gen, b, a, 99999).begins_with("Ces deux"))
	f.villes["4_12_9"] = {"nom": "D"}
	check("refus : route déjà commandée déduite de la trésorerie", Echanges.refus_route(f, gen, a, Vector3i(4, 12, 9), 30000).begins_with("Trésorerie")
		and Echanges.refus_route(f, gen, a, Vector3i(4, 12, 9), 30000 + Echanges.cout_route(Echanges.distance_carres(gen, a, b))) == "")
	check("voisines dans les deux sens", Echanges.voisines(f, "4_10_10") == ["4_13_14"] and Echanges.voisines(f, "4_13_14") == ["4_10_10"])
	var offres := [{"cle": "x", "biens": 100.0, "nourriture": 0.0, "elec": 50, "eau": 0, "emplois": 3.0},
		{"cle": "y", "biens": 300.0, "nourriture": 40.0, "elec": 50, "eau": 10, "emplois": 30.0}]
	var m := Echanges.mois({"biens": 250.0, "nourriture": 100.0, "elec": 70, "eau": 5}, offres)
	var somme := 0.0
	for k in m.credits.keys():
		somme += float(m.credits[k])
	check("répartition : x d'abord, puis y", is_equal_approx(m.q_biens, 250.0) and is_equal_approx(m.q_nourr, 40.0) and is_equal_approx(m.q_elec, 70.0) and is_equal_approx(m.q_eau, 5.0))
	check("argent conservé : payé = crédité", is_equal_approx(somme, m.cout) and is_equal_approx(m.cout, 250 * 0.9 + 40 * 0.4 + 70 * 0.5 + 5 * 0.45), "%.2f / %.2f" % [somme, m.cout])
	check("accueil : la ville aux emplois libres", Echanges.accueil(offres, {}) == "y" and Echanges.accueil(offres, {"y": 20}) == "x")


func _suite() -> void:
	_regles()
	var p = current_scene
	p.nouvelle_planete(GRAINE, NIV)
	for k in 800:
		var d := Vector3(cos(k * 0.29), 0.2 + 0.4 * sin(k * 0.13), sin(k * 0.29)).normalized()
		var c: Vector3i = p.gen.carre_de(d)
		if p.gen.resume_carre(c.x, c.y, c.z).terre < 55.0:
			continue
		if A.x < 0:
			A = c
		elif c != A and Echanges.distance_carres(p.gen, A, c) > 1.5 and Echanges.distance_carres(p.gen, A, c) < 8.0:
			B = c
			break
	check("deux carrés constructibles à moins de 8 carrés", A.x >= 0 and B.x >= 0, "%s %s" % [A, B])
	for c in [A, B]:
		p.choisir(c)
		p._choisir_taille(64)
		p.fonder()
		await attendre(_jeu_pret.bind(c))
		var g0 = current_scene
		await attendre(func(): return Registre.ville(Registre.lire(GRAINE, NIV), c.x, c.y, c.z).size() > 0, 600)
		g0.retour_planete()
		await attendre(_planete_prete)
		p = current_scene
	check("A et B fondées", p.villes().size() == 2)
	# --- Route A → B depuis la planète.
	p.choisir(A)
	check("panneau de A : « Relier à une autre ville »", p._b_relier.visible)
	p.commencer_relier()
	p.choisir(B)
	check("proposition : coût affiché, bouton « Construire »", p._b_route.visible and p._p_texte.text.find("Coût") >= 0, p._p_texte.text)
	var cout := Echanges.cout_route(Echanges.distance_carres(p.gen, A, B))
	check("route construite", p.construire_route())
	var fi := Registre.lire(GRAINE, NIV)
	var ka := Echanges.cle_v(A)
	var kb := Echanges.cle_v(B)
	check("fiche : route A–B, coût en attente pour A", Echanges.reliees(fi, ka, kb) and int(fi.attente[ka].routes) == cout, "%s" % fi.get("attente"))
	check("route dessinée sur la planète", p._nb_routes == 1)
	check("panneau de A : « Reliée à »", p._p_texte.text.find("Reliée à") >= 0)
	p.choisir(A)
	p.commencer_relier()
	p.choisir(B)
	check("refus d'une seconde route A–B", not p._b_route.visible and p._p_texte.text.find("déjà reliées") >= 0)
	p.annuler()
	# Offre de B (résumé figé) : fixée pour le test.
	fi = Registre.lire(GRAINE, NIV)
	fi.villes[kb]["echanges"] = {"biens": 500, "nourriture": 300.0, "elec": 3000, "eau": 3000, "emplois": 50.0}
	Registre.ecrire(fi)
	p.fiche = fi
	# --- Entrée dans A.
	var argent_a := int(fi.villes[ka].argent)
	p.choisir(A)
	p.entrer()
	check("entrer dans A", await attendre(_jeu_pret.bind(A)))
	var g = current_scene
	await attendre(func(): return not g.catchup_last.is_empty(), 3000)
	check("A : coût de la route prélevé (grand livre, travaux)", is_equal_approx(float(g._ledger.month.get("travaux", 0.0)), -float(cout)) and int(g._money) < argent_a - cout + 200,
		"travaux %s, caisse %d (avant %d, route %d)" % [g._ledger.month.get("travaux", 0.0), int(g._money), argent_a, cout])
	check("A : B reliée", g._pl_part.size() == 1 and str(g._pl_part[0].cle) == kb)
	check("fiche : attente de A vidée", not Registre.lire(GRAINE, NIV).get("attente", {}).has(ka))
	# Ville automatique sans centrale ni château d'eau.
	g._diag._auto_city()
	for i in 1500:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	for id in g._bld.keys().duplicate():
		if int(g._bld[id].kind) == g.S_POWER or int(g._bld[id].kind) == g.S_WATER:
			g._remove_building(id)
	g._compute_effects()
	var alim := _alimentes(g)
	check("électricité et eau venues de B", g._pl_imp_pw == 3000 and g._pl_used_pw > 0 and g._pl_used_wa > 0 and alim > 0,
		"offre %d, utilisé %d / %d, bâtiments alimentés %d" % [g._pl_imp_pw, g._pl_used_pw, g._pl_used_wa, alim])
	var garde: Array = g._pl_part
	g._pl_part = []
	g._compute_effects()
	var sans := _alimentes(g)
	check("contre-épreuve : sans B, aucun bâtiment alimenté", sans == 0, "%d" % sans)
	g._pl_part = garde
	g._compute_effects()
	# Un jour de budget avec un manque de biens et de nourriture.
	g._goods = 0
	g._goods_need = 400
	g._food = 0
	g._raw_need = 200
	var m0: float = g._money
	var c0 := float(g._pl_credits.get(kb, 0.0))
	var cv_avant := float(g._ledger.month.get("commerce_villes", 0.0))
	g._day_flows()
	var mlen: float = g._month_len()
	var att: float = 400 * 0.9 + 200 * 0.4 + g._pl_used_pw * 0.5 + g._pl_used_wa * 0.45
	check("achats à B (biens 400, nourriture 200)", is_equal_approx(float(g._pl_flux.q_biens), 400.0) and is_equal_approx(float(g._pl_flux.q_nourr), 200.0), "%s" % g._pl_flux)
	check("commerce entre villes = − achats", absf(g._trade_villes + att) < 0.01, "%.2f / %.2f" % [g._trade_villes, -att])
	check("crédit de B = achats du jour", absf(float(g._pl_credits.get(kb, 0.0)) - c0 - att / mlen) < 0.01)
	check("caisse : mouvement du jour = bilan ÷ mois", absf(g._money - m0 - g._last_net / mlen) < 0.01)
	check("grand livre : ligne « commerce_villes »", absf(float(g._ledger.month.get("commerce_villes", 0.0)) - cv_avant + att / mlen) < 0.01)
	var credit_b := float(g._pl_credits.get(kb, 0.0))
	# Deux départs pour chômage : un ménage (part 0,5) va vers B.
	for k in 6:
		g._citizens._add_household("test")
	var hs: Array = []
	for h in range(g._citizens.hh.n - 1, -1, -1):
		if g._citizens.hh.housed(h):
			hs.append(h)
		if hs.size() >= 2:
			break
	var partis := 0
	for h in hs:   # du dernier au premier : un départ ne déplace pas l'autre ménage
		if g._citizens.leave_city(h, "chomage") > 0:
			partis += 1
	check("deux départs pour chômage → un ménage promis à B", partis == 2 and int(g._pl_migr.get(kb, 0)) == 1, "%d départs, %s" % [partis, g._pl_migr])
	# --- Retour : crédit et ménage en attente pour B.
	g.retour_planete()
	check("retour à la planète", await attendre(_planete_prete))
	p = current_scene
	fi = Registre.lire(GRAINE, NIV)
	var atb: Dictionary = fi.get("attente", {}).get(kb, {})
	check("attente de B : crédit et ménage", absf(float(atb.get("argent", 0.0)) - credit_b) < 0.5 and int(atb.get("menages", 0)) == 1, "%s / %.2f" % [atb, credit_b])
	var ea: Dictionary = fi.villes[ka].get("echanges", {})
	check("résumé de A : ce qu'elle offre", ea.has("biens") and ea.has("elec") and ea.has("emplois"), str(ea))
	p.choisir(B)
	check("panneau de B : ce qui l'attend", p._p_texte.text.find("À son ouverture") >= 0, p._p_texte.text)
	var argent_b := int(fi.villes[kb].argent)
	p.entrer()
	check("entrer dans B", await attendre(_jeu_pret.bind(B)))
	g = current_scene
	await attendre(func(): return not g.catchup_last.is_empty(), 3000)
	var cvb := float(g._ledger.month.get("commerce_villes", 0.0))
	check("B : crédit encaissé (grand livre, commerce entre villes)", absf(cvb - credit_b) < 0.5, "%.2f / %.2f" % [cvb, credit_b])
	check("fiche : attente de B vidée", not Registre.lire(GRAINE, NIV).get("attente", {}).has(kb))
	check("B : A reliée", g._pl_part.size() == 1 and str(g._pl_part[0].cle) == ka)
	print("TEST ECHANGES : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)


func _alimentes(g) -> int:
	var n := 0
	for b in g._bld.values():
		if int(b.kind) < g.S_POWER and int(b.kind) != g.Z_AGRI and bool(b.power):
			n += 1
	return n
