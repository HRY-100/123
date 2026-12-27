extends SceneTree
## La série des essais automatiques sans ouvrir le jeu (serie.gd) :
## godot --headless --path . -s res://outils/tests/lancer_serie.gd [-- "test_zones" "test_age4 raid" …]

const Serie := preload("res://outils/tests/serie.gd")

var serie := Serie.new()
var _vus := 0


func _initialize() -> void:
	serie.commencer(Array(OS.get_cmdline_user_args()))
	print("%d lancements, %d à la fois" % [serie.total, Serie.places()])


func _process(_dt: float) -> bool:
	OS.delay_msec(50)
	serie.suivre()
	while _vus < serie.resultats.size():
		var r: Dictionary = serie.resultats[_vus]
		_vus += 1
		print("%3d/%d  %s %s : %d réussis, %d échoués, %d s" % [_vus, serie.total, r.essai, ", ".join(r.parties), r.reussis, r.rates, roundi(r.duree)])
		for n in r.notes:
			print("        ", n)
	if not serie.en_cours():
		print(serie.dire())
		quit(1 if serie.compter("rates") > 0 else 0)
	return false


func _finalize() -> void:
	serie.arreter()
