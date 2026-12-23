extends SceneTree
## Intervention I-01-03 : calendrier réel (mois de 28 à 31 jours) et proratisation.
## Calendrier sur 12 mois, fins de mois une seule fois au bon jour, flux du mois complets
## quelle que soit sa longueur, migration d'une sauvegarde à mois de 30 jours (T-SAV-10).
## godot --headless --path . -s res://outils/tests/test_i0103.gd
## Doit finir par « TEST i0103 : N réussis, 0 échecs ». Utilise l'emplacement 8.
const VilleRef = preload("res://outils/tests/ville_ref.gd")
const Inv = preload("res://outils/tests/invariants.gd")
const LONG := [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
const NOMS := ["janvier", "février", "mars", "avril", "mai", "juin", "juillet", "août",
	"septembre", "octobre", "novembre", "décembre"]

var g
var c
var t := 0.0
var step := 0
var ok := 0
var ko := 0
var vus := []   # [jour, longueur vue par l'étape quotidienne]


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


## Calendrier attendu, calculé à part depuis le 1er janvier = jour 0 : [mois de l'année,
## jour du mois, rang du mois].
func attendu(day: int) -> Array:
	var mi := 0
	var st := 0
	while day >= st + LONG[mi % 12]:
		st += LONG[mi % 12]
		mi += 1
	return [mi % 12, day - st + 1, mi]


func nb_fins() -> int:
	var n := 0
	for e in c.trace:
		if str(e).ends_with(":fin de mois"):
			n += 1
	return n


func date_sans_heure() -> String:
	return str(g._date_text()).split(",")[0]


func _run() -> void:
	await VilleRef.build(g)
	await frames(60)
	c = g._clock
	g._set_speed(0.0)
	c.flush()

	# --- 1. Calendrier seul, sur un an, repère du début de partie ---
	var mi0: int = g._month_index
	var ms0: int = g._month_start
	g._month_index = 0
	g._month_start = 0
	var faux := []
	var fins := []
	for d in 400:
		var a := attendu(d)
		if c.day_of_month(d) != a[1] or c.month_of_year(d) != a[0] or c.month_length_of_day(d) != LONG[a[0]]:
			faux.append(d)
		if c.is_month_end(d):
			fins.append(d)
	check("calendrier : jour et mois justes du jour 0 au jour 399", faux.is_empty(), str(faux.slice(0, 5)))
	check("calendrier : fins de mois au début de chaque mois (jour 31 = 1er février…)",
		fins == [31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334, 365, 396], str(fins))
	g._month_index = mi0
	g._month_start = ms0
	check("nouvelle partie : 1er janvier au jour 0", ms0 == 0 and mi0 == 0, "(mois %d, début %d)" % [mi0, ms0])

	# --- 2. Douze mois en jeu : date affichée, fins de mois, flux du mois ---
	c.subscribe("day", 78, "essai longueur", func(): vus.append([g._last_day, g._month_len()]))
	c.trace_on = true
	c.trace.clear()
	var d_dep: int = g._last_day
	var dates_fausses := []
	var t0 := Time.get_ticks_msec()
	for k in 366:
		c.run_days(1)
		var d: int = g._last_day
		if k % 30 == 0:
			print("TEST avance : jour %d, %.1f s" % [d, (Time.get_ticks_msec() - t0) / 1000.0])
		var a := attendu(d)
		var txt := "%s %d %s" % [g.DAYS[d % 7], a[1], NOMS[a[0]]]
		if date_sans_heure() != txt or g._month_index != a[2]:
			dates_fausses.append("%d : « %s » (attendu « %s », mois %d / %d)" % [d, date_sans_heure(), txt, g._month_index, a[2]])
	var duree := (Time.get_ticks_msec() - t0) / 1000.0
	check("12 mois : date affichée sans année, juste chaque jour", dates_fausses.is_empty(), str(dates_fausses.slice(0, 3)))
	check("date : format « mardi 14 mars, 08 h »", date_sans_heure().split(" ").size() == 3 and not str(g._date_text()).contains("202"), str(g._date_text()))
	var fins_jeu := []
	for e in c.trace:
		var p: PackedStringArray = str(e).split(":", true, 1)
		if p[1] == "fin de mois":
			fins_jeu.append(int(p[0]))
	var fins_att := []
	for f in fins:
		if f > d_dep and f <= d_dep + 366:
			fins_att.append(f)
	check("12 mois : une fin de mois par mois, au bon jour, jamais deux", fins_jeu == fins_att, "%s / %s" % [str(fins_jeu), str(fins_att)])
	# Flux : chaque mois fermé a reçu exactement 1 / longueur par jour, autant de jours que sa
	# longueur : le total du mois vaut 1 mois, en février (28) comme en janvier (31).
	var par_mois := {}
	for v in vus:
		var a := attendu(int(v[0]) - 1)   # les étapes du jour d terminent la journée d - 1
		if not par_mois.has(a[2]):
			par_mois[a[2]] = [0, 0.0, a[0]]
		par_mois[a[2]][0] += 1
		par_mois[a[2]][1] += 1.0 / float(v[1])
	var mauvais := []
	var complets := 0
	for m in par_mois:
		var e: Array = par_mois[m]
		if e[0] == LONG[e[2]]:
			complets += 1
			if absf(e[1] - 1.0) > 1e-9:
				mauvais.append("%s : %.6f" % [NOMS[e[2]], e[1]])
		elif e[0] > LONG[e[2]]:
			mauvais.append("%s : %d jours" % [NOMS[e[2]], e[0]])
	check("flux : total de chaque mois complet = 1 mois (%d mois, 28 à 31 jours)" % complets, mauvais.is_empty() and complets >= 11, str(mauvais))
	# run_days enchaîne les jours sans image : le contrôle des emplois (citizens._check_work),
	# fait à l'image, n'a pas tourné. Constat de la révision I-01-02 aussi : on laisse passer
	# quelques images avant les invariants.
	var inv_sans_image: Array = Inv.check_all(g)
	print("TEST constat : invariants sans image après 366 jours : %d écart(s)" % inv_sans_image.size())
	await frames(10)
	check("invariants actifs après 12 mois (après 10 images)", Inv.check_all(g).is_empty(), str(Inv.check_all(g)))
	print("TEST mesure : 366 jours en %.1f s" % duree)
	c.trace_on = false

	# --- 3. Migration d'une sauvegarde à mois de 30 jours (sans « month_start ») ---
	# [jour, mois enregistré, mois attendu, début attendu, date attendue]
	var cas := [
		[59, 1, 1, 32, "28 février"],   # T-SAV-10 : rang 29 ramené au dernier jour de février
		[45, 1, 1, 30, "16 février"],
		[30, 1, 1, 30, "1 février"],    # fin de mois de janvier déjà faite le jour 30
		[29, 0, 0, 0, "30 janvier"],
		[95, 3, 3, 90, "6 avril"],
		[400, 0, 13, 390, "11 février"],  # numéro de mois absent : déduit du jour
	]
	var migr := []
	for e in cas:
		g._time = (float(e[0]) + 0.4) * g.day_cycle_s
		g._month_index = e[1]
		g._migrate_calendar(int(e[0]))
		var dt := date_sans_heure()
		if g._month_index != e[2] or g._month_start != e[3] or not dt.ends_with(e[4]):
			migr.append("jour %d : mois %d début %d « %s »" % [e[0], g._month_index, g._month_start, dt])
	check("migration : jour du mois gardé ou ramené au dernier jour du vrai mois", migr.is_empty(), str(migr))

	# T-SAV-10 de bout en bout : sauvegarde au format 10 sans « month_start », jour 29 du mois
	# 1 (février), un emprunt à 3 mensualités.
	# Décision D-1 A du 12 déc. 2026 (I-01-08) : le jeu écrit désormais le format 11 ; le test
	# fabrique un vrai fichier de format 10 (_vers_v10) avant de retirer « month_start ».
	g._loans = [[3, 1000]]
	g._save(8)
	var f := FileAccess.open(g._slot_path(8), FileAccess.READ)
	var data: Dictionary = _vers_v10(JSON.parse_string(f.get_as_text()))
	f.close()
	data.erase("month_start")
	data["month"] = 1
	data["time"] = (59.0 + 0.4) * g.day_cycle_s
	f = FileAccess.open(g._slot_path(8), FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	var okl: bool = await g._load(8)
	await frames(3)
	c.flush()
	check("T-SAV-10 : sauvegarde v10 relue au 28 février", okl and int(data.get("version", 0)) == 10 and date_sans_heure().ends_with("28 février") and g._last_day == 59,
		"(version %s, « %s », jour %d)" % [str(data.get("version")), date_sans_heure(), g._last_day])
	c.trace_on = true
	c.trace.clear()
	c.run_days(1)
	var n_fin: int = nb_fins()
	check("T-SAV-10 : fin de mois le lendemain, une seule", n_fin == 1 and g._last_day == 60 and date_sans_heure().ends_with("1 mars"), "(%d, « %s »)" % [n_fin, date_sans_heure()])
	check("T-SAV-10 : une mensualité d'emprunt payée, pas deux", g._loans.size() == 1 and int(g._loans[0][0]) == 2, str(g._loans))
	c.trace.clear()
	c.run_days(31)
	n_fin = nb_fins()
	check("T-SAV-10 : mars complet (31 jours) puis une seule fin de mois", n_fin == 1 and date_sans_heure().ends_with("1 avril") and int(g._loans[0][0]) == 1, "(%d, « %s », %s)" % [n_fin, date_sans_heure(), str(g._loans)])

	# Sauvegarde au nouveau format : « month_start » écrit et relu tel quel.
	var ms: int = g._month_start
	g._save(8)
	okl = await g._load(8)
	await frames(3)
	check("sauvegarde : début du mois relu tel quel", okl and g._month_start == ms and date_sans_heure().ends_with("1 avril"), "(%d / %d)" % [g._month_start, ms])
	check("invariants actifs à la fin", Inv.check_all(g).is_empty(), str(Inv.check_all(g)))
	print("TEST i0103 : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)



## Remet une sauvegarde du format 11 dans la forme du format 10 : sans « meta » ni sections du
## format 11, horloge à plat, références par rang dans la liste, couleurs en 3 nombres.
func _vers_v10(d: Dictionary) -> Dictionary:
	d.erase("meta")
	var rang := {}
	for i in (d.buildings as Array).size():
		var e: Dictionary = d.buildings[i]
		rang[int(e.bid)] = i
		var col := Color.html(str(e.c))
		e.c = [col.r, col.g, col.b]
		e.erase("bid")
	var p = d.get("people")
	if p is Dictionary and not (p as Dictionary).is_empty():
		for k in ["home", "work", "hh_home"]:
			var a := Marshalls.base64_to_raw(str(p.get(k, ""))).to_int32_array()
			for j in a.size():
				a[j] = int(rang.get(a[j], -1)) if a[j] >= 0 else -1
			p[k] = Marshalls.raw_to_base64(a.to_byte_array()) if a.size() > 0 else ""
		p.erase("pid")
		p.erase("hh_hid")
	if d.get("dispatch") is Dictionary:
		for e in d.dispatch.get("open", []):
			if int(e.get("b", -1)) >= 0:
				e.b = int(rang.get(int(e.b), -1))
	d.time = d.clock.time
	d.month = d.clock.month_index
	d.month_start = d.clock.month_start_day
	for k in ["clock", "registry", "ledger", "bus"]:
		d.erase(k)
	d.version = 10
	return d

func _process(d: float) -> bool:
	t += d
	if step == 0 and g != null and g._booted:
		step = 1
		_run()
	return t > 900.0
