extends SceneTree
## Intervention I-03-01 : entreprises et postes par niveau (09 §6 ; 05_02 §C.1-C.3, §E, §L ;
## décisions D-56 A à D-59 A).
##
## 1. Fonctions pures : répartition des postes sans perte d'arrondi, parts par secteur, salaire
##    d'un poste, qualification tirée selon le profil.
## 2. Ville de 4 000 habitants avec agents, 5 jours :
##    - une entreprise (fid unique, registre) par local d'emploi qui a « et » ; b.firm ↔ fid ;
##    - INV-03 / T-ECO-06 chaque jour : Σ poids des titulaires ≤ postes ouverts, par niveau ;
##    - titulaires et liste « staff » égaux au recalcul personne par personne ;
##    - T-ECO-10 : aucun titulaire moins qualifié que son poste ;
##    - T-ECO-07 : revenu de chaque ménage = Σ salaires des postes + aides, au centime ;
##    - T-ECO-08 : masse salariale de chaque entreprise = Σ salaires de ses titulaires.
## 3. Ménages pondérés (indiv_max = 500), 10 jours avec fusions et copies détachées : INV-03 et
##    titulaires exacts chaque jour.
## 4. T-ECO-13 : sauvegarde et rechargement : mêmes fid, postes ouverts, titulaires, niveaux,
##    salaires, trésoreries, qualifications.
## 5. T-ECO-14 : migration (étape 6) de l'emplacement 3 et de ville_6 (format 10) : une entreprise
##    par local qui avait « et », emplois repris sans dépasser les postes, surnombre signalé au
##    rapport, migration reproductible ; même conversion pour un format 11 d'avant I-03-01.
## Emplacement 4, nettoyé à la fin.
##     godot --headless --path . -s res://outils/tests/test_i0301.gd

const Cit = preload("res://bench/citizens.gd")
const Eco = preload("res://bench/economy.gd")
const HH = preload("res://bench/households.gd")
const SaveMigrations = preload("res://bench/save_migrations.gd")
const FIXTURES := "res://outils/tests/sauvegardes_v10/"

var g
var c
var e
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
	return JSON.parse_string(FileAccess.get_file_as_string(FIXTURES + nom))


func _b(p: Dictionary, k: String) -> PackedByteArray:
	return Marshalls.base64_to_raw(str(p.get(k, "")))


func _ville(indiv: int, nom: String, spawns: int, demande: float, attente: float) -> void:
	await g._new_game(0, nom, 900000.0)
	c = g._citizens
	e = g._economy
	c.indiv_max = indiv
	g._diag._auto_city()
	for i in spawns:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = demande
	g._compute_effects()
	g._compute_stats()
	g._set_speed(4.0)
	await create_timer(attente).timeout
	g._set_speed(0.0)
	await frames(2)


func _jour() -> void:
	g._clock.run_days(1)
	await frames(2)


## Une entreprise par local d'emploi non abandonné qui a « et » ; b.firm ↔ fid ; fid uniques et
## donnés par le registre. Renvoie "" si tout est juste.
func _une_par_local() -> String:
	var locaux := 0
	var faux := []
	for id in g._bld.keys():
		var b: Dictionary = g._bld[id]
		if not Eco.is_business(int(b.kind)) or g.is_abandoned(b) or not b.has("et"):
			continue
		locaux += 1
		var f: Dictionary = e.firms.get(int(b.get("firm", -1)), {})
		if f.is_empty() or int(f.bld) != int(id):
			faux.append(id)
	var vus := {}
	var pub := 0   # I-05-02 : les institutions publiques sont des entrées de firms (pub), hors locaux
	for fid in e.firms.keys():
		if vus.has(int(fid)) or not g._registry.issued("fid", int(fid)):
			faux.append("fid %d" % int(fid))
		vus[int(fid)] = true
		if bool(e.firms[fid].get("pub", false)):
			pub += 1
	if locaux != e.firms.size() - pub or not faux.is_empty():
		return "%d locaux avec « et », %d entreprises (+ %d institutions) ; faux : %s" % [locaux, e.firms.size() - pub, pub, str(faux.slice(0, 5))]
	return ""


## Titulaires recalculés personne par personne, comparés à « held » et « staff » ; INV-03 ;
## T-ECO-10. Renvoie "" si tout est juste.
func _titulaires() -> String:
	var held := {}
	var staff := {}
	var sous := 0
	var sans := 0
	for i in c.n_pers:
		if int(c._firm[i]) < 0:
			if int(c._job[i]) == 1:
				sans += 1
			continue
		var fid := int(c._firm[i])
		var lv := int(c._plevel[i])
		if not held.has(fid):
			held[fid] = [0, 0, 0]
			staff[fid] = {}
		held[fid][lv] += c._w(i)
		staff[fid][int(c._pid[i])] = true
		if int(c._skill[i]) < lv:
			sous += 1
	var ecarts := []
	for fid in e.firms.keys():
		var f: Dictionary = e.firms[fid]
		var hr: Array = held.get(fid, [0, 0, 0])
		var st: Dictionary = staff.get(fid, {})
		var st_ok: bool = (f.staff as Array).size() == st.size()
		for pid in f.staff:
			st_ok = st_ok and st.has(int(pid))
		if str(hr) != str(f.held) or not st_ok:
			ecarts.append("fid %d : %s / %s" % [int(fid), str(hr), str(f.held)])
	for fid in held.keys():
		if not e.firms.has(fid):
			ecarts.append("fid %d inconnu" % int(fid))
	var inv: Array = e.inv03()
	if not ecarts.is_empty() or not inv.is_empty() or sous > 0 or sans > 0:
		return "%d écarts %s ; INV-03 : %s ; %d sous-qualifiés ; %d occupés sans poste" % [ecarts.size(), str(ecarts.slice(0, 3)), str(inv.slice(0, 3)), sous, sans]
	return ""


## T-ECO-07 : revenu de chaque ménage recalculé (salaires des postes, aides), au centime.
func _revenus() -> String:
	c.hh.compute(c)
	var H = c.hh
	var faux := 0
	var pire := ""
	var attendu := {}
	var uc := {}      # I-05-04 : allocation enfant sous condition (revenu par UC), chômage 24 mois
	var kids := {}
	var jour: int = c.today()
	for i in c.n_pers:
		var h := int(c._hh[i])
		var p := int(H.prof[h])
		var v := 0.0
		match int(c._age[i]):
			1:
				if int(c._job[i]) == 1:
					var f: Dictionary = e.firms[int(c._firm[i])]
					v = float(f.wage[int(c._plevel[i])])
				elif int(c._unemp[i]) != -1 and jour - int(c._unemp[i]) > HH.UNEMP_DAYS:
					v = 0.0
				else:
					v = HH.AID_UNEMP
			2:
				v = HH.PENSION
			_:
				kids[h] = int(kids.get(h, 0)) + 1
		attendu[h] = float(attendu.get(h, 0.0)) + v
		var ans: int = int(floor(float(jour - c._birth[i]) / float(c.DEMO_YEAR_DAYS)))
		var u0 := float(uc.get(h, 0.0))
		uc[h] = u0 + ((1.0 if u0 == 0.0 else 0.5) if ans >= 14 else 0.3)
	for h in H.n:
		var a0 := float(attendu.get(h, 0.0))
		if int(kids.get(h, 0)) > 0 and HH.child_aid_ok(a0, float(uc.get(h, 0.0))):
			a0 += HH.AID_CHILD * int(kids[h])
		var a := maxf(a0, HH.AID_MIN)
		if absf(a - float(H.income[h])) > 0.01 * maxf(1.0, a / 1000.0):
			faux += 1
			if pire == "":
				pire = "ménage %d : %.2f attendu, %.2f" % [h, a, float(H.income[h])]
	return "" if faux == 0 else "%d ménages faux (%s)" % [faux, pire]


## T-ECO-08 : masse salariale (4e valeur de accounts) = Σ salaires des titulaires.
func _masse() -> String:
	var faux := 0
	for fid in e.firms.keys():
		var f: Dictionary = e.firms[fid]
		if bool(f.get("pub", false)):
			continue   # I-05-02 : institution publique, sans compte d'entreprise (salaires publics : test_i0502)
		var b: Dictionary = g._bld[int(f.bld)]
		var acc: Array = e.accounts(int(f.bld), b)
		var m := 0.0
		for l in 3:
			m += float(f.held[l]) * float(f.wage[l])
		if absf(float(acc[3]) - m) > 0.01 or absf(float(acc[2]) - float(Eco.held_total(f))) > 0.001:
			faux += 1
	return "" if faux == 0 else "%d entreprises fausses" % faux


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)

	# ---------------------------------------------------------------------------------------
	# 1. Fonctions pures.
	var split_ok := true
	for tot in [0, 1, 2, 7, 13, 99, 240, 1000]:
		for k in [2, 3, 4, 5]:
			var s: Array = Eco.split_posts(tot, Eco.shares(k, 1))
			split_ok = split_ok and int(s[0]) + int(s[1]) + int(s[2]) == tot and int(s[0]) >= 0 and int(s[1]) >= 0 and int(s[2]) >= 0
	var s100: Array = Eco.split_posts(100, Eco.shares(3, 1))
	check("répartition des postes : Σ = total, aucun négatif ; bureaux 100 postes → 5 / 45 / 50", split_ok and str(s100) == "[5, 45, 50]", str(s100))
	check("parts : usine technologique 15 / 50 / 35, commerce 55 / 35 / 10",
		str(Eco.shares(4, 2)) == str([0.15, 0.50, 0.35]) and str(Eco.shares(2, 1)) == str([0.55, 0.35, 0.10]))
	check("salaire d'un poste = WAGE × NIV × génération (commerce, niveau 0, gén. 1 : 1 344 € ; bureaux, niveau 2, gén. 2 : 4 290 €)",
		is_equal_approx(Eco.wage_for(2, 0, 1), 1600.0 * 0.8 * 1.05) and is_equal_approx(Eco.wage_for(3, 2, 2), 2600.0 * 1.5 * 1.1),
		"(%.2f ; %.2f)" % [Eco.wage_for(2, 0, 1), Eco.wage_for(3, 2, 2)])
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var n_mod := [0, 0, 0]
	var n_ais := [0, 0, 0]
	for _k in 20000:
		n_mod[Cit.draw_skill(0, rng)] += 1
		n_ais[Cit.draw_skill(2, rng)] += 1
	check("qualification à l'arrivée : modeste ≈ 60 / 35 / 5 %, aisé ≈ 5 / 30 / 65 % (à 1,5 point)",
		absf(n_mod[0] / 200.0 - 60.0) < 1.5 and absf(n_mod[2] / 200.0 - 5.0) < 1.5 and absf(n_ais[2] / 200.0 - 65.0) < 1.5 and absf(n_ais[0] / 200.0 - 5.0) < 1.5,
		"(modeste %s ; aisé %s sur 20 000)" % [str(n_mod), str(n_ais)])

	# ---------------------------------------------------------------------------------------
	# 2. Ville avec agents.
	await _ville(10000, "Entreprises", 3000, 4000.0, 10.0)
	await _jour()
	print("TEST ville : %d habitants, %d entreprises, %d postes ouverts, %d occupés, jour %d" % [c.total(), e.firms.size(), e.open_total, c.employed, c.today()])
	check("une entreprise par local qui a « et », fid uniques du registre, b.firm ↔ fid", _une_par_local() == "" and e.firms.size() > 20, _une_par_local())
	var jours_faux := 0
	var detail := ""
	for _j in 5:
		await _jour()
		var r := _titulaires()
		if r != "":
			jours_faux += 1
			if detail == "":
				detail = "jour %d : %s" % [c.today(), r]
	check("T-ECO-06 / INV-03 et titulaires exacts, 5 jours ; T-ECO-10 : aucun sous-qualifié", jours_faux == 0, detail)
	check("des emplois sont tenus à chaque niveau", _niveaux_tenus(), "")
	check("T-ECO-07 : revenu des ménages = salaires des postes + aides, au centime", _revenus() == "", _revenus())
	check("T-ECO-08 : masse salariale = Σ salaires des titulaires ; effectif payé = titulaires", _masse() == "", _masse())
	check("emplois de la ville = Σ postes ouverts", int(g._jobs) == int(e.open_total), "(%d ; %d)" % [int(g._jobs), int(e.open_total)])

	# ---------------------------------------------------------------------------------------
	# 4. T-ECO-13 : sauvegarde et rechargement.
	var avant := _photo()
	var sv: bool = g._save(4)
	var l1: bool = await g._load(4)
	await frames(2)
	c = g._citizens
	e = g._economy
	var apres := _photo()
	check("T-ECO-13 : après rechargement, mêmes fid, postes ouverts, titulaires, niveaux, salaires, trésoreries, qualifications",
		sv and l1 and avant == apres, "" if avant == apres else _diff(avant, apres))
	check("après rechargement : INV-03 et titulaires exacts", _titulaires() == "", _titulaires())

	# ---------------------------------------------------------------------------------------
	# 3. Ménages pondérés.
	await _ville(500, "Pondérés", 3000, 4000.0, 10.0)
	jours_faux = 0
	detail = ""
	var poids_max := 1
	for _j in 10:
		await _jour()
		var r := _titulaires()
		if r != "":
			jours_faux += 1
			if detail == "":
				detail = "jour %d : %s" % [c.today(), r]
		for h in c.hh.n:
			poids_max = maxi(poids_max, int(c.hh.weight[h]))
	check("ménages pondérés, 10 jours (fusions, copies détachées) : INV-03 et titulaires exacts chaque jour", jours_faux == 0 and c.n_pers > c.count,
		"(%s ; %d personnes dont %d agents, poids max %d)" % [detail, c.n_pers, c.count, poids_max])
	check("ménages pondérés : T-ECO-07, revenus exacts", _revenus() == "", _revenus())

	# ---------------------------------------------------------------------------------------
	# 5. T-ECO-14 : migration, étape 6.
	var ctx: Dictionary = g._save_ctx()
	for nom in ["ville_3.json", "ville_6.json"]:
		var src := _fixture(nom)
		var m: Dictionary = SaveMigrations.migrate(src, ctx)
		var dd: Dictionary = m.data
		var avec_et := 0
		var avec_fid := 0
		var fids := {}
		for be in dd.buildings:
			if be.has("et") and Eco.is_business(int(be.k)):
				avec_et += 1
				if be.has("fid"):
					avec_fid += 1
					fids[int(be.fid)] = true
		var ligne := ""
		for l in m.report:
			if str(l).contains("étape 6"):
				ligne = str(l)
		var m2: Dictionary = SaveMigrations.migrate(src, ctx)
		check("T-ECO-14 %s : une entreprise par local qui avait « et », fid uniques, compteur du registre au-delà ; rapport de l'étape 6 ; reproductible" % nom,
			avec_et == avec_fid and fids.size() == avec_fid and int(dd.registry.counters.fid) > (fids.keys().max() if not fids.is_empty() else 0)
			and ligne != "" and JSON.stringify(m2.data) == JSON.stringify(dd),
			"(%d locaux, %d fid ; %s)" % [avec_et, avec_fid, ligne])
		var p = dd.get("people")
		if p is Dictionary and not (p as Dictionary).is_empty():
			var deb := _debordes(dd)
			check("T-ECO-14 %s : emplois repris sans dépasser les postes ; aucun occupé sans poste ; qualification ≥ niveau" % nom, deb == "", deb)
		var f := FileAccess.open("user://ville_4.json", FileAccess.WRITE)
		f.store_string(JSON.stringify(src))
		f.close()
		var lm: bool = await g._load(4)
		await frames(2)
		c = g._citizens
		e = g._economy
		check("T-ECO-14 %s chargé : une entreprise par local qui a « et », INV-03 et titulaires exacts" % nom,
			lm and _une_par_local() == "" and _titulaires() == "", _une_par_local() + _titulaires())
	# Format 11 d'avant I-03-01 : la même étape 6.
	var sv2: bool = g._save(4)
	var d11: Dictionary = g._read_save_file("user://ville_4.json").data
	for be in d11.get("buildings", []):
		be.erase("fid")
		be.erase("fo")
	for k in ["skill", "plevel", "firm", "hired", "laid"]:
		(d11.people as Dictionary).erase(k)
	var m11: Dictionary = SaveMigrations.migrate(d11, ctx)
	var l11 := ""
	for l in m11.report:
		if str(l).contains("avant I-03-01"):
			l11 = str(l)
	check("format 11 d'avant I-03-01 : étape 6 appliquée (rapport), emplois repris sans débordement", sv2 and l11 != "" and _debordes(m11.data) == "", l11 + _debordes(m11.data))

	_effacer(4)
	print("TEST I-03-01 : %d réussis, %d échecs" % [ok, ko])
	quit()


func _niveaux_tenus() -> bool:
	var tot := [0, 0, 0]
	for f in e.firms.values():
		for l in 3:
			tot[l] += int(f.held[l])
	return int(tot[0]) > 0 and int(tot[1]) > 0 and int(tot[2]) > 0


## Photographie de l'économie et des postes (T-ECO-13).
func _photo() -> String:
	var out := []
	var ks: Array = e.firms.keys()
	ks.sort()
	for fid in ks:
		var f: Dictionary = e.firms[fid]
		var b: Dictionary = g._bld[int(f.bld)]
		out.append([int(fid), int(f.bld), str(f.open), str(f.held), str(f.wage), int(f.opened), int(b.get("et", -1)),
			snappedf(float(b.get("ea", 0.0)), 0.001), int(round(float(b.get("ec", 0.0))))])
	var pers := []
	for i in c.n_pers:
		pers.append([int(c._pid[i]), int(c._skill[i]), int(c._firm[i]), int(c._plevel[i]), int(c._hired[i])])
	pers.sort()
	return JSON.stringify([out, pers, int(g._registry.next_id.fid)])


func _diff(a: String, b: String) -> String:
	var n := mini(a.length(), b.length())
	for k in n:
		if a[k] != b[k]:
			return "(premier écart au caractère %d : …%s… / …%s…)" % [k, a.substr(maxi(0, k - 60), 120), b.substr(maxi(0, k - 60), 120)]
	return "(longueurs %d / %d)" % [a.length(), b.length()]


## Après la migration : titulaires par entreprise et niveau ≤ postes ; aucun occupé sans poste ;
## qualification ≥ niveau. "" si tout est juste.
func _debordes(dd: Dictionary) -> String:
	var p: Dictionary = dd.people
	var n := int(p.n)
	var firm := _b(p, "firm").to_int32_array()
	var plevel := _b(p, "plevel")
	var skill := _b(p, "skill")
	var jobs := _b(p, "job")
	var ages := _b(p, "age")
	var hhs := _b(p, "hh").to_int32_array()
	var weights := _b(p, "hh_weight").to_int32_array()
	if firm.size() != n or plevel.size() != n or skill.size() != n:
		return "tableaux absents"
	var postes := {}
	for be in dd.buildings:
		if be.has("fid"):
			var cap := Eco.capacity_of(int(be.k), int(be.w), int(be.d), int(be.fl))
			postes[int(be.fid)] = Eco.split_posts(int(floor(cap * clampf(float(be.get("ea", 0.8)), 0.4, 1.0) + 0.0001)), Eco.shares(int(be.k), int(be.get("dn", 1))))
	var tenus := {}
	var sans := 0
	var sous := 0
	for i in n:
		if int(ages[i]) == 1 and int(jobs[i]) == 1 and firm[i] <= 0:
			sans += 1
		if firm[i] > 0:
			var w := int(weights[hhs[i]]) if weights.size() > hhs[i] else 1
			if not tenus.has(firm[i]):
				tenus[firm[i]] = [0, 0, 0]
			tenus[firm[i]][int(plevel[i])] += w
			sous += int(int(skill[i]) < int(plevel[i]))
	var deb := 0
	for fid in tenus.keys():
		var po: Array = postes.get(fid, [0, 0, 0])
		for l in 3:
			deb += int(int(tenus[fid][l]) > int(po[l]))
	return "" if deb == 0 and sans == 0 and sous == 0 else "%d débordements, %d occupés sans poste, %d sous-qualifiés" % [deb, sans, sous]


func _process(dt: float) -> bool:
	t += dt
	if not started and g != null and g._booted:
		started = true
		_run()
	return t > 2000.0
