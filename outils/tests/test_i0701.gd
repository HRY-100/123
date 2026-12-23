extends SceneTree
## Intervention I-07-01 : satisfaction en sept dimensions (09 §8 ; 05_06 §C.7 ; P5.6-D2).
##
## - T-SOC-05 : moral moyen à ± 3 points de l'ancienne formule (révision 17, réglage A + B) ;
## - exigence progressive (A + B) conservée : − 0,2 × pop ÷ EXPECT_POP ;
## - T-SOC-04 : pollution seule augmentée → la dimension environnement baisse nettement, les
##   autres peu, la globale moins que l'environnement ;
## - dimensions nouvelles : cibles par bâtiment, inertie de 20 % par jour ;
## - T-SOC-13 : sauvegarde et chargement → b.sat à ± 0,02.
##     godot --headless --path . -s res://outils/tests/test_i0701.gd

var g
var t := 0.0
var started := false
var ok := 0
var ko := 0
var N := 64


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


func moyennes(g) -> Array:
	var s := 0.0
	var n := 0
	for b in g._bld.values():
		if int(b.kind) == g.Z_RES and g._citizens.hh.n > 0:
			s += float(b.sat)
			n += 1
	return [s / maxf(1.0, n), n]


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	await g._new_game(0, "Moral", 900000.0)
	N = g.N
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	for k in 3:
		await day()
	var S = g._satisf
	S.on_day(true)
	g._fx_sat()
	var nouv: Array = moyennes(g)
	var sat_new := {}
	for bid in g._bld:
		sat_new[bid] = float(g._bld[bid].sat)
	print("CALAGE logement %.4f finances %.4f relations %.4f écart moyen %.4f" % [S.city[S.LOG], S.city[S.FIN], S.city[S.REL], S.shift_avg])
	g._satisf = null
	g._fx_sat()
	var anc: Array = moyennes(g)
	g._satisf = S
	g._fx_sat()
	check("T-SOC-05 : moral moyen à ± 3 points de l'ancienne formule", absf(nouv[0] - anc[0]) <= 0.03, "(%.1f %% contre %.1f %%, %d logements)" % [100.0 * nouv[0], 100.0 * anc[0], int(nouv[1])])

	# Sept dimensions écrites pour chaque logement, bornées.
	var ok_dims := true
	var nres := 0
	for b in g._bld.values():
		if int(b.kind) != g.Z_RES:
			continue
		nres += 1
		var d = b.get("dims")
		if not (d is PackedFloat32Array) or (d as PackedFloat32Array).size() != 7:
			ok_dims = false
			break
		for v in d:
			ok_dims = ok_dims and v >= 0.0 and v <= 1.0
	check("sept dimensions dans [0, 1] pour chaque logement", nres > 0 and ok_dims)

	# Exigence progressive conservée.
	var pop0: float = g._pop
	g._pop = 0
	g._fx_sat()
	var s0 := {}
	for bid in g._bld:
		s0[bid] = float(g._bld[bid].sat)
	g._pop = int(g.EXPECT_POP)
	g._fx_sat()
	var ecart_ok := 0
	var vus := 0
	for bid in g._bld:
		var b = g._bld[bid]
		if int(b.kind) != g.Z_RES:
			continue
		var a: float = s0[bid]
		var z: float = float(b.sat)
		if a > 0.21 and a < 0.99 and z > 0.01:
			vus += 1
			ecart_ok += int(absf((a - z) - 0.2) < 1e-4)
	g._pop = pop0
	g._fx_sat()
	check("exigence progressive (A + B) : − 0,2 à EXPECT_POP habitants", vus > 0 and ecart_ok == vus, "(%d / %d logements)" % [ecart_ok, vus])

	# T-SOC-04 : pollution seule augmentée.
	var avant: PackedFloat32Array = S.city.duplicate()
	var sat_av: float = g._avg_sat
	var pol0: PackedFloat32Array = g._pollution.duplicate()
	for i in g._pollution.size():
		g._pollution[i] = minf(1.0, float(g._pollution[i]) + 0.4)
	g._fx_sat()
	var apres: PackedFloat32Array = S.city.duplicate()
	var glob1: Array = moyennes(g)
	var d_env: float = avant[S.ENV] - apres[S.ENV]
	var autre_max := 0.0
	for k in 7:
		if k != S.ENV:
			autre_max = maxf(autre_max, absf(avant[k] - apres[k]))
	g._pollution = pol0
	g._fx_sat()
	check("T-SOC-04 : pollution + 0,4 → environnement en nette baisse, autres dimensions au plus moitié moins", d_env > 0.1 and autre_max < 0.5 * d_env,
		"(environnement − %.2f ; autre au plus %.2f)" % [d_env, autre_max])
	check("T-SOC-04 : la globale baisse moins que l'environnement", nouv[0] - glob1[0] > 0.0 and nouv[0] - glob1[0] < d_env, "(− %.2f)" % (nouv[0] - glob1[0]))

	# Dimensions nouvelles : inertie de 20 % par jour.
	var hh = g._citizens.hh
	var cible_b := -1
	for h in hh.n:
		if int(hh.hstate[h]) == 0 and S.inert.has(int(hh.home[h])):
			cible_b = int(hh.home[h])
			break
	for h in hh.n:
		if int(hh.home[h]) == cible_b:
			hh.hstate[h] = 2
	var cur: float = float(S.inert[cible_b][0])
	S.on_day()
	var v1: float = float(S.inert[cible_b][0])
	S.on_day(true)
	var tgt: float = float(S.inert[cible_b][0])
	check("logement : impayés → cible plus basse ; la dimension en fait 20 % le premier jour", tgt < cur and absf(v1 - (cur + 0.2 * (tgt - cur))) < 1e-4,
		"(%.3f → %.3f, cible %.3f)" % [cur, v1, tgt])
	check("logement : fonction du ménage (immeuble neuf, effort 20 %, sans impayé : 1 ; impayé : 0,6)",
		absf(S.household_log(100.0, 0.2, 0) - 1.0) < 1e-6 and absf(S.household_log(100.0, 0.2, 2) - 0.6) < 1e-6)
	check("finances : reste à vivre 30 %, sans dette → au moins 1 ; dette de 2 mois → − 0,4",
		S.household_fin(2000.0, 600.0, 0.0, 0.0) >= 0.999 and absf(S.household_fin(2000.0, 600.0, 0.0, 4000.0) - 0.6) < 1e-6)
	# I-07-02 : la dimension relations vient de social.gd (0,5 pendant l'amorçage seulement).
	check("relations : fournies par la vie sociale (I-07-02), dans [0, 1]",
		absf(S._rel(cible_b) - g._social.rel_of(cible_b)) < 1e-6 and float(S.city[S.REL]) >= 0.0 and float(S.city[S.REL]) <= 1.0,
		"(ville %.3f)" % float(S.city[S.REL]))

	# Interface : dimension la plus basse.
	var lo: Array = S.lowest()
	check("Gestion : dimension la plus basse lisible", lo.size() == 2 and int(lo[0]) >= 0 and int(lo[0]) < 7, "(%s %d %%)" % [S.NAMES[int(lo[0])], int(100.0 * float(lo[1]))])

	# T-SOC-13 : sauvegarde et chargement.
	g._fx_sat()
	var avant_sat := {}
	for bid in g._bld:
		avant_sat[bid] = float(g._bld[bid].sat)
	var ninert: int = S.inert.size()
	g._save(6)
	await frames(2)
	await g._load(6)
	await frames(2)
	S = g._satisf
	check("sauvegarde : dimensions nouvelles rechargées", S.inert.size() == ninert, "(%d bâtiments)" % S.inert.size())
	var max_d := 0.0
	var comp := 0
	for bid in g._bld:
		if avant_sat.has(bid) and int(g._bld[bid].kind) == g.Z_RES:
			max_d = maxf(max_d, absf(float(g._bld[bid].sat) - float(avant_sat[bid])))
			comp += 1
	check("T-SOC-13 : au chargement, b.sat égal à la valeur sauvegardée à ± 0,02", comp > 0 and max_d <= 0.02, "(écart maximal %.3f sur %d logements)" % [max_d, comp])
	S.load_data({})
	check("sauvegarde sans section : aucune dimension en mémoire, centre utilisé", S.inert.is_empty())
	await day()
	check("premier jour après : cibles posées", S.inert.size() > 0)

	print("TEST I-07-01 : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)
