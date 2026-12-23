extends SceneTree
## Intervention I-02-02 : ménages pondérés et population unique (09 §5, décision D3 ; décisions
## D-10 A et D-11 A du 13 déc. 2026 ; 05_01 §E.1, §E.2 ; 07_01 §7.3 étape 5).
##
## - Migration, étape 5 (fonctions pures) : habitants « fantômes » de ville_6 devenus de vrais
##   ménages, population migrée = ancien « residents » à un ménage près, logements sans
##   débordement, migration reproductible ; grande ville au-delà du plafond d'agents :
##   ménages pondérés, plafond d'enregistrements, place manquante comptée comme départs.
## - T-DEM-10 : ville avec indiv_max abaissé à 500 : population exacte, enregistrements
##   ≤ HH_RECORDS_MAX, comptes pondérés exacts, fusion, détachement (expulsion), agrégats
##   comparés à ceux de la même ville sans pondération (± 2 %).
## - T-DEM-06 étendu : sauvegarde et rechargement des poids, formations et personnes sans agent.
## - T-DEM-07 / INV-01 : population affichée = Σ taille × poids à chacun de 100 jours simulés.
## Emplacement 4, nettoyé à la fin.
##     godot --headless --path . -s res://outils/tests/test_i0202.gd

const SaveMigrations = preload("res://bench/save_migrations.gd")
const Cit = preload("res://bench/citizens.gd")
const FIXTURES := "res://outils/tests/sauvegardes_v10/"

var g
var c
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


func _effacer(s: int) -> void:
	var dir := DirAccess.open("user://")
	for fname in dir.get_files():
		if fname.begins_with("ville_%d." % s):
			dir.remove(fname)


func _fixture(nom: String) -> Dictionary:
	var raw := FileAccess.get_file_as_string(FIXTURES + nom)
	return JSON.parse_string(raw)


func _b(p: Dictionary, k: String) -> PackedByteArray:
	return Marshalls.base64_to_raw(str(p.get(k, "")))


## Comptes recalculés personne par personne et comparés à ceux que citizens.gd tient à jour ;
## liens personne ↔ ménage ↔ logement. Renvoie "" si tout est exact, sinon ce qui diffère.
func _exact() -> String:
	var H = c.hh
	var faux := []
	var gt := 0
	var ga := 0
	var ge := 0
	var ia := 0
	var ie := 0
	var hn := {}
	var ha := {}
	var he := {}
	for i in c.n_pers:
		var w: int = c._w(i)
		var home: int = c._home[i]
		hn[home] = int(hn.get(home, 0)) + w
		var agent: bool = i < c.count
		if not agent:
			gt += w
		if c._age[i] == 1:
			ha[home] = int(ha.get(home, 0)) + w
			if agent:
				ia += 1
			else:
				ga += w
			if c._job[i] == 1:
				he[home] = int(he.get(home, 0)) + w
				if agent:
					ie += 1
				else:
					ge += w
	if gt != int(c.grp_total) or ga != int(c.grp_adults) or ge != int(c.grp_employed):
		faux.append("pondérés %d/%d %d/%d %d/%d" % [gt, int(c.grp_total), ga, int(c.grp_adults), ge, int(c.grp_employed)])
	if ia != c.ind_adults or ie != c.ind_employed:
		faux.append("agents %d/%d %d/%d" % [ia, c.ind_adults, ie, c.ind_employed])
	for pair in [[hn, c._home_n, "logés"], [ha, c._home_adults, "actifs"], [he, c._home_emp, "employés"]]:
		var a: Dictionary = pair[0]
		var b: Dictionary = pair[1]
		var diff := 0
		for k in a.keys():
			diff += int(int(b.get(k, 0)) != int(a[k]))
		for k in b.keys():
			diff += int(int(b[k]) != 0 and not a.has(k))
		if diff > 0:
			faux.append("%s : %d immeubles faux" % [pair[2], diff])
	var liens := 0
	var tailles := 0
	var meles := 0
	for h in H.n:
		tailles += H.size[h]
		var agents := 0
		for k in H.size[h]:
			var i: int = H.member(h, k)
			if i < 0 or i >= c.n_pers or c._hh[i] != h or c._home[i] != H.home[h]:
				liens += 1
			agents += int(i < c.count)
		if H.size[h] == 0 or (agents != 0 and agents != H.size[h]) or (agents > 0 and H.weight[h] != 1) or H.weight[h] < 1:
			meles += 1
	if liens > 0 or tailles != c.n_pers or meles > 0:
		faux.append("liens %d faux, Σ tailles %d / %d personnes, %d ménages mêlés, vides ou de poids faux" % [liens, tailles, c.n_pers, meles])
	if c.total() != c.households_total():
		faux.append("population %d ≠ Σ taille × poids %d" % [c.total(), c.households_total()])
	return "" if faux.is_empty() else str(faux)


func _agregats() -> Dictionary:
	c.hh.compute(c)
	var pop: int = c.total()
	var men := 0
	for h in c.hh.n:
		men += int(c.hh.weight[h])
	return {"pop": pop, "adultes": float(c.adults) / maxf(1.0, pop), "emploi": float(c.employed) / maxf(1.0, c.adults),
		"revenu": float(c.hh.median_income), "taille": float(pop) / maxf(1.0, men)}


func _ville(indiv: int, nom: String) -> void:
	await g._new_game(0, nom, 900000.0)
	c = g._citizens
	c.indiv_max = indiv
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	g._set_speed(4.0)
	await create_timer(14.0).timeout
	g._set_speed(0.0)
	await frames(2)


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	c = g._citizens
	var ctx: Dictionary = g._save_ctx()

	# --- 1. Migration, étape 5 (fonctions pures).
	var src6 := _fixture("ville_6.json")
	var res6 := int(round(float(src6.get("residents", 0.0))))
	var n6 := int(src6.people.n)
	var m6: Dictionary = SaveMigrations.migrate(src6, ctx)
	var p6: Dictionary = m6.data.people
	var pop6 := int(m6.data.pop)
	check("étape 5 : ville_6, habitants fantômes devenus des ménages, population = ancien residents ± 1 ménage",
		absi(pop6 - res6) <= Cit.HouseholdsScript.MAX_MEM and int(p6.n) > n6 and int(p6.agents) == int(p6.n),
		"(%d personnes dans le fichier, %d après, population %d pour %d ; %s)" % [n6, int(p6.n), pop6, res6, str(m6.report.filter(func(l): return str(l).contains("ménage")))])
	# Personnes par logement ≤ capacité (étages × surface × 6) ; nouveaux ménages logés en logement.
	var cap := {}
	for e in m6.data.buildings:
		if int(e.k) == int(ctx.z_res):
			cap[int(e.bid)] = int(float(e.fl) * float(e.w) * float(e.d) * 6.0)
	var par_log := {}
	for h in _b(p6, "home").to_int32_array():
		par_log[h] = int(par_log.get(h, 0)) + 1
	var deborde := 0
	var hors_log := 0
	for h in par_log.keys():
		if not cap.has(h):
			hors_log += 1
		elif int(par_log[h]) > int(cap[h]):
			deborde += 1
	check("étape 5 : aucun logement au-delà de sa capacité, tous les ménages en logement", deborde == 0 and hors_log == 0,
		"(%d logements débordés, %d hors logement)" % [deborde, hors_log])
	# Âges des nouvelles personnes dans leur tranche, statut sans emploi, identifiants neufs.
	var jour6 := int(m6.data.clock.day)
	var births := _b(p6, "birth").to_int32_array()
	var ages := _b(p6, "age")
	var stats := _b(p6, "status")
	var jobs := _b(p6, "job")
	var pids := _b(p6, "pid").to_int32_array()
	var nv_faux := 0
	var pid_vus := {}
	for i in range(n6, int(p6.n)):
		var an := Cit.years_between(births[i], jour6)
		var band := int(ages[i])
		if Cit.band_of_status(int(stats[i])) != band or jobs[i] != 0 or int(stats[i]) == Cit.ST_OCCUPE \
				or (band == 0 and an > 17) or (band == 1 and (an < 18 or an > 63)) or (band == 2 and an < 64):
			nv_faux += 1
	for x in pids:
		pid_vus[x] = true
	check("étape 5 : nouvelles personnes datées dans leur tranche, sans emploi ; identifiants uniques", nv_faux == 0 and pid_vus.size() == int(p6.n)
		and int(m6.data.registry.counters.pid) > pids[pids.size() - 1],
		"(%d faux sur %d ; %d identifiants pour %d personnes)" % [nv_faux, int(p6.n) - n6, pid_vus.size(), int(p6.n)])
	var m6b: Dictionary = SaveMigrations.migrate(src6, ctx)
	check("étape 5 : migration reproductible", JSON.stringify(m6b.data.people) == JSON.stringify(p6))
	# Ville sans fantômes (ville_8) : personne d'ajouté, poids 1.
	var src8 := _fixture("ville_8.json")
	var m8: Dictionary = SaveMigrations.migrate(src8, ctx)
	var w8 := _b(m8.data.people, "hh_weight").to_int32_array()
	check("étape 5 : ville_8 (sans fantômes) : mêmes personnes, poids 1, toutes avec agent",
		int(m8.data.people.n) == int(src8.people.n) and int(m8.data.people.agents) == int(src8.people.n) and w8.size() == int(src8.people.hh_n)
		and Array(w8).all(func(x): return x == 1), "(%d personnes)" % int(m8.data.people.n))
	# Grande ville : residents bien au-delà du plafond d'agents et de la place libre. Les
	# logements de ville_8 tiennent moins de 10 000 personnes : plafond d'agents abaissé à 2 000
	# pour la migration (ses 4 217 personnes gardent leur agent ; aucune nouvelle n'en reçoit).
	var big := src8.duplicate(true)
	big["residents"] = 200000.0
	var ctx2 := ctx.duplicate()
	ctx2["indiv_max"] = 2000
	var mb: Dictionary = SaveMigrations.migrate(big, ctx2)
	var pb: Dictionary = mb.data.people
	var wb := _b(pb, "hh_weight").to_int32_array()
	var lourds := 0
	for x in wb:
		lourds += int(x > 1)
	var partis: Array = mb.report.filter(func(l): return str(l).contains("partis de la ville"))
	var cap_tot := 0
	for v in cap.values():
		cap_tot += int(v)
	check("étape 5 : grande ville : plafond d'agents atteint, ménages pondérés, enregistrements ≤ HH_RECORDS_MAX, place manquante comptée comme départs",
		int(pb.agents) == int(src8.people.n) and lourds > 0 and int(pb.hh_n) <= Cit.HH_RECORDS_MAX and partis.size() == 1
		and int(mb.data.pop) <= 200000, "(%d agents, %d personnes enregistrées, %d ménages dont %d pondérés, population %d ; %s)" %
		[int(pb.agents), int(pb.n), int(pb.hh_n), lourds, int(mb.data.pop), str(partis)])
	var rb: Dictionary = SaveMigrations.repair(mb.data, ctx)
	check("étape 5 : la grande ville migrée passe la réparation sans retouche", int(rb.repaired) == 0, str(rb.lines))

	# --- 2. Chargement de ville_6 : population affichée = Σ taille × poids.
	_effacer(4)
	var f := FileAccess.open("user://ville_4.json", FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(FIXTURES + "ville_6.json"))
	f.close()
	var l6: bool = await g._load(4)
	c = g._citizens
	await frames(2)
	check("ville_6 chargée : population affichée = Σ taille × poids = ancien residents ± 1 ménage",
		l6 and g._pop == c.households_total() and absi(g._pop - res6) <= 6 and _exact() == "",
		"(population %d, Σ %d, residents %d ; %s)" % [g._pop, c.households_total(), res6, _exact()])

	# --- 3. T-DEM-10 : même ville sans pondération (A) et avec indiv_max = 500 (B), trois
	# fois chacune, dans l'ordre A B, B A, A B : une ville à l'autre, la taille moyenne des
	# ménages varie d'environ 1 % par le seul hasard des arrivées ; les moyennes sont comparées.
	var somA := {}
	var somB := {}
	var a_faux := 0
	for k in 6:
		var pond: bool = [false, true, true, false, false, true][k]
		await _ville(500 if pond else 10000, "Pondérée" if pond else "Sans pondération")
		var ag := _agregats()
		print("TEST ville %s : %s" % ["B" if pond else "A", str(ag)])
		if not pond and not (c.n_pers == c.count and c.count > 2000 and _exact() == ""):
			a_faux += 1
		var som: Dictionary = somB if pond else somA
		for key in ag.keys():
			som[key] = float(som.get(key, 0.0)) + float(ag[key]) / 3.0
	var agA := somA
	check("villes A (sans pondération) : tout le monde a un agent, comptes exacts", a_faux == 0, "(%d villes fausses)" % a_faux)
	print("TEST état B : %d habitants, %d agents, %d personnes enregistrées, %d ménages" % [c.total(), c.count, c.n_pers, c.hh.n])
	check("T-DEM-10 : agents ≤ 500 + un ménage, le reste en ménages sans agents", c.count <= 506 and c.n_pers > c.count + 1000,
		"(%d agents, %d personnes sans agent)" % [c.count, c.n_pers - c.count])
	check("T-DEM-10 : population exacte (affichée = Σ taille × poids), comptes pondérés exacts, enregistrements ≤ HH_RECORDS_MAX",
		g._pop == c.households_total() and _exact() == "" and c.hh.n <= Cit.HH_RECORDS_MAX, _exact())
	var m0: int = c.hh.n
	var pop0: int = c.total()
	var fus: int = c.fuse()
	var lourds2 := 0
	for h in c.hh.n:
		lourds2 += int(c.hh.weight[h] > 1)
	# Lot 5+ (I-05-00) : depuis le choix au logit (D-109 A), deux ménages identiques sont rarement
	# dans le même immeuble et la fusion trouve peu ; depuis D-127 A, un arrivant sans agents
	# identique à un ménage installé en devient une copie dès l'arrivée. Les deux voies comptent.
	check("T-DEM-10 : fusion ou arrivées en copie (D-127 A) : ménages identiques regroupés, population et comptes inchangés", (fus > 0 or c.joined_total > 0) and lourds2 > 0
		and c.hh.n == m0 - fus and c.total() == pop0 and _exact() == "",
		"(%d fusionnés, %d arrivées en copie, %d → %d ménages, %d pondérés ; population %d → %d ; %s)" % [fus, c.joined_total, m0, c.hh.n, lourds2, pop0, c.total(), _exact()])
	await frames(30)   # emplois des personnes sans agent ajustés après la fusion
	var agB := somB
	var ecarts := {
		"population": absf(agB.pop - agA.pop) / maxf(1.0, agA.pop),
		"part d'actifs": absf(agB.adultes - agA.adultes),
		"taux d'emploi": absf(agB.emploi - agA.emploi),
		"revenu médian": absf(agB.revenu - agA.revenu) / maxf(1.0, agA.revenu),
		"taille des ménages": absf(agB.taille - agA.taille) / maxf(0.1, agA.taille)}
	var hors := []
	for k in ecarts.keys():
		if float(ecarts[k]) > 0.02:
			hors.append("%s %.1f %%" % [k, 100.0 * float(ecarts[k])])
	check("T-DEM-10 : agrégats des villes pondérées identiques à ± 2 % à ceux des villes sans pondération (moyennes de 3)", hors.is_empty(),
		"(A %s ; B %s ; hors bornes : %s)" % [str(agA), str(agB), str(hors)])
	var u_ind: float = 1.0 - float(c.ind_employed) / maxf(1.0, c.ind_adults)
	var u_grp: float = 1.0 - c.grp_employed / maxf(1.0, c.grp_adults)
	check("chômage comparable entre agents et personnes sans agent", absf(u_ind - u_grp) < 0.08,
		"(agents %d %%, sans agent %d %%)" % [int(u_ind * 100.0), int(u_grp * 100.0)])
	# Détachement : expulsion d'un immeuble qui loge un ménage pondéré.
	var victime := -1
	for h in c.hh.n:
		if c.hh.weight[h] > 1:
			victime = c.hh.home[h]
			break
	var avant: int = c.total()
	var dans: int = c.home_count(victime)
	var m1: int = c.hh.n
	var partis2: int = c.evict(victime)
	check("détachement : expulsion d'un immeuble à ménages pondérés : immeuble vidé, population − sans-solution, comptes exacts",
		victime >= 0 and c.home_count(victime) == 0 and c.total() == avant - partis2 and _exact() == "",
		"(%d habitants dans l'immeuble, %d sans solution, %d → %d ménages ; %s)" % [dans, partis2, m1, c.hh.n, _exact()])
	var sans_place := 0
	for id in c._home_n.keys():
		if g._bld.has(id) and int(c._home_n[id]) > c._capacity(g._bld[id]):
			sans_place += 1
	check("aucun logement au-delà de sa capacité (personnes pondérées)", sans_place == 0, "(%d)" % sans_place)

	# --- 4. T-DEM-06 étendu : sauvegarde et rechargement avec poids.
	await frames(2)
	c.indiv_max = 500
	g._settle_demand = float(c.total())
	var avant_s := {}
	for i in c.n_pers:
		avant_s[int(c._pid[i])] = [int(c._birth[i]), int(c._status[i]), int(c._job[i]), int(c.hh.hid[c._hh[i]]), int(c._home[i]), i < c.count]
	var men_s := {}
	for h in c.hh.n:
		men_s[int(c.hh.hid[h])] = [int(c.hh.weight[h]), int(c.hh.formed[h]), int(c.hh.home[h])]
	var pop_s: int = c.total()
	g._save(4)
	var l4: bool = await g._load(4)
	c = g._citizens
	c.indiv_max = 500
	var diff := 0
	for i in c.n_pers:
		var a = avant_s.get(int(c._pid[i]))
		if a == null or str(a) != str([int(c._birth[i]), int(c._status[i]), int(c._job[i]), int(c.hh.hid[c._hh[i]]), int(c._home[i]), i < c.count]):
			diff += 1
	var diff_m := 0
	for h in c.hh.n:
		if str(men_s.get(int(c.hh.hid[h]))) != str([int(c.hh.weight[h]), int(c.hh.formed[h]), int(c.hh.home[h])]):
			diff_m += 1
	check("T-DEM-06 : rechargement : mêmes personnes (avec ou sans agent), ménages, poids, formations ; même population",
		l4 and diff == 0 and diff_m == 0 and c.n_pers == avant_s.size() and c.hh.n == men_s.size() and c.total() == pop_s and _exact() == "",
		"(%d personnes et %d ménages différents ; population %d → %d)" % [diff, diff_m, pop_s, c.total()])

	# --- 5. T-DEM-07 / INV-01 : chaque jour pendant 100 jours, population affichée = Σ. La
	# demande baisse au 30e jour (départs, copies de ménages pondérés qui partent) et remonte
	# au 60e (arrivées sans agents).
	g._settle_demand = 4000.0
	var jours_faux := 0
	var premier := ""
	var pop_min := 1 << 30
	var pop_max := 0
	for k in 100:
		if k == 30:
			g._settle_demand = 3000.0
		elif k == 60:
			g._settle_demand = 4500.0
		g._clock.run_days(1)
		await frames(3)
		var s: int = c.households_total()
		pop_min = mini(pop_min, s)
		pop_max = maxi(pop_max, s)
		if g._pop != s or c.total() != s:
			jours_faux += 1
			if premier == "":
				premier = "jour %d : affichée %d, Σ %d, total %d" % [int(g._day_index()), g._pop, s, c.total()]
	check("T-DEM-07 / INV-01 : population affichée = Σ taille × poids, chacun de 100 jours", jours_faux == 0,
		"(%d jours faux %s ; population entre %d et %d ; %d ménages)" % [jours_faux, premier, pop_min, pop_max, c.hh.n])
	check("après 100 jours : comptes pondérés exacts, enregistrements ≤ HH_RECORDS_MAX", _exact() == "" and c.hh.n <= Cit.HH_RECORDS_MAX, _exact())
	_effacer(4)
	print("TEST I-02-02 : %d réussis, %d échecs" % [ok, ko])
	quit()


func _process(d: float) -> bool:
	t += d
	if not started and g != null and g._booted:
		started = true
		_run()
	return t > 900.0
