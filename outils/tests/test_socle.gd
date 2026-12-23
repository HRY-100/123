extends SceneTree
## Socle des tests v11 (intervention I-00-03) : ville de référence, forçages et invariants,
## vérifiés sur la révision 17 sans modifier le jeu.
## godot --headless --path . -s res://outils/tests/test_socle.gd
## Doit finir par « TEST socle : N réussis, 0 échecs ».
const VilleRef = preload("res://outils/tests/ville_ref.gd")
const Forcer = preload("res://outils/tests/forcer.gd")
const Inv = preload("res://outils/tests/invariants.gd")
const JOURS := 10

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


func _run() -> void:
	# 1. Ville de référence
	var r: Dictionary = await VilleRef.build(g)
	print("TEST ville de référence : ", r)
	check("ville de référence construite", int(r.batiments) > 500 and int(r.routes) > 200,
		"(%d bâtiments, %d routes)" % [r.batiments, r.routes])
	await frames(240)   # les agents se créent au fil des images (citizens._process_inner)
	check("habitants créés", g._citizens.count > 500, "(%d agents)" % g._citizens.count)

	# 2. Invariants sur la ville neuve
	print("TEST invariants actifs : ", Inv.actifs())
	var e: Array = Inv.check_all(g)
	check("invariants actifs sur la ville neuve", e.is_empty(), str(e))

	# 3. Avance du temps sans attente, invariants chaque jour
	var d0 := int(g._time / g.day_cycle_s)
	var fails := 0
	for k in JOURS:
		Forcer.jour(g)
		await frames(20)
		var ek: Array = Inv.check_all(g)
		if not ek.is_empty():
			fails += 1
			print("TEST jour %d : %s" % [d0 + k + 1, ek])
	check("avance de %d jours sans attente" % JOURS, int(g._time / g.day_cycle_s) == d0 + JOURS,
		"(jour %d → %d)" % [d0, int(g._time / g.day_cycle_s)])
	check("invariants actifs vrais chaque jour", fails == 0, "(%d jour(s) en échec)" % fails)

	# 4. Forçages
	var com := Forcer.premier(g, g.Z_COM)
	if com >= 0 and g._bld[com].has("et"):
		g._bld[com].ea = 0.95
		Forcer.faillite(g, com)
		# I-03-03 (T-ECO-16, mise à jour justifiée) : plus de repreneur immédiat ; le local fermé
		# est vacant, sans entreprise.
		check("forçage : fermeture (local vacant, sans repreneur immédiat, I-03-03)", not g._bld[com].has("et")
			and int(g._bld[com].get("firm", -1)) <= 0 and int(g._bld[com].occ) == g.OCC_VACANT,
			"(occ %d, et %s)" % [int(g._bld[com].get("occ", -1)), str(g._bld[com].get("et", "—"))])
	else:
		check("forçage : faillite", false, "aucun commerce avec entreprise")
	var res := Forcer.premier(g, g.Z_RES)
	var hp0 := float(g._bld[res].get("hp", 100.0))
	Forcer.degats(g, res, 20.0)
	check("forçage : dégâts", float(g._bld[res].get("hp", 100.0)) < hp0,
		"(hp %.1f → %.1f)" % [hp0, float(g._bld[res].get("hp", 100.0))])
	Forcer.impot(g, g.Z_RES, 12)
	check("forçage : impôt 12", int(g._tax[g.Z_RES]) == 12)
	Forcer.impot(g, g.Z_RES, 30)
	check("forçage : impôt borné à 20 par _change_tax", int(g._tax[g.Z_RES]) == 20)
	Forcer.argent(g, 1234.0)
	check("forçage : argent", is_equal_approx(float(g._money), 1234.0))
	var e2: Array = Inv.check_all(g)
	check("invariants actifs après forçages", e2.is_empty(), str(e2))

	# 5. Contre-épreuve : une donnée cassée exprès doit être détectée, puis tout est rétabli.
	var c = g._citizens
	var w := -1
	for i in c.count:
		if c._work[i] >= 0:
			w = c._work[i]
			break
	if w >= 0:
		c._work_n[w] = int(c._work_n[w]) + 1
		var e3: Array = Inv.check_all(g)
		c._work_n[w] = int(c._work_n[w]) - 1
		check("contre-épreuve : compteur de lieu faussé détecté (INV-04)", e3.size() > 0 and str(e3[0]).begins_with("INV-04"), str(e3))
	var h0: int = c._hh[0]
	c._hh[0] = c.hh.n + 5
	var e4: Array = Inv.check_all(g)
	c._hh[0] = h0
	check("contre-épreuve : ménage hors liste détecté (INV-02)", e4.size() > 0 and str(e4[0]).begins_with("INV-02"), str(e4))
	g._tax[g.Z_IND] = 25
	var e5: Array = Inv.check_all(g)
	g._tax[g.Z_IND] = 9
	check("contre-épreuve : impôt à 25 détecté (INV-09)", e5.size() > 0 and str(e5[0]).begins_with("INV-09"), str(e5))
	check("état rétabli après la contre-épreuve", Inv.check_all(g).is_empty())

	print("TEST socle : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)


func _process(d: float) -> bool:
	t += d
	if step == 0 and g != null and g._booted:
		step = 1
		_run()
	return t > 300.0
