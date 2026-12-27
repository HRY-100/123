extends RefCounted
## Fichier du camp, puis du village : un seul, à part des villes. Écrit à côté puis renommé : une coupure
## pendant l'écriture ne perd jamais l'ancien.

const VERSION := 12                       # 2 : évolutions et bâtiments ; 3 : passage à l'Âge II ; 4 : tout l'Âge II ; 5 : routes ; 6 : routes reliées à la grande tente, combats ; 7 : passage à l'Âge III ; 8 : marché, caravanes, ponts, villages ; 9 : armée, repaire des pillards ; 10 : zones et habitants installés ; 11 : passage à l'Âge IV ; 12 : ville de l'Âge IV, navires. Les anciennes se rouvrent.
const AGES := 4                           # âges programmés
static var chemin := "user://camp.json"   # les tests écrivent ailleurs


static func ecrire(d: Dictionary) -> bool:
	d["version"] = VERSION
	var f := FileAccess.open(chemin + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(d))
	f.close()
	if f.get_error() != OK:
		return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(chemin + ".tmp"), ProjectSettings.globalize_path(chemin)) == OK


## Rien si le fichier manque, est abîmé ou vient d'une version plus récente du jeu ; dans les deux
## derniers cas une copie est gardée, car le prochain camp prendra sa place.
static func lire() -> Dictionary:
	if not FileAccess.file_exists(chemin):
		return {}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(chemin)) == OK and j.data is Dictionary:
		var d: Dictionary = j.data
		if int(d.get("version", 0)) in range(1, VERSION + 1) and d.has_all(["graine", "temps", "gens", "stock", "ressources", "animaux"]):
			return d
	DirAccess.copy_absolute(ProjectSettings.globalize_path(chemin), ProjectSettings.globalize_path(chemin + ".illisible"))
	return {}


## L'âge de cette partie, sans la rouvrir.
static func age(d: Dictionary) -> int:
	var v: Variant = d.get("village")
	return clampi(int(v.get("age", 1)), 1, AGES) if v is Dictionary else 1
