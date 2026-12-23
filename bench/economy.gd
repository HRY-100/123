extends RefCounted
## Entreprises (phase 2, demandée par le propriétaire le 4 décembre 2026).
##
## Chaque bâtiment d'emploi (commerce, bureaux, industrie, ferme) abrite une entreprise :
##   - un type (épicerie, restaurant, cabinet de conseil, usine technologique…) ;
##   - une activité de 40 à 100 % : les postes ouverts = capacité du bâtiment × activité ;
##   - un chiffre d'affaires, des salaires, un loyer des locaux et l'impôt des entreprises,
##     calculés chaque jour de jeu (en montants mensuels) ;
##   - une trésorerie : une entreprise rentable embauche (activité en hausse), une entreprise
##     déficitaire réduit ses effectifs, puis ferme si sa trésorerie reste 2 jours sous
##     moins un demi-mois de charges (I-03-03) : le local devient vacant, puis peut reprendre.
##
## I-03-01 (05_02 §C.1-C.3, §E) : l'entreprise est une entité, d'identifiant « fid » (registre),
## rattachée à un local (b.firm = fid). Elle a des postes par niveau de qualification
## (0 sans diplôme, 1 qualifié, 2 supérieur) : postes ouverts, salaire, titulaires (Σ poids,
## « held ») et liste des titulaires par ordre d'embauche (« staff », des pid). Les titulaires
## sont les personnes réelles (citizens.gd : _firm, _plevel) ; l'effectif payé est le leur.
## D-56 A : le type, l'activité et la trésorerie restent sous les clés courtes et, ea, ec du
## local occupé (lues par la fiche, Gestion, la sauvegarde) ; elles n'existent que si une
## entreprise occupe le local.

## Types par zone : nom, part des nouvelles entreprises, productivité relative,
## sensibilité au revenu des ménages (0 = indifférent, 1 = suit le revenu médian).
const TYPES := {
	2: [["Alimentation", 0.30, 0.9, 0.1], ["Restauration", 0.22, 1.0, 0.6], ["Mode", 0.18, 1.1, 0.9],
		["Services de proximité", 0.18, 0.95, 0.3], ["Électronique", 0.12, 1.25, 1.0]],
	3: [["Conseil", 0.35, 1.0, 0.0], ["Numérique", 0.35, 1.15, 0.0], ["Finance", 0.30, 1.25, 0.0]],
	4: [["Agroalimentaire", 0.35, 0.95, 0.0], ["Mécanique", 0.35, 1.0, 0.0], ["Chimie", 0.30, 1.1, 0.0],
		["Bâtiment et travaux", 0.12, 1.0, 0.0]],   # I-08-02 (05_08 §C.3) : exécute les commandes publiques
	5: [["Maraîchage", 0.4, 0.95, 0.0], ["Céréales", 0.35, 1.0, 0.0], ["Élevage", 0.25, 1.05, 0.0]],
}
const TECH_TYPE := ["Usine technologique", 1.3]
const BTP := "Bâtiment et travaux"   # I-08-02   # industrie de nouvelle génération
const WAGE := {2: 1600.0, 3: 2600.0, 4: 2000.0, 5: 1400.0}     # salaire mensuel par employé
# Chiffre d'affaires par employé : calibré pour une marge d'environ 10 % avec une demande
# normale (sonde outils/tests/sonde_phase2.gd) ; une demande faible fait passer en perte.
const PROD := {2: 2150.0, 3: 3450.0, 4: 2050.0, 5: 1560.0}
const RENT_PREMISES := 30.0     # loyer des locaux par étage-case (× foncier × génération)
const ACT_START := 0.8
const ACT_MIN := 0.4
const CASH_START := 0.5         # trésorerie de départ, en mois de charges
const CASH_FAIL := -0.5         # faillite sous ce seuil (en mois de charges)
const MEDIAN_REF := 2300.0      # revenu médian de référence des ménages
# I-03-01 (05_02 §C.2, §C.3) [PI] : répartition des postes par niveau (0, 1, 2) selon le
# secteur ; salaire d'un poste = WAGE × NIV[niveau] × GEN_WAGE[génération du local] ; coût
# pour l'entreprise = salaire × (1 + CHARGES), cotisations nationales hors budget de la ville.
const LEVELS := 3
const SHARE := {2: [0.55, 0.35, 0.10], 3: [0.05, 0.45, 0.50], 4: [0.40, 0.45, 0.15], 5: [0.70, 0.25, 0.05]}
const SHARE_TECH := [0.15, 0.50, 0.35]   # usine technologique
const NIV := [0.8, 1.0, 1.5]
const GEN_WAGE := [1.0, 1.05, 1.1]
const CHARGES := 0.45
const OUTAGE_DAYS := 2          # jours sans électricité ou eau avant de fermer des postes (§C.4)
# I-03-02 (05_02 §C.4, §K) [PI] : embauches par jour et par entreprise au plus max(1, 10 % des
# postes ouverts) ; licenciements au plus 20 % des titulaires par jour (hors fermeture) ;
# trajet accepté au plus 60 min ; une qualification au-dessus du poste coûte 30 min au score.
const HIRE_SHARE := 0.10
const LAYOFF_SHARE := 0.20
const MAX_TRIP := 60.0
const OVERQUAL_MIN := 30.0
const HIRE_DRAWS := 12
# I-03-03 (05_02 §C.1, §C.6, §C.7) [PI] : fermeture après FAIL_DAYS jours consécutifs sous
# CASH_FAIL ; un local vacant peut reprendre après REOPEN_MIN jours, avec une probabilité
# quotidienne REOPEN_P × indice de demande ; un bâtiment neuf n'ouvre que si l'indice > OPEN_MIN.
const FAIL_DAYS := 2
const REOPEN_MIN := 2
const REOPEN_P := 0.15
const OPEN_MIN := 0.8

var game
var _rng := RandomNumberGenerator.new()
# Statistiques du dernier jour (Gestion)
var count := 0
var in_difficulty := 0          # trésorerie négative
var revenue := 0.0              # chiffre d'affaires mensuel total
var wages := 0.0
var profit := 0.0
var employees := 0
var by_kind := {2: 0, 3: 0, 4: 0, 5: 0}
var by_type := {}               # nom → nombre
var cust_avg := 0.0             # clientèle moyenne des commerces (0 à 1,2)
var _started := false           # premier jour : les entreprises des bâtiments existants ne sont pas « créées »
# D-87 A : locaux d'une sauvegarde écrite avant I-03-04 (sans section « economy ») qui n'ont ni
# entreprise, ni type, ni jour de fermeture : bâtiments existants d'un ancien format, ils
# ouvrent leur entreprise au premier jour comme avant L3, sans condition de demande.
var _legacy := {}
## I-03-01 : entreprises, fid → {"fid", "bld" (local), "kind", "opened" (jour, −1 inconnu),
## "open" (postes ouverts par niveau), "wage" (salaire mensuel net par niveau), "held"
## (titulaires par niveau, Σ poids), "staff" (pid des titulaires, par ordre d'embauche),
## "off" (jours consécutifs sans électricité ou eau)}. « held » et « staff » ne sont pas
## sauvegardés : ils sont reconstruits à partir des personnes (citizens.load_data).
var firms := {}
var open_total := 0             # Σ postes ouverts (emplois de la ville, game._jobs)
var hires_day := 0              # I-03-02 : personnes embauchées, licenciées le dernier jour
var layoffs_day := 0
var total_hires := 0            # depuis le chargement
var total_layoffs := 0
var closed_day := 0             # I-03-03 : fermetures du jour, depuis le chargement
var total_closed := 0
# I-03-04 (05_02 §C.8, §F.3) : stocks et indices de prix de la ville, dépenses des ménages
# par quartier (copie de la veille), captées par les commerces.
const PRICE_MIN := 0.8
const PRICE_MAX := 1.2
const PRICE_STEP := 0.01        # au plus 1 % par jour
const STOCK_MONTHS := 2.0       # au-delà de 2 mois de besoin, l'excédent est exporté
var price_goods := 1.0
var price_food := 1.0
var stock_goods := 0.0
var stock_food := 0.0
var exported_goods := 0.0       # dernier jour : excédents exportés, déficits importés (unités/mois)
var imported_goods := 0.0
var exported_food := 0.0
var imported_food := 0.0
var _spend_food := PackedFloat32Array()   # € par mois, par quartier
var _spend_leis := PackedFloat32Array()
var _have_spend := false
var spend_total := 0.0          # Σ dépenses alimentation + loisirs de la veille (€ par mois)
var captured_total := 0.0       # Σ part captée par les commerces de la ville


func setup(g) -> void:
	game = g
	_rng = g._registry.rng("economie")   # ressemé à chaque partie par le registre (I-01-07)


## Nouvelle partie ou chargement : registre des entreprises refait d'après les locaux qui
## portent « firm » (lus par load_building) ; titulaires remis à zéro (les personnes chargées
## ensuite reprennent leur poste).
## « loading » : chargement d'une sauvegarde ; les locaux sans entreprise sont alors des
## bâtiments neufs ou vacants, soumis à la demande (I-03-03), comme dans la partie d'origine.
func reset(loading: bool = false) -> void:
	_started = loading
	_jour = {}
	_rec = {}
	firms.clear()
	open_total = 0
	_legacy.clear()
	if not loading:
		price_goods = 1.0
		price_food = 1.0
		stock_goods = 0.0
		stock_food = 0.0
		_have_spend = false
		_spend_food = PackedFloat32Array()
		_spend_leis = PackedFloat32Array()
	if game == null:
		return
	for id in game._bld.keys():
		var b: Dictionary = game._bld[id]
		if int(b.get("firm", -1)) > 0 and b.has("et") and is_business(int(b.kind)):
			_register(id, b, int(b.firm), int(b.get("fo", -1)))
		elif int(b.get("firm", -1)) > 0 and game._institutions and game._institutions.is_inst(int(b.kind)):
			# I-05-02 : institution publique (titulaires repris au chargement des personnes)
			firms[int(b.firm)] = game._institutions.make_entry(id, b, int(b.firm), int(b.get("fo", -1)))
		else:
			b.erase("firm")
			if loading and is_business(int(b.kind)) and not b.has("et") and not b.has("fc"):
				_legacy[id] = true   # gardé seulement si la sauvegarde n'a pas de section « economy »
	_sum_open()


static func is_business(kind: int) -> bool:
	return kind >= 2 and kind <= 5


## Postes du bâtiment à pleine activité (même règle qu'avant la phase 2).
func capacity(b: Dictionary) -> int:
	return capacity_of(int(b.kind), int(b.w), int(b.d), int(b.floors))


static func capacity_of(kind: int, w: int, d: int, floors: int) -> int:
	var cells: int = w * d
	match kind:
		2: return floors * cells * 6
		3: return floors * cells * 15
		4: return cells * 30
		5: return cells * 6
	return 0


func activity(b: Dictionary) -> float:
	return float(b.get("ea", ACT_START)) if is_business(int(b.kind)) else 1.0


## Répartition des postes par niveau (§C.2).
static func shares(kind: int, dens: int) -> Array:
	if kind == 4 and dens >= 2:
		return SHARE_TECH
	return SHARE.get(kind, [1.0, 0.0, 0.0])


## « total » postes répartis par niveau, sans perte d'arrondi (Σ = total).
static func split_posts(total: int, sh: Array) -> Array:
	var out := [0, 0, 0]
	var cum := 0.0
	var prev := 0
	for l in LEVELS:
		cum += float(sh[l])
		var upto := int(round(total * cum)) if l < LEVELS - 1 else total
		out[l] = upto - prev
		prev = upto
	return out


## Salaire mensuel net d'un poste (§C.3) : le même pour l'entreprise et pour le ménage.
static func wage_for(kind: int, lvl: int, dens: int) -> float:
	return float(WAGE.get(kind, 1600.0)) * float(NIV[clampi(lvl, 0, LEVELS - 1)]) * float(GEN_WAGE[clampi(dens, 0, 2)])


func type_name(b: Dictionary) -> String:
	var t: Array = _type(b)
	return str(t[0])


func _type(b: Dictionary) -> Array:
	var kind := int(b.kind)
	if kind == 4 and int(b.get("dens", 1)) >= 2:
		return [TECH_TYPE[0], 0.0, TECH_TYPE[1], 0.0]
	var list: Array = TYPES.get(kind, [["Entreprise", 1.0, 1.0, 0.0]])
	return list[clampi(int(b.get("et", 0)), 0, list.size() - 1)]


func _pick_type(kind: int) -> int:
	var list: Array = TYPES.get(kind, [])
	var tot := 0.0
	for t in list:
		tot += float(t[1])
	var r := _rng.randf() * tot
	for k in list.size():
		r -= float(list[k][1])
		if r <= 0.0:
			return k
	return 0


## Donne une entreprise à un local d'emploi qui n'en a pas. Renvoie true si une entreprise a
## ouvert. I-03-03 (05_02 §C.6, §C.7) :
## - premier jour d'une partie (locaux existants) : chaque local sans entreprise en reçoit une,
##   sauf s'il a été fermé (« fc ») ;
## - ensuite, un bâtiment neuf n'ouvre que si l'indice de demande de son secteur dépasse
##   OPEN_MIN ; sinon il reste vacant et attend une reprise ;
## - un local vacant (fermé le jour « fc ») peut reprendre REOPEN_MIN jours après, avec une
##   probabilité quotidienne REOPEN_P × indice de demande.
## Sans « id » (fiche, outils) : rien n'est créé.
func ensure(b: Dictionary, id: int = -1) -> bool:
	if not is_business(int(b.kind)) or id < 0:
		return false
	if int(b.get("firm", -1)) > 0:
		return false
	if b.has("et") and not b.has("fc"):
		open_firm(id, b)   # local avec un type mais sans entreprise (outil de test, ancienne sauvegarde)
		return false
	var day: int = maxi(0, int(game._last_day))
	var idx := demand_index(int(b.kind))
	if b.has("fc"):
		# I-08-01 (05_08 §C.2) [PI] : taux appliqué au-dessus de 9 : reprise − 5 % par point.
		var tx := 1.0 - 0.05 * maxf(0.0, float(int(game._tax[int(b.kind)]) - 9))
		if game.get("_policies"):   # I-08-02 : aide à l'installation (+ 50 % dans la cible)
			tx *= game._policies.factor("reopen", game._quarter(int(b.z) * game.N + int(b.x)))
		if day - int(b.fc) < REOPEN_MIN or _rng.randf() >= REOPEN_P * idx * tx:
			return false
	elif _started and idx <= OPEN_MIN and not _legacy.has(id):
		b.fc = day   # bâtiment neuf sans demande : vacant dès son ouverture
		game.set_occupancy(id, game.OCC_VACANT)
		return false
	b.et = _pick_type(int(b.kind))
	b.ea = ACT_START
	b.erase("ec")
	var reprise := b.has("fc")
	b.erase("fc")
	var fid := open_firm(id, b)
	game.set_occupancy(id, game.OCC_OCCUPIED)
	var ancien := _legacy.has(id)
	_legacy.erase(id)
	if game._ev and _started and not ancien:
		game._ev.emit_record({"kind": "entreprise_ouverte", "src": "economie", "ids": {"fid": fid, "bld": id},
			"vals": {"n": 1, "secteur": int(b.kind), "type": type_name(b), "reprise": reprise}})
	return true


## Indice de demande d'un secteur (05_02 §C.7), au niveau de la ville (D-71 A) : 1 + demande de
## la zone (city_life._demand, entre −1 et 1), soit 0 à 2. Les indices par quartier viendront
## avec la captation des dépenses (I-03-04).
## I-08-02 : demande de Bâtiment et travaux : chantiers privés (0,9) + 0,25 par commande
## publique en cours (politiques de travaux actives), 4 commandes au plus.
func btp_factor() -> float:
	var orders: int = game._policies.works_orders() if game.get("_policies") else 0
	return 0.9 + 0.25 * minf(float(orders), 4.0)


func demand_index(kind: int) -> float:
	var dm = game._demand if game else null
	if dm == null or kind >= (dm as Array).size():
		return 1.0
	return clampf(1.0 + float(dm[kind]), 0.0, 2.0)


## I-03-01 : nouvelle entreprise (nouveau fid) dans le local « id ». Renvoie son fid.
func open_firm(id: int, b: Dictionary) -> int:
	var fid: int = game._registry.new_id("fid")
	_register(id, b, fid, maxi(0, int(game._last_day)))
	_sum_open()
	return fid


func _register(id: int, b: Dictionary, fid: int, opened: int) -> Dictionary:
	var f := {"fid": fid, "bld": id, "kind": int(b.kind), "opened": opened,
		"open": [0, 0, 0], "wage": [0.0, 0.0, 0.0], "held": [0, 0, 0], "staff": [], "off": int(b.get("eo", 0)), "fail": int(b.get("ff", 0))}
	b.erase("eo")   # compteurs relus d'une sauvegarde (I-03-03), tenus ensuite par l'entreprise
	b.erase("ff")
	firms[fid] = f
	b.firm = fid
	b.fo = opened
	refresh_posts(f, b)
	return f


## Entreprise du local « id » ({} si le local est vacant).
func firm_at(id: int) -> Dictionary:
	var b = game._bld.get(id)
	if b == null:
		return {}
	return firms.get(int(b.get("firm", -1)), {})


## Postes ouverts et salaires (§C.1-C.3) : capacité × activité, répartis par niveau. Une
## coupure d'électricité ou d'eau de plus de OUTAGE_DAYS jours, un incendie ou un chantier
## réduisent les postes comme l'activité du site (§C.4).
func refresh_posts(f: Dictionary, b: Dictionary) -> void:
	var s := _site_factor(b)
	var site := s if (s <= 0.0 or int(f.off) > OUTAGE_DAYS) else 1.0
	var total := int(floor(capacity(b) * activity(b) * site + 0.0001))
	var dens := int(b.get("dens", 1))
	f.open = split_posts(total, shares(int(b.kind), dens))
	for l in LEVELS:
		f.wage[l] = wage_for(int(b.kind), l, dens)


func _sum_open() -> void:
	open_total = 0
	for f in firms.values():
		open_total += int(f.open[0]) + int(f.open[1]) + int(f.open[2])


## Postes libres de l'entreprise au niveau « lvl ».
static func free_at(f: Dictionary, lvl: int) -> int:
	return int(f.open[lvl]) - int(f.held[lvl])


## Titulaires (Σ poids) de l'entreprise.
static func held_total(f: Dictionary) -> int:
	return int(f.held[0]) + int(f.held[1]) + int(f.held[2])


## Seuls écrivains de « held » et « staff » (appelés par citizens.gd) : une personne de poids
## « w » prend ou quitte un poste de niveau « lvl », ou son poids change de « d ».
func take(fid: int, lvl: int, w: int, pid: int) -> bool:
	var f = firms.get(fid)
	if f == null:
		return false
	f.held[lvl] = int(f.held[lvl]) + w
	(f.staff as Array).append(pid)
	return true


func release(fid: int, lvl: int, w: int, pid: int) -> void:
	var f = firms.get(fid)
	if f == null:
		return
	f.held[lvl] = int(f.held[lvl]) - w
	(f.staff as Array).erase(pid)


func reweight(fid: int, lvl: int, d: int) -> void:
	var f = firms.get(fid)
	if f != null:
		f.held[lvl] = int(f.held[lvl]) + d


## INV-03 (08 §3) : pour chaque entreprise et chaque niveau, Σ poids des titulaires ≤ postes
## ouverts. Renvoie les écarts [fid, niveau, titulaires, postes] (vide : invariant vrai).
func inv03() -> Array:
	var out := []
	for f in firms.values():
		for l in LEVELS:
			if int(f.held[l]) > int(f.open[l]) or int(f.held[l]) < 0:
				out.append([int(f.fid), l, int(f.held[l]), int(f.open[l])])
	return out


## Activité des réseaux et du chantier (comme _compute_stats).
func _site_factor(b: Dictionary) -> float:
	var f := 1.0 if (b.power and b.water) else 0.4
	var works := float(b.get("build", 0.0)) > 0.0
	if int(b.get("fire", 0)) > 0 or (works and not bool(b.get("reno", false))):
		return 0.0
	if works:
		f *= 0.6
	if int(b.kind) == 5:
		f = 1.0 if b.water else 0.6
	return f


## Comptes mensuels d'une entreprise : [chiffre d'affaires, charges, employés, masse salariale].
## I-03-01 (§F.2, D-58 A) : l'effectif est celui des titulaires réels ; chaque titulaire
## produit PROD × NIV[niveau] × génération × (1 + CHARGES), pour garder la marge calibrée
## en phase 2 maintenant que les salaires dépendent du niveau et portent les charges.
func accounts(id: int, b: Dictionary) -> Array:
	var kind := int(b.kind)
	var t: Array = _type(b)
	var f: Dictionary = firm_at(id)
	var dens := int(b.get("dens", 1))
	var emp := 0.0
	var paid := 0.0     # masse salariale nette
	var prod_w := 0.0   # titulaires pondérés par le niveau
	if not f.is_empty():
		for l in LEVELS:
			var hw := float(f.held[l])
			emp += hw
			paid += hw * float(f.wage[l])
			prod_w += hw * float(NIV[l]) * float(GEN_WAGE[clampi(dens, 0, 2)])
	var df := 1.0
	match kind:
		2:
			var inc_f := clampf(float(game._citizens.hh.median_income) / MEDIAN_REF, 0.6, 1.4) if game._citizens and game._citizens.hh.n > 0 else 1.0
			df = (0.35 + clampf(float(b.get("customers", 0.6)), 0.0, 1.2)) * lerpf(1.0, inc_f, float(t[3]))
		3:
			df = 0.55 + 0.55 * clampf(float(game._educated) * 0.35 / maxf(1.0, _office_capacity), 0.0, 1.0)
		4:
			if str(t[0]) == BTP:
				df = btp_factor()
			else:
				df = 0.55 + 0.45 * clampf(float(game._goods_need) / maxf(1.0, float(game._goods)), 0.0, 1.0) + 0.1
		5:
			df = 1.0 if b.water else 0.6
	var rev: float = prod_w * float(PROD[kind]) * (1.0 + CHARGES) * float(t[2]) * df * _site_factor(b)
	# I-03-04 (§F.2) : un commerce encaisse la part captée des dépenses des ménages (§F.3) ;
	# l'industrie et l'agriculture vendent au prix de leur secteur (§C.8). Avant la première
	# journée de dépenses connue (partie neuve, ancienne sauvegarde), règle d'avant.
	if kind == 2 and _have_spend:
		rev = float(b.get("cap_m", 0.0))
		if game._logistics:   # I-06-04 : rayon vide, ventes perdues
			rev *= game._logistics.sales_factor(int(f.get("fid", -1)))
	elif kind == 4:
		rev *= price_goods
	elif kind == 5:
		rev *= price_food
	var lv: float = game._land[int(b.z) * game.N + int(b.x)]
	var gen: float = game.GEN_RENT[clampi(dens, 0, 2)]
	var floors: int = int(b.floors) if kind == 2 or kind == 3 else 1
	var rent: float = floors * b.w * b.d * RENT_PREMISES * (0.6 + lv) * gen
	var cost: float = paid * (1.0 + CHARGES) + rent + game._business_tax(b)
	return [rev, cost, emp, paid]


var _office_capacity := 1.0


## Chaque jour de jeu : comptes, embauches ou réductions d'effectifs, faillites.
## Optimisation v1.0 : la journée est découpée en PARTS étapes d'horloge (city_life), que le jeu
## place sur des images différentes ; mêmes calculs, même ordre et mêmes tirages qu'en une fois.
## Entre deux étapes, un bâtiment ou une personne peut disparaître : chaque étape le revérifie.
const PARTS_COMPTES := 3
const PARTS_EMBAUCHE := 3
const PARTS := 2 + PARTS_COMPTES + PARTS_EMBAUCHE

var _jour := {}   # travail du jour en cours, d'une étape à la suivante


func on_day() -> void:
	for k in PARTS:
		on_part(k)


## Étape k (0 à PARTS − 1) : préparation ; comptes ; fermetures et institutions ; embauches.
func on_part(k: int) -> void:
	var t0 := Time.get_ticks_usec()
	if k == 0:
		_jour_debut()
	elif _jour.is_empty():
		return   # partie rechargée en cours de journée : la suite appartenait à l'ancienne
	elif k <= PARTS_COMPTES:
		_jour_comptes(k - 1)
	elif k == PARTS_COMPTES + 1:
		_jour_fermetures()
	else:
		var e := k - PARTS_COMPTES - 2
		if e == 0:
			_recruit_debut()   # après les fermetures : leurs licenciés ne sont candidats qu'au lendemain (D-66 A)
		_recruit_part(e, PARTS_EMBAUCHE)
		if e == PARTS_EMBAUCHE - 1:
			_jour_fin()
	if game:
		game._prof_add("entreprises (jour)", Time.get_ticks_usec() - t0)


func _jour_debut() -> void:
	var mois_j: int = game._month_len()   # jours du mois en cours (I-01-03)
	_office_capacity = 1.0
	for b in game._bld.values():
		if int(b.kind) == 3 and not game.is_abandoned(b):
			_office_capacity += capacity(b)
	hires_day = 0
	layoffs_day = 0
	closed_day = 0
	_drop_lost()
	_stocks_day(mois_j)
	_capture()
	# Totaux du jour, publiés à la fin des comptes : Gestion ne voit jamais un total partiel.
	_jour = {"mois_j": mois_j, "ids": game._bld.keys(), "failed": [], "count": 0, "diff": 0, "rev": 0.0, "wages": 0.0,
		"profit": 0.0, "emp": 0, "by_kind": {2: 0, 3: 0, 4: 0, 5: 0}, "by_type": {}, "cust": 0.0, "cust_n": 0}


func _jour_comptes(part: int) -> void:
	var j := _jour
	var mois_j: int = j.mois_j
	var ids: Array = j.ids
	@warning_ignore("integer_division")
	for n in range(ids.size() * part / PARTS_COMPTES, ids.size() * (part + 1) / PARTS_COMPTES):
		var id = ids[n]
		var bb = game._bld.get(id)
		if bb == null:
			continue
		var b: Dictionary = bb
		var kind := int(b.kind)
		if not is_business(kind) or game.is_abandoned(b):
			continue
		ensure(b, id)
		var f: Dictionary = firm_at(id)
		if f.is_empty():
			continue   # I-03-03 : local vacant (fermé, ou neuf sans demande)
		var acc := accounts(id, b)
		var rev: float = acc[0]
		var cost: float = acc[1]
		if not b.has("ec"):
			b.ec = CASH_START * cost   # trésorerie de départ : deux semaines de charges
		var p: float = rev - cost
		b.er = rev
		b.ek = cost
		b.ew = int(acc[2])
		b.ec = float(b.ec) + p / mois_j
		# Une entreprise rentable embauche, une entreprise en perte réduit ses effectifs.
		# D-59 A : sans titulaire, la marge n'est pas mesurable ; l'activité ne bouge pas et
		# la trésorerie paie le loyer des locaux.
		var margin := clampf(p / maxf(1.0, rev), -0.3, 0.3) if rev > 0.0 else (-0.3 if float(acc[2]) > 0.0 or f.is_empty() else 0.0)
		if _site_factor(b) > 0.0:
			b.ea = clampf(float(b.ea) + margin * 0.05, ACT_MIN, 1.0)
		if not f.is_empty():
			f.off = int(f.off) + 1 if _site_factor(b) < 1.0 else 0
			refresh_posts(f, b)
			_layoffs(f, b)
		# I-03-03 (§C.1) : fermeture après FAIL_DAYS jours consécutifs sous le seuil.
		if float(b.ec) < CASH_FAIL * cost and cost > 0.0:
			f.fail = int(f.get("fail", 0)) + 1
			if int(f.fail) >= FAIL_DAYS:
				j.failed.append(id)
		else:
			f.fail = 0
		j.count += 1
		j.by_kind[kind] += 1
		var tn := type_name(b)
		j.by_type[tn] = int(j.by_type.get(tn, 0)) + 1
		j.diff += int(float(b.ec) < 0.0)
		j.rev += rev
		j.wages += float(acc[3])
		j.profit += p
		j.emp += int(acc[2])
		if kind == 2:
			j.cust += float(b.get("customers", 0.6))
			j.cust_n += 1
	if part < PARTS_COMPTES - 1:
		return
	count = j.count
	in_difficulty = j.diff
	revenue = j.rev
	wages = j.wages
	profit = j.profit
	employees = j.emp
	by_kind = j.by_kind
	by_type = j.by_type
	cust_avg = float(j.cust) / int(j.cust_n) if int(j.cust_n) > 0 else 0.0
	_started = true


func _jour_fermetures() -> void:
	if game._ev:
		game._ev.begin_batch()
	for id in _jour.failed:
		var b = game._bld.get(id)
		if b != null and int(b.get("firm", -1)) > 0:
			close_firm(int(b.firm), "faillite")
	if game._ev:
		game._ev.end_batch()
	if game._institutions:
		game._institutions.on_day()   # I-05-02 : institutions et effectifs requis, avant le recrutement


func _jour_fin() -> void:
	if game._institutions:
		game._institutions.after_recruit()   # I-05-02 : postes publics encore vacants
	_sum_open()
	_jour = {}


## I-03-04 : dépenses d'alimentation et de loisirs de la veille, par quartier (citizens.on_day).
func take_spending(food_q: PackedFloat32Array, leis_q: PackedFloat32Array) -> void:
	_spend_food = food_q.duplicate()
	_spend_leis = leis_q.duplicate()
	_have_spend = true


## Catégorie d'un commerce : 0 alimentation (type 0), 1 loisirs et biens (autres types).
static func shop_cat(b: Dictionary) -> int:
	return 0 if int(b.get("et", 0)) == 0 else 1


## I-03-04 (05_02 §F.3) : les dépenses de chaque quartier sont réparties entre les commerces
## ouverts de la bonne catégorie du quartier et des 8 voisins. Poids = titulaires × facteur du
## site ÷ (1 + distance en quartiers) (D-77 A : l'effectif réel tient lieu de capacité ×
## activité). Une dépense sans commerce voisin part hors de la ville. Écrit b.cap_m (€/mois).
func _capture() -> void:
	spend_total = 0.0
	captured_total = 0.0
	if not _have_spend or game == null:
		return
	var qside: int = int(game.N / game.Q_SIZE)
	var nq := qside * qside
	var shops := [[], []]     # par catégorie : [bâtiment, quartier, poids]
	var wq := [PackedFloat32Array(), PackedFloat32Array()]   # Σ poids des commerces de chaque quartier
	for c in 2:
		wq[c].resize(nq)
		wq[c].fill(0.0)
	for f in firms.values():
		var b = game._bld.get(int(f.bld))
		if b == null or int(b.kind) != 2:
			continue
		b.cap_m = 0.0
		var w := float(held_total(f)) * _site_factor(b)
		if w <= 0.0:
			continue
		var q: int = (int(b.z) / int(game.Q_SIZE)) * qside + int(b.x) / int(game.Q_SIZE)
		var c := shop_cat(b)
		shops[c].append([b, q, w])
		wq[c][q] += w
	# Dénominateur de chaque quartier source : Σ poids ÷ (1 + distance) sur les 9 quartiers.
	var src := [_spend_food, _spend_leis]
	var denom := [PackedFloat32Array(), PackedFloat32Array()]
	for c in 2:
		denom[c].resize(nq)
		for q in nq:
			var qx := q % qside
			var qz := q / qside
			var d := 0.0
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					var x := qx + dx
					var z := qz + dz
					if x < 0 or z < 0 or x >= qside or z >= qside:
						continue
					d += wq[c][z * qside + x] / (1.0 + float(maxi(absi(dx), absi(dz))))
			denom[c][q] = d
		for q in mini(nq, src[c].size()):
			spend_total += src[c][q]
	for c in 2:
		var sp: PackedFloat32Array = src[c]
		for e in shops[c]:
			var b: Dictionary = e[0]
			var q: int = e[1]
			var w: float = e[2]
			var qx := q % qside
			var qz := q / qside
			var got := 0.0
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					var x := qx + dx
					var z := qz + dz
					if x < 0 or z < 0 or x >= qside or z >= qside:
						continue
					var qs := z * qside + x
					if qs >= sp.size() or denom[c][qs] <= 0.0:
						continue
					got += float(sp[qs]) * (w / (1.0 + float(maxi(absi(dx), absi(dz))))) / float(denom[c][qs])
			b.cap_m = got
			captured_total += got


## I-03-04 (05_02 §C.8) : stocks de la ville (biens industriels, alimentation). La production
## s'ajoute, le besoin consomme ; un stock ne descend pas sous 0 (le manque est importé) et
## l'excédent au-delà de STOCK_MONTHS mois de besoin est exporté. Chaque indice de prix va
## d'au plus 1 % par jour vers besoin ÷ production, borné entre 0,8 et 1,2.
func _stocks_day(mois_j: int) -> void:
	var j := float(maxi(1, mois_j))
	var gp := float(game._goods)
	var gn := float(game._goods_need)
	var fp := float(game._food)
	var fn := float(game._pop) * 0.5 + float(game._raw_need)
	var r := _stock_step(stock_goods, gp, gn, j)
	stock_goods = r[0]
	exported_goods = r[1]
	imported_goods = r[2]
	r = _stock_step(stock_food, fp, fn, j)
	stock_food = r[0]
	exported_food = r[1]
	imported_food = r[2]
	price_goods = _price_step(price_goods, gn, gp)
	price_food = _price_step(price_food, fn, fp)


## Renvoie [stock, exporté, importé] après une journée (unités par mois ÷ jours du mois).
static func _stock_step(stock: float, prod: float, need: float, jours: float) -> Array:
	var s := stock + (prod - need) / jours
	var imp := 0.0
	var exp := 0.0
	if s < 0.0:
		imp = -s
		s = 0.0
	var cap := STOCK_MONTHS * maxf(0.0, need)
	if s > cap:
		exp = s - cap
		s = cap
	return [s, exp, imp]


static func _price_step(price: float, need: float, prod: float) -> float:
	var target := clampf(need / prod, PRICE_MIN, PRICE_MAX) if prod > 0.0 else (PRICE_MAX if need > 0.0 else 1.0)
	return clampf(price + clampf(target - price, -PRICE_STEP, PRICE_STEP), PRICE_MIN, PRICE_MAX)


## INV-09 (partie économie) : stocks ≥ 0, prix dans leurs bornes, recettes captées finies.
func inv09() -> Array:
	var errs := []
	if game and game._logistics:
		errs.append_array(game._logistics.check())
	if stock_goods < 0.0 or stock_food < 0.0:
		errs.append("stock négatif : biens %.1f, alimentation %.1f" % [stock_goods, stock_food])
	for pr in [price_goods, price_food]:
		if pr < PRICE_MIN - 1e-6 or pr > PRICE_MAX + 1e-6 or is_nan(pr):
			errs.append("indice de prix hors bornes : %.3f" % pr)
	for f in firms.values():
		var b = game._bld.get(int(f.bld)) if game else null
		if b != null and (float(b.get("cap_m", 0.0)) < 0.0 or is_nan(float(b.get("cap_m", 0.0)))):
			errs.append("recette captée négative : bâtiment %d" % int(f.bld))
	return errs


## Sauvegarde (section « economy », I-03-04) : stocks, prix, dépenses de la veille.
func save_data() -> Dictionary:
	return {"pg": price_goods, "pf": price_food, "sg": stock_goods, "sf": stock_food,
		"spf": Marshalls.raw_to_base64(_spend_food.to_byte_array()) if _have_spend else "",
		"spl": Marshalls.raw_to_base64(_spend_leis.to_byte_array()) if _have_spend else ""}


func load_data(d: Dictionary) -> void:
	if not d.is_empty():
		_legacy.clear()   # sauvegarde d'I-03-04 ou plus récente : règle des bâtiments neufs (D-73 A)
	price_goods = clampf(float(d.get("pg", 1.0)), PRICE_MIN, PRICE_MAX)
	price_food = clampf(float(d.get("pf", 1.0)), PRICE_MIN, PRICE_MAX)
	stock_goods = maxf(0.0, float(d.get("sg", 0.0)))
	stock_food = maxf(0.0, float(d.get("sf", 0.0)))
	var a := str(d.get("spf", ""))
	var l := str(d.get("spl", ""))
	_have_spend = a != "" and l != ""
	_spend_food = Marshalls.base64_to_raw(a).to_float32_array() if _have_spend else PackedFloat32Array()
	_spend_leis = Marshalls.base64_to_raw(l).to_float32_array() if _have_spend else PackedFloat32Array()


## I-03-02 (05_02 §C.4) : quand les postes ouverts baissent sous les titulaires, l'entreprise
## licencie les derniers embauchés du niveau concerné, au plus LAYOFF_SHARE des titulaires par
## jour (§K) ; les postes en trop ferment au rythme des départs (D-64 A), ce qui garde INV-03.
## Une copie d'un ménage pondéré est détachée si l'entreprise n'a besoin d'en licencier qu'une
## partie. Motif : « reseau » (coupure longue, incendie, chantier) ou « reduction ».
func _layoffs(f: Dictionary, b: Dictionary) -> void:
	var c = game._citizens
	var target: Array = (f.open as Array).duplicate()
	var excess_tot := 0
	for l in LEVELS:
		excess_tot += maxi(0, int(f.held[l]) - int(target[l]))
	if excess_tot > 0 and c != null:
		var cap := maxi(1, int(ceil(held_total(f) * LAYOFF_SHARE)))
		var s := _site_factor(b)
		var motif := "reseau" if s <= 0.0 or (int(f.off) > OUTAGE_DAYS and s < 1.0) else "reduction"
		var fid := int(f.fid)
		for l in LEVELS:
			var excess := int(f.held[l]) - int(target[l])
			var k: int = (f.staff as Array).size() - 1
			while excess > 0 and cap > 0 and k >= 0:
				var i := int(c._pid_idx.get(int(f.staff[k]), -1))
				k -= 1
				if i < 0 or int(c._firm[i]) != fid or int(c._plevel[i]) != l:
					continue
				var w: int = c._w(i)
				var n := mini(w, mini(excess, cap))
				if n < w:
					i = c.split(i, n)
				c.fire(i, motif)
				layoffs_day += n
				total_layoffs += n
				excess -= n
				cap -= n
	for l in LEVELS:
		f.open[l] = maxi(int(target[l]), int(f.held[l]))


## I-03-02 (05_02 §C.4) : recrutement du jour. Candidats : les actifs sans emploi depuis la
## veille au moins, de
## qualification au moins égale au niveau du poste (payés au niveau du poste). Pour chaque
## offre, HIRE_DRAWS tirages ; score = −trajet − OVERQUAL_MIN × (qualification − niveau) ;
## trajet au plus MAX_TRIP. Les entreprises passent dans un ordre tiré chaque jour ; chacune
## embauche au plus max(1, HIRE_SHARE × postes ouverts) personnes, niveaux élevés d'abord. Une
## copie d'un ménage pondéré est détachée s'il y a moins de postes libres que son poids.
func _recruit() -> void:
	_recruit_debut()
	_recruit_part(0, 1)


var _rec := {}   # recrutement en cours : réserves de candidats, entreprises, départ de la file


## Les candidats sont notés par leur identifiant (pid) : leur rang peut changer entre deux images.
func _recruit_debut() -> void:
	_rec = {}
	var c = game._citizens
	if c == null or firms.is_empty():
		return
	var pools := [[], [], []]   # tableaux simples : modifiés sur place (embauches)
	var day: int = c.today()
	for i in c.n_pers:
		# D-66 A : une personne sans emploi depuis aujourd'hui (licenciée, arrivée) ne cherche
		# qu'à partir du lendemain (05_02 §K) ; le revenu du jour reflète ainsi la perte d'emploi.
		if c._age[i] == 1 and c._job[i] == 0 and c._unemp[i] < day:
			pools[mini(int(c._skill[i]), 2)].append(c._pid[i])
	var fl: Array = firms.keys()
	_rec = {"pools": pools, "fl": fl, "start": _rng.randi() % fl.size()}


## Part « part » sur « parts » des entreprises, dans l'ordre tiré au début.
func _recruit_part(part: int, parts: int) -> void:
	if _rec.is_empty():
		return
	var c = game._citizens
	var pools: Array = _rec.pools
	var fl: Array = _rec.fl
	var start: int = _rec.start
	@warning_ignore("integer_division")
	for k in range(fl.size() * part / parts, fl.size() * (part + 1) / parts):
		var ff = firms.get(fl[(start + k) % fl.size()])
		if ff == null:
			continue   # fermée entre deux images (bâtiment démoli)
		var f: Dictionary = ff
		var b = game._bld.get(int(f.bld))
		if b == null:
			continue
		var budget := maxi(1, int(floor(HIRE_SHARE * (int(f.open[0]) + int(f.open[1]) + int(f.open[2])))))
		if bool(f.get("pub", false)):   # I-05-02 : institution, 20 % de l'effectif requis par jour
			budget = maxi(1, int(ceil(game._institutions.PUB_HIRE_SHARE * (int(f.need[0]) + int(f.need[1]) + int(f.need[2])))))
		for l in [2, 1, 0]:
			while budget > 0 and free_at(f, l) > 0:
				var pick := _candidate(c, pools, int(f.bld), l)
				if pick.is_empty():
					break
				var ps: int = pick[0]
				var pos: int = pick[1]
				var i: int = c._pid_idx[pools[ps][pos]]
				var w: int = c._w(i)
				var n := mini(w, mini(free_at(f, l), budget))
				var j := i
				if n < w:
					j = c.split(i, n)
				else:
					var pool: Array = pools[ps]
					pool[pos] = pool[pool.size() - 1]
					pool.pop_back()
				if not c.hire(j, int(f.fid), l, float(pick[2])):
					break
				budget -= n
				hires_day += n
				total_hires += n
	if part == parts - 1:
		_rec = {}


## Meilleur candidat parmi HIRE_DRAWS tirages pour un poste de niveau « l » au local « bld » :
## [réserve, position, trajet en minutes], ou [] si aucun ne convient.
func _candidate(c, pools: Array, bld: int, l: int) -> Array:
	var tot := 0
	for s in range(l, LEVELS):
		tot += (pools[s] as Array).size()
	if tot == 0:
		return []
	var best := []
	var best_score := -1e12
	for _t in HIRE_DRAWS:
		var r := _rng.randi() % tot
		var s := l
		while r >= (pools[s] as Array).size():
			r -= (pools[s] as Array).size()
			s += 1
		var i: int = c._pid_idx.get(pools[s][r], -1)
		if i < 0 or c._job[i] != 0:
			continue   # partie ou déjà embauchée entre deux images
		var m: float = c.minutes_est(c._home[i], bld)   # D-88 A : estimation déterministe
		if m > MAX_TRIP:
			continue
		var score := -m - OVERQUAL_MIN * float(s - l)
		if score > best_score:
			best_score = score
			best = [s, r, m]
	return best


## Entreprises dont le local a disparu, changé de nature ou été abandonné : fermées (motif
## « local »), leurs titulaires perdent leur poste.
func _drop_lost() -> void:
	for fid in firms.keys():
		var f: Dictionary = firms[fid]
		var b = game._bld.get(int(f.bld))
		if b != null and is_business(int(b.kind)) and not game.is_abandoned(b) and int(b.get("firm", -1)) == int(fid):
			continue
		if bool(f.get("pub", false)) and b != null and int(b.kind) == int(f.kind) and not game.is_abandoned(b) and int(b.get("firm", -1)) == int(fid):
			continue   # I-05-02 : institution publique toujours en place
		close_firm(int(fid), "local")


## I-03-03 (05_02 §C.6 ; 06 §5, étapes 1 à 3) : fermeture de l'entreprise « fid ».
## 1. événement « entreprise_fermee » (fid, local, emplois perdus) ;
## 2. chaque titulaire est licencié une seule fois (« licenciement », cause = la fermeture) ;
## 3. l'entreprise est retirée ; le local devient vacant (statut d'occupation, jour « fc »),
##    sans dégradation (P5.2-D4) ; une reprise est possible REOPEN_MIN jours plus tard.
## Renvoie l'identifiant de l'événement (−1 si l'entreprise n'existe pas).
func close_firm(fid: int, motif: String = "faillite") -> int:
	var f = firms.get(fid)
	if f == null:
		return -1
	var id := int(f.bld)
	var b = game._bld.get(id)
	var jobs := held_total(f)
	var name := type_name(b) if b != null else "entreprise"
	var pub := bool(f.get("pub", false))   # I-05-02 : institution publique (bâtiment démoli)
	if pub and b != null:
		name = str(game.SVC[int(b.kind)].full) if game.SVC.has(int(b.kind)) else "institution"
	var eid := -1
	if game._ev:
		var x: int = int(b.x) if b != null else -1
		var z: int = int(b.z) if b != null else -1
		eid = game._ev.emit_record({"kind": "institution_fermee" if pub else "entreprise_fermee", "src": "economie", "ids": {"fid": fid, "bld": id},
			"vals": {"n": 1, "emplois": jobs, "motif": motif, "secteur": int(f.kind)},
			"text": "Fermeture : %s (%d, %d), %d emploi%s perdu%s" % [name.to_lower(), x, z, jobs,
				"s" if jobs > 1 else "", "s" if jobs > 1 else ""]})
	if game._citizens:
		var n: int = game._citizens.lose_posts(fid, "fermeture", eid)
		layoffs_day += n
		total_layoffs += n
	firms.erase(fid)
	if not pub:
		closed_day += 1
		total_closed += 1
	if b != null:
		for k in ["firm", "fo", "et", "ea", "ec", "er", "ek", "ew"]:
			b.erase(k)
		if is_business(int(b.kind)) and game._bld.has(id):
			b.fc = maxi(0, int(game._last_day))
			if not game.is_abandoned(b):
				game.set_occupancy(id, game.OCC_VACANT)
	_sum_open()
	return eid


## Ancien nom (outils de test, scénarios forcés) : fermeture de l'entreprise du local « id ».
## Il n'y a plus de repreneur immédiat (I-03-03).
func bankrupt(id: int) -> void:
	var b = game._bld.get(id)
	if b != null and int(b.get("firm", -1)) > 0:
		close_firm(int(b.firm), "faillite")


## Sauvegarde : les clés et, ea, ec voyagent avec le bâtiment ; I-03-01 : fid de l'entreprise
## (« fid ») et jour d'ouverture (« fo »). Le registre des entreprises est refait par reset().
func load_building(b: Dictionary, e: Dictionary) -> void:
	if e.has("et"):
		b.et = int(e.et)
		b.ea = clampf(float(e.get("ea", ACT_START)), ACT_MIN, 1.0)
		if e.has("ec"):
			b.ec = float(e.ec)
		if int(e.get("fid", -1)) > 0:
			b.firm = int(e.fid)
			b.fo = int(e.get("fo", -1))
		if int(e.get("eo", 0)) > 0:
			b.eo = int(e.eo)   # jours de coupure en cours
		if int(e.get("ff", 0)) > 0:
			b.ff = int(e.ff)   # jours consécutifs sous le seuil de fermeture
	if e.has("fc") and not e.has("et"):
		b.fc = int(e.fc)   # I-03-03 : local vacant depuis le jour « fc »
	elif not e.has("et") and int(e.get("fid", -1)) > 0 and game and game.InstitutionsScript.is_inst(int(b.kind)):
		b.firm = int(e.fid)   # I-05-02 : institution publique (postes de l'employeur « Ville »)
		b.fo = int(e.get("fo", -1))
