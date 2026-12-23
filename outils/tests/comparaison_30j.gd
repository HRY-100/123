extends SceneTree
## Comparaison sur 30 jours (intervention I-01-02, critère « ± 2 % de la révision 17 »).
## Construit la ville de référence, gèle le temps de jeu (vitesse 0), puis enchaîne 30 jours
## sans attente : avec l'horloge (sim_clock.run_days) si elle existe, sinon avec Forcer.jour
## (ordre de la révision 17). Écrit un CSV par jour dans user://comparaison/<etiquette>.csv.
## godot --headless --path . -s res://outils/tests/comparaison_30j.gd -- --etiquette rev17_a
const VilleRef = preload("res://outils/tests/ville_ref.gd")
const Forcer = preload("res://outils/tests/forcer.gd")
const Inv = preload("res://outils/tests/invariants.gd")
const JOURS := 30
const IMAGES_PAR_JOUR := 20

var g
var t := 0.0
var step := 0
var etiquette := "essai"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args() + OS.get_cmdline_args()
	for i in a.size() - 1:
		if a[i] == "--etiquette":
			etiquette = a[i + 1]
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)


func frames(n: int) -> void:
	for k in n:
		await process_frame


func indicateurs() -> Dictionary:
	var c = g._citizens
	var firms := 0
	for b in g._bld.values():
		if b.has("et"):
			firms += 1
	return {"jour": g._last_day, "habitants": snappedf(float(g._settle_demand), 0.01), "pop": g._pop,
		"agents": c.count, "menages": c.hh.n, "actifs": c.adults, "employes": c.employed,
		"logements": g._housing, "emplois": g._jobs, "chomage": snappedf(float(g._unemployment), 0.0001),
		"satisfaction": snappedf(float(g._avg_sat), 0.0001), "argent": snappedf(float(g._money), 0.01),
		"batiments": g._bld.size(), "entreprises": firms}


func _run() -> void:
	await VilleRef.build(g)
	await frames(240)
	g._set_speed(0.0)
	var horloge: bool = g.get("_clock") != null
	print("COMPARAISON mode : ", "horloge (sim_clock.run_days)" if horloge else "révision 17 (Forcer.jour)")
	DirAccess.make_dir_recursive_absolute("user://comparaison")
	var f := FileAccess.open("user://comparaison/%s.csv" % etiquette, FileAccess.WRITE)
	var cles := indicateurs().keys()
	f.store_line(";".join(cles))
	var inv_ko := 0
	for j in JOURS:
		if horloge:
			g._clock.run_days(1)
		else:
			Forcer.jour(g)
		await frames(IMAGES_PAR_JOUR)
		var d := indicateurs()
		f.store_line(";".join(cles.map(func(k): return str(d[k]))))
		inv_ko += Inv.check_all(g).size()
	f.close()
	print("COMPARAISON fin ", etiquette, " ", indicateurs(), " ; échecs d'invariants : ", inv_ko)
	print("COMPARAISON fichier ", ProjectSettings.globalize_path("user://comparaison/%s.csv" % etiquette))
	quit(0)


func _process(d: float) -> bool:
	t += d
	if step == 0 and g != null and g._booted:
		step = 1
		_run()
	return t > 600.0
