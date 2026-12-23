extends RefCounted
## Chaîne des migrations de sauvegarde et réparation des références (intervention I-01-08,
## 07_01 §4.2, §7).
##
## Les migrations travaillent sur le dictionnaire lu, avant toute construction d'objets du
## jeu : le chargeur ne connaît donc qu'un format, le dernier. Chaque fonction est pure (même
## dictionnaire d'entrée, même résultat, aucun tirage aléatoire) et écrit ses lignes dans le
## rapport de migration. Le fichier d'origine n'est jamais réécrit : tout se fait en mémoire,
## sur une copie.
##
## Format 11 (07_01 §6) : les clés de premier niveau du format 10 restent en place ; s'y
## ajoutent « meta » (écrit en tête du fichier par game_scene, jamais lu ici), « clock »,
## « registry », « ledger » et « bus ». Les références vers un bâtiment (logement, lieu de
## travail, incident) sont des identifiants « bid », plus des rangs dans la liste.
##
## « ctx » donne les constantes du jeu dont les migrations ont besoin, sans dépendre de la
## scène : n (côté de la carte), day_length, grace_days, profiles (nombre de
## profils de ménage), max_mem (membres par ménage au plus), indiv_max (agents au plus),
## z_res (genre « logement » des bâtiments, I-02-02).

const SimClockScript = preload("res://bench/sim_clock.gd")
const CitizensScript = preload("res://bench/citizens.gd")   # I-02-01 : tirage des âges (draw_people), statuts
const HouseholdsScript = preload("res://bench/households.gd")   # I-02-02 : profils et compositions
const EconomyScript = preload("res://bench/economy.gd")   # I-03-01 : capacité, répartition des postes

const FORMAT := 11
const MOIS_FORMAT_10 := 30        # longueur fixe des mois jusqu'au format 10 (définition de l'ancien format, ne change jamais)
const SEUIL_REPARATION := 0.05   # part des personnes réparées au-delà de laquelle le joueur est prévenu (P7-D4) [PI]


## Applique, dans l'ordre, les migrations de la version lue jusqu'au format 11.
## Renvoie {"data": copie migrée, "report": lignes, "from": version lue}.
static func migrate(data: Dictionary, ctx: Dictionary) -> Dictionary:
	var d: Dictionary = data.duplicate(true)
	var v := maxi(1, int(d.get("version", 1)))
	var from := v
	var rep: Array = []
	while v < FORMAT:
		match v:
			1: _migrate_v1_to_v2(d, ctx, rep)
			2: _migrate_v2_to_v3(d, ctx, rep)
			3: _migrate_v3_to_v4(d, ctx, rep)
			4: _migrate_v4_to_v5(d, ctx, rep)
			5: _migrate_v5_to_v6(d, ctx, rep)
			6: _migrate_v6_to_v7(d, ctx, rep)
			7: _migrate_v7_to_v8(d, ctx, rep)
			8: _migrate_v8_to_v9(d, ctx, rep)
			9: _migrate_v9_to_v10(d, ctx, rep)
			10: _migrate_v10_to_v11(d, ctx, rep)
		v += 1
		d["version"] = v
	d["version"] = maxi(v, from)
	if from >= FORMAT and _a_des_bad(d):
		# Format 11 écrit avant I-01-09 (état encore en « bad ») : même conversion que
		# l'étape 3 de la migration 10 → 11.
		var cl = d.get("clock")
		var jour := int(cl.get("day", 0)) if cl is Dictionary else 0
		_occ_depuis_bad(d, jour, rep, "format 11 (avant I-01-09)")
	if from >= FORMAT and _sans_dates(d):
		# Format 11 écrit avant I-02-01 (personnes sans date de naissance) : même conversion
		# que l'étape 4 de la migration 10 → 11.
		var cl2 = d.get("clock")
		var jour2 := int(cl2.get("day", 0)) if cl2 is Dictionary else 0
		_personnes_datees(d, jour2, rep, "format 11 (avant I-02-01)")
	if _sans_poids(d):
		# Étape 5 (I-02-02), pour toute sauvegarde d'avant les ménages pondérés : migration
		# 10 → 11 comme format 11 d'avant I-02-02. Faite après les contrôles de l'étape 14 :
		# elle change, à dessein, le nombre de personnes.
		var cl3 = d.get("clock")
		var jour3 := int(cl3.get("day", 0)) if cl3 is Dictionary else 0
		_menages_ponderes(d, ctx, jour3, rep, "format 10 → 11" if from < FORMAT else "format 11 (avant I-02-02)")
	if _sans_entreprises(d):
		# Étape 6 (I-03-01), pour toute sauvegarde d'avant les entreprises identifiées, après
		# l'étape 5 (les postes vont aux personnes que celle-ci a créées).
		var cl4 = d.get("clock")
		var jour4 := int(cl4.get("day", 0)) if cl4 is Dictionary else 0
		_entreprises(d, jour4, rep, "format 10 → 11" if from < FORMAT else "format 11 (avant I-03-01)")
	if _sans_logements(d):
		# Étape 7 (I-04-01), pour toute sauvegarde d'avant les logements typés, après l'étape 5
		# (les ménages pondérés occupent un logement par copie).
		var cl5 = d.get("clock")
		var jour5 := int(cl5.get("day", 0)) if cl5 is Dictionary else 0
		_logements(d, jour5, rep, "format 10 → 11" if from < FORMAT else "format 11 (avant I-04-01)")
	if not d.has("inst") or not (d.get("inst") is Dictionary):
		# Étape 8 (I-05-02, 05_04 §L) : institutions publiques. Les postes publics sont pourvus à
		# la première journée par des chômeurs (« effectif complet »), pour éviter une chute de
		# capacité au chargement ; les postes restés vacants sont signalés par un événement.
		d["inst"] = {"legacy": true}
		rep.append("%s : institutions publiques (étape 8) créées à effectif complet à la première journée" % ("format 10 → 11" if from < FORMAT else "format 11 (avant I-05-02)"))
	if not d.has("mobilite") or not (d.get("mobilite") is Dictionary):
		# Étape 9 (I-06-01, 05_05 §L) : voitures des ménages tirées par la formule au premier
		# jour ; un ménage dont un agent roulait en voiture en garde au moins une ; modes
		# habituels recalculés au premier trajet.
		d["mobilite"] = {"legacy": true}
		rep.append("%s : voitures des ménages et modes habituels (étape 9) tirés au premier jour" % ("format 10 → 11" if from < FORMAT else "format 11 (avant I-06-01)"))
	return {"data": d, "report": rep, "from": from}


# --- Versions 1 à 10 (valeurs par défaut de la révision 17, 07_01 §7.2) --------------------
# Ces valeurs étaient appliquées par _load, clé par clé ; elles sont regroupées ici sans
# changer leur effet. _load garde ses replis (clé absente, taille fausse) par prudence.

## 1 → 2 : carte « plaine » et graine 1234 si absentes.
static func _migrate_v1_to_v2(d: Dictionary, _ctx: Dictionary, rep: Array) -> void:
	if not d.has("map"):
		d["map"] = 0
		rep.append("format 1 → 2 : carte « plaine »")
	if not d.has("seed"):
		d["seed"] = 1234
		rep.append("format 1 → 2 : graine de carte 1234")


## 2 → 3 et 3 → 4 : aucune valeur par défaut connue (rien dans la révision 17).
static func _migrate_v2_to_v3(_d: Dictionary, _ctx: Dictionary, _rep: Array) -> void:
	pass


static func _migrate_v3_to_v4(_d: Dictionary, _ctx: Dictionary, _rep: Array) -> void:
	pass


## 4 → 5 : densité « Ville » partout si la grille des densités est absente.
static func _migrate_v4_to_v5(d: Dictionary, ctx: Dictionary, rep: Array) -> void:
	var n: int = ctx.n
	if Marshalls.base64_to_raw(str(d.get("zdens", ""))).size() != n * n:
		var g := PackedByteArray()
		g.resize(n * n)
		g.fill(1)
		d["zdens"] = Marshalls.raw_to_base64(g)
		rep.append("format 4 → 5 : densité « Ville » sur toutes les zones")


## 5 → 6 : pas de ménages réels avant la version 6 ; les habitants sont recréés d'après la
## population au chargement (la révision 17 ignorait « people » en dessous de 6).
static func _migrate_v5_to_v6(d: Dictionary, _ctx: Dictionary, rep: Array) -> void:
	if d.has("people"):
		d.erase("people")
	rep.append("format 5 → 6 : habitants recréés d'après la population")


## 6 → 7 : une entreprise est créée au premier jour pour chaque local sans « et »
## (economy.load_building) ; rien à écrire.
static func _migrate_v6_to_v7(_d: Dictionary, _ctx: Dictionary, _rep: Array) -> void:
	pass


## 7 → 8 : les lieux de travail absents sont attribués au fil du jeu (citizens) ; rien à écrire.
static func _migrate_v7_to_v8(_d: Dictionary, _ctx: Dictionary, _rep: Array) -> void:
	pass


## 8 → 9 : aucun sens unique, aucun rond-point si les grilles sont absentes.
static func _migrate_v8_to_v9(d: Dictionary, ctx: Dictionary, rep: Array) -> void:
	var n: int = ctx.n
	for k in ["oneway", "rbt"]:
		if Marshalls.base64_to_raw(str(d.get(k, ""))).size() != n * n:
			var g := PackedByteArray()
			g.resize(n * n)
			d[k] = Marshalls.raw_to_base64(g)
			rep.append("format 8 → 9 : grille « %s » vide" % k)


## 9 → 10 : délai de grâce des réseaux (déchets, eaux usées) = jour courant + 30 jours.
static func _migrate_v9_to_v10(d: Dictionary, ctx: Dictionary, rep: Array) -> void:
	var day := int(floor(_num(d.get("time", 0.0)) / float(ctx.day_length)))
	d["grace"] = day + int(ctx.grace_days)
	rep.append("format 9 → 10 : délai de grâce des réseaux jusqu'au jour %d" % int(d.grace))


# --- Version 10 → 11 (07_01 §7.3, étapes 1, 2, 12 en partie, 13 et 14) -----------------------

static func _migrate_v10_to_v11(d: Dictionary, ctx: Dictionary, rep: Array) -> void:
	var avant := _controles(d)
	# Étape 1 : identifiants. bid dans l'ordre de la liste des bâtiments, pid et hid dans
	# l'ordre des tableaux ; les références par rang deviennent des bid (rang r → bid r + 1) ;
	# compteurs du registre = maximum + 1. C'est la numérotation que faisait le chargement de
	# la révision 17, qui ne change donc pas.
	var blds: Array = d.get("buildings", []) if d.get("buildings") is Array else []
	for i in blds.size():
		var e = blds[i]
		if e is Dictionary:
			e["bid"] = i + 1
			if e.get("c") is Array and (e.c as Array).size() >= 3:   # couleur en hexadécimal (§6.1)
				e["c"] = Color(_num(e.c[0]), _num(e.c[1]), _num(e.c[2])).to_html(false)
	var n_pers := 0
	var n_men := 0
	var p = d.get("people")
	if p is Dictionary and not (p as Dictionary).is_empty():
		n_pers = int(p.get("n", 0))
		n_men = int(p.get("hh_n", 0))
		for k in ["home", "work", "hh_home"]:
			if p.has(k):
				var a := Marshalls.base64_to_raw(str(p[k])).to_int32_array()
				for j in a.size():
					if a[j] >= 0:
						a[j] += 1
				p[k] = b64(a.to_byte_array())
		p["pid"] = b64(_suite(n_pers).to_byte_array())
		p["hh_hid"] = b64(_suite(n_men).to_byte_array())
	var disp = d.get("dispatch")
	if disp is Dictionary and disp.get("open") is Array:
		for e in disp.open:
			if e is Dictionary and int(e.get("b", -1)) >= 0:
				e["b"] = int(e.b) + 1
	d["registry"] = {"counters": {"bid": blds.size() + 1, "pid": n_pers + 1, "hid": n_men + 1},
		"rng": {}}   # étape 13 : états vides = dérivés de la graine de la partie au chargement
	rep.append("format 10 → 11 : identifiants attribués (%d bâtiments, %d personnes, %d ménages)" % [blds.size(), n_pers, n_men])
	# Étape 2 : temps. Mois courant gardé ; sans « month_start » (mois fixes de 30 jours),
	# repère du calendrier réel placé comme _migrate_calendar (07_01 §8, T-SAV-10).
	var t := _num(d.get("time", 0.0))
	var day := int(floor(t / float(ctx.day_length)))
	var mi := int(d.get("month", 0))
	var ms: int
	if d.has("month_start"):
		ms = int(d.month_start)
	else:
		var r := calendrier(day, mi, MOIS_FORMAT_10)
		mi = r[0]
		ms = r[1]
		rep.append("format 10 → 11 : calendrier réel, mois %d commencé au jour %d" % [mi, ms])
	d["clock"] = {"time": t, "day": day, "month_index": mi, "month_start_day": ms, "step": 0, "catching_up": false}
	for k in ["time", "month", "month_start", "date"]:
		d.erase(k)
	# Étape 3 (I-01-09) : état des bâtiments, « bad » → statut d'occupation et hp.
	_occ_depuis_bad(d, day, rep, "format 10 → 11")
	# Étape 4 (I-02-01) : personnes datées.
	_personnes_datees(d, day, rep, "format 10 → 11")
	# Étape 12 (partie I-01-08) : grand livre ouvert avec le solde, sans historique.
	d["ledger"] = {"month": {}, "history": []}
	d["bus"] = {"next_eid": 1, "next_day": []}
	# Étape 14 : contrôles, identiques à l'entrée.
	var apres := _controles(d)
	for k in avant.keys():
		if str(avant[k]) != str(apres[k]):
			rep.append("format 10 → 11 : ÉCART %s (%s avant, %s après)" % [k, str(avant[k]), str(apres[k])])


## Vrai si des personnes sont sauvegardées sans date de naissance (format 11 d'avant I-02-01).
static func _sans_dates(d: Dictionary) -> bool:
	var p = d.get("people")
	return p is Dictionary and int(p.get("n", 0)) > 0 and not p.has("birth")


## Étape 4 de la migration vers le format 11 (07_01 §7.3 ; 05_01 §L), I-02-01, décisions
## D-8 A et D-9 A :
## - dates de naissance tirées ménage par ménage par CitizensScript.draw_people (âges dans la
##   tranche de l'ancien « age » : 0 → 0 à 17 ans, 1 → 18 à 63, 2 → 64 à 90 ; couples ; écart
##   parent-enfant), avec un générateur semé par la graine de la carte et le numéro de
##   l'étape : la migration est reproductible ;
## - statut d'après « age » et « job » ; chômeur : entré au chômage le jour du chargement ;
## - aucune blessure, aucun échec de départ du foyer.
## Les compositions sont lues dans les tranches des membres de chaque ménage. Tableaux de
## tailles incohérentes : rien n'est écrit (la réparation recrée alors les habitants).
static func _personnes_datees(d: Dictionary, jour: int, rep: Array, quoi: String) -> void:
	var p = d.get("people")
	if not p is Dictionary or int(p.get("n", 0)) <= 0 or p.has("birth"):
		return
	var n := int(p.n)
	var hn := int(p.get("hh_n", 0))
	var ages := Marshalls.base64_to_raw(str(p.get("age", "")))
	var jobs := Marshalls.base64_to_raw(str(p.get("job", "")))
	var hhs := Marshalls.base64_to_raw(str(p.get("hh", ""))).to_int32_array()
	var prof := Marshalls.base64_to_raw(str(p.get("hh_prof", "")))
	if ages.size() != n or jobs.size() != n or hhs.size() != n or prof.size() != hn:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:migration:4" % int(d.get("seed", 1234)))
	# Membres de chaque ménage par tranche, dans l'ordre des tableaux ; personnes sans ménage
	# valide : chacune comme un ménage d'une personne.
	var membres := []
	membres.resize(hn)
	for h in hn:
		membres[h] = [[], [], []]
	var seuls := []
	for i in n:
		var t := clampi(ages[i], 0, 2)
		if hhs[i] >= 0 and hhs[i] < hn:
			membres[hhs[i]][t].append(i)
		else:
			seuls.append(i)
	var births := PackedInt32Array()
	births.resize(n)
	var sexes := PackedByteArray()
	sexes.resize(n)
	var stats := PackedByteArray()
	stats.resize(n)
	var hurts := PackedInt32Array()
	hurts.resize(n)
	hurts.fill(-1)
	var unemps := PackedInt32Array()
	unemps.resize(n)
	unemps.fill(-1)
	var lfails := PackedByteArray()
	lfails.resize(n)
	var groupes := []
	for h in hn:
		groupes.append([int(prof[h]), membres[h]])
	for i in seuls:
		var m := [[], [], []]
		m[clampi(ages[i], 0, 2)].append(i)
		groupes.append([0, m])
	var par_tranche := [0, 0, 0]
	for g in groupes:
		var m: Array = g[1]
		# Ordre de draw_people : enfants, actifs, seniors ; comp = [actifs, enfants, seniors].
		var t := CitizensScript.draw_people(int(g[0]), [m[1].size(), m[0].size(), m[2].size()], rng)
		var k := 0
		for band in 3:
			for i in m[band]:
				births[i] = jour - int(t.days[k])
				sexes[i] = int(t.sex[k])
				var emploi: bool = band == 1 and jobs[i] == 1
				stats[i] = CitizensScript.status_for(band, CitizensScript.years_between(births[i], jour), emploi)
				if stats[i] == CitizensScript.ST_CHOMEUR:
					unemps[i] = jour
				par_tranche[band] += 1
				k += 1
	p["birth"] = b64(births.to_byte_array())
	p["sex"] = b64(sexes)
	p["status"] = b64(stats)
	p["hurt"] = b64(hurts.to_byte_array())
	p["unemp"] = b64(unemps.to_byte_array())
	p["lfail"] = b64(lfails)
	rep.append("%s : dates de naissance tirées (%d enfants, %d actifs, %d seniors)" % [quoi, par_tranche[0], par_tranche[1], par_tranche[2]])


## Vrai si la sauvegarde n'a pas encore d'entreprises identifiées (d'avant I-03-01) : des
## personnes sans « skill », ou un local qui a « et » sans « fid ».
static func _sans_entreprises(d: Dictionary) -> bool:
	var p = d.get("people")
	if p is Dictionary and not (p as Dictionary).is_empty() and not p.has("skill"):
		return true
	for e in (d.get("buildings", []) if d.get("buildings") is Array else []):
		if e is Dictionary and e.has("et") and not e.has("fid"):
			return true
	return false


## Étape 6 de la migration vers le format 11 (07_01 §7.3 ; 05_02 §L), I-03-01 :
## 1. chaque local qui a « et » reçoit une entreprise (fid dans l'ordre de la liste, à partir du
##    compteur du registre ; ouverture inconnue −1), avec ses postes par niveau ;
## 2. un local sans « et » reste sans entreprise (vacant) ;
## 3. chaque personne occupée garde son emploi dans l'entreprise de son lieu de travail (agent)
##    ou dans la première entreprise qui a de la place, en tournant (personne sans agent), au
##    niveau le plus bas qui a assez de postes libres ;
## 4. qualification tirée selon le profil du ménage (graine de la carte, numéro d'étape), au
##    moins le niveau du poste repris ;
## 5. (I-03-04) épargne et dette des ménages ;
## 6. une personne qui ne trouve pas de poste libre devient chômeuse ; leur nombre est écrit au
##    rapport.
## Tableaux de tailles incohérentes : seules les entreprises sont écrites.
static func _entreprises(d: Dictionary, jour: int, rep: Array, quoi: String) -> void:
	var blds: Array = d.get("buildings", []) if d.get("buildings") is Array else []
	if not d.get("registry") is Dictionary:
		d["registry"] = {"counters": {}, "rng": {}}
	if not (d.registry as Dictionary).get("counters") is Dictionary:
		d.registry["counters"] = {}
	var next_fid := maxi(1, int(d.registry.counters.get("fid", 1)))
	for e in blds:
		if e is Dictionary and e.has("fid"):
			next_fid = maxi(next_fid, int(e.fid) + 1)
	var par_bid := {}        # bid → [fid, postes libres par niveau]
	var ordre: Array = []    # fid dans l'ordre (personnes sans agent)
	var libres := {}         # fid → postes libres par niveau
	var n_ent := 0
	for e in blds:
		if not (e is Dictionary) or not e.has("et"):
			continue
		var k := int(e.get("k", 0))
		if not EconomyScript.is_business(k):
			continue
		if not e.has("fid"):
			e["fid"] = next_fid
			e["fo"] = -1
			next_fid += 1
			n_ent += 1
		var cap := EconomyScript.capacity_of(k, int(e.get("w", 1)), int(e.get("d", 1)), int(e.get("fl", 1)))
		var act := clampf(_num(e.get("ea", EconomyScript.ACT_START)), EconomyScript.ACT_MIN, 1.0)
		var post: Array = EconomyScript.split_posts(int(floor(cap * act + 0.0001)), EconomyScript.shares(k, int(e.get("dn", 1))))
		par_bid[int(e.get("bid", -1))] = int(e.fid)
		ordre.append(int(e.fid))
		libres[int(e.fid)] = post
	d.registry.counters["fid"] = next_fid
	var p = d.get("people")
	if not (p is Dictionary) or (p as Dictionary).is_empty():
		rep.append("%s : %d entreprises identifiées (étape 6), aucune personne" % [quoi, n_ent])
		return
	var n := int(p.get("n", 0))
	var na := int(p.get("agents", n))
	var hn := int(p.get("hh_n", 0))
	var ages := Marshalls.base64_to_raw(str(p.get("age", "")))
	var jobs := Marshalls.base64_to_raw(str(p.get("job", "")))
	var hhs := Marshalls.base64_to_raw(str(p.get("hh", ""))).to_int32_array()
	var works := Marshalls.base64_to_raw(str(p.get("work", ""))).to_int32_array()
	var profs := Marshalls.base64_to_raw(str(p.get("hh_prof", "")))
	var weights := Marshalls.base64_to_raw(str(p.get("hh_weight", ""))).to_int32_array()
	var stats := Marshalls.base64_to_raw(str(p.get("status", "")))
	var unemps := Marshalls.base64_to_raw(str(p.get("unemp", ""))).to_int32_array()
	if ages.size() != n or jobs.size() != n or hhs.size() != n or profs.size() != hn:
		rep.append("%s : %d entreprises identifiées (étape 6) ; personnes illisibles, postes non repris" % [quoi, n_ent])
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:migration:6" % int(d.get("seed", 1234)))
	var skill := PackedByteArray()
	var plevel := PackedByteArray()
	var firm := PackedInt32Array()
	var hired := PackedInt32Array()
	var laid := PackedInt32Array()
	skill.resize(n)
	plevel.resize(n)
	firm.resize(n)
	hired.resize(n)
	laid.resize(n)
	firm.fill(-1)
	hired.fill(-1)
	laid.fill(-1)
	var repris := 0
	var chomeurs := 0
	var tour := 0
	for i in n:
		var h := hhs[i]
		var pr := int(profs[h]) if h >= 0 and h < hn else 0
		var w := int(weights[h]) if weights.size() == hn and h >= 0 and h < hn else 1
		skill[i] = CitizensScript.draw_skill(pr, rng) if int(ages[i]) >= 1 else 0
		if int(ages[i]) != 1 or int(jobs[i]) != 1:
			continue
		var fid := -1
		if i < na and works.size() == n and works[i] >= 0:
			fid = int(par_bid.get(works[i], -1))
		var lvl := -1
		if fid > 0:
			lvl = _niveau_libre(libres[fid], w)
		else:
			for _t in ordre.size():
				var f2: int = ordre[tour % ordre.size()]
				tour += 1
				lvl = _niveau_libre(libres[f2], w)
				if lvl >= 0:
					fid = f2
					break
		if fid > 0 and lvl >= 0:
			libres[fid][lvl] = int(libres[fid][lvl]) - w
			firm[i] = fid
			plevel[i] = lvl
			skill[i] = maxi(int(skill[i]), lvl)
			repris += w
		else:
			jobs[i] = 0
			chomeurs += w
			if stats.size() == n and int(stats[i]) == CitizensScript.ST_OCCUPE:
				stats[i] = CitizensScript.ST_CHOMEUR
			if unemps.size() == n:
				unemps[i] = jour
			if i < na and works.size() == n:
				works[i] = -1
	p["skill"] = b64(skill)
	p["plevel"] = b64(plevel)
	p["firm"] = b64(firm.to_byte_array())
	p["hired"] = b64(hired.to_byte_array())
	p["laid"] = b64(laid.to_byte_array())
	p["job"] = b64(jobs)
	if stats.size() == n:
		p["status"] = b64(stats)
	if unemps.size() == n:
		p["unemp"] = b64(unemps.to_byte_array())
	if works.size() == n:
		p["work"] = b64(works.to_byte_array())
	rep.append("%s : %d entreprises identifiées (étape 6) ; %d emplois repris ; %d personnes sans poste libre, mises au chômage" % [quoi, n_ent, repris, chomeurs])


## Niveau le plus bas qui a au moins « w » postes libres (−1 sinon).
static func _niveau_libre(lib: Array, w: int) -> int:
	for l in lib.size():
		if int(lib[l]) >= w:
			return l
	return -1


## Vrai si les ménages n'ont pas encore de poids (sauvegarde d'avant I-02-02).
static func _sans_poids(d: Dictionary) -> bool:
	var p = d.get("people")
	return p is Dictionary and not (p as Dictionary).is_empty() and not p.has("hh_weight")


## Étape 5 de la migration vers le format 11 (07_01 §7.3 ; 05_01 §E.2), I-02-02, décisions
## D-10 A et D-11 A : la population devient la somme des ménages.
## - Ménages existants : poids 1, avec agents (« agents » = toutes les personnes), formation
##   inconnue (−1).
## - Écart entre l'ancien « residents » (habitants comptés, avec les groupes anonymes et les
##   habitants « fantômes » sans logement) et les personnes sauvegardées : de vrais ménages
##   sont créés, de composition tirée parmi les ménages existants (sinon selon les profils),
##   logés au prorata de la place libre des logements habitables (étages × surface × 6 moins
##   les personnes déjà logées). Ils ont des agents tant que le plafond indiv_max n'est pas
##   atteint, puis sont sans agents ; ces derniers sont regroupés par logement, profil et
##   composition en ménages pondérés (poids = copies), avec une seule tirée des âges.
## - Âges et sexes par CitizensScript.draw_people, statut sans emploi (le jeu leur trouve
##   ensuite un emploi), générateur semé par la graine de la carte et le numéro de l'étape.
## - Sans place libre pour un ménage, le reste de l'écart est compté comme parti de la ville.
## Population migrée = ancien residents à moins d'un ménage près (contrôle écrit au rapport).
## Tableaux de tailles incohérentes : seuls les poids sont écrits (la réparation tranche).
static func _menages_ponderes(d: Dictionary, ctx: Dictionary, jour: int, rep: Array, quoi: String) -> void:
	var p: Dictionary = d.people
	var n := int(p.get("n", 0))
	var hn := int(p.get("hh_n", 0))
	var homes := Marshalls.base64_to_raw(str(p.get("home", ""))).to_int32_array()
	var ages := Marshalls.base64_to_raw(str(p.get("age", "")))
	var hhs := Marshalls.base64_to_raw(str(p.get("hh", ""))).to_int32_array()
	var hh_home := Marshalls.base64_to_raw(str(p.get("hh_home", ""))).to_int32_array()
	var hh_prof := Marshalls.base64_to_raw(str(p.get("hh_prof", "")))
	var w1 := PackedInt32Array()
	w1.resize(maxi(hn, 0))
	w1.fill(1)
	var f1 := PackedInt32Array()
	f1.resize(maxi(hn, 0))
	f1.fill(-1)
	p["agents"] = n
	p["hh_weight"] = b64(w1.to_byte_array())
	p["hh_formed"] = b64(f1.to_byte_array())
	var keys := ["home", "age", "job", "start", "hh", "pid", "work", "birth", "sex", "status", "hurt", "unemp", "lfail"]
	for k in keys:
		if not p.has(k):
			rep.append("%s : ménages pondérés, poids 1 (personnes incomplètes, aucun ménage ajouté)" % quoi)
			return
	if homes.size() != n or ages.size() != n or hhs.size() != n or hh_home.size() != hn or hh_prof.size() != hn:
		rep.append("%s : ménages pondérés, poids 1 (tableaux incohérents, aucun ménage ajouté)" % quoi)
		return
	var cible := int(round(_num(d.get("residents", d.get("pop", n)))))
	var ecart := cible - n
	if ecart <= 0:
		rep.append("%s : population = somme des ménages (%d personnes, %d attendues : aucun habitant à créer)" % [quoi, n, cible])
		return
	# Place libre des logements habitables.
	var loges := {}
	for h in homes:
		loges[h] = int(loges.get(h, 0)) + 1
	var libres := []      # [bid, place libre]
	var libre_tot := 0
	var z_res := int(ctx.get("z_res", 1))
	if d.get("buildings") is Array:
		for e in d.buildings:
			if not e is Dictionary or int(e.get("k", -1)) != z_res or int(e.get("oc", 0)) >= 2:
				continue
			if _num(e.get("bu", 0.0)) > 0.0 and not bool(e.get("rn", false)):
				continue   # chantier neuf : pas encore habitable
			var bid := int(e.get("bid", -1))
			var f := int(_num(e.get("fl", 1)) * _num(e.get("w", 1)) * _num(e.get("d", 1)) * 6.0) - int(loges.get(bid, 0))
			if bid > 0 and f > 0:
				libres.append([bid, f])
				libre_tot += f
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:migration:5" % int(d.get("seed", 1234)))
	var H = HouseholdsScript.new()
	# Compositions [profil, enfants, actifs, seniors] des ménages existants.
	var compo := []
	var parts := []
	for h in hn:
		parts.append([0, 0, 0])
	for i in n:
		if hhs[i] >= 0 and hhs[i] < hn:
			parts[hhs[i]][clampi(ages[i], 0, 2)] += 1
	for h in hn:
		if parts[h][0] + parts[h][1] + parts[h][2] > 0:
			compo.append([int(hh_prof[h]), parts[h][0], parts[h][1], parts[h][2]])
	var cnt: Dictionary = (d.registry as Dictionary).get("counters", {}) if d.get("registry") is Dictionary else {}
	var next_pid := int(cnt.get("pid", n + 1))
	var next_hid := int(cnt.get("hid", hn + 1))
	var indiv_max := int(ctx.get("indiv_max", 10000))
	# Nouveaux ménages : avec agents (A), sans agents (S, regroupés par clé).
	var nouv_a := []      # [bid, profil, [enfants, actifs, seniors]]
	var nouv_s := {}      # [bid, profil, compo] → poids
	var ordre_s := []
	var agents := n
	var ajoutes := 0
	var reste := ecart
	# Chaque logement reçoit sa part de l'écart, proportionnelle à sa place libre (parts
	# cumulées, sans perte d'arrondi) ; un second passage place ce que les arrondis et les
	# petits logements ont laissé. Un ménage trop grand pour la place restante est retiré
	# une fois, puis le logement est laissé.
	var ratio := minf(1.0, float(ecart) / float(maxi(1, libre_tot)))
	for passe in 2:
		var cumul := 0.0
		var place := 0
		for k in libres.size():
			if reste <= 0:
				break
			cumul += float(libres[k][1]) * ratio
			var quota := int(round(cumul)) - place if passe == 0 else int(libres[k][1])
			var essais := 0
			while quota > 0 and reste > 0 and essais < 2:
				var c: Array
				if compo.is_empty():
					var pr: int = H.pick_profile(rng)
					var cp: Array = H.pick_comp(pr, rng)
					c = [pr, int(cp[1]), int(cp[0]), int(cp[2])]
				else:
					c = compo[rng.randi() % compo.size()]
				var sz := int(c[1]) + int(c[2]) + int(c[3])
				if sz <= 0 or sz > int(libres[k][1]):
					essais += 1
					continue
				libres[k][1] = int(libres[k][1]) - sz
				var bq := int(libres[k][0])
				var comp := [int(c[1]), int(c[2]), int(c[3])]
				if agents + sz <= indiv_max:
					nouv_a.append([bq, int(c[0]), comp])
					agents += sz
				else:
					var key := [bq, int(c[0]), comp]
					if not nouv_s.has(key):
						ordre_s.append(key)
					nouv_s[key] = int(nouv_s.get(key, 0)) + 1
				ajoutes += sz
				reste -= sz
				quota -= sz
				place += sz
	# Écriture : agents nouveaux après les agents existants, puis les personnes sans agent.
	var o := {}
	for k in keys:
		o[k] = Marshalls.base64_to_raw(str(p[k]))
	var o_home := o.home.to_int32_array() as PackedInt32Array
	var o_age := o.age as PackedByteArray
	var o_job := o.job as PackedByteArray
	var o_start := o.start.to_float32_array() as PackedFloat32Array
	var o_hh := o.hh.to_int32_array() as PackedInt32Array
	var o_pid := o.pid.to_int32_array() as PackedInt32Array
	var o_work := o.work.to_int32_array() as PackedInt32Array
	var o_birth := o.birth.to_int32_array() as PackedInt32Array
	var o_sex := o.sex as PackedByteArray
	var o_stat := o.status as PackedByteArray
	var o_hurt := o.hurt.to_int32_array() as PackedInt32Array
	var o_unemp := o.unemp.to_int32_array() as PackedInt32Array
	var o_lfail := o.lfail as PackedByteArray
	if o_work.size() != n:
		o_work.resize(n)
		o_work.fill(-1)
	var hids := Marshalls.base64_to_raw(str(p.get("hh_hid", ""))).to_int32_array()
	var men := []   # [bid, profil, compo, poids, avec agents]
	for e in nouv_a:
		men.append([e[0], e[1], e[2], 1, true])
	for key in ordre_s:
		men.append([key[0], key[1], key[2], int(nouv_s[key]), false])
	var nouv_agents := 0
	for m in men:
		var h := hh_home.size()
		hh_home.append(int(m[0]))
		hh_prof.append(int(m[1]))
		hids.append(next_hid)
		next_hid += 1
		w1.append(int(m[3]))
		f1.append(jour)
		var comp: Array = m[2]
		var t := CitizensScript.draw_people(int(m[1]), [comp[1], comp[0], comp[2]], rng)
		var k := 0
		for band in 3:
			for _j in int(comp[band]):
				o_home.append(int(m[0]))
				o_age.append(band)
				o_job.append(0)
				o_start.append(clampf(rng.randfn(7.9 if band == 1 else 8.1, 0.6), 5.5, 10.5) if m[4] else 8.0)
				o_hh.append(h)
				o_pid.append(next_pid)
				next_pid += 1
				o_work.append(-1)
				var bj := jour - int(t.days[k])
				o_birth.append(bj)
				o_sex.append(int(t.sex[k]))
				var st := CitizensScript.status_for(band, CitizensScript.years_between(bj, jour), false)
				o_stat.append(st)
				o_hurt.append(-1)
				o_unemp.append(jour if st == CitizensScript.ST_CHOMEUR else -1)
				o_lfail.append(0)
				k += 1
				if m[4]:
					nouv_agents += 1
	var pers := o_home.size()
	var pop_ponderee := n
	for m in men:
		var comp2: Array = m[2]
		pop_ponderee += (int(comp2[0]) + int(comp2[1]) + int(comp2[2])) * int(m[3])
	p["n"] = pers
	p["agents"] = n + nouv_agents
	p["home"] = b64(o_home.to_byte_array())
	p["age"] = b64(o_age)
	p["job"] = b64(o_job)
	p["start"] = b64(o_start.to_byte_array())
	p["hh"] = b64(o_hh.to_byte_array())
	p["pid"] = b64(o_pid.to_byte_array())
	p["work"] = b64(o_work.to_byte_array())
	p["birth"] = b64(o_birth.to_byte_array())
	p["sex"] = b64(o_sex)
	p["status"] = b64(o_stat)
	p["hurt"] = b64(o_hurt.to_byte_array())
	p["unemp"] = b64(o_unemp.to_byte_array())
	p["lfail"] = b64(o_lfail)
	p["hh_n"] = hh_home.size()
	p["hh_home"] = b64(hh_home.to_byte_array())
	p["hh_prof"] = b64(hh_prof)
	p["hh_hid"] = b64(hids.to_byte_array())
	p["hh_weight"] = b64(w1.to_byte_array())
	p["hh_formed"] = b64(f1.to_byte_array())
	if d.get("registry") is Dictionary:
		if not (d.registry as Dictionary).get("counters") is Dictionary:
			d.registry["counters"] = {}
		d.registry.counters["pid"] = next_pid
		d.registry.counters["hid"] = next_hid
	d["pop"] = pop_ponderee
	rep.append("%s : %d habitant(s) sans ménage devenu(s) %d ménage(s) (%d avec agents, %d pondéré(s)) ; population %d pour %d attendus" \
		% [quoi, ajoutes, men.size(), nouv_a.size(), ordre_s.size(), pop_ponderee, cible])
	if reste > 0:
		rep.append("%s : %d habitant(s) sans place libre dans les logements, comptés comme partis de la ville" % [quoi, reste])


## Vrai si un bâtiment porte encore l'ancien compteur « bad » ou n'a pas de statut « oc ».
static func _a_des_bad(d: Dictionary) -> bool:
	if not d.get("buildings") is Array:
		return false
	for e in d.buildings:
		if e is Dictionary and (e.has("bad") or not e.has("oc")):
			return true
	return false


## Étape 3 de la migration vers le format 11 (07_01 §7.3 ; 05_03 §L), I-01-09 :
## - bad ≥ 6 → condamné, démolition DEMOLISH_DAYS jours après « jour » ;
## - bad ≥ 3 → abandonné si vide, sinon occupé avec hp ≤ 30 ;
## - sinon occupé, ou vacant (depuis « jour ») pour un logement sans personne suivie ;
## - hp absent → 100 − 20 × bad, borné entre 10 et 100.
## « Vide » : un logement sans personne suivie qui y habite ; un local d'entreprise
## abandonné est inactif, donc vide. Les groupes anonymes ne sont pas sauvegardés : le
## premier jour corrige le statut d'un logement qu'ils occupent (vacant → occupé).
## Statuts : 0 occupé, 1 vacant, 2 abandonné, 3 condamné (city_data.OCC_*).
static func _occ_depuis_bad(d: Dictionary, jour: int, rep: Array, quoi: String) -> void:
	if not d.get("buildings") is Array:
		return
	var habites := {}   # bid → personnes suivies qui y habitent
	var p = d.get("people")
	if p is Dictionary and p.has("home"):
		for h in Marshalls.base64_to_raw(str(p.home)).to_int32_array():
			if h >= 0:
				habites[h] = int(habites.get(h, 0)) + 1
	var anciens := 0     # bad ≥ 3
	var abandonnes := 0
	var condamnes := 0
	var occupes_delabres := 0
	var vacants := 0
	for e in d.buildings:
		if not (e is Dictionary) or (e.has("oc") and not e.has("bad")):
			continue
		var bad := int(_num(e.get("bad", 0)))
		var res := int(_num(e.get("k", 0))) == 1   # Z_RES
		var vide := not res or int(habites.get(int(_num(e.get("bid", -1))), 0)) == 0
		if not e.has("hp"):
			e["hp"] = clampf(100.0 - 20.0 * bad, 10.0, 100.0)
		if bad >= 3:
			anciens += 1
		if bad >= 6:
			e["oc"] = 3
			e["co"] = jour
			condamnes += 1
		elif bad >= 3 and vide:
			e["oc"] = 2
			abandonnes += 1
		elif bad >= 3:
			e["oc"] = 0
			e["hp"] = minf(_num(e.hp), 30.0)
			occupes_delabres += 1
		elif res and vide:
			e["oc"] = 1
			e["vs"] = jour
			vacants += 1
		else:
			e["oc"] = 0
		e.erase("bad")
	rep.append("%s : état des bâtiments, %d anciens abandonnés (bad ≥ 3) → %d abandonnés, %d condamnés, %d occupés délabrés ; %d logements vacants" % [
		quoi, anciens, abandonnes, condamnes, occupes_delabres, vacants])


## Population, bâtiments, solde et incidents ouverts : comparés avant et après une migration.
static func _controles(d: Dictionary) -> Dictionary:
	var p = d.get("people")
	var disp = d.get("dispatch")
	return {"population": int(d.get("pop", 0)),
		"personnes": int(p.get("n", 0)) if p is Dictionary else 0,
		"bâtiments": (d.buildings as Array).size() if d.get("buildings") is Array else 0,
		"solde": snappedf(_num(d.get("money", 0.0)), 0.01),
		"incidents": (disp.open as Array).size() if disp is Dictionary and disp.get("open") is Array else 0}


## Calendrier réel depuis des mois fixes de « dpm » jours : [mois, jour de début du mois].
## Même calcul que city_life._migrate_calendar.
static func calendrier(day: int, month_index: int, dpm: int) -> Array:
	var k := month_index
	if day - k * dpm < 0 or day - k * dpm >= dpm:
		@warning_ignore("integer_division")
		k = day / dpm
	var rang := mini(day - k * dpm, SimClockScript.month_length(k) - 1)
	return [k, day - rang]


# --- Contrôle de structure du format 11 -----------------------------------------------------

## Problème bloquant d'un dictionnaire au format 11 ("" si aucun). Appelé après la migration,
## avant d'effacer la ville en cours.
static func problem(d: Dictionary) -> String:
	var c = d.get("clock")
	if not (c is Dictionary and _is_num(c.get("time")) and _is_num(c.get("month_index")) and _is_num(c.get("month_start_day"))):
		return "horloge absente ou invalide"
	var r = d.get("registry")
	if not (r is Dictionary and r.get("counters") is Dictionary):
		return "registre absent"
	var vus := {}
	for e in d.buildings:
		var bid := int(e.get("bid", 0)) if _is_num(e.get("bid")) else 0
		if bid <= 0:
			return "bâtiment sans identifiant"
		if vus.has(bid):
			return "identifiant de bâtiment en double (%d)" % bid
		vus[bid] = true
		var col = e.get("c")
		if not (col is String and (col as String).length() == 6 and (col as String).is_valid_hex_number()):
			return "couleur de bâtiment invalide"
	return ""


# --- Réparation des références (07_01 §4.2) --------------------------------------------------

## Répare, référence par référence, un dictionnaire au format 11, en place. Une référence
## invalide est remise à −1, ou l'entité qui dépend d'elle est retirée quand aucun repli
## n'existe (ménage sans logement : pas encore d'état « Hébergé », lot L3).
## Renvoie {"lines": rapport, "repaired": personnes touchées, "people": personnes lues,
## "share": part réparée}.
static func repair(d: Dictionary, ctx: Dictionary) -> Dictionary:
	var lines: Array = []
	var bids := {}
	for e in d.buildings:
		bids[int(e.bid)] = true
	var counters: Dictionary = d.registry.counters
	# Compteurs du registre : jamais en dessous du plus grand identifiant + 1 (07_01 §10).
	var bmax := 0
	for b in bids:
		bmax = maxi(bmax, int(b))
	if int(counters.get("bid", 1)) <= bmax:
		lines.append("compteur des bâtiments relevé de %d à %d" % [int(counters.get("bid", 1)), bmax + 1])
		counters["bid"] = bmax + 1
	var res := {"lines": lines, "repaired": 0, "people": 0, "share": 0.0}
	var p = d.get("people")
	if p is Dictionary and not (p as Dictionary).is_empty():
		_repair_people(p, bids, counters, ctx, res)
	var disp = d.get("dispatch")
	if disp is Dictionary and disp.get("open") is Array:
		var garde := []
		var retires := 0
		for e in disp.open:
			if e is Dictionary and int(e.get("b", -1)) >= 0 and not bids.has(int(e.b)):
				retires += 1
			else:
				garde.append(e)
		if retires > 0:
			disp["open"] = garde
			lines.append("%d incident(s) en cours retiré(s) : bâtiment introuvable" % retires)
	if int(res.people) > 0:
		res.share = float(res.repaired) / float(res.people)
	return res


static func _repair_people(p: Dictionary, bids: Dictionary, counters: Dictionary, ctx: Dictionary, res: Dictionary) -> void:
	var lines: Array = res.lines
	var n := int(p.get("n", 0))
	var na := int(p.get("agents", n))   # I-02-02 : les « agents » premières personnes ont un agent
	var hn := int(p.get("hh_n", 0))
	res.people = n
	var homes := Marshalls.base64_to_raw(str(p.get("home", ""))).to_int32_array()
	var ages := Marshalls.base64_to_raw(str(p.get("age", "")))
	var jobs := Marshalls.base64_to_raw(str(p.get("job", "")))
	var starts := Marshalls.base64_to_raw(str(p.get("start", ""))).to_float32_array()
	var hhs := Marshalls.base64_to_raw(str(p.get("hh", ""))).to_int32_array()
	var pids := Marshalls.base64_to_raw(str(p.get("pid", ""))).to_int32_array()
	var hh_homes := Marshalls.base64_to_raw(str(p.get("hh_home", ""))).to_int32_array()
	var hh_prof := Marshalls.base64_to_raw(str(p.get("hh_prof", "")))
	var hh_hid := Marshalls.base64_to_raw(str(p.get("hh_hid", ""))).to_int32_array()
	var works := Marshalls.base64_to_raw(str(p.get("work", ""))).to_int32_array()
	# I-02-01 : personnes datées (écrites par la migration quand elles manquent).
	var births := Marshalls.base64_to_raw(str(p.get("birth", ""))).to_int32_array()
	var sexes := Marshalls.base64_to_raw(str(p.get("sex", "")))
	var stats := Marshalls.base64_to_raw(str(p.get("status", "")))
	var hurts := Marshalls.base64_to_raw(str(p.get("hurt", ""))).to_int32_array()
	var unemps := Marshalls.base64_to_raw(str(p.get("unemp", ""))).to_int32_array()
	var lfails := Marshalls.base64_to_raw(str(p.get("lfail", "")))
	# I-02-02 : poids et formation des ménages (écrits par la migration quand ils manquent).
	var hh_w := Marshalls.base64_to_raw(str(p.get("hh_weight", ""))).to_int32_array()
	var hh_f := Marshalls.base64_to_raw(str(p.get("hh_formed", ""))).to_int32_array()
	if not p.has("hh_weight"):
		hh_w = PackedInt32Array()
		hh_w.resize(hn)
		hh_w.fill(1)
	if not p.has("hh_formed"):
		hh_f = PackedInt32Array()
		hh_f.resize(hn)
		hh_f.fill(-1)
	if births.size() != n or sexes.size() != n or stats.size() != n or hurts.size() != n \
			or unemps.size() != n or lfails.size() != n:
		p.clear()
		res.repaired = n
		lines.append("dates de naissance illisibles (%d personnes) : habitants recréés d'après la population" % n)
		return
	if n < 0 or na < 0 or na > n or na > int(ctx.indiv_max) or n > CitizensScript.PERS_RECORDS_MAX \
			or hh_w.size() != hn or hh_f.size() != hn or hn < 0 or homes.size() != n or ages.size() != n or jobs.size() != n \
			or starts.size() != n or hhs.size() != n or pids.size() != n or hh_homes.size() != hn \
			or hh_prof.size() != hn or hh_hid.size() != hn or (works.size() != n and works.size() != 0):
		# Tableaux de tailles incohérentes : rien à réparer une à une ; les habitants sont
		# recréés d'après la population, comme la révision 17.
		p.clear()
		res.repaired = n
		lines.append("habitants illisibles (%d personnes) : recréés d'après la population" % n)
		return
	# Ménages : logement introuvable → ménage retiré avec ses membres ; profil inconnu → 0 ;
	# identifiant invalide ou en double → nouvel identifiant.
	var garde_m := PackedInt32Array()   # ancien indice de ménage → nouvel indice, ou −1
	garde_m.resize(hn)
	var m_home := PackedInt32Array()
	var m_prof := PackedByteArray()
	var m_hid := PackedInt32Array()
	var m_w := PackedInt32Array()
	var m_f := PackedInt32Array()
	var hid_vus := {}
	var sans_logement := 0
	var profils := 0
	var hid_neufs := 0
	var poids := 0
	# I-04-02 : un ménage sans logement à lui (Hébergé, Rue) peut n'avoir aucun bâtiment (−1).
	var etats := Marshalls.base64_to_raw(str(p.get("hh_state", "")))
	for h in hn:
		var sans_toit: bool = etats.size() == hn and int(etats[h]) > HouseholdsScript.HS_PROC and hh_homes[h] == -1
		if not bids.has(hh_homes[h]) and not sans_toit:
			garde_m[h] = -1
			sans_logement += 1
			continue
		garde_m[h] = m_home.size()
		m_home.append(hh_homes[h])
		var wh := hh_w[h]
		if wh < 1 or wh > 65535:
			wh = 1
			poids += 1
		m_w.append(wh)
		m_f.append(hh_f[h])
		var pr := int(hh_prof[h])
		if pr >= int(ctx.profiles):
			pr = 0
			profils += 1
		m_prof.append(pr)
		var hid := hh_hid[h]
		if hid <= 0 or hid_vus.has(hid):
			hid = int(counters.get("hid", 1))
			counters["hid"] = hid + 1
			hid_neufs += 1
		hid_vus[hid] = true
		m_hid.append(hid)
	var hmax := 0
	for x in hid_vus:
		hmax = maxi(hmax, int(x))
	if int(counters.get("hid", 1)) <= hmax:
		counters["hid"] = hmax + 1
	# Personnes : ménage retiré ou invalide → retirée ; ménage plein → retirée ; logement
	# différent de celui du ménage → aligné ; lieu de travail introuvable → −1 ; identifiant
	# invalide ou en double → nouvel identifiant.
	var taille := PackedInt32Array()
	taille.resize(m_home.size())
	var genre := PackedByteArray()   # I-02-02 : 1 ménage avec agents, 2 sans agents
	genre.resize(m_home.size())
	var meles := 0
	var o_agents := 0
	var o_home := PackedInt32Array()
	var o_age := PackedByteArray()
	var o_job := PackedByteArray()
	var o_start := PackedFloat32Array()
	var o_hh := PackedInt32Array()
	var o_pid := PackedInt32Array()
	var o_work := PackedInt32Array()
	var o_birth := PackedInt32Array()
	var o_sex := PackedByteArray()
	var o_stat := PackedByteArray()
	var o_hurt := PackedInt32Array()
	var o_unemp := PackedInt32Array()
	var o_lfail := PackedByteArray()
	var statuts := 0
	var pid_vus := {}
	var retirees := 0
	var pleins := 0
	var alignes := 0
	var travail := 0
	var pid_neufs := 0
	var reparees := 0
	for i in n:
		var h := hhs[i]
		var nh := garde_m[h] if h >= 0 and h < hn else -1
		if nh < 0:
			retirees += 1
			reparees += 1
			continue
		if taille[nh] >= int(ctx.max_mem):
			pleins += 1
			reparees += 1
			continue
		# I-02-02 : un ménage a soit des agents, soit des personnes sans agent ; un ménage
		# avec agents a le poids 1.
		var g := 1 if i < na else 2
		if genre[nh] != 0 and genre[nh] != g:
			meles += 1
			reparees += 1
			continue
		genre[nh] = g
		if g == 1 and m_w[nh] != 1:
			m_w[nh] = 1
			poids += 1
		if g == 1:
			o_agents += 1
		taille[nh] += 1
		var touchee := false
		var home := homes[i]
		if home != m_home[nh]:
			home = m_home[nh]
			alignes += 1
			touchee = true
		var w := works[i] if works.size() == n else -1
		if w >= 0 and not bids.has(w):
			w = -1
			travail += 1
			touchee = true
		var pid := pids[i]
		if pid <= 0 or pid_vus.has(pid):
			pid = int(counters.get("pid", 1))
			counters["pid"] = pid + 1
			pid_neufs += 1
			touchee = true
		pid_vus[pid] = true
		# Sexe ou statut hors des valeurs connues, ou statut d'une autre tranche que « age »,
		# ou contraire à l'emploi : statut recalculé d'après la tranche et l'emploi (I-02-01).
		var band := clampi(ages[i], 0, 2)
		var st := int(stats[i])
		var sx := int(sexes[i])
		var emploi: bool = band == 1 and jobs[i] == 1
		if sx > 1 or st > CitizensScript.ST_RETRAITE or CitizensScript.band_of_status(st) != band \
				or (band == 1 and (st == CitizensScript.ST_OCCUPE) != emploi):
			st = CitizensScript.status_for(band, [8, 30, 70][band], emploi)   # âge type de la tranche
			sx = mini(sx, 1)
			statuts += 1
			touchee = true
		if touchee:
			reparees += 1
		o_home.append(home)
		o_age.append(ages[i])
		o_job.append(jobs[i])
		o_start.append(starts[i])
		o_hh.append(nh)
		o_pid.append(pid)
		o_work.append(w)
		o_birth.append(births[i])
		o_sex.append(sx)
		o_stat.append(st)
		o_hurt.append(hurts[i])
		o_unemp.append(unemps[i])
		o_lfail.append(lfails[i])
	var pmax := 0
	for x in pid_vus:
		pmax = maxi(pmax, int(x))
	if int(counters.get("pid", 1)) <= pmax:
		counters["pid"] = pmax + 1
	# Ménages restés sans membre : retirés (comme citizens.load_data).
	var vides := 0
	var renum := PackedInt32Array()
	renum.resize(m_home.size())
	var f_home := PackedInt32Array()
	var f_prof := PackedByteArray()
	var f_hid := PackedInt32Array()
	var f_w := PackedInt32Array()
	var f_f := PackedInt32Array()
	for h in m_home.size():
		if taille[h] == 0:
			renum[h] = -1
			vides += 1
			continue
		renum[h] = f_home.size()
		f_home.append(m_home[h])
		f_prof.append(m_prof[h])
		f_hid.append(m_hid[h])
		f_w.append(m_w[h])
		f_f.append(m_f[h])
	for i in o_hh.size():
		o_hh[i] = renum[o_hh[i]]
	if sans_logement > 0:
		lines.append("%d ménage(s) retiré(s) : logement introuvable" % sans_logement)
	if retirees > 0:
		lines.append("%d personne(s) retirée(s) : ménage introuvable" % retirees)
	if pleins > 0:
		lines.append("%d personne(s) retirée(s) : ménage déjà complet" % pleins)
	if alignes > 0:
		lines.append("%d personne(s) relogée(s) dans le logement de leur ménage" % alignes)
	if travail > 0:
		lines.append("%d personne(s) sans emploi après chargement : lieu de travail introuvable" % travail)
	if profils > 0:
		lines.append("%d ménage(s) au profil inconnu, classé(s) dans le premier profil" % profils)
	if pid_neufs + hid_neufs > 0:
		lines.append("%d identifiant(s) invalide(s) remplacé(s)" % (pid_neufs + hid_neufs))
	if vides > 0:
		lines.append("%d ménage(s) sans membre retiré(s)" % vides)
	if statuts > 0:
		lines.append("%d personne(s) au statut ou au sexe incohérent, recalculé" % statuts)
	if meles > 0:
		lines.append("%d personne(s) retirée(s) : ménage mêlant agents et personnes sans agent" % meles)
	if poids > 0:
		lines.append("%d ménage(s) au poids invalide, ramené à 1" % poids)
	res.repaired = reparees
	if reparees == 0 and sans_logement == 0 and profils == 0 and hid_neufs == 0 and vides == 0 and poids == 0:
		return   # rien de touché : les tableaux lus sont gardés tels quels
	p["n"] = o_home.size()
	p["agents"] = o_agents
	p["home"] = b64(o_home.to_byte_array())
	p["age"] = b64(o_age)
	p["job"] = b64(o_job)
	p["start"] = b64(o_start.to_byte_array())
	p["hh"] = b64(o_hh.to_byte_array())
	p["pid"] = b64(o_pid.to_byte_array())
	p["work"] = b64(o_work.to_byte_array())
	p["birth"] = b64(o_birth.to_byte_array())
	p["sex"] = b64(o_sex)
	p["status"] = b64(o_stat)
	p["hurt"] = b64(o_hurt.to_byte_array())
	p["unemp"] = b64(o_unemp.to_byte_array())
	p["lfail"] = b64(o_lfail)
	p["hh_n"] = f_home.size()
	p["hh_home"] = b64(f_home.to_byte_array())
	p["hh_prof"] = b64(f_prof)
	p["hh_hid"] = b64(f_hid.to_byte_array())
	p["hh_weight"] = b64(f_w.to_byte_array())
	p["hh_formed"] = b64(f_f.to_byte_array())


# --- Outils ------------------------------------------------------------------------------------

## Base64 d'un tableau d'octets ; vide → "" sans appel à Marshalls (A11, S10).
static func b64(raw: PackedByteArray) -> String:
	return "" if raw.is_empty() else Marshalls.raw_to_base64(raw)


static func _suite(n: int) -> PackedInt32Array:
	var a := PackedInt32Array()
	a.resize(n)
	for i in n:
		a[i] = i + 1
	return a


static func _num(v) -> float:
	return float(v) if (v is float or v is int) else 0.0


static func _is_num(v) -> bool:
	return v is float or v is int


## Fin de l'objet « meta » écrit en tête d'un fichier au format 11 : indice de son « } »
## final dans « raw », ou −1. Les caractères qui structurent le JSON ({ } " \) sont des octets
## seuls en UTF-8 : on peut donc parcourir les octets sans décoder le texte.
static func meta_end(raw: PackedByteArray) -> int:
	var head := "{\"meta\":".to_utf8_buffer()
	if raw.size() < head.size() + 2:
		return -1
	for k in head.size():
		if raw[k] != head[k]:
			return -1
	var i := head.size()
	if raw[i] != 0x7B:
		return -1
	var depth := 0
	var in_str := false
	var esc := false
	while i < raw.size():
		var c := raw[i]
		if in_str:
			if esc:
				esc = false
			elif c == 0x5C:
				esc = true
			elif c == 0x22:
				in_str = false
		elif c == 0x22:
			in_str = true
		elif c == 0x7B:
			depth += 1
		elif c == 0x7D:
			depth -= 1
			if depth == 0:
				return i
		i += 1
	return -1


## Empreinte SHA-256 (hexadécimal) d'un tableau d'octets.
static func sha256(raw: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(raw)
	return ctx.finish().hex_encode()


static func _sans_logements(d: Dictionary) -> bool:
	var p = d.get("people")
	return p is Dictionary and int(_num(p.get("hh_n", 0))) > 0 and not p.has("hh_unit")


## Étape 7 de la migration vers le format 11 (05_03 §L, I-04-01) :
## 1. logements par type de chaque bâtiment calculés d'après sa géométrie et sa génération ;
## 2. chaque ménage, dans l'ordre de la liste, prend le plus petit type vacant qui le contient
##    sans surpeuplement (une copie = un logement) ;
## 3. sans logement vacant adapté : débordement, au plus petit type qui le contient ; compté au
##    rapport, relogé ailleurs au premier jour si un logement convient (citizens) ;
## 4. bail : loyer de marché fixé au chargement (−1 ici), signé le jour du chargement.
## Tableaux de tailles incohérentes : rien n'est écrit (le chargement les réparera).
static func _logements(d: Dictionary, jour: int, rep: Array, quoi: String) -> void:
	var p: Dictionary = d.people
	var hn := int(_num(p.get("hh_n", 0)))
	var homes := Marshalls.base64_to_raw(str(p.get("hh_home", ""))).to_int32_array()
	var weights := Marshalls.base64_to_raw(str(p.get("hh_weight", ""))).to_int32_array()
	var hhs := Marshalls.base64_to_raw(str(p.get("hh", ""))).to_int32_array()
	if homes.size() != hn or weights.size() != hn:
		return
	var taille := PackedInt32Array()
	taille.resize(hn)
	for h in hhs:
		if h >= 0 and h < hn:
			taille[h] += 1
	var libres := {}   # bid → logements libres par type
	for e in (d.get("buildings", []) if d.get("buildings") is Array else []):
		if e is Dictionary and int(_num(e.get("k", 0))) == 1:
			var geo := {"floors": int(_num(e.get("fl", 1))), "w": int(_num(e.get("w", 1))), "d": int(_num(e.get("d", 1))), "dens": int(_num(e.get("dn", 1)))}
			libres[int(_num(e.get("bid", -1)))] = HouseholdsScript.units_of(geo)
	var units := PackedByteArray()
	units.resize(hn)
	var loyers := PackedFloat32Array()
	loyers.resize(hn)
	var jours := PackedInt32Array()
	jours.resize(hn)
	var deborde := 0
	var menages_deborde := 0
	for h in hn:
		var n := maxi(1, taille[h])
		var w := maxi(1, weights[h])
		var t0 := HouseholdsScript.fit_type(n)
		var t := -1
		var lib = libres.get(homes[h])
		if lib != null:
			for x in range(t0, 3):
				if n <= int(HouseholdsScript.UNIT_CAP[x]) and int(lib[x]) >= w:
					t = x
					break
		if t < 0:
			t = t0
			deborde += w
			menages_deborde += 1
		elif lib != null:
			lib[t] = int(lib[t]) - w
			libres[homes[h]] = lib
		units[h] = t
		loyers[h] = -1.0
		jours[h] = jour
	p["hh_unit"] = b64(units)
	p["hh_rent"] = b64(loyers.to_byte_array())
	p["hh_lease_day"] = b64(jours.to_byte_array())
	rep.append("%s : logements par type (étape 7) : %d ménages logés ; %d copies (%d ménages) sans logement du bon type, relogées au premier jour si un logement convient" % [
		quoi, hn - menages_deborde, deborde, menages_deborde])

