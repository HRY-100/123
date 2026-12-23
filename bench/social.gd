extends RefCounted
## I-07-02 (05_06 §C.1, C.2, C.3, C.6, C.8, C.10 ; P5.6-D1, D3) : vie sociale.
##
## - Préférences légères (6 valeurs dans [0, 1]) par personne, tirées de façon stable depuis la
##   graine et l'identifiant (moyenne de deux tirages ; attachement + 0,1 après 60 ans,
##   sociabilité + 0,1 de 15 à 30 ans ; moins de 18 ans : moyenne des adultes du ménage ± 0,2).
##   L'attachement monte de 0,02 par année passée dans le logement. Effet borné à ± 30 %.
## - Liens des agents simulés (6 au plus hors famille, réciproques, INV-11) : collègue (même
##   employeur, 3 tirages de 0,02 par jour ouvré), voisin (même immeuble, 0,01 × sociabilité),
##   ami (même lieu à la même heure, 0,05 × sociabilité moyenne). Intensité + 0,1 par
##   interaction, − 0,02 par jour sans ; actif ≥ 0,2 ; rompu à 0 ou au départ. Un collègue
##   devient ami au-delà de 0,6 ; un collègue qui n'est plus du même employeur perd 0,1 par jour.
## - Isolement (indicateur) : 0,35 × (1 − liens actifs ÷ 3) + 0,2 × (1 − interactions sur
##   10 jours ÷ 5) + 0,15 × vit seul + 0,15 × 75 ans et plus + 0,15 × accès faible ; risque
##   élevé ≥ 0,6 : santé − 0,01 par jour. Relations d'un immeuble = 1 − isolement moyen
##   − 0,5 × tension du quartier (immeuble sans agent : moyenne du quartier).
## - Plaintes par quartier (bruit, pollution, stationnement, insécurité, campements,
##   services) : 3 jours de condition → plainte ; 5 jours hors condition → résolue ; 30 jours
##   sans résolution → tension (intensité × 2). 3 plaintes au plus par quartier.
## - I-07-03 (C.4, C.5) : bibliothèque et salle des fêtes (lieux d'activité, 150 et 300 places),
##   maison des associations (200 membres) : adhésion annuelle 0,15 × (0,5 + sociabilité) des
##   adultes à portée, une activité par semaine (interaction, amis entre adhérents), 10 % des
##   adhérents bénévoles à la soupe populaire (capacité = bénévoles × 10 repas). Fête de
##   quartier une fois par mois autour d'une salle des fêtes si la cohésion dépasse 0,5.
## - Seul écrivain de l'humeur générale `_mood` (hors chargement) : add_mood, decay_mood.
## Amorçage : pendant BOOT_DAYS jours après une nouvelle partie ou le chargement d'une
## sauvegarde sans section, probabilités × 5 et relations neutres (0,5).

enum { PRIX, TRANSPORT, SOCIAB, LOISIRS, BRUIT, ATTACH }
const PREF_NAMES := ["Prix", "Transport", "Sociabilité", "Loisirs", "Bruit", "Attachement"]
const PREF_MAX := 0.3             # une préférence change un poids de ± 30 % au plus
enum { L_COLL = 1, L_VOIS = 2, L_AMI = 3 }
const LINK_NAMES := {1: "collègue", 2: "voisin", 3: "ami"}
const MAX_LINKS := 6
const CAP := {1: 3, 2: 3, 3: 4}
const P_COLL := 0.02
const COLL_DRAWS := 3
const P_VOIS := 0.01
const P_AMI := 0.05
const NEW_INT := 0.3              # intensité d'un lien créé [PI]
const INC := 0.1
const DECAY := 0.02
const ACTIVE := 0.2
const COLL_TO_AMI := 0.6
const COLL_LOST := 0.1            # par jour, collègue qui n'est plus du même employeur
const GROUP_MAX := 30             # personnes tirées au plus par lieu et par heure
const ROT := 4                    # un quart des personnes par jour (D-198)
const PARTS := 4                  # tranches de la passe, placées par l'horloge (D-198)
const BOOT_DAYS := 3
const BOOT_K := 5.0
const ISO_HIGH := 0.6
const ISO_MID := 0.4
const ISO_HEALTH := 0.01
enum { C_BRUIT, C_POLLUTION, C_PARKING, C_INSECURITE, C_CAMPEMENTS, C_SERVICES }
const CAUSE_NAMES := ["Bruit", "Pollution", "Stationnement", "Insécurité", "Campements", "Services"]
const COMPLAINT_ON := 3
const COMPLAINT_OFF := 5
const COMPLAINT_MAX := 30
const COMPLAINTS_Q := 3
const ASSOC_P := 0.15             # adhésion par an : 0,15 × (0,5 + sociabilité) × accès [PI]
const ASSOC_CAP := 200.0          # membres d'une maison des associations (niveau 1) [PI]
const VOL_SHARE := 0.1            # part des adhérents bénévoles à la soupe populaire [PI]
const VOL_BASE := 3               # bénévoles d'une soupe sans maison des associations (comme avant)
const MEALS_PER_VOL := 10
const FETE_EVERY := 30            # une fête de quartier par mois (jours)
const FETE_DAYS := 3
const FETE_REL := 0.05
const FETE_COH := 0.5
const MOOD_MIN := -0.15
const MOOD_MAX := 0.15

var game
var prefs := {}                   # pid → PackedByteArray (6 octets, 0..255)
var links := {}                   # pid → Array de [pid, type, intensité]
var inter10 := {}                 # pid → interactions lissées sur 10 jours
var iso := {}                     # pid → isolement du dernier jour
var rel_b := {}                   # bâtiment → relations (cible de satisfaction)
var boot_until := -1
var complaints := {}              # quartier → Array de {cause, since, inten, off, tension}
var _cond := {}                   # quartier × 8 + cause → jours de condition vraie
var q_tension := PackedFloat32Array()
var _visits := {}                 # lieu × 24 + heure → Array[pid]
var _met_pairs := {}              # paires liées rencontrées au même lieu, en attente de leur passage
var _met_acc := {}                # pid → rencontres en attente de son passage (isolement)
var _by_home_next := {}           # index des résidents en construction (veille de l'échange)
var _visits_day := {}             # rencontres de la veille en cours de traitement
var _by_home := {}                # immeuble → pid des résidents (refait tous les ROT jours)
var _pmr := {}                    # pid → mobilité réduite (mobility.pmr, mis en cache)
var _iso_b := {}                  # immeuble → isolement moyen de ses résidents simulés
var _res_sl := [PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]   # (bid, quartier) par quart
var _act_sl := PackedInt32Array([0, 0, 0, 0])   # paires actives vues au dernier passage de chaque quart
const PLACE_KINDS := [28, 29, 32]   # bibliothèque, salle des fêtes, maison des associations
var _n_houses := 0
var _res_n := -1                  # −1 : listes à construire (ensuite tenues par on_built / on_removed)
var _qs := PackedFloat32Array()   # Σ isolement des immeubles par quartier
var _qn := PackedInt32Array()     # nombre d'immeubles renseignés par quartier
var _coh_sum := 0.0               # Σ rel_b
var _age_acc := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])   # isolement du jour par tranche d'âge (Σ, n)
var at_place := {}                # lieu → personnes présentes
var created_day := 0
var broken_day := 0
var links_total := 0
var active_total := 0
var iso_high := 0
var iso_by_age := PackedFloat32Array([0, 0, 0, 0, 0, 0])   # moyenne par tranche : <15, 15-29, 30-44, 45-59, 60-74, 75+
var cohesion := 0.0
var members := {}                 # I-07-03 : pid → [maison des associations, jour de fin d'adhésion, logement à l'adhésion]
var _house_m := {}                # maison → [pid des membres]
var _places := {}                 # bibliothèques, salles des fêtes, maisons des associations : bid → type
var fete_q := {}                  # quartier → jour de la dernière fête
var joined_day := 0
var fetes_total := 0
var social_us := 0                # tranche la plus coûteuse du dernier jour (µs)
var us_parts := PackedInt32Array([0, 0, 0, 0, 0])   # rencontres, tirages, paires et relations, isolement, plaintes (µs)
var _rng := RandomNumberGenerator.new()


func setup(g) -> void:
	game = g


func reset(boot := true) -> void:
	prefs.clear()
	links.clear()
	inter10.clear()
	iso.clear()
	rel_b.clear()
	complaints.clear()
	_cond.clear()
	_visits.clear()
	_visits_day.clear()
	_met_pairs.clear()
	_met_acc.clear()
	_by_home.clear()
	_by_home_next.clear()
	_pmr.clear()
	_iso_b.clear()
	members.clear()
	_house_m.clear()
	_places.clear()
	fete_q.clear()
	joined_day = 0
	fetes_total = 0
	_res_n = -1
	_qs = PackedFloat32Array()
	_coh_sum = 0.0
	at_place.clear()
	q_tension = PackedFloat32Array()
	created_day = 0
	broken_day = 0
	links_total = 0
	active_total = 0
	_act_sl.fill(0)
	iso_high = 0
	cohesion = 0.0
	boot_until = -1
	if boot:
		start_boot()


func start_boot() -> void:
	var day: int = game._citizens.today() if game and game._citizens else 0
	boot_until = day + BOOT_DAYS


func booting() -> bool:
	var day: int = game._citizens.today() if game and game._citizens else 0
	return day < boot_until


# --- Humeur générale (seul écrivain, C.10) ---------------------------------------------------

func add_mood(d: float, lo := MOOD_MIN, hi := MOOD_MAX) -> void:
	game._mood = clampf(float(game._mood) + d, lo, hi)


func decay_mood(f: float) -> void:
	game._mood = float(game._mood) * f


# --- Préférences (C.1) ------------------------------------------------------------------------

func _u(pid: int, k: int, n: int) -> float:
	var seed: int = int(game._registry.game_seed) if game and game._registry else 0
	return float(hash([seed, "pref", pid, k, n]) & 0xFFFFFF) / float(0x1000000)


## Préférence k de la personne i (agent ou personne en groupe), dans [0, 1].
func pref(i: int, k: int) -> float:
	var c = game._citizens
	var pid := int(c._pid[i])
	var p = prefs.get(pid)
	if p == null:
		p = _draw(i, pid)
	var v := float(p[k]) / 255.0
	if k == ATTACH:
		var hh = c.hh
		var h := int(c._hh[i])
		var ld := int(hh.lease_day[h]) if h >= 0 and h < hh.n else -1
		if ld >= 0:
			v = minf(1.0, v + 0.02 * float(c.today() - ld) / float(c.DEMO_YEAR_DAYS))
	return v


## Facteur borné d'un poids : 1 ± 30 % selon la préférence (0,5 → 1).
func weight_factor(i: int, k: int) -> float:
	return 1.0 + PREF_MAX * (2.0 * pref(i, k) - 1.0)


func _draw(i: int, pid: int) -> PackedByteArray:
	var c = game._citizens
	var age: int = c.age_years(i, c.today())
	var p := PackedByteArray()
	p.resize(6)
	var parents := []
	if age < 18:
		var hh = c.hh
		var h := int(c._hh[i])
		if h >= 0 and h < hh.n:
			for k in int(hh.size[h]):
				var j: int = hh.member(h, k)
				if j != i and j >= 0 and c.age_years(j, c.today()) >= 18:
					parents.append(int(c._pid[j]))
	for k in 6:
		var v := 0.5 * (_u(pid, k, 0) + _u(pid, k, 1))
		if not parents.is_empty():
			var m := 0.0
			# Base tirée du hash des parents (et non de leur cache) : même valeur quel que soit
			# l'ordre des tirages.
			for q in parents:
				m += 0.5 * (_u(int(q), k, 0) + _u(int(q), k, 1))
			v = m / parents.size() + 0.4 * (_u(pid, k, 2) - 0.5)
		if k == ATTACH and age > 60:
			v += 0.1
		if k == SOCIAB and age >= 15 and age <= 30:
			v += 0.1
		p[k] = int(round(clampf(v, 0.0, 1.0) * 255.0))
	prefs[pid] = p
	return p


# --- Activités (C.3) --------------------------------------------------------------------------

## Facteur de fréquence des sorties : (0,5 + loisirs) × (0,6 + 0,8 × sociabilité) × budget.
func out_factor(i: int) -> float:
	var c = game._citizens
	var hh = c.hh
	var h := int(c._hh[i])
	var budget_ok := 1.0
	if h >= 0 and h < hh.n and float(hh.rest_m[h]) < 0.0:
		budget_ok = 0.4
	return (0.5 + pref(i, LOISIRS)) * (0.6 + 0.8 * pref(i, SOCIAB)) * budget_ok


## Capacité d'accueil d'un lieu (C.3) : parc 60, place 80, grand parc 200, horloge 100,
## stade 2 000 ; commerce : 2 personnes par case de surface et par étage [PI].
func capacity(b: Dictionary) -> float:
	match int(b.kind):
		16: return 60.0
		17: return 80.0
		18: return 200.0
		19: return 100.0
		20: return 2000.0
		28: return 150.0 * float(game.SVC_LV_CAP[game._svc_lv(b)])
		29: return 300.0 * float(game.SVC_LV_CAP[game._svc_lv(b)])
	return maxf(10.0, 2.0 * float(b.w) * float(b.d) * float(b.get("floors", 1)))


## Surcharge d'un lieu : présents ÷ capacité − 1 (≥ 0).
func overload(id: int) -> float:
	var b = game._bld.get(id)
	if b == null:
		return 0.0
	return maxf(0.0, float(at_place.get(id, 0)) / capacity(b) - 1.0)


## Amis de la personne i présents au lieu.
func friends_at(i: int, id: int) -> int:
	var c = game._citizens
	var n := 0
	for l in links.get(int(c._pid[i]), []):
		var j := int(c._pid_idx.get(int(l[0]), -1))
		if j >= 0 and j < c.count and int(c._state[j]) == c.FUN and int(c._dest[j]) == id:
			n += 1
	return n


## Score d'un lieu (C.3) : attrait − minutes ÷ 10 − 0,5 × surcharge + 0,3 × amis présents.
func place_score(i: int, id: int, minutes: float, leisure: bool) -> float:
	var attrait := (0.5 + pref(i, LOISIRS)) if leisure else 0.8
	return attrait - minutes / 10.0 - 0.5 * overload(id) + 0.3 * friends_at(i, id)


## Logit sur des scores (θ = 1) avec u dans [0, 1).
static func pick_logit(scores: Array, u: float) -> int:
	if scores.is_empty():
		return -1
	var best := -INF
	for s in scores:
		best = maxf(best, float(s))
	var tot := 0.0
	var w := []
	for s in scores:
		var x := exp(float(s) - best)
		w.append(x)
		tot += x
	var r := u * tot
	for k in w.size():
		r -= float(w[k])
		if r < 0.0:
			return k
	return w.size() - 1


## Arrivée de la personne i au lieu (FUN) à l'heure donnée.
func visit(i: int, id: int, hour: float) -> void:
	if id < 0:
		return
	var c = game._citizens
	var key := id * 24 + clampi(int(hour), 0, 23)
	var a: Array = _visits.get(key, [])
	if a.size() < GROUP_MAX * 4:
		a.append(int(c._pid[i]))
	_visits[key] = a
	at_place[id] = int(at_place.get(id, 0)) + 1


func leave(id: int) -> void:
	if id < 0 or not at_place.has(id):
		return
	var n := int(at_place[id]) - 1
	if n <= 0:
		at_place.erase(id)
	else:
		at_place[id] = n


# --- Liens (C.2) ------------------------------------------------------------------------------

func _find(pid: int, other: int) -> int:
	var a: Array = links.get(pid, [])
	for k in a.size():
		if int(a[k][0]) == other:
			return k
	return -1


func _count_type(pid: int, t: int) -> int:
	var n := 0
	for l in links.get(pid, []):
		n += int(int(l[1]) == t)
	return n


## Place pour un lien de type t chez pid : vrai si libre ; sinon remplace le plus faible s'il
## est sous NEW_INT (il est retiré des deux côtés).
func _room(pid: int, t: int) -> bool:
	var a: Array = links.get(pid, [])
	if _count_type(pid, t) >= int(CAP[t]):
		return false
	if a.size() < MAX_LINKS:
		return true
	var weakest := -1
	for k in a.size():
		if weakest < 0 or float(a[k][2]) < float(a[weakest][2]):
			weakest = k
	if weakest >= 0 and float(a[weakest][2]) < NEW_INT:
		_unlink(pid, int(a[weakest][0]))
		return true
	return false


func link(a: int, b: int, t: int) -> bool:
	if a == b or _find(a, b) >= 0:
		return false
	if not _room(a, t) or not _room(b, t):
		return false
	var la: Array = links.get(a, [])
	la.append([b, t, NEW_INT])
	links[a] = la
	var lb: Array = links.get(b, [])
	lb.append([a, t, NEW_INT])
	links[b] = lb
	created_day += 1
	links_total += 1
	return true


func _unlink(a: int, b: int) -> void:
	for pair in [[a, b], [b, a]]:
		var arr: Array = links.get(pair[0], [])
		var k := _find(pair[0], pair[1])
		if k >= 0:
			arr.remove_at(k)
			if pair[0] == a:
				links_total -= 1
		if arr.is_empty():
			links.erase(pair[0])
	broken_day += 1


func _touch(a: int, b: int, met: Dictionary) -> bool:
	var k := _find(a, b)
	if k < 0:
		return false
	var key := mini(a, b) * 4294967 + maxi(a, b)
	if met.has(key):
		return true
	met[key] = true
	var v := minf(1.0, float(links[a][k][2]) + INC)
	var to_ami: bool = int(links[a][k][1]) == L_COLL and v > COLL_TO_AMI \
		and _count_type(a, L_AMI) < int(CAP[L_AMI]) and _count_type(b, L_AMI) < int(CAP[L_AMI])
	for pair in [[a, b], [b, a]]:
		var arr: Array = links[pair[0]]
		var kk := _find(pair[0], pair[1])
		arr[kk][2] = v
		if to_ami:
			arr[kk][1] = L_AMI
	return true


## Étape quotidienne « vie sociale » (après les ménages), en PARTS tranches que l'horloge peut
## placer sur des images différentes (comme la démographie, D-40). Chaque jour, un quart des
## personnes (pid % ROT == jour % ROT) est traité : tirages de nouveaux liens (probabilités
## × ROT), paires dont la plus petite personne est du quart (usure et interactions de ROT
## jours), isolement ; relations des immeubles du quart en tranche 2. Les rencontres au même
## lieu sont comptées chaque jour (première tranche). D-198.
func on_day() -> void:
	for k in PARTS:
		on_part(k)


func on_part(k: int) -> void:
	var t0 := Time.get_ticks_usec()
	var c = game._citizens
	if c == null:
		return
	var day: int = c.today()
	if _res_n < 0:
		var Q: int = int(game.Q_SIZE)
		var qside: int = int(int(game.N) / Q)
		_res_rebuild(Q, qside, qside * qside)
	if k == 0:
		us_parts.fill(0)
		social_us = 0
		_age_acc.fill(0.0)
		_act_sl[day % ROT] = 0
		joined_day = 0
		_part_start(day)
		_fetes(day)
	var sl := day % ROT
	var k_boot := BOOT_K if day < boot_until else 1.0
	var lo: int = k * int(c.count) / PARTS
	var hi: int = (k + 1) * int(c.count) / PARTS
	var t1 := Time.get_ticks_usec()
	_meet(k, k_boot)
	if sl == ROT - 1:
		_home_part(_by_home_next, lo, hi)
	_draws(day, sl, k_boot, lo, hi)
	_pairs(day, sl, lo, hi)
	var t2 := Time.get_ticks_usec()
	_isolation(day, sl, lo, hi)
	var t3 := Time.get_ticks_usec()
	us_parts[1] += t2 - t1
	us_parts[3] += t3 - t2
	# Travaux du jour répartis sur les tranches pour qu'aucune ne dépasse le budget (T-SOC-12) :
	# paires (usure, interactions) par tranche d'agents ; relations : isolement des immeubles en
	# tranche 1, valeurs en tranche 2 ; purges, totaux et bilan par âge en dernière.
	if k == 1:
		if rel_b.is_empty():
			_relations(day, -1)
		else:
			_relations(day, sl, 0)
	elif k == 2:
		_relations(day, sl, 1)
	elif k == PARTS - 1:
		_purge_iso(day)
		_purge_departed()
		_visits_day = {}
		if _met_pairs.size() > 50000:
			_met_pairs.clear()
		active_total = _act_sl[0] + _act_sl[1] + _act_sl[2] + _act_sl[3]
		for kk in 6:
			if _age_acc[6 + kk] > 0.0:
				iso_by_age[kk] = _age_acc[kk] / _age_acc[6 + kk]
	us_parts[2] += Time.get_ticks_usec() - t3
	social_us = maxi(social_us, Time.get_ticks_usec() - t0)


func _part_start(day: int) -> void:
	var t0 := Time.get_ticks_usec()
	var c = game._citizens
	_rng.seed = hash([int(game._registry.game_seed) if game._registry else 0, "social", day])
	created_day = 0
	broken_day = 0
	# Rencontres de la veille : traitées par groupes répartis sur les tranches (_meet).
	_visits_day = _visits
	_visits = {}
	# Résidents par immeuble : index refait tous les ROT jours (les ménages bougent peu), construit
	# par tranches la veille (_home_part) puis échangé ; d'un coup s'il est vide.
	if day % ROT == 0 and not _by_home_next.is_empty():
		_by_home = _by_home_next
		_by_home_next = {}
	if _by_home.is_empty():
		_home_part(_by_home, 0, c.count)
	if day % ROT == ROT - 1:
		_by_home_next = {}
	us_parts[0] = Time.get_ticks_usec() - t0


## Ajoute à l'index des résidents les agents lo..hi − 1.
func _home_part(idx: Dictionary, lo: int, hi: int) -> void:
	var c = game._citizens
	var pids: PackedInt32Array = c._pid
	var homes: PackedInt32Array = c._home
	for i in range(lo, mini(hi, pids.size())):
		var hm := homes[i]
		if idx.has(hm):
			idx[hm].append(pids[i])
		else:
			idx[hm] = [pids[i]]


## Même lieu, même heure : rencontres (gardées jusqu'au passage de la paire), nouveaux amis ;
## la tranche k traite un groupe sur PARTS.
func _meet(k: int, k_boot: float) -> void:
	var c = game._citizens
	var n := 0
	for key in _visits_day:
		n += 1
		if n % PARTS != k:
			continue
		var grp: Array = _visits_day[key]
		if grp.size() > GROUP_MAX:
			grp = grp.slice(0, GROUP_MAX)
		for x in grp.size():
			for y in range(x + 1, grp.size()):
				var a := int(grp[x])
				var b := int(grp[y])
				if a == b:
					continue
				if _find(a, b) >= 0:
					_met_pairs[mini(a, b) * 4294967 + maxi(a, b)] = true
					continue
				var ia := int(c._pid_idx.get(a, -1))
				var ib := int(c._pid_idx.get(b, -1))
				if ia < 0 or ib < 0:
					continue
				var r := _rng.randf()
				if r < P_AMI * k_boot and r < P_AMI * k_boot * 0.5 * (pref(ia, SOCIAB) + pref(ib, SOCIAB)):
					link(a, b, L_AMI)


## Isolement des personnes parties : purgé une fois par rotation.
func _purge_iso(day: int) -> void:
	if day % ROT != ROT - 1:
		return
	var c = game._citizens
	for pid in iso.keys():
		if not c._pid_idx.has(pid):
			iso_high -= int(float(iso[pid]) >= ISO_HIGH)
			iso.erase(pid)
			inter10.erase(pid)
			_pmr.erase(pid)
	for pid in members.keys():
		if not c._pid_idx.has(pid):
			_leave_assoc(int(pid))


## Liens dont l'autre personne est partie.
func _purge_departed() -> void:
	var c = game._citizens
	for pid in links.keys():
		if links.has(pid) and not c._pid_idx.has(pid):
			for l in (links[pid] as Array).duplicate():
				_unlink(int(pid), int(l[0]))


## Nouveaux liens des personnes du quart parmi les agents lo..hi − 1 : collègues (jour ouvré,
## salariés de l'entreprise), voisins (résidents de l'immeuble).
func _draws(day: int, sl: int, k_boot: float, lo: int, hi: int) -> void:
	var c = game._citizens
	var eco = game._economy
	var workday := (day - 1) % 7 < 5
	var p_coll := minf(1.0, P_COLL * k_boot * ROT)
	var p_vois := P_VOIS * k_boot * ROT
	var yd: int = c.DEMO_YEAR_DAYS
	var pids: PackedInt32Array = c._pid
	var firms: PackedInt32Array = c._firm
	for i in range(lo, hi):
		var pid := pids[i]
		if pid % ROT != sl:
			continue
		var f := firms[i]
		if workday and f >= 0 and eco:
			for _d in COLL_DRAWS:
				if _rng.randf() < p_coll:
					var fd = eco.firms.get(f)
					var staff: Array = fd.staff if fd != null else []
					if staff.size() >= 2:
						var q := int(staff[_rng.randi() % staff.size()])
						var j := int(c._pid_idx.get(q, -1))
						if q != pid and j >= 0 and j < c.count:
							link(pid, q, L_COLL)
		var r := _rng.randf()
		if r < p_vois and r < p_vois * pref(i, SOCIAB):
			var res: Array = _by_home.get(int(c._home[i]), [])
			if res.size() >= 2:
				var q := int(res[_rng.randi() % res.size()])
				var j := int(c._pid_idx.get(q, -1))
				if q != pid and j >= 0 and j < c.count and int(c._hh[j]) != int(c._hh[i]) \
						and (day - int(c._birth[i])) / yd >= 11 and (day - int(c._birth[j])) / yd >= 11:
					link(pid, q, L_VOIS)
		if _n_houses > 0 and (day - int(c._birth[i])) / yd >= 18:
			_assoc_day(i, pid, day, k_boot, yd)


## Paires dont la plus petite personne est du quart, agents lo..hi − 1 (ROT jours d'un coup) : collègues du même employeur et amis rencontrés
## → + 0,1 ; voisins : rencontre avec la probabilité 1 − 0,7^ROT ; sinon − 0,02 × ROT ;
## collègue d'un autre employeur − 0,1 × ROT.
func _pairs(day: int, sl: int, lo: int, hi: int) -> void:
	var c = game._citizens
	var p_vmeet := 1.0 - pow(0.7, ROT)
	var pids: PackedInt32Array = c._pid
	for i in range(lo, hi):
		var pid := pids[i]
		if pid % ROT != sl or not links.has(pid):
			continue
		var ia := i
		for l in (links[pid] as Array).duplicate():
			var other := int(l[0])
			if other < int(pid):
				continue   # chaque paire une fois par rotation, le jour de sa plus petite personne
			var ib := int(c._pid_idx.get(other, -1))
			if ia < 0 or ib < 0:
				continue
			var t := int(l[1])
			var key := mini(int(pid), other) * 4294967 + maxi(int(pid), other)
			var same_firm: bool = int(c._firm[ia]) >= 0 and int(c._firm[ia]) == int(c._firm[ib])
			var met: bool = _met_pairs.has(key) or (t == L_COLL and same_firm) or (t == L_VOIS and _rng.randf() < p_vmeet)
			_met_pairs.erase(key)
			if met:
				_touch(int(pid), other, {})
				_met_acc[int(pid)] = int(_met_acc.get(int(pid), 0)) + 1
				_met_acc[other] = int(_met_acc.get(other, 0)) + 1
				_act_sl[sl] += int(float(links[int(pid)][_find(int(pid), other)][2]) >= ACTIVE)
				continue
			var d := DECAY * ROT
			if t == L_COLL and not same_firm:
				d += COLL_LOST * ROT
			var v := float(l[2]) - d
			if v <= 0.0:
				_unlink(int(pid), other)
				continue
			links[int(pid)][_find(int(pid), other)][2] = v
			links[other][_find(other, int(pid))][2] = v
			_act_sl[sl] += int(v >= ACTIVE)


## Étape quotidienne « plaintes » (séparée de la passe sociale, D-198).
func on_day_complaints() -> void:
	var t0 := Time.get_ticks_usec()
	var day: int = game._citizens.today() if game._citizens else 0
	_complaints(day)
	us_parts[4] = Time.get_ticks_usec() - t0


func active_links(pid: int) -> int:
	var n := 0
	for l in links.get(pid, []):
		n += int(float(l[2]) >= ACTIVE)
	return n


## Isolement d'une personne (C.6).
static func isolation(active: int, inter: float, alone: bool, old75: bool, low_access: bool) -> float:
	return clampf(0.35 * (1.0 - minf(1.0, active / 3.0)) + 0.2 * (1.0 - minf(1.0, inter / 5.0))
		+ 0.15 * float(alone) + 0.15 * float(old75) + 0.15 * float(low_access), 0.0, 1.0)


func _isolation(day: int, sl: int, lo: int, hi: int) -> void:
	var c = game._citizens
	var hh = c.hh
	var mob = game._mobility
	var boot := day < boot_until
	var decay10 := pow(0.9, ROT)
	var yd: int = c.DEMO_YEAR_DAYS
	var lowq := _low_quarters()
	var N: int = game.N
	# Tableaux lus en variables locales typées (accès bien moins coûteux, T-SOC-12).
	var pids: PackedInt32Array = c._pid
	var births: PackedInt32Array = c._birth
	var hhs: PackedInt32Array = c._hh
	var homes: PackedInt32Array = c._home
	var hsize: PackedByteArray = hh.size
	var hhid: PackedInt32Array = hh.hid
	var hn: int = hh.n
	var cars: Dictionary = mob.cars if mob else {}
	var qs: int = int(mob.QS) if mob else 1
	var qside: int = N / qs
	var bld: Dictionary = game._bld
	for i in range(lo, hi):
		var pid := pids[i]
		if pid % ROT != sl:
			continue
		var x := float(inter10.get(pid, 0.0)) * decay10 + float(_met_acc.get(pid, 0))
		_met_acc.erase(pid)
		inter10[pid] = x
		var age: int = (day - births[i]) / yd
		var h := hhs[i]
		var alone := false
		var hid := -1
		if h >= 0 and h < hn:
			alone = hsize[h] == 1
			hid = hhid[h]
		var low := false
		if mob:
			var reduit = _pmr.get(pid)
			if reduit == null or (age == 65 and not bool(reduit)):
				reduit = mob.pmr(pid, age)
				_pmr[pid] = reduit
			low = bool(reduit)
			if not low and not lowq.is_empty() and int(cars.get(hid, 0)) == 0:
				var b = bld.get(homes[i])
				if b != null:
					low = lowq.has((int(b.z) / qs) * qside + int(b.x) / qs)
		var na := 0
		for l in links.get(pid, []):
			na += int(float(l[2]) >= ACTIVE)
		var v := isolation(na, x, alone, age >= 75, low)
		iso_high += int(v >= ISO_HIGH) - int(float(iso.get(pid, 0.0)) >= ISO_HIGH)
		iso[pid] = v
		var band := mini(5, 0 if age < 15 else (age - 15) / 15 + 1)
		_age_acc[band] += v
		_age_acc[6 + band] += 1.0
		if v >= ISO_HIGH and not boot:
			c.sante_add(i, -ISO_HEALTH * ROT)


## Quartiers où l'accès sans voiture est sous la moitié de l'accès en voiture (C.6, accès faible).
func _low_quarters() -> Dictionary:
	var out := {}
	var mob = game._mobility
	if mob == null:
		return out
	for q in mob.acc_car.size():
		if mob.acc_car[q] > 0.0 and mob.acc_nocar[q] < 0.5 * mob.acc_car[q]:
			out[q] = true
	return out


## Relations par immeuble (1 − isolement moyen − 0,5 × tension du quartier), cohésion : les
## immeubles du quart (bid % ROT == jour % ROT) chaque jour, tous si sl < 0.
func _relations(day: int, sl := -1, phase := -1) -> void:
	var Q: int = int(game.Q_SIZE)
	var qside: int = int(int(game.N) / Q)
	var nq := qside * qside
	var boot := day < boot_until
	if q_tension.size() != nq:
		q_tension.resize(nq)
		q_tension.fill(0.0)
	# Listes d'immeubles résidentiels par quart : construites une fois (ou sl < 0), puis tenues
	# par on_built / on_removed.
	if sl < 0 or _res_n < 0 or _qs.size() != nq:
		_res_rebuild(Q, qside, nq)
	var slices: Array = [sl] if sl >= 0 else range(ROT)
	for s_ in slices:
		var lst: PackedInt32Array = _res_sl[int(s_)]
		if phase == 1:
			lst = PackedInt32Array()
		# Isolement moyen des résidents simulés (sommes du quartier tenues par écart).
		for x in range(0, lst.size(), 2):
			var bid := lst[x]
			var q := lst[x + 1]
			var old := float(_iso_b.get(bid, -1.0))
			var sv := 0.0
			var sn := 0
			for pid in _by_home.get(bid, []):
				if iso.has(pid):
					sv += float(iso[pid])
					sn += 1
			if old >= 0.0:
				_qs[q] -= old
				_qn[q] -= 1
			if sn > 0:
				var m := sv / sn
				_iso_b[bid] = m
				_qs[q] += m
				_qn[q] += 1
			else:
				_iso_b.erase(bid)
		if phase == 0:
			continue
		lst = _res_sl[int(s_)]
		for x in range(0, lst.size(), 2):
			var bid := lst[x]
			var q := lst[x + 1]
			var m: float = float(_iso_b[bid]) if _iso_b.has(bid) else (_qs[q] / _qn[q] if _qn[q] > 0 else 0.5)
			var fete: float = FETE_REL if day - int(fete_q.get(q, -999)) < FETE_DAYS else 0.0
			var v: float = 0.5 if boot else clampf(1.0 - m - 0.5 * q_tension[q] + fete, 0.0, 1.0)
			_coh_sum += v - float(rel_b.get(bid, 0.0))
			rel_b[bid] = v
	cohesion = _coh_sum / rel_b.size() if rel_b.size() > 0 else 0.0


## Immeubles résidentiels répartis par quart (bid % ROT), avec leur quartier ; purge des
## immeubles disparus et sommes recalculées.
func _res_rebuild(Q: int, qside: int, nq: int) -> void:
	_res_n = game._bld.size()
	_places.clear()
	var l0 := PackedInt32Array()
	var l1 := PackedInt32Array()
	var l2 := PackedInt32Array()
	var l3 := PackedInt32Array()
	var keep := {}
	for bid in game._bld:
		var b = game._bld[bid]
		if int(b.kind) in PLACE_KINDS:
			_places[int(bid)] = int(b.kind)
			continue
		if int(b.kind) != game.Z_RES:
			continue
		var q: int = (int(b.z) / Q) * qside + int(b.x) / Q
		# Les tableaux compactés sont des valeurs : on remplit des variables locales.
		match int(bid) % ROT:
			0: l0.append_array([int(bid), q])
			1: l1.append_array([int(bid), q])
			2: l2.append_array([int(bid), q])
			_: l3.append_array([int(bid), q])
		keep[int(bid)] = q
	_res_sl = [l0, l1, l2, l3]
	_qs = PackedFloat32Array()
	_qs.resize(nq)
	_qn = PackedInt32Array()
	_qn.resize(nq)
	_coh_sum = 0.0
	for bid in _iso_b.keys():
		if not keep.has(int(bid)):
			_iso_b.erase(bid)
		else:
			_qs[int(keep[int(bid)])] += float(_iso_b[bid])
			_qn[int(keep[int(bid)])] += 1
	for bid in rel_b.keys():
		if not keep.has(int(bid)):
			rel_b.erase(bid)
		else:
			_coh_sum += float(rel_b[bid])
	_count_houses()
	for pid in members.keys():
		if _places.get(int(members[pid][0]), -1) != game.S_ASSOC:
			_leave_assoc(int(pid))


## Nouveau bâtiment (city_build) : immeuble résidentiel ajouté à la liste de son quart ;
## équipement culturel ou associatif ajouté aux lieux.
func on_built(bid: int) -> void:
	if _res_n < 0:
		return
	var b = game._bld.get(bid)
	if b == null:
		return
	if int(b.kind) in PLACE_KINDS:
		_places[bid] = int(b.kind)
		_count_houses()
		return
	if int(b.kind) != game.Z_RES:
		return
	var Q: int = int(game.Q_SIZE)
	var q: int = (int(b.z) / Q) * (int(game.N) / Q) + int(b.x) / Q
	var lst: PackedInt32Array = _res_sl[bid % ROT]
	lst.append_array([bid, q])
	_res_sl[bid % ROT] = lst


## Bâtiment démoli : immeuble retiré de sa liste, des sommes et des relations ; maison des
## associations : ses adhésions prennent fin.
func on_removed(bid: int, kind: int = 1) -> void:
	if _res_n < 0:
		return
	if kind in PLACE_KINDS:
		_places.erase(bid)
		for pid in (_house_m.get(bid, []) as Array).duplicate():
			_leave_assoc(int(pid))
		_house_m.erase(bid)
		_count_houses()
		return
	if kind != game.Z_RES:
		return
	var lst: PackedInt32Array = _res_sl[bid % ROT]
	var out := PackedInt32Array()
	for x in range(0, lst.size(), 2):
		if lst[x] == bid:
			var q := lst[x + 1]
			if _iso_b.has(bid) and q < _qs.size():
				_qs[q] -= float(_iso_b[bid])
				_qn[q] -= 1
		else:
			out.append_array([lst[x], lst[x + 1]])
	_res_sl[bid % ROT] = out
	_iso_b.erase(bid)
	if rel_b.has(bid):
		_coh_sum -= float(rel_b[bid])
		rel_b.erase(bid)
	_by_home.erase(bid)


# --- Équipements culturels et associatifs (I-07-03, C.4, C.5) --------------------------------

func _count_houses() -> void:
	_n_houses = 0
	for bid in _places:
		_n_houses += int(int(_places[bid]) == game.S_ASSOC)


## Portée d'un équipement (cases) : rayon du catalogue × rayon du niveau.
func _reach(b: Dictionary) -> float:
	return float(game.SVC[int(b.kind)].radius) * float(game.SVC_LV_RADIUS[game._svc_lv(b)])


## Places d'une maison des associations : 200 × capacité du niveau.
func house_cap(b: Dictionary) -> int:
	return int(ASSOC_CAP * float(game.SVC_LV_CAP[game._svc_lv(b)]))


## Maison des associations à portée du logement hb avec de la place (la plus proche), −1 sinon.
func house_for(hb: Dictionary) -> int:
	var best := -1
	var best_d := INF
	for bid in _places:
		if int(_places[bid]) != game.S_ASSOC:
			continue
		var b = game._bld.get(bid)
		if b == null or game.is_abandoned(b) or float(b.get("build", 0.0)) > 0.0:
			continue
		var d := Vector2(int(b.x) - int(hb.x), int(b.z) - int(hb.z)).length()
		if d <= _reach(b) and d < best_d and (_house_m.get(bid, []) as Array).size() < house_cap(b):
			best = int(bid)
			best_d = d
	return best


func _in_reach(house: int, home: int) -> bool:
	var b = game._bld.get(house)
	var hb = game._bld.get(home)
	return b != null and hb != null and Vector2(int(b.x) - int(hb.x), int(b.z) - int(hb.z)).length() <= _reach(b)


## Bibliothèque à portée du bâtiment hb (qualification à la majorité, citizens).
func library_near(hb: Dictionary) -> bool:
	for bid in _places:
		if int(_places[bid]) != game.S_LIBRARY:
			continue
		var b = game._bld.get(bid)
		if b != null and not game.is_abandoned(b) and float(b.get("build", 0.0)) <= 0.0 \
				and Vector2(int(b.x) - int(hb.x), int(b.z) - int(hb.z)).length() <= _reach(b):
			return true
	return false


## Adulte du quart, jour de son passage : adhésion (tirage annuel ramené au passage), ou
## activité de la semaine (interaction ; ami possible parmi les membres de la maison).
func _assoc_day(i: int, pid: int, day: int, k_boot: float, yd: int) -> void:
	var c = game._citizens
	var m = members.get(pid)
	if m != null and (day >= int(m[1]) or (m.size() > 2 and int(m[2]) != int(c._home[i]) and not _in_reach(int(m[0]), int(c._home[i])))):
		_leave_assoc(pid)   # fin de l'année d'adhésion, ou déménagement hors de portée
		m = null
	if m != null:
		if _rng.randf() < float(ROT) / 7.0:
			_met_acc[pid] = int(_met_acc.get(pid, 0)) + 1
			var mates: Array = _house_m.get(int(m[0]), [])
			if mates.size() >= 2:
				var o := int(mates[_rng.randi() % mates.size()])
				if o != pid and c._pid_idx.has(o):
					_met_pairs[mini(pid, o) * 4294967 + maxi(pid, o)] = true
					if _find(pid, o) < 0 and _rng.randf() < P_AMI * k_boot * pref(i, SOCIAB):
						link(pid, o, L_AMI)
		return
	var hb = game._bld.get(int(c._home[i]))
	if hb == null:
		return
	var p_year := ASSOC_P * (0.5 + pref(i, SOCIAB))
	if _rng.randf() >= p_year * float(ROT) / float(yd):
		return
	var h := house_for(hb)
	if h < 0:
		return
	members[pid] = [h, day + yd, int(c._home[i])]
	var lst: Array = _house_m.get(h, [])
	lst.append(pid)
	_house_m[h] = lst
	joined_day += 1


func _leave_assoc(pid: int) -> void:
	var m = members.get(pid)
	if m == null:
		return
	members.erase(pid)
	var lst: Array = _house_m.get(int(m[0]), [])
	lst.erase(pid)
	if lst.is_empty():
		_house_m.erase(int(m[0]))


## Bénévoles de la ville (10 % des adhérents, arrondi au-dessus).
func volunteers() -> int:
	return int(ceil(VOL_SHARE * members.size()))


## Repas par jour d'une soupe populaire parmi n : (3 + bénévoles ÷ n) × 10.
func soup_capacity(n_soups: int) -> float:
	return float(VOL_BASE + float(volunteers()) / maxf(1.0, float(n_soups))) * MEALS_PER_VOL


## Fête de quartier (C.9) : tous les 30 jours, autour de chaque salle des fêtes, si la cohésion
## dépasse 0,5 : relations + 0,05 dans le quartier pendant 3 jours.
## I-08-02 : fête de quartier lancée par une politique (même effet qu'une fête de salle des fêtes).
func force_fete(q: int, day: int) -> void:
	if q < 0:
		return
	fete_q[q] = day
	fetes_total += 1
	if game._ev:
		game._ev.emit_record({"kind": "fete", "src": "social", "ids": {"q": q, "bid": -1}, "vals": {"n": 1}})


func _fetes(day: int) -> void:
	if day % FETE_EVERY != FETE_EVERY / 2 or cohesion <= FETE_COH or day < boot_until:
		return
	var Q: int = int(game.Q_SIZE)
	var qside: int = int(int(game.N) / Q)
	for bid in _places:
		if int(_places[bid]) != game.S_HALL:
			continue
		var b = game._bld.get(bid)
		if b == null or game.is_abandoned(b) or float(b.get("build", 0.0)) > 0.0:
			continue
		var q: int = (int(b.z) / Q) * qside + int(b.x) / Q
		if int(fete_q.get(q, -999)) == day:
			continue
		fete_q[q] = day
		fetes_total += 1
		if game._ev:
			game._ev.emit_record({"kind": "fete", "src": "social", "ids": {"q": q, "bid": int(bid)}, "vals": {"n": 1}})


## Participation par quartier : adhérents ÷ adultes simulés (indicateur, Gestion).
func participation() -> Dictionary:
	var c = game._citizens
	var Q: int = int(game.Q_SIZE)
	var qside: int = int(int(game.N) / Q)
	var day: int = c.today()
	var yd: int = c.DEMO_YEAR_DAYS
	var acc := {}
	for i in c.count:
		if (day - int(c._birth[i])) / yd < 18:
			continue
		var b = game._bld.get(int(c._home[i]))
		if b == null:
			continue
		var q: int = (int(b.z) / Q) * qside + int(b.x) / Q
		var a: Array = acc.get(q, [0, 0])
		a[0] += 1
		a[1] += int(members.has(int(c._pid[i])))
		acc[q] = a
	var out := {}
	for q in acc:
		out[q] = float(acc[q][1]) / maxf(1.0, float(acc[q][0]))
	return out


## Relations d'un immeuble (satisfaction), 0,5 sans donnée.
func rel_of(bid: int) -> float:
	return float(rel_b.get(bid, 0.5))


# --- Plaintes et tensions (C.8) ---------------------------------------------------------------

## Conditions du jour par quartier : [cause → [vraie, résolue, intensité]].
func _conditions() -> Dictionary:
	var N: int = game.N
	var Q: int = int(game.Q_SIZE)
	var qside: int = int(N / Q)
	var nq := qside * qside
	var acc := {}   # q → [n, bruit, pollution, crime, env, n_env, pf, n_pf, logements bruités, logements pollués, logements insécurisés]
	for bid in game._bld:
		var b = game._bld[bid]
		var k := int(b.kind)
		var q: int = (int(b.z) / Q) * qside + int(b.x) / Q
		var a: Array = acc.get(q, [0, 0.0, 0.0, 0.0, 0.0, 0, 0.0, 0, 0, 0, 0])
		var i: int = int(b.z) * N + int(b.x)
		if k == game.Z_RES:
			var noi := minf(float(game._noise[i]), 1.0)
			var pol := minf(float(game._pollution[i]), 1.0)
			var cr := float(game._crime[i])
			a[0] += 1
			a[1] += noi
			a[2] += pol
			a[3] += cr
			var d = b.get("dims")
			if d is PackedFloat32Array and (d as PackedFloat32Array).size() == 7:
				a[4] += float(d[3])
				a[5] += 1
			a[8] += int(noi > 0.5)
			a[9] += int(pol > 0.5)
			a[10] += int(cr > 0.4)
		elif k >= game.Z_COM and k <= game.Z_AGRI:
			a[6] += float(b.get("pfail", 0.0))
			a[7] += 1
		acc[q] = a
	# Campements : personnes à la rue réparties entre les campements.
	var camps := {}
	var street := float(game._street) if "_street" in game else 0.0
	var nc: int = game._camps.size()
	for v in game._camps:
		var cx := clampi(int(floor(v.x / float(game.CELL) + N / 2.0)), 0, N - 1)
		var cz := clampi(int(floor(v.z / float(game.CELL) + N / 2.0)), 0, N - 1)
		var q: int = (cz / Q) * qside + cx / Q
		camps[q] = float(camps.get(q, 0.0)) + street / maxf(1.0, float(nc))
	# Services : attente à la clinique, liste d'attente scolaire.
	var svc := {}
	var inst = game._institutions
	if inst and game._economy:
		for f in game._economy.firms.values():
			if not bool(f.get("pub", false)):
				continue
			var b = game._bld.get(int(f.bld))
			if b == null:
				continue
			var q: int = (int(b.z) / Q) * qside + int(b.x) / Q
			if int(f.kind) == game.S_HEALTH and float(f.get("wait", 0.0)) > 5.0:
				svc[q] = true
			elif int(f.kind) == game.S_SCHOOL:
				var cap := float(game.SVC_CAPACITY[game.S_SCHOOL])
				if cap > 0.0 and float(inst.queue_len(int(f.bld))) > 0.1 * cap:
					svc[q] = true
	var out := {}
	for q in acc:
		var a: Array = acc[q]
		var n := maxi(1, int(a[0]))
		if int(a[0]) <= 0:
			continue
		var noi: float = a[1] / n
		var pol: float = a[2] / n
		var cr: float = a[3] / n
		var env: float = a[4] / a[5] if int(a[5]) > 0 else 1.0
		var pf: float = a[6] / a[7] if int(a[7]) > 0 else 0.0
		var st: float = float(camps.get(q, 0.0))
		out[q] = {
			C_BRUIT: [noi > 0.5 and env < 0.4, noi < 0.4, float(a[8]) / n],
			C_POLLUTION: [pol > 0.5, pol < 0.4, float(a[9]) / n],
			C_PARKING: [pf > 0.2, pf < 0.1, minf(1.0, pf)],
			C_INSECURITE: [cr > 0.4, cr < 0.3, float(a[10]) / n],
			C_CAMPEMENTS: [st > 10.0, st < 5.0, minf(1.0, st / 50.0)],
			C_SERVICES: [svc.has(q), not svc.has(q), 0.3],
		}
	return out


func _complaints(day: int) -> void:
	var conds := _conditions()
	var N: int = game.N
	var qside: int = int(N / int(game.Q_SIZE))
	var nq := qside * qside
	if q_tension.size() != nq:
		q_tension.resize(nq)
		q_tension.fill(0.0)
	for q in conds:
		var cq: Dictionary = conds[q]
		var lst: Array = complaints.get(q, [])
		for cause in cq:
			var on: bool = cq[cause][0]
			var good: bool = cq[cause][1]
			var inten: float = maxf(0.05, float(cq[cause][2]))
			var key := int(q) * 8 + int(cause)
			_cond[key] = (int(_cond.get(key, 0)) + 1) if on else 0
			var cur := -1
			for k in lst.size():
				if int(lst[k].cause) == int(cause):
					cur = k
			if cur >= 0:
				var e: Dictionary = lst[cur]
				e.off = (int(e.off) + 1) if good else 0
				e.inten = maxf(float(e.inten), inten)
				if int(e.off) >= COMPLAINT_OFF:
					lst.remove_at(cur)
					_emit("plainte_resolue", int(q), int(cause), float(e.inten))
				elif not bool(e.tension) and day - int(e.since) >= COMPLAINT_MAX:
					e.tension = true
					e.inten = minf(1.0, 2.0 * float(e.inten))
					_emit("tension", int(q), int(cause), float(e.inten))
			elif int(_cond[key]) >= COMPLAINT_ON:
				lst.append({"cause": int(cause), "since": day, "inten": inten, "off": 0, "tension": false})
				_emit("plainte", int(q), int(cause), inten)
		lst.sort_custom(func(x, y): return float(x.inten) > float(y.inten))
		while lst.size() > COMPLAINTS_Q:
			lst.pop_back()
		if lst.is_empty():
			complaints.erase(q)
		else:
			complaints[q] = lst
	q_tension.fill(0.0)
	for q in complaints:
		var t := 0.0
		for e in complaints[q]:
			if bool(e.tension):
				t += float(e.inten)
		if int(q) < nq:
			q_tension[int(q)] = minf(1.0, t)


func _emit(kind: String, q: int, cause: int, inten: float) -> void:
	if game._ev:
		game._ev.emit_record({"kind": kind, "src": "social", "ids": {"q": q},
			"vals": {"n": 1, "cause": CAUSE_NAMES[cause], "intensite": snappedf(inten, 0.01)}})


func complaints_total() -> int:
	var n := 0
	for q in complaints:
		n += (complaints[q] as Array).size()
	return n


func tensions_total() -> int:
	var n := 0
	for q in complaints:
		for e in complaints[q]:
			n += int(bool(e.tension))
	return n


# --- Sauvegarde, invariant ----------------------------------------------------------------------

func save_data() -> Dictionary:
	var pr := {}
	for pid in prefs:
		pr[str(pid)] = Marshalls.raw_to_base64(prefs[pid])
	var lk := {}
	for pid in links:
		var arr := []
		for l in links[pid]:
			arr.append([int(l[0]), int(l[1]), snappedf(float(l[2]), 0.001)])
		lk[str(pid)] = arr
	var it := {}
	for pid in inter10:
		it[str(pid)] = snappedf(float(inter10[pid]), 0.01)
	var cp := {}
	for q in complaints:
		cp[str(q)] = (complaints[q] as Array).duplicate(true)
	var cd := {}
	for k in _cond:
		if int(_cond[k]) > 0:
			cd[str(k)] = int(_cond[k])
	var mb := {}
	for pid in members:
		mb[str(pid)] = (members[pid] as Array).duplicate()
	var fq := {}
	for q in fete_q:
		fq[str(q)] = int(fete_q[q])
	return {"prefs": pr, "links": lk, "inter": it, "complaints": cp, "cond": cd, "boot": boot_until,
		"members": mb, "fetes": fq}


## Sans section (sauvegarde d'avant I-07-02) : aucun lien, amorçage de 3 jours (étape 10).
func load_data(d: Dictionary) -> void:
	reset(false)
	if d.is_empty():
		start_boot()
		return
	var pr = d.get("prefs", {})
	if pr is Dictionary:
		for k in pr:
			var raw := Marshalls.base64_to_raw(str(pr[k]))
			if raw.size() == 6:
				prefs[int(k)] = raw
	var lk = d.get("links", {})
	if lk is Dictionary:
		for k in lk:
			var arr := []
			for l in lk[k]:
				if l is Array and (l as Array).size() >= 3:
					arr.append([int(l[0]), int(l[1]), clampf(float(l[2]), 0.0, 1.0)])
			if not arr.is_empty():
				links[int(k)] = arr
	var it = d.get("inter", {})
	if it is Dictionary:
		for k in it:
			inter10[int(k)] = float(it[k])
	var cp = d.get("complaints", {})
	if cp is Dictionary:
		for k in cp:
			var arr := []
			for e in cp[k]:
				if e is Dictionary:
					arr.append({"cause": int(e.get("cause", 0)), "since": int(e.get("since", 0)), "inten": float(e.get("inten", 0.1)),
						"off": int(e.get("off", 0)), "tension": bool(e.get("tension", false))})
			if not arr.is_empty():
				complaints[int(k)] = arr
	var cd = d.get("cond", {})
	if cd is Dictionary:
		for k in cd:
			_cond[int(k)] = int(cd[k])
	boot_until = int(d.get("boot", -1))
	var mb = d.get("members", {})
	if mb is Dictionary:
		for k in mb:
			var e = mb[k]
			if e is Array and (e as Array).size() >= 2:
				members[int(k)] = [int(e[0]), int(e[1]), int(e[2]) if (e as Array).size() > 2 else -1]
				var lst: Array = _house_m.get(int(e[0]), [])
				lst.append(int(k))
				_house_m[int(e[0])] = lst
	var fq = d.get("fetes", {})
	if fq is Dictionary:
		for k in fq:
			fete_q[int(k)] = int(fq[k])
	# Liens non réciproques (sauvegarde altérée) : retirés.
	for pid in links.keys():
		if not links.has(pid):
			continue
		for l in (links[pid] as Array).duplicate():
			var o := int(l[0])
			if _find(o, int(pid)) < 0:
				var arr: Array = links[pid]
				arr.remove_at(_find(int(pid), o))
				if arr.is_empty():
					links.erase(pid)
	# Totaux recomptés une fois (ensuite tenus par link/_unlink et le passage des paires).
	for pid in links:
		for l in links[pid]:
			if int(l[0]) > int(pid):
				links_total += 1
				_act_sl[int(pid) % ROT] += int(float(l[2]) >= ACTIVE)
	active_total = _act_sl[0] + _act_sl[1] + _act_sl[2] + _act_sl[3]


## INV-11 : liens réciproques (même type, même intensité), 6 au plus hors famille, plafonds par type.
func check() -> Array:
	var errs := []
	for pid in links:
		var arr: Array = links[pid]
		if arr.size() > MAX_LINKS:
			errs.append("INV-11 : %d liens pour la personne %d" % [arr.size(), int(pid)])
		for t in CAP:
			if _count_type(int(pid), t) > int(CAP[t]):
				errs.append("INV-11 : trop de liens « %s » pour %d" % [LINK_NAMES[t], int(pid)])
		for l in arr:
			var k := _find(int(l[0]), int(pid))
			if k < 0:
				errs.append("INV-11 : lien %d → %d sans retour" % [int(pid), int(l[0])])
			else:
				var back: Array = links[int(l[0])][k]
				if int(back[1]) != int(l[1]) or absf(float(back[2]) - float(l[2])) > 1e-4:
					errs.append("INV-11 : lien %d ↔ %d asymétrique" % [int(pid), int(l[0])])
	# I-07-03 : adhérents rattachés à une maison des associations existante, sans dépasser ses places.
	for h in _house_m:
		var b = game._bld.get(int(h))
		if b == null or int(b.kind) != game.S_ASSOC:
			errs.append("INV-11 : adhérents d'une maison des associations disparue (%d)" % int(h))
		elif (_house_m[h] as Array).size() > house_cap(b):
			errs.append("INV-11 : maison des associations %d au-delà de ses places" % int(h))
	return errs
