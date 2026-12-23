extends RefCounted
## Administration, opinion, participation, crises, tutelle et fin de partie (intervention
## I-08-03, 05_08 §C.4, C.5, C.7, C.8, C.9 ; P5.8-D3, D4, D7).
##
## - Administration : quatre services (Urbanisme, Technique, Social, Finances), 2 agents par
##   tranche de 2 000 habitants × budget de l'administration, capacité de 4 dossiers par agent et
##   par mois. Chaque politique et chaque investissement de plus de 5 000 dépose un dossier ; délai
##   = file ÷ capacité, au moins 3 jours. Un service sans agent bloque ses dossiers.
## - Opinion : une approbation par (groupe, quartier) = 0,5 + Σ poids du groupe × (perçu − 0,5)
##   + humeur + effets récents ; perçu = dimensions de satisfaction du quartier lissées (30 jours),
##   les 10 derniers jours comptant double. Approbation générale pondérée par la population.
## - Participation : consultations (lancées par le joueur), pétitions (plainte non résolue 15 jours),
##   manifestations (tension forte et un groupe sous 0,3).
## - Crise déclarée par le joueur (canicule, inondation, risque sanitaire, pannes, finances) :
##   budgets des services jusqu'à 200 % ; fin quand la situation redevient normale.
## - Tutelle (remplace l'arrêt du jeu à 6 mois de solde négatif) ; levée après 3 mois positifs ;
##   seule fin de partie : 12 mois de tutelle sans retour à un solde positif (réglage).

const SERVICES := ["urbanisme", "technique", "social", "finances"]
const SERVICE_NAMES := {"urbanisme": "Urbanisme", "technique": "Technique", "social": "Social", "finances": "Finances"}
const AGENTS_PER_2000 := 2       # [PI]
const DOSSIERS_PER_AGENT := 4    # par mois [PI]
const INSTR_MIN := 3             # jours [PI]
const AGENT_COST := 80.0         # coût mensuel d'un agent, salaires publics [PI] (4 % des recettes de la ville de référence)
## Domaine d'une politique → service qui l'instruit.
const DOMAIN_SERVICE := {"Logement": "urbanisme", "Environnement": "urbanisme", "Rénovation": "urbanisme",
	"Transport": "technique", "Économie": "finances", "Social": "social", "Prévention": "social", "Vie sociale": "social"}

const GROUPS := ["jeunes", "familles", "actifs", "retraites", "precaires", "entreprises"]
const GROUP_NAMES := {"jeunes": "Jeunes (18-29 ans)", "familles": "Familles", "actifs": "Actifs sans enfant",
	"retraites": "Retraités", "precaires": "Ménages précaires", "entreprises": "Commerçants et entreprises"}
## Poids des dimensions par groupe, ordre de satisfaction.gd : sécurité, logement, emploi,
## environnement, services, relations, finances [PI] (05_08 §C.5).
const WEIGHTS := {
	"jeunes": [0.10, 0.20, 0.25, 0.10, 0.10, 0.15, 0.10],
	"familles": [0.15, 0.20, 0.10, 0.10, 0.25, 0.05, 0.15],
	"actifs": [0.15, 0.15, 0.20, 0.15, 0.10, 0.10, 0.15],
	"retraites": [0.25, 0.10, 0.00, 0.15, 0.25, 0.15, 0.10],
	"precaires": [0.10, 0.30, 0.15, 0.05, 0.10, 0.05, 0.25],
}
const SLOW := 1.0 / 30.0         # lissage sur 30 jours
const FAST := 1.0 / 10.0         # les 10 derniers jours comptent double
const RECENT_DECAY := 0.97       # effets récents : − 3 % par jour [PI]
const TAX_EFFECT := 0.02         # par point d'impôt (baisse +, hausse −)
const POLICY_EFFECT := 0.02      # politique lancée dans le quartier (décision visible) [PI]

const CONSULT_COST := 1000.0
const CONSULT_DAYS := 5
const CONSULT_EFFECT := 0.03
const PETITION_DAYS := 15
const PETITION_WINDOW := 30
const PETITION_EFFECT := 0.02
const PROTEST_TENSION := 0.6
const PROTEST_APPRO := 0.3
const PROTEST_GAP := 30          # jours entre deux manifestations d'un quartier [PI]

const CRISIS_TYPES := {"canicule": "Canicule", "inondation": "Inondation", "sanitaire": "Risque sanitaire",
	"pannes": "Pannes des réseaux", "finances": "Difficultés financières"}
const CRISIS_BUDGET_MAX := 200
const CRISIS_FAST := 7           # jours : crise terminée vite → approbation + 0,03, sinon − 0,03
const CRISIS_EFFECT := 0.03

const TUTELLE_START := 6         # mois de solde négatif
const TUTELLE_LIFT := 3          # mois positifs pour la levée
const TUTELLE_TAX := 2           # points d'impôt ajoutés et bloqués
const END_MONTHS := 12           # mois de tutelle sans redressement : fin de partie
const MIGRATION_GRACE := 30      # jours sans fin de partie après le chargement d'une ancienne sauvegarde

var game
var admin_budget := 100          # 50 à 150 % (ligne propre de l'administration)
var agents_force := {}           # tests : service → agents imposés
var queues := {}                 # service → Array de dossiers {id, svc, objet, ref, depot}
var _cap_acc := {}               # service → capacité accumulée (dossiers)
var next_dossier := 1
var delays: Array = []           # 20 derniers délais d'instruction (jours)
var done_total := 0

var perc_slow := {}              # quartier → PackedFloat32Array(7)
var perc_fast := {}
var appro := {}                  # groupe → {quartier: approbation}
var pop_gq := {}                 # groupe → {quartier: poids}
var recent_q := {}               # quartier → effet récent
var recent_city := 0.0           # effet récent commun (impôts, crises)
var recent_firms := 0.0          # effet récent des entreprises (impôts des zones d'activité)
var general := 0.5
var by_group := {}               # groupe → approbation moyenne

var consultations: Array = []    # {id, model, q, debut, fin, avis, participation, etat}
var petitions: Array = []        # {q, cause, depot, etat}
var _petitioned := {}            # "q:cause:since" → true
var _last_protest := {}          # quartier → jour
var protests_total := 0

var crisis := {}                 # {type, debut} ou vide
var crises_total := 0
var tutelle := false
var tutelle_start := -1
var tutelle_neg := 0             # mois de tutelle sans retour au positif (consécutifs)
var tutelle_pos := 0             # mois positifs consécutifs sous tutelle
var no_end_until := -1
var game_over := false
var free_mode := false           # mode libre : plus de fin de partie
var end_force := -1              # tests : réglage « fin par faillite » imposé (0 ou 1)


func setup(g) -> void:
	game = g


func reset() -> void:
	admin_budget = 100
	queues.clear()
	_cap_acc.clear()
	next_dossier = 1
	delays.clear()
	done_total = 0
	perc_slow.clear()
	perc_fast.clear()
	appro.clear()
	pop_gq.clear()
	recent_q.clear()
	recent_city = 0.0
	recent_firms = 0.0
	general = 0.5
	by_group.clear()
	consultations.clear()
	petitions.clear()
	_petitioned.clear()
	_last_protest.clear()
	protests_total = 0
	crisis = {}
	crises_total = 0
	tutelle = false
	tutelle_start = -1
	tutelle_neg = 0
	tutelle_pos = 0
	no_end_until = -1
	game_over = false
	free_mode = false
	for s in SERVICES:
		queues[s] = []
		_cap_acc[s] = 0.0


func _today() -> int:
	return maxi(0, int(game._last_day))


func _q_of(b: Dictionary) -> int:
	@warning_ignore("integer_division")
	var side: int = int(game.N) / int(game.Q_SIZE)
	@warning_ignore("integer_division")
	return (int(b.z) / int(game.Q_SIZE)) * side + int(b.x) / int(game.Q_SIZE)


# --- Administration ----------------------------------------------------------------------------

func agents(svc: String) -> int:
	if agents_force.has(svc):
		return int(agents_force[svc])
	var pop := float(game._pop)
	return int(round(AGENTS_PER_2000 * maxf(1.0, ceil(pop / 2000.0)) * float(admin_budget) / 100.0))


func agents_total() -> int:
	var n := 0
	for s in SERVICES:
		n += agents(s)
	return n


## Capacité d'un service, en dossiers par mois.
func capacity(svc: String) -> float:
	return float(agents(svc) * DOSSIERS_PER_AGENT)


func service_for(model: String) -> String:
	var m = game._policies.CATALOG.get(model) if game._policies else null
	if m == null:
		return "technique"
	return str(DOMAIN_SERVICE.get(str(m.dom), "urbanisme"))


## Dépose un dossier. objet : « politique » (ref = pol_id) ou « investissement » (ref = bid).
func file(objet: String, ref: int, svc: String) -> int:
	var id := next_dossier
	next_dossier += 1
	(queues[svc] as Array).append({"id": id, "svc": svc, "objet": objet, "ref": ref, "depot": _today()})
	return id


## Délai estimé d'un nouveau dossier (jours) : file ÷ capacité journalière, au moins 3 jours.
func estimated_delay(svc: String) -> float:
	var cap := capacity(svc) / 30.0
	if cap <= 0.0:
		return INF
	return maxf(float(INSTR_MIN), float((queues[svc] as Array).size() + 1) / cap)


func mean_delay() -> float:
	if delays.is_empty():
		return float(INSTR_MIN)
	var s := 0.0
	for d in delays:
		s += float(d)
	return s / delays.size()


func _admin_day(day: int) -> void:
	var ml: float = float(game._month_len()) if game.has_method("_month_len") else 30.0
	var cost := float(agents_total()) * AGENT_COST / ml
	if cost > 0.0:
		game._ledger.post("salaires_publics", -cost)
	for s in SERVICES:
		var q: Array = queues[s]
		var acc := float(_cap_acc[s]) + capacity(s) / 30.0
		var k := 0
		while k < q.size() and acc >= 1.0:
			var d: Dictionary = q[k]
			if day - int(d.depot) < INSTR_MIN:
				k += 1
				continue
			q.remove_at(k)
			acc -= 1.0
			_dossier_done(d, day)
		_cap_acc[s] = minf(acc, 1.0) if q.is_empty() else minf(acc, maxf(1.0, capacity(s)))   # au plus un mois de capacité


func _dossier_done(d: Dictionary, day: int) -> void:
	done_total += 1
	delays.append(day - int(d.depot))
	while delays.size() > 20:
		delays.pop_front()
	if str(d.objet) == "politique" and game._policies:
		game._policies.instruction_done(int(d.ref))


# --- Opinion -----------------------------------------------------------------------------------

func group_of(hh, h: int) -> String:
	if int(hh.hstate[h]) >= 1:
		return "precaires"
	var p := int(hh.prof[h])
	if p == 4:
		return "retraites"
	if p == 3:
		return "jeunes"
	if p == 5 or int(hh.size[h]) >= 3:
		return "familles"
	return "actifs"


func _opinion_day() -> void:
	var nq := 0
	@warning_ignore("integer_division")
	var side: int = int(game.N) / int(game.Q_SIZE)
	nq = side * side
	# Dimensions perçues par quartier.
	var sums := {}
	var cnt := {}
	for b in game._bld.values():
		if int(b.kind) != game.Z_RES or not b.has("dims"):
			continue
		var q := _q_of(b)
		var acc: PackedFloat32Array = sums.get(q, PackedFloat32Array([0, 0, 0, 0, 0, 0, 0]))
		var dd: PackedFloat32Array = b.dims
		for k in 7:
			acc[k] += dd[k]
		sums[q] = acc
		cnt[q] = int(cnt.get(q, 0)) + 1
	for q in sums:
		var m: PackedFloat32Array = sums[q]
		for k in 7:
			m[k] /= float(cnt[q])
		if not perc_slow.has(q):
			perc_slow[q] = m.duplicate()
			perc_fast[q] = m.duplicate()
		var s: PackedFloat32Array = perc_slow[q]
		var f: PackedFloat32Array = perc_fast[q]
		for k in 7:
			s[k] += (m[k] - s[k]) * SLOW
			f[k] += (m[k] - f[k]) * FAST
	# Population par groupe et par quartier.
	pop_gq.clear()
	for gname in GROUPS:
		pop_gq[gname] = {}
	var c = game._citizens
	if c:
		var hh = c.hh
		for h in hh.n:
			var b = game._bld.get(int(hh.home[h]))
			if b == null or not hh.housed(h):
				continue
			var gname := group_of(hh, h)
			var q := _q_of(b)
			var d: Dictionary = pop_gq[gname]
			d[q] = float(d.get(q, 0.0)) + float(int(hh.size[h]) * int(hh.weight[h]))
	var firm_m := {}
	var firm_n := {}
	if game._economy:
		for f in game._economy.firms.values():
			var b = game._bld.get(int(f.bld))
			if b == null or int(b.kind) < 2 or int(b.kind) > 5:
				continue
			var q := _q_of(b)
			var rev := float(b.get("er", 0.0))
			var mg := clampf((rev - float(b.get("ek", 0.0))) / maxf(1.0, rev), -0.3, 0.3) if rev > 0.0 else 0.0
			firm_m[q] = float(firm_m.get(q, 0.0)) + mg
			firm_n[q] = int(firm_n.get(q, 0)) + 1
	(pop_gq["entreprises"] as Dictionary).clear()
	for q in firm_n:
		pop_gq["entreprises"][q] = float(firm_n[q]) * 2.0
	# Approbations.
	var mood: float = float(game._mood)
	var tens = game._social.q_tension if game._social else PackedFloat32Array()
	for q in recent_q.keys():
		recent_q[q] = float(recent_q[q]) * RECENT_DECAY
	recent_city *= RECENT_DECAY
	recent_firms *= RECENT_DECAY
	var tot_w := 0.0
	var tot := 0.0
	for gname in GROUPS:
		var ag: Dictionary = appro.get(gname, {})
		var gw := 0.0
		var gs := 0.0
		for q in pop_gq[gname]:
			var w: float = float(pop_gq[gname][q])
			var t := float(tens[q]) if q < tens.size() else 0.0
			var a := 0.5 + mood + recent_city + float(recent_q.get(q, 0.0)) - 0.1 * t
			if gname == "entreprises":
				a += 0.5 * float(firm_m.get(q, 0.0)) / maxf(1.0, float(firm_n.get(q, 1))) * 3.0 + recent_firms
			elif perc_slow.has(q):
				var s: PackedFloat32Array = perc_slow[q]
				var f: PackedFloat32Array = perc_fast[q]
				var wt: Array = WEIGHTS[gname]
				for k in 7:
					var pk: float = (s[k] + 2.0 * f[k]) / 3.0
					a += float(wt[k]) * (pk - 0.5)
			a = clampf(a, 0.0, 1.0)
			ag[q] = a
			gw += w
			gs += a * w
		appro[gname] = ag
		by_group[gname] = gs / gw if gw > 0.0 else 0.5
		tot_w += gw
		tot += gs
	general = tot / tot_w if tot_w > 0.0 else 0.5


## Approbation d'un quartier (tous groupes, pondérée).
func approval_q(q: int) -> float:
	var w := 0.0
	var s := 0.0
	for gname in GROUPS:
		var a = appro.get(gname, {}).get(q)
		if a == null:
			continue
		var pw: float = float(pop_gq.get(gname, {}).get(q, 0.0))
		w += pw
		s += float(a) * pw
	return s / w if w > 0.0 else general


func add_recent(q: int, v: float) -> void:
	if q < 0:
		recent_city += v
	else:
		recent_q[q] = float(recent_q.get(q, 0.0)) + v


## Changement de taux voté (I-08-01) : baisse + 0,02, hausse − 0,02 par point. Zones d'activité :
## entreprises seulement ; logements et foncier : tous.
func on_tax_change(z: int, old: int, nv: int) -> void:
	var dv := -TAX_EFFECT * float(nv - old)
	if z == 0 or z == game.Z_RES:
		recent_city += dv
	else:
		recent_firms += dv


# --- Participation ------------------------------------------------------------------------------

## Consultation sur une politique (coût 1 000, 5 jours). Renvoie son identifiant ou −1.
func consult(model: String, q: int) -> int:
	if not game._ledger.post("politiques", -CONSULT_COST, -1, true):
		return -1
	var id := consultations.size() + 1
	consultations.append({"id": id, "model": model, "q": q, "debut": _today(), "fin": _today() + CONSULT_DAYS, "avis": "", "participation": 0.0, "etat": "en_cours"})
	return id


func _consult_day(day: int) -> void:
	for c in consultations:
		if str(c.etat) == "en_cours" and day >= int(c.fin):
			var coh: float = float(game._social.cohesion) if game._social else 0.3
			c.participation = clampf(0.15 + 0.5 * coh, 0.0, 1.0)
			var bias := -0.1 if str(c.model) in ["zfe"] else 0.05
			c.avis = "pour" if approval_q(int(c.q)) + bias >= 0.5 else "contre"
			c.etat = "resultat"
			c.res_day = day
			_emit("consultation", {"q": int(c.q)}, {"modele": str(c.model), "avis": str(c.avis), "participation": snappedf(float(c.participation), 0.01)})
		elif str(c.etat) == "resultat" and day - int(c.res_day) > 30:
			# Sans décision en 30 jours : un avis « pour » non suivi.
			_follow(c, str(c.avis) == "contre")


## Politique proposée (policies.propose) : suit-elle une consultation sur le même modèle et le même quartier ?
func on_policy_proposed(model: String, q: int) -> void:
	for c in consultations:
		if str(c.etat) == "resultat" and str(c.model) == model and int(c.q) == q:
			_follow(c, str(c.avis) == "pour")
	add_recent(q, POLICY_EFFECT)


func _follow(c: Dictionary, suivi: bool) -> void:
	c.etat = "suivie" if suivi else "non_suivie"
	add_recent(int(c.q), CONSULT_EFFECT if suivi else -CONSULT_EFFECT)


func _petitions_day(day: int) -> void:
	var S = game._social
	if S == null:
		return
	for q in S.complaints.keys():
		for e in S.complaints[q]:
			var key := "%d:%s:%d" % [int(q), str(e.cause), int(e.since)]
			if day - int(e.since) >= PETITION_DAYS and not _petitioned.has(key):
				_petitioned[key] = true
				petitions.append({"q": int(q), "cause": str(e.cause), "since": int(e.since), "depot": day, "etat": "ouverte"})
				_emit("petition", {"q": int(q)}, {"cause": str(e.cause)})
	for p in petitions:
		if str(p.etat) != "ouverte":
			continue
		var still := false
		for e in S.complaints.get(int(p.q), []):
			if str(e.cause) == str(p.cause) and int(e.since) == int(p.since):
				still = true
		if not still:
			p.etat = "satisfaite"
			add_recent(int(p.q), PETITION_EFFECT)
			_emit("petition_satisfaite", {"q": int(p.q)}, {"cause": str(p.cause)})
		elif day - int(p.depot) > PETITION_WINDOW:
			p.etat = "expiree"
	while petitions.size() > 40:
		petitions.pop_front()


func _protests_day(day: int) -> void:
	var tens = game._social.q_tension if game._social else PackedFloat32Array()
	for q in tens.size():
		if float(tens[q]) < PROTEST_TENSION or day - int(_last_protest.get(q, -999)) < PROTEST_GAP:
			continue
		var low := ""
		for gname in GROUPS:
			var a = appro.get(gname, {}).get(q)
			if a != null and float(a) < PROTEST_APPRO:
				low = gname
				break
		if low == "":
			continue
		_last_protest[q] = day
		protests_total += 1
		if game._social:
			game._social.add_mood(-0.02)
		add_recent(q, -0.02)
		game._log_event("Manifestation dans le quartier %s (%s)" % [game._quarter_name(q), GROUP_NAMES[low]], "manifestation")
		_emit("manifestation", {"q": q}, {"groupe": low})


# --- Crises -----------------------------------------------------------------------------------

## Crises que le joueur peut déclarer maintenant (types).
func declarable() -> Array:
	var out := []
	var cl = game.get("_climate")
	var env = game.get("_environ")
	var day := _today()
	if cl and cl.heatwave:
		out.append("canicule")
	if cl and int(cl.flood_day) >= 0 and day - int(cl.flood_day) <= 3:
		out.append("inondation")
	if env and float(env.risk_max()[1]) >= 0.5:
		out.append("sanitaire")
	if game._institutions and game._institutions.outages.size() >= 2:
		out.append("pannes")
	if float(game._money) < 0.0:
		out.append("finances")
	return out


func declare(kind: String) -> bool:
	if bool(game.get("_catching_up")) or not crisis.is_empty() or not (kind in declarable()):
		return false
	crisis = {"type": kind, "debut": _today()}
	crises_total += 1
	game._log_event("État de crise déclaré : %s (budgets des services jusqu'à 200 %%)" % CRISIS_TYPES[kind], "crise")
	_emit("crise_declaree", {}, {"type": kind})
	return true


func budget_max() -> int:
	return CRISIS_BUDGET_MAX if not crisis.is_empty() else 150


func _crisis_day(day: int) -> void:
	if crisis.is_empty():
		return
	var k := str(crisis.type)
	var normal := not (k in declarable())
	if not normal:
		return
	var dur := day - int(crisis.debut)
	add_recent(-1, CRISIS_EFFECT if dur <= CRISIS_FAST else -CRISIS_EFFECT)
	crisis = {}
	# Retour des budgets au plafond ordinaire.
	for key in game._budget.keys():
		game._budget[key] = mini(int(game._budget[key]), 150)
	game._log_event("Fin de l'état de crise (%s) après %d jours" % [CRISIS_TYPES[k], dur], "crise_fin")
	_emit("crise_fin", {}, {"type": k, "jours": dur})


# --- Tutelle et fin de partie ---------------------------------------------------------------

## Clôture du mois (city_life._month_update, après le compte des mois négatifs).
func on_month(neg_months: int, negative: bool) -> void:
	if not tutelle:
		if neg_months >= TUTELLE_START:
			_start_tutelle()
		return
	if negative:
		tutelle_neg += 1
		tutelle_pos = 0
		if tutelle_neg == 6 or tutelle_neg == 10:
			game._log_event("Tutelle depuis %d mois sans redressement : fin de partie à %d mois" % [tutelle_neg, END_MONTHS], "tutelle_alerte")
		if tutelle_neg >= END_MONTHS and end_enabled() and _today() >= no_end_until and not bool(game.get("_catching_up")):
			_game_over()
	else:
		tutelle_neg = 0
		tutelle_pos += 1
		if tutelle_pos >= TUTELLE_LIFT:
			_end_tutelle()


func _start_tutelle() -> void:
	tutelle = true
	tutelle_start = _today()
	tutelle_neg = 0
	tutelle_pos = 0
	for z in range(1, 6):
		game._tax[z] = mini(int(game._tax[z]) + TUTELLE_TAX, game.TAX_MAX)
		game._tax_vote[z] = game._tax[z]
	game._log_event("TUTELLE FINANCIÈRE : impôts relevés de %d points et bloqués, investissements gelés, politiques suspendues sauf les aides. Le jeu continue." % TUTELLE_TAX, "tutelle")
	_emit("tutelle_debut", {}, {})


func _end_tutelle() -> void:
	tutelle = false
	game._log_event("Fin de la tutelle : trois mois de solde positif", "tutelle_fin")
	_emit("tutelle_fin", {}, {"mois": tutelle_pos})
	tutelle_pos = 0
	tutelle_neg = 0


func end_enabled() -> bool:
	if free_mode:
		return false
	if end_force >= 0:
		return end_force == 1
	return int(game._ui._opt("fin_faillite", 1)) == 1 if game._ui else true


func _game_over() -> void:
	if game_over:
		return
	game_over = true
	game._set_speed(0.0)
	_emit("fin_de_partie", {}, {"cause": "faillite_durable", "pop": int(game._pop)})
	game._log_event("FIN DE PARTIE : faillite durable (12 mois de tutelle sans redressement)", "fin_de_partie")
	if game._ui and game._ui.has_method("confirm"):
		game._ui.confirm("Fin de partie : faillite durable",
			"Douze mois de tutelle sans retour à un solde positif.\nPopulation : %d · approbation : %d %% · crises : %d.\nRechargez une sauvegarde ou lancez une nouvelle partie depuis le menu, ou continuez en mode libre (sans fin de partie)." % [int(game._pop), int(general * 100.0), crises_total],
			"Continuer en mode libre", _free_mode_on, false)


func _free_mode_on() -> void:
	free_mode = true
	game_over = false


## Investissements de plus de 5 000 gelés sous tutelle.
func investments_frozen() -> bool:
	return tutelle


# --- Journée --------------------------------------------------------------------------------

func on_day() -> void:
	var day := _today()
	_admin_day(day)
	_opinion_day()
	_consult_day(day)
	_petitions_day(day)
	_protests_day(day)
	_crisis_day(day)


func _emit(kind: String, ids: Dictionary, vals: Dictionary) -> void:
	if game._ev:
		game._ev.emit_record({"kind": kind, "src": "governance", "ids": ids, "vals": vals, "text": ""})


# --- Sauvegarde (section « gouvernance ») ------------------------------------------------------

func save_data() -> Dictionary:
	var ps := {}
	var pf := {}
	for q in perc_slow:
		ps[str(q)] = Array(perc_slow[q])
		pf[str(q)] = Array(perc_fast[q])
	var rq := {}
	for q in recent_q:
		rq[str(q)] = float(recent_q[q])
	return {"budget": admin_budget, "files": queues.duplicate(true), "next": next_dossier, "delais": delays.duplicate(),
		"lent": ps, "rapide": pf, "recent_q": rq, "recent": recent_city, "recent_ent": recent_firms,
		"consult": consultations.duplicate(true), "petitions": petitions.duplicate(true), "crise": crisis.duplicate(),
		"tutelle": tutelle, "t_debut": tutelle_start, "t_neg": tutelle_neg, "t_pos": tutelle_pos,
		"sans_fin": no_end_until, "libre": free_mode, "crises": crises_total, "manifs": protests_total}


## Sans section (étape 12, 05_08 §L) : ancienne partie : aucune fin dans les 30 jours ; une ville
## en faillite (6 mois négatifs) est chargée sous tutelle.
func load_data(d: Dictionary, neg_months: int) -> void:
	reset()
	if d.is_empty():
		no_end_until = _today() + MIGRATION_GRACE
		if neg_months >= TUTELLE_START:
			tutelle = true
			tutelle_start = _today()
		return
	admin_budget = clampi(int(d.get("budget", 100)), 50, 150)
	var f = d.get("files", {})
	for s in SERVICES:
		queues[s] = []
		for e in (f.get(s, []) if f is Dictionary else []):
			queues[s].append({"id": int(e.id), "svc": s, "objet": str(e.objet), "ref": int(e.ref), "depot": int(e.depot)})
	next_dossier = int(d.get("next", 1))
	for v in d.get("delais", []):
		delays.append(int(v))
	for q in d.get("lent", {}):
		perc_slow[int(q)] = PackedFloat32Array(d.lent[q])
	for q in d.get("rapide", {}):
		perc_fast[int(q)] = PackedFloat32Array(d.rapide[q])
	for q in d.get("recent_q", {}):
		recent_q[int(q)] = float(d.recent_q[q])
	recent_city = float(d.get("recent", 0.0))
	recent_firms = float(d.get("recent_ent", 0.0))
	for c in d.get("consult", []):
		var cc: Dictionary = (c as Dictionary).duplicate()
		for k in ["id", "q", "debut", "fin", "res_day"]:
			if cc.has(k):
				cc[k] = int(cc[k])
		consultations.append(cc)
	for p in d.get("petitions", []):
		var pp: Dictionary = (p as Dictionary).duplicate()
		for k in ["q", "since", "depot"]:
			pp[k] = int(pp.get(k, 0))
		petitions.append(pp)
		_petitioned["%d:%s:%d" % [int(pp.q), str(pp.cause), int(pp.since)]] = true
	var cr = d.get("crise", {})
	if cr is Dictionary and not cr.is_empty():
		crisis = {"type": str(cr.type), "debut": int(cr.debut)}
	tutelle = bool(d.get("tutelle", false))
	tutelle_start = int(d.get("t_debut", -1))
	tutelle_neg = int(d.get("t_neg", 0))
	tutelle_pos = int(d.get("t_pos", 0))
	no_end_until = int(d.get("sans_fin", -1))
	free_mode = bool(d.get("libre", false))
	crises_total = int(d.get("crises", 0))
	protests_total = int(d.get("manifs", 0))
