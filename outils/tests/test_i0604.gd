extends SceneTree
## Intervention I-06-04 : logistique reliée aux stocks (09 §8 ; 05_05 §C.7 ; P5.5-D5).
##
## - stock par commerce, commande sous 3 jours de ventes, lots de 10 unités, livraison le
##   lendemain, camion visible par livraison ;
## - T-MOB-10 : industrie supprimée → importations en hausse ; route coupée → « livraison_echec »
##   (DeliveryFailed) puis rupture (ventes réduites) ; retour après réouverture ;
## - retard (≥ 50 % du délai théorique) → livrée, mais « livraison_echec » motif retard ;
## - sauvegarde et chargement d'une sauvegarde sans section « logistique ».
##     godot --headless --path . -s res://outils/tests/test_i0604.gd

var g
var t := 0.0
var started := false
var ok := 0
var ko := 0
var N := 64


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


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	await g._new_game(0, "Livraisons", 900000.0)
	N = g.N
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	for k in 3:
		await day()
	var lg = g._logistics
	var eco = g._economy
	var R = g._routes

	# Commerces suivis, stocks posés.
	var ouverts := 0
	for f in eco.firms.values():
		var b = g._bld.get(int(f.bld))
		if b != null and int(b.kind) == g.Z_COM and int(b.road) >= 0:
			ouverts += 1
	check("chaque commerce ouvert a un stock suivi", ouverts > 0 and lg.shops.size() == ouverts, "(%d commerces, %d suivis)" % [ouverts, lg.shops.size()])

	# Commerce témoin : celui qui vend le plus.
	var fid := -1
	var bmax := {}
	var vmax := 0.0
	for f in eco.firms.values():
		var b = g._bld.get(int(f.bld))
		if b != null and int(b.kind) == g.Z_COM and lg.shops.has(int(f.fid)):
			var v: float = lg.sales_of(b)
			if v > vmax:
				vmax = v
				fid = int(f.fid)
				bmax = b
	check("ventes du jour = part captée ÷ 30 ÷ 500 €", fid >= 0 and vmax > 0.0 and absf(vmax - float(bmax.cap_m) / 30.0 / 500.0) < 1e-4, "(%.2f unités par jour)" % vmax)

	# Commande sous 3 jours de ventes.
	var s: Dictionary = lg.shops[fid]
	if int(s.o) >= 0:
		lg.orders.erase(int(s.o))
		s.o = -1
	s.s = 2.0 * vmax
	var o0: int = lg.total_ordered
	var vj: float = lg.sales_of(bmax)
	await day()
	var oid := int(s.o)
	var od: Dictionary = lg.orders.get(oid, {})
	var lots_att: int = maxi(1, ceili((7.0 * vj - (2.0 * vmax - vj)) / 10.0))
	check("stock sous 3 jours de ventes → une commande, lots pour remonter à 7 jours", oid >= 0 and not od.is_empty() and int(od.lot) == lots_att and lg.total_ordered > o0,
		"(%d lots, %d attendus)" % [int(od.get("lot", 0)), lots_att])
	var stock_avant: float = float(s.s)
	var vj2: float = lg.sales_of(bmax)
	await day()
	check("livrée le lendemain : stock + 10 × lots − ventes du jour ; camion à montrer", not lg.orders.has(oid) and absf(float(s.s) - (stock_avant + 10.0 * int(od.lot) - vj2)) < 0.05 and lg.visual.size() >= 1,
		"(%.1f → %.1f)" % [stock_avant, float(s.s)])

	# Camions visibles tirés des livraisons.
	var fl = g._fleet
	var t0 := 0
	for v in fl._vehicles:
		t0 += int(v.kind == fl.K_TRUCK)
	var avant_q: int = lg.visual.size()
	if avant_q > 0:
		var lv: Array = lg.take_visual()
		fl._spawn_truck_on(int(lv[0]), int(lv[1]))
	var t1 := 0
	for v in fl._vehicles:
		t1 += int(v.kind == fl.K_TRUCK)
	check("un camion visible par livraison (file des livraisons)", avant_q > 0 and lg.visual.size() == avant_q - 1 and t1 == t0 + 1, "(%d → %d camions)" % [t0, t1])

	# --- T-MOB-10 (1) : industrie supprimée → importations en hausse.
	var biens := []
	for f in eco.firms.values():
		var b = g._bld.get(int(f.bld))
		if b != null and int(b.kind) == g.Z_COM and eco.shop_cat(b) == 1 and int(b.road) >= 0:
			biens.append(b)
	var imp_avec := 0
	for b in biens:
		imp_avec += int(int(lg._source(b, int(b.road), 900000 + int(b.road))[0]) < 0)
	var inds := {}
	for k in eco.firms.keys():
		var b = g._bld.get(int(eco.firms[k].bld))
		if b != null and int(b.kind) == g.Z_IND:
			inds[k] = eco.firms[k]
	for k in inds:
		eco.firms.erase(k)
	var imp_sans := 0
	for b in biens:
		imp_sans += int(int(lg._source(b, int(b.road), 900000 + int(b.road))[0]) < 0)
	for k in inds:
		eco.firms[k] = inds[k]
	check("T-MOB-10 : industrie supprimée → commandes de biens importées", inds.size() > 0 and biens.size() > 0 and imp_sans == biens.size() and imp_sans > imp_avec,
		"(%d usines, part locale %.2f ; importées %d → %d sur %d)" % [inds.size(), lg.local_share(false), imp_avec, imp_sans, biens.size()])

	# --- T-MOB-10 (2) : route coupée → DeliveryFailed, puis rupture ; retour après réouverture.
	var dc := int(bmax.road)
	if int(s.o) >= 0:
		lg.orders.erase(int(s.o))
		s.o = -1
	s.s = 0.5 * vmax
	var ev0: int = int(g._ev.total.get("livraison_echec", 0))
	var ru0: int = int(g._ev.total.get("rupture", 0))
	await day()     # commande (stock bas)
	var oid2 := int(s.o)
	# Route coupée au départ de la livraison : les rues autour de la case de départ.
	var coupe := []
	var sc2: int = int(lg.orders[oid2].sc) if lg.orders.has(oid2) else -1
	for nb in [sc2 - 1, sc2 + 1, sc2 - N, sc2 + N]:
		if sc2 >= 0 and nb >= 0 and nb < N * N and int(g._road[nb]) != 0:
			R.block(nb)
			coupe.append(nb)
	await day()     # pas d'itinéraire : échec, rupture
	var ev1: int = int(g._ev.total.get("livraison_echec", 0))
	check("T-MOB-10 : route coupée → livraison en échec (DeliveryFailed)", oid2 >= 0 and lg.orders.has(oid2) and int(lg.orders[oid2].tries) == 1 and ev1 > ev0 and lg.failed_day >= 1,
		"(%d échec(s) ce jour)" % int(lg.failed_day))
	check("T-MOB-10 : stock vide → rupture, ventes × 0,5", bool(s.rup) and float(s.s) == 0.0 and lg.sales_factor(fid) == 0.5 and int(g._ev.total.get("rupture", 0)) > ru0 and lg.ruptures >= 1)
	await day()
	await day()     # troisième échec : commande annulée puis refaite
	check("trois échecs → commande annulée et refaite", not lg.orders.has(oid2) and int(s.o) >= 0 and int(s.o) != oid2)
	for nb in coupe:
		R.unblock(nb)
	await day()
	check("route rouverte → livrée, fin de la rupture", not bool(s.rup) and float(s.s) > 0.0 and lg.sales_factor(fid) == 1.0, "(stock %.1f)" % float(s.s))

	# --- Retard : délai théorique artificiellement court.
	if int(s.o) >= 0:
		lg.orders.erase(int(s.o))
		s.o = -1
	s.s = 0.0
	await day()
	var oid3 := int(s.o)
	var cells3 := -1
	if lg.orders.has(oid3):
		cells3 = R.dist(int(lg.orders[oid3].sc), dc, true)
		lg.orders[oid3].free = 0
	# Quartiers encombrés (1 m/s) au moment de la livraison : 30 min + 1,6 min par case.
	g._mobility.q_speed.fill(1.0)
	var ev2: int = int(g._ev.total.get("livraison_echec", 0))
	await day()
	check("retard ≥ 50 % du délai théorique → livrée, « livraison_echec » motif retard", not lg.orders.has(oid3) and lg.late_day >= 1 and int(g._ev.total.get("livraison_echec", 0)) > ev2,
		"(%d en retard, trajet de %d cases)" % [int(lg.late_day), cells3])

	check("invariants logistique (stocks ≥ 0, commandes rattachées)", lg.check().is_empty() and eco.inv09().is_empty(), str(lg.check()))

	# --- Sauvegarde et chargement.
	var nshops: int = lg.shops.size()
	var nord: int = lg.orders.size()
	var st_fid: float = float(lg.shops[fid].s)
	g._save(6)
	await frames(2)
	await g._load(6)
	await frames(2)
	lg = g._logistics
	check("sauvegarde : stocks et commandes rechargés", lg.shops.size() == nshops and lg.orders.size() == nord and lg.shops.has(fid) and absf(float(lg.shops[fid].s) - st_fid) < 0.01,
		"(%d commerces, %d commandes)" % [lg.shops.size(), lg.orders.size()])
	lg.load_data({})
	check("sauvegarde sans section « logistique » : aucun stock en mémoire", lg.shops.is_empty() and lg.orders.is_empty())
	await day()
	check("premier jour après : stocks posés à 5 jours de ventes, aucune rupture", lg.shops.size() > 0 and lg.ruptures == 0)
	await day()
	check("journée après rechargement sans erreur ; invariants", lg.check().is_empty())

	print("TEST I-06-04 : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)
