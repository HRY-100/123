extends Node
## Phase 4 : secours (demandé par le propriétaire le 5 décembre 2026).
##
## Un incident (incendie, malaise, accident, cambriolage) appelle un véhicule. Il part de la
## station libre la plus proche par la route (caserne, clinique, commissariat), roule
## (fleet.gd le dessine, les voitures lui cèdent le passage) et le délai d'arrivée décide du
## résultat. Chaque station a un nombre de véhicules : quand tout est sorti, l'incident attend.
##
## Le temps est compté en secondes de jeu (une journée = DAY_LENGTH = 120 s) : les véhicules
## roulent à vitesse réelle alors que l'horloge du jeu est très accélérée, un délai en
## « minutes de l'horloge » n'aurait pas de sens (30 s de trajet = 6 heures de jeu).
##
## Pas de décès (choix du propriétaire) : on compte soignés, hospitalisés, hospitalisés dans un
## état grave, bâtiments sauvés, endommagés ou perdus.

enum { T_FIRE, T_MED, T_ACC, T_THEFT, T_PATROL }
const TYPE_NAMES := ["Incendie", "Malaise", "Accident", "Cambriolage", "Patrouille"]
const K_FIRE := 5
const K_AMB := 6
const K_POLICE := 7
const FIRE_SAVE := 40.0       # s : arrivée à temps, bâtiment sauvé
const FIRE_LATE_HP := 20.0     # points d'état perdus si les pompiers arrivent trop tard [PI] (I-01-09)
const FIRE_LOST := 80.0       # s : au-delà sans pompiers, le bâtiment est perdu
const MED_OK := 25.0          # s : soigné sur place
const MED_HOSP := 60.0        # s : hospitalisé ; au-delà, état grave
const MED_GIVE := 120.0       # s sans ambulance : transporté par des proches, état grave
const THEFT_CATCH := 30.0     # s : police à temps, auteurs interpellés
const THEFT_GIVE := 60.0      # s sans police : partis avec le butin
const ACC_CLEAR := 10.0       # s sur place pour dégager la chaussée
const ACC_SELF := 90.0        # s sans police : dégagée par les usagers
const UNITS := [0, 2, 3, 5]   # véhicules par station selon le niveau (budget 100 %)
const PATROL_EVERY := 8.0
const TICK := 0.5

var game
var incidents: Array = []     # {id, type, bld, cell, t0, need: Array[kind], arr: {kind: délai}, …}
var _next := 1
var _acc := 0.0
var _patrol_acc := 0.0
var _rng := RandomNumberGenerator.new()
var _rate_acc := [0.0, 0.0, 0.0]   # malaises, accidents, cambriolages en attente (fractions)
## Statistiques : du jour, de la veille, depuis le début (sauvegardées).
var today := {}
var last := {}
var totals := {}
var acc_tries := 0             # tentatives d'accident (mesure pour les tests)
var hospitalised := 0          # I-05-03 : hospitalisations après un malaise, depuis le chargement
var blocked := PackedInt32Array()  # carrefours bloqués par un accident (mesure)


func setup(g) -> void:
	game = g
	_rng = g._registry.rng("secours")   # I-01-07
	today = _zero()
	last = _zero()
	totals = _zero()


func _zero() -> Dictionary:
	return {"n": [0, 0, 0, 0], "delay": [0.0, 0.0, 0.0, 0.0], "arrived": [0, 0, 0, 0], "waited": 0,
		"fire_saved": 0, "fire_damaged": 0, "fire_lost": 0,
		"med_ok": 0, "med_hosp": 0, "med_grave": 0, "med_queue": 0,
		"acc_cleared": 0, "theft_caught": 0, "theft_loss": 0, "patrols": 0}


func reset() -> void:
	incidents.clear()
	_next = 1   # I-02-04b (D-36 A) : identifiants d'incident repartis de 1 à chaque partie
	if game and game._fleet:
		game._fleet.clear_emergencies()
	today = _zero()
	last = _zero()
	totals = _zero()
	_rate_acc = [0.0, 0.0, 0.0]
	hospitalised = 0


func _now() -> float:
	return float(game._time)


func _count(key: String, n := 1) -> void:
	today[key] = int(today[key]) + n
	totals[key] = int(totals[key]) + n


# --- Boucle -----------------------------------------------------------------------------

func _process(_delta: float) -> void:
	if game == null or not game._booted or game._sim_speed <= 0.0:
		_hold_blocks()
		return
	var t0 := Time.get_ticks_usec()
	var dt: float = float(game._frame_dt) * maxf(game._sim_speed, 0.0)
	_acc += dt
	_patrol_acc += dt
	if _acc >= TICK:
		_tick(_acc)
		_acc = 0.0
	if _patrol_acc >= PATROL_EVERY:
		_patrol_acc = 0.0
		_patrol()
	_hold_blocks()
	game._prof_add("secours", Time.get_ticks_usec() - t0)


## Les accidents bloquent leur carrefour tant que la chaussée n'est pas dégagée.
func _hold_blocks() -> void:
	blocked = PackedInt32Array()
	for inc in incidents:
		if int(inc.type) == T_ACC and not bool(inc.get("cleared", false)):
			blocked.append(int(inc.cell))
	if not blocked.is_empty() and game and game._sim:
		game._sim.set_emergency(blocked, PackedInt32Array())


func _tick(dt: float) -> void:
	_generate(dt)
	_relever()
	_scan_fires()
	_burn(dt)
	var now := _now()
	for inc in incidents.duplicate():
		_send_pending(inc)
		_timeouts(inc, now)
	_releve = false
	incidents = incidents.filter(func(i): return not bool(i.get("done", false)))


# Relevé d'un passage (optimisation v1.0) : bâtiments en feu et casernes, notés une fois au lieu
# de relire toute la ville pour chaque incident. Il ne vaut que pendant le passage (_releve).
var _releve := false
var _feux: Array = []        # bâtiments en feu, dans l'ordre de game._bld
var _casernes := {}          # type de bâtiment → ses identifiants, dans l'ordre de game._bld


func _relever() -> void:
	_feux.clear()
	_casernes = {_base_kind(K_FIRE): [], _base_kind(K_AMB): [], _base_kind(K_POLICE): []}
	var bld: Dictionary = game._bld
	for id in bld:
		var b: Dictionary = bld[id]
		if int(b.get("fire", 0)) > 0:
			_feux.append(id)
		var l = _casernes.get(int(b.kind))
		if l != null:
			l.append(id)
	_releve = true


## Bâtiments de type « bk » : le relevé pendant un passage, sinon toute la ville.
func _ids_caserne(bk: int) -> Array:
	return _casernes[bk] if _releve and _casernes.has(bk) else game._bld.keys()


## Un incendie ronge les PV du bâtiment (0 vers FIRE_LOST s sans pompiers) et le noircit.
func _burn(dt: float) -> void:
	var lost := []
	for id in _feux:
		var b: Dictionary = game._bld[id]
		if int(b.get("fire", 0)) > 0 and game._hurt(b, dt * 100.0 / FIRE_LOST, dt / 30.0):
			lost.append(id)
	for id in lost:
		for inc in incidents:
			if int(inc.get("bld", -1)) == int(id):
				inc.done = true
		_incident_deaths(true, id, FIRE_LOST)   # I-02-03 : brûlé sans pompiers, risque maximal
		game._fire_destroy(id)


# --- Incidents ----------------------------------------------------------------------------

func _new(type: int, bld: int, cell: int, need: Array) -> Dictionary:
	var inc := {"id": _next, "type": type, "bld": bld, "cell": cell, "t0": _now(), "need": need, "arr": {}, "sent": {}}
	_next += 1
	incidents.append(inc)
	if type != T_PATROL:
		today.n[type] += 1
		totals.n[type] += 1
	return inc


func _find(id: int) -> Dictionary:
	for inc in incidents:
		if int(inc.id) == id:
			return inc
	return {}


func _open_for(type: int, bld: int) -> bool:
	for inc in incidents:
		if int(inc.type) == type and int(inc.bld) == bld:
			return true
	return false


## Un incendie qui démarre (city_life._ignite, propagation, ancienne sauvegarde) devient un
## incident dès qu'on le voit.
func _scan_fires() -> void:
	for id in _feux:
		var b: Dictionary = game._bld[id]
		if int(b.get("fire", 0)) > 0 and int(b.road) >= 0 and not _open_for(T_FIRE, id):
			_new(T_FIRE, id, int(b.road), [K_FIRE])


## Malaises (selon les habitants et la maladie), accidents (selon la circulation),
## cambriolages (selon la criminalité de chaque quartier). Taux par journée de jeu.
func _generate(dt: float) -> void:
	var day: float = dt / float(game.DAY_LENGTH)
	var res: float = float(game._pop)
	_rate_acc[0] += day * res * 0.0006 * (0.6 + float(game._sick_avg))
	while _rate_acc[0] >= 1.0:
		_rate_acc[0] -= 1.0
		var hid := _pick_home()
		if hid >= 0:
			_new(T_MED, hid, int(game._bld[hid].road), [K_AMB])
	var sim = game._sim
	if sim and sim.trip_mode:
		var snap: Dictionary = sim.snapshot   # copie publiée par le trafic (I-01-10)
		_rate_acc[1] += day * float(snap.on_road) / 70.0 * (1.0 + 3.0 * float(snap.stopped))
		while _rate_acc[1] >= 1.0:
			_rate_acc[1] -= 1.0
			acc_tries += 1   # tentative (peut échouer si aucune voiture n'est sur une rue)
			_new_accident()
	var qc: PackedFloat32Array = game._q_crime
	var rate := 0.0
	for q in qc.size():
		rate += maxf(0.0, qc[q] - 0.3) * 2.5
	_rate_acc[2] += day * rate
	while _rate_acc[2] >= 1.0:
		_rate_acc[2] -= 1.0
		_new_theft()


## I-05-03 (05_04 §C.4) : malaise d'une personne qui attend des soins (ou sans clinique
## accessible). Incident T_MED à son logement, avec la personne (« pid ») et l'événement
## « malaise » relié à sa cause (l'attente). Renvoie l'identifiant de l'incident (−1 sinon).
func malaise_of(pid: int, bld: int, cause: int = -1) -> int:
	var b = game._bld.get(bld)
	if b == null or int(b.road) < 0:
		return -1
	var inc := _new(T_MED, bld, int(b.road), [K_AMB])
	inc.pid = pid
	if game._ev:
		inc.eid = game._ev.emit_record({"kind": "malaise", "src": "secours", "cause": cause,
			"ids": {"pid": pid, "bld": bld}, "vals": {"n": 1}})
	_count("med_queue")
	return int(inc.id)


## I-05-03 : malaise traité à temps (entre MED_OK et MED_HOSP) : la personne est hospitalisée
## 1 à 3 jours, hors activité (elle reste chez elle à son retour, comme un blessé).
func _hospitalise(inc: Dictionary) -> void:
	var c = game._citizens
	var pid := int(inc.get("pid", -1))
	var i: int = int(c._pid_idx.get(pid, -1)) if c and pid >= 0 else -1
	if i < 0:
		return
	var day: int = c.today()
	var n := 1 + _rng.randi() % 3
	c.set_hurt(i, maxi(int(c._hurt[i]), day + n))
	c.sante_add(i, 0.05)
	hospitalised += 1
	if game._ev:
		game._ev.emit_record({"kind": "hospitalisation", "src": "secours", "cause": int(inc.get("eid", -1)),
			"ids": {"pid": pid, "bld": int(inc.bld)}, "vals": {"n": 1, "jours": n}})


func _pick_home() -> int:
	var ids: Array = game._bld.keys()
	if ids.is_empty():
		return -1
	for _t in 12:
		var id: int = ids[_rng.randi() % ids.size()]
		var b: Dictionary = game._bld[id]
		if int(b.kind) == game.Z_RES and int(b.road) >= 0 and float(b.get("build", 0.0)) <= 0.0:
			if game._citizens == null or game._citizens.home_count(id) > 0:
				return id
	return -1


## Accident : là où roule une voiture de la simulation, lue dans l'instantané publié par le
## trafic (I-01-10, A9) : même tirage qu'avant sur les emplacements de véhicules.
func _new_accident() -> void:
	var cells: PackedInt32Array = game._sim.snapshot.cells
	var cell := -1
	for _t in 10:
		var i := _rng.randi() % maxi(1, cells.size())
		if i < cells.size() and cells[i] >= 0:
			var node: int = cells[i]
			if node >= 0 and node < game.N * game.N and game._road[node] != 0 and game._road[node] != game.R_HIGHWAY:
				cell = node
				break
	if cell < 0:
		return
	for inc in incidents:
		if int(inc.type) == T_ACC and int(inc.cell) == cell:
			return
	var need := [K_POLICE]
	var injured := _rng.randf() < 0.5
	if injured:
		need.append(K_AMB)
	var inc := _new(T_ACC, -1, cell, need)
	inc.injured = injured
	if game._fleet:
		game._fleet.add_wreck(cell, int(inc.id))
	game._log_event("Accident (%d, %d) : la rue est bloquée jusqu'à l'arrivée de la police%s" % [cell % game.N, cell / game.N, ", un blessé" if injured else ""], "accident")


func _new_theft() -> void:
	var qc: PackedFloat32Array = game._q_crime
	var tot := 0.0
	for q in qc.size():
		tot += maxf(0.0, qc[q] - 0.3)
	if tot <= 0.0:
		return
	var r := _rng.randf() * tot
	var qsel := 0
	for q in qc.size():
		r -= maxf(0.0, qc[q] - 0.3)
		if r <= 0.0:
			qsel = q
			break
	var best := -1
	var bc := -1.0
	for id in game._bld.keys():
		var b: Dictionary = game._bld[id]
		var i: int = int(b.z) * game.N + int(b.x)
		if int(b.kind) >= game.S_POWER or int(b.road) < 0 or game._quarter(i) != qsel:
			continue
		var c: float = game._crime[i] + _rng.randf() * 0.2
		if c > bc:
			bc = c
			best = id
	if best >= 0:
		_new(T_THEFT, best, int(game._bld[best].road), [K_POLICE])


## Déclenche un événement de la simulation pour le mode de test en jeu réel.
## Ces événements sont volontaires et suivent les mêmes règles et sauvegardes que les événements normaux.
func test_scenario(name: String) -> String:
	match name:
		"fire":
			for id in game._bld.keys():
				var b: Dictionary = game._bld[id]
				if int(b.kind) >= game.S_POWER or int(b.road) < 0 or int(b.get("fire", 0)) > 0 \
						or float(b.get("build", 0.0)) > 0.0:
					continue
				game._ignite(int(id))
				game._log_event("Incendie déclenché par le mode de test (%d, %d)" % [int(b.x), int(b.z)], "incendie")
				return "Incendie déclenché en (%d, %d)." % [int(b.x), int(b.z)]
			return "Impossible : aucun bâtiment achevé, relié à une route et non incendié."
		"medical":
			var c = game._citizens
			if c == null:
				return "Impossible : les habitants ne sont pas initialisés."
			for i in c.count:
				var id := int(c._home[i])
				var b: Dictionary = game._bld.get(id, {})
				if b.is_empty() or int(b.kind) != game.Z_RES or int(b.road) < 0:
					continue
				var incident_id := malaise_of(int(c._pid[i]), id)
				if incident_id >= 0:
					return "Malaise déclenché pour l'habitant %d (incident %d)." % [int(c._pid[i]), incident_id]
			return "Impossible : aucun habitant individuel dans un logement relié à une route."
		"accident":
			var before := incidents.size()
			_new_accident()
			if incidents.size() > before:
				return "Accident déclenché sur une route fréquentée."
			return "Impossible : aucune voiture sur une route admissible pour l'accident."
		"theft":
			var before := incidents.size()
			_new_theft()
			if incidents.size() > before:
				return "Cambriolage déclenché dans un quartier admissible."
			return "Impossible : aucun quartier avec une criminalité suffisante pour le cambriolage."
		_:
			return "Scénario inconnu : %s." % name


# --- Stations et véhicules ----------------------------------------------------------------

func _base_kind(kind: int) -> int:
	return game.S_FIRE if kind == K_FIRE else (game.S_HEALTH if kind == K_AMB else game.S_POLICE)


## Véhicules d'une station : 2, 3 ou 5 selon le niveau, × budget (au moins 1).
## I-05-05 (P5.4-D5) : véhicules × taux d'effectif de la station (agents en poste ÷ requis).
## Une station sans personnel n'a aucun véhicule ; avec du personnel, au moins un.
func units_of(b: Dictionary) -> int:
	var lv: int = game._svc_lv(b)
	var base := maxi(1, int(round(UNITS[lv] * minf(float(game._budget_f(int(b.kind))), 1.5))))
	var r: float = game._institutions.rate_of(b) if game._institutions else 1.0
	if r <= 0.0:
		return 0
	return clampi(int(round(base * r)), 1, base)


func busy_of(id: int) -> int:
	return game._fleet.units_out(id) if game._fleet else 0


## Total et véhicules sortis, par type de véhicule (Gestion).
func fleet_state(kind: int) -> Array:
	var tot := 0
	var out := 0
	var bk := _base_kind(kind)
	for id in game._bld.keys():
		var b: Dictionary = game._bld[id]
		if int(b.kind) == bk and float(b.get("build", 0.0)) <= 0.0:
			tot += units_of(b)
			out += busy_of(id)
	return [tot, out]


## Station libre la plus proche par la route, ou -1.
func _station(kind: int, cell: int) -> int:
	var bk := _base_kind(kind)
	var best := -1
	var bd := 1 << 30
	for id in _ids_caserne(bk):
		var b = game._bld.get(id)   # une caserne peut brûler pendant le passage
		if b == null or int(b.kind) != bk or int(b.road) < 0 or float(b.get("build", 0.0)) > 0.0:
			continue
		if busy_of(id) >= units_of(b):
			continue
		var d: int = game._routes.dist_or_estimate(int(b.road), cell)
		if d >= 0 and d < bd:
			bd = d
			best = id
	return best


func _send_pending(inc: Dictionary) -> void:
	var need: Array = inc.need
	if need.is_empty() or bool(inc.get("done", false)):
		return
	var kept := []
	for kind in need:
		var sid := _station(int(kind), int(inc.cell))
		var ok := false
		if sid >= 0 and game._fleet:
			ok = game._fleet.send_unit(int(kind), int(game._bld[sid].road), int(inc.cell), int(inc.id), sid)
		if ok:
			inc.sent[int(kind)] = _now()
		else:
			kept.append(kind)
			if not bool(inc.get("waited", false)) and _has_station(int(kind)):
				inc.waited = true
				_count("waited")
	inc.need = kept


func _has_station(kind: int) -> bool:
	var bk := _base_kind(kind)
	for id in _ids_caserne(bk):
		var b = game._bld.get(id)
		if b != null and int(b.kind) == bk:
			return true
	return false


# --- Arrivée et résultat --------------------------------------------------------------------

## Appelé par fleet.gd quand un véhicule arrive. Renvoie son temps sur place (s).
func on_arrival(id: int, kind: int) -> float:
	var inc := _find(id)
	if inc.is_empty() or bool(inc.get("done", false)):
		return 2.0
	var delay := _now() - float(inc.t0)
	inc.arr[kind] = delay
	var type := int(inc.type)
	if type != T_PATROL and not inc.has("first"):
		inc.first = delay
		today.delay[type] += delay
		today.arrived[type] += 1
		totals.delay[type] += delay
		totals.arrived[type] += 1
	match type:
		T_FIRE:
			_fire_result(inc, delay)
			return 15.0
		T_MED:
			_med_result(inc, delay)
			return 6.0
		T_ACC:
			if kind == K_POLICE:
				inc.clear_at = _now() + ACC_CLEAR
				return ACC_CLEAR
			_med_result(inc, delay)
			return 6.0
		T_THEFT:
			if delay <= THEFT_CATCH:
				_count("theft_caught")
				_relief(int(inc.cell), 0.08)
				game._log_event("Cambriolage (%d, %d) : la police arrive en %d s, les auteurs sont interpellés" % [int(inc.cell) % game.N, int(inc.cell) / game.N, int(delay)], "interpellation")
			else:
				_theft_loss(inc)
			inc.done = true
			return 4.0
		T_PATROL:
			_relief(int(inc.cell), 0.03)
			_count("patrols")
			inc.done = true
			return 3.0
	return 2.0


func _fire_result(inc: Dictionary, delay: float) -> void:
	var id := int(inc.bld)
	inc.done = true
	if not game._bld.has(id):
		return
	var b: Dictionary = game._bld[id]
	if int(b.get("fire", 0)) <= 0:
		return
	b.fire = 0
	if delay <= FIRE_SAVE:
		_count("fire_saved")
		game._log_event("Incendie maîtrisé (%d, %d) : pompiers sur place en %d s" % [b.x, b.z, int(delay)], "incendie")
	else:
		_incident_deaths(true, id, delay)
		# Plus de cran « bad » (I-01-09) : dégât en points d'état, l'équivalent d'un ancien cran
		# dans la migration (`05_03` §L : hp = 100 − 20 × bad). Sous 10 points : condamné.
		game.damage(id, FIRE_LATE_HP, "incendie")
		_count("fire_damaged")
		game._log_event("Incendie maîtrisé (%d, %d) après %d s : le bâtiment est endommagé" % [b.x, b.z, int(delay)], "incendie")
	b.col = b.base if not game.is_abandoned(b) else b.col
	game._mark_dirty_cell(b.x, b.z)


func _med_result(inc: Dictionary, delay: float) -> void:
	if delay <= MED_OK:
		_count("med_ok")
	elif delay <= MED_HOSP:
		_count("med_hosp")
		if inc.has("pid"):
			_hospitalise(inc)
	else:
		_grave(inc, "ambulance en %d s" % int(delay))
		if int(inc.type) == T_MED:
			_incident_deaths(false, int(inc.bld), delay, inc)
	if int(inc.type) == T_MED:
		inc.done = true
	else:
		inc.med_done = true


## I-02-03 (05_01 §C.4 bis, D-16 A) : secours en retard, risque de décès des occupants (incendie,
## délai sans risque FIRE_SAVE, maximal FIRE_LOST) ou de la personne en malaise (MED_HOSP, MED_GIVE).
func _incident_deaths(fire: bool, id: int, delay: float, inc: Dictionary = {}) -> void:
	if game._demography == null or not game._bld.has(id):
		return
	if fire:
		game._demography.fire_victims(id, delay, FIRE_SAVE, FIRE_LOST)
	else:
		# I-05-03 : malaise issu d'une attente : la personne en malaise, et la cause du décès.
		game._demography.malaise_victim(id, delay, MED_HOSP, MED_GIVE, int(inc.get("pid", -1)), int(inc.get("eid", -1)))


func _grave(inc: Dictionary, why: String) -> void:
	_count("med_grave")
	var id := int(inc.bld)
	if game._bld.has(id):
		var b: Dictionary = game._bld[id]
		b.sat = maxf(0.0, float(b.sat) - 0.1)
	game._log_event("%s (%d, %d) : hospitalisé dans un état grave (%s)" % ["Blessé de la route" if int(inc.type) == T_ACC else "Malaise",
		int(inc.cell) % game.N, int(inc.cell) / game.N, why], "malaise_grave")


func _theft_loss(inc: Dictionary) -> void:
	_count("theft_loss")
	var i: int = int(inc.cell)
	var c: float = game._crime[i] if i >= 0 and i < game._crime.size() else 0.4
	var loss := int(80 + 300 * c)
	game._ledger.post("sinistres", -loss)
	var id := int(inc.bld)
	if game._bld.has(id):
		game._bld[id].sat = maxf(0.0, float(game._bld[id].sat) - 0.1)
	game._log_event("Cambriolage (%d, %d), quartier %s : −%d €, les auteurs sont partis" % [i % game.N, i / game.N, game._quarter_name(game._quarter(i)), loss], "cambriolage")


func _relief(cell: int, amount: float) -> void:
	var q: int = game._quarter(cell)
	if q >= 0 and q < game._q_relief.size():
		game._q_relief[q] = minf(0.15, game._q_relief[q] + amount)


func _timeouts(inc: Dictionary, now: float) -> void:
	if bool(inc.get("done", false)):
		return
	var age := now - float(inc.t0)
	match int(inc.type):
		T_FIRE:
			var id := int(inc.bld)
			if not game._bld.has(id) or int(game._bld[id].get("fire", 0)) <= 0:
				inc.done = true
			elif age > FIRE_LOST:
				inc.done = true
				_count("fire_lost")
				_incident_deaths(true, id, FIRE_LOST)
				game._fire_destroy(id)
		T_MED:
			if age > MED_GIVE and not inc.arr.has(K_AMB):
				inc.done = true
				_grave(inc, "aucune ambulance libre" if _has_station(K_AMB) else "pas de clinique")
				_incident_deaths(false, int(inc.bld), MED_GIVE, inc)
		T_ACC:
			if inc.has("clear_at") and now >= float(inc.clear_at) and not bool(inc.get("cleared", false)):
				inc.cleared = true
				_count("acc_cleared")
			elif not inc.has("clear_at") and age > ACC_SELF:
				inc.cleared = true
				_count("acc_cleared")
			if bool(inc.get("injured", false)) and not bool(inc.get("med_done", false)) and age > MED_GIVE and not inc.arr.has(K_AMB):
				inc.med_done = true
				_grave(inc, "aucune ambulance libre" if _has_station(K_AMB) else "pas de clinique")
			var med_ok: bool = not bool(inc.get("injured", false)) or bool(inc.get("med_done", false))
			if bool(inc.get("cleared", false)) and med_ok:
				inc.done = true
				if game._fleet:
					game._fleet.remove_wreck(int(inc.id))
		T_THEFT:
			if age > THEFT_GIVE and not inc.arr.has(K_POLICE):
				inc.done = true
				_theft_loss(inc)
		T_PATROL:
			if age > 120.0:
				inc.done = true


## Patrouilles : un commissariat qui a au moins deux véhicules libres en envoie un vers le
## quartier le plus touché (criminalité au-dessus de 25 %). Sa présence fait reculer la
## criminalité du quartier quelques jours.
func _patrol() -> void:
	var qc: PackedFloat32Array = game._q_crime
	var order := []
	for q in qc.size():
		if qc[q] > 0.25:
			order.append(q)
	if order.is_empty():
		return
	order.sort_custom(func(a, b): return qc[a] > qc[b])
	var n_open := 0
	for inc in incidents:
		n_open += int(int(inc.type) == T_PATROL)
	for id in game._bld.keys():
		var b: Dictionary = game._bld[id]
		if int(b.kind) != game.S_POLICE or int(b.road) < 0 or units_of(b) - busy_of(id) < 2 or n_open >= 6:
			continue
		var q: int = order[_rng.randi() % mini(3, order.size())]
		var cell := _road_in_quarter(q)
		if cell < 0:
			continue
		var inc := _new(T_PATROL, -1, cell, [])
		if game._fleet.send_unit(K_POLICE, int(b.road), cell, int(inc.id), id):
			n_open += 1
		else:
			inc.done = true


func _road_in_quarter(q: int) -> int:
	var N: int = game.N
	var qs: int = game.Q_SIZE
	@warning_ignore("integer_division")
	var qn := N / qs
	var x0 := (q % qn) * qs
	@warning_ignore("integer_division")
	var z0 := (q / qn) * qs
	for _t in 24:
		var idx := (z0 + _rng.randi() % qs) * N + x0 + _rng.randi() % qs
		if game._road[idx] != 0:
			return idx
	return -1


# --- Bilans -------------------------------------------------------------------------------

func on_day() -> void:
	last = today
	today = _zero()
	for q in game._q_relief.size():
		game._q_relief[q] *= 0.85


## Délai moyen d'arrivée (s) d'un type d'incident, la veille ou depuis le début.
func avg_delay(type: int, src: Dictionary) -> float:
	var n := int(src.arrived[type])
	return float(src.delay[type]) / n if n > 0 else -1.0


func open_count(type: int) -> int:
	var n := 0
	for inc in incidents:
		n += int(int(inc.type) == type)
	return n


## Statistiques et incidents en cours. index_of : id du bâtiment → rang dans la sauvegarde
## (format 10) ; vide : le bâtiment est désigné par son identifiant (format 11, I-01-08).
## Les véhicules ne sont pas sauvegardés : au chargement, ceux qui étaient en route
## repartent de leur station.
func save_data(index_of: Dictionary = {}) -> Dictionary:
	var par_id := index_of.is_empty()
	var open := []
	var now := _now()
	for inc in incidents:
		if bool(inc.get("done", false)):
			continue
		var bld := int(inc.bld)
		if bld >= 0 and not (game._bld.has(bld) if par_id else index_of.has(bld)):
			continue
		var need: Array = inc.need.duplicate()
		for kind in inc.sent.keys():
			if not inc.arr.has(kind) and not need.has(int(kind)):
				need.append(int(kind))   # en route au moment de la sauvegarde
		var arr := {}
		for kind in inc.arr.keys():
			arr[str(kind)] = float(inc.arr[kind])
		var e := {"ty": int(inc.type), "b": (bld if par_id else int(index_of[bld])) if bld >= 0 else -1, "c": int(inc.cell),
			"age": snappedf(now - float(inc.t0), 0.01), "need": need, "arr": arr}
		for k in ["injured", "cleared", "med_done", "waited"]:
			if bool(inc.get(k, false)):
				e[k] = true
		if inc.has("clear_at"):
			e.ca = snappedf(float(inc.clear_at) - now, 0.01)
		open.append(e)
	return {"totals": totals, "last": last, "open": open}


func load_data(d: Dictionary, ids: Array = []) -> void:
	reset()
	_load_open(d.get("open", []) if d.get("open") is Array else [], ids)
	for src in [["totals", totals], ["last", last]]:
		if d.has(src[0]) and d[src[0]] is Dictionary:
			var from: Dictionary = d[src[0]]
			var to: Dictionary = src[1]
			for k in to.keys():
				if not from.has(k):
					continue
				if to[k] is Array:
					var arr: Array = to[k]
					for j in mini(arr.size(), (from[k] as Array).size()):
						arr[j] = float(from[k][j]) if arr[j] is float else int(from[k][j])
				else:
					to[k] = int(from[k])


## Incidents en cours d'une sauvegarde : rattachés aux bâtiments chargés (« ids » : rang → id,
## format 10 ; vide : « b » est déjà l'identifiant, format 11), épaves remises en place ; les
## secours qui roulaient seront renvoyés au prochain passage.
func _load_open(arr: Array, ids: Array) -> void:
	var now := _now()
	for e in arr:
		if not e is Dictionary or not (e.get("ty") is float or e.get("ty") is int):
			continue
		var ty := int(e.ty)
		if ty < T_FIRE or ty > T_THEFT:
			continue
		var bi := int(e.get("b", -1))
		var bld := -1
		if bi >= 0:
			if ids.is_empty():
				if not game._bld.has(bi):
					continue
				bld = bi
			else:
				if bi >= ids.size() or not game._bld.has(int(ids[bi])):
					continue
				bld = int(ids[bi])
		var need := []
		for k in (e.get("need", []) if e.get("need") is Array else []):
			need.append(int(k))
		var inc := _new(ty, bld, int(e.get("c", -1)), need)
		today.n[ty] -= 1   # incident déjà compté avant la sauvegarde
		inc.t0 = now - float(e.get("age", 0.0))
		var ar = e.get("arr", {})
		if ar is Dictionary:
			for k in ar.keys():
				inc.arr[int(k)] = float(ar[k])
		for k in ["injured", "cleared", "med_done", "waited"]:
			if bool(e.get(k, false)):
				inc[k] = true
		if e.has("ca"):
			inc.clear_at = now + float(e.ca)
		if ty == T_ACC and not bool(inc.get("cleared", false)) and game._fleet and int(inc.cell) >= 0:
			game._fleet.add_wreck(int(inc.cell), int(inc.id))
