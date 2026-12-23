extends RefCounted
## I-06-04 (05_05 §C.7, P5.5-D5 option A) : livraisons reliées aux stocks des commerces.
##
## Chaque commerce ouvert a un stock (unités). Il vend chaque jour la part captée des dépenses
## des ménages (economy._capture, b.cap_m) : ventes du jour = cap_m ÷ 30 ÷ UNIT_EUR unités.
## Sous ORDER_DAYS jours de ventes, une commande est créée (une à la fois par commerce) : source
## = entreprise de la ville qui produit ce type de marchandise (industrie pour les biens,
## agriculture pour l'alimentation) si la ville en a en stock et qu'elle est joignable, sinon
## importation par la route de bord de carte la plus proche. Un lot = LOT unités ; la commande
## porte assez de lots pour remonter à TARGET_DAYS jours de ventes.
##
## La commande est livrée à l'étape du lendemain si un itinéraire existe (cases bloquées
## comprises, I-06-03). Délai théorique = trajet à vitesse libre (vitesse de la ville, distance
## du jour de la commande) + LOAD_MIN ; délai réel = trajet du jour à la vitesse des quartiers +
## LOAD_MIN. « À l'heure » si le retard est sous 50 % du délai théorique ; sinon livrée en
## retard, événement « livraison_echec » (DeliveryFailed, motif retard). Sans itinéraire :
## « livraison_echec » (motif route), commande gardée et retentée le lendemain ; au bout de
## MAX_TRIES échecs, elle est annulée et refaite (une autre source peut être joignable).
## Stock vide avec des ventes : rupture (événement « rupture »), ventes × RUPTURE_SALES.
## Chaque livraison donne un camion visible (fleet), dans la limite de MAX_TRUCKS ; au-delà, le
## lot est livré sans camion visible.

const UNIT_EUR := 500.0           # € de ventes au détail par unité de stock [PI]
const LOT := 10.0                 # unités par camion (05_05 §C.7) [PI]
const ORDER_DAYS := 3.0           # commande sous 3 jours de ventes [PI]
const TARGET_DAYS := 7.0          # la commande remonte le stock à 7 jours de ventes [PI]
const INIT_DAYS := 5.0            # stock d'un commerce vu pour la première fois [PI]
const LOAD_MIN := 30.0            # chargement (05_05 §C.7) [PI]
const LATE_SHARE := 0.5           # à l'heure si retard < 50 % du délai théorique
const MAX_TRIES := 3
const RUPTURE_SALES := 0.5        # en rupture, la moitié des ventes est perdue [PI]
const QUEUE_MAX := 60             # camions visibles en attente au plus (au-delà : livrés sans camion)

var game
var shops := {}                   # fid → {"s": stock, "o": oid ou −1, "rup": bool}
var orders := {}                  # oid → {"fid", "src", "sc", "dc", "lot", "day", "free", "imp", "tries"}
var visual: Array = []            # livraisons du jour à montrer : [case de départ, case d'arrivée]
var ordered_day := 0              # commandes créées le dernier jour
var imported_day := 0             # … dont importées
var delivered_day := 0            # livraisons du dernier jour
var on_time_day := 0
var late_day := 0
var failed_day := 0               # échecs faute d'itinéraire
var ruptures := 0                 # commerces en rupture (dernier jour)
var total_delivered := 0
var total_failed := 0
var total_imported := 0
var total_ordered := 0


func setup(g) -> void:
	game = g


func reset() -> void:
	shops.clear()
	orders.clear()
	visual.clear()
	ordered_day = 0
	imported_day = 0
	delivered_day = 0
	on_time_day = 0
	late_day = 0
	failed_day = 0
	ruptures = 0
	total_delivered = 0
	total_failed = 0
	total_imported = 0
	total_ordered = 0


## Ventes du jour d'un commerce (unités).
static func sales_of(b: Dictionary) -> float:
	return maxf(0.0, float(b.get("cap_m", 0.0))) / 30.0 / UNIT_EUR


## Facteur des ventes d'un commerce (economy, recette) : RUPTURE_SALES en rupture.
func sales_factor(fid: int) -> float:
	var s = shops.get(fid)
	return RUPTURE_SALES if s != null and bool(s.rup) else 1.0


func in_rupture(fid: int) -> bool:
	var s = shops.get(fid)
	return s != null and bool(s.rup)


## Étape « logistique » (avant l'économie) : livraisons des commandes d'hier, ventes du jour,
## nouvelles commandes.
func on_day() -> void:
	var eco = game._economy
	if eco == null:
		return
	var day: int = game._citizens.today() if game._citizens else 0
	ordered_day = 0
	imported_day = 0
	delivered_day = 0
	on_time_day = 0
	late_day = 0
	failed_day = 0
	# 1. Livraisons.
	for oid in orders.keys():
		var o: Dictionary = orders[oid]
		if int(o.day) >= day:
			continue
		var s = shops.get(int(o.fid))
		if s == null:
			orders.erase(oid)
			continue
		_deliver(int(oid), o, s, day)
	# 2. Ventes et commandes.
	var seen := {}
	ruptures = 0
	for f in eco.firms.values():
		var b = game._bld.get(int(f.bld))
		if b == null or int(b.kind) != game.Z_COM or int(b.road) < 0:
			continue
		var fid := int(f.fid)
		seen[fid] = true
		var sales := sales_of(b) if eco.held_total(f) > 0 else 0.0
		if not shops.has(fid):
			shops[fid] = {"s": maxf(LOT, INIT_DAYS * sales), "o": -1, "rup": false}
		var s: Dictionary = shops[fid]
		s.s = maxf(0.0, float(s.s) - sales)
		var rup := float(s.s) <= 0.0 and sales > 0.0
		if rup and not bool(s.rup) and game._ev:
			game._ev.emit_record({"kind": "rupture", "src": "logistique", "ids": {"fid": fid, "bld": int(f.bld)},
				"vals": {"n": 1, "ventes": snappedf(sales, 0.01)}})
		s.rup = rup
		ruptures += int(rup)
		if int(s.o) < 0 and sales > 0.0 and float(s.s) < ORDER_DAYS * sales:
			_order(fid, b, s, sales, day)
	for fid in shops.keys():
		if not seen.has(fid):
			var o := int(shops[fid].o)
			if o >= 0:
				orders.erase(o)
			shops.erase(fid)


func _order(fid: int, b: Dictionary, s: Dictionary, sales: float, day: int) -> void:
	var need := TARGET_DAYS * sales - float(s.s)
	var lots := maxi(1, ceili(need / LOT))
	var dc := int(b.road)
	var oid: int = game._registry.new_id("oid") if game._registry else orders.size() + 1
	var src := _source(b, dc, oid)
	var R = game._routes
	var free_cells: int = R.dist(int(src[1]), dc, true) if R else -1
	orders[oid] = {"fid": fid, "src": int(src[0]), "sc": int(src[1]), "dc": dc, "lot": lots,
		"day": day, "free": free_cells, "imp": int(src[0]) < 0, "tries": 0}
	s.o = oid
	ordered_day += 1
	total_ordered += 1
	if int(src[0]) < 0:
		imported_day += 1
		total_imported += 1


## Source d'une commande : [bâtiment, case] ; bâtiment −1 pour une importation.
## Biens (commerce de type ≠ 0) : industrie ; alimentation (type 0) : agriculture. Part locale
## = 1 si la ville a du stock de ce type, sinon production ÷ besoin (05_02 §C.8) ; le tirage
## dépend de la graine et de la commande (stable). Usine locale : la plus proche joignable.
func local_share(food: bool) -> float:
	var eco = game._economy
	if (float(eco.stock_food) if food else float(eco.stock_goods)) > 0.0:
		return 1.0
	var prod := float(game._food) if food else float(game._goods)
	var need := (float(game._pop) * 0.5 + float(game._raw_need)) if food else float(game._goods_need)
	return clampf(prod / need, 0.0, 1.0) if need > 0.0 else 1.0


func _source(b: Dictionary, dc: int, oid: int) -> Array:
	var eco = game._economy
	var R = game._routes
	var food: bool = eco.shop_cat(b) == 0
	var kind: int = game.Z_AGRI if food else game.Z_IND
	var seed: int = int(game._registry.game_seed) if game._registry else 0
	var u := float(hash([seed, "livraison", oid]) & 0xFFFFFF) / float(0x1000000)
	var best := -1
	var best_c := -1
	var best_d := 1 << 30
	if u < local_share(food) and R:
		for f in eco.firms.values():
			var sb = game._bld.get(int(f.bld))
			if sb == null or int(sb.kind) != kind or int(sb.road) < 0 or eco.held_total(f) <= 0:
				continue
			if game.is_abandoned(sb):
				continue
			var d: int = R.dist(int(sb.road), dc, true)
			if d >= 0 and d < best_d:
				best_d = d
				best = int(f.bld)
				best_c = int(sb.road)
	if best >= 0:
		return [best, best_c]
	return [-1, _edge_near(dc)]


## Route de bord de carte la plus proche (à vol d'oiseau) de la case dc ; −1 s'il n'y en a pas.
@warning_ignore("integer_division")
func _edge_near(dc: int) -> int:
	var N: int = game.N
	var best := -1
	var best_d := 1 << 30
	for k in N:
		for idx in [k, (N - 1) * N + k, k * N, k * N + N - 1]:
			if int(game._road[idx]) == 0:
				continue
			var d := absi(idx % N - dc % N) + absi(idx / N - dc / N)
			if d < best_d or (d == best_d and idx < best):
				best_d = d
				best = idx
	return best


func _deliver(oid: int, o: Dictionary, s: Dictionary, day: int) -> void:
	var R = game._routes
	var sc := int(o.sc)
	var dc := int(o.dc)
	var cells: int = R.dist(sc, dc, true) if R and sc >= 0 else -1
	if cells < 0:
		failed_day += 1
		total_failed += 1
		o.tries = int(o.tries) + 1
		if game._ev:
			game._ev.emit_record({"kind": "livraison_echec", "src": "logistique", "ids": {"fid": int(o.fid), "oid": oid},
				"vals": {"n": 1, "motif": "route", "essai": int(o.tries)}})
		if int(o.tries) >= MAX_TRIES:
			orders.erase(oid)
			s.o = -1   # refaite à l'étape des commandes, peut-être depuis une autre source
		return
	var cell_m: float = float(game.CELL) * 8.0
	var v0: float = clampf(float(game._citizens._speed), 2.0, 25.0) if game._citizens else 10.0
	var vq: float = game._mobility.car_speed(sc, dc) if game._mobility else v0
	var free := int(o.free) if int(o.free) >= 0 else cells
	var theo := LOAD_MIN + free * cell_m / v0 / 60.0
	var real := LOAD_MIN + cells * cell_m / vq / 60.0
	var late := real - theo >= LATE_SHARE * theo
	s.s = float(s.s) + LOT * int(o.lot)
	if float(s.s) > 0.0:
		s.rup = false
	s.o = -1
	orders.erase(oid)
	delivered_day += 1
	total_delivered += 1
	if late:
		late_day += 1
		if game._ev:
			game._ev.emit_record({"kind": "livraison_echec", "src": "logistique", "ids": {"fid": int(o.fid), "oid": oid},
				"vals": {"n": 1, "motif": "retard", "minutes": snappedf(real, 0.1), "prevu": snappedf(theo, 0.1)}})
	else:
		on_time_day += 1
	if visual.size() < QUEUE_MAX:
		visual.append([sc, dc])


## Part des livraisons du dernier jour arrivées à l'heure (1 sans livraison).
func on_time_share() -> float:
	return float(on_time_day) / delivered_day if delivered_day > 0 else 1.0


## Prochaine livraison à montrer (camion visible) : [départ, arrivée] ou [].
func take_visual() -> Array:
	return visual.pop_front() if not visual.is_empty() else []


func save_data() -> Dictionary:
	var sh := {}
	for fid in shops:
		var s: Dictionary = shops[fid]
		sh[str(fid)] = [snappedf(float(s.s), 0.001), int(s.o), bool(s.rup)]
	var od := {}
	for oid in orders:
		od[str(oid)] = (orders[oid] as Dictionary).duplicate()
	return {"shops": sh, "orders": od, "td": total_delivered, "tf": total_failed, "ti": total_imported, "to": total_ordered}


## Sans section (sauvegarde d'avant I-06-04) : stocks posés au premier jour (INIT_DAYS de ventes).
func load_data(d: Dictionary) -> void:
	reset()
	var sh = d.get("shops", {})
	if sh is Dictionary:
		for k in sh:
			var a = sh[k]
			if a is Array and (a as Array).size() >= 3:
				shops[int(k)] = {"s": maxf(0.0, float(a[0])), "o": int(a[1]), "rup": bool(a[2])}
	var od = d.get("orders", {})
	if od is Dictionary:
		for k in od:
			var o = od[k]
			if o is Dictionary:
				orders[int(k)] = {"fid": int(o.get("fid", -1)), "src": int(o.get("src", -1)), "sc": int(o.get("sc", -1)),
					"dc": int(o.get("dc", -1)), "lot": maxi(1, int(o.get("lot", 1))), "day": int(o.get("day", 0)),
					"free": int(o.get("free", -1)), "imp": bool(o.get("imp", false)), "tries": int(o.get("tries", 0))}
	# Une commande sans commerce, ou un commerce qui pointe une commande perdue : remis à zéro.
	for oid in orders.keys():
		if not shops.has(int(orders[oid].fid)):
			orders.erase(oid)
	for fid in shops:
		if int(shops[fid].o) >= 0 and not orders.has(int(shops[fid].o)):
			shops[fid].o = -1
	total_delivered = int(d.get("td", 0))
	total_failed = int(d.get("tf", 0))
	total_imported = int(d.get("ti", 0))
	total_ordered = int(d.get("to", 0))
	# Le registre doit donner des « oid » au-delà des commandes rechargées.
	if game and game._registry and not orders.is_empty():
		var mx: int = orders.keys().max()
		if int(game._registry.next_id.get("oid", 1)) <= mx:
			game._registry.next_id["oid"] = mx + 1


## INV : stocks ≥ 0 ; chaque commande en cours appartient à un commerce qui la pointe.
func check() -> Array:
	var errs := []
	for fid in shops:
		if float(shops[fid].s) < 0.0:
			errs.append("logistique : stock négatif (entreprise %d)" % int(fid))
	for oid in orders:
		var fid := int(orders[oid].fid)
		if not shops.has(fid) or int(shops[fid].o) != int(oid):
			errs.append("logistique : commande %d orpheline" % int(oid))
	return errs
