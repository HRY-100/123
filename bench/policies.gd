extends RefCounted
## Politiques municipales (intervention I-08-02, 05_08 §C.3, P5.8-D2).
##
## Les politiques sont des données : un modèle du catalogue (CATALOG), une cible (ville ou
## quartier), une durée, un coût de départ payé par tranches et un coût mensuel. Cycle :
## instruction (INSTR_DAYS jours, remplacée par l'administration en I-08-03) → active →
## terminée, avec résultat mesuré. Une politique n'écrit pas les données des autres modules :
## ils lisent ses crochets (active_in, factor) ou elle appelle leur fonction publique
## (game.repair, env.set_retention, env.depollute_step, social.force_fete, game._toggle_social).
##
## Contrats issus des dilemmes (révision 17, `_contracts`) : modèle « contrat », actif tout de
## suite, montant mensuel au grand livre (catégorie « decisions », comme avant), sans instruction.
##
## Mesure du résultat (05_08 §F) : projection sans politique = valeur au début + pente des jours
## relevés avant le début (30 au plus) × durée ; résultat = valeur finale − projection, publié
## avec la mention « estimation ».

const INSTR_DAYS := 5        # [PI] délai d'instruction en attendant l'administration (I-08-03)
const TRANCHE_DAYS := 30     # [PI] coût de départ payé en tranches égales sur 30 jours au plus
const SAMPLES_MAX := 30      # relevés gardés avant le début (pente)
const RENOV_HP := 3.0        # [PI] PV rendus par jour aux logements les plus abîmés de la cible
const RENOV_PER_DAY := 12    # [PI] immeubles rénovés par jour au plus
const SOCIAL_EVERY := 20     # [PI] un immeuble passé en logement social tous les 20 jours
const CRIME_F := 0.85        # médiateurs : criminalité − 15 %
const GREEN_ADD := 0.2       # plantations : verdure + 0,2
const ZFE_CAR := 1.3         # zone à faibles émissions : coût de la voiture + 30 %
const REOPEN_F := 1.5        # aide à l'installation : reprise des locaux vacants + 50 %
const AID_F := 1.5           # plafond de l'aide d'urgence × 1,5
const RESULTS_MAX := 20

## Catalogue de départ (05_08 §C.3) [PI pour tous les montants].
## id → nom, domaine, coût de départ, coût mensuel, durée (mois), cible, travaux, indicateur.
const CATALOG := {
	"renovation": {"nom": "Subvention à la rénovation", "dom": "Logement", "cout": 20000, "mois": 300, "duree": 6, "cible": "quartier", "travaux": true, "ind": "hp_res", "sens": 1},
	"logement_social": {"nom": "Logements sociaux", "dom": "Logement", "cout": 15000, "mois": 300, "duree": 6, "cible": "quartier", "travaux": true, "ind": "soc_share", "sens": 1},
	"aide_urgence": {"nom": "Plafond de l'aide d'urgence relevé", "dom": "Social", "cout": 0, "mois": 500, "duree": 6, "cible": "ville", "travaux": false, "ind": "impayes", "sens": -1},
	"bus_gratuit": {"nom": "Gratuité des bus", "dom": "Transport", "cout": 0, "mois": 200, "duree": 6, "cible": "ville", "travaux": false, "ind": "bus_share", "sens": 1},
	"zfe": {"nom": "Zone à faibles émissions", "dom": "Transport", "cout": 3000, "mois": 100, "duree": 12, "cible": "quartier", "travaux": false, "ind": "air_q", "sens": -1},
	"mediateurs": {"nom": "Médiateurs de quartier", "dom": "Prévention", "cout": 0, "mois": 600, "duree": 6, "cible": "quartier", "travaux": false, "ind": "crime_q", "sens": -1},
	"plantations": {"nom": "Plantations", "dom": "Environnement", "cout": 6000, "mois": 50, "duree": 12, "cible": "quartier", "travaux": true, "ind": "air_q", "sens": -1},
	"bassins": {"nom": "Désimperméabilisation et bassins", "dom": "Environnement", "cout": 10000, "mois": 50, "duree": 12, "cible": "quartier", "travaux": true, "ind": "flood_q", "sens": -1},
	"depollution": {"nom": "Dépollution des sols", "dom": "Environnement", "cout": 8000, "mois": 0, "duree": 2, "cible": "quartier", "travaux": true, "ind": "soil_q", "sens": -1},
	"renov_thermique": {"nom": "Rénovation thermique", "dom": "Rénovation", "cout": 12000, "mois": 100, "duree": 12, "cible": "quartier", "travaux": true, "ind": "heat_emis", "sens": -1},
	"aide_installation": {"nom": "Aide à l'installation", "dom": "Économie", "cout": 0, "mois": 400, "duree": 6, "cible": "quartier", "travaux": false, "ind": "vacant_q", "sens": -1},
	"fete_quartier": {"nom": "Fête de quartier", "dom": "Vie sociale", "cout": 1500, "mois": 0, "duree": 1, "cible": "quartier", "travaux": false, "ind": "cohesion", "sens": 1},
}
const IND_NAMES := {"hp_res": "état moyen des logements (PV)", "soc_share": "part des logements sociaux", "impayes": "ménages en impayé",
	"bus_share": "part des trajets en bus", "air_q": "pollution de l'air", "crime_q": "criminalité", "flood_q": "risque d'inondation",
	"soil_q": "pollution des sols", "heat_emis": "émissions du chauffage", "vacant_q": "locaux d'activité vacants", "cohesion": "cohésion"}

var game
var list := {}               # pol_id → enregistrement (voir propose)
var results: Array = []      # résultats mesurés (les RESULTS_MAX derniers)
var next_id := 1
var started_total := 0
var _hooks := {}             # crochet → {quartier (−1 ville) : true} pour les politiques actives


func setup(g) -> void:
	game = g


func reset() -> void:
	list.clear()
	results.clear()
	next_id = 1
	started_total = 0
	_hooks.clear()


func _today() -> int:
	return maxi(0, int(game._last_day))


func _q_count() -> int:
	@warning_ignore("integer_division")
	var s: int = int(game.N) / int(game.Q_SIZE)
	return s * s


## Propose une politique du catalogue (Gestion › Politiques, dilemmes, tests). Renvoie son
## identifiant, ou −1 (modèle inconnu, cible invalide, même politique déjà en cours sur la cible).
func propose(model: String, q: int = -1) -> int:
	var m = CATALOG.get(model)
	if m == null:
		return -1
	if str(m.cible) == "ville":
		q = -1
	elif q < 0 or q >= _q_count():
		return -1
	for p in list.values():
		if str(p.m) == model and int(p.q) == q and str(p.etat) != "terminee":
			return -1
	var id := next_id
	next_id += 1
	list[id] = {"id": id, "m": model, "q": q, "etat": "instruction", "depot": _today(), "debut": -1, "fin": -1,
		"paye": 0.0, "v0": 0.0, "pente": 0.0, "samples": [indicator(model, q)], "jours_sociaux": 0}
	var gov = game.get("_gov")
	if gov:   # I-08-03 : dossier déposé au service compétent ; l'instruction suit sa file
		list[id].dossier = gov.file("politique", id, gov.service_for(model))
		gov.on_policy_proposed(model, q)
	var pol = game.get("_politics")
	if pol:   # I-08-04 : cohérence avec la direction de l'élu
		pol.on_policy(model)
	if game._ev:
		game._ev.emit_record({"kind": "politique_proposee", "src": "policies", "ids": {"pol": id, "q": q},
			"vals": {"modele": model}, "text": ""})
	return id


## I-08-03 : dossier instruit par l'administration : la politique démarre au jour suivant.
func instruction_done(id: int) -> void:
	if list.has(id) and str(list[id].etat) == "instruction":
		list[id].instruit = true


## I-08-03 : sous tutelle, seules les aides continuent.
const AID_MODELS := ["aide_urgence", "aide_installation"]
func _frozen(model: String) -> bool:
	var gov = game.get("_gov")
	return gov != null and bool(gov.tutelle) and not (model in AID_MODELS)


## Contrat (dilemmes, ancienne sauvegarde) : montant mensuel (+ recette, − dépense) pendant « mois » mois.
func start_contract(mois: int, montant: float, libelle: String) -> int:
	var id := next_id
	next_id += 1
	list[id] = {"id": id, "m": "contrat", "q": -1, "etat": "active", "depot": _today(), "debut": _today(), "fin": -1,
		"mois_restants": mois, "montant": montant, "libelle": libelle, "paye": 0.0}
	return id


## Somme mensuelle des contrats en cours (bilan mensuel, catégorie « decisions »).
func contracts_month() -> float:
	var s := 0.0
	for p in list.values():
		if str(p.m) == "contrat" and str(p.etat) == "active":
			s += float(p.montant)
	return s


func contracts() -> Array:
	var out := []
	for p in list.values():
		if str(p.m) == "contrat" and str(p.etat) == "active":
			out.append(p)
	return out


## Clôture du mois : les contrats perdent un mois (comme `_contracts` avant I-08-02).
func on_month() -> void:
	for id in list.keys():
		var p: Dictionary = list[id]
		if str(p.m) != "contrat" or str(p.etat) != "active":
			continue
		p.mois_restants = int(p.mois_restants) - 1
		if int(p.mois_restants) <= 0:
			list.erase(id)


## Une journée (horloge, priorité 78, avant le flux du budget) : instruction, début, tranches,
## coût mensuel, effets, fin et mesure du résultat.
func on_day() -> void:
	var day := _today()
	var ml: float = float(game._month_len()) if game.has_method("_month_len") else 30.0
	for id in list.keys():
		var p: Dictionary = list[id]
		var model := str(p.m)
		if model == "contrat":
			continue
		var m: Dictionary = CATALOG[model]
		var q := int(p.q)
		match str(p.etat):
			"instruction":
				_sample(p)
				var pret: bool = bool(p.get("instruit", false)) if p.has("dossier") else day - int(p.depot) >= INSTR_DAYS
				if pret and not _frozen(model):
					_start(p, day)
			"active", "suspendue":
				if _frozen(model):
					if str(p.etat) != "suspendue":
						p.etat = "suspendue"
						_rebuild_hooks()
					continue
				# Coût de départ par tranches (travaux) ou d'un coup ; puis coût mensuel au jour le jour.
				var cout := float(m.cout)
				var dus := cout
				if bool(m.travaux):
					var jt := mini(TRANCHE_DAYS, int(m.duree) * 30)
					dus = minf(cout, cout * float(day - int(p.debut) + 1) / float(maxi(1, jt)))
				var reste := dus - float(p.paye)
				var ok := true
				if reste > 0.01:
					ok = game._ledger.post("politiques_travaux" if bool(m.travaux) else "politiques", -reste, -1, true)
					if ok:
						p.paye = float(p.paye) + reste
				if ok and float(m.mois) > 0.0:
					ok = game._ledger.post("politiques", -float(m.mois) / ml, -1, true)
				var etat := "active" if ok else "suspendue"
				if etat != str(p.etat):
					p.etat = etat
					_rebuild_hooks()
					if not ok:
						game._log_event("Politique « %s » suspendue : fonds insuffisants" % m.nom, "politique_suspendue")
				if ok:
					_daily_effect(p, model, q, day)
				if day >= int(p.fin):
					_finish(id, p, day)
	_rebuild_hooks()


func _sample(p: Dictionary) -> void:
	var s: Array = p.samples
	s.append(indicator(str(p.m), int(p.q)))
	while s.size() > SAMPLES_MAX:
		s.pop_front()


func _start(p: Dictionary, day: int) -> void:
	var m: Dictionary = CATALOG[str(p.m)]
	var s: Array = p.samples
	var v0 := indicator(str(p.m), int(p.q))
	p.v0 = v0
	p.pente = (v0 - float(s[0])) / float(maxi(1, s.size())) if s.size() > 0 else 0.0
	p.debut = day
	p.fin = day + maxi(1, int(m.duree)) * 30
	p.etat = "active"
	started_total += 1
	_rebuild_hooks()
	_start_effect(p, str(p.m), int(p.q), day)
	game._log_event("Politique « %s » lancée%s : %d mois" % [m.nom, "" if int(p.q) < 0 else " (" + game._quarter_name(int(p.q)) + ")", int(m.duree)], "politique_debut")
	if game._ev:
		game._ev.emit_record({"kind": "politique_debut", "src": "policies", "ids": {"pol": int(p.id), "q": int(p.q)},
			"vals": {"modele": str(p.m), "v0": snappedf(v0, 0.001)}, "text": ""})


func _finish(id: int, p: Dictionary, day: int) -> void:
	var m: Dictionary = CATALOG[str(p.m)]
	var v1 := indicator(str(p.m), int(p.q))
	var proj := float(p.v0) + float(p.pente) * float(day - int(p.debut))
	var r := {"pol": id, "modele": str(p.m), "nom": str(m.nom), "q": int(p.q), "debut": int(p.debut), "fin": day,
		"v0": float(p.v0), "v1": v1, "projection": proj, "resultat": v1 - proj, "favorable": (v1 - proj) * float(m.sens) > 0.0,
		"cout": float(p.paye) + float(m.mois) * float(m.duree)}
	results.append(r)
	while results.size() > RESULTS_MAX:
		results.pop_front()
	p.etat = "terminee"
	list.erase(id)
	_end_effect(p, str(p.m), int(p.q))
	_rebuild_hooks()
	game._log_event("Politique « %s » terminée : %s %+.3f par rapport à la tendance (estimation)" % [m.nom, IND_NAMES[str(m.ind)], v1 - proj], "politique_resultat")
	if game._ev:
		game._ev.emit_record({"kind": "politique_resultat", "src": "policies", "ids": {"pol": id, "q": int(p.q)},
			"vals": {"modele": str(p.m), "v0": snappedf(float(p.v0), 0.001), "v1": snappedf(v1, 0.001), "projection": snappedf(proj, 0.001)}, "text": ""})


# --- Crochets lus par les autres modules --------------------------------------------------------

func _rebuild_hooks() -> void:
	_hooks.clear()
	for p in list.values():
		if str(p.m) == "contrat" or str(p.etat) != "active":
			continue
		var h: Dictionary = _hooks.get(str(p.m), {})
		h[int(p.q)] = true
		_hooks[str(p.m)] = h


## Vrai si une politique « model » est active quelque part (test rapide des boucles chaudes).
func has_any(model: String) -> bool:
	return _hooks.has(model)


## Vrai si une politique « model » est active sur le quartier q (ou sur toute la ville).
func active_in(model: String, q: int = -1) -> bool:
	var h = _hooks.get(model)
	if h == null:
		return false
	return h.has(-1) or h.has(q)


## Facteur d'un crochet pour le quartier q (1 sans politique).
func factor(hook: String, q: int = -1) -> float:
	match hook:
		"crime":
			return CRIME_F if active_in("mediateurs", q) else 1.0
		"car_cost":
			return ZFE_CAR if active_in("zfe", q) else 1.0
		"reopen":
			return REOPEN_F if active_in("aide_installation", q) else 1.0
		"aid_cap":
			return AID_F if active_in("aide_urgence") else 1.0
		"green":
			return GREEN_ADD if active_in("plantations", q) else 0.0
	return 1.0


## Commandes publiques en cours (politiques de travaux actives) : lues par les entreprises
## « Bâtiment et travaux » (economy.gd).
func works_orders() -> int:
	var n := 0
	for p in list.values():
		if str(p.m) != "contrat" and str(p.etat) == "active" and bool(CATALOG[str(p.m)].travaux):
			n += 1
	return n


func quarters_with(model: String) -> Array:
	var h = _hooks.get(model, {})
	return (h as Dictionary).keys()


# --- Effets propres à chaque politique -------------------------------------------------------

func _start_effect(_p: Dictionary, model: String, q: int, day: int) -> void:
	match model:
		"bassins":
			if game._environ:
				game._environ.set_retention(q, true)
		"fete_quartier":
			if game._social:
				game._social.force_fete(q, day)


func _end_effect(_p: Dictionary, model: String, q: int) -> void:
	match model:
		"bassins":
			if game._environ:
				game._environ.set_retention(q, false)


func _daily_effect(p: Dictionary, model: String, q: int, day: int) -> void:
	match model:
		"renovation":
			var cand := []
			for id in game._bld:
				var b: Dictionary = game._bld[id]
				if int(b.kind) == game.Z_RES and _q_of(b) == q and float(b.get("hp", 100.0)) < 100.0 and float(b.get("build", 0.0)) <= 0.0:
					cand.append([float(b.get("hp", 100.0)), int(id)])
			cand.sort()
			for k in mini(RENOV_PER_DAY, cand.size()):
				game.repair(int(cand[k][1]), RENOV_HP)
		"logement_social":
			if (day - int(p.debut) - 1) % SOCIAL_EVERY == 0:   # le lendemain du début, puis tous les 20 jours
				var best := -1
				var best_lv := 99.0
				for id in game._bld:
					var b: Dictionary = game._bld[id]
					if int(b.kind) == game.Z_RES and _q_of(b) == q and not bool(b.get("soc", false)) and not game.is_abandoned(b):
						var lv: float = game._land[int(b.z) * game.N + int(b.x)]
						if lv < best_lv:
							best_lv = lv
							best = int(id)
				if best >= 0:
					game._toggle_social(best)
		"depollution":
			if game._environ:
				game._environ.depollute_step(q, 0.2, 0.25)


func _q_of(b: Dictionary) -> int:
	@warning_ignore("integer_division")
	var side: int = int(game.N) / int(game.Q_SIZE)
	@warning_ignore("integer_division")
	return (int(b.z) / int(game.Q_SIZE)) * side + int(b.x) / int(game.Q_SIZE)


# --- Indicateurs attendus --------------------------------------------------------------------

func indicator(model: String, q: int) -> float:
	var m = CATALOG.get(model)
	if m == null:
		return 0.0
	match str(m.ind):
		"hp_res":
			var s := 0.0
			var n := 0
			for b in game._bld.values():
				if int(b.kind) == game.Z_RES and (q < 0 or _q_of(b) == q):
					s += float(b.get("hp", 100.0))
					n += 1
			return s / n if n > 0 else 100.0
		"soc_share":
			var s := 0
			var n := 0
			for b in game._bld.values():
				if int(b.kind) == game.Z_RES and (q < 0 or _q_of(b) == q):
					n += 1
					s += int(bool(b.get("soc", false)))
			return float(s) / n if n > 0 else 0.0
		"impayes":
			var c = game._citizens
			if c == null:
				return 0.0
			var s := 0.0
			for h in c.hh.n:
				if h < c.hh.arrears.size() and int(c.hh.arrears[h]) > 0:
					s += float(c.hh.weight[h])
			return s
		"bus_share":
			var mob = game._mobility
			if mob == null or mob.hab.is_empty():
				return 0.0
			var n := 0
			for v in mob.hab.values():
				n += int(int(v[0]) == mob.BUS)
			return float(n) / float(mob.hab.size())
		"air_q":
			return _mean_q(game._pollution, q)
		"crime_q":
			if q >= 0 and q < game._q_crime.size():
				return float(game._q_crime[q])
			return _mean_q(game._crime, q)
		"flood_q":
			return game._environ.flood_risk_q(q) if game._environ else 0.0
		"soil_q":
			return _mean_q(game._environ.soil, q) if game._environ else 0.0
		"heat_emis":
			return float(game._environ.emis_day.get("chauffage", 0.0)) if game._environ else 0.0
		"vacant_q":
			var n := 0
			for b in game._bld.values():
				var k := int(b.kind)
				if k >= 2 and k <= 5 and (q < 0 or _q_of(b) == q) and int(b.get("occ", 0)) == game.OCC_VACANT:
					n += 1
			return float(n)
		"cohesion":
			return float(game._social.cohesion) if game._social else 0.0
	return 0.0


func _mean_q(arr, q: int) -> float:
	var N: int = int(game.N)
	if arr == null or arr.size() < N * N:
		return 0.0
	var Q: int = int(game.Q_SIZE)
	@warning_ignore("integer_division")
	var side: int = N / Q
	var s := 0.0
	var n := 0
	if q < 0:
		for i in N * N:
			s += float(arr[i])
		return s / float(N * N)
	@warning_ignore("integer_division")
	var z0: int = (q / side) * Q
	var x0: int = (q % side) * Q
	for z in range(z0, mini(N, z0 + Q)):
		for x in range(x0, mini(N, x0 + Q)):
			s += float(arr[z * N + x])
			n += 1
	return s / n if n > 0 else 0.0


# --- Sauvegarde (section « politiques ») -------------------------------------------------------

func save_data() -> Dictionary:
	var l := []
	for p in list.values():
		l.append((p as Dictionary).duplicate(true))
	return {"liste": l, "resultats": results.duplicate(true), "next": next_id, "lancees": started_total}


## « contracts » : `_contracts` d'une sauvegarde sans section (étape 12, 05_08 §L) : convertis en
## politiques « contrat » de même durée et même montant.
func load_data(d: Dictionary, contracts_old: Array = []) -> void:
	reset()
	if d.has("liste"):
		next_id = int(d.get("next", 1))
		started_total = int(d.get("lancees", 0))
		for e in d.liste:
			var p: Dictionary = (e as Dictionary).duplicate(true)
			p.id = int(p.id)
			p.q = int(p.get("q", -1))
			for k in ["depot", "debut", "fin", "mois_restants", "jours_sociaux", "dossier"]:
				if p.has(k):
					p[k] = int(p[k])
			if str(p.m) != "contrat" and not CATALOG.has(str(p.m)):
				continue
			list[int(p.id)] = p
			next_id = maxi(next_id, int(p.id) + 1)
		for r in d.get("resultats", []):
			results.append((r as Dictionary).duplicate(true))
	else:
		for c in contracts_old:
			if c is Array and (c as Array).size() >= 2 and int(c[0]) > 0:
				start_contract(int(c[0]), float(c[1]), str(c[2]) if (c as Array).size() > 2 else "")
	_rebuild_hooks()
