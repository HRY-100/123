extends Node
## Habitants : population mixte (décision du propriétaire, 4 décembre 2026).
##
## - Jusqu'à INDIV_MAX habitants sont des agents individuels, regroupés en ménages
##   (households.gd). Chaque agent a un logement, un âge (enfant, actif, senior), un emploi
##   ou non, un moyen de transport (pied, voiture, bus) et un emploi du temps : trajet
##   domicile-travail en semaine (école pour les enfants), sorties surtout le week-end. Ceux
##   qui sont dehors apparaissent en ville : piétons sur les trottoirs, voitures dans le trafic.
## - Au-delà (I-02-02, décision D-11 A), les nouveaux ménages n'ont pas d'agents : ce sont de
##   vraies personnes (naissance, sexe, statut, emploi), sans trajets. Un tel ménage a un
##   poids « weight » ≥ 1 : il représente weight ménages identiques. Les ménages sans agents
##   identiques d'un même logement sont fusionnés tous les FUSE_DAYS jours (05_01 §E.2).
##
## Une seule table de personnes : les agents d'abord (indices 0 à count − 1), puis les
## personnes sans agent (count à n_pers − 1). Population = Σ taille × poids des ménages
## = count + grp_total (INV-01). Les compteurs publics (adults, employed, walkers…,
## home_count, home_unemployment) comptent tout le monde, pondéré. Les groupes anonymes
## d'avant I-02-02 n'existent plus.
##
## Mise à jour étalée : 1/BATCHES des agents à chaque image, pour ne pas saccader.
##
## Phase 3a (5 décembre 2026) : chaque agent a un lieu précis.
## - Un actif employé a un employeur (bâtiment d'emploi, dans la limite de ses postes), un
##   enfant une école (dans la limite de ses places) ; le trajet est mesuré sur le réseau
##   routier (routes.gd) et non plus jusqu'à l'emploi le plus proche.
## - Une sortie vise un commerce ou un lieu de loisirs proche.
## - Chaque trajet a une origine, une destination et un motif. En voiture, il part dans le
##   trafic (city_sim.gd) avec une place de stationnement réservée à l'arrivée (dans le
##   bâtiment, sinon dans un parking public proche, sinon la voiture cherche) ; à pied, il
##   donne un passant qui marche vers sa destination (peds.gd).

const INDIV_MAX := 10000
const MAX_AGENTS := INDIV_MAX     # ancien nom (outils de mesure)
var indiv_max := INDIV_MAX         # plafond effectif (les tests le baissent pour essayer les ménages pondérés)
const HH_RECORDS_MAX := 20000     # I-02-02 : enregistrements de ménages au plus (05_01 §E.2) [PI]
const PERS_RECORDS_MAX := HH_RECORDS_MAX * 6   # enregistrements de personnes au plus (garde du chargement)
const FUSE_DAYS := 3              # fusion des ménages sans agents identiques, tous les 3 jours [PI]
const BATCHES := 8
const HouseholdsScript := preload("res://bench/households.gd")
enum { HOME, TO_WORK, WORK, TO_HOME, TO_FUN, FUN }
enum { FOOT, CAR, BUS, BIKE, TAXI }   # phase 3b : deux-roues et taxi
enum { P_WORK, P_SCHOOL, P_SHOP, P_LEISURE, P_HOME, P_HEALTH, P_ADMIN }   # I-06-03 : deux motifs en fin
const PURPOSE_NAMES := ["Travail", "École", "Courses", "Loisirs", "Retour au domicile", "Santé", "Démarches"]
const PURPOSES := 7
const ADMIN_PER_MONTH := 1.0      # I-06-03 : une démarche par mois et par adulte en moyenne [PI]
const ADMIN_HOURS := [9.0, 17.0]  # jours ouvrés, guichets de 9 h à 17 h
const ADMIN_KEEP := 5             # démarche non faite au bout de 5 jours : abandonnée (comptée)
const MODE_NAMES := ["À pied", "En voiture", "En bus", "En deux-roues", "En taxi"]
const MODES := 5
const BUS_WALK := 6                 # cases de marche au plus jusqu'à un arrêt de bus (fleet.BUS_WALK)
const PARK_RADIUS := 6            # un parking public dessert les bâtiments à moins de 6 cases
const PARK_LOT_CAP := 150         # places d'un parking public
const PARK_SEARCH_MIN := 8.0      # minutes perdues à chercher une place
# I-02-01 : personnes datées (05_01 §C.1, §C.2, §D ; décisions D-8 A et D-9 A du 12 déc.).
const DEMO_YEAR_DAYS := 3         # une année de vie = 3 jours de jeu (P5.1-D1) [PI]
const RETIRE_AGE := 64            # âge de la retraite (05_01 §C.2) [PI]
enum { ST_PETITE, ST_ELEVE, ST_ETUDIANT, ST_OCCUPE, ST_CHOMEUR, ST_INACTIF, ST_RETRAITE }
const STATUS_NAMES := ["Petite enfance", "Élève", "Étudiant", "Actif occupé", "Chômeur", "Inactif", "Retraité"]
const SCHOOL_AGE := 3             # passage petite enfance → élève
const ADULT_AGE := 18
const SAME_SEX_SHARE := 0.03      # part des couples de même sexe (confirmée le 9 déc.) [PI]
# Bornes des âges tirés à l'arrivée et à la migration (D-8 A) [PI].
const AGE_ACTIF := [18, 63]
const AGE_ETUDIANT := [18, 25]    # adultes des ménages au profil « Étudiant »
const AGE_SENIOR := [64, 90]
const COUPLE_GAP := 5             # écart d'âge au plus dans un couple
const PARENT_GAP := [18, 45]      # écart d'âge entre un enfant et son parent le plus jeune
const PROF_ETUDIANT := 3          # rang du profil « Étudiant » (households.PROFILES)

var game
var hh = HouseholdsScript.new()   # ménages des agents individuels
var count := 0            # agents individuels (personnes 0 à count − 1)
var n_pers := 0           # I-02-02 : enregistrements de personnes (agents, puis personnes sans agent)
var ind_adults := 0       # actifs parmi les agents
var ind_employed := 0     # actifs employés parmi les agents
# Totaux (agents + personnes sans agent, pondérés), lus par la simulation et Gestion
var adults := 0
var employed := 0
var walkers := 0          # habitants dehors à pied
var drivers := 0          # habitants dehors en voiture
var riders := 0           # habitants dans les bus
var cyclists := 0         # phase 3b : en deux-roues
var taxis := 0            # phase 3b : en taxi
var at_work := 0
var at_fun := 0
# I-02-02 : personnes sans agent, pondérées par le poids de leur ménage (tenus à jour à chaque
# changement ; noms gardés des anciens groupes, lus par Gestion et les tests)
var grp_total := 0.0      # personnes sans agent
var grp_adults := 0.0     # dont actifs
var grp_employed := 0.0   # dont actifs employés

var _pid := PackedInt32Array()      # identifiant stable de la personne (I-01-04), jamais réutilisé
var _pid_idx := {}                  # pid → indice actuel de la personne, tenu à jour à chaque ajout, retrait ou déplacement
var _home := PackedInt32Array()     # id du bâtiment de résidence
var _age := PackedByteArray()       # 0 enfant, 1 actif, 2 senior : dérivé du statut (I-02-01), lu partout
var _birth := PackedInt32Array()    # I-02-01 : jour de jeu de la naissance (négatif : née avant la partie)
var _sex := PackedByteArray()       # 0 femme, 1 homme
var _status := PackedByteArray()    # ST_* (05_01 §D)
var _hurt := PackedInt32Array()     # jour de fin de blessure grave, −1 (lot L2 et 5.4)
var _unemp := PackedInt32Array()    # jour d'entrée au chômage, −1
var _lfail := PackedByteArray()     # échecs de départ du foyer (I-02-04)
## I-05-03 (05_04 §C.4) : santé individuelle, en écart à la santé de référence de l'âge
## (1 − 0,005 × âge) : octet 128 = écart nul ; écart = (octet − 128) ÷ 200.
var _sante := PackedByteArray()
const SANTE_ZERO := 128
var _job := PackedByteArray()       # 1 = a un emploi
var _mode := PackedByteArray()
var _state := PackedByteArray()
var _timer := PackedFloat32Array()  # heures restantes (trajet ou activité)
var _start := PackedFloat32Array()  # heure de départ habituelle
var _last_day := PackedInt32Array() # dernier jour travaillé
var _hh := PackedInt32Array()       # ménage de l'agent (indice dans households.gd)
var _work := PackedInt32Array()     # employeur (actif) ou école (enfant) : id du bâtiment, -1
# I-03-01 (05_02 §D) : qualification (0 sans diplôme, 1 qualifié, 2 supérieur), poste tenu
# (entreprise « fid » et niveau), jour d'embauche (−1 inconnu) ; I-03-02 : identifiant du
# dernier événement « licenciement » de la personne (cause d'un départ pour chômage), −1.
var _skill := PackedByteArray()
var _plevel := PackedByteArray()
var _firm := PackedInt32Array()
var _hired := PackedInt32Array()
var _laid := PackedInt32Array()
var _cmin := PackedFloat32Array()   # durée du trajet domicile → travail/école (min), -1 à recalculer
var _dest := PackedInt32Array()     # destination de la sortie en cours (id), -1
var _park := PackedInt32Array()     # bâtiment où la voiture est garée (id), -1
var _pw := PackedFloat32Array()     # poids de la place occupée (l'agent et les personnes sans agent qu'il représente)
var _home_n := {}                   # id → personnes logées (pondérées : agents et personnes sans agent)
# I-04-01 (05_03 §C.1, §E) : logements occupés par (bâtiment, type), en copies (Σ poids des
# ménages) ; recalculé au chargement, tenu à jour à chaque entrée et sortie d'un ménage.
var _unit_occ := {}                 # id → PackedInt32Array([T1, T2–T3, T4–T5])
var unit_overflow := 0              # copies logées sans logement vacant du bon type (depuis le début de la partie)
var _overflow_check := false        # des ménages débordent peut-être : à reloger au prochain jour
var overflow_moved := 0             # copies en débordement relogées (depuis le début de la partie)
var _home_adults := {}              # id → actifs (pondérés)
var _home_emp := {}                 # id → actifs employés (pondérés)
var _fused_frame := false           # fusion déjà tentée à cette image (plafond d'enregistrements)
var _mv := Vector2i()               # ménages relogés / partis pendant les comptes du jour (_daily_moves)
var _work_i := 0                    # agents au travail / en sortie (avant mise à l'échelle)
var _fun_i := 0
var _batch := 0
var _acc_out := [0.0, 0.0, 0.0, 0.0, 0.0]     # temps dehors cumulé (fraction de période) par mode
var _rng := RandomNumberGenerator.new()      # démographie (registre, I-01-07)
var _rng_emploi := RandomNumberGenerator.new()
var _rng_mob := RandomNumberGenerator.new()
var _rng_pers := RandomNumberGenerator.new()  # I-02-01 : âges et sexes, à part pour ne pas décaler les autres suites
var _rng_qual := RandomNumberGenerator.new()  # I-03-01 : qualifications, à part pour la même raison
var _rng_prec := RandomNumberGenerator.new()  # I-04-02 : parcours de précarité (hébergement, départs de la rue)
var expelled_total := 0             # I-04-02 : ménages expulsés pour impayés (copies, depuis le début de la partie)
var _q_seek := PackedFloat32Array() # I-04-03 : recherches du jour par quartier (tension, 05_03 §C.9)
var _seek_fail := 0                 # I-04-03 : recherches sans logement trouvé ce jour (copies)
var seekers := 0                    # ménages en recherche de la veille (échecs + hébergés et sans-abri)
var vacant_units := 0               # logements vacants de la ville (au relevé du jour)
var moved_motifs := {}              # I-04-03 : déménagements par motif (depuis le début de la partie)
var _res_ids: Array = []            # logements habitables (pour chercher où s'installer)
var _soc_ids: Array = []            # dont logements sociaux
var _ids_n := -1                    # nombre de bâtiments lors du dernier relevé
var _count_moves := false           # arrivées et départs comptés (pas pendant un chargement)
# I-02-05 (D-45 A, D-46 A) : arrivées du jour (05_01 §C.7), faites en ARRIVAL_PARTS étapes d'horloge.
const ARRIVAL_RATE := 0.04          # part des logements (en ménages) demandée par jour, × attractivité [PI]
const ARRIVALS_MAX := 120           # ménages par jour au plus [PI]
const HH_MEAN_SIZE := 2.24          # taille moyenne d'un ménage des profils (places → ménages)
const ARRIVAL_PARTS := 4
var _arr_day := -1                  # jour dont les arrivées sont fixées
var _arr_n := 0                     # ménages voulus ce jour
var _arr_next := 0                  # prochaine étape attendue
var arrivals_today := 0             # ménages installés ce jour (essais réussis)
var attract_force := -1.0           # tests : attractivité imposée (≥ 0), sinon game.attractiveness()
var arr_us := PackedInt32Array([0, 0, 0, 0])   # coût de chaque étape du dernier jour (µs)
# Phase 3a : lieux, postes, stationnement, trajets
var _work_n := {}                   # id → agents qui y travaillent (ou y vont à l'école)
var _posts := {}                    # id → postes (ou places d'école) du bâtiment
var _park_n := {}                   # id → places occupées (pondérées)
var _job_ids: Array = []
var _school_ids: Array = []
var _shop_ids: Array = []
var _leis_ids: Array = []
var _admin_ids: Array = []        # I-06-03 : institutions publiques (démarches)
const LIB_EDU := 0.04             # I-07-03 : effet d'une bibliothèque sur la qualification [PI]
var health_due := {}               # I-06-03 : pid → clinique où se rendre (consultation servie)
var admin_due := {}                # I-06-03 : pid → jour où la démarche a été tirée
var admin_missed := 0              # démarches abandonnées (pas de créneau en 5 jours)
var _lot_ids: Array = []            # parkings publics
var _dest_n := -1                   # nombre de bâtiments au dernier relevé des destinations
var _speed := 10.0                  # vitesse moyenne du trafic (m/s), pour les durées de trajet
var _cm_ver := -1                   # version du réseau des durées _cmin
var _cm_ptr := 0
var _cm_full := false
var _trips := []                    # trajets du jour [motif][mode] (pondérés)
var trips_last := []                # trajets de la veille
var _pk := [0.0, 0.0, 0.0]          # stationnement du jour : arrivées, dans un parking public, sans place
var park_last := [0.0, 0.0, 0.0]
var _pfail := {}                    # id → [arrivées, sans place] du jour
var home_commute := {}              # id du logement → durée moyenne des trajets de ses habitants (min)
var work_assigned := 0              # agents avec un employeur ou une école
var _day_work_due := false


func setup(g) -> void:
	game = g
	hh.registry = g._registry
	_rng = g._registry.rng("demographie")
	_rng_emploi = g._registry.rng("emploi")
	_rng_mob = g._registry.rng("mobilite")
	_rng_pers = g._registry.rng("personnes")
	_rng_qual = g._registry.rng("qualification")
	_rng_prec = g._registry.rng("precarite")


func reset() -> void:
	count = 0
	health_due.clear()
	admin_due.clear()
	n_pers = 0
	_pid_idx.clear()
	ind_adults = 0
	ind_employed = 0
	adults = 0
	employed = 0
	walkers = 0
	drivers = 0
	riders = 0
	cyclists = 0
	taxis = 0
	at_work = 0
	at_fun = 0
	_work_i = 0
	_fun_i = 0
	grp_total = 0.0
	grp_adults = 0.0
	grp_employed = 0.0
	_home_n.clear()
	_unit_occ.clear()
	unit_overflow = 0
	joined_total = 0
	_join_day = -1
	expelled_total = 0
	_q_seek = PackedFloat32Array()
	_seek_fail = 0
	seekers = 0
	vacant_units = 0
	moved_motifs.clear()
	_home_adults.clear()
	_home_emp.clear()
	_ids_n = -1
	_count_moves = false
	_arr_day = -1
	_arr_n = 0
	_arr_next = 0
	arrivals_today = 0
	attract_force = -1.0
	_work_n.clear()
	_park_n.clear()
	_pfail.clear()
	home_commute.clear()
	_dest_n = -1
	_cm_ver = -1
	_trips = _zero_trips()
	trips_last = _zero_trips()
	_pk = [0.0, 0.0, 0.0]
	park_last = [0.0, 0.0, 0.0]
	work_assigned = 0
	_day_work_due = false   # I-02-04b (D-36 A) : pas de répartition des emplois héritée de la partie d'avant
	hh.reset()


## Population : Σ taille × poids des ménages = agents + personnes sans agent (INV-01).
func total() -> int:
	return count + int(round(grp_total))


## Population recomptée ménage par ménage (contrôle INV-01, tests) : Σ taille × poids.
func households_total() -> int:
	var s := 0
	for h in hh.n:
		s += int(hh.size[h]) * int(hh.weight[h])
	return s


## Chômage du logement (part des actifs sans emploi), pour la fiche et la satisfaction.
func home_unemployment(id: int) -> float:
	var a: float = float(_home_adults.get(id, 0))
	if a < 0.5:
		return 0.0
	return clampf(1.0 - float(_home_emp.get(id, 0)) / a, 0.0, 1.0)


func home_count(id: int) -> int:
	return int(_home_n.get(id, 0))


## Poids de la personne i : 1 pour un agent, celui de son ménage sinon.
func _w(i: int) -> int:
	return 1 if i < count else int(hh.weight[_hh[i]])


## Le ménage h a-t-il des agents (sinon : ménage sans agents, éventuellement pondéré) ?
func hh_has_agents(h: int) -> bool:
	return hh.size[h] > 0 and hh.member(h, 0) < count


## Évacuation du bâtiment « id » (démolition, condamnation, incendie) : chaque ménage cherche un
## logement en ville ; I-04-02 (05_03 §G) : sans solution, il passe à l'état « Expulsé » (foyer,
## tiers ou rue) au lieu de quitter la ville. Les hébergés du bâtiment (foyer, tiers) vont à la
## rue. Renvoie les personnes qui ont quitté la ville (0 depuis I-04-02).
func evict(id: int) -> int:
	var moved := 0
	var gone := 0
	var b0 = game._bld.get(id)
	_ids_n = -1   # le bâtiment ne doit plus servir de point de chute
	var caps := shelter_caps()
	caps.erase(id)
	var used := shelter_used()
	var h := 0
	while h < hh.n:
		if hh.home[h] != id:
			h += 1
			continue
		var hid := int(hh.hid[h])
		if not hh.housed(h):
			if int(hh.hstate[h]) == hh.HS_HEBERGE:
				_unhouse(h, -1, hh.HS_RUE, 0, "evacuation")
				gone += int(hh.weight[h])
			h += 1
			continue
		# Chaque copie cherche un logement ; une copie relogée est détachée (05_01 §E.2).
		var sz := int(hh.size[h])
		while true:
			var dest := _find_home(sz, int(hh.prof[h]), id, hh.income[h] * hh.EFFORT_MOVE, false, h)
			if dest < 0:
				break
			moved += 1
			if int(hh.weight[h]) == 1:
				_move_household(h, dest)
				break
			_detach(h, 1, dest)
		h = int(hh.index_of_hid.get(hid, -1))
		if h >= 0 and hh.housed(h) and int(hh.home[h]) == id:
			gone += int(hh.weight[h])
			_shelter_or_street(h, "evacuation", caps, used)
		h = 0 if h < 0 else h + 1
	update_homeless()
	if (moved > 0 or gone > 0) and game._ev and b0 != null:
		game._ev.emit_record({"kind": "expulsion", "src": "citizens", "ids": {"bld": id},
			"vals": {"n": 1, "groupes": [moved, gone]},
			"text": "Immeuble (%d, %d) évacué : %d ménage%s relogé%s en ville, %d sans logement (foyer, tiers ou rue)" % [b0.x, b0.z, moved,
			"s" if moved > 1 else "", "s" if moved > 1 else "", gone]})
		if moved > 0:
			game._ev.post("demenagement", "", moved)
	return 0


func _travel_hours(id: int) -> float:
	var b = game._bld.get(id)
	var minutes: float = b.get("commute", 15.0) if b else 15.0
	return clampf(minutes / 60.0, 0.1, 1.5)


## I-04-01 : capacité en personnes = Σ logements × capacité de leur type (05_03 §C.1).
func _capacity(b: Dictionary) -> int:
	return hh.persons_capacity(b)


# --- Logements et baux (I-04-01, 05_03 §C.1, §C.5) ------------------------------------------

## Logements de type « t » occupés dans le bâtiment « id » (copies).
func units_used(id: int, t: int) -> int:
	var o = _unit_occ.get(id)
	return int(o[t]) if o != null else 0


## Logements vacants de type « t » dans le bâtiment « id ».
func units_free(id: int, t: int) -> int:
	var b = game._bld.get(id)
	if b == null:
		return 0
	return int(hh.units_of(b)[t]) - units_used(id, t)


## Type de logement vacant pour « w » copies d'un ménage de « n » personnes au bâtiment
## « id » : le plus petit qui le contient sans surpeuplement (jusqu'à deux types au-dessus) ;
## −1 si aucun.
func vacant_type(id: int, n: int, w: int = 1) -> int:
	var b = game._bld.get(id)
	if b == null:
		return -1
	var u: PackedInt32Array = hh.units_of(b)
	for t in range(hh.fit_type(n), 3):
		if n <= int(hh.UNIT_CAP[t]) and int(u[t]) - units_used(id, t) >= w:
			return t
	return -1


func _unit_change(id: int, t: int, d: int) -> void:
	if d == 0 or id < 0:
		return
	var o = _unit_occ.get(id)
	if o == null:
		o = PackedInt32Array([0, 0, 0])
	o[t] = int(o[t]) + d
	_unit_occ[id] = o


## Le ménage h (toutes ses copies) occupe un logement de son bâtiment : type « t » donné, ou
## le meilleur type vacant. Sans logement vacant adapté (débordement, compté), le plus petit
## type qui le contient.
func _take_unit(h: int, t: int = -1) -> void:
	var w := int(hh.weight[h])
	if t < 0:
		t = vacant_type(int(hh.home[h]), int(hh.size[h]), w)
		if t < 0:
			t = hh.fit_type(int(hh.size[h]))
			unit_overflow += w
			_overflow_check = true
	hh.unit[h] = t
	_unit_change(int(hh.home[h]), t, w)


## I-04-05 (D-122 A) : baux absents d'une ancienne sauvegarde (loyer −1), signés au loyer de
## marché une fois la ville chargée recalculée. Renvoie le nombre de baux signés.
func sign_missing_leases() -> int:
	var k := 0
	for h in hh.n:
		if float(hh.rent[h]) < 0.0:
			if hh.housed(h):
				sign_lease(h)
				k += 1
			else:
				hh.rent[h] = 0.0
	if k > 0:
		hh.compute(self)
	return k


## Bail signé le jour même au loyer de marché du logement du ménage h (05_03 §C.5).
func sign_lease(h: int) -> void:
	var b = game._bld.get(int(hh.home[h]))
	hh.rent[h] = hh.market_rent(game, b, int(hh.unit[h])) if b != null else 0.0
	hh.lease_day[h] = today()


## Le ménage h peut-il accueillir « extra » personnes de plus sans surpeupler son logement ?
## (naissances, couple : 05_01 §C.8, D-95 A)
func unit_room(h: int, extra: int) -> bool:
	# I-04-02 : sans logement à soi (hébergé, à la rue), jamais de place.
	return hh.housed(h) and int(hh.size[h]) + extra <= int(hh.UNIT_CAP[int(hh.unit[h])])


## Occupation des logements recalculée à partir des ménages (chargement).
func rebuild_units() -> void:
	_unit_occ.clear()
	for h in hh.n:
		if hh.housed(h):
			_unit_change(int(hh.home[h]), int(hh.unit[h]), int(hh.weight[h]))


## T-LOG-05 : (bâtiment, type) où les copies dépassent les logements, et ménages dont le type
## est invalide. [] si tout est juste.
func inv_units() -> Array:
	var out := []
	var recalc := {}
	for h in hh.n:
		if not hh.housed(h):
			continue   # I-04-02 : hébergé ou à la rue, sans logement à soi
		var t := int(hh.unit[h])
		if not game._bld.has(int(hh.home[h])):
			out.append(["sans_batiment", int(hh.hid[h])])
			continue
		if t < 0 or t > 2:
			out.append(["type", int(hh.hid[h]), t])
			continue
		var id := int(hh.home[h])
		var o = recalc.get(id)
		if o == null:
			o = PackedInt32Array([0, 0, 0])
		o[t] = int(o[t]) + int(hh.weight[h])
		recalc[id] = o
	for id in recalc:
		var b = game._bld.get(id)
		var u: PackedInt32Array = hh.units_of(b) if b != null else PackedInt32Array([0, 0, 0])
		for t in 3:
			if int(recalc[id][t]) != units_used(id, t):
				out.append(["compte", id, t, int(recalc[id][t]), units_used(id, t)])
			if int(recalc[id][t]) > int(u[t]):
				out.append(["deborde", id, t, int(recalc[id][t]), int(u[t])])
	return out


## I-04-01 (05_03 §L, D-97 A) : copies logées au-delà des logements de leur (bâtiment, type)
## (migration, ou aucun logement vacant au moment d'un déménagement) : relogées ailleurs si un
## logement abordable convient (une copie à la fois) ; sinon elles restent, surpeuplées, et
## seront reprises au jour suivant. Renvoie le nombre de copies relogées.
func _resolve_overflow() -> int:
	var exces := {}   # [id, type] → copies en trop
	var occ := {}
	for h in hh.n:
		if not hh.housed(h):
			continue
		var key := Vector2i(int(hh.home[h]), int(hh.unit[h]))
		occ[key] = int(occ.get(key, 0)) + int(hh.weight[h])
	for key in occ:
		var b = game._bld.get(key.x)
		var n: int = int(hh.units_of(b)[key.y]) if b != null else 0
		if int(occ[key]) > n:
			exces[key] = int(occ[key]) - n
	if exces.is_empty():
		_overflow_check = false
		return 0
	var moved := 0
	var h := 0
	while h < hh.n and not exces.is_empty():
		var key := Vector2i(int(hh.home[h]), int(hh.unit[h]))
		if not exces.has(key) or not hh.housed(h):
			h += 1
			continue
		var dest := _find_home(int(hh.size[h]), int(hh.prof[h]), key.x, float(hh.income[h]) * hh.EFFORT_MOVE, false, h)
		if dest < 0:
			h += 1
			continue
		if int(hh.weight[h]) > 1:
			_detach(h, 1, dest)
		else:
			_move_household(h, dest)
		moved += 1
		exces[key] = int(exces[key]) - 1
		if int(exces[key]) <= 0:
			exces.erase(key)
		# h n'avance pas : le même ménage (copies restantes) ou celui qui a pris sa place
		if hh.n > 0 and h < hh.n and Vector2i(int(hh.home[h]), int(hh.unit[h])) != key:
			h += 1
	overflow_moved += moved
	# I-04-05 (D-126 A) : si personne n'a pu être relogé, pas de nouvel essai chaque jour (relevé
	# de tous les ménages) : le prochain débordement ou la fin de mois (revise_leases) le relance.
	_overflow_check = moved > 0 and not exces.is_empty()
	if moved > 0 and game._ev:
		game._ev.post("demenagement", "", moved)
	return moved


## Révision mensuelle des baux (05_03 §C.5) : loyer ← loyer de marché, à 3 % près du loyer du
## bail (1 % en logement social). D-96 A : dans un bâtiment devenu social, un bail au-dessus du
## loyer social y passe directement. Un événement « loyer_modifie » par bâtiment dont le loyer
## moyen change d'au moins 0,5 %.
func revise_leases() -> void:
	_overflow_check = true   # I-04-05 (D-126 A) : débordements restants, nouvel essai une fois par mois
	var par_bld := {}   # id → [ancien Σ, nouveau Σ, copies]
	for h in hh.n:
		var id := int(hh.home[h])
		var b = game._bld.get(id)
		if b == null or not hh.housed(h):
			continue   # I-04-02 : pas de bail sans logement à soi
		var old := float(hh.rent[h])
		var m: float = hh.market_rent(game, b, int(hh.unit[h]))
		var soc := bool(b.get("soc", false))
		var step: float = hh.LEASE_STEP_SOCIAL if soc else hh.LEASE_STEP
		var nr := clampf(m, old * (1.0 - step), old * (1.0 + step))
		if soc and old > m:
			nr = m
		hh.rent[h] = nr
		var w := float(hh.weight[h])
		var a: Array = par_bld.get(id, [0.0, 0.0, 0.0])
		a[0] += old * w
		a[1] += nr * w
		a[2] += w
		par_bld[id] = a
	if game._ev == null:
		return
	for id in par_bld:
		var a: Array = par_bld[id]
		if a[0] > 0.0 and absf(a[1] / a[0] - 1.0) >= 0.005:
			game._ev.emit_record({"kind": "loyer_modifie", "src": "citizens", "ids": {"bld": int(id)},
				"vals": {"n": 1, "ancien": snappedf(a[0] / a[2], 0.01), "nouveau": snappedf(a[1] / a[2], 0.01)}})


## Un nouveau ménage s'installe dans un logement qui a la place. Renvoie le nombre d'arrivants.
## I-02-05 (D-50 A) : un « arrivee » par ménage (hid, bld, personnes) ; motif « attractivite »
## (arrivées du jour) ou « consigne » (remplissage jusqu'à la demande d'installation).
func _add_household(motif: String = "consigne") -> int:
	var p: int = hh.pick_profile(_rng)
	var comp: Array = hh.pick_comp(p, _rng)
	var n: int = int(comp[0]) + int(comp[1]) + int(comp[2])
	# I-02-02 : au-delà du plafond d'agents, le ménage arrive sans agents (poids 1) ; au-delà
	# du plafond d'enregistrements, on fusionne d'abord, puis on refuse l'arrivée.
	var agents := count + n <= indiv_max
	if not agents and hh.n >= HH_RECORDS_MAX:
		if not _fused_frame:
			_fused_frame = true
			fuse()
		if hh.n >= HH_RECORDS_MAX:
			return 0
	# Il cherche un loyer à sa portée (revenu estimé), sinon il ne s'installe pas.
	var est: float = hh.estimate_income(p, comp)
	# I-04-03 : revenu estimé et unités de consommation de la composition (plafond du social, score).
	var uc_a: float = hh.uc_of_comp(comp)
	var jour := today()
	# Lot 5+ (I-04-06, D-127 A) : un ménage qui arrive sans agents tire d'abord ses personnes ; s'il
	# est identique (clé de la fusion, 05_01 §E.2) à un ménage sans agents déjà installé, dont
	# l'immeuble a un logement vacant de son type à un loyer à sa portée, il en devient une copie
	# (poids + 1) au lieu de créer un enregistrement. Les suites de tirage restent les mêmes
	# (générateurs à part pour les personnes et les qualifications).
	var tirage := {}
	var quals := []
	if not agents:
		tirage = draw_people(p, comp, _rng_pers)
		for age in 3:
			for _k in int(comp[[1, 0, 2][age]]):
				quals.append(draw_skill(p, _rng_qual) if age >= 1 else 0)
		var into := _join_identical(p, comp, tirage, quals, jour, est * hh.EFFORT_MOVE)
		if into >= 0:
			var w0 := int(hh.weight[into])
			hh.savings[into] = (float(hh.savings[into]) * w0 + est) / float(w0 + 1)   # D-81 A, en moyenne pondérée
			hh.debt[into] = float(hh.debt[into]) * w0 / float(w0 + 1)
			_reweight(into, w0 + 1)
			joined_total += 1
			if _count_moves and game._ev:
				game._ev.emit_record({"kind": "arrivee", "src": "citizens", "ids": {"hid": int(hh.hid[into]), "bld": int(hh.home[into])},
					"vals": {"n": 1, "personnes": n, "motif": motif, "copie": true}})
			return n
	var home := _find_home(n, p, -1, est * hh.EFFORT_MOVE, false, -1, est, uc_a, int(comp[1]))
	if home < 0:
		home = _find_home(n, p, -1, est * hh.EFFORT_LEAVE * 0.9, false, -1, est, uc_a, int(comp[1]))
	if home < 0:
		return 0
	var h: int = hh.add(home, p, -1, 1, jour)
	hh.size[h] = n   # taille connue avant l'ajout des membres : choix du type de logement
	_take_unit(h)
	hh.size[h] = 0
	sign_lease(h)
	hh.savings[h] = est   # I-03-04 (D-81 A) : un ménage arrive avec un mois de revenu estimé d'épargne
	var hid := int(hh.hid[h])
	var t: Dictionary = tirage if not agents else draw_people(p, comp, _rng_pers)
	var k := 0
	for age in 3:
		for _k in int(comp[[1, 0, 2][age]]):
			var i := _add_agent(home, age, h, -1.0) if agents else _add_person(home, age, h)
			_birth[i] = jour - int(t.days[k])
			_sex[i] = int(t.sex[k])
			_status[i] = status_for(age, age_years(i, jour), false)
			if age >= 1:
				_skill[i] = draw_skill(p, _rng_qual) if agents else int(quals[k])
			k += 1
	if not agents:
		_join_add(h)
	if _count_moves and game._ev:
		game._ev.emit_record({"kind": "arrivee", "src": "citizens", "ids": {"hid": hid, "bld": home},
			"vals": {"n": 1, "personnes": n, "motif": motif}})
	return n


# --- Arrivées en copie d'un ménage identique (lot 5+, I-04-06, D-127 A) ---------------------

## Index des ménages sans agents susceptibles d'accueillir une copie : clé de fusion sans le
## bâtiment → identifiants (hid). Refait une fois par jour, complété par les ménages créés dans
## la journée ; chaque candidat est revérifié à l'emploi (sa clé a pu changer).
var _join_idx := {}
var _join_day := -1
var joined_total := 0                # arrivées devenues copies d'un ménage identique (depuis le début)


## Clé de fusion du ménage h sans son bâtiment (même calcul que fuse()).
func _join_key_of(h: int, day: int) -> Array:
	var sig := []
	for k in hh.size[h]:
		var i: int = hh.member(h, k)
		var a5 := int(floor(float(day - _birth[i]) / float(DEMO_YEAR_DAYS * 5)))
		sig.append((int(_firm[i]) + 1) * 65536 + ((a5 * 8 + int(_status[i])) * 3 + int(_plevel[i])) * 3 + int(_skill[i]))
	sig.sort()
	return [int(hh.prof[h]), int(hh.unit[h]), sig]


## Un ménage peut recevoir des copies arrivantes : sans agents, « Normal », sans chômeur de
## plus d'une année de vie (les copies arrivent au chômage du jour).
func _join_ok(h: int, day: int) -> bool:
	if hh_has_agents(h) or int(hh.hstate[h]) != hh.HS_NORMAL:
		return false
	for k in hh.size[h]:
		var i: int = hh.member(h, k)
		if int(_status[i]) == ST_CHOMEUR and day - int(_unemp[i]) > DEMO_YEAR_DAYS:
			return false
	return true


func _join_add(h: int) -> void:
	if _join_day != today():
		return   # l'index sera refait au prochain emploi
	var day := today()
	if not _join_ok(h, day):
		return
	var key := _join_key_of(h, day)
	if not _join_idx.has(key):
		_join_idx[key] = []
	(_join_idx[key] as Array).append(int(hh.hid[h]))


## Ménage identique (indice) qui peut accueillir la copie arrivante, ou −1.
func _join_identical(p: int, comp: Array, t: Dictionary, quals: Array, day: int, max_rent: float) -> int:
	if _join_day != day:
		_join_day = day
		_join_idx.clear()
		for h in hh.n:
			if _join_ok(h, day):
				var key := _join_key_of(h, day)
				if not _join_idx.has(key):
					_join_idx[key] = []
				(_join_idx[key] as Array).append(int(hh.hid[h]))
	var sig := []
	var k := 0
	for age in 3:
		for _k in int(comp[[1, 0, 2][age]]):
			var days := int(t.days[k])
			var a5 := int(floor(float(days) / float(DEMO_YEAR_DAYS * 5)))
			var st := status_for(age, int(floor(float(days) / float(DEMO_YEAR_DAYS))), false)
			sig.append(((a5 * 8 + st) * 3 + 0) * 3 + int(quals[k]))   # sans entreprise (0 × 65 536), niveau 0
			k += 1
	sig.sort()
	var n := int(comp[0]) + int(comp[1]) + int(comp[2])
	for ty in range(hh.fit_type(n), 3):
		var liste = _join_idx.get([p, ty, sig])
		if liste == null:
			continue
		for hid in liste:
			var h := int(hh.index_of_hid.get(int(hid), -1))
			if h < 0 or not _join_ok(h, day) or _join_key_of(h, day) != [p, ty, sig]:
				continue
			var home := int(hh.home[h])
			if units_free(home, ty) < 1 or float(hh.rent[h]) > max_rent:
				continue
			return h
	return -1


## Arrivées du jour (05_01 §C.7, D-45 A) : logements (places ÷ taille moyenne d'un ménage)
## × ARRIVAL_RATE × attractivité, ARRIVALS_MAX au plus, sans dépasser les logements libres.
func arrivals_wanted() -> int:
	var places := float(game._housing)
	var libres := maxf(0.0, places - float(total()))
	var a: float = attract_force if attract_force >= 0.0 else float(game.attractiveness())
	var n := clampi(int(round(places / HH_MEAN_SIZE * ARRIVAL_RATE * a)), 0, ARRIVALS_MAX)
	return mini(n, int(ceil(libres / HH_MEAN_SIZE)))


## Une étape des arrivées du jour (D-46 A) : la première fixe le nombre du jour, chacune fait
## entrer sa part. Chaque ménage n'entre que s'il trouve un logement abordable. La demande
## d'installation suit (D-49 A). Une étape rejouée, sautée ou dans le désordre ne fait rien.
func on_arrivals(q: int) -> void:
	var t0 := Time.get_ticks_usec()
	var day := today()
	if q == 0:
		if day == _arr_day:
			return
		_arr_day = day
		# Statistiques de la ville (chômage, emplois libres, satisfaction) refaites ici : sinon
		# elles dateraient du dernier rafraîchissement par image (toutes les 0,5 s de temps réel)
		# et les arrivées dépendraient du nombre d'images, pas seulement de la simulation.
		game._compute_stats()
		_arr_n = arrivals_wanted()
		_arr_next = 0
		arrivals_today = 0
	if day != _arr_day or q != _arr_next:
		return
	_arr_next = q + 1
	@warning_ignore("integer_division")
	var k := _arr_n * (q + 1) / ARRIVAL_PARTS - _arr_n * q / ARRIVAL_PARTS
	_fused_frame = false
	for _t in k:
		var n := _add_household("attractivite")
		if n > 0:
			arrivals_today += 1
			game._settle_demand = minf(float(game._settle_demand) + float(n), float(game._housing))
	if q == ARRIVAL_PARTS - 1:
		# Population et paliers à jour avant la fin du jour (une sauvegarde suit la journée) : un
		# palier franchi par les arrivées est atteint le jour même, pas au chargement.
		game._compute_stats()
	arr_us[q] = Time.get_ticks_usec() - t0
	if game:
		game._prof_add("arrivées", arr_us[q])


## Départ de la ville d'une copie du ménage h, décidé par le ménage (I-02-05, D-50 A) : « depart »
## avec son motif ; demande d'installation diminuée (D-14 A). Renvoie le nombre de personnes.
func leave_city(h: int, motif: String, src: String = "citizens", cause: int = -1) -> int:
	var hid := int(hh.hid[h])
	var bld := int(hh.home[h])
	var sans_logement: bool = not hh.housed(h)
	var n := _leave_one(h)
	game._settle_demand = maxf(0.0, float(game._settle_demand) - float(n))
	# I-04-05 (D-124 A) : un ménage hébergé ou à la rue qui part (chômage, étape 40) : sans-abri recomptés
	# le jour même (le parcours de précarité, motif « rue », recompte à la fin de sa boucle).
	if sans_logement and motif != "rue":
		update_homeless()
	if game._ev:
		game._ev.emit_record({"kind": "depart", "src": src, "ids": {"hid": hid, "bld": bld}, "cause": cause,
			"vals": {"n": 1, "personnes": n, "motif": motif}})
	if game.has_method("planete_depart"):
		game.planete_depart(motif)   # planète, étape 6 : une part part vers une ville reliée
	return n


# --- Parcours de précarité (I-04-02, 05_03 §C.7, §C.8) ---------------------------------------

## Places en foyer par bâtiment : capacité existante SHELTER_CAP × niveau × budget.
func shelter_caps() -> Dictionary:
	var out := {}
	for id in game._bld:
		var b: Dictionary = game._bld[id]
		if int(b.kind) == game.S_SHELTER and float(b.get("build", 0.0)) <= 0.0:
			var r: float = game._institutions.rate_of(b) if game._institutions else 1.0   # I-05-02 : × taux d'effectif
			out[id] = int(game.SHELTER_CAP * game.SVC_LV_CAP[game._svc_lv(b)] * game._budget_f(game.S_SHELTER) * r)
	return out


## Personnes hébergées en foyer, par bâtiment.
func shelter_used() -> Dictionary:
	var out := {}
	for h in hh.n:
		if int(hh.hstate[h]) == hh.HS_HEBERGE and int(hh.lodge[h]) == 0:
			var id := int(hh.home[h])
			out[id] = int(out.get(id, 0)) + int(hh.size[h]) * int(hh.weight[h])
	return out


## Personnes à la rue et personnes hébergées (foyer ou tiers), Σ taille × poids.
func homeless_counts() -> Vector2i:
	var rue := 0
	var heb := 0
	for h in hh.n:
		var s := int(hh.hstate[h])
		if s == hh.HS_RUE:
			rue += int(hh.size[h]) * int(hh.weight[h])
		elif s == hh.HS_HEBERGE:
			heb += int(hh.size[h]) * int(hh.weight[h])
	return Vector2i(rue, heb)


## Sans-abri dérivés des ménages (05_03 §C.8) : _homeless = rue + hébergés, _street = rue.
func update_homeless() -> void:
	if game == null:
		return
	var c := homeless_counts()
	game._homeless = float(c.x + c.y)
	game._street = c.x


## Nouvel état du ménage h ; publie les événements du parcours (05_03 §J).
func _set_hstate(h: int, s: int, motif: String = "") -> void:
	if int(hh.hstate[h]) == s:
		return
	hh.hstate[h] = s
	hh.state_since[h] = today()
	if game == null or game._ev == null:
		return
	var w := int(hh.weight[h])
	if s == hh.HS_IMPAYE or s == hh.HS_PROC:
		game._ev.emit_record({"kind": "menage_en_difficulte", "src": "citizens", "ids": {"hid": int(hh.hid[h]), "bld": int(hh.home[h])},
			"vals": {"n": w, "etat": hh.HS_NAMES[s], "arrieres": int(hh.arrears[h]), "dette": snappedf(float(hh.debt[h]), 1.0)}})
	elif s == hh.HS_RUE:
		game._ev.emit_record({"kind": "sans_abri", "src": "citizens", "ids": {"hid": int(hh.hid[h])},
			"vals": {"n": w, "personnes": int(hh.size[h]) * w, "cause": motif}})


## Le ménage h quitte son logement pour un foyer (lodge 0), un tiers (lodge 1, bâtiment de
## l'hôte) ou la rue (dest = −1) : plus de bail, plus d'agents (D-99 A), arriérés effacés (D-101 A).
func _unhouse(h: int, dest: int, s: int, lodge: int, motif: String) -> void:
	_demote(h)
	var old := int(hh.home[h])
	if hh.housed(h):
		_unit_change(old, int(hh.unit[h]), -int(hh.weight[h]))
	if old != dest:
		_move_people(h, old, dest)
	hh.home[h] = dest
	hh.rent[h] = 0.0
	hh.lease_day[h] = -1
	hh.debt[h] = 0.0
	hh.arrears[h] = 0
	hh.aid_h[h] = 0.0
	hh.lodge[h] = lodge
	hh.hstate[h] = hh.HS_EXPULSE   # passage, pour que le nouvel état soit toujours publié
	_set_hstate(h, s, motif)


## Foyer qui a la place pour « np » personnes (le plus de places libres), ou −1.
func _shelter_for(np: int, caps: Dictionary, used: Dictionary) -> int:
	var best := -1
	var best_free := 0
	for id in caps:
		var free := int(caps[id]) - int(used.get(id, 0))
		if free >= np and free > best_free:
			best = id
			best_free = free
	return best


## Ménage logé (Normal) qui a la place pour « np » personnes de plus (12 tirages), ou −1.
func _find_host(h: int, np: int) -> int:
	for _t in 12:
		var g: int = _rng_prec.randi() % hh.n
		if g != h and int(hh.hstate[g]) == hh.HS_NORMAL and int(hh.weight[g]) == 1 and unit_room(g, np):
			return g
	return -1


## Ménage h sans logement trouvé (expulsé, évacué) : foyer, sinon tiers (probabilité 0,4, ménage
## de poids 1), sinon la rue. Renvoie 1 (hébergé) ou 2 (rue).
func _shelter_or_street(h: int, motif: String, caps: Dictionary, used: Dictionary) -> int:
	var np := int(hh.size[h]) * int(hh.weight[h])
	var f := _shelter_for(np, caps, used)
	if f >= 0:
		used[f] = int(used.get(f, 0)) + np
		_unhouse(h, f, hh.HS_HEBERGE, 0, motif)
		return 1
	if int(hh.weight[h]) == 1 and _rng_prec.randf() < hh.HOST_PROB:
		var host := _find_host(h, int(hh.size[h]))
		if host >= 0:
			_unhouse(h, int(hh.home[host]), hh.HS_HEBERGE, 1, motif)
			return 1
	_unhouse(h, -1, hh.HS_RUE, 0, motif)
	return 2


## Relogement des copies du ménage h dans des logements abordables (social d'abord) ; « social » :
## seulement le logement social (depuis la rue). Renvoie les copies relogées ; h peut avoir
## disparu (dernière copie relogée).
func _rehouse_copies(h: int, social: bool) -> int:
	var hid := int(hh.hid[h])
	var n := 0
	for _c in mini(int(hh.weight[h]), MOVE_COPIES):
		var dest := _find_home(int(hh.size[h]), int(hh.prof[h]), -1, float(hh.income[h]) * hh.EFFORT_MOVE, social, h)
		if dest < 0:
			break
		n += 1
		if int(hh.weight[h]) == 1:
			_move_household(h, dest)
			_set_hstate(h, hh.HS_NORMAL)
			break
		var h2 := _detach(h, 1, dest)
		_set_hstate(h2, hh.HS_NORMAL)
		h = int(hh.index_of_hid.get(hid, -1))
		if h < 0:
			break
	return n


## Expulsion au terme de la procédure (05_03 §C.8) : dette effacée (D-101 A) ; chaque copie
## cherche un logement abordable (social d'abord) ; les autres vont en foyer, chez un tiers ou
## à la rue. Un enregistrement « expulsion_locative » (D-103 A).
func _expel(h: int, caps: Dictionary, used: Dictionary) -> void:
	var hid := int(hh.hid[h])
	var bld := int(hh.home[h])
	var w := int(hh.weight[h])
	var arr := int(hh.arrears[h])
	hh.debt[h] = 0.0
	hh.arrears[h] = 0
	expelled_total += w
	var reloges := 0
	for _c in mini(w, MOVE_COPIES):
		var dest := _find_home(int(hh.size[h]), int(hh.prof[h]), bld, float(hh.income[h]) * hh.EFFORT_MOVE, false, h)
		if dest < 0:
			break
		reloges += 1
		if int(hh.weight[h]) == 1:
			_move_household(h, dest)
			_set_hstate(h, hh.HS_NORMAL)
			h = -1
			break
		var h2 := _detach(h, 1, dest)
		_set_hstate(h2, hh.HS_NORMAL)
		h = int(hh.index_of_hid.get(hid, -1))
	var issue := 0
	if h >= 0 and hh.housed(h):
		issue = _shelter_or_street(h, "expulsion", caps, used)
	if game._ev:
		game._ev.emit_record({"kind": "expulsion_locative", "src": "citizens", "ids": {"hid": hid, "bld": bld},
			"vals": {"n": w, "arrieres": arr, "reloges": reloges, "issue": ["reloge", "heberge", "rue"][issue]}})


## Une journée du parcours, après le paiement du loyer (05_03 §C.8, §F.1) : transitions des
## ménages logés, expulsions, puis hébergés et sans-abri par ancienneté.
func _precarity_day() -> void:
	var day := today()
	var expel := []
	for h in hh.n:
		var s := int(hh.hstate[h])
		if s > hh.HS_PROC:
			continue
		var e: float = hh.effort(h)
		var d := float(hh.debt[h])
		if s == hh.HS_NORMAL:
			if e > hh.EFFORT_HIGH or d > 0.0:
				_set_hstate(h, hh.HS_DIFF)
		elif s == hh.HS_DIFF:
			if d > 0.0:
				_set_hstate(h, hh.HS_IMPAYE)
			elif e <= hh.EFFORT_HIGH:
				_set_hstate(h, hh.HS_NORMAL)
		elif s == hh.HS_IMPAYE:
			if d <= 0.0:
				_set_hstate(h, hh.HS_DIFF)
			elif int(hh.arrears[h]) >= hh.PROC_ARREARS:
				_set_hstate(h, hh.HS_PROC)
		elif s == hh.HS_PROC:
			if int(hh.arrears[h]) < 1:
				_set_hstate(h, hh.HS_DIFF)
			elif day - int(hh.state_since[h]) >= hh.PROC_DAYS:
				expel.append(int(hh.hid[h]))
	var caps := shelter_caps()
	var used := shelter_used()
	# Foyer fermé, démoli ou au budget réduit : les derniers arrivés au-delà des places vont à la rue.
	for id in used.keys():
		var over := int(used[id]) - int(caps.get(id, 0))
		if over <= 0:
			continue
		var occ := []
		for h in hh.n:
			if int(hh.hstate[h]) == hh.HS_HEBERGE and int(hh.lodge[h]) == 0 and int(hh.home[h]) == int(id):
				occ.append([-int(hh.state_since[h]), -int(hh.hid[h])])
		occ.sort()
		for o in occ:
			if over <= 0:
				break
			var h := int(hh.index_of_hid.get(-int(o[1]), -1))
			var np := int(hh.size[h]) * int(hh.weight[h])
			_unhouse(h, -1, hh.HS_RUE, 0, "foyer_ferme")
			over -= np
			used[id] = int(used[id]) - np
	for hid in expel:
		var h := int(hh.index_of_hid.get(hid, -1))
		if h >= 0:
			_expel(h, caps, used)
	# Hébergés et sans-abri, par ancienneté (jour d'entrée, puis hid).
	var file := []
	for h in hh.n:
		if int(hh.hstate[h]) >= hh.HS_HEBERGE:
			file.append([int(hh.state_since[h]), int(hh.hid[h])])
	file.sort()
	var p_leave := 1.0 - pow(1.0 - hh.STREET_LEAVE, 1.0 / float(DEMO_YEAR_DAYS))
	for f in file:
		var hid := int(f[1])
		var h := int(hh.index_of_hid.get(hid, -1))
		if h < 0:
			continue
		var s := int(hh.hstate[h])
		var rue: bool = s == hh.HS_RUE
		if _rehouse_copies(h, rue) > 0:
			h = int(hh.index_of_hid.get(hid, -1))
			if h < 0 or hh.housed(h):
				continue
		if s == hh.HS_HEBERGE:
			if int(hh.lodge[h]) == 1 and day - int(hh.state_since[h]) >= hh.HOST_DAYS:
				_unhouse(h, -1, hh.HS_RUE, 0, "fin_hebergement")
			continue
		var np := int(hh.size[h]) * int(hh.weight[h])
		var sh := _shelter_for(np, caps, used)
		if sh >= 0:
			used[sh] = int(used.get(sh, 0)) + np
			_unhouse(h, sh, hh.HS_HEBERGE, 0, "")
			continue
		# Départ de la ville depuis la rue : 0,2 par an démographique, copie par copie.
		for _c in int(hh.weight[h]):
			if _rng_prec.randf() >= p_leave:
				continue
			var last := int(hh.weight[h]) == 1
			leave_city(h, "rue")
			if last:
				break
	update_homeless()


## Ancien nombre de sans-abri (format sans états) : « n » ménages d'une personne à la rue
## (05_03 §L), adultes sans emploi. Renvoie le nombre de ménages créés.
func add_street_households(n: int) -> int:
	var jour := today()
	for _k in n:
		var h: int = hh.add(-1, 0, -1, 1, jour)
		hh.hstate[h] = hh.HS_RUE
		hh.state_since[h] = jour
		var t := draw_people(0, [1, 0, 0], _rng_pers)
		var i := _add_person(-1, 1, h)
		_birth[i] = jour - int(t.days[0])
		_sex[i] = int(t.sex[0])
		_status[i] = status_for(1, age_years(i, jour), false)
		_unemp[i] = jour
		_skill[i] = draw_skill(0, _rng_qual)
	update_homeless()
	return n


# --- Personnes datées (I-02-01) ------------------------------------------------------------

## Jour de jeu courant (le même que l'horloge, même avant son premier pas après un chargement).
func today() -> int:
	return int(floor(game._time / game.day_cycle_s)) if game else 0


## Âge en années de vie (05_01 §C.5) : (jour − naissance) / DEMO_YEAR_DAYS, arrondi en dessous.
func age_years(i: int, day: int) -> int:
	return years_between(_birth[i], day)


## I-05-03 : santé de référence de l'âge et santé de la personne i, dans [0, 1].
static func sante_ref(age: int) -> float:
	return clampf(1.0 - 0.005 * age, 0.0, 1.0)


func sante_dev(i: int) -> float:
	return (int(_sante[i]) - SANTE_ZERO) / 200.0


func sante(i: int, day: int) -> float:
	return clampf(sante_ref(age_years(i, day)) + sante_dev(i), 0.0, 1.0)


## Change la santé de la personne i de « d » (écart borné à [−0,6 ; +0,4]).
func sante_add(i: int, d: float) -> void:
	_sante[i] = clampi(int(round(SANTE_ZERO + 200.0 * clampf(sante_dev(i) + d, -0.6, 0.4))), 8, 208)


static func years_between(birth: int, day: int) -> int:
	return int(floor(float(day - birth) / float(DEMO_YEAR_DAYS)))


## Statut d'après la tranche (_age), l'âge et l'emploi (D-9 A : ni étudiant ni inactif tirés
## pour l'instant ; ils viendront avec le marché du travail, 05_02).
static func status_for(band: int, years: int, employed: bool) -> int:
	match band:
		0:
			return ST_PETITE if years < SCHOOL_AGE else ST_ELEVE
		1:
			return ST_OCCUPE if employed else ST_CHOMEUR
		_:
			return ST_RETRAITE


## Tranche dérivée du statut (05_01 §C.2) : 0 avant 18 ans, 1 actif ou étudiant, 2 retraité.
static func band_of_status(st: int) -> int:
	if st <= ST_ELEVE:
		return 0
	return 2 if st == ST_RETRAITE else 1


## Âges et sexes des membres d'un ménage (D-8 A) [PI]. « comp » : [actifs, enfants, seniors]
## (households.PROFILES). Renvoie {"days": âges en jours de jeu, "sex": 0 femme, 1 homme},
## dans l'ordre de création des agents : enfants, puis actifs, puis seniors.
## - actif : 18 à 63 ans ; profil « Étudiant » : 18 à 25 ans ; senior : 64 à 90 ans ;
## - deux actifs ou deux seniors forment un couple : écart d'âge de COUPLE_GAP ans au plus ;
##   femme-homme, sauf SAME_SEX_SHARE de couples de même sexe (moitié femmes, moitié hommes) ;
## - enfant : 0 à 17 ans, de PARENT_GAP[0] à PARENT_GAP[1] ans de moins que le parent le plus
##   jeune (un parent a donc au plus 62 ans).
## Chaque âge reçoit 0 à 2 jours de plus, tirés : les naissances ne tombent pas toutes le
## même jour, et l'âge en années reste celui tiré.
## Fonction pure du générateur : la migration (save_migrations) l'appelle avec le sien.
static func draw_people(prof: int, comp: Array, rng: RandomNumberGenerator) -> Dictionary:
	var na := int(comp[0])
	var nc := int(comp[1])
	var ns := int(comp[2])
	var lo: int = AGE_ETUDIANT[0] if prof == PROF_ETUDIANT else AGE_ACTIF[0]
	var hi: int = AGE_ETUDIANT[1] if prof == PROF_ETUDIANT else AGE_ACTIF[1]
	if nc > 0:
		hi = mini(hi, ADULT_AGE - 1 + PARENT_GAP[1])   # un enfant de 17 ans au plus 45 ans plus jeune
	var adults := _draw_group(na, lo, hi, rng)
	var seniors := _draw_group(ns, AGE_SENIOR[0], AGE_SENIOR[1], rng)
	var kids := []
	if nc > 0:
		var pa := 999
		for a in adults.ages:
			pa = mini(pa, int(a))
		if adults.ages.is_empty():
			pa = ADULT_AGE + PARENT_GAP[0]
		var klo := maxi(0, pa - PARENT_GAP[1])
		var khi := mini(ADULT_AGE - 1, pa - PARENT_GAP[0])
		khi = maxi(khi, klo)
		for _k in nc:
			kids.append(rng.randi_range(klo, khi))
	var days := []
	var sex := []
	for a in kids:
		days.append(int(a) * DEMO_YEAR_DAYS + rng.randi_range(0, DEMO_YEAR_DAYS - 1))
		sex.append(rng.randi_range(0, 1))
	for g in [adults, seniors]:
		for k in g.ages.size():
			days.append(int(g.ages[k]) * DEMO_YEAR_DAYS + rng.randi_range(0, DEMO_YEAR_DAYS - 1))
			sex.append(int(g.sex[k]))
	return {"days": days, "sex": sex}


## Âges et sexes d'un groupe d'adultes ou de seniors ; les deux premiers forment un couple.
static func _draw_group(n: int, lo: int, hi: int, rng: RandomNumberGenerator) -> Dictionary:
	var ages := []
	var sex := []
	if n <= 0:
		return {"ages": ages, "sex": sex}
	var a0 := rng.randi_range(lo, hi)
	ages.append(a0)
	if n >= 2:
		ages.append(clampi(a0 + rng.randi_range(-COUPLE_GAP, COUPLE_GAP), lo, hi))
		if rng.randf() < SAME_SEX_SHARE:
			var s0 := rng.randi_range(0, 1)
			sex.append(s0)
			sex.append(s0)
		else:
			var s0 := rng.randi_range(0, 1)
			sex.append(s0)
			sex.append(1 - s0)
	else:
		sex.append(rng.randi_range(0, 1))
	for _k in range(2, n):
		ages.append(rng.randi_range(lo, hi))
		sex.append(rng.randi_range(0, 1))
	return {"ages": ages, "sex": sex}


## Passage d'âge d'une personne (05_01 §C.5) : met le statut et la tranche à jour d'après son
## âge au jour « day ». Renvoie [ancien statut, nouveau statut], ou [] sans changement.
## Écrite et testée en I-02-01 (T-DEM-03) ; appelée par demography.gd depuis I-02-03, une
## fois par année de vie, avec les décès et les naissances.
func passage(i: int, day: int) -> Array:
	var old := int(_status[i])
	var years := age_years(i, day)
	var nst := old
	if years < SCHOOL_AGE:
		nst = ST_PETITE
	elif years < ADULT_AGE:
		nst = ST_ELEVE
	elif years < RETIRE_AGE:
		if band_of_status(old) != 1:
			nst = ST_CHOMEUR   # majorité : actif sans emploi, jusqu'à ce qu'il en trouve un
	else:
		nst = ST_RETRAITE
	if nst == old:
		return []
	var band_old := int(_age[i])
	var band_new := band_of_status(nst)
	if band_new != band_old:
		_unassign(i)   # l'école de l'enfant, ou le poste du retraité, est libéré
		if band_old == 1:
			_set_job(i, 0)
		if band_old == 1:
			_adult_count(i, -1)
		if band_new == 1:
			_adult_count(i, 1)
		_age[i] = band_new
		if band_old == 0 and band_new == 1:
			_skill[i] = _skill_at_adult(i)   # I-03-01 (05_02 §C.2) : à 18 ans, selon l'école du quartier
	_status[i] = nst
	_unemp[i] = day if nst == ST_CHOMEUR else -1
	return [old, nst]


## Relevé des logements habitables refait s'il est périmé (I-02-04c : appelé par la démographie
## au relevé du jour, pour que la première recherche de logement ne le refasse pas).
func refresh_homes() -> void:
	if _ids_n != game._bld.size():
		_scan_homes()


## Relevé des logements habitables (et sociaux), refait quand les bâtiments changent.
func _scan_homes() -> void:
	_ids_n = game._bld.size()
	_res_ids.clear()
	_soc_ids.clear()
	for id in game._bld.keys():
		var b: Dictionary = game._bld[id]
		if int(b.kind) != game.Z_RES or game.is_abandoned(b) or float(b.get("build", 0.0)) > 0.0:
			continue
		_res_ids.append(id)
		if bool(b.get("soc", false)):
			_soc_ids.append(id)


## Un logement avec de la place pour « n » personnes du profil « p » (quelques essais au
## hasard). Les profils modestes essaient d'abord le logement social ; les autres n'y ont pas
## droit. max_rent > 0 : loyer maximal accepté. Renvoie -1 si rien ne convient.
func _find_home(n: int, p: int, exclude: int, max_rent: float, social_only := false, h := -1, inc := -1.0, uc := -1.0, kids := -1) -> int:
	if _ids_n != game._bld.size():
		_scan_homes()
	if _res_ids.is_empty():
		return -1
	# I-04-03 (05_03 §C.6) : revenu et unités de consommation du ménage (h), ou donnés (arrivant),
	# ou déduits du loyer maximal ; droit au logement social par le plafond de ressources.
	if h >= 0:
		inc = float(hh.income[h])
		uc = _uc(h)
	if inc <= 0.0:
		inc = maxf(1.0, max_rent / hh.EFFORT_MOVE)
	if uc <= 0.0:
		uc = 1.0 + 0.5 * maxf(0.0, float(n) - 1.0)
	var social: bool = hh.social_eligible(inc, uc)
	var lists: Array = [_soc_ids, _res_ids] if social and not _soc_ids.is_empty() else [_res_ids]
	if social_only:   # I-04-02 : depuis la rue, seulement le logement social (05_03 §C.8)
		if not social or _soc_ids.is_empty():
			return -1
		lists = [_soc_ids]
	var ctx := _seek_ctx(h, kids)
	for li in lists.size():
		var ids: Array = lists[li]
		var cand := []   # [id, score]
		for _try in 12:
			var id: int = ids[_rng.randi() % ids.size()]
			if id == exclude or not game._bld.has(id):
				continue
			var b: Dictionary = game._bld[id]
			if game.is_abandoned(b) or float(b.get("build", 0.0)) > 0.0 or (bool(b.get("soc", false)) and not social):
				continue
			_seek_mark(b)   # I-04-03 (§C.9) : un ménage en recherche vise ce quartier
			# I-04-01 : un logement vacant du bon type (05_03 §C.6).
			var t := vacant_type(id, n)
			if t < 0:
				continue
			if max_rent <= 0.0:
				return id
			var r: float = hh.market_rent(game, b, t)
			if r <= max_rent:
				cand.append([id, _home_score(id, b, r, inc, ctx)])
		if not cand.is_empty():
			return _logit_pick(cand)
	return -1


## I-04-03 (05_03 §C.6) : ce que le score lit du ménage h (−1 : arrivant) : bâtiments de travail
## des actifs occupés, enfants, quartier d'avant.
func _seek_ctx(h: int, kids: int) -> Dictionary:
	var works := []
	var k := kids > 0
	var q := -1
	if h >= 0:
		for m in hh.size[h]:
			var i: int = hh.member(h, m)
			if int(_age[i]) == 0:
				k = true
			elif int(_age[i]) == 1 and int(_job[i]) == 1:
				var w := int(_work[i])
				if _firm[i] >= 0 and game._economy:
					var f = game._economy.firms.get(int(_firm[i]))
					if f != null:
						w = int(f.bld)
				if w >= 0:
					works.append(w)
		var hb = game._bld.get(int(hh.home[h]))
		if hb != null:
			q = (int(hb.z) / int(game.Q_SIZE)) * int(game.N / game.Q_SIZE) + int(hb.x) / int(game.Q_SIZE)
	return {"works": works, "kids": k, "q": q}


## Score d'un logement (05_03 §C.6) : loyer, qualité, trajets, école, sécurité, calme, quartier.
func _home_score(id: int, b: Dictionary, r: float, inc: float, ctx: Dictionary) -> float:
	var nn: int = game.N * game.N
	var cell: int = int(b.z) * game.N + int(b.x)
	var s: float = hh.SC_RENT * r / maxf(1.0, inc) + hh.SC_QUAL * hh.quality(game, b)
	var works: Array = ctx.works
	if not works.is_empty():
		var tot := 0.0
		for w in works:
			tot += minutes_est(id, int(w))
		s += hh.SC_TRIP * tot / float(works.size()) / 60.0
	if bool(ctx.kids) and game._cov.size() >= 2 * nn:
		s += hh.SC_SCHOOL * clampf(float(game._cov[nn + cell]), 0.0, 1.0)
	if game._crime.size() > cell:
		s += hh.SC_SAFE * (1.0 - clampf(float(game._crime[cell]), 0.0, 1.0))
	var nuis := 0.0
	if game._pollution.size() > cell and game._noise.size() > cell:
		nuis = clampf(0.5 * (minf(float(game._pollution[cell]), 1.0) + minf(float(game._noise[cell]), 1.0)), 0.0, 1.0)
	s += hh.SC_CALM * (1.0 - nuis)
	var q := (int(b.z) / int(game.Q_SIZE)) * int(game.N / game.Q_SIZE) + int(b.x) / int(game.Q_SIZE)
	if int(ctx.q) == q:
		s += hh.SC_HOOD
	return s


## I-04-03 (05_03 §K, T-LOG-04) : par quartier, [personnes, enfants scolarisables (élèves)],
## pondérés, d'après le domicile de chaque personne (à jour dès qu'un ménage déménage).
func quarter_counts() -> Array:
	var qn: int = int(game.N / game.Q_SIZE)
	var pop := PackedInt32Array()
	var kids := PackedInt32Array()
	pop.resize(qn * qn)
	kids.resize(qn * qn)
	for i in n_pers:
		var b = game._bld.get(int(_home[i]))
		if b == null:
			continue
		var q := (int(b.z) / int(game.Q_SIZE)) * qn + int(b.x) / int(game.Q_SIZE)
		var w := _w(i)
		pop[q] += w
		if int(_status[i]) == ST_ELEVE:
			kids[q] += w
	return [pop, kids]


## I-04-03 (05_03 §C.9) : un ménage en recherche vise le quartier du bâtiment « b » (compté
## une fois par tirage, 1/12 de recherche).
func _seek_mark(b: Dictionary) -> void:
	var qn: int = int(game.N / game.Q_SIZE)
	if _q_seek.size() != qn * qn:
		_q_seek.resize(qn * qn)
		_q_seek.fill(0.0)
	_q_seek[(int(b.z) / int(game.Q_SIZE)) * qn + int(b.x) / int(game.Q_SIZE)] += 1.0 / 12.0


## I-04-03 (05_03 §C.9, §C.10) : une fois par jour, avant les recherches du jour : tension par
## quartier d'après les recherches de la veille ÷ logements vacants ; ménages en recherche et
## logements vacants de la ville (demande résidentielle). Les compteurs de la veille repartent à 0.
func _housing_market_day() -> void:
	var qn: int = int(game.N / game.Q_SIZE)
	if _q_seek.size() != qn * qn:
		_q_seek.resize(qn * qn)
		_q_seek.fill(0.0)
	var vac := PackedFloat32Array()
	vac.resize(qn * qn)
	vac.fill(0.0)
	var total_vac := 0
	if _ids_n != game._bld.size():
		_scan_homes()
	for id in _res_ids:
		var b = game._bld.get(id)
		if b == null:
			continue
		var u: PackedInt32Array = hh.units_of(b)
		var libres := 0
		for t in 3:
			libres += maxi(0, int(u[t]) - units_used(id, t))
		total_vac += libres
		vac[(int(b.z) / int(game.Q_SIZE)) * qn + int(b.x) / int(game.Q_SIZE)] += float(libres)
	var tension := PackedFloat32Array()
	tension.resize(qn * qn)
	for q in qn * qn:
		tension[q] = clampf(float(_q_seek[q]) / maxf(1.0, float(vac[q])), 0.0, 2.0)
	vacant_units = total_vac
	var sans_toit := 0
	for h in hh.n:
		if not hh.housed(h):
			sans_toit += int(hh.weight[h])
	seekers = _seek_fail + sans_toit
	_seek_fail = 0
	_q_seek.fill(0.0)
	if game.has_method("land_day"):
		game.land_day(tension)


## D-109 A : choix au hasard, chaque candidat pondéré par exp((score − meilleur) ÷ LOGIT_T).
func _logit_pick(cand: Array) -> int:
	var best := -1e12
	for c in cand:
		best = maxf(best, float(c[1]))
	var tot := 0.0
	var ws := []
	for c in cand:
		var w := exp((float(c[1]) - best) / hh.LOGIT_T)
		ws.append(w)
		tot += w
	var x := _rng.randf() * tot
	for k in cand.size():
		x -= float(ws[k])
		if x <= 0.0:
			return int(cand[k][0])
	return int(cand[cand.size() - 1][0])


## Unités de consommation du ménage h (05_02 §C.5) : 1 pour le premier de 14 ans et plus, 0,5
## pour les suivants, 0,3 par enfant de moins de 14 ans.
func _uc(h: int) -> float:
	var day := today()
	var u := 0.0
	for m in hh.size[h]:
		var i: int = hh.member(h, m)
		var ans := int(floor(float(day - _birth[i]) / float(DEMO_YEAR_DAYS)))
		u += (1.0 if u == 0.0 else 0.5) if ans >= 14 else 0.3
	return maxf(1.0, u)


## Le ménage h (toutes ses copies) s'installe dans le logement « dest » (mêmes emplois, mêmes habitudes).
## I-04-01 : « n_for » > 0 : taille à loger (ménage qui va s'agrandir : couple) ; sinon sa taille.
func _move_household(h: int, dest: int, n_for: int = -1) -> void:
	var old: int = hh.home[h]
	var w := int(hh.weight[h])
	# I-04-01 : le logement quitté est libéré ; le nouveau est pris avec un nouveau bail.
	var t_new := vacant_type(dest, n_for if n_for > 0 else int(hh.size[h]), w)
	var loge: bool = hh.housed(h)
	if loge:
		_unit_change(old, int(hh.unit[h]), -w)
	_move_people(h, old, dest)
	hh.home[h] = dest
	_take_unit(h, t_new)
	sign_lease(h)
	if not loge:
		_set_hstate(h, hh.HS_NORMAL)   # I-04-02 : hébergé ou à la rue, relogé (05_03 §C.8)
	# I-03-02 (05_02 §C.4) : démission d'un titulaire dont le trajet dépasse le maximum depuis
	# le nouveau logement ; il cherchera plus près.
	var eco = game._economy
	if eco:
		for k in hh.size[h]:
			var i: int = hh.member(h, k)
			var f = eco.firms.get(_firm[i]) if _firm[i] >= 0 else null
			if f != null and minutes_est(dest, int(f.bld)) > eco.MAX_TRIP:
				fire(i, "demission")


## Les personnes du ménage h passent du bâtiment « old » au bâtiment « dest » (−1 : la rue) ;
## les comptes pondérés par bâtiment suivent.
func _move_people(h: int, old: int, dest: int) -> void:
	var w := int(hh.weight[h])
	for k in hh.size[h]:
		var i: int = hh.member(h, k)
		_home_n[old] = int(_home_n.get(old, w)) - w
		_home_n[dest] = int(_home_n.get(dest, 0)) + w
		if _age[i] == 1:
			_home_adults[old] = int(_home_adults.get(old, w)) - w
			_home_adults[dest] = int(_home_adults.get(dest, 0)) + w
			if _job[i] == 1:
				_home_emp[old] = int(_home_emp.get(old, w)) - w
				_home_emp[dest] = int(_home_emp.get(dest, 0)) + w
		_home[i] = dest
		_cmin[i] = -1.0   # nouveau trajet, recalculé


## I-04-03 (05_03 §F.1, D-113 A) : chaque jour, un tiers des ménages fait ses comptes : ceux
## dont l'identifiant tombe dans le tiers du jour, si bien que chacun revoit sa situation une
## fois par année démographique (3 jours). Un ménage qui a un motif (§C.6) cherche un logement.
func _daily_moves() -> void:
	_mv = Vector2i()
	var day := today()
	var file := []
	for h in hh.n:
		if posmod(int(hh.hid[h]), DEMO_YEAR_DAYS) == posmod(day, DEMO_YEAR_DAYS) and hh.housed(h):
			file.append(int(hh.hid[h]))
	for hid in file:
		var h := int(hh.index_of_hid.get(hid, -1))
		if h >= 0:
			consider_move(h)
	var moved := _mv.x
	if game._ev and moved > 0:
		game._ev.post("demenagement", "", moved)
	# I-02-05 (D-50 A) : arrivées et départs ne sont plus agrégés ici ; chacun a son
	# enregistrement par ménage (_add_household, leave_city).


## I-04-03 (05_03 §C.6) : motif de déménagement du ménage h, ou "" : taux d'effort > 40 %,
## surpeuplement, logement insalubre, trajet d'un actif > 60 min, meilleure qualité à loyer
## comparable (0,05 par an).
func move_motif(h: int) -> String:
	if hh.effort(h) > hh.EFFORT_MOVE:
		return "effort"
	if int(hh.size[h]) > int(hh.UNIT_CAP[int(hh.unit[h])]):
		return "surpeuplement"
	var home := int(hh.home[h])
	var b = game._bld.get(home)
	if b != null and (float(b.get("hp", 100.0)) < hh.INSALUBRE_HP or (not bool(b.get("power", true)) and not bool(b.get("water", true)))):
		return "insalubre"
	if game._economy:
		for m in hh.size[h]:
			var i: int = hh.member(h, m)
			if int(_age[i]) == 1 and int(_firm[i]) >= 0:
				var f = game._economy.firms.get(int(_firm[i]))
				if f != null and minutes_est(home, int(f.bld)) > hh.MAX_TRIP_MOVE:
					return "trajet"
	# I-07-05 (05_06 §C.7) : stress > 0,6 → probabilité de déménager + 30 % (même tirage).
	if _rng.randf() < hh.QUALITY_MOVE * (1.3 if game._satisf and game._satisf.stressed(home) else 1.0):
		return "qualite"
	return ""


## Un ménage fait ses comptes. Renvoie 0 (reste), 1 (déménage en ville) ou 2 (quitte la ville).
## I-02-02 : dans un ménage pondéré, chaque copie (MOVE_COPIES au plus par passage) décide
## pour elle-même ; une copie qui déménage est détachée en un ménage de poids 1 (05_01 §E.2).
## Renvoie 1 si au moins une copie a déménagé, sinon 2 si au moins une est partie.
## I-04-03 : seulement avec un motif (§C.6) ; le choix suit le score (_find_home).
const MOVE_COPIES := 20
func consider_move(h: int) -> int:
	if not hh.housed(h):
		return 0   # I-04-02 : hébergés et sans-abri suivent le parcours de précarité
	var motif := move_motif(h)
	if motif == "":
		return 0
	var e: float = hh.effort(h)
	var inc: float = hh.income[h]
	var max_rent: float = inc * hh.EFFORT_MOVE
	if motif == "effort":
		max_rent = inc * (e - 0.05)   # au moins 5 points de mieux
	elif motif == "qualite":
		max_rent = minf(max_rent, float(hh.rent[h]) * 1.05)   # loyer comparable
	var q0: float = hh.quality(game, game._bld[int(hh.home[h])]) if game._bld.has(int(hh.home[h])) else 0.0
	var res := 0
	for _c in mini(int(hh.weight[h]), MOVE_COPIES):
		var dest := _find_home(int(hh.size[h]), int(hh.prof[h]), hh.home[h], max_rent, false, h)
		if dest >= 0 and motif == "qualite" and hh.quality(game, game._bld[dest]) < q0 + hh.QUALITY_GAP:
			dest = -1   # pas d'écart de qualité important : il reste
			break
		if dest >= 0:
			_mv.x += 1
			moved_motifs[motif] = int(moved_motifs.get(motif, 0)) + 1
			if hh.weight[h] == 1:
				_move_household(h, dest)
				return 1
			_detach(h, 1, dest)
			res = 1
			continue
		_seek_fail += 1
		# I-04-05 (D-123 A) : en impayé ou en procédure, pas de départ : le ménage suit le parcours
		# de précarité (05_03 §C.8 : seule la rue mène à un départ) ; il peut encore déménager.
		if motif == "effort" and e > hh.EFFORT_LEAVE and int(hh.hstate[h]) <= hh.HS_DIFF and _rng.randf() < 0.5:
			_mv.y += 1
			var last: bool = hh.weight[h] == 1
			leave_city(h, "effort")
			if res == 0:
				res = 2
			if last:
				break
		elif hh.weight[h] == 1:
			break
	return res


## Ajoute un agent (start < 0 : heure de départ tirée au hasard).
## « pid » : identifiant lu dans une sauvegarde (format 11) ; −1 : nouvel identifiant.
func _add_agent(home: int, age: int, h: int, start: float, pid: int = -1) -> int:
	_ensure_cap(n_pers + 1)
	# I-02-02 : les agents occupent les premiers indices ; la première personne sans agent
	# laisse sa place et passe en fin de table.
	if n_pers > count:
		_move_record(count, n_pers)
	n_pers += 1
	var i := count
	count += 1
	_init_person(i, home, age, h, pid)
	_start[i] = start if start >= 0.0 else clampf(_rng.randfn(7.9 if age == 1 else 8.1, 0.6), 5.5, 10.5)
	_mode[i] = _pick_mode(home, age, -1.0)
	hh.add_member(h, i)
	_home_n[home] = int(_home_n.get(home, 0)) + 1
	if age == 1:
		ind_adults += 1
		_home_adults[home] = int(_home_adults.get(home, 0)) + 1
	return i


## I-02-02 : ajoute une personne sans agent au ménage h (ménage sans agents ; son poids est
## déjà posé). Pas de trajets, pas de tirage dans les générateurs des agents.
func _add_person(home: int, age: int, h: int, pid: int = -1) -> int:
	_ensure_cap(n_pers + 1)
	var i := n_pers
	n_pers += 1
	_init_person(i, home, age, h, pid)
	_start[i] = 8.0
	_mode[i] = FOOT
	hh.add_member(h, i)
	var w := int(hh.weight[h])
	_home_n[home] = int(_home_n.get(home, 0)) + w
	grp_total += w
	if age == 1:
		grp_adults += w
		_home_adults[home] = int(_home_adults.get(home, 0)) + w
	return i


## Tableaux agrandis pour « need » personnes.
func _ensure_cap(need: int) -> void:
	if _home.size() >= need:
		return
	var n := maxi(need, maxi(1024, _home.size() * 2))
	_home.resize(n)
	_pid.resize(n)
	_age.resize(n)
	_birth.resize(n)
	_sex.resize(n)
	_status.resize(n)
	_hurt.resize(n)
	_unemp.resize(n)
	_lfail.resize(n)
	_sante.resize(n)
	_job.resize(n)
	_mode.resize(n)
	_state.resize(n)
	_timer.resize(n)
	_start.resize(n)
	_last_day.resize(n)
	_hh.resize(n)
	_work.resize(n)
	_skill.resize(n)
	_plevel.resize(n)
	_firm.resize(n)
	_hired.resize(n)
	_laid.resize(n)
	_cmin.resize(n)
	_dest.resize(n)
	_park.resize(n)
	_pw.resize(n)


## Valeurs de départ de la personne i (sans les compteurs, ni le ménage).
func _init_person(i: int, home: int, age: int, h: int, pid: int) -> void:
	_pid[i] = pid if pid > 0 else game._registry.new_id("pid")
	_pid_idx[_pid[i]] = i
	_home[i] = home
	_age[i] = age
	_job[i] = 0
	# I-02-01 : valeurs par défaut cohérentes avec la tranche ; l'arrivée et le chargement
	# écrivent ensuite la date de naissance et le sexe tirés ou lus.
	var jour := today()
	_birth[i] = jour - DEMO_YEAR_DAYS * [8, 40, 75][clampi(age, 0, 2)]
	_sex[i] = 0
	_status[i] = [ST_ELEVE, ST_CHOMEUR, ST_RETRAITE][clampi(age, 0, 2)]
	_hurt[i] = -1
	_unemp[i] = jour if age == 1 else -1
	_lfail[i] = 0
	_sante[i] = SANTE_ZERO
	_state[i] = HOME
	_timer[i] = 0.0
	_last_day[i] = -1
	_work[i] = -1
	_skill[i] = 0
	_plevel[i] = 0
	_firm[i] = -1
	_hired[i] = -1
	_laid[i] = -1
	_cmin[i] = -1.0
	_dest[i] = -1
	_park[i] = -1
	_pw[i] = 0.0
	_hh[i] = h


## Recopie la personne « last » à l'indice « i » (retrait par échange, place des agents).
func _move_record(last: int, i: int) -> void:
	_pid[i] = _pid[last]
	_pid_idx[_pid[i]] = i
	_home[i] = _home[last]
	_age[i] = _age[last]
	_birth[i] = _birth[last]
	_sex[i] = _sex[last]
	_status[i] = _status[last]
	_hurt[i] = _hurt[last]
	_unemp[i] = _unemp[last]
	_lfail[i] = _lfail[last]
	_sante[i] = _sante[last]
	_job[i] = _job[last]
	_mode[i] = _mode[last]
	_state[i] = _state[last]
	_timer[i] = _timer[last]
	_start[i] = _start[last]
	_last_day[i] = _last_day[last]
	_hh[i] = _hh[last]
	_work[i] = _work[last]
	_skill[i] = _skill[last]
	_plevel[i] = _plevel[last]
	_firm[i] = _firm[last]
	_hired[i] = _hired[last]
	_laid[i] = _laid[last]
	_cmin[i] = _cmin[last]
	_dest[i] = _dest[last]
	_park[i] = _park[last]
	_pw[i] = _pw[last]
	hh.rename_member(_hh[i], last, i)


## Moyen de transport selon le trajet et la desserte en bus du logement (réévalué à
## chaque départ : une ligne supprimée renvoie ses passagers vers la voiture).
## « minutes » : durée du trajet prévu (-1 : celle du logement).
## Mode d'un trajet. Phase 3b : le bus seulement si une même ligne a un arrêt près du
## logement ET près de la destination (« dest », bâtiment) ; sinon voiture, deux-roues, taxi
## ou marche selon la durée.
## I-06-01 : mode d'un trajet par coût généralisé et logit (mobility.gd) ; sans module, la
## règle de la révision 17 (_pick_mode).
func _choose_mode(i: int, age: int, minutes: float, dest: int, regular: bool) -> int:
	if game and game._mobility:
		return game._mobility.choose(i, int(_home[i]), dest, minutes, regular)
	return _pick_mode(int(_home[i]), age, minutes, dest)


## Règle de la révision 17 : mode de départ d'un agent créé (avant son premier trajet) et
## référence de la part modale (T-MOB-14, sonde sonde_l6_modes.gd).
func _pick_mode(home: int, age: int, minutes: float, dest := -1) -> int:
	var hb = game._bld.get(home)
	if hb == null:
		return FOOT
	if minutes < 0.0:
		minutes = hb.get("commute", 15.0)
	var db = game._bld.get(dest) if dest >= 0 else null
	var link := false
	if db != null and game._fleet:
		link = not game._fleet.link(int(hb.road), int(db.road)).is_empty()
	var r := _rng_mob.randf()
	if age == 0:
		if link and minutes >= 12.0 and r < 0.5:
			return BUS
		return FOOT if _rng_mob.randf() < 0.8 else CAR
	if minutes < 8.0:
		return FOOT if r < 0.7 else (BIKE if r < 0.85 else CAR)
	if link and r < 0.45:
		return BUS
	r = _rng_mob.randf()
	if r < 0.64:
		return CAR
	if r < 0.78 and minutes < 30.0:
		return BIKE
	if r < 0.82:
		return TAXI
	return CAR if minutes > 25.0 else FOOT


## Un ménage quitte la ville (ou son logement) : tous ses membres partent, toutes copies
## comprises. Renvoie leur nombre (taille × poids).
func _remove_household(h: int) -> int:
	var n := 0
	var w := int(hh.weight[h])
	if hh.housed(h):
		_unit_change(int(hh.home[h]), int(hh.unit[h]), -w)   # I-04-01 : logements libérés
	var agents := hh_has_agents(h)
	while hh.size[h] > 0:
		if agents:
			_remove_agent(hh.max_member(h))
		else:
			_remove_person(hh.max_member(h))
		n += w
	var moved: int = hh.remove(h)
	if moved >= 0:
		for k in hh.size[h]:
			_hh[hh.member(h, k)] = h
	return n


func _remove_agent(i: int) -> void:
	_count_state(i, -1)
	_leave_post(i)
	_unassign(i)
	_release_park(i)
	var home := _home[i]
	_home_n[home] = int(_home_n.get(home, 1)) - 1
	if _age[i] == 1:
		ind_adults -= 1
		_home_adults[home] = int(_home_adults.get(home, 1)) - 1
		if _job[i] == 1:
			ind_employed -= 1
			_home_emp[home] = int(_home_emp.get(home, 1)) - 1
	hh.remove_member(_hh[i], i)
	_pid_idx.erase(_pid[i])
	var last := count - 1
	if i != last:
		_move_record(last, i)
	count = last
	# I-02-02 : la dernière personne sans agent comble la place laissée en fin d'agents.
	var lastp := n_pers - 1
	if lastp != last:
		_move_record(lastp, last)
	n_pers = lastp


## I-02-02 : le ménage d'agents h devient un ménage sans agents (poids 1) : trajets, lieu de
## travail et place de stationnement abandonnés, emploi gardé ; chaque membre passe dans la
## partie « personnes sans agent » de la table (échange avec le dernier agent).
func _demote(h: int) -> void:
	if not hh_has_agents(h):
		return
	for _j in hh.size[h]:
		var i := -1   # le plus grand indice d'agent parmi les membres (les autres sont déjà passés)
		for m in hh.size[h]:
			var x: int = hh.member(h, m)
			if x < count and x > i:
				i = x
		if i < 0:
			break
		_count_state(i, -1)
		_unassign(i)
		_release_park(i)
		_state[i] = HOME
		var last := count - 1
		if i != last:
			_swap_records(i, last)
		count = last
		# La personne est maintenant à l'indice « last » = count : première sans agent.
		if _age[last] == 1:
			ind_adults -= 1
			grp_adults += 1
			if _job[last] == 1:
				ind_employed -= 1
				grp_employed += 1
		grp_total += 1


## Échange les personnes a et b (indices, liens des ménages et table des pid suivent).
func _swap_records(a: int, b: int) -> void:
	_ensure_cap(n_pers + 1)
	var tmp := n_pers
	_move_record(a, tmp)
	_move_record(b, a)
	_move_record(tmp, b)


## I-02-02 : retire une personne sans agent (indice ≥ count), avec tout son poids.
func _remove_person(i: int) -> void:
	_leave_post(i)
	var w := _w(i)
	var home := _home[i]
	_home_n[home] = int(_home_n.get(home, w)) - w
	grp_total -= w
	if _age[i] == 1:
		grp_adults -= w
		_home_adults[home] = int(_home_adults.get(home, w)) - w
		if _job[i] == 1:
			grp_employed -= w
			_home_emp[home] = int(_home_emp.get(home, w)) - w
	hh.remove_member(_hh[i], i)
	_pid_idx.erase(_pid[i])
	var lastp := n_pers - 1
	if i != lastp:
		_move_record(lastp, i)
	n_pers = lastp


## Une copie du ménage h quitte la ville : le poids baisse de 1 (le ménage disparaît s'il
## n'en reste qu'une). Renvoie le nombre de personnes parties.
func _leave_one(h: int) -> int:
	if hh.weight[h] > 1:
		_reweight(h, int(hh.weight[h]) - 1)
		return int(hh.size[h])
	return _remove_household(h)


## Nouveau poids du ménage sans agents h ; les comptes pondérés suivent.
func _reweight(h: int, w: int) -> void:
	var d := w - int(hh.weight[h])
	if d == 0:
		return
	hh.weight[h] = w
	if hh.housed(h):
		_unit_change(int(hh.home[h]), int(hh.unit[h]), d)   # I-04-01 : une copie = un logement
	for k in hh.size[h]:
		var i: int = hh.member(h, k)
		var home := _home[i]
		_home_n[home] = int(_home_n.get(home, 0)) + d
		grp_total += d
		if _age[i] == 1:
			grp_adults += d
			_home_adults[home] = int(_home_adults.get(home, 0)) + d
			if _job[i] == 1:
				grp_employed += d
				_home_emp[home] = int(_home_emp.get(home, 0)) + d
				if _firm[i] >= 0 and game and game._economy:
					game._economy.reweight(_firm[i], int(_plevel[i]), d)   # I-03-01 : titulaires pondérés (INV-03)


## 05_01 §E.2 : « k » copies du ménage pondéré h sont détachées en un nouveau ménage de poids
## k, logé en « dest » (mêmes personnes : naissance, sexe, statut, emploi). Renvoie son indice.
func _detach(h: int, k: int, dest: int) -> int:
	_reweight(h, int(hh.weight[h]) - k)
	# I-02-04c (D-41 A) : même tiers que le ménage d'origine, traité le même jour démographique.
	var h2: int = hh.add(dest, int(hh.prof[h]), -1, k, int(hh.formed[h]), posmod(int(hh.hid[h]), DEMO_YEAR_DAYS), DEMO_YEAR_DAYS)
	for m in hh.size[h]:
		var src: int = hh.member(h, m)
		var i := _add_person(dest, int(_age[src]), h2)
		_birth[i] = _birth[src]
		_sex[i] = _sex[src]
		_status[i] = _status[src]
		_hurt[i] = _hurt[src]
		_unemp[i] = _unemp[src]
		_lfail[i] = _lfail[src]
		_sante[i] = _sante[src]
		_skill[i] = _skill[src]
		_laid[i] = _laid[src]
		if _job[src] == 1:
			# I-03-01 : les copies détachées gardent le poste (même entreprise, même niveau) ;
			# le poids retiré au ménage d'origine vient d'être rendu par _reweight.
			if _firm[src] >= 0 and take_post(i, _firm[src], int(_plevel[src])):
				_hired[i] = _hired[src]
			elif _firm[src] < 0:
				_set_job(i, 1)
		_status[i] = _status[src]
		_unemp[i] = _unemp[src]
	hh.income[h2] = hh.income[h]
	hh.savings[h2] = hh.savings[h]   # I-03-04 : épargne et dette par copie, identiques
	hh.debt[h2] = hh.debt[h]
	hh.arrears[h2] = hh.arrears[h]
	# I-04-01 : au même logement, les copies gardent leur type et leur bail ; ailleurs, nouveau
	# logement et nouveau bail.
	if dest == int(hh.home[h]) and not hh.housed(h):
		# I-04-02 : copies restées au foyer, chez le tiers ou à la rue : même état, sans logement.
		hh.unit[h2] = hh.unit[h]
		hh.rent[h2] = 0.0
		hh.lease_day[h2] = -1
		hh.hstate[h2] = hh.hstate[h]
		hh.state_since[h2] = hh.state_since[h]
		hh.lodge[h2] = hh.lodge[h]
	elif dest == int(hh.home[h]):
		_take_unit(h2, int(hh.unit[h]))
		hh.rent[h2] = hh.rent[h]
		hh.lease_day[h2] = hh.lease_day[h]
		hh.hstate[h2] = hh.hstate[h]   # I-04-02 : même logement, même situation
		hh.state_since[h2] = hh.state_since[h]
	else:
		_take_unit(h2)
		sign_lease(h2)
	return h2


# --- Naissances et décès (I-02-03) : appelées par demography.gd seulement (règle C-14) -----

## Naissance dans le ménage h (toutes ses copies) : une personne de la tranche 0, née le jour
## « day », agent si le ménage a des agents. « start » : heure de départ, tirée par
## demography.gd. Renvoie l'indice de la nouvelle personne.
func born(h: int, sex: int, day: int, start: float) -> int:
	var home: int = hh.home[h]
	var i := _add_agent(home, 0, h, start) if hh_has_agents(h) else _add_person(home, 0, h)
	_birth[i] = day
	_sex[i] = sex
	_status[i] = ST_PETITE
	_unemp[i] = -1
	return i


## Décès de la personne i, avec toutes les copies de son ménage (son poids) : retirée de la
## table, poste ou école libéré. Renvoie le nombre de personnes retirées.
func die(i: int) -> int:
	var w := _w(i)
	if i < count:
		_remove_agent(i)
	else:
		_remove_person(i)
	return w


## Après un décès dans le ménage h : vide, il est retiré (logement libéré) ; sans adulte, ses
## enfants quittent la ville, placés en famille (D-15 A). Renvoie le nombre d'enfants placés.
## Les indices des ménages peuvent changer : l'appelant retrouve les siens par leur hid.
func after_death(h: int) -> int:
	if hh.size[h] == 0:
		_remove_household(h)
		return 0
	for k in hh.size[h]:
		if _age[hh.member(h, k)] != 0:
			return 0
	return _remove_household(h)


## 05_01 §E.2 : « k » copies (1 ≤ k ≤ poids) de la personne i. Si k est sous le poids, ces
## copies sont détachées en un ménage de poids k, au même logement. Renvoie l'indice de la
## personne dans le ménage de poids k.
func split(i: int, k: int) -> int:
	var h := _hh[i]
	if k >= int(hh.weight[h]):
		return i
	var m := -1
	for x in hh.size[h]:
		if hh.member(h, x) == i:
			m = x
	var h2 := _detach(h, k, int(hh.home[h]))
	return hh.member(h2, m)


## Blessé grave (05_01 §C.4 bis) : il reste chez lui jusqu'au jour « until » (pas de trajet) ;
## il garde son poste ou son école.
func set_hurt(i: int, until: int) -> void:
	_hurt[i] = until


# --- Formation et séparation des ménages (I-02-04) : appelées par demography.gd seulement ---
# (règle C-14). Les personnes déplacées sont dans des ménages de poids 1 : la démographie
# détache d'abord une copie (split) d'un ménage pondéré (D-26 A).

## La personne i (ménage de poids 1) passe dans le ménage h (poids 1, même sorte : avec ou
## sans agents) : comptes par logement, logement et trajet suivent ; son emploi, son école
## et son agent restent. Son ancien ménage, s'il est vide, est retiré (les indices des
## ménages peuvent alors changer : l'appelant retrouve les siens par leur hid).
func move_person(i: int, h: int) -> void:
	var src := _hh[i]
	if src == h:
		return
	assert(hh.weight[src] == 1 and hh.weight[h] == 1, "move_person : ménages de poids 1 seulement")
	assert(hh.size[h] == 0 or (i < count) == hh_has_agents(h), "move_person : ménages de même sorte seulement")
	var old := _home[i]
	var dest: int = hh.home[h]
	if old != dest:
		_home_n[old] = int(_home_n.get(old, 1)) - 1
		_home_n[dest] = int(_home_n.get(dest, 0)) + 1
		if _age[i] == 1:
			_home_adults[old] = int(_home_adults.get(old, 1)) - 1
			_home_adults[dest] = int(_home_adults.get(dest, 0)) + 1
			if _job[i] == 1:
				_home_emp[old] = int(_home_emp.get(old, 1)) - 1
				_home_emp[dest] = int(_home_emp.get(dest, 0)) + 1
		_home[i] = dest
		_cmin[i] = -1.0   # nouveau trajet, recalculé
	hh.remove_member(src, i)
	hh.add_member(h, i)
	_hh[i] = h
	if hh.size[src] == 0:
		_remove_household(src)


## Nouveau ménage d'une personne pour i (ménage de poids 1), au logement « dest », profil
## « p ». Renvoie l'identifiant stable (hid) du nouveau ménage.
func new_household_for(i: int, dest: int, p: int, day: int) -> int:
	# I-02-04c (D-41 A) : même tiers que le ménage quitté (départ du foyer, séparation).
	var h2: int = hh.add(dest, p, -1, 1, day, posmod(int(hh.hid[_hh[i]]), DEMO_YEAR_DAYS), DEMO_YEAR_DAYS)
	var hid2: int = hh.hid[h2]
	hh.size[h2] = 1   # taille connue avant l'arrivée de la personne : choix du type de logement
	_take_unit(h2)
	hh.size[h2] = 0
	move_person(i, h2)
	h2 = int(hh.index_of_hid[hid2])
	sign_lease(h2)
	return hid2


## Le ménage h (poids 1) s'installe au logement « dest » (déménagement entier, comme
## consider_move).
func relocate(h: int, dest: int, n_for: int = -1) -> void:
	_move_household(h, dest, n_for)


## Ménage h (poids 1) avec agents réduit en ménage sans agents (05_01 §E.2), avant de
## l'unir à un ménage sans agents. Les indices des personnes changent : retrouver par pid.
func demote_household(h: int) -> void:
	_demote(h)


## Partenaire venu de l'extérieur (§C.6) : une personne adulte nouvelle, née le jour
## « birth_day », de sexe « sex », sans emploi, dans le ménage h (poids 1). Agent si le
## ménage a des agents et qu'il reste de la place sous le plafond ; sinon le ménage passe
## d'abord sans agents. Renvoie l'indice de la personne.
func add_partner(h: int, sex: int, birth_day: int, start: float) -> int:
	var hid0: int = hh.hid[h]
	if hh_has_agents(h) and count >= indiv_max:
		_demote(h)
		h = int(hh.index_of_hid[hid0])
	var home: int = hh.home[h]
	var i := _add_agent(home, 1, h, start) if hh_has_agents(h) else _add_person(home, 1, h)
	_birth[i] = birth_day
	_sex[i] = sex
	_status[i] = ST_CHOMEUR
	_unemp[i] = today()
	return i


## La personne i (poids 1) quitte la ville seule (décohabitation ou séparation sans
## logement) : retirée avec son poste ou son école ; son ménage, s'il est vide, est retiré.
## Renvoie le nombre de personnes parties.
func leave_person(i: int) -> int:
	var h := _hh[i]
	var hid0: int = hh.hid[h]
	var w := die(i)
	var h2 := int(hh.index_of_hid.get(hid0, -1))
	if h2 >= 0 and hh.size[h2] == 0:
		_remove_household(h2)
	return w


## Un échec de départ du foyer de plus pour la personne i (05_01 §D, `leave_fail`). Renvoie
## le nouveau compte.
func leave_failed(i: int) -> int:
	_lfail[i] = mini(255, int(_lfail[i]) + 1)
	return int(_lfail[i])


func clear_leave_fail(i: int) -> void:
	_lfail[i] = 0


## Profil du ménage h (households.PROFILES), recalculé par la démographie (§C.6).
func set_profile(h: int, p: int) -> void:
	hh.prof[h] = p


## Relevé du jour pour demography.gd (lecture seule, une passe) : ménages dont l'identifiant,
## modulo DEMO_YEAR_DAYS, vaut « slot ». Pour chacun : hid, nombre de membres, poids, puis
## par membre : pid, âge en années, sexe, statut, 1 s'il a une école ou un poste (sinon 0).
const SNAP_HH := 3
const SNAP_MEM := 5
func demo_snapshot(slot: int, day: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var hid_a: PackedInt32Array = hh.hid
	var size_a: PackedByteArray = hh.size
	var mem_a: PackedInt32Array = hh.mem
	var w_a: PackedInt32Array = hh.weight
	var mm: int = hh.MAX_MEM
	for h in hh.n:
		var hid := hid_a[h]
		if posmod(hid, DEMO_YEAR_DAYS) != slot:
			continue
		var n := int(size_a[h])
		out.append(hid)
		out.append(n)
		out.append(w_a[h])
		for k in n:
			var i := mem_a[h * mm + k]
			out.append(_pid[i])
			out.append(maxi(0, int(floor(float(day - _birth[i]) / float(DEMO_YEAR_DAYS)))))
			out.append(_sex[i])
			out.append(_status[i])
			out.append(1 if _work[i] >= 0 else 0)
	return out


## 05_01 §E.2 : les ménages sans agents de même logement, profil et signature (membres par
## tranche d'âge de 5 ans et par statut) sont fusionnés, leurs poids additionnés. Les comptes
## pondérés ne changent pas (mêmes personnes). Renvoie le nombre de ménages fusionnés.
func fuse() -> int:
	var t0 := Time.get_ticks_usec()
	var day := today()
	var seen := {}
	var merged := 0
	var h := 0
	while h < hh.n:
		if hh_has_agents(h):
			h += 1
			continue
		var sig := []
		for k in hh.size[h]:
			var i: int = hh.member(h, k)
			# I-03-01 : mêmes postes (entreprise, niveau) et même qualification, sinon les
			# titulaires d'une entreprise changeraient en fusionnant (INV-03).
			var a5 := int(floor(float(day - _birth[i]) / float(DEMO_YEAR_DAYS * 5)))
			sig.append((int(_firm[i]) + 1) * 65536 + ((a5 * 8 + int(_status[i])) * 3 + int(_plevel[i])) * 3 + int(_skill[i]))
		sig.sort()
		var key := [hh.home[h], int(hh.prof[h]), int(hh.unit[h]), int(hh.hstate[h]) * 2 + int(hh.lodge[h]), sig]   # I-04-01 : même type de logement ; I-04-02 : même état
		var into: int = int(hh.index_of_hid.get(int(seen.get(key, -1)), -1))
		if into < 0 or into == h:
			seen[key] = hh.hid[h]
			h += 1
			continue
		var w := int(hh.weight[h])
		# I-03-04 : épargne et dette des copies fusionnées, en moyenne pondérée.
		var wi := float(hh.weight[into])
		var tot := wi + float(w)
		hh.savings[into] = (float(hh.savings[into]) * wi + float(hh.savings[h]) * w) / tot
		hh.debt[into] = (float(hh.debt[into]) * wi + float(hh.debt[h]) * w) / tot
		hh.arrears[into] = clampi(int(floor(float(hh.debt[into]) / maxf(1.0, float(hh.rent[into])))), 0, 255)
		_remove_household(h)   # le dernier ménage prend la place de h : h n'avance pas
		into = int(hh.index_of_hid.get(int(seen[key]), -1))
		_reweight(into, int(hh.weight[into]) + w)
		merged += 1
	if game:
		game._prof_add("ménages (fusion)", Time.get_ticks_usec() - t0)
	return merged


## Un actif de plus (d = 1) ou de moins (d = −1) : la personne i, avec son poids.
func _adult_count(i: int, d: int) -> void:
	var home := _home[i]
	if i < count:
		ind_adults += d
		_home_adults[home] = int(_home_adults.get(home, 0)) + d
	else:
		var w := _w(i)
		grp_adults += d * w
		_home_adults[home] = int(_home_adults.get(home, 0)) + d * w


func _set_job(i: int, v: int) -> void:
	if v == 0 and _firm[i] >= 0:
		_leave_post(i)   # I-03-01 : sans emploi, plus de poste dans une entreprise
	if _job[i] == v:
		return
	_job[i] = v
	var home := _home[i]
	var d := 1 if v == 1 else -1
	if i < count:
		ind_employed += d
	else:
		d *= _w(i)   # I-02-02 : personne sans agent, avec le poids de son ménage
		grp_employed += d
	_home_emp[home] = int(_home_emp.get(home, 0)) + d
	# I-02-01 : statut et date d'entrée au chômage suivent l'emploi.
	if _status[i] == ST_OCCUPE or _status[i] == ST_CHOMEUR:
		_status[i] = ST_OCCUPE if v == 1 else ST_CHOMEUR
		_unemp[i] = -1 if v == 1 else today()


# --- Postes et qualifications (I-03-01, 05_02 §C.2, §E) ----------------------------------

## Qualification à l'arrivée selon le profil du ménage [PI] : probabilités des niveaux 0, 1, 2.
## Modeste, intermédiaire, aisé (05_02 §C.2) ; étudiant, retraité, monoparental : D-57 A.
const SKILL_DIST := [[0.60, 0.35, 0.05], [0.15, 0.60, 0.25], [0.05, 0.30, 0.65],
	[0.20, 0.60, 0.20], [0.15, 0.60, 0.25], [0.60, 0.35, 0.05]]


static func draw_skill(p: int, rng: RandomNumberGenerator) -> int:
	var d: Array = SKILL_DIST[clampi(p, 0, SKILL_DIST.size() - 1)]
	var r := rng.randf()
	if r < float(d[0]):
		return 0
	return 1 if r < float(d[0]) + float(d[1]) else 2


## Qualification d'une personne née en ville, à 18 ans : selon la couverture scolaire de son
## quartier (0 : comme un ménage modeste ; 1 : 0 / 60 / 40 %) [PI].
func _skill_at_adult(i: int) -> int:
	var cov := 0.0
	var hb = game._bld.get(_home[i]) if game else null
	var nn: int = game.N * game.N if game else 0
	if hb != null and game._cov.size() >= 2 * nn:
		cov = clampf(float(game._cov[nn + int(hb.z) * game.N + int(hb.x)]), 0.0, 1.0)
	# I-07-03 (05_06 §C.4) : bibliothèque à portée, + 0,02 par année scolaire sur 15 ans à
	# l'acquis moyen, soit + 0,04 sur la couverture scolaire (edu n'est pas encore suivi) [PI].
	if hb != null and game and game._social and game._social.library_near(hb):
		cov = minf(1.0, cov + LIB_EDU)
	var p2 := 0.05 + 0.35 * cov
	var p1 := 0.35 + 0.25 * cov
	var r := _rng_qual.randf()
	return 2 if r < p2 else (1 if r < p2 + p1 else 0)


## La personne i (avec son poids) prend le poste de niveau « lvl » de l'entreprise « fid » et
## devient « actif occupé » ; un agent a désormais le local pour lieu de travail. Renvoie false
## si l'entreprise n'existe pas. Ne contrôle pas les postes libres : c'est l'appelant.
func take_post(i: int, fid: int, lvl: int) -> bool:
	if _firm[i] >= 0:
		_leave_post(i)
	var eco = game._economy if game else null
	if eco == null or not eco.take(fid, lvl, _w(i), _pid[i]):
		return false
	_firm[i] = fid
	_plevel[i] = lvl
	_hired[i] = today()
	_set_job(i, 1)
	if i < count:
		_unassign(i)
		_assign(i)
	return true


## La personne i quitte son poste (sans changer son statut : voir _set_job).
func _leave_post(i: int) -> void:
	var fid := _firm[i]
	if fid < 0:
		return
	_firm[i] = -1
	if game and game._economy:
		game._economy.release(fid, int(_plevel[i]), _w(i), _pid[i])
	_plevel[i] = 0
	_hired[i] = -1
	if i < count and _age[i] == 1:
		_unassign(i)


## La personne i perd son emploi (motif : reduction, fermeture, reseau, demission, local).
## I-03-02 : un événement « licenciement » par personne (avec son poids), dont l'identifiant est
## gardé (_laid) : c'est la cause d'un départ pour chômage (05_01 §C.7). Renvoie son poids.
func fire(i: int, motif: String, cause: int = -1) -> int:
	var w := _w(i)
	var fid := _firm[i]
	var pid := _pid[i]
	var hid := int(hh.hid[_hh[i]])
	_set_job(i, 0)
	if fid >= 0 and game and game._ev:
		_laid[i] = game._ev.emit_record({"kind": "licenciement", "src": "economie", "cause": cause,
			"ids": {"pid": pid, "fid": fid, "hid": hid}, "vals": {"n": w, "motif": motif}})
	return w


## I-03-02 : la personne i est embauchée par l'entreprise « fid » au niveau « lvl » (l'appelant,
## economy._recruit, a vérifié les postes libres). Événement « embauche ».
func hire(i: int, fid: int, lvl: int, minutes: float) -> bool:
	if not take_post(i, fid, lvl):
		return false
	if game._ev:
		game._ev.emit_record({"kind": "embauche", "src": "economie",
			"ids": {"pid": _pid[i], "fid": fid, "hid": int(hh.hid[_hh[i]])},
			"vals": {"n": _w(i), "niveau": lvl, "salaire": post_wage(i), "trajet": snappedf(minutes, 0.1)}})
	return true


## Cause d'un départ pour chômage du ménage h : le dernier licenciement de ses membres (−1 si
## aucun n'est connu, par exemple un chômeur arrivé sans emploi).
func layoff_cause(h: int) -> int:
	var best := -1
	for k in hh.size[h]:
		best = maxi(best, int(_laid[hh.member(h, k)]))
	return best


## Tous les titulaires de l'entreprise « fid » perdent leur poste. Renvoie leur nombre (Σ poids).
func lose_posts(fid: int, motif: String, cause: int = -1) -> int:
	var eco = game._economy if game else null
	var f = eco.firms.get(fid) if eco else null
	if f == null:
		return 0
	var n := 0
	for pid in (f.staff as Array).duplicate():
		var i := int(_pid_idx.get(pid, -1))
		if i >= 0 and _firm[i] == fid:
			n += fire(i, motif, cause)
	return n


## Salaire mensuel net du poste de la personne i (0 sans poste).
func post_wage(i: int) -> float:
	if _firm[i] < 0 or game == null or game._economy == null:
		return 0.0
	var f = game._economy.firms.get(_firm[i])
	return float(f.wage[_plevel[i]]) if f != null else 0.0


## Un poste libre pour la personne i dans l'entreprise f : le niveau le plus élevé qui ne
## dépasse pas sa qualification et a au moins « w » postes libres ; −1 s'il n'y en a pas.
func level_for(i: int, f: Dictionary, w: int) -> int:
	for l in range(int(_skill[i]), -1, -1):
		if int(f.open[l]) - int(f.held[l]) >= w:
			return l
	return -1


## Compteurs instantanés (au travail, en sortie). Les compteurs « dehors » (à pied, en
## voiture, en bus) sont pondérés par le temps : voir _process_inner.
func _count_state(i: int, d: int) -> void:
	var s := _state[i]
	if s == WORK:
		_work_i += d
	elif s == FUN:
		_fun_i += d


func _go(i: int, s: int, hours: float) -> void:
	_count_state(i, -1)
	_state[i] = s
	_timer[i] = hours
	_count_state(i, 1)


## Fin de journée (city_life.gd) : revenus des ménages, déménagements ; tous les FUSE_DAYS
## jours, fusion des ménages sans agents identiques (I-02-02).
## Optimisation v1.0 : quatre étapes d'horloge (city_life), placées sur des images différentes ;
## aucune ne garde de rang de personne ou de ménage pour la suivante.
const PARTS := 4


func on_day() -> void:
	for k in PARTS:
		on_part(k)


func on_part(k: int) -> void:
	var t0 := Time.get_ticks_usec()
	match k:
		0:
			_housing_market_day()   # I-04-03 : tension et valeur foncière d'après les recherches de la veille
			if game and game._mobility:
				game._mobility.on_day()   # I-06-01 : voitures des ménages (nouveaux, révision du mois, ventes)
		1:
			hh.compute(self)
		2:
			_day_budget()
		3:
			_day_moves()
	if game:
		game._prof_add("ménages (jour)", Time.get_ticks_usec() - t0)


func _day_budget() -> void:
	# I-03-04 (05_02 §C.5, §F.1) : une journée de budget (épargne, dette, impayés) ; les dépenses
	# du jour, par quartier, sont transmises aux commerces pour le lendemain.
	for h in hh.budget_day(game._month_len() if game else 30):
		if game and game._ev:
			game._ev.emit_record({"kind": "budget_menace", "src": "citizens", "ids": {"hid": int(hh.hid[h]), "bld": int(hh.home[h])},
				"vals": {"n": 1, "dette": snappedf(float(hh.debt[h]), 1.0), "mois": int(hh.arrears[h])}})
	if game and game._economy:
		game._economy.take_spending(hh.spend_q_food, hh.spend_q_leis)
	if game and game._aids:
		game._aids.on_day()   # I-05-04 : aide d'urgence, avant les transitions du parcours
	_precarity_day()   # I-04-02 (05_03 §C.8, §F.1) : transitions après le paiement du loyer
	_admin_draw()
	if _overflow_check:
		_resolve_overflow()


func _day_moves() -> void:
	_daily_moves()
	if n_pers > count and today() % FUSE_DAYS == 0:
		fuse()
	_day_work_due = true   # destinations et employeurs : à l'image suivante (moins d'à-coup)
	_count_moves = true   # à partir du premier jour complet, arrivées et départs comptent
	_ids_n = -1           # nouveaux logements, logements sociaux : relevé rafraîchi


func _process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_process_inner(delta)
	if game:
		game._prof_add("habitants", Time.get_ticks_usec() - t0)


func _process_inner(_delta: float) -> void:
	if game == null:
		return
	# 1. Remplissage (I-02-02, D-10 A ; I-02-05, D-49 A) : des ménages entiers arrivent tant que
	# la population (Σ taille × poids) est sous la demande d'installation et qu'ils trouvent un
	# logement, au plus 60 par image. En jeu, la demande suit la population et ceci ne fait
	# rien ; c'est la consigne des outils, des tests et des anciennes sauvegardes. Agents
	# jusqu'à indiv_max, ménages sans agents au-delà. I-02-05 (D-50 A) : plus de départ au
	# hasard quand la population dépasse la demande ; les départs sont des décisions de ménages.
	var target := int(maxf(0.0, float(game._settle_demand)))
	var steps := 0
	_fused_frame = false
	while total() < target and steps < 60:
		if _add_household() == 0:
			break
		steps += 1
	# Plafond d'agents abaissé en cours de partie (outils de test) : les ménages des derniers
	# agents deviennent des ménages sans agents (mêmes personnes, mêmes identifiants).
	steps = 0
	while count > indiv_max + hh.MAX_MEM and steps < 60:
		_demote(_hh[count - 1])
		steps += 1
	if _day_work_due:
		_day_work_due = false
		_scan_dest()
		_check_work()
	# 2. Emplois (I-03-02, 05_02 §C.4) : embauches et licenciements sont décidés chaque jour par
	# les entreprises (economy.on_day) ; ici, seulement les vitesses et les durées de trajet.
	if _dest_n != game._bld.size():
		_scan_dest()
	_speed = clampf(float(game._sim.stat_avg_speed), 2.0, 25.0) if game._sim and game._sim.vehicle_count() > 20 else 10.0
	_refresh_cmin()
	adults = ind_adults + int(round(grp_adults))
	employed = ind_employed + int(round(grp_employed))
	game._pop = total()   # I-02-02 : population affichée = somme des ménages, à chaque image (INV-01)
	var scale := (count + grp_total) / count if count > 0 else 1.0
	at_work = int(round(_work_i * scale))
	at_fun = int(round(_fun_i * scale))
	# 4. Emplois du temps (un lot d'agents par image). Chaque agent rattrape exactement le
	# temps écoulé depuis son dernier passage : un trajet plus court que ce délai (fréquent
	# en x8) est bien commencé ET terminé, et le temps passé dehors est compté au prorata.
	# Ainsi le nombre de piétons et de voitures ne dépend pas de la vitesse du jeu.
	var dt_h: float = float(game._frame_dt) * maxf(game._sim_speed, 0.0) * 24.0 / game.day_cycle_s * BATCHES
	if count == 0 or dt_h <= 0.0:
		return  # en pause : on garde les compteurs tels quels (les rues ne se vident pas)
	var hour: float = game._hour
	var day := int(game._time / game.day_cycle_s)
	var weekend := day % 7 >= 5
	var size := ceili(count / float(BATCHES))
	var from := _batch * size
	var to := mini(count, from + size)
	for i in range(from, to):
		_step_agent(i, dt_h, hour, day, weekend)
	_batch = (_batch + 1) % BATCHES
	if _batch == 0:
		# Fin d'un tour complet : moyenne du temps passé dehors sur la période, étendue aux
		# habitants en groupes (mêmes habitudes que les agents).
		walkers = int(round(_acc_out[FOOT] * scale))
		drivers = int(round(_acc_out[CAR] * scale))
		riders = int(round(_acc_out[BUS] * scale))
		cyclists = int(round(_acc_out[BIKE] * scale))
		taxis = int(round(_acc_out[TAXI] * scale))
		_acc_out = [0.0, 0.0, 0.0, 0.0, 0.0]


## Fait vivre un agent pendant « e » heures de jeu : départs, trajets, arrivées, retours.
func _step_agent(i: int, e: float, hour: float, day: int, weekend: bool) -> void:
	var left := e
	var outside := 0.0
	for _k in 6:
		var s := _state[i]
		if s == HOME:
			if _hurt[i] > day:
				break   # I-02-03 : blessé grave, il reste chez lui
			var age := _age[i]
			# I-02-03 : la petite enfance (0 à 2 ans) ne va pas à l'école (T-DEM-02).
			var works := (age == 1 and _job[i] == 1) or (age == 0 and _status[i] != ST_PETITE)
			if works and not weekend and _last_day[i] != day and hour >= _start[i] and hour < _start[i] + 1.5:
				_last_day[i] = day
				# Enfant sans place dans une école : il reste à la maison ce jour-là.
				if _work[i] < 0 and not _assign(i):
					continue
				var mins := _trip_minutes(i)
				_mode[i] = _choose_mode(i, age, mins, _work[i], true)
				_go(i, TO_WORK, clampf(mins / 60.0, 0.1, 1.5))
				_emit(i, _home[i], _work[i], P_SCHOOL if age == 0 else P_WORK)
				continue
			# I-06-03 : consultation servie → trajet « santé » vers la clinique (8 h – 18 h).
			if hour >= 8.0 and hour < 18.0 and health_due.has(_pid[i]):
				var cl := int(health_due[_pid[i]])
				health_due.erase(_pid[i])
				if game._bld.has(cl) and _go_place(i, age, cl, P_HEALTH):
					continue
			# I-06-03 : démarche tirée le matin (_admin_draw), faite aux heures des guichets.
			if not weekend and hour >= ADMIN_HOURS[0] and hour < ADMIN_HOURS[1] and admin_due.has(_pid[i]):
				var ad := _nearest_admin(i)
				admin_due.erase(_pid[i])
				if ad >= 0 and _go_place(i, age, ad, P_ADMIN):
					continue
			if hour > 9.5 and hour < 20.5:
				# Courses, promenade, café : plus souvent le week-end et pour ceux sans travail.
				var p := 0.16 if weekend else (0.1 if not works else 0.02)
				if game._social:   # I-07-02 (05_06 §C.3) : loisirs, sociabilité, budget
					p *= game._social.out_factor(i)
				if _rng_mob.randf() < p * e:
					var fun := _pick_fun(i)
					_dest[i] = fun
					var fm := _minutes_to(_home[i], fun) if fun >= 0 else 60.0 * _travel_hours(_home[i]) * 0.7
					_mode[i] = _choose_mode(i, age, fm, fun, false)
					_go(i, TO_FUN, clampf(fm / 60.0, 0.1, 1.5))
					if fun >= 0:
						_emit(i, _home[i], fun, P_SHOP if int(game._bld[fun].kind) == game.Z_COM else P_LEISURE)
					continue
			break
		var travelling := s == TO_WORK or s == TO_HOME or s == TO_FUN
		var t := _timer[i]
		if t > left:
			_timer[i] = t - left
			if travelling:
				outside += left
			break
		left -= t
		if travelling:
			outside += t
		match s:
			TO_WORK:
				_go(i, WORK, 7.0 if _age[i] == 0 else _rng_mob.randf_range(7.5, 9.5))
			WORK:
				# I-06-03 : un actif fait sa démarche en sortant du travail, si les guichets sont ouverts.
				var adw := -1
				if not weekend and hour < ADMIN_HOURS[1] and admin_due.has(_pid[i]):
					adw = _nearest_admin(i)
				if adw >= 0:
					admin_due.erase(_pid[i])
					_dest[i] = adw
					var am := _minutes_to(_work[i], adw)
					_mode[i] = _choose_mode(i, _age[i], am, adw, false)
					_go(i, TO_FUN, clampf(am / 60.0, 0.1, 1.5))
					_emit(i, _work[i], adw, P_ADMIN)
				else:
					_go(i, TO_HOME, clampf(_trip_minutes(i) / 60.0, 0.1, 1.5))
					_emit(i, _work[i], _home[i], P_HOME)
			TO_FUN:
				_go(i, FUN, _rng_mob.randf_range(1.0, 3.0))
				if game._social:
					game._social.visit(i, _dest[i], hour)   # I-07-02 : même lieu, même heure
			FUN:
				var fd := _dest[i]
				if game._social:
					game._social.leave(fd)
				_go(i, TO_HOME, clampf((_minutes_to(_home[i], fd) if fd >= 0 else 60.0 * _travel_hours(_home[i]) * 0.7) / 60.0, 0.1, 1.5))
				if fd >= 0:
					_emit(i, fd, _home[i], P_HOME)
				_dest[i] = -1
			TO_HOME:
				_go(i, HOME, 0.0)
				break
		if left <= 0.0:
			break
	if outside > 0.0:
		_acc_out[_mode[i]] += outside / e


## I-06-03 : départ vers un lieu (santé, démarche) ; le retour suit le chemin des loisirs.
func _go_place(i: int, age: int, dest: int, purpose: int) -> bool:
	var fm := _minutes_to(_home[i], dest)
	if fm < 0.0:
		return false
	_dest[i] = dest
	_mode[i] = _choose_mode(i, age, fm, dest, false)
	_go(i, TO_FUN, clampf(fm / 60.0, 0.1, 1.5))
	_emit(i, _home[i], dest, purpose)
	return true


## I-06-03 : chaque jour ouvré, chaque adulte simulé a ADMIN_PER_MONTH ÷ 22 chance d'avoir une
## démarche à faire (1 par mois en moyenne, 05_05 §C.1). Non faite en ADMIN_KEEP jours : abandonnée.
func _admin_draw() -> void:
	var day := today()
	for pid in admin_due.keys():
		if day - int(admin_due[pid]) > ADMIN_KEEP or not _pid_idx.has(pid):
			admin_due.erase(pid)
			admin_missed += 1
	if day % 7 >= 5:
		return
	var p := ADMIN_PER_MONTH / 22.0
	for i in count:
		if _age[i] == 1 and _rng_mob.randf() < p:
			admin_due[_pid[i]] = day


func _nearest_admin(i: int) -> int:
	var hb = game._bld.get(_home[i])
	if hb == null:
		return -1
	var best := -1
	var best_d := 1 << 30
	for id in _admin_ids:
		if not game._bld.has(id):
			continue
		var d := _cells_between(int(hb.road), int(game._bld[id].road))
		if d >= 0 and d < best_d:
			best_d = d
			best = id
	return best


# --- Phase 3a : lieux, trajets, stationnement ---------------------------------------------

func _zero_trips() -> Array:
	var t := []
	for _p in PURPOSES:
		t.append([0.0, 0.0, 0.0, 0.0, 0.0])
	return t


## Relevé des destinations : employeurs et leurs postes, écoles et leurs places, commerces,
## lieux de loisirs, parkings publics. Refait chaque jour et quand les bâtiments changent.
func _scan_dest() -> void:
	_dest_n = game._bld.size()
	_job_ids.clear()
	_school_ids.clear()
	_shop_ids.clear()
	_leis_ids.clear()
	_admin_ids.clear()
	_lot_ids.clear()
	_posts.clear()
	var eco = game._economy
	for id in game._bld.keys():
		var b: Dictionary = game._bld[id]
		var k := int(b.kind)
		if k == game.Z_RES or int(b.road) < 0:
			continue
		if k >= game.Z_COM and k <= game.Z_AGRI:
			if game.is_abandoned(b):
				continue
			# I-03-01 : postes ouverts de l'entreprise du local (0 si le local est vacant).
			var fd: Dictionary = eco.firm_at(id) if eco else {}
			var posts: float = float(int(fd.open[0]) + int(fd.open[1]) + int(fd.open[2])) if not fd.is_empty() else 0.0
			if posts >= 1.0:
				_job_ids.append(id)
				_posts[id] = posts
			if k == game.Z_COM and posts >= 1.0:
				_shop_ids.append(id)
		elif k == game.S_SCHOOL:
			_school_ids.append(id)
			# I-05-02 : places × taux d'effectif (05_04 §C.1)
			var r: float = game._institutions.rate_of(b) if game._institutions else 1.0
			_posts[id] = float(game.SVC_CAPACITY[game.S_SCHOOL]) * float(game.SVC_LV_CAP[game._svc_lv(b)]) * float(game._budget_f(game.S_SCHOOL)) * r
		elif k in game.LEISURE or (k in game.ACTIVITY and not game.is_abandoned(b) and float(b.get("build", 0.0)) <= 0.0):
			_leis_ids.append(id)   # I-07-03 : bibliothèque et salle des fêtes sont des lieux d'activité
		if k in [game.S_HEALTH, game.S_POLICE, game.S_FIRE, game.S_SHELTER] and int(b.road) >= 0:
			_admin_ids.append(id)
		elif k == game.S_PARKING:
			_lot_ids.append(id)
	for id in _park_n.keys():
		if not game._bld.has(id):
			_park_n.erase(id)


## Places (postes ou élèves) qu'un bâtiment offre aux agents : le reste va aux habitants en groupes.
func _slots(id: int) -> int:
	var p: float = _posts.get(id, 0.0)
	var b = game._bld.get(id)
	if b == null:
		return 0
	# I-03-01 : les postes d'une entreprise sont communs aux agents et aux personnes sans agent
	# (titulaires pondérés) ; les places d'école restent partagées au prorata.
	var share := 1.0 if int(b.kind) != game.S_SCHOOL else float(count) / maxf(1.0, count + grp_total)
	return int(ceil(p * share))


## Distance en cases de route entre deux cases (estimée tant que l'itinéraire n'est pas calculé).
func _cells_between(a: int, b: int) -> int:
	var R = game._routes
	if R == null or a < 0 or b < 0:
		return 30
	var d: int = R.dist_or_estimate(a, b)
	return d


## Durée d'un trajet de « cells » cases (même règle que la fiche : 5 min de marche et de
## stationnement, distances × 8 car la carte est une ville en réduction, bus −20 %).
func _minutes(cells: int, home: int) -> float:
	if cells < 0:
		return 60.0   # destination inaccessible par la route
	var m: float = 5.0 + cells * float(game.CELL) * 8.0 / _speed / 60.0
	var hb = game._bld.get(home)
	if hb != null and game._cov.size() > 0:
		m *= 1.0 - 0.2 * float(game._cov[5 * game.N * game.N + int(hb.z) * game.N + int(hb.x)])
	return m


func _minutes_to(home: int, dest: int) -> float:
	var hb = game._bld.get(home)
	var db = game._bld.get(dest)
	if hb == null or db == null:
		return 30.0
	return _minutes(_cells_between(int(hb.road), int(db.road)), home)


## D-88 A : durée de trajet pour les décisions de l'économie (embauche, démission). Toujours
## l'estimation de routes.gd (distance à vol d'oiseau × 1,25), jamais le champ exact : celui-ci
## dépend du cache et du budget de calcul de l'image, donc de l'histoire de la session, et
## deux chargements du même fichier ne prendraient plus les mêmes décisions (T-INT-09).
func minutes_est(home: int, dest: int) -> float:
	var hb = game._bld.get(home)
	var db = game._bld.get(dest)
	if hb == null or db == null or game._routes == null or int(hb.road) < 0 or int(db.road) < 0:
		return 30.0
	return _minutes(game._routes.estimate(int(hb.road), int(db.road)), home)


## Durée du trajet domicile → travail ou école de l'agent.
func _trip_minutes(i: int) -> float:
	if _cmin[i] >= 0.0:
		return _cmin[i]
	if _work[i] >= 0:
		_cmin[i] = _minutes_to(_home[i], _work[i])
		return _cmin[i]
	return 60.0 * _travel_hours(_home[i])


## Donne son lieu de travail (actif : le local de l'entreprise de son poste, I-03-01) ou une
## école (enfant : la plus proche parmi quelques écoles tirées au sort qui ont encore une
## place) à l'agent. Renvoie false s'il n'y en a pas.
func _assign(i: int) -> bool:
	if _work[i] >= 0:
		return true
	var child := _age[i] == 0
	if not child and _firm[i] >= 0:
		# I-03-01 : le lieu de travail est le local de l'entreprise du poste.
		var f = game._economy.firms.get(_firm[i]) if game._economy else null
		if f == null or not game._bld.has(int(f.bld)):
			return false
		var fb: int = int(f.bld)
		_work[i] = fb
		_work_n[fb] = int(_work_n.get(fb, 0)) + 1
		_cmin[i] = _minutes_to(_home[i], fb)
		work_assigned += 1
		return true
	if not child:
		return false   # I-03-02 : sans poste, pas de lieu de travail ; l'embauche vient de l'entreprise
	var ids: Array = _school_ids
	var hb = game._bld.get(_home[i])
	if ids.is_empty() or hb == null:
		return false
	var hr: int = int(hb.road)
	var best := -1
	var best_d := 1 << 30
	var inst = game._institutions
	var near := -1   # I-05-02 : école la plus proche, même pleine (liste d'attente)
	var near_d := 1 << 30
	for _t in 12:
		var id: int = ids[_rng_emploi.randi() % ids.size()]
		if not game._bld.has(id):
			continue
		var full: bool = int(_work_n.get(id, 0)) >= _slots(id) or (inst != null and inst.queue_len(id) > 0)
		if full and inst == null:
			continue
		var d := _cells_between(hr, int(game._bld[id].road))
		if d >= 0 and d < near_d:
			near_d = d
			near = id
		if full:
			continue   # une place libre revient d'abord au plus ancien en attente (T-SER-09)
		if d >= 0 and d < best_d:
			best_d = d
			best = id
	if best < 0:
		if near >= 0 and i < count:
			inst.wait_join(_pid[i], near)
		return false
	if inst != null:
		inst.wait_leave(_pid[i])
	_work[i] = best
	_work_n[best] = int(_work_n.get(best, 0)) + 1
	_cmin[i] = _minutes(best_d, _home[i])
	work_assigned += 1
	return true


## I-05-02 (T-SER-09) : l'élève i, en tête de la liste d'attente, reçoit une place à l'école id.
func place_pupil(i: int, id: int) -> bool:
	var hb = game._bld.get(_home[i])
	var sb = game._bld.get(id)
	if hb == null or sb == null or _work[i] >= 0:
		return false
	var d := maxi(0, _cells_between(int(hb.road), int(sb.road)))
	_work[i] = id
	_work_n[id] = int(_work_n.get(id, 0)) + 1
	_cmin[i] = _minutes(d, _home[i])
	work_assigned += 1
	return true


func _unassign(i: int) -> void:
	var w := _work[i]
	if w < 0:
		return
	var n: int = int(_work_n.get(w, 1)) - 1
	if n <= 0:
		_work_n.erase(w)
	else:
		_work_n[w] = n
	_work[i] = -1
	_cmin[i] = -1.0
	work_assigned -= 1


## Destination d'une sortie : un commerce (deux fois sur trois) ou un lieu de loisirs, le plus
## proche parmi quelques-uns tirés au sort. -1 s'il n'y en a aucun.
func _pick_fun(i: int) -> int:
	var ids: Array = _shop_ids
	if _leis_ids.size() > 0 and (ids.is_empty() or _rng_mob.randf() < 0.35):
		ids = _leis_ids
	var hb = game._bld.get(_home[i])
	if ids.is_empty() or hb == null:
		return -1
	var best := -1
	var best_d := 1 << 30
	var leisure := ids == _leis_ids
	var cand := []
	var scores := []
	for _t in 6:
		var id: int = ids[_rng_mob.randi() % ids.size()]
		if not game._bld.has(id):
			continue
		var d := _cells_between(int(hb.road), int(game._bld[id].road))
		if d >= 0 and d < best_d:
			best_d = d
			best = id
		if d >= 0 and game._social:
			cand.append(id)
			scores.append(game._social.place_score(i, id, _minutes(d, _home[i]), leisure))
	# I-07-02 (05_06 §C.3) : logit sur les 6 candidats (attrait, durée, surcharge, amis présents).
	if not cand.is_empty():
		return int(cand[game._social.pick_logit(scores, _rng_mob.randf())])
	return best


## Un trajet commence : compté par motif et par mode ; en voiture, il part dans le trafic avec
## une place réservée à l'arrivée ; à pied, il devient un passant qui marche vers sa destination.
func _emit(i: int, from_id: int, to_id: int, purpose: int) -> void:
	var scale := (count + grp_total) / count if count > 0 else 1.0
	var mode := int(_mode[i])
	_trips[purpose][mode] += scale
	if purpose == P_HOME:
		_release_park(i)
	var fb = game._bld.get(from_id)
	var tb = game._bld.get(to_id)
	if fb == null or tb == null:
		return
	var fr: int = int(fb.road)
	var tr: int = int(tb.road)
	if mode == BUS:
		# Phase 3b : le voyageur marche jusqu'à l'arrêt, attend le bus de sa ligne, descend à
		# l'arrêt le plus proche de sa destination (fleet.gd), puis finit à pied.
		if game._fleet and fr >= 0 and tr >= 0:
			var lk: Array = game._fleet.link(fr, tr)
			if not lk.is_empty():
				var xf: Array = lk.slice(4, 7) if lk.size() == 7 else []   # I-06-02 : correspondance
				game._fleet.add_passenger(int(lk[0]), int(lk[1]), int(lk[2]), scale, tr, xf)
				if game._peds and int(lk[3]) != fr:
					game._peds.push_trip(fr, int(lk[3]), purpose)
		return
	if mode == CAR or mode == BIKE or mode == TAXI:
		var search := false
		var target := tr
		# Un enfant déposé, un taxi, un deux-roues : pas de place de voiture à trouver.
		if purpose != P_HOME and _age[i] != 0 and mode == CAR:
			var pk := _reserve_park(i, to_id, scale)
			if pk < 0:
				search = true
				_timer[i] += PARK_SEARCH_MIN / 60.0
			else:
				target = int(game._bld[pk].road)
		if game._sim and fr >= 0 and target >= 0:
			# Une voiture par agent ; au-delà de 10 000 habitants, quelques voitures de plus pour
			# les habitants en groupes (même destination, logement tiré au sort).
			var copies := mini(4, int(scale) + (1 if _rng_mob.randf() < scale - int(scale) else 0))
			for k in copies:
				var o := fr
				var d := target
				if k > 0 and not _res_ids.is_empty():
					var rb = game._bld.get(_res_ids[_rng_mob.randi() % _res_ids.size()])
					if rb != null and int(rb.road) >= 0:
						if purpose == P_HOME:
							d = int(rb.road)
						else:
							o = int(rb.road)
				game._sim.push_trip(o, d, purpose, search, mode)
	elif mode == FOOT and game._peds and fr >= 0 and tr >= 0:
		game._peds.push_trip(fr, tr, purpose)


## Places de stationnement d'un bâtiment.
func park_cap(id: int) -> float:
	var b = game._bld.get(id)
	if b == null:
		return 0.0
	var k := int(b.kind)
	var cells: int = b.w * b.d
	if k == game.S_PARKING:
		return float(PARK_LOT_CAP)
	if k >= game.Z_COM and k <= game.Z_AGRI:
		var c: float = float(_posts.get(id, 0.0)) * 0.45 + cells * 4.0
		if k == game.Z_COM:
			c += cells * int(b.floors) * 2.0
		return c
	if k in game.LEISURE:
		return cells * 6.0
	return cells * 4.0


func park_used(id: int) -> float:
	return float(_park_n.get(id, 0.0))


## Réserve une place pour la voiture de l'agent : dans le bâtiment, sinon dans le parking public
## libre le plus proche (moins de PARK_RADIUS cases). Renvoie le bâtiment, ou -1 (pas de place :
## la voiture tourne pour en chercher une).
func _reserve_park(i: int, to_id: int, w: float) -> int:
	_release_park(i)
	_pk[0] += w
	var pf: Array = _pfail.get(to_id, [0.0, 0.0])
	pf[0] += w
	var pid := -1
	if park_used(to_id) + w <= park_cap(to_id):
		pid = to_id
	else:
		var tb: Dictionary = game._bld[to_id]
		var best_d := 1e9
		for lid in _lot_ids:
			var lb = game._bld.get(lid)
			if lb == null:
				continue
			var d := absf(float(lb.x) - float(tb.x)) + absf(float(lb.z) - float(tb.z))
			if d <= PARK_RADIUS and d < best_d and park_used(lid) + w <= park_cap(lid):
				best_d = d
				pid = lid
		if pid >= 0:
			_pk[1] += w
	if pid < 0:
		_pk[2] += w
		pf[1] += w
	_pfail[to_id] = pf
	if pid < 0:
		return -1
	_park_n[pid] = park_used(pid) + w
	_park[i] = pid
	_pw[i] = w
	return pid


func _release_park(i: int) -> void:
	var p := _park[i]
	if p < 0:
		return
	var v: float = park_used(p) - _pw[i]
	if v <= 0.01:
		_park_n.erase(p)
	else:
		_park_n[p] = v
	_park[i] = -1
	_pw[i] = 0.0


## Durées de trajet recalculées peu à peu (300 agents par image) après un changement du réseau
## ou un déménagement.
func _refresh_cmin() -> void:
	var R = game._routes
	if R == null or count == 0:
		return
	if int(R.version) != _cm_ver:
		_cm_ver = int(R.version)
		_cm_full = true
		_cm_ptr = 0
	for _k in mini(count, 300):
		if _cm_ptr >= count:
			_cm_ptr = 0
			_cm_full = false
		var i := _cm_ptr
		_cm_ptr += 1
		if _work[i] >= 0 and (_cm_full or _cmin[i] < 0.0):
			_cmin[i] = _minutes_to(_home[i], _work[i])
		elif _job[i] == 1 and _work[i] < 0 and not _job_ids.is_empty():
			# Employé sans employeur (ancienne sauvegarde, employeur disparu) : on lui en
			# cherche un ; sans poste libre, il redevient demandeur d'emploi.
			if not _assign(i):
				_set_job(i, 0)


## Chaque jour : employeurs disparus ou qui ont moins de postes (les salariés en trop
## cherchent ailleurs), bilan des trajets et du stationnement, durée des trajets par logement.
func _check_work() -> void:
	var seen := {}
	var lim := {}
	var sums := {}
	var eco = game._economy
	for i in count:
		var w := _work[i]
		if w < 0:
			continue
		var over := false
		if _age[i] == 1:
			# I-03-01 : le lieu de travail d'un actif est le local de son entreprise ; un poste
			# perdu ou une entreprise disparue rend le lieu de travail (l'emploi suit le poste).
			var f = eco.firms.get(_firm[i]) if eco and _firm[i] >= 0 else null
			if f == null:
				_unassign(i)
				if _job[i] == 1:
					_set_job(i, 0)
				continue
			if int(f.bld) != w:
				_unassign(i)
				_assign(i)
				continue
		else:
			var c: int = int(seen.get(w, 0)) + 1
			seen[w] = c
			var l: int = lim.get(w, -1)
			if l < 0:
				l = int(ceil(_slots(w) * 1.1)) + 1 if _posts.has(w) else 0
				lim[w] = l
			over = c > l
		if over:
			_unassign(i)
		elif _cmin[i] >= 0.0:
			var h := _home[i]
			var a: Array = sums.get(h, [0.0, 0])
			a[0] += _cmin[i]
			a[1] += 1
			sums[h] = a
	trips_last = _trips
	_trips = _zero_trips()
	park_last = _pk
	_pk = [0.0, 0.0, 0.0]
	for id in _job_ids:
		var b: Dictionary = game._bld[id]
		var pf: Array = _pfail.get(id, [0.0, 0.0])
		b.pfail = float(pf[1]) / float(pf[0]) if float(pf[0]) >= 3.0 else 0.0
	_pfail.clear()
	home_commute.clear()
	for h in sums.keys():
		home_commute[h] = float(sums[h][0]) / int(sums[h][1])


## Agents qui travaillent (ou vont à l'école) dans le bâtiment, étendus aux habitants en groupes.
func workers_at(id: int) -> int:
	var b = game._bld.get(id) if game else null
	if b != null and game._economy and game._economy.is_business(int(b.kind)):
		var f: Dictionary = game._economy.firm_at(id)
		return game._economy.held_total(f) if not f.is_empty() else 0   # I-03-01 : titulaires réels
	var scale := (count + grp_total) / count if count > 0 else 1.0
	return int(round(int(_work_n.get(id, 0)) * scale))


# --- Sauvegarde (versions 6 à 8, format 11) ---------------------------------------------------

## Agents et ménages. « index_of » : id de bâtiment → rang dans la liste sauvegardée (format 10) ;
## vide : les références sont les identifiants des bâtiments eux-mêmes (format 11, I-01-08).
## Format 11 : identifiants des personnes (« pid ») et des ménages (« hh_hid ») ajoutés.
## I-02-02 : « n » compte toutes les personnes, dont les « agents » premières ; poids
## (« hh_weight ») et jour de formation (« hh_formed ») des ménages.
func save_data(index_of: Dictionary = {}) -> Dictionary:
	var par_id := index_of.is_empty()
	var np := n_pers
	var homes := PackedInt32Array()
	homes.resize(np)
	for i in np:
		homes[i] = _home[i] if par_id else int(index_of.get(_home[i], -1))
	var works := PackedInt32Array()   # version 8 : employeur ou école
	works.resize(np)
	for i in np:
		if _work[i] < 0:
			works[i] = -1
		elif par_id and not game._bld.has(_work[i]):
			# Employeur démoli depuis le dernier contrôle du jour (_check_work) : écrit −1,
			# comme le format 10, et non une référence perdue (correctif I-01-08).
			works[i] = -1
		else:
			works[i] = _work[i] if par_id else int(index_of.get(_work[i], -1))
	var hh_homes := PackedInt32Array()
	hh_homes.resize(hh.n)
	for h in hh.n:
		hh_homes[h] = hh.home[h] if par_id else int(index_of.get(hh.home[h], -1))
	return {"n": np, "agents": count, "home": _b64(homes.to_byte_array()),
		"age": _b64(_age.slice(0, np)), "job": _b64(_job.slice(0, np)),
		"start": _b64(_start.slice(0, np).to_byte_array()),
		"hh": _b64(_hh.slice(0, np).to_byte_array()),
		"pid": _b64(_pid.slice(0, np).to_byte_array()),
		"hh_n": hh.n, "hh_home": _b64(hh_homes.to_byte_array()),
		"hh_prof": _b64(hh.prof.slice(0, hh.n)),
		"hh_hid": _b64(hh.hid.slice(0, hh.n).to_byte_array()),
		"hh_weight": _b64(hh.weight.slice(0, hh.n).to_byte_array()),
		"hh_formed": _b64(hh.formed.slice(0, hh.n).to_byte_array()),
		"work": _b64(works.to_byte_array()),
		# I-02-01 : personnes datées (05_01 §L).
		"birth": _b64(_birth.slice(0, np).to_byte_array()),
		"sex": _b64(_sex.slice(0, np)), "status": _b64(_status.slice(0, np)),
		"hurt": _b64(_hurt.slice(0, np).to_byte_array()),
		"unemp": _b64(_unemp.slice(0, np).to_byte_array()),
		"lfail": _b64(_lfail.slice(0, np)),
		"sante": _b64(_sante.slice(0, np)),   # I-05-03
		# I-03-01 (05_02 §L) : qualification, poste (entreprise, niveau), embauche ; I-03-02 :
		# dernier licenciement (identifiant d'événement).
		"skill": _b64(_skill.slice(0, np)), "plevel": _b64(_plevel.slice(0, np)),
		"firm": _b64(_firm.slice(0, np).to_byte_array()), "hired": _b64(_hired.slice(0, np).to_byte_array()),
		"laid": _b64(_laid.slice(0, np).to_byte_array()),
		# I-03-04 (05_02 §L) : épargne, dette, mois de loyer dus.
		"hh_savings": _b64(hh.savings.slice(0, hh.n).to_byte_array()),
		"hh_debt": _b64(hh.debt.slice(0, hh.n).to_byte_array()),
		"hh_arrears": _b64(hh.arrears.slice(0, hh.n)),
		# I-04-01 (05_03 §L) : type de logement, loyer et jour du bail.
		"hh_unit": _b64(hh.unit.slice(0, hh.n)),
		"hh_rent": _b64(hh.rent.slice(0, hh.n).to_byte_array()),
		"hh_lease_day": _b64(hh.lease_day.slice(0, hh.n).to_byte_array()),
		# I-04-02 (05_03 §L) : état du parcours, jour d'entrée, hébergement (foyer ou tiers).
		"hh_state": _b64(hh.hstate.slice(0, hh.n)),
		"hh_since": _b64(hh.state_since.slice(0, hh.n).to_byte_array()),
		"hh_lodge": _b64(hh.lodge.slice(0, hh.n)),
		# I-04-03 : recherches du jour par quartier (tension du lendemain), ménages en recherche.
		"q_seek": _b64(_q_seek.to_byte_array()), "seek_fail": _seek_fail, "seekers": seekers, "vacant_units": vacant_units, "joined": joined_total}


## Base64 d'un tableau d'octets ; un tableau vide donne "" sans passer par Marshalls, qui
## affiche une erreur sur un tableau vide (ville sans agents). Le texte écrit est le même.
static func _b64(raw: PackedByteArray) -> String:
	return "" if raw.is_empty() else Marshalls.raw_to_base64(raw)


## Recharge les agents et ménages. « ids » : rang → id du bâtiment chargé (format 10) ; vide :
## les références sont des identifiants de bâtiment (format 11), et « pid » et « hh_hid »
## donnent les identifiants des personnes et des ménages (sinon le registre en donne de
## nouveaux). Au format 11, les références ont déjà été réparées une à une
## (save_migrations.repair) ; ce contrôle reste une garde : renvoie false si les données
## sont incohérentes (les agents se recréent alors d'après la population).
func load_data(d: Dictionary, ids: Array = []) -> bool:
	reset()
	var par_id := ids.is_empty()
	var n := int(d.get("n", 0))
	var na := int(d.get("agents", n))   # I-02-02 : avant, toutes les personnes étaient des agents
	var hn := int(d.get("hh_n", 0))
	var homes := Marshalls.base64_to_raw(str(d.get("home", ""))).to_int32_array()
	var ages := Marshalls.base64_to_raw(str(d.get("age", "")))
	var jobs := Marshalls.base64_to_raw(str(d.get("job", "")))
	var starts := Marshalls.base64_to_raw(str(d.get("start", ""))).to_float32_array()
	var hhs := Marshalls.base64_to_raw(str(d.get("hh", ""))).to_int32_array()
	var hh_homes := Marshalls.base64_to_raw(str(d.get("hh_home", ""))).to_int32_array()
	var hh_prof := Marshalls.base64_to_raw(str(d.get("hh_prof", "")))
	var pids := Marshalls.base64_to_raw(str(d.get("pid", ""))).to_int32_array()
	var hids := Marshalls.base64_to_raw(str(d.get("hh_hid", ""))).to_int32_array()
	# I-02-01 : toujours présents au format 11 (la migration et le complément de chargement,
	# save_migrations._personnes_datees, les écrivent quand ils manquent).
	var births := Marshalls.base64_to_raw(str(d.get("birth", ""))).to_int32_array()
	var sexes := Marshalls.base64_to_raw(str(d.get("sex", "")))
	var stats := Marshalls.base64_to_raw(str(d.get("status", "")))
	var hurts := Marshalls.base64_to_raw(str(d.get("hurt", ""))).to_int32_array()
	var unemps := Marshalls.base64_to_raw(str(d.get("unemp", ""))).to_int32_array()
	var lfails := Marshalls.base64_to_raw(str(d.get("lfail", "")))
	var santes := Marshalls.base64_to_raw(str(d.get("sante", "")))   # I-05-03 : absent → écart nul
	# I-03-01 : toujours présents au format 11 depuis la migration (étape 6) ; absents ou de
	# taille fausse : qualification 0, sans poste (le jeu leur en trouve un).
	var skills := Marshalls.base64_to_raw(str(d.get("skill", "")))
	var plevels := Marshalls.base64_to_raw(str(d.get("plevel", "")))
	var firms_p := Marshalls.base64_to_raw(str(d.get("firm", ""))).to_int32_array()
	var hireds := Marshalls.base64_to_raw(str(d.get("hired", ""))).to_int32_array()
	var laids := Marshalls.base64_to_raw(str(d.get("laid", ""))).to_int32_array()
	var posts_ok := skills.size() == n and plevels.size() == n and firms_p.size() == n and hireds.size() == n
	# I-02-02 : poids et formation des ménages (absents avant : poids 1, formation inconnue −1).
	var weights := Marshalls.base64_to_raw(str(d.get("hh_weight", ""))).to_int32_array() if d.has("hh_weight") else PackedInt32Array()
	var formeds := Marshalls.base64_to_raw(str(d.get("hh_formed", ""))).to_int32_array() if d.has("hh_formed") else PackedInt32Array()
	if d.has("hh_weight") and weights.size() != hn or d.has("hh_formed") and formeds.size() != hn:
		return false
	if na < 0 or na > n or na > INDIV_MAX:
		return false
	if births.size() != n or sexes.size() != n or stats.size() != n or hurts.size() != n \
			or unemps.size() != n or lfails.size() != n:
		return false
	if n > PERS_RECORDS_MAX or hn > HH_RECORDS_MAX * 2 or homes.size() != n or ages.size() != n or jobs.size() != n or starts.size() != n \
			or hhs.size() != n or hh_homes.size() != hn or hh_prof.size() != hn:
		return false
	var b_of := func(r: int) -> int:   # référence lue → id du bâtiment chargé, ou −1
		if par_id:
			return r if game._bld.has(r) else -1
		return int(ids[r]) if r >= 0 and r < ids.size() else -1
	# I-04-02 : états lus d'abord ; un ménage à la rue n'a pas de bâtiment (−1).
	var etats := Marshalls.base64_to_raw(str(d.get("hh_state", "")))
	var depuis := Marshalls.base64_to_raw(str(d.get("hh_since", ""))).to_int32_array()
	var heberg := Marshalls.base64_to_raw(str(d.get("hh_lodge", "")))
	var etats_lus := etats.size() == hn and depuis.size() == hn and heberg.size() == hn
	for h in hn:
		var hb: int = b_of.call(hh_homes[h])
		var sans_toit: bool = etats_lus and int(etats[h]) == hh.HS_RUE
		if sans_toit:
			hb = -1
		if (hb < 0 and not sans_toit) or hh_prof[h] >= hh.PROFILES.size():
			reset()
			return false
		var w := weights[h] if weights.size() == hn else 1
		if w < 1:
			reset()
			return false
		hh.add(hb, hh_prof[h], hids[h] if hids.size() == hn else -1, w, formeds[h] if formeds.size() == hn else -1)
	# Un ménage a soit des agents (poids 1), soit des personnes sans agent, pas les deux.
	var kind := PackedByteArray()
	kind.resize(hn)
	for i in n:
		var h := hhs[i]
		var hb: int = b_of.call(homes[i])
		if h >= 0 and h < hn and hh.home[h] == -1:
			hb = -1   # I-04-02 : personne d'un ménage à la rue
		if h < 0 or h >= hn or (hb < 0 and hh.home[h] != -1) or hb != hh.home[h] or hh.size[h] >= hh.MAX_MEM:
			reset()
			return false
		var k := 1 if i < na else 2
		if kind[h] != 0 and kind[h] != k or k == 1 and hh.weight[h] != 1:
			reset()
			return false
		kind[h] = k
		var pid := pids[i] if pids.size() == n else -1
		var a := _add_agent(hb, clampi(ages[i], 0, 2), h, starts[i], pid) if i < na else _add_person(hb, clampi(ages[i], 0, 2), h, pid)
		_birth[a] = births[i]
		_sex[a] = sexes[i]
		_status[a] = stats[i]
		_hurt[a] = hurts[i]
		_unemp[a] = unemps[i]
		_lfail[a] = lfails[i]
		_sante[a] = santes[i] if santes.size() == n else SANTE_ZERO
		if posts_ok:
			_skill[a] = mini(int(skills[i]), 2)
			_laid[a] = laids[i] if laids.size() == n else -1
		if jobs[i] == 1 and ages[i] == 1:
			_set_job(a, 1)
			# I-03-01 : le poste est repris dans son entreprise (titulaires reconstruits) ;
			# entreprise disparue ou niveau invalide : la personne redevient demandeuse d'emploi.
			var fid := firms_p[i] if posts_ok else -1
			var lv := int(plevels[i]) if posts_ok else 0
			if fid > 0 and lv <= 2 and game and game._economy and game._economy.take(fid, lv, _w(a), _pid[a]):
				_firm[a] = fid
				_plevel[a] = lv
				_hired[a] = hireds[i]
			else:
				_set_job(a, 0)
		_status[a] = stats[i]   # _set_job vient de les réécrire : valeurs lues remises
		_unemp[a] = unemps[i]
		if _job[a] == 0 and _status[a] == ST_OCCUPE:
			_status[a] = ST_CHOMEUR   # poste non repris (I-03-01)
			_unemp[a] = today()
	# Version 8 : employeur ou école de chaque agent (sinon attribués au fil du jeu).
	var works := Marshalls.base64_to_raw(str(d.get("work", ""))).to_int32_array()
	if works.size() == n:
		for i in na:
			var w: int = b_of.call(works[i]) if works[i] >= 0 else -1
			if _age[i] == 1 and _firm[i] >= 0:
				var f = game._economy.firms.get(_firm[i])
				w = int(f.bld) if f != null else -1   # I-03-01 : le local de l'entreprise du poste
			elif _age[i] == 1:
				w = -1
			if w >= 0 and game._bld.has(w):
				_work[i] = w
				_work_n[w] = int(_work_n.get(w, 0)) + 1
				work_assigned += 1
	# I-03-04 : épargne, dette, mois dus (absents : un mois de revenu d'épargne, sans dette,
	# fixés après le calcul des revenus ci-dessous ; 05_02 §L, étape 6).
	var savs := Marshalls.base64_to_raw(str(d.get("hh_savings", ""))).to_float32_array()
	var debts := Marshalls.base64_to_raw(str(d.get("hh_debt", ""))).to_float32_array()
	var arrs := Marshalls.base64_to_raw(str(d.get("hh_arrears", "")))
	var budget_lu := savs.size() == hn and debts.size() == hn and arrs.size() == hn
	if budget_lu:
		for h in hn:
			hh.savings[h] = maxf(0.0, savs[h])
			hh.debt[h] = maxf(0.0, debts[h])
			hh.arrears[h] = arrs[h]
	# I-04-01 : logement (type) et bail. Absents ou illisibles : plus petit type qui contient le
	# ménage, loyer de marché (−1 : étape 7 de la migration), signé au chargement.
	var units_l := Marshalls.base64_to_raw(str(d.get("hh_unit", "")))
	var rents_l := Marshalls.base64_to_raw(str(d.get("hh_rent", ""))).to_float32_array()
	var ldays_l := Marshalls.base64_to_raw(str(d.get("hh_lease_day", ""))).to_int32_array()
	var baux_lus := units_l.size() == hn and rents_l.size() == hn and ldays_l.size() == hn
	for h in hn:
		hh.unit[h] = clampi(int(units_l[h]), 0, 2) if baux_lus else hh.fit_type(int(hh.size[h]))
		hh.lease_day[h] = int(ldays_l[h]) if baux_lus else today()
		hh.rent[h] = float(rents_l[h]) if baux_lus else -1.0
		# I-04-02 : état du parcours (absent : Normal ; les transitions reprennent le lendemain).
		if etats_lus:
			hh.hstate[h] = mini(int(etats[h]), hh.HS_RUE)
			hh.state_since[h] = depuis[h]
			hh.lodge[h] = mini(int(heberg[h]), 1)
			if hh.hstate[h] == hh.HS_EXPULSE:
				hh.hstate[h] = hh.HS_RUE   # état de passage, jamais sauvegardé en principe
			if not hh.housed(h):
				hh.rent[h] = 0.0
				hh.lease_day[h] = -1
		else:
			hh.state_since[h] = today()
	# Ménages sans membre (ne devrait pas arriver) : retirés.
	rebuild_units()
	var h2 := 0
	while h2 < hh.n:
		if hh.size[h2] == 0:
			_remove_household(h2)
		else:
			h2 += 1
	# I-04-05 (D-122 A) : les baux absents (loyer −1, migration étape 7) sont signés par
	# sign_missing_leases(), appelé par la scène après le recalcul des effets (valeur foncière,
	# nuisances) : signés ici, ils lisaient la valeur foncière de la ville chargée avant.
	_overflow_check = true   # débordements éventuels : relogés au premier jour (05_03 §L)
	# I-04-03 : marché du logement (absent : vide, recalculé au premier jour).
	_q_seek = Marshalls.base64_to_raw(str(d.get("q_seek", ""))).to_float32_array()
	_seek_fail = int(d.get("seek_fail", 0))
	joined_total = int(d.get("joined", 0))   # lot 5+ (D-127 A)
	_join_day = -1
	seekers = int(d.get("seekers", 0))
	vacant_units = int(d.get("vacant_units", 0))
	hh.compute(self)
	if not budget_lu:
		for h in hh.n:
			hh.savings[h] = hh.income[h]
	return true
