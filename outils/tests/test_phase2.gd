extends SceneTree
## Phase 2 : entreprises, loyers et taux d'effort, logement social, déménagements,
## générations, système d'événements, sauvegarde version 7.
## godot --headless --path . -s res://outils/tests/test_phase2.gd
## Doit finir par « TEST phase 2 : N réussis, 0 échecs ».
var g
var t := 0.0
var step := 0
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


func invariants(label: String) -> void:
	# T-LOG-14 (adapté en fin de lot L4) : depuis I-04-02, un ménage évacué sans logement trouvé
	# (foyer, tiers, rue) n'a plus d'agents : ses membres sont des personnes sans agent (indices
	# ≥ count), comptées avec le poids de leur ménage dans _home_n, _home_adults et _home_emp ; un
	# ménage à la rue a pour logement −1. Capacité vérifiée pour les immeubles d'habitation seuls.
	var c = g._citizens
	var H = c.hh
	var bad := 0
	var total := 0
	for h in H.n:
		total += H.size[h]
		if H.size[h] == 0:
			bad += 1
		for k in H.size[h]:
			var i: int = H.member(h, k)
			if i < 0 or i >= c.n_pers or c._hh[i] != h or c._home[i] != H.home[h]:
				bad += 1
	var per := {}
	var adults := {}
	var emp := {}
	for i in c.n_pers:
		var w: int = c._w(i)
		per[c._home[i]] = int(per.get(c._home[i], 0)) + w
		if c._age[i] == 1:
			adults[c._home[i]] = int(adults.get(c._home[i], 0)) + w
			if c._job[i] == 1:
				emp[c._home[i]] = int(emp.get(c._home[i], 0)) + w
	var mism := 0
	for id in c._home_n.keys():
		if int(c._home_n[id]) != int(per.get(id, 0)) or int(c._home_adults.get(id, 0)) != int(adults.get(id, 0)) \
				or int(c._home_emp.get(id, 0)) != int(emp.get(id, 0)):
			mism += 1
	var over := 0
	for id in per.keys():
		if int(id) == -1:
			continue   # ménages à la rue
		if not g._bld.has(id):
			over += 1
		elif int(g._bld[id].kind) == g.Z_RES and int(per[id]) > c._capacity(g._bld[id]):
			over += 1
	check(label + " : ménages, logements et compteurs cohérents", bad == 0 and total == c.n_pers and mism == 0 and over == 0,
		"(%d agents, %d ménages, %d liens faux, %d compteurs faux, %d logements trop pleins)" % [c.count, H.n, bad, mism, over])


func days(n: int) -> void:
	for k in n:
		g._economy.on_day()
		g._citizens.on_day()


func _run() -> void:
	g._ui._close_menu()
	await g._new_game(0, "Phase2", 900000.0)
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	g._set_speed(4.0)
	await create_timer(10.0).timeout
	g._set_speed(0.0)
	var c = g._citizens
	var H = c.hh
	var eco = g._economy
	days(3)
	g._compute_stats()

	# 1. Entreprises : une par bâtiment d'emploi, postes = capacité × réseaux × activité.
	var biz := 0
	var with_ent := 0
	var jobs := 0.0
	var act_ok := true
	var rev := 0.0
	for b in g._bld.values():
		var k := int(b.kind)
		if k >= 2 and k <= 5 and not g.is_abandoned(b):   # Décision D-3 A du 12 déc. 2026 : « bad » retiré (I-01-09)
			biz += 1
			# I-03-03 (T-ECO-16, mise à jour justifiée) : un local fermé est vacant (« fc »), sans
			# entreprise ; il compte comme local suivi, son activité n'est pas lue.
			with_ent += int((b.has("et") and b.has("ec")) or (b.has("fc") and not b.has("et")))
			act_ok = act_ok and (not b.has("et") or (float(b.ea) >= 0.4 and float(b.ea) <= 1.0))
			rev += float(b.get("er", 0.0))
	check("chaque bâtiment d'emploi a son entreprise (ou est un local vacant, I-03-03)", biz > 50 and with_ent == biz, "(%d / %d)" % [with_ent, biz])
	check("activité entre 40 et 100 %, comptes additionnés", act_ok and absf(rev - eco.revenue) < 1.0,
		"(CA %s €/mois, résultat %s €, %d en difficulté)" % [g._fmt(int(eco.revenue)), g._fmt(int(eco.profit)), eco.in_difficulty])
	var t_types := ", ".join(eco.by_type.keys().slice(0, 5))
	print("TEST types d'entreprises : " + t_types)

	# 2. Faillite : trésorerie sous deux mois de charges → événement, repreneur ; le bâtiment
	# n'est plus dégradé (décision D-3 A du 12 déc. 2026, I-01-09).
	var fid := -1
	for id in g._bld.keys():
		if int(g._bld[id].kind) == g.Z_COM and not g.is_abandoned(g._bld[id]):   # Décision D-3 A du 12 déc. 2026 : « bad » retiré (I-01-09)
			fid = id
			break
	var fb: Dictionary = g._bld[fid]
	var hp_avant := float(fb.get("hp", 100.0))
	# I-03-03 (T-ECO-16, mise à jour justifiée) : plus de repreneur immédiat. La fermeture vient
	# après 2 jours consécutifs sous le seuil (05_02 §C.1) ; le local devient vacant, l'événement
	# est « entreprise_fermee » (qui remplace « faillite »), avec son article.
	var f0: int = g._ev.count_month("entreprise_fermee")
	var j0: int = g._missions.journal.size()
	fb.ec = -1e7
	eco.on_day()
	var ouverte_j1: bool = int(fb.get("firm", -1)) > 0
	if fb.has("ec"):
		fb.ec = -1e7
	eco.on_day()
	# T-LOG-14 (adapté en fin de lot L4) : d'autres entreprises en difficulté peuvent fermer le même
	# jour (loyers et aides de L4 changent la consommation) : un article par fermeture, dont celle-ci.
	var nf: int = g._ev.count_month("entreprise_fermee") - f0
	check("fermeture : après 2 jours sous le seuil, événement, article, local vacant, bâtiment ni abîmé ni abandonné", ouverte_j1
		and nf >= 1
		and not g.is_abandoned(fb) and float(fb.get("hp", 100.0)) == hp_avant and int(fb.occ) == g.OCC_VACANT
		and not fb.has("ec") and not fb.has("et") and fb.has("fc") and g._missions.journal.size() == j0 + nf,
		"(hp %.1f → %.1f, journal %d → %d, %d fermetures, occ %d)" % [hp_avant, float(fb.get("hp", 100.0)), j0, g._missions.journal.size(), nf, int(fb.get("occ", -1))])

	# 3. Loyers : quartier, génération, taille ; taux d'effort.
	var rb: Dictionary = {}
	for b in g._bld.values():
		if int(b.kind) == g.Z_RES:
			rb = b
			break
	var fake := rb.duplicate()
	fake.dens = 0
	var r0: float = H.rent_for(g, fake, 2)
	fake.dens = 1
	var r1: float = H.rent_for(g, fake, 2)
	fake.dens = 2
	var r2: float = H.rent_for(g, fake, 2)
	check("loyer : Ancien < Récent < Nouvelle génération", r0 < r1 and r1 < r2, "(%d / %d / %d €)" % [int(r0), int(r1), int(r2)])
	H.compute(c)
	# T-LOG-14 (adapté en fin de lot L4) : depuis I-04-01, le loyer est celui du bail (signé à
	# l'entrée, révisé chaque mois, D-93 A à D-96 A), plus recalculé chaque jour : chaque ménage
	# logé a un bail (loyer > 0), un ménage sans logement à lui n'en a pas.
	var diff := 0.0
	for h in H.n:
		if H.housed(h):
			diff += float(H.rent[h] <= 0.0)
		else:
			diff += float(H.rent[h] != 0.0)
	check("loyers : un bail pour chaque ménage logé (T-LOG-14)", diff < 1.0 and H.median_rent > 0.0,
		"(loyer médian %d €, taux d'effort médian %d %%, %d %% au-delà de 33 %%)" % [int(H.median_rent), int(H.median_effort * 100.0), int(H.high_effort_share * 100.0)])

	# 4. Logement social : loyers divisés par deux, aide de la ville, réservé aux profils modestes.
	var sid := -1
	var best := 0
	for id in c._home_n.keys():   # immeuble habité qui a encore de la place
		if int(c._home_n[id]) > best and g._bld.has(id) and c._capacity(g._bld[id]) - int(c._home_n[id]) >= 8:
			best = int(c._home_n[id])
			sid = id
	var before := 0.0
	for h in H.n:
		if H.home[h] == sid:
			before += H.rent[h]
	g._toggle_social(sid)
	# T-LOG-14 (adapté en fin de lot L4) : D-96 A, les baux passent au loyer social à la révision
	# mensuelle (revise_leases), pas le jour du changement : loyer de chaque bail = loyer de
	# marché social du logement après la révision, au plus 60 % de l'ancien (−50 % et l'écart
	# entre bail et marché).
	var avant_revision := 0.0
	for h in H.n:
		if H.home[h] == sid:
			avant_revision += H.rent[h]
	c.revise_leases()
	H.compute(c)
	var after := 0.0
	var attendu := 0.0
	for h in H.n:
		if H.home[h] == sid:
			after += H.rent[h]
			attendu += H.market_rent(g, g._bld[sid], int(H.unit[h]))
	g._monthly_flows()
	check("logement social : baux au loyer social à la révision, aide comptée dans l'entretien (T-LOG-14)",
		absf(avant_revision - before) < 1.0 and absf(after - attendu) < 1.0 and after <= before * 0.6 and H.social_subsidy > 0.0
		and absf(g._flow_social - H.social_subsidy) < 0.01, "(loyers %d → %d €, aide %d €/mois)" % [int(before), int(after), int(H.social_subsidy)])
	var rich_in_social := 0
	var modest_in_social := 0
	for k in 60:
		# T-LOG-14 (adapté en fin de lot L4) : droit au logement social par le revenu par unité de
		# consommation (D-110 A, plafond 1 600 €) : revenu donné, 6 000 € (aisé) et 900 € (modeste).
		var d: int = c._find_home(2, 2, -1, -1.0, false, -1, 6000.0, 1.5)
		rich_in_social += int(d >= 0 and bool(g._bld[d].get("soc", false)))
		var d2: int = c._find_home(1, 0, -1, -1.0, false, -1, 900.0, 1.0)
		modest_in_social += int(d2 >= 0 and bool(g._bld[d2].get("soc", false)))
	check("logement social : jamais pour un ménage aisé, en priorité pour un modeste", rich_in_social == 0 and modest_in_social > 30,
		"(aisés %d / 60, modestes %d / 60)" % [rich_in_social, modest_in_social])

	# 5. Déménagements : un ménage étranglé par son loyer part vers moins cher, ou quitte la ville.
	var moved := 0
	var left := 0
	var cheaper := 0
	for k in 20:
		var h: int = randi() % H.n
		H.income[h] = H.rent[h] / 0.7   # taux d'effort de 70 %
		var old_rent: float = H.rent[h]
		var hold: int = H.home[h]
		var r: int = c.consider_move(h)
		if r == 1:
			moved += 1
			cheaper += int(H.rent[h] < old_rent and H.home[h] != hold)
		elif r == 2:
			left += 1
	check("déménagements : vers un loyer plus bas, sinon départ", moved + left > 0 and cheaper == moved,
		"(%d déménagés vers moins cher, %d partis, sur 20)" % [moved, left])
	invariants("après déménagements")

	# 6. Immeuble évacué : les ménages sont relogés en ville quand c'est possible.
	var vid := -1
	for id in c._home_n.keys():
		if int(c._home_n[id]) >= 6 and g._bld.has(id) and not bool(g._bld[id].get("soc", false)):
			vid = id
			break
	var people: int = c.home_count(vid)
	var mv0: int = g._ev.count_month("demenagement")
	var lost: int = c.evict(vid)
	check("évacuation : ménages relogés, immeuble vidé", c.home_count(vid) == 0 and lost < people and g._ev.count_month("demenagement") > mv0,
		"(%d habitants, %d sans solution)" % [people, lost])
	invariants("après évacuation")

	# 7. Générations : re-zoner deux crans plus haut ne fait monter que d'une génération.
	var gid := -1
	for id in g._bld.keys():
		var b: Dictionary = g._bld[id]
		if int(b.kind) == g.Z_RES and int(b.get("dens", 1)) == 0 and not g.is_abandoned(b):   # Décision D-3 A du 12 déc. 2026 : « bad » retiré (I-01-09)
			gid = id
			break
	if gid < 0:
		for id in g._bld.keys():
			var b: Dictionary = g._bld[id]
			if int(b.kind) == g.Z_RES and not g.is_abandoned(b):   # Décision D-3 A du 12 déc. 2026 : « bad » retiré (I-01-09)
				b.dens = 0
				gid = id
				break
	var gb: Dictionary = g._bld[gid]
	g._zdens[int(gb.z) * g.N + int(gb.x)] = 2
	var gen0: int = int(g._ev.total.get("generation", 0))
	for k in 30:
		gb.sat = 0.8
		gb.build = 0.0
		g._end_of_month()
		if int(gb.get("dens", 0)) != 0:
			break
	check("re-zonage : une génération à la fois (Ancien → Récent)", int(gb.dens) == 1 and int(g._ev.total.get("generation", 0)) > gen0,
		"(génération %d, chantier %s)" % [int(gb.dens), "oui" if float(gb.build) > 0.0 else "non"])
	invariants("après reconstruction")

	# 8. Événements et bilan de la semaine dans le Quotidien.
	g._ev.week["arrivee"] = 12
	g._ev.week["depart"] = 3
	var j1: int = g._missions.journal.size()
	g._ev.weekly_summary()
	check("bilan hebdomadaire publié dans le Quotidien", g._missions.journal.size() == j1 + 1 and str(g._missions.journal[0][2]).contains("12 ménages"),
		"(« %s »)" % str(g._missions.journal[0][2]).left(90))

	var e0: int = g._ev.entries.size()
	g._ev.begin_batch()
	for k in 5:
		g._ev.post("expulsion", "Immeuble (%d, 0) évacué" % k, 1, [2, 1])
	g._ev.end_batch()
	check("événements groupés : une seule ligne pour cinq évacuations", g._ev.entries.size() == e0 + 1
		and str(g._ev.entries[0][2]) == "5 immeubles évacués : 10 ménages relogés en ville, 5 sans solution", "(« %s »)" % str(g._ev.entries[0][2]))

	# 9. Sauvegarde version 7 : entreprises et logement social conservés.
	var ents := {}
	for b in g._bld.values():
		if b.has("et"):
			ents["%d,%d" % [b.x, b.z]] = [int(b.et), snappedf(float(b.ea), 0.001), int(round(float(b.get("ec", 0.0)))) if b.has("ec") else null]
	if not g._bld.has(sid) or not bool(g._bld[sid].get("soc", false)):
		for id in g._bld.keys():   # l'immeuble social a pu disparaître pendant les fins de mois
			if int(g._bld[id].kind) == g.Z_RES and not g.is_abandoned(g._bld[id]):   # Décision D-3 A du 12 déc. 2026 : « bad » retiré (I-01-09)
				sid = id
				g._toggle_social(sid)
				break
	var soc_key := "%d,%d" % [g._bld[sid].x, g._bld[sid].z]
	c.indiv_max = c.count
	g._save(8)
	var d = JSON.parse_string(FileAccess.get_file_as_string("user://ville_8.json"))
	check("sauvegarde au format 7 ou plus", int(d.version) >= 7)
	var okl: bool = await g._load(8)
	var same := 0
	var soc_back := false
	for b in g._bld.values():
		var key := "%d,%d" % [b.x, b.z]
		if b.has("et") and ents.has(key):
			var e: Array = ents[key]
			if int(b.et) == e[0] and absf(float(b.ea) - float(e[1])) < 0.002 and (e[2] == null or int(round(float(b.ec))) == e[2]):
				same += 1
		if key == soc_key and bool(b.get("soc", false)):
			soc_back = true
	check("rechargement : entreprises identiques, logement social conservé", okl and same == ents.size() and soc_back,
		"(%d / %d entreprises)" % [same, ents.size()])
	invariants("après rechargement")
	var t0 := Time.get_ticks_usec()
	eco.on_day()
	var t_eco: float = (Time.get_ticks_usec() - t0) / 1000.0
	t0 = Time.get_ticks_usec()
	c.on_day()
	print("TEST coût quotidien : entreprises %.2f ms (%d), ménages %.2f ms (%d ménages)" % [t_eco, eco.count, (Time.get_ticks_usec() - t0) / 1000.0, H.n])
	print("TEST phase 2 : %d réussis, %d échecs" % [ok, ko])
	quit()


func _process(d: float) -> bool:
	t += d
	if step == 0 and g != null and g._booted:
		step = 1
		_run()
	return t > 200.0
