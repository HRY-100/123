extends RefCounted
## Planète, étape 5 de 10_PLANETE_ZOOM_CONTINU.md : plusieurs villes sur une planète.
##
## Une planète = un dossier user://planetes/p<graine>_n<niveau>/ :
##   planete.json            graine, niveau, villes (résumé de chacune), dernière vue
##   ville_<face>_<x>_<y>.json  partie CITÉ complète de la ville (format de sauvegarde du jeu)
## Le résumé d'une ville (nom, population, trésorerie, date de jeu, heure d'écriture) est
## mis à jour chaque fois que le joueur quitte la ville pour la planète : c'est ce que la
## planète montre d'une ville hors de vue. En revenant, le jeu rattrape le temps passé
## (rattrapage d'absence I-09-01 : un jour de jeu par minute, 30 au plus).

static var racine := "user://planetes/"   # les tests écrivent ailleurs, jamais chez le joueur
const Echanges := preload("res://bench/planete/planete_echanges.gd")


static func dossier(graine: int, niveau: int) -> String:
	return racine + "p%d_n%d/" % [graine, niveau]


static func cle(face: int, x: int, y: int) -> String:
	return "%d_%d_%d" % [face, x, y]


static func chemin_ville(graine: int, niveau: int, face: int, x: int, y: int) -> String:
	return dossier(graine, niveau) + "ville_%s.json" % cle(face, x, y)


## Début du fichier de la ville : heure d'écriture et empreinte du contenu. Même entête, même
## ville que celle gardée en mémoire. Vide si le fichier manque.
static func entete_ville(graine: int, niveau: int, face: int, x: int, y: int) -> PackedByteArray:
	var f := FileAccess.open(chemin_ville(graine, niveau, face, x, y), FileAccess.READ)
	return f.get_buffer(600) if f else PackedByteArray()


static func chemin_planete(graine: int, niveau: int) -> String:
	return dossier(graine, niveau) + "planete.json"


## Fiche de la planète ; une fiche vide (aucune ville) si elle n'existe pas ou est illisible.
static func lire(graine: int, niveau: int) -> Dictionary:
	var vide := {"graine": graine, "niveau": niveau, "villes": {}, "vue": {}}
	var p := chemin_planete(graine, niveau)
	if not FileAccess.file_exists(p):
		return vide
	var d = JSON.parse_string(FileAccess.get_file_as_string(p))
	if typeof(d) != TYPE_DICTIONARY or int(d.get("graine", -1)) != graine or int(d.get("niveau", -1)) != niveau:
		push_warning("Fiche de planète illisible : %s" % p)
		return vide
	if typeof(d.get("villes")) != TYPE_DICTIONARY:
		d["villes"] = {}
	if typeof(d.get("vue")) != TYPE_DICTIONARY:
		d["vue"] = {}
	return d


## Écrit la fiche (fichier temporaire puis renommage). Renvoie true si c'est fait.
static func ecrire(d: Dictionary) -> bool:
	if racine.begins_with("res://"):   # quartier de l'écran d'accueil : jamais modifié
		return false
	var g := int(d.graine)
	var n := int(d.niveau)
	DirAccess.make_dir_recursive_absolute(dossier(g, n))
	var p := chemin_planete(g, n)
	var f := FileAccess.open(p + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(d, "  "))
	f.close()
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(p)
	return DirAccess.rename_absolute(p + ".tmp", p) == OK


## Note (ou met à jour) le résumé d'une ville et l'écrit aussitôt. Étape 6 : verse en même
## temps aux villes reliées ce que la ville leur doit (crédits) et les ménages partis chez elles.
static func noter_ville(graine: int, niveau: int, face: int, x: int, y: int, resume: Dictionary,
		credits: Dictionary = {}, menages: Dictionary = {}, corps: Dictionary = {}) -> bool:
	var d := lire(graine, niveau)
	# Système planétaire : système et genre du corps, pour rouvrir le bon système plus tard.
	for k in ["systeme", "genre"]:
		if corps.has(k):
			d[k] = corps[k]
	var r := resume.duplicate()
	r["face"] = face
	r["x"] = x
	r["y"] = y
	d.villes[cle(face, x, y)] = r
	Echanges.verser(d, credits, menages)
	return ecrire(d)


## Étape 6 : retire de la fiche ce qui attend la ville (crédits, ménages, coûts de route),
## écrit la fiche et le renvoie. Rien n'est retiré si la fiche ne peut pas être écrite.
## « lire_seul » : la fiche garde tout (ville préparée en fond : le joueur peut encore renoncer).
static func prendre_attente(graine: int, niveau: int, face: int, x: int, y: int, lire_seul := false) -> Dictionary:
	var d := lire(graine, niveau)
	var at := Echanges.prendre(d, cle(face, x, y))
	if lire_seul:
		return at
	if float(at.argent) == 0.0 and int(at.menages) == 0 and float(at.routes) == 0.0 and float(at.terra) == 0.0:
		return at
	if not ecrire(d):
		return {"argent": 0.0, "menages": 0, "routes": 0.0, "terra": 0.0}
	return at


## Résumé de la ville du carré, ou {} s'il n'y en a pas (ou si son fichier a disparu).
static func ville(d: Dictionary, face: int, x: int, y: int) -> Dictionary:
	var v: Dictionary = d.villes.get(cle(face, x, y), {})
	if v.is_empty():
		return {}
	if not FileAccess.file_exists(chemin_ville(int(d.graine), int(d.niveau), face, x, y)):
		return {}
	return v


## Planète jouée le plus récemment ([graine, niveau]) ou [] s'il n'y en a aucune.
static func derniere() -> Array:
	var dir := DirAccess.open(racine)
	if dir == null:
		return []
	var best: Array = []
	var best_t := -1
	for nom in dir.get_directories():
		var p := racine + nom + "/planete.json"
		if not FileAccess.file_exists(p):
			continue
		var t := FileAccess.get_modified_time(p)
		var parts := nom.trim_prefix("p").split("_n")
		if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int() and t > best_t:
			best_t = t
			best = [int(parts[0]), int(parts[1])]
	return best
