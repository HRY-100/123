extends RefCounted
## Ménages (phase 1, autorisée par le propriétaire le 4 décembre 2026).
##
## Un ménage regroupe 1 à MAX_MEM agents individuels (citizens.gd) qui partagent un logement.
## Il a un profil (modeste, intermédiaire, aisé, étudiant, retraité, monoparental) et un
## revenu mensuel recalculé une fois par jour de jeu :
##   salaires des actifs employés + pensions des seniors + aides (chômage, enfants,
##   revenu minimum si le ménage n'a aucune autre ressource).
## Les montants sont des paramètres de conception réglables, pas des données réelles.
##
## Stockage en tableaux compacts (un indice par ménage, retrait par échange avec le dernier),
## pour tenir 4 000 à 5 000 ménages sans coût par image.

const MAX_MEM := 6
## Profils : nom, part des nouveaux ménages, compositions possibles [actifs, enfants,
## seniors], salaire mensuel d'un actif employé (€).
const PROFILES := [
	{"name": "Modeste", "w": 0.30, "comp": [[1, 0, 0], [2, 0, 0], [2, 1, 0], [2, 2, 0]], "wage": 1450.0},
	{"name": "Intermédiaire", "w": 0.28, "comp": [[1, 0, 0], [2, 0, 0], [2, 1, 0], [2, 2, 0]], "wage": 2300.0},
	{"name": "Aisé", "w": 0.10, "comp": [[1, 0, 0], [2, 0, 0], [2, 2, 0]], "wage": 4200.0},
	{"name": "Étudiant", "w": 0.09, "comp": [[1, 0, 0], [2, 0, 0]], "wage": 750.0},
	{"name": "Retraité", "w": 0.15, "comp": [[0, 0, 1], [0, 0, 2]], "wage": 0.0},
	{"name": "Monoparental", "w": 0.08, "comp": [[1, 1, 0], [1, 2, 0]], "wage": 1550.0},
]
const PENSION := 1350.0          # par senior
const AID_UNEMP := 950.0         # par actif sans emploi
const AID_CHILD := 140.0         # par enfant, ménages modestes et monoparentaux
const AID_MIN := 600.0           # plancher : revenu minimum d'un ménage
const UNEMP_DAYS := 720          # I-05-04 (05_04 §C.6) : AID_UNEMP pendant 24 mois de jeu (30 jours), puis plancher
const CHILD_CEIL_UC := 1400.0    # I-05-04 : AID_CHILD si revenu par unité de consommation < 1 400 €
const LOW_INCOME := 1200.0       # seuil « revenu faible » affiché dans Gestion
# Loyers (phase 2) : loyer mensuel d'un ménage =
#   RENT_BASE × taille (0,7 + 0,15 par personne) × quartier (0,6 + 0,9 × valeur foncière)
#   × génération du bâtiment (GEN_RENT) × 0,5 en logement social.
const RENT_BASE := 850.0      # I-04-01 (D-93 A) puis I-04-03 (D-114 A) : effort médian vers 20 à 21 % (sondes i0401, i0403 ; 1100 avant L4, 905 en I-04-01)
const SOCIAL_RENT := 0.5
const SOCIAL_PROFILES := [0, 3, 4, 5]   # modeste, étudiant, retraité, monoparental
const EFFORT_HIGH := 0.33        # taux d'effort jugé excessif
const EFFORT_MOVE := 0.40        # au-delà, le ménage cherche moins cher
const EFFORT_LEAVE := 0.60       # au-delà, sans logement abordable, il quitte la ville
# I-03-04 (05_02 §C.5) [PI] : dépenses mensuelles d'un ménage (par copie d'un ménage pondéré).
# Unités de consommation (échelle de l'OCDE modifiée) : 1 pour le premier adulte, 0,5 par autre
# personne de 14 ans ou plus, 0,3 par enfant de moins de 14 ans.
const FOOD_UC := 250.0           # alimentation : max(250 € × UC × prix, 14 % du revenu)
const FOOD_SHARE := 0.14
const ENERGY_UC := 60.0          # énergie : 60 € × UC
const TRANSPORT := [15.0, 180.0, 40.0, 15.0, 180.0]   # par personne qui se déplace, selon le mode (citizens.MODE_NAMES)
const TRANSPORT_NO_AGENT := 100.0   # D-78 A : personne sans agent (sans mode de transport suivi)
const HEALTH := 25.0             # santé : 25 € par personne, × 2 après 75 ans
const EDU := 20.0                # éducation : 20 € par élève
const LEISURE_SHARE := 0.35      # loisirs et biens : 35 % du reste à vivre
const ARREARS_THREAT := 2        # dette > 2 mois de loyer : budget menacé
# I-04-01 (05_03 §C.1, §C.5) [PI] : logements regroupés par (bâtiment, type), interchangeables.
# Types : 0 studio (T1), 1 T2–T3, 2 T4–T5. Au-delà de UNIT_CAP personnes, le logement est
# surpeuplé ; c'est aussi la capacité en personnes d'un logement.
const UNIT_CAP := [2, 4, 6]
const UNIT_NAMES := ["T1", "T2–T3", "T4–T5"]
const UNIT_SIZE := [1.5, 3.0, 5.0]      # D-93 A : taille de référence du loyer de marché
const UNIT_SHARE := [[0.30, 0.50, 0.20], [0.25, 0.50, 0.25], [0.20, 0.45, 0.35]]   # par génération
const PERSONS_PER_CELL := 6             # capacité d'avant L4 (personnes par étage et par case)
const LEASE_STEP := 0.03                # révision mensuelle du bail : 3 % au plus
const LEASE_STEP_SOCIAL := 0.01         # logement social : 1 % au plus

# I-04-02 (05_03 §C.7, §C.8) : aide au logement et parcours de précarité [PI].
const HS_NORMAL := 0
const HS_DIFF := 1          # Difficulté : effort > 0,33 ou dette
const HS_IMPAYE := 2        # loyer non payé (épargne épuisée)
const HS_PROC := 3          # procédure d'expulsion (arriérés ≥ 3 mois de loyer)
const HS_EXPULSE := 4       # état de passage, le jour de l'expulsion (relogé, hébergé ou à la rue)
const HS_HEBERGE := 5       # en foyer (lodge 0) ou chez un tiers (lodge 1) : sans logement à soi
const HS_RUE := 6
const HS_NAMES := ["Normal", "Difficulté", "Impayé", "Procédure", "Expulsé", "Hébergé", "Rue"]
const PROC_ARREARS := 3     # arriérés (mois de loyer) qui ouvrent la procédure
const PROC_DAYS := 30       # D-100 A : « 1 mois de jeu » de procédure = 30 jours
const HOST_PROB := 0.4      # hébergé par un tiers si un ménage de la ville a de la place
const HOST_DAYS := 3        # fin d'hébergement chez un tiers après 1 an démographique (3 jours)
const STREET_LEAVE := 0.2   # départ de la ville depuis la rue : 0,2 par an démographique
const AID_CEIL_UC := 1400.0 # aide au logement : revenu par UC sous ce plafond
const AID_SHARE := 0.25     # aide = loyer − 0,25 × revenu…
const AID_MAX := 0.6        # … au plus 60 % du loyer

# I-04-03 (05_03 §C.6) : choix du logement [PI].
const PLAFOND_SOCIAL := 1600.0   # logement social : revenu par UC sous ce plafond (remplace SOCIAL_PROFILES)
const SC_RENT := -2.0            # score : − 2,0 × loyer ÷ revenu
const SC_QUAL := 1.0             # + 1,0 × qualité
const SC_TRIP := -1.0            # − 1,0 × trajet moyen des actifs ÷ 60 min
const SC_SCHOOL := 0.6           # + 0,6 × couverture scolaire (si enfants)
const SC_SAFE := 0.6             # + 0,6 × (1 − criminalité)
const SC_CALM := 0.4             # + 0,4 × (1 − nuisances)
const SC_HOOD := 0.3             # + 0,3 × même quartier qu'avant
const LOGIT_T := 0.25            # D-109 A : choix au hasard pondéré par exp(score ÷ 0,25)
const INSALUBRE_HP := 40.0       # motif de départ : hp < 40, ou ni eau ni électricité
const MAX_TRIP_MOVE := 60.0      # motif : trajet d'un actif > 60 min
const QUALITY_MOVE := 0.05       # motif : meilleure qualité à loyer comparable, 0,05 par an
const QUALITY_GAP := 0.2         # écart de qualité « important »

var n := 0                                 # nombre de ménages
var registry = null                        # registre des identifiants (citizens.setup) ; sans lui, hid = -1
var hid := PackedInt32Array()              # identifiant stable du ménage (I-01-04), jamais réutilisé
var index_of_hid := {}                     # hid → indice actuel, tenu à jour par add et remove
var home := PackedInt32Array()             # id du bâtiment
var prof := PackedByteArray()              # profil (indice dans PROFILES)
var size := PackedByteArray()              # nombre de membres
var mem := PackedInt32Array()              # membres : MAX_MEM indices d'agents par ménage
var income := PackedFloat32Array()         # revenu mensuel (€), recalculé chaque jour
var rent := PackedFloat32Array()           # loyer mensuel (€), recalculé chaque jour
var weight := PackedInt32Array()           # I-02-02 : ménages réels identiques représentés (≥ 1)
var formed := PackedInt32Array()           # I-02-02 : jour de formation du ménage (−1 : inconnu)
# I-03-04 (05_02 §C.5, §D) : épargne, dette (€, par copie), mois de loyer dus ; sauvegardés.
var savings := PackedFloat32Array()
var debt := PackedFloat32Array()
var arrears := PackedByteArray()
# I-04-01 (05_03 §D) : type du logement occupé (chaque copie d'un ménage pondéré occupe un
# logement de ce type) et jour de signature du bail. « rent » est le loyer du bail (lease_rent).
var unit := PackedByteArray()
var lease_day := PackedInt32Array()
# I-04-02 : état du parcours (HS_*), jour d'entrée dans l'état, hébergement (0 foyer, 1 tiers),
# aide au logement du mois (€, recalculée chaque jour avec le revenu et le loyer : 05_03 §C.7).
var hstate := PackedByteArray()
var state_since := PackedInt32Array()
var lodge := PackedByteArray()
var aid_h := PackedFloat32Array()
var housing_aid_m := 0.0                   # aides au logement, € par mois, Σ poids
var housing_aid_n := 0                     # ménages aidés (Σ poids)
var by_state := [0, 0, 0, 0, 0, 0, 0]      # ménages par état (Σ poids)
var people_state := [0, 0, 0, 0, 0, 0, 0]  # personnes par état (Σ taille × poids)
# Dépenses mensuelles du dernier calcul (recalculées, non sauvegardées) : alimentation,
# loisirs et biens, autres dépenses obligatoires hors loyer (énergie, transport, santé,
# éducation), et reste à vivre.
var food_m := PackedFloat32Array()
var leis_m := PackedFloat32Array()
var fixed_m := PackedFloat32Array()
var rest_m := PackedFloat32Array()
var spend_q_food := PackedFloat32Array()   # par quartier : Σ alimentation × poids (€ par mois)
var spend_q_leis := PackedFloat32Array()   # par quartier : Σ loisirs × poids
var aids_m := 0.0                          # aides versées (chômage, enfants, plancher), € par mois, Σ poids
## I-05-04 : programmes nationaux (hors caisse municipale), € par mois et bénéficiaires (Σ poids).
var prog_m := {"PENSION": 0.0, "AID_UNEMP": 0.0, "AID_CHILD": 0.0, "AID_MIN": 0.0}
var prog_n := {"PENSION": 0, "AID_UNEMP": 0, "AID_CHILD": 0, "AID_MIN": 0}
var unemp_expired := 0                     # actifs sans emploi depuis plus de 24 mois (Σ poids)
var in_debt_share := 0.0                   # part des ménages (pondérée) avec une dette
var threatened_share := 0.0                # part des ménages au budget menacé
var median_rest_uc := 0.0                  # reste à vivre médian par UC (indicateur §M)

# Statistiques du dernier calcul (Gestion > Logement et social)
var by_prof_hh := [0, 0, 0, 0, 0, 0]
var by_prof_people := [0, 0, 0, 0, 0, 0]
var median_income := 0.0
var mean_income := 0.0
var low_income_share := 0.0
var income_per_person := 0.0               # revenu moyen par personne (pondéré)
var median_rent := 0.0
var median_effort := 0.0                   # taux d'effort médian (loyer / revenu)
var high_effort_share := 0.0               # part des ménages au-delà de EFFORT_HIGH
var social_households := 0
var social_subsidy := 0.0                  # coût mensuel du logement social pour la ville
var _w_total := 0.0


func _init() -> void:
	for p in PROFILES:
		_w_total += float(p.w)


func reset() -> void:
	n = 0
	index_of_hid.clear()


func pick_profile(rng: RandomNumberGenerator) -> int:
	var r := rng.randf() * _w_total
	for p in PROFILES.size():
		r -= float(PROFILES[p].w)
		if r <= 0.0:
			return p
	return 0


func pick_comp(p: int, rng: RandomNumberGenerator) -> Array:
	var c: Array = PROFILES[p].comp
	return c[rng.randi() % c.size()]


## « h_id » : identifiant lu dans une sauvegarde (format 11) ; −1 : nouvel identifiant.
## I-02-02 : « w » poids (ménages identiques représentés), « day » jour de formation.
## I-02-04c (D-41 A) : « tier » ≥ 0, le nouvel identifiant est pris tel que hid mod « tiers »
## = « tier » (même jour de traitement démographique que le ménage d'origine) ; les numéros
## sautés ne servent à personne.
func add(h_home: int, p: int, h_id: int = -1, w: int = 1, day: int = -1, tier: int = -1, tiers: int = 1) -> int:
	if home.size() <= n:
		var cap := maxi(256, home.size() * 2)
		home.resize(cap)
		weight.resize(cap)
		formed.resize(cap)
		hid.resize(cap)
		prof.resize(cap)
		size.resize(cap)
		income.resize(cap)
		rent.resize(cap)
		savings.resize(cap)
		debt.resize(cap)
		arrears.resize(cap)
		unit.resize(cap)
		lease_day.resize(cap)
		hstate.resize(cap)
		state_since.resize(cap)
		lodge.resize(cap)
		aid_h.resize(cap)
		food_m.resize(cap)
		leis_m.resize(cap)
		fixed_m.resize(cap)
		rest_m.resize(cap)
		mem.resize(cap * MAX_MEM)
	var h := n
	n += 1
	if h_id > 0:
		hid[h] = h_id
	else:
		hid[h] = registry.new_id("hid") if registry else -1
		var essais := 0
		while tier >= 0 and registry and posmod(hid[h], tiers) != tier and essais < tiers:
			hid[h] = registry.new_id("hid")
			essais += 1
	if hid[h] > 0:
		index_of_hid[hid[h]] = h
	home[h] = h_home
	prof[h] = p
	size[h] = 0
	income[h] = 0.0
	rent[h] = 0.0
	savings[h] = 0.0
	debt[h] = 0.0
	arrears[h] = 0
	unit[h] = 0
	lease_day[h] = -1
	hstate[h] = HS_NORMAL
	state_since[h] = day
	lodge[h] = 0
	aid_h[h] = 0.0
	food_m[h] = 0.0
	leis_m[h] = 0.0
	fixed_m[h] = 0.0
	rest_m[h] = 0.0
	weight[h] = w
	formed[h] = day
	return h


func add_member(h: int, i: int) -> void:
	mem[h * MAX_MEM + size[h]] = i
	size[h] += 1


func remove_member(h: int, i: int) -> void:
	var base := h * MAX_MEM
	var s := size[h]
	for k in s:
		if mem[base + k] == i:
			mem[base + k] = mem[base + s - 1]
			size[h] = s - 1
			return


## L'agent « old » a été déplacé à l'indice « new » (retrait par échange dans citizens.gd).
func rename_member(h: int, old: int, new: int) -> void:
	var base := h * MAX_MEM
	for k in size[h]:
		if mem[base + k] == old:
			mem[base + k] = new
			return


func member(h: int, k: int) -> int:
	return mem[h * MAX_MEM + k]


func max_member(h: int) -> int:
	var base := h * MAX_MEM
	var best := -1
	for k in size[h]:
		best = maxi(best, mem[base + k])
	return best


## Retire le ménage h (déjà vidé de ses membres). Le dernier ménage prend sa place :
## renvoie son ancien indice (ou -1) pour que citizens.gd mette à jour ses agents.
func remove(h: int) -> int:
	index_of_hid.erase(hid[h])
	var last := n - 1
	n = last
	if h == last:
		return -1
	hid[h] = hid[last]
	if hid[h] > 0:
		index_of_hid[hid[h]] = h
	home[h] = home[last]
	prof[h] = prof[last]
	size[h] = size[last]
	income[h] = income[last]
	rent[h] = rent[last]
	savings[h] = savings[last]
	debt[h] = debt[last]
	arrears[h] = arrears[last]
	unit[h] = unit[last]
	lease_day[h] = lease_day[last]
	hstate[h] = hstate[last]
	state_since[h] = state_since[last]
	lodge[h] = lodge[last]
	aid_h[h] = aid_h[last]
	food_m[h] = food_m[last]
	leis_m[h] = leis_m[last]
	fixed_m[h] = fixed_m[last]
	rest_m[h] = rest_m[last]
	weight[h] = weight[last]
	formed[h] = formed[last]
	for k in MAX_MEM:
		mem[h * MAX_MEM + k] = mem[last * MAX_MEM + k]
	return last


## Loyer de marché pour un ménage de « n » personnes dans le bâtiment « b » : celui du plus
## petit type de logement qui le contient (I-04-01).
static func rent_for(g, b: Dictionary, n: int) -> float:
	return market_rent(g, b, fit_type(n))


## I-04-01 (05_03 §C.5) : loyer de marché mensuel d'un logement de type « t » dans « b » :
## RENT_BASE × taille de référence × quartier × génération × qualité (0,8 + 0,4 × q),
## × 0,5 en logement social.
static func market_rent(g, b: Dictionary, t: int) -> float:
	var lv: float = g._land[int(b.z) * g.N + int(b.x)] if g._land.size() > 0 else 0.3
	var r: float = RENT_BASE * (0.7 + 0.15 * float(UNIT_SIZE[t])) * (0.6 + 0.9 * lv) * float(g.GEN_RENT[clampi(int(b.get("dens", 1)), 0, 2)])
	r *= 0.8 + 0.4 * quality(g, b)
	# I-08-01 (05_08 §C.2) : le bailleur répercute l'impôt foncier au-delà du taux de départ (3),
	# à la révision du bail (déjà plafonnée par LEASE_STEP).
	var tf = g.get("_tax_fonc")
	if tf != null:
		r *= 1.0 + 0.01 * float(int(tf) - 3) * lv
	return r * (SOCIAL_RENT if bool(b.get("soc", false)) else 1.0)


## I-04-01 (05_03 §C.3) [PI] : qualité d'un logement du bâtiment « b » (0..1), recalculée :
## 0,45 × hp + 0,15 × génération + 0,15 × réseaux + 0,10 × (1 − suie) + 0,15 × (1 − nuisances).
static func quality(g, b: Dictionary) -> float:
	var hp := clampf(float(b.get("hp", 100.0)), 0.0, 100.0) / 100.0
	var gen := float(clampi(int(b.get("dens", 1)), 0, 2) + 1) / 3.0
	var net := (0.5 if bool(b.get("power", false)) else 0.0) + (0.5 if bool(b.get("water", false)) else 0.0)
	var suie := clampf(float(b.get("soot", 0.0)), 0.0, 1.0)
	var nuis := 0.0
	var i: int = int(b.z) * int(g.N) + int(b.x)
	if g._pollution.size() > i and g._noise.size() > i:
		nuis = (minf(float(g._pollution[i]), 1.0) + minf(float(g._noise[i]), 1.0)) * 0.5
	return clampf(0.45 * hp + 0.15 * gen + 0.15 * net + 0.10 * (1.0 - suie) + 0.15 * (1.0 - nuis), 0.0, 1.0)


## I-04-01 : plus petit type de logement qui contient « n » personnes sans surpeuplement ;
## le plus grand si aucun ne suffit.
static func fit_type(n: int) -> int:
	for t in 3:
		if n <= int(UNIT_CAP[t]):
			return t
	return 2


## I-04-01 (05_03 §C.1, D-92 A) : logements par type du bâtiment « b », calculés à partir de
## la géométrie et de la génération (non sauvegardés). Le nombre total de logements est
## calé sur la capacité d'avant L4 (étages × w × d × 6 personnes), partagé selon la génération
## (plus forts restes).
static func units_of(b: Dictionary) -> PackedInt32Array:
	# I-04-05 (D-125 A) : le résultat ne dépend que de la géométrie : mémorisé (le tri ci-dessous
	# coûtait plusieurs microsecondes par appel, appelé des milliers de fois par jour).
	var dens := clampi(int(b.get("dens", 1)), 0, 2)
	var cle := ((int(b.floors) * 64 + int(b.w)) * 64 + int(b.d)) * 4 + dens
	var memo = _units_memo.get(cle)
	if memo != null:
		return (memo as PackedInt32Array).duplicate()
	var out := _units_calc(int(b.floors) * int(b.w) * int(b.d) * PERSONS_PER_CELL, dens)
	_units_memo[cle] = out.duplicate()
	return out


static var _units_memo := {}


static func _units_calc(persons: int, dens: int) -> PackedInt32Array:
	var out := PackedInt32Array([0, 0, 0])
	if persons <= 0:
		return out
	var sh: Array = UNIT_SHARE[dens]
	var avg := 0.0
	for t in 3:
		avg += float(sh[t]) * float(UNIT_CAP[t])
	var total := maxi(1, int(round(float(persons) / avg)))
	var rest := []
	var given := 0
	for t in 3:
		var x := float(total) * float(sh[t])
		out[t] = int(floor(x))
		given += out[t]
		rest.append([x - floor(x), t])
	rest.sort_custom(func(a, c): return a[0] > c[0] or (a[0] == c[0] and a[1] < c[1]))
	var k := 0
	while given < total:
		out[int(rest[k % 3][1])] += 1
		given += 1
		k += 1
	return out


## Capacité en personnes du bâtiment « b » : Σ logements × capacité de leur type.
static func persons_capacity(b: Dictionary) -> int:
	var u := units_of(b)
	return int(u[0]) * int(UNIT_CAP[0]) + int(u[1]) * int(UNIT_CAP[1]) + int(u[2]) * int(UNIT_CAP[2])


## Revenu attendu d'un ménage qui arrive (composition [actifs, enfants, seniors]), avant
## qu'il trouve un emploi : sert à choisir un logement à sa portée.
static func estimate_income(p: int, comp: Array) -> float:
	var e: float = int(comp[0]) * float(PROFILES[p].wage) * 0.9 + int(comp[2]) * PENSION
	if p == 0 or p == 5:
		e += int(comp[1]) * AID_CHILD
	return maxf(e, AID_MIN)


## I-05-04 : allocation enfant si revenu < 1 400 € par UC ; UC comptées en dixièmes entiers
## (un ménage pile au seuil n'est pas aidé, sans dépendre des arrondis).
static func child_aid_ok(revenu: float, uc: float) -> bool:
	var u10 := maxi(10, int(round(uc * 10.0)))
	return revenu * 10.0 < CHILD_CEIL_UC * float(u10)


static func social_ok(p: int) -> bool:
	return SOCIAL_PROFILES.has(p)


## I-04-03 (05_03 §C.6) : droit au logement social : revenu par UC sous PLAFOND_SOCIAL.
static func social_eligible(inc: float, uc: float) -> bool:
	return inc / maxf(1.0, uc) < PLAFOND_SOCIAL


## Unités de consommation d'une composition [actifs, enfants, seniors] (enfants < 14 ans : 0,3).
static func uc_of_comp(comp: Array) -> float:
	var grands := int(comp[0]) + int(comp[2])
	return (1.0 + 0.5 * maxf(0.0, float(grands) - 1.0) + 0.3 * float(comp[1])) if grands > 0 else maxf(1.0, 0.3 * float(comp[1]))


func effort(h: int) -> float:
	return (rent[h] - aid_h[h]) / maxf(1.0, income[h])   # I-04-02 : aide au logement déduite


## I-04-02 : le ménage a-t-il un logement à lui (Normal à Procédure) ?
func housed(h: int) -> bool:
	return int(hstate[h]) <= HS_PROC


## I-04-02 (05_03 §C.7) : aide mensuelle d'un ménage de revenu « inc », d'UC « u », de loyer « r ».
static func housing_aid(r: float, inc: float, u: float) -> float:
	if r <= 0.0 or inc / maxf(1.0, u) >= AID_CEIL_UC:
		return 0.0
	return clampf(r - AID_SHARE * inc, 0.0, AID_MAX * r)


## Revenus et statistiques, une fois par jour de jeu. « c » = citizens.gd.
## I-02-02 : les statistiques comptent chaque ménage autant de fois que son poids.
func compute(c) -> void:
	var uc := PackedFloat32Array()
	uc.resize(n)
	var aid := PackedFloat32Array()
	aid.resize(n)
	for h in n:
		income[h] = 0.0
		fixed_m[h] = 0.0
	var people := [0, 0, 0, 0, 0, 0]
	var mob = c.game._mobility if c.game else null
	var kids := PackedInt32Array()
	kids.resize(n)
	var pm := {"PENSION": 0.0, "AID_UNEMP": 0.0, "AID_CHILD": 0.0, "AID_MIN": 0.0}
	var pn := {"PENSION": 0, "AID_UNEMP": 0, "AID_CHILD": 0, "AID_MIN": 0}
	var expired := 0
	var day: int = c.today() if c.game else 0
	var eco = c.game._economy if c.game else null
	var pf: float = float(eco.price_food) if eco else 1.0
	for i in c.n_pers:
		var h: int = c._hh[i]
		var p := prof[h]
		people[p] += weight[h]
		# I-03-04 : unités de consommation, transport, santé, éducation (§C.5).
		var ans := int(floor(float(day - c._birth[i]) / float(c.DEMO_YEAR_DAYS)))
		uc[h] += (1.0 if uc[h] == 0.0 else 0.5) if ans >= 14 else 0.3
		fixed_m[h] += HEALTH * (2.0 if ans > 75 else 1.0)
		var moves := false
		match c._age[i]:
			1:
				# I-03-01 (05_02 §C.3, T-ECO-07) : le ménage reçoit exactement le salaire net du
				# poste ; PROFILES.wage ne sert plus qu'au revenu estimé d'un ménage qui arrive.
				if c._job[i] == 1:
					income[h] += c.post_wage(i) if c._firm[i] >= 0 else float(PROFILES[p].wage)
					moves = true
				elif int(c._unemp[i]) != -1 and day - int(c._unemp[i]) > UNEMP_DAYS:
					expired += weight[h]   # I-05-04 : droits épuisés, reste le plancher du ménage
				else:
					income[h] += AID_UNEMP
					aid[h] += AID_UNEMP
					pm.AID_UNEMP += AID_UNEMP * weight[h]
					pn.AID_UNEMP += weight[h]
			2:
				income[h] += PENSION
				pm.PENSION += PENSION * weight[h]
				pn.PENSION += weight[h]
			_:
				kids[h] += 1
				if c._status[i] == c.ST_ELEVE:
					fixed_m[h] += EDU
					moves = true
		if moves:
			if i >= c.count:
				fixed_m[h] += TRANSPORT_NO_AGENT
			elif mob:
				# I-06-01 (05_05 §C.2) : mode habituel ; la voiture se paie par véhicule possédé.
				var md: int = clampi(mob.habit_of(i), 0, 4)
				var tr: float = float(TRANSPORT[md])
				if md == 2 and c.game._fleet:
					tr = c.game._fleet.sub_month()   # I-06-02 : abonnement (30 × tarif, 40 € au plus)
				fixed_m[h] += 0.0 if md == 1 else tr
			else:
				fixed_m[h] += float(TRANSPORT[clampi(int(c._mode[i]), 0, 4)])
	var hh := [0, 0, 0, 0, 0, 0]
	var total := 0.0
	var low := 0
	var nw := 0                       # ménages réels (Σ poids)
	var weighted := false
	var sorted := PackedFloat32Array()
	sorted.resize(n)
	if mob:
		for h in n:
			if c.hh_has_agents(h):
				fixed_m[h] += mob.CAR_MONTH * mob.cars_of_h(h)   # I-06-01 : 180 € par voiture possédée
	for h in n:
		# I-05-04 (05_04 §C.6) : allocation par enfant sous condition de ressources (par UC).
		if kids[h] > 0 and child_aid_ok(float(income[h]), float(uc[h])):
			var ac: float = AID_CHILD * kids[h]
			income[h] += ac
			aid[h] += ac
			pm.AID_CHILD += ac * weight[h]
			pn.AID_CHILD += weight[h]
		if income[h] < AID_MIN:
			pm.AID_MIN += (AID_MIN - income[h]) * weight[h]
			pn.AID_MIN += weight[h]
			aid[h] += AID_MIN - income[h]
			income[h] = AID_MIN
		var w := weight[h]
		weighted = weighted or w != 1
		nw += w
		hh[prof[h]] += w
		total += income[h] * w
		if income[h] < LOW_INCOME:
			low += w
		sorted[h] = income[h]
	# Loyers et taux d'effort.
	var g = c.game
	var efforts := PackedFloat32Array()
	efforts.resize(n)
	var rents := PackedFloat32Array()
	rents.resize(n)
	var high := 0
	var soc := 0
	var subsidy := 0.0
	var mask := PackedByteArray()   # I-04-02 : ménages loges (médianes d'effort et de loyer)
	mask.resize(n)
	var loges := 0
	var aid_tot := 0.0
	var aid_n := 0
	var st_h := [0, 0, 0, 0, 0, 0, 0]
	var st_p := [0, 0, 0, 0, 0, 0, 0]
	for h in n:
		var s := int(hstate[h])
		st_h[s] += weight[h]
		st_p[s] += int(size[h]) * weight[h]
		if s > HS_PROC:
			aid_h[h] = 0.0
			efforts[h] = 0.0
			rents[h] = 0.0
			continue
		mask[h] = 1
		loges += weight[h]
		# I-04-02 (05_03 §C.7) : aide au logement, recalculée avec le revenu et le loyer du jour.
		aid_h[h] = housing_aid(rent[h], income[h], uc[h])
		if aid_h[h] > 0.0:
			aid_tot += aid_h[h] * weight[h]
			aid_n += weight[h]
		var b = g._bld.get(home[h]) if g else null
		# I-04-01 (05_03 §C.5) : le loyer est celui du bail, fixé à l'entrée et révisé chaque
		# mois (revise_leases) ; il n'est plus recalculé chaque jour.
		var w := weight[h]
		if b != null and bool(b.get("soc", false)):
			soc += w
			subsidy += rent[h] * (1.0 / SOCIAL_RENT - 1.0) * w   # différence avec le loyer libre (approchée)
		rents[h] = rent[h]
		efforts[h] = (rent[h] - aid_h[h]) / income[h]
		high += w * int(efforts[h] > EFFORT_HIGH)
	housing_aid_m = aid_tot
	housing_aid_n = aid_n
	by_state = st_h
	people_state = st_p
	# I-03-04 (05_02 §C.5) : dépenses du mois, reste à vivre, dépenses par quartier (captées
	# par les commerces le lendemain, economy.gd §F.3).
	var qside: int = int(g.N / g.Q_SIZE) if g else 1
	spend_q_food.resize(qside * qside)
	spend_q_leis.resize(qside * qside)
	spend_q_food.fill(0.0)
	spend_q_leis.fill(0.0)
	var aids := 0.0
	var dettes := 0
	var menaces := 0
	var rest_uc := PackedFloat32Array()
	rest_uc.resize(n)
	for h in n:
		var w := weight[h]
		var u := maxf(1.0, uc[h])
		food_m[h] = maxf(FOOD_UC * u * pf, FOOD_SHARE * income[h])
		fixed_m[h] += ENERGY_UC * u
		rest_m[h] = income[h] + aid_h[h] - rent[h] - food_m[h] - fixed_m[h]
		leis_m[h] = maxf(0.0, LEISURE_SHARE * rest_m[h])
		rest_uc[h] = rest_m[h] / u
		aids += aid[h] * w
		dettes += w * int(debt[h] > 0.0)
		menaces += w * int(int(arrears[h]) >= ARREARS_THREAT)
		var b = g._bld.get(home[h]) if g else null
		if b != null:
			var q: int = (int(b.z) / int(g.Q_SIZE)) * qside + int(b.x) / g.Q_SIZE
			spend_q_food[q] += food_m[h] * w
			spend_q_leis[q] += leis_m[h] * w
	aids_m = aids
	prog_m = pm
	prog_n = pn
	unemp_expired = expired
	in_debt_share = float(dettes) / maxf(1.0, float(_wsum()))
	threatened_share = float(menaces) / maxf(1.0, float(_wsum()))
	median_rest_uc = _wmedian(rest_uc, 10.0) if n > 0 else 0.0
	if weighted:
		median_income = _wmedian(sorted, 100.0)
		median_rent = _wmedian(rents, 100.0, mask)
		median_effort = _wmedian(efforts, 1.0e5, mask)
	else:
		# Sans ménage pondéré : calcul d'avant I-02-02, à l'identique (loyers et efforts : ménages
		# loges seulement, I-04-02).
		sorted.sort()
		var r2 := PackedFloat32Array()
		var e2 := PackedFloat32Array()
		for h in n:
			if mask[h] == 1:
				r2.append(rents[h])
				e2.append(efforts[h])
		r2.sort()
		e2.sort()
		median_income = sorted[n >> 1] if n > 0 else 0.0
		median_rent = r2[r2.size() >> 1] if r2.size() > 0 else 0.0
		median_effort = e2[e2.size() >> 1] if e2.size() > 0 else 0.0
	high_effort_share = float(high) / loges if loges > 0 else 0.0
	social_households = soc
	social_subsidy = subsidy
	by_prof_hh = hh
	by_prof_people = people
	mean_income = total / nw if nw > 0 else 0.0
	low_income_share = float(low) / nw if nw > 0 else 0.0
	var np: int = c.total()
	income_per_person = total / np if np > 0 else 0.0


func _wsum() -> int:
	var s := 0
	for h in n:
		s += weight[h]
	return s


## I-03-04 (05_02 §C.5) : une journée de budget (1/« mois_j » du mois), une fois par jour, après
## compute : le reste après loisirs va à l'épargne ; un reste négatif est payé par l'épargne,
## puis devient une dette ; une épargne qui revient rembourse d'abord la dette. Mois de loyer
## dus = dette ÷ loyer. Renvoie les ménages qui passent le seuil ARREARS_THREAT aujourd'hui.
func budget_day(mois_j: int) -> Array:
	var menaces := []
	var jours := float(maxi(1, mois_j))
	for h in n:
		var net := (rest_m[h] - leis_m[h]) / jours
		if net >= 0.0:
			var r := minf(debt[h], net)
			debt[h] -= r
			savings[h] += net - r
		else:
			var s := savings[h] + net
			if s < 0.0:
				debt[h] += -s
				savings[h] = 0.0
			else:
				savings[h] = s
		var avant := int(arrears[h])
		if int(hstate[h]) > HS_PROC:
			arrears[h] = 0   # I-04-02 : sans logement à soi, pas de loyer dû
			continue
		arrears[h] = clampi(int(floor(debt[h] / maxf(1.0, rent[h]))), 0, 255)
		if avant < ARREARS_THREAT and int(arrears[h]) >= ARREARS_THREAT:
			menaces.append(h)
	return menaces


## INV-09 (08 §3), part ménages : épargne, dette, revenus, loyers jamais négatifs ni NaN.
## Renvoie le nombre de ménages en défaut.
func inv09() -> int:
	var bad := 0
	for h in n:
		for v in [savings[h], debt[h], income[h], rent[h], food_m[h], leis_m[h]]:
			if is_nan(float(v)) or float(v) < 0.0:
				bad += 1
				break
	return bad


## Médiane pondérée par les poids des ménages (valeurs indexées par ménage). Les valeurs sont
## triées avec leur indice, rangé sous la partie entière de valeur × « scale » (tri natif).
## I-04-02 : « mask » (facultatif) : 1 = ménage compté (les autres sont ignorés).
func _wmedian(vals: PackedFloat32Array, scale: float, mask := PackedByteArray()) -> float:
	var all := mask.size() != n
	var keys := PackedFloat64Array()
	var tot := 0
	for h in n:
		if all or mask[h] == 1:
			keys.append(floor(clampf(vals[h] * scale, 0.0, 3.0e10)) * 262144.0 + h)   # < 2^53 : entiers exacts
			tot += weight[h]
	if keys.is_empty():
		return 0.0
	keys.sort()
	var half := tot >> 1
	var acc := 0
	for k in keys.size():
		var h := int(fmod(keys[k], 262144.0))
		acc += weight[h]
		if acc > half:
			return vals[h]
	return vals[int(fmod(keys[keys.size() - 1], 262144.0))]
