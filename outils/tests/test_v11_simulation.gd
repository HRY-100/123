extends SceneTree
## Intervention I-09-02 : tests de simulation longue durée (08 §4 ; 09 I-09-02).
##
## T-SIM-01 : stabilité sans intervention, N graines × J jours (par défaut 5 × 360) : chômage au plus
##   20 % après 30 jours d'installation ; aucune oscillation de période < 10 jours et d'amplitude
##   > 3 points. Séquences enchaînées par une sauvegarde v11 tous les 90 jours. Le plancher de 3 %
##   est mesuré, pas vérifié (D-272) : la ville automatique offre plus de postes que d'actifs et le
##   modèle n'a pas de chômage frictionnel ; le relevé est donné en CONSTAT.
## T-SIM-03 : spirale de fermetures : 30 % des entreprises fermées d'un coup ; la spirale s'arrête :
##   la part des entreprises encore actives à 90 jours n'est pas inférieure de plus de 10 points à
##   celle d'une partie témoin sans fermeture (même ville, même graine, D-273 : la ville automatique
##   perd ses commerces en surnombre même sans choc) ; chômage revenu sous 20 %.
## T-SIM-02, 04, 05, 06 : couverts par test_i0203 (T-DEM-09, T-DEM-16), test_i0701 (T-SOC-05) et
##   test_i0705 (T-ENV-06) ; T-SIM-07 à 09 par test_i0804, test_i0803, test_i0901 ; T-SIM-10 par
##   test_v11_endurance.
##     godot --headless --path . -s res://outils/tests/test_v11_simulation.gd -- graines=5 jours=360

var g
var t := 0.0
var started := false
var ok := 0
var ko := 0
var n_seeds := 5
var n_days := 360


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := str(a).split("=")
		if kv.size() == 2 and kv[0] == "graines":
			n_seeds = maxi(1, int(kv[1]))
		elif kv.size() == 2 and kv[0] == "jours":
			n_days = maxi(60, int(kv[1]))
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
	await frames(1)


func city(s: int) -> void:
	seed(1000 + s)   # graine de la carte et de la simulation (randi dans _new_game)
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	await g._new_game(0, "Simulation %d" % s, 900000.0)
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	if g.get("_politics"):
		g._politics.force_mandate = 18


## Oscillations : extrêmes locaux successifs (pic → creux ou creux → pic) à moins de 5 jours
## d'écart (période < 10 jours) et d'amplitude > 3 points.
func oscillations(u: Array) -> int:
	var ext := []
	for i in range(1, u.size() - 1):
		var a: float = u[i - 1]
		var b: float = u[i]
		var c: float = u[i + 1]
		if (b > a and b >= c) or (b < a and b <= c):
			ext.append(i)
	var n := 0
	for k in range(1, ext.size()):
		if int(ext[k]) - int(ext[k - 1]) < 5 and absf(float(u[ext[k]]) - float(u[ext[k - 1]])) > 0.03:
			n += 1
	return n


func active_firms() -> int:
	var n := 0
	for f in g._economy.firms.values():
		var b = g._bld.get(int(f.bld))
		if b != null and int(b.kind) >= 2 and int(b.kind) <= 5:
			n += 1
	return n


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	# --- T-SIM-01 ---
	var all_ok := true
	var all_osc := true
	var lines := []
	for s in n_seeds:
		await city(s)
		var u := []
		var out := 0
		var lo := 1.0
		var hi := 0.0
		for d in n_days:
			await day()
			if d > 0 and d % 90 == 0:   # séquence suivante : sauvegarde v11 puis reprise
				g._save(6)
				await frames(1)
				await g._load(6)
				await frames(1)
			if d >= 30:
				var x: float = float(g._unemployment)
				u.append(x)
				lo = minf(lo, x)
				hi = maxf(hi, x)
				if x < 0.03 or x > 0.20:   # jours hors de la plage de 07 (plancher : constat)
					out += 1
		var osc := oscillations(u)
		all_ok = all_ok and hi <= 0.20
		all_osc = all_osc and osc == 0
		lines.append("graine %d : chômage %.1f à %.1f %%, %d jour(s) hors bornes, %d oscillation(s), %d habitants, %d entreprises" % [s, lo * 100.0, hi * 100.0, out, osc, g._pop, active_firms()])
		print("MESURE T-SIM-01 " + lines[-1])
	check("T-SIM-01 : %d graines × %d jours : chômage au plus 20 %% après l'installation" % [n_seeds, n_days], all_ok, "; ".join(lines))
	print("CONSTAT T-SIM-01 plancher de 3 % (D-272) : " + "; ".join(lines))
	check("T-SIM-01 : aucune oscillation de période < 10 jours et d'amplitude > 3 points", all_osc)

	# --- T-SIM-03 --- partie témoin (choc = false) puis 30 % des entreprises fermées (choc = true).
	var ratios := []
	var after := 0
	var end_f := 0
	var u_max := 0.0
	var n_close := 0
	for choc in [false, true]:
		await city(77)
		for d in 60:
			await day()
		var firms := []
		for f in g._economy.firms.values():
			var b = g._bld.get(int(f.bld))
			if b != null and int(b.kind) >= 2 and int(b.kind) <= 5:
				firms.append(int(f.bld))
		firms.shuffle()
		n_close = int(round(firms.size() * 0.3)) if choc else 0
		for k in n_close:
			g._economy.bankrupt(int(firms[k]))
		await day()
		after = active_firms()
		u_max = 0.0
		for d in 90:
			await day()
			u_max = maxf(u_max, float(g._unemployment))
		end_f = active_firms()
		ratios.append(float(end_f) / float(maxi(1, after)))
		print("MESURE T-SIM-03 %s : %d entreprises actives → %d à 90 jours (%.0f %%), chômage %.1f %%, pic %.1f %%" % ["choc" if choc else "témoin", after, end_f, ratios[-1] * 100.0, float(g._unemployment) * 100.0, u_max * 100.0])
	check("T-SIM-03 : 30 %% des entreprises fermées (%d) : la spirale s'arrête (actives à 90 jours, part ≥ témoin − 10 points)" % n_close,
		float(ratios[1]) >= float(ratios[0]) - 0.10, "(choc %.0f %%, témoin %.0f %%)" % [float(ratios[1]) * 100.0, float(ratios[0]) * 100.0])
	check("T-SIM-03 : chômage revenu sous 20 % en 90 jours", float(g._unemployment) < 0.20, "(%.1f %% à 90 jours, pic %.1f %%)" % [float(g._unemployment) * 100.0, u_max * 100.0])
	print("MESURE durée totale : %d s" % int((Time.get_ticks_msec() - t0) / 1000))
	print("TEST v11 simulation : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)
