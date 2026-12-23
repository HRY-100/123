extends SceneTree
## Intervention I-07-04 : climat simulé (09 §8 ; 05_07 §C.5 ; P5.7-D2 ; corrige A7).
##
## T-ENV-07 (même graine → même suite météo ; l'affichage suit l'état simulé), saisons,
## forte pluie au 90ᵉ centile, persistance du vent, ordre de l'horloge, bouton « Météo »
## (affichage seulement), bandeau, sauvegarde.
##     godot --headless --path . -s res://outils/tests/test_i0704.gd

var g
var t := 0.0
var started := false
var ok := 0
var ko := 0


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


func _process(delta: float) -> bool:
	t += delta
	if not started and g != null and g._booted and t > 1.0:
		started = true
		_run()
	return false


func day() -> void:
	g._clock.run_days(1)
	await frames(2)


## Suite météo des jours d0 … d0 + n − 1, simulée directement (graine donnée, climat remis à zéro).
func suite(seed: int, d0: int, n: int) -> Array:
	g._registry.set_game_seed(seed)
	var cl = g._climate
	cl.reset()
	var out := []
	for d in range(d0, d0 + n):
		cl.simulate(d)
		out.append(etat(cl))
	return out


func etat(cl) -> Array:
	return [snappedf(cl.t_mean, 0.001), cl.rain, cl.heavy, cl.cloudy, cl.wind_dir, snappedf(cl.wind_spd, 0.0001), cl.dry_days]


func _run() -> void:
	g._new_game(0, "Climat", 900000.0)
	await frames(5)
	g._set_speed(0.0)
	var cl = g._climate
	check("module climate.gd créé par la partie", cl != null)

	# --- T-ENV-07 : même graine → même suite ---
	var a: Array = suite(4242, 0, 720)
	var b: Array = suite(4242, 0, 720)
	var c: Array = suite(4243, 0, 720)
	check("T-ENV-07 : même graine → même suite météo (720 jours)", a == b)
	var diff := 0
	for i in a.size():
		if a[i] != c[i]:
			diff += 1
	check("autre graine → autre suite", diff > 360, "%d jours différents" % diff)

	# --- Saisons et ordres de grandeur sur 10 ans ---
	var n := 3600
	g._registry.set_game_seed(777)
	cl.reset()
	var t_sais := [0.0, 0.0, 0.0, 0.0]
	var n_sais := [0, 0, 0, 0]
	var r_sais := [0, 0, 0, 0]
	var pluies := 0
	var fortes := 0
	var garde := 0
	var tmin := 99.0
	var tmax := -99.0
	var sec_ok := true
	var sec := 0
	var vent_ok := true
	var prev := []
	for d in n:
		cl.simulate(d)
		var s: int = cl.season_of(g._clock.month_of_year(d))
		t_sais[s] += cl.t_mean
		n_sais[s] += 1
		tmin = minf(tmin, cl.t_mean)
		tmax = maxf(tmax, cl.t_mean)
		if cl.rain:
			r_sais[s] += 1
			pluies += 1
			if cl.heavy:
				fortes += 1
			sec = 0
		else:
			sec += 1
		sec_ok = sec_ok and cl.dry_days == sec
		vent_ok = vent_ok and cl.wind_spd >= 0.0 and cl.wind_spd <= 1.0 and cl.wind_dir >= 0.0 and cl.wind_dir < 360.0
		if not prev.is_empty() and prev == [cl.wind_dir, cl.wind_spd]:
			garde += 1
		prev = [cl.wind_dir, cl.wind_spd]
	var moy := []
	var freq := []
	for s in 4:
		moy.append(snappedf(t_sais[s] / float(n_sais[s]), 0.1))
		freq.append(snappedf(float(r_sais[s]) / float(n_sais[s]), 0.01))
	check("été plus chaud que l'hiver (≈ +17 °C)", float(moy[2]) - float(moy[0]) > 12.0, "hiver, printemps, été, automne : %s °C" % str(moy))
	check("températures dans 12 ± 13 °C", tmin >= -1.0 and tmax <= 25.0, "min %.1f, max %.1f" % [tmin, tmax])
	check("pluie : ≈ 0,30 hiver, 0,25 mi-saisons, 0,15 été", absf(float(freq[0]) - 0.30) < 0.04 and absf(float(freq[1]) - 0.25) < 0.04 and absf(float(freq[2]) - 0.15) < 0.04 and absf(float(freq[3]) - 0.25) < 0.04, str(freq))
	var part_fortes := float(fortes) / float(maxi(1, pluies))
	check("forte pluie ≈ 10 % des jours de pluie (90ᵉ centile)", part_fortes > 0.06 and part_fortes < 0.14, "%d / %d" % [fortes, pluies])
	var p_garde := float(garde) / float(n - 1)
	check("vent gardé ≈ 60 % des jours", p_garde > 0.55 and p_garde < 0.65, "%.3f" % p_garde)
	check("vent dans ses bornes, jours secs comptés", vent_ok and sec_ok)
	check("bandeau : température, ciel et vent", cl.banner(12.0).contains("°C") and cl.banner(12.0).contains("vent"), cl.banner(12.0))
	check("écart jour-nuit 8 °C (max 15 h, min 3 h)", absf(cl.temp_at(15.0) - cl.temp_at(3.0) - 8.0) < 0.01)

	# --- Horloge : priorité 15, avant la logistique ; état du jour simulé ---
	g._registry.set_game_seed(int(g._map_seed))   # graine de la partie, rétablie au chargement
	cl.reset()
	g._clock.trace.clear()
	g._clock.trace_on = true
	await day()
	g._clock.trace_on = false
	var tr := Array(g._clock.trace)
	var i_cl := -1
	var i_lo := -1
	for i in tr.size():
		if str(tr[i]).ends_with(":climat") and i_cl < 0:
			i_cl = i
		if str(tr[i]).ends_with(":logistique") and i_lo < 0:
			i_lo = i
	check("étape « climat » avant la logistique", i_cl >= 0 and (i_lo < 0 or i_cl < i_lo), "%d / %d" % [i_cl, i_lo])
	check("le climat simule le jour traité par l'horloge", cl.day == int(g._last_day), "%d / %d" % [cl.day, g._last_day])
	var d1 := int(g._last_day)

	# --- Affichage : suit l'état simulé ; le bouton ne change que l'affichage ---
	var w = g._weather
	w.auto = true
	var suit := true
	for k in 12:
		await day()
		await frames(2)
		suit = suit and w.state == cl.display_state()
	check("T-ENV-07 : l'affichage suit l'état simulé (12 jours)", suit)
	var simule: Array = etat(cl)
	w.cycle()
	check("bouton « Météo » : affichage changé, état simulé intact", w.state != cl.display_state() and etat(cl) == simule)
	await day()
	await frames(2)
	check("météo automatique : affichage repris au jour suivant", w.state == cl.display_state())
	w.auto = false
	var fige: int = (cl.display_state() + 1) % 3
	w.set_state(fige)
	var garde_aff := true
	for k in 6:
		await day()
		await frames(2)
		garde_aff = garde_aff and w.state == fige
	check("sans météo automatique : l'affichage garde le choix du joueur", garde_aff)
	w.auto = true
	check("weather.gd ne tire plus au hasard", w.get("_rng") == null)

	# --- Suite jouée par l'horloge = suite simulée directement ---
	var joue := []
	for k in 10:
		await day()
		joue.append(etat(cl))
	var d_fin := int(g._last_day)
	var direct := []
	var ref_seed: int = int(g._registry.game_seed)
	var sauv: Dictionary = cl.save_data()
	# Rejoue depuis d1 avec la même graine : même suite.
	var rejeu: Array = suite(ref_seed, d1, d_fin - d1 + 1)
	direct = rejeu.slice(rejeu.size() - 10)
	check("suite jouée par l'horloge = suite simulée (graine, jour)", joue == direct)
	cl.load_data(sauv)

	# --- Sauvegarde : section « climat », même suite après chargement ---
	g._save(6)
	var apres := []
	for k in 8:
		await day()
		apres.append(etat(cl))
	await g._load(6)
	await frames(5)
	g._set_speed(0.0)
	check("chargement : état climatique relu", g._climate.day == d_fin and etat(g._climate) == joue[9])
	var apres2 := []
	for k in 8:
		await day()
		apres2.append(etat(g._climate))
	check("sauvegarde : même suite météo après chargement (8 jours)", apres == apres2)
	g._climate.load_data({})
	check("sauvegarde sans section « climat » : aucun jour simulé", g._climate.day == -1 and g._climate.banner(12.0) == "")

	print("RÉSULTAT : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)
