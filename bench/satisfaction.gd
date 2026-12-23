extends RefCounted
## I-07-01 (05_06 §C.7, P5.6-D2 option A) : satisfaction des habitants en sept dimensions.
##
## Les termes de l'ancienne formule de `_fx_sat` (révision 17, réglage du 4 décembre) sont
## regroupés sans changer leur somme :
##   sécurité      : criminalité − 0,3, incendie − 0,3, couverture police + 0,08, pompiers + 0,08 ;
##   emploi        : chômage du quartier − 0,45, trajets − 0,25 × smoothstep(15, 45 min) ;
##   environnement : pollution − 0,4, bruit − 0,15, campements − 0,2, ordures − 0,15,
##                   eaux usées − 0,15, parcs + 0,15 ;
##   services      : maladie − 0,2, santé + 0,12, école + 0,12, transports + 0,1,
##                   électricité − 0,35, eau − 0,3.
## Chaque dimension affichée = clamp(1 + (Σ termes − meilleur total possible) ÷ DIM_SCALE, 0, 1) :
## un manque de 0,1 dans la formule se lit − 20 points dans sa dimension (D-194).
## Trois dimensions nouvelles, calculées chaque jour par bâtiment depuis ses ménages, suivent
## leur cible à 20 % par jour : logement (état de l'immeuble, taux d'effort, impayés), finances
## (reste à vivre, épargne, dette), relations (social.gd : isolement et tensions, I-07-02).
## Globale = ancienne formule + NEW_K × Σ poids × (dimension nouvelle − centre), bornée à [0, 1].
## Les centres sont calés pour garder le moral moyen de la ville de référence (T-SOC-05).

enum { SEC, LOG, EMP, ENV, SVC, REL, FIN }
const NAMES := ["Sécurité", "Logement", "Emploi", "Environnement", "Services", "Relations", "Finances"]
const WEIGHTS := [0.15, 0.15, 0.15, 0.15, 0.15, 0.1, 0.15]   # 05_06 §C.7 [PI]
const TMAX := {SEC: 0.16, EMP: 0.0, ENV: 0.15, SVC: 0.34}      # meilleur total des termes repris
const DIM_SCALE := 0.5            # sensibilité des dimensions affichées, D-194
const NEW_K := 0.5                # part des dimensions nouvelles dans la globale [PI], D-193
const CENTER := {LOG: 0.65, FIN: 0.65, REL: 0.5}   # recalage sur la ville de test (T-SOC-05), D-193
const INERTIA := 0.2              # 20 % par jour vers la cible (05_06 §C.7)
const EFFORT_LO := 0.30           # taux d'effort sans gêne / insupportable [PI]
const EFFORT_HI := 0.60
const STRESS_HI := 0.6            # I-07-05 (05_06 §C.7) : au-delà, soins + 20 %, déménagement + 30 %

var game
var inert := {}                   # bâtiment → [logement, finances, relations] (suivent la cible)
var city := PackedFloat32Array([0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5])   # moyennes des logements (dernier passage)
var _acc := PackedFloat32Array()
var _acc_n := 0
var shift_avg := 0.0              # écart moyen dû aux dimensions nouvelles (dernier passage)
var _shift_acc := 0.0
var stress := {}                  # I-07-05 : bâtiment → stress du jour (non sauvegardé, refait chaque jour)
var stress_avg := 0.0
var stress_hi := 0.0              # part des logements (pondérée par les ménages) au-dessus de STRESS_HI


func setup(g) -> void:
	game = g


func reset() -> void:
	inert.clear()
	stress.clear()
	stress_avg = 0.0
	stress_hi = 0.0
	city = PackedFloat32Array([0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5])
	shift_avg = 0.0


## Cibles du jour des dimensions nouvelles, par bâtiment : moyenne pondérée de ses ménages.
static func household_log(hp: float, effort: float, hstate: int) -> float:
	var v := 0.5 * clampf(hp / 100.0, 0.0, 1.0) + 0.5 * (1.0 - smoothstep(EFFORT_LO, EFFORT_HI, effort))
	if hstate == 2 or hstate == 3:   # Impayé, Procédure
		v -= 0.4
	elif hstate == 1:                # Difficulté
		v -= 0.15
	return clampf(v, 0.0, 1.0)


static func household_fin(income: float, rest: float, savings: float, debt: float) -> float:
	var inc := maxf(income, 1.0)
	var v := 0.3 + 0.7 * smoothstep(0.0, 0.3, rest / inc) + 0.2 * minf(1.0, savings / (3.0 * inc)) - 0.4 * minf(1.0, debt / (2.0 * inc))
	return clampf(v, 0.0, 1.0)


## Étape quotidienne (après les ménages) : cibles par bâtiment, inertie de 20 %.
func on_day(first := false) -> void:
	var c = game._citizens
	if c == null:
		return
	var hh = c.hh
	var sums := {}   # bâtiment → [Σ w·log, Σ w·fin, Σ w, Σ w·précarité]
	for h in hh.n:
		var bid := int(hh.home[h])
		var b = game._bld.get(bid)
		if b == null or int(hh.hstate[h]) >= 4:
			continue
		var w := float(hh.weight[h])
		var inc := float(hh.income[h]) + float(hh.aid_h[h])
		var eff := float(hh.rent[h]) / maxf(inc, 1.0)
		var a: Array = sums.get(bid, [0.0, 0.0, 0.0, 0.0])
		a[0] += w * household_log(float(b.get("hp", 100.0)), eff, int(hh.hstate[h]))
		a[1] += w * household_fin(inc, float(hh.rest_m[h]), float(hh.savings[h]), float(hh.debt[h]))
		a[2] += w
		if int(hh.hstate[h]) >= 1:   # Difficulté, Impayé, Procédure
			a[3] += w
		sums[bid] = a
	for bid in inert.keys():
		if not sums.has(bid):
			inert.erase(bid)
	for bid in sums:
		var a: Array = sums[bid]
		var tl: float = a[0] / a[2]
		var tf: float = a[1] / a[2]
		var cur = inert.get(bid)
		if cur == null or first:
			inert[bid] = [tl, tf, _rel(bid)]
		else:
			cur[0] = lerpf(float(cur[0]), tl, INERTIA)
			cur[1] = lerpf(float(cur[1]), tf, INERTIA)
			cur[2] = lerpf(float(cur[2]), _rel(bid), INERTIA)
	_stress(sums)


## I-07-05 (05_06 §C.7, reporté par D-203) : stress par logement =
## 0,4 × (1 − finances) + 0,2 × précarité + 0,2 × trajets longs + 0,2 × bruit ressenti la nuit.
func _stress(sums: Dictionary) -> void:
	stress.clear()
	var env = game.get("_environ")
	var s := 0.0
	var hi := 0.0
	var tw := 0.0
	for bid in sums:
		var a: Array = sums[bid]
		var b = game._bld.get(bid)
		var n = inert.get(bid)
		var fin: float = float(n[1]) if n != null else float(a[1]) / float(a[2])
		var noise: float = env.night_at(b) if env != null else 0.0
		var v := clampf(0.4 * (1.0 - fin) + 0.2 * float(a[3]) / float(a[2]) \
			+ 0.2 * smoothstep(15.0, 45.0, float(b.get("commute", 0.0))) + 0.2 * noise, 0.0, 1.0)
		stress[bid] = v
		s += v * float(a[2])
		tw += float(a[2])
		if v > STRESS_HI:
			hi += float(a[2])
	stress_avg = s / tw if tw > 0.0 else 0.0
	stress_hi = hi / tw if tw > 0.0 else 0.0


func stressed(bid: int) -> bool:
	return float(stress.get(bid, 0.0)) > STRESS_HI


## Relations d'un immeuble (social.gd, I-07-02) ; 0,5 sans module.
func _rel(bid: int) -> float:
	return game._social.rel_of(bid) if game and game._social else 0.5


func begin_pass() -> void:
	_acc.resize(7)
	_acc.fill(0.0)
	_acc_n = 0
	_shift_acc = 0.0


## Satisfaction d'un logement : t = [sécurité, emploi, environnement, services] (sommes des
## termes repris), old = ancienne formule complète (avant borne). Écrit b.dims ; renvoie la globale.
func combine(b: Dictionary, bid: int, t: Array, old: float) -> float:
	var d := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	d[SEC] = clampf(1.0 + (float(t[0]) - TMAX[SEC]) / DIM_SCALE, 0.0, 1.0)
	d[EMP] = clampf(1.0 + (float(t[1]) - TMAX[EMP]) / DIM_SCALE, 0.0, 1.0)
	d[ENV] = clampf(1.0 + (float(t[2]) - TMAX[ENV]) / DIM_SCALE, 0.0, 1.0)
	d[SVC] = clampf(1.0 + (float(t[3]) - TMAX[SVC]) / DIM_SCALE, 0.0, 1.0)
	var n = inert.get(bid)
	d[LOG] = float(n[0]) if n != null else CENTER[LOG]
	d[FIN] = float(n[1]) if n != null else CENTER[FIN]
	d[REL] = float(n[2]) if n != null else CENTER[REL]
	var shift := NEW_K * (WEIGHTS[LOG] * (d[LOG] - CENTER[LOG]) + WEIGHTS[FIN] * (d[FIN] - CENTER[FIN]) + WEIGHTS[REL] * (d[REL] - CENTER[REL]))
	b.dims = d
	for k in 7:
		_acc[k] += d[k]
	_acc_n += 1
	_shift_acc += shift
	return old + shift


func end_pass() -> void:
	if _acc_n <= 0:
		return
	for k in 7:
		city[k] = _acc[k] / _acc_n
	shift_avg = _shift_acc / _acc_n


## Dimension la plus basse de la ville : [indice, valeur].
func lowest() -> Array:
	var best := 0
	for k in 7:
		if city[k] < city[best]:
			best = k
	return [best, city[best]]


func save_data() -> Dictionary:
	var out := {}
	for bid in inert:
		var a: Array = inert[bid]
		out[str(bid)] = [snappedf(float(a[0]), 0.0001), snappedf(float(a[1]), 0.0001), snappedf(float(a[2]), 0.0001)]
	return {"inert": out}


## Sans section (sauvegarde d'avant I-07-01) : cibles prises telles quelles au premier jour.
func load_data(d: Dictionary) -> void:
	reset()
	var src = d.get("inert", {})
	if src is Dictionary:
		for k in src:
			var a = src[k]
			if a is Array and (a as Array).size() >= 3:
				inert[int(k)] = [clampf(float(a[0]), 0.0, 1.0), clampf(float(a[1]), 0.0, 1.0), clampf(float(a[2]), 0.0, 1.0)]
