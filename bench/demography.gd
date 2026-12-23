extends RefCounted
## Démographie (intervention I-02-03, 05_01 §C.3 à C.5, §C.4 bis, §E.2, §F).
##
## Naissances, vieillissement et décès des personnes, une fois par année de vie
## (DEMO_YEAR_DAYS = 3 jours de jeu, P5.1-D1) :
##   - chaque jour (priorité 40 de l'horloge), un tiers des ménages : ceux dont l'identifiant
##     stable, modulo 3, tombe sur ce jour ; chaque ménage est donc vu une fois par année ;
##   - pour chaque personne : décès (table de Gompertz par sexe, mortalité infantile), sinon
##     passage d'âge (citizens.passage) ; puis, pour le ménage : naissance (§C.3) ;
##   - ménage pondéré de poids w : un événement de probabilité p touche k ~ Binomiale(w, p)
##     copies (loi de Poisson au-delà de 50), détachées en un ménage de poids k (§E.2).
## Décès liés aux incidents (§C.4 bis, D-16 A) : incendie et malaise, appelés par dispatch.gd
## quand les secours arrivent en retard ; plafond quotidien, période de grâce, blessés graves
## d'abord, réglage du joueur (Paramètres › Jeu : Désactivés, Réduits, Réalistes).
## D-14 A : chaque naissance ajoute 1 à la demande d'installation, chaque décès en retire 1
## (les migrations ne compensent pas le solde naturel, jusqu'à I-02-05).
## D-15 A : des enfants qui perdent leur dernier adulte quittent la ville, placés en famille.
## I-02-04 (§C.6, D-23 A à D-27 A) : après la naissance, départ du foyer des enfants adultes,
## mise en couple ou recomposition d'un adulte seul, séparation d'un couple. Le couple est la
## règle d'I-02-03 (les deux adultes les plus âgés, COUPLE_GAP ans d'écart au plus) ; ménage
## pondéré : copies traitées une à une ; un logement abordable suit la règle des arrivées.
## Ce module ne touche jamais les tableaux des personnes : il passe par citizens.gd (born,
## die, after_death, split, set_hurt, passage, et depuis I-02-04 move_person,
## new_household_for, relocate, demote_household, add_partner, leave_person, leave_failed,
## clear_leave_fail, set_profile) ; règle C-14 du contrôle du code.
## Toutes les valeurs numériques sont des paramètres initiaux de 05_01 [PI].

const CitizensRef := preload("res://bench/citizens.gd")

# --- Mortalité naturelle (§C.4) [PI] ---
const GOMPERTZ_B := 0.09
const GOMPERTZ_A := [2.2e-5, 3.6e-5]   # femmes, hommes
const Q_INFANT := 0.004                 # q(0) : 4 décès pour 1 000 naissances (Insee 2025)
const Q_MAX := 0.5
const MOD_SANTE := 1.0                  # modulateurs santé et précarité : neutres jusqu'à 5.6 et 5.7
const AGE_TABLE_MAX := 120

# --- Naissances (§C.3) [PI] ---
const BIRTH_BASE := 0.14
const F_COUPLE_FH := 1.0
const F_COUPLE_FF := 0.35               # confirmé le 9 déc.
const F_MERE_SEULE := 0.10
const F_ENFANTS := [1.0, 0.8, 0.35]     # 0, 1 ou 2 enfants ; 3 et plus : aucune naissance
const F_REVENU := 0.85                  # taux d'effort au-delà de EFFORT_HIGH
const MOTHER_AGE := [18, 44]
const GIRL_SHARE := 0.488

# --- Décès liés aux incidents (§C.4 bis) [PI] ---
const FIRE_P := 0.04                    # par occupant exposé, au délai de risque maximal
const FIRE_VICTIMS_MAX := 3
const PRESENT_SHARE := 0.5              # part présente au logement des personnes sans agent
const MED_P := 0.20
const MED_P_OLD := 0.30
const MED_OLD_AGE := 75
const INC_DAILY_CAP := 0.0003           # 0,3 ‰ de la population par jour, 1 au moins
const INC_GRACE_POP := 500
const INC_GRACE_DAYS := 30
const DIFFICULTY := [0.0, 0.5, 1.0]     # Désactivés, Réduits (par défaut), Réalistes
const DIFFICULTY_DEFAULT := 1
const HURT_YEARS := 1

# --- Formation et séparation des ménages (§C.6, I-02-04) [PI] ---
const LEAVE_AGE := [18, 30]             # enfant adulte chez ses parents (au moins PARENT_AGE_GAP ans de moins que l'adulte le plus âgé)
const PARENT_AGE_GAP := 18
const LEAVE_P := [0.15, 0.35]           # 0,15 à 18 ans, en ligne droite jusqu'à 0,35 à 25 ans, puis 0,35
const LEAVE_P_FULL_AGE := 25
const LEAVE_FAILS := 2                  # après 2 échecs, départ de la ville possible
const LEAVE_CITY_P := 0.3
const COUPLE_AGE := [20, 50]            # adulte seul (seul adulte de son ménage)
const COUPLE_P := 0.10
const PARTNER_TRIES := 30               # ménages tirés au hasard pour trouver un partenaire
const PARTNER_OUTSIDE_P := 0.4          # sinon, partenaire venu de l'extérieur
const SEPARATION_P := 0.02
# I-02-05 (D-47 A, 05_01 §C.7 et §K, P6-D1 A) : départ pour chômage de longue durée.
const UNEMP_LEAVE_P := 0.25             # par année de vie, quand tous les actifs du ménage sont au chômage
const UNEMP_LEAVE_YEARS := 1            # depuis plus d'une année de vie
const UNEMP_LEAVE_CAP := 0.02           # au plus 2 % des ménages par année de vie (plafond réparti par jour)
const COPIES_MAX := 20                  # D-26 A : copies traitées une à une, 20 au plus par ménage et par année

const POISSON_FROM := 50
# Copies locales des constantes de citizens.gd et households.gd lues dans la boucle du jour.
const SNAP_HH := CitizensRef.SNAP_HH
const SNAP_MEM := CitizensRef.SNAP_MEM
const SCHOOL_AGE := CitizensRef.SCHOOL_AGE
const ADULT_AGE := CitizensRef.ADULT_AGE
const RETIRE_AGE := CitizensRef.RETIRE_AGE
const ST_PETITE := CitizensRef.ST_PETITE
const ST_ELEVE := CitizensRef.ST_ELEVE
const ST_RETRAITE := CitizensRef.ST_RETRAITE
const MAX_MEM := CitizensRef.HouseholdsScript.MAX_MEM
const QT_STRIDE := AGE_TABLE_MAX + 1
const HISTORY_MAX := 40                 # années de vie gardées (§L)

var game
var _rng: RandomNumberGenerator         # naissances et décès naturels (registre)
var _rng_inc: RandomNumberGenerator     # décès liés aux incidents (registre)

# Année de vie en cours (jour // DEMO_YEAR_DAYS) et ses comptes.
var year := -1
var births := 0
var deaths := 0
var inc_deaths := 0
var placed := 0
var passages := 0
var hurt_n := 0
var pop_start := 0
var history: Array = []                 # [année, naissances, décès, dont incidents, population en fin d'année]
var inc_day := -1                       # jour du plafond quotidien
var inc_today := 0
var total_births := 0
var total_deaths := 0
var total_inc_deaths := 0
var force_birth := {}                   # tests : hid → probabilité forcée de naissance
var force_death := {}                   # tests : pid → probabilité forcée de décès
var cost_us := 0                        # durée du dernier traitement quotidien (relevé et 4 tranches)
# I-02-04c (D-40 A) : traitement du jour en 5 étapes d'horloge (relevé, puis PARTS tranches).
const PARTS := 4
var part_us := PackedInt32Array([0, 0, 0, 0, 0])   # durée de chaque étape du dernier jour : relevé, tranches 1 à 4
var _snap := PackedInt32Array()          # relevé du jour (ménages du tiers du jour)
var _cuts := PackedInt32Array()          # début de chaque tranche dans le relevé, puis sa fin
var _part_next := PARTS                  # prochaine tranche à traiter ce jour-là
var done_day := -1                      # dernier jour traité : un jour rejoué n'est pas traité deux fois
# I-02-04 : comptes de l'année de vie en cours, et depuis le début de la partie.
var couples := 0                        # mises en couple et recompositions
var leaves := 0                         # départs du foyer (nouveaux ménages d'une personne)
var separations := 0
var young_gone := 0                     # jeunes partis de la ville faute de logement
var sep_gone := 0                       # séparés partis de la ville faute de logement
var outside := 0                        # partenaires venus de l'extérieur
var total_couples := 0
var total_leaves := 0
var total_separations := 0
var total_young_gone := 0
var total_sep_gone := 0
var total_outside := 0
var force_leave := {}                   # tests : pid → probabilité forcée de départ du foyer
var force_couple := {}                  # tests : pid → probabilité forcée de mise en couple
var force_partner := {}                 # tests : pid → pid du partenaire voulu
var force_sep := {}                     # tests : pid (l'un du couple) → probabilité forcée de séparation
var _rng_f: RandomNumberGenerator       # formation et séparation des ménages (registre)
var _rng_m: RandomNumberGenerator       # I-02-05 : départs pour chômage (registre, « migrations »)
var unemp_cap := 0                      # départs pour chômage encore permis aujourd'hui (ménages)
var _cap_day := -1                      # jour du plafond (calculé au premier ménage concerné du jour)
var unemp_gone := 0                     # I-02-05 : départs pour chômage (personnes) de l'année
var unemp_hh := 0                       # ménages (copies) partis pour chômage, année
var unemp_capped := 0                   # ménages retenus par le plafond, année
var total_unemp_gone := 0
var total_unemp_hh := 0
var total_unemp_capped := 0


var _qt := PackedFloat32Array()         # q(a, sexe), sexe × (AGE_TABLE_MAX + 1) + âge


func setup(g) -> void:
	game = g
	_qt.resize(2 * (AGE_TABLE_MAX + 1))
	for sx in 2:
		for a in AGE_TABLE_MAX + 1:
			_qt[sx * (AGE_TABLE_MAX + 1) + a] = q(a, sx) * MOD_SANTE
	_rng = g._registry.rng("naissances_deces")
	_rng_inc = g._registry.rng("deces_incidents")
	_rng_f = g._registry.rng("menages_formation")
	_rng_m = g._registry.rng("migrations")


func reset() -> void:
	year = -1
	births = 0
	deaths = 0
	inc_deaths = 0
	placed = 0
	passages = 0
	hurt_n = 0
	pop_start = 0
	history.clear()
	inc_day = -1
	inc_today = 0
	done_day = -1
	total_births = 0
	total_deaths = 0
	total_inc_deaths = 0
	force_birth.clear()
	force_death.clear()
	couples = 0
	leaves = 0
	separations = 0
	young_gone = 0
	sep_gone = 0
	outside = 0
	total_couples = 0
	total_leaves = 0
	total_separations = 0
	total_young_gone = 0
	total_sep_gone = 0
	total_outside = 0
	unemp_cap = 0
	_cap_day = -1
	unemp_gone = 0
	unemp_hh = 0
	unemp_capped = 0
	total_unemp_gone = 0
	total_unemp_hh = 0
	total_unemp_capped = 0
	force_leave.clear()
	force_couple.clear()
	force_partner.clear()
	force_sep.clear()


# --- Tables (§C.3, C.4) ----------------------------------------------------------------

## Probabilité annuelle de décès à l'âge « a » (années) pour le sexe « sex » (0 femme, 1 homme).
static func q(a: int, sex: int) -> float:
	if a <= 0:
		return Q_INFANT
	return minf(Q_MAX, float(GOMPERTZ_A[clampi(sex, 0, 1)]) * exp(GOMPERTZ_B * float(a)))


## I-05-03 (05_04 §C.4) : multiplicateur du risque de décès pour une santé « sp », rapporté à la
## santé de référence de l'âge « sr » (1 pour une santé normale : table de 5.1 inchangée).
static func sante_mult(sr: float, sp: float) -> float:
	return (1.0 + 1.5 * (1.0 - sp)) / (1.0 + 1.5 * (1.0 - sr))


## Espérance de vie à la naissance (années) calculée sur la table q(a), décès en milieu d'année.
static func life_expectancy(sex: int) -> float:
	var l := 1.0
	var e := 0.0
	for a in AGE_TABLE_MAX + 1:
		var d := l * q(a, sex) * MOD_SANTE
		e += l - 0.5 * d
		l -= d
	return e


## Les deux sexes, pondérés par la part des naissances (GIRL_SHARE de filles).
static func life_expectancy_all() -> float:
	return GIRL_SHARE * life_expectancy(0) + (1.0 - GIRL_SHARE) * life_expectancy(1)


static func f_age(a: int) -> float:
	if a >= 25 and a <= 37:
		return 1.0
	if (a >= 18 and a <= 24) or (a >= 38 and a <= 41):
		return 0.6
	if a >= 42 and a <= 44:
		return 0.2
	return 0.0


## Facteur du couple (§C.3) d'après les sexes de ses adultes : [femme-homme 1, femme-femme
## 0,35, homme-homme 0], mère seule 0,10, père seul 0. « sexes » : 1 ou 2 valeurs.
static func f_couple(sexes: Array) -> float:
	if sexes.size() >= 2:
		var f := int(sexes[0] == 0) + int(sexes[1] == 0)
		return [0.0, F_COUPLE_FH, F_COUPLE_FF][f]
	if sexes.size() == 1:
		return F_MERE_SEULE if int(sexes[0]) == 0 else 0.0
	return 0.0


# --- Traitement quotidien (§F.1, F.2) ----------------------------------------------------

## Tout le traitement du jour d'un coup (tests) : relevé, puis les PARTS tranches.
func on_day() -> void:
	for q in range(-1, PARTS):
		on_part(q)


## Une étape du traitement du jour (05_01 §F.4, D-40 A) : q = −1, relevé ; q = 0 à PARTS − 1,
## tranche q. Les tranches suivent l'ordre du relevé et ont à peu près le même nombre de
## personnes : mêmes ménages, même ordre, mêmes tirages qu'en une seule étape.
func on_part(q: int) -> void:
	var t0 := Time.get_ticks_usec()
	var c = game._citizens
	if c == null:
		return
	var day: int = c.today()
	if q < 0:
		if day == done_day:
			return   # jour déjà traité (rejoué) : rien
		done_day = day
		_roll_year(day, c)
		_snap = c.demo_snapshot(posmod(day, CitizensRef.DEMO_YEAR_DAYS), day)
		_cut_parts()
		_part_next = 0
		# Logements habitables relevés ici (citizens.on_day les déclare périmés chaque jour) :
		# sinon la première recherche de logement du jour les relève, toujours dans la tranche 1.
		c.refresh_homes()
		part_us[0] = Time.get_ticks_usec() - t0
		cost_us = part_us[0]
		game._prof_add("démographie", part_us[0])
		return
	if day != done_day or q != _part_next:
		return   # relevé absent, tranche déjà faite ou dans le désordre
	_part_next = q + 1
	var forced := not force_death.is_empty()
	var forced_b := not force_birth.is_empty()
	var x := _cuts[q]
	while x < _cuts[q + 1]:
		var n := _snap[x + 1]
		_process_household(_snap, x, day, c, forced, forced_b)
		x += SNAP_HH + n * SNAP_MEM
	part_us[q + 1] = Time.get_ticks_usec() - t0
	cost_us += part_us[q + 1]
	game._prof_add("démographie", part_us[q + 1])


## Coupures du relevé aux limites des ménages, à peu près le même nombre de personnes par tranche.
func _cut_parts() -> void:
	var tot := 0
	var x := 0
	while x < _snap.size():
		tot += _snap[x + 1]
		x += SNAP_HH + _snap[x + 1] * SNAP_MEM
	_cuts = PackedInt32Array([0])
	var acc := 0
	x = 0
	while x < _snap.size():
		acc += _snap[x + 1]
		x += SNAP_HH + _snap[x + 1] * SNAP_MEM
		if _cuts.size() < PARTS and acc * PARTS >= tot * _cuts.size():
			_cuts.append(x)
	while _cuts.size() <= PARTS:
		_cuts.append(_snap.size())


## Nouvelle année de vie : la précédente passe dans l'historique.
func _roll_year(day: int, c) -> void:
	var y := int(floor(float(day) / float(CitizensRef.DEMO_YEAR_DAYS)))
	if y == year:
		return
	if year >= 0:
		history.append([year, births, deaths, inc_deaths, c.total()])
		while history.size() > HISTORY_MAX:
			history.pop_front()
	year = y
	births = 0
	deaths = 0
	inc_deaths = 0
	placed = 0
	passages = 0
	hurt_n = 0
	couples = 0
	leaves = 0
	separations = 0
	young_gone = 0
	sep_gone = 0
	outside = 0
	unemp_gone = 0
	unemp_hh = 0
	unemp_capped = 0
	pop_start = c.total()


## Décès, passages d'âge, puis naissance, pour le ménage décrit à la position « x » du relevé
## (citizens.demo_snapshot). Chemin court (T-DEM-13, 2 ms par jour à 10 000 personnes) : table
## q précalculée, lecture du relevé, citizens.gd appelé seulement quand il se passe quelque
## chose (décès, passage d'âge, naissance possible).
func _process_household(snap: PackedInt32Array, x: int, day: int, c, forced: bool, forced_b: bool) -> void:
	var hid := snap[x]
	if not c.hh.index_of_hid.has(hid):
		return   # I-02-04 : ménage fondu plus tôt dans la journée dans un autre (mise en couple)
	var n := snap[x + 1]
	var hw := snap[x + 2]
	var kids := 0
	var mother := false
	var died := false
	var a1 := -1   # les deux adultes les plus âgés : âge et sexe (couple du §C.3)
	var s1 := 0
	var a2 := -1
	var s2 := 0
	var p1 := -1   # I-02-04 : leurs pid, et le nombre d'adultes vivants
	var p2 := -1
	var nad := 0
	var y := x + SNAP_HH
	for m in n:
		var pid := snap[y]
		var a := snap[y + 1]
		var sx := snap[y + 2]
		var st := snap[y + 3]
		var assigned := snap[y + 4] != 0
		y += SNAP_MEM
		var p: float = _qt[sx * QT_STRIDE + mini(a, AGE_TABLE_MAX)]
		# I-05-03 (05_04 §C.4) : risque × (1 + 1,5 × (1 − santé)), rapporté à la santé de
		# référence de l'âge : une personne en santé « normale » garde la table calibrée.
		var ip: int = int(c._pid_idx.get(pid, -1))
		if ip >= 0 and int(c._sante[ip]) != c.SANTE_ZERO:
			var sr: float = c.sante_ref(a)
			p = minf(1.0, p * sante_mult(sr, clampf(sr + c.sante_dev(ip), 0.0, 1.0)))
		if forced and force_death.has(pid):
			p = float(force_death[pid])
		var k := (1 if _rng.randf() < p else 0) if hw == 1 else _draw(hw, p)
		if k > 0:
			var i: int = int(c._pid_idx.get(pid, -1))
			if i < 0:
				continue
			_kill(c, i, k, a, "", -1)
			died = true
			if k >= hw:
				continue   # toutes les copies de cette personne sont mortes
			hw -= k        # k copies détachées et mortes ; le ménage d'origine garde les autres
		# Passage d'âge seulement si le statut ne va plus avec l'âge (§C.5).
		var due := false
		if a < SCHOOL_AGE:
			due = st != ST_PETITE or assigned
		elif a < ADULT_AGE:
			due = st != ST_ELEVE
		elif a < RETIRE_AGE:
			due = st <= ST_ELEVE or st == ST_RETRAITE
		else:
			due = st != ST_RETRAITE
		if due:
			var i: int = int(c._pid_idx.get(pid, -1))
			if i >= 0:
				_passage(c, i, day)
		if a < ADULT_AGE:
			kids += 1
		else:
			nad += 1
			if sx == 0 and a >= MOTHER_AGE[0] and a <= MOTHER_AGE[1]:
				mother = true
			if a > a1:
				a2 = a1
				s2 = s1
				p2 = p1
				a1 = a
				s1 = sx
				p1 = pid
			elif a > a2:
				a2 = a
				s2 = sx
				p2 = pid
	_birth_step(c, hid, day, hw, n, kids, mother, died, forced_b, a1, s1, a2, s2)
	if nad > 0 and _unemp_leave(c, hid, day):
		return
	if nad > 0:
		_transitions(snap, x, day, c, hid, hw, nad, a1, a2, p1, p2)


## Plafond du jour des départs pour chômage (D-47 A) : UNEMP_LEAVE_CAP des ménages (copies
## comprises) par année de vie, réparti sur ses jours, arrondi au-dessus. Calculé au premier
## ménage concerné du jour (même point du traitement en tranches ou en un passage).
func unemp_cap_for(c) -> int:
	var tot := 0
	for h in c.hh.n:
		tot += int(c.hh.weight[h])
	return int(ceil(UNEMP_LEAVE_CAP * float(tot) / float(CitizensRef.DEMO_YEAR_DAYS)))


## Vrai si le ménage hid a des actifs, tous au chômage depuis plus de UNEMP_LEAVE_YEARS années de vie.
func long_unemployed(c, h: int, day: int) -> bool:
	var act := 0
	for k in c.hh.size[h]:
		var i: int = c.hh.member(h, k)
		var st := int(c._status[i])
		if st == CitizensRef.ST_OCCUPE:
			return false
		if st == CitizensRef.ST_CHOMEUR:
			var d0 := int(c._unemp[i])
			if d0 < 0 or day - d0 <= UNEMP_LEAVE_YEARS * CitizensRef.DEMO_YEAR_DAYS:
				return false
			act += 1
	return act > 0


## Départ pour chômage de longue durée (05_01 §C.7, D-47 A), une fois par année de vie du ménage :
## probabilité UNEMP_LEAVE_P par copie, dans la limite du plafond du jour. Motif « chomage » ;
## cause : le dernier « licenciement » d'un membre (I-03-02), −1 si aucun n'est connu. Vrai si
## le ménage a quitté la ville.
func _unemp_leave(c, hid: int, day: int) -> bool:
	var h := int(c.hh.index_of_hid.get(hid, -1))
	if h < 0 or not long_unemployed(c, h, day):
		return false
	if day != _cap_day:
		_cap_day = day
		unemp_cap = unemp_cap_for(c)
	var k := _draw(int(c.hh.weight[h]), UNEMP_LEAVE_P, _rng_m)
	if k <= 0:
		return false
	var held := maxi(0, k - unemp_cap)
	k -= held
	unemp_capped += held
	total_unemp_capped += held
	unemp_cap -= k
	for _j in k:
		h = int(c.hh.index_of_hid.get(hid, -1))
		if h < 0:
			break
		var n: int = c.leave_city(h, "chomage", "demography", c.layoff_cause(h))   # I-03-02 : cause = dernier licenciement
		unemp_gone += n
		total_unemp_gone += n
		unemp_hh += 1
		total_unemp_hh += 1
	return not c.hh.index_of_hid.has(hid)


## Naissance du ménage (§C.3), d'après le relevé.
func _birth_step(c, hid: int, day: int, hw: int, n: int, kids: int, mother: bool, died: bool, forced_b: bool,
		a1: int, s1: int, a2: int, s2: int) -> void:
	var fb := forced_b and force_birth.has(hid)
	if not fb and not (mother and kids < F_ENFANTS.size() and n < MAX_MEM):
		return
	if died or fb or hw != 1:
		# Relevé périmé, forçage des tests ou ménage pondéré : calcul complet.
		var h0: int = int(c.hh.index_of_hid.get(hid, -1))
		if h0 >= 0:
			_maybe_birth(c, h0, day)
		return
	# Ménage d'un seul exemplaire : un tirage u ; le ménage et son taux d'effort ne sont lus que
	# si u est sous la probabilité sans facteur de revenu (même loi, coût moindre, T-DEM-13).
	var p0 := birth_p(a1, s1, a2, s2, kids, false)
	if p0 <= 0.0:
		return
	var u := _rng.randf()
	if u >= p0:
		return
	var h: int = int(c.hh.index_of_hid.get(hid, -1))
	if h < 0 or (c.hh.effort(h) > c.hh.EFFORT_HIGH and u >= p0 * F_REVENU):
		return
	_maybe_birth(c, h, day, 1.0)


func _passage(c, i: int, day: int) -> void:
	# Petite enfance : pas d'école (une ancienne place est libérée, T-DEM-02).
	if int(c._status[i]) == CitizensRef.ST_PETITE and int(c._work[i]) >= 0:
		c._unassign(i)
	var ch: Array = c.passage(i, day)
	if ch.is_empty():
		return
	passages += 1
	if game._ev:
		game._ev.emit_record({"kind": "passage_age", "src": "demography", "ids": {"pid": int(c._pid[i]), "hid": int(c.hh.hid[c._hh[i]])},
			"vals": {"n": c._w(i), "from": int(ch[0]), "to": int(ch[1])}})


## k copies de la personne i meurent (cause "" : mortalité naturelle). Renvoie le nombre de
## personnes décédées.
func _kill(c, i: int, k: int, a: int, cause: String, delay: int, cause_eid: int = -1) -> int:
	var pid := int(c._pid[i])
	var hid0 := int(c.hh.hid[c._hh[i]])
	var bld := int(c._home[i])
	var j: int = c.split(i, k)
	var h: int = c._hh[j]
	var hid := int(c.hh.hid[h])
	var n: int = c.die(j)
	var kids: int = c.after_death(int(c.hh.index_of_hid.get(hid, -1))) if c.hh.index_of_hid.has(hid) else 0
	deaths += n
	total_deaths += n
	game._settle_demand = maxf(0.0, float(game._settle_demand) - float(n))   # D-14 A
	if cause != "":
		inc_deaths += n
		total_inc_deaths += n
	if game._ev:
		game._ev.emit_record({"kind": "deces", "src": "demography", "cause": cause_eid, "ids": {"pid": pid, "hid": hid0, "bld": bld},
			"vals": {"n": n, "age": a, "cause": cause, "delai": delay, "service": {"incendie": "pompiers", "malaise": "ambulance"}.get(cause, "")}})
	if kids > 0:
		placed += kids
		# Départ compté comme les autres départs (citizens.consider_move) : retiré de la demande.
		game._settle_demand = maxf(0.0, float(game._settle_demand) - float(kids))
		if game._ev:
			game._ev.emit_record({"kind": "depart", "src": "demography", "ids": {"hid": hid, "bld": bld},
				"vals": {"n": 1, "personnes": kids, "motif": "placement"}})
	return n


# --- Formation et séparation des ménages (§C.6, F.2, I-02-04) ------------------------------

## Après décès, passages et naissance : départ du foyer des enfants adultes, puis mise en
## couple d'un adulte seul (recomposition s'il a des enfants) ou séparation d'un couple. Les
## tirages se font sur le relevé ; citizens.gd n'est appelé que si une transition a lieu, et
## la situation y est vérifiée de nouveau (le relevé a pu vieillir dans la journée).
func _transitions(snap: PackedInt32Array, x: int, day: int, c, hid: int, hw: int, nad: int,
		a1: int, a2: int, p1: int, p2: int) -> void:
	var n := snap[x + 1]
	if nad >= 2:
		var y := x + SNAP_HH
		for m in n:
			var a := snap[y + 1]
			if a >= LEAVE_AGE[0] and a <= LEAVE_AGE[1] and a <= a1 - PARENT_AGE_GAP:
				var pid := snap[y]
				var p := leave_p(a)
				if force_leave.has(pid):
					p = float(force_leave[pid])
				var k := _draw(hw, p, _rng_f)
				if k > 0:
					_leave_home(c, pid, k, day)
			y += SNAP_MEM
	if nad == 1:
		if a1 >= COUPLE_AGE[0] and a1 <= COUPLE_AGE[1] or force_couple.has(p1):
			var p := float(force_couple.get(p1, COUPLE_P))
			var k := _draw(hw, p, _rng_f)
			if k > 0:
				_form_couple(c, p1, k, day)
	elif a2 >= 0 and a1 - a2 <= CitizensRef.COUPLE_GAP:
		var p := SEPARATION_P
		if force_sep.has(p1):
			p = float(force_sep[p1])
		elif force_sep.has(p2):
			p = float(force_sep[p2])
		var k := _draw(hw, p, _rng_f)
		if k > 0:
			_separate(c, p1, p2, k, day)


## Probabilité annuelle de départ du foyer à l'âge « a » (§C.6).
static func leave_p(a: int) -> float:
	if a < LEAVE_AGE[0] or a > LEAVE_AGE[1]:
		return 0.0
	var t := clampf(float(a - LEAVE_AGE[0]) / float(LEAVE_P_FULL_AGE - LEAVE_AGE[0]), 0.0, 1.0)
	return lerpf(LEAVE_P[0], LEAVE_P[1], t)


## Niveau gardé par un ménage (§C.6) : modeste, intermédiaire, aisé, ou étudiant (gardé tant
## que le statut étudiant n'existe pas) ; un ménage retraité ou monoparental qui change prend
## le niveau modeste.
static func level_of(p: int) -> int:
	return p if p <= 3 else 0


## Revenu mensuel d'un adulte seul (D-27 A) : salaire du profil s'il a un emploi, sinon l'aide.
static func adult_income(p: int, employed: bool) -> float:
	var H = CitizensRef.HouseholdsScript
	var inc: float = float(H.PROFILES[p].wage) if employed else H.AID_UNEMP
	return maxf(inc, H.AID_MIN)


## Logement abordable pour « n » personnes (règle des arrivées : 40 %, puis 54 % du revenu).
func _home_for(c, n: int, p: int, exclude: int, inc: float) -> int:
	var H = CitizensRef.HouseholdsScript
	var dest: int = c._find_home(n, p, exclude, inc * H.EFFORT_MOVE, false, -1, inc)   # I-04-03 : revenu donné
	if dest < 0:
		dest = c._find_home(n, p, exclude, inc * H.EFFORT_LEAVE * 0.9, false, -1, inc)
	return dest


## Profil recalculé du ménage h (§C.6) : retraité si tous ses adultes sont retraités,
## monoparental s'il a 1 adulte avec enfants, sinon le niveau « lvl ».
func _reprofile(c, h: int, lvl: int) -> void:
	var adults := 0
	var seniors := 0
	var kids := 0
	for m in c.hh.size[h]:
		var g: int = c._age[c.hh.member(h, m)]
		if g == 0:
			kids += 1
		else:
			adults += 1
			seniors += int(g == 2)
	var p := lvl
	if adults > 0 and seniors == adults:
		p = 4
	elif adults == 1 and kids > 0:
		p = 5
	c.set_profile(h, p)


## Le ménage d'un seul exemplaire qui porte la personne « pid » après détachement d'une copie
## (D-26 A) : renvoie l'indice de la personne dans un ménage de poids 1, ou −1.
func _one_copy(c, pid: int) -> int:
	var i: int = int(c._pid_idx.get(pid, -1))
	if i < 0:
		return -1
	if int(c.hh.weight[c._hh[i]]) > 1:
		i = c.split(i, 1)
	return i


## Adultes du ménage h (tranche 1 ou 2).
func _adults_in(c, h: int) -> int:
	var n := 0
	for m in c.hh.size[h]:
		n += int(int(c._age[c.hh.member(h, m)]) != 0)
	return n


## Départ du foyer de « k » copies de la personne « pid » (§C.6, D-27 A).
func _leave_home(c, pid: int, k: int, day: int) -> void:
	var i: int = int(c._pid_idx.get(pid, -1))
	if i < 0 or int(c._age[i]) != 1:
		return
	var h: int = c._hh[i]
	if _adults_in(c, h) < 2:
		return   # ses parents sont morts dans la journée : il est désormais l'adulte du ménage
	var lvl := level_of(int(c.hh.prof[h]))
	var inc := adult_income(lvl, int(c._job[i]) == 1)
	var home: int = c.hh.home[h]
	var left := mini(k, COPIES_MAX)
	var failed := k - left
	for _c in left:
		var dest := _home_for(c, 1, lvl, home, inc)
		if dest < 0:
			failed += left - _c
			break
		var j := _one_copy(c, pid)
		if j < 0:
			return
		var h0: int = c._hh[j]
		var hid0: int = c.hh.hid[h0]
		var hid2: int = c.new_household_for(j, dest, lvl, day)
		var h2: int = int(c.hh.index_of_hid[hid2])
		c.clear_leave_fail(c.hh.member(h2, 0))
		var hb := int(c.hh.index_of_hid.get(hid0, -1))
		if hb >= 0:
			_reprofile(c, hb, level_of(int(c.hh.prof[hb])))
		leaves += 1
		total_leaves += 1
		_emit_formed(c, hid2, dest, hid0, "decohabitation")
	if failed <= 0:
		return
	# Échec : il reste chez ses parents ; après LEAVE_FAILS échecs, il peut quitter la ville.
	i = int(c._pid_idx.get(pid, -1))
	if i < 0:
		return
	var f: int = c.leave_failed(i)
	if f < LEAVE_FAILS:
		return
	var kl := _draw(failed, LEAVE_CITY_P, _rng_f)
	if kl <= 0:
		return
	var j: int = c.split(i, kl)
	var bld: int = c._home[j]
	var hid1: int = c.hh.hid[c._hh[j]]
	var gone: int = c.leave_person(j)
	young_gone += gone
	total_young_gone += gone
	_emit_gone(gone, hid1, bld, "decohabitation")


## Mise en couple (ou recomposition) de « k » copies de l'adulte seul « pid » (§C.6, D-23 A,
## D-25 A, D-26 A).
func _form_couple(c, pid: int, k: int, day: int) -> void:
	for _c in mini(k, COPIES_MAX):
		var i: int = int(c._pid_idx.get(pid, -1))
		if i < 0 or int(c._age[i]) == 0 or _adults_in(c, c._hh[i]) != 1:
			return
		var a: int = c.age_years(i, day)
		var sx: int = c._sex[i]
		var want := sx if _rng_f.randf() < CitizensRef.SAME_SEX_SHARE else 1 - sx
		var hA: int = c._hh[i]
		var nA: int = c.hh.size[hA]
		# Partenaire : un adulte seul du sexe voulu, à COUPLE_GAP ans au plus (D-23 A).
		var pb := -1
		if force_partner.has(pid):
			pb = int(force_partner[pid])
		else:
			for _t in PARTNER_TRIES:
				var hb: int = _rng_f.randi() % c.hh.n
				if hb == hA or nA + int(c.hh.size[hb]) > MAX_MEM:
					continue
				var only := -1
				var adults := 0
				for m in c.hh.size[hb]:
					var j: int = c.hh.member(hb, m)
					if int(c._age[j]) != 0:
						adults += 1
						only = j
				if adults != 1 or int(c._sex[only]) != want:
					continue
				var ab: int = c.age_years(only, day)
				if ab < ADULT_AGE or absi(ab - a) > CitizensRef.COUPLE_GAP:
					continue
				pb = int(c._pid[only])
				break
		if pb < 0 and _rng_f.randf() >= PARTNER_OUTSIDE_P:
			continue
		var j := _one_copy(c, pid)
		if j < 0:
			return
		if pb >= 0:
			var jpid: int = c._pid[j]   # la copie détachée a son propre pid
			var jb := _one_copy(c, pb)
			if jb < 0:
				continue
			j = int(c._pid_idx.get(jpid, -1))
			_join(c, j, jb, day)
		else:
			_join_outside(c, j, want, a, day)


## Les ménages des personnes i et ib (poids 1) s'unissent (§C.6, §C.8) : dans le logement du
## plus grand ménage s'il a la place, sinon dans celui de l'autre, sinon dans un logement
## abordable trouvé pour tous ; sinon rien cette année (D-25 A).
func _join(c, i: int, ib: int, day: int) -> void:
	var hidA: int = c.hh.hid[c._hh[i]]
	var hidB: int = c.hh.hid[c._hh[ib]]
	if hidA == hidB:
		return
	var hA: int = c._hh[i]
	var hB: int = c._hh[ib]
	var nA: int = c.hh.size[hA]
	var nB: int = c.hh.size[hB]
	if nA + nB > MAX_MEM or _adults_in(c, hA) != 1 or _adults_in(c, hB) != 1:
		return   # trop grand, ou l'un des deux n'est plus seul (choisi plus tôt dans la journée)
	# Hôte : le ménage le plus grand (à égalité, celui de la personne tirée).
	var host := hidA if nA >= nB else hidB
	var guest := hidB if host == hidA else hidA
	var hh = c.hh
	var h_host: int = hh.index_of_hid[host]
	var h_guest: int = hh.index_of_hid[guest]
	var n_host: int = hh.size[h_host]
	var n_guest: int = hh.size[h_guest]
	var lvl := level_of(int(hh.prof[h_host]))
	if int(hh.prof[h_host]) > 3 and int(hh.prof[h_guest]) <= 3:
		lvl = int(hh.prof[h_guest])
	# I-04-01 (D-95 A) : le ménage qui accueille doit avoir un logement assez grand (seuil de
	# surpeuplement de son type), sinon l'autre, sinon un logement pour le couple.
	if not c.unit_room(h_host, n_guest):
		if c.unit_room(h_guest, n_host):
			var t := host
			host = guest
			guest = t
		else:
			var inc: float = float(hh.income[h_host]) + float(hh.income[h_guest])
			var dest := _home_for(c, n_host + n_guest, lvl, int(hh.home[h_host]), inc)
			if dest < 0:
				return   # D-25 A : pas de logement assez grand, pas de couple cette année
			c.relocate(h_host, dest, n_host + n_guest)
	# Un ménage avec agents uni à un ménage sans agents passe sans agents (§E.2).
	h_host = hh.index_of_hid[host]
	h_guest = hh.index_of_hid[guest]
	if c.hh_has_agents(h_host) != c.hh_has_agents(h_guest):
		c.demote_household(h_host if c.hh_has_agents(h_host) else h_guest)
	h_guest = hh.index_of_hid[guest]
	while hh.index_of_hid.has(guest):
		h_guest = hh.index_of_hid[guest]
		h_host = hh.index_of_hid[host]
		c.move_person(hh.member(h_guest, 0), h_host)
	h_host = hh.index_of_hid[host]
	_reprofile(c, h_host, lvl)   # I-04-01 : le bail du logement ne change pas (loyer fixé à l'entrée)
	couples += 1
	total_couples += 1
	_emit_formed(c, host, int(hh.home[h_host]), guest, "recomposition" if hh.size[h_host] > _adults_in(c, h_host) else "couple")


## Partenaire venu de l'extérieur pour la personne i (poids 1) : place dans le logement, sinon
## un logement abordable pour le ménage agrandi ; sinon rien cette année (D-25 A).
func _join_outside(c, i: int, sex: int, a: int, day: int) -> void:
	var hh = c.hh
	var h: int = c._hh[i]
	var hid: int = hh.hid[h]
	if hh.size[h] + 1 > MAX_MEM or _adults_in(c, h) != 1:
		return
	if not c.unit_room(h, 1):   # I-04-01 (D-95 A)
		var lvl := level_of(int(hh.prof[h]))
		var dest := _home_for(c, int(hh.size[h]) + 1, lvl, int(hh.home[h]), float(hh.income[h]) + CitizensRef.HouseholdsScript.AID_UNEMP)
		if dest < 0:
			return
		c.relocate(h, dest, int(hh.size[h]) + 1)
	h = hh.index_of_hid[hid]
	var ab := clampi(a + _rng_f.randi_range(-CitizensRef.COUPLE_GAP, CitizensRef.COUPLE_GAP), ADULT_AGE, RETIRE_AGE - 1)
	var birth := day - ab * CitizensRef.DEMO_YEAR_DAYS - _rng_f.randi_range(0, CitizensRef.DEMO_YEAR_DAYS - 1)
	var start := clampf(_rng_f.randfn(7.9, 0.6), 5.5, 10.5)
	c.add_partner(h, sex, birth, start)
	h = hh.index_of_hid[hid]
	_reprofile(c, h, level_of(int(hh.prof[h])))
	outside += 1
	total_outside += 1
	couples += 1
	total_couples += 1
	# D-14 A : une personne de plus, comme une naissance (plafonnée par les logements).
	var dem := float(game._settle_demand)
	game._settle_demand = maxf(dem, minf(dem + 1.0, float(game._housing)))
	_emit_formed(c, hid, int(hh.home[h]), -1, "recomposition" if hh.size[h] > _adults_in(c, h) else "couple")


## Séparation de « k » copies du couple (pid1, pid2) (§C.6) : l'un des deux, tiré au hasard,
## part avec un ménage d'une personne ; les enfants restent. Sans logement, il quitte la ville.
func _separate(c, pid1: int, pid2: int, k: int, day: int) -> void:
	var who := pid1 if _rng_f.randf() < 0.5 else pid2
	for _c in mini(k, COPIES_MAX):
		var i: int = int(c._pid_idx.get(who, -1))
		if i < 0 or _adults_in(c, c._hh[i]) < 2:
			return
		var h: int = c._hh[i]
		var lvl := level_of(int(c.hh.prof[h]))
		var inc := adult_income(lvl, int(c._job[i]) == 1)
		var dest := _home_for(c, 1, lvl, int(c.hh.home[h]), inc)
		var j := _one_copy(c, who)
		if j < 0:
			return
		var h0: int = c._hh[j]
		var hid0: int = c.hh.hid[h0]
		if dest >= 0:
			var hid2: int = c.new_household_for(j, dest, lvl, day)
			var hb := int(c.hh.index_of_hid.get(hid0, -1))
			if hb >= 0:
				_reprofile(c, hb, lvl)
			separations += 1
			total_separations += 1
			if game._ev:
				game._ev.emit_record({"kind": "menage_separe", "src": "demography", "ids": {"hid": hid0, "new": hid2, "bld": dest},
					"vals": {"n": 1, "weight": 1}})
		else:
			var bld: int = c._home[j]
			var gone: int = c.leave_person(j)
			var hb := int(c.hh.index_of_hid.get(hid0, -1))
			if hb >= 0:
				_reprofile(c, hb, lvl)
			separations += 1
			total_separations += 1
			sep_gone += gone
			total_sep_gone += gone
			_emit_gone(gone, hid0, bld, "separation")


func _has_room(c, bld: int, n: int) -> bool:
	var b = game._bld.get(bld)
	return b != null and c.home_count(bld) + n <= c._capacity(b)


func _emit_formed(c, hid: int, bld: int, parent: int, motif: String) -> void:
	if game._ev:
		game._ev.emit_record({"kind": "menage_forme", "src": "demography", "ids": {"hid": hid, "bld": bld, "parent": parent},
			"vals": {"n": 1, "motif": motif, "weight": 1}})


## Départ de la ville faute de logement (décohabitation ou séparation) : retiré de la demande,
## comme les autres départs (D-14 A).
func _emit_gone(n: int, hid: int, bld: int, motif: String) -> void:
	game._settle_demand = maxf(0.0, float(game._settle_demand) - float(n))
	if game._ev:
		game._ev.emit_record({"kind": "depart", "src": "demography", "ids": {"hid": hid, "bld": bld},
			"vals": {"n": 1, "personnes": n, "motif": motif}})


## Naissance dans le ménage h (§C.3), copies pondérées comprises.
func _maybe_birth(c, h: int, day: int, p: float = -1.0) -> void:
	var hh = c.hh
	if int(hh.size[h]) >= hh.MAX_MEM:
		return
	var hid := int(hh.hid[h])
	if force_birth.has(hid):
		p = float(force_birth[hid])
	elif p < 0.0:
		p = birth_probability(c, h, day)
	if p <= 0.0:
		return
	var w := int(hh.weight[h])
	var k := _draw(w, p)
	if k <= 0:
		return
	# Place dans le logement (§C.8) : sinon, pas de naissance (f_place = 0). I-04-01 (D-95 A) :
	# seuil de surpeuplement du type de logement du ménage (05_03 §I).
	var home: int = hh.home[h]
	var b = game._bld.get(home)
	if b == null or not c.unit_room(h, 1):
		return
	var i0: int = hh.member(h, 0)
	var j: int = c.split(i0, k)
	var h2: int = c._hh[j]
	var sex := 0 if _rng.randf() < GIRL_SHARE else 1
	var start := clampf(_rng.randfn(8.1, 0.6), 5.5, 10.5)
	var i: int = c.born(h2, sex, day, start)
	births += k
	total_births += k
	# D-14 A : plafonnée par les logements, comme le flux d'attractivité (city_life).
	var dem := float(game._settle_demand)
	game._settle_demand = maxf(dem, minf(dem + float(k), float(game._housing)))
	if game._ev:
		game._ev.emit_record({"kind": "naissance", "src": "demography", "ids": {"pid": int(c._pid[i]), "hid": int(hh.hid[h2]), "bld": home},
			"vals": {"n": k, "weight": k}})


## Probabilité annuelle de naissance du ménage h (§C.3), hors place dans le logement.
func birth_probability(c, h: int, day: int) -> float:
	var hh = c.hh
	var kids := 0
	var a1 := -1
	var s1 := 0
	var a2 := -1
	var s2 := 0
	for k in hh.size[h]:
		var i: int = hh.member(h, k)
		var a: int = c.age_years(i, day)
		var sx := int(c._sex[i])
		if a < CitizensRef.ADULT_AGE:
			kids += 1
		elif a > a1:
			a2 = a1
			s2 = s1
			a1 = a
			s1 = sx
		elif a > a2:
			a2 = a
			s2 = sx
	return birth_p(a1, s1, a2, s2, kids, hh.effort(h) > hh.EFFORT_HIGH)


## §C.3 : « a1, s1 » l'adulte le plus âgé du ménage, « a2, s2 » le suivant (−1 : aucun),
## « kids » les mineurs. Le couple est le plus âgé et le suivant s'il a COUPLE_GAP ans de
## moins au plus (un enfant devenu adulte a au moins 18 ans de moins que ses parents) ; la
## mère est la plus jeune femme du couple.
static func birth_p(a1: int, s1: int, a2: int, s2: int, kids: int, high_effort: bool) -> float:
	if a1 < 0 or kids >= F_ENFANTS.size():
		return 0.0
	var mother := a1 if s1 == 0 else -1
	var fc := F_MERE_SEULE if s1 == 0 else 0.0
	if a2 >= 0 and a1 - a2 <= CitizensRef.COUPLE_GAP:
		var f := int(s1 == 0) + int(s2 == 0)
		fc = F_COUPLE_FH if f == 1 else (F_COUPLE_FF if f == 2 else 0.0)
		if s2 == 0:
			mother = a2   # a2 ≤ a1 : la plus jeune femme du couple
	if fc <= 0.0 or mother < MOTHER_AGE[0] or mother > MOTHER_AGE[1]:
		return 0.0
	return BIRTH_BASE * fc * f_age(mother) * float(F_ENFANTS[kids]) * (F_REVENU if high_effort else 1.0)


## k ~ Binomiale(w, p) ; loi de Poisson au-delà de POISSON_FROM copies (§E.2).
func _draw(w: int, p: float, rng: RandomNumberGenerator = null) -> int:
	var r := rng if rng != null else _rng
	if p <= 0.0 or w <= 0:
		return 0
	if p >= 1.0:
		return w
	if w <= POISSON_FROM:
		var k := 0
		for _j in w:
			if r.randf() < p:
				k += 1
		return k
	var lam := float(w) * p
	var n := 0
	if lam > 30.0:
		n = int(round(r.randfn(lam, sqrt(lam))))
	else:
		var lim := exp(-lam)
		var prod := r.randf()
		while prod > lim:
			n += 1
			prod *= r.randf()
	return clampi(n, 0, w)


# --- Décès liés aux incidents (§C.4 bis, D-16 A) ------------------------------------------

func difficulty() -> int:
	if game._ui == null:
		return DIFFICULTY_DEFAULT
	return clampi(int(game._ui._opt("deces_incidents", DIFFICULTY_DEFAULT)), 0, DIFFICULTY.size() - 1)


## Décès lié à un incident encore permis aujourd'hui (grâce, plafond quotidien, réglage) ?
func _inc_allowed(day: int, c) -> bool:
	if DIFFICULTY[difficulty()] <= 0.0:
		return false
	if c.total() < INC_GRACE_POP or day < INC_GRACE_DAYS:
		return false
	if inc_day != day:
		inc_day = day
		inc_today = 0
	return inc_today < _inc_cap(c)


func _inc_cap(c) -> int:
	return maxi(1, int(floor(float(c.total()) * INC_DAILY_CAP)))


## Part du risque entre le délai sans risque et le délai de risque maximal (§C.4 bis).
static func ramp(delay: float, d_ok: float, d_max: float) -> float:
	return clampf((delay - d_ok) / maxf(1.0, d_max - d_ok), 0.0, 1.0)


## Incendie dont les pompiers sont arrivés en « delay » secondes (dispatch._fire_result), ou
## bâtiment détruit sans eux (delay = d_max). Occupants exposés : agents présents au logement,
## au travail ou à l'école ; personnes sans agent du logement en espérance (PRESENT_SHARE).
## Lecture de §C.4 bis retenue : le risque tire des victimes (P_MAX × part du retard) ;
## chacune meurt selon le réglage (× 0, × 0,5, × 1), dans les plafonds (3 par incendie,
## plafond quotidien, période de grâce) ; sinon elle devient blessée grave. Renvoie le nombre
## de décès.
func fire_victims(bld: int, delay: float, d_ok: float, d_max: float) -> int:
	var c = game._citizens
	var b = game._bld.get(bld)
	if c == null or b == null:
		return 0
	var r := ramp(delay, d_ok, d_max)
	if r <= 0.0:
		return 0
	var day: int = c.today()
	var pv: float = FIRE_P * r
	var diff: float = DIFFICULTY[difficulty()]
	var res: bool = int(b.kind) == game.Z_RES
	var exposed := []   # pid
	for i in c.n_pers:
		if res and int(c._home[i]) == bld:
			if i >= c.count or int(c._state[i]) == c.HOME:
				exposed.append(int(c._pid[i]))
		elif not res and i < c.count and int(c._work[i]) == bld and int(c._state[i]) == c.WORK:
			exposed.append(int(c._pid[i]))
	var dead := 0
	var hurt := 0
	for pid in exposed:
		var i: int = int(c._pid_idx.get(pid, -1))
		if i < 0:
			continue
		var w: int = c._w(i)
		var present := w if i < c.count else _draw(w, PRESENT_SHARE, _rng_inc)
		var kv := _draw(present, pv, _rng_inc)   # victimes tirées
		if kv <= 0:
			continue
		var kd := _draw(kv, diff, _rng_inc)      # dont décès selon le réglage
		kd = mini(kd, FIRE_VICTIMS_MAX - dead)
		if kd > 0 and _inc_allowed(day, c):
			kd = mini(kd, _inc_cap(c) - inc_today)
		else:
			kd = 0
		var kh := kv - kd
		if kd > 0:
			inc_today += kd
			dead += _kill(c, i, kd, c.age_years(i, day), "incendie", int(delay))
			i = int(c._pid_idx.get(pid, -1))
		if kh > 0 and i >= 0:
			_hurt(c, i, kh, day)
			hurt += kh
	if dead + hurt > 0:
		b.sat = maxf(0.0, float(b.sat) - 0.1)   # une fois par incendie (le malaise passe par dispatch._grave)
	if dead > 0:
		game._log_event("Incendie (%d, %d) : pompiers %s, %d victime%s" % [b.x, b.z, "absents" if delay >= d_max else "arrivés en %d s" % int(delay),
			dead, "s" if dead > 1 else ""], "deces_incident")
	return dead


## Malaise dont l'ambulance est arrivée en « delay » secondes (dispatch._med_result, au-delà
## du délai d'hospitalisation), ou n'est pas venue (delay = d_max) : un habitant du logement,
## tiré au hasard, exposé. Il meurt avec P_MAX × part du retard × réglage, dans les plafonds ;
## sinon il devient blessé grave. Renvoie 1 s'il meurt, 0 sinon.
func malaise_victim(bld: int, delay: float, d_ok: float, d_max: float, pid: int = -1, cause: int = -1) -> int:
	var c = game._citizens
	var b = game._bld.get(bld)
	if c == null or b == null:
		return 0
	var day: int = c.today()
	# I-05-03 : malaise issu d'une attente de soins : la personne est connue.
	var i: int = int(c._pid_idx.get(pid, -1)) if pid >= 0 else -1
	if i < 0:
		var cand := []
		var tot := 0
		for j in c.n_pers:
			if int(c._home[j]) == bld:
				cand.append(j)
				tot += c._w(j)
		if tot <= 0:
			return 0
		var x := _rng_inc.randi() % tot
		for j in cand:
			x -= c._w(j)
			if x < 0:
				i = j
				break
	var a: int = c.age_years(i, day)
	var pm := MED_P_OLD if a > MED_OLD_AGE else MED_P
	var pd: float = pm * ramp(delay, d_ok, d_max) * float(DIFFICULTY[difficulty()])
	if pd > 0.0 and _rng_inc.randf() < pd and _inc_allowed(day, c):
		inc_today += 1
		_kill(c, i, 1, a, "malaise", int(delay), cause)
		game._log_event("Malaise (%d, %d) : ambulance %s, la personne est décédée" % [b.x, b.z,
			"absente" if delay >= d_max else "arrivée en %d s" % int(delay)], "deces_incident")
		return 1
	_hurt(c, i, 1, day)
	return 0


## k copies de la personne i deviennent blessées graves pendant HURT_YEARS année(s) de vie.
func _hurt(c, i: int, k: int, day: int) -> void:
	var j: int = c.split(i, k)
	c.set_hurt(j, day + HURT_YEARS * CitizensRef.DEMO_YEAR_DAYS)
	hurt_n += k


# --- Indicateurs (§F.3) et sauvegarde (§L) ----------------------------------------------

## Dernière année de vie complète : {naissances, décès, incidents, population, natalité et
## mortalité en ‰}. Vide tant qu'aucune année n'est finie.
func last_year() -> Dictionary:
	if history.is_empty():
		return {}
	var e: Array = history[history.size() - 1]
	var pop := maxf(1.0, float(e[4]))
	return {"year": int(e[0]), "births": int(e[1]), "deaths": int(e[2]), "inc": int(e[3]), "pop": int(e[4]),
		"natalite": 1000.0 * float(e[1]) / pop, "mortalite": 1000.0 * float(e[2]) / pop}


func save_data() -> Dictionary:
	return {"year": year, "births": births, "deaths": deaths, "inc": inc_deaths, "placed": placed, "passages": passages,
		"hurt": hurt_n, "pop_start": pop_start, "history": history.duplicate(true), "inc_day": inc_day, "inc_today": inc_today,
		"tb": total_births, "td": total_deaths, "ti": total_inc_deaths, "done_day": done_day,
		"menages": [couples, leaves, separations, young_gone, sep_gone, outside,
			total_couples, total_leaves, total_separations, total_young_gone, total_sep_gone, total_outside,
			unemp_gone, unemp_hh, unemp_capped, total_unemp_gone, total_unemp_hh, total_unemp_capped]}


func load_data(d: Dictionary) -> void:
	reset()
	if d.is_empty():
		return
	year = int(d.get("year", -1))
	births = int(d.get("births", 0))
	deaths = int(d.get("deaths", 0))
	inc_deaths = int(d.get("inc", 0))
	placed = int(d.get("placed", 0))
	passages = int(d.get("passages", 0))
	hurt_n = int(d.get("hurt", 0))
	pop_start = int(d.get("pop_start", 0))
	inc_day = int(d.get("inc_day", -1))
	inc_today = int(d.get("inc_today", 0))
	done_day = int(d.get("done_day", -1))
	total_births = int(d.get("tb", 0))
	total_deaths = int(d.get("td", 0))
	total_inc_deaths = int(d.get("ti", 0))
	var mn = d.get("menages", [])   # I-02-04 ; absent des sauvegardes plus anciennes
	if mn is Array and mn.size() >= 12:
		couples = int(mn[0])
		leaves = int(mn[1])
		separations = int(mn[2])
		young_gone = int(mn[3])
		sep_gone = int(mn[4])
		outside = int(mn[5])
		total_couples = int(mn[6])
		total_leaves = int(mn[7])
		total_separations = int(mn[8])
		total_young_gone = int(mn[9])
		total_sep_gone = int(mn[10])
		total_outside = int(mn[11])
	if mn is Array and mn.size() >= 18:   # I-02-05
		unemp_gone = int(mn[12])
		unemp_hh = int(mn[13])
		unemp_capped = int(mn[14])
		total_unemp_gone = int(mn[15])
		total_unemp_hh = int(mn[16])
		total_unemp_capped = int(mn[17])
	var hist = d.get("history", [])
	if hist is Array:
		for e in hist:
			if e is Array and e.size() >= 5:
				history.append([int(e[0]), int(e[1]), int(e[2]), int(e[3]), int(e[4])])
