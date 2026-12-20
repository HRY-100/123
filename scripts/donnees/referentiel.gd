class_name Referentiel
extends RefCounted
## Référentiel civ-1 : les 12 âges et leurs fiches (bâtiments, unités, technologies,
## ressources), chargés depuis donnees/civ1. Les systèmes du jeu lisent les fiches
## de l'âge en cours ici, au lieu d'avoir un système par âge.
##
##   var ref := Referentiel.new()
##   ref.charger()                       # racine par défaut : res://donnees/civ1
##   ref.fiche("AGE04_UNI_ARBALETRIER")  # → Dictionary (vide si inconnue)
##   ref.fiches(4, "unites")             # → Array[Dictionary], dans l'ordre de l'index

const RACINE := "res://donnees/civ1"

var racine := RACINE
## Toutes les erreurs trouvées au chargement et au contrôle (vide = référentiel sain).
var erreurs := PackedStringArray()
## Données du catalogue (schéma, titres des âges).
var catalogue := {}

var _fiches := {}          # id → Dictionary
var _par_age := {}         # age (int) → { categorie → Array[String] (ids) }
var _charge := false


func charger(chemin := RACINE) -> bool:
	racine = chemin.trim_suffix("/")
	erreurs.clear()
	_fiches.clear()
	_par_age.clear()
	var cat_lu = _lire_json(racine + "/catalogue_fiches.json")
	if typeof(cat_lu) != TYPE_DICTIONARY or typeof(cat_lu.get("ages")) != TYPE_DICTIONARY:
		erreurs.append("catalogue_fiches.json introuvable ou illisible dans %s" % racine)
		catalogue = {}
		return false
	catalogue = cat_lu
	if str(catalogue.get("version_schema", "")) != "1.0":
		erreurs.append("version de schéma inattendue : %s (attendue : 1.0)" % str(catalogue.get("version_schema")))

	for age in range(SchemaFiche.AGE_MIN, SchemaFiche.AGE_MAX + 1):
		_par_age[age] = {}
		var info_age = catalogue["ages"].get(str(age))
		if typeof(info_age) != TYPE_DICTIONARY:
			erreurs.append("âge %d absent du catalogue" % age)
			continue
		for cat in SchemaFiche.CATEGORIES:
			_par_age[age][cat] = []
			_charger_categorie(age, str(info_age.get("dossier", "")), cat)

	_controle_global()
	_charge = true
	return erreurs.is_empty()


func est_charge() -> bool:
	return _charge


func nombre() -> int:
	return _fiches.size()


func fiche(id: String) -> Dictionary:
	return _fiches.get(id, {})


func existe(id: String) -> bool:
	return _fiches.has(id)


func ids() -> Array:
	return _fiches.keys()


## Fiches d'un âge ; categorie = "" pour toutes les catégories.
func fiches(age: int, categorie := "") -> Array:
	var res := []
	if not _par_age.has(age):
		return res
	for cat in SchemaFiche.CATEGORIES:
		if categorie != "" and cat != categorie:
			continue
		for id in _par_age[age].get(cat, []):
			res.append(_fiches[id])
	return res


func nombre_par(age: int, categorie := "") -> int:
	return fiches(age, categorie).size()


func titre_age(age: int) -> String:
	if catalogue.is_empty():
		return "Âge %d" % age
	return str(catalogue["ages"].get(str(age), {}).get("titre", "Âge %d" % age))


func _charger_categorie(age: int, dossier_age: String, cat: String) -> void:
	var dossier := "%s/%s/%s" % [racine, dossier_age, SchemaFiche.CATEGORIES[cat]["dossier"]]
	var index = _lire_json(dossier + "/index.json")
	if typeof(index) != TYPE_DICTIONARY or typeof(index.get("fiches")) != TYPE_ARRAY:
		erreurs.append("%s/index.json introuvable ou illisible" % dossier)
		return
	if not SchemaFiche.est_entier(index.get("nombre_fiches")) or int(index["nombre_fiches"]) != index["fiches"].size():
		erreurs.append("%s/index.json : nombre_fiches ne correspond pas à la liste" % dossier)

	var listes := {}
	for entree in index["fiches"]:
		if typeof(entree) != TYPE_DICTIONARY or typeof(entree.get("fichier")) != TYPE_STRING:
			erreurs.append("%s/index.json : entrée mal formée" % dossier)
			continue
		var chemin: String = dossier + "/" + entree["fichier"]
		listes[chemin.get_file()] = true
		var f = _lire_json(chemin)
		if f == null:
			erreurs.append("%s : fichier introuvable ou JSON illisible" % chemin)
			continue
		var e := SchemaFiche.controler(f, chemin, age, cat)
		if not e.is_empty():
			erreurs.append_array(e)
			continue
		var id: String = f["id"]
		if entree.get("id") != id or entree.get("nom_fr") != f["nom_fr"] or entree.get("statut_validation") != f["statut_validation"]:
			erreurs.append("%s : l'entrée de l'index ne correspond pas à la fiche" % id)
		if _fiches.has(id):
			erreurs.append("%s : identifiant en double" % id)
			continue
		f["age"] = int(f["age"])
		_fiches[id] = f
		_par_age[age][cat].append(id)

	# Fiches présentes sur le disque mais absentes de l'index
	if not DirAccess.dir_exists_absolute(dossier + "/Fiches"):
		return
	for nom in DirAccess.get_files_at(dossier + "/Fiches"):
		if nom.ends_with(".json") and not listes.has(nom):
			erreurs.append("%s/Fiches/%s : fiche absente de l'index" % [dossier, nom])


func _controle_global() -> void:
	for id in _fiches:
		var f: Dictionary = _fiches[id]
		for p in f["prerequis"]:
			if not _fiches.has(p):
				erreurs.append("%s : prérequis inconnu %s" % [id, p])
			elif int(_fiches[p]["age"]) > int(f["age"]):
				erreurs.append("%s : prérequis %s d'un âge plus avancé" % [id, p])
	var inv = _lire_json(racine + "/inventaire_fiches.json")
	if typeof(inv) == TYPE_DICTIONARY and inv.has("total_fiches"):
		if int(inv["total_fiches"]) != _fiches.size():
			erreurs.append("inventaire : %d fiches annoncées, %d chargées" % [int(inv["total_fiches"]), _fiches.size()])
	else:
		erreurs.append("inventaire_fiches.json introuvable ou illisible")


static func _lire_json(chemin: String):
	if not FileAccess.file_exists(chemin):
		return null
	var texte := FileAccess.get_file_as_string(chemin)
	var json := JSON.new()
	if json.parse(texte) != OK:
		return null
	return json.data
