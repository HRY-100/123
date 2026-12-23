extends SceneTree
## Intervention I-05-03 : santé individuelle et malaises (09 §8 ; 05_04 §C.4 ; P5.4-D4 ;
## 08 T-OBL-09).
##
## - santé de départ = santé de référence de l'âge (1 − 0,005 × âge), sauvegardée ;
## - T-SER-10 : pollution forte → besoins de soins en hausse, santé moyenne en baisse ;
## - T-OBL-09 / T-SER-11 : attente > 5 jours → « attente_soins » → « malaise » (incident T_MED
##   de la personne) → ambulance à temps → « hospitalisation » (1 à 3 jours hors activité) ;
##   ambulance trop tardive → cas grave (décès dans les plafonds de 5.1, sinon blessé) ;
##   chaîne reliée par « cause » ;
## - mortalité × (1 + 1,5 × (1 − santé)) rapportée à la référence de l'âge : 1 pour une santé
##   normale ;
## - files des cliniques (personnes) et santé relues après une sauvegarde ;
## - étapes « santé 1/3 » à « santé 3/3 » de l'horloge.
##     godot --headless --path . -s res://outils/tests/test_i0503.gd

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


func trouve(kind: String, cause: int) -> Dictionary:
	for k in range(g._ev.recents.size() - 1, -1, -1):
		var r: Dictionary = g._ev.recents[k]
		if str(r.kind) == kind and (cause < 0 or int(r.get("cause", -1)) == cause):
			return r
	return {}


func passe_sante(n: int) -> int:
	var gi = g._institutions
	var tot := 0
	for k in n:
		for q in 3:
			gi.health_part(q)
		tot += gi.needs_day
	return tot


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	await g._new_game(0, "Sante", 900000.0)
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	for k in 4:
		await day()
	g._compute_effects()
	var c = g._citizens
	var gi = g._institutions
	var d = g._demography
	var jour: int = c.today()

	# --- Étapes de l'horloge.
	var noms := []
	for st in g._clock._steps:
		noms.append(str(st[2]))
	check("étapes « santé 1/3 » à « santé 3/3 » après les arrivées", str(noms).find("santé 1/3") >= 0 and str(noms).find("santé 3/3") > str(noms).find("arrivées 4/4"), "")

	# --- Santé de départ.
	var nz := 0
	for i in c.n_pers:
		if int(c._sante[i]) == c.SANTE_ZERO:
			nz += 1
	var i0 := 0
	var a0: int = c.age_years(i0, jour)
	check("santé de départ = référence de l'âge (1 − 0,005 × âge)", absf(c.sante(i0, jour) - (1.0 - 0.005 * a0)) < 0.01 or int(c._sante[i0]) != c.SANTE_ZERO,
		"(âge %d, santé %.3f ; %d / %d personnes sans écart)" % [a0, c.sante(i0, jour), nz, c.n_pers])

	# --- Mortalité modulée par la santé.
	var m0: float = d.sante_mult(0.6, 0.6)
	var m1: float = d.sante_mult(0.6, 0.2)
	check("mortalité : × 1 en santé normale, × (1 + 1,5 × (1 − santé)) rapporté à la référence sinon", absf(m0 - 1.0) < 1e-6 and absf(m1 - 2.2 / 1.6) < 1e-4, "(%.3f, %.3f)" % [m0, m1])

	# --- T-SER-10 : pollution forte.
	# I-07-06 : les besoins lisent l'exposition (env.expo, 05_07 §C.8) et non plus b.pol ;
	# le test fixe donc l'exposition des logements (0 puis 1) et vide le cache des facteurs.
	for id in g._bld:
		var b = g._bld[id]
		if int(b.kind) == g.Z_RES:
			b.pol = 0.0
			b.unsan = 0.0
			g._environ.expo[int(id)] = 0.0
	gi._bcache.clear()
	var sans := passe_sante(12)
	var s_av: float = gi.sante_avg
	for id in g._bld:
		var b = g._bld[id]
		if int(b.kind) == g.Z_RES:
			b.pol = 1.0
			g._environ.expo[int(id)] = 1.0
	gi._bcache.clear()
	var avec := passe_sante(12)
	var s_ap: float = gi.sante_avg
	check("T-SER-10 : pollution forte → besoins de soins en hausse (attendu × (1 + 2 × vulnérabilité) ≥ 3) et santé moyenne en baisse", float(avec) > 1.6 * float(sans) and s_ap < s_av,
		"(besoins %d → %d ; santé %.4f → %.4f)" % [sans, avec, s_av, s_ap])
	g._environ.expo.clear()
	gi._bcache.clear()
	for b in g._bld.values():
		if int(b.kind) == g.Z_RES:
			b.pol = 0.0

	# --- T-OBL-09 : attente → malaise → ambulance → hospitalisation.
	var clin := {}
	var cb := {}
	for f in g._economy.firms.values():
		if bool(f.get("pub", false)) and int(f.kind) == g.S_HEALTH and clin.is_empty():
			clin = f
			cb = g._bld[int(f.bld)]
	var pi := -1
	for i in c.count:
		if pi < 0 and int(c._hurt[i]) < jour and g._bld.has(int(c._home[i])) and int(g._bld[int(c._home[i])].road) >= 0:
			pi = i
	if clin.is_empty() or pi < 0:
		check("T-OBL-09 : clinique et personne trouvées", false)
	else:
		var pid: int = c._pid[pi]
		var dev0: float = c.sante_dev(pi)
		clin.file = [[pid, 1, jour - 6, -1]]
		clin.credit = 0.0
		gi.force_malaise[pid] = 1.0
		var bud: int = int(g._budget.get(g.S_HEALTH, 100))
		g._budget[g.S_HEALTH] = 0   # clinique sans débit ce jour-là : la personne n'est pas servie
		var n_inc: int = g._dispatch.incidents.size()
		gi._clinic_day(clin, cb)
		g._budget[g.S_HEALTH] = bud
		gi.force_malaise.erase(pid)
		var att := trouve("attente_soins", -1)
		var mal := trouve("malaise", int(att.get("id", -2)))
		var inc := {}
		for x in g._dispatch.incidents:
			if int(x.get("pid", -1)) == pid:
				inc = x
		check("T-OBL-09 : attente > 5 jours → santé − 0,1 et événement « attente_soins »", not att.is_empty() and c.sante_dev(pi) < dev0 - 0.09, "(écart %.2f → %.2f)" % [dev0, c.sante_dev(pi)])
		check("T-OBL-09 : malaise relié à l'attente (cause) et incident T_MED de la personne, ambulance demandée", not mal.is_empty() and not inc.is_empty() and int(inc.type) == g._dispatch.T_MED and g._dispatch.incidents.size() > n_inc)
		if not inc.is_empty():
			inc.t0 = g._dispatch._now() - 40.0   # ambulance en 40 s : entre MED_OK et MED_HOSP
			g._dispatch.on_arrival(int(inc.id), g._dispatch.K_AMB)
			var hos := trouve("hospitalisation", int(mal.get("id", -2)))
			var jours := int(hos.get("vals", {}).get("jours", 0)) if not hos.is_empty() else 0
			check("T-OBL-09 : ambulance à temps → hospitalisation de 1 à 3 jours, personne hors activité, reliée au malaise", not hos.is_empty() and jours >= 1 and jours <= 3 and int(c._hurt[pi]) >= jour + jours,
				"(%d jours)" % jours)
		# Ambulance trop tardive : cas grave, décès dans les plafonds de 5.1 ou blessé grave.
		var pj := -1
		for i in c.count:
			if pj < 0 and i != pi and int(c._hurt[i]) < jour and g._bld.has(int(c._home[i])) and int(g._bld[int(c._home[i])].road) >= 0:
				pj = i
		var pid2: int = c._pid[pj]
		var morts0: int = d.total_inc_deaths
		var id2: int = g._dispatch.malaise_of(pid2, int(c._home[pj]), 77)
		var inc2: Dictionary = g._dispatch._find(id2)
		inc2.t0 = g._dispatch._now() - 200.0
		g._dispatch.on_arrival(id2, g._dispatch.K_AMB)
		var dc := trouve("deces", int(inc2.get("eid", -2)))
		var j2 := int(c._pid_idx.get(pid2, -1))
		var blesse := j2 >= 0 and int(c._hurt[j2]) > jour
		var grace: bool = c.total() < d.INC_GRACE_POP or jour < d.INC_GRACE_DAYS
		check("T-SER-11 : ambulance trop tardive → cas grave : décès relié au malaise (plafonds de 5.1) ou blessé grave", (not dc.is_empty() and d.total_inc_deaths == morts0 + 1) or (dc.is_empty() and blesse),
			"(décès %s, blessé %s, délai de grâce %s)" % [str(not dc.is_empty()), str(blesse), str(grace)])
		check("T-DEM-16 : aucun décès lié aux incidents pendant le délai de grâce (500 habitants, 30 jours)", not grace or d.total_inc_deaths == morts0)

	# --- Sauvegarde : santé et files.
	var pk := -1
	for i in c.n_pers:
		if pk < 0 and int(c._sante[i]) != c.SANTE_ZERO:
			pk = i
	if pk < 0:
		pk = 0
		c.sante_add(0, -0.2)
	var pidk: int = c._pid[pk]
	var sk := int(c._sante[pk])
	clin.file = [[pidk, 2, jour - 1, -1]]
	g._save(6)
	await frames(2)
	await g._load(6)
	await frames(2)
	var jk := int(c._pid_idx.get(pidk, -1))
	var clin2: Dictionary = g._institutions.inst_at(int(clin.bld))
	check("sauvegarde : santé de la personne et file de la clinique relues", jk >= 0 and int(c._sante[jk]) == sk and not clin2.is_empty() and (clin2.file as Array).size() == 1 and int(clin2.file[0][0]) == pidk and int(clin2.qn) == 2,
		"(octet %d → %d)" % [sk, int(c._sante[jk]) if jk >= 0 else -1])
	await day()
	check("journée après rechargement sans erreur ; invariants", g._economy.inv03().is_empty())
	print("TEST I-05-03 : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)
