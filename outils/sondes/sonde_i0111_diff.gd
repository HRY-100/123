extends SceneTree
## Intervention I-01-11 : sauvegarde automatique (décision P7-D2 A, 07_01 T-SAV-15).
##
## Deux fichiers en rotation (auto_a, auto_b), écrits à chaque fin de mois et à la fermeture,
## jamais dans les emplacements du joueur ; désactivable. Contrôles : coupée sous un script de
## test sauf demande, rien juste après un chargement, alternance a → b → a, emplacements 1 à 4
## et vraie sauvegarde automatique inchangés, fichier relu (format 11, empreinte), chargement
## depuis la sauvegarde automatique, option coupée → rien, fermeture → écriture, échec
## d'écriture → précédente conservée, simulation inchangée par la sauvegarde, écran de
## chargement. Fichiers de test « ville_testauto_* » et emplacement 4, nettoyés à la fin.
##     godot --headless --path . -s res://outils/tests/test_i0111.gd

const FIXTURES := "res://outils/tests/sauvegardes_v10/"
const BASE := "user://ville_testauto"

var g
var t := 0.0
var started := false
var etapes := []
var instant := []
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


func _effacer_prefixe(prefixe: String) -> void:
	var dir := DirAccess.open("user://")
	for fname in dir.get_files():
		if fname.begins_with(prefixe):
			dir.remove(fname)


## Empreinte d'un fichier (contenu et date), « absent » s'il n'existe pas.
func _empreinte(path: String) -> String:
	if not FileAccess.file_exists(path):
		return "absent"
	return "%s@%d" % [FileAccess.get_sha256(path), FileAccess.get_modified_time(path)]


func _empreintes_joueur() -> Dictionary:
	var d := {}
	for s in [1, 2, 3, 4]:
		for suffixe in [".json", ".json.bak", ".png"]:
			var p := "user://ville_%d%s" % [s, suffixe]
			d[p] = _empreinte(p)
	for p in ["user://ville_auto_a.json", "user://ville_auto_b.json", "user://ville_auto_a.json.bak", "user://ville_auto_b.json.bak"]:
		d[p] = _empreinte(p)   # vraie sauvegarde automatique du joueur
	return d


## Avance jusqu'à la fin de mois suivante (repère _month_index), puis laisse le jeu faire ce
## qu'il fait après l'horloge à chaque image.
func _mois_suivant() -> void:
	var m: int = g._month_index
	var k := 0
	while g._month_index == m and k < 40:
		g._clock.run_days(1)
		k += 1
	g._autosave_tick()


func _seq(slot: int) -> int:
	return int(g._slot_meta(slot).get("auto", 0))


func _labels(n: Node, out: Array) -> void:
	if n is Label:
		out.append((n as Label).text)
	for c in n.get_children():
		_labels(c, out)


func _set_opt(v: bool) -> void:
	g._ui._cfg.set_value("jeu", "sauvegarde_auto", v)   # en mémoire seulement : le fichier des réglages n'est pas réécrit


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	var opt_avant = g._ui._cfg.get_value("jeu", "sauvegarde_auto", null)
	_set_opt(true)
	_effacer_prefixe("ville_testauto")
	_effacer_prefixe("ville_4.")
	var f := FileAccess.open("user://ville_4.json", FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(FIXTURES + "ville_6.json"))
	f.close()
	var avant := _empreintes_joueur()

	# 1. Sous un script de test, la sauvegarde automatique est coupée par défaut : la vraie
	# sauvegarde automatique du joueur n'est jamais touchée par les tests.
	var charge: bool = await g._load(4)
	check("chargement de la ville de test (emplacement 4)", charge)
	check("partie active après chargement", g._partie_active)
	check("coupée sous un script de test sans demande", not g.autosave_enabled() and g._autosave("test") == 0,
		"(enabled=%s)" % g.autosave_enabled())
	g.auto_base = BASE
	g.autosave_in_tests = true
	check("active une fois demandée par le test", g.autosave_enabled())
	check("chemins : fichiers auto distincts des emplacements", g._slot_path(g.AUTO_A) == BASE + "_a.json" and g._slot_path(g.AUTO_B) == BASE + "_b.json"
		and g._slot_path(1) == "user://ville_1.json")

	# 2. Rien juste après un chargement (prochaine fin de mois seulement).
	await frames(5)
	check("rien d'écrit juste après le chargement", g.autosave_count == 0 and not FileAccess.file_exists(BASE + "_a.json"))

	# 3. Trois fins de mois : a, b, a.
	var mois0: int = g._month_index
	_mois_suivant()
	var fa := _empreinte(BASE + "_a.json")
	check("fin de mois 1 → auto_a (n° 1)", g.autosave_count == 1 and _seq(g.AUTO_A) == 1 and not FileAccess.file_exists(BASE + "_b.json"),
		"(mois %d → %d, n° a=%d)" % [mois0, g._month_index, _seq(g.AUTO_A)])
	var rd: Dictionary = g._read_save_file(BASE + "_a.json")
	check("auto_a relu : format 11, empreinte juste, contenu complet", rd.error == "" and int(rd.meta.get("format", 0)) == g.SAVE_VERSION and rd.hash_ok
		and (rd.data.buildings as Array).size() == g._bld.size(), "(%s, format %d, empreinte %s)" % [rd.error, int(rd.meta.get("format", 0)), rd.hash_ok])
	check("auto_a sans vignette", not FileAccess.file_exists(BASE + "_a.png"))
	_mois_suivant()
	check("fin de mois 2 → auto_b (n° 2), auto_a inchangé", g.autosave_count == 2 and _seq(g.AUTO_B) == 2 and _empreinte(BASE + "_a.json") == fa)
	var fb := _empreinte(BASE + "_b.json")
	_mois_suivant()
	check("fin de mois 3 → auto_a (n° 3), auto_b inchangé", g.autosave_count == 3 and _seq(g.AUTO_A) == 3 and _empreinte(BASE + "_b.json") == fb)
	check("la plus récente est auto_a", g.latest_auto() == g.AUTO_A)
	var jour_sauve: int = g._day_index()
	var mois_sauve: int = g._month_index
	var nb_sauve: int = g._bld.size()
	var argent_sauve: float = g._money
	var gens_sauve := int((g._citizens.save_data() as Dictionary).get("n", 0))

	# 4. Échec d'écriture (disque plein simulé) : la précédente reste, rien n'est compté.
	fb = _empreinte(BASE + "_b.json")
	g._save_truncate = true
	var w: int = g._autosave("test échec")
	g._save_truncate = false
	check("échec d'écriture : rien compté, auto_b inchangé", w == 0 and g.autosave_count == 3 and _empreinte(BASE + "_b.json") == fb)

	# 5. Option coupée : aucune écriture en fin de mois.
	_set_opt(false)
	fa = _empreinte(BASE + "_a.json")
	_mois_suivant()
	check("option coupée : rien d'écrit en fin de mois", g.autosave_count == 3 and _empreinte(BASE + "_a.json") == fa and _empreinte(BASE + "_b.json") == fb)
	check("option coupée : texte de « Quitter » sans promesse", not g._ui._quit_text().contains("sera enregistrée"))
	_set_opt(true)
	check("option active : texte de « Quitter » annonce la sauvegarde", g._ui._quit_text().contains("sera enregistrée"))

	# 6. Fermeture de la fenêtre : écriture immédiate dans le plus ancien (auto_b).
	g.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	check("fermeture → auto_b (n° 4)", g.autosave_count == 4 and _seq(g.AUTO_B) == 4 and g.latest_auto() == g.AUTO_B)
	jour_sauve = g._day_index()
	mois_sauve = g._month_index
	nb_sauve = g._bld.size()
	argent_sauve = g._money
	gens_sauve = int((g._citizens.save_data() as Dictionary).get("n", 0))

	# 7. Emplacements du joueur et vraie sauvegarde automatique jamais touchés.
	var apres := _empreintes_joueur()
	var changes := []
	for p in avant.keys():
		if avant[p] != apres[p]:
			changes.append(p)
	check("emplacements 1 à 4 et vraie sauvegarde automatique inchangés", changes.is_empty(), "(changés : %s)" % [changes])

	# 8. Écran de chargement : ligne « Sauvegarde automatique » (chargement seulement).
	g._ui.open_slots("load")
	await frames(2)   # l'écran vide son ancien contenu par queue_free
	var txt := []
	_labels(g._ui._slots.corps, txt)
	var ligne := false
	for s in txt:
		if str(s).begins_with("Sauvegarde automatique"):
			ligne = true
	check("écran de chargement : ligne de la sauvegarde automatique", ligne)
	g._ui.open_slots("save")
	await frames(2)
	txt = []
	_labels(g._ui._slots.corps, txt)
	ligne = false
	for s in txt:
		if str(s).begins_with("Sauvegarde automatique"):
			ligne = true
	check("écran d'enregistrement : pas de ligne automatique", not ligne)
	g._ui._close_slots()
	g._ui._close_menu()

	# 9. Chargement depuis la sauvegarde automatique : on reprend où elle a été écrite.
	charge = await g._load(g.latest_auto())
	var gens := int((g._citizens.save_data() as Dictionary).get("n", 0))
	check("chargement de la sauvegarde automatique", charge and g._day_index() == jour_sauve and g._month_index == mois_sauve
		and g._bld.size() == nb_sauve and is_equal_approx(g._money, argent_sauve) and gens == gens_sauve,
		"(jour %d/%d, mois %d/%d, bâtiments %d/%d, personnes %d/%d)" % [g._day_index(), jour_sauve, g._month_index, mois_sauve, g._bld.size(), nb_sauve, gens, gens_sauve])
	check("pas de nouvelle écriture au chargement", g.autosave_count == 4)

	# 10. La sauvegarde automatique ne change pas la simulation : même partie, mêmes jours,
	# avec et sans elle → même état écrit.
	var etats := []
	var traces := []
	for pr in [21, 31, 41, 46, 51, 61, 78, 81]:
		g._clock.subscribe("day", pr, "sonde", func(): etapes.append("%d: pop %d mén %d pid %d dem %d pers %d" % [pr, g._citizens.total(), g._citizens.hh.n, int(g._registry.next_id.get("pid", 0)), g._registry.rng("demographie").state, g._registry.rng("personnes").state]))
	for avec in [true, false]:
		_set_opt(avec)
		charge = await g._load(4)
		var n0: int = g.autosave_count
		var c0 = g._citizens
		print("SONDE après chargement (%s) : arr_day %d attract %.4f logements %d total %d voulues %d seekers %d vacants %d seek_fail %d land %.3f landm %.3f housing %d settle %.1f" % ["avec" if avec else "sans",
			c0._arr_day, g.attractiveness(), g._housing, c0.total(), c0.arrivals_wanted(), c0.seekers, c0.vacant_units, c0._seek_fail, Array(g._land).reduce(func(a, x): return a + x, 0.0), Array(g._land_m).reduce(func(a, x): return a + x, 0.0), g._housing, g._settle_demand])
		print("SONDE variables (%s) : overflow_check %s unit_overflow %d overflow_moved %d mv %s fused %s rng %d registre %d même %s" % ["avec" if avec else "sans", c0._overflow_check, c0.unit_overflow, c0.overflow_moved, c0._mv, c0._fused_frame, c0._rng.state, g._registry.rng("demographie").state, c0._rng == g._registry.rng("demographie")])
		instant.append({"c": _props(g._citizens, g._citizens.n_pers), "h": _props(g._citizens.hh, g._citizens.hh.n), "g": _props(g), "e": _props(g._economy), "m": _props(g._missions)})
		var tr := [_trace()]
		for k in 70:
			g._clock.run_days(1)
			g._autosave_tick()
			tr.append(_trace())
			if k == 0:
				print("SONDE étapes (%s) : %s" % ["avec" if avec else "sans", " | ".join(etapes)])
			etapes.clear()
			if k == 0:
				print("SONDE jour 1 (%s) : arrivées %d voulues %d" % ["avec" if avec else "sans", g._citizens.arrivals_today, g._citizens._arr_n])
		traces.append(tr)
		var d: Dictionary = g._save_dict()
		etats.append(JSON.stringify(d, "", false))
		print("Simulation %s sauvegarde automatique : %d écriture(s), jour %d" % ["avec" if avec else "sans", g.autosave_count - n0, g._day_index()])
		if avec:
			check("70 jours : deux fins de mois sauvegardées", g.autosave_count - n0 == 2, "(%d)" % (g.autosave_count - n0))
	for cle in ["c", "h", "g", "e", "m"]:
		var a: Dictionary = instant[0][cle]
		var b: Dictionary = instant[1][cle]
		var dif := []
		for k in a:
			if b.has(k) and a[k] != b[k]:
				dif.append("%s (%s / %s)" % [k, a[k].substr(0, 50), b[k].substr(0, 50)])
		print("SONDE propriétés différentes après chargement [%s] : %s" % [cle, " ; ".join(dif)])
	for k in 71:
		if traces[0][k] != traces[1][k]:
			print("SONDE premier jour différent : %d\n  avec %s\n  sans %s" % [k, traces[0][k], traces[1][k]])
			break
	var out := []
	_diff(JSON.parse_string(etats[0]), JSON.parse_string(etats[1]), "", out)
	print("SONDE écarts : %s" % str(out))
	check("état identique avec et sans sauvegarde automatique (70 jours)", etats[0] == etats[1], "(%d / %d caractères)" % [etats[0].length(), etats[1].length()])
	_set_opt(true)

	# 11. Fichier temporaire orphelin d'une sauvegarde automatique : supprimé au démarrage.
	var tmp := FileAccess.open(BASE + "_a.json.tmp", FileAccess.WRITE)
	tmp.store_string("{")
	tmp.close()
	g._clean_save_orphans()
	check(".tmp orphelin de la sauvegarde automatique supprimé", not FileAccess.file_exists(BASE + "_a.json.tmp"))

	# Nettoyage.
	_effacer_prefixe("ville_testauto")
	_effacer_prefixe("ville_4.")
	if opt_avant == null:
		g._ui._cfg.erase_section_key("jeu", "sauvegarde_auto")
	else:
		g._ui._cfg.set_value("jeu", "sauvegarde_auto", opt_avant)
	print("TEST I-01-11 sauvegarde automatique : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)


func _process(delta: float) -> bool:
	t += delta
	if not started and g._booted and t > 1.0:
		started = true
		_run()
	if t > 600.0:
		print("TEST ÉCHEC délai dépassé")
		quit(2)
	return false


func _diff(a, b, chemin: String, out: Array) -> void:
	if out.size() >= 12:
		return
	if typeof(a) != typeof(b):
		out.append("%s : type" % chemin)
		return
	if a is Dictionary:
		for k in a:
			if not b.has(k):
				out.append("%s.%s absent" % [chemin, k])
			elif JSON.stringify(a[k]) != JSON.stringify(b[k]):
				_diff(a[k], b[k], chemin + "." + str(k), out)
	elif a is Array:
		if a.size() != b.size():
			out.append("%s : taille %d / %d" % [chemin, a.size(), b.size()])
			return
		for i in a.size():
			if JSON.stringify(a[i]) != JSON.stringify(b[i]):
				_diff(a[i], b[i], "%s[%d]" % [chemin, i], out)
				return
	else:
		out.append("%s : %s / %s" % [chemin, str(a).substr(0, 60), str(b).substr(0, 60)])




func _trace() -> String:
	var r = g._registry
	var etats := []
	for n in ["economie", "demographie", "personnes", "missions", "logement", "menages_formation", "naissances_deces", "qualification", "mobilite"]:
		etats.append("%s=%d" % [n, r.rng(n).state])
	var c = g._citizens
	return "jour %d pop %d rue %d mén %d argent %.3f pid %d | %s" % [g._day_index(), g._pop, g._street, c.hh.n, g._money, int(r.next_id.get("pid", 0)), " ".join(etats)]


func _props(o, lim := -1) -> Dictionary:
	var out := {}
	if o == null:
		return out
	for p in o.get_property_list():
		if not (int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var v = o.get(p.name)
		var ty := typeof(v)
		if ty == TYPE_OBJECT or ty == TYPE_CALLABLE:
			continue
		if lim >= 0 and ty >= TYPE_PACKED_BYTE_ARRAY and ty <= TYPE_PACKED_VECTOR4_ARRAY and p.name != "mem":
			v = v.slice(0, lim)
		var txt := var_to_str(v)
		out[p.name] = str(txt.length()) + ":" + str(txt.hash()) + ":" + txt.substr(0, 40)
	return out
