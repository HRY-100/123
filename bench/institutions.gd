extends RefCounted
## I-05-02 (05_04 §C.1-C.3, P5.4-D2) : institutions publiques.
##
## Chaque bâtiment de service des types 12 (clinique), 13 (école), 14 (commissariat),
## 15 (caserne), 21 (dépôt de bus) et 22 (foyer) est une institution. Ses postes sont des postes
## publics de l'employeur « Ville » : ils vivent dans le registre des entreprises
## (economy.firms, entrée marquée « pub »), si bien que le recrutement, les licenciements, le
## salaire du ménage et la sauvegarde des postes passent par les mêmes règles que pour une
## entreprise. Ce fichier écrit les effectifs requis, la qualité, la file de la clinique et les
## listes d'attente des écoles (un seul écrivain par donnée, P4).
##
## - taux d'effectif = titulaires ÷ effectif requis, borné à [0, 1] ; il multiplie la capacité
##   et la couverture (city_life._fx_net_coverage) et les places d'école et de foyer ;
## - qualité q = 0,4 × taux + 0,3 × état + 0,3 × (1 − saturation) ;
## - premier jour d'une partie, ou première journée d'une sauvegarde d'avant I-05-02 (étape 8 de
##   la migration) : postes pourvus d'un coup par des chômeurs (« effectif complet »), pour
##   éviter une chute de capacité ; un bâtiment construit ensuite recrute au fil des jours.

const KINDS := [12, 13, 14, 15, 21, 22, 28, 29, 32, 33, 34, 35, 36, 37, 38, 39]
## Effectif requis au niveau 1, budget 100 %, par niveau de qualification [0, 1, 2] (05_04 §C.1).
const NEED := {
	12: [2, 6, 3],     # clinique : 2 agents, 6 soignants, 3 médecins
	13: [4, 0, 18],    # école : 4 agents, 18 enseignants
	14: [0, 6, 0],     # commissariat : 2 par véhicule (2 au niveau 1) + 2
	15: [0, 8, 0],     # caserne : 3 par véhicule + 2
	21: [0, 6, 0],     # dépôt de bus : 1 conducteur par bus (4 au niveau 1) + 2
	22: [0, 5, 0],     # foyer : 5 agents
	28: [1, 2, 1],     # I-07-03 : bibliothèque, 1 agent, 2 bibliothécaires, 1 conservateur [PI]
	29: [1, 2, 0],     # salle des fêtes : 1 agent, 2 régisseurs [PI]
	32: [0, 2, 0],     # maison des associations : 2 animateurs [PI]
	# Age Of Serenity, Défense [PI] : soldats, spécialistes, officiers ou ingénieurs.
	33: [20, 4, 1],    # caserne
	34: [3, 0, 0],     # tour de guet
	35: [2, 3, 0],     # terrain d'exercice
	36: [4, 6, 1],     # arsenal
	37: [16, 4, 1],    # fort
	38: [0, 3, 1],     # poste radar
	39: [8, 12, 5],    # base aérienne
}
const PUB_WAGE := 1900.0          # salaire mensuel net d'un poste public de niveau 1 [PI]
const PUB_HIRE_SHARE := 0.2       # embauches par jour : 20 % de l'effectif requis (T-SER-03)
const WAGE_SHARE := 0.6           # part salariale de l'entretien (05_04 §C.1) [PI]
const SOIN_RATE := 0.003          # débit d'une clinique : consultations par jour et par place [PI]
# I-05-03 (05_04 §C.4) : santé individuelle.
const NEED_BASE := [0.002, 0.003, 0.008]   # besoin de soins par jour : 0–17, 18–64, 65 ans et plus [PI]
const HEALTH_PARTS := 3           # un tiers des personnes tiré chaque jour, probabilité × 3
const SOIN_OK_DAYS := 2           # soigné en 2 jours au plus : santé + 0,05
const WAIT_CRIT := 5              # au-delà de 5 jours d'attente : santé − 0,1, risque de malaise
const MALAISE_P := 0.05           # par jour d'attente critique, ou sans clinique accessible [PI]
const PRECARITY_STATES := [2, 3, 4, 6]   # Impayé, Procédure, Expulsé, Rue (05_03)
# I-05-05 (05_04 §C.7, P5.4-D5 A) : pannes des installations de réseau.
const OUTAGE_KINDS := [10, 11, 26, 27]   # électricité, eau, incinérateur, épuration
const OUTAGE_P := 0.002           # par jour et par installation [PI]
const OUTAGE_LEVELS := [0.0, 0.5, 1.0]   # réglage « Pannes » : Désactivées, Réduites (défaut), Normales
const OUTAGE_DEFAULT := 1
const OUTAGE_HP_LOW := 30.0       # sous ce seuil d'état : deux fois plus de pannes
const OUTAGE_BUDGET_MIN := 0.2    # terme budget (1 + 2 × (1 − budget)) borné en bas (budget 150 %)

var need75_exp := 0.0             # I-07-06 : Σ probabilité de besoin des 75 ans et plus tirés aujourd'hui
var need75_w := 0.0
var game
var _rng := RandomNumberGenerator.new()
var _initial := true              # effectif complet à poser à la prochaine journée
var _wait := {}                   # école (bid) → [pid] dans l'ordre d'arrivée (T-SER-09)
var _waiting := {}                # pid → école
var staffed_initial := 0          # postes pourvus d'un coup (premier jour, étape 8)
var missing_initial := 0          # postes de départ tenus par des agents extérieurs
var served_wait_day := 0          # élèves admis depuis une liste d'attente, dernier jour
var ext_total := 0                # agents extérieurs en poste (postes que la ville ne pourvoit pas)
var needs_day := 0                # I-05-03 : besoins de soins du dernier jour (personnes)
var served_day := 0               # consultations du dernier jour
var no_access_day := 0            # besoins sans clinique accessible
var malaises_day := 0             # malaises issus d'une attente ou d'un manque d'accès
var total_needs := 0
var total_served := 0
var total_malaises := 0
var needs_us := 0                 # coût de la dernière étape « santé » (µs)
var _bcache := {}                 # logement → facteurs du jour (_bfactors)
var sante_avg := 1.0              # santé moyenne des personnes tirées le dernier jour (Gestion)
var _s_sum := 0.0
var _s_n := 0
var force_malaise := {}           # tests : pid → probabilité de malaise imposée
var _ext_all := false             # effectif de départ : agents extérieurs posés d'un coup
var _rng_out := RandomNumberGenerator.new()
var outages := {}                 # I-05-05 : installation (bid) → dernier jour de panne (inclus)
var outages_total := 0            # pannes depuis le chargement
var outage_level_test := -1       # tests : réglage imposé (−1 : celui des paramètres)


func setup(g) -> void:
	game = g
	_rng = g._registry.rng("institutions")
	_rng_out = g._registry.rng("pannes")


static func is_inst(kind: int) -> bool:
	return kind in KINDS


## Nouvelle partie (loading = false) ou chargement : listes vidées ; effectif complet au premier
## jour d'une partie neuve. Le chargement relit ensuite load_data.
func reset(loading: bool = false) -> void:
	_initial = not loading
	_wait.clear()
	_waiting.clear()
	staffed_initial = 0
	missing_initial = 0
	served_wait_day = 0
	ext_total = 0
	_ext_all = false
	needs_day = 0
	served_day = 0
	no_access_day = 0
	malaises_day = 0
	total_needs = 0
	total_served = 0
	total_malaises = 0
	force_malaise.clear()
	outages.clear()
	outages_total = 0


## Effectif requis par niveau pour le bâtiment b (× capacité du niveau × budget, borné à 1,5).
func need_of(b: Dictionary) -> Array:
	var k := int(b.kind)
	var base: Array = NEED.get(k, [0, 0, 0])
	var m: float = float(game.SVC_LV_CAP[game._svc_lv(b)]) * minf(float(game._budget_f(k)), 1.5)
	var out := [0, 0, 0]
	for l in 3:
		if int(base[l]) > 0 and m > 0.0:
			out[l] = maxi(1, int(round(int(base[l]) * m)))
	return out


static func wage_of(lvl: int) -> float:
	return PUB_WAGE * float([0.8, 1.0, 1.5][clampi(lvl, 0, 2)])


## Institution (entrée « pub » du registre) du bâtiment id, {} s'il n'en a pas.
func inst_at(id: int) -> Dictionary:
	var eco = game._economy
	var b = game._bld.get(id)
	if eco == null or b == null:
		return {}
	var f: Dictionary = eco.firms.get(int(b.get("firm", -1)), {})
	return f if bool(f.get("pub", false)) else {}


## Taux d'effectif du bâtiment b : 1 tant que l'effectif complet de départ n'est pas posé ;
## 0 pour une institution sans entrée (chantier fini le jour même) ; sinon titulaires ÷ requis.
func rate_of(b: Dictionary) -> float:
	var eco = game._economy
	var f = eco.firms.get(int(b.get("firm", -1))) if eco else null
	if f == null or not bool(f.get("pub", false)):
		return 1.0 if _initial or eco == null else 0.0
	var need := int(f.need[0]) + int(f.need[1]) + int(f.need[2])
	if need <= 0:
		return 1.0
	var held := 0
	for l in 3:
		held += mini(int(f.held[l]) + int(f.ext[l]), int(f.need[l]))
	return clampf(float(held) / need, 0.0, 1.0)


func rate_at(id: int) -> float:
	var b = game._bld.get(id)
	return rate_of(b) if b != null else 0.0


## Entrée du registre pour une institution (appelée par economy._register et ici).
func make_entry(id: int, b: Dictionary, fid: int, opened: int) -> Dictionary:
	var need := need_of(b)
	var f := {"fid": fid, "bld": id, "kind": int(b.kind), "opened": opened, "pub": true,
		"open": need.duplicate(), "need": need, "wage": [wage_of(0), wage_of(1), wage_of(2)],
		"held": [0, 0, 0], "ext": [0, 0, 0], "staff": [], "off": 0, "fail": 0, "q": 1.0, "qn": 0.0, "wait": 0.0, "file": [], "credit": 0.0}
	return f


## Étape « économie » (20), avant le recrutement : institutions créées pour les bâtiments
## terminés, effectifs requis mis à jour (niveau, budget), réductions d'effectif, effectif
## complet de départ, qualité, file de la clinique, listes d'attente des écoles.
func on_day() -> void:
	var eco = game._economy
	if eco == null:
		return
	var t0 := Time.get_ticks_usec()
	outage_day(maxi(0, int(game._last_day)))   # I-05-05 : pannes des installations de réseau
	for id in game._bld.keys():
		var b: Dictionary = game._bld[id]
		if not is_inst(int(b.kind)) or game.is_abandoned(b):
			continue
		if float(b.get("build", 0.0)) > 0.0 and not bool(b.get("reno", false)):
			continue   # chantier : pas encore de postes (T-SER-03)
		var f = eco.firms.get(int(b.get("firm", -1)))
		if f == null or not bool(f.get("pub", false)):
			var fid: int = game._registry.new_id("fid")
			f = make_entry(id, b, fid, maxi(0, int(game._last_day)))
			eco.firms[fid] = f
			b.firm = fid
			b.fo = int(f.opened)
		var need := need_of(b)
		f.need = need
		f.open = need.duplicate()
		for l in 3:
			f.wage[l] = wage_of(l)
		eco._layoffs(f, b)   # effectif requis en baisse : derniers embauchés licenciés (D-64 A)
		for l in 3:   # agents extérieurs : seulement sur les postes que les habitants ne tiennent pas
			f.ext[l] = clampi(int(f.ext[l]), 0, maxi(0, int(need[l]) - int(f.held[l])))
	if _initial:
		_fill_all()
		_initial = false
		_ext_all = true
	served_wait_day = 0
	served_day = 0
	for f in eco.firms.values():
		if not bool(f.get("pub", false)):
			continue
		var b = game._bld.get(int(f.bld))
		if b == null:
			continue
		var r := rate_of(b)
		var sat := clampf(float(b.get("load", 0.0)) - 1.0, 0.0, 1.0)
		f.q = 0.4 * r + 0.3 * float(b.get("hp", 100.0)) / 100.0 + 0.3 * (1.0 - sat)
	_serve_waiting()
	eco._sum_open()
	game._prof_add("institutions (jour)", Time.get_ticks_usec() - t0)


## Après le recrutement du jour (economy.on_day) : les postes encore vacants sont tenus par des
## agents venus de l'extérieur de la ville, au même rythme qu'une embauche (PUB_HIRE_SHARE de
## l'effectif requis par jour) ; à l'effectif de départ (premier jour, étape 8), tous d'un coup.
## Les habitants restent prioritaires : chaque embauche d'un habitant remplace un agent extérieur
## le lendemain. Sans eux, une ville neuve, qui n'a pas encore de chômeurs, n'aurait aucun service.
func after_recruit() -> void:
	var eco = game._economy
	if eco == null:
		return
	var tous := _ext_all
	_ext_all = false
	ext_total = 0
	for f in eco.firms.values():
		if not bool(f.get("pub", false)):
			continue
		var nd := int(f.need[0]) + int(f.need[1]) + int(f.need[2])
		var budget := nd if tous else maxi(1, int(ceil(PUB_HIRE_SHARE * nd)))
		for l in [2, 1, 0]:
			# habitants embauchés aujourd'hui : ils remplacent d'abord des agents extérieurs
			f.ext[l] = clampi(int(f.ext[l]), 0, maxi(0, int(f.need[l]) - int(f.held[l])))
			var vac := maxi(0, int(f.need[l]) - int(f.held[l]) - int(f.ext[l]))
			var n := mini(vac, budget)
			f.ext[l] = int(f.ext[l]) + n
			budget -= n
			ext_total += int(f.ext[l])


## Capacité effective (habitants servis) de l'institution b : capacité × niveau × budget × taux.
func cap_eff(b: Dictionary) -> float:
	var k := int(b.kind)
	if not game.SVC_CAPACITY.has(k):
		return 0.0
	return float(game.SVC_CAPACITY[k]) * float(game.SVC_LV_CAP[game._svc_lv(b)]) * float(game._budget_f(k)) * rate_of(b)


## I-05-03 (05_04 §C.4) : besoins de soins du jour. Un tiers des personnes (selon leur pid) est
## tiré chaque jour, avec une probabilité triplée (même espérance, coût divisé par trois) :
##   p = base(âge) × (1 + 2 × exposition × vulnérabilité + insalubrité + 0,8 × précarité)   (I-07-06)
##       × (1 − 0,3 × couverture santé du logement)
## Une personne qui a besoin de soins entre dans la file de la clinique de son immeuble
## (rattachement par le réseau, I-05-01). Sans clinique accessible (ou sans personnel) : santé
## − 0,1 et risque de malaise MALAISE_P.
## Étapes « santé 1/3 » à « santé 3/3 » de l'horloge (46, après les arrivées) : chacune tire
## les besoins d'un tiers de la part du jour ; la dernière sert ensuite les files des cliniques.
## La part du jour : les enregistrements de rang ≡ jour (mod HEALTH_PARTS).
func health_part(q: int) -> void:
	var c = game._citizens
	if c == null:
		return
	var t0 := Time.get_ticks_usec()
	if q == 0:
		needs_day = 0
		need75_exp = 0.0
		need75_w = 0.0
		no_access_day = 0
		malaises_day = 0
		served_day = 0
		_bcache.clear()
		_s_sum = 0.0
		_s_n = 0
	var n: int = c.n_pers
	var lo := (q * n) / 3
	var hi := ((q + 1) * n) / 3
	_needs_range(lo, hi)
	if q == 2:
		var eco = game._economy
		if eco:
			for f in eco.firms.values():
				if bool(f.get("pub", false)) and int(f.kind) == game.S_HEALTH and game._bld.has(int(f.bld)):
					_clinic_day(f, game._bld[int(f.bld)])
		if _s_n > 0:
			sante_avg = _s_sum / _s_n
	needs_us = Time.get_ticks_usec() - t0
	game._prof_add("santé %d/3" % (q + 1), needs_us)


## Facteurs du logement, calculés une fois par jour : [multiplicateur, couverture santé, clinique].
func _bfactors(bld: int) -> Array:
	if _bcache.has(bld):
		return _bcache[bld]
	var b = game._bld.get(bld)
	var out := [1.0, 0.0, null, 0.0, 1.0]   # I-07-06 : [3] exposition, [4] facteur de stress
	if b != null:
		# I-07-06 (05_07 §C.8) : le terme de pollution devient 2 × exposition × vulnérabilité
		# (par personne, _needs_range) ; l'insalubrité des réseaux reste, l'inondation récente (3 jours) s'y ajoute.
		out[0] = 1.0 + float(b.get("unsan", 0.0)) + (0.2 if int(game._last_day) - int(b.get("flood", -99)) < 3 else 0.0)
		var env = game.get("_environ")
		out[3] = env.expo_of(bld, b) if env != null else 0.4 * float(b.get("pol", 0.0))
		if game._satisf and game._satisf.stressed(bld):   # I-07-05 : stress > 0,6 → soins + 20 % (05_06 §C.7)
			out[4] = 1.2
		if game._cov.size() >= game.N * game.N:
			out[1] = minf(1.0, float(game._cov[int(b.z) * game.N + int(b.x)]))
		var cl = b.get("cl")
		if cl != null and not inst_at_b(cl).is_empty() and rate_of(cl) > 0.0:
			out[2] = cl
	_bcache[bld] = out
	return out


func _needs_range(lo: int, hi: int) -> void:
	var c = game._citizens
	var day: int = c.today()
	var start := lo + posmod(day - lo, HEALTH_PARTS)
	var env = game.get("_environ")
	var iso_d = game._social.iso if game._social else null
	for i in range(start, hi, HEALTH_PARTS):
		var bld := int(c._home[i])
		var bf := _bfactors(bld)
		var a: int = (day - int(c._birth[i])) / c.DEMO_YEAR_DAYS
		var base: float = NEED_BASE[0] if a < 18 else (NEED_BASE[1] if a < 65 else NEED_BASE[2])
		var w: int = c._w(i)
		var sante := clampf(1.0 - 0.005 * a + (int(c._sante[i]) - c.SANTE_ZERO) / 200.0, 0.0, 1.0)
		# I-07-06 (05_07 §C.8) : vulnérabilité = 1 + 0,5 × âge (< 5 ans, 75 ans et plus)
		# + 0,5 × (1 − santé) + 0,3 × isolement.
		var vuln := 1.0 + (0.5 if a < 5 or a >= 75 else 0.0) + 0.5 * (1.0 - sante) \
			+ 0.3 * (float(iso_d.get(int(c._pid[i]), 0.0)) if iso_d != null else 0.0)
		var ev: float = float(bf[3]) * vuln
		if env != null and game._bld.has(bld):
			env.add_risk(game._bld[bld], ev, float(w))
		var mult: float = (float(bf[0]) + 2.0 * ev) * float(bf[4])
		var hs := int(c.hh.hstate[c._hh[i]])
		if hs == 2 or hs == 3 or hs == 4 or hs == 6:   # PRECARITY_STATES
			mult += 0.8
		var p := minf(1.0, HEALTH_PARTS * base * mult * (1.0 - 0.3 * float(bf[1])))
		if a >= 75:   # I-07-06 : besoin attendu des 75 ans et plus (T-ENV-08)
			need75_exp += w * p / HEALTH_PARTS
			need75_w += w
		_s_sum += w * sante
		_s_n += w
		var k := _draw(w, p)
		if k <= 0:
			continue
		needs_day += k
		total_needs += k
		var cl = bf[2]
		var f: Dictionary = inst_at_b(cl) if cl != null else {}
		if not f.is_empty():
			(f.file as Array).append([int(c._pid[i]), k, day, -1])
			f.qn = float(f.qn) + k
		else:
			no_access_day += k
			c.sante_add(i, -0.1)
			if _rng.randf() < float(force_malaise.get(int(c._pid[i]), MALAISE_P)):
				_malaise(i, bld, -1)


## Tirage binomial approché : k copies sur w dans le besoin (poids 1 : un tirage).
func _draw(w: int, p: float) -> int:
	if w <= 1:
		return 1 if _rng.randf() < p else 0
	var e := w * p
	var k := int(floor(e))
	if _rng.randf() < e - k:
		k += 1
	return mini(k, w)


## Institution (entrée « pub ») d'un bâtiment donné par son dictionnaire.
func inst_at_b(b) -> Dictionary:
	var eco = game._economy
	if eco == null or not (b is Dictionary):
		return {}
	var f: Dictionary = eco.firms.get(int(b.get("firm", -1)), {})
	return f if bool(f.get("pub", false)) else {}


## Un malaise : une copie de la personne i, à son logement (incident des secours).
func _malaise(i: int, bld: int, cause: int) -> void:
	malaises_day += 1
	total_malaises += 1
	if game._dispatch and bld >= 0:
		game._dispatch.malaise_of(int(game._citizens._pid[i]), bld, cause)


## File de la clinique (T-SER-02, 05_04 §F) : débit du jour SOIN_RATE × capacité effective
## (les fractions s'accumulent) ; on sert d'abord les plus âgés, puis les plus anciens dans la
## file. Soigné en SOIN_OK_DAYS jours au plus : santé + 0,05. Les autres attendent ; au-delà de
## WAIT_CRIT jours : santé − 0,1 (une fois, événement « attente_soins »), puis chaque jour un
## risque de malaise MALAISE_P (incident relié à l'attente par « cause »).
## Attente moyenne affichée = file ÷ débit (jours).
func _clinic_day(f: Dictionary, b: Dictionary) -> void:
	var c = game._citizens
	if c == null:
		return
	var day: int = c.today()
	var debit := cap_eff(b) * SOIN_RATE
	f.credit = minf(float(f.credit) + debit, debit + 1.0)
	var file: Array = f.file
	var vivants := []
	for e in file:
		var i := int(c._pid_idx.get(int(e[0]), -1))
		if i >= 0:
			vivants.append([i, e])
	vivants.sort_custom(func(x, y): return c.age_years(x[0], day) > c.age_years(y[0], day) or (c.age_years(x[0], day) == c.age_years(y[0], day) and int(x[1][2]) < int(y[1][2])))
	var reste := []
	var qn := 0
	for v in vivants:
		var i: int = v[0]
		var e: Array = v[1]
		var k := int(e[1])
		var n := mini(k, int(floor(float(f.credit))))
		if n > 0:
			f.credit = float(f.credit) - n
			served_day += n
			total_served += n
			# I-06-03 : une personne simulée servie se rend à la clinique (trajet « santé »).
			if i < c.count:
				c.health_due[int(e[0])] = int(f.bld)
			if day - int(e[2]) <= SOIN_OK_DAYS:
				c.sante_add(i, 0.05)
			k -= n
		if k <= 0:
			continue
		e[1] = k
		var attente := day - int(e[2])
		if attente > WAIT_CRIT:
			if int(e[3]) < 0:
				c.sante_add(i, -0.1)
				e[3] = game._ev.emit_record({"kind": "attente_soins", "src": "services",
					"ids": {"pid": int(e[0]), "bld": int(f.bld)}, "vals": {"n": k, "jours": attente}}) if game._ev else 0
			if _rng.randf() < float(force_malaise.get(int(e[0]), MALAISE_P)):
				_malaise(i, int(c._home[i]), int(e[3]))
				k -= 1
				e[1] = k
				if k <= 0:
					continue
		reste.append(e)
		qn += k
	f.file = reste
	f.qn = float(qn)
	f.wait = float(qn) / maxf(debit, 0.01)


## Effectif complet de départ (05_04 §L, étape 8) : chaque poste public vacant est pourvu par un
## chômeur tiré au hasard, qualifié d'abord, puis, faute de qualifiés, moins qualifié (« niveau
## inférieur, qualité réduite », 05_04 §O). Les postes restés vacants sont signalés.
func _fill_all() -> void:
	var c = game._citizens
	var eco = game._economy
	if c == null:
		return
	var pools := [[], [], []]
	for i in c.n_pers:
		if c._age[i] == 1 and c._job[i] == 0 and c._w(i) > 0:
			pools[mini(int(c._skill[i]), 2)].append(i)
	var fids: Array = eco.firms.keys()
	fids.sort()
	var manque := 0
	for fid in fids:
		var f: Dictionary = eco.firms[fid]
		if not bool(f.get("pub", false)):
			continue
		for l in [2, 1, 0]:
			var order := range(l, 3) + range(l - 1, -1, -1)
			for s in order:
				while eco.free_at(f, l) > 0 and not (pools[s] as Array).is_empty():
					var pool: Array = pools[s]
					var pos := _rng.randi() % pool.size()
					var i: int = pool[pos]
					var w: int = c._w(i)
					var n := mini(w, eco.free_at(f, l))
					var j := i
					if n < w:
						j = c.split(i, n)
					else:
						pool[pos] = pool[pool.size() - 1]
						pool.pop_back()
					if not c.hire(j, int(fid), l, float(c.minutes_est(c._home[j], int(f.bld)))):
						break
					staffed_initial += n
			manque += maxi(0, eco.free_at(f, l))
	missing_initial = manque
	if manque > 0 and game._ev:
		game._ev.emit_record({"kind": "effectif_incomplet", "src": "services",
			"vals": {"n": manque}, "text": "Services publics : %d poste%s tenu%s par des agents venus de l'extérieur, faute de chômeurs dans la ville" % [manque, "s" if manque > 1 else "", "s" if manque > 1 else ""]})


# --- Listes d'attente des écoles (05_04 §C.3, T-SER-09) ----------------------------------------

func queue_len(school: int) -> int:
	return (_wait[school] as Array).size() if _wait.has(school) else 0


## L'élève pid attend une place à l'école « school » (sans effet s'il attend déjà).
func wait_join(pid: int, school: int) -> void:
	if _waiting.has(pid):
		return
	if not _wait.has(school):
		_wait[school] = []
	(_wait[school] as Array).append(pid)
	_waiting[pid] = school


func waiting_total() -> int:
	return _waiting.size()


## Places libérées : données dans l'ordre d'arrivée. Les élèves qui ne sont plus des enfants de
## la ville, ou déjà placés ailleurs, sortent de la liste.
func _serve_waiting() -> void:
	var c = game._citizens
	if c == null:
		return
	for school in _wait.keys():
		var q: Array = _wait[school]
		if not game._bld.has(school):
			for pid in q:
				_waiting.erase(pid)
			_wait.erase(school)
			continue
		var free: int = c._slots(int(school)) - int(c._work_n.get(int(school), 0))
		while not q.is_empty():
			var pid: int = q[0]
			var i := int(c._pid_idx.get(pid, -1))
			if i < 0 or i >= c.count or int(c._age[i]) != 0 or int(c._work[i]) >= 0:
				q.pop_front()
				_waiting.erase(pid)
				continue
			if free <= 0:
				break
			q.pop_front()
			_waiting.erase(pid)
			if c.place_pupil(i, int(school)):
				free -= 1
				served_wait_day += 1
		if q.is_empty():
			_wait.erase(school)


## Retire un élève placé par une autre voie (citizens._assign).
func wait_leave(pid: int) -> void:
	if not _waiting.has(pid):
		return
	var s: int = _waiting[pid]
	_waiting.erase(pid)
	if _wait.has(s):
		(_wait[s] as Array).erase(pid)
		if (_wait[s] as Array).is_empty():
			_wait.erase(s)


# --- Sauvegarde (section « inst ») ---------------------------------------------------------------

func save_data() -> Dictionary:
	var w := {}
	for s in _wait.keys():
		w[str(s)] = (_wait[s] as Array).duplicate()
	var qn := {}
	var ext := {}
	var eco = game._economy
	if eco:
		for f in eco.firms.values():
			if bool(f.get("pub", false)) and not (f.file as Array).is_empty():
				qn[str(int(f.bld))] = (f.file as Array).duplicate(true)   # I-05-03 : file de personnes
			if bool(f.get("pub", false)) and int(f.ext[0]) + int(f.ext[1]) + int(f.ext[2]) > 0:
				ext[str(int(f.bld))] = (f.ext as Array).duplicate()
	var pn := {}
	for id in outages:
		pn[str(id)] = int(outages[id])
	return {"v": 1, "init": _initial, "wait": w, "qn": qn, "ext": ext, "pannes": pn}


## Chargement : sans section (sauvegarde d'avant I-05-02), l'effectif complet est posé à la
## première journée (étape 8).
func load_data(d: Dictionary) -> void:
	_wait.clear()
	_waiting.clear()
	outages.clear()
	var pn = d.get("pannes", {})
	if pn is Dictionary:
		for s in pn:
			if game._bld.has(int(s)):
				outages[int(s)] = int(pn[s])
	if d.is_empty() or bool(d.get("legacy", false)):
		_initial = true
		return
	_initial = bool(d.get("init", false))
	var w = d.get("wait", {})
	if w is Dictionary:
		for s in w:
			var arr := []
			for pid in w[s]:
				if not _waiting.has(int(pid)):
					arr.append(int(pid))
					_waiting[int(pid)] = int(s)
			if not arr.is_empty():
				_wait[int(s)] = arr
	var ex = d.get("ext", {})
	if ex is Dictionary:
		for s in ex:
			var f := inst_at(int(s))
			if not f.is_empty() and ex[s] is Array and (ex[s] as Array).size() == 3:
				f.ext = [maxi(0, int(ex[s][0])), maxi(0, int(ex[s][1])), maxi(0, int(ex[s][2]))]
	var qn = d.get("qn", {})
	if qn is Dictionary:
		for s in qn:
			var f := inst_at(int(s))
			if f.is_empty() or not (qn[s] is Array):
				continue   # ancienne file chiffrée (I-05-02) : repart vide
			var file := []
			for e in qn[s]:
				if e is Array and (e as Array).size() == 4:
					file.append([int(e[0]), maxi(1, int(e[1])), int(e[2]), int(e[3])])
			f.file = file
			f.qn = 0.0
			for e in file:
				f.qn = float(f.qn) + int(e[1])


# --- Pannes des réseaux (I-05-05, 05_04 §C.7, P5.4-D5 A) ----------------------------------------

## Réglage « Pannes » : 0 Désactivées, 1 Réduites (défaut), 2 Normales.
func outage_level() -> int:
	if outage_level_test >= 0:
		return clampi(outage_level_test, 0, OUTAGE_LEVELS.size() - 1)
	if game._ui == null:
		return OUTAGE_DEFAULT
	return clampi(int(game._ui._opt("pannes", OUTAGE_DEFAULT)), 0, OUTAGE_LEVELS.size() - 1)


## Probabilité de panne du jour pour une installation.
func outage_p(b: Dictionary) -> float:
	var hp := clampf(float(b.get("hp", 100.0)), 0.0, 100.0)
	var etat := hp / 100.0
	var bud: float = float(game._budget_f(int(b.kind)))
	var p := OUTAGE_P * (1.0 + 3.0 * (1.0 - etat)) * maxf(OUTAGE_BUDGET_MIN, 1.0 + 2.0 * (1.0 - bud))
	if hp < OUTAGE_HP_LOW:
		p *= 2.0
	return p * float(OUTAGE_LEVELS[outage_level()])


func in_outage(id: int) -> bool:
	return outages.has(id)


## Une journée : fins de panne, puis tirage des nouvelles (1 ou 2 jours). Une installation en
## chantier ou abandonnée ne tombe pas en panne.
func outage_day(day: int) -> void:
	for id in outages.keys():
		if day > int(outages[id]) or not game._bld.has(id):
			outages.erase(id)
			if game._ev and game._bld.has(id):
				game._ev.emit_record({"kind": "panne_fin", "src": "services", "ids": {"bld": int(id)}, "vals": {"n": 1}})
	if OUTAGE_LEVELS[outage_level()] <= 0.0:
		return
	var ids: Array = game._bld.keys()
	ids.sort()
	for id in ids:
		var b: Dictionary = game._bld[id]
		if not (int(b.kind) in OUTAGE_KINDS) or outages.has(id) or game.is_abandoned(b):
			continue
		if float(b.get("build", 0.0)) > 0.0:
			continue
		if _rng_out.randf() >= outage_p(b):
			continue
		var dur := 1 + int(_rng_out.randf() < 0.5)
		outages[id] = day + dur - 1
		outages_total += 1
		if game._ev:
			game._ev.emit_record({"kind": "panne", "src": "services", "ids": {"bld": int(id)},
				"vals": {"n": 1, "jours": dur, "hp": int(float(b.get("hp", 100.0)))},
				"text": "Panne : %s hors service %s" % [str(game.SVC[int(b.kind)].name).to_lower(), "1 jour" if dur == 1 else "2 jours"]})
