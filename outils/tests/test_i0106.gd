extends SceneTree
## Intervention I-01-06 : grand livre (T-GOV-06, INV-05).
## godot --headless --path . -s res://outils/tests/test_i0106.gd
## Doit finir par « TEST i0106 : N réussis, 0 échecs ».
const VilleRef = preload("res://outils/tests/ville_ref.gd")
const Inv = preload("res://outils/tests/invariants.gd")

var g
var L
var t := 0.0
var step := 0
var ok := 0
var ko := 0


func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)


func check(name: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", name, detail])


func frames(n: int) -> void:
	for k in n:
		await process_frame


func cat(c: String) -> float:
	return float(L.month.get(c, 0.0))


func _run() -> void:
	await VilleRef.build(g)
	await frames(30)
	g._set_speed(0.0)
	g._clock.flush()
	L = g._ledger
	check("grand livre présent, ouvert, INV-05 vrai", L != null and L.game == g and Inv.inv05(g).is_empty(), "(écart %.6f)" % (L.ecart() if L else 0.0))

	# --- Σ écritures = variation du solde, chaque jour (critère d'acceptation) ---
	var jours := 0
	var pire := 0.0
	var fins := 0
	var h0: int = L.history.size()
	var b0: int = int(g._ev.total.get("budget", 0))
	var parts_ok := true
	var mois_ok := true
	var somme_mois: float = L.total_of(L.month)   # écrit dans le mois en cours jusqu'ici
	var echecs := []
	for k in 45:
		var m0: float = g._money
		var c0: float = L.cumul
		var tot0: float = L.total_of(L.month)
		var hist0: int = L.history.size()
		g._clock.run_days(1)
		var dm: float = g._money - m0
		var dc: float = L.cumul - c0
		pire = maxf(pire, absf(dm - dc))
		jours += 1
		var apres: float = L.total_of(L.month)
		if L.history.size() > hist0:
			fins += 1
			# mois clos = écritures depuis la clôture précédente, journée de clôture comprise
			# (hors ce qui a été écrit après la clôture ce jour-là, déjà dans le nouveau mois)
			var clos_t: float = L.total_of(L.history.back().ecritures)
			if absf(clos_t - (somme_mois + dc - apres)) > 1e-6 * maxf(1.0, absf(clos_t)):
				mois_ok = false
				print("  mois clos %.4f, attendu %.4f" % [clos_t, somme_mois + dc - apres])
			somme_mois = apres
		else:
			if absf((apres - tot0) - dc) > 1e-6 * maxf(1.0, absf(dc)):
				parts_ok = false
			somme_mois = apres
		echecs.append_array(Inv.check_all(g))
	check("chaque jour : variation du solde = somme des écritures (%d jours)" % jours, pire < 1e-6, "(écart maximal %.9f €)" % pire)
	check("chaque jour : les catégories font le total du jour", parts_ok)
	check("clôture : un mois clos par fin de mois, événement « budget » publié", fins >= 1 and L.history.size() == h0 + fins and int(g._ev.total.get("budget", 0)) == b0 + fins, "(%d fins de mois)" % fins)
	check("clôture : le mois clos reprend les écritures du mois", mois_ok)
	var clos: Dictionary = L.history.back().ecritures if not L.history.is_empty() else {}
	check("mois clos : impôts des ménages et des entreprises positifs, services négatifs",
		float(clos.get("impots_menages", 0.0)) > 0.0 and float(clos.get("impots_entreprises", 0.0)) > 0.0 and float(clos.get("services", 0.0)) < 0.0, str(clos))
	check("invariants actifs (dont INV-05) sur %d jours" % jours, echecs.is_empty(), str(echecs.slice(0, 5)))

	# --- Chaque écrivain passe par le grand livre, dans sa catégorie ---
	L.post("ajustement", 1000.0 - g._money)
	var tr: float = cat("travaux")
	check("_pay refuse une dépense non couverte", not g._pay(5000, "essai") and g._money == 1000.0 and cat("travaux") == tr)
	check("_pay : dépense écrite en travaux", g._pay(300, "essai") and g._money == 700.0 and is_equal_approx(cat("travaux"), tr - 300.0))
	var em: float = cat("emprunts")
	var nl: int = g._loans.size()
	g._take_loan()
	check("emprunt : recette en emprunts", g._loans.size() == nl + 1 and is_equal_approx(cat("emprunts"), em + g.LOAN_AMOUNT) and is_equal_approx(g._money, 700.0 + g.LOAN_AMOUNT))
	var rc: float = cat("recompenses")
	g._reward(250, "essai")
	check("récompense : recette en récompenses", is_equal_approx(cat("recompenses"), rc + 250.0))
	var de: float = cat("decisions")
	var mi = g._missions
	mi._dilemma = {"title": "Essai", "a": ["Payer l'essai", {"money": -120}], "b": ["Ne rien faire", {}]}
	mi._choose(0)
	g._set_speed(0.0)
	check("dilemme coûteux : dépense en décisions", is_equal_approx(cat("decisions"), de - 120.0))
	var si: float = cat("sinistres")
	var m1: float = g._money
	g._dispatch._theft_loss({"cell": 0, "bld": -1})
	check("cambriolage (secours) : perte en sinistres", cat("sinistres") < si and is_equal_approx(g._money - m1, cat("sinistres") - si))
	var aj: float = cat("ajustement")
	L.post_euros("ajustement", 1000.0)
	check("post_euros : facteur ECHELLE_EUROS appliqué une fois", is_equal_approx(cat("ajustement") - aj, 1000.0 * L.ECHELLE_EUROS))
	var m2: float = g._money
	check("exiger_fonds : dépense refusée sans fonds", not L.post("travaux", -(m2 + 10.0), -1, true) and g._money == m2 and L.refus >= 1)
	check("INV-05 vrai après tous ces mouvements", Inv.inv05(g).is_empty(), str(Inv.inv05(g)))

	# --- INV-05 et la catégorie inconnue détectent les erreurs ---
	g._money += 5.0   # écriture directe volontaire (contre-épreuve)
	check("INV-05 détecte une écriture hors du grand livre", not Inv.inv05(g).is_empty(), str(Inv.inv05(g)))
	g._money -= 5.0
	L.post("inconnue", 1.0)
	check("catégorie inconnue : classée en ajustement et signalée", not Inv.inv05(g).is_empty() and L.categories_inconnues == 1)
	L.categories_inconnues = 0
	L.post("ajustement", -1.0)

	# --- Historique de 24 mois ---
	var sauve: Array = L.history.duplicate(true)
	var mois: Dictionary = L.month.duplicate()
	for k in 30:
		L.month = {"travaux": -float(k)}
		L.close_month(1000 + k)
	check("historique : 24 mois au plus, les plus récents", L.history.size() == 24 and int(L.history[0].mois) == 1006 and int(L.history.back().mois) == 1029)
	check("report(3) : les 3 derniers mois", L.report(3).size() == 3 and int(L.report(3)[0].mois) == 1027)
	var sd: Dictionary = L.save_data()
	L.history = sauve
	L.month = mois
	var L2 = load("res://bench/ledger.gd").new()
	L2.load_data(sd)
	check("save_data / load_data relisent mois et historique (branchés au format 11)", L2.history.size() == 24 and int(L2.history.back().mois) == 1029 and L2.month == sd.month)

	# --- Sauvegarde et chargement ---
	var argent: float = g._money
	g._save(9)
	var okl: bool = await g._load(9)
	await frames(5)
	g._set_speed(0.0)
	check("chargement : grand livre rouvert avec le solde, INV-05 vrai", okl and absf(g._money - argent) < 0.01 and L.cumul == 0.0 and Inv.inv05(g).is_empty(), "(%.2f / %.2f)" % [g._money, argent])
	g._clock.run_days(3)
	check("après chargement : 3 jours, INV-05 vrai", Inv.inv05(g).is_empty() and L.ecritures > 0)

	print("TEST i0106 : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)


func _process(d: float) -> bool:
	t += d
	if step == 0 and g != null and g._booted:
		step = 1
		_run()
	return t > 1500.0
