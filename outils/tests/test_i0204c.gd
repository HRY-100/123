extends SceneTree
## Intervention I-02-04c : démographie en 4 tranches (D-31 A, D-32 A ; décisions D-40 A à
## D-43 A du 13 déc. 2026).
##
## D-40 A : le traitement démographique du jour est fait en 5 étapes d'horloge de priorité 40
## (relevé, puis 4 tranches contiguës du relevé), avec le même résultat qu'en un seul passage.
## D-41 A : un ménage né d'un autre (départ du foyer, séparation, copies détachées) reçoit un
## identifiant du même tiers ; ses membres sont traités 3 jours plus tard, comme avant.
## D-42 A : coût moyen de chaque étape ≤ 6 ms ramené à 10 000 habitants. T-DEM-13 (jour
## complet) n'est pas modifié.
##
## Arbre en pause pendant les essais (comme T-INT-09 et test_i0204b) ; « état » : la
## sauvegarde complète sans date ni caméra (hasard et compteurs d'identifiants compris).
## 1. Ville de référence (≈ 4 000 habitants, 8 jours joués), sauvée dans l'emplacement 6.
## 2. Étapes de l'horloge : noms, ordre, priorité 40, entre « ménages » et « flotte ».
## 3. Jour A par l'horloge ; jour B par l'ancien traitement en un passage (code d'avant
##    I-02-04c, recopié ici) ; jour C par on_day() ; jour D par les étapes dans le désordre et
##    en double. Les quatre états doivent être identiques ; un jour rejoué ne change rien.
## 4. D-41 : départs du foyer et séparations forcés ; identifiant du même tiers ; une personne
##    partie est traitée de nouveau 3 jours après son départ (décès forcé).
## 5. D-42 : 12 jours joués, coût moyen de chaque étape ramené à 10 000 habitants.
## Emplacement 6, nettoyé à la fin.
##     godot --headless --path . -s res://outils/tests/test_i0204c.gd

const Cit = preload("res://bench/citizens.gd")
const SLOT := 6
const TIERS := Cit.DEMO_YEAR_DAYS
const NOMS := ["démographie : relevé", "démographie 1/4", "démographie 2/4", "démographie 3/4", "démographie 4/4"]
const SEUIL_US := 6000   # D-42 A
const CANDIDATS := 12    # familles et couples forcés (D-41)

var g
var c
var d
var t := 0.0
var started := false
var ok := 0
var ko := 0
var nes := []      # [motif, hid d'origine, nouveau hid, jour] des ménages nés d'un autre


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


func _effacer(slot: int) -> void:
	var dir := DirAccess.open("user://")
	for f in dir.get_files():
		if f.begins_with("ville_%d." % slot):
			dir.remove(f)


func etat() -> String:
	var s: Dictionary = g._save_dict()
	s.erase("date")
	s.erase("camera")
	return JSON.stringify(s)


## Première clé de la sauvegarde qui diffère (diagnostic).
func ecart(a: String, b: String) -> String:
	var da: Dictionary = JSON.parse_string(a)
	var db: Dictionary = JSON.parse_string(b)
	var cles := []
	for k in da.keys():
		if JSON.stringify(da[k]) != JSON.stringify(db.get(k)):
			cles.append(k)
	return str(cles.slice(0, 8))


func _ville(carte: int, nom: String, habitants: int, demande: float, secondes: float, jours: int) -> void:
	paused = false
	await g._new_game(carte, nom, 900000.0)
	g._citizens.indiv_max = 10000
	g._diag._auto_city()
	for i in habitants:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = demande
	g._compute_effects()
	g._compute_stats()
	g._set_speed(4.0)
	await create_timer(secondes).timeout
	g._set_speed(0.0)
	await frames(2)
	for k in jours:
		g._clock.run_days(1)
		await frames(2)


func charger() -> bool:
	paused = true
	var r: bool = await g._load(SLOT)
	g._set_speed(0.0)
	c = g._citizens
	d = g._demography
	return r


## Un jour joué à la main, étape par étape comme l'horloge, sauf la démographie : à la place
## de l'étape « démographie : relevé », « demo » est appelé ; les 4 tranches sont sautées.
func jour_manuel(demo: Callable) -> void:
	var clk = g._clock
	clk.flush()
	g._time += g.day_cycle_s
	var day := int(g._time / g.day_cycle_s)
	clk._queued_day = day
	for s in clk._steps:
		if bool(s[4]) and not clk.is_month_end(day):
			continue
		var nom := str(s[2])
		if nom.begins_with("démographie"):
			if nom == NOMS[0]:
				clk._call(day, nom, demo, 40)
			continue
		clk._call(day, nom, s[3], int(s[0]))
	clk._fin_de_jour(day)


## Le traitement du jour d'avant I-02-04c (demography.gd, ea82598), en un seul passage.
func ancien_traitement() -> void:
	var day: int = c.today()
	if day == d.done_day:
		return
	d.done_day = day
	d._roll_year(day, c)
	var snap: PackedInt32Array = c.demo_snapshot(posmod(day, TIERS), day)
	var x := 0
	var forced: bool = not d.force_death.is_empty()
	var forced_b: bool = not d.force_birth.is_empty()
	while x < snap.size():
		var n := snap[x + 1]
		d._process_household(snap, x, day, c, forced, forced_b)
		x += d.SNAP_HH + n * d.SNAP_MEM


var releve_info := {}

## Étapes appelées dans le désordre et en double : seules les bonnes sont faites, une fois.
## Contrôle aussi le relevé et ses coupures juste après le relevé.
func desordre() -> void:
	d.on_part(-1)
	_examiner_releve()
	d.on_part(1)
	var refus_avance: bool = d._part_next == 0
	d.on_part(0)
	d.on_part(0)
	d.on_part(2)
	d.on_part(1)
	d.on_part(1)
	d.on_part(-1)
	d.on_part(2)
	d.on_part(3)
	d.on_part(3)
	releve_info["refus"] = refus_avance and d._part_next == d.PARTS


func _examiner_releve() -> void:
	var snap: PackedInt32Array = d._snap
	var cuts: PackedInt32Array = d._cuts
	var day: int = c.today()
	var tier := posmod(day, TIERS)
	# Ménages du relevé, chacun une fois, et limites des ménages.
	var vus := {}
	var doubles := 0
	var bornes := {0: true}
	var x := 0
	var pers := []
	while x < snap.size():
		var hid := snap[x]
		doubles += int(vus.has(hid))
		vus[hid] = true
		pers.append(snap[x + 1])
		x += d.SNAP_HH + snap[x + 1] * d.SNAP_MEM
		bornes[x] = true
	var attendus := {}
	for h in c.hh.n:
		if posmod(int(c.hh.hid[h]), TIERS) == tier:
			attendus[int(c.hh.hid[h])] = true
	var meme := vus.size() == attendus.size()
	for k in attendus.keys():
		meme = meme and vus.has(k)
	# Coupures : PARTS + 1 bornes croissantes, de 0 à la fin, toutes à une limite de ménage.
	var coupures: bool = cuts.size() == d.PARTS + 1 and cuts[0] == 0 and cuts[d.PARTS] == snap.size()
	var tr := []
	var max_men := 0
	for p in pers:
		max_men = maxi(max_men, int(p))
	for q in d.PARTS:
		coupures = coupures and cuts[q] <= cuts[q + 1] and bornes.has(cuts[q + 1])
		var n := 0
		var y := cuts[q]
		while y < cuts[q + 1]:
			n += snap[y + 1]
			y += d.SNAP_HH + snap[y + 1] * d.SNAP_MEM
		tr.append(n)
	var tot := 0
	for p in pers:
		tot += int(p)
	var equilibre := true
	for n in tr:
		equilibre = equilibre and absi(int(n) - tot / d.PARTS) <= max_men
	releve_info = {"menages": vus.size(), "attendus": attendus.size(), "doubles": doubles, "meme": meme,
		"coupures": coupures, "tranches": tr, "equilibre": equilibre, "tier": tier}


func _abonner() -> void:
	g._ev.subscribe("menage_forme", 99, func(r): _forme(r))
	g._ev.subscribe("menage_separe", 99, func(r): _separe(r))


func _forme(r) -> void:
	if str(r.vals.get("motif", "")) == "decohabitation":
		nes.append(["décohabitation", int(r.ids.parent), int(r.ids.hid), c.today()])


func _separe(r) -> void:
	nes.append(["séparation", int(r.ids.hid), int(r.ids.new), c.today()])


func _tiers_txt(l: Array) -> String:
	var t := []
	for e in l:
		t.append("%d→%d" % [posmod(int(e[1]), TIERS), posmod(int(e[2]), TIERS)])
	return ", ".join(t)


func _idx(pid: int) -> int:
	return int(c._pid_idx.get(pid, -1))


func _hh_of(pid: int) -> int:
	var i := _idx(pid)
	return int(c._hh[i]) if i >= 0 else -1


func _poser_age(i: int, ans: int) -> void:
	c._birth[i] = c.today() - ans * TIERS - 1


func _adultes(h: int) -> int:
	var n := 0
	for k in c.hh.size[h]:
		n += int(int(c._age[c.hh.member(h, k)]) != 0)
	return n


## Premier ménage d'agents (poids 1) qui vérifie f(h), en évitant les ménages déjà pris.
func _find_hh(f: Callable, pris: Array = []) -> int:
	for h in c.hh.n:
		if int(c.hh.weight[h]) != 1 or not c.hh_has_agents(h) or pris.has(int(c.hh.hid[h])):
			continue
		if f.call(h):
			return h
	return -1


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	_effacer(SLOT)

	# 1. Ville de référence.
	await _ville(0, "Tranches", 3000, 4000.0, 10.0, 8)
	var sv: bool = g._save(SLOT)
	check("ville de référence sauvée", sv and g._bld.size() > 100, "(%d bâtiments, %d habitants, jour %d)" % [g._bld.size(), int(g._pop), g._day_index()])

	# 2. Étapes de l'horloge.
	var noms := []
	var prio_ok := true
	var i_men := -1
	var i_flotte := -1
	var i_dem := []
	var steps: Array = g._clock._steps
	for k in steps.size():
		var nom := str(steps[k][2])
		if nom.begins_with("démographie"):
			noms.append(nom)
			i_dem.append(k)
			prio_ok = prio_ok and int(steps[k][0]) == 40 and not bool(steps[k][4])
		elif nom.begins_with("ménages"):   # optimisation v1.0 : 4 étapes ; la dernière compte
			i_men = k
		elif nom == "flotte":
			i_flotte = k
	check("D-40 : 5 étapes quotidiennes de priorité 40, dans l'ordre (relevé, 1/4 à 4/4), entre « ménages » et « flotte »",
		noms == NOMS and prio_ok and i_dem.size() == 5 and i_men >= 0 and i_men < i_dem[0] and i_dem[4] < i_flotte
		and i_dem[4] - i_dem[0] == 4, "(%s ; ménages %d, démographie %s, flotte %d)" % [str(noms), i_men, str(i_dem), i_flotte])

	# 3. Jour A : par l'horloge, avec la trace.
	var la := await charger()
	var jour := int(g._last_day) + 1
	g._clock.trace.clear()
	g._clock.trace_on = true
	g._clock.run_days(1)
	g._clock.trace_on = false
	var A := etat()
	var tr_dem := []
	var pos_men := -1
	var pos_flotte := -1
	for k in g._clock.trace.size():
		var e := str(g._clock.trace[k])
		if e.begins_with("%d:démographie" % jour):
			tr_dem.append(e.substr(e.find(":") + 1))
		elif e == "%d:ménages 4/4" % jour:
			pos_men = k
		elif e == "%d:flotte" % jour:
			pos_flotte = k
	check("D-40 : jour joué par l'horloge, chaque étape de démographie faite une fois, dans l'ordre, toutes les tranches faites",
		la and tr_dem == NOMS and pos_men >= 0 and pos_flotte > pos_men and d._part_next == d.PARTS and d.done_day == jour,
		"(trace %s ; tranche suivante %d)" % [str(tr_dem), d._part_next])
	var pu: PackedInt32Array = d.part_us
	var somme := 0
	for v in pu:
		somme += v
	check("D-40 : cost_us est la durée du jour entier (relevé et 4 tranches), part_us celle de chaque étape",
		d.cost_us == somme and pu.size() == 5 and pu[0] > 0, "(cost_us %d µs, étapes %s)" % [d.cost_us, str(pu)])

	# Un jour rejoué ne change rien.
	d.on_day()
	for q in range(-1, d.PARTS):
		d.on_part(q)
	var A2 := etat()
	check("D-40 : jour rejoué (on_day, puis les 5 étapes) : rien n'est refait, état inchangé", A2 == A,
		"" if A2 == A else "(écart : %s)" % ecart(A, A2))

	# Jour B : ancien traitement en un passage.
	await charger()
	jour_manuel(ancien_traitement)
	var B := etat()
	check("D-40 : jour par les 5 étapes identique au jour par l'ancien traitement en un passage (chaque ménage du tiers traité une fois, dans le même ordre)",
		B == A, "" if B == A else "(écart : %s)" % ecart(A, B))

	# Jour C : on_day() en une fois.
	await charger()
	jour_manuel(func(): d.on_day())
	var C := etat()
	check("D-40 : on_day() en une fois identique aux 5 étapes de l'horloge", C == A, "" if C == A else "(écart : %s)" % ecart(A, C))

	# Jour D : étapes dans le désordre et en double.
	await charger()
	jour_manuel(desordre)
	var D := etat()
	var ri := releve_info
	check("D-40 : relevé du jour : chaque ménage du tiers du jour une fois et une seule",
		bool(ri.get("meme", false)) and int(ri.get("doubles", 1)) == 0 and int(ri.get("menages", 0)) > 100,
		"(tiers %d : %d ménages relevés, %d attendus, %d en double)" % [int(ri.get("tier", -1)), int(ri.get("menages", 0)), int(ri.get("attendus", 0)), int(ri.get("doubles", -1))])
	check("D-40 : 4 tranches contiguës, coupées aux limites des ménages, à peu près le même nombre de personnes",
		bool(ri.get("coupures", false)) and bool(ri.get("equilibre", false)), "(personnes par tranche %s)" % str(ri.get("tranches", [])))
	check("D-40 : étapes appelées dans le désordre ou en double : refusées, état identique au jour par l'horloge",
		bool(ri.get("refus", false)) and D == A, "" if D == A else "(écart : %s)" % ecart(A, D))

	# 4. D-41 : ménages nés d'un autre. La ville est presque pleine : un départ forcé peut
	# échouer faute de logement ; on force donc plusieurs familles et plusieurs couples et on
	# contrôle ceux qui partent.
	await charger()
	_abonner()
	var pris := []
	var forces := 0
	for essai in CANDIDATS:
		var h_par := _find_hh(func(h): return _adultes(h) == 2 and int(c.hh.size[h]) >= 3, pris)
		if h_par < 0:
			break
		pris.append(int(c.hh.hid[h_par]))
		var jeune := -1
		for k in c.hh.size[h_par]:
			var i: int = c.hh.member(h_par, k)
			if int(c._age[i]) == 0 and jeune < 0:
				jeune = i
				_poser_age(i, 20)
			elif int(c._age[i]) != 0:
				_poser_age(i, 45)
		if jeune >= 0:
			d.force_leave[int(c._pid[jeune])] = 1.0
			forces += 1
	for essai in CANDIDATS:
		var h_cpl := _find_hh(func(h): return _adultes(h) == 2 and int(c.hh.size[h]) == 2, pris)
		if h_cpl < 0:
			break
		pris.append(int(c.hh.hid[h_cpl]))
		_poser_age(c.hh.member(h_cpl, 0), 37)
		_poser_age(c.hh.member(h_cpl, 1), 35)
		d.force_sep[int(c._pid[c.hh.member(h_cpl, 0)])] = 1.0
	var jour0: int = c.today()
	for k in TIERS:
		g._clock.run_days(1)
		await frames(1)
	d.force_leave.clear()
	d.force_sep.clear()
	var dec := []
	var sep := []
	for e in nes:
		if int(e[3]) > jour0 and pris.has(int(e[1])):
			if str(e[0]) == "décohabitation":
				dec.append(e)
			else:
				sep.append(e)
	var dec_ok := dec.size() > 0
	for e in dec:
		dec_ok = dec_ok and posmod(int(e[2]), TIERS) == posmod(int(e[1]), TIERS)
	check("D-41 : départs du foyer forcés : chaque nouveau ménage est du même tiers que celui des parents",
		dec_ok, "(%d familles forcées, %d départs : %s)" % [forces, dec.size(), _tiers_txt(dec)])
	var sep_ok := sep.size() > 0
	for e in sep:
		sep_ok = sep_ok and posmod(int(e[2]), TIERS) == posmod(int(e[1]), TIERS)
	check("D-41 : séparations forcées : chaque nouveau ménage est du même tiers que celui du couple",
		sep_ok, "(%d séparations : %s)" % [sep.size(), _tiers_txt(sep)])
	# La personne partie est traitée de nouveau 3 jours après son départ (décès forcé) : son
	# ménage est traité au jour de départ + 3, premier jour de son tiers après la fin des départs.
	var pid_j := -1
	var jour_dep := -1
	if dec.size() > 0:
		var h2 := int(c.hh.index_of_hid.get(int(dec[0][2]), -1))
		if h2 >= 0 and int(c.hh.size[h2]) == 1:
			pid_j = int(c._pid[c.hh.member(h2, 0)])
			jour_dep = int(dec[0][3])
	var jour_mort := -1
	if pid_j >= 0:
		d.force_death[pid_j] = 1.0
		for k in TIERS + 1:
			g._clock.run_days(1)
			await frames(1)
			if _idx(pid_j) < 0:
				jour_mort = c.today()
				break
		d.force_death.clear()
	check("D-41 : la personne partie est traitée de nouveau 3 jours après son départ, comme si elle était restée",
		pid_j >= 0 and jour_mort - jour_dep == TIERS, "(départ le jour %d, décès forcé traité le jour %d)" % [jour_dep, jour_mort])

	# 5. D-42 : 12 jours joués ; tous les ménages nés d'un autre gardent le tiers (D-41).
	var somme_us := PackedInt64Array([0, 0, 0, 0, 0])
	var max_us := PackedInt32Array([0, 0, 0, 0, 0])
	var jours_mesures := 12
	for k in jours_mesures:
		g._clock.run_days(1)
		await frames(1)
		for q in 5:
			somme_us[q] += d.part_us[q]
			max_us[q] = maxi(max_us[q], d.part_us[q])
	var differents := 0
	for e in nes:
		differents += int(posmod(int(e[1]), TIERS) != posmod(int(e[2]), TIERS))
	check("D-41 : ménages nés d'un autre pendant l'essai (départs du foyer et séparations) : tous du tiers d'origine",
		nes.size() >= 2 and differents == 0, "(%d ménages nés, %d d'un autre tiers)" % [nes.size(), differents])
	var pop: int = c.total()
	var f := 10000.0 / maxf(1.0, float(pop))
	var moy := []
	var pire := 0.0
	for q in 5:
		var m := float(somme_us[q]) / jours_mesures * f
		moy.append("%.2f" % (m / 1000.0))
		pire = maxf(pire, m)
	var maxs := []
	for q in 5:
		maxs.append("%.2f" % (max_us[q] * f / 1000.0))
	check("D-42 : coût moyen de chaque étape de démographie ≤ 6 ms ramené à 10 000 habitants",
		pire <= SEUIL_US and pire > 0.0, "(%d habitants ; moyennes ramenées à 10 000, en ms : %s ; maxima : %s)" % [pop, ", ".join(moy), ", ".join(maxs)])

	paused = false
	_effacer(SLOT)
	print("TEST I-02-04c : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)


func _process(dt: float) -> bool:
	t += dt
	if not started and g != null and g._booted:
		started = true
		_run()
	return t > 1500.0
