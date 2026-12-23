extends SceneTree
## I-02-05, audit : flux d'arrivées et de départs du code actuel, dans une copie instrumentée
## (instrumenter_copie.py). Ville de référence (graine 77, _auto_city, 3 000 lots, chantiers
## finis) SANS demande d'installation forcée : la ville se remplit par le flux d'attractivité,
## comme en jeu. 60 jours à × 8 en images réelles ; une ligne par jour.
##     godot --headless --path <copie> -s res://.../sonde_flux.gd -- [--jours 60] [--graine 77]

var g
var c
var t := 0.0
var started := false
var jours := 60
var graine := 77
var demo := {}       # motif → personnes parties (démographie)
var deces := 0
var naissances := 0
var pauses := 0      # arrêts du jeu (dilemmes de mission) levés par la sonde


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for k in a.size():
		if a[k] == "--jours":
			jours = int(a[k + 1])
		if a[k] == "--graine":
			graine = int(a[k + 1])
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)


func attract() -> float:
	var jobs_free := clampf(g._vacancy * 2.0, 0.0, 1.0) if g._jobs > 0 else 0.0
	var a := clampf(0.3 + (g._avg_sat - 0.35) * 1.2 + 0.35 * jobs_free - g._unemployment * 1.2, 0.08, 1.0)
	if g._pop < 300:
		a = maxf(a, 0.45)
	return a


## Ménages (pondérés) dont tous les actifs sont au chômage depuis plus de « ans » années de vie ;
## ménages (pondérés) logés dans un bâtiment de satisfaction < 0,25 ; ménages pondérés au total.
func releve_menages(day: int) -> Array:
	var chom := 0
	var chom_hh := 0
	var insat := 0
	var tot := 0
	for h in c.hh.n:
		var w := int(c.hh.weight[h])
		tot += w
		var act := 0
		var longs := 0
		for k in c.hh.size[h]:
			var i: int = c.hh.member(h, k)
			var st := int(c._status[i])
			if st == 3 or st == 4:
				act += 1
				if st == 4 and int(c._unemp[i]) >= 0 and day - int(c._unemp[i]) > 3:
					longs += 1
		if act > 0 and longs == act:
			chom += w
			chom_hh += 1
		var b = g._bld.get(int(c.hh.home[h]))
		if b != null and float(b.get("sat", 1.0)) < 0.25:
			insat += w
	return [chom, insat, tot, chom_hh]


## Compteurs du prototype de départs (copie prototype_C7.py), sinon zéros.
func proto() -> Dictionary:
	var d = g._demography
	if "proto" in d:
		return (d.proto as Dictionary).duplicate()
	return {"chomage_hh": 0, "chomage_pers": 0, "chomage_plafond": 0, "insat_hh": 0, "insat_pers": 0}


func _depart(r) -> void:
	if str(r.src) == "demography":
		var m := str(r.vals.get("motif", "?"))
		demo[m] = int(demo.get(m, 0)) + int(r.vals.get("personnes", 0))


func _run() -> void:
	g._ui._close_menu()
	seed(graine)
	await g._new_game(0, "Sonde flux", 900000.0)
	c = g._citizens
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._compute_effects()
	g._compute_stats()
	g._ev.subscribe("depart", 99, func(r): _depart(r))
	g._ev.subscribe("deces", 99, func(r): deces += int(r.vals.get("n", 1)))
	g._ev.subscribe("naissance", 99, func(r): naissances += 1)
	print("SONDE ville : %d bâtiments, logements %d, demande %.0f, population %d" % [g._bld.size(), g._housing, g._settle_demand, c.total()])
	print("SONDE jour;pop;logements;libres;menages;demande;attract;chomage;sat;arr_hh;arr_pers;arr_refus;alea_hh;alea_pers;effort_hh;effort_pers;demo_pers;deces;naissances;chom_long_pond;chom_long_hh;insat_pond;menages_pond;ms_jour;c7_dem;dep_chom_hh;dep_chom_pers;chom_plafond;dep_insat_hh;dep_insat_pers")
	var prev: Dictionary = c.sonde.duplicate()
	var pp: Dictionary = proto()
	var demo_prev := 0
	var dec_prev := 0
	var nai_prev := 0
	var d0: int = g._last_day
	g._clock.remise_a_zero_mesures()
	g._set_speed(8.0)
	var t_jour := Time.get_ticks_msec()
	for j in jours:
		while int(g._last_day) < d0 + j + 1:
			if g._sim_speed <= 0.0:   # dilemme de mission : le jeu s'arrête en attendant le maire
				pauses += 1
				g._set_speed(8.0)
			await process_frame
		var day: int = g._last_day
		var s: Dictionary = c.sonde
		var dp := 0
		for v in demo.values():
			dp += int(v)
		var r := releve_menages(day)
		var now := Time.get_ticks_msec()
		print("SONDE %d;%d;%d;%d;%d;%.0f;%.3f;%.3f;%.3f;%d;%d;%d;%d;%d;%d;%d;%d;%d;%d;%d;%d;%d;%d;%d" % [day, c.total(), g._housing, g._housing - c.total(), c.hh.n,
			g._settle_demand, attract(), g._unemployment, g._avg_sat,
			s.arr_hh - prev.arr_hh, s.arr_pers - prev.arr_pers, s.arr_refus - prev.arr_refus, s.alea_hh - prev.alea_hh, s.alea_pers - prev.alea_pers,
			s.effort_hh - prev.effort_hh, s.effort_pers - prev.effort_pers, dp - demo_prev, deces - dec_prev, naissances - nai_prev,
			r[0], r[3], r[1], r[2], now - t_jour]
			+ ";%d;%d;%d;%d;%d;%d" % [int(s.get("c7_dem", 0)) - int(prev.get("c7_dem", 0)), int(proto().chomage_hh) - int(pp.chomage_hh),
			int(proto().chomage_pers) - int(pp.chomage_pers), int(proto().chomage_plafond) - int(pp.chomage_plafond),
			int(proto().insat_hh) - int(pp.insat_hh), int(proto().insat_pers) - int(pp.insat_pers)])
		pp = proto()
		t_jour = now
		prev = s.duplicate()
		demo_prev = dp
		dec_prev = deces
		nai_prev = naissances
	g._set_speed(0.0)
	print("SONDE départs de la démographie par motif : %s" % str(demo))
	# Satisfaction du bâtiment des ménages (pondérés), par tranche de 0,05 ; coût des étapes.
	var hist := []
	hist.resize(20)
	hist.fill(0)
	for h in c.hh.n:
		var b = g._bld.get(int(c.hh.home[h]))
		if b != null:
			hist[mini(19, int(float(b.get("sat", 0.0)) / 0.05))] += int(c.hh.weight[h])
	print("SONDE satisfaction du bâtiment des ménages, tranches de 0,05 : %s" % str(hist))
	print("SONDE coût maximal des étapes (µs) : %s" % str(g._clock.cout_max_us))
	print("SONDE arrêts du jeu levés : %d" % pauses)
	print("SONDE FIN")
	quit(0)


func _process(dt: float) -> bool:
	t += dt
	if not started and g != null and g._booted:
		started = true
		_run()
	return t > 3000.0
