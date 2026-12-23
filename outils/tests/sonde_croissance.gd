extends SceneTree
## I-02-05, réalisation : garde-fou de croissance sur 60 jours (feuille de route 09 §I-02-05).
## Même ville que la sonde de l'audit (sonde_flux.gd : graine 77, _auto_city, 3 000 lots,
## chantiers finis, sans demande d'installation forcée), jouée à × 8 en images réelles. Lit le
## code tel qu'il est (aucune instrumentation) : arrivées et départs comptés sur le bus
## (« arrivee », « depart » par motif). Ne sauvegarde rien : peut tourner dans le projet (menu des tests).
##     godot --headless --path <copie> -s res://outils/tests/sonde_croissance.gd -- [--jours 60] [--graine 77] [--minutes 10] [--vitesse 8]
## Correctif du 15 déc. : la ligne d'un jour attend que toutes ses étapes soient faites
## (horloge vide). Avant, elle était écrite dès la première étape du jour, avant les arrivées
## (colonnes arrivées et départs à 0, « arr_voulues » à −1). --minutes : arrêt après ce temps réel.
## --vitesse : vitesse du jeu (8 par défaut, comme la mesure de l'audit ; 10, 20 ou 40 pour aller
## plus vite, sans changer le jeu : _set_speed accepte toute valeur).

var g
var c
var t := 0.0
var started := false
var jours := 60
var graine := 77
var vitesse := 8.0
var minutes := 0.0   # 0 : pas de limite de temps réel
var decales := 0      # jours dont les étapes n'étaient pas finies avant le jour suivant
var arr := {}        # jour → [ménages, personnes] arrivés (motif → ménages)
var arr_motif := {}
var dep := {}        # motif → personnes parties
var dep_hh := {}     # motif → ménages partis
var dep_jour := {}   # jour → {motif: ménages}
var pauses := 0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for k in a.size():
		if a[k] == "--jours":
			jours = int(a[k + 1])
		if a[k] == "--graine":
			graine = int(a[k + 1])
		if a[k] == "--vitesse":
			vitesse = float(a[k + 1])
		if a[k] == "--minutes":
			minutes = float(a[k + 1])
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)


func _arrivee(r) -> void:
	var j := int(r.day)
	if not arr.has(j):
		arr[j] = [0, 0]
	arr[j][0] += int(r.vals.get("n", 1))
	arr[j][1] += int(r.vals.get("personnes", 0))
	var m := str(r.vals.get("motif", "?"))
	arr_motif[m] = int(arr_motif.get(m, 0)) + int(r.vals.get("n", 1))


func _depart(r) -> void:
	var m := str(r.vals.get("motif", "?"))
	dep[m] = int(dep.get(m, 0)) + int(r.vals.get("personnes", 0))
	dep_hh[m] = int(dep_hh.get(m, 0)) + int(r.vals.get("n", 1))
	var j := int(r.day)
	if not dep_jour.has(j):
		dep_jour[j] = {}
	dep_jour[j][m] = int(dep_jour[j].get(m, 0)) + int(r.vals.get("n", 1))


func _run() -> void:
	g._ui._close_menu()
	seed(graine)
	await g._new_game(0, "Sonde croissance", 900000.0)
	c = g._citizens
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._compute_effects()
	g._compute_stats()
	g._ev.subscribe("arrivee", 99, func(r): _arrivee(r))
	g._ev.subscribe("depart", 99, func(r): _depart(r))
	print("SONDE ville : %d bâtiments, logements %d, demande %.0f, population %d" % [g._bld.size(), g._housing, g._settle_demand, c.total()])
	print("SONDE jour;pop;logements;libres;menages;demande;attract;chomage;arr_voulues;arr_hh;arr_pers;dep_chomage;dep_effort;dep_autres;plafond_chomage_restant;ms_jour")
	var d0: int = g._last_day
	g._clock.remise_a_zero_mesures()
	g._set_speed(vitesse)
	var t_jour := Time.get_ticks_msec()
	var t_debut := t_jour
	var fait := 0
	for j in jours:
		var cible: int = d0 + j + 1
		while int(g._last_day) < d0 + j + 1:
			if g._sim_speed <= 0.0:   # dilemme de mission : le jeu s'arrête en attendant le maire
				pauses += 1
				g._set_speed(vitesse)
			await process_frame
		# Toutes les étapes du jour faites (arrivées 1/4 à 4/4, démographie) et enregistrements
		# livrés (fin de journée) : l'horloge n'a plus rien en attente pour ce jour.
		while g._clock.pending() > 0 and int(g._last_day) == cible:
			await process_frame
		if int(g._last_day) != cible:
			decales += 1
		var day: int = cible
		var a: Array = arr.get(day, [0, 0])
		var dj: Dictionary = dep_jour.get(day, {})
		var autres := 0
		for m in dj:
			if m != "chomage" and m != "effort":
				autres += int(dj[m])
		var now := Time.get_ticks_msec()
		print("SONDE %d;%d;%d;%d;%d;%.0f;%.3f;%.3f;%d;%d;%d;%d;%d;%d;%d;%d" % [day, c.total(), g._housing, g._housing - c.total(), c.hh.n,
			g._settle_demand, g._attract, g._unemployment, c._arr_n if c._arr_day == day else -1, a[0], a[1],
			int(dj.get("chomage", 0)), int(dj.get("effort", 0)), autres, g._demography.unemp_cap, now - t_jour])
		t_jour = now
		fait += 1
		if minutes > 0.0 and now - t_debut >= minutes * 60000.0:
			break
	g._set_speed(0.0)
	var tot_arr_hh := 0
	var tot_arr_p := 0
	for jj in arr:
		tot_arr_hh += int(arr[jj][0])
		tot_arr_p += int(arr[jj][1])
	print("SONDE vitesse x%s ; jours joués : %d en %.1f min ; population finale %d ; ménages %d" % [str(vitesse), fait, (Time.get_ticks_msec() - t_debut) / 60000.0, c.total(), c.hh.n])
	print("SONDE arrivées en tout : %d ménages, %d personnes" % [tot_arr_hh, tot_arr_p])
	print("SONDE jours dont les étapes débordaient sur le suivant : %d" % decales)
	g._set_speed(0.0)
	print("SONDE arrivées par motif (ménages) : %s" % str(arr_motif))
	print("SONDE départs par motif (personnes) : %s" % str(dep))
	print("SONDE départs par motif (ménages) : %s" % str(dep_hh))
	print("SONDE départs pour chômage retenus par le plafond : %d" % int(g._demography.total_unemp_capped))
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
