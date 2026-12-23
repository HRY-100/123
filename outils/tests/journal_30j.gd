extends SceneTree
## Intervention I-01-05 : « journal à l'écran inchangé ». Charge l'emplacement 6 (écrit par
## test_i0107.gd), arbre en pause, puis 30 jours d'étapes quotidiennes (run_days), et écrit
## tout ce que le joueur peut lire des événements : lignes du journal (entries), bandeaux
## récents, compteurs (semaine, mois, total) et articles du Quotidien, dans
## user://journal/<etiquette>.json. Lancé sur l'ancien et le nouveau code, les deux fichiers
## doivent être identiques (même graine, même sauvegarde, aucune image).
## godot --headless --path . -s res://outils/tests/journal_30j.gd -- --etiquette avant
const JOURS := 30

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
	var parjour := []
	for k in JOURS:
		g._clock.run_days(1)
		parjour.append(g._ev.entries.size())
	var ev = g._ev
	var out := {"charge": okl, "jour": int(g._last_day), "argent": "%.2f" % float(g._money),
		"entries": ev.entries, "bandeaux": g._events, "semaine": ev.week, "mois": ev.month,
		"total": ev.total, "quotidien": g._missions.journal if g._missions else [], "lignes_par_jour": parjour}
	paused = false
	DirAccess.make_dir_recursive_absolute("user://journal")
	var f := FileAccess.open("user://journal/%s.json" % etiquette, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "\t", true))
	f.close()
	print("JOURNAL %s : chargement %s, %d lignes, %d articles, argent %s" % [etiquette, str(okl), ev.entries.size(), out.quotidien.size(), out.argent])
	quit(0 if okl else 1)


func _process(d: float) -> bool:
	t += d
	if step == 0 and g != null and g._booted:
		step = 1
		_run()
	return t > 900.0
