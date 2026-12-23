extends SceneTree
## Intervention I-07-03 : bibliothèque, salle des fêtes, maison des associations (09 §8 ;
## 05_06 §C.4, C.5, C.9 ; P5.6-D4).
##
## T-SOC-01 (un équipement ajoute des activités dans son quartier), T-SOC-10 (maison des
## associations → adhésion ; soupe populaire = bénévoles × 10), boutons, effectifs, fête de
## quartier, bibliothèque et qualification, INV-11, sauvegarde.
##     godot --headless --path . -s res://outils/tests/test_i0703.gd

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


## Pose un service du type k à moins de « rmax » cases du bâtiment cible (sans démolir de
## logement). Renvoie l'identifiant, ou −1.
func poser(k: int, cible: Dictionary, rmax: float) -> int:
	g._money = maxf(float(g._money), 1000000.0)
	g._svc_type = k
	var size: Vector2i = g.SVC[k].size
	for passe in 2:
		for z in range(maxi(1, int(cible.z) - int(rmax)), mini(g.N - 4, int(cible.z) + int(rmax))):
			for x in range(maxi(1, int(cible.x) - int(rmax)), mini(g.N - 4, int(cible.x) + int(rmax))):
				var o := Vector2i(x, z)
				if Vector2(x - int(cible.x), z - int(cible.z)).length() > rmax or not g._service_spot_ok(o, size):
					continue
				var vict: Array = g._service_victims(o, size)
				if passe == 0 and not vict.is_empty():
					continue
				var habite := false
				for vid in vict:
					habite = habite or int(g._bld[vid].kind) == g.Z_RES
				if habite:
					continue
				g._place_service(o)
				for id in g._bld.keys():
					var b: Dictionary = g._bld[id]
					if int(b.kind) == k and int(b.x) == x and int(b.z) == z:
						if int(b.road) < 0:   # sans accès routier, ce n'est pas une destination
							g._remove_building(int(id))
							break
						b.build = 0.0
						return int(id)
	return -1


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	await g._new_game(0, "Culture", 900000.0)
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
	await day()

	# --- Catalogue et boutons.
	var cat := true
	for k in [g.S_LIBRARY, g.S_HALL, g.S_ASSOC]:
		cat = cat and g.SVC.has(k) and k in g.SERVICES and g._svc_buttons.has(k) and g._institutions.is_inst(k) and g.SVC_LV_NAMES.has(k)
	check("catalogue : bibliothèque (28), salle des fêtes (29), maison des associations (32), boutons, 3 niveaux", cat)
	check("coûts et entretiens du cahier : 3 500 / 120, 5 000 / 150, 2 500 / 80",
		int(g.SVC[28].cost) == 3500 and int(g.SVC[28].upkeep) == 120 and int(g.SVC[29].cost) == 5000 and int(g.SVC[29].upkeep) == 150
		and int(g.SVC[32].cost) == 2500 and int(g.SVC[32].upkeep) == 80)
	g._svc_buttons[g.S_HALL].pressed.emit()
	check("bouton : choisir la salle des fêtes la sélectionne", int(g._svc_type) == g.S_HALL)

	# Quartier test : celui qui loge le plus d'agents ; cible : son immeuble le plus peuplé.
	var Q: int = int(g.Q_SIZE)
	var qside: int = int(g.N / Q)
	var par_q := {}
	for i in c.count:
		var hb = g._bld.get(int(c._home[i]))
		if hb != null:
			var q: int = (int(hb.z) / Q) * qside + int(hb.x) / Q
			par_q[q] = int(par_q.get(q, 0)) + 1
	var qc := -1
	for q in par_q:
		if qc < 0 or int(par_q[q]) > int(par_q[qc]):
			qc = int(q)
	var cible := {}
	var best := -1
	for id in g._bld:
		var b: Dictionary = g._bld[id]
		if int(b.kind) == g.Z_RES and (int(b.z) / Q) * qside + int(b.x) / Q == qc and c.home_count(id) > best:
			best = c.home_count(id)
			cible = b
	var m0: int = so.members.size()

	# --- T-SOC-01 : un parc près des logements → plus de sorties vers les lieux du voisinage
	# (6 cases autour de l'immeuble cible ; habitants à 4 cases au plus).
	var agents := []
	for i in c.count:
		var hb = g._bld.get(int(c._home[i]))
		if hb != null and Vector2(int(hb.x) - int(cible.x), int(hb.z) - int(cible.z)).length() <= 4.0:
			agents.append(i)
	c._scan_dest()
	var avant := _sorties_quartier(agents, cible)
	g._svc_type = g.S_PARK
	var parc := poser(g.S_PARK, cible, 4.0)
	c._scan_dest()
	var apres := _sorties_quartier(agents, cible)
	check("T-SOC-01 : parc ajouté → sorties vers les lieux du voisinage en hausse", parc >= 0 and apres > avant,
		"(%d → %d sur %d tirages, %d agents)" % [avant, apres, agents.size() * 100, agents.size()])

	# --- Pose des trois équipements près du quartier test.
	var lib := poser(g.S_LIBRARY, cible, 7.0)
	var hall := poser(g.S_HALL, cible, 12.0)
	var asso := poser(g.S_ASSOC, cible, 6.0)
	check("pose : les trois équipements sont construits près du quartier", lib >= 0 and hall >= 0 and asso >= 0, "(%d, %d, %d)" % [lib, hall, asso])
	await day()
	var eff := true
	for id in [lib, hall, asso]:
		if id < 0:
			eff = false
			continue
		var f: Dictionary = g._institutions.inst_at(id)
		eff = eff and not f.is_empty() and (int(f.need[0]) + int(f.need[1]) + int(f.need[2])) > 0
	check("institutions : chaque équipement a son entrée et ses effectifs (règles de 5.4)", eff)
	c._scan_dest()
	check("activité : bibliothèque et salle des fêtes sont des lieux de sortie", lib in c._leis_ids and hall in c._leis_ids)
	check("capacités : bibliothèque 150, salle des fêtes 300 (niveau 1)",
		lib >= 0 and hall >= 0 and absf(so.capacity(g._bld[lib]) - 150.0) < 1e-6 and absf(so.capacity(g._bld[hall]) - 300.0) < 1e-6)

	# --- T-SOC-10 : adhésion.
	for k in 8:
		await day()
	var m1: int = so.members.size()
	var portee := true
	for pid in so.members:
		var hb = g._bld.get(int(so.members[pid][2]))   # logement au moment de l'adhésion
		var h = g._bld.get(int(so.members[pid][0]))
		portee = portee and hb != null and h != null and Vector2(int(h.x) - int(hb.x), int(h.z) - int(hb.z)).length() <= so._reach(h) + 1e-6
	check("T-SOC-10 : maison des associations → adhésion en hausse (adultes à portée seulement)", m0 == 0 and m1 > 0 and portee, "(%d → %d adhérents)" % [m0, m1])
	var part: Dictionary = so.participation()
	check("participation : taux du quartier de la maison > 0", float(part.get(qc, 0.0)) > 0.0, "(%.1f %%)" % (100.0 * float(part.get(qc, 0.0))))
	var vol: int = so.volunteers()
	check("T-SOC-10 : bénévoles = 10 % des adhérents ; soupe = bénévoles × 10 repas (3 de base)",
		vol == int(ceil(0.1 * m1)) and absf(so.soup_capacity(1) - float(3 + vol) * 10.0) < 1e-6 and absf(so.soup_capacity(2) - (3.0 + vol / 2.0) * 10.0) < 1e-6,
		"(%d bénévoles, %d repas pour une soupe)" % [vol, int(so.soup_capacity(1))])
	check("INV-11 : adhérents rattachés à une maison existante, places respectées", so.check().is_empty(), str(so.check().slice(0, 3)))

	# --- Bibliothèque : qualification à la majorité.
	var hb_lib = g._bld.get(lib) if lib >= 0 else null
	var i0 := -1
	for i in agents:
		var hb = g._bld.get(int(c._home[i]))
		if hb != null and hb_lib != null and so.library_near(hb):
			i0 = i
			break
	var hauts := [0, 0]
	if i0 >= 0:
		for passe in 2:
			if passe == 1:
				so._places.erase(lib)
			for k in 3000:
				hauts[passe] += int(c._skill_at_adult(i0) == 2)
		so._places[lib] = g.S_LIBRARY
	check("bibliothèque à portée → plus de qualifiés à la majorité", i0 >= 0 and hauts[0] > hauts[1], "(%d contre %d sur 3 000)" % [hauts[0], hauts[1]])

	# --- Fête de quartier (C.9).
	var qh: int = (int(g._bld[hall].z) / Q) * qside + int(g._bld[hall].x) / Q if hall >= 0 else -1
	var rb := -1
	for id in g._bld:
		var b: Dictionary = g._bld[id]
		if int(b.kind) == g.Z_RES and (int(b.z) / Q) * qside + int(b.x) / Q == qh:
			rb = int(id)
			break
	var jf: int = c.today()
	while jf % so.FETE_EVERY != so.FETE_EVERY / 2:
		jf += 1
	so.cohesion = 0.9
	so._relations(jf, -1)
	var r_av: float = so.rel_of(rb) if rb >= 0 else 0.0
	so.cohesion = 0.9
	so._fetes(jf)
	so._relations(jf, -1)
	var r_ap: float = so.rel_of(rb) if rb >= 0 else 0.0
	check("fête de quartier : cohésion > 0,5 et salle des fêtes → fête, relations + 0,05 dans le quartier",
		qh >= 0 and int(so.fete_q.get(qh, -1)) == jf and (absf(r_ap - r_av - 0.05) < 1e-4 or r_ap >= 1.0), "(%.3f → %.3f)" % [r_av, r_ap])
	so._relations(jf + so.FETE_DAYS, -1)
	check("fête : effet terminé après 3 jours", rb < 0 or absf(so.rel_of(rb) - r_av) < 1e-4)

	# --- Sauvegarde.
	var avant_m: int = so.members.size()
	var cles: Array = so.members.keys()
	g._save(6)
	await frames(2)
	await g._load(6)
	await frames(2)
	so = g._social
	var meme: bool = so.members.size() == avant_m
	for pid in cles:
		meme = meme and so.members.has(pid)
	check("sauvegarde : adhésions et fêtes rechargées", meme and so.fete_q.has(qh), "(%d adhérents)" % so.members.size())
	await day()
	check("après chargement : INV-11 vrai, lieux retrouvés", so.check().is_empty() and so._places.has(asso) and so._places.has(lib))

	# --- Démolition de la maison : adhésions terminées.
	if asso >= 0 and g._bld.has(asso):
		g._remove_building(asso)
	check("maison démolie → plus aucun adhérent rattaché", so.members.is_empty() and so.check().is_empty(), "(%d)" % so.members.size())

	print("TEST I-07-03 : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)


## Tirages de _pick_fun (100 par agent) qui tombent sur un lieu de loisir à 6 cases au plus de la cible.
func _sorties_quartier(agents: Array, cible: Dictionary) -> int:
	var c = g._citizens
	var n := 0
	for i in agents:
		for k in 100:
			var id: int = c._pick_fun(i)
			var b = g._bld.get(id)
			if b != null and int(b.kind) in g.LEISURE and Vector2(int(b.x) - int(cible.x), int(b.z) - int(cible.z)).length() <= 6.0:
				n += 1
	return n
