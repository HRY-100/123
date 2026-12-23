extends SceneTree
## Intervention I-02-01 : personnes datées (05_01 §C.1, §C.2, §C.5, §D, §L ; décisions D-8 A et
## D-9 A du 12 déc. 2026).
##
## T-DEM-03 (passage à 18 ans, et passages à 3 ans et à la retraite), T-DEM-06 (sauvegarde et
## rechargement exacts), T-DEM-12 (migration 10 → 11 : tranches identiques à l'ancien « age »,
## âges dans les tranches, migration reproductible), plus : règles de tirage (D-8 A) sur un
## grand nombre de ménages, complément d'un format 11 d'avant I-02-01, réparation d'un statut
## incohérent, arrivées datées, aucun vieillissement en jeu avant I-02-03.
## Emplacement 4, nettoyé à la fin.
##     godot --headless --path . -s res://outils/tests/test_i0201.gd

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


func _copier_fixture(nom: String, s: int) -> void:
	_effacer(s)
	var f := FileAccess.open("user://ville_%d.json" % s, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(FIXTURES + nom))
	f.close()


## Personnes chargées, par pid : [birth, sex, status, hurt, unemp, lfail, tranche, hid, logement].
func _releve() -> Dictionary:
	var out := {}
	for i in c.count:
		out[int(c._pid[i])] = [int(c._birth[i]), int(c._sex[i]), int(c._status[i]), int(c._hurt[i]), int(c._unemp[i]),
			int(c._lfail[i]), int(c._age[i]), int(c.hh.hid[c._hh[i]]), int(c._home[i])]
	return out


## Bornes d'âge d'une tranche (D-8 A).
func _dans_tranche(band: int, years: int) -> bool:
	match band:
		0:
			return years >= 0 and years <= 17
		1:
			return years >= 18 and years <= 63
		_:
			return years >= 64 and years <= 90


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	c = g._citizens

	# --- 1. Règles de tirage (D-8 A), fonction pure, 6 000 ménages tirés.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var hors := 0
	var couples := 0
	var meme_sexe := 0
	var femmes := 0
	var personnes := 0
	var ecart_couple := 0
	var ecart_parent := 0
	var etudiants_hors := 0
	for k in 6000:
		var prof := k % 6
		var comps: Array = g._citizens.hh.PROFILES[prof].comp
		var comp: Array = comps[k / 6 % comps.size()]
		var r := Cit.draw_people(prof, comp, rng)
		var na := int(comp[0])
		var nc := int(comp[1])
		var ns := int(comp[2])
		var ans := (r.days as Array).map(func(x): return int(x) / Cit.DEMO_YEAR_DAYS)
		var kids := ans.slice(0, nc)
		var ad := ans.slice(nc, nc + na)
		var se := ans.slice(nc + na, nc + na + ns)
		for a in kids:
			if not _dans_tranche(0, a):
				hors += 1
		for a in ad:
			if not _dans_tranche(1, a):
				hors += 1
			if prof == Cit.PROF_ETUDIANT and (a < 18 or a > 25):
				etudiants_hors += 1
		for a in se:
			if not _dans_tranche(2, a):
				hors += 1
		for grp in [[ad, nc + 0], [se, nc + na]]:
			var ages: Array = grp[0]
			if ages.size() >= 2:
				couples += 1
				if absi(int(ages[0]) - int(ages[1])) > Cit.COUPLE_GAP:
					ecart_couple += 1
				var s0 := int(r.sex[grp[1]])
				var s1 := int(r.sex[grp[1] + 1])
				if s0 == s1:
					meme_sexe += 1
		if nc > 0 and na > 0:
			var pa: int = ad.min()
			for a in kids:
				if pa - int(a) < Cit.PARENT_GAP[0] or pa - int(a) > Cit.PARENT_GAP[1]:
					ecart_parent += 1
		for s in r.sex:
			personnes += 1
			if int(s) == 0:
				femmes += 1
	var part_meme := float(meme_sexe) / maxf(1.0, couples)
	var part_f := float(femmes) / maxf(1.0, personnes)
	check("tirage : tous les âges dans leur tranche (0–17, 18–63, 64–90)", hors == 0, "(%d hors tranche sur %d personnes)" % [hors, personnes])
	check("tirage : adultes des ménages « Étudiant » de 18 à 25 ans", etudiants_hors == 0, "(%d hors bornes)" % etudiants_hors)
	check("tirage : couples à 5 ans d'écart au plus", ecart_couple == 0, "(%d sur %d couples)" % [ecart_couple, couples])
	check("tirage : enfants de 18 à 45 ans plus jeunes que le parent le plus jeune", ecart_parent == 0, "(%d hors bornes)" % ecart_parent)
	check("tirage : couples de même sexe vers 3 % (entre 1,5 et 4,5 %)", part_meme >= 0.015 and part_meme <= 0.045,
		"(%.2f %% de %d couples)" % [part_meme * 100.0, couples])
	check("tirage : femmes vers 50 % (entre 48 et 52 %)", part_f >= 0.48 and part_f <= 0.52, "(%.1f %% de %d personnes)" % [part_f * 100.0, personnes])
	var r1 := RandomNumberGenerator.new()
	r1.seed = 7
	var r2 := RandomNumberGenerator.new()
	r2.seed = 7
	check("tirage : même graine, même résultat", str(Cit.draw_people(1, [2, 2, 0], r1)) == str(Cit.draw_people(1, [2, 2, 0], r2)))

	# --- 2. T-DEM-12 : migration 10 → 11 de ville_8 (4 217 personnes).
	var src: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURES + "ville_8.json"))
	var anc_age := Marshalls.base64_to_raw(str(src.people.age))
	var anc_job := Marshalls.base64_to_raw(str(src.people.job))
	var anc_emploi := 0
	for i in anc_age.size():
		if anc_age[i] == 1 and anc_job[i] == 1:
			anc_emploi += 1
	_copier_fixture("ville_8.json", 4)
	var l1: bool = await g._load(4)
	var jour: int = c.today()
	check("T-DEM-12 : ville_8 (format 10) se charge, 4 217 personnes", l1 and c.count == 4217, "(%d)" % c.count)
	var tranche_diff := 0
	var hors_t := 0
	var statut_faux := 0
	var chom_faux := 0
	var defauts := 0
	for i in c.count:
		var pid := int(c._pid[i])
		var band := int(c._age[i])
		if band != int(anc_age[pid - 1]) or Cit.band_of_status(int(c._status[i])) != band:
			tranche_diff += 1
		var ans: int = c.age_years(i, jour)
		if not _dans_tranche(band, ans):
			hors_t += 1
		if int(c._status[i]) != Cit.status_for(band, ans, c._job[i] == 1):
			statut_faux += 1
		if int(c._status[i]) == Cit.ST_CHOMEUR and int(c._unemp[i]) != jour or int(c._status[i]) != Cit.ST_CHOMEUR and int(c._unemp[i]) != -1:
			chom_faux += 1
		if int(c._hurt[i]) != -1 or int(c._lfail[i]) != 0 or int(c._sex[i]) > 1:
			defauts += 1
	check("T-DEM-12 : tranches dérivées identiques à l'ancien « age », personne par personne", tranche_diff == 0, "(%d différences)" % tranche_diff)
	check("T-DEM-12 : âges dans les tranches au jour du chargement", hors_t == 0, "(%d hors tranche ; jour %d)" % [hors_t, jour])
	check("T-DEM-12 : statuts d'après la tranche, l'âge et l'emploi (D-9 A)", statut_faux == 0, "(%d faux)" % statut_faux)
	check("T-DEM-12 : chômeurs entrés au chômage le jour du chargement, les autres à −1", chom_faux == 0, "(%d faux)" % chom_faux)
	check("T-DEM-12 : aucune blessure, aucun échec de départ, sexe 0 ou 1", defauts == 0, "(%d)" % defauts)
	# L3 (accord du propriétaire, 16 déc. : « ● ») : la migration étape 6 (I-03-01, D-63 A) ne donne
	# pas plus de postes qu'une entreprise n'en a ; les personnes sans poste libre qu'elle annonce
	# passent au chômage. Emplois = emplois du fichier − personnes sans poste libre annoncées.
	var sans_poste := -1
	var re := RegEx.new()
	re.compile("(\\d+) personnes sans poste libre")
	for ligne in SaveMigrations.migrate(src, g._save_ctx()).report:
		var m := re.search(str(ligne))
		if m:
			sans_poste = int(m.get_string(1))
	check("T-DEM-12 : emplois = emplois du fichier − personnes sans poste libre annoncées par la migration (étape 6)",
		sans_poste >= 0 and c.ind_employed == anc_emploi - sans_poste, "(%d ; %d dans le fichier, %d sans poste libre)" % [c.ind_employed, anc_emploi, sans_poste])
	var rel1 := _releve()
	var l2: bool = await g._load(4)
	var rel2 := _releve()
	check("T-DEM-12 : migration reproductible (deuxième chargement, mêmes dates et sexes)", l2 and str(rel1) == str(rel2))

	# --- 3. Format 11 d'avant I-02-01 et réparation (fonctions pures).
	var mig: Dictionary = SaveMigrations.migrate(src, g._save_ctx())
	var d11: Dictionary = mig.data
	var avant := (d11.people as Dictionary).duplicate()
	for k in ["birth", "sex", "status", "hurt", "unemp", "lfail"]:
		d11.people.erase(k)
	var mig2: Dictionary = SaveMigrations.migrate(d11, g._save_ctx())
	var p2: Dictionary = mig2.data.people
	check("format 11 sans dates : complété au chargement, format inchangé, mêmes dates que la migration 10 → 11",
		int(mig2.data.version) == 11 and str(mig2.report).contains("format 11 (avant I-02-01)") and str(p2.birth) == str(avant.birth)
		and str(p2.status) == str(avant.status), str(mig2.report))
	var stats := Marshalls.base64_to_raw(str(p2.status))
	var ages2 := Marshalls.base64_to_raw(str(p2.age))
	var jobs2 := Marshalls.base64_to_raw(str(p2.job))
	var ia := -1
	for i in ages2.size():
		if ages2[i] == 1 and jobs2[i] == 1:
			ia = i
			break
	stats[ia] = Cit.ST_RETRAITE
	p2["status"] = SaveMigrations.b64(stats)
	var rr: Dictionary = SaveMigrations.repair(mig2.data, g._save_ctx())
	var st3 := Marshalls.base64_to_raw(str(mig2.data.people.status))
	check("réparation : statut incohérent recalculé (retraité ayant un emploi → actif occupé)",
		str(rr.lines).contains("statut ou au sexe incohérent") and st3[ia] == Cit.ST_OCCUPE and int(mig2.data.people.n) == 4217, str(rr.lines))

	# --- 4. Vieillissement en jeu conforme (I-02-03, D-18 A) ; arrivées datées.
	var max_pid := 0
	for pid in rel2:
		max_pid = maxi(max_pid, int(pid))
	g._clock.run_days(1)
	g._clock.run_days(7)   # plus de deux années de vie
	var jour2: int = c.today()
	var change := 0
	var passages := 0
	var restes := 0
	var nouveaux := 0
	var nv_faux := 0
	for i in c.count:
		var pid := int(c._pid[i])
		if rel2.has(pid):
			restes += 1
			var a: Array = rel2[pid]
			var st := int(c._status[i])
			var st0 := int(a[2])
			var emploi_seul := (st0 == Cit.ST_OCCUPE or st0 == Cit.ST_CHOMEUR) and (st == Cit.ST_OCCUPE or st == Cit.ST_CHOMEUR)
			# Depuis I-02-03 (D-18 A) : la date de naissance ne change jamais ; le statut et la
			# tranche ne changent que par un passage d'âge, vers ceux de l'âge atteint.
			var ans: int = c.age_years(i, jour2)
			var attendu := Cit.ST_PETITE if ans < Cit.SCHOOL_AGE else (Cit.ST_ELEVE if ans < Cit.ADULT_AGE else (-1 if ans < Cit.RETIRE_AGE else Cit.ST_RETRAITE))
			var conforme: bool = int(c._age[i]) == Cit.band_of_status(st) and (st == attendu or (attendu == -1 and Cit.band_of_status(st) == 1))
			if int(c._birth[i]) != int(a[0]):
				change += 1
			elif int(c._age[i]) != int(a[6]) or (st != st0 and not emploi_seul):
				if conforme:
					passages += 1
				else:
					change += 1
		elif pid > max_pid:
			nouveaux += 1
			var band := int(c._age[i])
			if Cit.band_of_status(int(c._status[i])) != band or int(c._sex[i]) > 1 or int(c._birth[i]) > jour2:
				nv_faux += 1
	check("vieillissement conforme (8 jours) : dates de naissance gardées ; statut et tranche changés seulement par un passage d'âge, au bon âge", change == 0 and restes > 3000,
		"(%d changements non conformes, %d passages d'âge, sur %d personnes restées ; jour %d → %d)" % [change, passages, restes, jour, jour2])
	var avant_n: int = c.count
	var ajoutes := 0
	for k in 40:
		ajoutes += c._add_household()
	var arr_faux := 0
	for i in range(avant_n, c.count):
		var ans: int = c.age_years(i, jour2)
		if not _dans_tranche(int(c._age[i]), ans) or int(c._status[i]) != Cit.status_for(int(c._age[i]), ans, c._job[i] == 1) \
				or int(c._sex[i]) > 1 or int(c._hurt[i]) != -1:
			arr_faux += 1
	check("arrivées : dates de naissance dans la tranche, statut cohérent (%d arrivants du jeu, %d ajoutés ici)" % [nouveaux, ajoutes],
		ajoutes > 0 and arr_faux == 0 and nv_faux == 0, "(%d + %d faux)" % [arr_faux, nv_faux])

	# --- 5. T-DEM-06 : sauvegarde et rechargement exacts.
	c._hurt[0] = jour2 + 5
	c._lfail[1] = 2
	var sv: bool = g._save(4)
	var rel3 := _releve()
	var l3: bool = await g._load(4)
	var rel4 := _releve()
	var diff := 0
	for pid in rel3:
		if not rel4.has(pid) or str(rel3[pid]) != str(rel4[pid]):
			diff += 1
	check("T-DEM-06 : mêmes pid, naissances, sexes, statuts, blessures, chômage, échecs, ménage (hid) et logement",
		sv and l3 and diff == 0 and rel3.size() == rel4.size(), "(%d différences sur %d personnes)" % [diff, rel3.size()])
	check("T-DEM-06 : générateur « personnes » sauvegardé avec les autres", g._registry.rng_states().has("personnes"))

	# --- 6. T-DEM-03 : passages d'âge (fonction écrite pour I-02-03, appelée ici à la main).
	var d0: int = c.today()
	var enfant := -1
	var actif := -1
	for i in c.count:
		if enfant < 0 and int(c._age[i]) == 0:
			enfant = i
		if actif < 0 and int(c._age[i]) == 1 and c._job[i] == 1 and int(c._work[i]) >= 0:
			actif = i
	var pid_e := int(c._pid[enfant])
	c._birth[enfant] = d0 - 2 * Cit.DEMO_YEAR_DAYS - 2   # 2 ans au jour d0
	c.passage(enfant, d0)
	var p3: Array = c.passage(enfant, d0 + 1)            # 3 ans
	check("T-DEM-02 (partie âge) : à 3 ans, petite enfance → élève", p3 == [Cit.ST_PETITE, Cit.ST_ELEVE] and int(c._age[enfant]) == 0, str(p3))
	c._birth[enfant] = d0 - 17 * Cit.DEMO_YEAR_DAYS - 2  # 17 ans au jour d0
	var adultes0: int = c.ind_adults
	var p17: Array = c.passage(enfant, d0)
	var p18: Array = c.passage(enfant, d0 + 1)           # 18 ans
	var i_e: int = c._pid_idx[pid_e]
	check("T-DEM-03 : à 18 ans, statut étudiant, chômeur ou occupé et tranche 1 ; école libérée ; un actif de plus",
		p17.is_empty() and not p18.is_empty() and [Cit.ST_ETUDIANT, Cit.ST_CHOMEUR, Cit.ST_OCCUPE].has(int(c._status[i_e]))
		and int(c._age[i_e]) == 1 and int(c._work[i_e]) == -1 and c.ind_adults == adultes0 + 1 and int(c._unemp[i_e]) == d0 + 1,
		"(%s ; statut %d ; actifs %d → %d)" % [str(p18), int(c._status[i_e]), adultes0, c.ind_adults])
	var emp0: int = c.ind_employed
	var adultes1: int = c.ind_adults
	c._birth[actif] = d0 - 63 * Cit.DEMO_YEAR_DAYS - 2   # 63 ans au jour d0
	var p63: Array = c.passage(actif, d0)
	var p64: Array = c.passage(actif, d0 + 1)
	check("retraite à 64 ans : statut retraité, tranche 2, poste libéré, un actif et un emploi de moins",
		p63.is_empty() and p64 == [Cit.ST_OCCUPE, Cit.ST_RETRAITE] and int(c._age[actif]) == 2 and c._job[actif] == 0 and int(c._work[actif]) == -1
		and c.ind_employed == emp0 - 1 and c.ind_adults == adultes1 - 1, "(%s)" % str(p64))

	_effacer(4)
	print("TEST I-02-01 : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)


func _process(delta: float) -> bool:
	t += delta
	if not started and t > 0.5:
		started = true
		_run()
	if t > 900.0:
		print("TEST ÉCHEC délai dépassé")
		quit(2)
	return false
