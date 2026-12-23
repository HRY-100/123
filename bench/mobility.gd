extends RefCounted
## I-06-01 (05_05 §C.2 à §C.4, P5.5-D1 et D2) : voitures des ménages et choix du mode.
##
## - Voitures : 0, 1 ou 2 par ménage (hid). Probabilité d'en avoir une (05_05 §C.2) :
##     p1 = clamp(0,5 + 0,5 × revenu par UC ÷ 2 000 − 0,25 × densité + 0,15 × (adultes − 1)
##                − 0,2 × desserte en bus, 0,05, 0,95)
##   seconde voiture : p2 = 0,5 × p1 si deux actifs occupés et plus de 1 000 € par UC (D-170).
##   Tirage stable : chaque ménage garde deux nombres au hasard fixés par son identifiant et la
##   graine de la partie ; la possession ne change que si p1 ou p2 changent. Révisée tous les
##   3 jours (un tiers des ménages par jour, D-171), et tout de suite pour un nouveau ménage. Vendue en Impayé et au-delà ; pas d'achat
##   pendant la précarité.
## - Mobilité réduite (pmr) : 3 % des moins de 65 ans, 15 % des 65 ans et plus, fixée par pid.
## - Choix du mode : coût généralisé en minutes, puis logit (θ = 0,15) sur les modes
##   disponibles (05_05 §C.3, §C.4). Travail et école : mode habituel, gardé tant que le
##   logement, la destination et le mois ne changent pas ; réévalué ensuite avec le même nombre
##   au hasard (stable sans changement de coût). Autres motifs : tirage à chaque trajet.

enum { FOOT, CAR, BUS, BIKE, TAXI }      # mêmes indices que citizens.gd
const THETA := 0.15
const V_FOOT := 1.3                      # m/s
const V_BIKE := 4.5
const V_BUS := 9.0                       # fleet.BUS_SPEED
const COMFORT := [1.2, 1.0, 1.15, 1.1, 0.9]
const ACCESS := [0.0, 2.0, 3.0, 1.0, 3.0]   # minutes ; bus : marche jusqu'à l'arrêt
const BUS_WAIT := 5.0                    # demi-intervalle par défaut (sonde) ; sinon celui de la ligne (I-06-02)
## Constantes de mode (minutes) [PI] : calibrées pour garder la part modale de la révision 17
## (T-MOB-14 : ± 10 points ; sonde sonde_l6_modes.gd). Elles portent ce que le coût ne voit pas
## (météo et effort du deux-roues, habitude de la voiture).
const ASC := [-10.0, 8.0, 0.0, 24.0, -6.0]   # pied, voiture, bus, deux-roues, taxi
const CAR_KM := 0.25                     # € par km
const FARE := 1.5                        # € par trajet par défaut (sonde) ; sinon fleet.trip_price (I-06-02)
const TAXI_BASE := 2.0
const TAXI_KM := 1.5
const TAXI_SHARE := 0.05                 # taxi si une course ≤ 5 % du revenu mensuel du ménage
const CAR_MONTH := 180.0                 # € par mois et par voiture (budget des ménages)
const SCALE := 8.0                       # distances × 8 : la carte est une ville en réduction
const MAX_FOOT := 60.0                   # minutes
const MAX_BIKE := 45.0
const PMR_P := [0.03, 0.15]              # moins de 65 ans, 65 ans et plus
const HOURS_MONTH := 151.67
const CAR_P0 := 0.5                      # base de p1 (0,25 dans 05_05 §C.2) : calibrée, D-170
const CAR2_K := 0.5                      # seconde voiture : p2 = 0,5 × p1 (0,4 dans 05_05 §C.2), D-170
const CAR2_UC := 1000.0                  # … si deux actifs occupés et plus de 1 000 € par UC (1 500)

var game
var cars := {}                           # hid → 0, 1 ou 2
var _cars_month := {}                    # hid → jour de la dernière révision (D-171 : un tiers des ménages par jour)
var hab := {}                            # pid → [mode, mois, logement, destination]
var motorised := 0                       # ménages avec au moins une voiture (Σ poids), dernier relevé
var cars_total := 0                      # voitures (Σ poids)
var households_w := 0
var sold_month := 0                      # voitures vendues pour impayé depuis le début du mois
var changed_month := 0                   # modes habituels changés depuis le début du mois
var _month := -1
var choices := 0                         # choix calculés depuis le chargement (coût : sonde)
# I-06-03 (05_05 §C.6, P5.5-D4) : congestion par quartier tirée de l'instantané du trafic.
const QS := 8                            # un quartier = 8 × 8 cases (city_data.Q_SIZE)
const Q_MIN_VEH := 3                     # vitesse d'un quartier connue à partir de 3 véhicules
var q_speed := PackedFloat32Array()      # vitesse moyenne par quartier (m/s, −1 : inconnue)
var q_cong := PackedFloat32Array()       # 1 − vitesse ÷ vitesse libre
var q_veh := PackedInt32Array()          # véhicules du quartier dans l'instantané
var cong_city := 0.0                     # congestion moyenne pondérée par les véhicules
const ACC_EVERY := 7                    # accessibilité recalculée tous les 7 jours (D-185)
const ACC_MIN := 30.0                    # I-06-03 : emplois accessibles en 30 minutes (05_05 §C.8)
var acc_car := PackedFloat32Array()      # postes ouverts accessibles en voiture, par quartier (−1 : pas de logement)
var acc_nocar := PackedFloat32Array()    # … à pied ou en bus
var gap_city := 0.0                      # écart d'accès moyen des quartiers habités (postes)
var acc_us := 0                          # coût du dernier calcul (µs)
var _seed := 0


func setup(g) -> void:
	game = g


func reset() -> void:
	q_speed = PackedFloat32Array()
	q_cong = PackedFloat32Array()
	q_veh = PackedInt32Array()
	cong_city = 0.0
	cars.clear()
	_cars_month.clear()
	hab.clear()
	motorised = 0
	cars_total = 0
	households_w = 0
	sold_month = 0
	changed_month = 0
	_month = -1
	choices = 0
	acc_car = PackedFloat32Array()   # I-09-02 : recalculée au premier jour après un chargement (déterminisme)
	acc_nocar = PackedFloat32Array()
	gap_city = 0.0
	_seed = int(game._registry.game_seed) if game and game._registry else 0


## Nombre au hasard fixe dans [0, 1) pour (sorte, identifiant), selon la graine de la partie.
func _u(kind: int, id: int) -> float:
	var h: int = hash([_seed, kind, id])
	return float(h & 0xFFFFFF) / 16777216.0


func pmr(pid: int, age: int) -> bool:
	return _u(3, pid) < float(PMR_P[1 if age >= 65 else 0])


# --- Voitures des ménages -------------------------------------------------------------------

## Unités de consommation, adultes et actifs occupés d'un ménage.
func _composition(h: int) -> Array:
	var c = game._citizens
	var hh = c.hh
	var day: int = c.today()
	var uc := 0.0
	var adults := 0
	var workers := 0
	for k in int(hh.size[h]):
		var i: int = hh.member(h, k)
		if i < 0 or i >= c.n_pers:
			continue
		var ans := int(floor(float(day - c._birth[i]) / float(c.DEMO_YEAR_DAYS)))
		uc += (1.0 if uc == 0.0 else 0.5) if ans >= 14 else 0.3
		if ans >= 18:
			adults += 1
		if int(c._age[i]) == 1 and int(c._job[i]) == 1:
			workers += 1
	return [maxf(1.0, uc), adults, workers]


## Probabilités [p1, p2] pour le ménage h, au revenu donné (−1 : son revenu actuel).
func car_p(h: int, revenu := -1.0) -> Array:
	var c = game._citizens
	var hh = c.hh
	var comp := _composition(h)
	var inc: float = float(hh.income[h]) if revenu < 0.0 else revenu
	var iuc: float = inc / float(comp[0])
	var dens := 0.5
	var bus := 0.0
	var b = game._bld.get(int(hh.home[h])) if hh.housed(h) else null
	if b != null:
		dens = clampf(float(b.get("dens", 1)) / 2.0, 0.0, 1.0)
		if game._cov.size() > 0:
			bus = float(game._cov[5 * game.N * game.N + int(b.z) * game.N + int(b.x)])
	var p1 := clampf(CAR_P0 + 0.5 * iuc / 2000.0 - 0.25 * dens + 0.15 * (int(comp[1]) - 1) - 0.2 * bus, 0.05, 0.95)
	var p2 := CAR2_K * p1 if int(comp[2]) >= 2 and iuc > CAR2_UC else 0.0
	return [p1, p2]


func cars_of_h(h: int) -> int:
	return int(cars.get(int(game._citizens.hh.hid[h]), 0))


## Congestion par quartier depuis l'instantané du trafic (cases, vitesses, vitesses libres).
func update_congestion() -> void:
	var N: int = game.N
	var qside := N / QS
	var nq := qside * qside
	q_speed.resize(nq)
	q_cong.resize(nq)
	q_veh.resize(nq)
	var sum := PackedFloat32Array()
	sum.resize(nq)
	var free := PackedFloat32Array()
	free.resize(nq)
	q_veh.fill(0)
	var snap: Dictionary = game._sim.snapshot if game._sim and game._sim.snapshot is Dictionary else {}
	var cells: PackedInt32Array = snap.get("cells", PackedInt32Array())
	var sp: PackedFloat32Array = snap.get("speeds", PackedFloat32Array())
	var vm: PackedFloat32Array = snap.get("vmax", PackedFloat32Array())
	for k in mini(cells.size(), mini(sp.size(), vm.size())):
		var cell := cells[k]
		if cell < 0:
			continue
		var q := (cell / N / QS) * qside + (cell % N) / QS
		sum[q] += sp[k]
		free[q] += vm[k]
		q_veh[q] += 1
	var cw := 0.0
	var nw := 0
	for q in nq:
		if q_veh[q] >= Q_MIN_VEH and free[q] > 0.0:
			q_speed[q] = sum[q] / q_veh[q]
			q_cong[q] = clampf(1.0 - sum[q] / free[q], 0.0, 1.0)
			cw += q_cong[q] * q_veh[q]
			nw += q_veh[q]
		else:
			q_speed[q] = -1.0
			q_cong[q] = 0.0
	cong_city = cw / nw if nw > 0 else 0.0


## Vitesse des voitures entre deux cases : moyenne harmonique des vitesses des quartiers de
## départ et d'arrivée ; vitesse de la ville (citizens._speed) si un quartier est inconnu.
func car_speed(a: int, b: int) -> float:
	var v0 := clampf(float(game._citizens._speed), 2.0, 25.0)
	if q_speed.is_empty() or a < 0 or b < 0:
		return v0
	var N: int = game.N
	var qside := N / QS
	var va := float(q_speed[(a / N / QS) * qside + (a % N) / QS])
	var vb := float(q_speed[(b / N / QS) * qside + (b % N) / QS])
	va = v0 if va <= 0.0 else clampf(va, 1.0, 25.0)
	vb = v0 if vb <= 0.0 else clampf(vb, 1.0, 25.0)
	return 2.0 / (1.0 / va + 1.0 / vb)


## I-06-03 : accessibilité (05_05 §C.8). Pour chaque quartier habité, depuis la route du premier
## logement du quartier : postes ouverts joignables en ACC_MIN minutes en voiture (vitesse des
## quartiers, 5 min de stationnement) et sans voiture (à pied, ou en bus si une ligne relie les
## deux cases : marche jusqu'à l'arrêt, attente de la ligne, correspondance). Écart = voiture − sans.
@warning_ignore("integer_division")
func update_access() -> void:
	var t0 := Time.get_ticks_usec()
	var c = game._citizens
	var R = game._routes
	var fl = game._fleet
	var N: int = game.N
	var qside := N / QS
	var nq := qside * qside
	acc_car.resize(nq)
	acc_nocar.resize(nq)
	acc_car.fill(-1.0)
	acc_nocar.fill(-1.0)
	gap_city = 0.0
	if c == null or R == null:
		return
	var src := {}
	for id in game._bld.keys():
		var b: Dictionary = game._bld[id]
		if int(b.kind) != game.Z_RES or int(b.road) < 0:
			continue
		var q := (int(b.z) / QS) * qside + int(b.x) / QS
		if not src.has(q) or int(id) < int(src[q][0]):
			src[q] = [int(id), int(b.road)]
	var cell_m: float = float(game.CELL) * SCALE
	var nsum := 0.0
	var nn := 0
	for q in src.keys():
		var a: int = src[q][1]
		var ac := 0.0
		var an := 0.0
		for jid in c._job_ids:
			var jb = game._bld.get(jid)
			if jb == null:
				continue
			var jr := int(jb.road)
			var cells: int = R.dist_or_estimate(a, jr)
			if cells < 0:
				continue
			var posts := float(c._posts.get(jid, 0.0))
			var m := cells * cell_m
			if 5.0 + m / car_speed(a, jr) / 60.0 <= ACC_MIN:
				ac += posts
			var t := m / V_FOOT / 60.0
			if t > ACC_MIN and fl:
				var lk: Array = fl.link(a, jr)
				if not lk.is_empty():
					var w: float = fl.wait_min(int(lk[0]))
					if lk.size() == 7:
						w += fl.XFER_MIN + fl.wait_min(int(lk[4]))
					t = ACCESS[BUS] + w + m / V_BUS / 60.0
			if t <= ACC_MIN:
				an += posts
		acc_car[q] = ac
		acc_nocar[q] = an
		nsum += ac - an
		nn += 1
	gap_city = nsum / nn if nn > 0 else 0.0
	acc_us = Time.get_ticks_usec() - t0


## Écart d'accès d'un quartier (postes), 0 s'il n'est pas habité.
func gap_of(q: int) -> float:
	if q < 0 or q >= acc_car.size() or acc_car[q] < 0.0:
		return 0.0
	return acc_car[q] - acc_nocar[q]


## Quartier le plus encombré : [quartier, congestion] ou [−1, 0].
func worst_quarter() -> Array:
	var best := -1
	var bc := 0.0
	for q in q_cong.size():
		if q_cong[q] > bc:
			bc = q_cong[q]
			best = q
	return [best, bc]


## Étape « ménages », avant le budget du jour : nouveaux ménages, révision mensuelle, ventes.
func on_day() -> void:
	var c = game._citizens
	if c == null:
		return
	update_congestion()
	if acc_car.is_empty() or int(c.today()) % ACC_EVERY == 0:
		update_access()   # D-185 : ≈ 90 ms dans la ville de test, recalculé chaque semaine
	var hh = c.hh
	var mois := int(game._month_index)
	var day: int = c.today()
	if mois != _month:
		_month = mois
		sold_month = 0
		changed_month = 0
	motorised = 0
	cars_total = 0
	households_w = 0
	for h in hh.n:
		var hid := int(hh.hid[h])
		var w := int(hh.weight[h])
		var s := int(hh.hstate[h])
		var precaire: bool = s >= hh.HS_IMPAYE
		var n := int(cars.get(hid, -1))
		if precaire:
			if n > 0:
				sold_month += w
				cars[hid] = 0
			n = 0
			_cars_month[hid] = day
		elif n < 0 or int(_cars_month.get(hid, -1)) < 0 or (posmod(hid, 3) == posmod(day, 3) and int(_cars_month.get(hid, -1)) != day):
			var p := car_p(h)
			var neuf := int(_u(1, hid) < float(p[0])) + int(_u(2, hid) < float(p[1]))
			if n >= 0 and s != hh.HS_NORMAL:
				neuf = mini(neuf, n)   # en difficulté : pas d'achat
			n = neuf
			cars[hid] = n
			_cars_month[hid] = day
		households_w += w
		cars_total += n * w
		motorised += w * int(n > 0)
	if day % 30 == 0:
		for hid in cars.keys():
			if not hh.index_of_hid.has(hid):
				cars.erase(hid)
				_cars_month.erase(hid)
		for pid in hab.keys():
			if not c._pid_idx.has(pid):
				hab.erase(pid)


## Voiture du ménage libre pour la personne i (adulte) : voitures > autres membres en voiture
## habituelle.
func _car_free(i: int, h: int) -> bool:
	var c = game._citizens
	var hh = c.hh
	var n := cars_of_h(h)
	if n <= 0:
		return false
	var pris := 0
	for k in int(hh.size[h]):
		var j: int = hh.member(h, k)
		if j == i or j < 0 or j >= c.n_pers:
			continue
		var e = hab.get(int(c._pid[j]))
		if e != null and int(e[0]) == CAR:
			pris += 1
	return pris < n


# --- Choix du mode ---------------------------------------------------------------------------

## Coûts généralisés (minutes) des 5 modes ; INF pour un mode indisponible.
## lk : liaison de fleet.link (vide : pas de bus), ou un booléen (sonde, tests).
func costs(i: int, minutes: float, lk, from_cell := -1, to_cell := -1) -> PackedFloat32Array:
	var link := false
	var wait := BUS_WAIT
	var fare := FARE
	var xfer := 0.0
	if lk is bool:
		link = lk
	elif lk is Array and not (lk as Array).is_empty() and game._fleet:
		link = true
		var fl = game._fleet
		wait = fl.wait_min(int(lk[0]))   # I-06-02 : demi-intervalle de la ligne
		fare = fl.trip_price(int(lk[0]))
		if (lk as Array).size() == 7:
			xfer = fl.XFER_MIN + fl.wait_min(int(lk[4]))
	var c = game._citizens
	var hh = c.hh
	var out := PackedFloat32Array([INF, INF, INF, INF, INF])
	var h: int = c._hh[i]
	var day: int = c.today()
	var age := int(floor(float(day - c._birth[i]) / float(c.DEMO_YEAR_DAYS)))
	var reduit := pmr(int(c._pid[i]), age)
	var v_car := clampf(float(c._speed), 2.0, 25.0)
	var d := maxf(0.0, minutes - 5.0) * 60.0 * v_car   # mètres « réels » (même règle que _minutes)
	var km := d / 1000.0
	var comp := _composition(h)
	var inc := maxf(1.0, float(hh.income[h]))
	var vt := maxf(0.01, inc / float(comp[0]) / HOURS_MONTH / 60.0 * 0.5)   # € par minute
	var t_foot := d / V_FOOT / 60.0
	if t_foot <= MAX_FOOT:
		out[FOOT] = t_foot * COMFORT[FOOT] + ASC[FOOT]
	var t_bike := d / V_BIKE / 60.0
	if age >= 11 and not reduit and t_bike <= MAX_BIKE:
		out[BIKE] = ACCESS[BIKE] + t_bike * COMFORT[BIKE] + ASC[BIKE]
	var t_car := d / car_speed(from_cell, to_cell) / 60.0   # I-06-03 : vitesse des quartiers
	if (age >= 18 and _car_free(i, h)) or (age < 18 and cars_of_h(h) > 0):
		out[CAR] = ACCESS[CAR] + t_car * COMFORT[CAR] + CAR_KM * km / vt + ASC[CAR]
		if game._policies and game._policies.has_any("zfe") and (from_cell >= 0 or to_cell >= 0):   # I-08-02 : zone à faibles émissions
			var zf: float = maxf(game._policies.factor("car_cost", game._quarter(from_cell)) if from_cell >= 0 else 1.0,
				game._policies.factor("car_cost", game._quarter(to_cell)) if to_cell >= 0 else 1.0)
			out[CAR] *= zf
	if link:
		out[BUS] = ACCESS[BUS] + wait + xfer + d / V_BUS / 60.0 * COMFORT[BUS] + fare / vt + ASC[BUS]
	var taxi := TAXI_BASE + TAXI_KM * km
	if taxi <= TAXI_SHARE * inc:
		out[TAXI] = ACCESS[TAXI] + t_car * COMFORT[TAXI] + taxi / vt + ASC[TAXI]
	return out


## Logit : mode tiré avec le nombre u dans [0, 1). Aucun mode disponible : à pied.
static func pick(cs: PackedFloat32Array, u: float) -> int:
	var best := INF
	for m in 5:
		best = minf(best, cs[m])
	if best == INF:
		return FOOT
	var w := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
	var tot := 0.0
	for m in 5:
		if cs[m] < INF:
			w[m] = exp(-THETA * (cs[m] - best))
			tot += w[m]
	var r := u * tot
	for m in 5:
		if w[m] <= 0.0:
			continue
		r -= w[m]
		if r < 0.0:
			return m
	for m in range(4, -1, -1):
		if w[m] > 0.0:
			return m
	return FOOT


## Mode d'un trajet de la personne i (05_05 §C.4). regular : travail ou école (mode habituel).
func choose(i: int, home: int, dest: int, minutes: float, regular: bool) -> int:
	var c = game._citizens
	var hb = game._bld.get(home)
	if hb == null:
		return FOOT
	if minutes < 0.0:
		minutes = float(hb.get("commute", 15.0))
	var db = game._bld.get(dest) if dest >= 0 else null
	var link := []
	if db != null and game._fleet:
		link = game._fleet.link(int(hb.road), int(db.road))
	var pid := int(c._pid[i])
	var mois := int(game._month_index)
	if regular:
		var e = hab.get(pid)
		if e != null and int(e[1]) == mois and int(e[2]) == home and int(e[3]) == dest:
			return int(e[0])
	choices += 1
	var cs := costs(i, minutes, link, int(hb.road), int(db.road) if db != null else -1)
	var m: int
	if regular:
		m = pick(cs, _u(4, pid))
		var e = hab.get(pid)
		if e != null and int(e[0]) != m and int(e[2]) == home and int(e[3]) == dest:
			changed_month += 1
		hab[pid] = [m, mois, home, dest]
	else:
		m = pick(cs, c._rng_mob.randf())
	return m


## Mode habituel (budget transport des ménages) : celui du travail ou de l'école, sinon le
## dernier mode de l'agent.
func habit_of(i: int) -> int:
	var c = game._citizens
	var e = hab.get(int(c._pid[i]))
	return int(e[0]) if e != null else int(c._mode[i])


# --- Sauvegarde ------------------------------------------------------------------------------

func save_data() -> Dictionary:
	var cs := {}
	for hid in cars:
		if int(cars[hid]) > 0:
			cs[str(hid)] = int(cars[hid])
	var hb := {}
	for pid in hab:
		hb[str(pid)] = (hab[pid] as Array).duplicate()
	var cm := {}
	for hid in _cars_month:
		cm[str(hid)] = int(_cars_month[hid])
	return {"v": 1, "mois": _month, "cars": cs, "revise": cm, "hab": hb}


## Chargement. Sans section (sauvegarde d'avant I-06-01, étape 9 des migrations) : voitures
## tirées par la formule au premier jour ; tout ménage dont un agent roulait en voiture en
## garde au moins une.
func load_data(d: Dictionary) -> void:
	reset()
	if d.is_empty() or bool(d.get("legacy", false)):
		var c = game._citizens
		if c == null:
			return
		for i in c.count:
			if int(c._mode[i]) == CAR and int(c._age[i]) == 1:
				var hid := int(c.hh.hid[c._hh[i]])
				cars[hid] = maxi(1, int(cars.get(hid, 0)))
				_cars_month[hid] = int(c.today())   # gardée jusqu'à la prochaine révision de ce ménage
		return
	_month = int(d.get("mois", -1))
	var cs = d.get("cars", {})
	var cm = d.get("revise", {})
	if cs is Dictionary and cm is Dictionary:
		for k in cm:
			cars[int(k)] = clampi(int(cs.get(k, 0)), 0, 2)
			_cars_month[int(k)] = int(cm[k])
	var hb = d.get("hab", {})
	if hb is Dictionary:
		for k in hb:
			var e = hb[k]
			if e is Array and (e as Array).size() == 4:
				hab[int(k)] = [clampi(int(e[0]), 0, 4), int(e[1]), int(e[2]), int(e[3])]
