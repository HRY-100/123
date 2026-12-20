extends Node
## Chargé automatiquement (autoload « Donnees ») : donne accès au référentiel civ-1
## depuis tout le jeu, par Donnees.ref.

var ref := Referentiel.new()


func _ready() -> void:
	var t := Time.get_ticks_msec()
	ref.charger()
	print("Référentiel civ-1 : %d fiches chargées en %d ms, %d erreur(s)" % [ref.nombre(), Time.get_ticks_msec() - t, ref.erreurs.size()])
	for e in ref.erreurs.slice(0, 20):
		push_warning("Référentiel : " + e)
