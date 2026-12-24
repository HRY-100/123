extends "res://bench/city_build.gd"
## Vie de la ville : effets, statistiques, économie, événements, précarité, progression, vues, conseils.
## (Partie de la scène de jeu ; voir city_data.gd.)


# --- Économie et demande -----------------------------------------------------------

func _compute_stats() -> void:
	var pop := 0
	var jc := 0
	var jo := 0
	var ji := 0
	var ja := 0
	var food := 0
	var ind_cells := 0
	var com_size := 0
	var sat_sum := 0.0
	var sat_n := 0
	var school_sum := 0.0
	var transit_sum := 0.0
	var nn := N * N
	for b in _bld.values():
		if int(b.kind) >= S_POWER or is_abandoned(b):
			continue  # services et bâtiments abandonnés : ni habitants ni emplois
		var cells: int = b.w * b.d
		var active := 1.0 if (b.power and b.water) else 0.4  # sans réseaux, l'activité chute
		var works := float(b.get("build", 0.0)) > 0.0
		var reno := works and bool(b.get("reno", false))
		if int(b.get("fire", 0)) > 0 or (works and not reno):
			active = 0.0   # en feu ou en chantier
		elif reno:
			active *= 0.6  # travaux de surélévation : l'activité continue, au ralenti
		if _economy and int(b.kind) != Z_RES:
			active *= _economy.activity(b)   # postes ouverts par l'entreprise (economy.gd)
		if works and not reno and int(b.kind) == Z_RES:
			continue
		var i: int = b.z * N + b.x
		match int(b.kind):
			Z_RES:
				var p: int = CitizensScript.HouseholdsScript.persons_capacity(b)   # I-04-01 : Σ logements × capacité de leur type
				pop += p
				sat_sum += b.sat
				sat_n += 1
				school_sum += _cov[nn + i] * p
				transit_sum += _cov[5 * nn + i] * p
			Z_COM:
				jc += int(b.floors * cells * 6 * active)
				com_size += b.floors * cells
			Z_OFF: jo += int(b.floors * cells * 15 * active)
			Z_IND:
				ji += int(cells * 30 * active)
				ind_cells += int(cells * active)
			Z_AGRI:
				ja += int(cells * 6 * (_economy.activity(b) if _economy else 1.0))
				food += int(cells * 40 * (1.0 if b.water else 0.5))
	# I-02-02 (D-10 A) : la population est la somme des ménages (Σ taille × poids, INV-01).
	# La demande d'installation (_advance_city) dit seulement combien de personnes voudraient
	# habiter la ville ; elle reste bornée par les logements.
	_housing = pop
	if _settle_demand > float(pop):
		_settle_demand = float(pop)
	pop = _citizens.total()
	_pop = pop
	_jobs = jc + jo + ji + ja
	if _economy and not _economy.firms.is_empty():
		_jobs = _economy.open_total   # I-03-01 (05_02 §G) : Σ postes ouverts des entreprises
	_food = food
	_avg_sat = sat_sum / sat_n if sat_n > 0 else 0.5
	_transit_avg = transit_sum / pop if pop > 0 else 0.0
	# Éducation : part des habitants diplômés selon la couverture scolaire.
	_educated = int(pop * clampf(0.15 + 0.75 * (school_sum / pop if pop > 0 else 0.0), 0.0, 0.9))
	# Chaîne : la nourriture en surplus alimente l'industrie, qui fournit les commerces.
	_raw_need = ind_cells * 20
	_goods = ind_cells * 30
	_goods_need = com_size * 10
	# Tranches d'âge : plus de seniors quand la santé est bien couverte.
	_kids = int(pop * 0.21)
	_seniors = int(pop * (0.14 + 0.06 * (1.0 - _sick_avg)))
	_adults = pop - _kids - _seniors
	var workers := _adults * 0.9 * (1.0 - 0.5 * _sick_avg)
	var filled := minf(workers, float(_jobs))
	_unemployment = 1.0 - filled / workers if workers > 1.0 else 0.0
	_vacancy = 1.0 - filled / _jobs if _jobs > 0 else 0.0
	if _citizens and _citizens.adults > 20:
		# Chiffres réels des agents : actifs employés / sans emploi.
		_unemployment = 1.0 - float(_citizens.employed) / _citizens.adults
		_vacancy = 1.0 - float(_citizens.employed) / _jobs if _jobs > 0 else 0.0
	# Demande : emplois ↔ habitants, clients pour les commerces, marchandises, diplômés pour
	# les bureaux, nourriture ; une ville agréable attire. Un impôt élevé fait fuir.
	var empty_homes := (_housing - pop) / maxf(50.0, float(_housing))
	_demand[Z_RES] = (_jobs - workers) / maxf(50.0, workers) + 0.35 + (_avg_sat - 0.5) * 0.5 - empty_homes * 1.5
	if _citizens:
		# I-04-03 (05_03 §C.10, D-112 A) : (ménages en recherche + demande d'arrivée du jour) ÷
		# max(20, logements vacants) − 1. Demande d'arrivée : ARRIVALS_MAX × attractivité, sans
		# la borne des places libres (sinon une ville sans logement n'en demanderait jamais).
		var arr: float = float(_citizens.ARRIVALS_MAX) * attractiveness()
		_demand[Z_RES] = (float(_citizens.seekers) + arr) / maxf(20.0, float(_citizens.vacant_units)) - 1.0
	_demand[Z_COM] = (pop * 0.12 - jc) / maxf(30.0, pop * 0.12)
	var office_target := minf(pop * 0.15, _educated * 0.35)
	_demand[Z_OFF] = (office_target - jo) / maxf(30.0, office_target)
	_demand[Z_IND] = (pop * 0.18 - ji + (_goods_need - _goods) * 0.5) / maxf(30.0, pop * 0.18)
	_demand[Z_AGRI] = (pop * 0.5 + _raw_need - food) / maxf(50.0, pop * 0.5) + 0.2
	for z in range(1, 6):
		_demand[z] = clampf(_demand[z] - (int(_tax[z]) - 9) * 0.035 + float(_demand_bonus[z]), -1.0, 1.0)
	_check_milestone()


## Fin de mois : impôts, entretien, emprunts, commerce extérieur, événements, montée en
## gamme ou dégradation des bâtiments, risque de faillite.
## Recettes et dépenses mensuelles (projetées) : impôts, entretien, commerce extérieur,
## dotation, emprunts. Payées chaque jour à hauteur de 1/30.
func _monthly_flows() -> float:
	var income := 0.0
	var income_res := 0.0   # part des ménages, pour le grand livre (I-01-06)
	var pub_wages := 0.0    # I-05-02 : salaires publics (part de l'entretien des institutions)
	var fonc := 0.0         # I-08-01 : impôt foncier (bailleurs et entreprises)
	var upkeep := _road_count * 1.5
	_flow_light = _road_count * LIGHT_COST * _budget_f(B_LIGHT) * _lit_share   # phase 4 : éclairage public
	upkeep += _flow_light
	var occ_city := _pop / maxf(1.0, float(_housing))
	for id in _bld.keys():
		var b: Dictionary = _bld[id]
		var kind := int(b.kind)
		if kind >= S_POWER:
			if in_works(b):
				continue   # I-08-01 : équipement en chantier, payé par ses tranches, pas d'entretien
			# Les petites villes paient moins d'entretien (services dimensionnés au besoin).
			var up: float = SVC[kind].upkeep * SVC_LV_UPKEEP[_svc_lv(b)] * _budget_f(kind) * (0.35 + 0.65 * clampf(_pop / 2500.0, 0.0, 1.0))
			if _institutions and _institutions.is_inst(kind):
				# I-05-02 (05_04 §C.1) : 40 % fonctionnement, 60 % salaires publics, au prorata
				# des postes pourvus (coût inchangé à effectif complet).
				var paie: float = up * _institutions.WAGE_SHARE * _institutions.rate_of(b)
				up = up * (1.0 - _institutions.WAGE_SHARE) + paie
				pub_wages += paie
			upkeep += up
			continue
		if is_abandoned(b) or int(b.get("fire", 0)) > 0 or (float(b.get("build", 0.0)) > 0.0 and not bool(b.get("reno", false))):
			continue
		var cells: int = b.w * b.d
		var lv := _land[b.z * N + b.x]
		var rate := int(_tax[kind]) / 9.0
		fonc += FONC_K * float(_tax_fonc) * lv * float(cells * maxi(1, int(b.floors)))   # I-08-01 : impôt foncier
		if kind == Z_RES:
			# Impôt payé par les habitants réellement logés dans l'immeuble.
			var people: float = float(_citizens.home_count(id)) if _citizens and _citizens.count > 0 else float(b.floors * cells * 6) * occ_city
			var it: float = people * 1.1 * (0.6 + lv) * rate
			income += it
			income_res += it
		else:
			income += _business_tax(b)
	var raw_surplus := maxi(0, _food - int(_pop * 0.5))
	var raw_import := maxi(0, _raw_need - raw_surplus)
	var goods_import := maxi(0, _goods_need - _goods)
	var goods_export := maxi(0, _goods - _goods_need)
	_trade_villes = 0.0
	if _pl_part.is_empty():
		_trade_net = goods_export * 0.8 - goods_import * 1.0 - raw_import * 0.5
	else:
		# Planète, étape 6 : ce qui manque est d'abord acheté aux villes reliées (prix entre
		# l'export et l'import) ; électricité et eau importées payées à l'unité consommée.
		_pl_flux = PlaneteEchanges.mois({"biens": goods_import, "nourriture": raw_import,
			"elec": _pl_used_pw, "eau": _pl_used_wa}, _pl_part)
		_trade_net = goods_export * 0.8 - (goods_import - float(_pl_flux.q_biens)) * 1.0 - (raw_import - float(_pl_flux.q_nourr)) * 0.5
		_trade_villes = -float(_pl_flux.cout)
	var loan_pay := 0.0
	for l in _loans:
		loan_pay += l[1]
	_subsidy = 900.0 * clampf(1.0 - _pop / 1500.0, 0.0, 1.0)
	var deals := 0.0   # contrats issus des décisions (subventions, aides, primes…)
	if _policies:   # I-08-02 : les contrats sont des politiques « contrat » (même montant mensuel)
		deals += _policies.contracts_month()
	for c in _contracts:   # (vide depuis I-08-02 : converti au chargement)
		deals += float(c[1])
	_flow_social = _citizens.hh.social_subsidy if _citizens else 0.0
	upkeep += _flow_social   # logement social : la ville paie la différence de loyer
	_flow_fonc = fonc
	income += fonc
	_flow_income = income
	_flow_income_res = income_res
	_flow_upkeep = upkeep
	_flow_pubwage = pub_wages
	_flow_loans = loan_pay
	_flow_deals = deals
	return income + _trade_net + _subsidy + deals - upkeep - loan_pay + _trade_villes


## Logement social (fiche du bâtiment) : loyers divisés par deux pour les ménages modestes,
## la ville paie la différence. Les loyers sont recalculés tout de suite.
func _toggle_social(id: int) -> void:
	var b: Dictionary = _bld[id]
	var on := not bool(b.get("soc", false))
	if on:
		b.soc = true
	else:
		b.erase("soc")
	if _citizens:
		_citizens.hh.compute(_citizens)
		_citizens._ids_n = -1
	_log_event(("Immeuble (%d, %d) passé en logement social : loyers −50 %%, réservé aux ménages sous le plafond de ressources (1 600 € par unité de consommation)" if on
		else "Immeuble (%d, %d) remis au loyer libre") % [b.x, b.z], "logement_social")


## I-03-05 (05_02 §C.9) : impôt mensuel d'une entreprise = taux voté de sa zone ÷ 100 ×
## chiffre d'affaires du mois × VALUE_ADDED (part de valeur ajoutée) × TAX_CAL. Un local vacant
## (sans entreprise) ne paie rien. TAX_CAL (D-84 A) garde la recette du même ordre que
## l'ancienne formule fondée sur la surface au moment de la bascule (T-ECO-12, ± 30 %).
const VALUE_ADDED := 0.35
const TAX_CAL := 0.002
func _business_tax(b: Dictionary) -> float:
	if int(b.get("firm", -1)) <= 0:
		return 0.0
	var kind := int(b.kind)
	if kind < 1 or kind >= _tax.size():
		return 0.0   # institution (I-05-02, « firm » public) : pas d'impôt des entreprises
	return float(int(_tax[kind])) / 100.0 * maxf(0.0, float(b.get("er", 0.0))) * VALUE_ADDED * TAX_CAL


## Seul écrivain du statut d'occupation « occ » (I-01-09, `05_03` §C.2, architecture §7.5).
## cause : texte court pour le journal (« vide et délabré », « état critique »…).
func set_occupancy(id: int, occ: int, cause: String = "") -> void:
	if not _bld.has(id):
		return
	var b: Dictionary = _bld[id]
	var old := int(b.get("occ", OCC_OCCUPIED))
	if old == occ:
		return
	b.occ = occ
	match occ:
		OCC_OCCUPIED:
			b.vacant_since = -1
		OCC_VACANT:
			b.vacant_since = _last_day
		OCC_ABANDONED, OCC_CONDEMNED:
			# Façade assombrie (effet visuel de l'ancien abandon) ; plus proposé à la location.
			b.col = Color(b.base.r * 0.45, b.base.g * 0.45, b.base.b * 0.45)
			_mark_dirty_cell(b.x, b.z)
			if occ == OCC_CONDEMNED:
				b.condemned_on = _last_day
			if int(b.kind) == Z_RES:
				_evict(id)   # évacuation : relogement ou précarité (citizens.evict)
			if occ == OCC_ABANDONED:
				_log_event("Immeuble abandonné (%d, %d) : %s" % [b.x, b.z, cause], "abandon")
			else:
				_log_event("Bâtiment condamné (%d, %d) : %s ; démolition dans %d jours" % [b.x, b.z, cause, DEMOLISH_DAYS], "condamne")


## I-04-04 : part des logements occupés d'un immeuble d'habitation (1 sans citoyens ni logement).
func occupancy_rate(id: int) -> float:
	if _citizens == null or not _bld.has(id):
		return 1.0
	var u: PackedInt32Array = _citizens.hh.units_of(_bld[id])
	var tot := int(u[0]) + int(u[1]) + int(u[2])
	if tot <= 0:
		return 1.0
	return float(_citizens.units_used(id, 0) + _citizens.units_used(id, 1) + _citizens.units_used(id, 2)) / float(tot)


## Dégât subi par un bâtiment (incendie maîtrisé tard…) : seule entrée publique vers _hurt
## pour les autres modules (`05_03` §C.4, architecture §7.8). Vrai si le bâtiment s'effondre.
func damage(id: int, amount: float, _cause: String = "") -> bool:
	if not _bld.has(id):
		return false
	return _hurt(_bld[id], amount)


## Statuts du jour (`05_03` §C.2), après l'usure : vacant ↔ occupé selon les occupants,
## abandon d'un bâtiment vide depuis plus de ABANDON_DAYS jours et délabré, condamnation
## sous HP_CONDEMN, démolition DEMOLISH_DAYS jours après la condamnation.
func _daily_occupancy() -> void:
	var demolish := []
	for id in _bld.keys():
		var b: Dictionary = _bld[id]
		var kind := int(b.kind)
		if kind >= S_POWER:
			continue
		var occ := int(b.get("occ", OCC_OCCUPIED))
		if occ == OCC_CONDEMNED:
			if _last_day - int(b.get("condemned_on", _last_day)) >= DEMOLISH_DAYS:
				demolish.append(id)
			continue
		if float(b.get("build", 0.0)) > 0.0 or int(b.get("fire", 0)) > 0:
			continue
		var hp := float(b.get("hp", 100.0))
		if hp < HP_CONDEMN:
			set_occupancy(id, OCC_CONDEMNED, "état critique")
			continue
		if occ == OCC_ABANDONED:
			continue
		# Logement sans habitant ; I-03-03 : local d'emploi sans entreprise après une fermeture
		# ou un bâtiment neuf sans demande (« fc », economy.close_firm et ensure).
		var empty: bool = (kind == Z_RES and _citizens != null and _citizens.home_count(id) == 0) \
			or (_economy != null and _economy.is_business(kind) and int(b.get("firm", -1)) <= 0 and b.has("fc"))
		if not empty:
			if occ == OCC_VACANT:
				set_occupancy(id, OCC_OCCUPIED)
		elif occ == OCC_OCCUPIED:
			set_occupancy(id, OCC_VACANT)
		elif _last_day - int(b.get("vacant_since", _last_day)) > ABANDON_DAYS and hp < HP_ABANDON:
			set_occupancy(id, OCC_ABANDONED, "vide depuis plus de %d jours et délabré" % ABANDON_DAYS)
	for id in demolish:
		if _bld.has(id):
			var b: Dictionary = _bld[id]
			_log_event("Bâtiment condamné démoli (%d, %d)" % [b.x, b.z], "condamne")
			if _ev:   # I-04-04 (05_03 §J) : démolition, au plus tôt DEMOLISH_DAYS jours après la condamnation
				_ev.emit_record({"kind": "demolition", "src": "city_life", "ids": {"bld": int(id)},
					"vals": {"n": 1, "condamne_le": int(b.get("condemned_on", -1)), "jour": _last_day}})
			_remove_building(id)


## Étapes quotidiennes, appelées par l'horloge (sim_clock.gd) dans l'ordre de la phase 6
## (§2.2). Le contenu de chaque étape est celui de l'ancien _end_of_day, sans changement de
## règle ; seul l'ordre est fixé : l'économie (20) passe avant les ménages (30).
func _subscribe_day_steps(clock) -> void:
	clock.subscribe("day", 15, "climat", func(): if _climate: _climate.on_day())   # I-07-04 : météo du jour (température, pluie, vent)
	clock.subscribe("day", 19, "logistique", func(): if _logistics: _logistics.on_day())   # I-06-04 : livraisons, ventes, commandes des commerces
	# Optimisation v1.0 : une seule étape durait 50 à 150 ms ; plusieurs, chacune sur son image.
	for q in EconomyScript.PARTS:   # comptes des entreprises, faillites, embauches
		clock.subscribe("day", 20, "économie %d/%d" % [q + 1, EconomyScript.PARTS], func(): if _economy: _economy.on_part(q))
	for q in CitizensScript.PARTS:   # voitures, revenus, budget et déménagements des ménages
		clock.subscribe("day", 30, "ménages %d/%d" % [q + 1, CitizensScript.PARTS], func(): if _citizens: _citizens.on_part(q))
	for q in 4:   # I-07-02 (D-198) : liens et isolement d'un quart des personnes, en 4 tranches
		clock.subscribe("day", 31, "vie sociale %d/4" % (q + 1), func(): if _social: _social.on_part(q))
	clock.subscribe("day", 33, "plaintes", func(): if _social: _social.on_day_complaints())   # I-07-02 : plaintes et tensions par quartier
	clock.subscribe("day", 32, "satisfaction", func(): if _satisf: _satisf.on_day())   # I-07-01 : logement, finances, relations (cibles, inertie)
	# I-02-03 : décès, passages d'âge, naissances, transitions (un tiers des ménages). I-02-04c
	# (D-40 A) : relevé, puis 4 tranches ; l'horloge peut les placer sur des images différentes.
	clock.subscribe("day", 40, "démographie : relevé", func(): if _demography: _demography.on_part(-1))
	for q in 4:
		clock.subscribe("day", 40, "démographie %d/4" % (q + 1), func(): if _demography: _demography.on_part(q))
	# I-02-05 (D-46 A) : arrivées du jour (05_01 §C.7) en 4 étapes, après la démographie.
	for q in 4:
		clock.subscribe("day", 45, "arrivées %d/4" % (q + 1), func(): if _citizens: _citizens.on_arrivals(q))
	for q in 3:   # I-05-03 (05_04 §F, étape 45 « services ») : santé individuelle, en trois parts
		clock.subscribe("day", 46, "santé %d/3" % (q + 1), func(): if _institutions: _institutions.health_part(q))
	clock.subscribe("day", 50, "flotte", func(): if _fleet: _fleet.on_day())         # montées en bus de la journée, abandons aux arrêts
	clock.subscribe("day", 50, "secours", func(): if _dispatch: _dispatch.on_day())  # bilan des secours, interpellations qui s'estompent
	clock.subscribe("day", 60, "événements", _day_events)                            # incendies, usure… (1/30 du mois)
	clock.subscribe("day", 75, "environnement", func(): if _environ: _environ.on_day())   # I-07-05 : sols, plans d'eau, indicateurs
	clock.subscribe("day", 77, "gouvernance", func(): if _gov: _gov.on_day())   # I-08-03 : dossiers, opinion, participation, crise
	clock.subscribe("day", 77, "politique", func(): if _politics: _politics.on_day())   # I-08-04 : revendications, promesses, campagne, scrutin
	clock.subscribe("day", 78, "politiques", func(): if _policies: _policies.on_day())   # I-08-02 : instruction, tranches, effets, résultats
	clock.subscribe("day", 78, "budget", _day_flows)                                 # 1/30 du bilan mensuel
	clock.subscribe("day", 78, "missions", func(): if _missions: _missions.on_day())
	clock.subscribe("month", 79, "fin de mois", _end_of_month)
	clock.subscribe("day", 80, "résumé de la semaine", _day_weekly)
	for q in 6:
		clock.subscribe("day", 80, "gestion %d/6" % (q + 1), func(): if _gestion: _gestion.on_day_part(q))


func _day_flows() -> void:
	_last_net = _monthly_flows()
	var m := _month_len()
	# Grand livre (I-01-06) : même mouvement de caisse qu'avant (_last_net / m), détaillé par catégorie.
	var parts := {"impots_menages": _flow_income_res / m, "impot_foncier": _flow_fonc / m, "impots_entreprises": (_flow_income - _flow_income_res - _flow_fonc) / m,
		"commerce": _trade_net / m, "subventions": _subsidy / m, "decisions": _flow_deals / m,
		"services": -(_flow_upkeep - _flow_social - _flow_pubwage) / m, "salaires_publics": -_flow_pubwage / m, "aides_sociales": -_flow_social / m,
		"emprunts": -_flow_loans / m}
	if not _pl_part.is_empty():
		# Planète, étape 6 : achats aux villes reliées ; leur part leur est due (versée en partant).
		parts["commerce_villes"] = _trade_villes / m
		for k in _pl_flux.credits.keys():
			_pl_credits[k] = float(_pl_credits.get(k, 0.0)) + float(_pl_flux.credits[k]) / m
	_ledger.post_groupe(parts, _last_net / m)   # total du mois identique quelle que soit sa longueur
	# I-04-02 (05_03 §C.7, D-102 A) : aides au logement versées aux ménages, en euros réels,
	# converties à l'échelle de jeu par le grand livre (1/longueur du mois chaque jour).
	if _citizens and _citizens.hh.housing_aid_m > 0.0:
		_ledger.post_euros("aides_logement", -_citizens.hh.housing_aid_m / m)
	# I-08-01 (05_08 §C.1) : tranches des investissements ; une tranche impossible suspend le chantier.
	for bid in _ledger.tranche_day():
		var sb: Dictionary = _bld[bid]
		_log_event("%s (%d, %d) : tranche impossible, chantier suspendu jusqu'au paiement" % [_svc_name(sb), sb.x, sb.z], "chantier_suspendu")


func _day_events() -> void:
	_monthly_events(1.0 / _month_len())


func _day_weekly() -> void:
	if _ev and _last_day % 7 == 0:
		_ev.weekly_summary()


## Toutes les étapes quotidiennes du jour en cours, d'un coup, sans la fin de mois (outils de
## mesure, test_audit). Le jeu, lui, passe par l'horloge.
func _end_of_day() -> void:
	if _clock:
		_clock.run_day_steps(_last_day, false)


## Fin de mois : emprunts, évolution des bâtiments, précarité, faillite. Les événements du
## mois (immeubles abandonnés, évacués…) sont regroupés : un bandeau par type.
func _end_of_month() -> void:
	if _ev:
		_ev.begin_batch()
	_ledger.close_month(_month_index)   # le mois qui s'achève (ses derniers flux ont été écrits à la priorité 78)
	if _citizens:
		_citizens.revise_leases()   # I-04-01 (05_03 §C.5, §F.1) : révision des baux à la clôture du mois
	_month_update()
	if _ev:
		_ev.end_batch()


func _month_update() -> void:
	# Le jour traité est le premier du nouveau mois : le repère du calendrier avance. Un
	# second appel le même jour, ou un appel en milieu de mois, ne le change pas (comme avant).
	if _clock:
		var c: Vector2i = _clock.calendar(_last_day)
		if c.y == _last_day and c.x > _month_index:
			_month_index = c.x
			_month_start = c.y
	_apply_tax_votes()   # I-08-01 : impôts votés le mois écoulé appliqués à partir d'aujourd'hui
	for l in _loans:
		l[0] -= 1
	_loans = _loans.filter(func(l): return l[0] > 0)
	for c in _contracts:
		c[0] = int(c[0]) - 1
	_contracts = _contracts.filter(func(c): return int(c[0]) > 0)
	if _policies:
		_policies.on_month()   # I-08-02 : contrats (politiques « contrat ») : un mois de moins
	if _social:
		_social.decay_mood(0.75)   # l'effet des décisions s'estompe (I-07-02 : seul écrivain, social.gd)
	else:
		_mood *= 0.75
	if _ev:
		_ev.new_month()
	var gen_up := {}   # génération → bâtiments reconstruits ce mois
	for z in range(1, 6):
		_demand_bonus[z] = float(_demand_bonus[z]) * 0.7
	for id in _bld.keys():
		var b: Dictionary = _bld[id]
		var kind := int(b.kind)
		if kind >= S_POWER:
			continue
		var lv := _land[b.z * N + b.x]
		var dens := int(b.get("dens", 1))
		var zd := int(_zdens[b.z * N + b.x])
		var busy := float(b.get("build", 0.0)) > 0.0
		if not busy and zd > dens and kind != Z_AGRI and b.sat > 0.45 and not is_abandoned(b) and _rng_croissance.randf() < 0.3:
			# Quartier re-zoné : le promoteur démolit et reconstruit dans la génération
			# suivante (une étape à la fois : Ancien → Récent → Nouvelle génération).
			zd = dens + 1
			b.dens = zd
			gen_up[zd] = int(gen_up.get(zd, 0)) + 1
			b.level = 1
			var cells: int = b.w * b.d
			b.floors = _floors_for(kind, zd, cells, lv)
			if kind == Z_IND:
				var hr: Array = FLOOR_RANGE[Z_IND][zd]
				b.h = _rng_croissance.randf_range(float(hr[0]), float(hr[1]))
				b.floors = zd + 1
			else:
				b.h = b.floors * 3.0 + 0.6
			if kind == Z_RES:
				_evict(id)
			b.reno = false
			b.build = _build_days(kind, int(b.floors)) * DAY_LENGTH
			b.build0 = b.build
			_mark_dirty_cell(b.x, b.z)
			continue
		if not busy and b.sat > 0.7 and lv > 0.5 and b.level < 3 and kind != Z_AGRI and _rng_croissance.randf() < 0.35:
			b.level += 1
			if kind == Z_IND:
				b.h += 2.5
			else:
				# Surélévation, plafonnée par la densité de la zone (+30 % au niveau 3).
				var cap := int(ceil(int(FLOOR_RANGE[kind][dens][1]) * 1.3))
				b.floors = mini(int(b.floors * 1.25) + 1, cap)
				b.h = b.floors * 3.0 + 0.6
			b.build = DAY_LENGTH * 4.0   # travaux de surélévation
			b.build0 = b.build
			b.reno = true
			_mark_dirty_cell(b.x, b.z)
	for gz in gen_up.keys():
		var gn: int = gen_up[gz]
		_log_event("Re-zonage : %d bâtiment%s passe%s à la génération « %s » (chantier puis reconstruction)" % [gn,
			"s" if gn > 1 else "", "nt" if gn > 1 else "", DENS_NAMES[gz]], "generation")
		if _ev:
			_ev.week["generation"] = int(_ev.week.get("generation", 0)) + gn - 1
	_monthly_precarity()
	# I-08-03 (P5.8-D7) : six mois négatifs mettent la ville sous tutelle (le jeu continue) ;
	# la fin de partie n'arrive qu'après 12 mois de tutelle sans redressement (governance.gd).
	if _money < 0.0:
		_neg_months += 1
		if _neg_months >= 3 and _neg_months < 6 and not (_gov and _gov.tutelle):
			_log_event("Trésorerie négative depuis %d mois : tutelle à 6 mois" % _neg_months)
	else:
		_neg_months = 0
	if _gov:
		_gov.on_month(_neg_months, _money < 0.0)
	var no_power := 0
	var no_water := 0
	for b in _bld.values():
		if int(b.kind) < S_POWER and float(b.get("build", 0.0)) <= 0.0:
			no_power += int(not b.power and int(b.kind) != Z_AGRI)
			no_water += int(not b.water)
	if no_power > 0 or no_water > 0:
		_show_toast("%d bâtiments sans électricité, %d sans eau : construisez des services (bouton Service)" % [no_power, no_water])
	_on_zones_changed()  # les lots libérés redeviennent constructibles


## Avance continue de la ville (temps de jeu) : chantiers, arrivées et départs
## d'habitants, rythme de la journée (heures de pointe).
func _advance_city(sim_dt: float) -> void:
	if sim_dt <= 0.0:
		return
	for b in _bld.values():
		var bt := float(b.get("build", 0.0))
		if bt > 0.0:
			if bool(b.get("susp", false)):
				continue   # I-08-01 : tranche impossible, le chantier attend le paiement
			bt -= sim_dt
			b.build = maxf(bt, 0.0)
			if bt <= 0.0:
				_finish_works(b)
			elif not bool(b.get("reno", false)):
				# Chantier neuf : on redessine à chaque nouvelle étape (étage, façade…).
				var stage := int(_build_progress(b) * 12.0)
				if stage != int(b.get("stage", -1)):
					b.stage = stage
					_mark_dirty_cell(b.x, b.z)
	# I-02-05 (D-45 A) : le flux agrégé d'entrée et de sortie de la révision 17 est supprimé ;
	# les arrivées du jour lisent attractiveness(), les départs sont des décisions de ménages.
	_attract = attractiveness()
	_update_hour()
	if _sim:
		# Voitures en circulation = habitants partis en voiture (citizens.gd).
		if _sim.trip_mode:
			_sim.active_target = mini(int(_citizens.drivers) + int(_citizens.cyclists) + int(_citizens.taxis), _sim_vehicles) if _citizens else 0
		else:
			_sim.active_ratio = clampf(float(_citizens.drivers) / maxf(1.0, float(_sim_vehicles)), 0.0, 1.0) if _citizens else 1.0


## Attractivité de la ville : moral, emplois disponibles, chômage. Une petite ville attire des
## pionniers même sans services (sinon le hameau ne démarre jamais). Formule de la révision 17.
## I-02-05 : calculée depuis les statistiques (refaites au chargement à partir du fichier), pour
## que les arrivées ne dépendent pas de la partie jouée avant un chargement.
func attractiveness() -> float:
	var jobs_free := clampf(_vacancy * 2.0, 0.0, 1.0) if _jobs > 0 else 0.0
	var attract := clampf(0.3 + (_avg_sat - 0.35) * 1.2 + 0.35 * jobs_free - _unemployment * 1.2, 0.08, 1.0)
	if _pop < 300:
		attract = maxf(attract, 0.45)
	# I-08-01 (05_08 §C.2) [PI] : impôt des ménages appliqué au-dessus de 9 : − 2 % par point.
	attract *= 1.0 - 0.02 * maxf(0.0, float(int(_tax[Z_RES]) - 9))
	return attract


## I-08-02 : verdure ajoutée par la politique « plantations » (couverture 4) dans ses quartiers.
func _policy_green() -> void:
	if _policies == null:
		return
	var qs: Array = _policies.quarters_with("plantations")
	if qs.is_empty():
		return
	var nn := N * N
	@warning_ignore("integer_division")
	var side: int = N / Q_SIZE
	for qv in qs:
		var q := int(qv)
		var cells: Array = range(nn) if q < 0 else []
		if q >= 0:
			@warning_ignore("integer_division")
			var z0: int = (q / side) * Q_SIZE
			var x0: int = (q % side) * Q_SIZE
			for z in range(z0, mini(N, z0 + Q_SIZE)):
				for x in range(x0, mini(N, x0 + Q_SIZE)):
					cells.append(z * N + x)
		for i in cells:
			_cov[4 * nn + i] = _cov[4 * nn + i] + _policies.GREEN_ADD


## I-08-02 : réparation d'un bâtiment (politique de rénovation) : seule entrée publique qui
## rend des PV, comme damage() en retire (`05_03` §C.4).
func repair(id: int, amount: float) -> void:
	if not _bld.has(id) or amount <= 0.0:
		return
	var b: Dictionary = _bld[id]
	var hp := float(b.get("hp", 100.0))
	if hp >= 100.0:
		return
	b.hp = minf(100.0, hp + amount)
	if snappedf(hp, 5.0) != snappedf(float(b.hp), 5.0):
		_mark_dirty_cell(b.x, b.z)


## I-08-01 : équipement neuf encore en chantier (payé par tranches) : hors service.
func in_works(b: Dictionary) -> bool:
	return bool(b.get("works", false)) and float(b.get("build", 0.0)) > 0.0


## Fin de travaux : le bâtiment apparaît, ou le service passe au niveau supérieur.
func _finish_works(b: Dictionary) -> void:
	b.erase("stage")
	if bool(b.get("works", false)):   # I-08-01 : équipement neuf mis en service (dernière tranche payée à 78)
		b.erase("works")
		_log_event("%s : chantier terminé, mise en service (%d, %d)" % [_svc_name(b), b.x, b.z])
		_compute_effects()
		if int(b.kind) == S_BUS and _fleet:
			_fleet.rebuild()
	if int(b.kind) >= S_POWER and int(b.get("up", 0)) > 0:
		b.level = int(b.up)
		b.erase("up")
		_log_event("%s : travaux terminés (%d, %d)" % [_svc_name(b), b.x, b.z])
		_compute_effects()
		if int(b.kind) == S_BUS and _fleet:
			_fleet.rebuild()
	b.reno = false
	_mark_dirty_cell(b.x, b.z)   # chantier terminé : le vrai bâtiment apparaît


## Amélioration d'un service (niveau 2 puis 3) : coût, palier requis, travaux.
func _upgrade_service(id: int) -> void:
	if not _bld.has(id):
		return
	var b: Dictionary = _bld[id]
	var kind := int(b.kind)
	if not SVC_LV_NAMES.has(kind):
		return
	var lv := _svc_lv(b)
	if lv >= 3 or float(b.get("build", 0.0)) > 0.0:
		return
	var need: int = SVC_LV_UNLOCK[lv + 1]
	if _milestone < need:
		_show_toast("Niveau %d disponible au palier %s" % [lv + 1, MILESTONES[need][0]])
		return
	var spot := _expansion_spot(id, lv + 1)
	if spot.is_empty():
		_show_toast("Pas de place pour agrandir : il faut des cases libres ou bâties (pas de route ni d'autre service) autour du bâtiment")
		return
	var victims: Array = spot.victims
	var cost := int(SVC[kind].cost * SVC_LV_COST[lv + 1]) + victims.size() * COST_ERASE
	var what: String = "agrandissement : " + SVC_LV_NAMES[kind][lv] + (" + %d démolition(s)" % victims.size() if not victims.is_empty() else "")
	# I-08-01 (05_08 §C.1) : au-delà de TRANCHE_MIN, l'agrandissement est payé par tranches
	# pendant ses travaux ; les démolitions sont payées tout de suite.
	var travaux := int(SVC[kind].cost * SVC_LV_COST[lv + 1])
	var tranches: bool = travaux > _ledger.TRANCHE_MIN
	var jours := int(SVC_LV_DAYS[lv + 1])
	if tranches and _gov and _gov.investments_frozen():   # I-08-03 : investissements gelés sous tutelle
		_show_toast("Ville sous tutelle : investissements de plus de %s € gelés" % _fmt(_ledger.TRANCHE_MIN))
		return
	if tranches:
		var dem := victims.size() * COST_ERASE
		if _money < dem + float(travaux) / maxi(1, jours):
			_show_toast("Fonds insuffisants pour %s : première tranche de %s € requise." % [what, _fmt(dem + int(ceil(float(travaux) / maxi(1, jours))))])
			return
		if not _pay(dem, "démolitions"):
			return
		_ledger.engage(id, float(travaux), jours, what, false)
	elif not _pay(cost, what):
		return
	# Le chantier prend tout de suite sa nouvelle emprise (démolitions comprises).
	for vid in victims:
		_remove_building(vid)
	_mark_dirty_cell(b.x, b.z)
	var r: Rect2i = spot.rect
	b.x = r.position.x
	b.z = r.position.y
	b.w = r.size.x
	b.d = r.size.y
	for z in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			_lot[z * N + x] = id
			_zone[z * N + x] = 0
	var nf := _service_face(r.position, r.size)
	if nf != Vector3.ZERO:
		b.face = nf
	b.road = _frontage_road(b)
	_relief.lotir(b)
	_on_zones_changed()
	b.up = lv + 1
	b.reno = true
	b.h = float(b.h) * 1.4
	b.build = SVC_LV_DAYS[lv + 1] * DAY_LENGTH
	b.build0 = b.build
	_mark_dirty_cell(b.x, b.z)
	_show_toast("Travaux lancés : %s dans %d jours" % [SVC_LV_NAMES[kind][lv], int(SVC_LV_DAYS[lv + 1])])


## Emprise d'un service au niveau « to_lv » : rectangle qui contient l'actuel, sur des cases
## constructibles (libres ou bâties par des particuliers), avec accès à la rue.
## Renvoie {rect, victims} ou {} si aucune place.
func _expansion_spot(id: int, to_lv: int) -> Dictionary:
	var b: Dictionary = _bld[id]
	var kind := int(b.kind)
	var want: Vector2i = SVC_LV_SIZE[kind][to_lv - 1]
	var best := {}
	var best_score := 1e9
	for sz in [want, Vector2i(want.y, want.x)]:
		if sz.x < int(b.w) or sz.y < int(b.d):
			continue
		for oz in range(int(b.z) - (sz.y - int(b.d)), int(b.z) + 1):
			for ox in range(int(b.x) - (sz.x - int(b.w)), int(b.x) + 1):
				if ox < 0 or oz < 0 or ox + sz.x > N or oz + sz.y > N:
					continue
				var ok := true
				var vic := {}
				for z in range(oz, oz + sz.y):
					for x in range(ox, ox + sz.x):
						var i := z * N + x
						if _road[i] != 0 or not _constructible(i):
							ok = false
							break
						var o := _lot[i]
						if o >= 0 and o != id:
							if not _bld.has(o) or int(_bld[o].kind) >= S_POWER:
								ok = false
								break
							vic[o] = true
					if not ok:
						break
				if not ok:
					continue
				var nf := _service_face(Vector2i(ox, oz), sz)
				if nf == Vector3.ZERO:
					continue
				# Moins de démolitions d'abord, puis garder la même façade.
				var score := vic.size() * 10.0 + (0.0 if nf.is_equal_approx(b.face) else 1.0)
				if score < best_score:
					best_score = score
					best = {"rect": Rect2i(ox, oz, sz.x, sz.y), "victims": vic.keys()}
	return best


## Date affichée sans année de calendrier (modèle de temps du 10 décembre) : « mardi 14 mars, 08 h ».
func _date_text() -> String:
	var day := int(_time / day_cycle_s)
	if _clock == null:
		return "%s, %02d h" % [DAYS[day % 7], int(_hour)]
	return "%s %d %s, %02d h" % [DAYS[day % 7], _clock.day_of_month(day), MONTHS[_clock.month_of_year(day)], int(_hour)]


## Sauvegarde sans « month_start » (version 10 et avant, mois fixes de 30 jours : le mois k
## allait du jour 30k au jour 30k + 29) : place le repère du calendrier réel. Le rang du jour
## dans l'ancien mois est gardé ; s'il dépasse le dernier jour du vrai mois, il est ramené à
## ce dernier jour et la fin de mois a lieu le lendemain : aucune échéance perdue ni doublée
## (07_01 §8, T-SAV-10).
func _migrate_calendar(day: int) -> void:
	var k := _month_index
	if day - k * DAYS_PER_MONTH < 0 or day - k * DAYS_PER_MONTH >= DAYS_PER_MONTH:
		@warning_ignore("integer_division")
		k = day / DAYS_PER_MONTH   # numéro de mois absent ou incohérent : déduit du jour
	var rang := mini(day - k * DAYS_PER_MONTH, SimClockScript.month_length(k) - 1)   # 0 = premier jour
	_month_index = k
	_month_start = day - rang


## Événements (incendies, cambriolages, épidémies, accidents) ; « scale » = fraction de
## mois écoulée (1 / nombre de jours du mois, chaque jour).
func _monthly_events(scale: float = 1.0) -> void:
	var nn := N * N
	_daily_wear(scale * _month_len())
	var ids := _bld.keys()
	# Incendies : départs, extinction par les pompiers, propagation.
	for id in ids:
		if not _bld.has(id):
			continue
		var b: Dictionary = _bld[id]
		var kind := int(b.kind)
		if kind >= S_POWER:
			continue
		var i: int = b.z * N + b.x
		var fire_cov := _cov[3 * nn + i]
		var fire := int(b.get("fire", 0))
		if fire > 0 and _dispatch:
			continue   # phase 4 : les pompiers de dispatch.gd décident (délai d'arrivée)
		if fire > 0:
			if fire_cov > 0.35:
				b.fire = 0
				b.col = b.base if not is_abandoned(b) else b.col
				_mark_dirty_cell(b.x, b.z)
				_log_event("Incendie maîtrisé par les pompiers (%d, %d)" % [b.x, b.z], "incendie")
			elif fire <= 1 or _hurt(b, 45.0, 0.5):
				_log_event("Un bâtiment a brûlé (%d, %d) : construisez une caserne à proximité" % [b.x, b.z], "incendie_detruit")
				var spread := _neighbours(b)
				_remove_building(id)
				for nid in spread:
					if _bld.has(nid) and int(_bld[nid].kind) < S_POWER and int(_bld[nid].get("fire", 0)) == 0 and _rng_evenements.randf() < 0.35:
						_ignite(nid)
			else:
				b.fire = fire - 1
			continue
		if float(b.get("build", 0.0)) > 0.0:
			continue
		var risk: float = 0.004 * scale * (2.0 if kind == Z_IND else 1.0) * (1.0 - fire_cov) * (1.5 if not b.water else 1.0) \
			* (_climate.fire_factor() if _climate else 1.0)   # I-07-06 : sécheresse
		if _rng_evenements.randf() < risk:
			_ignite(id)
			_log_event("Incendie ! (%d, %d)" % [b.x, b.z], "incendie")
	# Criminalité : cambriolages là où la police manque (phase 4 : quartier par quartier, dans
	# dispatch.gd, avec la police qui intervient).
	if not _dispatch and _crime_avg > 0.35 and _rng_evenements.randf() < _crime_avg * scale:
		var loss := int(150 + _crime_avg * 600)
		_ledger.post("sinistres", -loss)
		_log_event("Cambriolages (criminalité %d %%) : −%d €. Construisez des commissariats." % [int(_crime_avg * 100), loss])
	# Maladies : épidémie si la santé manque et que la pollution monte.
	if _sick_avg > 0.3 and _rng_evenements.randf() < _sick_avg * scale:
		for b in _bld.values():
			if int(b.kind) == Z_RES:
				b.sat = maxf(0.0, b.sat - 0.15)
		_log_event("Épidémie (%d %% de malades) : il faut des cliniques, moins de pollution" % int(_sick_avg * 100))
	# Accidents de la route quand le trafic sature (phase 4 : vrais accidents dans dispatch.gd).
	if not _dispatch and _sim and _sim.vehicle_count() > 150 and _sim.stat_stopped > 0.3 and _rng_evenements.randf() < _sim.stat_stopped * scale * 3.0:
		_log_event("Accident dans les bouchons (%d %% de véhicules à l'arrêt) : élargissez en avenues, ajoutez des bus" % int(_sim.stat_stopped * 100))


## Précarité : I-04-02 (05_03 §C.8) : les sans-abri sont des ménages (états « Hébergé » et
## « Rue », citizens.gd) ; la formule d'avant (chômage → _homeless) est retirée. Les associations
## ouvrent des soupes populaires dans les quartiers touchés ; les sans-abri s'installent dans les
## parcs, près des soupes et des immeubles abandonnés.
func _monthly_precarity() -> void:
	_update_street()
	if _street > 30 and _rng_logement.randf() < 0.5:
		_log_event("%d personnes dorment dans la rue : emplois, logements et foyers manquent" % _street)
	_open_soup_kitchens()
	_place_camps()


## I-04-02 : sans-abri dérivés des ménages : _homeless = rue + hébergés, _street = rue.
func _update_street() -> void:
	if _citizens:
		_citizens.update_homeless()


func _open_soup_kitchens() -> void:
	# Quartiers (blocs de 8 × 8 cases) au chômage élevé.
	@warning_ignore("integer_division")
	var per := N / CHUNK
	var stats := {}
	for id in _bld.keys():
		var b: Dictionary = _bld[id]
		if int(b.kind) != Z_RES:
			continue
		@warning_ignore("integer_division")
		var key := int(b.z) / CHUNK * per + int(b.x) / CHUNK
		var e: Array = stats.get(key, [0.0, 0])
		e[0] += float(b.get("unemp", 0.0))
		e[1] += 1
		stats[key] = e
	for id in _bld.keys():
		var b: Dictionary = _bld[id]
		if int(b.kind) != S_SOUP:
			continue
		@warning_ignore("integer_division")
		var key := int(b.z) / CHUNK * per + int(b.x) / CHUNK
		# Le quartier va mieux : l'association ferme sa soupe populaire.
		var e: Array = stats.get(key, [0.0, 0])
		var local: float = e[0] / e[1] if e[1] > 0 else 0.0
		if local < 0.1 and _street < 10:
			_remove_building(id)
			_log_event("La soupe populaire (%d, %d) ferme : le quartier a retrouvé du travail" % [b.x, b.z])
		stats.erase(key)
	for key in stats.keys():
		var e: Array = stats[key]
		if e[1] < 3 or e[0] / e[1] < 0.25 or _street + int(_unemployment * _pop) < 20:
			continue
		var cx: int = (key % per) * CHUNK
		@warning_ignore("integer_division")
		var cz: int = (key / per) * CHUNK
		var spot := -1
		for _try in 40:
			var tx := cx + _rng_logement.randi() % CHUNK
			var tz := cz + _rng_logement.randi() % CHUNK
			var i := tz * N + tx
			if _road[i] == 0 and _buildable(i) and (_lot[i] < 0 or (_bld.has(_lot[i]) and is_abandoned(_bld[_lot[i]]))) \
					and (_has_street(tx + 1, tz) or _has_street(tx - 1, tz) or _has_street(tx, tz + 1) or _has_street(tx, tz - 1)):
				spot = i
				break
		if spot < 0:
			continue
		if _lot[spot] >= 0:
			_remove_building(_lot[spot])
		var x := spot % N
		@warning_ignore("integer_division")
		var z := spot / N
		var id: int = _registry.new_id("bid")
		_bld[id] = {"kind": S_SOUP, "x": x, "z": z, "w": 1, "d": 1, "floors": 1, "h": 3.0, "face": Vector3.BACK,
			"col": Color.WHITE, "base": Color.WHITE, "level": 1, "occ": OCC_OCCUPIED, "vacant_since": -1, "condemned_on": -1, "sat": 1.0, "power": true, "water": true, "road": -1}
		_bld[id].road = _frontage_road(_bld[id])
		_relief.lotir(_bld[id])
		_lot[spot] = id
		_zone[spot] = 0
		_mark_dirty_cell(x, z)
		_log_event("Une association ouvre une soupe populaire (%d, %d) dans un quartier frappé par le chômage" % [x, z])


func _place_camps() -> void:
	_camps.clear()
	var n := mini(40, ceili(_street / 12.0))
	if n > 0:
		var spots: Array[Vector3] = []
		for b in _bld.values():
			var k := int(b.kind)
			var c := _cell_pos(b.x + (b.w - 1) * 0.5, b.z + (b.d - 1) * 0.5)
			if k == S_SOUP:
				for _r in 3:
					spots.append(c + Vector3(_rng_logement.randf_range(-5, 5), 0.2, _rng_logement.randf_range(-5, 5)))
			elif k == S_PARK or k == L_BIGPARK or k == L_PLAZA or (k < S_POWER and is_abandoned(b)):
				spots.append(c + Vector3(_rng_logement.randf_range(-4, 4), 0.25, _rng_logement.randf_range(-4, 4)))
		for k in range(spots.size() - 1, 0, -1):   # mélange sur le générateur du logement (shuffle tire sur le global)
			var j := _rng_logement.randi() % (k + 1)
			var tmp := spots[k]
			spots[k] = spots[j]
			spots[j] = tmp
		for k in mini(n, spots.size()):
			_camps.append(spots[k])
	_misery.fill(0.0)
	# I-07-03 (05_06 §C.5) : une soupe sert (3 + bénévoles ÷ soupes) × 10 repas ; elle apaise
	# le campement en proportion des personnes servies (pleinement comme avant si elle suffit).
	var n_soups := 0
	for b in _bld.values():
		n_soups += int(int(b.kind) == S_SOUP)
	var meals: float = _social.soup_capacity(n_soups) if _social else 30.0
	var per_camp: float = float(_street) / maxf(1.0, float(_camps.size()))
	for c in _camps:
		var cx := c.x / CELL + (N - 1) * 0.5
		var cz := c.z / CELL + (N - 1) * 0.5
		var soup := false
		for b in _bld.values():
			if int(b.kind) == S_SOUP and Vector2(b.x - cx, b.z - cz).length() <= 5.0:
				soup = true
				break
		var served: float = minf(1.0, meals / maxf(1.0, per_camp)) if soup else 0.0
		var amount := 0.5 - 0.25 * served   # une soupe populaire apaise le quartier
		for z in range(maxi(0, int(cz) - 4), mini(N, int(cz) + 5)):
			for x in range(maxi(0, int(cx) - 4), mini(N, int(cx) + 5)):
				var d := Vector2(x - cx, z - cz).length()
				if d <= 4.0:
					_misery[z * N + x] += amount * (1.0 - d / 5.0)
	_draw_camps()


## Tentes et personnes assises pour chaque campement ; file d'attente aux soupes.
func _draw_camps() -> void:
	if _camp_root:
		_camp_root.queue_free()
	_camp_root = Node3D.new()
	_camp_root.name = "Campements"
	add_child(_camp_root)
	var tents: Array[Transform3D] = []
	var lit: Array[float] = []
	var people: Array[Transform3D] = []
	var pcol: Array[Color] = []
	for c in _camps:
		for k in 1 + _rng.randi() % 3:
			tents.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), c + Vector3(k * 2.4 - 2.4, 0, _rng.randf_range(-1, 1))))
			lit.append(0.0)
		for k in 2:
			people.append(Transform3D(Basis.from_scale(Vector3(1, 0.62, 1)).rotated(Vector3.UP, _rng.randf() * TAU),
				c + Vector3(_rng.randf_range(-2, 2), 0, _rng.randf_range(1.2, 2.2))))
			pcol.append(Color(0.3, 0.28, 0.25))
	for b in _bld.values():
		if int(b.kind) != S_SOUP:
			continue
		var c := _cell_pos(b.x, b.z)
		for k in 7:  # file d'attente devant le comptoir
			people.append(Transform3D(Basis(), c + Vector3(-3.0 + k * 0.9, 0.16, 3.4)))
			pcol.append(Color(0.35, 0.33, 0.3).lerp(Color(0.2, 0.25, 0.35), _rng.randf()))
	if not tents.is_empty():
		_camp_root.add_child(_make_module_mmi(_mod_meshes.tent, tents, lit, "Tentes", 250.0))
	if not people.is_empty():
		_camp_root.add_child(_make_mmi(_peds.ped_mesh(), null, people, pcol, 0.0, 200.0, false, "SansAbri"))


# --- Points de vie des bâtiments -----------------------------------------------------
## Chaque bâtiment a 100 PV (« hp », absent = 100 dans les anciennes sauvegardes).
## Criminalité et maladie alentour : usure très lente ; incendie : dégâts lourds ;
## à 0 PV le bâtiment s'effondre. Un bâtiment bien desservi se répare doucement.
const WEAR_CRIME := 0.12      # PV par jour à criminalité 1
const WEAR_SICK := 0.08       # PV par jour à maladie 1
const REPAIR_PER_DAY := 0.4
# I-04-04 (05_03 §C.4) : usure par l'âge et par la vacance, entretien selon l'occupation [PI].
const WEAR_AGE := 0.02       # PV par jour, tous les bâtiments (environ 6 PV par an de jeu)
const WEAR_VACANT := 1.5     # D-116 A : PV par jour au-delà de VACANT_GRACE jours de vacance totale (0,15 prévu)
const VACANT_GRACE := 3      # jours de vacance totale sans usure
const MAINT_OCC := 0.5       # entretien d'un immeuble d'habitation : logements occupés ≥ 50 %
const HP_STEPS := [60.0, 40.0, 20.0]   # seuils de l'événement « logement_degrade »
const SOOT_FADE := 0.004      # suie effacée par jour (ravalement)


## Retire des PV ; vrai si le bâtiment tombe à 0. Rafraîchit l'affichage par paliers.
func _hurt(b: Dictionary, amount: float, soot_add := 0.0) -> bool:
	var before := float(b.get("hp", 100.0))
	var hp := clampf(before - amount, 0.0, 100.0)
	b.hp = hp
	if soot_add > 0.0:
		var s0 := float(b.get("soot", 0.0))
		b.soot = minf(1.0, s0 + soot_add)
		if snappedf(s0, 0.05) != snappedf(float(b.soot), 0.05):
			_mark_dirty_cell(b.x, b.z)
	if snappedf(before, 5.0) != snappedf(hp, 5.0):
		_mark_dirty_cell(b.x, b.z)
	return hp <= 0.0


## Usure quotidienne ; days = jours écoulés (1 par jour de jeu).
## I-04-04 (05_03 §C.4, D-116 A, D-117 A) : criminalité et maladie (conservées), âge, vacance
## totale au-delà de 3 jours ; entretien (+0,4 PV par jour) : immeuble d'habitation si au moins
## la moitié de ses logements est occupée ; autres bâtiments : règle d'avant (pas d'usure du
## jour, faible criminalité, eau et électricité). Événement « logement_degrade » à 60, 40, 20.
func _daily_wear(days: float) -> void:
	var collapse := []
	for id in _bld.keys():
		var b: Dictionary = _bld[id]
		if int(b.kind) >= S_POWER or float(b.get("build", 0.0)) > 0.0 or int(b.get("fire", 0)) > 0:
			continue
		var i: int = int(b.z) * N + int(b.x)
		var cr := _crime[i] if i < _crime.size() else 0.0
		var sk := float(b.get("sick", 0.0))
		var social_loss := (WEAR_CRIME * maxf(0.0, cr - 0.2) / 0.8 + WEAR_SICK * maxf(0.0, sk - 0.2) / 0.8) * days
		var loss := social_loss + WEAR_AGE * days
		var occ := int(b.get("occ", OCC_OCCUPIED))
		var vs := int(b.get("vacant_since", -1))
		if occ == OCC_VACANT and vs >= 0 and _last_day - vs > VACANT_GRACE:
			loss += WEAR_VACANT * days
		var hp := float(b.get("hp", 100.0))
		var res := int(b.kind) == Z_RES
		var maintained: bool = (occupancy_rate(int(id)) >= MAINT_OCC) if res else (social_loss <= 0.0001 and cr < 0.3 and b.power and b.water)
		var gain := REPAIR_PER_DAY * days if maintained else 0.0
		var net := gain - loss
		if net >= 0.0:
			if hp < 100.0 and net > 0.0:
				b.hp = minf(100.0, hp + net)
				if snappedf(hp, 5.0) != snappedf(float(b.hp), 5.0):
					_mark_dirty_cell(b.x, b.z)
		elif _hurt(b, -net):
			collapse.append(id)
		if maintained:
			var so := float(b.get("soot", 0.0))
			if so > 0.0:
				b.soot = maxf(0.0, so - SOOT_FADE * days)
				if snappedf(so, 0.05) != snappedf(float(b.soot), 0.05):
					_mark_dirty_cell(b.x, b.z)
		if res and _ev:
			var hp2 := float(b.get("hp", 100.0))   # sans clé « hp » : intact (correctif I-04-05)
			for s in HP_STEPS:
				if hp >= float(s) and hp2 < float(s):
					var cause := "vacance" if occ == OCC_VACANT else ("criminalite_maladie" if social_loss > WEAR_AGE * days else "age")
					_ev.emit_record({"kind": "logement_degrade", "src": "city_life", "ids": {"bld": int(id)},
						"vals": {"n": 1, "hp": snappedf(hp2, 0.1), "seuil": int(s), "cause": cause}})
	for id in collapse:
		if _bld.has(id):
			var b: Dictionary = _bld[id]
			_log_event("Un bâtiment délabré s'est effondré (%d, %d) : criminalité ou insalubrité" % [b.x, b.z], "incendie_detruit")
			_remove_building(id)
	_daily_occupancy()
	# I-04-05 (D-124 A) : sans-abri recomptés après les étapes du jour qui changent les ménages hébergés ou à
	# la rue (démographie : naissances, décès, départs, mises en couple ; arrivées ; évacuations).
	_update_street()


## Un bâtiment brûle entièrement (pompiers absents ou trop tardifs) : il disparaît et le
## feu peut gagner ses voisins.
func _fire_destroy(id: int) -> void:
	if not _bld.has(id):
		return
	var b: Dictionary = _bld[id]
	_log_event("Un bâtiment a brûlé (%d, %d) : les pompiers ne sont pas arrivés à temps" % [b.x, b.z], "incendie_detruit")
	var spread := _neighbours(b)
	_remove_building(id)
	for nid in spread:
		if _bld.has(nid) and int(_bld[nid].kind) < S_POWER and int(_bld[nid].get("fire", 0)) == 0 and _rng_evenements.randf() < 0.35:
			_ignite(nid)


func _ignite(id: int) -> void:
	var b: Dictionary = _bld[id]
	b.fire = 2
	b.col = b.base.darkened(0.55)
	_mark_dirty_cell(b.x, b.z)


## Bâtiments voisins (contact par un côté).
func _neighbours(b: Dictionary) -> Array:
	var own := _lot[int(b.z) * N + int(b.x)]
	var out := {}
	for z in range(b.z - 1, b.z + b.d + 1):
		for x in range(b.x - 1, b.x + b.w + 1):
			if x < 0 or z < 0 or x >= N or z >= N:
				continue
			var id := _lot[z * N + x]
			if id >= 0 and id != own and _bld.has(id):
				out[id] = true
	return out.keys()


# --- Progression ---------------------------------------------------------------------

func _check_milestone() -> void:
	var changed := false
	while _milestone + 1 < MILESTONES.size() and _pop >= int(MILESTONES[_milestone + 1][1]):
		_milestone += 1
		changed = true
		var bonus: int = MILESTONE_BONUS[_milestone]
		_reward(bonus, "subvention de l'État : palier " + MILESTONES[_milestone][0])
		_log_event("Palier atteint : %s ! +%s € — %s" % [MILESTONES[_milestone][0], _fmt(bonus), _unlock_text(_milestone)], "palier")
		if _missions:
			_missions.headline("%s devient « %s »" % [_city_name, MILESTONES[_milestone][0]],
				"La barre des %s habitants est franchie. L'État verse %s € et de nouveaux équipements deviennent possibles." % [
				_fmt(int(MILESTONES[_milestone][1])), _fmt(bonus)])
	if changed:
		_refresh_locks()


## Entretien d'un type de service en « unités » (un niveau 3 coûte 2,5 fois un niveau 1).
func _upkeep_units(k: int) -> float:
	var u := 0.0
	for b in _bld.values():
		if int(b.kind) == k:
			u += SVC_LV_UPKEEP[_svc_lv(b)]
	return u


func _unlock_text(level: int) -> String:
	var names: Array[String] = []
	for t in TOOL_UNLOCK.keys():
		if TOOL_UNLOCK[t] == level:
			names.append(TOOL_NAMES[t])
	for k in SVC_UNLOCK.keys():
		if SVC_UNLOCK[k] == level:
			names.append(SVC[k].full)
	for r in ROAD_UNLOCK.keys():
		if ROAD_UNLOCK[r] == level:
			names.append(ROAD_NAMES[r])
	for d in 3:
		if DENS_UNLOCK[d] == level and level > 0:
			names.append("zones « %s »" % DENS_NAMES[d])
	for l in range(2, 4):
		if SVC_LV_UNLOCK[l] == level:
			names.append("services niveau %d" % l)
	return "débloqué : " + ", ".join(names) if not names.is_empty() else "bravo !"


func _refresh_locks() -> void:
	for t in _tool_buttons.keys():
		_lock_button(_tool_buttons[t], int(TOOL_UNLOCK.get(t, 0)))
	for k in _svc_buttons.keys():
		_lock_button(_svc_buttons[k], int(SVC_UNLOCK.get(k, 0)))
	for r in _road_buttons.keys():
		_lock_button(_road_buttons[r], int(ROAD_UNLOCK.get(r, 0)))
	for pair in _dens_buttons:
		_lock_button(pair[1], int(DENS_UNLOCK[int(pair[0])]))
	_cadran.ranger()   # les textes ont changé de longueur


func _lock_button(b: Button, level: int) -> void:
	if not _locked_text.has(b):
		_locked_text[b] = b.text
	var locked := level > _milestone
	b.disabled = locked
	b.text = str(_locked_text[b]).get_slice("\n", 0) + "\n(" + MILESTONES[level][0] + ")" if locked else _locked_text[b]
	if b in _tool_buttons.values():
		b.text = _locked_text[b]   # une seule ligne : la barre d'outils garde sa hauteur
		if not _locked_tip.has(b):
			_locked_tip[b] = b.tooltip_text
		b.tooltip_text = "%s\nSe débloque au palier « %s »" % [_locked_tip[b], MILESTONES[level][0]] if locked else _locked_tip[b]


# --- Budget : impôts, services, emprunts (réglés depuis Gestion) ---------------------------------------------

## I-08-01 (05_08 §C.2, P5.8-D1) : seul chemin de modification d'un taux (interface, dilemmes),
## borné de 0 à 20. Le taux voté s'applique à la clôture du mois (effet sur la caisse le mois
## suivant). z = 0 : impôt foncier. Événement « taux_impot » (TaxRateChanged) avec l'ancien et le nouveau taux.
const TAX_MAX := 20
const FONC_K := 0.05   # [PI] impôt foncier par point, par case bâtie et par étage, × valeur foncière
func _change_tax(z: int, d: int) -> void:
	if _gov and _gov.tutelle:   # I-08-03 : taux bloqués sous tutelle
		_show_toast("Ville sous tutelle : les taux d'impôt sont bloqués")
		return
	var old: int = _tax_fonc_vote if z == 0 else int(_tax_vote[z])
	var nv := clampi(old + d, 0, TAX_MAX)
	if nv == old:
		return
	if _gov:
		_gov.on_tax_change(z, old, nv)
	if _politics:   # I-08-04 : cohérence avec la direction de l'élu
		_politics.on_tax_change(z, old, nv)
	if z == 0:
		_tax_fonc_vote = nv
	else:
		_tax_vote[z] = nv
	if _ev:
		_ev.emit_record({"kind": "taux_impot", "src": "budget", "ids": {"zone": z}, "vals": {"ancien": old, "nouveau": nv}, "text": ""})


## I-08-01 : clôture du mois : les taux votés deviennent les taux appliqués.
func _apply_tax_votes() -> void:
	var changed := false
	for z in range(1, 6):
		if int(_tax[z]) != int(_tax_vote[z]):
			_tax[z] = int(_tax_vote[z])
			changed = true
	if _tax_fonc != _tax_fonc_vote:
		_tax_fonc = _tax_fonc_vote
		changed = true
	if changed:
		_compute_stats()


func _change_budget(k: int, d: int) -> void:
	_budget[k] = clampi(int(_budget[k]) + d, 50, _gov.budget_max() if _gov else 150)   # I-08-03 : 200 % en crise
	if _politics and d != 0:   # I-08-04 : budget de la police (sécurité) et de l'aide d'urgence (social) : cohérence avec l'élu
		if k == S_POLICE:
			_politics.on_decision("securite", signi(d))
		elif k == B_AID:
			_politics.on_decision("social", signi(d))
	_compute_effects()


func _take_loan() -> void:
	if _loans.size() >= LOAN_MAX:
		_show_toast("Pas plus de %d emprunts en cours" % LOAN_MAX)
		return
	if _gov and _gov.tutelle:   # I-08-03 : emprunts refusés sous tutelle
		_show_toast("Ville sous tutelle : emprunt refusé")
		return
	_loans.append([LOAN_MONTHS, LOAN_PAYMENT])
	_ledger.post("emprunts", LOAN_AMOUNT)
	if _money >= 0.0 and _neg_months >= 6:
		_neg_months = 0
	_show_toast("Emprunt de %s € : %d mensualités de %s €" % [_fmt(LOAN_AMOUNT), LOAN_MONTHS, _fmt(LOAN_PAYMENT)])


## Heure de la journée (lever du soleil = 6 h) : rythme des habitants (citizens.gd).
func _update_hour() -> void:
	var phase := fmod(start_time_of_day + _time / day_cycle_s, 1.0)
	_hour = fmod(phase * 24.0 + 6.0, 24.0)


func _sync_traffic(force: bool) -> void:
	if _sim == null:
		return
	# Les bus réduisent le nombre de voitures dans les quartiers desservis.
	# Assez de véhicules pour l'heure de pointe ; seuls ceux des habitants partis en voiture
	# roulent (active_ratio).
	var target := clampi(int(_pop * 0.4) + 40, 40, 6000)
	if force or absi(target - _sim_vehicles) > maxi(25, int(_sim_vehicles * 0.3)):
		# Pôles de trajets : les plus grands ensembles de logements et d'emplois.
		var homes := []
		var works := []
		for b in _bld.values():
			if int(b.kind) >= S_POWER or b.road < 0 or _road[b.road] == 0:
				continue
			var weight: int = b.floors * b.w * b.d
			if int(b.kind) == Z_RES:
				homes.append([weight, b.road])
			else:
				works.append([weight, b.road])
		var by_weight := func(p, q): return p[0] > q[0]
		homes.sort_custom(by_weight)
		works.sort_custom(by_weight)
		var hn := PackedInt32Array()
		var wn := PackedInt32Array()
		for i in mini(24, homes.size()):
			hn.append(homes[i][1])
		for i in mini(24, works.size()):
			wn.append(works[i][1])
		_sim.set_rules(_oneway, _rbt)
		_sim.set_relief([_relief.h0.duplicate(), _relief.gx.duplicate(), _relief.gz.duplicate()] if _relief.actif else [], _relief.hmax() if _relief.actif else 0.0)
		_sim.apply_network(_road, target, hn, wn)
		_sim_vehicles = target


## Effets sur la ville : réseaux (électricité, eau), zones d'effet des services, pollution,
## bruit, valeur foncière, puis satisfaction de chaque bâtiment.
## Effets de la ville, en 5 étapes. Appel complet ici (après une construction) ; en jeu,
## une étape par image (_effects_stage) pour ne pas figer l'affichage.
func _compute_effects() -> void:
	for k in FX_STAGES:
		_effects_stage(k)


func _effects_stage(k: int) -> void:
	var t0 := Time.get_ticks_usec()
	match k:
		0: _fx_coverage(0)
		1: _fx_coverage(1)
		2: _fx_coverage(2)
		3:
			_fx_networks()
			_fx_air()   # I-07-05 : air persistant, bruit de jour et de nuit
		4: _fx_land()
		5: _fx_trips()
		6: _fx_sat()
		7: _refresh_window_lights()
	_prof_add(["effets: couvertures 1", "effets: couvertures 2", "effets: couvertures 3", "effets: réseaux",
		"effets: foncier et crime", "effets: trajets et clients", "effets: satisfaction", "effets: fenêtres"][k], Time.get_ticks_usec() - t0)


## part 0 : tables et routes ; parts 1 et 2 : chaque moitié des bâtiments ; puis les bus.
func _fx_coverage(part: int) -> void:
	if part > 0:
		var n := _fx_list.size()
		@warning_ignore("integer_division")
		var half := n / 2
		_fx_stamp_buildings(0 if part == 1 else half, half if part == 1 else n)
		if part == 2:
			_fx_net_coverage()
			_fx_bus_cover()
		return
	_fx_list = _bld.values().filter(func(b): return not in_works(b))   # I-08-01 : équipement en chantier hors service
	_net_svc.clear()
	_build_tables()
	# 1. Couvertures des services (décroissance linéaire avec la distance).
	# Bruit des routes et verdure des avenues : ne changent qu'avec le réseau, donc en cache.
	if _road_fx_dirty or _road_noise.size() != N * N:
		_road_fx_dirty = false
		_cov.fill(0.0)
		_noise.fill(0.0)
		for idx in N * N:
			var rt := int(_road[idx])
			if rt == 0:
				continue
			var rx := idx % N
			@warning_ignore("integer_division")
			var rz := idx / N
			if rt == R_HIGHWAY:
				_stamp(1, rx, rz, 3, 0.4)
			else:
				_stamp(1, rx, rz, 1, 0.12 if rt == R_STREET else 0.18)
			if rt == R_AVENUE:
				_stamp(6, rx, rz, 2, 0.35)  # arbres du terre-plein : un peu de verdure
		_road_noise = _noise.duplicate()
		_road_cov = _cov.duplicate()
	else:
		_noise = _road_noise.duplicate()
		_cov = _road_cov.duplicate()
	_policy_green()   # I-08-02 : plantations (verdure + 0,2 dans les quartiers ciblés)
	# I-07-05 : les sources vont dans _air_src ; _pollution (champ persistant) est écrit par _env.
	if _air_src.size() != N * N:
		_air_src.resize(N * N)
	_air_src.fill(0.0)
	if _environ:
		_environ.begin_pass()


func _fx_stamp_buildings(from: int, to: int) -> void:
	# I-07-05 (05_07 §C.1) : émissions selon l'activité, la charge, l'heure et le chauffage.
	var env = _environ
	var ind_f: float = env.ind_period() if env else 1.0
	var pow_f: float = env.power_factor() if env else 1.0
	var heat: float = env.heat_need() if env else 0.0
	for bi in range(from, to):
		var b: Dictionary = _fx_list[bi]
		var kind := int(b.kind)
		var cx: float = b.x + (b.w - 1) * 0.5
		var cz: float = b.z + (b.d - 1) * 0.5
		if env:
			env.on_building(b, kind, cx, cz)
			if kind == Z_RES and heat > 0.0 and _citizens:
				var u: PackedInt32Array = _citizens.hh.units_of(b)
				var hg: float = float(env.HEAT_GEN[clampi(int(b.get("dens", 1)), 0, 2)])
				if hg > 1.0 and _policies and _policies.active_in("renov_thermique", _quarter(int(b.z) * N + int(b.x))):
					hg = 1.0   # I-08-02 : rénovation thermique : l'ancien chauffe comme le récent
				var e: float = env.HEAT_K * float(u[0] + u[1] + u[2]) * heat * hg
				_stamp(0, cx, cz, 1, e)
				env.add_emis("chauffage", e)
		var slot := _cov_slot(kind)
		if slot >= 0 and slot <= 3 and _routes != null:
			# Lot 5+ (I-05-01, 05_04 §C.2) : clinique, école, commissariat et caserne couvrent par
			# le réseau routier ; calcul groupé par type après le relevé (_fx_net_coverage).
			_net_svc.append(b)
		elif slot >= 0 and kind != S_BUS:   # les bus desservent depuis leurs arrêts
			var f := _budget_f(kind)
			var slv := _svc_lv(b)
			var radius := maxi(1, roundi(SVC[kind].radius * SVC_LV_RADIUS[slv] * sqrt(f)))
			var eff := 1.0
			if SVC_CAPACITY.has(kind):
				# Saturation : habitants (ou élèves) dans la zone d'effet / capacité.
				var served := _residents_near(cx, cz, radius) * (0.21 if kind == S_SCHOOL else 1.0)
				var cap: float = SVC_CAPACITY[kind] * SVC_LV_CAP[slv] * f
				b.load = served / cap
				eff = clampf(cap / maxf(served, 1.0), 0.3, 1.0)
			_stamp(2 + slot, cx, cz, radius, minf(f, 1.0) * eff)
			if kind == L_STADIUM:
				_stamp(1, cx, cz, 4, 0.5)
		elif kind == Z_IND and not is_abandoned(b):
			var ei: float = 0.35 * b.w * b.d * ind_f * (_economy.activity(b) if _economy and env and not env.rev17 else 1.0)
			_stamp(0, cx, cz, 6, ei)
			_stamp(1, cx, cz, 3, 0.3)
			if env:
				env.add_emis("industrie", ei)
		elif kind == S_POWER:
			_stamp(0, cx, cz, 8, 1.2 * pow_f)
			if env:
				env.add_emis("energie", 1.2 * pow_f)
		elif kind == S_DUMP:
			_stamp(0, cx, cz, 6, 0.9 - 0.15 * (_svc_lv(b) - 1))   # odeurs, fumées : moins à la décharge contrôlée
			if env:
				env.add_emis("dechets", 0.9 - 0.15 * (_svc_lv(b) - 1))
		elif kind == S_INCIN:
			_stamp(0, cx, cz, 5, 0.45)
			if env:
				env.add_emis("dechets", 0.45)
		elif kind == S_SEWAGE:
			_stamp(0, cx, cz, 3, 0.25)
			if env:
				env.add_emis("dechets", 0.25)



# --- Accès aux services par le réseau (lot 5+, I-05-01, 05_04 §C.2, P5.4-D3) ---------------

const NET_RADIUS_K := 1.3          # rayon par la route = 1,3 × rayon à vol d'oiseau [PI]
const CELL_ROAD_MAX := 3           # une case prend la route la plus proche à 3 cases au plus
var _net_svc: Array = []           # institutions relevées pendant le passage (bâtiments)
var _cell_road := PackedInt32Array()   # case → case de route la plus proche (−1 : aucune)
var _cell_road_ver := -1
var net_cov_us := 0                # durée du dernier calcul (T-SER-07)
var _net_cache := {}               # type → [[version du réseau, routes des institutions], parcours]


## Route la plus proche de chaque case (parcours en largeur sur la grille depuis toutes les
## routes, CELL_ROAD_MAX pas au plus), puis, pour chaque nœud du réseau, la liste des cases qui
## s'y rattachent. Refait quand le réseau change.
var _node_cells: Array = []        # nœud → cases rattachées


func _update_cell_road() -> void:
	if _cell_road_ver == _routes.version and _cell_road.size() == N * N:
		return
	_cell_road_ver = _routes.version
	_cell_road.resize(N * N)
	_cell_road.fill(-1)
	var dist := PackedInt32Array()
	dist.resize(N * N)
	dist.fill(-1)
	var q := PackedInt32Array()
	q.resize(N * N)
	var tail := 0
	for idx in N * N:
		if _road[idx] != 0:
			_cell_road[idx] = idx
			dist[idx] = 0
			q[tail] = idx
			tail += 1
	var head := 0
	while head < tail:
		var cur := q[head]
		head += 1
		if dist[cur] >= CELL_ROAD_MAX:
			continue
		var x := cur % N
		for nb in [cur + 1 if x + 1 < N else -1, cur - 1 if x > 0 else -1, cur + N if cur + N < N * N else -1, cur - N]:
			if nb < 0 or dist[nb] >= 0:
				continue
			dist[nb] = dist[cur] + 1
			_cell_road[nb] = _cell_road[cur]
			q[tail] = nb
			tail += 1
	_node_cells.clear()
	_node_cells.resize(_routes.n)
	for k in _routes.n:
		_node_cells[k] = []   # tableau ordinaire : un PackedInt32Array rangé dans un Array est copié à la lecture
	for idx in N * N:
		var rc := _cell_road[idx]
		if rc >= 0:
			var node: int = _routes.node_of(rc)
			if node >= 0:
				(_node_cells[node] as Array).append(idx)


## Couverture des services 12 à 15 par la distance sur le réseau : chaque route prend la valeur
## de l'institution la plus proche de son type, f × eff × (1 − d ÷ (rayon réseau + 1)) ; chaque
## case celle de la route la plus proche (3 cases au plus). La saturation compte les habitants
## des immeubles rattachés à l'institution (demande exacte, × 0,21 pour l'école comme avant).
func _fx_net_coverage() -> void:
	if _routes == null:
		return
	var t0 := Time.get_ticks_usec()
	_update_cell_road()
	var nn := N * N
	var par_type := {}
	for b in _net_svc:
		var k := int(b.kind)
		if not par_type.has(k):
			par_type[k] = []
		(par_type[k] as Array).append(b)
	# Immeubles d'habitation : nœud de leur route de façade et habitants (demande exacte).
	var res_node := PackedInt32Array()
	var res_n := PackedFloat32Array()
	var res_b: Array = []   # I-05-03 : immeubles, pour leur clinique de rattachement (« cl »)
	if _citizens:
		for id in _bld:
			var rb: Dictionary = _bld[id]
			if int(rb.kind) != Z_RES:
				continue
			rb.erase("cl")
			if rb.road < 0 or _road[rb.road] == 0:
				rb.road = _frontage_road(rb)
			var node: int = _routes.node_of(int(rb.road))
			var hn := float(_citizens.home_count(int(id)))
			if node >= 0 and hn > 0.0:
				res_node.append(node)
				res_n.append(hn)
				res_b.append(rb)
	for k in par_type.keys():
		var liste: Array = par_type[k]
		var slot := _cov_slot(int(k))
		var sources := PackedInt32Array()
		var rnet := PackedFloat32Array()
		var caps := PackedFloat32Array()
		var fs := PackedFloat32Array()
		for b in liste:
			if b.road < 0 or _road[b.road] == 0:
				b.road = _frontage_road(b)
			sources.append(int(b.road))
			var f := _budget_f(int(k))
			var slv := _svc_lv(b)
			fs.append(f)
			rnet.append(NET_RADIUS_K * maxi(1, roundi(SVC[int(k)].radius * SVC_LV_RADIUS[slv] * sqrt(f))))
			caps.append(SVC_CAPACITY[int(k)] * SVC_LV_CAP[slv] * f if SVC_CAPACITY.has(int(k)) else 0.0)
		# Le parcours ne dépend que du réseau et des routes des institutions : gardé en cache.
		var cle := [_routes.version, sources, rnet]
		var r: Array
		if _net_cache.has(k) and _net_cache[k][0] == cle:
			r = _net_cache[k][1]
		else:
			r = _routes.multi_source_dist(sources)
			# Nœuds atteints dans la portée, avec leur institution et le poids de la distance :
			# gardés avec le parcours (seule la quantité servie change d'un calcul à l'autre).
			var rn := PackedInt32Array()
			var rs := PackedInt32Array()
			var rw := PackedFloat32Array()
			var d0: PackedInt32Array = r[0]
			var s0: PackedInt32Array = r[1]
			for node in d0.size():
				var s := s0[node]
				if s < 0 or float(d0[node]) > rnet[s] or (_node_cells[node] as Array).is_empty():
					continue
				rn.append(node)
				rs.append(s)
				rw.append(1.0 - float(d0[node]) / (rnet[s] + 1.0))
			r = [d0, s0, rn, rs, rw]
			_net_cache[k] = [cle, r]
		var dn: PackedInt32Array = r[0]
		var sn: PackedInt32Array = r[1]
		var dem := PackedFloat32Array()
		dem.resize(liste.size())
		dem.fill(0.0)
		for j in res_node.size():
			var node := res_node[j]
			var s := sn[node]
			if s >= 0 and float(dn[node]) <= rnet[s]:
				dem[s] += res_n[j]
				if int(k) == S_HEALTH:
					res_b[j].cl = liste[s]   # clinique la plus proche sur le réseau, dans sa portée
		var amount := PackedFloat32Array()
		amount.resize(liste.size())
		for j in liste.size():
			var b: Dictionary = liste[j]
			var eff := 1.0
			# I-05-02 (05_04 §C.1) : capacité effective = capacité × taux d'effectif ; sans
			# personnel, l'institution ne sert personne.
			var rt: float = _institutions.rate_of(b) if _institutions else 1.0
			b.dem = dem[j]
			if caps[j] > 0.0:
				var served := dem[j] * (0.21 if int(k) == S_SCHOOL else 1.0)
				var ce := caps[j] * rt
				b.load = served / maxf(ce, 1.0)
				eff = clampf(ce / maxf(served, 1.0), 0.3, 1.0)
			amount[j] = minf(fs[j], 1.0) * eff * rt
		var off := slot * nn
		var rn: PackedInt32Array = r[2]
		var rs: PackedInt32Array = r[3]
		var rw: PackedFloat32Array = r[4]
		for m in rn.size():
			var v := amount[rs[m]] * rw[m]
			if v <= 0.0:
				continue
			for ci in _node_cells[rn[m]]:
				if v > _cov[off + ci]:
					_cov[off + ci] = v
	net_cov_us = Time.get_ticks_usec() - t0
	_prof_add("effets: accès par le réseau", net_cov_us)


func _fx_bus_cover() -> void:
	if _fleet:
		var bf := minf(_budget_f(S_BUS), 1.0)
		var dlv := 1   # un dépôt agrandi fait rouler plus de bus : arrêts mieux desservis
		for b in _bld.values():
			if int(b.kind) == S_BUS:
				dlv = maxi(dlv, _svc_lv(b))
		var sr := 5 + dlv
		for s_idx in _fleet.served_stops():
			@warning_ignore("integer_division")
			_stamp(7, s_idx % N, s_idx / N, sr, bf * (0.85 + 0.15 * dlv))


func _fx_networks() -> void:
	# 2. Réseaux : électricité et eau circulent par les routes connectées.
	var comp := _road_components()
	var pcap := {}
	var wcap := {}
	var gcap := {}
	var scap := {}
	_power_cap = 0
	_water_cap = 0
	_waste_cap = 0
	_sewage_cap = 0
	var gi = _institutions
	for bid in _bld.keys():
		var b: Dictionary = _bld[bid]
		if b.road < 0 or _road[b.road] == 0:
			b.road = _frontage_road(b)
		var k := int(b.kind)
		if gi and gi.in_outage(int(bid)):
			continue   # I-05-05 : installation en panne, sa capacité manque à la composante
		if in_works(b):
			continue   # I-08-01 : centrale ou château d'eau en chantier : pas encore de capacité
		if (k == S_POWER or k == S_WATER) and b.road >= 0:
			var c: int = comp[b.road]
			var cap := int((POWER_CAP if k == S_POWER else WATER_CAP) * SVC_LV_CAP[_svc_lv(b)] * _budget_f(k))
			if k == S_POWER:
				pcap[c] = pcap.get(c, 0) + cap
				_power_cap += cap
			else:
				cap = int(cap * (_climate.water_factor() if _climate else 1.0))   # I-07-06 : sécheresse
				wcap[c] = wcap.get(c, 0) + cap
				_water_cap += cap
		elif (k == S_DUMP or k == S_INCIN or k == S_SEWAGE) and b.road >= 0 and float(b.get("build", 0.0)) <= 0.0:
			# Phase 5 : déchets et eaux usées, même règle que l'eau (capacité par réseau routier).
			var c2: int = comp[b.road]
			var lvf: float = SVC_LV_CAP[_svc_lv(b)] if SVC_LV_NAMES.has(k) else 1.0
			if k == S_SEWAGE:
				var sc := int(SEWAGE_CAP * lvf * _budget_f(k))
				scap[c2] = scap.get(c2, 0) + sc
				_sewage_cap += sc
			else:
				var gc := int(int(WASTE_CAP[k]) * lvf * _budget_f(k))
				gcap[c2] = gcap.get(c2, 0) + gc
				_waste_cap += gc
	if not _pl_part.is_empty():
		_pl_reseau_import(comp, pcap, wcap)
	_fx_lighting(comp, pcap)
	_power_use = 0
	_water_use = 0
	_waste_use = 0
	_sewage_use = 0
	var penal := _net_penalties()
	var pf: float = _climate.power_factor() if _climate else 1.0
	var p_carry := 0.0   # report des fractions : la demande totale suit pf sans arrondi par bâtiment
	# I-05-05 (05_04 §C.7) : priorité de desserte. Services publics (toujours servis), puis
	# logements, puis entreprises ; à rang égal, les plus anciens bâtiments d'abord.
	var ids := []
	for id in _bld.keys():
		ids.append([0 if int(_bld[id].kind) == Z_RES else 1, int(id)])
	ids.sort()
	for e in ids:
		var id: int = e[1]
		var b: Dictionary = _bld[id]
		var k := int(b.kind)
		if k >= S_POWER:
			b.power = true
			b.water = true
			b.waste = true
			b.sewer = true
			continue
		if float(b.get("build", 0.0)) > 0.0 and not bool(b.get("reno", false)):
			# Chantier : pas encore raccordé, ne consomme rien (et ne compte pas comme
			# privé de réseau).
			b.power = true
			b.water = true
			b.waste = true
			b.sewer = true
			continue
		var cells: int = b.w * b.d
		var need: int = cells * 6 if k == Z_IND else (cells if k == Z_AGRI else b.floors * cells * (1 if k == Z_RES else 2))
		var c: int = comp[b.road] if b.road >= 0 else -1
		var exact: float = need * pf + p_carry   # I-07-06 : demande d'électricité en canicule
		var pneed: int = int(floor(exact + 1e-6))
		p_carry = exact - pneed
		b.power = c >= 0 and pcap.get(c, 0) >= pneed
		b.water = c >= 0 and wcap.get(c, 0) >= need
		if b.power:
			pcap[c] -= pneed
			_power_use += pneed
		if b.water:
			wcap[c] -= need
			_water_use += need
		b.waste = c >= 0 and gcap.get(c, 0) >= need
		b.sewer = c >= 0 and scap.get(c, 0) >= need
		if b.waste:
			gcap[c] -= need
			_waste_use += need
		if b.sewer:
			scap[c] -= need
			_sewage_use += need
		if penal and (not b.waste or not b.sewer):
			# Ordures non ramassées, eaux usées rejetées : nuisance autour du bâtiment.
			@warning_ignore("integer_division")
			_stamp(0, b.x + (b.w - 1) * 0.5, b.z + (b.d - 1) * 0.5, 1, (0.0 if b.waste else 0.12) + (0.0 if b.sewer else 0.1))
	if not _pl_part.is_empty():
		# Unités importées consommées : ce qui manque du reste du réseau principal.
		var main := _pl_main
		_pl_used_pw = clampi(_pl_imp_pw - int(pcap.get(main, 0)), 0, _pl_imp_pw) if main >= 0 else 0
		_pl_used_wa = clampi(_pl_imp_wa - int(wcap.get(main, 0)), 0, _pl_imp_wa) if main >= 0 else 0



# --- Planète, étape 6 : échanges avec les villes reliées ------------------------------------

const PlaneteEchanges = preload("res://bench/planete/planete_echanges.gd")


## Capacité libre des villes reliées ajoutée au réseau principal (la composante routière la
## plus étendue) : c'est par là qu'arrive la route qui les relie.
func _pl_reseau_import(comp: PackedInt32Array, pcap: Dictionary, wcap: Dictionary) -> void:
	var nb := {}
	for i in comp.size():
		var c := comp[i]
		if c >= 0:
			nb[c] = int(nb.get(c, 0)) + 1
	var main := -1
	var best := 0
	for c in nb.keys():
		if int(nb[c]) > best or (int(nb[c]) == best and int(c) < main):
			best = int(nb[c])
			main = int(c)
	_pl_main = main
	_pl_imp_pw = 0
	_pl_imp_wa = 0
	if main < 0:
		return
	for o in _pl_part:
		_pl_imp_pw += int(o.elec)
		_pl_imp_wa += int(o.eau)
	pcap[main] = int(pcap.get(main, 0)) + _pl_imp_pw
	wcap[main] = int(wcap.get(main, 0)) + _pl_imp_wa
	_power_cap += _pl_imp_pw
	_water_cap += _pl_imp_wa


## Un ménage quitte la ville (citizens.leave_city) : une part va vers une ville reliée qui a
## des emplois libres (arrivée à sa prochaine ouverture).
func planete_depart(motif: String) -> void:
	if _pl_part.is_empty() or not motif in PlaneteEchanges.MOTIFS_MIGR:
		return
	_pl_migr_acc += PlaneteEchanges.PART_MIGR
	if _pl_migr_acc < 1.0:
		return
	_pl_migr_acc -= 1.0
	var k := PlaneteEchanges.accueil(_pl_part, _pl_migr)
	if k != "":
		_pl_migr[k] = int(_pl_migr.get(k, 0)) + 1


## Ce que la ville offre aux villes reliées (son résumé d'échanges, figé en la quittant).
func pl_resume_echanges() -> Dictionary:
	var own_pw := _power_cap - _pl_imp_pw
	var own_wa := _water_cap - _pl_imp_wa
	return {"biens": maxi(0, _goods - _goods_need), "nourriture": maxf(0.0, float(_food) - float(_pop) * 0.5 - float(_raw_need)),
		"elec": maxi(0, own_pw - (_power_use - _pl_used_pw)), "eau": maxi(0, own_wa - (_water_use - _pl_used_wa)),
		"emplois": snappedf(maxf(0.0, float(_jobs) * _vacancy), 0.1)}


## Remet à zéro les échanges ; puis, pour une ville de planète, lit ses villes reliées.
func _pl_charger() -> void:
	_pl_part = []
	_pl_credits = {}
	_pl_migr = {}
	_pl_migr_acc = 0.0
	_pl_imp_pw = 0
	_pl_imp_wa = 0
	_pl_used_pw = 0
	_pl_used_wa = 0
	_trade_villes = 0.0
	_pl_flux = {}
	_pl_main = -1
	if _map_type != MAP_PLANETE or _planete.is_empty():
		return
	var pl := _planete
	var fiche := PlaneteRegistreL.lire(int(pl.graine), int(pl.niveau))
	_pl_part = PlaneteEchanges.offres(fiche, PlaneteRegistreL.cle(int(pl.face), int(pl.x), int(pl.y)))


const PlaneteRegistreL = preload("res://bench/planete/planete_registre.gd")


## I-07-05 : champ d'air persistant et calques de bruit (environment.gd), après toutes les sources.
func _fx_air() -> void:
	if _environ:
		_environ.air_pass()
	elif _air_src.size() == _pollution.size():
		_pollution = _air_src.duplicate()


## Phase 5 : le manque de collecte ou d'épuration n'est pénalisé qu'après le délai de grâce
## (NET_GRACE_DAYS jours pour une nouvelle ville ou une sauvegarde d'avant la version 10).
func _net_penalties() -> bool:
	return _day_index() >= _net_grace


func net_grace_left() -> int:
	return maxi(0, _net_grace - _day_index())


func _day_index() -> int:
	return int(floor(float(_time) / DAY_LENGTH))


## Phase 4 : une rue est éclairée la nuit si son réseau routier a une centrale ; le budget
## « Éclairage public » règle l'intensité (0,5 à 1,5). Les lampadaires sont redessinés quand
## l'ensemble des rues allumées change.
func _fx_lighting(comp: PackedInt32Array, pcap: Dictionary) -> void:
	if _lit.size() != N * N:
		_lit.resize(N * N)
	var lvl := _budget_f(B_LIGHT)
	var roads := 0
	var on := 0
	var powered_c := {}
	for c in pcap.keys():
		if int(pcap[c]) > 0:
			powered_c[c] = true
	var h := int(lvl * 1000.0)
	for idx in N * N:
		if _road[idx] == 0:
			_lit[idx] = 0.0
			continue
		roads += 1
		if powered_c.has(comp[idx]):
			_lit[idx] = lvl
			on += 1
			h = (h * 31 + idx + 1) & 0x3FFFFFFF
		else:
			_lit[idx] = 0.0
	_lit_share = float(on) / float(roads) if roads > 0 else 1.0
	# Éclairage de chaque case : le meilleur des routes voisines (1 case : plein, 2 cases :
	# 80 %). Recalculé seulement quand les rues allumées ou le budget changent.
	if h != _light_hash or _cell_light.size() != N * N:
		_light_hash = h
		_cell_light.resize(N * N)
		_cell_light.fill(0.0)
		var ox := PackedInt32Array([1, 0, -1, 0, 2, 0, -2, 0])
		var oz := PackedInt32Array([0, 1, 0, -1, 0, 2, 0, -2])
		var lv2 := lvl * 0.8
		for idx in N * N:
			if _lit[idx] <= 0.0:
				continue
			var x := idx % N
			@warning_ignore("integer_division")
			var z := idx / N
			if lvl > _cell_light[idx]:
				_cell_light[idx] = lvl
			for d in 8:
				var nx := x + ox[d]
				var nz := z + oz[d]
				if nx < 0 or nx >= N or nz < 0 or nz >= N:
					continue
				var v := lvl if d < 4 else lv2
				var j := nz * N + nx
				if v > _cell_light[j]:
					_cell_light[j] = v
	if _road_root and _lit_signature() != _lit_sig:
		_build_road_decor()


## Éclairage d'une case la nuit (0 : rue sans courant ; calculé avec les réseaux).
func _light_at(i: int) -> float:
	if _cell_light.size() != N * N:
		return 1.0
	return _cell_light[i]


@warning_ignore("integer_division")
func _quarter(i: int) -> int:
	return ((i / N) / Q_SIZE) * (N / Q_SIZE) + (i % N) / Q_SIZE


## Nom d'un quartier : colonne (A à H) et rangée (1 à 8), comme sur un plan.
func _quarter_name(q: int) -> String:
	@warning_ignore("integer_division")
	var qn := N / Q_SIZE
	@warning_ignore("integer_division")
	return "%s%d" % [char(65 + q % qn), q / qn + 1]


## Chômage moyen de chaque quartier (logements pondérés par leurs habitants).
func _fx_quarter_unemp() -> void:
	var qn := _q_unemp.size()
	var num := PackedFloat32Array()
	var den := PackedFloat32Array()
	num.resize(qn)
	den.resize(qn)
	num.fill(0.0)
	den.fill(0.0)
	if _citizens:
		for id in _bld.keys():
			var b: Dictionary = _bld[id]
			if int(b.kind) != Z_RES:
				continue
			var w := float(_citizens.home_count(id))
			if w <= 0.0:
				continue
			var q := _quarter(int(b.z) * N + int(b.x))
			num[q] += w * _citizens.home_unemployment(id)
			den[q] += w
	for q in qn:
		_q_unemp[q] = num[q] / den[q] if den[q] > 0.0 else _unemployment


func _fx_land() -> void:
	# 3. Valeur foncière par case.
	var nn := N * N
	for i in nn:
		_land_use[i] = clampf(0.3 + 0.2 * _cov[i] + 0.2 * _cov[nn + i] + 0.1 * _cov[2 * nn + i] + 0.1 * _cov[3 * nn + i] + 0.3 * _cov[4 * nn + i]
			- 0.6 * minf(_pollution[i], 1.0) - 0.2 * minf(_noise[i], 1.0), 0.0, 1.0)

	# 4. Criminalité (là où il y a des bâtiments) : la police la fait reculer, les
	# quartiers dégradés l'attirent. Elle pèse ensuite sur la valeur foncière.
	var crime_sum := 0.0
	var crime_n := 0
	if _q_unemp.size() != _q_relief.size() or _q_unemp.is_empty():
		@warning_ignore("integer_division")
		var qn := (N / Q_SIZE) * (N / Q_SIZE)
		_q_unemp.resize(qn)
		_q_crime.resize(qn)
		_q_relief.resize(qn)
		_q_relief.fill(0.0)
	_fx_quarter_unemp()
	var q_sum := PackedFloat32Array()
	var q_n := PackedFloat32Array()
	q_sum.resize(_q_crime.size())
	q_n.resize(_q_crime.size())
	q_sum.fill(0.0)
	q_n.fill(0.0)
	for i in nn:
		_land_use[i] = clampf(_land_use[i] + 0.1 * _cov[5 * nn + i], 0.0, 1.0)  # desserte en bus
		if _lot[i] < 0:
			_crime[i] = 0.0
			continue
		# Phase 4 : chômage de l'immeuble et du quartier, éclairage des rues voisines, police,
		# interpellations récentes.
		var q := _quarter(i)
		var lu: float = _q_unemp[q]
		if _citizens and _bld.has(_lot[i]) and int(_bld[_lot[i]].kind) == Z_RES:
			lu = 0.5 * _citizens.home_unemployment(_lot[i]) + 0.5 * lu
		var light := _light_at(i)
		var dark := clampf(1.0 - light, 0.0, 1.0)
		var c := clampf(0.42 - 0.6 * _cov[2 * nn + i] + 0.35 * (1.0 - _land_use[i]) + 0.35 * lu + 0.25 * _misery[i]
			+ 0.25 * dark - 0.08 * maxf(light - 1.0, 0.0) - _q_relief[q], 0.0, 1.0)
		if _policies and _policies.has_any("mediateurs"):
			c *= _policies.factor("crime", q)   # I-08-02 : médiateurs de quartier (− 15 %)
		_crime[i] = c
		q_sum[q] += c
		q_n[q] += 1.0
		_land_use[i] = clampf(_land_use[i] - 0.2 * c, 0.0, 1.0)
		crime_sum += c
		crime_n += 1
	_crime_avg = crime_sum / crime_n if crime_n > 0 else 0.0
	for q in _q_crime.size():
		_q_crime[q] = q_sum[q] / q_n[q] if q_n[q] > 0.0 else 0.0
	_apply_land()


## I-04-03 (05_03 §C.9) : valeur foncière = valeur d'usage × facteur de tension du quartier.
func _apply_land() -> void:
	var nn := N * N
	if _land_use.size() != nn:
		_land_use.resize(nn)
	@warning_ignore("integer_division")
	var qn := (N / Q_SIZE) * (N / Q_SIZE)
	if _land_m.size() != qn:
		_land_m.resize(qn)
		_land_m.fill(1.0)
	for i in nn:
		_land[i] = clampf(_land_use[i] * _land_m[_quarter(i)], 0.0, 1.0)


## I-04-03 (05_03 §C.9, D-111 A) : une fois par jour (citizens.on_day, avant les recherches) :
## le facteur de chaque quartier se déplace d'au plus 2 % vers 0,85 + 0,15 × tension. Sans
## demande (tension 0), il descend jusqu'à 0,85 : pas de hausse sans demande.
func land_day(tension: PackedFloat32Array) -> void:
	@warning_ignore("integer_division")
	var qn := (N / Q_SIZE) * (N / Q_SIZE)
	if _land_m.size() != qn:
		_land_m.resize(qn)
		_land_m.fill(1.0)
	for q in mini(qn, tension.size()):
		var cible := 0.85 + 0.15 * float(tension[q])
		var m := float(_land_m[q])
		_land_m[q] = clampf(cible, m * (1.0 - LAND_STEP), m * (1.0 + LAND_STEP))
	_apply_land()



func _fx_trips() -> void:
	# 4 bis. Trajets domicile-travail et clientèle des commerces.
	_compute_commutes()
	_com_cust = _commerce_customers()



func _fx_sat() -> void:
	var nn := N * N
	# 5. Satisfaction (et maladie pour les habitants) de chaque bâtiment.
	var sick_sum := 0.0
	var sick_n := 0
	if _satisf:
		_satisf.begin_pass()
	for bid in _bld:
		var b: Dictionary = _bld[bid]
		var k := int(b.kind)
		if k >= S_POWER:
			continue
		var i: int = b.z * N + b.x
		var pol := minf(_pollution[i], 1.0)
		var noi := minf(_noise[i], 1.0)
		var cr := _crime[i]
		var sat := 0.0
		if k == Z_RES:
			var unsan := 0.0   # phase 5 : ordures et eaux usées (après le délai de grâce)
			if _net_penalties():
				unsan = (0.0 if bool(b.get("waste", true)) else 0.1) + (0.0 if bool(b.get("sewer", true)) else 0.12)
			var sick := clampf(0.3 - 0.35 * _cov[i] + 0.6 * pol + unsan, 0.0, 1.0)
			b.sick = sick
			b.pol = pol       # I-05-03 : termes du besoin de soins des habitants (05_04 §C.4)
			b.unsan = unsan
			sick_sum += sick
			sick_n += 1
			# Exigences qui montent avec la taille de la ville : un hameau se contente de peu,
			# une métropole sans services se vide.
			# Réglage du propriétaire (4 déc. 2026, options A + B) : exigence progressive jusqu'à
			# EXPECT_POP habitants, et couverture comptée pleine jusqu'à mi-rayon (_cov_sat).
			var expect := clampf(_pop / EXPECT_POP, 0.0, 1.0)
			# Trajets longs, chômage du quartier et campements voisins pèsent sur le moral.
			var lu: float = _citizens.home_unemployment(_lot[i]) if _citizens else _unemployment
			b.unemp = lu
			# I-07-01 (05_06 §C.7) : mêmes termes qu'avant, regroupés en dimensions (somme inchangée).
			var t_sec := -0.3 * cr + 0.08 * _cov_sat(_cov[2 * nn + i]) + 0.08 * _cov_sat(_cov[3 * nn + i]) - (0.3 if int(b.get("fire", 0)) > 0 else 0.0)
			var t_emp := -0.45 * lu - 0.25 * smoothstep(15.0, 45.0, float(b.get("commute", 0.0)))
			var t_env := -0.4 * pol - 0.15 * noi - 0.2 * minf(_misery[i], 1.0) + 0.15 * _cov_sat(_cov[4 * nn + i])
			if _net_penalties():
				t_env -= (0.0 if bool(b.get("waste", true)) else 0.15) + (0.0 if bool(b.get("sewer", true)) else 0.15)
			var t_svc := -0.2 * sick + 0.12 * _cov_sat(_cov[i]) + 0.12 * _cov_sat(_cov[nn + i]) + 0.1 * _cov_sat(_cov[5 * nn + i]) \
				- (0.0 if b.power else 0.35) - (0.0 if b.water else 0.3)
			var old := 0.64 + _mood - 0.2 * expect + t_sec + t_emp + t_env + t_svc
			b.sat = clampf(_satisf.combine(b, int(bid), [t_sec, t_emp, t_env, t_svc], old) if _satisf else old, 0.0, 1.0)
			continue
		else:
			sat = 0.6 + 0.1 * _cov[2 * nn + i] + 0.1 * _cov[3 * nn + i] - 0.1 * noi - 0.15 * cr
			sat -= 0.25 * _vacancy   # postes vacants : l'activité tourne au ralenti
			sat -= 0.15 * float(b.get("pfail", 0.0))   # clients et salariés sans place de stationnement
			if k == Z_COM:
				var cust: float = _com_cust.get(_lot[i], 0.0)
				b.customers = cust
				sat += 0.3 * (clampf(cust, 0.0, 1.2) - 0.6)
		if not b.power and k != Z_AGRI:
			sat -= 0.35
		if not b.water:
			sat -= 0.3
		if _net_penalties():
			if not bool(b.get("waste", true)):
				sat -= 0.15
			if not bool(b.get("sewer", true)):
				sat -= 0.15
		if int(b.get("fire", 0)) > 0:
			sat -= 0.3
		b.sat = clampf(sat, 0.0, 1.0)
	_sick_avg = sick_sum / sick_n if sick_n > 0 else 0.0
	if _satisf:
		_satisf.end_pass()


## Couverture ressentie par les habitants : pleine jusqu'à mi-rayon, puis décroissante
## (la couverture brute, 1 − d/(r+1), reste utilisée pour la santé, les incendies et les vues).
func _cov_sat(v: float) -> float:
	return minf(1.0, 2.0 * v)


## Bonus de moral des 6 services pour la case i (au plus +0,65).
func _cov_bonus(i: int, nn: int) -> float:
	return 0.12 * _cov_sat(_cov[i]) + 0.12 * _cov_sat(_cov[nn + i]) + 0.08 * _cov_sat(_cov[2 * nn + i]) \
		+ 0.08 * _cov_sat(_cov[3 * nn + i]) + 0.15 * _cov_sat(_cov[4 * nn + i]) + 0.1 * _cov_sat(_cov[5 * nn + i])


## Habitants (logements × taux d'occupation) dans un rayon de cases.
func _residents_near(cx: float, cz: float, radius: int) -> float:
	# Somme sur un carré grâce à la table cumulée (× π/4 pour approcher le disque).
	return _sat_sum(_res_table, cx, cz, radius) * 0.785 * _pop / maxf(1.0, float(_housing))


## Tables cumulées (« summed-area tables ») : logements et surface commerciale par case.
## Une somme sur n'importe quel rectangle coûte 4 lectures au lieu d'un parcours de tous
## les bâtiments (gros gain quand la ville grandit).
func _build_tables() -> void:
	var W := N + 1
	_res_table.resize(W * W)
	_res_table.fill(0.0)
	_shop_table.resize(W * W)
	_shop_table.fill(0.0)
	var res := PackedFloat32Array()
	res.resize(N * N)
	var shop := PackedFloat32Array()
	shop.resize(N * N)
	for b in _bld.values():
		var k := int(b.kind)
		if is_abandoned(b) or float(b.get("build", 0.0)) > 0.0:
			continue
		@warning_ignore("integer_division")
		var i: int = int(b.z + (b.d - 1) / 2) * N + int(b.x + (b.w - 1) / 2)
		if k == Z_RES:
			res[i] += b.floors * b.w * b.d * 6
		elif k == Z_COM:
			shop[i] += b.floors * b.w * b.d
	for z in N:
		var row_r := 0.0
		var row_s := 0.0
		for x in N:
			row_r += res[z * N + x]
			row_s += shop[z * N + x]
			_res_table[(z + 1) * W + x + 1] = _res_table[z * W + x + 1] + row_r
			_shop_table[(z + 1) * W + x + 1] = _shop_table[z * W + x + 1] + row_s


func _sat_sum(t: PackedFloat32Array, cx: float, cz: float, r: int) -> float:
	if t.is_empty():
		return 0.0
	var W := N + 1
	var x0 := clampi(int(cx) - r, 0, N)
	var x1 := clampi(int(cx + 0.5) + r + 1, 0, N)
	var z0 := clampi(int(cz) - r, 0, N)
	var z1 := clampi(int(cz + 0.5) + r + 1, 0, N)
	return t[z1 * W + x1] - t[z0 * W + x1] - t[z1 * W + x0] + t[z0 * W + x0]


## Temps de trajet de chaque logement vers l'emploi le plus proche, par la route
## (parcours en largeur depuis toutes les entrées de lieux de travail), à la vitesse
## moyenne du trafic. Les bus raccourcissent un peu le trajet.
func _compute_commutes() -> void:
	var dist := PackedInt32Array()
	dist.resize(N * N)
	dist.fill(-1)
	var q := PackedInt32Array()
	for b in _bld.values():
		var k := int(b.kind)
		if (k == Z_COM or k == Z_OFF or k == Z_IND or k == Z_AGRI) and b.road >= 0 and _road[b.road] != 0 and dist[b.road] < 0:
			dist[b.road] = 0
			q.append(b.road)
	var head := 0
	while head < q.size():
		var i := q[head]
		head += 1
		var x := i % N
		for nb in [i + 1 if x + 1 < N else -1, i - 1 if x > 0 else -1, i + N, i - N]:
			if nb >= 0 and nb < N * N and dist[nb] < 0 and _road[nb] != 0:
				dist[nb] = dist[i] + 1
				q.append(nb)
	var speed := 10.0
	# I-02-04b (D-39 A) : pendant les effets du chargement, le trafic roule encore sur le réseau
	# de la ville d'avant (le nouveau n'est appliqué qu'à l'image suivante) : vitesse par défaut.
	if _sim and _sim.vehicle_count() > 20 and not _fx_loading:
		speed = clampf(_sim.stat_avg_speed, 2.0, 25.0)
	var sum := 0.0
	var n := 0
	var nn := N * N
	var hc: Dictionary = _citizens.home_commute if _citizens else {}
	for id in _bld.keys():
		var b: Dictionary = _bld[id]
		if int(b.kind) != Z_RES:
			continue
		var minutes := 60.0
		if hc.has(id):
			# Phase 3a : durée réelle des trajets de ses habitants vers leur employeur ou école.
			minutes = float(hc[id])
		elif b.road >= 0 and _road[b.road] != 0 and dist[b.road] >= 0:
			# 5 min de marche et de stationnement + trajet ; distances ×8 (la carte est une
			# ville en réduction).
			minutes = 5.0 + dist[b.road] * CELL * 8.0 / speed / 60.0
			minutes *= 1.0 - 0.2 * _cov[5 * nn + b.z * N + b.x]
		b.commute = minutes
		sum += minutes
		n += 1
	_commute_avg = sum / n if n > 0 else 0.0


## Clientèle des commerces : habitants à moins de 10 cases, partagés entre les commerces
## voisins, rapportés au besoin du magasin (1 = juste assez de clients).
func _commerce_customers() -> Dictionary:
	var out := {}
	var shops := []
	for b in _bld.values():
		if int(b.kind) == Z_COM and not is_abandoned(b):
			shops.append(b)
	for s in shops:
		var sx: float = s.x + (s.w - 1) * 0.5
		var sz: float = s.z + (s.d - 1) * 0.5
		var rivals := _sat_sum(_shop_table, sx, sz, 10) * 0.785
		var need: float = s.floors * s.w * s.d * 30.0
		var share: float = float(s.floors * s.w * s.d) / maxf(1.0, rivals)
		out[_lot[int(s.z) * N + int(s.x)]] = _residents_near(sx, sz, 10) * share / need
	return out


## Carte de couverture d'un type de bâtiment : 0 santé, 1 école, 2 police, 3 pompiers,
## 4 agrément (parcs, places, monuments) ; -1 si aucune.
func _cov_slot(kind: int) -> int:
	if kind >= S_HEALTH and kind <= S_FIRE:
		return kind - S_HEALTH
	if kind in LEISURE:
		return 4
	if kind == S_BUS:
		return 5
	return -1


## Ajoute une contribution en disque autour d'une case. target : 0 = pollution (somme),
## 1 = bruit (somme), 2+ = couverture d'un service (maximum). Écrit directement dans les
## tableaux membres.
func _stamp(target: int, cx: float, cz: float, radius: int, amount: float) -> void:
	var x0 := maxi(0, int(cx) - radius)
	var x1 := mini(N - 1, int(cx + 0.5) + radius)
	var z0 := maxi(0, int(cz) - radius)
	var z1 := mini(N - 1, int(cz + 0.5) + radius)
	var r2 := float(radius * radius)
	var inv := 1.0 / (radius + 1.0)
	var off := (target - 2) * N * N
	for z in range(z0, z1 + 1):
		var dz := z - cz
		var row := z * N
		for x in range(x0, x1 + 1):
			var dx := x - cx
			var d2 := dx * dx + dz * dz
			if d2 > r2:
				continue
			var v := amount * (1.0 - sqrt(d2) * inv)
			var i := row + x
			if target == 0:
				_air_src[i] += v   # I-07-05 : source ; le champ persistant est calculé par _env
			elif target == 1:
				_noise[i] += v
			else:
				var j := off + i
				if v > _cov[j]:
					_cov[j] = v


# --- Vues thématiques ------------------------------------------------------------------

func _grad(v: float) -> Color:
	v = clampf(v, 0.0, 1.0)
	var c := Color(1.0, 0.2, 0.15).lerp(Color(1.0, 0.9, 0.2), minf(v * 2.0, 1.0))
	if v > 0.5:
		c = Color(1.0, 0.9, 0.2).lerp(Color(0.2, 0.9, 0.3), (v - 0.5) * 2.0)
	c.a = 0.5
	return c


func _update_view() -> void:
	var cells: Array[Vector2i] = []
	var cols: Array[Color] = []
	var nn := N * N
	if _view == 1 or _view == 2 or _view == 6 or _view == 10 or _view == 12 or _view == 13:
		# Par bâtiment : électricité, eau ou satisfaction.
		for b in _bld.values():
			if int(b.kind) >= S_POWER:
				continue
			var col: Color
			if _view == 1:
				col = Color(0.2, 0.9, 0.3, 0.5) if b.power else Color(1.0, 0.2, 0.15, 0.6)
			elif _view == 2:
				col = Color(0.2, 0.6, 1.0, 0.5) if b.water else Color(1.0, 0.2, 0.15, 0.6)
			elif _view == 10:
				if int(b.kind) != Z_RES:
					continue
				col = _grad(1.0 - float(b.get("unemp", 0.0)) * 2.5)
			elif _view == 12:   # phase 5 : collecte des déchets
				col = Color(0.35, 0.8, 0.35, 0.5) if bool(b.get("waste", true)) else Color(0.75, 0.45, 0.1, 0.65)
			elif _view == 13:   # phase 5 : eaux usées
				col = Color(0.3, 0.75, 0.85, 0.5) if bool(b.get("sewer", true)) else Color(0.55, 0.4, 0.2, 0.65)
			else:
				col = _grad(b.sat)
			for z in range(b.z, b.z + b.d):
				for x in range(b.x, b.x + b.w):
					cells.append(Vector2i(x, z))
					cols.append(col)
	elif _view == 11:
		# Phase 4 : éclairage public (rues allumées la nuit selon le courant et le budget).
		for i in nn:
			if _road[i] == 0:
				continue
			var lv := _lit[i] if _lit.size() == nn else 1.0
			@warning_ignore("integer_division")
			cells.append(Vector2i(i % N, i / N))
			cols.append(Color(1.0, 0.85, 0.35, 0.25 + 0.4 * minf(lv, 1.5) / 1.5) if lv > 0.0 else Color(0.15, 0.15, 0.3, 0.75))
	elif _view >= 3:
		for i in nn:
			if _road[i] != 0:
				continue
			var v := 0.0
			var col: Color
			match _view:
				3:
					v = (_cov[i] + _cov[nn + i] + _cov[2 * nn + i] + _cov[3 * nn + i]) * 0.25
					if v < 0.02:
						continue
					col = Color(0.3, 0.6, 1.0, 0.15 + v * 0.55)
				4:
					v = minf(_pollution[i], 1.0)
					if v < 0.03:
						continue
					col = Color(0.55, 0.35, 0.1, 0.2 + v * 0.55)
				14:   # I-07-05 : bruit de nuit
					v = minf(_environ.noise_night[i], 1.0) if _environ else 0.0
					if v < 0.03:
						continue
					col = Color(0.45, 0.3, 0.85, 0.2 + v * 0.55)
				15:   # I-07-05 : sols pollués
					v = minf(_environ.soil[i], 1.0) if _environ else 0.0
					if v < 0.02:
						continue
					col = Color(0.5, 0.42, 0.2, 0.2 + v * 0.6)
				16:   # I-07-06 : îlot de chaleur (°C)
					v = _environ.heat_dt[i] if _environ else 0.0
					if absf(v) < 0.3:
						continue
					col = Color(1.0, 0.35, 0.15, 0.15 + minf(v, 2.0) * 0.3) if v > 0.0 else Color(0.2, 0.6, 1.0, 0.15 + minf(-v, 2.0) * 0.25)
				17:   # I-07-06 : risque d'inondation (rouge : inondée à la prochaine forte pluie)
					v = _environ.flood_risk[i] if _environ else 0.0
					if v < 0.05:
						continue
					col = Color(0.9, 0.2, 0.2, 0.35 + 0.4 * v) if v > _environ.FLOOD_TH else Color(0.2, 0.45, 0.95, 0.15 + 0.6 * v)
				5:
					if _zone[i] == 0 and _lot[i] < 0:
						continue
					col = _grad(_land[i])
				7:
					if _lot[i] < 0:
						continue
					col = _grad(1.0 - _crime[i])
				8:
					v = _cov[nn + i]
					if v < 0.02:
						continue
					col = Color(0.95, 0.85, 0.3, 0.15 + v * 0.55)
				9:
					v = _cov[5 * nn + i]
					if v < 0.02:
						continue
					col = Color(0.95, 0.7, 0.1, 0.15 + v * 0.55)
				_:
					continue
			@warning_ignore("integer_division")
			cells.append(Vector2i(i % N, i / N))
			cols.append(col)
	_fill_plain(_view_mmi, cells, cols, 0.3)
	_zone_mmi.visible = _view == 0


## Conseils : les problèmes les plus importants, avec un endroit où regarder.
func _advice() -> Array:
	var out := []
	var no_power := []
	var no_water := []
	var fires := []
	var saturated := []
	for b in _bld.values():
		var k := int(b.kind)
		var pos := _cell_pos(b.x + (b.w - 1) * 0.5, b.z + (b.d - 1) * 0.5)
		if int(b.get("fire", 0)) > 0:
			fires.append(pos)
		if k < S_POWER and float(b.get("build", 0.0)) <= 0.0 and not is_abandoned(b):
			if not b.power and k != Z_AGRI:
				no_power.append(pos)
			if not b.water:
				no_water.append(pos)
		if float(b.get("load", 0.0)) > 1.0:
			saturated.append([pos, SVC[k].name])
	if not fires.is_empty():
		out.append(["%d incendie(s) en cours : construisez une caserne de pompiers à proximité." % fires.size(), fires[0]])
	if _last_net < 0.0 and _money < -_last_net * 4.0:
		out.append(["Budget en déficit (%s €/mois) : empruntez, montez un peu les impôts ou réduisez les budgets." % _fmt(int(_last_net)), null])
	if not no_power.is_empty():
		out.append(["%d bâtiment(s) sans électricité : centrale reliée à leur route, ou capacité insuffisante." % no_power.size(), no_power[0]])
	if not no_water.is_empty():
		out.append(["%d bâtiment(s) sans eau : château d'eau relié à leur route." % no_water.size(), no_water[0]])
	var no_g := []
	var no_s := []
	for b in _bld.values():
		if int(b.kind) < S_POWER and float(b.get("build", 0.0)) <= 0.0:
			if not bool(b.get("waste", true)):
				no_g.append(_cell_pos(b.x, b.z))
			if not bool(b.get("sewer", true)):
				no_s.append(_cell_pos(b.x, b.z))
	var gl := net_grace_left()
	var gtxt := (" (pénalités dans %d jours)" % gl) if gl > 0 else ""
	if not no_g.is_empty():
		out.append(["%d bâtiment(s) sans collecte des déchets : une décharge reliée à leur route%s." % [no_g.size(), gtxt], no_g[0]])
	if not no_s.is_empty():
		out.append(["%d bâtiment(s) sans traitement des eaux usées : une station d'épuration reliée à leur route%s." % [no_s.size(), gtxt], no_s[0]])
	for e in saturated:
		out.append(["Service saturé (%s) : construisez-en un second ou augmentez son budget." % e[1], e[0]])
	if _unemployment > 0.15 and _pop > 50:
		out.append(["Chômage %d %% : zonez commerces, bureaux ou industrie près des logements." % int(_unemployment * 100.0), null])
	if _street > 10:
		out.append(["%d personnes à la rue : emplois et foyers d'hébergement." % _street, _camps[0] if not _camps.is_empty() else null])
	if _sim and _sim.vehicle_count() > 100 and _sim.stat_stopped > 0.35:
		out.append(["Bouchons (%d %% à l'arrêt) : avenues, routes de délestage, lignes de bus." % int(_sim.stat_stopped * 100.0), null])
	var best_z := 0
	for z in range(1, 6):
		if _demand[z] > 0.6 and (best_z == 0 or _demand[z] > _demand[best_z]):
			best_z = z
	if best_z > 0:
		var free := 0
		for i in N * N:
			free += int(_zone[i] == best_z and _lot[i] < 0)
		if free < 4:
			out.append(["Forte demande « %s » : zonez de nouvelles cases le long des routes." % TOOL_NAMES[Tool.RES + best_z - 1], null])
	if _commute_avg > 30.0:
		out.append(["Trajets longs (%d min) : rapprochez emplois et logements, ajoutez des bus." % int(_commute_avg), null])
	if out.is_empty():
		out.append(["Tout va bien. Agrandissez la ville !", null])
	return out


func _look_at_pos(p: Vector3) -> void:
	_goal_target = Vector3(p.x, 0, p.z)
	_goal_dist = minf(_goal_dist, 160.0)


# --- Fonctions redéfinies plus loin dans la chaîne (déclarées ici pour l'analyse) ---


func _set_speed(spd: float) -> void:
	pass
