extends SceneTree
## Intervention I-01-08 : sauvegarde au format 11 (07_01 §6, §7, §4.2).
## T-SAV-01 à 07, T-SAV-12 à 14, nettoyage des « .tmp » orphelins au démarrage.
## Sauvegardes de format 10 de référence : outils/tests/sauvegardes_v10/ (copiées le 12 déc.
## 2026 depuis les emplacements 3, 6, 7 et 8 de la machine de travail, avant tout code v11).
## Emplacements utilisés : 4 et 5 (hors des 3 emplacements du joueur), nettoyés à la fin.
##   godot --headless --path . -s res://outils/tests/test_i0108.gd
const SaveMigrations = preload("res://bench/save_migrations.gd")
const FIXTURES := "res://outils/tests/sauvegardes_v10/"

var g
var t := 0.0
var started := false
var ok := 0
var ko := 0


func _initialize() -> void:
	# « .tmp » orphelin posé avant le démarrage du jeu : _ready doit le supprimer.
	var f := FileAccess.open("user://ville_5.json.tmp", FileAccess.WRITE)
	f.store_string("{\"meta\":{\"format\":11}, tronqué")
	f.close()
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


func _ecrire(path: String, raw: PackedByteArray) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(raw)
	f.close()


func _effacer_emplacement(s: int) -> void:
	var dir := DirAccess.open("user://")
	for fname in dir.get_files():
		if fname.begins_with("ville_%d." % s):
			dir.remove(fname)


## Pose une sauvegarde de référence (format 10) dans l'emplacement « s », seule.
func _poser(nom: String, s: int) -> Dictionary:
	_effacer_emplacement(s)
	var raw := FileAccess.get_file_as_bytes(FIXTURES + nom)
	_ecrire("user://ville_%d.json" % s, raw)
	return JSON.parse_string(raw.get_string_from_utf8())


func _lire(s: int) -> Dictionary:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://ville_%d.json" % s))
	d.erase("meta")
	return d


func _empreinte_fichier(path: String) -> String:
	return SaveMigrations.sha256(FileAccess.get_file_as_bytes(path)) if FileAccess.file_exists(path) else "absent"


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	check("démarrage : « .tmp » orphelin supprimé", not FileAccess.file_exists("user://ville_5.json.tmp"))

	# --- ville_7.json : c'est le fichier qu'abîme test_etat (bâtiment sans hauteur « h ») ;
	# il doit être refusé avant d'effacer la ville en cours, comme à la révision 17.
	_poser("ville_3.json", 5)
	await g._load(5)
	var src7 := _poser("ville_7.json", 5)
	var n_avant7: int = g._bld.size()
	var l7: bool = await g._load(5)
	check("ville_7.json (abîmée par test_etat) refusée, ville en cours intacte", not l7 and not (src7.buildings[0] as Dictionary).has("h") and g._bld.size() == n_avant7,
		"(%d bâtiments gardés)" % g._bld.size())

	# --- T-SAV-04 : les sauvegardes de référence valides se chargent ; contrôles de l'étape 14
	# (comptés juste après le chargement : ensuite, des habitants arrivent à chaque image).
	for nom in ["ville_3.json", "ville_6.json", "ville_8.json"]:
		var src := _poser(nom, 5)
		var n_b: int = (src.buildings as Array).size()
		var n_p := int((src.people as Dictionary).get("n", 0)) if src.get("people") is Dictionary else 0
		var n_inc: int = (src.dispatch.open as Array).size() if src.get("dispatch") is Dictionary else 0
		var okl: bool = await g._load(5)
		var ecart := false
		for l in g._load_report:
			if str(l).contains("ÉCART"):
				ecart = true
		var agents: int = g._citizens.n_pers
		# I-02-02 (proposition D-13) : les personnes du fichier sont toutes là (pid 1..n) ; l'étape 5
		# de la migration y ajoute les habitants comptés sans ménage (population = ancien
		# residents à un ménage près).
		var du_fichier := 0
		for i in g._citizens.n_pers:
			du_fichier += int(int(g._citizens._pid[i]) <= n_p)
		var res_src := int(round(float(src.get("residents", g._pop))))
		var n_inc2: int = g._dispatch.incidents.filter(func(i): return not bool(i.get("done", false))).size()
		var bids_ok := true
		var k := 1
		for id in g._bld.keys():
			if int(id) != k:
				bids_ok = false
			k += 1
		check("T-SAV-04 %s : chargé, bâtiments, personnes, solde, incidents identiques" % nom,
			okl and g._bld.size() == n_b and (n_p == 0 or (du_fichier == n_p and absi(int(g._pop) - res_src) <= 6)) and absf(float(g._money) - float(src.money)) < 0.01
			and n_inc2 == n_inc and not ecart and bids_ok,
			"(format %s, %d/%d bâtiments, %d/%d personnes, solde %.2f/%.2f, incidents %d/%d, bid 1..n %s, population affichée %d)" % [str(src.version), g._bld.size(), n_b, agents, n_p,
				float(g._money), float(src.money), n_inc2, n_inc, str(bids_ok), int(g._pop)])
		await frames(2)
		check("T-SAV-04 %s : fichier d'origine jamais réécrit par le chargement" % nom,
			_empreinte_fichier("user://ville_5.json") == SaveMigrations.sha256(FileAccess.get_file_as_bytes(FIXTURES + nom)))

	# --- T-SAV-06 : migration pure et reproductible.
	var src6: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURES + "ville_8.json"))
	var avant := JSON.stringify(src6)
	var m1 := SaveMigrations.migrate(src6, g._save_ctx())
	var m2 := SaveMigrations.migrate(src6, g._save_ctx())
	check("T-SAV-06 : deux migrations du même fichier identiques, octet pour octet",
		JSON.stringify(m1.data) == JSON.stringify(m2.data) and JSON.stringify(m1.report) == JSON.stringify(m2.report),
		"(%d octets, %d lignes de rapport)" % [JSON.stringify(m1.data).length(), (m1.report as Array).size()])
	check("T-SAV-06 : le dictionnaire lu n'est pas modifié par la migration", JSON.stringify(src6) == avant)
	check("T-SAV-04 : rapport de migration 10 → 11", (m1.report as Array).size() >= 1 and str(m1.report[0]).begins_with("format 10 → 11"), str(m1.report))

	# --- T-SAV-01 : aller-retour au format 11 (ville de référence, 1 388 bâtiments).
	_poser("ville_6.json", 5)
	await g._load(5)
	await frames(2)
	var s1: bool = g._save(5)
	var d1 := _lire(5)
	var okl1: bool = await g._load(5)
	g._save(5)   # aussitôt : aucune image entre le chargement et la sauvegarde
	var d2 := _lire(5)
	var diff := []
	for key in d1.keys():
		if JSON.stringify(d1[key]) != JSON.stringify(d2.get(key)):
			diff.append(key)
	var champs := {}
	if diff.has("buildings") and (d1.buildings as Array).size() == (d2.buildings as Array).size():
		for i in (d1.buildings as Array).size():
			var x: Dictionary = d1.buildings[i]
			var y: Dictionary = d2.buildings[i]
			for kk in x.keys() + y.keys():
				if JSON.stringify(x.get(kk)) != JSON.stringify(y.get(kk)):
					champs[kk] = int(champs.get(kk, 0)) + 1
					if int(champs[kk]) == 1:
						print("TEST   exemple %s : %s → %s (bâtiment %d)" % [kk, JSON.stringify(x.get(kk)), JSON.stringify(y.get(kk)), int(x.get("bid", -1))])
	check("T-SAV-01 : sauvegarde, rechargement, sauvegarde : contenu identique (hors meta)", s1 and okl1 and diff.is_empty() and d1.size() == d2.size(),
		"(%d clés, différentes : %s %s)" % [d1.size(), str(diff), str(champs)])
	var pid_ok := (d1.people as Dictionary).has("pid") and str(d1.people.pid) == str(d2.people.pid) and str(d1.people.hh_hid) == str(d2.people.hh_hid)
	check("T-SAV-01 : mêmes identifiants (bid, pid, hid) et compteurs", pid_ok and JSON.stringify(d1.registry.counters) == JSON.stringify(d2.registry.counters)
		and int(d1.buildings[0].bid) == int(d2.buildings[0].bid), str(d1.registry.counters))
	var raw5 := FileAccess.get_file_as_bytes("user://ville_5.json")
	var fin := SaveMigrations.meta_end(raw5)
	check("format 11 : « meta » en tête, format, empreinte, dates", fin > 0 and fin < 4096 and int(JSON.parse_string(raw5.slice(8, fin + 1).get_string_from_utf8()).get("format", 0)) == 11,
		"(meta : %d octets)" % (fin + 1))
	check("format 11 : version 11, horloge, registre, grand livre, bus ; plus de « time » ni « date »",
		int(d1.version) == 11 and d1.has("clock") and d1.has("registry") and d1.has("ledger") and d1.has("bus") and not d1.has("time") and not d1.has("date"))
	check("format 11 : couleurs en hexadécimal", str(d1.buildings[0].c).length() == 6, str(d1.buildings[0].c))

	# --- T-SAV-02 : arrêt simulé après chaque étape de l'écriture.
	g._city_name = "Avant"
	g._save(5)
	for k in range(1, 6):
		g._city_name = "Essai %d" % k
		g._save_stop_after = k
		g._save(5)
		g._save_stop_after = 0
		var tmp_avant := FileAccess.file_exists("user://ville_5.json.tmp")
		var orph: int = g._clean_save_orphans()   # redémarrage simulé
		var fichier: String = g._slot_file(5)
		var okk: bool = await g._load(5)
		await frames(1)
		var attendu := "Essai %d" % k if k == 5 else "Avant"
		check("T-SAV-02 arrêt après l'étape %d : emplacement chargeable, aucune perte" % k,
			okk and g._city_name == attendu and not FileAccess.file_exists("user://ville_5.json.tmp"),
			"(fichier lu %s, ville « %s », .tmp avant redémarrage %s, %d supprimé(s))" % [fichier.get_file(), g._city_name, str(tmp_avant), orph])
		g._city_name = "Avant"
		g._save(5)

	# --- T-SAV-03 : disque plein simulé (.tmp écrit à moitié).
	var e0 := _empreinte_fichier("user://ville_5.json")
	g._save_truncate = true
	var s3: bool = g._save(5)
	g._save_truncate = false
	check("T-SAV-03 : écriture tronquée détectée, emplacement d'origine intact, pas de .tmp",
		not s3 and _empreinte_fichier("user://ville_5.json") == e0 and not FileAccess.file_exists("user://ville_5.json.tmp"))

	# --- T-SAV-07 : 10 lieux de travail invalides → 10 réparations, population conservée ;
	# le fichier modifié à la main est signalé par son empreinte (S9).
	_poser("ville_8.json", 5)
	await g._load(5)
	await frames(2)
	g._save(5)
	var n_avant: int = g._citizens.count
	var txt := FileAccess.get_file_as_string("user://ville_5.json")
	var dd: Dictionary = JSON.parse_string(txt)
	var meta: Dictionary = dd.meta
	var works := Marshalls.base64_to_raw(str(dd.people.work)).to_int32_array()
	var casses := 0
	for i in works.size():
		if works[i] > 0 and casses < 10:
			works[i] = 999999
			casses += 1
	dd.people.work = Marshalls.raw_to_base64(works.to_byte_array())
	dd.erase("meta")
	var rest := JSON.stringify(dd, "", false)
	_ecrire("user://ville_5.json", ("{\"meta\":" + JSON.stringify(meta, "", false) + "," + rest.substr(1)).to_utf8_buffer())
	var n_bld: int = g._bld.size()
	g._city_name = "Ville en cours"
	var l1: bool = await g._load(5)
	check("S9 : fichier modifié hors du jeu : chargement en attente d'accord, ville en cours intacte",
		not l1 and g._load_question.contains("empreinte") and g._city_name == "Ville en cours" and g._bld.size() == n_bld, g._load_question)
	var l2: bool = await g._load(5, true)
	await frames(2)
	var ligne := ""
	for l in g._load_report:
		if str(l).contains("lieu de travail introuvable"):
			ligne = str(l)
	check("T-SAV-07 : 10 lieux de travail invalides → 10 réparations, population conservée",
		l2 and casses == 10 and ligne.begins_with("10 personne") and g._citizens.count == n_avant,
		"(« %s », %d personnes avant, %d après)" % [ligne, n_avant, g._citizens.count])
	var jr := false
	for e in g._ev.entries:
		if str(e).contains("lieu de travail introuvable"):
			jr = true
	check("T-SAV-07 : réparations inscrites au journal de la ville", jr)

	# --- P7-D4 : plus de 5 % de personnes réparées → accord demandé, ville en cours intacte.
	g._save(5)
	dd = _lire(5)
	var hh_homes := Marshalls.base64_to_raw(str(dd.people.hh_home)).to_int32_array()
	for h in hh_homes.size():
		if h % 5 == 0:
			hh_homes[h] = 999999   # un ménage sur cinq sans logement
	dd.people.hh_home = Marshalls.raw_to_base64(hh_homes.to_byte_array())
	dd.version = 10   # même contenu, présenté comme une ancienne sauvegarde : pas d'empreinte
	_ecrire("user://ville_5.json", JSON.stringify(_vers_v10(dd)).to_utf8_buffer())
	g._city_name = "Ville en cours"
	var l3: bool = await g._load(5)
	check("P7-D4 : plus de 5 % de personnes réparées : accord demandé, ville en cours intacte",
		not l3 and g._load_question.contains("réparées") and g._city_name == "Ville en cours", g._load_question)
	var l4: bool = await g._load(5, true)
	check("P7-D4 : chargement possible avec l'accord du joueur", l4 and g._citizens.count > 0 and g._citizens.count < n_avant,
		"(%d personnes)" % g._citizens.count)

	# --- T-SAV-05 : chaîne complète, formats 1, 5, 6, 8 et 9 simulés en retirant d'une
	# sauvegarde de format 10 les champs que ces formats n'avaient pas.
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURES + "ville_6.json"))
	var cas := {9: ["grace"], 8: ["grace", "oneway", "rbt"], 6: ["grace", "oneway", "rbt", "work", "et"],
		5: ["grace", "oneway", "rbt", "people", "zdens"], 1: ["grace", "oneway", "rbt", "people", "zdens", "map", "seed", "month_start"]}
	for v in [9, 8, 6, 5, 1]:
		var dv: Dictionary = base.duplicate(true)
		for champ in cas[v]:
			if champ == "work":
				dv.people.erase("work")
			elif champ == "et":
				for e in dv.buildings:
					e.erase("et")
					e.erase("ea")
					e.erase("ec")
			else:
				dv.erase(champ)
		dv.version = v
		_effacer_emplacement(5)
		_ecrire("user://ville_5.json", JSON.stringify(dv).to_utf8_buffer())
		var okv: bool = await g._load(5)
		var detail := ""
		var cond: bool = okv and g._bld.size() == (base.buildings as Array).size()
		if v <= 9:
			cond = cond and g._net_grace == int(floor(float(base.time) / g.DAY_LENGTH)) + g.NET_GRACE_DAYS
			detail += "grâce jour %d ; " % g._net_grace
		if v <= 8:
			cond = cond and g._oneway.count(0) == g.N * g.N and g._rbt.count(0) == g.N * g.N
		if v == 6:
			cond = cond and g._citizens.count == int(base.people.n)
			detail += "%d personnes ; " % g._citizens.count
		if v <= 5:
			cond = cond and g._zdens.count(1) == g.N * g.N
			detail += "%d personnes recréées ; " % g._citizens.count
		if v == 1:
			cond = cond and g._map_type == 0 and g._map_seed == 1234
			detail += "carte %d graine %d ; " % [g._map_type, g._map_seed]
		check("T-SAV-05 format %d (simulé) chargé au format 11" % v, cond, "(%s%d lignes de rapport)" % [detail, g._load_report.size()])
		await frames(2)

	# --- T-SAV-12 : première sauvegarde v11 dans un emplacement v10 : copie conservée.
	_poser("ville_3.json", 4)
	await g._load(4)
	await frames(1)
	g._save(4)
	var copie_ok := _empreinte_fichier("user://ville_4.v10.json") == SaveMigrations.sha256(FileAccess.get_file_as_bytes(FIXTURES + "ville_3.json"))
	g._save(4)
	check("T-SAV-12 : ville_4.v10.json identique à l'original, une seule copie, emplacement au format 11",
		copie_ok and not FileAccess.file_exists("user://ville_4.v10.2.json") and g._is_v11_file("user://ville_4.json") and FileAccess.file_exists("user://ville_4.json.bak"))

	# --- T-SAV-13 : écran des emplacements.
	var lectures: int = g._slot_meta_full_reads
	var t0 := Time.get_ticks_usec()
	var mv: Dictionary = g._slot_meta(4)
	var us11 := Time.get_ticks_usec() - t0
	var sans_lecture: bool = g._slot_meta_full_reads == lectures
	_poser("ville_8.json", 5)
	t0 = Time.get_ticks_usec()
	var m10: Dictionary = g._slot_meta(5)
	var us10 := Time.get_ticks_usec() - t0
	check("T-SAV-13 : format 11 lu par « meta » seul ; ancienne sauvegarde toujours affichée",
		sans_lecture and int(mv.get("format", 0)) == 11 and str(mv.get("name", "")) == "Test" and int(m10.get("format", 0)) == 10
		and str(m10.get("name", "")) == "Phase45" and g._slot_meta_full_reads == lectures + 1,
		"(format 11 : %d µs ; format 10, 454 Ko : %d µs)" % [us11, us10])

	# --- T-SAV-14 : ville vide (aucun agent) : sauvegarde et relecture sans erreur.
	print("TEST T-SAV-14 début (aucune ligne ERROR attendue jusqu'à la fin)")
	await g._new_game(0, "Vide", 50000.0)
	await frames(2)
	var sv: bool = g._save(5)
	var lv: bool = await g._load(5)
	print("TEST T-SAV-14 fin")
	check("T-SAV-14 : ville vide sauvegardée et relue", sv and lv and g._citizens.count == 0, "(%d agents)" % g._citizens.count)

	_effacer_emplacement(4)
	_effacer_emplacement(5)
	print("TEST I-01-08 : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)


## Remet un dictionnaire au format 11 dans la forme du format 10 (horloge à plat, références
## par rang, couleurs en nombres), pour fabriquer une « ancienne » sauvegarde.
func _vers_v10(d: Dictionary) -> Dictionary:
	var rang := {}
	for i in (d.buildings as Array).size():
		var e: Dictionary = d.buildings[i]
		rang[int(e.bid)] = i
		var c := Color.html(str(e.c))
		e.c = [c.r, c.g, c.b]
		e.erase("bid")
	var p: Dictionary = d.people
	for k in ["home", "work", "hh_home"]:
		var a := Marshalls.base64_to_raw(str(p[k])).to_int32_array()
		for j in a.size():
			a[j] = int(rang.get(a[j], 999999)) if a[j] >= 0 else -1
		p[k] = Marshalls.raw_to_base64(a.to_byte_array())
	p.erase("pid")
	p.erase("hh_hid")
	d.time = d.clock.time
	d.month = d.clock.month_index
	d.month_start = d.clock.month_start_day
	for k in ["clock", "registry", "ledger", "bus"]:
		d.erase(k)
	d.version = 10
	return d


func _process(dlt: float) -> bool:
	t += dlt
	if not started and g != null and g._booted:
		started = true
		_run()
	return t > 900.0
