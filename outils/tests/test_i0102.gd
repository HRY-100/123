extends SceneTree
## Intervention I-01-02 : horloge simulée et ordre quotidien fixe (T-INT-10, T-PERF-02,
## même ordre à × 1, à × 8 et avec run_days, sauvegarde pendant une journée en cours).
## godot --headless --path . -s res://outils/tests/test_i0102.gd
## Doit finir par « TEST i0102 : N réussis, 0 échecs ».
const VilleRef = preload("res://outils/tests/ville_ref.gd")
const Inv = preload("res://outils/tests/invariants.gd")
# Lot 5+ (I-09-02, série finale) : étapes ajoutées par le lot (climat I-07-04, logistique I-06-04,
# vie sociale I-07-02, satisfaction I-07-01, plaintes I-07-02, environnement I-07-05, gouvernance
# I-08-03, politique I-08-04, politiques I-08-02), à leur priorité.
# Optimisation v1.0 : « économie » en 8 étapes et « ménages » en 4, mêmes priorités, même ordre.
const ORDRE := ["climat", "logistique", "économie 1/8", "économie 2/8", "économie 3/8", "économie 4/8", "économie 5/8",
	"économie 6/8", "économie 7/8", "économie 8/8", "ménages 1/4", "ménages 2/4", "ménages 3/4", "ménages 4/4", "vie sociale 1/4", "vie sociale 2/4", "vie sociale 3/4",
	"vie sociale 4/4", "satisfaction", "plaintes", "démographie : relevé", "démographie 1/4", "démographie 2/4",
	"démographie 3/4", "démographie 4/4", "arrivées 1/4", "arrivées 2/4", "arrivées 3/4", "arrivées 4/4",
	"santé 1/3", "santé 2/3", "santé 3/3",   # I-05-03 : santé individuelle en trois parts
	"flotte", "secours", "événements", "environnement", "gouvernance", "politique", "politiques",
	"budget", "missions", "résumé de la semaine",
	"gestion 1/6", "gestion 2/6", "gestion 3/6", "gestion 4/6", "gestion 5/6", "gestion 6/6"]   # I-02-05 (D-51 A) : arrivées

var g
var c
var t := 0.0
var step := 0
var ok := 0
var ko := 0
var ecrit := -1
var vu_meme_jour := []
var vu_lendemain := []


func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)


func check(name: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", name, detail])


func frames(n: int) -> void:
	for k in n:
		await process_frame


## Noms des étapes d'un jour dans la trace, sans les étapes ajoutées par ce test.
func noms_du_jour(day: int) -> Array:
	var out := []
	for e in c.trace:
		var p: PackedStringArray = str(e).split(":", true, 1)
		if int(p[0]) == day and not p[1].begins_with("essai"):
			out.append(p[1])
	return out


func attendre_jour(cible: int, max_s: float) -> bool:
	var t0 := t
	while (g._last_day < cible or c.pending() > 0) and t - t0 < max_s:
		await process_frame
	return g._last_day >= cible and c.pending() == 0


func _run() -> void:
	await VilleRef.build(g)
	await frames(240)
	c = g._clock
	check("horloge créée par le jeu", c != null)

	# --- Ordre d'un jour avec run_days ---
	g._set_speed(0.0)
	c.trace_on = true
	c.trace.clear()
	c.run_days(1)
	var j1: int = g._last_day
	var attendu := ORDRE.duplicate()
	if c.is_month_end(j1):
		attendu.insert(attendu.find("missions") + 1, "fin de mois")   # entre missions et résumé
	check("run_days : ordre de la phase 6", noms_du_jour(j1) == attendu, str(noms_du_jour(j1)))
	check("run_days : aucune étape en attente après", c.pending() == 0)

	# --- T-INT-10 (mécanisme) : une donnée écrite à 40 est vue le jour même par 45, et le
	# lendemain seulement par 20 ---
	c.subscribe("day", 40, "essai écrit", func(): ecrit = g._last_day)
	c.subscribe("day", 45, "essai lit (45)", func(): vu_meme_jour.append(ecrit == g._last_day))
	c.subscribe("day", 20, "essai lit (20)", func(): vu_lendemain.append(ecrit == g._last_day - 1))
	c.run_days(3)
	check("T-INT-10 : priorité 45 voit l'écriture de 40 le jour même", vu_meme_jour == [true, true, true], str(vu_meme_jour))
	check("T-INT-10 : priorité 20 la voit le lendemain", vu_lendemain.slice(1) == [true, true], str(vu_lendemain))

	# --- Fin de mois : une fois, à sa place (79) ---
	# I-01-03 : la fin de mois est faite en entrant dans le premier jour du mois suivant.
	var cal: Vector2i = c.calendar(g._last_day)
	var reste: int = cal.y + c.month_length(cal.x) - g._last_day
	c.trace.clear()
	c.run_days(reste)
	var jm: int = g._last_day
	var att_m := ORDRE.duplicate()
	att_m.insert(att_m.find("missions") + 1, "fin de mois")   # entre missions et résumé
	check("fin de mois : le dernier jour du mois, entre missions et résumé", c.is_month_end(jm) and noms_du_jour(jm) == att_m, "jour %d : %s" % [jm, str(noms_du_jour(jm))])
	var fins := 0
	for e in c.trace:
		if e.ends_with(":fin de mois"):
			fins += 1
	check("fin de mois : une seule fois sur %d jours" % reste, fins == 1, "(%d)" % fins)

	# --- Images réelles à × 8 (T-PERF-02) : budget et ordre ---
	c.trace.clear()
	c.remise_a_zero_mesures()
	var d0: int = g._last_day
	g._set_speed(8.0)
	var fini: bool = await attendre_jour(d0 + 2, 60.0)
	g._set_speed(0.0)
	check("× 8 : deux jours passés en images réelles", fini, "(jour %d → %d)" % [d0, g._last_day])
	check("× 8 : même ordre qu'avec run_days", noms_du_jour(d0 + 1) == ORDRE and noms_du_jour(d0 + 2) == ORDRE, str(noms_du_jour(d0 + 1)))
	var plus_long := 0
	for k in c.cout_max_us.keys():
		if not str(k).begins_with("essai"):
			plus_long = maxi(plus_long, int(c.cout_max_us[k]))
	print("TEST mesure : étapes d'horloge par image, maximum %.2f ms ; étape la plus longue %.2f ms ; détail %s" % [c.max_frame_us / 1000.0, plus_long / 1000.0, str(c.cout_max_us)])
	check("T-PERF-02 : aucune image au-delà de 6 ms, sauf une étape seule plus longue", c.max_frame_us <= maxi(6000, plus_long) + 300, "(%.2f ms)" % (c.max_frame_us / 1000.0))

	# --- × 1 : un passage de jour ---
	c.trace.clear()
	var d1: int = g._last_day
	g._time = (d1 + 1) * g.day_cycle_s - 0.5
	g._set_speed(1.0)
	var fini1: bool = await attendre_jour(d1 + 1, 10.0)
	g._set_speed(0.0)
	check("× 1 : même ordre qu'à × 8 et qu'avec run_days", fini1 and noms_du_jour(d1 + 1) == ORDRE, str(noms_du_jour(d1 + 1)))

	# --- Sauvegarde pendant une journée en cours : la journée est terminée avant d'écrire ---
	g._time = (g._last_day + 1) * g.day_cycle_s + 1.0
	c.advance(0)   # budget nul : une seule étape passe
	check("journée commencée, étapes en attente", c.pending() > 0, "(%d)" % c.pending())
	g._save(9)
	check("sauvegarde : journée terminée avant l'écriture", c.pending() == 0)
	var okl: bool = await g._load(9)
	await frames(5)
	check("chargement : relu, horloge repartie sans étape en double", okl and c.pending() == 0 and g._last_day == int(g._time / g.day_cycle_s))

	check("invariants actifs", Inv.check_all(g).is_empty(), str(Inv.check_all(g)))
	print("TEST i0102 : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)


func _process(d: float) -> bool:
	t += d
	if step == 0 and g != null and g._booted:
		step = 1
		_run()
	return t > 400.0
