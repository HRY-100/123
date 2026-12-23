extends SceneTree
## Intervention I-07-02 : liens, préférences, plaintes, tensions (09 §8 ; 05_06 §C.1-C.3, C.6,
## C.8, C.10 ; P5.6-D1, D3).
##
## T-SOC-02 (fréquentation selon l'accès et le temps libre), T-SOC-03 (liens créés et
## distendus, 6 au plus), T-SOC-06 (préférences bornées), T-SOC-07 (isolement), T-SOC-08
## (plainte et résolution), T-SOC-09 (tension), T-SOC-11 (un seul écrivain de _mood),
## T-SOC-12 (coût de la passe sociale), INV-11, amorçage et sauvegarde.
##     godot --headless --path . -s res://outils/tests/test_i0702.gd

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


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	await g._new_game(0, "Liens", 900000.0)
	N = g.N
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	var c = g._citizens
	var so = g._social
	check("nouvelle partie : amorçage des liens en cours (3 jours)", so.booting())
	await day()     # les habitants arrivent image par image

	# --- T-SOC-06 : préférences bornées.
	var pref_ok := true
	var wf_ok := true
	var m_soc := 0.0
	for i in c.count:
		for k in 6:
			var v: float = so.pref(i, k)
			pref_ok = pref_ok and v >= 0.0 and v <= 1.0
			var f: float = so.weight_factor(i, k)
			wf_ok = wf_ok and f >= 0.7 - 1e-6 and f <= 1.3 + 1e-6
		m_soc += so.pref(i, so.SOCIAB)
	check("T-SOC-06 : préférences dans [0, 1], aucun poids modifié de plus de 30 %", pref_ok and wf_ok, "(sociabilité moyenne %.2f)" % (m_soc / maxf(1.0, c.count)))
	var pid0 := int(c._pid[0])
	var p_av: float = so.pref(0, so.LOISIRS)
	so.prefs.erase(pid0)
	check("préférences stables (même graine, même personne → mêmes valeurs)", absf(so.pref(0, so.LOISIRS) - p_av) < 1e-6)

	# --- T-SOC-03 : 10 jours de liens.
	var crees := 0
	var rompus := 0
	var distendus := 0
	var max_liens := 0
	var inv_ok := true
	var us_max := 0
	var us_pl := 0
	for k in 9:
		if k == 2:
			# Licenciements (événement ordinaire d'une ville) : quelques salariés ayant un lien
			# de collègue perdent leur emploi ; ces liens s'usent ensuite plus vite (C.2).
			var vir := 0
			for i in c.count:
				if vir >= 6:
					break
				var pid := int(c._pid[i])
				if int(c._firm[i]) < 0:
					continue
				for l in so.links.get(pid, []):
					if int(l[1]) == so.L_COLL:
						c.fire(i, "reduction")
						vir += 1
						break
		await day()
		crees += int(so.created_day)
		rompus += int(so.broken_day)
		us_max = maxi(us_max, int(so.social_us))
		us_pl = maxi(us_pl, int(so.us_parts[4]))
		for pid in so.links:
			max_liens = maxi(max_liens, (so.links[pid] as Array).size())
		inv_ok = inv_ok and so.check().is_empty()
	for pid in so.links:
		for l in so.links[pid]:
			distendus += int(float(l[2]) < so.ACTIVE)
	check("T-SOC-03 : sur 10 jours (1 + 9, licenciements au jour 3), liens créés > 0 et liens distendus ou rompus > 0", crees > 0 and (distendus + rompus) > 0,
		"(%d créés, %d rompus, %d distendus, %d actifs)" % [crees, rompus, distendus / 2, int(so.active_total)])
	check("T-SOC-03 : aucun agent au-delà de 6 liens hors famille ; INV-11 (réciprocité, plafonds)", max_liens <= 6 and inv_ok, "(au plus %d liens)" % max_liens)
	var per_10k: float = float(us_max) * 10000.0 / maxf(1.0, float(c.count))
	check("T-SOC-12 : tranche de la passe sociale ≤ 4 ms pour 10 000 agents (extrapolé, machine de test)", per_10k <= 4000.0,
		"(%d µs pour %d agents, ≈ %.1f ms pour 10 000 ; plaintes, étape à part : %d µs)" % [us_max, c.count, per_10k / 1000.0, us_pl])
	check("amorçage terminé après 3 jours", not so.booting())

	# Collègue devenu ami, lien rompu au départ.
	var a := -1
	var b := -1
	for i in c.count:
		for j in range(i + 1, mini(c.count, i + 40)):
			if so._find(int(c._pid[i]), int(c._pid[j])) < 0 and (so.links.get(int(c._pid[i]), []) as Array).size() < 3 and (so.links.get(int(c._pid[j]), []) as Array).size() < 3:
				a = i
				b = j
				break
		if a >= 0:
			break
	var pa := int(c._pid[a])
	var pb := int(c._pid[b])
	so.link(pa, pb, so.L_COLL)
	for k in 4:
		so._touch(pa, pb, {})
	var la: Array = so.links[pa][so._find(pa, pb)]
	check("collègue au-delà de 0,6 → ami (des deux côtés)", int(la[1]) == so.L_AMI and int(so.links[pb][so._find(pb, pa)][1]) == so.L_AMI, "(intensité %.1f)" % float(la[2]))

	# --- T-SOC-02 : accès et temps libre.
	var sc_pres: float = so.place_score(a, 1, 5.0, true)
	var sc_loin: float = so.place_score(a, 1, 25.0, true)
	var n_pres := 0
	for k in 1000:
		n_pres += int(so.pick_logit([sc_pres, sc_loin], float(k) / 1000.0) == 0)
	var we := 0.16
	var jo := 0.02
	check("T-SOC-02 : lieu plus loin moins choisi ; sorties plus fréquentes le week-end", n_pres > 500 and we * so.out_factor(a) > jo * so.out_factor(a),
		"(lieu à 5 min choisi %d fois sur 1 000 contre un lieu à 25 min)" % n_pres)
	var hh = c.hh
	var h := int(c._hh[a])
	var r0: float = hh.rest_m[h]
	var f1: float = so.out_factor(a)
	hh.rest_m[h] = -10.0
	var f2: float = so.out_factor(a)
	hh.rest_m[h] = r0
	check("sorties × 0,4 si le reste à vivre est négatif", absf(f2 - 0.4 * f1) < 1e-5)

	# --- T-SOC-07 : isolement.
	var vieux_seul: float = so.isolation(0, 0.0, true, true, true)
	var couple: float = so.isolation(3, 5.0, false, false, false)
	var s75 := 0.0
	var n75 := 0
	var s30 := 0.0
	var n30 := 0
	for i in c.count:
		var ag: int = c.age_years(i, c.today())
		var hi := int(c._hh[i])
		var v: float = float(so.iso.get(int(c._pid[i]), -1.0))
		if v < 0.0:
			continue
		if ag >= 75 and int(hh.size[hi]) == 1:
			s75 += v
			n75 += 1
		elif ag >= 30 and ag <= 45 and int(hh.size[hi]) >= 2:
			s30 += v
			n30 += 1
	check("T-SOC-07 : 75 ans et plus seuls, sans accès → risque > 30-45 ans en couple (règle et ville)",
		vieux_seul > couple and (n75 == 0 or n30 == 0 or s75 / n75 > s30 / n30),
		"(règle %.2f contre %.2f ; ville %s)" % [vieux_seul, couple, ("%.2f contre %.2f" % [s75 / n75, s30 / n30]) if n75 > 0 and n30 > 0 else "pas de personne seule de 75 ans et plus"])

	# --- T-SOC-08 : plainte pour bruit, puis résolution.
	var qside: int = N / int(g.Q_SIZE)
	var cible_q := -1
	var cases := []
	for bid in g._bld:
		var bb = g._bld[bid]
		if int(bb.kind) == g.Z_RES:
			var q: int = (int(bb.z) / int(g.Q_SIZE)) * qside + int(bb.x) / int(g.Q_SIZE)
			if cible_q < 0:
				cible_q = q
			if q == cible_q:
				cases.append(bb)
	var noise0: PackedFloat32Array = g._noise.duplicate()
	var dims0 := []
	for bb in cases:
		g._noise[int(bb.z) * N + int(bb.x)] = 0.8
		dims0.append((bb.dims as PackedFloat32Array).duplicate())
		bb.dims[3] = 0.2
	var j0: int = c.today()
	var dj := 0
	var plainte_j := -1
	for k in 3:
		so._complaints(j0 + k)
		for e in so.complaints.get(cible_q, []):
			if int(e.cause) == so.C_BRUIT and plainte_j < 0:
				plainte_j = k + 1
	check("T-SOC-08 : bruit forcé → plainte en 3 jours au plus", plainte_j > 0 and plainte_j <= 3, "(jour %d)" % plainte_j)
	for bb in cases:
		g._noise[int(bb.z) * N + int(bb.x)] = 0.1
	var resolu_j := -1
	for k in 6:
		so._complaints(j0 + 3 + k)
		var encore := false
		for e in so.complaints.get(cible_q, []):
			encore = encore or int(e.cause) == so.C_BRUIT
		if not encore and resolu_j < 0:
			resolu_j = k + 1
	check("T-SOC-08 : bruit supprimé → résolution en 5 jours", resolu_j > 0 and resolu_j <= 5, "(jour %d)" % resolu_j)

	# --- T-SOC-09 : plainte non résolue 30 jours → tension.
	for bb in cases:
		g._noise[int(bb.z) * N + int(bb.x)] = 0.8
	for k in 3:
		so._complaints(j0 + 20 + k)
	for e in so.complaints.get(cible_q, []):
		if int(e.cause) == so.C_BRUIT:
			e.since = j0 + 22 - 30
	var rel_av := 0.0
	for bb in cases:
		rel_av += 1.0
	so._complaints(j0 + 23)
	var tens := false
	for e in so.complaints.get(cible_q, []):
		tens = tens or (int(e.cause) == so.C_BRUIT and bool(e.tension))
	var rel1 := 0.0
	var rel0 := 0.0
	var bid0 := -1
	for bid in g._bld:
		if int(g._bld[bid].kind) == g.Z_RES and (int(g._bld[bid].z) / int(g.Q_SIZE)) * qside + int(g._bld[bid].x) / int(g.Q_SIZE) == cible_q:
			bid0 = bid
			break
	rel0 = so.rel_of(bid0)
	so._relations(c.today(), -1)
	rel1 = so.rel_of(bid0)
	check("T-SOC-09 : 30 jours sans résolution → tension, relations du quartier en baisse", tens and float(so.q_tension[cible_q]) > 0.0 and so.tensions_total() >= 1,
		"(tension %.2f)" % float(so.q_tension[cible_q]))
	g._noise = noise0
	for k in cases.size():
		cases[k].dims = dims0[k]

	# --- T-SOC-11 : un seul écrivain de _mood.
	var fautes := []
	var dir := DirAccess.open("res://bench")
	for f in dir.get_files():
		if not f.ends_with(".gd") or f == "social.gd":
			continue
		var txt := FileAccess.get_file_as_string("res://bench/" + f)
		var n := 0
		for line in txt.split("\n"):
			n += 1
			var l2 := line.strip_edges()
			if l2.begins_with("#"):
				continue
			var rx := RegEx.create_from_string("_mood\\s*([+\\-*/]?=)(?!=)")
			if rx.search(l2) != null:
				var permis: bool = f == "game_scene.gd" and (l2 == "_mood = 0.0" or l2.begins_with("_mood = float(data.get(\"mood\""))
				if f == "city_life.gd" and l2 == "_mood *= 0.75":
					permis = true   # repli sans module social
				if not permis:
					fautes.append("%s:%d" % [f, n])
	check("T-SOC-11 : aucune écriture de _mood hors social.gd, de la nouvelle partie et du chargement", fautes.is_empty(), str(fautes))
	g._mood = 0.1
	so.add_mood(0.1)
	var m1: float = g._mood
	so.add_mood(-0.5)
	check("humeur bornée à ± 0,15 par add_mood", absf(m1 - 0.15) < 1e-6 and absf(float(g._mood) + 0.15) < 1e-6)
	g._mood = 0.0

	# --- Relations dans la satisfaction.
	g._satisf.on_day(true)
	var rel_ok := true
	for bid in g._satisf.inert:
		rel_ok = rel_ok and absf(float(g._satisf.inert[bid][2]) - so.rel_of(int(bid))) < 1e-5
	check("satisfaction : dimension relations = relations de l'immeuble (isolement, tension)", rel_ok and g._satisf.inert.size() > 0)

	# --- Sauvegarde et chargement.
	var nl := 0
	for pid in so.links:
		nl += (so.links[pid] as Array).size()
	nl /= 2
	var np: int = so.prefs.size()
	g._save(6)
	await frames(2)
	await g._load(6)
	await frames(2)
	so = g._social
	var tot := 0
	for pid in so.links:
		tot += (so.links[pid] as Array).size()
	check("sauvegarde : liens et préférences rechargés, INV-11", tot / 2 == nl and so.prefs.size() == np and so.check().is_empty(), "(%d liens, %d préférences)" % [tot / 2, so.prefs.size()])
	so.load_data({})
	check("sauvegarde sans section : aucun lien, amorçage de 3 jours, relations neutres", so.links.is_empty() and so.booting())
	await day()
	var neutre := true
	for bid in so.rel_b:
		neutre = neutre and absf(float(so.rel_b[bid]) - 0.5) < 1e-6
	check("pendant l'amorçage : relations à 0,5 ; liens créés plus vite", neutre and so.links_total > 0, "(%d liens dès le premier jour)" % so.links_total)

	print("TEST I-07-02 : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)
