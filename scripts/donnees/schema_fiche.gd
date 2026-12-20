class_name SchemaFiche
extends RefCounted
## Contrôle du format d'une fiche du référentiel civ-1 (schéma 1.0, voir
## donnees/civ1/catalogue_fiches.json). Chaque erreur est une phrase en français
## qui commence par l'identifiant ou le chemin de la fiche.
##
## Rappel : JSON.parse_string rend tous les nombres en flottants ; un entier JSON
## comme 4 arrive donc sous la forme 4.0.

const CHAMPS := [
	"id", "nom_fr", "age", "categorie", "sous_categorie", "description", "fonction_jeu",
	"prerequis", "ressources_requises", "cout", "duree_production_s", "entretien_par_minute",
	"capacite", "statistiques", "disponibilite_regionale", "periode_historique",
	"statut_validation", "source",
]

## Catégorie de fiche → code dans l'identifiant et dossier de l'âge.
const CATEGORIES := {
	"batiments": {"code": "BAT", "dossier": "Batiments"},
	"unites": {"code": "UNI", "dossier": "Unites"},
	"technologies": {"code": "TEC", "dossier": "Technologies"},
	"ressources": {"code": "RES", "dossier": "Ressources"},
}

const STATUTS := ["a_valider", "valide"]
const AGE_MIN := 1
const AGE_MAX := 12

static var _motif_id: RegEx


static func motif_id() -> RegEx:
	if _motif_id == null:
		_motif_id = RegEx.new()
		_motif_id.compile("^AGE(\\d\\d)_(BAT|UNI|TEC|RES)_[A-Z0-9]+(_[A-Z0-9]+)*$")
	return _motif_id


static func est_entier(v) -> bool:
	return (typeof(v) == TYPE_INT) or (typeof(v) == TYPE_FLOAT and is_finite(v) and v == floorf(v))


static func est_nombre_positif_ou_nul(v) -> bool:
	return v == null or ((typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT) and v >= 0)


## Contrôle une fiche seule. age_attendu et categorie_attendue viennent du dossier
## où la fiche a été trouvée (0 et "" = pas de contrôle de cohérence avec le dossier).
static func controler(fiche, nom_fichier := "", age_attendu := 0, categorie_attendue := "") -> PackedStringArray:
	var err := PackedStringArray()
	if typeof(fiche) != TYPE_DICTIONARY:
		err.append("%s : la fiche n'est pas un objet JSON" % nom_fichier)
		return err
	var nom: String = str(fiche.get("id", nom_fichier))

	for c in CHAMPS:
		if not fiche.has(c):
			err.append("%s : champ obligatoire absent « %s »" % [nom, c])
	for c in fiche.keys():
		if not CHAMPS.has(c):
			err.append("%s : champ inconnu « %s »" % [nom, c])
	if not err.is_empty():
		return err

	# Identifiant
	var id = fiche["id"]
	var m: RegExMatch = null
	if typeof(id) != TYPE_STRING:
		err.append("%s : « id » doit être une chaîne" % nom)
	else:
		m = motif_id().search(id)
		if m == null:
			err.append("%s : identifiant hors format AGE<NN>_<BAT|UNI|TEC|RES>_<NOM>" % nom)
	if nom_fichier != "" and typeof(id) == TYPE_STRING and nom_fichier.get_file() != id + ".json":
		err.append("%s : le fichier s'appelle « %s » au lieu de « %s.json »" % [nom, nom_fichier.get_file(), id])

	# Textes obligatoires
	for c in ["nom_fr", "description", "disponibilite_regionale", "periode_historique", "source"]:
		if typeof(fiche[c]) != TYPE_STRING or (fiche[c] as String).strip_edges() == "":
			err.append("%s : « %s » doit être une chaîne non vide" % [nom, c])
	for c in ["sous_categorie", "fonction_jeu"]:
		if fiche[c] != null and typeof(fiche[c]) != TYPE_STRING:
			err.append("%s : « %s » doit être une chaîne ou null" % [nom, c])

	# Âge
	var age = fiche["age"]
	if not est_entier(age) or int(age) < AGE_MIN or int(age) > AGE_MAX:
		err.append("%s : « age » doit être un entier de %d à %d" % [nom, AGE_MIN, AGE_MAX])
	else:
		if m != null and int(m.get_string(1)) != int(age):
			err.append("%s : l'âge de l'identifiant ne correspond pas au champ « age » (%d)" % [nom, int(age)])
		if age_attendu > 0 and int(age) != age_attendu:
			err.append("%s : fiche d'âge %d rangée dans le dossier de l'âge %d" % [nom, int(age), age_attendu])

	# Catégorie
	var cat = fiche["categorie"]
	if typeof(cat) != TYPE_STRING or not CATEGORIES.has(cat):
		err.append("%s : « categorie » inconnue (%s)" % [nom, str(cat)])
	else:
		if m != null and CATEGORIES[cat]["code"] != m.get_string(2):
			err.append("%s : le code de l'identifiant ne correspond pas à la catégorie « %s »" % [nom, cat])
		if categorie_attendue != "" and cat != categorie_attendue:
			err.append("%s : fiche « %s » rangée dans le dossier « %s »" % [nom, cat, categorie_attendue])

	# Listes et objets
	if typeof(fiche["prerequis"]) != TYPE_ARRAY:
		err.append("%s : « prerequis » doit être une liste" % nom)
	else:
		for p in fiche["prerequis"]:
			if typeof(p) != TYPE_STRING or motif_id().search(p) == null:
				err.append("%s : prérequis mal formé (%s)" % [nom, str(p)])
	if typeof(fiche["ressources_requises"]) != TYPE_ARRAY:
		err.append("%s : « ressources_requises » doit être une liste" % nom)
	if typeof(fiche["statistiques"]) != TYPE_DICTIONARY:
		err.append("%s : « statistiques » doit être un objet" % nom)

	# Nombres : null = non défini (jamais remplacé par zéro)
	if not est_nombre_positif_ou_nul(fiche["duree_production_s"]):
		err.append("%s : « duree_production_s » doit être un nombre positif ou null" % nom)

	# Statut
	if not STATUTS.has(fiche["statut_validation"]):
		err.append("%s : « statut_validation » doit valoir a_valider ou valide" % nom)
	return err
