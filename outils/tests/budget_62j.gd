extends SceneTree
## Intervention I-01-06 : « bilan mensuel inchangé ». Charge l'emplacement 6 (écrit par
## test_i0107.gd), arbre en pause, puis 62 jours d'étapes quotidiennes (run_days, deux fins de
## mois au moins). Écrit chaque jour le solde et le détail du bilan mensuel (tableau de bord)
## dans user://budget/<etiquette>.json. Lancé sur l'ancien et le nouveau code (même sauvegarde,
## aucune image), les deux fichiers doivent être identiques.
## godot --headless --path . -s res://outils/tests/budget_62j.gd -- --etiquette avant
const JOURS := 62

var g
var t := 0.0
var step := 0
var etiquette := "a"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args() + OS.get_cmdline_args()
	for i in args.size() - 1:
		if args[i] == "--etiquette":
			etiquette = args[i + 1]
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	paused = true
	var okl: bool = await g._load(6)
	g._set_speed(0.0)
	g._clock.flush()
	var jours := []
	for k in JOURS:
		g._clock.run_days(1)
		jours.append([int(g._last_day), "%.6f" % float(g._money), "%.6f" % float(g._last_net), "%.6f" % float(g._flow_income),
			"%.6f" % float(g._flow_upkeep), "%.6f" % float(g._trade_net), "%.6f" % float(g._subsidy), "%.6f" % float(g._flow_loans),
			"%.6f" % float(g._flow_deals), "%.6f" % float(g._flow_social), "%.6f" % float(g._flow_light), int(g._month_index)])
	paused = false
	DirAccess.make_dir_recursive_absolute("user://budget")
	var f := FileAccess.open("user://budget/%s.json" % etiquette, FileAccess.WRITE)
	f.store_string(JSON.stringify({"charge": okl, "colonnes": ["jour", "solde", "net mensuel", "impôts", "entretien", "commerce", "subvention", "emprunts", "contrats", "logement social", "éclairage", "mois"], "jours": jours}, "\t"))
	f.close()
	print("BUDGET %s : chargement %s, jour %d, solde %.2f, net %.2f" % [etiquette, str(okl), int(g._last_day), float(g._money), float(g._last_net)])
	quit(0 if okl else 1)


func _process(d: float) -> bool:
	t += d
	if step == 0 and g != null and g._booted:
		step = 1
		_run()
	return t > 900.0
