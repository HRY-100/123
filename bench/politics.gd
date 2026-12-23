extends RefCounted
## Vie politique et élections (intervention I-08-04, 05_08 §C.6 et §C.6 bis ; P5.8-D2, D5, D6).
##
## - Sept axes municipaux de −1 à +1 (jamais d'étiquette nationale) ; cinq partis fictifs.
## - Promesses mesurables (catalogue), chacune reliée à un axe et à des revendications.
## - Candidat du joueur : un parti prédéfini, ou un candidat créé (nom, liste, direction, 3 à 5
##   promesses). Crédibilité : sortant = part des promesses tenues ; nouveau = 1 − 0,1 par promesse
##   contraire à sa direction ; − 0,05 par axe déplacé de plus de 0,5 entre deux campagnes.
## - Revendications calculées chaque jour depuis la simulation (dimensions perçues sous 0,6,
##   plaintes, pétitions), sans tirage ; trois premières affichées par quartier.
## - Vote par (groupe, quartier) : 0,35 bilan + 0,35 réponse aux revendications + 0,2 proximité
##   + 0,1 crédibilité, choix par logit, participation 40 à 75 %. Deux tours (P5.8-D5) : élue au
##   premier tour au-delà de 50 %, sinon second tour une semaine de jeu plus tard entre les listes
##   d'au moins 10 %. Conseil de 33 sièges (moitié à la gagnante, reste à la proportionnelle).
## - La liste élue donne la direction du mandat (P5.8-D6) : ses promesses deviennent les objectifs
##   affichés ; une décision conforme + 0,01, contraire − 0,02 chez ses électeurs et − 0,03 de
##   crédibilité. Aucune fin de partie par une élection.

const AXES := ["fiscalite", "logement", "transport", "environnement", "securite", "social", "economie"]
const AXIS_NAMES := {"fiscalite": "Fiscalité", "logement": "Logement", "transport": "Transport",
	"environnement": "Environnement", "securite": "Sécurité", "social": "Social", "economie": "Économie"}
const AXIS_POLES := {"fiscalite": ["Moins d'impôts", "Plus de services"], "logement": ["Marché libre", "Logement social"],
	"transport": ["Voiture", "Transport collectif et vélo"], "environnement": ["Développement", "Protection"],
	"securite": ["Prévention", "Police"], "social": ["Aides ciblées", "Aides larges"], "economie": ["Attirer les entreprises", "Encadrer l'activité"]}

## Partis fictifs [PI] (05_08 §C.6). Vérifiés contre REAL_PARTIES (T-GOV-19).
const PARTIES := {
	"prospere": {"nom": "Ville Prospère", "dir": {"fiscalite": -0.7, "economie": -0.8, "transport": -0.4},
		"promesses": ["baisse_impot", "aucune_hausse", "chomage"]},
	"durable": {"nom": "Cité Durable", "dir": {"environnement": 0.9, "transport": 0.8, "economie": 0.3},
		"promesses": ["bus_gratuit", "plantations", "logements_sociaux"]},
	"solidarite": {"nom": "Solidarité Urbaine", "dir": {"logement": 0.8, "social": 0.8, "fiscalite": 0.5},
		"promesses": ["logements_sociaux", "ecole", "aide_urgence"]},
	"quartiers": {"nom": "Union des Quartiers", "dir": {"securite": -0.4, "social": 0.3, "logement": 0.2, "environnement": 0.2},
		"promesses": ["mediateurs", "ecole", "plantations"]},
	"proximite": {"nom": "Sécurité et Proximité", "dir": {"securite": 0.8, "fiscalite": -0.3, "environnement": -0.2},
		"promesses": ["commissariat", "aucune_hausse", "chomage"]},
}
## Liste contrôlée de partis réels (France, niveau national et européen) : aucun nom de parti du jeu
## ne doit en reprendre un, ni en contenir un (T-GOV-19).
const REAL_PARTIES := ["Les Républicains", "Parti socialiste", "Renaissance", "Rassemblement national",
	"La France insoumise", "Europe Écologie", "Les Écologistes", "Reconquête", "Mouvement démocrate", "MoDem",
	"Horizons", "Parti communiste", "Lutte ouvrière", "Debout la France", "Union populaire", "Place publique",
	"Génération.s", "Union des démocrates et indépendants", "Nouveau Parti anticapitaliste", "En Marche",
	"Ensemble", "Front national", "Agir", "Les Patriotes", "Nouveau Front populaire", "Les Verts",
	"Parti radical", "Résistons", "Parti animaliste", "Union pour un mouvement populaire", "Les Centristes"]

## Promesses mesurables [PI] : axe, sens, revendications auxquelles elles répondent.
const PROMISES := {
	"baisse_impot": {"nom": "Baisser l'impôt des ménages de 2 points", "axe": "fiscalite", "sens": -1, "repond": ["impots"]},
	"aucune_hausse": {"nom": "Aucune hausse d'impôt", "axe": "fiscalite", "sens": -1, "repond": ["impots"]},
	"logements_sociaux": {"nom": "Livrer 2 immeubles de logements sociaux", "axe": "logement", "sens": 1, "repond": ["logement_cher"]},
	"bus_gratuit": {"nom": "Rendre le bus gratuit (la moitié du mandat)", "axe": "transport", "sens": 1, "repond": ["transport", "pollution"]},
	"commissariat": {"nom": "Ouvrir un commissariat", "axe": "securite", "sens": 1, "repond": ["insecurite"]},
	"mediateurs": {"nom": "Déployer des médiateurs de quartier", "axe": "securite", "sens": -1, "repond": ["insecurite"]},
	"plantations": {"nom": "Planter des arbres dans 2 quartiers", "axe": "environnement", "sens": 1, "repond": ["pollution"]},
	"chomage": {"nom": "Faire passer le chômage sous 10 %", "axe": "economie", "sens": -1, "repond": ["chomage"]},
	"ecole": {"nom": "Résorber la liste d'attente scolaire", "axe": "social", "sens": 1, "repond": ["services"]},
	"aide_urgence": {"nom": "Relever l'aide d'urgence", "axe": "social", "sens": 1, "repond": ["impots", "logement_cher"]},
}
## Revendications : dimension de satisfaction (ordre de satisfaction.gd) → clé.
const DEMANDS := ["insecurite", "logement_cher", "chomage", "pollution", "services", "lien_social", "impots"]
const DEMAND_NAMES := {"insecurite": "Insécurité", "logement_cher": "Logement trop cher", "chomage": "Manque d'emplois",
	"pollution": "Pollution et bruit", "services": "Manque de services (école, clinique)", "lien_social": "Isolement",
	"impots": "Impôts et fins de mois", "transport": "Déplacements difficiles"}
## Cause de plainte (social.gd) → revendication.
## I-09-02 (D-271) : la cause est l'indice de social.gd (C_BRUIT … C_SERVICES), pas un texte ; les
## pétitions la gardent en texte (« 3 »). Bruit, pollution → pollution ; stationnement → transport ;
## insécurité ; campements → logement cher ; services.
const COMPLAINT_DEMAND := {0: "pollution", 1: "pollution", 2: "transport", 3: "insecurite", 4: "logement_cher", 5: "services"}


static func complaint_demand(cause) -> String:
	var s := str(cause)
	return str(COMPLAINT_DEMAND.get(int(s), "")) if s.is_valid_int() else ""
## Revendication → (axe, sens) qu'elle appelle, pour la proximité.
const DEMAND_AXIS := {"insecurite": ["securite", 0.6], "logement_cher": ["logement", 0.7], "chomage": ["economie", -0.5],
	"pollution": ["environnement", 0.7], "services": ["fiscalite", 0.4], "lien_social": ["social", 0.4],
	"impots": ["fiscalite", -0.7], "transport": ["transport", 0.6]}
## Préférences de situation par groupe [PI].
const GROUP_PREF := {
	"jeunes": {"transport": 0.5, "environnement": 0.5, "logement": 0.3},
	"familles": {"social": 0.3, "securite": 0.2, "environnement": 0.3},
	"actifs": {"fiscalite": -0.3, "transport": 0.1},
	"retraites": {"securite": 0.5, "environnement": 0.2, "fiscalite": -0.2},
	"precaires": {"social": 0.6, "logement": 0.5, "fiscalite": 0.2},
	"entreprises": {"economie": -0.7, "fiscalite": -0.6},
}
## Décision (politique lancée) → [axe, sens] pour la cohérence avec l'élu (C.6 bis).
const POLICY_AXIS := {"renovation": ["logement", 1], "logement_social": ["logement", 1], "aide_urgence": ["social", 1],
	"bus_gratuit": ["transport", 1], "zfe": ["environnement", 1], "mediateurs": ["securite", -1], "plantations": ["environnement", 1],
	"bassins": ["environnement", 1], "depollution": ["environnement", 1], "renov_thermique": ["environnement", 1],
	"aide_installation": ["economie", -1], "fete_quartier": ["social", 1]}

const W_BILAN := 0.35
const W_REPONSE := 0.35
const W_PROX := 0.2
const W_CRED := 0.1
const LOGIT_T := 0.05            # température du choix [PI]
const DEMAND_REF := 0.6          # dimension perçue sous laquelle naît une revendication
const MANDATE_DAYS := {0: 0, 1: 9, 2: 18, 3: 27}   # réglage « Élections » : désactivées, 3, 6, 9 ans (3 années = 9 jours)
const CAMPAIGN_DAYS := 6
const ROUND2_DAYS := 7
const ROUND2_MIN := 0.10
const SEATS := 33
const MIN_POP := 1000
const NEW_PARTY_POP := 5000
const NEW_PARTY_DEMAND := 0.5
const DEBATE_BONUS := 0.05
const RALLY_BONUS := 0.03
const CONFORM := 0.01
const CONTRARY := -0.02
const CONTRARY_CRED := -0.03
const RESIGN_APPRO := 0.3
const RESIGN_DAYS := 30
const REELECT_MOOD := 0.05
const POLL_MARGIN := 0.03

var game
var lists := {}                  # id → {id, nom, liste, dir {axe: v}, promesses [], cred, joueur, parti}
var player := ""                 # id de la liste du joueur
var elected := ""                # liste au pouvoir
var mandate_start := 0
var next_election := -1
var round2_day := -1
var round2_lists: Array = []
var campaign := false
var debate_done := false
var debate_bonus := {}           # liste → bonus
var objectives: Array = []       # promesses du mandat : {cle, etat, debut, ref}
var mandate_history: Array = []  # {liste, debut, fin, score}
var results: Array = []          # derniers scrutins : {day, tour, parts {liste: part}, participation, par_quartier, par_groupe, elue}
var seats := {}
var voters := {}                 # quartier → true : quartiers où la liste élue est arrivée en tête
var demands := {}                # quartier → {revendication: intensité}
var polls: Array = []
var _low_days := 0
var _last_poll := -999
var _prev_dir := {}              # direction du joueur à la campagne précédente
var force_mandate := -1          # tests : durée du mandat imposée (jours)
var elections_total := 0
var first_rounds := 0           # scrutins tenus (premiers tours et listes uniques)
var _r1_day := -1                # jour du premier tour : le mandat suivant compte à partir de lui
var _next_new := 1


func setup(g) -> void:
	game = g


func reset() -> void:
	lists.clear()
	for k in PARTIES:
		var p: Dictionary = PARTIES[k]
		lists[k] = {"id": k, "nom": str(p.nom), "liste": str(p.nom), "dir": _full_dir(p.dir), "promesses": (p.promesses as Array).duplicate(),
			"cred": 1.0, "joueur": false, "parti": true}
	player = "quartiers"
	lists[player].joueur = true
	elected = player
	mandate_start = _today()
	next_election = -1
	round2_day = -1
	round2_lists = []
	campaign = false
	debate_done = false
	debate_bonus.clear()
	objectives.clear()
	mandate_history.clear()
	results.clear()
	seats.clear()
	voters.clear()
	demands.clear()
	polls.clear()
	_low_days = 0
	_last_poll = -999
	_prev_dir = (lists[player].dir as Dictionary).duplicate()
	elections_total = 0
	first_rounds = 0
	_r1_day = -1
	_next_new = 1
	_set_objectives()
	_schedule()


func _today() -> int:
	return maxi(0, int(game._last_day))


func _full_dir(d: Dictionary) -> Dictionary:
	var out := {}
	for a in AXES:
		out[a] = clampf(float(d.get(a, 0.0)), -1.0, 1.0)
	return out


func mandate_days() -> int:
	if force_mandate >= 0:
		return force_mandate
	var opt := 2
	if game._ui and game._ui.has_method("_opt"):
		opt = int(game._ui._opt("elections", 2))
	return int(MANDATE_DAYS.get(opt, 18))


func _schedule() -> void:
	var md := mandate_days()
	next_election = mandate_start + md if md > 0 else -1


# --- Candidat du joueur --------------------------------------------------------------------

## Le joueur se présente sous la bannière d'un parti prédéfini.
func choose_party(pid: String) -> bool:
	if not lists.has(pid) or not bool(lists[pid].parti):
		return false
	lists[player].joueur = false
	if not bool(lists[player].parti):
		lists.erase(player)
	player = pid
	lists[pid].joueur = true
	return true


## Candidat créé : nom, liste, direction (7 axes), 3 à 5 promesses (T-GOV-16).
func create_candidate(nom: String, liste: String, dir: Dictionary, promesses: Array) -> String:
	var keep := []
	for k in promesses:
		if PROMISES.has(str(k)) and not keep.has(str(k)):
			keep.append(str(k))
	if keep.size() < 3 or keep.size() > 5:
		return ""
	var d := _full_dir(dir)
	var cred := 1.0 - 0.1 * float(contrary_count(d, keep))
	# Changer souvent de direction : − 0,05 par axe déplacé de plus de 0,5 depuis la campagne précédente.
	for a in AXES:
		if absf(float(d[a]) - float(_prev_dir.get(a, 0.0))) > 0.5:
			cred -= 0.05
	if lists.has(player) and not bool(lists[player].parti):
		lists.erase(player)
	elif lists.has(player):
		lists[player].joueur = false
	var id := "joueur"
	lists[id] = {"id": id, "nom": nom, "liste": liste, "dir": d, "promesses": keep, "cred": clampf(cred, 0.0, 1.0), "joueur": true, "parti": false}
	if elected == player and player != id:
		pass
	player = id
	return id


func contrary_count(d: Dictionary, promesses: Array) -> int:
	var n := 0
	for k in promesses:
		var p: Dictionary = PROMISES[str(k)]
		if float(d.get(str(p.axe), 0.0)) * float(p.sens) < -0.3:
			n += 1
	return n


# --- Revendications ------------------------------------------------------------------------

func _demands_day() -> void:
	var G = game.get("_gov")
	demands.clear()
	if G == null:
		return
	for q in G.perc_slow:
		var s: PackedFloat32Array = G.perc_slow[q]
		var f: PackedFloat32Array = G.perc_fast[q]
		var dq := {}
		for k in 7:
			var pk: float = (s[k] + 2.0 * f[k]) / 3.0
			var v := maxf(0.0, DEMAND_REF - pk) / DEMAND_REF
			if v > 0.0:
				dq[DEMANDS[k]] = v
		demands[q] = dq
	var S = game.get("_social")
	if S:
		for q in S.complaints:
			for e in S.complaints[q]:
				var key := complaint_demand(e.cause)
				if key != "":
					var dq: Dictionary = demands.get(q, {})
					dq[key] = float(dq.get(key, 0.0)) + 0.2 * float(e.get("inten", 0.5))
					demands[q] = dq
	for p in G.petitions:
		if str(p.etat) == "ouverte":
			var key := complaint_demand(p.cause)
			if key != "":
				var dq: Dictionary = demands.get(int(p.q), {})
				dq[key] = float(dq.get(key, 0.0)) + 0.15
				demands[int(p.q)] = dq


## Les trois revendications les plus fortes d'un quartier : [[clé, intensité], …].
func top_demands(q: int, n := 3) -> Array:
	var dq: Dictionary = demands.get(q, {})
	var arr := []
	for k in dq:
		arr.append([str(k), float(dq[k])])
	arr.sort_custom(func(a, b): return float(a[1]) > float(b[1]))
	return arr.slice(0, n)


func city_demands(n := 3) -> Array:
	var tot := {}
	for q in demands:
		for k in demands[q]:
			tot[k] = float(tot.get(k, 0.0)) + float(demands[q][k])
	var arr := []
	for k in tot:
		arr.append([str(k), float(tot[k])])
	arr.sort_custom(func(a, b): return float(a[1]) > float(b[1]))
	return arr.slice(0, n)


# --- Vote --------------------------------------------------------------------------------------

func answers(lid: String, key: String) -> bool:
	for k in lists[lid].promesses:
		if key in PROMISES[str(k)].repond:
			return true
	return false


func _reponse(lid: String, q: int) -> float:
	var dq: Dictionary = demands.get(q, {})
	var tot := 0.0
	var hit := 0.0
	for k in dq:
		tot += float(dq[k])
		if answers(lid, str(k)):
			hit += float(dq[k])
	return hit / tot if tot > 0.0 else 0.5


func _group_vector(gname: String, q: int) -> Dictionary:
	var v := {}
	var gp: Dictionary = GROUP_PREF.get(gname, {})
	for a in AXES:
		v[a] = float(gp.get(a, 0.0))
	for k in demands.get(q, {}):
		var da = DEMAND_AXIS.get(str(k))
		if da != null:
			v[str(da[0])] = clampf(float(v[str(da[0])]) + float(da[1]) * float(demands[q][k]), -1.0, 1.0)
	return v


func _proximite(lid: String, gname: String, q: int) -> float:
	var gv := _group_vector(gname, q)
	var d: Dictionary = lists[lid].dir
	var s := 0.0
	for a in AXES:
		s += pow(float(d[a]) - float(gv[a]), 2)
	return 1.0 - sqrt(s) / (2.0 * sqrt(float(AXES.size())))


func _bilan(lid: String, gname: String, q: int) -> float:
	if lid != elected:
		return 0.5
	var G = game.get("_gov")
	var a := 0.5
	if G:
		var v = G.appro.get(gname, {}).get(q)
		a = float(v) if v != null else G.general
	return 0.5 * a + 0.5 * kept_share()


func score(lid: String, gname: String, q: int) -> float:
	var bil := _bilan(lid, gname, q)
	var rep := _reponse(lid, q)
	if lid == elected:   # le sortant n'est cru sur ses promesses qu'à hauteur de son bilan
		rep *= minf(1.0, 2.0 * bil)
	var s := W_BILAN * bil + W_REPONSE * rep + W_PROX * _proximite(lid, gname, q) + W_CRED * float(lists[lid].cred)
	s += float(debate_bonus.get(lid, 0.0))
	if _rallies(lid, q):
		s += RALLY_BONUS
	return s


var _assoc_q = null   # quartiers avec une maison des associations, notés le temps d'un décompte


func _noter_assoc() -> void:
	_assoc_q = {}
	for b in game._bld.values():
		if int(b.kind) == 32:
			_assoc_q[game._quarter(int(b.z) * game.N + int(b.x))] = true


## Ralliement d'une association : le quartier a une maison des associations et la liste reprend sa
## première revendication.
func _rallies(lid: String, q: int) -> bool:
	var top := top_demands(q, 1)
	if top.is_empty():
		return false
	return _has_assoc(q) and answers(lid, str(top[0][0]))


func _has_assoc(q: int) -> bool:
	if _assoc_q != null:
		return _assoc_q.has(q)
	for b in game._bld.values():
		if int(b.kind) == 32 and game._quarter(int(b.z) * game.N + int(b.x)) == q:
			return true
	return false


## Parts de voix d'un tour (cand : listes en lice). Renvoie {parts, participation, par_quartier, par_groupe}.
func tally(cand: Array) -> Dictionary:
	var G = game.get("_gov")
	var tot := {}
	var vq := {}
	var vg := {}
	var w_all := 0.0
	var w_vote := 0.0
	var coh: float = float(game._social.cohesion) if game.get("_social") else 0.3
	_noter_assoc()   # optimisation v1.0 : la ville est relue une fois, pas à chaque score
	for gname in G.GROUPS:
		for q in G.pop_gq.get(gname, {}):
			var w: float = float(G.pop_gq[gname][q])
			if w <= 0.0:
				continue
			var inten := 0.0
			for k in demands.get(q, {}):
				inten += float(demands[q][k])
			var age_b := 0.1 if gname == "retraites" else (-0.08 if gname == "jeunes" else 0.0)
			var part := clampf(0.4 + 0.25 * coh + 0.1 * minf(1.0, inten) + age_b, 0.4, 0.75)
			var ex := {}
			var se := 0.0
			for lid in cand:
				var e := exp(score(lid, gname, q) / LOGIT_T)
				ex[lid] = e
				se += e
			var votes := w * part
			w_all += w
			w_vote += votes
			for lid in cand:
				var v: float = votes * float(ex[lid]) / se
				tot[lid] = float(tot.get(lid, 0.0)) + v
				var dq: Dictionary = vq.get(q, {})
				dq[lid] = float(dq.get(lid, 0.0)) + v
				vq[q] = dq
				var dg: Dictionary = vg.get(gname, {})
				dg[lid] = float(dg.get(lid, 0.0)) + v
				vg[gname] = dg
	_assoc_q = null
	var parts := {}
	for lid in cand:
		parts[lid] = float(tot.get(lid, 0.0)) / w_vote if w_vote > 0.0 else 1.0 / cand.size()
	return {"parts": parts, "participation": w_vote / w_all if w_all > 0.0 else 0.0, "par_quartier": _norm(vq), "par_groupe": _norm(vg)}


func _norm(m: Dictionary) -> Dictionary:
	var out := {}
	for k in m:
		var s := 0.0
		for lid in m[k]:
			s += float(m[k][lid])
		var d := {}
		for lid in m[k]:
			d[lid] = float(m[k][lid]) / s if s > 0.0 else 0.0
		out[k] = d
	return out


func candidates() -> Array:
	var out := []
	for lid in lists:
		if bool(lists[lid].joueur) or bool(lists[lid].parti) or str(lid).begins_with("collectif"):
			out.append(str(lid))
	return out


func _leader(parts: Dictionary) -> String:
	var best := ""
	var bv := -1.0
	for lid in parts:
		if float(parts[lid]) > bv:
			bv = float(parts[lid])
			best = str(lid)
	return best


## Premier tour. Élue au-delà de 50 %, sinon second tour une semaine plus tard (T-GOV-18).
func hold_round1() -> Dictionary:
	_demands_day()
	first_rounds += 1
	_r1_day = _today()
	if int(game._pop) < MIN_POP:
		_emit("election", {}, {"tour": 0, "liste_unique": true, "elue": elected})
		_end_mandate()
		_new_mandate(elected, true)
		return {}
	var cand := candidates()
	var r := tally(cand)
	r.day = _today()
	r.tour = 1
	var lead := _leader(r.parts)
	if float(r.parts[lead]) > 0.5:
		r.elue = lead
		_record(r)
		_elected(lead, r)
	else:
		round2_lists = []
		for lid in r.parts:
			if float(r.parts[lid]) >= ROUND2_MIN:
				round2_lists.append(str(lid))
		if round2_lists.size() < 2:
			var srt := (r.parts.keys() as Array)
			srt.sort_custom(func(a, b): return float(r.parts[a]) > float(r.parts[b]))
			round2_lists = [str(srt[0]), str(srt[1])]
		round2_day = _today() + ROUND2_DAYS
		r.elue = ""
		_record(r)
		game._log_event("Élections : aucune liste au-dessus de 50 %%, second tour dans %d jours entre %s" % [ROUND2_DAYS, ", ".join(round2_lists.map(func(l): return str(lists[l].liste)))], "election")
	return r


func hold_round2() -> Dictionary:
	_demands_day()
	var r := tally(round2_lists)
	r.day = _today()
	r.tour = 2
	var lead := _leader(r.parts)
	r.elue = lead
	round2_day = -1
	round2_lists = []
	_record(r)
	_elected(lead, r)
	return r


func _record(r: Dictionary) -> void:
	results.append(r)
	while results.size() > 4:
		results.pop_front()
	elections_total += 1
	var parts := {}
	for lid in r.parts:
		parts[str(lists[lid].liste)] = snappedf(float(r.parts[lid]), 0.001)
	_emit("election", {}, {"tour": int(r.tour), "parts": parts, "participation": snappedf(float(r.participation), 0.01), "elue": str(r.get("elue", ""))})


func _elected(lid: String, r: Dictionary) -> void:
	# Sièges : moitié (arrondie au-dessus) à la gagnante, reste à la proportionnelle (plus forts restes).
	seats.clear()
	var half := int(ceil(SEATS / 2.0))
	seats[lid] = half
	var rest := SEATS - half
	var quotas := []
	var given := 0
	for l in r.parts:
		var qv: float = float(r.parts[l]) * rest
		seats[l] = int(seats.get(l, 0)) + int(floor(qv))
		given += int(floor(qv))
		quotas.append([str(l), qv - floor(qv)])
	quotas.sort_custom(func(a, b): return float(a[1]) > float(b[1]))
	var k := 0
	while given < rest and k < quotas.size():
		seats[str(quotas[k][0])] = int(seats.get(str(quotas[k][0]), 0)) + 1
		given += 1
		k += 1
	voters.clear()
	for q in r.par_quartier:
		if _leader(r.par_quartier[q]) == lid:
			voters[int(q)] = true
	var reelected := lid == elected
	_end_mandate()
	_new_mandate(lid, reelected)


func _end_mandate() -> void:
	_eval_objectives(true)
	var lid := elected
	if lists.has(lid):
		lists[lid].cred = kept_share() if not objectives.is_empty() else float(lists[lid].cred)
	mandate_history.append({"liste": str(lists[lid].liste) if lists.has(lid) else lid, "debut": mandate_start, "fin": _today(), "score": snappedf(kept_share(), 0.01)})
	while mandate_history.size() > 12:
		mandate_history.pop_front()


func _new_mandate(lid: String, reelected: bool) -> void:
	var was_player: bool = elected == player
	elected = lid
	# Le calendrier suit la date du premier tour (le second tour ne décale pas les scrutins suivants).
	mandate_start = _r1_day if _r1_day >= 0 else _today()
	_r1_day = -1
	campaign = false
	debate_done = false
	debate_bonus.clear()
	_prev_dir = (lists[player].dir as Dictionary).duplicate() if lists.has(player) else {}
	_set_objectives()
	_schedule()
	if reelected:
		if game.get("_social"):
			game._social.add_mood(REELECT_MOOD, -1.0, 0.15)
		game._log_event("Réélection de la liste « %s » : nouveaux objectifs du mandat" % str(lists[lid].liste), "election")
	else:
		game._log_event("Nouvelle majorité : %s. Les objectifs du mandat changent ; la partie continue." % str(lists[lid].liste), "election")
	if was_player and lid != player:
		_emit("defaite_joueur", {}, {"elue": lid})


func _set_objectives() -> void:
	objectives.clear()
	if not lists.has(elected):
		return
	for k in lists[elected].promesses:
		var o := {"cle": str(k), "etat": "en_cours", "debut": _today(), "ref": _ref_value(str(k))}
		if str(k) == "aucune_hausse":
			for z in range(1, 6):
				o["ref_z%d" % z] = int(game._tax_vote[z])
		objectives.append(o)


# --- Promesses mesurées ----------------------------------------------------------------------

func _soc_count() -> int:
	var n := 0
	for b in game._bld.values():
		n += int(int(b.kind) == game.Z_RES and bool(b.get("soc", false)))
	return n


func _ref_value(k: String) -> float:
	match k:
		"baisse_impot", "aucune_hausse":
			return float(game._tax[game.Z_RES])
		"logements_sociaux":
			return float(_soc_count())
	return 0.0


## [atteint maintenant, impossible désormais, texte d'avancement]
func promise_progress(o: Dictionary) -> Array:
	var k := str(o.cle)
	var P = game.get("_policies")
	match k:
		"baisse_impot":
			var t := int(game._tax_vote[game.Z_RES])
			return [t <= int(o.ref) - 2, false, "impôt des ménages %d %% (objectif ≤ %d %%)" % [t, int(o.ref) - 2]]
		"aucune_hausse":
			var up := false
			for z in range(1, 6):
				up = up or int(game._tax_vote[z]) > int(o.get("ref_z%d" % z, game._tax_vote[z]))
			return [not up, up, "aucun taux relevé" if not up else "un taux a été relevé"]
		"logements_sociaux":
			var n := _soc_count() - int(o.ref)
			return [n >= 2, false, "%d immeuble(s) de logements sociaux livrés sur 2" % maxi(0, n)]
		"bus_gratuit":
			var on: bool = P != null and P.has_any("bus_gratuit")
			if on:
				o.jours = int(o.get("jours", 0)) + int(o.get("_last", -1) != _today())
				o._last = _today()
			var need := maxi(1, int(ceil(mandate_days() / 2.0)))
			return [int(o.get("jours", 0)) >= need, false, "%d jour(s) de gratuité sur %d" % [int(o.get("jours", 0)), need]]
		"commissariat":
			var has := false
			for b in game._bld.values():
				has = has or (int(b.kind) == game.S_POLICE and int(b.get("build", 0)) <= 0 and not bool(b.get("works", false)))
			return [has, false, "commissariat ouvert" if has else "aucun commissariat"]
		"mediateurs":
			var on: bool = P != null and P.has_any("mediateurs")
			return [on, false, "médiateurs actifs" if on else "pas de médiateurs"]
		"plantations":
			var n: int = (P.quarters_with("plantations") as Array).size() if P else 0
			return [n >= 2, false, "%d quartier(s) plantés sur 2" % n]
		"chomage":
			var u: float = float(game._unemployment)
			return [u < 0.10, false, "chômage %d %% (objectif < 10 %%)" % int(u * 100.0)]
		"ecole":
			var w: int = game._institutions.waiting_total() if game.get("_institutions") else 0
			return [w == 0, false, "%d élève(s) en attente" % w]
		"aide_urgence":
			var on: bool = P != null and P.has_any("aide_urgence")
			return [on, false, "plafond relevé" if on else "plafond inchangé"]
	return [false, false, "?"]


## Critères mesurés chaque jour ; à la fin du mandat, l'état final est figé (T-GOV-17).
func _eval_objectives(final := false) -> void:
	var md := maxi(1, mandate_days())
	var left := (mandate_start + md) - _today()
	for o in objectives:
		if str(o.etat) in ["tenue", "abandonnee"] and not final:
			continue
		var pr := promise_progress(o)
		var etat := str(o.etat)
		if bool(pr[1]):
			etat = "abandonnee"
		elif bool(pr[0]):
			# Les promesses « tenir jusqu'à la fin » (impôts) ne sont tenues qu'à la fin du mandat.
			etat = "tenue" if (final or not (str(o.cle) in ["baisse_impot", "aucune_hausse"])) else "en_cours"
		else:
			etat = "non_tenue" if final else ("compromise" if left * 3 < md else "en_cours")
		if etat != str(o.etat):
			if etat == "tenue":
				_emit("promesse_tenue", {}, {"promesse": str(o.cle)})
				game._log_event("Promesse tenue : %s" % PROMISES[str(o.cle)].nom, "promesse")
			elif etat == "abandonnee":
				_emit("promesse_abandonnee", {}, {"promesse": str(o.cle)})
				game._log_event("Promesse abandonnée : %s" % PROMISES[str(o.cle)].nom, "promesse")
			o.etat = etat


func kept_share() -> float:
	if objectives.is_empty():
		return 0.5
	var n := 0
	for o in objectives:
		n += int(str(o.etat) == "tenue")
	return float(n) / objectives.size()


# --- Cohérence avec l'élu (C.6 bis) ------------------------------------------------------------

## Décision du joueur sur un axe (sens + ou −) : effet chez les électeurs de la liste élue (T-GOV-21).
func on_decision(axe: String, sens: int) -> void:
	if not lists.has(elected) or sens == 0:
		return
	var d := float(lists[elected].dir.get(axe, 0.0))
	if absf(d) < 0.2:
		return
	var conforme := d * float(sens) > 0.0
	var G = game.get("_gov")
	if G:
		for q in voters:
			G.add_recent(int(q), CONFORM if conforme else CONTRARY)
	if not conforme:
		lists[elected].cred = clampf(float(lists[elected].cred) + CONTRARY_CRED, 0.0, 1.0)


func on_tax_change(z: int, old: int, nv: int) -> void:
	if nv != old:
		on_decision("fiscalite", 1 if nv > old else -1)


func on_policy(model: String) -> void:
	var a = POLICY_AXIS.get(model)
	if a != null:
		on_decision(str(a[0]), int(a[1]))


## Direction de l'élu : biais des demandes des quartiers (missions dérivées, C.6 bis).
func mission_bias(kind: String, slot := -1) -> float:
	if not lists.has(elected):
		return 1.0
	var d: Dictionary = lists[elected].dir
	var v := 0.0
	match kind:
		"traffic":
			v = float(d.transport)
		"homeless":
			v = maxf(float(d.logement), float(d.social))
		"jobs":
			v = -float(d.economie)
		"cover":
			v = float(d.environnement) if slot == 4 else (float(d.transport) if slot == 5 else (float(d.securite) if slot == 2 else (float(d.social) if slot in [0, 1] else 0.0)))
	return 1.0 + 2.0 * maxf(0.0, v)


# --- Journée -------------------------------------------------------------------------------------

func on_day() -> void:
	var day := _today()
	_demands_day()
	_eval_objectives()
	var G = game.get("_gov")
	if G:
		_low_days = _low_days + 1 if G.general < RESIGN_APPRO else 0
		if _low_days >= RESIGN_DAYS:
			_low_days = 0
			if game.get("_social"):
				game._social.add_mood(-0.02)
			game._log_event("Démission d'un adjoint au maire : l'approbation reste sous 30 % depuis un mois", "demission")
			_emit("demission_adjoint", {}, {})
	if bool(game.get("_catching_up")):   # I-09-01 : scrutins et campagne reportés au premier jour joué
		return
	if round2_day >= 0 and day >= round2_day:
		hold_round2()
		return
	if next_election < 0:
		return
	if not campaign and day >= next_election - CAMPAIGN_DAYS:
		_open_campaign()
	@warning_ignore("integer_division")
	if campaign and not debate_done and day >= next_election - CAMPAIGN_DAYS / 2:
		_debate()
	if (campaign and day - _last_poll >= 7) or (not campaign and day - _last_poll >= 30):
		poll()
	if day >= next_election and round2_day < 0:
		hold_round1()


func _open_campaign() -> void:
	campaign = true
	_maybe_new_party()
	_emit("campagne", {}, {"scrutin": next_election})
	game._log_event("Ouverture de la campagne : scrutin dans %d jours" % CAMPAIGN_DAYS, "campagne")
	poll()


func _maybe_new_party() -> void:
	if int(game._pop) <= NEW_PARTY_POP:
		return
	var cd := city_demands(1)
	if cd.is_empty():
		return
	var key := str(cd[0][0])
	var n := maxf(1.0, float(demands.size()))
	if float(cd[0][1]) / n < NEW_PARTY_DEMAND:
		return
	for lid in candidates():
		if answers(lid, key):
			return
	var prom := []
	for k in PROMISES:
		if key in PROMISES[k].repond:
			prom.append(k)
	if prom.is_empty():
		return
	var da = DEMAND_AXIS.get(key, ["social", 0.5])
	var id := "collectif%d" % _next_new
	_next_new += 1
	lists[id] = {"id": id, "nom": "Collectif « %s »" % DEMAND_NAMES.get(key, key), "liste": "Collectif « %s »" % DEMAND_NAMES.get(key, key),
		"dir": _full_dir({str(da[0]): float(da[1]) / absf(float(da[1])) * 0.8}), "promesses": prom.slice(0, 3), "cred": 0.8, "joueur": false, "parti": false}
	_emit("nouvelle_liste", {}, {"liste": id, "revendication": key})
	game._log_event("Nouvelle liste : %s" % str(lists[id].liste), "election")


func _debate() -> void:
	debate_done = true
	var top := city_demands(3)
	for lid in candidates():
		for t in top:
			if answers(lid, str(t[0])):
				debate_bonus[lid] = DEBATE_BONUS
				break
	_emit("debat", {}, {"gagnants": debate_bonus.keys()})


## Sondage : intentions de vote (marge ± 3 points).
func poll() -> Dictionary:
	_last_poll = _today()
	var r := tally(candidates())
	var p := {"day": _today(), "parts": r.parts, "marge": POLL_MARGIN}
	polls.append(p)
	while polls.size() > 6:
		polls.pop_front()
	_emit("sondage", {}, {"n": (r.parts as Dictionary).size()})
	return p


func _emit(kind: String, ids: Dictionary, vals: Dictionary) -> void:
	if game._ev:
		game._ev.emit_record({"kind": kind, "src": "politique", "ids": ids, "vals": vals, "text": ""})


# --- Sauvegarde (section « politique ») -------------------------------------------------------

func save_data() -> Dictionary:
	return {"listes": lists.duplicate(true), "joueur": player, "elue": elected, "debut": mandate_start, "scrutin": next_election,
		"tour2": round2_day, "tour2_listes": round2_lists.duplicate(), "campagne": campaign, "debat": debate_done,
		"bonus": debate_bonus.duplicate(), "objectifs": objectives.duplicate(true), "historique": mandate_history.duplicate(true),
		"resultats": results.duplicate(true), "sieges": seats.duplicate(), "electeurs": voters.keys(), "bas": _low_days,
		"sondage": _last_poll, "dir_prec": _prev_dir.duplicate(), "n": elections_total, "next_new": _next_new, "scrutins": first_rounds, "j_tour1": _r1_day}


## Sans section (étape 12) : partis créés, premier scrutin un mandat après le chargement.
func load_data(d: Dictionary) -> void:
	reset()
	if d.is_empty():
		return
	lists.clear()
	for lid in d.get("listes", {}):
		var l: Dictionary = (d.listes[lid] as Dictionary).duplicate(true)
		l.dir = _full_dir(l.get("dir", {}))
		lists[str(lid)] = l
	for k in PARTIES:
		if not lists.has(k):
			var p: Dictionary = PARTIES[k]
			lists[k] = {"id": k, "nom": str(p.nom), "liste": str(p.nom), "dir": _full_dir(p.dir), "promesses": (p.promesses as Array).duplicate(), "cred": 1.0, "joueur": false, "parti": true}
	player = str(d.get("joueur", "quartiers"))
	elected = str(d.get("elue", player))
	if not lists.has(player):
		player = "quartiers"
	if not lists.has(elected):
		elected = player
	mandate_start = int(d.get("debut", _today()))
	next_election = int(d.get("scrutin", -1))
	round2_day = int(d.get("tour2", -1))
	round2_lists = []
	for l in d.get("tour2_listes", []):
		if lists.has(str(l)):
			round2_lists.append(str(l))
	campaign = bool(d.get("campagne", false))
	debate_done = bool(d.get("debat", false))
	debate_bonus = (d.get("bonus", {}) as Dictionary).duplicate()
	objectives.clear()
	for o in d.get("objectifs", []):
		var oo: Dictionary = (o as Dictionary).duplicate()
		if PROMISES.has(str(oo.get("cle", ""))):
			objectives.append(oo)
	mandate_history = (d.get("historique", []) as Array).duplicate(true)
	results = (d.get("resultats", []) as Array).duplicate(true)
	seats = (d.get("sieges", {}) as Dictionary).duplicate()
	voters.clear()
	for q in d.get("electeurs", []):
		voters[int(q)] = true
	_low_days = int(d.get("bas", 0))
	_last_poll = int(d.get("sondage", -999))
	_prev_dir = (d.get("dir_prec", {}) as Dictionary).duplicate()
	elections_total = int(d.get("n", 0))
	first_rounds = int(d.get("scrutins", 0))
	_r1_day = int(d.get("j_tour1", -1))
	_next_new = int(d.get("next_new", 1))
