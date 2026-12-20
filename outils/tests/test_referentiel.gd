extends SceneTree
## Test R0-01 : chargement du vrai référentiel civ-1 (donnees/civ1).
## godot --headless --path . -s res://outils/tests/test_referentiel.gd
var ok := 0
var ko := 0


func check(nom: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", nom, detail])


func _initialize() -> void:
	var ref := Referentiel.new()
	var t := Time.get_ticks_msec()
	var sain := ref.charger()
	var ms := Time.get_ticks_msec() - t
	for e in ref.erreurs.slice(0, 30):
		print("  erreur : " + e)

	check("R0-01a chargement sans erreur", sain, "(%d erreur(s))" % ref.erreurs.size())
	check("R0-01b 833 fiches", ref.nombre() == 833, "(%d)" % ref.nombre())
	var attendu := {1: 44, 2: 54, 3: 54, 4: 51, 5: 69, 6: 91, 7: 58, 8: 63, 9: 93, 10: 95, 11: 100, 12: 61}
	var par_age_ok := true
	for a in attendu:
		if ref.nombre_par(a) != attendu[a]:
			par_age_ok = false
			print("  âge %d : %d au lieu de %d" % [a, ref.nombre_par(a), attendu[a]])
	check("R0-01c répartition par âge", par_age_ok)
	var cats := {"batiments": 236, "unites": 338, "technologies": 151, "ressources": 108}
	var par_cat_ok := true
	for c in cats:
		var n := 0
		for a in range(1, 13):
			n += ref.nombre_par(a, c)
		if n != cats[c]:
			par_cat_ok = false
			print("  %s : %d au lieu de %d" % [c, n, cats[c]])
	check("R0-01d répartition par catégorie", par_cat_ok)

	var arb := ref.fiche("AGE04_UNI_ARBALETRIER")
	check("R0-01e recherche par identifiant", arb.get("nom_fr") == "Arbalétrier" and arb.get("age") == 4 and typeof(arb.get("age")) == TYPE_INT)
	check("R0-01f fiche inconnue = vide", ref.fiche("AGE99_UNI_INCONNU").is_empty() and not ref.existe("AGE99_UNI_INCONNU"))
	check("R0-01g titres des âges", ref.titre_age(1).begins_with("Âge I ") and ref.titre_age(12).begins_with("Âge XII "))
	var toutes_age4 := true
	for f in ref.fiches(4, "unites"):
		if f["age"] != 4 or f["categorie"] != "unites":
			toutes_age4 = false
	check("R0-01h filtre âge + catégorie", toutes_age4 and ref.fiches(4, "unites").size() == 16)
	check("R0-01i aucune donnée inventée (coûts encore null)", ref.fiche("AGE01_UNI_CHASSEUR").get("cout", 0) == null)
	check("R0-01j chargement rapide (< 3 s)", ms < 3000, "(%d ms)" % ms)

	print("RÉSUMÉ test_referentiel : %d OK, %d ÉCHEC" % [ok, ko])
	quit(0 if ko == 0 else 1)
