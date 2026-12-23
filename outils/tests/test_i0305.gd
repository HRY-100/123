extends SceneTree
## Intervention I-03-05 : impôt des entreprises sur le chiffre d'affaires (09 §6 ; 05_02 §C.9 ;
## décisions D-84 A, D-85 A).
##
## Ville de 4 000 habitants avec agents :
## - formule : impôt = taux de la zone ÷ 100 × chiffre d'affaires × 0,35 × calibrage ;
##   proportionnel au taux voté ; un local vacant ne paie rien ;
## - T-ECO-12 : au basculement, recette mensuelle des entreprises = ancienne formule (surface)
##   à ± 30 % ;
## - grand livre : la journée inscrit 1/longueur du mois de la recette des entreprises sous
##   « impots_entreprises » ;
## - T-ECO-04 : 20 entreprises fermées : le lendemain, recette des entreprises en baisse de
##   l'impôt des fermées (± 5 %), aides en hausse.
##     godot --headless --path . -s res://outils/tests/test_i0305.gd

const Eco = preload("res://bench/economy.gd")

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


func _process(delta: float) -> bool:
	t += delta
	if not started and t > 1.0:
		started = true
		_run()
	return false


func _jour() -> void:
	g._clock.run_days(1)
	await frames(2)


## Ancienne formule (révision 17, city_life.gd avant I-03-05), pour T-ECO-12.
func _ancien(b: Dictionary) -> float:
	var kind := int(b.kind)
	var lv: float = g._land[int(b.z) * g.N + int(b.x)]
	var rate := int(g._tax[kind]) / 9.0
	var act: float = e.activity(b)
	return b.floors * b.w * b.d * 4 * 0.55 * (1.0 - 0.6 * g._vacancy) * (0.7 + lv * 0.6) * rate * act


## [Σ nouvelle formule, Σ ancienne formule] sur les entreprises ouvertes.
func _recettes() -> Array:
	var nv := 0.0
	var an := 0.0
	for id in g._bld.keys():
		var b: Dictionary = g._bld[id]
		if not Eco.is_business(int(b.kind)) or g.is_abandoned(b) or int(b.get("firm", -1)) <= 0:
			continue
		nv += g._business_tax(b)
		an += _ancien(b)
	return [nv, an]


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	await g._new_game(0, "Fiscalite", 900000.0)
	c = g._citizens
	e = g._economy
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
	await frames(2)
	for _j in 10:
		await _jour()

	# Formule.
	var b0: Dictionary = {}
	for f in e.firms.values():
		var b: Dictionary = g._bld[int(f.bld)]
		if float(b.get("er", 0.0)) > 0.0:
			b0 = b
			break
	var k := int(b0.kind)
	var att: float = float(int(g._tax[k])) / 100.0 * float(b0.er) * 0.35 * float(g.TAX_CAL)
	var t1: float = g._business_tax(b0)
	var taux0 := int(g._tax[k])
	g._tax[k] = taux0 * 2
	var t2: float = g._business_tax(b0)
	g._tax[k] = taux0
	var vac := {"kind": k, "x": b0.x, "z": b0.z, "w": b0.w, "d": b0.d, "floors": b0.floors, "er": 1000.0}
	check("formule : taux ÷ 100 × chiffre d'affaires × 0,35 × calibrage ; double avec le taux ; local vacant : 0",
		absf(t1 - att) < 1e-6 * maxf(1.0, att) and absf(t2 - 2.0 * t1) < 1e-6 * maxf(1.0, t1) and g._business_tax(vac) == 0.0, "(%.3f / %.3f ; %.3f)" % [t1, att, t2])

	# T-ECO-12.
	var r: Array = _recettes()
	var ecart := (float(r[0]) - float(r[1])) / maxf(1e-6, float(r[1]))
	check("T-ECO-12 : au basculement, recette mensuelle des entreprises = ancienne formule ± 30 %", absf(ecart) <= 0.30,
		"(nouvelle %.1f ; ancienne %.1f ; écart %+.0f %%)" % [r[0], r[1], ecart * 100.0])

	# Grand livre.
	var avant: float = float(g._ledger.month.get("impots_entreprises", 0.0))
	var hist0: int = g._ledger.history.size()
	await _jour()
	if g._ledger.history.size() != hist0:
		avant = 0.0   # le mois a été clos pendant la journée
		hist0 = g._ledger.history.size()
		avant = float(g._ledger.month.get("impots_entreprises", 0.0))
		await _jour()
	var inscrit: float = float(g._ledger.month.get("impots_entreprises", 0.0)) - avant
	var flux: float = (g._flow_income - g._flow_income_res - g._flow_fonc) / g._month_len()   # I-08-01 : hors impôt foncier
	check("grand livre : la journée inscrit 1/longueur du mois de la recette des entreprises (impots_entreprises)",
		flux > 0.0 and absf(inscrit - flux) <= 1e-3 * maxf(1e-3, flux), "(%.4f / %.4f)" % [inscrit, flux])

	# T-ECO-04 : fermetures.
	var ids := []
	var impot_fermees := 0.0
	for f in e.firms.values():
		if ids.size() >= 20:
			break
		var b: Dictionary = g._bld[int(f.bld)]
		ids.append(int(f.fid))
		impot_fermees += g._business_tax(b)
	var rec0: float = g._flow_income - g._flow_income_res - g._flow_fonc   # I-08-01 : hors impôt foncier
	c.hh.compute(c)
	var aides0: float = c.hh.aids_m
	var restantes := []
	for f in e.firms.values():
		if not ids.has(int(f.fid)):
			restantes.append(int(f.bld))
	var autres0 := 0.0
	for id in restantes:
		autres0 += g._business_tax(g._bld[id])
	for fid in ids:
		e.close_firm(fid, "test")
	# Aides : le jour même (le lendemain, une partie des licenciés est déjà réembauchée).
	c.hh.compute(c)
	var aides1: float = c.hh.aids_m
	await _jour()
	var rec1: float = g._flow_income - g._flow_income_res - g._flow_fonc
	var autres1 := 0.0
	for id in restantes:
		if g._bld.has(id):
			autres1 += g._business_tax(g._bld[id])
	# Baisse attendue : impôt des fermées, plus la variation propre des autres entreprises.
	var baisse_att := impot_fermees - (autres1 - autres0)
	var baisse := rec0 - rec1
	check("T-ECO-04 : 20 fermetures : recette des entreprises en baisse de l'impôt des fermées (± 5 %), aides en hausse",
		impot_fermees > 0.0 and absf(baisse - baisse_att) <= 0.05 * maxf(impot_fermees, 1e-6) and aides1 > aides0,
		"(baisse %.2f ; attendue %.2f ; impôt des fermées %.2f ; aides le jour même %.0f → %.0f)" % [baisse, baisse_att, impot_fermees, aides0, aides1])
	print("TEST I-03-05 : %d réussis, %d échecs" % [ok, ko])
	quit()
