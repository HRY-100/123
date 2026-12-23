extends SceneTree
## Intervention I-01-04 : registre et identifiants stables (bâtiments, personnes, ménages).
## Registre seul ; 10 000 retraits aléatoires de personnes (tables identifiant → indice
## exactes, aucun identifiant réutilisé) ; 360 jours de jeu sans réutilisation ; INV-07 ;
## chargement d'une sauvegarde (format 10 : renumérotation, tables exactes).
## godot --headless --path . -s res://outils/tests/test_i0104.gd
## Doit finir par « TEST i0104 : N réussis, 0 échecs ». Utilise l'emplacement 8.
const VilleRef = preload("res://outils/tests/ville_ref.gd")
const Inv = preload("res://outils/tests/invariants.gd")
const RegistryScript = preload("res://bench/registry.gd")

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


func frames(n: int) -> void:
	for k in n:
		await process_frame


## Identifiants présents : {"bid": {id: true}, "pid": {...}, "hid": {...}}.
func presents() -> Dictionary:
	var c = g._citizens
	var out := {"bid": {}, "pid": {}, "hid": {}}
	for id in g._bld.keys():
		out.bid[int(id)] = true
	for i in c.count:
		out.pid[int(c._pid[i])] = true
	for h in c.hh.n:
		out.hid[int(c.hh.hid[h])] = true
	return out


func _run() -> void:
	# --- 1. Registre seul ---
	var r = RegistryScript.new()
	var a: int = r.new_id("pid")
	var b: int = r.new_id("pid")
	var x: int = r.new_id("bid")
	check("registre : identifiants croissants par type, à partir de 1", a == 1 and b == 2 and x == 1 and r.issued("pid", 2) and not r.issued("pid", 3) and not r.issued("pid", 0))
	var d: Dictionary = r.save_data()
	var r2 = RegistryScript.new()
	r2.load_data(d)
	check("registre : compteurs relus tels quels", r2.new_id("pid") == 3 and r2.new_id("bid") == 2 and r2.new_id("hid") == 1)
	r2.load_data({"pid": -5})
	check("registre : compteur absent ou invalide → 1", r2.new_id("pid") == 1 and r2.new_id("bid") == 1)

	# --- 2. Ville de référence ---
	await VilleRef.build(g)
	await frames(60)
	g._set_speed(0.0)
	g._clock.flush()
	var c = g._citizens
	check("ville de référence : INV-07 (bâtiments, personnes, ménages)", Inv.inv07(g).is_empty(), str(Inv.inv07(g).slice(0, 3)))
	check("ville de référence : chaque personne et chaque ménage a un identifiant", c.count > 1000 and c.hh.n > 300 and c._pid_idx.size() == c.count and c.hh.index_of_hid.size() == c.hh.n, "(%d personnes, %d ménages)" % [c.count, c.hh.n])

	# --- 3. 10 000 retraits aléatoires (ménages entiers, seule façon de retirer une personne) ---
	var rng := RandomNumberGenerator.new()
	rng.seed = 104
	var cible: int = c.count
	var retires := 0
	var pid_partis := {}
	var hid_partis := {}
	var reutil := []
	var t0 := Time.get_ticks_usec()
	var tours := 0
	while retires < 10000 and c.hh.n > 0 and tours < 100000:
		tours += 1
		var h: int = rng.randi() % c.hh.n
		hid_partis[int(c.hh.hid[h])] = true
		for k in c.hh.size[h]:
			pid_partis[int(c._pid[c.hh.member(h, k)])] = true
		retires += c._remove_household(h)
		# On remplit à nouveau pour garder une population comparable.
		var essais := 0
		while c.count < cible and essais < 8:
			essais += 1
			var n0: int = c.count
			if c._add_household() == 0:
				break
			for i in range(n0, c.count):
				if pid_partis.has(int(c._pid[i])):
					reutil.append("pid %d" % c._pid[i])
			if hid_partis.has(int(c.hh.hid[c.hh.n - 1])):
				reutil.append("hid %d" % c.hh.hid[c.hh.n - 1])
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	check("10 000 retraits : effectués", retires >= 10000, "(%d personnes, %d ménages retirés, %d tours)" % [retires, hid_partis.size(), tours])
	check("10 000 retraits : tables identifiant → indice exactes (INV-07)", Inv.inv07(g).is_empty(), str(Inv.inv07(g).slice(0, 3)))
	check("10 000 retraits : aucun identifiant réutilisé par une nouvelle personne ou un nouveau ménage", reutil.is_empty(), str(reutil.slice(0, 3)))
	var vivants := presents()
	var revenus := 0
	for p in vivants.pid:
		revenus += int(pid_partis.has(p))
	check("10 000 retraits : aucune personne retirée n'est encore présente", revenus == 0, "(%d)" % revenus)
	check("10 000 retraits : invariants actifs", Inv.check_all(g).is_empty(), str(Inv.check_all(g).slice(0, 3)))
	print("TEST mesure : %d retraits et remplissages en %.0f ms (%.1f µs par personne retirée)" % [retires, ms, ms * 1000.0 / maxi(1, retires)])

	# --- 4. 360 jours de jeu : aucun identifiant réutilisé ---
	var partis := {"bid": {}, "pid": {}, "hid": {}}
	var avant := presents()
	var max_av := {"bid": g._registry.next_id.bid, "pid": g._registry.next_id.pid, "hid": g._registry.next_id.hid}
	var reprises := []
	var inv_ko := []
	for jour in 360:
		if jour % 30 == 14:
			# Décision D-3 A du 12 déc. 2026 (I-01-09) : la ville ne décline plus d'elle-même ;
			# le test démolit lui-même un immeuble habité par mois pour que des bâtiments,
			# des personnes et des ménages disparaissent bien pendant les 360 jours.
			for id in g._bld.keys():
				if int(g._bld[id].kind) == g.Z_RES and g._citizens.home_count(id) > 0:
					g._remove_building(id)
					break
		g._clock.run_days(1)
		await frames(2)   # les arrivées et départs de ménages se font à l'image
		var now := presents()
		for k in ["bid", "pid", "hid"]:
			for id in avant[k]:
				if not now[k].has(id):
					partis[k][id] = true
			for id in now[k]:
				if partis[k].has(id):
					reprises.append("%s %d (jour %d)" % [k, id, g._last_day])
		avant = now
		if jour % 30 == 29:
			var e: Array = Inv.inv07(g)
			if not e.is_empty():
				inv_ko.append("jour %d : %s" % [g._last_day, str(e.slice(0, 2))])
	check("360 jours : aucun identifiant réapparu après sa disparition", reprises.is_empty(), str(reprises.slice(0, 3)))
	check("360 jours : des entités ont bien disparu (le contrôle porte sur quelque chose)",
		partis.pid.size() > 0 and partis.hid.size() > 0 and partis.bid.size() > 0,
		"(bâtiments %d, personnes %d, ménages %d disparus)" % [partis.bid.size(), partis.pid.size(), partis.hid.size()])
	check("360 jours : compteurs seulement croissants", g._registry.next_id.bid >= max_av.bid and g._registry.next_id.pid >= max_av.pid and g._registry.next_id.hid >= max_av.hid,
		str(g._registry.next_id))
	check("360 jours : INV-07 vrai tous les 30 jours", inv_ko.is_empty(), str(inv_ko.slice(0, 2)))

	# --- 5. Sauvegarde et chargement (format 11 : identifiants gardés tels quels, tables exactes) ---
	# Décision D-1 A du 12 déc. 2026 (I-01-08) : au format 10, le chargement renumérotait tout ;
	# au format 11, identifiants et compteurs sont repris tels qu'à la sauvegarde.
	var n_av: int = c.count
	var hn_av: int = c.hh.n
	g._save(8)
	var pid_av := {}
	for i in c.count:
		pid_av[int(c._pid[i])] = true
	var cpt_av := str(g._registry.next_id)
	var okl: bool = await g._load(8)
	var pid_ap := {}
	for i in g._citizens.count:
		pid_ap[int(g._citizens._pid[i])] = true
	var cpt_ap := str(g._registry.next_id)   # relevés aussitôt : des habitants arrivent ensuite à chaque image
	# Lot 5+ (I-05-00) : effectifs et tables relevés aussitôt eux aussi, avant les images (des
	# ménages arrivent pendant les 3 images : 4 229 / 4 226 à la seconde série du lot L4).
	var n_ap: int = g._citizens.count
	var hn_ap: int = g._citizens.hh.n
	var inv_ap: Array = Inv.inv07(g)
	await frames(3)
	c = g._citizens
	check("chargement : mêmes effectifs, tables exactes (INV-07)", okl and n_ap == n_av and hn_ap == hn_av and inv_ap.is_empty(),
		"(%d/%d personnes, %d/%d ménages) %s" % [n_ap, n_av, hn_ap, hn_av, str(inv_ap.slice(0, 2))])
	check("chargement : identifiants des personnes et compteurs identiques à la sauvegarde (format 11)", okl and pid_ap.size() == pid_av.size()
		and pid_ap.keys().all(func(k): return pid_av.has(k)) and cpt_ap == cpt_av,
		"(%d/%d identifiants, compteurs %s / %s)" % [pid_ap.size(), pid_av.size(), cpt_ap, cpt_av])
	check("invariants actifs à la fin", Inv.check_all(g).is_empty(), str(Inv.check_all(g).slice(0, 3)))
	print("TEST i0104 : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)


func _process(d: float) -> bool:
	t += d
	if step == 0 and g != null and g._booted:
		step = 1
		_run()
	return t > 1500.0
