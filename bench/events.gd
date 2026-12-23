extends RefCounted
## Système d'événements (phase 2, demandé par le propriétaire le 4 décembre 2026).
##
## Les modules publient ici ce qui arrive en ville au lieu de s'appeler directement :
##   game._ev.post("incendie", "Incendie ! (12, 40)")
## Chaque événement :
##   - s'affiche en bandeau et dans la liste des derniers événements (comme avant) ;
##   - est compté par type, pour le bilan hebdomadaire et Gestion ;
##   - devient un article du Quotidien quand il est important (faillite, bâtiment détruit,
##     palier, nouvelle génération…), sans inonder le journal ;
##   - est transmis aux modules abonnés (signal « posted »).
## Les événements fréquents (arrivée, départ, déménagement d'un ménage) ne s'affichent pas un
## par un : ils sont comptés et résumés chaque semaine dans le Quotidien.
##
## Bus des systèmes (intervention I-01-05, architecture §5.2, règle P6-D2) :
##   - chaque événement devient un enregistrement numéroté
##     {id, kind, day, src, ids, vals, cause, text, prio, depth} ; post() reste accepté et
##     produit un enregistrement avec src = "?" ;
##   - un module s'abonne par subscribe(kind, priorité, callable) ; kind "*" = tous ;
##   - livraison (P6-D2) : un événement publié pendant une étape de priorité p est reçu le
##     jour même par les abonnés de priorité > p, le lendemain par les autres ; un événement
##     publié hors des étapes de l'horloge (image, joueur) est reçu par tous le lendemain ;
##   - l'horloge appelle avant_etape() avant chaque étape et fin_de_jour() après la dernière
##     étape d'un jour : un abonné de priorité s reçoit ses événements après les étapes de
##     priorité ≤ s ; au sein d'une priorité, ordre d'abonnement puis ordre de publication ;
##   - chaque abonné reçoit un événement une seule fois (idempotence par identifiant) ;
##   - cascades bornées : un événement causé par un autre a la profondeur de sa cause + 1 ;
##     au-delà de PROF_MAX, il est enregistré et affiché mais n'est plus livré ;
##   - le journal affiché lit toujours « entries », sans changement.
## Les événements en attente de livraison ne sont pas encore sauvegardés (format 11, I-01-08) :
## un chargement les efface.

signal posted(kind: String, text: String)

## Type → [titre d'article du Quotidien ou "" (pas d'article), bandeau à l'écran]
const KINDS := {
	"info": ["", true],
	"incendie": ["", true],
	"incendie_detruit": ["Un immeuble part en fumée", true],
	"faillite": ["Une entreprise met la clé sous la porte", true],
	"faillite_ville": ["La ville en cessation de paiements", true],
	"palier": ["La ville franchit un cap", true],
	"generation": ["", true],
	"logement_social": ["", true],
	"arrivee": ["", false],
	"depart": ["", false],
	"demenagement": ["", false],
	"expulsion": ["", true],
	"entreprise": ["", false],
	"accident": ["", true],
	"malaise_grave": ["", true],
	"cambriolage": ["", false],
	"interpellation": ["", false],
	"budget": ["", false],   # clôture du mois au grand livre (I-01-06), sans bandeau
	"abandon": ["", false],   # immeuble abandonné (I-01-09)
	"condamne": ["", true],   # bâtiment condamné, puis démoli (I-01-09)
	"naissance": ["", false],   # I-02-03 : comptés en personnes (vals.n), sans bandeau
	"deces": ["", false],
	"passage_age": ["", false],
	"menage_forme": ["", false],    # I-02-04 : décohabitation, couple, recomposition (vals.motif)
	"menage_separe": ["", false],
	"deces_incident": ["Des secours arrivés trop tard", true],   # I-02-03 : un incendie ou un malaise mortel
	"embauche": ["", false],        # I-03-02 : une personne (vals.n : son poids) prend un poste
	"licenciement": ["", false],    # I-03-02 : vals.motif = reduction, fermeture, reseau, demission, local
	"entreprise_ouverte": ["", false],   # I-03-03 : remplace « entreprise »
	"entreprise_fermee": ["Une entreprise ferme ses portes", true],   # I-03-03 : remplace « faillite »
	"budget_menace": ["", false],   # I-03-04 : dette d'un ménage > 2 mois de loyer (suite en 5.3)
	"loyer_modifie": ["", false],          # I-04-01 : révision mensuelle des baux d'un bâtiment (vals : ancien, nouveau)
	"menage_en_difficulte": ["", false],   # I-04-02 : entrée en « Impayé » ou « Procédure » (vals : etat, arrieres)
	"expulsion_locative": ["", false],     # I-04-02 : fin de procédure (vals : issue reloge, heberge, rue)
	"sans_abri": ["", false],              # I-04-02 : un ménage passe à la rue (vals : personnes, cause)
	"logement_degrade": ["", false],       # I-04-04 : hp d'un immeuble passe sous 60, 40 ou 20 (vals : hp, seuil, cause)
	"demolition": ["", false],             # I-04-04 : bâtiment condamné démoli (vals : condamne_le, jour)
	"panne": ["", true],                   # I-05-05 : installation de réseau en panne (vals : jours, hp)
	"panne_fin": ["", false],              # I-05-05 : fin de panne
	"livraison_echec": ["Une livraison n'arrive pas", true],   # I-06-04 : DeliveryFailed (vals.motif : route, retard)
	"rupture": ["", false],                # I-06-04 : rayon vide dans un commerce
	"plainte": ["", false],                # I-07-02 : plainte d'un quartier (vals : cause, intensite)
	"plainte_resolue": ["", false],        # I-07-02 : plainte résolue
	"tension": ["", false],                # I-07-02 : plainte non résolue en 30 jours
	"fete": ["", false],                   # I-07-03 : fête de quartier autour d'une salle des fêtes
}
const LOG_MAX := 60
## Résumés quand plusieurs événements du même type arrivent d'un coup (fin de mois, journée
## de faillites) : un seul bandeau et une seule ligne au lieu d'une avalanche.
## %d = nombre ; pour « expulsion », suivi des ménages relogés et sans solution.
const BATCH_TEXT := {
	"expulsion": "%d immeubles évacués : %d ménages relogés en ville, %d sans solution",
	"incendie_detruit": "%d bâtiments ont brûlé : construisez des casernes à proximité",
	"faillite": "%d entreprises ont fait faillite",
	"entreprise_fermee": "%d entreprises ont fermé",
	"incendie": "%d incendies",
	"livraison_echec": "%d livraisons n'arrivent pas : route coupée ou trop de retard",
}

var game
var entries: Array = []               # [date, type, texte], le plus récent en premier
var week := {}                      # type → nombre depuis le dernier bilan
var month := {}                     # type → nombre depuis le début du mois
var total := {}                     # type → nombre depuis le chargement
var _batch := 0                     # > 0 : les textes sont regroupés jusqu'à end_batch()
var _held := {}                     # type → [textes]
var _held_vals := {}                # type → valeurs additionnées (relogés, sans solution…)

# --- Bus (I-01-05) ---
const PROF_MAX := 3                 # profondeur de cascade livrée au plus [PI]
const PRIO_HORS := 1000             # priorité d'un événement publié hors des étapes de l'horloge
const GARDE := 4096                 # enregistrements récents gardés (causes, contrôles) ; 256 → 4 096 (I-02-05, D-52 A : un « arrivee » par ménage)
var next_eid := 1                   # prochain identifiant d'événement (jamais réutilisé)
var recents: Array = []             # derniers enregistrements, du plus ancien au plus récent
var _par_id := {}                   # identifiant → enregistrement (pour les récents)
var _abonnes: Array = []            # [priorité, rang, kind, Callable], triés
var _attente: Array = []            # enregistrements encore à livrer à au moins un abonné
var prio_courante := PRIO_HORS      # priorité de l'étape (ou de l'abonné) en cours
var livraisons := 0                 # nombre total de livraisons
var bloques := 0                    # événements non livrés : cascade trop profonde
var causes_invalides := 0           # causes qui ne renvoient pas à un événement plus ancien
var recus := {}                     # rang d'abonné → identifiants reçus (les GARDE derniers), pour INV-12


func setup(g) -> void:
	game = g


func reset() -> void:
	entries.clear()
	week.clear()
	month.clear()
	total.clear()
	_batch = 0
	_held.clear()
	_held_vals.clear()
	next_eid = 1
	recents.clear()
	_par_id.clear()
	_attente.clear()
	prio_courante = PRIO_HORS
	livraisons = 0
	bloques = 0
	causes_invalides = 0
	recus.clear()


## Publie un événement. « n » : nombre d'occurrences (un groupe de ménages, par exemple).
## « vals » : nombres additionnés quand des événements sont regroupés (voir BATCH_TEXT).
func post(kind: String, text: String = "", n: int = 1, vals: Array = []) -> void:
	_record({"kind": kind, "src": "?", "ids": {}, "vals": {"n": n, "groupes": vals}, "cause": -1, "text": text})
	_count_show(kind, text, n, vals)


## Publie un enregistrement (I-01-05). rec : kind (obligatoire), src, ids, vals, cause, text.
## Les champs id, day, prio et depth sont remplis ici. Renvoie l'identifiant de l'événement.
## Pour le journal, vals["n"] (occurrences) et vals["groupes"] (nombres regroupés) sont lus
## comme dans post().
func emit_record(rec: Dictionary) -> int:
	var r := {"kind": str(rec.get("kind", "info")), "src": str(rec.get("src", "?")), "ids": rec.get("ids", {}),
		"vals": rec.get("vals", {}), "cause": int(rec.get("cause", -1)), "text": str(rec.get("text", ""))}
	var id := _record(r)
	var v: Dictionary = r.vals
	_count_show(r.kind, r.text, int(v.get("n", 1)), v.get("groupes", []))
	return id


## Abonne « f(rec) » aux événements de type « kind » ("*" : tous) à la priorité donnée
## (celle de l'ordre quotidien, 06 §2.2). L'enregistrement reçu ne doit pas être modifié.
func subscribe(kind: String, priorite: int, f: Callable) -> void:
	_abonnes.append([priorite, _abonnes.size(), kind, f])
	_abonnes.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))


func unsubscribe_all() -> void:
	_abonnes.clear()
	_attente.clear()
	recus.clear()


## Sauvegarde du bus (format 11, 07_01 §5.5) : prochain identifiant et événements encore à
## livrer (file du lendemain). Les abonnés ne sont pas sauvegardés : ce sont des fonctions,
## réinscrites par les systèmes au démarrage.
func save_bus() -> Dictionary:
	var file := []
	for r in _attente:
		var e: Dictionary = r.duplicate(true)
		e["_vus"] = (r._vus as Dictionary).keys()
		file.append(e)
	return {"next_eid": next_eid, "next_day": file}


func load_bus(d: Dictionary) -> void:
	next_eid = maxi(1, int(d.get("next_eid", 1)))
	_attente.clear()
	for e in (d.get("next_day", []) if d.get("next_day") is Array else []):
		if not e is Dictionary:
			continue
		var r: Dictionary = (e as Dictionary).duplicate(true)
		for k in ["id", "day", "prio", "depth", "cause"]:
			r[k] = int(r.get(k, -1 if k == "cause" else 0))
		var vus := {}
		for x in (r.get("_vus", []) if r.get("_vus") is Array else []):
			vus[int(x)] = true
		r["_vus"] = vus
		_attente.append(r)


## Nombre d'événements en attente de livraison.
func en_attente() -> int:
	return _attente.size()


## Enregistrement numéroté, gardé parmi les récents et mis en attente s'il a des abonnés.
func _record(r: Dictionary) -> int:
	var id := next_eid
	next_eid += 1
	r["id"] = id
	r["day"] = maxi(0, int(game._last_day)) if game else 0
	r["prio"] = prio_courante
	var depth := 0
	var c: int = r.cause
	if c >= 0:
		if c >= id:
			causes_invalides += 1
		elif _par_id.has(c):
			depth = int(_par_id[c].depth) + 1
	r["depth"] = depth
	recents.append(r)
	_par_id[id] = r
	if recents.size() > GARDE:
		_par_id.erase(int(recents[0].id))
		recents.pop_front()
	if _abonnes.is_empty():
		return id
	if depth > PROF_MAX:
		bloques += 1
		return id
	for a in _abonnes:
		if a[2] == "*" or a[2] == r.kind:
			r["_vus"] = {}
			_attente.append(r)
			break
	return id


## Horloge : avant une étape de priorité « prio » du jour « day », livre aux abonnés de
## priorité < prio ce qui leur est dû au plus tard ce jour-là.
func avant_etape(day: int, prio: int) -> void:
	_livrer(day, prio)
	prio_courante = prio


## Horloge : après la dernière étape du jour « day », livre tout ce qui est dû ce jour-là.
func fin_de_jour(day: int) -> void:
	_livrer(day, PRIO_HORS + 1)
	prio_courante = PRIO_HORS


## Fin d'une étape : on revient hors des étapes.
func apres_etape() -> void:
	prio_courante = PRIO_HORS


func _livrer(day: int, limite: int) -> void:
	if _attente.is_empty():
		return
	var garde_prio := prio_courante
	for ai in _abonnes.size():
		var a: Array = _abonnes[ai]
		var s: int = a[0]
		if s >= limite:
			break
		var k := 0
		while k < _attente.size():   # la liste peut grandir pendant la boucle (cascades)
			var r: Dictionary = _attente[k]
			k += 1
			if a[2] != "*" and a[2] != r.kind:
				continue
			var du: int = int(r.day) if s > int(r.prio) else int(r.day) + 1
			if du > day:
				continue
			var vus: Dictionary = r._vus
			if vus.has(a[1]):   # déjà reçu par cet abonné (idempotence)
				continue
			vus[a[1]] = true
			livraisons += 1
			if not recus.has(a[1]):
				recus[a[1]] = []
			var lr: Array = recus[a[1]]
			lr.append(int(r.id))
			if lr.size() > GARDE:
				lr.pop_front()
			prio_courante = s
			a[3].call(r)
	prio_courante = garde_prio
	_nettoyer()


## Retire les enregistrements reçus par tous leurs abonnés.
func _nettoyer() -> void:
	var garde := []
	for r in _attente:
		var reste := false
		for a in _abonnes:
			if (a[2] == "*" or a[2] == r.kind) and not (r._vus as Dictionary).has(a[1]):
				reste = true
				break
		if reste:
			garde.append(r)
	_attente = garde


## Ancien corps de post() : compteurs, regroupement et affichage (inchangé).
func _count_show(kind: String, text: String, n: int, vals: Array) -> void:
	week[kind] = int(week.get(kind, 0)) + n
	month[kind] = int(month.get(kind, 0)) + n
	total[kind] = int(total.get(kind, 0)) + n
	if text != "" and _batch > 0:
		if not _held.has(kind):
			_held[kind] = []
			_held_vals[kind] = []
		_held[kind].append(text)
		var acc: Array = _held_vals[kind]
		for k in vals.size():
			if acc.size() <= k:
				acc.append(0)
			acc[k] = int(acc[k]) + int(vals[k])
		return
	_show(kind, text)


## Regroupe les événements publiés jusqu'à end_batch() (appels imbriqués permis).
func begin_batch() -> void:
	_batch += 1


func end_batch() -> void:
	_batch = maxi(0, _batch - 1)
	if _batch > 0:
		return
	var held := _held
	var vals := _held_vals
	_held = {}
	_held_vals = {}
	for kind in held.keys():
		var texts: Array = held[kind]
		if texts.size() == 1 or not BATCH_TEXT.has(kind):
			for t in texts:
				_show(kind, str(t))
		else:
			var args: Array = [texts.size()]
			args.append_array(vals[kind])
			var fmt: String = BATCH_TEXT[kind]
			while args.size() < fmt.count("%d"):
				args.append(0)
			_show(kind, fmt % args)


func _show(kind: String, text: String) -> void:
	var spec: Array = KINDS.get(kind, ["", true])
	if text != "":
		entries.push_front([game._date_text() if game else "", kind, text])
		if entries.size() > LOG_MAX:
			entries.pop_back()
		if bool(spec[1]) and game:
			game._events.push_front(text)
			if game._events.size() > 3:
				game._events.pop_back()
			game._show_toast(text)
		if str(spec[0]) != "" and game and game._missions:
			game._missions.headline(str(spec[0]), text)
	posted.emit(kind, text)


func count_week(kind: String) -> int:
	return int(week.get(kind, 0))


func count_month(kind: String) -> int:
	return int(month.get(kind, 0))


## Fin de semaine : un article du Quotidien résume les mouvements de population et les
## entreprises, s'il s'est passé quelque chose.
func weekly_summary() -> void:
	var arr := count_week("arrivee")
	var dep := count_week("depart")
	var mov := count_week("demenagement")
	var bk := count_week("faillite")
	var ne := count_week("entreprise")
	var gen := count_week("generation")
	var thefts := count_week("cambriolage")
	var caught := count_week("interpellation")
	var accs := count_week("accident")
	var nb := count_week("naissance")
	var dc := count_week("deces")
	var mf := count_week("menage_forme")
	var ms := count_week("menage_separe")
	if arr + dep + mov + bk + ne + gen + thefts + caught + accs + nb + dc + mf + ms > 0 and game and game._missions:
		var parts: Array[String] = []
		if nb > 0:
			parts.append("%d naissance%s" % [nb, "s" if nb > 1 else ""])
		if dc > 0:
			parts.append("%d décès" % dc)
		if mf > 0:
			parts.append("%d nouveau%s ménage%s" % [mf, "x" if mf > 1 else "", "s" if mf > 1 else ""])
		if ms > 0:
			parts.append("%d séparation%s" % [ms, "s" if ms > 1 else ""])
		if arr > 0:
			parts.append("%d ménage%s arrivé%s" % [arr, "s" if arr > 1 else "", "s" if arr > 1 else ""])
		if dep > 0:
			parts.append("%d parti%s" % [dep, "s" if dep > 1 else ""])
		if mov > 0:
			parts.append("%d déménagement%s en ville" % [mov, "s" if mov > 1 else ""])
		if ne > 0:
			parts.append("%d entreprise%s créée%s" % [ne, "s" if ne > 1 else "", "s" if ne > 1 else ""])
		if bk > 0:
			parts.append("%d faillite%s" % [bk, "s" if bk > 1 else ""])
		if gen > 0:
			parts.append("%d immeuble%s reconstruit%s dans une nouvelle génération" % [gen, "s" if gen > 1 else "", "s" if gen > 1 else ""])
		if accs > 0:
			parts.append("%d accident%s de la route" % [accs, "s" if accs > 1 else ""])
		if thefts + caught > 0:
			parts.append("%d cambriolage%s (%d auteur%s interpellé%s)" % [thefts + caught, "s" if thefts + caught > 1 else "", caught, "s" if caught > 1 else "", "s" if caught > 1 else ""])
		var body := "Cette semaine : " + ", ".join(parts) + "."
		if dep > arr and dep > 5:
			body += " Les départs l'emportent : loyers trop chers ou manque d'emplois ?"
		var title := "La semaine en ville"
		game._missions.journal.push_front([game._date_text(), title, body])
		if game._missions.journal.size() > game._missions.JOURNAL_MAX:
			game._missions.journal.pop_back()
	week.clear()


func new_month() -> void:
	month.clear()
