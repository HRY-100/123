extends RefCounted
## Mémoire de Gestion : une valeur par jour pour chaque chiffre (chiffres.gd), les constructions
## mises en service, et le fil de ce qui apparaît ou se règle. Ne change rien à la simulation.
## Les dix indicateurs d'origine restent dans gestion.gd (_hist), comme dans les sauvegardes d'avant.

const MAX := 360          # jours gardés
const FENETRE := 7        # jours sur lesquels l'argent réel est mesuré
const FIL_MAX := 60
const ACTES_MAX := 400
const REGLE := 2          # jours sans un problème avant de le dire réglé [PI]

## Catégories du grand livre regroupées comme le tableau les montre.
const GROUPES := {"impots_menages": "impots_m", "impots_entreprises": "impots_e", "impot_foncier": "foncier", "commerce": "echanges",
	"commerce_villes": "echanges", "subventions": "etat", "transport": "tickets", "decisions": "politiques", "politiques": "politiques",
	"services": "services", "salaires_publics": "agents", "aides_sociales": "aides_v", "aides_logement": "aides_v", "aides_urgence": "aides_v",
	"emprunts": "emprunts", "sinistres": "pertes", "secours": "pertes", "travaux": "travaux", "politiques_travaux": "travaux",
	"recompenses": "primes", "ajustement": "primes"}
const HORS := ["travaux", "primes"]   # ni la vie courante de la ville, ni ce qu'on peut attendre chaque mois

var series := {}          # chiffre → PackedFloat32Array, la dernière valeur est celle de « jour »
var jour := -1            # dernier jour relevé
var actes: Array = []     # [jour, service, nombre]
var fil: Array = []       # [jour, "bati" | "mal" | "bon", icône, texte, problème ou ""]
var flux: Array = []      # les FENETRE derniers jours : {groupe: euros du jour}
var _grand := {}          # montants du mois en cours au dernier relevé, et le mois
var _service := {}        # service → nombre en marche au dernier relevé
var _vus := {}            # problème → [dernier jour vu, texte, icône]


func vider() -> void:
	series.clear()
	jour = -1
	actes.clear()
	fil.clear()
	flux.clear()
	_grand.clear()
	_service.clear()
	_vus.clear()


## Fin du relevé d'un jour. ch : chiffres.gd, dont les calculs du jour sont faits.
func relever(ch, g) -> void:
	var j := int(g._last_day)
	var premier := jour < 0
	jour = j
	_relever_flux(g)
	_relever_actes(ch, g, j, premier)
	_relever_problemes(ch, j, premier)
	for id in ch.F:
		if ch.KPI.has(id) or id in ch.INSTANTS:
			continue
		var s: PackedFloat32Array = series.get(id, PackedFloat32Array())
		s.append(ch.valeur(id))
		if s.size() > MAX:
			s = s.slice(s.size() - MAX)
		series[id] = s


## Ce que la caisse a vraiment gagné et perdu depuis le dernier relevé, au grand livre.
func _relever_flux(g) -> void:
	var L = g._ledger
	var m := int(g._month_index)
	var avant := _grand
	_grand = {"mois": m, "v": _grouper(L.month)}
	if avant.is_empty():
		return
	var d: Dictionary = _grand.v.duplicate()
	if int(avant.mois) != m and not L.history.is_empty():   # le mois s'est clos entre-temps
		var clos := _grouper(L.history[-1].ecritures)
		for k in clos:
			d[k] = float(d.get(k, 0.0)) + float(clos[k])
	for k in avant.v:
		d[k] = float(d.get(k, 0.0)) - float(avant.v[k])
	if float(d.get("emprunts", 0.0)) > 0.0:   # un emprunt reçu n'est pas une recette : seules les mensualités comptent
		d.emprunts = -float(g._flow_loans) / float(g._month_len())
	flux.append(d)
	if flux.size() > FENETRE:
		flux.pop_front()


static func _grouper(ecr: Dictionary) -> Dictionary:
	var o := {}
	for c in ecr:
		var k: String = GROUPES.get(str(c), "primes")
		o[k] = float(o.get(k, 0.0)) + float(ecr[c])
	return o


## Argent d'un groupe, mesuré sur les derniers jours et ramené à un mois de 30 jours.
func par_mois(groupe: String) -> float:
	if flux.is_empty():
		return 0.0
	var s := 0.0
	for d in flux:
		s += float(d.get(groupe, 0.0))
	return s / flux.size() * 30.0


func total_par_mois() -> float:
	var s := 0.0
	var vus := {}
	for d in flux:
		for k in d:
			if not vus.has(k) and not HORS.has(k):
				vus[k] = true
				s += par_mois(k)
	return s


func _relever_actes(ch, g, j: int, premier: bool) -> void:
	var n: Dictionary = ch.passe.en_service
	for k in n:
		var plus := int(n[k]) - int(_service.get(k, 0))
		if plus > 0 and not premier:
			actes.append([j, k, plus])
			ajouter_au_fil(j, "bati", ch.ICONES.get(k, "service"), "%s en service" % (g.SVC[k].full if plus == 1 else "%d × %s" % [plus, g.SVC[k].full]), "")
	_service = n.duplicate()
	if actes.size() > ACTES_MAX:
		actes = actes.slice(actes.size() - ACTES_MAX)


func _relever_problemes(ch, j: int, premier: bool) -> void:
	for p in ch.problemes():
		if p.fait == "":
			continue
		if not _vus.has(p.id) and not premier:
			ajouter_au_fil(j, "mal", p.ic, p.court, p.id)
		_vus[p.id] = [j, p.court, p.ic]
	for id in _vus.keys():
		if j - int(_vus[id][0]) >= REGLE:
			ajouter_au_fil(j, "bon", _vus[id][2], "Réglé : " + str(ch.PB_NOMS.get(id, _vus[id][1])), "")
			_vus.erase(id)


func ajouter_au_fil(j: int, type: String, icone: String, texte: String, pb: String) -> void:
	fil.append([j, type, icone, texte, pb])
	if fil.size() > FIL_MAX:
		fil.pop_front()


# --- Sauvegarde ---------------------------------------------------------------------------

func save_data() -> Dictionary:
	if jour < 0:
		return {}
	var ids := series.keys()
	var n := []
	var tout := PackedFloat32Array()
	for id in ids:
		n.append(series[id].size())
		tout.append_array(series[id])
	return {"v": 1, "jour": jour, "ids": ids, "n": n, "d": Marshalls.raw_to_base64(tout.to_byte_array().compress(FileAccess.COMPRESSION_ZSTD)),
		"actes": actes, "fil": fil, "flux": flux, "grand": _grand, "service": _service, "vus": _vus}


## Une sauvegarde d'avant ce suivi, ou abîmée, donne un suivi vide : les courbes repartent du jour même.
func load_data(d: Dictionary) -> void:
	vider()
	if int(d.get("v", 0)) != 1:
		return
	var n: Array = d.get("n", [])
	var ids: Array = d.get("ids", [])
	var total := 0
	for x in n:
		if int(x) < 0 or int(x) > MAX:
			return
		total += int(x)
	if ids.size() != n.size() or ids.size() > 1000:
		return
	var v := PackedFloat32Array()
	if total > 0:
		v = Marshalls.base64_to_raw(str(d.get("d", ""))).decompress(total * 4, FileAccess.COMPRESSION_ZSTD).to_float32_array()
		if v.size() != total:
			return
	var i := 0
	for k in ids.size():
		series[str(ids[k])] = v.slice(i, i + int(n[k]))
		i += int(n[k])
	jour = int(d.get("jour", -1))
	for a in d.get("actes", []):
		actes.append([int(a[0]), int(a[1]), int(a[2])])
	for a in d.get("fil", []):
		fil.append([int(a[0]), str(a[1]), str(a[2]), str(a[3]), str(a[4])])
	flux = (d.get("flux", []) as Array).duplicate(true)
	_grand = (d.get("grand", {}) as Dictionary).duplicate(true)
	for k in d.get("service", {}):
		_service[int(k)] = int(d.service[k])
	for k in d.get("vus", {}):
		_vus[str(k)] = [int(d.vus[k][0]), str(d.vus[k][1]), str(d.vus[k][2])]
