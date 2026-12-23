extends RefCounted
## I-05-04 (05_04 §C.6, P5.4-D1 option A) : programmes d'aide.
##
## Chaque aide a un financeur nommé :
## - nationaux (PENSION, AID_UNEMP, AID_CHILD, AID_MIN) : versés aux ménages en euros réels,
##   hors trésorerie municipale ; comptés ici comme « transferts nationaux reçus » (indicateur) ;
##   montants et règles dans households.compute ;
## - aide au logement : débitée par le grand livre (catégorie « aides_logement »), comme décidé au
##   lot L4 (D-102 A) ;
## - municipaux : logement social (différence de loyer, « aides_sociales ») et AIDE_URGENCE
##   (nouveau, ci-dessous, catégorie « aides_urgence »), débités par le grand livre à l'échelle de jeu (× ECHELLE_EUROS).
##
## AIDE_URGENCE : un ménage logé en Difficulté ou en Impayé reçoit au plus un mois de loyer (par
## copie), une fois par année de vie ; le paiement réduit d'abord sa dette. La ville en fixe le
## budget (B_AID, 50 à 150 %) ; plafond mensuel = CAP_PER_HAB × habitants × budget. Au-delà, les
## éligibles sont « non couverts ». Ordre de service : les plus endettés (en mois de loyer)
## d'abord, puis par identifiant.

const B_AID := 31                 # clé de budget de l'aide d'urgence (Gestion, Budget)
const CAP_PER_HAB := 40.0         # plafond mensuel, € réels par habitant à budget 100 % [PI]
const NATIONAL := ["PENSION", "AID_UNEMP", "AID_CHILD", "AID_MIN"]

var game
var month_paid := 0.0             # AIDE_URGENCE : € réels versés depuis le début du mois
var month_n := 0                  # ménages aidés depuis le début du mois (Σ poids)
var month_uncovered := 0          # éligibles non couverts depuis le début du mois (Σ poids)
var _month := -1
var paid_day := 0.0               # dernier jour
var uncovered_day := 0
var total_paid := 0.0             # depuis le chargement
var _last := {}                   # hid → jour de la dernière aide d'urgence


func setup(g) -> void:
	game = g


func reset() -> void:
	month_paid = 0.0
	month_n = 0
	month_uncovered = 0
	_month = -1
	paid_day = 0.0
	uncovered_day = 0
	total_paid = 0.0
	_last.clear()


## Plafond mensuel de l'aide d'urgence (€ réels).
func cap_month() -> float:
	var pf: float = game._policies.factor("aid_cap") if game.get("_policies") else 1.0   # I-08-02
	return CAP_PER_HAB * float(game._pop) * float(game._budget.get(B_AID, 100)) / 100.0 * pf


## Étape « ménages » (30), après les transitions du parcours de précarité.
func on_day() -> void:
	var c = game._citizens
	if c == null:
		return
	var hh = c.hh
	if _month != int(game._month_index):
		_month = int(game._month_index)
		month_paid = 0.0
		month_n = 0
		month_uncovered = 0
	paid_day = 0.0
	uncovered_day = 0
	var day: int = c.today()
	var cand := []
	for h in hh.n:
		var s := int(hh.hstate[h])
		if s != hh.HS_DIFF and s != hh.HS_IMPAYE:
			continue
		var hid := int(hh.hid[h])
		if day - int(_last.get(hid, -1000)) < c.DEMO_YEAR_DAYS:
			continue
		cand.append([-int(hh.arrears[h]), hid, h])
	cand.sort()
	var cap := cap_month()
	for e in cand:
		var h: int = e[2]
		var w := int(hh.weight[h])
		var montant := float(hh.rent[h])
		if montant <= 0.0:
			continue
		if month_paid + montant * w > cap:
			month_uncovered += w
			uncovered_day += w
			continue
		var r := minf(float(hh.debt[h]), montant)
		hh.debt[h] -= r
		hh.savings[h] += montant - r
		hh.arrears[h] = clampi(int(floor(float(hh.debt[h]) / maxf(1.0, float(hh.rent[h])))), 0, 255)
		month_paid += montant * w
		month_n += w
		paid_day += montant * w
		total_paid += montant * w
		_last[int(e[1])] = day
		if game._ev:
			game._ev.emit_record({"kind": "aide_urgence", "src": "aides", "ids": {"hid": int(e[1]), "bld": int(hh.home[h])},
				"vals": {"n": w, "montant": snappedf(montant, 1.0)}})
	if paid_day > 0.0:
		game._ledger.post_euros("aides_urgence", -paid_day)
	# Les ménages disparus sortent de la mémoire des aides.
	if day % 30 == 0:
		for hid in _last.keys():
			if not hh.index_of_hid.has(hid):
				_last.erase(hid)


func save_data() -> Dictionary:
	var l := {}
	for hid in _last:
		l[str(hid)] = int(_last[hid])
	return {"mois": _month, "verse": snappedf(month_paid, 0.01), "aides": month_n, "non_couverts": month_uncovered, "dernier": l}


func load_data(d: Dictionary) -> void:
	reset()
	if d.is_empty():
		return
	_month = int(d.get("mois", -1))
	month_paid = maxf(0.0, float(d.get("verse", 0.0)))
	month_n = maxi(0, int(d.get("aides", 0)))
	month_uncovered = maxi(0, int(d.get("non_couverts", 0)))
	var l = d.get("dernier", {})
	if l is Dictionary:
		for k in l:
			_last[int(k)] = int(l[k])
