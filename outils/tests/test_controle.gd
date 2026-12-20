extends SceneTree
## Test R0-02 : le contrôle de format rejette les fiches mal formées
## et le chargement signale les incohérences d'un référentiel abîmé.
## godot --headless --path . -s res://outils/tests/test_controle.gd
var ok := 0
var ko := 0


func check(nom: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", nom, detail])


func fiche_type() -> Dictionary:
	return {
		"id": "AGE04_UNI_ARBALETRIER", "nom_fr": "Arbalétrier", "age": 4.0, "categorie": "unites",
		"sous_categorie": "distance_siege", "description": "Texte.", "fonction_jeu": null,
		"prerequis": [], "ressources_requises": [], "cout": null, "duree_production_s": null,
		"entretien_par_minute": null, "capacite": null, "statistiques": {},
		"disponibilite_regionale": "a_definir", "periode_historique": "Moyen Âge",
		"statut_validation": "a_valider", "source": "civ-1_fr/Age-4_Sys-Sol/Unites/README.md",
	}


func erreurs_avec(modif: Callable, fichier := "AGE04_UNI_ARBALETRIER.json", age := 4, cat := "unites") -> PackedStringArray:
	var f := fiche_type()
	modif.call(f)
	return SchemaFiche.controler(f, fichier, age, cat)


func _initialize() -> void:
	check("R0-02a fiche correcte acceptée", SchemaFiche.controler(fiche_type(), "AGE04_UNI_ARBALETRIER.json", 4, "unites").is_empty())
	check("R0-02b champ absent", not erreurs_avec(func(f): f.erase("source")).is_empty())
	check("R0-02c champ inconnu", not erreurs_avec(func(f): f["prix"] = 3).is_empty())
	check("R0-02d identifiant hors format", not erreurs_avec(func(f): f["id"] = "age04_uni_x", "age04_uni_x.json").is_empty())
	check("R0-02e âge de l'identifiant ≠ champ age", not erreurs_avec(func(f): f["age"] = 5.0, "AGE04_UNI_ARBALETRIER.json", 0).is_empty())
	check("R0-02f âge hors 1–12", not erreurs_avec(func(f): f["age"] = 13.0, "AGE04_UNI_ARBALETRIER.json", 0).is_empty())
	check("R0-02g âge non entier", not erreurs_avec(func(f): f["age"] = 4.5, "AGE04_UNI_ARBALETRIER.json", 0).is_empty())
	check("R0-02h code ≠ catégorie", not erreurs_avec(func(f): f["categorie"] = "batiments", "AGE04_UNI_ARBALETRIER.json", 4, "").is_empty())
	check("R0-02i mauvais dossier d'âge", not SchemaFiche.controler(fiche_type(), "AGE04_UNI_ARBALETRIER.json", 3, "unites").is_empty())
	check("R0-02j mauvais dossier de catégorie", not SchemaFiche.controler(fiche_type(), "AGE04_UNI_ARBALETRIER.json", 4, "batiments").is_empty())
	check("R0-02k nom de fichier ≠ identifiant", not SchemaFiche.controler(fiche_type(), "AUTRE.json", 4, "unites").is_empty())
	check("R0-02l statut inconnu", not erreurs_avec(func(f): f["statut_validation"] = "ok").is_empty())
	check("R0-02m durée négative", not erreurs_avec(func(f): f["duree_production_s"] = -1.0).is_empty())
	check("R0-02n durée positive acceptée", erreurs_avec(func(f): f["duree_production_s"] = 30.0).is_empty())
	check("R0-02o prérequis mal formé", not erreurs_avec(func(f): f["prerequis"] = ["forge"]).is_empty())
	check("R0-02p nom vide", not erreurs_avec(func(f): f["nom_fr"] = "  ").is_empty())
	check("R0-02q pas un objet", not SchemaFiche.controler([1, 2], "x.json").is_empty())

	# Référentiel abîmé construit dans user:// (deux âges incomplets, un prérequis inconnu,
	# une fiche hors index, un doublon)
	var racine := "user://referentiel_abime"
	_construire_abime(racine)
	var ref := Referentiel.new()
	var sain := ref.charger(racine)
	var tout := "\n".join(ref.erreurs)
	check("R0-02r référentiel abîmé détecté", not sain)
	check("R0-02s prérequis inconnu signalé", tout.contains("prérequis inconnu AGE01_TEC_INEXISTANTE"))
	check("R0-02t prérequis d'un âge plus avancé signalé", tout.contains("d'un âge plus avancé"))
	check("R0-02u fiche hors index signalée", tout.contains("absente de l'index"))
	check("R0-02v doublon signalé", tout.contains("identifiant en double"))
	check("R0-02w âge absent du catalogue signalé", tout.contains("âge 3 absent du catalogue"))
	check("R0-02x catalogue manquant signalé", not Referentiel.new().charger("user://nexiste_pas"))

	print("RÉSUMÉ test_controle : %d OK, %d ÉCHEC" % [ok, ko])
	quit(0 if ko == 0 else 1)


func _ecrire(chemin: String, donnees) -> void:
	DirAccess.make_dir_recursive_absolute(chemin.get_base_dir())
	var f := FileAccess.open(chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify(donnees, "  "))
	f.close()


func _fiche(id: String, age: int, cat: String, prerequis := []) -> Dictionary:
	var f := fiche_type()
	f["id"] = id
	f["nom_fr"] = id
	f["age"] = age
	f["categorie"] = cat
	f["prerequis"] = prerequis
	return f


func _index(age: int, cat: String, fiches: Array) -> Dictionary:
	var l := []
	for f in fiches:
		l.append({"id": f["id"], "nom_fr": f["nom_fr"], "statut_validation": "a_valider", "fichier": "Fiches/%s.json" % f["id"]})
	return {"age": age, "categorie": cat, "nombre_fiches": l.size(), "fiches": l}


func _construire_abime(racine: String) -> void:
	var ages := {}
	for a in [1, 2]:
		ages[str(a)] = {"dossier": "Age-%d_Sys-Sol" % a, "titre": "Âge %d" % a}
	_ecrire(racine + "/catalogue_fiches.json", {"version_schema": "1.0", "ages": ages})
	_ecrire(racine + "/inventaire_fiches.json", {"total_fiches": 4})
	var t1 := _fiche("AGE01_TEC_FEU", 1, "technologies", ["AGE01_TEC_INEXISTANTE", "AGE02_TEC_ROUE"])
	var t2 := _fiche("AGE02_TEC_ROUE", 2, "technologies")
	for a in [1, 2]:
		for cat in SchemaFiche.CATEGORIES:
			var dossier := "%s/Age-%d_Sys-Sol/%s" % [racine, a, SchemaFiche.CATEGORIES[cat]["dossier"]]
			var liste := []
			if cat == "technologies":
				liste = [t1] if a == 1 else [t2, t2]
			for f in liste:
				_ecrire("%s/Fiches/%s.json" % [dossier, f["id"]], f)
			_ecrire(dossier + "/index.json", _index(a, cat, liste))
	# fiche présente sur le disque mais pas dans l'index
	var hors := _fiche("AGE01_BAT_HUTTE", 1, "batiments")
	_ecrire("%s/Age-1_Sys-Sol/Batiments/Fiches/AGE01_BAT_HUTTE.json" % racine, hors)
