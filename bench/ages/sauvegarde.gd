extends RefCounted
## Fichier du camp, puis du village : un par carré de planète, dans le dossier de la partie
## (planete_registre.gd) ; ou un seul hors planète, « chemin ». Écrit à côté puis renommé : une coupure
## pendant l'écriture ne perd jamais l'ancien.

const VERSION := 24                       # 2 : évolutions et bâtiments ; 3 : passage à l'Âge II ; 4 : tout l'Âge II ; 5 : routes ; 6 : routes reliées à la grande tente, combats ; 7 : passage à l'Âge III ; 8 : marché, caravanes, ponts, villages ; 9 : armée, repaire des pillards ; 10 : zones et habitants installés ; 11 : passage à l'Âge IV ; 12 : ville de l'Âge IV, navires ; 13 : charrette du premier jour, grande tente à bâtir ; 14 : armée de l'Âge IV, fort de pierre ; 15 : boutiques, commandes, foire ; 16 : passage à l'Âge V, comptes du commerce ; 17 : ville de l'Âge V, charbon, régions, emprunt, galions ; 18 : armée de l'Âge V, canons des pillards, fort bastionné ; 19 : zone industrielle, fabriques, Grande commande ; 20 : contrats de la Bourse, charbon livré ; 21 : passage à l'Âge VI, dépenses et tissus de chaque jour ; 22 : ville de l'Âge VI, machines à vapeur, pétrole, camions, trains ; 23 : armée de l'Âge VI, réservistes, fusils des pillards, fort retranché ; 24 : zone de bureaux, équipes de la ville, ordures, rayons, passage à l'Âge VII. Les anciennes se rouvrent.
const AGES := 7                           # âges programmés
static var chemin := "user://camp.json"   # les tests écrivent ailleurs


static func ecrire(d: Dictionary, ou := chemin) -> bool:
	d["version"] = VERSION
	d["_ecrit"] = "%d %d" % [int(Time.get_unix_time_from_system() * 1000.0), Time.get_ticks_usec()]   # en tête du fichier : deux enregistrements ne se confondent pas
	var f := FileAccess.open(ou + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(d))
	f.close()
	if f.get_error() != OK:
		return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(ou + ".tmp"), ProjectSettings.globalize_path(ou)) == OK


## Rien si le fichier manque, est abîmé ou vient d'une version plus récente du jeu ; dans les deux
## derniers cas une copie est gardée, car le prochain camp prendra sa place.
static func lire(ou := chemin) -> Dictionary:
	if not FileAccess.file_exists(ou):
		return {}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(ou)) == OK and j.data is Dictionary:
		var d: Dictionary = j.data
		if int(d.get("version", 0)) in range(1, VERSION + 1) and d.has_all(["graine", "temps", "gens", "stock", "ressources", "animaux"]):
			return d
	DirAccess.copy_absolute(ProjectSettings.globalize_path(ou), ProjectSettings.globalize_path(ou + ".illisible"))
	return {}


## L'âge de cette partie, sans la rouvrir.
static func age(d: Dictionary) -> int:
	var v: Variant = d.get("village")
	return clampi(int(v.get("age", 1)), 1, AGES) if v is Dictionary else 1
